# Project configuration

A project can commit one `pasweave.json` file and reproduce a build without
restating stable options on every command line:

~~~text
pasweave build --config=pasweave.json
~~~

The file is declarative data only. It cannot run scripts, load plugins, fetch
remote resources, or expand environment variables; those stay out of scope
through `v1.0.0`.

## Start with a working example

Save this as `pasweave.json` in the repository root:

~~~json
{
  "version": 1,
  "source": "examples/documented-api",
  "output": "build/configured-api",
  "project": {"name": "My first API docs"}
}
~~~

Run `build/bin/pasweave build --config=pasweave.json` (on Windows,
`build\bin\pasweave.exe build --config=pasweave.json`), then open
`build/configured-api/html/index.html`. The example documents all 8 public
API symbols. For your own project, change `source` to your source directory.

## Initialize and preview

Run `pasweave init` in a trusted checkout. PasWeave chooses a single Lazarus
package or project in the current directory, then looks for `src/`, then
loose Pascal units in the current directory. With multiple projects, choose
one explicitly, as in `pasweave init packages/widgets.lpk`. You can also
name a unit or directory. Directories other than `.` enable recursive discovery.
An existing `pasweave.json` is never overwritten.

Bare `pasweave build`, `pasweave inspect` and `pasweave serve` read the current
directory's `pasweave.json`. Review its source and output paths first.
When passing build or inspect arguments, include `--config=pasweave.json`
to use that file alongside your overrides.

Open http://127.0.0.1:8080/ after starting `pasweave serve`. Set the
`PASWEAVE_PORT` environment variable before starting to change the port.
While the page is open it checks for edits every two seconds. The tab title
flags a failed rebuild. Check the terminal for details, then save a fix.
Use Ctrl+C to stop. Only generated HTML site files are served on loopback.
The reload script stays out of published files. Use a regular static server
for deployment.

## Precedence

Set `"compatibility": "pasdoc"` to [convert PasDoc tags](from-pasdoc.md).
The default is `"native"`. Override with `--compat=native` or `--compat=pasdoc`.

Values are applied in this order, lowest first:

1. documented defaults (`comments: brace,paren`, `visibility: public`, output
   `build/docs`, failure threshold `error`);
2. the project configuration file;
3. explicit command-line options.

Command-line options therefore always win. For repeatable options
(`include`, `exclude`, `unitPaths`, `includePaths`, `defines`,
`packagePaths`), the first command-line instance replaces the configured list
rather than appending to it. `--no-recursive` overrides
`discovery.recursive: true`, and `--visibility` overrides the configured
policy.

One positional input also overrides `source`, whether it appears before or
after `--config`. A second positional input is an error. For example:

~~~text
pasweave build tests/fixtures/SimpleUnit.pas --config=pasweave.json
~~~

## Paths

Every path in the file is relative to the directory containing
`pasweave.json`:

- `source` (input unit, directory, or Lazarus project/package, with `.` for the configuration directory);
- `output` (generated documentation root);
- `compiler.unitPaths`, `compiler.includePaths`, `compiler.packagePaths`.

Absolute paths and parent traversal that escapes the configuration directory
are rejected to keep committed paths portable. This validates path spelling;
it is not a filesystem sandbox for symbolic links or referenced Pascal and
Lazarus files. Command-line paths resolve from the working directory and are
not subject to the configuration file's relative-path restriction.

Discovery globs are relative to the **source directory**, not the configuration
directory. With `"source": "src"`, use `"include": ["**"]` to select all source
paths; `"include": ["src/**"]` would select a nested `src` directory instead.

## Schema (version 1)

Keys are case-sensitive at every level: use `source`, not `Source`, and
`targetOs`, not `targetOS`. Unknown keys and wrong types are errors.
`version` and `coverage.minimum` require integers; fractional and out-of-range
numbers are rejected rather than rounded or truncated.

This fuller example documents a directory. Add only the compiler search
paths that exist in your project:

~~~json
{
  "version": 1,
  "source": "src",
  "output": "build/docs",
  "comments": "brace,paren",
  "visibility": "public",
  "project": {
    "name": "My API",
    "mark": "API",
    "repositoryUrl": "https://github.com/example/project",
    "sourceLinkTemplate": "blob/main/{path}#L{line}",
    "theme": {
      "accent": "#7c3aed",
      "accent2": "#0e7490",
      "font": "Avenir Next"
    }
  },
  "discovery": {
    "recursive": true,
    "include": ["**"],
    "exclude": ["generated/**", "vendor/**"]
  },
  "compiler": {
    "unitPaths": ["packages/core/src"],
    "includePaths": ["include"],
    "defines": ["USE_FAST_MATH"],
    "targetOs": "linux",
    "targetCpu": "aarch64"
  },
  "coverage": {
    "minimum": 90,
    "failOn": "warning"
  }
}
~~~

For a Lazarus input, use a separate configuration like this (adjust the file
and package paths to your project):

~~~json
{
  "version": 1,
  "source": "Application.lpi",
  "output": "build/docs",
  "compiler": {
    "buildMode": "Release",
    "packagePaths": ["packages"]
  }
}
~~~

`compiler.buildMode` and `compiler.packagePaths` require an `.lpi` or `.lpk`
input. Directory discovery settings (`recursive`, `include`, `exclude`) do
not apply to Lazarus inputs; their project/package files supply the source
list. See [Lazarus projects](lazarus-projects.md) for build-mode selection.

| Key | Meaning |
|---|---|
| `version` | Required; must be `1`. |
| `source` | Input to document when no positional input is given. |
| `output` | Output root; default `build/docs`. |
| `comments` | Defaults to `brace,paren`. Choose `brace`, `paren`, `slash`, a comma-separated set, or `all`. |
| `visibility` | `public` (default) documents the public API only; `all` also documents private and strict-private declarations. |
| `project.name` | Display title; otherwise derived from the input. |
| `project.mark` | 1–4 character header mark. |
| `project.repositoryUrl` | Repository origin; must be paired with `project.sourceLinkTemplate`. |
| `project.sourceLinkTemplate` | Repository-relative template with `{path}` and `{line}`. |
| `project.theme.*` | Accent colors and body font; same validation as the CLI options. |
| `discovery.recursive` | Enables recursive discovery; `--no-recursive` overrides it. |
| `discovery.include` / `exclude` | Repeatable globs with the same rules as `--include`/`--exclude`; exclusions win. |
| `compiler.unitPaths` / `includePaths` | Search paths, validated to exist. |
| `compiler.defines` | Conditional defines; plain Pascal identifiers. |
| `compiler.targetOs` / `targetCpu` | Normalized like `--target-os`/`--target-cpu`. |
| `compiler.buildMode` | Required for `.lpi` inputs when no default mode is unique. |
| `compiler.packagePaths` | Additional Lazarus package roots. |
| `coverage.minimum` | Documentation coverage gate (`0`–`100`). |
| `coverage.failOn` | `error` (default) or `warning`. |

## Reproducibility

The effective normalized configuration is written to `api-model.json` as
`configuration`, alongside `configurationSource` (the file path, or empty when
none was used). Absolute path options use the final component in the model.
The CLI-only `--markdown-target` defaults to `github`. The configuration file is also part of the incremental build
fingerprint, so editing it invalidates cached output. Combined with
`manifest.json`, a recorded build can be reproduced from the same commit,
configuration file, and command line.

## Validation and errors

Configuration problems are input errors: the CLI exits with code `2` and
prints a message naming the offending key, for example
`unknown configuration key: project.naem` or
`compiler.targetOs is not a supported FPC target: plan9`. Invalid JSON, a
missing file, an unsupported `version`, absolute paths, and escaping path
traversal are rejected the same way.

`pasweave build --help` lists `--config`, `--visibility`, and `--no-recursive`.

## Examples

Document a directory with committed sources and links:

~~~text
pasweave build --config=pasweave.json
~~~

Override the title for one run without editing the file:

~~~text
pasweave build --config=pasweave.json --project-name "Nightly API"
~~~

Document internal declarations too (the private members are rendered, and
coverage follows the same population):

~~~text
pasweave build --config=pasweave.json --visibility=all --clean
~~~

See [FPDoc description imports](from-fpdoc.md) for `fpdoc.paths` and `fpdoc.merge`.
