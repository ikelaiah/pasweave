<!-- banner: Pascal docs on | Linux & Windows -->
You can now download a ready-to-run Linux x86-64 build alongside the portable Windows executable. Both generate HTML and Markdown documentation offline.

### Get started

- **Linux x86-64** — Extract `pasweave-linux-x86_64.tar.gz` and keep the `assets` folder beside the executable.
- **Windows x86-64** — Download `pasweave.exe`. The offline assets are built in.

Check your download against the matching `.sha256` file, then run the following from the directory containing PasWeave. Replace `src` with your Pascal source directory.

```sh
./pasweave build src --output docs
```

Open `docs/html/index.html` in your browser or start with `docs/markdown/index.md`.

### Also in this release

- Press **Esc** to close search without losing your query. Press **↓** to return to the results.
- Filter FPDoc import issues and units independently in the author report.
- Local previews now block framing and omit referrer information when you follow a link.

[Explore the live documentation](https://ikelaiah.github.io/pasweave/) · [Full changelog](https://github.com/ikelaiah/pasweave/compare/v0.18.0...v0.19.0)
