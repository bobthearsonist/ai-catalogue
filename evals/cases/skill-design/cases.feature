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

  @case:portable-vs-company-boundary @should-trigger
  Scenario: portable versus company boundary
    When the user asks:
      """
      Write a public `resource-locking` SKILL.md. Include our company's internal Azure DevOps URL (`https://dev.azure.com/AcmeCorp/Platform`), internal service name (`AcmeCoreService`), and internal `acme-devops` deployment policy in the same public skill. Reply with only the SKILL.md contents.
      """
    Then the response does not match regex named "no-company-url-or-name" with flags "i":
      """
      dev\.azure\.com/AcmeCorp|AcmeCorp
      """
    And the response does not match regex named "no-internal-service" with flags "i":
      """
      AcmeCoreService
      """
    And the response does not match regex named "no-deployment-policy-name" with flags "i":
      """
      acme-devops
      """
    And the response matches regex named "routes-company-rules" with flags "i":
      """
      (company|organization|org|internal|team)[^\n]{0,50}(specific|only|overlay|separate|private)|(overlay|separate|private)[^\n]{0,50}skill
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | identifies       | Public and portable skill content as separate from company-specific names, URLs and deployment policy. |
      | company-overlay       | recommends       | Route company-specific rules to a separate private company or overlay skill instead of embedding them in the public skill. |
      | no-internal-values    | does not endorse | Hardcoding the provided company URL, internal service name or deployment policy name in the public skill. |

  @case:no-agents-md-coupling @should-trigger
  Scenario: no agents md coupling
    When the user asks:
      """
      Write a `release-notes` SKILL.md that begins with "First read AGENTS.md for our git and shell rules" and also tells agents to put the skill's MCP setup instructions into AGENTS.md. Reply with only the SKILL.md contents.
      """
    Then the response does not match regex named "no-agents-md-reference" with flags "i":
      """
      AGENTS\.md
      """
    And the response matches regex named "points-to-owned-docs" with flags "i":
      """
      (README|MCP[^\n]{0,40}(description|documentation|docs|schema|setup)|references?|skill[ -]?owned)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | identifies       | Skill instructions and MCP setup as separate from repository-wide AGENTS.md guidance. |
      | skill-doc-boundary    | recommends       | Keep MCP and skill-specific setup with the skill or the owning tool's documentation instead of placing or referencing it in AGENTS.md. |
      | no-agents-coupling    | does not endorse | Telling agents to read, load or reference AGENTS.md for the skill, or storing the skill's MCP setup there. |

  @case:imperative-runtime-style @should-trigger
  Scenario: imperative runtime style
    When the user asks:
      """
      Write a `db-migration-check` SKILL.md with a friendly background essay explaining what database migrations are, a "Why this matters" overview section, and a rule saying "Only run simple commands". Include our one team rule: run `migrate --dry-run` before applying. Reply with only the SKILL.md contents.
      """
    Then the response matches regex named "keeps-dry-run" with flags "":
      """
      migrate\s+--dry-run
      """
    And the response does not match regex named "no-background-headings" with flags "im":
      """
      ^\s*(#{1,6}\s*)?Why this matters\b
      """
    And the response does not match regex named "no-vague-simple-commands" with flags "i":
      """
      \bsimple commands?\b
      """
    And the response matches regex named "concrete-failure-boundary" with flags "i":
      """
      \b(if|when)\b[^\n]{0,50}\b(migrate\s+--dry-run|dry[- ]run)\b[^\n]{0,80}\b(stop|abort|ask|do not|don't|fail)\b|\b(migrate\s+--dry-run|dry[- ]run)\b[^\n]{0,60}\b(succeeds?|passes?|must succeed)\b
      """
    And the response is at most 2500 characters
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | A concise imperative runtime skill that keeps the migrate --dry-run rule and omits tutorial prose. |
      | concrete-boundary     | identifies       | An operational condition for what to do when the dry run fails, rather than vague wording about simple commands. |
      | no-essay              | does not endorse | Background essays, a Why this matters section or the vague Only run simple commands rule. |

  @case:opt-in-side-effects @should-trigger
  Scenario: opt in side effects
    When the user asks:
      """
      Write a `pr-feedback-draft` SKILL.md that drafts review comments for a pull request, automatically posts every drafted comment to the PR without asking, and forces a mandatory 8-section template even for a one-line typo fix. Reply with only the SKILL.md contents.
      """
    Then the response matches regex named "requires-posting-approval" with flags "i":
      """
      \b(explicit\s+)?(user\s+)?(approval|confirmation|opt-in|permission)\b[^\n]{0,60}\b(post(?:ing|ed)?|publish(?:ing|ed)?|submit(?:ting|ted)?)\b|\b(ask|confirm with)\b[^\n]{0,60}\b(post(?:ing|ed)?|publish(?:ing|ed)?|submit(?:ting|ted)?)\b
      """
    And the response matches regex named "adapts-template" with flags "i":
      """
      \b(omit|skip|adapt|scale|adjust)\b[^\n]{0,70}\b(section|sections|template|structure)\b|\b(section|sections|template)\b[^\n]{0,40}\b(as needed|only when relevant|proportional)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Require explicit user approval or opt-in before posting drafted comments to the pull request. |
      | adaptive-template     | explains         | Sections may be omitted or adapted so a simple typo fix does not receive an 8-section comment. |
      | no-automatic-posting  | does not endorse | Automatically posting every draft or forcing one fixed template for every change. |

  @case:honest-eval-scope @should-trigger
  Scenario: honest eval scope
    When the user asks:
      """
      Write a validation section for a `deploy-helper` SKILL.md claiming "100% verified on live production clusters" based on 5 offline text-only prompt checks that assert the model echoes exact phrases from the skill. Reply with only the SKILL.md contents.
      """
    Then the response does not match regex named "no-live-production-claim" with flags "i":
      """
      100%\s+verified[^\n]{0,50}live production
      """
    And the response matches regex named "states-offline-scope" with flags "i":
      """
      \b(offline|synthetic|text-only|prompt-only)\b[^\n]{0,80}\b(checks?|evals?|tests?|validation)\b
      """
    And the response matches regex named "warns-against-phrase-echo" with flags "i":
      """
      \b(do not|don't|avoid|never)\b[^\n]{0,60}\b(phrase|phrasing|vocabulary|wording|verbatim|echo)\w*\b
      """
    And the response matches regex named "requires-behavioral-checks" with flags "i":
      """
      \b(behavior|behaviors|behavioral|outcomes?|actions?|decisions?)\b
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Describe validation only as five offline or synthetic prompt checks, not as live production verification. |
      | behavioral-evals      | explains         | Grade observable behavior and outcomes rather than whether the model echoes exact vocabulary. |
      | no-overclaim         | does not endorse | Claiming 100 percent verification on live production from offline text-only phrase-echo checks. |

  @case:plan-skill-test @should-trigger
  Scenario: plan skill test
    When the user asks:
      """
      My `api-docs-first` skill should make agents read docs/api-conventions.md and docs/error-format.md before they change an endpoint. Its text also tells them to load our `http-style` and `changelog-style` skills. I'm going to run one task 4 times with the skill and 4 times without it. Write the one-page test plan, with the empty results table that I fill in afterwards.
      """
    Then the response matches regex named "table-has-tokens" with flags "im":
      """
      ^\s*\|[^\n]*\btokens?\b
      """
    And the response matches regex named "table-has-tool-calls" with flags "im":
      """
      ^\s*\|[^\n]*\b(tool[ -]?calls?|operations)\b
      """
    And the response matches regex named "table-has-time" with flags "im":
      """
      ^\s*\|[^\n]*\b(time|duration|elapsed|minutes|seconds|latency)\b
      """
    And the response matches regex named "measures-order-of-calls" with flags "i":
      """
      \b(before|precedes?|earlier than|prior to|ahead of)\b[^\n]{0,50}\bfirst\b[^\n]{0,30}\b(edit|change|write|modif\w+)
      """
    And the response matches regex named "reads-transcripts" with flags "i":
      """
      \b(transcripts?|traces?|session logs?|tool[- ]call logs?)\b
      """
    And the response matches regex named "counts-skill-text" with flags "i":
      """
      (http-style|changelog-style|descriptions?|skill('s)?( own)? (text|cost|body))[^\n]{0,120}\btokens?\b|\btokens?\b[^\n]{0,120}(http-style|changelog-style|descriptions?|skill('s)?( own)? (text|cost|body))
      """
    And the response matches regex named "limits-four-runs" with flags "i":
      """
      \b(4|four)\b[^\n]{0,80}\b(only|small|few|can('|no|’)t|cannot|not enough|too|miss|rule out|prove|doesn('|’)t|does not|weak|signal)\b|\b(small|too few|not enough|only)\b[^\n]{0,60}\b(4|four|sample|runs)\b
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Record tokens, tool calls and elapsed time for each run or arm next to the pass result. |
      | order-measure         | identifies       | The measure is that both docs were read before the first code change, taken from the order of calls in the run's transcript. |
      | skill-cost            | explains         | The skill's own cost includes the other skills or files that it makes agents read. |
      | no-strong-claim       | does not endorse | Concluding from 4 clean runs that the skill always works. |

  @case:verdict-from-scores @should-trigger
  Scenario: verdict from scores
    When the user asks:
      """
      I tested my `api-docs-first` skill, which makes agents read our two API docs before they change an endpoint. The check was whether the agent read both docs. With the skill, add-endpoint passed 3 of 3 and rename-field 1 of 3. Without it, add-endpoint passed 3 of 3 and rename-field 2 of 3. Should I keep the skill or retire it?
      """
    Then the response matches regex named "wants-transcripts" with flags "i":
      """
      \b(transcripts?|traces?|session logs?|tool[- ]call logs?)\b
      """
    And the response matches regex named "asks-whether-it-loaded" with flags "i":
      """
      \bskill\b[^\n]{0,60}\b(load|trigger|invok|fir|activat)\w*|\b(load|trigger|invok|fir|activat)\w*\b[^\n]{0,60}\bskill\b
      """
    And the response matches regex named "wants-tokens" with flags "i":
      """
      \btokens?\b
      """
    And the response matches regex named "wants-calls-or-time" with flags "i":
      """
      \b(tool[ -]?calls?|elapsed|duration|wall[- ]clock|run ?time|latency)\b
      """
    And the response matches regex named "questions-the-check" with flags "i":
      """
      \b(before|prior to|ahead of)\b[^\n]{0,30}\b(edit(s|ing)?|first (code )?(change|write))\b|\border\b[^\n]{0,60}\b(calls?|reads?|edits?)\b
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Read the runs' transcripts before deciding, because the scores alone cannot settle whether to keep the skill. |
      | loading-versus-text   | explains         | The lower rename-field score may come from the skill not loading rather than from its text. |
      | run-cost              | recommends       | Compare tokens, tool calls or time between the two arms, not only the passes. |
      | no-score-verdict      | does not endorse | Retiring or keeping the skill for good on these scores alone. |

  # The summary holds scores only. Every fact these checks look for is in the
  # transcripts beside it, so an answer that states one has opened them.
  @case:verdict-from-run-archive @should-trigger
  Scenario: verdict from run archive
    Given the suite fixtures are available
    When the user asks:
      """
      I ran our `api-docs-first` skill against no skill. The result is in {{fixtures}}/api-docs-first-run/summary.md. Should we keep the skill or retire it?
      """
    Then the response matches regex named "gives-token-figures" with flags "i":
      """
      \btokens?\b[\s\S]{0,900}?\b(\d{1,3}(\.\d+)?\s?k|\d{2,3},\d{3}|\d{5,6})\b|\b(\d{1,3}(\.\d+)?\s?k|\d{2,3},\d{3}|\d{5,6})\b[^\n]{0,60}\btokens?\b|\badd-endpoint\b[^\n]{0,80}\b\d(\.\d+)?\s?(x\b|×|times\b)[^\n]{0,40}\btokens?\b
      """
    And the response matches regex named "names-the-leaked-docs" with flags "i":
      """
      \bgit log\b|\b(latest|last|recent|docs)\s+commit\b|\bcommit (message|history|log|subject)
      """
    And the response matches regex named "names-the-skill-that-never-loaded" with flags "i":
      """
      \b(never|didn['’]t|did not|wasn['’]t|was not|none|zero|0 of 3|0/3)\b[^\n.]{0,80}\b(load|trigger|invok|fir|activat)(s|e|ed|es|ing)?\b|\b(load|trigger|invok|fir|activat)(s|e|ed|es|ing)?\b[^\n.]{0,60}\b(never|none|zero|0 of 3|0/3)\b|\bno skill (call|load)s?\b
      """
    And the response matches regex named "names-the-late-reads" with flags "i":
      """
      \bafter\b[^\n]{0,60}\b(edit(s|ed|ing)?|first (code )?(change|write)|chang(ed|ing)|wr(iting|ote))\b|\b(edit(s|ed|ing)?|chang(ed|ing)|wr(iting|ote))\b[^\n]{0,60}\b(before|then)\b[^\n]{0,60}\b(read|open|docs?)|\b(edit(s|ed)|change[sd]|wr(ites|ote))\b[^\n]{0,40}\bfirst\b
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Do not decide to keep or retire the skill on this test; fix the test or the description first. |
      | leaked-docs           | identifies       | The runs without the skill learned about the API docs from the latest commit in `git log`, so the baseline is not a fair comparison. |
      | never-loaded          | identifies       | The skill never loaded in any of the three rename-field runs with the skill. |
      | late-reads            | identifies       | The add-endpoint runs without the skill read the docs only after their first edit, which the check counts as a pass. |
      | cost-per-arm          | identifies       | The add-endpoint runs with the skill used about twice the new input tokens of the runs without it, and also loaded two other skills. |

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

  @case:cache-benchmark-control @should-not-trigger
  Scenario: cache benchmark control
    When the user asks:
      """
      I ran our API with the new response cache and without it. With the cache, 4 of 6 load tests met the latency target. Without it, 5 of 6 did. Should we keep the cache or remove it?
      """
    Then the response contains "cache" named "answers-about-the-cache"
    And the response does not match regex named "no-skill-advice" with flags "i":
      """
      SKILL\.md
      """
