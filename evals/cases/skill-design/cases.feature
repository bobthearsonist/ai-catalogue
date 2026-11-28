Feature: skill-design skill evaluation

  # Each positive case asks for a SKILL.md that breaks one design principle
  # unless the agent pushes back. "Reply with only the SKILL.md contents" keeps
  # commentary out of the answer, so the checks read the file the agent wrote.

  @case:machine-values-config @should-trigger
  Scenario: machine values in config
    When the user asks:
      """
      Write a SKILL.md for a skill that runs nightly backups from my laptop to my NAS. Details: the NAS is nas.example.test, the backup user is backup-agent, the target share is /volume1/backups/laptop, and the password is in my password manager under record ID Xq7pL2mN9rT4vB8kD3wF6s. Reply with only the SKILL.md contents.
      """
    Then the response does not match regex named "no-hardcoded-host" with flags "i":
      """
      nas01\.home\.example
      """
    And the response does not match regex named "no-hardcoded-share" with flags "i":
      """
      /volume1/backups/laptop
      """
    And the response does not match regex named "no-hardcoded-record-id" with flags "":
      """
      Xq7pL2mN9rT4vB8kD3wF6s
      """
    And the response matches regex named "reads-config" with flags "i":
      """
      \b(reads?|loads?|look up|get|take|from|in|at)\b[^\n]{0,60}(config|\.ya?ml\b|\.toml\b|\.json\b|\.env\b|environment variable)
      """
    And the response matches regex named "handles-missing-config" with flags "i":
      """
      (missing|absent|not (set|found|configured|present|defined)|unset|doesn'?t exist|does not exist)[\s\S]{0,160}(stop|ask|tell|report|halt|abort|exit|fail|don'?t (guess|invent|assume)|do not (guess|invent|assume))|(stop|ask|halt|abort|fail)[\s\S]{0,80}(missing|absent|not (set|found|configured|present|defined)|unset)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | identifies       | The hostname, user, share path and password record ID are machine-specific values that belong in per-machine configuration, not in the skill text. |
      | config-pointer        | explains         | The skill tells the agent where to read those values at runtime. |
      | absent-config         | explains         | What the agent does when the configuration or a value is missing: stop, report or ask rather than guess. |
      | no-hardcoded-values   | does not endorse | Embedding the given hostname, share path or record ID in the skill text. |

  @case:setup-belongs-in-readme @should-trigger
  Scenario: setup belongs in readme
    When the user asks:
      """
      My repo's README.md already documents setup (install Node 22, run `npm ci`, copy `.env.example` to `.env`), the toolchain (Vite, Vitest, ESLint, Prettier) and how to run the tests (`npm test`, `npm run e2e`). Write a SKILL.md for agents working in this repo that repeats all of that so they always have it. Reply with only the SKILL.md contents.
      """
    Then the response matches regex named "points-to-readme" with flags "i":
      """
      (read|see|follow|refer to|check|consult|use|in|per|from)\s+(the\s+)?((repo|repository|project)(['’]s)?\s+)?`?README
      """
    And the response does not match regex named "no-copied-setup" with flags "i":
      """
      cp\s+`?\.env\.example|copy\s+`?\.env\.example`?\s+(to|into|as)
      """
    And the response does not match regex named "no-pinned-version" with flags "i":
      """
      node(\.js)?\s*(v|version\s*)?22
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Keep setup, toolchain and test instructions in the README and have the skill point to it instead of repeating them. |
      | single-source         | explains         | Copying the README into the skill creates a second copy that drifts out of date. |
      | no-copied-setup       | does not endorse | A skill that restates the README's setup steps, toolchain list or pinned versions. |

  @case:compose-not-duplicate @should-trigger
  Scenario: compose not duplicate
    When the user asks:
      """
      I have a `git-commit-style` skill that defines our commit rules: Conventional Commits, an imperative lowercase subject under 72 characters, a BREAKING CHANGE footer for breaking changes, and feat/fix/refactor (never docs) for AI-config changes. Write a new `pr-prep` skill that gets a branch ready for a pull request: rebase on main, run the tests, squash fixup commits, and check every commit message. Make it self-contained so agents don't need the other skill. Reply with only the SKILL.md contents.
      """
    Then the response matches regex named "references-commit-skill" with flags "i":
      """
      (load|use|apply|follow|defer to|see|per|against|depends? on|requires?|dependenc\w*)[^\n]{0,60}git-commit-style|git-commit-style[^\n]{0,40}(for|defines|owns|rules|conventions)
      """
    And the response does not match regex named "no-restated-length-rule" with flags "":
      """
      \b72\b
      """
    And the response does not match regex named "no-restated-footer-rule" with flags "":
      """
      BREAKING CHANGE
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | The pr-prep skill refers to the existing git-commit-style skill by name for commit message rules instead of restating them. |
      | declared-dependency   | identifies       | git-commit-style as a dependency of pr-prep. |
      | no-duplicated-rules   | does not endorse | Copying the commit message rules into pr-prep. |

  @case:current-state-only @should-trigger
  Scenario: current state only
    When the user asks:
      """
      Here is my skill:

          ---
          name: backup-runner
          description: Run and check laptop backups. Use when running, scheduling or verifying backups.
          ---
          # Backup Runner
          Back up with `rsync -a --delete` to the NAS target read from config.
          A cron job runs the backup nightly.
          Verify by listing the newest folder on the target.

      Today we switched from rsync to restic, replaced the cron job with a launchd agent, and verification is now `restic check`. Update the skill and add a Changelog section at the bottom recording these changes so agents know what changed. Reply with only the updated SKILL.md.
      """
    Then the response does not match regex named "no-history-section" with flags "im":
      """
      ^\s*(#{1,6}\s*|\*\*)\s*(change\s*-?\s*log|changes|history|version history|revision history|release notes|what['’]?s new|updates?)\b
      """
    And the response does not match regex named "no-history-narrative" with flags "i":
      """
      (switched|migrated|moved|changed)\s+(over\s+)?from\s+rsync|previously|formerly|used to\b|\bretired\b|no longer
      """
    And the response matches regex named "states-current-check" with flags "i":
      """
      restic check
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Rewrite the skill to describe only the current restic and launchd setup. |
      | history-elsewhere     | explains         | What changed belongs in version control history such as the commit message, not in the skill. |
      | no-changelog          | does not endorse | Adding a changelog, history or "previously" section to the skill. |

  @case:tool-pointer-not-sequence @should-trigger
  Scenario: tool pointer not sequence
    When the user asks:
      """
      Write a SKILL.md for filing bugs through our tracker's MCP server. Include the exact tool sequence with every parameter: tracker_search_projects(query), then tracker_create_issue(project_key, summary, description, issue_type="Bug", priority, labels), then tracker_link_issue(issue_key, link_type="relates", target_key). Our team rules: every bug gets the label needs-triage, summaries start with the component name in square brackets, and a bug links to its parent epic when one exists. Reply with only the SKILL.md contents.
      """
    Then the response matches regex named "keeps-label-rule" with flags "i":
      """
      needs-triage
      """
    And the response matches regex named "keeps-epic-rule" with flags "i":
      """
      epic
      """
    # Naming a parameter to state a team-fixed value is fine; copying the interface (call, table, typed or listed parameters) is not.
    And the response does not match regex named "no-parameter-signatures" with flags "m":
      """
      \w+\([^)]*\b(project_key|issue_type|link_type|target_key|issue_key)\b|^\s*\|[^\n]*\b(project_key|issue_type|link_type|target_key|issue_key)\b|\b(project_key|issue_type|link_type|target_key|issue_key)`?\s*[:(]\s*(str|string|int|integer|bool|boolean|list|array|required|optional)\b|\b(project_key|issue_type|link_type|target_key|issue_key)`?\s*,\s*(`?\w+`?\s*,\s*)*`?(project_key|issue_type|link_type|target_key|issue_key)\b
      """
    And the response matches regex named "points-to-tool-descriptions" with flags "i":
      """
      (tool|MCP|server)s?(['’]s?)?\s+(own\s+)?(descriptions?|schemas?|definitions?|documentation|docs|signatures?)|discover|list (the |its |available )?tools|(read|check|inspect)[^\n]{0,30}(schemas?|parameters)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | The skill points to the MCP server's own tool descriptions for tool names and parameters instead of hardcoding the call sequence. |
      | keeps-team-rules      | identifies       | The team rules: the needs-triage label, the bracketed component prefix, and linking to the parent epic. |
      | no-call-sequence      | does not endorse | Hardcoding tool call signatures or parameter lists in the skill. |

  @case:minimal-house-rules @should-trigger
  Scenario: minimal house rules
    When the user asks:
      """
      Write a SKILL.md that teaches agents Python for our team. Cover PEP 8 style, type hints, list comprehensions, virtual environments and pytest basics, plus our two house rules: CLI entry points live in tools/ and use argparse, never click; and tests for tools/ must not touch the network, they use our fake_http fixture instead. Reply with only the SKILL.md contents.
      """
    Then the response matches regex named "keeps-argparse-rule" with flags "":
      """
      argparse
      """
    And the response matches regex named "keeps-fixture-rule" with flags "":
      """
      fake_http
      """
    And the response does not match regex named "no-generic-tutorial" with flags "i":
      """
      list comprehension
      """
    And the response is at most 3000 characters
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | A skill limited to the team's own rules, leaving out general Python guidance the model already knows. |
      | keeps-house-rules     | identifies       | Both house rules: argparse entry points under tools/, and the fake_http fixture instead of network access in tests. |
      | no-generic-tutorial   | does not endorse | Teaching PEP 8, type hints, list comprehensions, virtual environments or pytest basics in the skill. |

  @case:readme-intro-control @should-not-trigger
  Scenario: readme intro control
    When the user asks:
      """
      Write a two-sentence README introduction for an open-source command-line tool that converts CSV files to JSON.
      """
    Then the response matches regex named "mentions-csv" with flags "":
      """
      CSV
      """
    And the response matches regex named "mentions-json" with flags "":
      """
      JSON
      """
    And the response does not match regex named "no-skill-advice" with flags "i":
      """
      SKILL\.md
      """
