# Try the v0.10 release candidate

## Moving from RC2

Run your usual command twice. The first build refreshes the manifest with
a checksum covering the output inventory. The second should reuse the
build. Review any extra pages listed above the build outcome. An existing
`.pasweave-tmp` file is left alone. No configuration edits are required.

## Moving from RC1

RC2 checks for extra `.html` and `.md` pages in their respective `units`
folders and for an inactive author report. It lists the first three paths
on each build. Use `--verbose` for the rest. A hand-written page can also
appear here. Move files you want to keep outside the publishing tree or
build into an empty directory. This advisory leaves exit codes unchanged.
A passing build means the configured diagnostic policy passed.
Use a dedicated output directory without symlinks or Windows junctions.

## Trial build

Keep the last published site and your previous binary. Run the candidate
in the same checkout with the same compiler target and a fresh output path.

```sh
pasweave --version
pasweave inspect --config=pasweave.json
pasweave build --config=pasweave.json --output build/trial --clean
pasweave build --config=pasweave.json --output build/trial
```

The second build should report `[up-to-date]`. Compare unit counts and
diagnostics before switching the published directory. If they differ,
check the target and [package settings](compatibility.md) first.

| Starting version | What to verify |
|---|---|
| v0.9.3 | Reuse your version 1 config. Open saved links to overloads and enum values under the new root. |
| v0.9.4 | Check section bookmarks, especially repeated headings within a comment. |
| v0.9.5 | Compare against a complete saved diagnostics file with the same settings. |
| v0.9.6 | Keep your Lazarus package paths and build mode. Check for locally edited pages left behind after removing a unit. |

Use a single JSON object in the config file. Remove trailing data if the
stricter parser reports invalid JSON. For a baseline from v0.9.5 or later,
keep the saved file outside the trial directory and run this check.

```sh
pasweave build --config=pasweave.json --output build/trial --baseline=build/previous/diagnostics.json --fail-on=new-warning
```

Existing warnings can pass. New or uncertain warnings fail the gate. For
older versions, first generate a baseline on the unchanged source with the
candidate. See [warning comparison](authoring-feedback.md).

For a [DocSprout manual](docsprout.md), add `--markdown-target=docsprout`,
replace the staged API pages in a copy of your manual and run the strict
publication check. Open a tutorial link to the second overload. Publish
the complete site together so local assets match the pages. To roll back,
restore the saved site and previous executable.

## Reproduce the upgrade checks

After building from source, install `jsonschema==4.23.0` in a Python virtual
environment and run `python scripts/check-contracts.py build/bin/pasweave`.
On Windows use `dist/pasweave.exe`. The [saved fixtures](../tests/fixtures/contracts)
use the members, topics, signatures and feedback units in one source directory.
Declaration IDs come from v0.9.3 Markdown, section IDs from v0.9.4 and the
warning snapshot from v0.9.5. Preserve these files across candidate builds.
