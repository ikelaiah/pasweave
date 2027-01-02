# Third-party notices

## KaTeX

PasWeave vendors the prebuilt browser distribution of
[KaTeX 0.18.1](https://github.com/KaTeX/KaTeX) for deterministic offline
mathematical rendering.

KaTeX is Copyright © 2013–2020 Khan Academy and other contributors and is
distributed under the MIT License. The complete upstream license accompanies
the vendored files at [`assets/katex/LICENSE`](assets/katex/LICENSE) and is
copied into generated HTML sites.

## Mermaid

PasWeave vendors the prebuilt Mermaid Tiny browser bundle from
[Mermaid 11.16.0](https://github.com/mermaid-js/mermaid) for deterministic
offline unit-dependency diagrams.

Mermaid is Copyright © 2014–2022 Knut Sveidqvist and is distributed under the
MIT License. The complete upstream license accompanies the vendored files at
[`assets/mermaid/LICENSE`](assets/mermaid/LICENSE) and is copied into generated
HTML sites.

## Free Pascal source parser

PasWeave links the Free Pascal `fcl-passrc` parser. The unmodified sources in
[`vendor/fcl-passrc`](vendor/fcl-passrc) come from
[Free Pascal revision 72eb1bc](https://github.com/fpc/FPCSource/tree/72eb1bc500bdb43881d8b7c37d99a61cf9a076ba/packages/fcl-passrc/src).
The copyright notices are in the source files. See the [LGPL](vendor/fcl-passrc/COPYING)
and [Free Pascal linking exception](vendor/fcl-passrc/COPYING.FPC).
The compiler and test programs explicitly select these files to keep parser
behavior consistent across Free Pascal installations.

PasWeave itself is distributed under the [MIT License](LICENSE).
