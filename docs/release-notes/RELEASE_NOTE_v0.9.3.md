Follow a parameter type, result type or enum default straight from a
Pascal declaration. Run your usual build to get these links in offline
HTML, GitHub Markdown and DocSprout manuals.

## Find the right value

In the [greeting example](https://github.com/ikelaiah/pasweave/blob/v0.9.3/examples/documented-api/sample-output/markdown/units/Demo.Core.md),
follow `TGreetingStyle` to see the available choices or `gsFriendly` to
open the default. Search for `gsExcited` to find the alternative.

To document a choice, put a standalone comment above it.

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

## Read and share signatures

HTML links sit inside the declaration. Markdown keeps the code block
copyable and lists each destination once underneath. Qualified names
wrap at dots on narrow screens. Links work without JavaScript.

Existing symbol URLs and coverage counts stay stable. Enum values belong
to their type. Simple named references resolve within the documented
project. Ambiguous names, external types and expression defaults remain
plain Pascal.
