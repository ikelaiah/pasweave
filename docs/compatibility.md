# Free Pascal and Lazarus compatibility

## Lazarus

### Build the Lazarus Component Library

From the [tested Lazarus checkout](https://github.com/fpc/Lazarus/tree/f2564c6c1b9050ba3c016fc8554f1664cc951bf7),
keep `lcl`, `components/freetype` and `components/lazutils` together. Run

```sh
pasweave build lcl/lclbase.lpk
```

The package graph contains 208 units including dependencies. Open
`build/docs/html/units/Forms.html` or `build/docs/markdown/units/Forms.md`
and find `TForm`. Run `pasweave inspect lcl/lclbase.lpk --verbose` to see paths.

A dependency marked `FPMake` without a package filename is external.
References into packages such as `chm` or `fcl-image` may remain unlinked.
An ordinary missing Lazarus package still stops the build. Restore its
sources or pass `--package-path` pointing at its package directory.

See [large-project measurements](performance.md) for individual package checks.

### Build BGRABitmap

From the root of the [tested BGRABitmap checkout](https://github.com/bgrabitmap/bgrabitmap/tree/9fcf69f23580f843689752fbcc85ab0720c9632b), run

```sh
pasweave build bgrabitmap/bgrabitmappack4nolcl.lpk
```

Open `build/docs/html/index.html` or `build/docs/markdown/index.md`.
Find `TBGRABitmap`, follow its parent to `TBGRANoGUIBitmap`, then look for
`RebuildBitmap` among the inherited methods. The eight declared `NewBitmap`
overloads have separate links.

Use `pasweave inspect bgrabitmap/bgrabitmappack4nolcl.lpk --verbose` to
check settings without writing files. On a checkout without FCL package
sources expect 109 listed units, three additional units and 40 listed
includes. Includes contribute declarations to their containing units.

### Understand the result

- **External FCL.** A name-only FCL dependency can use the compiler's
  standard library. PasWeave can document the local interface without
  importing FCL source. Links to unavailable types remain plain text.
  A local package or explicit filename takes precedence.
- **Missing package.** Supply the folder with the required package sources.
  For the regular GUI variant, point to your Lazarus tree with
  `pasweave inspect bgrabitmap/bgrabitmappack.lpk --package-path=/path/to/lazarus`.
  The GUI variant has a different dependency graph and is outside the
  tested NoLCL result. Unknown packages, missing explicit files, cycles
  and ambiguous references are input errors (exit 2).
- **Documentation warnings.** Missing parameter descriptions can produce many
  warnings on a complete build. The default policy passes when there are
  no errors. Use `--author-report` to review suggestions locally. Publish
  only the reviewed `html/` or `markdown/` directory.
- **Partial build.** Review the omitted files and errors before publishing.
  Exit 1 can also indicate a failed warning or coverage policy.
  [Authoring feedback](authoring-feedback.md) explains each policy.
- **Unexpected declarations.** Check the selected mode, target, defines
  and search paths with `--verbose`. Explicit CLI compiler settings override
  imported categories. [Lazarus inputs](lazarus-projects.md) lists supported
  XML settings, macros and search order.

## Projects checked

Each row refers to the pinned checkout and command shown. Counts describe
Linux x86-64 with FPC 3.2.2 and default comment settings. These are
interface parsing checks. Documentation warnings describe authoring work.

| Checkout | Input after `pasweave build` | Units | Symbols | Warnings |
|---|---|---:|---:|---:|
| [BGRABitmap](https://github.com/bgrabitmap/bgrabitmap/tree/9fcf69f23580f843689752fbcc85ab0720c9632b) | `bgrabitmap/bgrabitmappack4nolcl.lpk` | 112 | 15,704 | 17,669 |
| [FPCSource](https://github.com/fpc/FPCSource/tree/0d122c49534b480be9284c21bd60b53d99904346/packages/fcl-json/src) | `packages/fcl-json/src` | 9 | 992 | 685 |
| [mathlib-fp](https://github.com/ikelaiah/mathlib-fp/tree/b5aea1c2d841fd82f9e98cb770c00fc04c2d9b17) | `src --recursive` | 50 | 2,978 | 2,846 |

All three produced zero errors. The Linux reference compile of
`bgrabitmap.pas` with `-dBGRABITMAP_DONT_USE_LCL` and
`-dBGRABITMAP_DONT_USE_LAZFREETYPE` produced a PPU referencing
`BGRANoGUIBitmap` with eight `NewBitmap` overloads. The FPC JSON check
covers the string and stream forms of `GetJSON`. For mathlib-fp, see
[the validation history](mathlib-fp-validation.md).

## Additional compatibility probes

See the [v0.10.2 measurements and limitations](performance.md) for the tested
LazUtils, Castle Game Engine and FPC generics sources. If an include fails,
the diagnostic points into that file and **Omitted sources** identifies the
unit that could not be published.

## Platforms for v0.10.0

| Host | Compiler | Delivery and checks |
|---|---|---|
| Windows x86-64 | FPC 3.2.2 | [Portable EXE and SHA-256](https://github.com/ikelaiah/pasweave/releases), [Windows CI](https://github.com/ikelaiah/pasweave/actions/workflows/release-windows.yml) |
| Linux x86-64 | FPC 3.2.2 | [Build from source](building-from-source.md), [Linux CI](https://github.com/ikelaiah/pasweave/actions/workflows/pages.yml) |

Both jobs check clean, cached and repeated clean output for the pinned
NoLCL, FCL JSON and mathlib-fp sources. They compare a smaller project
against the same [reference hashes](../scripts/compatibility-hashes.json).
The fixture fixes the target to Linux x86-64 and covers CRLF input,
mixed separators, spaces, UTF-8 prose, a local include and a mixed-case
sibling unit. The checks cover JSON, HTML, Markdown and JavaScript including
search data. The cache manifest includes machine paths in its fingerprint
and is excluded. Native builds can select different conditional branches.

The supported parser is FPC's `fcl-passrc` with an emphasis on ObjFPC unit
interfaces. Delphi-specific extensions, arbitrary compiler flags and
Lazarus IDE plugins have no general compatibility guarantee. See
[parser integration](parser-integration.md) and [compiler settings](compiler-aware-parsing.md).
An experimental [FPC 3.3.1 snapshot](https://github.com/fpc/FPCSource/tree/72eb1bc500bdb43881d8b7c37d99a61cf9a076ba)
also passed the CLI and Pascal suites locally on Linux x86-64. The
[manual snapshot workflow](../.github/workflows/compiler-snapshot.yml)
pins this revision. Other development snapshots remain unverified.
Linux has no packaged download yet.

## Reproduce the checks

Use fresh checkouts at the revisions above. The optional corpus checks
write `build/docs` under each supplied directory. Omit the three source
arguments to run only the isolated fixture.

```sh
python3 scripts/check-compatibility.py build/bin/pasweave \
  --bgra /path/to/bgrabitmap \
  --fcl /path/to/FPCSource/packages/fcl-json/src \
  --math /path/to/mathlib-fp
```
