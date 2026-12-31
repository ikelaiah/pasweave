Build a copy of your site in an empty directory and review the result before publishing.

```sh
pasweave build src --output build/trial
```

- See the build outcome, coverage and output paths before individual suggestions. Missing parameter documentation now has a separate total.
- Spot extra HTML and Markdown unit pages even on cached builds. PasWeave leaves edited obsolete pages in place and lists them for review.
- Search by parameter type to distinguish overloads. Clear filters without losing your query.
- Use an ordinary output directory. PasWeave rejects linked output paths that could redirect generated files.

Read the [upgrade guide](https://github.com/ikelaiah/pasweave/blob/v0.10.0-rc.2/docs/upgrading.md) before replacing your published site.
