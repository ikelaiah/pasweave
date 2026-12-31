Run your usual build twice to refresh the output inventory and verify cache reuse.

- PasWeave detects missing pages and incomplete inventories before reporting a cache hit.
- Generated files and copied assets use exclusively reserved temporary files. Existing drafts with the old temporary suffix are preserved.
- Extra pages appear before the build outcome so you can review them before publishing.

The first build after upgrading regenerates the site. Existing project configurations and links remain compatible.
