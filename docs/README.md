# PasWeave documentation

This index groups every guide in the repository. Start with the
[README](../README.md) for the product overview and quick start, then pick the
page that matches your task.

## Getting started

| Guide | What it covers |
|---|---|
| [From PasDoc](from-pasdoc.md) | Compare source selection, comment syntax and overload anchors |
| [From FPDoc](from-fpdoc.md) | Trial an XML-documented unit with in-source descriptions |
| [Upgrade an existing site](upgrading.md) | Reuse configuration files, bookmarks, warning baselines and DocSprout manuals |
| [Public contracts](contracts.md) | CLI behavior, JSON schemas, stable URLs and compatibility rules |
| [Compatibility](compatibility.md) | Tested Lazarus and FPC inputs, host platforms and recovery steps |
| [Large-project benchmarks](performance.md) | Unit coverage and repeatable comparisons with PasDoc and FPDoc |
| [Documentation comments](documentation-comments.md) | Pascal blocks, optional `///`, inspection, association rules, and directives |
| [Generated output](generated-output.md) | HTML, Markdown, JSON, diagnostics, directory layout, and exit codes |
| [Publish with DocSprout](docsprout.md) | Stage Markdown, link tutorials to symbols, validate and build an offline manual |
| [Building from source](building-from-source.md) | Requirements, direct FPC commands, tests, and release builds |

## Guides

| Guide | What it covers |
|---|---|
| [Project configuration](project-configuration.md) | `pasweave.json` schema, precedence, path rules, visibility policy, and reproducibility |
| [Source discovery](source-discovery.md) | Recursion, include/exclude globs, precedence, and safety |
| [Compiler-aware parsing](compiler-aware-parsing.md) | Unit/include paths, defines, targets, and precedence |
| [Lazarus projects and packages](lazarus-projects.md) | `.lpi`/`.lpk` inputs, build modes, package graphs, and diagnostics |
| [Authoring feedback](authoring-feedback.md) | Diagnostic codes, coverage rules, and CI thresholds |
| [Navigation and source links](navigation-and-source-traceability.md) | Anchors, routes, symbol index, themes, and repository links |
| [HTML renderer](html-renderer.md) | Offline rendering, search, themes, branding, safety, and diagrams |
| [Incremental builds](incremental-builds.md) | Input fingerprint, `manifest.json`, `--clean`, and stale-output safety |
| [Parser integration](parser-integration.md) | `fcl-passrc` adapter behavior and limits |
| [Real-project validation](mathlib-fp-validation.md) | `mathlib-fp` corpus results and determinism evidence |

## Contributing and releases

| Guide | What it covers |
|---|---|
| [Contributing](../CONTRIBUTING.md) | Local workflow, tests, documentation rules, and review expectations |
| [Code walkthrough](code-walkthrough.md) | Trace a declaration from source to output; ownership, change locations, and tests |
| [Release procedure](releasing.md) | Versioning, validation gates, and publishing |
| [v0.9.6 plan](plans/v0.9.6.md) | One-command Lazarus package builds, portability checks and PasDoc and FPDoc trials |
| [v0.9.5 plan](plans/v0.9.5.md) | Actionable author feedback, warning comparisons and coverage, with a PasDoc and FPDoc comparison |
| [v0.9.4 plan](plans/v0.9.4.md) | Find worked examples by topic and link to sections in Pascal notes |
| [v0.9.3 plan](plans/v0.9.3.md) | Signature links, enum value notes and search, with a PasDoc and FPDoc comparison |
| [v0.9.2 plan](plans/v0.9.2.md) | Member discovery, inheritance, overloads and comparison with PasDoc and FPDoc |
| [v0.9.1 design and comparison](plans/v0.9.1.md) | First build, reader navigation, DocSprout compatibility and comparison with PasDoc and FPDoc |
| [Windows CI troubleshooting](windows-ci-troubleshooting.md) | Runner, path, and tooling fixes |

## Architecture decisions

| Record | Decision |
|---|---|
| [ADR-0001](decisions/0001-model-driven-authoring-validation.md) | Validation lives in the model |
| [ADR-0002](decisions/0002-repository-relative-source-links.md) | Repository-relative source links |
| [ADR-0003](decisions/0003-golden-output-and-cli-tests.md) | Byte-identical goldens and a compiled-CLI suite |
| [Decisions index](decisions/README.md) | All architecture decision records |

## Release notes

- [Release notes](release-notes/) — per-release highlights and validation evidence
- [Pull request notes](pr-notes/) — the reviewed change description for each
  milestone PR
