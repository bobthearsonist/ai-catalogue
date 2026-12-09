# Skill review checklist

Use when reviewing any new or changed skill. In review-only work, report every
failure without editing files; when remediating, fix each failure and re-run
the relevant evals.

## Audit ownership and placement

- [ ] Audit adjacent skills before adding rules. Does one canonical owner hold
  each shared fact?
- [ ] Does every section have the right owner: portable methodology, company
  policy, tool/local mechanics, or cross-skill orchestration?
- [ ] Does the skill cover one concern? Split mixed methodology, company rules,
  local mechanics, and orchestration.
- [ ] Does it reference adjacent skills instead of restating their rules?
- [ ] Is shared setup in README or `docs/`, machine values in config, tool
  interfaces in tool docs, and evals beside the skill?
- [ ] Does a composer wrap an existing command or API rather than an imagined or
  manual workflow?
- [ ] Are edits bounded to the requested behavior, with no unrelated churn?

## Enforce the portable boundary

- [ ] Can the public skill remain useful without private names, URLs, services,
  accounts, credentials, or company policy?
- [ ] Do company overlays add only company-specific policy and reference,
  rather than duplicate, the portable standard?
- [ ] Does the skill work across Claude Code, Copilot CLI, VS Code, and OpenCode
  without assuming one marketplace, shell, tool name, registration path, or
  machine layout?
- [ ] Are unavoidable client mechanics isolated behind adapters or tool docs?
- [ ] Does the skill avoid referencing or depending on `AGENTS.md`?
- [ ] Are skill-specific, MCP, and project-setup rules kept outside
  `AGENTS.md`?

## Check durability and focus

- [ ] Are versions, dates, counts, IDs, hostnames, paths, account names, and
  transient values absent, moved to config, or justified as stable limits?
- [ ] Is the skill written in current-state form without changelog, history, or
  migration narrative?
- [ ] Are copied procedures replaced by links to their authoritative source?
- [ ] Would the model perform each retained rule without being told? If so, cut
  it.
- [ ] Can the prose be replaced by an outcome and a concrete verification?
- [ ] Are commands, checks, and stop conditions before explanation, with
  concise action headers and imperative verbs?
- [ ] Are operational boundaries concrete rather than labels such as "simple
  commands"?
- [ ] Is every guaranteed runtime behavior supported by verification?

## Check configuration and side effects

- [ ] Does the skill name the config file and keys it reads, and stop with the
  missing key instead of inventing a value?
- [ ] Do examples use placeholders?
- [ ] Are templates adaptive, with irrelevant sections omitted for smaller
  tasks?
- [ ] Does any outward mutation require explicit user authorization before
  posting, uploading, publishing, or submitting?
- [ ] Does the skill avoid fabricated completion, evidence, output, or runtime
  results?

## Check frontmatter and disclosure

- [ ] Do frontmatter fields, naming format, and character limits pass
  `skill-tooling` validation?
- [ ] Does the trigger-first description use natural situations and words a
  user would say while avoiding eval vocabulary-echo and client assumptions?
- [ ] Is `SKILL.md` lean, with only rules and pointers needed for common work?
- [ ] Is each optional detail in a direct, one-hop `references/` link with an
  explicit load condition?
- [ ] Is each reference self-contained, with no chains or unconditional
  reference-tree loads?

## Check eval validity

- [ ] Are triggering/discovery, behavioral correctness, paired lift, and
  efficiency reported separately?
- [ ] Do deterministic checks remain separate from LLM-judge scores?
- [ ] Do prompts express realistic intent without leading language, exact
  vocabulary echoes, or copied skill wording?
- [ ] Does each behavior have a positive case and a relevant negative control?
- [ ] Are outcomes and decisions graded rather than phrase repetition?
- [ ] Is lift measured against no skill or the previous version on the same
  cases?
- [ ] Is every zero- or negative-lift line cut unless it is required for
  correctness, followed by a rerun?
- [ ] Do eval claims name the tested model, client, environment, date, and
  suite?
- [ ] Are offline or synthetic results distinguished from live-stack,
  production, or remote verification?
- [ ] Do cases live beside the skill at the same visibility?

## Adversarial and architectural review

Complete this gate before shipping or approving any new or changed skill.
Challenge the proposed design, not just the wording.

- [ ] **Separation of concerns:** Attempt to place every rule in a narrower
  existing owner. Reject unnecessary composition, overlap, and duplication.
- [ ] **Abstraction and extensibility:** Require evidence before introducing a
  layer, abstraction, plugin point, composer, or template. Confirm likely new
  variants can use it without changing unrelated concerns.
- [ ] **Portable versus company boundary:** Prove the public repository skill
  contains no internal detail and that private company-repo overlays do not
  restate portable guidance.
- [ ] **Cross-harness portability:** Trace the path under every supported
  client. Identify single-client tools, syntax, shell assumptions, or setup
  that must move behind an adapter or documented condition.
- [ ] **Durability:** Identify anything likely to drift: copied interfaces,
  versions, local values, historical claims, or unstable external behavior.
- [ ] **Progressive disclosure:** Confirm `SKILL.md` does not eagerly require
  optional references and every reference link is direct, conditional, and
  one hop.
- [ ] **Opt-in side effects:** Identify every external mutation and verify it
  is explicit, authorized, and backed by observable evidence rather than a
  success claim.
- [ ] **Eval validity:** Attack prompts, controls, scoring, and claim scope.
  Confirm paired lift, deterministic-versus-judge separation, and natural
  prompts prove the behavior the change is meant to deliver.
- [ ] Re-run the evals after fixes and block shipping on an unresolved gate.
