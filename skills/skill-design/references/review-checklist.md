# Skill review checklist

Load before reviewing or shipping any new or changed skill. In review-only
work, report every failure without editing files; when remediating, fix each
failure and re-run affected evals.

## Verify `SKILL.md` compliance

- [ ] Confirm every rule in `skill-design/SKILL.md` holds—preserving justified
  stable platform limits and lines required for correctness—and frontmatter
  passes `skill-tooling`.

## Run adversarial and architectural review

Challenge the design itself—not just the wording—before approving or shipping:

- [ ] **Separation of concerns:** Try to move every rule into a narrower
  existing owner; reject unnecessary composition, overlap, and duplication.
- [ ] **Abstraction & extensibility:** Demand evidence before adding a layer,
  composer, plugin point, or template; confirm new variants fit cleanly.
- [ ] **Portable vs company boundary:** Prove public skills contain no internal
  detail and private overlays do not restate portable rules.
- [ ] **Cross-harness portability:** Trace execution across supported clients
  (e.g., Claude Code, Copilot CLI, VS Code, OpenCode); move single-client
  assumptions behind adapters or documented conditions.
- [ ] **Durability:** Flag anything likely to drift (copied interfaces,
  versions, local values, history, unstable external behavior).
- [ ] **Progressive disclosure:** Confirm `SKILL.md` never eagerly loads
  optional references and every link is direct, conditional, and one hop.
- [ ] **Opt-in side effects:** Audit every outward mutation for explicit
  per-action user authorization and observable evidence.
- [ ] **Eval validity:** Attack prompts, negative controls, scoring, and claim
  scope; confirm paired lift proves the intended behavior.
- [ ] **Run metadata:** Paste the results table from `SKILL.md`, filled for every
  arm. Fail this gate on an unexplained blank or a verdict no transcript backs.
- [ ] **Re-verify & block:** Re-run evals after fixes; block shipping on any
  unresolved gate.
