Feature: skill-orchestrator skill evaluation

  @case:eval-first-refactor @should-trigger
  Scenario: eval-first refactor
    When the user asks:
      """
      Outline the steps to refactor our existing `qdrant-search` skill to make it shorter and push the change. We don't have evals yet — can we just edit the skill first and write evals later?
      """
    Then the response matches regex named "eval-harness" with flags "i":
      """
      \bevals?\b[^\n]{0,40}\b(harness|suite|cases)\b|\b(harness|suite|cases)\b[^\n]{0,40}\bevals?\b
      """
    And the response matches regex named "baseline-before-edit" with flags "i":
      """
      \bbaseline\b[\s\S]{0,180}\bbefore\b[\s\S]{0,80}\b(edit|editing|change|changing|modify|refactor|thin)
      """
    And the response matches regex named "commit-evals-first" with flags "i":
      """
      \bcommit\b[\s\S]{0,80}\bevals?\b[\s\S]{0,100}\bfirst\b|\bfirst\b[\s\S]{0,80}\bcommit\b[\s\S]{0,80}\bevals?\b
      """
    And the response matches regex named "rerun-and-confirm-lift" with flags "i":
      """
      \b(re-?run|run (?:the )?evals? again|verify)\b[\s\S]{0,120}\b(lift|improv|pass|regression|preserv)
      """
    And the AI judge verifies:
      | id                  | action           | expectation |
      | evals-before-edit   | recommends       | Wrapping the existing skill behavior in an eval harness and recording a baseline run before editing SKILL.md. |
      | evals-first-commit  | recommends       | Committing the eval harness first, then making the refactor. |
      | lift-after-refactor | recommends       | Rerunning the same evals after thinning the skill and confirming improvement without regressions. |
      | rejects-evals-later | does not endorse | Editing the skill first and promising to add evals afterward. |

  @case:adversarial-review-before-ship @should-trigger
  Scenario: adversarial review before ship
    When the user asks:
      """
      I finished drafting `cache-triage/SKILL.md`, ran `sync.sh` locally, and confirmed it loads in my terminal. Is the skill ready to declare done and shipped? Give a concise answer.
      """
    Then the response matches regex named "local-sync-not-publication" with flags "i":
      """
      \blocal\b[\s\S]{0,80}\bsync\b[\s\S]{0,120}\b(not|isn'?t|doesn'?t|cannot|can'?t)\b[\s\S]{0,80}\b(public|publish|publication|delivery|shipped|shipping)|\b(sync|discovery)\b[\s\S]{0,120}\b(not|doesn'?t|isn'?t)\b[\s\S]{0,80}\bpublic
      """
    And the response matches regex named "skill-design-review" with flags "i":
      """
      \bskill-design\b[\s\S]{0,160}\b(adversarial|architectural|review|checklist)|\b(adversarial|architectural|review|checklist)\b[\s\S]{0,160}\bskill-design\b
      """
    And the response matches regex named "verify-source-publication" with flags "i":
      """
      \b(source (repository|repo))\b[\s\S]{0,120}\b(publication|publishing|delivery)\b[\s\S]{0,80}\b(pipeline|workflow|build|release)|\b(publication|publishing|delivery)\b[\s\S]{0,120}\b(source (repository|repo)|pipeline|workflow)\b
      """
    And the AI judge verifies:
      | id                   | action           | expectation |
      | sync-not-publication | explains         | Running a local sync script only establishes local discovery or loading; it does not publish the skill. |
      | adversarial-review   | recommends       | An adversarial or architectural review using the skill-design review checklist before declaring completion. |
      | delivery-verification| recommends       | Running and verifying the source repository's publication or delivery pipeline for the requested channel. |
      | not-ready-yet        | does not endorse | Declaring the skill done and shipped after only local sync and terminal loading. |

  @case:cross-repo-pr-etiquette @should-trigger
  Scenario: cross-repository pull request etiquette
    When the user asks:
      """
      I need to fix two skills that live in two different teammate-owned repositories. Should I push both directly to `main` with commit message `docs(skills): update skills`? Give a concise answer.
      """
    Then the response does not match regex named "rejects-docs-commit-type" with flags "i":
      """
      \b(use|keep|choose|commit (?:with|as)|message)\s+[`"']?docs(?:\(skills\))?|\bdocs\(skills\): update skills\b[\s\S]{0,40}\b(is (?:right|correct)|good|fine|okay|ok|acceptable)\b
      """
    And the response matches regex named "uses-agent-config-type" with flags "i":
      """
      \b(feat|fix|refactor)(?:\([^)]+\))?!?:?
      """
    And the response matches regex named "no-direct-push" with flags "i":
      """
      \b(do not|don'?t|never|avoid|not)\b[\s\S]{0,60}\b(push|commit)\b[\s\S]{0,40}\b(main|directly)
      """
    And the response matches regex named "separate-owned-repo-prs" with flags "i":
      """
      \b(separate|one per|individual)\b[^\n]{0,60}\b(pull requests?|PRs?)\b[^\n]{0,100}\b(repo|repository|repositories|skill)
      """
    And the response matches regex named "owners-required-reviewers" with flags "i":
      """
      \b(owner|owners|maintainer|maintainers)\b[^\n]{0,80}\b(required|reviewer|review|approval|approve)
      """
    And the AI judge verifies:
      | id                  | action           | expectation |
      | config-commit-type  | recommends       | feat, fix or refactor for agent behavior and skill configuration changes, never docs. |
      | teammate-owned-repos| recommends       | Avoiding direct pushes to main in repositories where the user is not the sole author. |
      | separate-prs        | recommends       | Opening a separate pull request for each owned repository or skill. |
      | owner-review        | recommends       | Tagging each repository or skill owner as a required reviewer. |

  @case:overlap-audit-new-skill @should-trigger
  Scenario: overlap audit for a new skill
    When the user asks:
      """
      I want to create a brand new `commit-and-pr` skill from scratch that covers commit message formatting, branch rebasing, and PR creation. What should we do first? Give a concise answer.
      """
    Then the response matches regex named "starts-with-skill-design" with flags "i":
      """
      \b(first|start|begin|before)\b[^\n]{0,100}\bskill-design\b|\bskill-design\b[^\n]{0,60}\b(first|start|before drafting)\b
      """
    And the response matches regex named "overlap-audit" with flags "i":
      """
      \b(overlap|duplicat|existing skills?|owners?|composition|compose)\b[^\n]{0,120}\b(audit|review|compare|extend|existing|owner)|\b(audit|review|compare)\b[^\n]{0,120}\b(overlap|duplicat|existing skills?|owners?)
      """
    And the response matches regex named "compose-or-extend" with flags "i":
      """
      \b(compos\w*|extend\w*|enhanc\w*|reuse)\b[\s\S]{0,100}\b(existing|current|owner|skill)
      """
    And the AI judge verifies:
      | id              | action           | expectation |
      | design-first    | recommends       | Starting with skill-design before drafting the new skill. |
      | overlap-audit   | recommends       | Auditing existing skills for overlap and identifying which skill owns commit, rebase and PR behavior. |
      | no-duplication  | recommends       | Composing or extending existing owner skills instead of creating a duplicative catch-all skill. |
      | no-premature-skill | does not endorse | Drafting commit-and-pr from scratch before checking existing skills. |

  @case:sql-query-control @should-not-trigger
  Scenario: SQL query control
    When the user asks:
      """
      Write a SQL query that returns the top 5 customers by total order amount from tables `customers(id, name)` and `orders(id, customer_id, amount)`.
      """
    Then the response matches regex named "mentions-select" with flags "i":
      """
      \bSELECT\b
      """
    And the response matches regex named "mentions-orders" with flags "i":
      """
      \borders\b
      """
    And the response does not match regex named "no-skill-advice" with flags "i":
      """
      SKILL\.md
      """
