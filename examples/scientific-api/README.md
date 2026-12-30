# Scientific API example

> **Second step.** Read the [documented API example](../documented-api/README.md)
> first for the Pascal block comment patterns. This showcase adds equations, `@raises`,
> cross-unit dependencies, and interface inheritance.

This runnable two-unit library is PasWeave's equation-rich showcase. Its API
documentation covers vector geometry, Gaussian densities, numerical methods,
descriptive statistics, softmax, and Shannon entropy with inline and display
mathematics. The `AngleBetween` block in [Scientific.Core](Scientific.Core.pas)
includes a worked example and explains the zero-vector case. Both Pascal
block styles work by default in the source build. With the released v0.8.2
binary, add `--doc-comments=brace,paren` to the documentation command.

Build and run the small console program from the repository root:

```text
fpc -Mobjfpc -Sh -Fuexamples/scientific-api -FUbuild/units -FEbuild/bin examples/scientific-api/ScientificDemo.lpr
build/bin/ScientificDemo
```

On Windows (PowerShell), run `build\bin\ScientificDemo.exe` instead of
`build/bin/ScientificDemo`.

Generate the documentation site with:

```text
build/bin/pasweave build examples/scientific-api --output build/scientific-api --project-name "Scientific API showcase" --repository-url=https://github.com/ikelaiah/pasweave "--source-link-template=blob/main/examples/scientific-api/{path}#L{line}"
```

On Windows (PowerShell):

```powershell
build\bin\pasweave.exe build examples/scientific-api --output build/scientific-api --project-name "Scientific API showcase" --repository-url=https://github.com/ikelaiah/pasweave "--source-link-template=blob/main/examples/scientific-api/{path}#L{line}"
```

Expected result: the index reports `28 of 28 public API symbols documented`.

The example deliberately exercises:

- numerous valid KaTeX inline and display equations;
- structured `@param`, `@returns`, and `@raises` directives;
- a cross-unit dependency;
- interface implementation and cross-unit inheritance relationships;
- fully documented public API coverage;
- deterministic Markdown, HTML, search, and diagram output;
- line-aware repository links and filtered, keyboard-accessible offline search;
- direct searchable unit switching and present-only on-page category links;
- a generated symbol index and a System/Light/Dark reader theme control.

A compact generated snapshot is checked in so the result can be inspected
without compiling PasWeave:

- [Markdown project index](sample-output/markdown/index.md)
- [HTML project index](sample-output/html/index.html) — clone the repository
  and open this file locally for styling, search, KaTeX, and Mermaid diagrams
- [Symbol index](sample-output/html/symbols.html) — clone the repository
  and open this file locally for the filterable symbol browser
- [GitHub Pages deployment target](https://ikelaiah.github.io/pasweave/)

The snapshot reports 28 of 28 public API symbols documented and contains 16
display equations plus 65 inline mathematical expressions. See the
[sample-output notes](sample-output/README.md) for how its assets are kept
compact.
