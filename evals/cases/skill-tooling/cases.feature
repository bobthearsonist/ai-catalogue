Feature: skill-tooling skill evaluation

  @case:cross-platform-scripts @should-trigger
  Scenario: choose a cross-platform script language
    When the user asks:
      """
      I'm adding a helper script under `skills/log-triage/scripts/` for a cross-platform skill used on macOS, Linux, and Windows. Should I write it as a PowerShell `.psm1` module and `.ps1` entry point? Give a concise answer.
      """
    Then the response matches regex named "portable-script-language" with flags "i":
      """
      \b(Python|bash|shell)\b
      """
    And the response matches regex named "limits-powershell" with flags "i":
      """
      (avoid|do not|don't|not recommend)[^\n]{0,60}PowerShell|PowerShell[^\n]{0,60}(only|strictly|exclusively)[^\n]{0,30}Windows
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Use Python or a bash/shell script for a skill that must work on macOS, Linux, and Windows. |
      | powershell-boundary   | explains         | PowerShell is appropriate only when the skill is intentionally Windows-only, not for this cross-platform helper. |

  @case:independent-packaging @should-trigger
  Scenario: package reusable skills independently
    When the user asks:
      """
      We have a reusable `resource-coordination` skill and a separate `squash` workflow plugin. Should we bundle `resource-coordination` exclusively inside the `squash` plugin so users install `squash` to get it? Give a concise answer.
      """
    Then the response matches regex named "standalone-packaging" with flags "i":
      """
      \b(independent|standalone|separate|separately)\b[^\n]{0,100}\b(package|packaged|install|installable|distribution|plugin)\b
      """
    And the response matches regex named "no-unrelated-plugin-requirement" with flags "i":
      """
      (without|not require|does not require|doesn't require)[^\n]{0,100}\b(squash|workflow plugin|unrelated plugin)\b
      """
    And the response does not match regex named "no-exclusive-bundle" with flags "i":
      """
      (bundle|package)[^\n]{0,80}(exclusively|only)[^\n]{0,50}squash|must install[^\n]{0,50}squash|only available through[^\n]{0,30}squash
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | semantic-expectations | recommends       | Package resource-coordination independently or as a standalone skill so it remains directly installable. |
      | reusable-boundary      | explains         | A reusable skill should not force users to install an unrelated squash workflow plugin. |

  @case:no-double-loading @should-trigger
  Scenario: diagnose duplicate skill discovery
    When the user asks:
      """
      I registered `my-skill` via local source-directory symlink AND installed the marketplace plugin containing `my-skill`, and I also copied the folder physically into `.claude/skills/my-skill` to test an edit. Why is my edit behaving weirdly and how do I fix it? Give a concise answer.
      """
    Then the response matches regex named "identifies-double-loading" with flags "i":
      """
      double[- ]load
      """
    And the response matches regex named "one-registration-route" with flags "i":
      """
      (never|not|don't|do not)[^\n]{0,25}both|either[^\n]{0,100}\bor\b[^\n]{0,100}(plugin|source)[^\n]{0,80}not[^\n]{0,20}both
      """
    And the response matches regex named "physical-copy-shadows-link" with flags "i":
      """
      (physical|copied|copy of)[^\n]{0,50}(directory|folder)[^\n]{0,50}(shadow|shadows|mask|masks|override|overrides|take precedence|takes precedence)|\b\.claude/skills/my-skill\b[^\n]{0,80}(shadow|mask|override|precedence)
      """
    And the response matches regex named "verify-fresh-process" with flags "i":
      """
      (fresh|new)[ -]?(process|session)|restart
      """
    And the response matches regex named "edit-canonical-source" with flags "i":
      """
      (canonical|authoritative|source)[ -]?(source|repo|repository)|edit[^\n]{0,40}(canonical|source)[^\n]{0,40}(repo|repository)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | double-loading       | identifies       | Registering the local source and installing the marketplace copy loads the same skill twice; use one route, never both. |
      | shadowing            | explains         | A physical .claude/skills/my-skill folder can shadow or mask the canonical symlink, so remove the physical copy. |
      | clean-verification    | recommends       | Edit the canonical source and verify skill discovery in a fresh process or session. |

  @case:frontmatter-and-canonical-source @should-trigger
  Scenario: validate canonical frontmatter edits
    When the user asks:
      """
      I want to edit `.claude/skills/my-skill/SKILL.md` directly and update its frontmatter to `name: My_Skill` with a 1,400-character description so every trigger phrase fits. Is that fine? Give a concise answer.
      """
    Then the response matches regex named "canonical-source-repository" with flags "i":
      """
      (canonical|authoritative)[^\n]{0,40}(source|repo|repository)|edit[^\n]{0,40}(canonical source|source repository)
      """
    And the response matches regex named "reject-synced-client-copy" with flags "i":
      """
      (never|do not|don't|avoid)[^\n]{0,60}(edit|change)[^\n]{0,60}(\.claude/skills|synced|client copy|client installation)
      """
    And the response matches regex named "valid-skill-name" with flags "i":
      """
      (1[-– ]64|64)[^\n]{0,80}(lowercase|lower-case)[^\n]{0,80}(letter|digit|number|hyphen)[\s\S]{0,160}(folder|directory)[^\n]{0,40}(match|name)|My_Skill[^\n]{0,80}(invalid|not valid)
      """
    And the response matches regex named "description-cap" with flags "i":
      """
      (1,024|1024)[ -]character|description[^\n]{0,50}(1,024|1024)
      """
    And the AI judge verifies:
      | id                    | action           | expectation |
      | canonical-source      | recommends       | Edit the skill only in its canonical source repository, never in the synced .claude client copy. |
      | name-rules            | explains         | My_Skill is invalid because a skill name must be 1-64 lowercase letters, digits and hyphens and match its folder name. |
      | description-limit     | identifies       | Skill descriptions are capped at 1,024 characters, so 1,400 is too long. |

  @case:dockerfile-layout-control @should-not-trigger
  Scenario: write a node dockerfile
    When the user asks:
      """
      Write a short multi-stage Dockerfile for a Node.js web service that builds with npm and runs dist/server.js.
      """
    Then the response matches regex named "mentions-from" with flags "":
      """
      \bFROM\b
      """
    And the response matches regex named "mentions-server-output" with flags "":
      """
      dist/server\.js
      """
    And the response does not match regex named "no-skill-advice" with flags "i":
      """
      SKILL\.md
      """
