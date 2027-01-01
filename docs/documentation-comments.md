# Documentation comments

PasWeave reads both traditional Pascal block forms by default. Put the
comment directly above a unit, type, routine, field, property, or other
interface declaration. Both forms support Markdown, math and directives.

```pascal
{ Returns the number of items in the queue. }
function Count: Integer;

(*
  Returns the standard normal probability density.

  $$
  \phi(x) = \frac{1}{\sqrt{2\pi}}e^{-x^2/2}
  $$

  @param X Point at which the density is evaluated.
  @returns The probability density at `X`.
*)
function NormalPDF(const X: Double): Double;
```

## Write a lesson

Give the unit a short opening paragraph. Follow it with a Markdown heading
and a task someone might search for.

```pascal
(*
  Geometry for two-dimensional vectors.

  ## Measuring angles

  AngleBetween returns radians. Multiply by 180 / Pi for degrees.
*)
unit Geometry;
```

The unit listing links to **Measuring angles**. Use deeper headings for
steps within a lesson. Put a worked example in a routine's comment to
keep it beside the declaration. See [AngleBetween](../examples/scientific-api/Scientific.Core.pas)
for a formula, a copyable Pascal example and the expected output.

Explain the result in prose or inline code so readers can search for it.
Headings inside fenced code or display math stay literal. Renaming a
heading changes its link. Keep titles distinct within a note to avoid
numbered fragments.

## Document enum values

Place a standalone block immediately above a value. See the
[greeting example](../examples/documented-api/Demo.Core.pas).

```pascal
TTheme = (
  { Follow the operating system. }
  thSystem,
  (* Use a light background. *)
  thLight,
  { Use a dark background. }
  thDark
);
```

Values keep their declaration order and any explicit assignments.
Only the first value on a line can pick up a preceding comment. A blank
line breaks the association. Use the same comment settings as for the
rest of the unit. A missing value note leaves the name visible without
a warning. Values belong to the enum and do not increase coverage totals.

## Review an existing library

```text
pasweave inspect src --recursive
pasweave inspect src --recursive --verbose
pasweave inspect --config=pasweave.json
```

Inspection uses the build's source discovery, compiler settings, Lazarus inputs
and visibility policy. It examines all three styles together, displays the
styles selected for a build, and counts matching declarations including units.
A mixed group counts once per style present. The counts are candidates for
review. A build using a subset of styles can attach a shorter group.

The report lists declaration locations for possible section headings,
commented-out routine declarations and unit license headers. Use `--verbose`
to list every candidate location. Review the source at those lines before
publishing. The checks are heuristic and leave extraction unchanged.

Inspection writes no files and skips the cache. Review flags are advisory.
Parse errors return status 1, invalid inputs return 2. Coverage and warning
policies apply to `build`. A fresh build without API symbol descriptions
suggests inspection.

## Choose comment styles

| `--doc-comments` | Documentation accepted |
|---|---|
| `brace,paren` (default) | Both Pascal block styles |
| `brace` | Standalone `{ ... }` blocks |
| `paren` | Standalone `(* ... *)` blocks |
| `slash` | Consecutive `///` lines |
| `all` | All three styles |

Explicit options replace the default set. The space-separated form and
comma-separated combinations work too. Save a choice in the
[project configuration](project-configuration.md) with the `comments` key.

```text
pasweave build src
pasweave build src --doc-comments=brace
pasweave build src --doc-comments paren
pasweave build src --doc-comments=slash,brace
pasweave build src --doc-comments=all
```

**Upgrading from v0.8.2** — To keep the former behaviour, use
`--doc-comments=slash` or set `"comments": "slash"` in a file passed with
`--config`. Explicit style selections keep their meaning. Configurations
without `comments` inherit the new default. Existing sources need no rewrite.
Switching styles invalidates the incremental build.

## Association rules

- A group starts on an otherwise blank line. Adjacent enabled blocks merge in
  source order. A blank line outside a block, a disabled comment style, a
  compiler directive or another source token breaks the association.
- Ordinary `//` comments, `{$...}` and `(*$...*)` directives, and trailing
  field comments do not become documentation.
- Keep internal notes separate. A block such as `{ --- Helpers --- }` or
  `{ procedure OldRoutine; }` directly above a declaration can appear in the
  generated manual. Use a blank line or ordinary `//` for such notes.
- Private declarations stay out of public HTML and Markdown. The JSON model
  can include private declarations and their comments. Review it separately
  before sharing.

## Paragraphs and examples

Leave blank lines **inside** a block to separate paragraphs. With explicit
`slash` mode, use an empty `///` line. Fence examples that contain literal
directives.

~~~~pascal
(*
  Prints a documentation template.

  Copy this line into the comment for your own routine.

  ```text
  @param Value Amount to print.
  ```

  @since 1.0
*)
procedure PrintTemplate;
~~~~

Here `@param` stays in the example and only `@since` becomes metadata.
Use three or more backticks or tildes to open a fence. Close it on a
separate line with at least as many of the same character. A shorter
fence inside the example remains literal. Indentation and blank lines
inside the fence are preserved after removing the comment markers.
An unclosed fence protects the rest of that documentation group.

The model retains delimiters in `rawDocumentation`, normalized prose
and mathematical notation in `markdownDocumentation`, and recognized
directives as structured objects.

## Structured directives

To import parenthesized tags such as `@param(Name Description)`, see the
[PasDoc compatibility guide](from-pasdoc.md). Native builds keep the original syntax.

PasWeave extracts these directives from associated documentation:

- `@param`
- `@returns`
- `@raises`
- `@deprecated`
- `@see`
- `@since`

See [authoring feedback and reference integrity](authoring-feedback.md) for
directive validation, project-local references, documentation coverage, and
stable diagnostic codes.
