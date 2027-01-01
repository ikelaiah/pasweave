"""Publish examples and overload fixtures with DocSprout 1.22.0."""

from html.parser import HTMLParser
import json
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
from urllib.parse import unquote, urlsplit


ROOT = Path(__file__).resolve().parents[1]
PASWEAVE = ROOT / "build/bin/pasweave"


class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.links = []
        self.ids = set()
        self.feed(path.read_text(encoding="utf-8"))

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if tag == "a" and "href" in attributes:
            self.links.append(urlsplit(attributes["href"]))
        if "id" in attributes:
            self.ids.add(attributes["id"])


def check_links(site):
    pages = {path: Page(path) for path in site.rglob("*.html")}
    for path, page in pages.items():
        for link in page.links:
            if link.scheme or link.netloc:
                continue
            target = (path.parent / unquote(link.path)).resolve() if link.path else path
            assert target in pages, (path, link)
            if link.fragment:
                assert unquote(link.fragment) in pages[target].ids, (path, link)


def publish(root, source, links):
    def run(*args):
        subprocess.run(args, cwd=root, check=True)

    docs = root / "docs"
    docs.mkdir()
    shutil.copytree(ROOT / source, root / "src", ignore=shutil.ignore_patterns("sample-output"))
    guide = "# Getting started\n\n" + "\n\n".join(
        f"Read [{name}](api/units/{fragment})." for name, fragment in links.items()
    )
    (docs / "index.md").write_text(guide, encoding="utf-8")
    run(PASWEAVE, "build", root / "src", "--output", root / "out",
        "--markdown-target=docsprout", "--project-name=Reference",
        *(["--compat=pasdoc"] if source.endswith("pasdoc") else []))
    shutil.copytree(root / "out/markdown", docs / "api")
    pages = [{"path": str(path.relative_to(docs)), "title": path.stem}
             for path in sorted((docs / "api").rglob("*.md"))]
    layout = {
        "schema_version": 1, "home": {"path": "index.md"}, "unlisted": "exclude",
        "navigation": [
            {"title": "Learn", "pages": [{"title": "Introduction", "path": "index.md"}]},
            {"title": "API", "pages": pages},
        ],
    }
    (docs / "layout.json").write_text(json.dumps(layout), encoding="utf-8")
    config = {"schema_version": 1, "project": {"name": "Pascal guide"}}
    (docs / "docsprout.json").write_text(json.dumps(config), encoding="utf-8")
    run("docsprout", "check")
    run("docsprout", "audit", "--strict")
    run("docsprout", "build", "--offline-archive", "build/manual.zip")
    assert (root / "build/manual.zip").is_file()
    site = root / "build/docs-site"
    check_links(site)
    for page in site.rglob("*.html"):
        assert str(root) not in page.read_text(encoding="utf-8")
    assert (docs / "index.md").read_text(encoding="utf-8") == guide
    if source.endswith("topics"):
        index = (site / "api/index.html").read_text(encoding="utf-8")
        assert "Tutorials and examples" in index
        assert "Lessons.html#example-measure-a-turn-lessonsmeasure" in index
    if source.endswith("signatures"):
        palette = (site / "api/units/Palette.html").read_text(encoding="utf-8")
        client = (site / "api/units/Client.html").read_text(encoding="utf-8")
        assert 'href="#palettetthemethsystem-2"' in palette
        assert "Follow the operating system." in palette.split('id="palettetthemethsystem-2"')[1].split("<h4")[0]
        assert "Use a light background." in palette.split('id="palettetthemethlight"')[1].split("<h4")[0]
        assert 'href="Palette.html#palettetthemethdark"' in client
        assert 'href="#clienttchoicethsystem"' in client
        assert 'href="Palette.html#palettetshared"' in client
    if source.endswith("scientific-api"):
        analysis = (site / "api/units/Scientific.Analysis.html").read_text(encoding="utf-8")
        newton = analysis.split('id="scientificanalysisnewtonstep"')[1].split("<h3")[0]
        assert newton.count('href="Scientific.Core.html#scientificcoreirealfunction"') == 1
    if source.endswith("members"):
        html = (site / "api/units/MemberProbe.html").read_text(encoding="utf-8")
        child = html.split('id="memberprobetlogwriter"')[1].split('id="memberprobetwriter"')[0]
        for fragment, description in (
            ("memberprobetfilewriterput", "Writes a flag."),
            ("memberprobetfilewriterput-2", "Writes a formatted number."),
            ("memberprobetwriterput", "Writes a word."),
        ):
            assert child.count(f'href="#{fragment}"') == 1, fragment
            detail = html.split(f'id="{fragment}"')[1].split("<h3")[0]
            assert description in detail, fragment
        assert 'href="#memberprobetwriterput-2"' not in child
    if source.endswith("publishing"):
        html = (site / "api/units/Overloads.html").read_text(encoding="utf-8")
        integer, text = html.split('id="overloadsshow"')[1].split('id="overloadsshow-2"')
        assert "Writes an integer." in integer and 'href="#overloadsshowtext-2"' in integer
        assert "Writes a string." in text and 'href="#overloadsshowtext"' in text
        assert "Prints the short label." in html.split('id="overloadsshowtext-2"')[1]


if __name__ == "__main__":
    for source, links in [
        ("tests/fixtures/pasdoc", {"Distance": "Distances.md#distancestdistance"}),
        ("examples/scientific-api", {"Angles": "Scientific.Core.md#scientificcoreanglebetween",
                                     "Example": "Scientific.Core.md#example-scientificcoreanglebetween"}),
        ("tests/fixtures/topics", {"Lesson": "Lessons.md#measuring-angles-lessons"}),
        ("examples/documented-api", {"Greetings": "Demo.Core.md#democoretgreeter"}),
        ("tests/fixtures/signatures", {"Default": "Palette.md#palettetthemethsystem-2"}),
        ("tests/fixtures/members", {"Writer": "MemberProbe.md#memberprobetlogwriter"}),
        ("tests/fixtures/publishing", {"Integer": "Overloads.md#overloadsshow",
                                       "String": "Overloads.md#overloadsshow-2"}),
    ]:
        with TemporaryDirectory() as temporary:
            publish(Path(temporary).resolve(), source, links)
