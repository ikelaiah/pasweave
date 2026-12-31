"""Check a generated HTML tree for broken local links and unreachable pages."""

from argparse import ArgumentParser
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit


class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.ids = set()
        self.links = []
        self.feed(path.read_text(encoding="utf-8"))
        self.close()

    def handle_starttag(self, tag, attrs):
        # Symbol index category fragments select filters through app.js.
        attributes = dict(attrs)
        if "data-symbol-filter" in attributes:
            self.ids.add(attributes["value"])
        for name, value in attrs:
            if name == "id":
                assert value not in self.ids, f"Duplicate ID {value}"
                self.ids.add(value)
            if name in ("href", "src") and value:
                self.links.append(value)


def check(root):
    pages = {p: Page(p) for p in root.rglob("*.html")}
    pending = [root / "index.html"]
    seen = set()
    while pending:
        source = pending.pop()
        if source in seen:
            continue
        seen.add(source)
        for link in set(pages[source].links):
            url = urlsplit(link)
            if url.scheme or url.netloc:
                continue
            dest = (source.parent / unquote(url.path)).resolve() if url.path else source
            assert dest.is_relative_to(root) and dest.is_file(), (source, link)
            if dest in pages:
                if url.fragment:
                    assert unquote(url.fragment) in pages[dest].ids, (source, link)
                pending.append(dest)
    assert not pages.keys() - seen, f"Unreachable pages: {pages.keys() - seen}"
    print(f"Validated local links and fragments across {len(seen)} HTML pages")


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    check(parser.parse_args().directory.resolve())
