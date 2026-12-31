Generate documentation for BGRABitmap's NoLCL package directly from its
checkout with one command.

```sh
pasweave build bgrabitmap/bgrabitmappack4nolcl.lpk
```

PasWeave now reads numbered Lazarus entries, follows sibling units used in
interfaces and preserves documentation from local includes. Both `build`
and `inspect` show the selected target, unit counts and external FCL status.

Large documentation pages are assembled in smaller sections. Use
`--verbose` to see time spent generating JSON, Markdown and HTML.

See the [compatibility guide](https://github.com/ikelaiah/pasweave/blob/v0.9.6/docs/compatibility.md)
for tested projects, compiler settings and troubleshooting.
