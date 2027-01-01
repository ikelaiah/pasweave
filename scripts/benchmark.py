"""Time clean, unchanged and documentation-edit builds on disposable source copies."""

from argparse import ArgumentParser
import csv
from hashlib import sha256
import os
from pathlib import Path
import shutil
from statistics import median
import subprocess
import sys
from tempfile import TemporaryDirectory
from time import perf_counter


def measure(args, work, log):
    with log.open("wb") as stream:
        start = perf_counter()
        with subprocess.Popen(args, cwd=work, stdout=stream, stderr=subprocess.STDOUT) as proc:
            if hasattr(os, "wait4"):
                _, status, usage = os.wait4(proc.pid, 0)
                proc.returncode = os.waitstatus_to_exitcode(status)
                rss = usage.ru_maxrss
            else:
                proc.wait()
                rss = ""
            seconds = perf_counter() - start
            if proc.returncode:
                raise RuntimeError(log.read_bytes()[:1500])
    return round(seconds, 4), rss


def snapshot(folder):
    return {p.relative_to(folder): sha256(p.read_bytes()).digest()
            for p in folder.rglob("*") if p.is_file()}


def benchmark(opts, project, source, target, edit, writer):
    with TemporaryDirectory() as tmp:
        work = Path(tmp)
        shutil.copytree(source, work / "src", ignore=shutil.ignore_patterns("build", ".git"))
        args = [opts.binary, "build", target, "--output", "out"]
        original = (work / edit[0]).read_bytes() if edit else None
        samples = {"clean": [], "unchanged": []}
        peaks = []
        if edit:
            samples["edit"] = []
        log = work / "run.log"
        for i in range(opts.runs):
            for case, values in samples.items():
                if edit:
                    data = original
                    if case == "edit":
                        marker = edit[1]
                        assert marker in data
                        data = data.replace(marker, b"{ Benchmark description. }\n" + marker, 1)
                    if case != "unchanged":
                        (work / edit[0]).write_bytes(data)
                if case == "clean" and (work / "out").exists():
                    shutil.rmtree(work / "out")
                seconds, rss = measure(args, work, log)
                if case == "clean" and rss and sys.platform == "linux":
                    peaks.append(rss / 1024)
                output = log.read_bytes()
                assert (b"[up-to-date]" in output) == (case == "unchanged"), output[:500]
                values.append(seconds)
                writer.writerow([project, case, i + 1, seconds, rss])
                if case == "edit":
                    edited = snapshot(work / "out")
                    assert b"Benchmark description." in (work / "out/api-model.json").read_bytes()
                    measure(args + ["--clean"], work, log)
                    assert snapshot(work / "out") == edited
        for case, times in samples.items():
            message = f"{opts.label} {project} {case} median over {len(times)} runs: {median(times):.3f} s"
            if case == "clean" and peaks:
                message += f", {median(peaks):.1f} MiB peak RSS"
            print(message, flush=True)
            if os.getenv("GITHUB_ACTIONS"):
                print("::notice::" + message)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("binary", type=Path)
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--label", choices=("candidate", "base"), default="candidate")
    parser.add_argument("--csv", type=Path, required=True)
    for name in ("bgra", "fcl", "math"):
        parser.add_argument("--" + name, type=Path)
    opts = parser.parse_args()
    opts.binary = opts.binary.resolve()
    if opts.runs < 1 or not any((opts.bgra, opts.fcl, opts.math)):
        parser.error("supply a source directory and a positive run count")
    with opts.csv.open("x", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["project", "case", "run", "seconds", "peak_rss_native"])
        if opts.bgra:
            benchmark(opts, "BGRABitmap", opts.bgra / "bgrabitmap",
                      "src/bgrabitmappack4nolcl.lpk", None, writer)
        if opts.fcl:
            benchmark(opts, "FCL JSON", opts.fcl, "src",
                      ("src/fpjson.pp", b"Function GetJSON(Const JSON : TJSONStringType;"), writer)
        if opts.math:
            benchmark(opts, "mathlib-fp", opts.math / "src", "src",
                      ("src/GeometryLib.Geometry.pas",
                       b"    class function FromPoints(const P, Q: TPoint2D): TVector2D;"), writer)
