Add a parameter to a library with hundreds of existing warnings. PasWeave
can now show you the missing `@param` line and fail CI only for new or
uncertain warnings and errors.

## Find the next fix

Run `pasweave build src --recursive --output build/docs --author-report`.
Open `build/docs/author-report.html` to see the first suggested edit, filter
units and follow a link to the exact declaration. The report works offline
beside the generated HTML. Publish just the `html/` or `markdown/` directory.

The terminal shows all errors and up to three groups of warnings. Use
`--verbose` for every occurrence, including on unchanged builds. Suggestions
follow your Pascal comment style and leave your source untouched.

## Compare two builds

Run the first command on the base revision and the second after your change.

```sh
pasweave build src --recursive --output build/base
pasweave build src --recursive --output build/docs --baseline=build/base/diagnostics.json --fail-on=new-warning
```

Generate both snapshots with v0.9.5 and matching project settings.
Remove `--fail-on=new-warning` for an advisory comparison. The default
error policy and `--fail-on=warning` still work without a baseline.
