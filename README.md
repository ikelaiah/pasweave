![PasWeave — Documentation, woven from Pascal source](assets/pasweave-banner.svg)

# 🧶 PasWeave

[![License: MIT](https://img.shields.io/badge/license-MIT-22c55e)](LICENSE)
[![Free Pascal](https://img.shields.io/badge/Free%20Pascal-3.2.2%2B-14b8a6)](docs/parser-integration.md)
[![Lazarus](https://img.shields.io/badge/Lazarus-.lpi%20%7C%20.lpk-7c3aed)](docs/lazarus-projects.md)
[![Windows](https://img.shields.io/badge/platform-Windows%20x86--64-2563eb)](docs/releasing.md)
[![Version](https://img.shields.io/badge/version-0.22.0-635bff)](CHANGELOG.md)
[![Runtime dependencies: none](https://img.shields.io/badge/runtime%20dependencies-none-10b981)](https://github.com/ikelaiah/pasweave/releases)
[![Tests](https://img.shields.io/github/actions/workflow/status/ikelaiah/pasweave/pages.yml?branch=main&label=tests)](https://github.com/ikelaiah/pasweave/actions/workflows/pages.yml)
[![Documentation](https://img.shields.io/badge/docs-live-0ea5e9)](https://ikelaiah.github.io/pasweave/)
[![Status: stable](https://img.shields.io/badge/status-stable-15803d)](ROADMAP.md)

Modern API documentation for Free Pascal and Lazarus projects.

PasWeave turns Pascal source into searchable, offline HTML documentation,
linked Markdown, and structured JSON. Write your explanations and examples
in Pascal comments, then generate all three formats in one command.

Open a unit and use **Symbols in this unit** to filter its declarations by
name or type. On a wide screen the list stays beside the code as you scroll.
On a phone, open the list, pick a declaration and it closes automatically.
[See how to navigate the HTML reference](docs/html-renderer.md#unit-and-on-page-navigation).

Try searching for `quarter turn` in the [scientific showcase](https://ikelaiah.github.io/pasweave/).
The result opens the worked example under `AngleBetween`. Add a
[heading to a Pascal comment](docs/documentation-comments.md#write-a-lesson)
to give your own examples a shareable link.

Create [tutorials and examples](docs/docsprout.md#feature-tutorials-and-examples-from-pascal) directly in Pascal comments for both HTML and Markdown.
Check complete programs in trusted comments with `pasweave build src --check-examples`.
[Publish versioned docs and compare API models](docs/versioned-api.md) with `pasweave diff`.
[Link other packages](docs/package-references.md) with `--reference` and filter large unit directories by namespace.

**Zero runtime dependencies:** the portable Windows release is a single
executable with everything PasWeave needs to generate documentation, including
the assets for offline browsing—no installer, Free Pascal runtime, Lazarus,
network connection, or registry changes.

[View the live showcase](https://ikelaiah.github.io/pasweave/) ·
[Download for Windows or Linux](https://github.com/ikelaiah/pasweave/releases) ·
[Read the v0.22.0 release notes](docs/release-notes/RELEASE_NOTE_v0.22.0.md)

**This development branch targets Free Pascal and Lazarus projects.**
PasWeave focuses on `{$mode objfpc}` unit interfaces.
Check the [tested platforms and projects](docs/compatibility.md) and
[scope and limitations](#scope-and-limitations) for your toolchain.

Choose a starting point:

- **Generate your first site:** follow the [quick start](#quick-start), then
  build the [small documented example](examples/documented-api/README.md).
- **Upgrade an existing site** with the [migration guide](docs/upgrading.md)
  and [versioned JSON contracts](docs/contracts.md).
- **Configure a real project:** start with a
  [working configuration](docs/project-configuration.md#start-with-a-working-example).
- **Learn or contribute:** follow one declaration through the
  [code walkthrough](docs/code-walkthrough.md), then use the
  [contributor workflow](CONTRIBUTING.md).

<a id="quick-start"></a>

## 🚀 Quick start

With PasWeave installed, run these commands from a trusted project root.

~~~text
pasweave init
pasweave build
pasweave serve
~~~

Open [the local preview](http://127.0.0.1:8080/) and edit a Pascal comment.
See [project setup](docs/project-configuration.md#initialize-and-preview) for input selection and preview settings.


Run one of these commands from your project directory. Replace `src` or
`MyPackage.lpk` with your own source folder or package filename.
On Windows, use `.\pasweave.exe` when the executable is in the current folder.

| Task | Command | Open next |
|---|---|---|
| Document a source folder | `pasweave build src` | `build/docs/html/index.html` |
| Read a Lazarus package | `pasweave build MyPackage.lpk` | `build/docs/html/index.html` |
| Publish with DocSprout | `pasweave build src --markdown-target=docsprout` | Stage `build/docs/markdown/` in the [manual](docs/docsprout.md) |

If units are missing, try `--recursive` on directories. If descriptions
are missing, run `pasweave inspect src --verbose`. When the default build
detects an excluded `///` comment above an API declaration, it suggests an
[inspection command for your input](docs/authoring-feedback.md#review-excluded-comments).
For a missing Lazarus dependency,
[locate the required package](docs/compatibility.md#understand-the-result).

**Before publishing**, check the exit code and any extra files listed
under **Review before publishing**. Documentation warnings can pass the
default build. Add `--author-report` to review them by unit or
`--fail-on=warning` to make them fail the build.

Coming from [PasDoc](docs/from-pasdoc.md) or [FPDoc](docs/from-fpdoc.md)?
Try `pasweave build src --fpdoc=xml --author-report` to review merged descriptions.
Run `pasweave inspect src --recursive` to find existing tags. Try
`pasweave build src --recursive --compat=pasdoc --author-report` to preview
conversions and locate tags that need review.

> **Upgrading from v0.8.2** — PasWeave now reads `{ ... }` and `(* ... *)`
> by default. Pass `--doc-comments=slash` to keep the old `///` behaviour.
> Run `pasweave inspect src --verbose` to review which comments could appear
> in your documentation before you publish.

**Prerequisites:** none for the portable Windows release. To compile from
source you need Free Pascal 3.2.2+, `fcl-passrc`, `fcl-json`, and `make`
(see [building from source](docs/building-from-source.md)).

**Option A — Windows (no install):** download portable `pasweave.exe` from
the [GitHub Releases page](https://github.com/ikelaiah/pasweave/releases),
place it anywhere, and run:

~~~powershell
.\pasweave.exe build path\to\project --output docs
~~~

**Option B — Linux x86-64 archive**

Download the archive and matching checksum from the same release. Before
publication, both files are also available from the linux-x86_64 CI artifact.

~~~bash
sha256sum --check pasweave-linux-x86_64.tar.gz.sha256
tar -xzf pasweave-linux-x86_64.tar.gz
./pasweave-linux-x86_64/pasweave build path/to/project --output docs
~~~

Keep the assets folder next to the executable. To build and smoke-test the
archive on Linux x86-64, run `make`, then `python3 scripts/package-linux.py`
with Python 3.12 or later. The script verifies all bundled files and runs
the onboarding and preview checks in a temporary installation.

**Option C — Build from source**

~~~bash
make
./build/bin/pasweave build path/to/project --output docs
~~~

Open `docs/html/index.html` in a browser or read `docs/markdown/index.md`.
Both paths appear after each build, including unchanged rebuilds. The HTML
works offline. For nested sources, add `--recursive`.

Publishing a manual with [DocSprout](docs/docsprout.md)? Run
`pasweave build src --output build/api --markdown-target=docsprout`.
Copy the generated Markdown alongside your tutorials and keep your own layout.

PasWeave accepts a Pascal unit, a directory of `.pas` and `.pp` units, a
Lazarus project (`.lpi`), or a Lazarus package (`.lpk`).

New to PasWeave? Start with the [documented API example](examples/documented-api/README.md)
(8 of 8 symbols documented with Pascal blocks), then explore the
[scientific showcase](examples/scientific-api/README.md) (28 symbols,
equations, diagrams). Building on another platform? See
[building from source](docs/building-from-source.md).

## 🔎 See what it produces

The [live PasWeave showcase](https://ikelaiah.github.io/pasweave/) is generated
from the checked-in scientific example. It documents 28 public API symbols and
renders its equations without a network connection.

Try opening `TVector2` and following the `X` or `Y` field link. For a
cross-unit example, open [`TNamedGreeter`](examples/documented-api/sample-output/markdown/units/Demo.Services.md).
Its own members come first, followed by `GreetingFor` under **Inherited
from Demo.Core.TGreeter**. Search for `TNamedGreeter.GreetingFor` in the
generated greeting site to reach the same declaration. Follow
[`TGreetingStyle`](examples/documented-api/sample-output/markdown/units/Demo.Core.md#symbol-demo-core-tgreetingstyle-10cc0ecc6a6635c8)
to compare values, or select `gsFriendly` to read about the default.
HTML links appear in the declaration and Markdown links appear below it.

For smaller examples, browse:

- the [documented API example](examples/documented-api/README.md), with 8 of
  8 public symbols documented;
- its checked-in [Markdown output](examples/documented-api/sample-output/markdown/index.md);
- the [scientific API example](examples/scientific-api/README.md), including
  dependency and type-relationship diagrams.

Each build can produce:

- a responsive, searchable static HTML site with a generated symbol index
  and a System / Light / Dark reader theme control;
- linked Markdown pages for repositories and other documentation systems;
- a deterministic JSON source model;
- machine-readable diagnostics for CI.

See [generated output](docs/generated-output.md) for the directory layout,
format details, schema notes, and exit codes.

<a id="why-pasweave"></a>

## ✨ Why PasWeave?

- 🧩 **Free Pascal and Lazarus aware.** Read units directly or import project,
  package, build-mode, path, define, and target settings from `.lpi` and
  `.lpk` files.
- 📦 **Zero runtime dependencies.** The portable Windows executable bundles
  search, diagrams, KaTeX, styles, and fonts for completely offline use.
- 🔎 **Easy to discover and navigate.** A symbol index, searchable unit
  switching, on-page category links, stable overload-aware anchors, source
  links, dependency diagrams, and class/interface relationships connect the
  API.
- 🎨 **Comfortable reader themes.** Readers pick System, Light, or Dark; their
  choice is remembered offline and follows them through `file://`. Projects can
  add restrained branding tokens for colors, typography, and a local mark.
- ✅ **Useful while authoring.** Find undocumented symbols, broken references,
  malformed directives, and coverage regressions before publishing.
- ⚡ **Fast on repeated builds.** Incremental builds skip unchanged parse and
  render work by default; pass `--clean` to force a full rebuild.
- ⚙️ **Automation friendly.** Deterministic Markdown and JSON make diffs and CI
  checks predictable.

## 📚 Document an API

Place a standalone block immediately above the declaration. Braces work well
for a short summary. Use a longer block for examples and parameter details.

~~~pascal
{ Returns the number of items in the queue. }
function Count: Integer;

(*
  Returns the square of an integer.

  ### Example

  ```pascal
  WriteLn(Square(5));  // 25
  ```

  @param X Value to multiply by itself.
  @returns The product of `X` and `X`.
*)
function Square(X: Integer): Integer;
~~~

For an existing project, review the comments before publishing.

~~~text
pasweave inspect src --audit
pasweave build src --output docs
~~~

The [read-only audit](docs/authoring-feedback.md#check-what-the-build-will-include)
checks coverage and references and points out possible excluded notes. Add
`--author-report` to the build for a local HTML review.

Both block styles are enabled by default. Section labels, disabled code, and
internal notes directly above declarations can be published too. Use ordinary
`//` for internal notes or separate them from the declaration with a blank line.
Choose `--doc-comments=all` for a project that also uses `///`.

See [documentation comments](docs/documentation-comments.md) for the
inspection report, association rules, and structured directives.

## 🧭 Common workflows

> Copy-paste note: commands below are single-line so they work in both
> PowerShell and bash. On Windows use `.\pasweave.exe` (or
> `build\bin\pasweave.exe` from source); on Linux use `./build/bin/pasweave`.

### Discover a nested source tree

Enable recursive discovery explicitly and exclude trees outside the public API:

~~~text
pasweave build src --recursive --exclude=generated/** --exclude=tests --exclude=vendor/**
~~~

`--include` and `--exclude` are repeatable, case-insensitive globs relative
to the source directory. Exclusions take precedence. See
[source discovery](docs/source-discovery.md) for matching and safety rules.

### Match a configured compiler target

Pass the source paths, defines, and target selected by the project build:

~~~text
pasweave build src --recursive --unit-path=packages/core/src --include-path=include --define=USE_FAST_MATH --target-os=linux --target-cpu=aarch64
~~~

Paths and defines are repeatable. Explicit target settings replace host
defaults. See [compiler-aware parsing](docs/compiler-aware-parsing.md) for
precedence, supported values, diagnostics, and limitations.

### Read a Lazarus project or package

From a BGRABitmap checkout, run
`pasweave build bgrabitmap/bgrabitmappack4nolcl.lpk`.
See the [compatibility guide](docs/compatibility.md) for tested revisions
and expected results. For a project with local dependencies, try

~~~text
pasweave build path/to/Application.lpi --build-mode=Release --package-path=path/to/local-packages --output docs
~~~

Command-line compiler options override imported values. See the
[Lazarus project and package guide](docs/lazarus-projects.md) for supported XML
elements, package discovery, and diagnostics.

### Link documentation back to source

Configure the repository origin and a repository-relative line template:

~~~text
pasweave build src --repository-url=https://github.com/example/project "--source-link-template=blob/main/{path}#L{line}"
~~~

See [navigation and source traceability](docs/navigation-and-source-traceability.md)
for template validation and normalization.

### Brand the generated site

Set a local project mark, two accent colors, and the body font:

~~~text
pasweave build src --project-mark=ACME --theme-accent=#7c3aed --theme-accent-2=#0e7490 --theme-font="Avenir Next"
~~~

Defaults reproduce the built-in light and dark schemes; invalid values are
rejected before any output is written. See [the HTML renderer guide](docs/html-renderer.md)
for the reader theme control and branding contract.

### Find the next documentation fix

```sh
pasweave build src --recursive --output build/docs --author-report
```

Open `build/docs/author-report.html` to find the declaration and suggested
edit. The report stays outside the HTML and Markdown folders you publish.
The terminal shows the first three warning groups. Add `--verbose` for all
details.

To review only what changed, save `diagnostics.json` from a trusted base
build in a separate directory. Add `--baseline=build/base/diagnostics.json`
to compare and `--fail-on=new-warning` to block new or uncertain warnings.
See the [worked example](docs/authoring-feedback.md#compare-a-change-with-a-trusted-build).

### Enforce documentation coverage in CI

Require a coverage percentage and promote warnings to failures:

~~~text
pasweave build src --min-documentation-coverage=90 --fail-on=warning
~~~

The default is `--fail-on=error`, so authoring warnings do not block local
rendering. See [authoring feedback and reference integrity](docs/authoring-feedback.md)
for diagnostic codes and coverage rules.

### Rebuild quickly with incremental caching

Repeated builds skip unchanged parse and render work automatically. A matching
run prints `[up-to-date]`; force a full rebuild with `--clean`:

~~~text
pasweave build src --output docs --clean
~~~

PasWeave writes a deterministic `manifest.json` and only ever removes files it
created before. See [safe incremental builds](docs/incremental-builds.md) for
the cache key, invalidation rules, and interruption recovery.

### Reproduce a build from a committed configuration

Commit one `pasweave.json` and rebuild with a single flag; explicit
command-line values still override it:

~~~text
pasweave build --config=pasweave.json
pasweave build --config=pasweave.json --project-name "Nightly API"
~~~

See [project configuration](docs/project-configuration.md) for the schema,
precedence rules, path validation, and the effective configuration recorded in
`api-model.json`.

## 📖 Documentation

Every guide is indexed in [docs/README.md](docs/README.md). Start with
[documentation comments](docs/documentation-comments.md) and
[generated output](docs/generated-output.md); follow task links from there.

| Guide | What it covers |
|---|---|
| [Documentation index](docs/README.md) | Grouped links to every guide, ADR, and release note |
| [Project configuration](docs/project-configuration.md) | One committed `pasweave.json`, precedence, and reproducibility |
| [Documentation comments](docs/documentation-comments.md) | Comment forms, association, and directives |
| [Generated output](docs/generated-output.md) | HTML, Markdown, JSON, diagnostics, and exit codes |
| [Publish with DocSprout](docs/docsprout.md) | Combine generated API Markdown and handwritten guides in a searchable site |
| [Source discovery](docs/source-discovery.md) | Recursion, include/exclude globs, and safety |
| [Compiler-aware parsing](docs/compiler-aware-parsing.md) | Paths, defines, targets, and precedence |
| [Lazarus projects and packages](docs/lazarus-projects.md) | `.lpi`, `.lpk`, build modes, and packages |
| [Authoring feedback](docs/authoring-feedback.md) | References, coverage, diagnostics, and CI |
| [Navigation and source links](docs/navigation-and-source-traceability.md) | Anchors, routes, symbol index, themes, and repository links |
| [HTML renderer](docs/html-renderer.md) | Offline rendering, search, themes, branding, safety, and diagrams |
| [Incremental builds](docs/incremental-builds.md) | Fingerprints, `manifest.json`, `--clean`, and stale-output safety |
| [Building from source](docs/building-from-source.md) | Requirements, compilation, tests, and release builds |
| [Parser integration](docs/parser-integration.md) | `fcl-passrc` adapter details |
| [Real-project validation](docs/mathlib-fp-validation.md) | `mathlib-fp` corpus results and determinism evidence |
| [Release procedure](docs/releasing.md) | Versioning, validation gates, and publishing |
| [Windows CI troubleshooting](docs/windows-ci-troubleshooting.md) | Runner, path, and tooling fixes |
| [Architecture decisions](docs/decisions/0001-model-driven-authoring-validation.md) | Why validation lives in the model (ADR-0001) |

## ⌨️ Commands

| Command | Description |
|---|---|
| `pasweave build <input> --output docs` | Generate HTML, Markdown, JSON, and diagnostics |
| `pasweave build --help` | Show all build options |
| `pasweave --version` | Print version |
| `make` | Compile `build/bin/pasweave` from source |
| `make test` | Compile and run the CLI and FPC test suites |
| `make test-cli` | Run only the compiled-CLI contract suite |
| `.\scripts\build-portable-windows.ps1` | Build portable Windows `dist\pasweave.exe` + checksum |
| `pwsh -File scripts\check-docs-links.ps1` | Verify relative documentation links |

## 🧱 Architecture

```text
src/cli/          Command-line pipeline (pasweave build)
src/parser/       fcl-passrc adapter, comments, Lazarus, compiler options
src/model/        Renderer-independent documentation model + JSON
src/validation/   Authoring diagnostics and coverage gates
src/render/       HTML, Markdown, links, shared helpers, offline assets
src/diagnostics/  Stable diagnostic codes and severities
src/incremental/  Fingerprints, manifest.json, atomic writes
src/support/      Shared filesystem helpers (PasWeave.FS)
tests/            Fixtures, shared assertions, CLI + focused regression suites
examples/         Minimal documented-api first, rich scientific-api second
```

Design rules: reuse `fcl-passrc` (no second parser), keep parser types out
of the model, keep renderers model-driven, keep shared model helpers in one
place (`PasWeave.Render.Support`), prefer explicit unresolved data over
guessed links. See [ADR-0001](docs/decisions/0001-model-driven-authoring-validation.md),
[ADR-0002](docs/decisions/0002-repository-relative-source-links.md), and
[ADR-0003](docs/decisions/0003-golden-output-and-cli-tests.md).

For the reading order, object ownership, and where to make changes, see the
[code walkthrough](docs/code-walkthrough.md).

Supported platforms: portable releases target Windows x86-64 (see
[download integrity](#-download-integrity)). Source builds are compiled and
tested with FPC 3.2.2 on Windows and Ubuntu; the full fixture suite and the CLI
suite run on both hosts in CI. Broader compiler-version and platform coverage
is tracked in [the v0.9.x roadmap](ROADMAP.md).

## 🆘 Troubleshooting

- `manifest.json is unreadable or invalid; rebuilding from scratch` — cached
  state was corrupt; the rebuild is the fix, no action needed.
- No output / wrong units — check `--recursive`, `--include`/`--exclude`
  precedence in [source discovery](docs/source-discovery.md).
- Missing Lazarus units — check `--package-path` and build-mode selection in
  [Lazarus projects](docs/lazarus-projects.md).
- CI failures on warnings/coverage — see
  [authoring feedback](docs/authoring-feedback.md) (`--fail-on`, `--min-documentation-coverage`).
- Windows runner issues — see
  [Windows CI troubleshooting](docs/windows-ci-troubleshooting.md).

<a id="scope-and-limitations"></a>

## 🛎️ Scope and limitations

PasWeave targets Free Pascal and `{$mode objfpc}` first. Delphi-compatible
syntax is accepted where it works naturally through FPC's `fcl-passrc`
parser; PasWeave does not maintain a separate Pascal parser.

Current limitations include:

- KaTeX supports a focused TeX subset, and Markdown conversion intentionally
  supports a focused Markdown subset;
- Lazarus package discovery requires local `.lpk` files except for name-only external FCL references.
- type relationships resolve only within the current unit and its interface
  dependencies, and implementation bodies are not analysed;
- brace and parenthesis comment modes cannot reliably distinguish API prose
  from section labels or commented-out code;
- unit paths resolve source `.pas` and `.pp` files, not compiled `.ppu`
  files, and do not recurse;
- explicit OS and CPU values are validated independently, but every possible
  pair is not necessarily a real FPC code-generation target;
- source links require both a repository URL and a source-link template,
  supplied through configuration or command-line options;
- reader theme persistence depends on browser storage; when storage is
  rejected or unavailable the site safely follows the system scheme;
- unusual FPC syntax and every possible symbol kind are not yet covered by
  fixtures.

The parser-to-site pipeline has also been tested against all 50 source units in
the latest [`mathlib-fp`](https://github.com/ikelaiah/mathlib-fp): 2,978 symbols
were produced with zero errors, every generated unit page passed the v0.5.1
navigation audit, and the symbol index and reader themes passed the v0.5.2
discovery audit. Read the
[validation report](docs/mathlib-fp-validation.md) for the tested revision,
determinism result, responsive browser evidence, and comment-syntax findings.

PasWeave is not a fork of PasDoc or FPDoc. It explores a Free Pascal-first
workflow centred on Markdown, structured output, and modern static
documentation, while recognizing those projects' substantial contributions to
the Pascal ecosystem.

## 🤝 Contribute

Build from the repository root with Free Pascal 3.2.2 or newer and the FCL
packages installed. The source tree includes the [pinned parser](THIRD_PARTY_NOTICES.md)
used to read modern Lazarus declarations.

~~~text
make
make test
~~~

Run tests from the repository root so fixtures resolve. See
[CONTRIBUTING.md](CONTRIBUTING.md) for the full workflow, test rules, golden
output policy, and how to add a CLI option; see
[building from source](docs/building-from-source.md) for direct FPC and
portable Windows build commands.

How to help: bug reports with a minimal `.pas` reproducer, focused pull
requests (one logical change + fixtures + docs), and real-world parser
fixtures. Update the affected guides and changelog with behavior changes;
update version metadata when preparing a release. Keep unrelated golden
output byte-identical. The quality bar
for every milestone is defined in the [roadmap](ROADMAP.md).

The project history is in the [changelog](CHANGELOG.md); planned work and
acceptance evidence are in the [roadmap](ROADMAP.md).

## 👨‍💻 Download integrity

Each Windows release includes `pasweave.exe.sha256`:

~~~powershell
Get-FileHash .\pasweave.exe -Algorithm SHA256
~~~

Pre-release executables are not code-signed, so Windows may show a SmartScreen
warning. Download only from the PasWeave release page and compare the SHA-256
value before running the executable.

## 📄 License

PasWeave is released under the [MIT License](LICENSE). Bundled third-party
components retain their own licenses; see
[third-party notices](THIRD_PARTY_NOTICES.md).

## 🙏 Acknowledgments

- [Free Pascal Dev Team](https://www.freepascal.org/) for the Free Pascal compiler
- [Lazarus IDE Team](https://www.lazarus-ide.org/) for such an amazing IDE
- The helpful folks on various online communities:
    - [Unofficial Free Pascal Discord server](https://discord.com/channels/570025060312547359/570091337173696513)
    - [Free Pascal & Lazarus forum](https://forum.lazarus.freepascal.org/index.php)
    - [Tweaking4All Delphi, Lazarus, Free Pascal forum](https://www.tweaking4all.com/forum/delphi-lazarus-free-pascal/)
    - [Laz Planet - Blogspot](https://lazplanet.blogspot.com/) / [Laz Planet - GitLab](https://lazplanet.gitlab.io/)
    - [Delphi Basics](https://www.delphibasics.co.uk/index.html)
- Everyone who has helped make this project better
