"""Measure offline search work on a generated BGRABitmap NoLCL or Lazarus LCLBase site."""

from argparse import ArgumentParser
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from shutil import which
from statistics import median
from playwright.sync_api import sync_playwright

parser = ArgumentParser(description=__doc__)
parser.add_argument("directory", type=Path)
parser.add_argument("--lcl", action="store_true")
args = parser.parse_args()
terms = (("TForm", "TControl", "TStringGrid") if args.lcl else
         ("NewBitmap", "TBGRABitmap.NewBitmap", "RebuildBitmap"))
handler = partial(SimpleHTTPRequestHandler, directory=str(args.directory.resolve()))
with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server, sync_playwright() as pw:
    Thread(target=server.serve_forever, daemon=True).start()
    browser = pw.chromium.launch(executable_path=which("google-chrome") or which("chromium"))
    for width in (320, 1366):
        page = browser.new_page(viewport={"width": width, "height": 844})
        unit = "Forms" if args.lcl else "BGRABitmap"
        page.goto(f"http://127.0.0.1:{server.server_port}/units/{unit}.html")
        page.context.set_offline(True)
        search = page.locator("[data-search-input]")
        search.focus()
        for term in (*terms, "absent_query"):
            samples = search.evaluate("""(el, term) => Array.from({length: 7}, () => {
              el.value = term;
              const start = performance.now();
              el.dispatchEvent(new Event('input'));
              document.querySelector('[data-search-panel]').getBoundingClientRect();
              return performance.now() - start;
            })""", term)
            count = page.locator(".search-result").count()
            print(width, term, count, "visible results, median input through layout",
                  round(median(samples), 1), "ms")
            assert (count == 0) == (term == "absent_query")
        page.close()
    browser.close()
    server.shutdown()
