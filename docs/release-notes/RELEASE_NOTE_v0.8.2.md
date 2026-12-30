This patch keeps examples and paragraphs intact when you generate docs
from Pascal comments. It also makes symbol lookup usable on smaller screens.

## Authoring

- A line containing only `///` separates paragraphs in Markdown and HTML.
  A physical blank source line still ends a documentation group.
- Backtick and tilde fences protect literal tags such as `@param` in
  examples. A longer outer fence can contain a shorter example fence.
  Real directives following the closing fence still work.
- HTML nests authored headings under the unit or symbol heading. Fenced
  examples and declarations start directly on the first code line.

See the [comment guide](https://github.com/ikelaiah/pasweave/blob/v0.8.2/docs/documentation-comments.md) for an example.

## Reading

- On narrow screens, search uses a full row and the header scrolls away.
  Symbol names have a full line on phones, with unit and kind alongside
  each other below. Long Pascal declarations wrap within their panels.
- The symbol index shows the owning type for methods and fields.
  Letter links follow the selected categories. Browse API omits categories
  with no symbols.
- Search filters start collapsed on smaller screens. Choosing a result on
  the current page dismisses the panel and focuses the destination.
  Search previews stop before display math.

Run your usual build command to regenerate both formats. The version change
invalidates the previous incremental build. Existing symbol URLs and the
default comment syntax are unchanged.
