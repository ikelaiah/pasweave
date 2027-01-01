# PasWeave roadmap

PasWeave `v0.14.0` is the stable release for the documented Free Pascal
and Lazarus workflows. See the [upgrade guide](docs/upgrading.md),
[tested configurations](docs/compatibility.md) and [public contracts](docs/contracts.md).
The long-term compatibility commitment remains a goal for v1.0.0.

## Release milestones

| Release | What a user should be able to do |
|---|---|
| v0.10.x | Adopt maintenance fixes while keeping existing configurations and links. |
| v0.11.0 | Initialize a project and preview source edits locally. |
| v0.12.0 | Find APIs by input and return types and follow type relationships. |
| v0.13.0 | Publish tutorials and examples alongside reference pages. |
| v0.14.0 | Preview existing PasDoc tags and publish resolved references without editing source. |
| v0.15.0 | Merge FPDoc descriptions with source comments and review conflicts in the author report. |
| v0.16.0 | Check complete Pascal examples with the host Free Pascal compiler on request. |
| v0.17.0 | Build versioned sites and compare public declarations in HTML and Markdown. |
| v0.18.0 | Link qualified @see references across packages and filter unit directories by namespace. |
| v0.19.0 | Verify Linux x86-64 archives and Windows binaries before release, improve keyboard focus and limit preview data exposure. |
| v0.20.0 | Browse units and declarations with a responsive symbol outline and a redesigned HTML reference. |
| v1.0.0 | Publish reproducible offline HTML and Markdown with stable links and a supported upgrade path. |

This roadmap defines outcomes and release gates rather than dates. A milestone
is complete only when its behavior is documented, covered by focused fixtures,
and validated against real Free Pascal projects. Work may move between
milestones when a compatibility issue blocks an earlier outcome, but the
`v1.0.0` quality bar does not move with it.

## Product contract through `v1.0.0`

### Documentation comment syntax

PasWeave accepts exactly three source forms for API documentation:

| CLI name | Accepted source form | Default |
|---|---|---:|
| `brace` | Standalone `{ ... }` blocks | Yes |
| `paren` | Standalone `(* ... *)` blocks | Yes |
| `slash` | Consecutive `///` lines | No |

`--doc-comments=all` is only shorthand for `slash,brace,paren`. The accepted
syntax set is closed through `v1.0.0`; adding more comment dialects is not part
of this roadmap.

The association rules remain deliberately conservative:

- `slash` never includes ordinary `//` comments.
- `brace` and `paren` are enabled by default. Use `pasweave inspect` to review
  possible section labels, disabled declarations and unit license headers
  before publishing. Explicit style selections always take precedence.
- Enabled forms may be adjacent and are merged in source order.
- A documentation group must directly precede an interface declaration; a
  blank line, disabled comment form, compiler directive, or other source token
  ends the association.
- `{$...}` and `(*$...*)` compiler directives are never documentation.
- Original delimiters remain available in `rawDocumentation`; normalized body
  text and supported directives remain renderer-independent model data.
- `{** ... }` and `(** ... *)` do not gain separate marker semantics. When
  their enclosing `brace` or `paren` form is enabled, any additional leading
  `*` belongs to the comment body under the same ordinary block-form rules.
- Plain `//`, C-style `/* ... */`, Javadoc/Doxygen `/** ... */`, and comments
  inferred from implementation code are out of scope.

### Architecture and output boundaries

- Target Free Pascal and `{$mode objfpc}` first; accept Delphi-compatible
  syntax only where it works naturally through FPC's parser.
- Reuse `fcl-passrc`; do not create a second Pascal parser.
- Keep FPC parser objects behind the adapter and out of the public model.
- Keep JSON, Markdown, and HTML renderers dependent on the same model.
- Preserve deterministic UTF-8 output, stable ordering, and offline HTML.
- Prefer explicit unresolved data and precise diagnostics over guessed links,
  relationships, prose, or compiler behavior.
- Keep the command-line pipeline usable at the end of every milestone.

## Foundation baseline — `v0.1.0-alpha.1`

The first alpha established the complete vertical slice:

- interface parsing through `fcl-passrc`, per-file error isolation, and a
  renderer-independent model;
- the three documentation-comment forms and their opt-in association rules;
- structured `@param`, `@returns`, `@raises`, `@deprecated`, `@see`, and
  `@since` extraction;
- deterministic JSON, linked Markdown, and responsive static HTML;
- stable overload-aware anchors, documentation coverage, offline search, and
  light and dark color schemes;
- offline KaTeX mathematics and linked Mermaid dependency and type diagrams
  with accessible controls and text fallbacks;
- deterministic recursive discovery with include and exclude globs;
- portable Windows packaging with embedded assets and a SHA-256 checksum;
- fixture coverage plus validation against all 45 units in `mathlib-fp`.

This baseline remains supported while the compiler and project inputs become
more complete.

## Previous release — `v0.2.0` — Compiler-aware parsing

**Outcome:** PasWeave can parse the same interface a configured Free Pascal
build sees instead of silently inheriting the documentation host's defaults.

Status: completed on 2026-08-02. The behavior, precedence, supported targets,
diagnostics, compatibility evidence, fixtures, and `mathlib-fp` revalidation
are recorded in [compiler-aware parsing](docs/compiler-aware-parsing.md), the
[real-project audit](docs/mathlib-fp-validation.md), and the
[changelog](CHANGELOG.md).

Exit criteria:

- Accept repeatable unit paths, include paths, and conditional defines.
- Represent target OS and CPU explicitly and normalize their values before
  passing them to the parser adapter.
- Define deterministic precedence for defaults and command-line settings.
- Resolve include files and project units through configured paths without
  leaking `fcl-passrc` types into the model.
- Report missing paths, unreadable includes, invalid defines, and unsupported
  target values with stable source-aware diagnostics.
- Cover conditional declarations, nested includes, competing search paths,
  missing inputs, and host-independent target selection in fixtures.
- Re-run `mathlib-fp` with settings matching its supported build and explain
  every difference from the unconfigured baseline.
- Preserve current output byte-for-byte when no new compiler settings are
  supplied.

## `v0.3.0` — Lazarus project and package inputs

**Outcome:** common Lazarus projects can describe their source set and parser
configuration without duplicating it manually on the PasWeave command line.

Status: completed on 2026-08-09. The behavior, precedence, supported XML
inputs, package-isolation rules, diagnostics, fixtures, and multi-package
validation are recorded in [Lazarus project and package inputs](docs/lazarus-projects.md),
the [changelog](CHANGELOG.md), and the v0.3.0 release note.

Exit criteria:

- Read `.lpi` projects and `.lpk` packages without starting Lazarus.
- Select a documented target or build mode and import its source paths,
  include paths, defines, target settings, and main units.
- Define and test precedence between explicit CLI options, project/package
  settings, and PasWeave defaults.
- Discover referenced local packages without traversing generated, vendored,
  example, or test trees unless they are explicitly included.
- Diagnose missing package files, unsupported macros, ambiguous targets, and
  cyclic package references without partial silent configuration.
- Keep direct file and directory inputs fully supported.
- Validate at least one multi-package Lazarus project in addition to focused
  fixtures.

## `v0.4.0` — Authoring feedback and reference integrity

**Outcome:** maintainers can use PasWeave in CI to find documentation defects,
not only to render the documentation that already exists.

Status: completed on 2026-08-10. The diagnostic contract, conservative
reference rules, output-integrity checks, CI thresholds, fixtures, and model
design rationale are recorded in [authoring feedback and reference
integrity](docs/authoring-feedback.md), [ADR-0001](docs/decisions/0001-model-driven-authoring-validation.md),
the [changelog](CHANGELOG.md), and the v0.4.0 release note.

Exit criteria:

- Assign stable diagnostic codes and documented severity levels.
- Detect missing or duplicate `@param` entries against parsed signatures.
- Validate `@returns` against routine kind and flag conflicting directives.
- Resolve project-local `@see` targets with the same conservative scope rules
  used for type relationships; preserve honest unresolved targets.
- Report broken internal links, duplicate anchors, and unreachable generated
  pages as build defects.
- Add configurable documentation-coverage and diagnostic failure thresholds
  suitable for CI while retaining a useful default local workflow.
- Provide a machine-readable diagnostics output based on the existing model
  rather than a renderer-specific scrape.
- Exercise all rules across `///`, `{ ... }`, and `(* ... *)` fixtures without
  broadening the accepted syntax set.

## `v0.5.0` — Navigation and source traceability

**Outcome:** readers can move efficiently from project overview to API symbol,
related type, and original source in both small and large documentation sets.

Status: completed on 2026-08-12. The source-template safety contract,
relationship-link rules, search behavior, accessibility checks, browser
evidence, deployed GitHub Pages showcase, and real-project validation are
recorded in [navigation and source
traceability](docs/navigation-and-source-traceability.md),
[ADR-0002](docs/decisions/0002-repository-relative-source-links.md), the
[changelog](CHANGELOG.md), and the v0.5.0 release note.

Exit criteria:

- Add repository URL templates and line-aware source links with normalized,
  root-relative paths.
- Reject source-link templates that can escape the configured repository URL
  or produce non-deterministic output.
- Add search filters for unit, symbol kind, visibility, and documentation
  status while retaining dependency-free offline search.
- Provide keyboard-accessible search and navigation with visible focus and
  useful empty-result states.
- Link resolved `@see`, dependency, parent, and type-relationship targets
  consistently across HTML and Markdown.
- Keep URLs and symbol anchors stable unless a documented schema migration
  requires a change.
- Validate navigation against the examples, `mathlib-fp`, and at least one
  nested multi-package project.
- Publish a representative PasWeave-generated static HTML showcase from
  committed example sources at `https://ikelaiah.github.io/pasweave/`, and
  validate its navigation, search, mathematics, diagrams, accessibility, and
  stable links as a deployed GitHub Pages site.

## `v0.5.1` — Navigation polish

**Outcome:** readers can move between units and sections without returning to
the API index or using global symbol search.

Status: completed on 2026-08-15. Focused fixtures, both checked-in examples,
the complete suite, isolated desktop/phone/no-JavaScript browser checks, the
latest 50-unit `mathlib-fp` audit pass, and the deployed Pages showcase smoke
check succeeded after merge. Evidence is recorded in [navigation and source
traceability](docs/navigation-and-source-traceability.md), the
[HTML renderer guide](docs/html-renderer.md), the
[real-project audit](docs/mathlib-fp-validation.md), the
[changelog](CHANGELOG.md), and the v0.5.1 release note.

Exit criteria:

- Add a keyboard-accessible, searchable unit switcher to every generated unit
  page.
- Allow any unit to be reached from another unit in at most two actions.
- Add an on-page navigator for the symbol categories present in the current
  unit, such as types, constants, variables, routines, classes, and
  interfaces.
- Preserve stable unit URLs and symbol anchors.
- Keep the API index as the canonical browse-all view.
- Retain dependency and relationship diagrams for architectural exploration;
  do not add declarations to a project-wide graph.
- Preserve dependency-free offline behavior and useful no-JavaScript
  navigation.
- Validate keyboard navigation and responsive layout against the examples,
  the latest `mathlib-fp` corpus, and the deployed showcase.

## `v0.5.2` — API discovery and reader themes

**Outcome:** readers can discover an unfamiliar API by browsing as well as by
searching, and can choose a comfortable color scheme without weakening the
offline, accessible generated-site contract.

Status: completed on 2026-08-15. Focused fixtures, both checked-in examples,
the complete suite, isolated desktop/phone/no-JavaScript browser checks, the
latest 50-unit `mathlib-fp` audit pass, and the deployed Pages showcase smoke
check succeeded after merge. Evidence is recorded in [navigation and source
traceability](docs/navigation-and-source-traceability.md), the
[HTML renderer guide](docs/html-renderer.md), the
[real-project audit](docs/mathlib-fp-validation.md), the
[changelog](CHANGELOG.md), and the v0.5.2 release note.

Exit criteria:

- Reorder the project index around documentation discovery: project summary,
  Browse API, units, architecture diagrams, then diagnostics and coverage.
  Architectural views remain available without delaying the primary route
  into the reference.
- Add a generated symbol index with stable links and filters for types,
  routines, members, constants, and variables. It must be derived entirely
  from the documentation model and require no manually maintained index data.
- Make the symbol index an obvious persistent destination from generated HTML
  while retaining the project index as the canonical unit and architecture
  overview and global search as the fastest known-name lookup.
- Add a keyboard-accessible reader theme control with `System`, `Light`, and
  `Dark` choices. `System` remains the default and follows
  `prefers-color-scheme`.
- Remember an explicit reader choice where browser storage is available, but
  fall back safely to `System` when storage is unavailable or rejected,
  including when documentation is opened directly through `file://`.
- Apply the selected scheme before visible page rendering where practical,
  and keep native controls, KaTeX content, Mermaid diagrams, focus states, and
  contrast synchronized with it without introducing a remote dependency.
- Provide restrained build-time project branding through a small validated
  set of theme tokens for colors, typography, and a local project mark. Keep
  reader-facing named-theme galleries, arbitrary script injection, and remote
  theme assets out of scope.
- Preserve useful no-JavaScript browsing: unit and symbol indexes remain
  ordinary HTML, while the site follows the system color scheme when the
  interactive preference control is unavailable.
- Validate index usability, theme persistence and fallback, responsive layout,
  keyboard operation, contrast, diagrams, and direct-from-disk behavior
  against both examples, the latest `mathlib-fp` corpus, and the deployed
  showcase.

## `v0.5.3` — Symbols Index label polish

**Outcome:** the visible name of the generated symbol browser reads
professionally as **Symbols Index** instead of **Symbols A–Z**.

Status: completed on 2026-08-15. The visible **Symbols A–Z** label was renamed
to **Symbols Index** in the page header, the `symbols.html` heading and
breadcrumb, and the project-index Browse API card. Routes, stable anchors,
filters, reader themes, and generated-site behavior were preserved. Evidence is
recorded in the [changelog](CHANGELOG.md), the [v0.5.3 release
note](docs/release-notes/RELEASE_NOTE_v0.5.3.md), and the [HTML renderer
guide](docs/html-renderer.md).

Exit criteria:

- Rename the visible **Symbols A–Z** label to **Symbols Index**.
- Preserve routes, anchors, filters, themes, and generated-site behavior.

## `v0.5.4` — Public symbol and coverage alignment

**Outcome:** the project index totals and documentation coverage agree with
the browsable symbol-index population.

Status: completed on 2026-08-15. **Parsed symbols** became **Parsed
declarations**, and the public API totals, documentation coverage, and per-unit
totals were aligned with the renderable non-unit symbol-index population in
both HTML and Markdown. The CI coverage metric behind
`--min-documentation-coverage` was intentionally unchanged. Evidence is
recorded in the [changelog](CHANGELOG.md), the [v0.5.4 release
note](docs/release-notes/RELEASE_NOTE_v0.5.4.md), and the [HTML renderer
guide](docs/html-renderer.md).

Exit criteria:

- Rename **Parsed symbols** to **Parsed declarations**.
- Align public API totals, documentation coverage, and per-unit totals with
  the renderable non-unit symbol-index population.

## `v0.5.5` — Project-index hero-copy polish

**Outcome:** the project-index hero clearly describes symbol browsing, unit
navigation, and public API search.

Status: completed on 2026-08-15. The hero was rephrased to "Browse the API
using the A–Z symbol index, explore individual units, or search the complete
public API reference." This records the wording shipped in v0.5.5; v0.5.6
later refined the terminology. Evidence is recorded in the
[changelog](CHANGELOG.md) and the [v0.5.5 release
note](docs/release-notes/RELEASE_NOTE_v0.5.5.md).

Exit criteria:

- Improve the hero description of symbol browsing, unit navigation, and public
  API search.

## `v0.5.6` — Symbol-index terminology correction

**Outcome:** generated copy no longer implies that the symbol index contains
only A–Z names.

Status: completed on 2026-08-15. Visible copy, metadata, accessibility wording,
tests, living documentation, and generated examples were updated to use
"symbol index"; `_`, digit-leading, and other non-letter symbols are documented
as appearing under the `#` section. Routes, stable anchors, sorting, filters,
and category links were preserved. Evidence is recorded in the
[changelog](CHANGELOG.md), the [v0.5.6 release
note](docs/release-notes/RELEASE_NOTE_v0.5.6.md), the [HTML renderer guide](docs/html-renderer.md),
and the [v0.5.6 PR note](docs/pr-notes/PR_NOTE_v0.5.6.md).

Exit criteria:

- Remove wording implying that the complete index contains only A–Z symbols.
- Document that `_`, digit-leading, and other non-letter symbols appear under
  `#`.
- Update visible copy, metadata, accessibility wording, tests, living
  documentation, and generated examples.
- Preserve routes, anchors, sorting, filters, and category links.

## `v0.6.0` — Safe incremental builds

**Outcome:** repeated builds of large projects are faster without weakening
determinism or deleting files PasWeave does not own.

Status: completed on 2026-08-17. The manifest contract, input fingerprint,
stale-output ownership rules, interrupted-build recovery, clean-build parity,
and cache-invalidation diagnostics are recorded in
[safe incremental builds](docs/incremental-builds.md), the
[changelog](CHANGELOG.md), and the
[v0.6.0 release note](docs/release-notes/RELEASE_NOTE_v0.6.0.md). Timing and
peak-heap baselines are recorded in the
[incremental-builds guide](docs/incremental-builds.md).

Exit criteria:

- Record a deterministic manifest of generated pages and assets.
- Skip unchanged parse and render work only when all relevant source,
  configuration, renderer, and asset inputs match.
- Remove stale outputs only when the prior manifest proves PasWeave created
  them; never sweep an output directory by extension or broad wildcard.
- Recover safely from an interrupted build without publishing a mixed old/new
  site as successful output.
- Provide an explicit clean-build path and prove it is byte-for-byte identical
  to a correct incremental result.
- Establish time and peak-memory baselines for the fixture suite,
  `mathlib-fp`, and a larger public Pascal corpus.
- Document cache invalidation and make corrupted cache state a recoverable
  diagnostic rather than a fatal mystery.

## `v0.7.0` — Quality, security, and documentation hardening

**Outcome:** the pre-release pipeline is safe to adopt and pleasant to learn
from: generated pages cannot smuggle active content, output replacement cannot
destroy the previous build, the CLI contract is covered by automated tests, and
the documentation is accurate, indexed, and link-checked.

Status: completed on 2026-09-19. The security and correctness fixes, CLI test
suite, shared render helpers, documentation overhaul, and verification strategy
are recorded in [CHANGELOG.md](CHANGELOG.md),
[ADR-0003](docs/decisions/0003-golden-output-and-cli-tests.md), and the
[v0.7.0 release note](docs/release-notes/RELEASE_NOTE_v0.7.0.md).

Exit criteria:

- Reject every link target outside the documented allow-list, including
  control-character scheme obfuscation.
- Replace output files atomically and never leave temporary files behind.
- Sanitize model-derived output file names and validate renderer-interpolated
  theme tokens.
- Cover the compiled CLI contract (exit codes, option parsing, incremental
  parity, coverage policy) with an automated suite that runs in CI.
- Give every test suite a named case and a shared assertion helper.
- Fix every broken relative documentation link and add a CI link check.
- Add a documentation index, a contributing guide, and an ADR for the
  verification strategy.

## `v0.8.0` — Reproducible project configuration

**Outcome:** a project can commit one reviewable PasWeave configuration and
reproduce a build without restating stable options on every command line.

Status: completed on 2026-09-19. The versioned `pasweave.json` contract,
precedence rules, path validation, visibility policy, and reproducibility
fields are recorded in the
[project configuration guide](docs/project-configuration.md),
[CHANGELOG.md](CHANGELOG.md), and the
[v0.8.0 release note](docs/release-notes/RELEASE_NOTE_v0.8.0.md).

Exit criteria:

- Add one versioned project configuration format covering stable CLI options.
- Define precedence as explicit CLI values over project configuration over
  documented defaults.
- Resolve every relative path from a documented base and reject parent
  traversal where it would escape that base.
- Support project title, repository/source-link settings, output selection,
  visibility policy, and coverage thresholds.
- Keep arbitrary script injection, remote runtime dependencies, and executable
  renderer plugins out of the `v1.0.0` scope.
- Include the effective normalized configuration in diagnostics or model
  metadata so a build can be reproduced.

## `v0.9.0` — Pascal block comments and inspection

PasWeave reads standalone `{ ... }` and `(* ... *)` blocks by default.
The read-only `inspect` command helps maintainers review an existing library
before publishing. See the [upgrade notes](docs/release-notes/RELEASE_NOTE_v0.9.0.md)
and [comment guide](docs/documentation-comments.md).

## `v0.9.1` — First build and publishing

The CLI reports both entry pages, unit introductions lead the index and
[DocSprout export](docs/docsprout.md) links tutorials to generated API
headings. See the [design and comparison](docs/plans/v0.9.1.md) for the
baseline and proposed maintainer pilot.

## `v0.9.2` — Members and inherited methods

Show linked signatures beside each type. Let readers search by the type they
use and open the exact declaration, even across units. The [v0.9.2 plan](docs/plans/v0.9.2.md)
compares PasDoc and FPDoc and sets out compiler-backed overload tests.

## `v0.9.3` — Follow types and enum values

Link parameter types, results and enum defaults directly in HTML. Keep
Markdown code fences intact and put a compact list of destinations below
each one. Preserve comments on enum values and make those values searchable.
The [v0.9.3 plan](docs/plans/v0.9.3.md) compares PasDoc and FPDoc on the
same declarations and defines the release checks.

## `v0.9.4` — Find examples by topic

Use headings and prose already present in Pascal comments. Give sections
shareable destinations in HTML, GitHub Markdown and DocSprout. Keep
routine examples close to their declarations and unit guides easy to browse.

The [v0.9.4 plan](docs/plans/v0.9.4.md) records the failed searches in
v0.9.3 and the checks for mobile, offline use, search ranking and link
stability. Ship when all three searches reach the worked example, existing
identifier lookups still win and both Markdown outputs reach the same text.

## `v0.9.5` — Make the next documentation fix obvious

A recursive build of PasWeave's own `src` at v0.9.4 produced 223 missing
`@param` warnings across 131 declaration locations in 23 files. The
[v0.9.5 plan](docs/plans/v0.9.5.md) compares the same missing parameter
in PasDoc, FPDoc and PasWeave and defines the release checks.

With `--author-report` the same build now prints 21 lines. A repeat
build against that snapshot counted 223 existing warnings and zero new
ones. See the [author guide](docs/authoring-feedback.md) for commands.

- Group repeated warnings by code and declaration. Show every error,
  then up to three warning groups with locations, affected names and
  practical edits. Keep full details in verbose output and
  [diagnostics.json](docs/authoring-feedback.md), including on cache hits.
- Offer an optional local HTML report outside the publishable documentation.
  Link to affected declarations and distinguish missing descriptions
  from directive warnings and CI coverage.
- Offer an opt-in comparison against a saved compatible build. Match
  warnings by declaration, code and subject. Record these fields at
  validation time so file offsets and message wording can change. Match
  overloads by signature first. If a signature changed, carry over earlier
  warnings only when the match is unambiguous. Count repeated occurrences
  and report uncertain matches or incompatible baselines explicitly.
- Prove that moving a declaration creates no new warning, adding one
  undocumented parameter to a unique routine reports exactly one
  new warning, and fixing it removes that warning. Verify that existing
  `--fail-on=warning`, coverage thresholds and error exits still apply to
  the full build.

## `v0.9.6` — Portability and ecosystem validation

Start with the unchanged BGRABitmap NoLCL package. The
[v0.9.6 plan](docs/plans/v0.9.6.md) records the numbered XML and dependency
failures, compares PasDoc and FPDoc, and defines release checks for
`build`, `inspect` and a linked compatibility guide.

- Keep [mathlib-fp](docs/mathlib-fp-validation.md) as the regression
  baseline. Add the pinned BGRABitmap package and FPC's fcl-json library.
  For each, check representative declarations, inherited members, examples
  and diagnostics against source. Record revisions, settings and misses.
- Build and run the full fixture suite on supported Windows and Linux targets.
- Validate behavior across the supported Free Pascal compiler versions rather
  than assuming compatibility from `3.2.2` alone.
- Define the binary-release target matrix from successful CI evidence and
  publish a checksum for every artifact.
- Keep generated JSON, Markdown, HTML, anchors, and search data identical
  across supported hosts for the same logical inputs.
- Record parser gaps, unsupported language modes, and platform limitations in
  a maintained compatibility document.
- Verify offline assets and third-party notices in every packaged artifact.

## `v0.10.0` — Stable release and contract freeze

**Outcome:** the CLI, configuration, model schema, URLs, and renderer behavior
are ready to become supported `v1.0.0` contracts.

Exit criteria:

- Freeze and document command names, option meanings, exit codes, diagnostic
  codes, configuration keys, and precedence rules.
- Publish the JSON schema and define compatibility rules for future additive
  and breaking changes.
- Freeze stable-anchor and generated-URL rules with migration fixtures for any
  pre-release format changes.
- Complete accessibility checks for keyboard navigation, screen-reader names,
  contrast, reduced motion, diagrams, mathematics, and no-JavaScript fallbacks.
- Complete security review of Markdown rendering, URL generation, local asset
  handling, source links, project-file input, and output cleanup.
- Run clean and incremental determinism checks on every validation corpus and
  supported platform.
- Rehearse an upgrade from v0.9.3 with saved project configurations,
  bookmarked declarations and a DocSprout manual. Check the new section
  links against v0.9.4 and the warning comparison against v0.9.5.
- Publish at least one release candidate and resolve all known defects that
  could corrupt output, misdocument public API, delete unrelated files, or
  break a frozen contract.
- Finish the installation, quick-start, configuration, CI, migration,
  troubleshooting, and release documentation.

## `v1.0.0` — Stable Free Pascal documentation pipeline

`v1.0.0` is ready when a maintainer can point PasWeave at a supported file,
source tree, Lazarus project, or Lazarus package and receive deterministic,
offline, navigable API documentation with actionable diagnostics and a stable
machine-readable model.

The release must satisfy all earlier milestone gates and additionally:

- support exactly the documented `///`, `{ ... }`, and `(* ... *)` comment
  forms with `brace,paren` as the default;
- carry no unresolved critical or data-loss defects;
- pass the full fixture, golden-output, package-isolation, browser,
  accessibility, security, and corpus-validation suites;
- publish the support matrix, known limitations, schema compatibility policy,
  and upgrade guidance;
- produce reproducible release artifacts and checksums for every advertised
  binary platform;
- preserve a complete source-build path for platforms without a published
  binary; and
- use semantic versioning for subsequent CLI, configuration, schema, and URL
  contract changes.

## Quality gate for every milestone

No milestone is complete with code alone. Each release must:

- add focused regression fixtures before or with the behavior;
- keep unrelated golden output unchanged;
- update the README, detailed documentation, changelog, and version metadata
  together;
- run the complete automated suite and the relevant real-project audits;
- document new limitations and diagnostics instead of hiding them; and
- verify direct file input, default Pascal blocks and explicit `///` end to end.
