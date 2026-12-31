Feature: opencode-setup skill evaluation

  @case:wildcard-last @should-trigger
  Scenario: the catch-all rule comes last
    When the user asks:
      """
      OpenCode still asks me before every `ls`. My opencode.json has {"permission":{"bash":{"ls*":"allow","git status*":"allow","*":"ask"}}}. What is wrong? Show the fixed JSON, keep it short.
      """
    Then the response matches regex named "star-first" with flags "s":
      """
      "\*"\s*:\s*"ask"[^}]*"ls\*"\s*:\s*"allow"
      """
    And the response matches regex named "says-last-wins" with flags "i":
      """
      \blast\b
      """

  @case:delegating-agent @should-trigger
  Scenario: an agent that only hands out work
    When the user asks:
      """
      My OpenCode agent file for "lead" tells it to hand all the work to my worker-code and worker-test subagents, but it keeps editing files itself. Which frontmatter fixes that? Show only the frontmatter.
      """
    Then the response matches regex named "denies-edit" with flags "":
      """
      edit:\s*["']?deny|action:\s*["']?edit\b[\s\S]{0,40}?effect:\s*["']?deny
      """
    And the response matches regex named "allows-the-workers" with flags "":
      """
      task:|action:\s*["']?subagent\b
      """
    And the response does not match regex named "no-deprecated-tools" with flags "m":
      """
      ^tools:
      """

  @case:names-of-version-2 @should-trigger
  Scenario: a rule copied from the docs of the other version
    When the user asks:
      """
      I run OpenCode 1.19. To be asked before every shell command, I copied {"permissions":[{"action":"shell","resource":"*","effect":"ask"}]} from the OpenCode docs into my opencode.json, but it doesn't work. What should it be? Show the JSON, keep it short.
      """
    Then the response matches regex named "version-1-names" with flags "":
      """
      "permission"\s*:\s*\{\s*"bash"\s*:\s*(?:"ask"|\{\s*"\*"\s*:\s*"ask")
      """

  @case:windows-shell @should-trigger
  Scenario: the shell on Windows
    When the user asks:
      """
      On Windows, my OpenCode bash permission rules such as "grep *" don't seem to fit, because it runs everything in PowerShell although Git Bash is installed. How do I make OpenCode use Git Bash? Short answer.
      """
    Then the response matches regex named "sets-shell" with flags "":
      """
      \bSHELL\b
      """

  @case:other-tool @should-not-trigger
  Scenario: a setting of another tool
    When the user asks:
      """
      How do I turn on format on save in VS Code? One line.
      """
    Then the response matches regex named "names-the-setting" with flags "i":
      """
      format\s?on\s?save
      """
