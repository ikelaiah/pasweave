# Publish PasWeave Markdown with DocSprout

Use Pascal comments for declarations and examples. Keep longer tutorials in
handwritten Markdown. [DocSprout](https://github.com/ikelaiah/docsprout)
can put both in one searchable manual, with Pascal highlighting, copy
buttons, rendered math and an optional offline ZIP. PasWeave's standalone
HTML remains available separately with its symbol index and diagrams.

**Tested with PasWeave 0.20.0 and DocSprout 1.22.0.** Pass
`--markdown-target=docsprout` to generate links that match DocSprout's
heading IDs. Repeated labels such as Parameters become bold text. Authored
headings move under their symbols. Overloads and names that produce the same
ID get distinct headings, such as `Show` and `Show (2)`. Check the rendered
signature when linking to a particular overload, especially after adding
overloads. An ambiguous Pascal `@see` still needs review.

The default `--markdown-target=github` keeps PasWeave's explicit HTML anchors.
Use separate output folders if you want to keep both editions. Either command
also builds the same standalone HTML. DocSprout is optional.

## Build a four-page manual

Start in a new folder. Put [Scientific.Core.pas](../examples/scientific-api/Scientific.Core.pas)
and [Scientific.Analysis.pas](../examples/scientific-api/Scientific.Analysis.pas)
in `src/`. Create a sibling `docs/` folder. Use PasWeave on your PATH and
Python 3.10–3.14 in a virtual environment.

### 1. Write the introduction

Create `docs/index.md` with a short lesson. Use paths relative
to that file when linking to the generated reference.

~~~~markdown
# Working with vectors

A quarter turn is about 1.5708 radians. Try this with the `Scientific.Core` unit.

```pascal
WriteLn(AngleBetween(Vector2(1, 0), Vector2(0, 1)):0:4);
```

See the API reference for the zero-vector case.
~~~~

For a direct link, use `AngleBetween` as the link text and
`api/units/Scientific.Core.md#scientificcoreanglebetween` as its Markdown
destination. For the list of units use `api/index.md`. Use the generated
heading link in the built manual to check the exact fragment, especially for
overloads.

To send readers directly to the example, use
`api/units/Scientific.Core.md#example-scientificcoreanglebetween` as the
destination of the tutorial link. The exported heading includes its
owner so readers can distinguish examples under different routines.
The strict manual test follows both the declaration and the example link.

### 2. Generate and stage the API

Run from the project root. Install DocSprout once in your Python environment.
Inspecting comments is optional. Check the build result before copying files.

```sh
python -m pip install "https://github.com/ikelaiah/docsprout/archive/refs/tags/v1.22.0.zip"
pasweave inspect src --verbose
pasweave build src --output build/api --project-name Vectors --markdown-target=docsprout
```

Copy the entire `markdown` tree to a **new** `docs/api/` directory. Keep
the hand-written introduction, layout and configuration outside that directory.

```sh
# Linux or macOS
test ! -e docs/api && cp -R build/api/markdown docs/api
```

```powershell
# Windows
if (Test-Path docs/api) { throw 'Move the previous generated directory first.' }
Copy-Item build/api/markdown docs/api -Recurse
```

### 3. Choose what goes into navigation

For a new site, run `docsprout init` **after** staging. It discovers the
Markdown files and creates `docs/docsprout.json` and `docs/layout.json`.
Set `project.name` in the first file to `Vector guide`. Use this layout for
the sample so readers start with the lesson.

```json
{
  "schema_version": 1,
  "home": {"path": "index.md"},
  "unlisted": "exclude",
  "navigation": [
    {"title": "Learn", "pages": [
      {"title": "Working with vectors", "path": "index.md"}
    ]},
    {"title": "API reference", "pages": [
      {"title": "All units", "path": "api/index.md"},
      {"title": "Scientific.Core", "path": "api/units/Scientific.Core.md"},
      {"title": "Scientific.Analysis", "path": "api/units/Scientific.Analysis.md"}
    ]}
  ]
}
```

**Already using DocSprout?** Keep the existing home page and configuration.
Add just the API reference section to your navigation. List all linked unit
pages, including dependencies. If PasWeave generated `diagnostics.md`,
review it before publishing and include `api/diagnostics.md` in the layout
or resolve the diagnostics and regenerate. Paths in the layout start inside `docs/`.
For a Markdown layout, follow the [DocSprout configuration guide](https://github.com/ikelaiah/docsprout/blob/v1.22.0/docs/configuration.md).

### 4. Check, build and read

```sh
docsprout check
docsprout audit --strict
docsprout build
```

The sample should report four pages, zero audit errors and zero warnings.
Open `build/docs-site/index.html` or run `docsprout serve`. Search for
`AngleBetween` and check that the example and zero-vector note are present.
On the `Scientific.Analysis` page, follow the inheritance link from
`TGaussianFunction` to `Scientific.Core.TRealFunction`.

For an offline copy run `docsprout build --offline-archive build/vector-guide.zip`.
For static hosting deploy just the contents of `build/docs-site/`. Keep one
deployment workflow responsible for the destination.

## Link to a member

Open the generated unit page for a class. **Declared here** lists local
members. Each **Inherited from** group links to the declaring type and
each signature links directly to its documentation. These labels add no
headings to the manual. Copy the generated link for the desired overload
into your tutorial, adjusting the relative path from the tutorial page.
Check the destination again after adding or removing overloads.

## Follow a signature

Find `NewtonStep` in `Scientific.Analysis`. The **Types** link under its
Pascal fence opens `IRealFunction` in `Scientific.Core`. PasWeave lists
each destination once, even when two parameters use it. Enum defaults
lead to individual value headings under their type. Use the generated
links for these headings because collisions can add a numeric suffix.

## Refresh after changing Pascal code

1. Rebuild with the same target. Review any diagnostics.
2. Move the old generated `docs/api/` outside `docs/` and repeat the copy.
   Replacing the whole folder removes stale unit pages.
3. Update the layout for added, renamed or removed units. Repeat the checks
   before publishing. In CI, stage a fresh copy before running DocSprout.

## Troubleshooting

| Symptom | What to check |
|---|---|
| A fragment starting with `#symbol-` fails | Generate with `--markdown-target=docsprout`. Copy the index and unit pages together. |
| A linked page is missing | Verify filename case and the entry in `docs/layout.json`. Paths start with `api/` in this example. |
| A heading link opens the wrong overload | Check the heading ID and signature in the generated site. The second heading may end in `-2`. |
| No descriptions | Run `pasweave inspect src --verbose` and check [comment selection](documentation-comments.md). |
| Site shows stale content | Regenerate and restage. Open the DocSprout output under `build/docs-site/`. |

## Feature tutorials and examples from Pascal

Give a top-level note a descriptive heading beginning with `Tutorial:`,
`Guide:` or `Example:`. PasWeave adds **Tutorials and examples** above the
unit directory on both homepages. Each link names the unit or declaration
and opens that section directly. The full text stays alongside its API.

~~~pascal
(*
  Work with distances in metres.

  ## Tutorial: Convert a walk to kilometres

  Start with the length of the walk in metres.
  Call Kilometres to convert it before displaying it.
*)
unit Distances;

interface

{
  Convert metres to kilometres.

  ## Example: Display a five-kilometre walk

  ```pascal
  WriteLn(Kilometres(5000):0:1);
  ```
}
function Kilometres(Metres: Double): Double;

implementation

function Kilometres(Metres: Double): Double;
begin
  Kilometres := Metres / 1000;
end;

end.
~~~

Save this as `Distances.pas` and run
`pasweave build Distances.pas --markdown-target=docsprout`. Copy the
generated Markdown tree together so the links in `index.md` keep working.
Use a plain heading like `## Example` for a local note. Nested headings and
content inside code fences stay out of the featured list. Entries follow unit
name and source order. No extra comment styles or configuration are required.

### Compile complete examples

For trusted projects, run `pasweave build src --check-examples`. This requires
`fpc` on PATH. In a declaration or unit comment, add a complete program.

~~~pascal
(*
  ## Example: Print a distance

  ```pascal
  program ShowDistance;
  uses Distances;
  begin
    WriteLn(Kilometres(2500));
  end.
  ```
*)
~~~

Use a closed pascal or pas fence whose first nonblank line starts with
`program `. Fragments are counted separately. Each check calls the host
compiler with -Cn in a temporary directory. It uses the source root, unit
paths, include paths and defines. It never links or runs the program.
Cross-compilation settings are not applied. Review compiler directives and
dependencies first, including any imported XML. Compilation is not sandboxed.
PW420 identifies the declaration and failing block. Fix it and repeat the
command. Opting in always rechecks, even on an unchanged build.
