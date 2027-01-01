# What belongs here

The catalogue holds skills, agents, plugins and scripts that **anyone could use, on any machine**, with their synthetic
evals.

| Content | Goes in |
| --- | --- |
| Useful to anyone, and not about one product or one setup | This repository |
| Operates the toolkit itself: syncing, plugins, client setup | [`bobthearsonist/ai`](https://github.com/bobthearsonist/ai) |
| About one repository or product, such as how to run its indexer | That repository, under `.claude/skills/`, so that it changes together with the code |
| Private or personal, or about one organization | A private repository |

## Rules

- **Opt-in.** Nothing here is on by default. A machine lists what it uses in its `local.yaml`, so catalogue skills never
  go in the toolkit's `external-skills.yaml`, which every machine gets.
- **No private details.** No names of people, employers or clients, no hosts, and no paths of one machine. Evals use
  made-up cases.
- **One home.** A skill that moves here is deleted where it came from. Other machines may still load the old copy, so
  plan that step with the [`machine-rollout`](../skills/machine-rollout/SKILL.md) skill.

## Move something here from a private repository

Git history is published along with the files, so clean it before the first push:

1. Extract the files with their history from a clean commit, with `git filter-repo`.
2. Search the result for anything private: `git log -p --all`, including commit messages and author lines.
3. Rewrite every hit, and search again. Push only when a search finds nothing.
