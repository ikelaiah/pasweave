- **Find existing comments on the first build.** When a public declaration has an adjacent `///` comment that the defaults exclude, PasWeave points you to the inspection command for your input. The hint also appears on cached builds.
- **Review before rewriting.** Parameter warnings and the local author report identify excluded comments so you can check them before adding a second description.
- **Read overloads on small screens.** Search results separate the method name from its context on phones. Keyboard focus stays visible inside the results panel.

Standalone `{ ... }` and `(* ... *)` blocks remain the defaults. To review a mixed Lazarus package, run `pasweave inspect MyPackage.lpk --verbose`. Use `--doc-comments=all` only if you want all three styles published.

Existing configuration files, links and exit codes remain valid. The first build refreshes the cache. Windows users can download the portable executable and its SHA-256 checksum below.
