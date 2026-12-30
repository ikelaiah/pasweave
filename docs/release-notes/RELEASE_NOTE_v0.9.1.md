Open the right unit straight from the project index. PasWeave now shows
each unit's introduction in HTML and Markdown. Larger HTML directories
have a filter, and Pascal examples have a copy button.

## Build your reference

```sh
pasweave build src --output build/api
```

The CLI reports both entry pages and API coverage even when nothing changed.
If a shallow search misses nested Pascal files, it suggests a command to try.
When a unit fails, the summary names the omitted source. Detailed Markdown
diagnostics have their own linked page.

## Publish tutorials with the API

```sh
pasweave build src --output build/manual --markdown-target=docsprout
```

The new target uses heading links for DocSprout, including distinct links
for overloads. Follow the [publishing guide](https://github.com/ikelaiah/pasweave/blob/v0.9.1/docs/docsprout.md)
to combine generated pages and handwritten guides in a searchable offline manual.

## Compatibility

Standalone HTML and default Markdown keep their symbol anchors. Pascal
`{ ... }` and `(* ... *)` comments remain the defaults. Use
`--doc-comments=slash` for a library written with `///`.

Absolute source roots no longer appear on the reader pages. The JSON model
shortens absolute configuration paths. Retain the original project
configuration to reproduce the build.
