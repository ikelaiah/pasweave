"""Exercise a generated scientific showcase using Python Playwright and Chromium."""

from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from shutil import which
import sys
from threading import Thread

from playwright.sync_api import expect, sync_playwright


class Handler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def check_target(page, selector):
    target = page.locator(selector)
    expect(target).to_be_in_viewport()
    top = target.bounding_box()["y"]
    header = page.locator(".site-header").bounding_box()
    assert top >= max(0, header["y"] + header["height"]) - 1, (selector, top, header)


def check_navigation(page, root, width):
    page.goto(root + "index.html")
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    page.keyboard.press("Tab")
    skip = page.locator(".skip-link")
    expect(skip).to_be_focused()
    foreground = skip.evaluate("node => getComputedStyle(node).color")
    skip.hover()
    expect(skip).to_have_css("color", foreground)
    if width <= 480:
        assert page.locator(".browse-card").first.bounding_box()["width"] >= width - 32

    page.goto(root + "symbols.html")
    angle = page.get_by_role("link", name="AngleBetween", exact=True)
    for owner in ("IRealFunction", "TRealFunction"):
        expect(page.get_by_role("link", name=f"{owner}.Evaluate", exact=True)).to_be_visible()
    box = angle.bounding_box()
    assert box["width"] >= 115 and box["height"] < 60, box
    page.locator('a[href="#symbol-a"]').click()
    check_target(page, "#symbol-a")
    page.goto(root + "symbols.html#types")
    expect(page.locator('a[href="#symbol-a"]')).to_be_hidden()
    expect(page.locator('a[href="#symbol-t"]')).to_be_visible()
    page.locator('input[value="routines"]').check()
    angle.click()
    check_target(page, "article:target")
    if width <= 760:
        assert page.locator("article:target .declaration").evaluate(
            "code => code.scrollWidth <= code.clientWidth"
        )
    page.locator('.page-navigator a[href="#types"]').click()
    check_target(page, "h2#types")

    page.keyboard.press("/")
    search = page.locator("[data-search-input]")
    expect(search).to_be_focused()
    search.fill("Normalize")
    panel = page.locator("[data-search-panel]")
    options = panel.locator("details")
    if width <= 960:
        assert not options.evaluate("node => node.open")
        options.locator("summary").click()
        panel.locator("[data-search-unit]").select_option(label="Scientific.Core")
        expect(options.locator("summary")).to_contain_text("(1)")
        options.locator("summary").click()
        search.focus()
    bounds = panel.bounding_box()
    assert bounds["x"] >= 0 and bounds["x"] + bounds["width"] <= width, bounds
    assert search.bounding_box()["width"] >= 180
    expect(page.locator(".search-result").first).to_be_in_viewport()
    expect(page.locator(".search-result").first).not_to_contain_text("$$")
    page.keyboard.press("ArrowDown")
    page.keyboard.press("Enter")
    expect(panel).to_be_hidden()
    expect(page.locator("article:target h3")).to_contain_text("Normalize")
    check_target(page, "article:target")
    expect(page.locator("article:target")).to_be_focused()
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")


def main(directory):
    if not (directory / "units/Scientific.Core.html").is_file():
        raise SystemExit("Pass the generated scientific showcase html directory.")
    handler = partial(Handler, directory=str(directory))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server, sync_playwright() as pw:
        Thread(target=server.serve_forever, daemon=True).start()
        root = f"http://127.0.0.1:{server.server_port}/"
        browser = pw.chromium.launch(executable_path=which("chromium"))
        try:
            for width in (320, 390, 600, 768, 1024, 1366):
                page = browser.new_page(viewport={"width": width, "height": 844})
                errors = []
                page.on("pageerror", lambda error: errors.append(error))
                check_navigation(page, root, width)
                assert not errors, errors
                page.close()
                print(f"Navigation passed at {width}px", flush=True)
        finally:
            browser.close()
            server.shutdown()


if __name__ == "__main__":
    main(Path(sys.argv[1] if len(sys.argv) > 1 else "build/scientific-api/html"))
