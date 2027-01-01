# Static HTML renderer

PasWeave's HTML renderer consumes only the parser-independent documentation
model. A build writes a self-contained site beneath `html/`:

```text
html/
├── index.html
├── symbols.html
├── assets/
│   ├── app.js
│   ├── diagram.js
│   ├── katex/
│   │   ├── fonts/
│   │   ├── katex.min.css
│   │   ├── katex.min.js
│   │   └── LICENSE
│   ├── math.js
│   ├── mermaid/
│   │   ├── mermaid.tiny.js
│   │   └── LICENSE
│   ├── search-index.js
│   └── site.css
└── units/
    └── UnitName.html
```

The site works when `index.html` is opened directly from disk. Search data is
assigned by `search-index.js` rather than fetched as JSON, so browser security
rules for `file://` URLs do not disable search.

## Rendering contract

- The project index reports parsed declaration totals, a public API symbol
  total, and documentation coverage, and links to every successfully parsed
  unit. "Public API symbols" counts the same
  browsable population as the symbol index (renderable non-unit symbols),
  so the units count remains separate and coverage stays consistent with the
  index.
- Unit pages render public, protected, published, automated, and
  strict-protected API. Private and strict-private symbols, including members
  beneath private parents, remain JSON-only.
- A short project summary leads into the linked units and their introductions.
  For more than five units a filter searches names and introductions.
  Without JavaScript all units remain visible. API categories, diagrams and
  detailed diagnostics follow. Omitted sources appear at the top.
- Pascal examples offer a copy button. When clipboard permission is unavailable,
  the button selects the code for manual copying.
- A generated `symbols.html` symbol index lists every renderable non-unit
  API symbol, ordered by name and grouped into A–Z and `#` sections, with
  category filters for types, routines, members, constants, and variables.
- Every page header exposes a persistent **Symbols Index** destination alongside
  the units destination, and a keyboard-accessible reader theme control.
- HTML and default Markdown use the same stable symbol anchors.
- Resolved dependency, parent, `@see`, inheritance, and implementation targets
  use model identities and those same anchors; unresolved targets remain
  visible as plain text rather than becoming guessed links.
- Declarations and documentation text are HTML-escaped.
- Documentation links are limited to `http:`, `https:`, `mailto:`, fragment,
  and relative targets; active schemes such as `javascript:`, `data:`, and
  `vbscript:` never become clickable links.
- Build diagnostics survive partial parsing and appear on the project index.
- The index maps every parsed unit and every project-local interface
  dependency into a linked flowchart. Dependencies outside the documented
  project remain on unit pages and are not invented as graph nodes.
- The index maps explicit class inheritance, interface inheritance, and
  interface implementation from resolved model relationships. Resolved nodes
  link to stable symbol anchors; unresolved targets are labeled rather than
  guessed.
- Every output is deterministic UTF-8 without a byte-order mark and uses LF
  line endings.

## Unit and on-page navigation

At widths of 1000 CSS pixels and above, the unit page keeps navigation
beside the reading column as you scroll. Narrower screens place it above
the unit description. **Switch unit** lists every parsed unit in alphabetical
order. **On this page** links to the unit's top-level notes and nonempty API
groups. Both use native HTML links and work with scripting disabled.

With JavaScript enabled, **Symbols in this unit** lists declarations in
reading order. Open it on a phone or use the expanded list on desktop.
Type part of a name, parameter type or return type. Overloads show their
signatures, so you can choose the right declaration. Press **↓** to focus
the first match, **Enter** to follow it, or **Esc** in the field to clear
the query. On narrow screens the list closes after you select a symbol.
The filter searches all declarations even when only the first 40 links
are visible. **Show more symbols** adds up to 40 more and focuses the first
new link. The URL still points to the original declaration.

The switcher reuses the established `units/<UnitName>.html` filenames, and the
category links reuse the existing `#types`, `#routines`, `#members`, and
`#values` section IDs. Symbol IDs are unchanged. The project index remains the
canonical table of all units, coverage, and architectural relationships.

The complete unit list is ordinary HTML inside a native `details` element.
Without JavaScript, a reader opens the disclosure and follows any unit link in
two actions. With the local application script available, opening the switcher
focuses its labelled filter; the live status reports the number of matching
units, ArrowDown enters the visible links, ArrowDown and ArrowUp wrap through
them, and Escape closes the disclosure and returns focus to its summary.
Enter follows the focused native link.

The list is height-bounded and scrollable for large projects. At 760 CSS pixels
or below, the switcher and category navigator stack; at 480 CSS pixels or
below, the disclosure panel participates in normal layout so it cannot extend
beyond the phone viewport. Above 960 CSS pixels the page reserves space for
the sticky header when following a link. On smaller screens the header
scrolls with the page. Long declarations wrap at 760 CSS pixels and below.
The first Markdown heading in a unit or symbol starts one level below
the enclosing heading. Subsequent headings keep their relative depth
within the available HTML levels. Use the link beside any heading to share
its section. The first top-level unit lesson appears under the unit summary
on the index. **All sections** leads to **On this page** when there are more.
Routine examples remain with their declarations.

Filtering and enhanced Arrow-key movement require JavaScript. With scripting
disabled, the complete alphabetical unit list and all category links remain
usable, while global symbol search is unavailable. The navigator lists top-level unit lessons followed by API groups.

## Signature navigation

A routine's detailed declaration links named parameter and result types
and simple enum defaults. Copying the text keeps the Pascal syntax intact.
The lookup checks enclosing types, the current unit and its interface
dependencies. Explicitly qualified names select the named unit. Distinct
overloads keep their own links. Ambiguous names, unrendered targets,
external types, expressions and unsupported specializations stay plain.

Use `gsFriendly` or `TGreetingStyle.gsFriendly` to find a value in the
greeting example. The **enum value** search filter shows choices from
visible enums. Following a default from code or search focuses its row,
where a link leads back to the owning type. The links work offline with
JavaScript disabled. Search requires JavaScript.

## Member navigation

Type articles show a compact declaration header and keep their full notes.
**Declared here** lists visible members. **Inherited from** links to each
declaring ancestor, nearest first. Each signature leads to one declaration.
Long introductions have a **Jump to members** link. Lists with more than ten
entries and both local and inherited members offer **Jump to inherited
methods**. All links work without JavaScript.

## Symbol index

Every build writes `symbols.html` beside the project index. It is derived
entirely from the documentation model and requires no manually maintained index
data. The page lists every renderable symbol except units themselves, so the
five category filters match the roadmap contract exactly: types, routines,
members, constants, and variables.

Use **Filter symbols** to narrow the index by name or unit. For example,
type `Scientific.Core` in the scientific showcase and select only **Routines**.
Try `Scientific.Core.AngleBetween` for an exact destination. The count
and alphabet update together. **Esc** clears the text and keeps your category
choices. Use the header search to look inside notes or signatures.

Members show their owning type to distinguish repeated names. Symbols are
sorted case-insensitively by name, then grouped into ordinary HTML
letter sections. Names beginning with `_`, digits, or other non-letter
characters are grouped under a `#` section. A letter bar links each present
section, and every entry links to its stable unit page and symbol anchor. The
complete list is server-rendered, so a reader can browse the whole index with
JavaScript disabled. The local application script adds category checkboxes that
hide non-matching entries, empty letter sections and their jump links, and
announce the live filtered count through a polite status. Category deep links
such as `symbols.html#types` pre-select that filter when the script is
available.

The project index introduces the page through a **Browse API** section placed
after the unit directory. A link opens the symbol index
with the total symbol count. Each category link opens its matching filter. The header also persists a **Symbols Index** link on every
generated page, including unit pages, while global search remains the fastest
known-name lookup and the project index remains the canonical unit and
architecture overview.

## Reader themes

Every page embeds a small dependency-free bootstrap in `<head>` that reads a
persisted reader choice from local storage and publishes it as `data-theme` on
the root element before the stylesheet applies. Valid choices are `system`,
`light`, and `dark`; the default is `system`. Reading is wrapped in a
`try/catch`, so rejected or unavailable storage, including documentation opened
directly through `file://`, safely falls back to the system scheme.

The stylesheet tokenizes every color and typography value as CSS custom
properties. The root default and the `[data-theme="system"]` state use the
light token set and follow `@media (prefers-color-scheme: dark)`; an explicit
`[data-theme="dark"]` applies the dark token set, and an explicit
`[data-theme="light"]` pins the light set regardless of the operating system.
Native controls follow the same choice through the `color-scheme` property.
KaTeX output inherits the active text color, and Mermaid diagrams select their
theme from `data-theme` and re-render when the reader changes scheme, so
mathematics, diagrams, focus states, and contrast stay synchronized without any
remote dependency.

A labelled native select offers **System**, **Light**, and **Dark**. It is
rendered `hidden` and revealed only by the application script, so pages with
scripting disabled simply follow the system color scheme. Changing the select
updates the root attribute immediately, persists the choice when storage is
available, and announces a `pasweave:themechange` event that the diagram
initializer listens for.

## Project branding

Build-time branding is a restrained, validated set of tokens rather than a
theme system. The CLI accepts:

```text
--project-mark=<1-4 alphanumeric characters>
--theme-accent=<#RGB|#RRGGBB|#RRGGBBAA>
--theme-accent-2=<color>
--theme-font=<safe family name>
```

The mark replaces the default `PW` brand mark in the header. The two colors
become the primary and secondary accent tokens, and the font name becomes the
body font family. Dark-mode accent variants are derived deterministically from
the configured colors; the built-in defaults reproduce the original light and
dark schemes. Invalid values are rejected before any output is written, and the
effective tokens are recorded additively in `api-model.json`. Reader-facing
named-theme galleries, arbitrary script injection, and remote theme assets are
explicitly out of scope.

## Unit dependency diagram

The project index embeds deterministic Mermaid flowchart source. Units are
sorted before receiving stable node identifiers; edges follow sorted source
units and their already sorted interface dependency lists. Every graph node
links to the corresponding generated unit page. The initializer also requests
deterministic SVG identifiers from Mermaid.

The text dependency list is ordinary linked HTML and starts expanded. After a
successful diagram render it remains available in a collapsed `details`
element. If JavaScript is disabled, the local runtime is missing, or Mermaid
rejects the graph, the diagram stays hidden and the expanded text list remains
usable. Isolated units are included explicitly.

Only index pages load Mermaid. PasWeave uses the single-file Mermaid Tiny
browser build, so opening `index.html` through `file://` neither requires a
server nor requests lazy-loaded chunks. Mermaid's `securityLevel` is `loose`
to enable node links; diagram source is generated solely from parsed unit
names, fixed prose, and local unit filenames, never from documentation
Markdown or arbitrary HTML.

## Class and interface relationship diagram

The relationship flowchart consumes `typeRelationships` from the independent
model. It does not inspect `declaration` text. Solid arrows point from a class
or interface to its ancestor; dotted arrows point from a class to an
implemented interface. Generic specializations resolve to the generic type
symbol while their complete source-like form remains available in JSON and the
text fallback.

Every resolved node links to its unit page and stable symbol fragment.
Ancestors outside the parsed source set and ambiguous references receive a
separate `[unresolved]` node, so similarly named external references are never
silently merged. Private and effectively private symbols remain excluded from
the rendered diagram under the normal HTML visibility contract.

Like the dependency view, the relationship diagram has an initially expanded
linked HTML list. The shared initializer collapses each fallback only after
that particular Mermaid source has produced an SVG; one failed diagram cannot
hide another diagram's fallback.

## Diagram interaction and fallback

Each successfully rendered diagram receives its own toolbar and view state.
Zoom changes in 25% steps between 50% and 300%; the live percentage is exposed
through an `output` element. Directional buttons pan by 96 pixels, and reset
returns the diagram to 100% at its top-left origin. Controls disable at their
current limits.

The rendered diagram is a labelled, focusable region. With that region
focused, the arrow keys pan, `+` and `-` zoom, and `0` resets. Mouse and pen
users can drag empty diagram space; dragging starts neither from link targets
nor controls, so Mermaid node links retain their normal behavior. Touch input
keeps the browser's native scrolling behavior. Each diagram remains
independent when both architecture views appear on the index.

Both axes can scroll within a height-bounded diagram viewport. Smooth button
and keyboard panning is disabled when the browser reports
`prefers-reduced-motion: reduce`.

The toolbar, help text, and focusable diagram remain hidden until Mermaid has
produced an SVG. The ordinary linked HTML fallback starts expanded in source
markup. It is collapsed only for a successfully rendered diagram, so disabled
JavaScript, a missing runtime, or an individual render failure leaves a
readable non-interactive view without exposing inert controls.

## Search

The offline search index contains one entry per renderable API symbol
and each visible enum value. Entries
include the name, qualified name, symbol kind, unit, visibility,
documentation status, target URL and introductory prose. Authored
headings add section titles, fragments and text. Search checks inline
code and link labels throughout a note. Link destinations, fenced listings
and display math are excluded. All terms must match the declaration
metadata and a single passage in combination. Exact identifiers and
prefixes rank ahead of prose. Each declaration appears once. For example,
`quarter turn` opens the Example section of `Scientific.Core.AngleBetween`.
The name alone opens the declaration. Native unit, kind, visibility, and documentation selects
compose with the query and can also be used without text. The first 24 results appear immediately.
Select **Show more results** for the next 24. From the last visible result,
press Down and Enter to focus the first new match. A new query or filter
starts again at the top. The live status reports the total and visible count.

Entries can also carry a `signature` suffix and an `inheritedBy` list of
qualified type names. Try `Put Boolean` or `TLogWriter.Put` with the
[writer fixture](../tests/fixtures/members/MemberProbe.pas). Child-qualified
matches identify the declaring type. The unit filter always refers to that
declaration. A bare method name returns each declaration once.

Press `/` to focus search, ArrowDown to enter the results, ArrowUp or
ArrowDown to wrap through result links, and Escape to close it. Enter follows
the focused native link. Selecting a result on the same unit dismisses
search and focuses the destination. Results highlight the query or the
first matching term in a short excerpt. **Filters** starts closed at all
widths and shows the number of active filters. At 960 CSS pixels or below
search spans the header width. At 480 CSS pixels
or below the filter fields and Browse API links stack vertically.

## Repository source links

When both repository options are configured, unit and symbol source locations
link to the exact declaration line in HTML and Markdown. The model owns the
normalized repository base and relative template; a shared helper rejects
unsafe source filenames and expands the link before either renderer escapes
it for output. Without configuration, locations remain plain text and existing
output routes are unchanged. See [navigation and source
traceability](navigation-and-source-traceability.md) for the full contract.

## Markdown and mathematics

The dependency-free Markdown conversion covers paragraphs, headings, bullet
and numbered lists, block quotes, fenced code, emphasis, strong text, inline
code, links, and inline or display mathematical delimiters. It does not
attempt to implement every Markdown extension.

`$...$` and standalone `$$...$$` fences are retained in elements marked with
`data-math-inline` and `data-math-display`. A local initializer renders only
those marked elements through KaTeX 0.18.1; PasWeave does not run a broad
auto-render pass over prose or code. KaTeX's default HTML and MathML output is
therefore available without a network connection.

Successful rendering replaces the marked node's content and records
`data-math-rendered="true"`. If KaTeX rejects an expression, its original
delimiters and source remain visible with an error style, a title containing
the parser message, and a console warning. A missing runtime likewise leaves
all source readable. Neither case fails the documentation build.

Inline dollar delimiters follow conservative boundaries to avoid confusing
currency with mathematics: the opening dollar must touch the content on its
right, the closing dollar must touch the content on its left, and the closing
dollar cannot be followed immediately by a digit. Write `\$` for a literal
dollar where the remaining text would otherwise be ambiguous. Double-dollar
display fences must occupy their own lines.

## KaTeX assets

The repository vendors the official KaTeX 0.18.1 browser distribution under
`assets/katex/`, including all CSS-referenced font formats and the upstream MIT
license. A build copies those bytes into `html/assets/katex/`; generated pages
refer only to local paths. See [the third-party notices](../THIRD_PARTY_NOTICES.md)
and [the vendoring record](../assets/katex/README.md) for provenance and
checksums.

When running a repository build, PasWeave discovers `assets/katex/` relative
to the executable or current working directory. A packaged installation may
place the directory beside the executable, under `share/pasweave/katex`, or
set `PASWEAVE_KATEX_ASSETS` to its exact location. The build stops with a clear
error if the required runtime, stylesheet, license, or fonts are absent;
silently producing a partially styled site would violate the offline-output
contract.

The initializer uses `throwOnError: true`, `strict: "warn"`, and
`trust: false`. The generated asset set and page references are deterministic.

## Mermaid assets

The repository vendors Mermaid Tiny 11.16.0 under `assets/mermaid/` with the
upstream MIT license. A build copies both files into
`html/assets/mermaid/`; generated pages refer only to that local runtime. See
[the third-party notices](../THIRD_PARTY_NOTICES.md) and
[the vendoring record](../assets/mermaid/README.md) for provenance and
checksums.

Asset discovery follows the KaTeX strategy: repository builds find the
directory relative to the executable or current working directory, packaged
installations may place it beside the executable or under
`share/pasweave/mermaid`, and `PASWEAVE_MERMAID_ASSETS` may specify the exact
directory. Missing runtime or license files stop the build rather than
silently weakening the offline-output contract.

## Source units

- `PasWeave.Render.HTML` builds pages and the search index.
- `PasWeave.Render.HTML.Markdown` safely converts the supported Markdown
  subset.
- `PasWeave.Render.HTML.Assets` owns the generated stylesheet and JavaScript.
- `PasWeave.SourceLinks` validates and expands renderer-neutral repository
  links.
- `PasWeave.Render.Links` owns shared symbol-target selection.
- `PasWeave.Render.Support` owns renderer-neutral stable anchors.

Brace-comment documentation is not part of the renderer. It remains a parser
dialect decision because ordinary `{ ... }` blocks frequently contain section
labels or implementation notes rather than API prose.

## Find routines by signature

In the scientific showcase, try `takes:Double returns:TDoubleArray`.
The result is `Softmax`. Its parameter is an array of doubles. Type filters
match identifiers inside composite types, ignore case and accept the short
name of a qualified type. They do not expand aliases or infer conversions.
Use multiple terms to require all of them, or add a name, unit or kind filter.

Open `TDoubleArray` and expand **Used by** to follow the return type back to
`Softmax`. The list includes visible declarations with resolved signature
links, including linked default values. Multiple uses in a single declaration
produce one link. Each overload has its own destination. Both features work
from disk with JavaScript enabled. Direct signature links also work without it.
