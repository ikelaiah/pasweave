"""Rehearse upgrades using artifacts captured from the v0.9.3–5 tags."""

from argparse import ArgumentParser
from hashlib import sha256
import json
import os
from pathlib import Path
from shutil import copyfile
import subprocess
import traceback
from tempfile import TemporaryDirectory

from jsonschema import Draft202012Validator

ROOT = Path(__file__).resolve().parents[1]
FIXTURES = ROOT / "tests/fixtures"
SAVED = FIXTURES / "contracts"


def validate(name, path):
    schema = json.loads((ROOT / f"schemas/{name}.schema.json").read_bytes())
    Draft202012Validator.check_schema(schema)
    validator = Draft202012Validator(schema)
    data = json.loads(path.read_bytes())
    validator.validate(data)
    version = "version" if name == "pasweave" else "schemaVersion"
    assert not validator.is_valid({**data, version: 2})
    assert validator.is_valid({**data, "futureField": True}) == (name != "pasweave")
    return data


def rehearse(work, binary):
    def build(*args, status=0):
        result = subprocess.run([binary, "build", "--config=pasweave.json", *args],
                                cwd=work, capture_output=True)
        assert result.returncode == status, (result.stdout, result.stderr)
        return result.stdout

    src = work / "src"
    src.mkdir()
    for folder in ("members", "topics", "feedback", "signatures"):
        for path in (FIXTURES / folder).glob("*.pas"):
            copyfile(path, src / path.name)
    config = work / "pasweave.json"
    copyfile(SAVED / config.name, config)
    validate("pasweave", config)
    baseline = SAVED / "v0.9.5.json"
    validate("diagnostics", baseline)
    flags = [f"--baseline={baseline}", "--fail-on=new-warning"]
    summary = build(*flags)
    assert b"Build passed with documentation warnings." in summary
    assert b"Parameters missing documentation (PW401): 1" in summary
    out = work / "docs"
    for name in ("api-model", "manifest", "diagnostics"):
        validate(name, out / (name + ".json"))
    # Compare the ledger with disk independently, including UTF-8 and binary assets.
    manifest = json.loads((out / "manifest.json").read_bytes())
    for entry in manifest["outputs"]:
        data = (out / entry["path"]).read_bytes()
        assert len(data) == entry["size"], entry["path"]
        assert sha256(data).hexdigest() == entry["sha256"], entry["path"]
    bookmarks = json.loads((SAVED / "bookmarks.json").read_bytes())
    for unit, ids in bookmarks.items():
        for tree, ext in (("html", "html"), ("markdown", "md")):
            path = out / tree / "units" / f"{unit}.{ext}"
            page = path.read_text(encoding="utf-8")
            for anchor in ids:
                assert page.count(f'id="{anchor}"') == 1, (path, anchor)

    font = out / "html/assets/katex/fonts/KaTeX_Main-Regular.woff2"
    font_bytes = font.read_bytes()
    font.unlink()
    assert b"[up-to-date]" not in build(*flags)
    assert font.read_bytes() == font_bytes

    # Damaged manifests must never produce a green cache hit.
    ledger = out / "manifest.json"
    original = ledger.read_bytes()
    home = out / "html/index.html"
    content = home.read_bytes()
    draft = out / "html/index.html.pasweave-tmp"
    draft.write_bytes(b"private notes")
    for damage in ("homepage", "empty", "duplicate", "asset", "counts", "missing checksum"):
        broken = json.loads(original)
        entries = broken["outputs"]
        if damage == "homepage":
            home.unlink()
            entries.remove(next(e for e in entries if e["path"] == "html/index.html"))
        elif damage == "empty":
            entries.clear()
        elif damage == "duplicate":
            entries.append(entries[0])
        elif damage == "asset":
            entries.remove(next(e for e in entries if e["path"].endswith(".woff2")))
        elif damage == "counts":
            broken["unitCount"] += 1
        else:
            broken.pop("manifestSha256", None)
        ledger.write_text(json.dumps(broken), encoding="utf-8")
        assert b"[up-to-date]" not in build(*flags), damage
        assert home.read_bytes() == content and ledger.read_bytes() == original, damage
        assert draft.read_bytes() == b"private notes"
    assert b"[up-to-date]" in build(*flags)

    # A new undocumented parameter must not mask the existing warning.
    probe = src / "ScaleProbe.pas"
    probe.write_bytes(probe.read_bytes().replace(b"Value, Factor:", b"Value, Factor, Offset:"))
    assert b"Build failed." in build(*flags, status=1)
    assert b"[up-to-date]" in build(*flags, status=1)
    report = validate("diagnostics", out / "diagnostics.json")
    assert report["comparison"] == dict(new=1, existing=1, resolved=0, uncertain=0, unverified=0)
    assert {d["subject"]: d["change"] for d in report["diagnostics"]} == {
        "Factor": "existing", "Offset": "new"}


    # Previously owned, hand-edited files must remain visible on cache hits.
    page = out / "html/units/ScaleProbe.html"
    page.write_bytes(b"edited")
    probe.unlink()
    for args in ([], [], ["--clean"]):
        log = build(*args)
        assert b"Review before publishing" in log and b"html/units/ScaleProbe.html" in log
        assert log.index(b"Review before publishing") < log.index(b"Build passed")
        assert page.read_bytes() == b"edited"
        assert not (out / "markdown/units/ScaleProbe.md").exists()
    page.unlink()
    assert b"Review before publishing" not in build()

    # A failed rename leaves the old ledger and unrelated siblings intact.
    saved = ledger.read_bytes()
    home.unlink()
    home.mkdir()
    build("--clean", status=3)
    assert ledger.read_bytes() == saved and draft.read_bytes() == b"private notes"
    assert not list(out.rglob(".pasweave-*.tmp"))
    home.rmdir()
    assert b"[up-to-date]" not in build()
    assert home.is_file()

    if os.name == "posix":
        outside = work / "outside"
        outside.mkdir()
        (out / "html").rename(work / "saved")
        (out / "html").symlink_to(outside, target_is_directory=True)
        build("--clean", status=2)
        assert not list(outside.iterdir())


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("binary", type=Path)
    options = parser.parse_args()
    with TemporaryDirectory() as directory:
        try:
            rehearse(Path(directory), options.binary.resolve())
        except Exception:
            if os.getenv("GITHUB_ACTIONS"):
                message = traceback.format_exc()[-3000:].encode("ascii", "backslashreplace").decode()
                print("::error::" + message.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A"))
            raise
    print("Version 1 schemas, bookmarks and warning migration passed")
