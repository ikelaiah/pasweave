<!-- banner: Find your way | through the API -->
Rebuild your documentation with the same command to get the new layout.
Existing links to declarations keep working.

- Browse units and API categories side by side on wide screens.
- Filter **Symbols in this unit** by name or type. Choose an overload by its
  signature. On a phone the list closes when you follow a link.
- Combine a name or unit with category filters in **Symbols Index**.
- Press `/` to search notes and signatures. Results appear first, with
  optional filters one click away.

Try building the scientific example from a source checkout.

```sh
pasweave build examples/scientific-api --output docs
```

Open `docs/html/index.html`, choose `Scientific.Core` and type `Vector` in
the unit outline. Press **↓** and **Enter** to read the first match.
