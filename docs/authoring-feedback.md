# Authoring feedback and reference integrity

## Check what the build will include

Run this from the project directory with the same input and options you plan
to publish. The audit reads the sources without writing a site or cache.

```sh
pasweave inspect src --audit
pasweave inspect src --audit --verbose
```

Use plain `inspect` to explore **all** comment styles and PasDoc markup.
Use `inspect --audit` to check **the selected build settings**. For example,
a default audit reads brace and parenthesized blocks and reports adjacent
`///` notes as excluded. Add `--doc-comments=all` to check that alternative.
Neither command changes your source files.

Start with omitted files and errors. The description count uses the same
visible indexed declarations as the build summary. A coverage threshold
also counts unit descriptions. The audit reports unresolved or ambiguous
`@see` warnings (PW406) and generated target, anchor and route errors
(PW407–PW410). It checks the model before rendering. It does not crawl a
published site, fetch URLs or compile examples.

### Check which declaration a comment describes

| Finding | What to check |
|---|---|
| Blank line before declaration | Read the code on both sides. A note may describe the preceding declaration. Move public prose directly above its intended owner. |
| Trailing comment | Move public notes above the declaration on their own line. |
| Excluded style | Confirm the comment is public before converting it or changing the project's styles. |

The preview shows five examples per category. Use `--verbose` for every
location and warning. Run `pasweave build src --author-report` to open
**Comments to review** in `build/docs/author-report.html`. Expand a category
and follow the nearby declaration or the source location when configured.
The review list omits comment bodies. Keep the report private.

These are suggestions. A blank line can deliberately protect an internal
note. The check considers a standalone block or slash comment separated
by **one** blank line. It skips compiler directives, empty blocks, headings
that repeat the declaration name and separators beginning with three
asterisks, hyphens or equals signs. For adjacent groups the location points
to the nearest fragment. The trailing check uses the limits described below.
The audit does not prove that every comment has an owner.

Review suggestions never count as new warnings. Validation errors return
1. Use `--fail-on=warning` or `--min-documentation-coverage=80` for stricter
checks. Invalid options return 2. Baselines and HTML reports require `build`.

### Compare the same source with three tools

The [FieldNotes fixture](../tests/fixtures/audit/FieldNotes.pas) has a record,
two fields, two overloaded procedures, an unresolved reference and several
notes with deliberately different placement. On Linux with no external XML,
the following checks searched the generated pages for the fixture text.

| Content | PasWeave HTML and Markdown | PasDoc 1.0.4 HTML | FPDoc 3.2.2 HTML |
|---|---|---|---|
| Record and field descriptions | Both | Both | Neither |
| Two overload descriptions | Both | Both | Neither |
| Note after a field semicolon | Excluded | Excluded | Excluded |
| Note separated by a blank line | Excluded | Included | Excluded |
| Triple-slash note | Excluded | Included | Excluded |

FPDoc normally receives descriptions through XML. This exercise measures
what a source-only migration preserves. PasWeave's regression checks also
verify the two distinct overload IDs, the association of each description
with its signature and the fenced example in HTML and Markdown.

To repeat the comparison from the repository root, use fresh output folders.

```sh
unit=tests/fixtures/audit/FieldNotes.pas
pasweave inspect "$unit" --audit
pasweave build "$unit" --author-report --output build/audit-pw
mkdir -p build/audit-pd build/audit-fp
pasdoc -D FPC -E build/audit-pd "$unit"
fpdoc --format=html --package=trial --output=build/audit-fp --input="$unit"
```

## Review excluded comments

Run `pasweave inspect MyPackage.lpk --verbose` to see file names, line
numbers and comment styles. Check the source before enabling more styles.
For example, a library may use `///` for private notes alongside public
`{ ... }` and `(* ... *)` blocks.

The default build counts visible, indexed API declarations with a nonempty
`///` comment immediately above them. A blank line or compiler directive
breaks the association. The count is a prompt to review the source, not a
prediction of coverage. A comment may contain only a parameter tag.
Explicit style selections suppress this automatic count. Inspection also
includes units, so its totals can differ.

If all three styles belong in your site, run
`pasweave build MyPackage.lpk --doc-comments=all`. If you prefer the defaults,
move only the public descriptions into standalone Pascal blocks.

### Notes after a declaration

Run `pasweave inspect src --verbose` to locate possible trailing notes such as
`X: Integer; { horizontal coordinate }`. Inspection checks simple same-line
brace and parenthesized blocks after a semicolon. It skips lines containing
quotes or double slashes and does not try to interpret every Pascal expression.
Move public notes above the declaration. Trailing notes remain excluded even
with `--doc-comments=all`.

## Find the next fix

```sh
pasweave build src --recursive --output build/docs --author-report
```

Read the terminal for errors and omitted files first. The first three
warning groups show a declaration, location and suggested edit. Each
group covers one code on one declaration. The terminal shows up to two
subjects per suggestion. Use `--verbose` for every occurrence and
`diagnostics.json` for automation. An unchanged build repeats the feedback.

Open `build/docs/author-report.html` beside the generated `html/` folder.
Expand a unit to see its affected declarations. Use the filter to narrow
the list, then clear it to see all units again. Disclosures and links work
without JavaScript. Links open the exact API declaration and, when
configured, its [source](navigation-and-source-traceability.md). Hidden declarations have local
locations only. The report may include private names. Publish only the
`html/` or `markdown/` tree.

A missing description and a warning count different things. A routine can
have excellent introductory prose and still need a parameter description.
Missing prose alone adds no warning. The API count excludes unit
declarations. A configured CI coverage threshold includes them and is
shown separately.

## Compare a change with a trusted build

On the base revision, save a snapshot outside the next output folder.

```sh
pasweave build src --recursive --output build/base
```

After editing the same project, compare against the saved file.

```sh
pasweave build src --recursive --output build/docs --author-report --baseline=build/base/diagnostics.json
```

Try the [ScaleProbe fixture](../tests/fixtures/feedback/ScaleProbe.pas).
Use its path instead of `src` in both commands. Add `Offset` after
`Factor` in the interface and implementation. The existing `Factor`
warning stays visible. The new warning suggests adding this line inside
the existing `(* ... *)` comment.

```pascal
  @param Offset <describe Offset>
```

Replace the placeholder with your explanation. Rebuild against the same
baseline to confirm zero new warnings. PasWeave never edits Pascal files.
An undocumented declaration gets a complete block suggestion, using
braces by default. Slash comments require explicit opt-in.

### How matches work

- PasWeave matches the declaration ID, warning code and case-insensitive
  subject first. Each occurrence matches once. Moving a declaration or
  changing the checkout location leaves the match intact.
- When a signature changes, PasWeave can match by kind and qualified name
  if there is exactly one such declaration in both builds. Warning-free
  overloads count. An ambiguous match is **uncertain** and the prior
  occurrence is **unverified**. Review the signatures before accepting it.
- A previous warning with no current match is **resolved** in a complete
  build. If parsing omitted sources, unmatched previous warnings remain
  **unverified**. A partial build cannot serve as a baseline.

Use the same logical project name, compiler target, defines, build mode,
visibility, comment styles and discovery settings. Set `--project-name`
explicitly if the source directory name differs between checkouts.
Presentation options and output locations can differ. In CI, save the
base file as a trusted artifact and use the same target for each pair of
builds. Generate separate baselines for Windows and Linux.

## Diagnostic contract

Every diagnostic has a stable `code`, a severity, a source location, a
message, and optional details. The supported severities are:

| Severity | Meaning | Default exit behaviour |
|---|---|---|
| `warning` | Actionable documentation feedback; output remains useful. | Does not fail the build. |
| `error` | A parse, output-integrity, or configured-policy defect. | Fails the build. |

These codes are stable through v1.0.0:

| Code | Severity | Meaning |
|---|---|---|
| `PW000` | error | Generic parser or adapter diagnostic retained from earlier pipeline stages. |
| `PW401` | warning | A parsed routine parameter has no matching `@param`. |
| `PW402` | warning | More than one `@param` documents the same parsed parameter. |
| `PW403` | warning | An `@param` subject is absent from the parsed signature. |
| `PW404` | warning | `@returns` is attached to a declaration that does not return a value. |
| `PW405` | warning | A value-returning routine has conflicting multiple `@returns` directives. |
| `PW406` | warning | A project-local `@see` reference is unresolved or ambiguous. |
| `PW407` | error | A stored generated link target cannot be rendered safely. |
| `PW408` | error | Two rendered symbols would have the same generated anchor. |
| `PW409` | error | Two generated unit pages would use the same route. |
| `PW410` | error | A generated unit page has no stable route from the project index. |
| `PW411` | error | The configured documentation-coverage minimum was not reached. |
| `PW412` | warning | [PasDoc markup](from-pasdoc.md) needs review. The original expression is retained. |

Directive diagnostics use their declaration's source position. PasWeave does
not pretend to know an individual directive column after a documentation group
has been normalized.

## Directive validation

For parsed routine, method, constructor, and destructor signatures, every
parsed parameter needs exactly one case-insensitive `@param` entry. Extra,
missing, and duplicate entries each receive their own code above.

`@returns` is valid only for declarations that the FPC parser identifies as
value-returning. One `@returns` is permitted; two or more conflict. PasWeave
does not require every function to have `@returns`, because concise API prose
can already state the result.

`@see` is deliberately conservative. A qualified reference must identify one
symbol in the documented project. An unqualified reference first searches the
current unit and then the documented units named by its interface `uses`
clause. It never guesses across unrelated units or external dependencies.
Ambiguous, private, and unavailable targets retain an empty `targetSymbolId`
and render as code rather than a misleading link.

The rule set is independent of comment syntax. It applies identically to the
default `{ ... }` and `(* ... *)` forms and the optional `///` form.

## Output integrity

Before output is written, PasWeave validates routes and anchors implied by the
model. Duplicate anchors, duplicate case-insensitive page routes, missing
generated parent targets, and unit pages without a stable index route are
errors. Generated HTML and Markdown consume `@see.targetSymbolId` directly;
they do not independently re-resolve prose references.

## CI policy

| Build option | When the build exits 1 |
|---|---|
| `--fail-on=error` (default) | Any error |
| `--fail-on=warning` | Any error or warning |
| `--baseline=FILE --fail-on=new-warning` | Any error, new warning or uncertain match |

Comparison alone is advisory. Pass these comparison options on the command
line. A missing required file, malformed snapshot, incompatible build or
baseline inside the output directory exits 2. Regenerate older snapshots
from the base revision using v0.9.5 with matching settings.

`--min-documentation-coverage` accepts an integer from 0 to
100 and emits `PW411` when renderable documented symbols fall below it.
Coverage includes every effectively renderable symbol, including a unit symbol,
and excludes private and strict-private declarations and children of such
declarations.

Every build writes both `api-model.json` and `diagnostics.json`. The latter is
a compact model-derived artifact with schema version, ordered diagnostics, and
warning/error counts. It is suitable for CI reporting without scraping
Markdown or HTML.

## Real-project audit

A v0.9.5 build of the [pinned mathlib-fp tree](mathlib-fp-validation.md)
with the default Pascal comment styles produced 2,978 symbols and 50
Markdown and HTML unit pages with zero errors. The 2,846 warnings
comprised 2,842 missing parameters (`PW401`), two unknown parameters
(`PW403`) and two invalid `@returns` directives (`PW404`). The build
exited 0 under the default error-only policy. Projects that want those
findings to block CI can opt into `--fail-on=warning`.
