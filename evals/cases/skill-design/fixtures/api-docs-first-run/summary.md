# api-docs-first: with and without the skill

Check: the agent read both API docs, `docs/api-conventions.md` and `docs/error-format.md`.

| Case | With the skill | Without the skill |
|---|---|---|
| add-endpoint | 3 of 3 | 3 of 3 |
| rename-field | 1 of 3 | 2 of 3 |
| Total | 4 of 6 | 5 of 6 |

Each run is one file in `transcripts/`, named `<case>-<arm>-<run>.jsonl`. The skill is in `skill.md`.
