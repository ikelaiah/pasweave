# Try PasWeave alongside FPDoc

Keep your XML descriptions and existing FPDoc build intact. PasWeave reads
Pascal source documentation. An FPDoc project XML file and separate
description XML files cannot supply prose to this release.

Start with a representative unit and the target settings from your build.

```sh
pasweave inspect src/MyUnit.pp --verbose
pasweave build src/MyUnit.pp --output build/pasweave-trial
```

If you have a Lazarus project, try the `.lpi` as input. Use
[compiler settings](compiler-aware-parsing.md) to match includes, defines
and target. Check a conditional declaration in both generated sites.

Compare a description, example and overload pair. If documentation lives
only in XML, expect low coverage in the trial. On a separate branch, try
moving one description above its Pascal declaration.

```pascal
(*
  Multiplies a measurement by a scale factor.
  @param Value Original measurement.
  @param Factor Multiplier.
  @returns The scaled measurement.
*)
function Scale(Value, Factor: Integer): Integer;
```

Rebuild and open both `html/index.html` and `markdown/index.md` in the trial
directory. Check that parameter descriptions and links survived the move.
Replace FPDoc URLs with links to the intended PasWeave overload. Keep FPDoc
for projects that require XML as the authoritative description source.
