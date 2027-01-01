- **Build large libraries faster.** PasWeave indexes source lines and symbol IDs, shares search filters across unit pages and formats large JSON arrays in smaller pieces. Use `--verbose` to see where time goes.
- **Keep unchanged pages intact.** Incremental builds verify file contents before preserving identical output. Use `--clean` for a full refresh.
- **Find the omitted unit.** An include error reports both its location and the unit missing from the published API.
- **Review trailing comments.** Run `pasweave inspect src --verbose` to locate possible notes that belong above declarations. Comment defaults are unchanged.
- **Browse all search matches.** Select **Show more results** or move down from the last match and press Enter.

Existing configuration files and bookmarks remain valid. See the [benchmark and compatibility notes](https://github.com/ikelaiah/pasweave/blob/v0.10.2/docs/performance.md) for tested projects and limitations.
