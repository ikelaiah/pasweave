# Generated output

A successful build writes a self-contained documentation bundle:

```text
build/docs/
├── api-model.json
├── author-report.html    (with --author-report)
├── diagnostics.json
├── manifest.json
├── html/
│   ├── index.html
│   ├── symbols.html
│   ├── assets/
│   │   ├── app.js
│   │   ├── diagram.js
│   │   ├── katex/
│   │   ├── math.js
│   │   ├── mermaid/
│   │   ├── search-index.js
│   │   └── site.css
│   └── units/
│       └── SimpleUnit.html
└── markdown/
    ├── index.md
    └── units/
        └── SimpleUnit.md
```

## Static HTML

Open `html/index.html` directly in a browser. The generated site needs no web
server or network connection; its KaTeX and Mermaid runtimes, styles, fonts,
and licenses are included in the output.

The HTML site provides:

- a responsive project overview and linked unit pages;
- inline type members with signatures and links to inherited methods;
- a model-derived symbol index page with category filters;
- searchable API symbols with unit, kind, visibility, and documentation-status
  filters;
- stable symbol anchors and repository source links when configured;
- a System / Light / Dark reader theme control that persists explicit choices
  when storage is available;
- safely rendered documentation prose and escaped Pascal declarations;
- offline KaTeX rendering, with invalid expressions left readable as source;
- linked project-dependency and type-relationship diagrams with accessible
  text fallbacks, zoom, pan, reset, keyboard controls, and independent state;
- build diagnostics and documentation-coverage totals.

Private and strict-private symbols remain in `api-model.json` but are omitted
from the generated API pages. See the [HTML renderer notes](html-renderer.md)
for the rendering, search, safety, theme, branding, and Markdown-subset
contracts.

## Markdown

`markdown/index.md` contains project totals, documentation coverage, links to
each successfully parsed unit with a short introduction when available,
and a link to `markdown/diagnostics.md` when there are warnings or errors.
Failed sources appear up front. Unit pages contain:

- source and interface-dependency information;
- linked public and protected symbols;
- declared members and inherited methods grouped by their declaring type;
- overload-aware anchors and fenced Pascal declarations;
- preserved Markdown and mathematical delimiters;
- parameter, return, exception, deprecation, version, and see-also sections;
- a visible warning for each undocumented API symbol.

The default `--markdown-target=github` keeps the stable HTML-compatible
symbol IDs. Choose `--markdown-target=docsprout` for heading-based links,
nested notes and compact directive labels. See the [DocSprout guide](docsprout.md)
to publish a combined API reference and tutorial.

## JSON model and diagnostics

`api-model.json` is deterministic, human-readable UTF-8 JSON. It contains the
parser-independent project, unit, symbol, directive, and diagnostic models.

Use the `kind` property to classify a symbol. Treat its ID as opaque.
Some overloaded methods keep historical routine IDs for stable bookmarks.
The member lists reuse the original symbols, so inherited appearances do
not increase declaration counts or coverage.

Enums contain `enumValues` in source order. Each nested constant has its
own ID, source, declaration, documentation and `parentSymbolId`. Values
are absent from the top-level symbol list. Routine and method declarations
with resolved references include `signatureReferences`. Each entry gives
`text`, its one-based UTF-8 byte `position` within `declaration`,
`isDefault` and `targetSymbolId`. Resolve these IDs against both unit
symbols and nested values. The JSON model includes private declarations.
The renderers filter destinations using the active visibility policy.

Class and interface symbols expose a `typeRelationships` array. Each entry
records:

- `kind` (`inherits` or `implements`);
- the typed-AST `targetName`;
- its source-like `displayName`;
- a stable `targetSymbolId` when the target resolves inside the documented
  project.

An empty target ID is an explicit unresolved result. Routine symbols also
expose parser-derived `parameterNames` and `hasReturnValue`. Directive objects
contain `targetSymbolId` for a resolved project-local `@see`; an empty value is
deliberately unresolved.

When source links are configured, the top-level model records the normalized
`repositoryUrl` and `sourceLinkTemplate`. The effective branding tokens
(`projectMark`, `themeAccent`, `themeAccentAlt`, and `themeFont`) are recorded
alongside them. `configurationSource` names the `pasweave.json` file used, and
`configuration` records the effective options with absolute filesystem
arguments shortened to their final component. Absolute source roots are
shown as `.`. The fingerprint still uses full paths. See the [project configuration guide](project-configuration.md).

`diagnostics.json` keeps schema version 1 and adds `comparisonVersion`,
`context` and `omittedSources`. Each authoring warning records `symbolId`,
`symbolKind`, `qualifiedName`, `signature`, `ownerCount`, `subject`,
`subjectOrder` and `commentStyle`. With a baseline each warning has a
`change` value. The top-level `comparison` object counts `new`, `existing`,
`resolved`, `uncertain` and `unverified` occurrences. See the
[comparison rules](authoring-feedback.md#how-matches-work).

Keep the model, diagnostics, author report and manifest in your build workspace. Publish the HTML or Markdown tree after
reviewing source comments, links and diagnostics.

The terminal summary counts the API symbols included by the visibility policy.
This excludes unit declarations. The coverage gate includes units. Both a
full build and a cache hit report the HTML and Markdown entry paths.

## Incremental builds and manifest

`manifest.json` records the deterministic list of generated pages and assets
(each with a SHA-256 and size) plus the input fingerprint used to decide
whether a build can be skipped. It is also the ownership proof for stale-output
removal. See [safe incremental builds](incremental-builds.md) for the cache key,
clean-build path, interruption recovery, and invalidation rules.

## Exit codes

| Code | Meaning |
|---|---|
| `0` | No diagnostic met the configured `--fail-on` severity |
| `1` | Usable output was produced with a failing diagnostic |
| `2` | Command-line or input error |
| `3` | Unexpected internal failure |

`--fail-on=error` is the default. `--fail-on=warning` also fails on authoring
feedback. `--fail-on=new-warning` requires a compatible `--baseline` and fails
on errors, new warnings or uncertain matches. Add `--verbose` for every
diagnostic occurrence.

All generated HTML, CSS, JavaScript, search-index, Markdown, and JSON files use
deterministic UTF-8 output with LF line endings.
