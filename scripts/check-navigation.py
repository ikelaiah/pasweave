"""Exercise a generated scientific showcase using Python Playwright and Chromium."""

from argparse import ArgumentParser
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from shutil import copyfile, which
import subprocess
from tempfile import TemporaryDirectory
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


def check_fields(page, root):
    page.goto(root + "units/Scientific.Core.html#symbol-scientific-core-tvector2-75d9385235314a7d")
    links = page.locator("article:target .member-list li a")
    expect(links).to_have_text(["X: Double", "Y: Double"])
    for link in links.all():
        expect(link).to_be_in_viewport(ratio=1)
        assert link.bounding_box()["height"] >= 44
    links.first.click()
    expect(page.locator("article:target h3")).to_have_text("Scientific.Core.TVector2.X")
    check_target(page, "article:target")


def check_navigation(page, root, width):
    page.goto(root + "index.html")
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    expect(page.locator(".unit-link").first).to_be_in_viewport()
    expect(page.locator(".unit-list p").first).to_be_in_viewport()
    expect(page.locator(".unit-list p").first).to_contain_text("numerical methods")
    page.keyboard.press("Tab")
    skip = page.locator(".skip-link")
    expect(skip).to_be_focused()
    foreground = skip.evaluate("node => getComputedStyle(node).color")
    skip.hover()
    expect(skip).to_have_css("color", foreground)
    if width <= 480:
        assert page.locator(".browse-card").first.bounding_box()["width"] >= width - 32

    check_fields(page, root)
    page.goto(root + "units/Scientific.Analysis.html#symbol-scientific-analysis-newtonstep-06f8729a1729c0f4")
    links = page.locator("article:target .declaration a")
    expect(links).to_have_text(["IRealFunction", "IRealFunction"])
    links.first.press("Enter")
    expect(page.locator("article:target h3")).to_have_text("Scientific.Core.IRealFunction")
    expect(page.locator("article:target")).to_be_focused()
    check_target(page, "article:target")
    page.go_back()
    expect(page.locator("article:target h3")).to_have_text("Scientific.Analysis.NewtonStep")
    page.goto(root + "symbols.html")
    query = page.get_by_label("Filter symbols", exact=True)
    query.fill("scientific.core.angle")
    expect(page.locator("[data-symbol-entry]:visible")).to_have_count(1)
    expect(page.locator("[data-symbol-status]")).to_have_text("1 symbol")
    page.locator('input[value="routines"]').uncheck()
    expect(page.locator("[data-symbol-status]")).to_contain_text("No matches")
    page.locator('input[value="routines"]').check()
    query.press("Escape")
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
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
    search.press("ArrowDown")
    page.keyboard.press("Escape")
    expect(search).to_be_focused()
    expect(page.locator("[data-search-panel]")).to_be_hidden()
    search.press("Escape")
    expect(search).to_be_focused()
    expect(search).to_have_value("Normalize")
    search.press("ArrowDown")
    expect(page.locator(".search-result").first).to_be_focused()
    page.keyboard.press("Escape")
    search.fill("Normaliz")
    search.fill("Normalize")
    panel = page.locator("[data-search-panel]")
    options = panel.locator("details")
    assert not options.evaluate("node => node.open")
    if width <= 960:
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


def check_topics(page, root):
    page.goto(root + "index.html")
    search = page.locator("[data-search-input]")
    results = page.locator(".search-result")
    search.fill("takes:Double returns:TDoubleArray")
    expect(results).to_have_count(1)
    expect(results.first).to_contain_text("Softmax")
    search.fill("takes:TDoubleArray returns:Double")
    expect(results).to_have_count(0)
    search.fill("TDoubleArray")
    results.first.click()
    users = page.locator("article:target .signature-users")
    users.locator("summary").click()
    expect(users.locator("a")).to_have_count(1)
    users.locator("a").click()
    expect(page.locator("article:target h3")).to_contain_text("Softmax")
    page.goto(root + "index.html")
    search.fill("AngleBetween")
    expect(results).to_have_count(1)
    assert "#symbol-" in results.first.get_attribute("href")
    search.fill("zero vector")
    for name in ("AngleBetween", "Normalize"):
        expect(results.filter(has_text=name)).to_have_count(1)
    for query in ("perpendicular vectors", "1.5708", "quarter turn"):
        search.fill(query)
        expect(results).to_have_count(1)
        expect(results.first).to_contain_text("Scientific.Core.AngleBetween")
        expect(results.first.locator("mark").first).to_contain_text(query.split()[0], ignore_case=True)
        assert "#note-" in results.first.get_attribute("href")
    expect(results.first.locator("mark")).to_have_text("quarter turn")
    search.press("ArrowDown")
    page.keyboard.press("Enter")
    heading = page.locator(".prose h4:target")
    expect(heading).to_be_focused()
    check_target(page, ".prose h4:target")
    expect(heading).to_contain_text("Example")
    example = page.locator("article:has(h4:target) pre").last
    expect(example).to_be_in_viewport()
    assert example.evaluate("pre => pre.scrollWidth <= pre.clientWidth")
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    page.reload()
    check_target(page, ".prose h4:target")
    page.go_back()
    expect(page).to_have_url(root + "index.html")


def check_example(browser, root):
    for touch in (True, False):
        page = browser.new_page(viewport={"width": 390 if touch else 1366, "height": 844},
                                has_touch=touch, color_scheme="dark" if touch else "light")
        if touch:
            page.add_init_script("Object.defineProperty(navigator, 'clipboard', {value: undefined})")
        else:
            page.context.grant_permissions(["clipboard-read", "clipboard-write"])
        page.goto(root)
        page.keyboard.press("/")
        page.keyboard.type("AngleBetween")
        page.keyboard.press("ArrowDown")
        page.keyboard.press("Enter")
        article = page.locator("article:target")
        expect(article.locator("h3")).to_contain_text("AngleBetween")
        expect(article).to_contain_text("a zero vector has no direction")
        button = article.get_by_role("button", name="Copy example")
        if touch:
            button.tap()
            expect(article.get_by_text("Selected for copying")).to_be_visible()
            copied = page.evaluate("getSelection().toString()")
        else:
            button.press("Enter")
            expect(article.get_by_text("Copied", exact=True)).to_be_visible()
            copied = page.evaluate("navigator.clipboard.readText()")
        assert copied.strip() == "WriteLn(AngleBetween(Vector2(1, 0), Vector2(0, 1)):0:4);"
        assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
        page.close()
    page = browser.new_page(java_script_enabled=False, viewport={"width": 390, "height": 844})
    page.goto(root)
    expect(page.locator(".unit-link")).to_have_count(2)
    page.locator(".unit-link", has_text="Scientific.Core").click()
    expect(page.locator(".prose pre").first).to_contain_text("AngleBetween")
    check_fields(page, root)
    page.close()


def check_directory(browser, work):
    repo = Path(__file__).resolve().parents[1]
    for namespace in ["Travel", "Maps"]:
        for number in range(12):
            name = f"{namespace}.Item{number}"
            (work / f"{name}.pas").write_text(f"unit {name}; interface implementation end.")
    xml = work / "import.xml"
    xml.write_text("""<fpdoc-descriptions><package name="Travel"><module name="Travel.Item1">
      <element name="Distance"><short>Old distance API</short></element>
      <element name="Speed"><short>Old speed API</short></element>
    </module></package></fpdoc-descriptions>""")
    subprocess.run([repo / "build/bin/pasweave", "build", work, "--output", work / "out",
                    "--author-report", f"--fpdoc={xml}"], check=True)
    handler = partial(Handler, directory=str(work / "out"))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            for width in [320, 1280]:
                page = browser.new_page(viewport={"width": width, "height": 800})
                root = f"http://127.0.0.1:{server.server_port}/"
                page.goto(root + "author-report.html")
                page.locator("#imports input").fill("Distance")
                expect(page.locator("#imports details:visible")).to_have_count(1)
                page.locator("#filter").fill("Maps.Item11")
                expect(page.locator("summary.row:visible")).to_have_count(1)
                expect(page.locator("#imports details:visible")).to_have_count(1)
                page.locator("#imports summary:visible").press("Enter")
                expect(page.locator("#imports details[open]")).to_have_count(1)
                assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
                page.goto(root + "html/")
                scope = page.get_by_label("Unit namespace")
                scope.select_option("Travel")
                expect(page.locator(".unit-list li:visible")).to_have_count(12)
                field = page.locator("[data-unit-filter] input")
                field.fill("item11")
                expect(page.locator(".unit-list li:visible a")).to_have_text(["Travel.Item11"])
                field.fill("absent")
                expect(page.locator("[data-unit-count]")).to_contain_text("No matching")
                field.press("Escape")
                expect(page.locator(".unit-list li:visible")).to_have_count(24)
                assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
                page.close()
        finally:
            server.shutdown()


def check_pasdoc(browser, work):
    repo = Path(__file__).resolve().parents[1]
    subprocess.run([repo / "build/bin/pasweave", "build", repo / "tests/fixtures/pasdoc",
                    "--compat=pasdoc", "--author-report", "--output", work], check=True)
    with ThreadingHTTPServer(("127.0.0.1", 0), partial(Handler, directory=str(work))) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        root = f"http://127.0.0.1:{server.server_port}/"
        try:
            for width, scheme in ((320, "dark"), (1280, "light")):
                page = browser.new_page(viewport={"width": width, "height": 800},
                                        color_scheme=scheme, java_script_enabled=False)
                page.goto(root + "author-report.html")
                expect(page.locator("#pasdoc")).to_be_visible()
                assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
                page.goto(root + "html/units/Travel.html")
                expect(page.locator(".parameter-type")).to_have_text("Double")
                assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
                link = page.get_by_role("link", name="kilometres", exact=True)
                link.focus()
                page.keyboard.press("Enter")
                expect(page.locator("article:target h3")).to_contain_text("TDistance")
                page.close()
        finally:
            server.shutdown()


def check_author_report(browser, work, offline):
    repo = Path(__file__).resolve().parents[1]
    source = work / "src"
    source.mkdir()
    probe = source / "ScaleProbe.pas"
    original = (repo / "tests/fixtures/feedback/ScaleProbe.pas").read_text(encoding="utf-8")
    probe.write_text(original, encoding="utf-8")
    members = (repo / "tests/fixtures/members/MemberProbe.pas").read_text(encoding="utf-8")
    members = members.replace("@param Value Value to write.", "", 1).replace(
        "procedure Secret;", "procedure Secret(Hidden: Integer);")
    (source / "MemberProbe.pas").write_text(members, encoding="utf-8")
    command = [repo / "build/bin/pasweave", "build", source, "--output"]
    subprocess.run([*command, work / "base"], check=True, stdout=subprocess.DEVNULL)
    probe.write_text(original.replace("Factor: Integer", "Factor, Offset: Integer"), encoding="utf-8")
    out = work / "out"
    subprocess.run([*command, out, "--author-report", "--baseline", work / "base/diagnostics.json",
                    "--repository-url=https://github.com/example/repo",
                    "--source-link-template=blob/main/{path}#L{line}"],
                   check=True, stdout=subprocess.DEVNULL)
    handler = partial(Handler, directory=str(out))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/author-report.html"
        for width, js in [(320, True), (1280, True), (390, False)]:
            page = browser.new_page(viewport={"width": width, "height": 844}, has_touch=True,
                                    java_script_enabled=js, offline=offline,
                                    color_scheme="dark" if width in (320, 768) else "light")
            page.goto((out / "author-report.html").as_uri() if offline else url)
            expect(page.locator(".priority pre")).to_have_text("@param Offset <describe Offset>")
            expect(page.locator(".priority .location a")).to_have_attribute(
                "href", "https://github.com/example/repo/blob/main/ScaleProbe.pas#L10")
            field = page.get_by_role("searchbox")
            if js:
                field.fill("unmatched")
                expect(page.locator("details:visible")).to_have_count(0)
                expect(page.locator("#matches")).to_contain_text("Clear the filter")
                field.fill("MEMber")
                expect(page.locator("details:visible")).to_have_count(1)
                field.fill("")
            else:
                expect(field).to_have_count(0)
            row = page.locator("summary").first
            if width == 320:
                row.tap()
            else:
                row.press("Enter")
            expect(page.locator("details[open]")).to_have_count(1)
            expect(page.locator("h3").filter(has_text="Secret")).to_have_count(1)
            expect(page.locator("h3 a").filter(has_text="Secret")).to_have_count(0)
            if width == 1280:
                page.evaluate("document.body.style.zoom = '200%'")
            assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
            page.get_by_role("link", name="MemberProbe.TWriter.Put").click()
            expect(page.locator(":target")).to_contain_text("Integer")
            page.close()
        server.shutdown()


def check_comment_review(browser, work, offline):
    repo = Path(__file__).resolve().parents[1]
    source = repo / "tests/fixtures/audit/FieldNotes.pas"
    subprocess.run([repo / "build/bin/pasweave", "build", source, "--output", work,
                    "--author-report"], check=True, stdout=subprocess.DEVNULL)
    with ThreadingHTTPServer(("127.0.0.1", 0), partial(Handler, directory=str(work))) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/author-report.html"
        for width in (320, 1280):
            page = browser.new_page(viewport={"width": width, "height": 844}, has_touch=True,
                                    java_script_enabled=False, offline=offline)
            page.goto((work / "author-report.html").as_uri() if offline else url)
            review = page.get_by_role("region", name="Comments to review")
            expect(review.locator("summary")).to_have_count(3)
            row = review.locator("summary").filter(has_text="Blank line")
            if width == 320:
                row.tap()
            else:
                row.press("Enter")
            expect(review.get_by_text("FieldNotes.pas:13")).to_be_visible()
            assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
            review.get_by_role("link", name="FieldNotes.ResetPoint").click()
            expect(page.locator(":target")).to_contain_text("ResetPoint")
            page.close()
        server.shutdown()


def check_members(browser, work):
    repo = Path(__file__).resolve().parents[1]
    source = work / "src"
    source.mkdir()
    for path in [repo / "tests/fixtures/members/MemberProbe.pas",
                 repo / "tests/fixtures/topics/Lessons.pas",
                 *(repo / "examples/documented-api").glob("*.pas")]:
        copyfile(path, source / path.name)
    methods = "".join(f"procedure Method{i}(const VeryLongArgumentName: string);\n"
                      for i in range(100))
    (source / "Many.pas").write_text(
        "unit Many; {$mode objfpc} interface uses MemberProbe; type\n"
        + "{ " + "Long introduction. " * 20 + "}\n"
        + "TMany = class(TLogWriter)\n" + methods + "end; implementation end.",
        encoding="utf-8")
    command = [repo / "build/bin/pasweave", "build", source, "--output", work / "out"]
    subprocess.run(command, check=True, stdout=subprocess.DEVNULL)
    handler = partial(Handler, directory=str(work / "out/html"))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        root = f"http://127.0.0.1:{server.server_port}/"
        for width in (320, 375, 768, 1366):
            page = browser.new_page(viewport={"width": width, "height": 844},
                                    color_scheme="dark" if width in (320, 768) else "light")
            page.goto(root)
            search = page.locator("[data-search-input]")
            results = page.locator(".search-result")
            guides = page.locator(".guide-list a")
            expect(guides).to_have_count(2)
            assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
            guides.filter(has_text="Measure a turn").click()
            expect(page.locator(":target")).to_contain_text("Measure a turn")
            page.goto(root)
            search.fill("TMany.Method")
            more = page.get_by_role("button", name="Show more results")
            expect(results).to_have_count(24)
            results.last.press("ArrowDown")
            expect(more).to_be_focused()
            more.press("ArrowUp")
            expect(results.last).to_be_focused()
            more.press("Enter")
            expect(results).to_have_count(48)
            expect(results.nth(24)).to_be_focused()
            for count in (72, 96, 100):
                more.click()
                expect(results).to_have_count(count)
            expect(more).to_have_count(0)
            assert len(set(results.evaluate_all("links => links.map(l => l.href)"))) == 100
            search.fill("unlikely_missing_name")
            expect(more).to_have_count(0)
            expect(page.locator("[data-search-status]")).to_contain_text("shorter name")
            page.locator("[data-search-options]").evaluate("el => el.open = true")
            page.locator("[data-search-unit]").select_option("Lessons")
            search.fill("TLogWriter.Put")
            expect(results).to_have_count(0)
            page.get_by_role("button", name="Clear filters").click()
            expect(search).to_be_focused()
            expect(results).to_have_count(3)
            search.fill("TLogWriter.Put Boolean")
            expect(results).to_have_count(1)
            expect(results.locator("code mark")).to_have_text("Boolean")
            expect(results.locator("strong bdi wbr").first).to_be_attached()
            if width <= 600:
                expect(results.locator("strong bdi")).to_have_css("display", "block")
            assert results.first.evaluate("el => el.scrollWidth <= el.clientWidth")
            search.fill("onerror")
            expect(results).to_have_count(1)
            expect(results.locator("img")).to_have_count(0)
            expect(results).to_contain_text("<img src=x")
            search.fill("Unicode angles")
            results.first.click()
            expect(page.locator("h2:target")).to_contain_text("Café Ω")
            check_target(page, "h2:target")
            page.goto(root)
            search.fill("TLogWriter.Put")
            expect(results).to_have_count(3)
            expect(results.locator("small").filter(has_text="Declared by")).to_have_count(3)
            assert len({link.get_attribute("href") for link in results.all()}) == 3
            search.fill("TNamedGreeter.GreetingFor")
            expect(results).to_have_count(1)
            expect(results).to_contain_text("gsFriendly")
            expect(results).to_contain_text("Declared by Demo.Core.TGreeter")
            search.press("ArrowDown")
            expect(results.first).to_be_focused()
            expect(results.first).to_have_css("outline-style", "solid")
            page.keyboard.press("Enter")
            expect(page.locator("article:target h3")).to_have_text("Demo.Core.TGreeter.GreetingFor")
            expect(page.locator("article:target")).to_be_focused()
            check_target(page, "article:target")
            signature = page.locator("article:target .declaration")
            expect(signature.locator("a")).to_have_text(["TGreetingStyle", "gsFriendly"])
            assert signature.evaluate("node => node.scrollWidth <= node.clientWidth")
            signature.locator("a").last.press("Enter")
            value = page.locator(".enum-values li:target")
            expect(value).to_be_focused()
            expect(value).to_contain_text("one exclamation mark")
            check_target(page, ".enum-values li:target")
            for query in ("gsExcited", "TGreetingStyle.gsExcited", "gsFriendly"):
                search.fill(query)
                expect(results.first.locator("strong")).to_have_text(
                    "Demo.Core.TGreetingStyle." + query.split(".")[-1])
            search.fill("gsExcited")
            results.first.click()
            expect(value).to_contain_text("two exclamation marks")
            assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
            page.locator("[data-search-input]").fill("Put Boolean")
            results.first.click()
            expect(page.locator("article:target .declaration")).to_contain_text("Value: Boolean")
            page.goto(root + "units/Many.html")
            expect(page.locator(".member-list li")).to_have_count(105)
            rail = page.locator(".unit-outline")
            assert rail.evaluate("d => d.open") == (width >= 1000)
            if width < 1000:
                rail.locator("summary").click()
            links = rail.locator("a")
            expect(links).to_have_count(40)
            rail.get_by_role("button").click()
            expect(links).to_have_count(80)
            expect(links.nth(40)).to_be_focused()
            field = rail.get_by_role("searchbox")
            field.fill("not-in-the-unit")
            expect(rail.get_by_role("status")).to_contain_text("No matches")
            field.press("Escape")
            expect(links).to_have_count(40)
            field.fill("method99")
            expect(links).to_have_count(1)
            field.press("ArrowDown")
            expect(links.first).to_be_focused()
            links.first.press("Enter")
            expect(page.locator("article:target h3")).to_contain_text("Method99")
            check_target(page, "article:target")
            if width >= 1000:
                expect(rail).to_be_in_viewport()
                expect(links.first).to_have_attribute("aria-current", "location")
            else:
                assert not rail.evaluate("d => d.open")
            for label in ("Jump to members", "Jump to inherited methods"):
                page.get_by_role("link", name=label, exact=True).click()
                check_target(page, ":target")
            assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
            page.close()
        # A 1366 x 850 display at 200% browser zoom has a 683 x 425 CSS viewport.
        page = browser.new_page(java_script_enabled=False, has_touch=True,
                                viewport={"width": 683, "height": 425}, device_scale_factor=2)
        page.goto(root)
        page.locator(".lesson-links a").last.tap()
        expect(page.locator("#unit-sections:target")).to_be_in_viewport()
        page.locator(".page-navigator a", has_text="Measuring angles").last.tap()
        expect(page.locator("h2:target")).to_contain_text("Measuring angles")
        expect(page.locator("h2:target + p")).to_contain_text("Another approach")
        page.goto(root + "units/Demo.Services.html")
        assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
        page.locator(".member-list a", has_text="GreetingFor").tap()
        expect(page.locator("article:target h3")).to_have_text("Demo.Core.TGreeter.GreetingFor")
        page.locator("article:target .declaration a", has_text="TGreetingStyle").tap()
        expect(page.locator("article:target h3")).to_have_text("Demo.Core.TGreetingStyle")
        page.close()
        server.shutdown()

    # A cached run preserves inherited links. Removing the base must invalidate them.
    cached = subprocess.run(command, check=True, capture_output=True, text=True)
    assert "[up-to-date]" in cached.stdout
    (source / "MemberProbe.pas").unlink()
    subprocess.run(command, check=True, stdout=subprocess.DEVNULL)
    for output in ("html/units/Many.html", "markdown/units/Many.md", "html/assets/search-index.js"):
        assert "TFileWriter" not in (work / "out" / output).read_text(encoding="utf-8")


def check_accessibility(browser, root):
    def luminance(color):
        rgb = [n / 255 for n in bytes.fromhex(color.strip().lstrip("#"))]
        linear = [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in rgb]
        return sum(c * w for c, w in zip(linear, (.2126, .7152, .0722)))

    page = browser.new_page(reduced_motion="reduce")
    page.goto(root)
    toolbar = page.get_by_role("toolbar", name="Unit dependency diagram controls")
    toolbar.get_by_role("button", name="Zoom in").click()
    diagram = page.locator("[data-dependency-diagram]")
    assert diagram.get_attribute("data-diagram-scale") == "125"
    diagram.evaluate("el => el.scrollBy = opts => el.dataset.behavior = opts.behavior")
    diagram.press("ArrowRight")
    assert diagram.get_attribute("data-behavior") == "auto"
    page.goto(root + "units/Scientific.Core.html")
    page.locator("[data-math-display] math").first.wait_for(state="attached")
    for scheme in ("light", "dark"):
        colors = page.evaluate("""scheme => {
            document.documentElement.dataset.theme = scheme;
            const style = getComputedStyle(document.documentElement);
            return ["bg", "surface", "text", "muted", "accent"].map(
                name => style.getPropertyValue("--" + name));
        }""", scheme)
        for bg in colors[:2]:
            for fg in colors[2:]:
                low, high = sorted(map(luminance, (fg, bg)))
                assert (high + .05) / (low + .05) >= 4.5, (scheme, fg, bg)
    page.close()

    page = browser.new_page(java_script_enabled=False)
    page.goto(root)
    assert page.locator("[data-dependency-fallback] a").first.is_visible()
    page.goto(root + "units/Scientific.Core.html")
    assert "bmatrix" in page.locator("[data-math-display]").first.inner_text()
    page.close()


def main(directory, offline):
    if not (directory / "units/Scientific.Core.html").is_file():
        raise SystemExit("Pass the generated scientific showcase html directory.")
    handler = partial(Handler, directory=str(directory))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server, sync_playwright() as pw:
        Thread(target=server.serve_forever, daemon=True).start()
        root = f"http://127.0.0.1:{server.server_port}/"
        browser = pw.chromium.launch(executable_path=which("google-chrome") or which("chromium"))
        try:
            if offline:
                page = browser.new_page(offline=True, viewport={"width": 390, "height": 844})
                check_topics(page, directory.resolve().as_uri() + "/")
                page.close()
                print("Offline search from disk passed", flush=True)
            with TemporaryDirectory() as work:
                check_directory(browser, Path(work))
            with TemporaryDirectory() as work:
                check_pasdoc(browser, Path(work))
            with TemporaryDirectory() as work:
                check_author_report(browser, Path(work), offline)
            print("Author report filtering, touch, keyboard and script-free links passed", flush=True)
            with TemporaryDirectory() as work:
                check_comment_review(browser, Path(work), offline)
            with TemporaryDirectory() as work:
                check_members(browser, Path(work))
            print("Inherited search, overloads and 100-member navigation passed", flush=True)
            # 1280 x 900 at 200% zoom has a 640 x 450 CSS viewport.
            zoom = browser.new_page(viewport={"width": 640, "height": 450}, device_scale_factor=2)
            check_topics(zoom, root)
            zoom.close()
            check_accessibility(browser, root)
            check_example(browser, root)
            print("Copy, touch and script-free navigation passed", flush=True)
            for width in (320, 390, 600, 768, 1024, 1366):
                page = browser.new_page(viewport={"width": width, "height": 844})
                errors = []
                page.on("pageerror", lambda error: errors.append(error))
                check_navigation(page, root, width)
                check_topics(page, root)
                assert not errors, errors
                page.close()
                print(f"Navigation passed at {width}px", flush=True)
        finally:
            browser.close()
            server.shutdown()


if __name__ == "__main__":
    parser = ArgumentParser()
    parser.add_argument("directory", type=Path, nargs="?", default=Path("build/scientific-api/html"))
    parser.add_argument("--offline", action="store_true", help="Also open the showcase directly from disk")
    args = parser.parse_args()
    main(args.directory, args.offline)
