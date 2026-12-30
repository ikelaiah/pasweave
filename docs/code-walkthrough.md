# A declaration's journey through PasWeave

PasWeave reads Pascal source, builds a documentation model, validates it,
and renders that model into several formats. The model is the common language
between the parser, validation, and renderers: a renderer does not need to
understand FPC's parser tree.

This guide is a reading path for contributors. For setup and commands, use
[building from source](building-from-source.md) and
[CONTRIBUTING.md](../CONTRIBUTING.md).

## Start with something you can inspect

From the repository root, after `make`, run:

```text
build/bin/pasweave build tests/fixtures/SimpleUnit.pas --output build/walkthrough
```

In PowerShell, use `build\bin\pasweave.exe` for the executable. Open
`build/walkthrough/html/units/SimpleUnit.html` and find `Add`. Compare its
declaration and documentation with
[the source fixture](../tests/fixtures/SimpleUnit.pas), then find the same
symbol in `build/walkthrough/api-model.json` and
`build/walkthrough/markdown/units/SimpleUnit.md`.

This fixture intentionally includes undocumented declarations: the index
reports 3 of 7 API symbols documented. No coverage minimum is set, so the
build succeeds without a coverage error.
Run the command again to see `[up-to-date]`; add `--clean` when you want to
trace parsing and rendering again.

## Follow the build

Read these entry points in order; you do not need to read every helper first.

| Step | Read | What to follow |
|---|---|---|
| 1. Enter the CLI | [pasweave.lpr](../src/pasweave.lpr), then [RunPasWeave](../src/cli/PasWeave.CLI.pas) | Dispatch the command and map failures to process exit codes. |
| 2. Resolve options | [TBuildOptions](../src/cli/PasWeave.CLI.Options.pas) and [LoadProjectConfig](../src/cli/PasWeave.Config.pas) | Apply defaults, the config file, then explicit CLI values. |
| 3. Decide whether to rebuild | `TBuildPipeline.Run` in the CLI, [PasWeave.Incremental](../src/incremental/PasWeave.Incremental.pas), and [PasWeave.Output](../src/incremental/PasWeave.Output.pas) | Validate input, fingerprint it, and check the previous manifest before parsing. |
| 4. Build the model | [BuildProject](../src/parser/PasWeave.Parser.pas), then [PasWeave.FPCAdapter](../src/parser/PasWeave.FPCAdapter.pas) | Discover files, parse through `fcl-passrc`, and convert declarations into model objects. |
| 5. Attach meaning | [PasWeave.Comments](../src/parser/PasWeave.Comments.pas) and [PasWeave.Validation](../src/validation/PasWeave.Validation.pas) | Normalize documentation, interpret directives, resolve references, and report authoring problems. |
| 6. Produce output | `TBuildPipeline.RenderAndReport` in the CLI | Write JSON, diagnostics, Markdown, and HTML; remove stale owned outputs and write the manifest last. |

For `Add`, the adapter creates a `TDocSymbol` with a declaration, source
location, parameter names, and return-value information. Its `(* ... *)` comment
becomes Markdown prose plus `TDocDirective` entries for `@param`, `@returns`,
and `@see`. Validation resolves references in the assembled project; the
renderers use the resulting model to build links and pages.

Inspect [PasWeave.Model](../src/model/PasWeave.Model.pas) alongside these steps.
Its interface is the best place to learn which information survives parsing.
The [parser integration guide](parser-integration.md) explains the FPC boundary;
[ADR-0001](decisions/0001-model-driven-authoring-validation.md) explains why
authoring validation works on the model.

## Ownership and state

Free Pascal object ownership is explicit here:

- `BuildProject` returns a project the caller must free, normally in
  `try..finally`.
- `TDocProject` owns its units and diagnostics. Each `TDocUnit` owns its
  symbols. Each `TDocSymbol` owns its directive and relationship objects and
  string lists. Free the project once; do not separately free objects already
  owned by these lists.
- Temporary option objects and returned lists have separate lifetimes.
  Read the function's ownership comment and pair creation with `try..finally`.
- The output ledger and visibility policy are process-wide state. The CLI
  initializes them for a build. Tests that alter visibility must restore it;
  callers must not assume these APIs support concurrent builds in one process.
- `RunBuild` owns `TBuildOptions`; `TBuildPipeline` borrows it and owns the
  project, prior manifest, and imported Lazarus settings for one attempt.

Keep parser-specific objects within the adapter. Put shared rendering rules
in [PasWeave.Render.Support](../src/render/PasWeave.Render.Support.pas) and
link construction in [PasWeave.Render.Links](../src/render/PasWeave.Render.Links.pas),
so HTML and Markdown agree. Use the output helpers for generated files so
atomic writes and manifest ownership remain consistent.

## Where to make a change

| Change | Implementation starting point | Regression coverage |
|---|---|---|
| CLI or config behavior | `PasWeave.CLI`, `PasWeave.Config` | [test_cli](../tests/test_cli.pas), [ConfigTests](../tests/PasWeave.ConfigTests.pas) |
| Pascal declaration support | `PasWeave.FPCAdapter`, `PasWeave.FPCAdapter.Symbols` | A small source fixture and model assertions in [test_pasweave](../tests/test_pasweave.pas) |
| Documentation directives or diagnostics | `PasWeave.Comments`, `PasWeave.Validation` | [ValidationTests](../tests/PasWeave.ValidationTests.pas) and comment fixtures |
| Links, anchors, and navigation | `PasWeave.Render.Links`, the affected renderer | [NavigationTests](../tests/PasWeave.NavigationTests.pas) and example goldens |
| Incremental behavior or output ownership | `PasWeave.Incremental`, `PasWeave.Output` | [IncrementalTests](../tests/PasWeave.IncrementalTests.pas), plus CLI tests for exit codes and messaging |

Before fixing a bug, add the smallest input that demonstrates it and assert
the observable result. For a configuration bug, that may be a JSON string
and an expected error; for a parser bug, it is usually a tiny Pascal unit
and an expected symbol. A change to user-visible behavior also needs a
compiled-CLI check when it affects arguments, diagnostics, or exit codes.

Run `make test` for both test programs. The runner also compares the checked-in
example output byte for byte. Regenerate goldens only for intentional output
changes, following the [golden-output policy](../CONTRIBUTING.md#golden-output).

When changing the generated browser experience, inspect it in a browser too:
string assertions cannot establish that search, keyboard interaction, or
layout works. See the [HTML renderer guide](html-renderer.md) for that contract.
