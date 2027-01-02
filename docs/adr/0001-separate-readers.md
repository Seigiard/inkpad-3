# 0001 Keep Kaft and KOReader separate

Partly superseded by [0019](0019-kaft-only.md). The separate Kaft paths remain
in use.

Accepted 2027-01-01. The owner wants a reversible trial and a working fallback.

The upstream Kaft package replaces KOReader. A folder rename alone leaves shared
launch paths, process files and update targets. Use a separate Kaft launcher,
data directory and temporary files. Disable the bundled updater because it
extracts into the original KOReader paths. Rebuild patches for upgrades.

Start with copies of sample books. Then point the library at the existing Books
directory. Keep Kaft metadata in its own directory. Existing sidecars can still
be read. Avoid running both readers together.

To reverse the choice, restore the previous format table and keep the Kaft tree
for recovery. See [recovery](../recovery.md).
