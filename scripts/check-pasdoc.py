"""Exercise migration through the packaged CLI, including native cache isolation."""
import json
from pathlib import Path
from shutil import copytree
import subprocess
import sys
from tempfile import TemporaryDirectory

binary = Path(sys.argv[1]).resolve()
fixture = Path(__file__).resolve().parents[1] / "tests/fixtures/pasdoc"


def run(*args, expected=0):
    p = subprocess.run([binary, *args], cwd=root, stdout=subprocess.PIPE,
                       stderr=subprocess.STDOUT)
    assert p.returncode == expected, p.stdout
    return p.stdout.decode("utf8")


def read(name):
    return (out / name).read_text(encoding="utf8")


with TemporaryDirectory() as temp:
    root = Path(temp)
    src = copytree(fixture, root / "src")
    original = {p: p.read_bytes() for p in src.iterdir()}
    out = root / "build/docs"
    assert "16 supported, 0 to review" in run("inspect", "src")
    assert not out.exists()
    assert "PW401" in run("build", "src")
    native = read("api-model.json")
    assert "@link(Distances.TDistance kilometres)" in read("markdown/units/Travel.md")
    run("build", "src", "--compat=broken", expected=2)
    config = root / "pasweave.json"
    config.write_text(json.dumps(dict(version=1, source="src", compatibility="other")))
    run("build", expected=2)
    config.write_text(json.dumps(dict(version=1, source="src", compatibility="pasdoc")))
    assert "PW401" not in run("build")
    assert "[up-to-date]" in run("build")
    assert not json.loads(read("diagnostics.json"))["diagnostics"]
    model = json.loads(read("api-model.json"))
    convert = next(s for u in model["units"] for s in u["symbols"]
                   if s["qualifiedName"] == "Travel.Convert")
    assert "@param(Metres" in convert["rawDocumentation"]
    assert [d["name"] for d in convert["directives"]] == ["param", "returns", "raises", "see"]
    assert convert["directives"][-1]["targetSymbolId"] == "type-alias:distances.tdistance"
    html = read("html/units/Travel.html")
    md = read("markdown/units/Travel.md")
    assert 'href="Distances.html#symbol-' in html and '">kilometres</a>' in html
    assert '<strong>Short walk with <code>Convert</code></strong>' in html and '<em>long walk</em>' in html
    assert '<code>Abs(Metres)</code>' in html and 'href="https://example.org/"' in html
    assert "[kilometres](Distances.md#symbol-" in md
    assert "Use TDistance to represent" in read("markdown/index.md")
    for literal in ["WriteLn(Convert(2500));", "2.5 km", "@link(Literal)",
                    "@code(x)", "@param(Keep Literal)", "@code(KeepMath)"]:
        assert literal in html and literal in md, literal
    run("build", "--config=pasweave.json", "--compat=native")
    assert json.loads(native)["units"] == json.loads(read("api-model.json"))["units"]
    run("build", "src", "--compat=native")
    assert native == read("api-model.json")
    run("build", "src", "--compat=pasdoc", "--markdown-target=docsprout")
    assert "[kilometres](Distances.md#distancestdistance)" in read("markdown/units/Travel.md")
    assert all(path.read_bytes() == data for path, data in original.items())
    (src / "Review.pas").write_text("""unit Review;
interface
type
  { Callback. @param(Item The index.) @returns(True on success.) }
  TAccept = function(Item: Integer): Boolean;
{ @link(Scale) and @unknown(@code(kept)) and @url(javascript:alert(1)) }
procedure Check;
{ @link(Missing }
procedure Scale(X: Integer); overload;
procedure Scale(X: Double); overload;
/// @bold(OptIn)
procedure Slash;
implementation
end.
""")
    inspection = run("inspect")
    assert "PW412" in inspection and "@link(Scale)" in inspection
    run("build", "src", "--compat=pasdoc", "--author-report")
    assert not any(d["code"] in ("PW403", "PW404")
                   for d in json.loads(read("diagnostics.json"))["diagnostics"])
    report = read("author-report.html")
    assert "PasDoc migration" in report and "4 to review" in report and "PW412" in report
    review = read("html/units/Review.html")
    assert 'href="javascript:' not in review and "OptIn" not in review
    for literal in ["@link(Scale)", "@unknown(@code(kept))", "@link(Missing"]:
        assert literal in review
    run("build", "src", "--compat=pasdoc", "--doc-comments=all", "--fail-on=warning", expected=1)
    assert "<strong>OptIn</strong>" in read("html/units/Review.html")
