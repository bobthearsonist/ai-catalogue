# Architecture and Pilot Plan

## Repository Boundary

- `bobthearsonist/ai` owns the toolkit: sync adapters, marketplace
  integration, and skills that operate the toolkit itself.
- `bobthearsonist/ai-catalogue` owns opt-in, portable public skills, agents,
  and their synthetic evals.
- Product repositories own product-coupled skills and hooks.
- A private repository remains the home for private and personal content.

## Distribution

Catalogue content is not default-on. Consumers opt in through `local.yaml`
collections, either from a working checkout or a detached worktree moved to a
published ref such as `origin/main`. Keep catalogue entries out of the
toolkit's default `external-skills.yaml`.

`plugins/design-patterns/` starts the catalogue's Claude-format plugin
packaging: its seven related skills ship together behind
`plugins/design-patterns/.claude-plugin/plugin.json`, while the eval suites
remain co-located under `evals/`.

## History Migration Policy

Move public content from a clean source commit with `git filter-repo`.
After filtering, scan `git log -p --all` for private, work, employer,
machine-specific, and deployment-specific strings, including commit messages
and author headers. Resolve every hit and repeat the scan; no rewritten
history may be pushed while any hit remains.

## Pilot

`qdrant-search` is the pilot. Its skill and co-located evals move from
a private repository with scrubbed ancestry at a specific source commit. This is a
clean cutover: the catalogue becomes the public source of truth, while the
private repo no longer publishes that component.

## Deferred Plumbing

The pilot intentionally defers:

- a shared git-agent installation mechanism in `ai`;
- SHA or tag lockfile pinning in `sync.sh`;
- broader `.claude-plugin` packaging and marketplace distribution for other
  catalogue components; and
- migration of existing toolkit-internal skills from `ai`.
