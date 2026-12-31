"""Rehearse upgrades using artifacts captured from the v0.9.3–5 tags."""

from argparse import ArgumentParser
from hashlib import sha256
import json
from pathlib import Path
from shutil import copyfile
import subprocess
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
    build(*flags)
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

    # A new undocumented parameter must not mask the existing warning.
    probe = src / "ScaleProbe.pas"
    probe.write_bytes(probe.read_bytes().replace(b"Value, Factor:", b"Value, Factor, Offset:"))
    build(*flags, status=1)
    assert b"[up-to-date]" in build(*flags, status=1)
    report = validate("diagnostics", out / "diagnostics.json")
    assert report["comparison"] == dict(new=1, existing=1, resolved=0, uncertain=0, unverified=0)
    assert {d["subject"]: d["change"] for d in report["diagnostics"]} == {
        "Factor": "existing", "Offset": "new"}


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("binary", type=Path)
    options = parser.parse_args()
    with TemporaryDirectory() as directory:
        rehearse(Path(directory), options.binary.resolve())
    print("Version 1 schemas, bookmarks and warning migration passed")
