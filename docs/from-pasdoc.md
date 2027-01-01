# Try PasWeave alongside PasDoc

Choose a unit with a documented routine and an example. Keep your published
site available. Run these commands in a trusted checkout.

~~~sh
pasweave inspect src --recursive
pasweave build src --recursive --compat=pasdoc --output build/pasweave-trial --author-report
~~~

Inspection looks for parenthesized tags in all three comment styles. It
reports recognized tags and points to declarations needing review. It
writes no files. The build reads adjacent `{ ... }` and `(* ... *)` blocks
by default. Add `--doc-comments=all` to include `///`. Counts may differ
because of the selected styles. Neither command edits Pascal source.

For a Lazarus package, replace `src --recursive` with the package filename.
Reproduce exclusions, include paths and defines using
[discovery](source-discovery.md) and [compiler settings](compiler-aware-parsing.md).
Check the selected conditional branches before comparing symbol counts.

## Preview a conversion

~~~pascal
(* @abstract(Convert metres to @link(TDistance kilometres).)
   @param(Metres Distance in metres.)
   @returns(The converted distance.)
*)
function Convert(Metres: Double): TDistance;
~~~

Open `build/pasweave-trial/html/index.html` and find the routine. If
`TDistance` is visible and unique, **kilometres** links to its definition.
The parameter and return descriptions appear beneath the declaration.
Check `markdown/units/` for the equivalent Markdown. Use
`--markdown-target=docsprout` when [publishing a manual](docsprout.md).
The [two-unit example](../tests/fixtures/pasdoc/Travel.pas) exercises all
supported tag families.

| PasDoc spelling | Published result |
|---|---|
| `@abstract(text)` | Introductory prose in place. Put this first for summaries. |
| `@link(Name)`, `@link(Unit.Name caption)` | Local reference with an optional plain label |
| `@code(text)`, `@bold(text)`, `@italic(text)` | Inline code or emphasis |
| `@url(https://example.org/ caption)` | HTTP or HTTPS link with an optional plain label |
| `@param(Name description)`, `@returns(description)` | Validated parameter and return descriptions |
| `@raises(Exception description)`, `@seealso(Unit.Name)` | Exception and related API sections |
| `@longcode(#...#)`, `@longcode(...)`, `@preformatted(...)` | Pascal or plain fenced example |

## Review before publishing

In `build/pasweave-trial/author-report.html`, look for **PW412**. The
original expression remains in the Markdown when the converter cannot
represent it. Qualify ambiguous names, check visibility, and rewrite unsupported
formatting as Markdown. Resolved links use PasWeave anchors. Update external
bookmarks before changing publication roots. The JSON model retains the
original comment in `rawDocumentation`.

The converter handles balanced parentheses, multiline descriptions and
inline tags inside descriptions. It skips Markdown code spans, fenced blocks
and dollar-delimited math. Use plain labels and simple emphasis. Use native
Markdown for complex nesting. Use fences for examples containing unbalanced
parentheses or literal directive lines. Parenthesized containers the converter
does not recognize, such as lists or tables, stay together for review.
Counts describe expressions visited, excluding nested content of preserved
containers. Bare tags, file inclusion, macros, automatic linking and external
package resolution are outside this subset. No PasDoc command is executed.

## Keep the setting

Add `"compatibility": "pasdoc"` to `pasweave.json` for bare `build` and
`serve` commands. Run `pasweave build --config=pasweave.json --compat=native`
to compare the default behavior. Changing modes invalidates the cached build.
Create separate warning baselines for the two modes.
