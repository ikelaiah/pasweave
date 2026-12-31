# Public contracts for the v0.10 release candidate

Use these rules when integrating PasWeave with a build, editor or documentation
site. [Try an upgrade](upgrading.md) in a separate output directory first.

## Commands and automation

| Command | What scripts can rely on |
|---|---|
| `pasweave --version` | Prints `PasWeave` followed by the application version. |
| `pasweave inspect` | Reviews inputs and comment styles without generating a site. |
| `pasweave build` | Generates the [output tree](generated-output.md) and evaluates the requested quality gates, including on cache hits. |

The option list in `pasweave --help` goes with these specifications.

- [Configuration](project-configuration.md) defines names, types and defaults.
  Load a file explicitly with `--config`. Command-line values override it.
  The first use of a repeated option replaces the configured list. Later uses
  add entries. The default comment styles remain `brace,paren`.
- [Discovery](source-discovery.md), [compiler settings](compiler-aware-parsing.md)
  and [Lazarus inputs](lazarus-projects.md) define source selection.
- [Source links](navigation-and-source-traceability.md) and
  [DocSprout](docsprout.md) describe publishing options.
- [Authoring feedback](authoring-feedback.md) defines PW000 and PW401–PW411,
  their severity, coverage and baseline policy. Use the code and structured
  fields in diagnostics.json. Wording, progress lines and timings may change.

Exit 0 means the policy passed. Exit 1 means a diagnostic failed the policy
and output is available for inspection. Exit 2 indicates an invocation or
input problem. Exit 3 indicates an unexpected internal failure. Publish only
after exit 0 and review any extra files before copying the site.

## JSON version 1

| File | Contract |
|---|---|
| [pasweave.json](../schemas/pasweave.schema.json) | Closed configuration keys. Use an editor schema association outside the file. |
| [api-model.json](../schemas/api-model.schema.json) | Units, declarations, relationships, signature references and documentation. |
| [diagnostics.json](../schemas/diagnostics.schema.json) | Current report and comparison snapshots from v0.9.5 onward. |
| [manifest.json](../schemas/manifest.schema.json) | Generated paths, checksums and build counts. Treat the fingerprint as opaque. |

These Draft 2020-12 schemas describe the current file structure. The CLI checks
paths, compiler targets, comment combinations and other semantic constraints.
Use `version` for configuration and `schemaVersion` for outputs.
Check `comparisonVersion` separately before comparing warnings.

Readers should ignore unknown output fields. Optional fields, new commands
and opt-in flags can be added compatibly. Reject unsupported versions.
Removing required data, changing a field type or meaning, or expanding a
closed enumeration requires a new schema version. Changing an existing
default, exit status, code meaning or supported route requires a migration
plan before release. After 1.0, breaking changes require a major release.

## Links that survive a rebuild

Keep the same publication root. Link to `html/units/<unit>.html` or
`markdown/units/<unit>.md` using the emitted spelling. Copy the generated
fragment. The `symbol-` prefix identifies declarations including individual
overloads. The `note-` prefix identifies a section within its owning comment.
Line moves alone should preserve these links. Renaming a unit, changing a
signature or editing a heading can change them. Reordering duplicate headings
can change which one a numbered fragment selects. DocSprout assigns its own
heading IDs. HTML classes and the search index are implementation details.

## Safety boundaries

Build reviewed sources into a dedicated, trusted directory without symlinks
or junctions. Keep the manifest under the same control as the output.
[Incremental cleanup](incremental-builds.md) checks recorded paths and hashes.
An edited stale page may remain in the tree. Review it before publishing.
Active generated paths can still be overwritten on rebuild.

Review repository URLs and project paths before building third-party code.
PasWeave escapes HTML declarations, generates diagram links from the model
and ships local rendering assets. KaTeX runs with trust disabled. Mermaid
enables links for generated diagrams. Keep arbitrary diagram input out of
that renderer. Review Markdown in the destination publisher, whose raw HTML
and link policies can differ from the built-in HTML renderer.
