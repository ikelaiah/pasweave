Generate searchable offline HTML, linked Markdown and a JSON model from your Pascal source in one command.

```sh
pasweave build src
```

Open `build/docs/html/index.html` or `build/docs/markdown/index.md`. For a Lazarus package, replace `src` with the path to its `.lpk` file. PasWeave reads `{ ... }` and `(* ... *)` by default. Use `--doc-comments=slash` for projects that use only `///`.

## What changed since v0.9.6

- **Find the right overload.** Search by parameter type, compare signatures and clear filters without losing your query.
- **Review a build before publishing.** See the outcome, coverage, output paths and missing parameter total before individual suggestions. Review extra unit pages even when the build passes.
- **Recover incomplete output.** PasWeave verifies the manifest and generated files before reusing them. The portable Windows build also tracks bundled fonts and scripts. Rebuilds preserve edited obsolete pages and reserve temporary files exclusively.
- **Integrate with CI.** Use the [version 1 JSON schemas](https://github.com/ikelaiah/pasweave/tree/v0.10.0/schemas) and [documented contracts](https://github.com/ikelaiah/pasweave/blob/v0.10.0/docs/contracts.md) to validate configuration, API data, diagnostics and manifests.

## Upgrading

Version 1 project configurations still work. Use one JSON object per configuration file. The first build after a version change refreshes the cache, including when moving from RC3. Run the same command again to check for `[up-to-date]`.

Use a dedicated output folder without symlinks or junctions. Rebuilds replace active generated files. Publish only the reviewed HTML or Markdown tree. See the [upgrade guide](https://github.com/ikelaiah/pasweave/blob/v0.10.0/docs/upgrading.md) for saved links, warning baselines and DocSprout manuals.

## Platforms

Download `pasweave.exe` and its SHA-256 checksum below for Windows x86-64. Linux users can [build from source](https://github.com/ikelaiah/pasweave/blob/v0.10.0/docs/building-from-source.md). Both platforms are tested with Free Pascal 3.2.2 against pinned versions of BGRABitmap NoLCL, FCL JSON and mathlib-fp.
