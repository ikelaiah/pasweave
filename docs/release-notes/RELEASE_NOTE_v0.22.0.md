<!-- banner: Check your notes | before publishing -->
Run `pasweave inspect src --audit` to review the comments your build will
use. The audit writes no files.

- Find possible notes separated by a blank line, trailing comments and
  comments excluded by your style settings.
- Review unresolved `@see` references, coverage and generated link errors.
- Use `pasweave build src --author-report` to open nearby declarations and
  configured source links from a private review page.

The usual `{ ... }` and `(* ... *)` defaults are unchanged. Review suggestions
do not affect the build result.
