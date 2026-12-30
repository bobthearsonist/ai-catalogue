# E2E browser-action audit evaluation

These scenarios check the parts of the method that are easy to get wrong: counting the actions
hidden inside a helper, keeping a test that is the only one to reach a state although its
assertions are worthless, and counting actions before cutting a slow suite. Writing one new test
is the negative control. The app in the prompts is invented.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config testing-e2e-action-audit-evals.json --suite testing-e2e-action-audit
npx ai-evals run --config testing-e2e-action-audit-evals.json --suite testing-e2e-action-audit --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
