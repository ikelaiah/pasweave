# Publish a version and review API changes

Keep each release in its own directory. Build the first command on the old
revision, then repeat on the new revision with the same compiler settings.

```sh
pasweave build src --output=site --site-version=v1
pasweave build src --output=site --site-version=v2
pasweave diff site/versions/v1/api-model.json site/versions/v2/api-model.json --output=changes
```

Publish the html/ or markdown/ subtrees from each version. The label appears
in the project name. Keep model files as private CI artifacts because they
can contain private declarations and original comments. A label starts with
a digit or v and accepts up to 64 ASCII letters, digits, dots, hyphens and
underscores. Use distinct labels even on case-insensitive filesystems.

Open changes/index.html for review or attach changes/index.md to a PR.
Add `--fail-on-breaking` to exit 1 after writing the reports when a public
declaration changed or disappeared. Exit 2 indicates a usage or input error.

The comparison excludes private declarations and their children. It compares
formatted declarations, kinds and visibility within each qualified name,
including enum values. Matching overloads cancel first. A single unmatched
pair counts as a change. Multiple unmatched overloads appear as removals and
additions so reviewers can decide which ones correspond. Renames appear as
a removal plus an addition. Documentation edits alone do not count.
Treat changes as review candidates. For example a parameter rename may be
harmless and a new overload may make a call ambiguous. Run downstream builds
to check source compatibility.
