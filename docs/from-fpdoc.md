# Use FPDoc descriptions alongside source comments

Keep your existing FPDoc build. Point PasWeave at the same Pascal sources
and description files. A project XML file is a different format.

```sh
pasweave inspect src --fpdoc=xml --verbose
pasweave build src --fpdoc=xml --author-report --output build/trial
```

Repeat `--fpdoc` for additional files or directories. In pasweave.json use
`"fpdoc": {"paths": ["xml"], "merge": "source-first"}`. Match your
[compiler settings](compiler-aware-parsing.md) before investigating missing names.

Open author-report.html and filter by unit or code. Review both texts before
changing policy. Keep the report, diagnostics and API model private if the
original comments or paths are sensitive. Publish html/ and markdown/.

* By default Pascal supplies each field first. XML fills gaps. The first
  paragraph is the summary. Longer prose, individual parameters and returns
  are separate fields. Use `--merge=xml-first` to prefer XML or
  `--merge=strict` to fail on conflicting text. Competing XML descriptions
  never win by file order. See PW415 and PW416.
* Names match visible declarations by unit and qualified name ignoring case.
  For function Scale, use Scale.Value for its Value parameter and Scale.Result
  for the result. PW413 means no match. PW414 lists ambiguous declarations.
  Document overloads individually in source. Package names record origin,
  they cannot disambiguate duplicate unit names.
* Start with short, descr, errors and seealso. Check lists, code and links
  in both outputs. PW417 and PW418 flag unsupported content or references.
  Keep standalone topics and external examples in FPDoc. This is a subset
  of its vocabulary. PasWeave never edits either input.
* PW419 indicates invalid input. DTDs are forbidden. Limits include 8 MiB
  per file, 64 MiB total, 64 levels and 250,000 reader events per file.

In a local FCL Resources trial (FPC source 72eb1bc5, 29 matching .pp and XML
files), documented public symbols rose from 0 to 337 of 939. Of the XML
entries, 626 matched, 65 were ambiguous, nine unmatched and 140 empty.
A matched parameter or return entry need not add a documented symbol.
