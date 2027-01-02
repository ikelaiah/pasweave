# Real-project build measurements

## Can I document Lazarus with one command?

Yes, on the [tested checkout](compatibility.md#build-the-lazarus-component-library).
Run `pasweave build lcl/lclbase.lpk` from its root. The native build produced
**208 unit pages and 35,611 symbols** across LCLBase, LazUtils and FreeType.
It reported 18,634 documentation warnings and zero errors. A cache hit and
a second clean build reproduced every output byte on Linux.

For a package-by-package comparison, the table below uses only the units
listed by each package. This explains why LCLBase has 120 units here.

### Unit pages and elapsed time

| Source set | PasWeave | PasDoc | FPDoc |
|---|---|---|---|
| LazUtils | 67/67 · 2.07 s | Review · 67/67 · 52.66 s | Review · 67/67 · 4.20 s |
| LCLBase | 120/120 · 10.50 s | Review · 120/120 · 24.44 s | 120/120 · 26.64 s |
| SynEdit | 94/94 · 2.92 s | Review · 94/94 · 6.24 s | Failed · 0/94 |
| FCL-DB | 121/121 · 3.91 s | 121/121 · 9.36 s | 121/121 · 8.93 s |

Each cell shows matching unit pages and the **median of five clean builds**.
All five runs produced the same page counts and status for each tool and
project. **Review** means the tool returned a nonzero exit code or logged
an error. FPDoc reported a nested generic parsing error in LazUtils despite
returning success. It stopped with an invalid type cast on SynEdit, so the
table omits that failure time.

[Download all 60 measurements](benchmarks-v0.21.0.csv) for individual times,
peak memory, output sizes, exit codes and page counts. The script rotated the
generator order each round and ran one process at a time on a Linux x86-64
cloud host with an Intel Xeon Platinum 8573C. It used fresh output directories
and allowed the operating system to cache source files.

Page counts cannot establish declaration or documentation completeness.
PasWeave 0.21.0 generated HTML, Markdown and JSON. PasDoc 1.0.4 and FPDoc
3.2.2 generated HTML without external XML. The
[measured PasWeave revision](https://github.com/ikelaiah/pasweave/commit/d092cb42d5a6dd1f7c00c7bbf2bab8332a2b4e01)
used FPC 3.2.2 and `-O2`. It predates a change that disables inlining in
the HTML entity writer for compatibility with FPC 3.3.1. PasDoc used
`-D FPC` to skip Delphi-only includes.

### Repeat the comparison

Use the [pinned Lazarus sources](https://github.com/fpc/Lazarus/tree/f2564c6c1b9050ba3c016fc8554f1664cc951bf7)
and [FCL-DB sources](https://github.com/fpc/FPCSource/tree/72eb1bc500bdb43881d8b7c37d99a61cf9a076ba/packages/fcl-db).
From the PasWeave repository root with the checkouts in the locations
used by the [CI workflow](../.github/workflows/pages.yml), run

```sh
make FPC="fpc -B -O2"
python3 scripts/compare-generators.py \
  --pasweave build/bin/pasweave --pasdoc pasdoc --fpdoc fpdoc \
  --lazarus build/compatibility/lazarus \
  --database build/compatibility/database/packages/fcl-db \
  --runs 5 --report build/comparison
```

Choose a new report directory. Omit either competitor to skip it.
The script rotates tool order and creates fresh output directories. Open
`results.json` for median, range, command lines, binary hashes, output bytes,
exit codes and missing or unexpected pages. Linux records peak RSS in KiB.
Read the accompanying logs before comparing times. PasWeave errors or page
mismatches fail the command. Competitor outcomes are recorded separately.

Inputs come from the Lazarus package XML and literal `P.Targets.AddUnit`
entries in FCL-DB's `fpmake.pp`. The script does not execute the build
script or evaluate target conditions. It selects the default `dbf_str.pas`
and excludes example programs and alternative translations. A recursive
scan of the full source directory includes conflicting translations.

## Clean and incremental builds


Run from the repository root with the [pinned checkouts](../.github/workflows/pages.yml).
Use the same compiler, options, machine and project revisions on both sides.
The CLI must have its offline assets installed. Choose a new CSV filename.

```sh
python3 scripts/benchmark.py build/bin/pasweave --runs 5 \
  --bgra build/compatibility/bgra \
  --fcl build/compatibility/fpc/packages/fcl-json/src \
  --math build/compatibility/math --csv build/timings.csv
```

The script copies sources to a disposable directory, times normal invocations
with fresh output and repeated invocations with the same input, and records
wall seconds. On Linux the RSS column uses KiB from wait4. Small programs can
inherit the launcher's memory high-water mark. Windows records time only.
For FCL JSON and mathlib-fp it also places a description above a declaration,
checks the changed model and compares every generated file against a forced
clean build. Release PRs exercise these two workloads on Ubuntu and Windows.
Times are observations. A difference in generated content fails the check.

## What changed in v0.10.2

The first instrumented v0.10.1 BGRABitmap build spent 11.6 s on input and
model construction, 16.7 s on feedback and JSON, 18.0 s on Markdown and
48.9 s on HTML. Every unit page rebuilt the same project-wide search filters.
Parent lookups also repeatedly scanned thousands of symbols. The new build
shares filters across unit pages, indexes IDs and source lines and holds
one unit or diagnostic JSON tree at a time. A changed input still triggers
project-wide resolution and rendering. Byte-identical files retain their
timestamps on verified incremental rebuilds.

## Cross-generator reference

These are planning measurements on Linux x86-64 with FPC 3.2.2, prior to
the optimizations. PasWeave was compiled with `-O2`. Times are medians of
three runs with rotating order except BGRABitmap, measured once. Each tool
used a fresh output directory. PasDoc and FPDoc generated HTML without
external XML descriptions. PasWeave also produced Markdown, diagnostics,
the API model, manifest and offline assets. These are complete workflows
with different output requirements.

| Source | PasWeave 0.10.1 | PasDoc 1.0.4 | FPDoc 3.2.2 |
|---|---:|---:|---:|
| FCL JSON, 9 units | 1.58 s | 0.52 s | 0.85 s |
| mathlib-fp, 50 units | 4.91 s | 3.20 s | EInvalidCast on all attempts |
| BGRABitmap NoLCL, 112 units | 81.25 s | 31.26 s, exit 3 | 14.88 s |

PasWeave consumed the original NoLCL package. Both comparison tools received
the 112 source paths from a previous model, the package include directory
and the BGRABITMAP_DONT_USE_LCL and BGRABITMAP_DONT_USE_LAZFREETYPE defines.
This comparison cannot independently detect units absent from that list.
PasDoc produced all 112 pages but reported 37 conditional evaluation warnings.
All three tools exposed eight TBGRABitmap.NewBitmap signatures.

## Exploratory probes

These are selected sources on Linux with FPC 3.2.2, outside the supported
project matrix. Counts describe extraction only. Source warnings remain.

| Revision | Inputs | Result |
|---|---|---|
| [Castle Game Engine e4d7630](https://github.com/castle-engine/castle-engine/tree/e4d763040565c46a54de7977cd7cc95faa1ebba7/src/base) | CastleParameters, CastleClassUtils, CastleColors with local and common includes | 3 of 3 units, 368 symbols |
| [LazUtils f2564c6](https://github.com/fpc/Lazarus/tree/f2564c6c1b9050ba3c016fc8554f1664cc951bf7/components/lazutils) | LazFileUtils and LazUTF8 with Unix includes | 2 of 2 units, 216 symbols |
| [FPC 72eb1bc](https://github.com/fpc/FPCSource/tree/72eb1bc500bdb43881d8b7c37d99a61cf9a076ba/packages/rtl-generics/src) | rtl-generics/src with its inc directory on the include path | 5 of 6 units, 673 symbols, exit 1 |

The 3.2.2 parser rejects `^TArray<TItem>` at line 143 of
`generics.dictionariesh.inc` in the newer FPC checkout. PasWeave reports
the include location and identifies the omitted `generics.collections.pas`.
Treat this output as incomplete.

## v0.14.0 migration trial

These are local Linux measurements of the PasDoc subset. Run
`pasweave build INPUT --compat=pasdoc --author-report --clean` and read the
migration counts and diagnostics. Use the same source sets
for native and compatibility builds. The Castle sample uses the three units
listed above. The self-build uses `src --recursive`.

| Input | Units | Converted tags | PW412 reviews |
|---|---:|---:|---:|
| Castle Game Engine sample | 3 | 109 | 48 |
| BGRABitmap NoLCL | 112 | 85 | 25 |
| FCL JSON | 9 | 0 | 0 |
| mathlib-fp | 50 | 0 | 0 |
| PasWeave source snapshot | 38 | 7 | 0 |

On these inputs, the native trial produced identical generated file hashes
to v0.13.0 on the same sources, excluding the versioned manifest. Counts
measure recognized expressions, including nested tags. A preserved outer tag
can contain several more tags. Other warnings, such as missing descriptions
of routine parameters, remain separate from migration reviews.

Local clean-build medians in seconds, five alternating runs per version
with the same compiler, inputs and output policy (`build INPUT --clean`).
The candidate was the initial v0.14.0 PR build in native mode. These
measurements include process startup and writing the generated files.

| Input | v0.13.0 | v0.14.0 candidate | Change |
|---|---:|---:|---:|
| FCL JSON | 0.759 | 0.727 | −4.2% |
| mathlib-fp | 2.565 | 2.488 | −3.0% |
| BGRABitmap NoLCL | 15.665 | 16.087 | +2.7% |

Small differences can reflect host load. The largest measured slowdown was
within the 5% budget. The release workflow independently measures the PR
base and candidate on the same Linux runner.
