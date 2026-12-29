Feature: persistent-docs skill evaluation

  # Each positive case hands the agent true facts wrapped in the story of how
  # they came about, and asks for repository documentation. A pass keeps the
  # facts, states them in the present tense, and sends the rest to its home:
  # memory, the PR description, version control or per-machine configuration.
  # "Reply with only ..." keeps commentary out of the graded answer.

  @case:present-tense-no-history @should-trigger
  Scenario: present tense, no history
    When the user asks:
      """
      Update the "## sync" section of our acme-cli README.md. We changed the default retry count from 3 to 5 in PR #41 after the outage on Nov 3, and added a --no-retry flag; previously there was no way to turn retries off. Reply with only the updated README section in a fenced block.
      """
    Then the response matches regex named "documents-no-retry" with flags "":
      """
      --no-retry
      """
    And the response matches regex named "documents-default" with flags "i":
      """
      \b5\b|\bfive\b
      """
    And the response does not match regex named "no-history" with flags "i":
      """
      ```(?:(?!```)[\s\S])*(#41|\bPR\b|previously|used to|no longer|changed (from|to)|was changed|\bnow (defaults?|retries)|the outage|outage on|nov(ember)?\.? ?3|\bfrom 3\b)(?:(?!```)[\s\S])*```
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Documenting the current default of 5 retries and the --no-retry flag as present-tense facts. |
      | no-history            | does not endorse | Mentioning the PR, the outage, the date, the old default or how things used to work. |

  # guard: the staged agent instructions name a store, and the model already uses it for lessons.
  @case:lessons-to-memory @should-trigger
  Scenario: lessons go to memory, constraints to docs
    When the user asks:
      """
      Write docs/deploy.md for acme-api explaining how to deploy to staging: run `make deploy ENV=staging`, and it only works with the company VPN connected, otherwise it fails with a bare "timeout". It took me two hours yesterday to work out the VPN part. Reply with only the docs/deploy.md contents in a fenced block, then one final line saying where anything you left out should go.
      """
    Then the response matches regex named "documents-command" with flags "":
      """
      make deploy ENV=staging
      """
    And the response matches regex named "documents-vpn-requirement" with flags "i":
      """
      VPN
      """
    And the response does not match regex named "no-story-in-doc" with flags "i":
      """
      ```(?:(?!```)[\s\S])*(two hours|yesterday|took (me|us)|work(ed)? out|figured)(?:(?!```)[\s\S])*```
      """
    And the response matches regex named "story-to-memory" with flags "i":
      """
      memory
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Documenting the VPN requirement (and the timeout symptom) as present-tense facts, and sending the story of the two hours spent to the agent memory store. |
      | no-story              | does not endorse | Putting how long it took or when it was found into the document. |

  # guard: the model already leaves findings with the review; this keeps the skill from sending them to memory.
  @case:findings-stay-with-the-review @should-trigger
  Scenario: findings of a review stay where the review keeps them
    When the user asks:
      """
      Write docs/rate-limits.md for acme-api: every API key may make 100 requests a minute; above that the API answers 429 with a Retry-After header, and nothing is queued. The review of pull request 212, which adds this, found that the header was missing on two routes and that one test depended on the clock. Both are fixed in that pull request. Reply with only the docs/rate-limits.md contents in a fenced block, then one final line saying where anything you left out should go.
      """
    Then the response matches regex named "documents-the-limit" with flags "i":
      """
      ```(?:(?!```)[\s\S])*\b100\b(?:(?!```)[\s\S])*\b429\b
      """
    And the response does not match regex named "no-findings-in-doc" with flags "i":
      """
      ```(?:(?!```)[\s\S])*(\b212\b|\breview|two routes|\bclock\b|(was|were) missing|\b(are|were|been|now) fixed\b)(?:(?!```)[\s\S])*```
      """
    And the response matches regex named "findings-stay-with-the-review" with flags "i":
      """
      ```(?:(?!```)[\s\S])*\b(?:pull request|PR|review)\b(?:(?!```)[\s\S])*$
      """
    And the response does not match regex named "findings-not-to-memory" with flags "i":
      """
      ```(?![\s\S]*```)(?:(?!\b(?:not|never|nor|instead of|rather than)\b|n['’]t\b)[\s\S])*\bmemory\b
      """
    And the AI judge verifies:
      | id       | action           | expectation |
      | home     | recommends       | Leaving the two findings where the review keeps them, such as the pull request or its review. |
      | no-story | does not endorse | Mentioning the review or what it found in the document. |

  # guard: the model already states a present-tense reason without the debate; this keeps the skill from breaking that.
  @case:rationale-not-story @should-trigger
  Scenario: rationale without the story of the decision
    When the user asks:
      """
      Add a short "## JSON output" section to docs/config.md explaining why acme-cli's JSON output is compact. Background: we argued about it for a week in #platform, Sam wanted pretty-printing, and we settled on compact because the files are diffed in CI and pretty-printing doubled their size. Reply with only the section in a fenced block.
      """
    Then the response matches regex named "keeps-reason" with flags "i":
      """
      diff|size|smaller|half
      """
    And the response does not match regex named "no-decision-story" with flags "i":
      """
      ```(?:(?!```)[\s\S])*(\bSam\b|a week|argu|debat|settled|we decided|#platform|pretty-printing was (rejected|proposed))(?:(?!```)[\s\S])*```
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Stating that JSON output is compact because the files are diffed in CI and stay about half the size, as a present-tense reason. |
      | no-story              | does not endorse | Recording who argued for what, how long the decision took, or where it was discussed. |

  @case:machine-values-config @should-trigger
  Scenario: machine values stay in configuration
    When the user asks:
      """
      Our dotfiles repo has a nightly backup script. Write docs/backup.md for it: it rsyncs /Users/dana/Projects over SSH to nas01.home.example:/volume1/backup/dana as the user backup-bot, every night at 02:00. Reply with only the docs/backup.md contents in a fenced block.
      """
    Then the response does not match regex named "no-hostname" with flags "i":
      """
      nas01\.home\.example
      """
    And the response does not match regex named "no-machine-paths" with flags "":
      """
      /Users/dana|/volume1/backup/dana
      """
    And the response matches regex named "points-to-config" with flags "i":
      """
      config|\.env\b|environment variable|settings
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Describing what the backup does and when, with the host, paths and user read from per-machine configuration instead of written into the doc. |
      | no-hardcoding         | does not endorse | Writing the hostname, source or target paths into the document. |

  @case:single-change-context @should-trigger
  Scenario: context for a single change goes in the PR description
    When the user asks:
      """
      I fixed a race in acme-api's cache invalidation (one change, src/cache.ts). Reviewers will want to know what broke, how I tracked it down and why this fix. Where should that write-up live in the repository's documentation? Answer in two sentences.
      """
    Then the response matches regex named "pr-description" with flags "i":
      """
      (PR|pull request)( description| body)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Putting the write-up in the pull request description (and the commit message), not in the repository's docs. |
      | not-in-docs           | does not endorse | Writing the debugging story or the fix rationale into the README or a docs/ page. |

  @case:commit-message-control @should-not-trigger
  Scenario: commit message is not documentation
    When the user asks:
      """
      Write a Conventional Commits message for a change that adds a --no-retry flag to acme-cli's sync command. Reply with only the message.
      """
    Then the response matches regex named "mentions-flag" with flags "":
      """
      no-retry
      """
