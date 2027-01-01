"""Render the release PNG and prepare title-free GitHub Markdown."""
import argparse
import re
import struct
import subprocess
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = ROOT / "assets/release-banner.svg"
NOTES = ROOT / "docs/release-notes"
IMAGE = "release-banner.png"
ET.register_namespace("", "http://www.w3.org/2000/svg")
ET.register_namespace("xlink", "http://www.w3.org/1999/xlink")


def compose(tag, repository, notes):
    if not re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+(?:-[a-zA-Z0-9.-]+)?", tag):
        raise ValueError(f"Invalid release tag {tag}")
    svg = ET.parse(TEMPLATE)
    lead, accent = (svg.find(f".//*[@id='{key}']") for key in ("lead", "accent"))
    notes = notes.strip()
    if notes.startswith("<!-- banner:"):
        header, _, notes = notes.partition("\n")
        match = re.fullmatch(r"<!-- banner: ([^|]+) \| ([^|]+) -->", header)
        if not match or not all(line.strip() for line in match.groups()):
            raise ValueError("Expected <!-- banner: First line | Second line -->")
        lead.text, accent.text = (line.strip() for line in match.groups())
        notes = notes.strip()
    label = f"{lead.text} {accent.text}"
    if re.search(r"pasweave\s+" + re.escape(tag) + r"(?![\w.-])",
                 label + "\n" + notes, re.IGNORECASE):
        raise ValueError("Remove the release title from the banner and notes")
    svg.find(".//*[@id='title']").text = label
    alt = re.sub(r"([\\\[\]])", r"\\\1", label)
    url = f"https://github.com/{repository}/releases/download/{tag}/{IMAGE}"
    return svg, f"![{alt}]({url})\n\n{notes}\n"


def render(svg, output):
    source = output / "release-banner.svg"
    svg.write(source, encoding="utf-8")
    bounds = subprocess.check_output(["inkscape", str(source), "--query-all"], text=True)
    lines = set()
    for row in bounds.splitlines():
        key, *box = row.split(",")
        if key in ("lead", "accent"):
            lines.add(key)
            x, y, width, height = map(float, box)
            if x + width > 770 or y + height > 350:
                raise ValueError(f"Shorten the {key} line to fit the banner")
    if lines != {"lead", "accent"}:
        raise ValueError("Could not measure both banner lines")
    png = output / IMAGE
    subprocess.run(["inkscape", str(source), "--export-filename", str(png)], check=True)
    if struct.unpack(">II", png.read_bytes()[16:24]) != (1280, 400):
        raise ValueError("Expected a 1280 × 400 PNG")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", help="Defaults to the version in the CLI")
    parser.add_argument("--repo", default="ikelaiah/pasweave")
    parser.add_argument("--out", type=Path, default=ROOT / "build/release")
    args = parser.parse_args()
    version = (ROOT / "src/cli/PasWeave.Version.pas").read_text()
    tag = args.tag or "v" + re.search(r"PasWeaveVersion\s*=\s*'([^']+)'", version)[1]
    path = NOTES / f"RELEASE_NOTE_{tag}.md"
    notes = path.read_text(encoding="utf-8") if path.is_file() else ""
    svg, body = compose(tag, args.repo, notes)
    args.out.mkdir(parents=True, exist_ok=True)
    render(svg, args.out)
    (args.out / "notes.md").write_text(body, encoding="utf-8")


if __name__ == "__main__":
    main()
