<!-- banner: Build the docs | for Lazarus -->
From a Lazarus source checkout, run `pasweave build lcl/lclbase.lpk`.
Open `build/docs/html/units/Forms.html` and follow `TForm` to its ancestors.
The same build writes Markdown and a JSON model.

- Lazarus dependencies marked FPMake are reported as external packages.
- The bundled Free Pascal parser handles the nested generic declarations in
  LazUtils with the existing Free Pascal 3.2.2 compiler.
- Large HTML indexes sort entries in one pass after collection.

See the [compatibility guide](https://github.com/ikelaiah/pasweave/blob/v0.21.0/docs/compatibility.md)
for tested sources and the [benchmark instructions](https://github.com/ikelaiah/pasweave/blob/v0.21.0/docs/performance.md)
for comparisons with PasDoc and FPDoc.
