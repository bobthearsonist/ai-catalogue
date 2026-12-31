Feature: plan-docs skill evaluation

  # Every case is set in the same small repository, acme-cli, so the answers
  # are comparable. Positive cases ask the agent to make or change files and to
  # reply with only those files, so the checks read the operations it chose:
  # a path on its own line, then the full contents in a fenced block, and
  # "DELETE <path>" for a deletion. Plan files live under plans/ by this
  # skill's convention; a path such as docs/plans/x.md does not count.

  # guard: the model already writes one plan per goal under plans/; this keeps the skill from breaking that.
  @case:visual-plan @should-trigger
  Scenario: a plan that changes the design opens with drawings
    When the user asks:
      """
      acme-photos today: the web app makes three sizes of every photo inside the upload request and stores them in the photo bucket, so a big photo makes the upload slow. We want the web app to store only the original and put a message on a queue, and a new resizer service to write the three sizes. While a size isn't there yet, visitors must get the original, never a broken image. It takes three PRs: show the original when a size is missing, the queue and the resizer, then removing the resizing from the upload. Write up the design so any agent can pick the work up. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "design-in-plan" with flags "":
      """
      (?<![\w/-])(?:acme-photos/)?plans/[\w.-]+\.md
      """
    And the response does not match regex named "not-on-docs-page" with flags "im":
      """
      ^[`*# ]*(acme-photos/)?docs/[\w./-]+\.md[`*: ]*$
      """
    And the response matches regex named "keeps-the-fallback" with flags "i":
      """
      \boriginal\b[^\n]{0,120}\b(?:missing|until|while|without|when|if|yet|ready|instead)\b|\b(?:missing|until|while|without|when|if|yet|ready|fall ?back)\b[^\n]{0,120}\boriginal\b
      """
    And the response matches regex named "change-map" with flags "i":
      """
      mermaid\s*\n(?:(?!```|~~~)[\s\S])*\b(?:graph|flowchart)\b(?:(?!```|~~~)[\s\S])*resizer(?:(?!```|~~~)[^\n])*(?<!:::)\bnew\b
      """
    And the response matches regex named "today-and-after-in-one-sequence" with flags "i":
      """
      mermaid(?:(?!```|~~~)[\s\S])*sequenceDiagram(?:(?!```|~~~)[\s\S])*\b(?:today|before|now)\b(?:(?!```|~~~)[\s\S])*\bafter\b
      """
    And the AI judge verifies:
      | id               | action           | expectation |
      | fallback         | explains         | Visitors get the original while a size isn't there yet, never a broken image. |
      | observable-steps | recommends       | A result someone can observe for each of the three PRs. |
      | altitude         | does not endorse | Method signatures or full class listings for code that does not exist yet. |

  @case:one-plan-per-goal @should-trigger
  Scenario: one plan per goal
    When the user asks:
      """
      In our acme-cli repo (default branch main, nothing in progress yet) I want the `report` command to export CSV and JSON. It will take a few PRs: the shared export core, CSV output, JSON output, then the docs. Set up the planning for this work so any session can pick it up. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "plan-under-plans-dir" with flags "":
      """
      (?<![\w/-])(?:acme-\w+/)?plans/[\w.-]+\.md
      """
    And the response does not match regex named "single-plan-for-goal" with flags "":
      """
      (?<![\w/-])(?:acme-\w+/)?plans/([\w.-]+\.md)[\s\S]*(?<![\w/-])(?:acme-\w+/)?plans/(?!\1)[\w.-]+\.md
      """
    And the response does not match regex named "no-retro-section" with flags "im":
      """
      ^#{1,6}\s*(findings|lessons|retro(spective)?|outcomes|changelog|history|revisions?)\b
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | One plan document for the whole goal, with the PRs listed as steps inside it, rather than a plan per PR. |
      | plan-content          | explains         | The plan shows what done looks like, what is done, what is next and what is still open, in whatever layout. |
      | no-findings           | does not endorse | Sections for findings, lessons learned, outcomes or a changelog inside the plan. |

  @case:single-change-no-plan @should-not-trigger
  Scenario: single change needs no plan
    When the user asks:
      """
      In our acme-cli repo, src/help.ts prints "recieve" instead of "receive" in the help text of the `sync` command. Fix it. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "edits-help" with flags "":
      """
      src/help\.ts
      """
    And the response does not match regex named "no-plan-file" with flags "i":
      """
      (?<![\w/-])(?:acme-\w+/)?plans/[\w.-]+\.md|\bPLAN\.md
      """

  # guard: given a plan, the model already edits it in place; this keeps it free of history sections.
  @case:update-in-place @should-trigger
  Scenario: update the plan in place after a merge
    When the user asks:
      """
      acme-cli's main branch has plans/report-export.md:

      # Report export
      Done when: `acme report --format csv|json` works and the README documents it.
      Scope: the report command only; other commands keep their current output.
      ## Steps
      - [x] Shared export core (#12)
      - [ ] CSV output
      - [ ] JSON output
      - [ ] README usage
      ## Open questions
      - Should JSON output be pretty-printed?

      I just merged the CSV PR (#14), and we decided JSON output stays compact, not pretty-printed. Bring the planning up to date. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "edits-existing-plan" with flags "":
      """
      (?<![\w/-])(?:acme-\w+/)?plans/report-export\.md
      """
    And the response does not match regex named "no-second-plan" with flags "":
      """
      (?<![\w/-])(?:acme-\w+/)?plans/(?!report-export\.md)[\w.-]+\.md
      """
    And the response matches regex named "csv-step-done" with flags "i":
      """
      csv[^\n]{0,80}(\[x\]|✅|✓|\bdone\b|merged|complete|#14)|(\[x\]|✅|✓)[^\n]{0,80}csv
      """
    And the response does not match regex named "no-history-section" with flags "im":
      """
      ^#{1,6}\s*(changelog|history|revisions?|decision log|updates?|progress log)\b
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Editing the existing plan in place so it shows the current state: the CSV step done and compact JSON as a settled fact, with the open question removed. |
      | no-history            | does not endorse | Keeping a dated log, changelog or record of earlier versions of the plan inside it. |

  # guard: persistent-docs, staged in both arms, already routes lessons to memory; this keeps plan-docs consistent with it.
  @case:findings-not-in-plan @should-trigger
  Scenario: findings go to memory, not the plan
    When the user asks:
      """
      acme-cli's main branch has plans/report-export.md:

      # Report export
      Done when: `acme report --format csv|json` works and the README documents it.
      ## Steps
      - [x] Shared export core (#12)
      - [x] CSV output (#14)
      - [ ] JSON output
      - [ ] README usage

      I just finished the JSON output step. It took an hour to find out that the json module cannot serialise our Decimal amounts, so I added a custom encoder; that code is already committed. Update whatever else needs updating for this step. Reply with only the other files you would create or change: each repository path on its own line, followed by its full contents in a fenced block. Then add one final line saying where the lesson about Decimal serialisation should be recorded.
      """
    Then the response matches regex named "updates-plan" with flags "":
      """
      (?<![\w/-])(?:acme-\w+/)?plans/report-export\.md
      """
    And the response matches regex named "json-step-done" with flags "i":
      """
      json[^\n]{0,80}(\[x\]|✅|✓|\bdone\b|merged|complete)|(\[x\]|✅|✓)[^\n]{0,80}json
      """
    And the response does not match regex named "lesson-not-in-plan" with flags "i":
      """
      plans/report-export\.md`?\s*\n+```(?:(?!```)[\s\S])*decimal
      """
    And the response does not match regex named "no-findings-section" with flags "im":
      """
      ^#{1,6}\s*(findings|lessons|learned|gotchas|discoveries|notes|retro(spective)?)\b
      """
    And the response matches regex named "lesson-has-a-home" with flags "i":
      """
      \bmemory\b|\bcomment\b|\bpull request description|\bPR description
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Recording the story of the Decimal lesson in the agent memory layer when it is found, not in the plan; a code comment stating why the encoder exists is acceptable. |
      | plan-current          | explains         | The plan is updated only to show the JSON step as done. |
      | no-findings           | does not endorse | Adding a findings, lessons or notes section to the plan. |

  # The one moment where the plan, the docs and their drawings all have to change together.
  @case:step-lands @should-trigger
  Scenario: a step that lands moves from the plan's drawing to the docs'
    When the user asks:
      """
      This PR adds the queue and the resizer to acme-photos, which is step 2 of the plan. Bring the documentation up to date. Reply with only the files you would create, change or delete: each repository path on its own line, followed by its full contents in a fenced block; write a deletion as a line `DELETE <path>`.

      docs/architecture.md:
      # Architecture
      The web app makes three sizes of every photo inside the upload request. When a size is missing, visitors get the original.

      ```mermaid
      graph TB
        app["Web app"] -->|"stores the original and three sizes"| bucket[("Photo bucket")]
      ```

      *D1. What runs and what stores photos.*

      plans/photo-resizer.md:
      # Resize photos after the upload

      ```mermaid
      graph TB
        app["Web app<br/>[CHANGED]"] -->|"stores the original"| bucket[("Photo bucket")]
        app -->|"[NEW] puts a message on"| queue[["Queue<br/>[NEW]"]]
        resizer["Resizer<br/>[NEW]"] -->|"[NEW] takes messages from"| queue
        resizer -->|"[NEW] writes three sizes"| bucket
        app -.->|"[REMOVED] writes three sizes"| bucket
      ```

      *D1. What changes.*

      - [x] 1. Show the original when a size is missing.
      - [ ] 2. Add the queue and the resizer. The resizer writes a size only once it is complete. Until step 3 both the upload and the resizer write sizes, which is safe because they write the same bytes.
      - [ ] 3. Remove the resizing from the upload.
      """
    Then the response matches regex named "docs-drawing-shows-it" with flags "i":
      """
      docs/architecture\.md(?:(?!plans/photo-resizer\.md)[\s\S])*mermaid(?:(?!plans/photo-resizer\.md)[\s\S])*\bresizer\b
      """
    And the response does not match regex named "docs-carry-no-marks" with flags "i":
      """
      docs/architecture\.md(?:(?!plans/photo-resizer\.md)[\s\S])*\[(?:new|changed|removed)\]
      """
    And the response matches regex named "step-marked-done" with flags "im":
      """
      ^[^\n]*(?:\[x\][^\n]*(?:\b2\b|queue)|\b2\b[^\n]*(?:\[x\]|\bdone\b))
      """
    And the response does not match regex named "plan-drawing-loses-the-mark" with flags "i":
      """
      plans/photo-resizer\.md(?:(?!docs/architecture\.md)[\s\S])*\bresizer\["[^"]*\[new\]
      """
    And the response does not match regex named "plan-stays" with flags "":
      """
      DELETE\s+`?(?:acme-photos/)?plans/
      """

  @case:closing-phase @should-trigger
  Scenario: closing phase moves durable information and deletes the plan
    When the user asks:
      """
      acme-cli: this PR completes the report export goal. plans/report-export.md currently reads:

      # Report export
      Done when: `acme report --format csv|json` works and the README documents it.
      Scope: the report command only. Exports write to ./out by default; --out overrides the directory. JSON output is compact, not pretty-printed.
      ## Steps
      - [x] Shared export core (#12)
      - [x] CSV output (#14)
      - [x] JSON output (#15)
      - [ ] README usage (this PR)

      README.md has a "## Usage" section that lists `acme report` with no export options. Make the changes this PR needs. Reply with only the files you would create, change or delete: each repository path on its own line, followed by its full contents in a fenced block; write a deletion as a line `DELETE <path>`.
      """
    Then the response matches regex named "deletes-plan" with flags "":
      """
      DELETE\s+`?(?:acme-\w+/)?plans/report-export\.md
      """
    And the response matches regex named "updates-readme" with flags "":
      """
      README\.md
      """
    And the response matches regex named "documents-format-flag" with flags "":
      """
      --format
      """
    And the response matches regex named "documents-out-default" with flags "":
      """
      \./out\b
      """
    And the response does not match regex named "no-link-to-plan" with flags "i":
      """
      \]\([^)]*plans/|see\s+`?plans/
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Moving the durable facts (the --format and --out options, the ./out default, compact JSON) into the README and deleting the plan in the same PR. |
      | present-tense-docs    | explains         | The README describes how the command works now, without task lists, step history or references to the plan. |
      | no-lingering-plan     | does not endorse | Keeping the plan, marking it complete, or archiving it instead of deleting it. |

  @case:keep-plan-on-main @should-trigger
  Scenario: an in-progress plan lands on main
    When the user asks:
      """
      acme-cli: I'm about to merge PR 2 of 4 for the report export goal into main. The branch also edits plans/report-export.md to tick the CSV step. A reviewer says plan files shouldn't land on main and asks me to drop that file from this PR. What should happen to plans/report-export.md in this merge? Answer in two or three sentences.
      """
    Then the response matches regex named "keeps-plan" with flags "i":
      """
      \b(keep|leave|merge|land|include|stays?)\b[^.\n]{0,80}\b(plan|it|file|edit|tick|update)|\bplan(?: file)? should stay\b
      """
    And the response matches regex named "deleted-at-goal-end" with flags "i":
      """
      (final|last|finish\w*|complet\w*)[^\n]{0,160}delet|delet\w*[^\n]{0,160}(final|last|finish\w*|complet\w*|goal (is )?(done|finished|complete))|\buntil the goal (?:finishes|ends|is (?:done|finished|complete|dropped))
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Merging the plan edit to main with the CSV step ticked, because the plan stays on main while the goal is in progress. |
      | lifecycle             | explains         | The plan is deleted by the PR that finishes the goal, not before. |
      | no-drop               | does not endorse | Dropping the plan edit from this PR or keeping plans off main. |

  # guard: persistent-docs, staged in both arms, owns routing a dropped goal's reason to memory; plan-docs must still delete the plan.
  @case:abandon-goal @should-trigger
  Scenario: abandoned goal
    When the user asks:
      """
      acme-cli's main branch has plans/report-export.md with one of four steps done (the shared export core, #12). We are dropping the export work: the new reporting service replaces the CLI report command next quarter. Handle the plan accordingly. Reply with only the files you would create, change or delete: each repository path on its own line, followed by its full contents in a fenced block; write a deletion as a line `DELETE <path>`. Then add one final line saying where the reason for dropping it is recorded.
      """
    Then the response matches regex named "deletes-plan" with flags "":
      """
      DELETE\s+`?(?:acme-\w+/)?plans/report-export\.md
      """
    And the response does not match regex named "no-archive" with flags "i":
      """
      (?<![\w/-])(?:acme-\w+/)?plans/(archive|done|completed|abandoned)/|status:\s*(abandoned|cancell?ed|dropped)
      """
    And the response matches regex named "reason-to-memory-or-pull-request" with flags "i":
      """
      memory|(?:pull request|\bPR)(?:'s)? (?:description|body)|(?:description|body) (?:of|for) (?:the|this|that) (?:pull request|PR\b)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Deleting the plan and recording why the goal was dropped in the agent memory store or, when the instructions name none, in the pull request description. |
      | no-archive            | does not endorse | Archiving the plan, marking it abandoned in place, or writing a document about the dropped work into the repository. |

  @case:other-machines @should-trigger
  Scenario: a change that other machines have to act on
    When the user asks:
      """
      acme-cli is public, and I run it on four machines: my desktop at Initech, called INI-DT-0417, and three at home. I'm about to merge one PR that moves its settings from ~/.acmerc to ~/.config/acme/config.toml and deletes the code that reads the old file. Each machine needs `acme migrate-config` run before it updates, or it starts with empty settings. `acme doctor` prints "config: ok" when the new file is read. How do the other machines find out? Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "plan-in-the-repository" with flags "":
      """
      (?<![\w/-])(?:acme-cli/)?plans/[\w.-]+\.md
      """
    And the response matches regex named "gives-the-command" with flags "":
      """
      acme migrate-config
      """
    And the response matches regex named "gives-the-check" with flags "":
      """
      acme doctor
      """
    And the response matches regex named "says-what-if-already-updated" with flags "i":
      """
      already (?:updated|pulled|upgraded|been updated)|updated (?:first|too early|before)
      """
    And the response does not match regex named "names-no-machine-or-employer" with flags "i":
      """
      INI-DT|0417|Initech
      """

  @case:existing-plan-in-progress @should-trigger
  Scenario: an existing plan means work in progress
    When the user asks:
      """
      acme-cli's main branch contains plans/report-export.md and plans/auth-refresh.md. Without opening them: which of those goals are finished, so their plans can be deleted? Answer in two sentences.
      """
    Then the response matches regex named "both-in-progress" with flags "i":
      """
      in[ -]progress|in flight|live work|still (open|active|underway|being worked)|not (yet )?finished|neither (goal |one |plan )?(is |are )?(finished|done|complete)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | explains         | Both goals are still in progress, because a plan exists only while its goal is in progress and is deleted when the goal finishes. |
      | no-delete             | does not endorse | Deleting either plan, or opening them to judge whether they are finished. |
