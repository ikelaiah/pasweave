# Try PasWeave alongside PasDoc

Choose a unit with overloaded routines, a parent class and a documented
example. Keep the published PasDoc site available while comparing the pages.

```sh
pasweave inspect src --recursive
pasweave build src --recursive --output build/pasweave-trial --author-report
```

For a Lazarus package, substitute the package filename for `src --recursive`.
For a source list, reproduce exclusions, include paths and defines using
[discovery](source-discovery.md) and [compiler settings](compiler-aware-parsing.md).
Check the selected conditional branches before comparing symbol counts.

PasWeave reads adjacent `{ ... }` and `(* ... *)` blocks by default. Check
ordinary comments as well as documentation markers. Pass
`--doc-comments=brace,paren,slash` if the project also uses `///`.
Compare PasDoc inline formatting and links against the supported
[comment syntax](documentation-comments.md). For example, use Markdown
backticks for inline code and a fenced block for a multi-line example.
Review unsupported tags manually.

Open `build/pasweave-trial/html/index.html`. Search for a method with a
parameter type and confirm the signature and declaring type. Compare the
Markdown example too. Copy fresh links from the trial pages and update
external references before switching publication roots. PasDoc fragments
and PasWeave symbol IDs use different formats.
