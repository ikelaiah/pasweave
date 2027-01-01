"""Package an x86-64 Linux build, then test a relocated copy before publishing."""
import gzip
import hashlib
import os
from pathlib import Path
import platform
import subprocess
import sys
import tarfile
from tempfile import TemporaryDirectory

repo = Path(__file__).resolve().parents[1]
dist = repo / "dist"
exe = repo / "build/bin/pasweave"
name = "pasweave-linux-x86_64"
if sys.platform != "linux" or platform.machine() != "x86_64":
    sys.exit("Run this packager on Linux x86-64")
version = subprocess.check_output([exe, "--version"], text=True).strip()
tag = os.getenv("GITHUB_REF", "")
if tag.startswith("refs/tags/v") and version != "PasWeave " + tag[len("refs/tags/v"):]:
    sys.exit(f"Version mismatch: {version} vs {tag}")

files = {"pasweave": exe, "LICENSE": repo / "LICENSE", "README.md": repo / "README.md"}
files["THIRD_PARTY_NOTICES.md"] = repo / "THIRD_PARTY_NOTICES.md"
for path in (repo / "vendor/fcl-passrc").glob("COPYING*"):
    files[path.relative_to(repo).as_posix()] = path
for vendor in ["katex", "mermaid"]:
    for path in (repo / "assets" / vendor).rglob("*"):
        if path.is_symlink():
            sys.exit(f"Unexpected symbolic link: {path}")
        if path.is_file():
            files[path.relative_to(repo).as_posix()] = path

dist.mkdir(exist_ok=True)
with TemporaryDirectory(dir=dist) as stage, TemporaryDirectory() as isolated:
    archive = Path(stage) / (name + ".tar.gz")
    with gzip.GzipFile(archive, "wb", mtime=0) as compressed, \
            tarfile.open(fileobj=compressed, mode="w|") as bundle:
        for relative, path in sorted(files.items()):
            entry = tarfile.TarInfo(name + "/" + relative)
            entry.mode = 0o755 if path == exe else 0o644
            entry.size = path.stat().st_size
            with path.open("rb") as stream:
                bundle.addfile(entry, stream)
    # Only extract the regular files constructed above.
    with tarfile.open(archive) as bundle:
        bundle.extractall(isolated, filter="data")
    home = Path(isolated) / name
    for relative, path in files.items():
        if (home / relative).read_bytes() != path.read_bytes():
            sys.exit(f"Archive mismatch: {relative}")
    env = os.environ.copy()
    for vendor in ["KATEX", "MERMAID"]:
        env.pop(f"PASWEAVE_{vendor}_ASSETS", None)
    subprocess.run([sys.executable, repo / "scripts/check-onboarding.py", home / "pasweave"],
                   cwd=isolated, env=env, check=True)
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    checksum = Path(stage) / (archive.name + ".sha256")
    checksum.write_text(f"{digest}  {archive.name}\n", encoding="ascii")
    archive.replace(dist / archive.name)
    checksum.replace(dist / checksum.name)
    print(version, digest, archive.name)
