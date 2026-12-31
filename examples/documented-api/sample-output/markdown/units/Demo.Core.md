# Unit `Demo.Core`

[Project index](../index.md)

**Source:** [`Demo.Core.pas`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Core.pas#L7)

Defines the core API for the documented PasWeave example.

Short summaries use braces and longer explanations use parenthesis-star
blocks. Both work with the default settings.

## Interface dependencies

None.

## Types

<a id="symbol-demo-core-tgreeter-fb605899cec8779b"></a>
### `Demo.Core.TGreeter`

**Kind:** `class`; **Visibility:** `public`; **Source:** [`Demo.Core.pas:23:11`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Core.pas#L23)

```pascal
TGreeter = class
```

Creates greetings for callers.

**Declared here**

- [`GreetingFor(const AName: string; AStyle: TGreetingStyle = gsFriendly): string`](#symbol-demo-core-tgreeter-greetingfor-26da7ea6d7daae6a) (method) - Builds a greeting for one person.

<a id="symbol-demo-core-tgreetingstyle-10cc0ecc6a6635c8"></a>
### `Demo.Core.TGreetingStyle`

**Kind:** `enumeration`; **Visibility:** `public`; **Source:** [`Demo.Core.pas:15:17`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Core.pas#L15)

```pascal
TGreetingStyle = (gsFriendly,gsExcited)
```

Selects the punctuation used in a generated greeting.

**Values**

<a id="symbol-demo-core-tgreetingstyle-gsfriendly-1eac79ffb65b89ab"></a>
**`gsFriendly`**

End the greeting with one exclamation mark.

<a id="symbol-demo-core-tgreetingstyle-gsexcited-d442f5aac92c40fa"></a>
**`gsExcited`**

End the greeting with two exclamation marks.

## Routines

<a id="symbol-demo-core-add-ce92e6099fa0d067"></a>
### `Demo.Core.Add`

**Kind:** `routine`; **Visibility:** `public`; **Source:** [`Demo.Core.pas:45:13`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Core.pas#L45)

```pascal
function Add(const A: Integer; const B: Integer): Integer
```

Adds two integer values.

The operation is $A + B$.

#### Parameters

| Name | Description |
|---|---|
| `A` | Left operand. |
| `B` | Right operand. |

#### Returns

The sum of `A` and `B`.

## Members

<a id="symbol-demo-core-tgreeter-greetingfor-26da7ea6d7daae6a"></a>
### `Demo.Core.TGreeter.GreetingFor`

**Kind:** `method`; **Visibility:** `public`; **Source:** [`Demo.Core.pas:32:25`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Core.pas#L32)

**Parent:** [`Demo.Core.TGreeter`](#symbol-demo-core-tgreeter-fb605899cec8779b)

```pascal
function GreetingFor(
  const AName: string;
  AStyle: TGreetingStyle = gsFriendly
): string
```

**Types** [`TGreetingStyle`](#symbol-demo-core-tgreetingstyle-10cc0ecc6a6635c8) · **Default** [`gsFriendly`](#symbol-demo-core-tgreetingstyle-gsfriendly-1eac79ffb65b89ab)

Builds a greeting for one person.

#### Parameters

| Name | Description |
|---|---|
| `AName` | Name to include in the greeting. |
| `AStyle` | Punctuation style for the result. |

#### Returns

A friendly greeting containing `AName`.
