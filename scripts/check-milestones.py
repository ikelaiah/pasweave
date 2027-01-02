"""Cross-platform integration checks for the public CLI."""
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

exe = Path(sys.argv[1]).resolve()


def run(*args, ok=True):
    proc = subprocess.run([exe, *args], cwd=root, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, timeout=45)
    text = proc.stdout.decode("utf-8", "replace")
    assert (proc.returncode == 0) == ok, (args, text[:2000])
    return text


with TemporaryDirectory() as folder:
    root = Path(folder)
    unit = root / "Travel.pas"
    unit.write_text("""unit Travel;
{$mode objfpc}
interface
{ Source summary. }
function Scale(Value: Integer): Integer;
procedure Go(X: Integer); overload;
procedure Go(X: String); overload;
implementation
function Scale(Value: Integer): Integer;
begin Result := Value*2; end;
procedure Go(X: Integer); begin end;
procedure Go(X: String); begin end;
end.
""")
    xml = root / "a.xml"
    data = """<?xml version="1.0" encoding="ISO-8859-1"?>
<fpdoc-descriptions><package name="demo"><module name="travel">
<element name="SCALE"><short>XML summary.</short><descr><p>Café <link id="Scale">scale</link></p></descr></element>
<element name="Scale.Value"><short>XML input.</short></element>
<element name="Scale.Result"><short>XML output.</short></element>
<element name="Go"><short>Ambiguous.</short></element>
<element name="Gone"><short>Missing.</short></element>
</module></package></fpdoc-descriptions>"""
    xml.write_bytes(data.encode("latin1"))
    args = ["build", unit, "--output=out", "--author-report"]
    out = root / "out"

    def model():
        return (out / "api-model.json").read_text(encoding="utf8")

    run(*args, "--fpdoc=a.xml")
    report = (out / "author-report.html").read_text(encoding="utf8")
    for token in ["PW413", "PW414", "PW415", "Filter by name"]:
        assert token in report, token
    for token in ["Source summary.", "Café", "XML input.", "XML output.", "documentationOrigins"]:
        assert token in model(), (token, model()[:1000])
    assert "Ambiguous." not in model()
    config = root / "import.json"
    config.write_text(json.dumps({"version": 1, "source": "Travel.pas", "output": "out",
                                  "fpdoc": {"paths": ["a.xml"], "merge": "xml-first"}}))
    run("build", "--config=import.json")
    assert "XML summary." in model()
    run(*args, "--fpdoc=a.xml", "--merge=strict", ok=False)
    run(*args, "--fpdoc=a.xml", "--merge=xml-first")
    assert "XML summary." in model()
    xml.write_bytes(data.replace("XML input", "New input").encode("latin1"))
    run(*args, "--fpdoc=a.xml", "--merge=xml-first")
    assert "New input." in model()
    (root / "b.xml").write_bytes(data.encode("latin1"))
    for a, b in [("a", "b"), ("b", "a")]:
        run(*args, f"--fpdoc={a}.xml", f"--fpdoc={b}.xml")
        assert all("input." not in line for line in model().splitlines() if "details" not in line)
    run(*args)
    assert "documentationOrigins" not in model()
    for bad in ["<bad>", "<project/>", '<!DOCTYPE x [<!ENTITY x "forbidden">]><fpdoc-descriptions/>']:
        xml.write_text(bad)
        assert "PW419" in run(*args, "--fpdoc=a.xml", ok=False)

    example = """(* Source summary.

```pascal
program Trial;
uses Travel;
begin
  WriteLn(Scale(2));
  Halt(42);
end.
```

~~~pascal
Scale(2);
~~~
*)"""
    original = unit.read_text()
    unit.write_text(original.replace("{ Source summary. }", example))
    assert "1 checked, 0 failed, 1 fragments skipped" in run(*args, "--check-examples")
    unit.write_text(unit.read_text().replace("Scale(2)", "UnknownFunction(2)"))
    run(*args)
    assert "1 failed" in run(*args, "--check-examples", ok=False)
    assert "PW420" in model()
    run("inspect", unit, "--check-examples", ok=False)
    assert not list(root.glob("*.ppu"))
    unit.write_text(original)

    run(*args, "--site-version=v1")
    old = out / "versions/v1/api-model.json"
    unit.write_text(original.replace("X: String", "X: Double").replace("Scale", "Factor"))
    run(*args, "--site-version=v2")
    new = out / "versions/v2/api-model.json"
    assert "v2" in json.loads(new.read_bytes())["name"]
    assert "0 removed, 0 changed, 0 added" in run("diff", old, old, "--fail-on-breaking")
    assert "1 removed, 1 changed, 1 added" in run(
        "diff", old, new, "--fail-on-breaking", "--output=review", ok=False)
    for suffix in ["md", "html"]:
        changes = (root / f"review/index.{suffix}").read_text(encoding="utf8")
        assert "Double" in changes and "string" in changes.lower() and "Go(X: Integer)" not in changes
    run(*args, "--site-version=v1/../outside", ok=False)
    run("diff", old, unit, ok=False)

    client = root / "Client.pas"
    client.write_text("""unit Client;
interface
(* Use the calculation.
   @see Travel.Scale
   @see Travel.Go
*)
procedure Demo;
implementation
procedure Demo; begin end;
end.
""")
    ref = f"--reference={old}=https://docs.example.org/v1/"
    run("build", client, "--output=client", ref)
    site = root / "client"
    url = "https://docs.example.org/v1/units/Travel.html#"
    for file in ["html/units/Client.html", "markdown/units/Client.md"]:
        text = (site / file).read_text(encoding="utf8")
        assert url in text and text.count(url) == 1, text[-800:]
    dest = (site / "api-model.json").read_text(encoding="utf8").split(url)[1].split('"')[0]
    assert f'id="{dest}"' in (old.parent / "html/units/Travel.html").read_text(encoding="utf8")
    run("build", client, "--output=client", ref, ref)
    assert url not in (site / "html/units/Client.html").read_text(encoding="utf8")
    run("build", client, "--output=client", ref.replace("https:", "javascript:"), ok=False)

    unit.write_text(original.replace("{ Source summary. }", """(* Original.

    Read @link(Scale source details).
*)"""))
    xml.write_text("""<fpdoc-descriptions><package name="demo"><module name="Travel">
<element name="Scale"><short>See <link id="Scale">XML summary</link></short></element>
</module></package></fpdoc-descriptions>""")
    run(*args, "--compat=pasdoc", "--fpdoc=a.xml", "--merge=xml-first")
    html = (out / "html/units/Travel.html").read_text(encoding="utf8")
    assert 'href="Travel.html#symbol-travel-scale-' in html and ".md#symbol-travel-scale-" not in html
    assert 'href="#symbol-travel-scale-' in html and "source details</a>" in html


# Audit the actual build policy without writing files or exposing private notes.
with TemporaryDirectory() as folder:
    root = Path(folder)
    source = root / "FieldNotes.pas"
    source.write_bytes((Path(__file__).resolve().parents[1] /
                        "tests/fixtures/audit/FieldNotes.pas").read_bytes())
    original = source.read_bytes()
    audit = ("inspect", source, "--audit")
    summary = run(*audit)
    assert "Indexed API descriptions: 4 of 7" in summary
    assert "Possible notes to review: 3" in summary
    assert "PW406" in summary and "MissingPoint" in summary
    assert "Generated link and route errors: 0" in summary
    assert "PW411" in run(*audit, "--min-documentation-coverage=100", ok=False)
    assert "PW406" in run(*audit, "--fail-on=warning", ok=False)
    assert "--audit requires inspect" in run("build", source, "--audit", ok=False)
    enabled = run(*audit, "--doc-comments=all")
    assert "Indexed API descriptions: 5 of 7" in enabled and "Excluded style" not in enabled
    assert list(root.iterdir()) == [source] and source.read_bytes() == original
    run("build", source, "--author-report", "--repository-url=https://example.org/project",
        "--source-link-template=blob/main/{path}#L{line}")
    site = root / "build/docs"
    report = (site / "author-report.html").read_text(encoding="utf-8")
    for line in (10, 13, 17):
        assert f"FieldNotes.pas:{line}" in summary
        assert f"FieldNotes.pas#L{line}" in report
    md = (site / "markdown/units/FieldNotes.md").read_text(encoding="utf-8")
    html = (site / "html/units/FieldNotes.html").read_text(encoding="utf-8")
    model = (site / "api-model.json").read_text(encoding="utf-8")
    for marker in ("DetachedMarker", "SlashMarker", "TrailingMarker"):
        assert all(marker not in data for data in (summary, report, md, html, model))
    for marker in ("A measured point.", "Horizontal coordinate.", "IntegerMarker", "StringMarker"):
        assert all(marker in data for data in (md, html, model))
    assert "Normalize('42');" in md and "Normalize(&#39;42&#39;);" in html
    overloads = [s for s in json.loads(model)["units"][0]["symbols"] if s["name"] == "Normalize"]
    assert len(overloads) == 2 and len({s["id"] for s in overloads}) == 2
    for symbol in overloads:
        marker = "IntegerMarker" if "Integer" in symbol["declaration"] else "StringMarker"
        assert symbol["markdownDocumentation"].startswith(marker)
    assert "Comments to review" in report and "Comments to review" not in html
    source.write_text("""unit FieldNotes;
interface
type
  { TExample }

  TExample = class
  private
    { PrivateMarker }

    FHidden: Integer;
  end;
  TColor = (
    /// NotPublished
    Red, Blue);
implementation
end.
""")
    assert "Possible notes to review: 1" in run(*audit)
    assert "Possible notes to review: 2" in run(*audit, "--visibility=all")
    assert "Possible notes to review: 0" in run(*audit, "--doc-comments=all")
    source.write_text("unit FieldNotes; interface type Missing = ; implementation end.")
    assert "Incomplete audit" in run(*audit, ok=False)
