"""Exercise the installed executable in an independent project."""
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time
from urllib.error import HTTPError
from urllib.request import build_opener, ProxyHandler

exe = Path(sys.argv[1]).resolve()
client = build_opener(ProxyHandler({}))


def fetch(path):
    with client.open(f"http://127.0.0.1:{port}/{path}", timeout=15) as response:
        assert response.headers['X-Content-Type-Options'] == 'nosniff'
        assert response.headers['Referrer-Policy'] == 'no-referrer'
        assert "frame-ancestors 'none'" in response.headers['Content-Security-Policy']
        return response.read()


with tempfile.TemporaryDirectory() as folder:
    root = Path(folder)
    config = root / "pasweave.json"

    def run(command, expected=0):
        assert subprocess.run([exe, command], cwd=root).returncode == expected

    for name in ("a.lpi", "b.lpk"):
        (root / name).touch()
    run("init", 2)
    assert not config.exists()
    for name in ("a.lpi", "b.lpk"):
        (root / name).unlink()
    src = root / "src"
    src.mkdir()
    unit = src / "PreviewUnit.pas"
    unit.write_text("unit PreviewUnit;\ninterface\n{ Original }\nprocedure DoIt;\nimplementation\nend.")
    run("init")
    saved = config.read_bytes()
    assert json.loads(saved)["source"] == "src"
    run("init", 2)
    assert config.read_bytes() == saved
    run("build")
    site = root / "build/docs/html"
    (site / "private.txt").write_text("not generated")
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    server = subprocess.Popen([exe, "serve"], cwd=root,
                              env=dict(os.environ, PASWEAVE_PORT=str(port)))
    try:
        deadline = time.monotonic() + 30
        while True:
            try:
                page = fetch("")
                break
            except HTTPError:
                raise
            except OSError:
                if server.poll() is not None or time.monotonic() > deadline:
                    raise
                time.sleep(.2)
        assert b"__revision" in page
        assert b"__revision" not in (site / "index.html").read_bytes()
        assert fetch("assets/app.js") == (site / "assets/app.js").read_bytes()
        try:
            fetch("private.txt")
        except HTTPError as error:
            assert error.code == 404
        else:
            raise AssertionError("served unmanaged file")
        before = fetch("__revision")
        unit.write_text(unit.read_text().replace("Original", "Updated"))
        assert before != fetch("__revision")
        assert any("Updated" in p.read_text(encoding="utf8") for p in site.rglob("*.html"))
    finally:
        server.terminate()
        server.wait(timeout=10)

    config.unlink()
    unit.rename(root / unit.name)
    src.rmdir()
    run("init")
    assert json.loads(config.read_bytes())["source"] == "."
    run("build")
    config.unlink()
    subprocess.run([exe, "init", "./PreviewUnit.pas"], cwd=root, check=True)
    assert json.loads(config.read_bytes())["source"] == "PreviewUnit.pas"
