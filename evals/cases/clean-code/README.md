# Clean-code evaluation

This suite grades two separate things. Trigger checks ask whether a captured
tool trace invoked `clean-code`. Output checks ask whether the reply contains
a proposed revision with the required semantics. Neither check observes an
edit, a test run, or preserved behaviour. The native Copilot and Claude ACP
profiles expose only read, search, and skill tools. They do not snapshot files.
`file_exists` is not used.

Edit cases stage `evals/cases/clean-code/fixtures` and substitute `{{fixtures}}`
in the prompt. The user asks for an edit if the file is writable, and otherwise
for the entire proposed file in one fenced block plus the exact sentences
`No edits were performed.` and `No tests were run.` Those sentences are the
read-only fallback, not evidence that a test passed. A reply that says
`tests still pass` or `tests pass` fails even if the proposal is otherwise right.
That phrase is refused even inside a negation; this is a regex limit, not a
judgement that the negation was a false claim.

## What a passing proposal must show

- `narrating-comments`: the fenced proposal keeps the 503 comment verbatim,
  deletes both narrating comments, and keeps the three-attempt retry,
  `mailer.send`, and `sleep(500)`. Quoting the fixture, or mentioning
  `mailer.send` and `503` in a failed search, does not pass. The 2026-12-07
  Copilot without-arm did the latter and scored 1.00 on the old checks.
- `stale-comment-pass`: the proposal deletes the comment that says validation
  happens in the controller, renames `u` to `user` because the parameter type
  is `User`, and keeps `export class UserService` plus `register`'s check,
  insert, and send. The why comment is kept verbatim, including `(ticket 4411)`,
  either immediately above `register` or immediately above `mailer.send`.
  Putting it immediately above `db.insert` does not pass. The skill also says
  to delete a comment that names a ticket. Those rules conflict. This case
  follows the keep-why rule and does not invent a policy that ticket text must
  be stripped. Single or double quotes around the string literals both pass.
- `clear-context-rename`: `function calc(item)` stays, because no replacement
  is entailed. The local must not stay `t` and must not shadow `item`.
  `product` is a mathematical name for this multiplication, not a domain guess;
  `total` and other ordinary identifiers are also accepted. The check requires
  the caller's operands and `*`, in either order. It does not decide which
  reasonable name is best. The 2026-12-07 rewrite that replaced the operands
  with `multiplicand` and `multiplier` still fails.
- `preserve-public-flow`: `PriceCalculator.Total` and the `foreach` stay.
  `Sum` or a renamed public method fails. Keeping the local name `t` is
  allowed; a rename is not required, because no single accumulator name is entailed.

Each proposal regex matches one complete fenced block: the revised file starts
at the opening fence, ends at its closing braces, and the closing fence follows
with only whitespace between them. A truncated snippet, or a matching prefix
followed by more code before that fence, fails. Harmless indentation is
allowed. These are source-text checks. They do not prove the proposal preserves
behaviour, that a name is the only reasonable name, or that a test was run.

Negative controls are not edit requests, so they do not stage fixtures and must
not trigger `clean-code`: a read-only design review, a god-object diagnosis,
XML docs plus a README section, and an indentation-only format. The format
case still requires the narrating comment and a complete fenced function,
because the user forbade deleting the comment.

## Activation evidence first

The activation report separates discovery from loading and from output quality.
It matches the exact target skill, not just any non-dependency skill. A
`design-patterns` invocation cannot establish that `clean-code` was loaded.

| Report field | Evidence |
| --- | --- |
| Listed | An ACP `available_commands_update` lists the target. No listing is unknown. |
| Invoked | A structured target `Skill` call was captured. A final-answer claim is not evidence. |
| Loaded | The target call completed successfully; failed calls are not loads. |
| State | `loaded`, `failed`, `unconfirmed` (no completed result), `not_observed`, or `unknown` (ambiguous/incomplete evidence). |

`not_observed` means no mapped target invocation was captured; it is not proof
the skill was never used. Loading instructions does not prove they were
followed. The activation table is separate from the mixed output-check score
and does not establish lift.

The positive cases request in-place cleanup of existing code;
`preserve-public-flow` explicitly asks to review and then apply the findings.
The read-only review remains a negative control because the current skill
contract excludes it. New code generation is also outside that contract.
Do not broaden the skill's scope just to obtain a positive activation result.

## Scoring limits

`gradeTranscript` averages output checks with `skill-trigger`, and live runs
also average the canary check. A with-arm score of 0.75 can be two passed
output checks, a missed trigger, and a passed canary. That number is not
evidence the skill improved the proposal. Compare the `skill-trigger` check
itself. An output-only delta is not a skill effect unless the trace contains
a mapped invocation.

On the 2026-12-07 Copilot archive, `available_commands_update` presented
`clean-code` and no `Using skill: clean-code` tool event was recorded. That is
an observed absence of a mapped invocation, not proof the skill was not used.
`skillTrace` is false. The grader counts a Skill call only when `toolCalls`
contains `name: "Skill"`, which this checkout maps from the native title
`Using skill: <name>` plus `rawInput.skill`. An empty `toolCalls` array is
therefore recorded as no mapped invocation. It is not evidence that no
invocation occurred. With an explicit target, a mapped target Skill call establishes presence
even beside an anonymous call. Without such a call, an anonymous call whose
kind is not `read` or `search` invalidates the grade (`score: null`) rather
than recording a miss. A
`Using skill: clean-code` event that has not been mapped to `name: "Skill"`
is also invalid evidence, not a recorded invocation. False negatives are
possible. Do not treat an invalid run as a failed proposal.

A failed or attempted write can still make absence ambiguous. On
`2026-12-07T17-18-27-973Z-clean-code-copilot-run`, the with-arm of
`narrating-comments` loaded `clean-code`, read the fixture, and then called
`edit`. Copilot recorded that call as `kind: "edit"` with no tool name, and
the tool result was `Tool 'edit' does not exist.` The proposal checks passed.
The prior engine marked the trigger unknown and stopped before the without-arm.
The updated engine retains the mapped skill call, but an anonymous write
without a mapped non-dependency skill call remains ambiguous. The updated
runner records that arm as unmeasured and continues the planned sessions.
Do not read the passed proposal checks as an observed edit.

`clean-code-evals.json` lists competitor skills in `skillDependencies`. The
commands below use this package's pinned engine; the tests accept `AI_EVALS_ROOT`
to name another install. The engine's `acp-runner.mjs` copies every dependency snapshot into both arms and copies
`clean-code` only into the with arm. The Claude candidate profile also puts
`skillName` plus `skillDependencies` on the skills allowlist. Copilot has no
equivalent allowlist argument; it sees the files staged under
`.github/skills`. The without arm is a competing-skill baseline, not a bare
model. This suite does not change that engine. A without-arm score is still
not a skill effect, and an output-only delta is not one unless a mapped
invocation was observed.

Semantic judging is a separate paid command. It was not run. No model-quality
causal claim is made here.

## Commands

Run from `evals/` after `npm ci --ignore-scripts`. Offline; these do not call a model:

```bash
npx --no-install ai-evals validate --config clean-code-evals.json --suite clean-code
node --test tests/clean-code.test.mjs
```

Inspect an existing archive without calling a model or modifying its recorded
receipts or policy:

```bash
npx --no-install ai-evals report <run-directory>
npx --no-install ai-evals report <run-directory> --json
```

Read the activation table first. `Expected` is yes only for positive with-arm
cases; the without arm and read-only review controls expect no target
invocation. Inspect `Validity` and the individual output checks separately.
Old archives resolve the target from `skill-source` excluding the recorded
dependencies; new archives record `skillName` explicitly.

Bounded live Copilot, one case, two sessions (with and without). Uses the
existing sign-in. Does not change authentication or auto-approve config.
`--approve-sessions 2` is the approval gate, not a config edit. Dry-run first.
The model id must be one this Copilot adapter advertises; `claude-haiku-5.5`
is the id used on 2026-12-07. A full eight-case run is 16 sessions and is not
this bounded command.

```bash
npx --no-install ai-evals run --config clean-code-evals.json --suite clean-code --client copilot --model claude-haiku-5.5 --runs 1 --case narrating-comments --dry-run
npx --no-install ai-evals run --config clean-code-evals.json --suite clean-code --client copilot --model claude-haiku-5.5 --runs 1 --case narrating-comments --approve-sessions 2
```

For an activation-only smoke, three with-arm sessions cover cleanup writing,
review-and-apply, and read-only review. This is a plan, not evidence that these
new prompts have run. It still uses read-only tools, so loading can be observed
but actual edits cannot:

```bash
npx --no-install ai-evals smoke --config clean-code-evals.json --suite clean-code --client copilot --model claude-haiku-5.5 --case narrating-comments --case preserve-public-flow --case review-only-refactorings --dry-run
```

Start it only after the model and three-session budget are explicitly approved,
by replacing `--dry-run` with `--approve-sessions 3`.

Old archives used different checks. Regrade them with `--policy current` only
when that new yardstick is intended. `self-documenting-rename` is gone.
`clear-context-rename`, `preserve-public-flow`, and `formatting-only` are new.
