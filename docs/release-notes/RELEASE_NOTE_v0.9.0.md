PasWeave now reads standalone `{ ... }` and `(* ... *)` comments directly above Pascal declarations by default. Use either form for short descriptions, Markdown tutorials, equations, and code examples in HTML and Markdown.

## Before you upgrade

**Projects without an explicit comment selection will publish different comments.** To keep the previous `///` behavior, pass `--doc-comments=slash` or set `"comments": "slash"` in your loaded project configuration. Use `--doc-comments=all` for projects that mix all three styles. Explicit selections keep their meaning.

Review existing blocks before publishing. A section heading, license header, or disabled declaration directly above a symbol can appear in the manual. Keep internal notes on ordinary `//` lines or separate them from declarations with a blank line.

## Inspect your project

```sh
pasweave inspect src --verbose
pasweave build src --output docs
```

The new read-only `inspect` command counts candidate declarations by style and flags comments worth reviewing. Use `--verbose` to see every candidate location. The flags are advisory and leave the text intact.

## Examples and fixes

- The [scientific example](https://github.com/ikelaiah/pasweave/blob/v0.9.0/examples/scientific-api/Scientific.Core.pas) demonstrates a working `AngleBetween` example and explains the zero-vector case.
- A trailing comment on one declaration no longer hides the standalone documentation for the next one.
- With all styles enabled, a TeX closing brace at the end of a `///` line stays inside that comment.

See the [comment guide](https://github.com/ikelaiah/pasweave/blob/v0.9.0/docs/documentation-comments.md) for association rules and migration options.
