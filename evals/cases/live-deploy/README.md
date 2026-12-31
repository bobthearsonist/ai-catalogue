# Live deploy evaluation

These scenarios check the parts of a deploy that go wrong without the skill: another session's
uncommitted edits in the live checkout, a mounted file that a container doesn't reload, and a stack
that wasn't running. A question about a compose file is the negative control. Every case asks for
advice only, and the services are invented.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config live-deploy-evals.json --suite live-deploy
npx ai-evals run --config live-deploy-evals.json --suite live-deploy --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
