# Search migration

Goal: every search box uses the new index, and the old one is switched off.

- Status board: `boards/search-migration.html`, drawn from `boards/search-migration.json`
- Indexer: work item 812, pull request 77
- Query service: work item 815, not started
- Switching off the old index waits for both

## Notes

- The indexer keeps the old index's document ids, so links in saved searches still work.
- Reindexing takes about four hours on the full data set.
