# Unit `Demo.Services`

[Project index](../index.md)

**Source:** [`Demo.Services.pas`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Services.pas#L2)

Demonstrates documented APIs that depend on another project unit.

## Interface dependencies

- [`Demo.Core`](Demo.Core.md)

## Types

<a id="symbol-demo-services-tnamedgreeter-36c4f0e191f7812d"></a>
### `Demo.Services.TNamedGreeter`

**Kind:** `class`; **Visibility:** `public`; **Source:** [`Demo.Services.pas:13:16`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Services.pas#L13)

**Relationships:**

- Inherits from [`TGreeter`](Demo.Core.md#symbol-demo-core-tgreeter-fb605899cec8779b)

```pascal
TNamedGreeter = class(TGreeter)
```

Associates a reusable greeter with one name.

**Declared here**

- [`Create(const AName: string)`](#symbol-demo-services-tnamedgreeter-create-495e8336f5e7fef9) (constructor) - Creates a greeter for `AName`.
- [`Welcome: string`](#symbol-demo-services-tnamedgreeter-welcome-39c026d5b69e81c2) (method) - Builds an excited greeting for the retained name.
- [`Name: string`](#symbol-demo-services-tnamedgreeter-name-65470d0c8492e87a) (property) - Name included by `Welcome`.

**Inherited from** [`Demo.Core.TGreeter`](Demo.Core.md#symbol-demo-core-tgreeter-fb605899cec8779b)

- [`GreetingFor(const AName: string; AStyle: TGreetingStyle = gsFriendly): string`](Demo.Core.md#symbol-demo-core-tgreeter-greetingfor-26da7ea6d7daae6a) (method) - Builds a greeting for one person.

## Members

<a id="symbol-demo-services-tnamedgreeter-create-495e8336f5e7fef9"></a>
### `Demo.Services.TNamedGreeter.Create`

**Kind:** `constructor`; **Visibility:** `public`; **Source:** [`Demo.Services.pas:22:23`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Services.pas#L22)

**Parent:** [`Demo.Services.TNamedGreeter`](#symbol-demo-services-tnamedgreeter-36c4f0e191f7812d)

```pascal
constructor Create(const AName: string)
```

Creates a greeter for `AName`.

#### Parameters

| Name | Description |
|---|---|
| `AName` | Name retained by this instance. |

<a id="symbol-demo-services-tnamedgreeter-name-65470d0c8492e87a"></a>
### `Demo.Services.TNamedGreeter.Name`

**Kind:** `property`; **Visibility:** `public`; **Source:** [`Demo.Services.pas:32:18`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Services.pas#L32)

**Parent:** [`Demo.Services.TNamedGreeter`](#symbol-demo-services-tnamedgreeter-36c4f0e191f7812d)

```pascal
Name : string
```

Name included by `Welcome`.

<a id="symbol-demo-services-tnamedgreeter-welcome-39c026d5b69e81c2"></a>
### `Demo.Services.TNamedGreeter.Welcome`

**Kind:** `method`; **Visibility:** `public`; **Source:** [`Demo.Services.pas:29:21`](https://github.com/ikelaiah/pasweave/blob/main/examples/documented-api/Demo.Services.pas#L29)

**Parent:** [`Demo.Services.TNamedGreeter`](#symbol-demo-services-tnamedgreeter-36c4f0e191f7812d)

```pascal
function Welcome: string
```

Builds an excited greeting for the retained name.

#### Returns

A greeting produced by the inherited API.
