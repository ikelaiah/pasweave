# Parser integration

PasWeave builds the CLI and tests with the same pinned
[Free Pascal parser sources](../vendor/fcl-passrc). The explicit unit paths
in both programs select `PasTree`, `PScanner` and `PParser` together.
This supports the nested generic objects in LazUtils when building with
FPC 3.2.2. See [third-party notices](../THIRD_PARTY_NOTICES.md) for the
upstream revision and license. The adapter originally targeted 3.2.2.
The version-specific observations below describe that original integration.

The concrete integration is:

1. `PParser.ParseSource` accepts an array of compiler-style arguments plus
   target OS and CPU strings and returns a `PasTree.TPasModule`. PasWeave
   normalizes parser-independent compiler options, passes include paths and
   defines in the argument array, and passes canonical target strings
   separately. In FPC 3.2.2,
   `ParseUnit` constructs `TPasModule` itself rather than the also-declared
   `TPasUnitModule`, so the adapter identifies a unit by its populated
   `InterfaceSection`.
2. Parsing requires a `TPasTreeContainer` subclass. PasWeave implements both
   the required filename/line `CreateElement` overload and the virtual
   `TPasSourcePos` overload. The latter retains the column that the base
   overload would otherwise discard.
3. Documentation association is source-backed rather than based on
   `TPasElement.DocComment`. The adapter reads the unit once, uses each tree
   node's declaration line as the boundary, and scans backwards for enabled
   standalone comment forms. This retains exact delimiters, enforces blank-line
   gaps, merges mixed forms in source order, and treats compiler directives as
   barriers. `fcl-passrc` still supplies declaration identity and positions;
   When include paths are configured, PasWeave caches the main source and every
   include source named by an element, so included declarations retain their
   own documentation and location. No-settings builds retain the legacy
   main-file-only lookup for byte compatibility.
   PasWeave is not parsing Pascal declarations itself. The meaning of `///` is
   defined by PasWeave; FPC tokenizes it as an ordinary `//` comment and does
   not classify it as API documentation.
4. `TPasTreeContainer.InterfaceOnly := True` stops before implementation
   parsing. Interface declarations are read from
   `TPasModule.InterfaceSection.Declarations`, and dependencies come from
   `TPasSection.UsesClause`. FPC injects its implicit `System` unit into that
   clause; PasWeave filters it so the model describes source-level
   dependencies.
5. Declaration text starts from the tree node's `GetDeclaration(True)` where
   it is reliable. The adapter reconstructs the declaration categories where
   FPC 3.2.2 returns incomplete syntax, converts supported `PasTree` node
   classes immediately into PasWeave model objects, then frees the FPC tree.
   No `PasTree` type crosses the adapter's public interface.
6. `EParserError` provides filename, row, and column properties. The adapter
   converts it to PasWeave's parser-independent diagnostic type.
7. Class ancestors and implemented interfaces come from
   `TPasClassType.AncestorType` and `TPasClassType.Interfaces`. Generic
   specializations retain their source-like display text while their
   `TPasSpecializeType.DestType` supplies the lookup name. After every unit is
   converted, PasWeave resolves those names against the declaring unit and its
   interface `uses` units and stores only stable model symbol IDs.
8. Source discovery is implemented outside `fcl-passrc`. Directory input is
   top-level-only by default; `--recursive` walks nested directories, then a
   case-insensitive sorted list fixes parse and output order. Repeatable
   root-relative include/exclude globs select `.pas` and `.pp` inputs before
   parsing, with exclusions taking precedence. This keeps project enumeration
   deterministic without asking the parser to guess a build system.
9. Configured unit paths are also handled outside `fcl-passrc`, whose 3.2.2
   command-line adapter does not process `-Fu`. After the selected source set
   is parsed, PasWeave resolves missing interface dependencies to conventional
   `.pas`/`.pp` names in ordered unit paths and parses them transitively. Only
   strings and PasWeave model objects cross this boundary.

The container's `FindElement` currently returns `nil`, matching the minimal
bundled `parsepp` example. This allows unresolved type references to remain
unresolved in the temporary FPC tree. PasWeave's renderer-independent project
pass resolves explicit class/interface relationships after all source units
have been parsed. It does not search unrelated units globally, parse
declaration strings, or invent a target when a name is ambiguous. Runtime and
package ancestors outside the documented source set therefore remain
explicitly unresolved.

## Known behaviour and uncertainty

- Documentation comment styles are selected per build. `brace,paren` is
  the default. Explicit `slash` enables consecutive `///` lines. Ordinary
  `//` comments remain excluded. `all` enables all three styles.
- A blank line, compiler directive, disabled comment form, or source token
  ends a documentation group. The earliest block in a group must begin on an
  otherwise blank source line, preventing a trailing comment on one
  declaration from attaching to the next declaration.
- Comment text is normalised to LF in the model. Raw delimiters are preserved,
  as are Markdown and mathematical source in normalized bodies.
- The adapter supplies `-Mobjfpc`; source mode directives can still change
  scanner mode in the normal FPC way.
- With no compiler settings, host OS/CPU defaults and the original two parser
  arguments are retained exactly. Explicit include paths and defines are
  repeatable; explicit OS/CPU values are normalized before adapter use.
- Lazarus `.lpi` and `.lpk` files are read and converted into compiler
  settings; see the [Lazarus project and package guide](lazarus-projects.md).
  Explicit command-line settings still take precedence.
- Configured unit paths resolve source files only. Compiled `.ppu` dependencies
  remain external and unresolved in the documentation model.
- FPC 3.2.2 reports a missing include and an include it cannot open through the
  same scanner failure. PasWeave preserves the including source position and
  reports the condition honestly as “missing or unreadable.”
- The mapping covers the requested initial symbol categories, but unusual
  generic, helper, Objective-C, and compiler-extension nodes have not yet been
  validated with fixtures.
- Only the interface is parsed. Syntax errors solely in an implementation
  section are therefore intentionally outside this iteration's diagnostics.
- The adapter was verified with FPC 3.2.2. Compatibility with FPC trunk must
  be tested rather than assumed.

## Declaration reconstruction in FPC 3.2.2

Real-world validation exposed several declaration-text gaps in the installed
tree:

- `TPasClassType` does not override `GetDeclaration`, so it returns only its
  name rather than a class or interface header.
- `TPasSpecializeType.GetDeclaration` emits `<` but does not append `>`.
  Generic template parameters also render empty when requested through
  `TPasElement.GetDeclaration(False)`.

PasWeave reconstructs compact class, interface, record, and specialization
headers from the typed tree fields. It also reconstructs affected procedure
and property signatures with their typed arguments and result types. Members
are represented as separate symbols, so compact `class ... end` and
`record ... end` headers avoid duplicating entire member lists in every type
declaration.
