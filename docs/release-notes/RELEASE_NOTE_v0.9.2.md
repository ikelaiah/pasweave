Open a record, class or interface on a unit page to see its members.
Choose a signature to go straight to the declaration, including its notes,
parameters and examples.

## Find an inherited method

In the [greeting example](https://github.com/ikelaiah/pasweave/blob/v0.9.2/examples/documented-api/sample-output/markdown/units/Demo.Services.md),
open `TNamedGreeter`. Its own members come first. Under **Inherited from
Demo.Core.TGreeter**, select `GreetingFor` to see the original method in
another unit. The same links work in standalone HTML, GitHub Markdown and
DocSprout manuals.

## Pick an overload

Search for the type you use, such as `TNamedGreeter.GreetingFor`. Search
results show the declaring type for inherited methods. Add a parameter
type to narrow the results, for example `Put Boolean`. The Symbols Index
also shows the signatures of overloaded names.

## Compatibility and scope

Run your usual build. Existing HTML and GitHub Markdown bookmarks keep their
destinations. Class overloads previously classified as routines now appear
as methods. Each declaration still counts once for coverage.

Inheritance follows documented classes and parent interfaces. Fields,
properties, constructors and destructors appear on their declaring types.
PasWeave skips unresolved bases and generic specializations. Pascal block
comments remain the default.
