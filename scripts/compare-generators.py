"""Compare clean builds using upstream source manifests, independent of generator output."""
from argparse import ArgumentParser
from hashlib import sha256
import json
import os
from pathlib import Path
import platform
import re
import shutil
from statistics import median
import subprocess
from tempfile import TemporaryDirectory
from time import perf_counter
from xml.etree import ElementTree


PACKAGES = {
    "LazUtils": ("components/lazutils/lazutils.lpk", 67),
    "LCLBase": ("lcl/lclbase.lpk", 120),
    "SynEdit": ("components/synedit/synedit.lpk", 94),
}


def projects(lazarus, database):
    if lazarus:
        for name, (path, count) in PACKAGES.items():
            package = lazarus.resolve() / path
            root = package.parent
            files = [root / item.attrib["Value"].replace("\\", "/")
                     for item in ElementTree.parse(package).findall(".//Files/*/Filename")
                     if item.attrib["Value"].lower().endswith((".pp", ".pas"))]
            yield name, count, root, files, [root / "include"] if name == "LCLBase" else []
    if database:
        # Read literal targets only. Never execute a project's build script.
        root = database.resolve() / "src"
        manifest = (root.parent / "fpmake.pp").read_text(encoding="utf-8")
        files = []
        for filename in re.findall(r"(?i)P\.Targets\.AddUnit\('([^']+)'", manifest):
            source, = root.rglob(filename)
            files.append(source)
        includes = [root.parent / path for path in re.findall(
            r"(?i)P\.IncludePath\.Add\('([^']+)'", manifest)]
        yield "FCL-DB", 121, root, files, includes


def command(tool, binary, name, root, files, includes, dest):
    if tool == "pasweave":
        return [binary, "build", str(root), "--recursive", "--output", str(dest),
                *["--include=" + f.relative_to(root).as_posix() for f in files],
                *["--include-path=" + str(d) for d in includes]]
    if tool == "pasdoc":
        return [binary, "-D", "FPC", "-E", str(dest), *[v for d in includes for v in ("-I", str(d))],
                *map(str, files)]
    return [binary, "--format=html", "--package=" + name, "--output=" + str(dest),
            *["--input=" + " ".join(["-Fi" + str(d) for d in includes] + [str(f)])
              for f in files]]


def pages(tool, dest):
    if tool == "pasweave":
        return {f.stem.lower() for f in (dest / "html/units").glob("*.html")}
    if tool == "fpdoc":
        return {f.parent.name.lower() for f in dest.glob("*/index.html")}
    index = dest / "AllUnits.html"
    if not index.exists():
        return set()
    return {label.lower() for link, label in re.findall(
        r'<td class="itemname"><a class="bold" href="([^"]+)">([^<]+)</a>',
        index.read_text(errors="replace")) if (dest / link).is_file()}


def run(tool, args, expected, dest, log):
    with log.open("wb") as stream:
        start = perf_counter()
        with subprocess.Popen(args, stdout=stream, stderr=subprocess.STDOUT) as proc:
            rss = None
            if hasattr(os, "wait4"):
                _, status, usage = os.wait4(proc.pid, 0)
                proc.returncode = os.waitstatus_to_exitcode(status)
                rss = usage.ru_maxrss
            else:
                proc.wait()
        elapsed = perf_counter() - start
    found = pages(tool, dest)
    errors = len(re.findall(r"(?im)^(?:exception at |error:|fatal:|\[error |error\[)",
                            log.read_text(errors="replace")))
    return dict(seconds=round(elapsed, 4), maxrss=rss, exit=proc.returncode, errors=errors,
                missing=sorted(expected - found), unexpected=sorted(found - expected),
                bytes=sum(f.stat().st_size for f in dest.rglob("*") if f.is_file()),
                command=args, log=log.name)


def main():
    parser = ArgumentParser(description=__doc__)
    for tool in ("pasweave", "pasdoc", "fpdoc"):
        parser.add_argument("--" + tool)
    parser.add_argument("--lazarus", type=Path)
    parser.add_argument("--database", type=Path)
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--report", type=Path, required=True)
    options = parser.parse_args()
    tools = [(t, getattr(options, t)) for t in ("pasweave", "pasdoc", "fpdoc")
             if getattr(options, t)]
    if not tools or not (options.lazarus or options.database) or options.runs < 1:
        parser.error("select a generator, a source checkout and a positive run count")
    options.report.mkdir(parents=True)
    report = dict(platform=platform.platform(), generators={}, projects={})
    for tool, binary in tools:
        executable = shutil.which(binary)
        if not executable:
            parser.error(f"executable not found: {binary}")
        report["generators"][tool] = dict(path=executable,
                                         sha256=sha256(Path(executable).read_bytes()).hexdigest())
    failed = False
    for name, count, root, files, includes in projects(options.lazarus, options.database):
        expected = {f.stem.lower() for f in files}
        if len(files) != count or len(expected) != count or not all(f.is_file() for f in files):
            raise ValueError(f"unexpected {name} inputs, check checkout revision")
        results = {tool: [] for tool, _ in tools}
        report["projects"][name] = dict(expected=sorted(expected), results=results)
        for i in range(options.runs):
            offset = i % len(tools)
            for tool, binary in tools[offset:] + tools[:offset]:
                with TemporaryDirectory() as folder:
                    dest = Path(folder)
                    args = command(tool, binary, name, root, files, includes, dest)
                    log = options.report / f"{name}-{tool}-{i+1}.log"
                    row = run(tool, args, expected, dest, log)
                    results[tool].append(row)
                    bad = any(row[k] for k in ("exit", "errors", "missing", "unexpected"))
                    failed |= bad and tool == "pasweave"
                    print(name, tool, i+1, row["seconds"], "review" if bad else "ok", flush=True)
                    (options.report / "results.json").write_text(json.dumps(report, indent=2))
        summaries = {}
        report["projects"][name]["summary"] = summaries
        for tool, rows in results.items():
            times = [r["seconds"] for r in rows]
            summaries[tool] = dict(median=median(times), minimum=min(times), maximum=max(times))
            print(name, tool, "median", median(times), "range", min(times), max(times))
        (options.report / "results.json").write_text(json.dumps(report, indent=2))
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
