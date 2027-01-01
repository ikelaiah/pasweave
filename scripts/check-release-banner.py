"""Exercise the release artwork without publishing or making network requests."""
from pathlib import Path
import runpy
from tempfile import TemporaryDirectory

renderer = runpy.run_path(str(Path(__file__).with_name("release-banner.py")))
compose, render = renderer["compose"], renderer["render"]
tag, repo = "v1.2.3-rc.1", "example/pasweave"
url = f"https://github.com/{repo}/releases/download/{tag}/release-banner.png"

with TemporaryDirectory() as tmp:
    svg, empty = compose(tag, repo, "")
    assert empty.strip() == f"![Pascal to HTML & Markdown]({url})"
    render(svg, Path(tmp))
    svg, custom = compose(tag, repo, "<!-- banner: Café & API | A < B -->\n\n- More examples.")
    assert custom == f"![Café & API A < B]({url})\n\n- More examples.\n"
    render(svg, Path(tmp))
    assert compose(tag, repo, "A change.")[1].endswith("\n\nA change.\n")
    for invalid in [f"# PasWeave {tag}", f"<!-- banner: PasWeave | {tag} -->",
                    "<!-- banner: one line -->", "<!-- banner: Too wide " + "W"*40 + " | B -->"]:
        try:
            render(compose(tag, repo, invalid)[0], Path(tmp))
        except ValueError:
            continue
        raise AssertionError(invalid)
print("Release artwork, fallback notes, overflow and title checks passed")
