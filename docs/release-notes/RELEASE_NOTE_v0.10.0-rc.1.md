Try the candidate in a separate output directory before replacing a published site.

```sh
pasweave build --config=pasweave.json --output build/trial --clean
```

- Validate your configuration, API model, diagnostics and manifest against the published JSON schemas.
- Reuse version 1 configurations and saved declaration and section links. Configuration files must contain a single JSON document.
- Cache hits now verify output checksums. This adds disk reads and catches edits that leave the file size unchanged.
- Cleanup preserves edited stale pages. Review leftover files before publishing. Rebuilds still replace active generated paths.

See the [upgrade guide](https://github.com/ikelaiah/pasweave/blob/v0.10.0-rc.1/docs/upgrading.md) for warning baselines and DocSprout checks.
