# Link related packages

Build the dependency first. Publish its html/ directory at a stable HTTPS
address. Keep its api-model.json locally beside the consuming build.

```sh
pasweave build library --output=libdocs
pasweave build app --reference=libdocs/api-model.json=https://docs.example.org/library/v2
```

In a Pascal comment, write `@see Travel.Scale` on its own line. Both HTML and
Markdown link to the generated library declaration. No requests are made at
build time. Opening an external link requires access to that site. Keep the
model and deployed HTML on the same revision. The model may contain private
comments, so distribute only the site to readers.

Repeat the option for more packages. Use fully qualified names. Local names
take priority. Private members, ambiguous overloads and names in multiple
external models remain unlinked and receive the usual unresolved reference
warning. External links currently apply to @see, not signature tokens.
Use plain HTTPS hosts and simple paths without credentials, ports or queries.

In a site with more than five units, filter the directory by unit name or
summary. A namespace selector appears when at least two units share a dotted
prefix and there are units outside that group. Press Escape in the filter
to reset both controls. The full directory remains available without scripts.
