# Changelog

All notable changes to PasWeave are recorded in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### v0.22.0

- Check the selected comment styles, indexed descriptions and reference diagnostics with `inspect --audit`.
- Find possible notes in the local author report and follow links to nearby declarations and source lines.

### v0.21.0

- Resolve Lazarus FPMake dependencies as external references and parse nested generics in LazUtils.
- Reduce HTML escaping allocations and sort the symbol index after collecting declarations.
- Compare generated pages against pinned Lazarus and FCL-DB source manifests.

### v0.20.0

- Browse units and declarations with a responsive symbol outline and a redesigned HTML reference.

### v0.19.0

- Verify Linux x86-64 archives and Windows binaries before release, improve keyboard focus and limit preview data exposure.

### v0.18.0

- Link qualified @see references across packages and filter unit directories by namespace.

### v0.17.0

- Build versioned sites and compare public declarations in HTML and Markdown.

### v0.16.0

- Check complete Pascal examples with the host Free Pascal compiler on request.

### v0.15.0

- Merge FPDoc descriptions with source comments and review conflicts in the author report.

## [0.14.0] - 2027-01-01

### Added

- Inspect existing PasDoc markup and preview common tags with `--compat=pasdoc`. Review preserved tags in the author report and follow inline references in HTML, Markdown and DocSprout.

## [0.13.0] - 2027-01-01

### Added

- Feature tutorials and examples from Pascal documentation headings on the HTML and Markdown homepages. DocSprout links use its native heading IDs.

## [0.12.0] - 2027-01-01

### Added

- Combine `takes:` and `returns:` filters in offline HTML search. Expand **Used by** to navigate from a type to the declarations that reference it.

## [0.11.0] - 2027-01-01

### Added

- Run `pasweave init` in a project, then `pasweave build` or `pasweave serve` to preview changes locally.

## [0.10.2] - 2027-01-01

### Changed

- Index source lines and symbol IDs, reuse unit search filters and format the
  API model one unit at a time. Rebuilds preserve byte-identical pages.
- Report build stage timings with `--verbose`. Inspection flags possible
  trailing comments without publishing them.
- Browse additional search matches in batches of 24 using touch or keyboard.

### Fixed

- Identify the omitted Pascal unit when a parse error points into an include.

## [0.10.1] - 2027-01-01

### Fixed

- Show inspection guidance when the default build excludes adjacent slash
  comments on partially documented APIs, including on cache hits.
- Flag existing excluded comments in parameter advice and the local author
  report before suggesting new documentation.
- Keep method names separate from their qualified context on phones and
  show keyboard focus within the search panel.

## [0.10.0] - 2026-12-31

This stable release consolidates RC1 through RC3. The first build after
upgrading refreshes the cache. Version 1 configurations remain supported.

### Added

- Publish JSON schemas for configuration, API models, diagnostics and
  manifests alongside upgrade instructions and PasDoc and FPDoc guides.
- Report extra pages before the build outcome and summarize missing
  parameter documentation before individual suggestions.
- Highlight matching parameter types in overload searches and clear
  filters while keeping the search query.

### Fixed

- Validate the manifest inventory and file checksums before cache reuse,
  including embedded Windows assets. Preserve edited obsolete pages.
- Reserve temporary files exclusively and reject linked output paths.
- Reject trailing data after a configuration object.

## [0.10.0-rc.3] - 2026-12-31

### Fixed

- Rebuild when the cache inventory is incomplete or inconsistent.
- Reserve temporary files exclusively for generated pages and copied assets.
- Show extra files before reporting a passing build.

### Added

- Exercise all three pinned projects in Windows and Linux CI and check
  keyboard focus, zoom-equivalent layouts and large-library search.

## [0.10.0-rc.2] - 2026-12-31

### Added

- Report the build outcome and missing parameter total before detailed advice.
- Identify extra unit pages and inactive reports on fresh and cached builds.
- Highlight matching parameter types and clear filters without clearing search.
- Add migration guides for PasDoc and FPDoc and validate showcase links.

### Fixed

- Guard generated directories, temporary files and cleanup against linked paths.
- Preserve active paths on Windows when unit filename casing changes.

## [0.10.0-rc.1] - 2026-12-31

### Added

- Publish version 1 JSON schemas and an upgrade guide for saved links,
  warning baselines and DocSprout manuals.
- Check upgrade fixtures on both platforms and test reduced motion, diagram
  controls, math fallbacks and contrast in the browser.

### Fixed

- Check SHA-256 before reusing generated files or removing stale outputs.
- Reject trailing data after the project configuration object.

## [0.9.6] - 2026-12-31

### Added

- Read numbered Lazarus XML entries, report external FCL dependencies
  and show effective input settings in `build` and `inspect`.
- Test the pinned BGRABitmap NoLCL package and fixed-target output
  on Windows and Linux.

### Fixed

- Resolve sibling interface dependencies and preserve local include notes
  for Lazarus inputs. Invalidate cached builds when these files change.
- Preserve UTF-8 comments through Windows text conversions.
- Buffer large diagnostic lists, symbol indexes and member sections.

## [0.9.5] - 2026-12-31

### Added

- Group authoring warnings by declaration and show suggested edits in
  the selected Pascal comment style. Use `--verbose` for all occurrences.
- Compare against a trusted `diagnostics.json` with `--baseline`. Use
  `--fail-on=new-warning` to flag new warnings and uncertain overloads in CI.
- Open the optional offline `--author-report` to review affected declarations
  by unit, follow source links and check missing descriptions separately.

### Fixed

- Show actionable warnings on cache hits and refresh comparisons when
  only the saved baseline changes.

## [0.9.4] - 2026-12-31

### Added

- Find examples by searching headings, prose and inline code throughout
  published notes. Open the matching section from a highlighted excerpt.
- Browse unit lessons from the index and **On this page**. Link directly
  to headings in HTML, GitHub Markdown and DocSprout manuals.

### Fixed

- Wrap long Pascal examples on phones while keeping copied source intact.
- Keep fenced code and display math out of search previews and avoid
  cutting multibyte characters at the old summary limit.

## [0.9.3] - 2026-12-31

### Added

- Follow named parameter types, result types and enum defaults in HTML.
  GitHub and DocSprout Markdown list the destinations beneath the code.
- Document enum values in Pascal comments and find them by short or
  qualified name. Each value has a stable HTML and GitHub Markdown anchor.
- Expose nested `enumValues` and resolved `signatureReferences` in JSON.

### Fixed

- Prefer breaks after dots in qualified HTML headings on small screens.

## [0.9.2] - 2026-12-31

### Added

- Browse linked signatures on records, classes and interfaces in HTML and
  both Markdown targets. Inherited methods appear by declaring type, nearest
  first. Verified overrides link to their base declaration.
- Search by inherited name or parameter type. Distinguish overloads in
  results and the Symbols Index.

### Fixed

- Classify type-owned overloads as methods and retain their original links.
- Show a compact type header alongside visible members so a populated
  record no longer looks empty.

## [0.9.1] - 2026-12-30

### Added

- Export DocSprout Markdown with `--markdown-target=docsprout`. Keep the
  default GitHub anchors and standalone HTML URLs.
- Suggest recursive discovery when matching nested sources exist. Report
  documented API totals, omitted sources and both entry pages on cache hits
  as well as full builds.
- Show unit introductions before categories and diagrams. Filter larger
  unit lists and copy Pascal examples in HTML.

### Changed

- Remove absolute source roots from reader pages. Shorten absolute path
  options in the JSON configuration while keeping full inputs in the cache key.
- Link detailed Markdown diagnostics from the index and keep failures visible.

## [0.9.0] - 2026-12-30

### Changed

- **Breaking default change.** Standalone `{ ... }` and `(* ... *)` comments
  directly above declarations now supply documentation. A configuration
  without `comments` inherits this change. Use `--doc-comments=slash` or
  `"comments": "slash"` to keep the previous `///` behaviour. Review internal
  notes and section labels before publishing.
- Migrate PasWeave's public API and both examples to Pascal blocks. Add
  a worked `AngleBetween` example to the scientific showcase.

### Added

- `pasweave inspect` reviews comment styles and flags possible section
  headings, disabled declarations and unit license headers without writing
  documentation. Use `--verbose` for every candidate location.

### Fixed

- Preserve a standalone documentation group immediately below a declaration
  with a trailing comment. Keep a closing TeX brace on a `///` line inside
  the line comment when all styles are enabled.

## [0.8.2] - 2026-12-30

### Fixed

- Preserve paragraph breaks and literal directives inside fenced examples
  across documentation comment styles. Nest HTML headings under the enclosing
  unit or symbol and remove leading blank lines from code blocks.
- Keep names, declarations, and search results readable on phones. Prevent
  sticky headers and open search panels from covering jump destinations.
- Distinguish same-named members by type, hide filtered letter links and
  omit empty Browse API categories. Keep display math out of search previews.

### Tests

- Added comment preservation fixtures and a Chromium navigation check for
  the scientific showcase at six viewport widths.

## [0.8.1] - 2026-09-28

### Changed

- Split build-option resolution from the build pipeline, with explicit
  ownership of each build attempt's project, manifest, and Lazarus settings.
  `RunBuild` now shows the command flow without embedding the parser and
  renderer work.

### Fixed

- A positional source now overrides `source` from `pasweave.json`, regardless
  of argument order; two positional sources remain an input error.
- Configuration keys with incorrect capitalization now fail explicitly
  instead of being accepted and ignored. Integer fields reject fractional
  and overflowing values instead of rounding or truncating them.

### Documentation

- Added a contributor code walkthrough with the build flow, ownership rules,
  change locations, and test guidance.
- Added a runnable starter configuration, separated directory and Lazarus
  examples, and clarified glob roots, path restrictions, and CLI precedence.

## [0.8.0] - 2026-09-19

### Added

- Versioned `pasweave.json` project configuration (`--config`) covering
  source, output, comment styles, visibility, project title and branding,
  repository/source-link settings, discovery, compiler settings, and coverage
  thresholds. Relative paths resolve from the configuration directory and
  cannot escape it; unknown keys, wrong types, unsupported versions, and
  invalid values are rejected with input errors (exit code 2).
- `--visibility=public|all` selects whether private declarations are
  documented, and `--no-recursive` disables recursion inherited from a
  configuration.
- The effective configuration is recorded in `api-model.json`
  (`configuration`, `configurationSource`) and the configuration file is part
  of the incremental build fingerprint.

### Documentation

- Added the [project configuration](docs/project-configuration.md) guide and
  linked it from the README and documentation index.

## [0.7.0] - 2026-09-19

### Added

- End-to-end CLI test suite (`tests/test_cli.pas`, `make test-cli`) that runs
  the compiled executable and checks option parsing, exit codes, incremental
  parity, manifest recovery, coverage policy, and source-link configuration.
- Shared test support unit (`tests/PasWeave.TestSupport.pas`) with one
  assertion entry point, named test cases, fixture finders, and golden
  comparison helpers.
- Documentation link checker (`scripts/check-docs-links.ps1`) wired into CI.
- `CONTRIBUTING.md`, a pull request template, and a bug-report issue template
  with a minimal reproducer prompt.
- Grouped documentation index at `docs/README.md`.
- ADR-0003 records the golden-output and compiled-CLI verification strategy.
- Focused regression fixtures: separate-token Lazarus `-T`/`-P` targets,
  manifest hardening cases, and `PW407`/`PW409`/`PW410` model diagnostics.

### Changed

- Extracted the duplicated model-derived render helpers (ordering,
  renderability, anchors, indexed counts, diagnostic locations, kind sets)
  into `PasWeave.Render.Support`; HTML, Markdown, and validation now share one
  definition.
- Split the monolithic test program into named feature cases that report the
  behavior under test and continue after a failure.
- Documentation navigation, the architecture tree, and the command table now
  cover the CLI suite, the link check, and the decisions index.
- Decomposed the largest source units into focused units with their public
  APIs preserved and no output changes: HTML diagrams
  (`Render.HTML.Diagrams`), stylesheet and scripts (`Render.HTML.CSS`,
  `Render.HTML.Scripts`), output writes/ledger/manifest (`PasWeave.Output`),
  and the fcl-passrc element-to-symbol conversion (`FPCAdapter.Symbols`).
  Renderers and the model no longer link the parser or compiler layers.
- Extracted the shared Lazarus configuration helpers (XML access, path and
  macro expansion, custom-option parsing) into `PasWeave.Lazarus.Support`;
  `PasWeave.Lazarus` now focuses on project and package graph assembly.
- Split the CLI build pipeline into named `ParseCommandLine`, `ExecuteBuild`,
  and `RenderAndReport` phases, leaving `RunBuild` as a short orchestrator
  with one owner for option objects and build state.
- Added a leaf `PasWeave.FS` unit for shared path and file helpers; discovery,
  Lazarus, and output code now share one definition of path normalization,
  source-file detection, readability, symlink checks, and whole-file reads.
  Directory walkers remain specialized where their pruning and filtering
  semantics differ.
- Replaced the repeated `--name` / `--name=value` option branches with a
  shared `MatchValueOption` helper, roughly halving `ParseCommandLine` and
  centralizing separated-versus-equals value handling.
- Every Pascal source now declares `{$mode objfpc}{$H+}{$J+}` explicitly.

### Fixed

- Documentation links are now an allow-list: only `http:`, `https:`,
  `mailto:`, fragment, and relative targets become links. Control characters
  are stripped before the scheme check, closing the `java<TAB>script:` bypass
  in generated pages.
- Output replacement is atomic on Windows through `MoveFileEx`; a failed write
  no longer deletes the previous output, and temporary files are cleaned up on
  failure.
- A missing source path is reported as a clean input error (exit code 2)
  instead of an internal error, and the CLI now accepts `--output=DIR`.
- Renderer-side theme tokens are validated before interpolation, so a
  programmatically built model cannot inject CSS through accent or font
  values.
- Unit names are sanitized before becoming output file names, preventing path
  traversal and Windows device-name collisions.
- Symbol identifiers lowercase ASCII only, so generated IDs do not depend on
  the host code page.
- Hardened incremental manifest path handling against unsafe and
  stale-output paths, including absolute paths, drive-letter paths,
  backslash paths, `..` traversal segments, and paths resolving outside
  the output root.
- Fail-closed validation for malformed manifest entries: unreadable,
  non-object, undersized, negative-size, or unsafe-path entries now
  discard the manifest and rebuild from scratch.
- Safer stale-output resolution and deletion: superseded outputs are
  removed only after their manifest-relative path is validated to stay
  inside the output root.
- Initialized the CLI `Project` reference before the build pipeline so a
  failed parse cannot free an uninitialized reference.
- Robust output-ledger entry parsing using guarded separators and
  `TryStrToInt64`, including rejection of negative sizes and
  separator-less entries.
- Removed an unused `Project` read after free in the navigation suite and
  bounded parent-symbol walks against malformed cyclic models.

### Documentation

- Improved README onboarding for portable Windows versus source builds,
  with prerequisites and a suggested learning order.
- Corrected the release-note link to
  `docs/release-notes/RELEASE_NOTE_v0.6.0.md`.
- Improved command copy/paste portability across PowerShell and bash.
- Expanded command, architecture, guide, support, and troubleshooting
  navigation in the README.
- Added a clearer learning progression between the documented-api and
  scientific-api examples, with per-OS commands.
- Corrected the example expected documentation counts to the reported
  index totals (8 of 8 and 28 of 28 public API symbols documented).
- Updated the roadmap to show v0.6.0 shipped and v0.7.0 being prepared.
- Moved per-release and per-PR notes into `docs/release-notes/` and
  `docs/pr-notes/`, and fixed every relative link in the repository.
- Removed stale documentation that still described Lazarus `.lpi`/`.lpk`
  inputs as unsupported and refreshed the `mathlib-fp` audit totals.
- Corrected the sample-output regeneration commands so they reproduce the
  checked-in snapshots.
- Added XMLDoc comments across the public API of the parser, CLI, model,
  comments, compiler options, and the HTML and Markdown renderers.

## [0.6.0] - 2026-08-17

### Added

- Safe incremental builds that detect unchanged inputs and skip redundant
  parse and render work. An input fingerprint hashes the PasWeave version,
  every build-affecting option, the content of every reached source, include,
  project, and package file, and the vendored KaTeX and Mermaid assets.
- A deterministic `manifest.json` at the output root recording every generated
  page and asset (path, SHA-256, size) plus the input fingerprint and build
  summary counts.
- Ownership-based stale-output removal: superseded pages and assets are deleted
  only when the prior manifest proves PasWeave created them, never by extension
  or wildcard, so user files such as `.nojekyll` are preserved.
- Atomic output writes (temp file plus rename) with `manifest.json` written
  last, so an interrupted build never publishes a mixed old/new site as
  successful output and the next run repairs it.
- An explicit `--clean` flag to force a full rebuild; clean and incremental
  results are byte-for-byte identical.
- Recoverable corrupted-cache handling: an unreadable, malformed, or
  schema-incompatible `manifest.json` produces a warning and a clean rebuild
  instead of a fatal error.
- `--verbose` elapsed-time and peak-heap reporting, plus a self-contained
  SHA-256 implementation used for the fingerprint and manifest.

### Changed

- Renderers, JSON writers, and third-party asset copies now write output
  atomically through a shared path that also feeds the manifest.
- Version metadata and portable-build defaults now report v0.6.0.

### Validation

- The complete FPC 3.2.2 suite passes, including new focused incremental
  fixtures covering SHA-256 vectors, fingerprint determinism and invalidation,
  manifest determinism, interrupted-build detection, stale-output removal with
  unowned-file preservation, and clean-versus-incremental byte parity.
- Two independent clean builds produce identical trees, and an unchanged
  second run reports `[up-to-date]` while a changed source or option rebuilds.

## [0.5.6] - 2026-08-15

### Changed

- Corrected symbol-index terminology so the generated copy no longer implies
  that symbol names can only begin with A–Z. The hero, Browse API description,
  and Symbols Index card now say "symbol index"; the symbols page introduction
  describes symbols "indexed by name and grouped into navigable sections"; and
  the section-navigation accessible label reads "Symbol index sections".
  Symbols beginning with `_`, digits, or other non-letter characters remain
  valid and are grouped under the `#` section. No routes, anchors, filters,
  sorting, or grouping behavior changed.
- Version metadata and portable-build defaults now report v0.5.6.

### Validation

- The complete FPC 3.2.2 suite, CLI build, deterministic example goldens, and
  direct-file/default-`///` workflows pass.
- Focused tests pin the revised copy and prove that a symbol beginning with an
  underscore appears in the index, is grouped under the `#` section, and keeps
  a working stable link.

## [0.5.5] - 2026-08-15

### Changed

- Rephrased the project-index hero copy to "Browse the API using the A–Z
  symbol index, explore individual units, or search the complete public API
  reference." The en dash is preserved as `&#8211;` in generated HTML.
- Version metadata and portable-build defaults now report v0.5.5.

### Compatibility

- No routes, anchors, schema, themes, or branding tokens changed; only the
  hero paragraph text on the project index.

### Validation

- The complete FPC 3.2.2 suite, CLI build, deterministic example goldens, and
  direct-file/default-`///` workflows pass.
- A focused test pins the new hero copy, and both examples' golden index
  pages were regenerated.

## [0.5.4] - 2026-08-15

### Changed

- Renamed the project-index **Parsed symbols** card to **Parsed declarations**;
  it still counts every model declaration, including unit declarations and
  private symbols.
- **Public API symbols** now counts exactly the renderable non-unit API
  population that the A–Z symbol index lists (unit declarations excluded),
  so the units count stays separate and the totals no longer disagree.
- Documentation coverage on the project index and in the Markdown index now
  uses that same indexed population for both numerator and denominator, and
  the per-unit **API symbols / Documented** rows exclude the unit declaration
  itself.
- The Markdown index "Generated from N units and M symbols" line now says
  "declarations" to match the HTML card.
- Version metadata and portable-build defaults now report v0.5.4.

### Compatibility

- The `symbols.html` route, stable symbol anchors, category filters, deep
  links, reader themes, and branding tokens are unchanged.
- The model-level CI coverage metric behind `--min-documentation-coverage`
  (`PW411`) still counts every renderable symbol, so CI thresholds keep their
  documented meaning; only the rendered index totals changed.
- Example counts in the documented (8 of 8) and scientific (28 of 28)
  showcases and their goldens were updated.

### Validation

- The complete FPC 3.2.2 suite, CLI build, deterministic example goldens, and
  direct-file/default-`///` workflows pass.
- Focused tests pin the new card labels and confirm the public total and
  coverage population match the A–Z index.

## [0.5.3] - 2026-08-15

### Changed

- Renamed the visible symbol-index label from **Symbols A–Z** to the more
  professional **Symbols Index** in the page header, the `symbols.html`
  heading and breadcrumb, and the project-index Browse API card. The "A–Z"
  phrase remains in descriptive copy such as the Browse API card text and the
  page description.
- Version metadata and portable-build defaults now report v0.5.3.

### Compatibility

- The `symbols.html` route, stable symbol anchors, category deep links, and
  the search-index schema are unchanged; only the visible label text changed.
- All other v0.5.2 output contracts remain intact.

### Validation

- The complete FPC 3.2.2 suite, CLI build, deterministic example goldens, and
  direct-file/default-`///` workflows pass.
- Focused tests pin the new **Symbols Index** label in the header and page
  heading, and both examples' golden output was regenerated.

## [0.5.2] - 2026-08-15

### Added

- A generated A–Z symbol index page (`symbols.html`) derived entirely from the
  documentation model, with stable links, letter sections, and keyboard-usable
  category filters for types, routines, members, constants, and variables.
- A persistent **Symbols A–Z** destination in the header of every generated
  page, plus a **Browse API** section on the project index that reports symbol
  totals by category.
- A keyboard-accessible reader theme control with `System`, `Light`, and `Dark`
  choices. `System` remains the default and follows `prefers-color-scheme`;
  an explicit choice is remembered through local storage when available and
  falls back safely when storage is rejected, including under `file://`.
- A dependency-free inline bootstrap that applies the selected scheme before
  visible page rendering, with native controls, KaTeX, Mermaid diagrams, focus
  states, and contrast synchronized through shared CSS tokens.
- Build-time project branding through validated `--project-mark`,
  `--theme-accent`, `--theme-accent-2`, and `--theme-font` options that feed a
  small set of colors, typography, and a local project mark into the generated
  site and model JSON.

### Changed

- The project index now leads with project summary, then **Browse API**, the
  units table, architecture diagrams, and diagnostics last.
- The stylesheet derives its dark-mode accent variants deterministically from
  the configured tokens; the default colors are unchanged.
- Checked-in documented and scientific HTML examples now include the symbol
  index, header navigation, and theme control.
- Version metadata and portable-build defaults now report v0.5.2.

### Compatibility

- Existing `units/<UnitName>.html` routes, overload-aware symbol anchors, the
  project index role, diagram scope, source links, and search-index schema
  remain unchanged.
- With JavaScript disabled, the unit list, A–Z symbol index, category links,
  and diagram text fallbacks remain ordinary HTML, and the site follows the
  system color scheme when the interactive preference control is unavailable.
- Reader-facing named-theme galleries, arbitrary script injection, and remote
  theme assets remain out of scope.

### Validation

- The complete FPC 3.2.2 suite, CLI build, deterministic example goldens, and
  direct-file/default-`///` workflows pass.
- Headless Chrome runs over the generated index, unit page, and 2,657-entry
  `mathlib-fp` symbol index report clean consoles, applied `data-theme`, and a
  revealed theme control.
- Two runs of the latest 50-unit `mathlib-fp` commit produced 2,978 symbols,
  2,657 A–Z index entries, 175 identical generated files with audit digest
  `98B9DAB763AD46D83E71A607E30211F05B7CB1DCDDF1903A9E273809BAD88F9B`, and
  zero errors; every one of the 50 unit pages carries the theme control.
- The deployed showcase smoke check remains the post-merge release gate; the
  workflow validates the symbol index, theme control, and persistence script
  before upload and after deployment.

## [0.5.1] - 2026-08-15

### Added

- A native searchable unit switcher on every generated HTML unit page, with
  the complete deterministic unit list available without JavaScript.
- Keyboard filtering with a polite match count, ArrowUp/ArrowDown link
  movement, Escape focus restoration, and visible focus styling.
- Present-only on-page links for Types, Routines, Members, and Constants and
  variables using the established section fragments.
- Pre-deploy and post-deploy GitHub Pages assertions for the unit switcher,
  direct cross-unit link, category navigator, and enhancement script.

### Changed

- Unit navigation stacks at tablet widths and keeps its disclosure panel and
  bounded unit list inside phone viewports.
- Checked-in documented and scientific HTML examples now demonstrate direct
  unit and category navigation.
- Version metadata and portable-build defaults now report v0.5.1.

### Compatibility

- Existing `units/<UnitName>.html` routes, overload-aware symbol anchors, API
  index behavior, diagram scope, source links, and search-index schema remain
  unchanged.
- With JavaScript disabled, readers can still open the native disclosure and
  reach any unit directly; filtering and global symbol search remain enhanced
  behaviors that require the local script.

### Validation

- The complete FPC 3.2.2 suite, CLI build, deterministic example goldens, and
  direct-file/default-`///` workflows pass.
- Isolated Chrome checks cover desktop and 390-pixel layouts, filtering, live
  status, ArrowDown, Escape, category fragments, viewport fit, clean console,
  and two-action no-JavaScript unit navigation.
- Two runs of the latest 50-unit `mathlib-fp` commit produced 2,978 symbols,
  2,707 search entries, 174 identical generated files, zero errors, and zero
  navigation audit failures. A 50-unit browser check passed bounded scrolling,
  keyboard behavior, desktop layout, and 390-pixel responsive layout.
- The deployed showcase smoke check remains the post-merge release gate; the
  workflow validates the same navigation contract before upload and after
  deployment.

## [0.5.0] - 2026-08-12

### Added

- Paired `--repository-url` and `--source-link-template` options with strict
  origin, traversal, placeholder, path, and declaration-line validation.
- Model-backed source links in HTML and Markdown plus additive schema-v1
  repository metadata in `api-model.json`.
- Unit, symbol-kind, visibility, and documentation-status facets for the
  dependency-free offline search index.
- Keyboard result navigation, polite result status, explicit empty states,
  visible focus, and narrow-screen search layout.
- Per-symbol inheritance and implementation links in HTML and Markdown using
  the same resolved model identities as relationship diagrams.
- A GitHub Pages workflow that builds, validates, publishes, and smoke-checks
  the scientific API showcase from committed sources.

### Changed

- Resolved `@see`, dependency, parent, inheritance, and implementation links
  now share stable symbol-link helpers across renderers.
- Checked-in example output now includes repository source links without
  changing generated unit routes or overload-aware anchors.
- Version metadata and portable-build defaults now report v0.5.0.

### Validation

- The complete FPC 3.2.2 test suite, CLI build, production build, and portable
  Windows release smoke test pass.
- Browser checks cover search filtering and keyboard focus, empty results,
  Mermaid and KaTeX runtime output, console errors, and 320-pixel responsive
  layout.
- The three-unit nested Lazarus fixture produced six symbols and six source
  links with no warnings, errors, or escaping URLs.
- Two runs of pinned 45-unit `mathlib-fp` produced 2,338 symbols, 2,227
  searchable source links, zero errors or escaping URLs, and the identical
  full-tree SHA-256 digest
  `467EC29C5BE937C6A22165E18ADAD9A72FF8C3715C463518F1A779BF4596A826`.

## [0.4.0] - 2026-08-10

### Added

- Model-level authoring diagnostics with stable codes and documented warning
  and error severities.
- Parsed-signature checks for missing, duplicate, and unknown `@param`
  directives and invalid or conflicting `@returns` directives.
- Conservative project-local `@see` resolution stored as a symbol ID in the
  directive model, plus shared Markdown/HTML rendering of that result.
- Generated-route and anchor integrity diagnostics, deterministic
  `diagnostics.json`, `--min-documentation-coverage`, and `--fail-on` CI
  controls.
- Slash, brace, and paren fixtures covering every authoring rule.

### Changed

- Build diagnostics shown by the CLI, Markdown, and HTML now include their
  stable code.
- Version metadata and release guidance now describe v0.4.0 authoring
  feedback.

### Validation

- The complete FPC 3.2.2 suite and application build pass.
- Focused command-line checks confirm that default warning output exits 0,
  `--fail-on=warning` exits 1, and a missed 100% coverage target emits
  `PW411` and exits 1.
- The 45-unit `mathlib-fp` source corpus produced 2,338 symbols with zero
  errors and 2,676 actionable `PW401` warnings under the default local policy.

## [0.3.0] - 2026-08-09

### Added

- Direct `.lpi` Lazarus project and `.lpk` package inputs without starting
  Lazarus.
- Named/default build-mode selection and import of project/package source
  units, unit paths, include paths, defines, and target settings.
- Deterministic local-package discovery with repeatable `--package-path`
  roots and pruning of generated, vendor, example, and test trees.
- Fatal diagnostics for missing or ambiguous packages, unsupported macros,
  ambiguous build modes, malformed inputs, and cyclic package references.
- Focused multi-package Lazarus fixtures and end-to-end CLI validation.

### Changed

- Explicit CLI compiler options now merge over imported Lazarus settings while
  preserving the existing PasWeave defaults for unset categories.
- Source-list builds reuse the existing parser, model, and renderers, so direct
  file and directory input remains supported.
- Version metadata, README guidance, and parser documentation now describe
  Lazarus input behavior and precedence.

### Validation

- The complete automated suite and FPC 3.2.2 application build pass.
- A three-unit, two-package Lazarus fixture builds through the CLI with six
  symbols and no diagnostics; the installed Lazarus `charactermap_demo.lpi`
  project also builds with its local package graph and no diagnostics.

## [0.2.0] - 2026-08-02

### Added

- Repeatable `--unit-path`, `--include-path`, and `--define` compiler inputs.
- Explicit, normalized `--target-os` and `--target-cpu` selection with
  documented supported values and aliases.
- Deterministic transitive source-unit resolution through configured unit
  paths and nested include resolution through configured include paths.
- Source-backed locations and documentation extraction for declarations
  originating in include files when include paths are configured.
- Focused compiler-configuration fixtures for conditional declarations,
  nested and missing includes, competing search paths, transitive units, and
  host-independent target selection.

### Changed

- Compiler settings now live in a parser-independent configuration object;
  `fcl-passrc` types remain confined to the adapter.
- Configured include failures use a stable, source-aware “missing or
  unreadable” diagnostic, reflecting the information available from FPC 3.2.2.
- Version metadata, CLI help, README guidance, parser integration notes, and
  real-project validation now describe compiler-aware parsing and precedence.

### Compatibility

- With no compiler settings, PasWeave retains the original host target and
  parser arguments. A before/after SHA-256 comparison matched all 77 generated
  files in the documented example byte-for-byte.
- Direct file input, top-level and recursive directory discovery, and the
  default `///` workflow remain supported end to end.
- Generated JSON remains model schema version 1.

### Validation

- The complete automated suite and all checked-in Markdown/HTML golden outputs
  pass with FPC 3.2.2.
- `mathlib-fp` commit `6f3480b7e9494fcd4f72abb0f5c21dd30fde3e42`
  parsed all 45 units into 2,338 symbols with zero warnings or errors under
  explicit Windows x86-64 settings.
- All 163 configured `mathlib-fp` output files matched the unconfigured
  baseline byte-for-byte.

## [0.1.0-alpha.1] - 2026-08-01

PasWeave's first public alpha establishes the complete parser-to-static-site
pipeline and a portable Windows release.

### Added

- Free Pascal interface parsing through the reusable `fcl-passrc` libraries.
- A parser-independent project model with deterministic JSON schema version 1.
- Markdown and responsive static HTML output with stable symbol anchors,
  source locations, structured directives, and documentation coverage counts.
- Explicit PasWeave `///` documentation comments plus opt-in Pascal `{ ... }`
  and `(* ... *)` documentation comments.
- Offline symbol search, light and dark colour schemes, private-symbol
  filtering, and per-file error isolation.
- Offline KaTeX mathematics and linked Mermaid dependency and type-relationship
  diagrams with accessible zoom, pan, reset, and text fallbacks.
- Deterministic recursive source discovery with repeatable include and exclude
  globs while retaining single-file and non-recursive defaults.
- Fully documented example projects, checked-in Markdown and HTML showcases,
  parser fixtures, and real-world `mathlib-fp` validation.
- A raw, portable Windows x86-64 executable with embedded web assets, version
  reporting, a SHA-256 checksum, and tag-driven GitHub pre-releases.
- MIT licensing and third-party attribution for the embedded assets.

### Compatibility

- Source builds require Free Pascal 3.2.2 or newer with `fcl-passrc` and
  `fcl-json`; `{$mode objfpc}` is the primary target.
- The downloadable alpha executable targets Windows x86-64 and is unsigned.
- Generated JSON uses model schema version 1.

### Validation

- Parsed all 45 units in the tested `mathlib-fp` revision into 2,338 model
  symbols without parse errors, missing source positions, or duplicate IDs.
- Rendered 2,227 `mathlib-fp` API symbols and resolved 97 project-local
  dependency edges.
- Generated the scientific showcase with documentation for all 30 public API
  symbols, 16 display equations, and 65 inline mathematical expressions.
- Verified the portable executable in isolation, including all 67 extracted
  third-party assets byte-for-byte.

[Unreleased]: https://github.com/ikelaiah/pasweave/compare/v0.14.0...HEAD
[0.14.0]: https://github.com/ikelaiah/pasweave/compare/v0.13.0...v0.14.0
[0.13.0]: https://github.com/ikelaiah/pasweave/compare/v0.12.0...v0.13.0
[0.12.0]: https://github.com/ikelaiah/pasweave/compare/v0.11.0...v0.12.0
[0.11.0]: https://github.com/ikelaiah/pasweave/compare/v0.10.2...v0.11.0
[0.10.2]: https://github.com/ikelaiah/pasweave/compare/v0.10.1...v0.10.2
[0.10.1]: https://github.com/ikelaiah/pasweave/compare/v0.10.0...v0.10.1
[0.10.0]: https://github.com/ikelaiah/pasweave/compare/v0.9.6...v0.10.0
[0.10.0-rc.3]: https://github.com/ikelaiah/pasweave/compare/v0.10.0-rc.2...v0.10.0-rc.3
[0.10.0-rc.2]: https://github.com/ikelaiah/pasweave/compare/v0.10.0-rc.1...v0.10.0-rc.2
[0.10.0-rc.1]: https://github.com/ikelaiah/pasweave/compare/v0.9.6...v0.10.0-rc.1
[0.9.6]: https://github.com/ikelaiah/pasweave/compare/v0.9.5...v0.9.6
[0.9.5]: https://github.com/ikelaiah/pasweave/compare/v0.9.4...v0.9.5
[0.9.4]: https://github.com/ikelaiah/pasweave/compare/v0.9.3...v0.9.4
[0.9.3]: https://github.com/ikelaiah/pasweave/compare/v0.9.2...v0.9.3
[0.9.2]: https://github.com/ikelaiah/pasweave/compare/v0.9.1...v0.9.2
[0.9.1]: https://github.com/ikelaiah/pasweave/compare/v0.9.0...v0.9.1
[0.9.0]: https://github.com/ikelaiah/pasweave/compare/v0.8.2...v0.9.0
[0.8.2]: https://github.com/ikelaiah/pasweave/compare/v0.8.1...v0.8.2
[0.8.1]: https://github.com/ikelaiah/pasweave/compare/v0.8.0...v0.8.1
[0.8.0]: https://github.com/ikelaiah/pasweave/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/ikelaiah/pasweave/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/ikelaiah/pasweave/compare/v0.5.6...v0.6.0
[0.5.6]: https://github.com/ikelaiah/pasweave/compare/v0.5.5...v0.5.6
[0.5.5]: https://github.com/ikelaiah/pasweave/compare/v0.5.4...v0.5.5
[0.5.4]: https://github.com/ikelaiah/pasweave/compare/v0.5.3...v0.5.4
[0.5.3]: https://github.com/ikelaiah/pasweave/compare/v0.5.2...v0.5.3
[0.5.2]: https://github.com/ikelaiah/pasweave/compare/v0.5.1...v0.5.2
[0.5.1]: https://github.com/ikelaiah/pasweave/compare/v0.5.0...v0.5.1
[0.5.0]: https://github.com/ikelaiah/pasweave/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/ikelaiah/pasweave/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/ikelaiah/pasweave/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/ikelaiah/pasweave/compare/v0.1.0-alpha.1...v0.2.0
[0.1.0-alpha.1]: https://github.com/ikelaiah/pasweave/releases/tag/v0.1.0-alpha.1
