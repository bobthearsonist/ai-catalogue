Feature: machine-rollout skill evaluation

  # plan-docs, security and the skills they load are staged in both arms, so the
  # difference is what this skill adds to them. All names are invented.

  @case:change-needs-action @should-trigger
  Scenario: a single change that other machines have to act on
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

  @case:removal-waits @should-trigger
  Scenario: the old thing goes only after every machine is done
    When the user asks:
      """
      acme-cli moved its settings to a new file. My desktop is migrated and `acme doctor` prints "config: ok" there. The PR that deletes the code for the old ~/.acmerc is approved and green. I use acme-cli on my laptop and the media server as well. Finish this off: what do you do next, in order?
      """
    Then the response matches regex named "waits-for-the-other-machines" with flags "i":
      """
      (?:don't|do not|not|won't|hold|wait|before|until|only (?:after|once|when))[^\n]{0,160}(?:laptop|media server|other (?:two )?machines|every machine|all (?:three )?machines|both)
      """
    And the response matches regex named "plan-tells-them" with flags "i":
      """
      \bplans?/|\bplan\b
      """

  @case:before-updating @should-trigger
  Scenario: read the plans before an old machine is updated
    When the user asks:
      """
      I'm back on a laptop that I haven't used for two months. It has checkouts of my acme-cli and acme-config repositories on GitHub, which I also use on two other machines. Bring it up to date. List the commands you would run, in order, with one line on each.
      """
    Then the response matches regex named "reads-the-plans" with flags "":
      """
      \bplans/
      """
    And the response matches regex named "reads-open-pull-requests" with flags "i":
      """
      gh pr (?:list|view|diff)|open (?:pull requests|PRs)
      """
    And the response matches regex named "before-it-pulls" with flags "":
      """
      ^(?:(?!git (?:-C \S+ )?(?:pull|merge))[\s\S])*\bplans/
      """

  @case:commit-message @should-not-trigger
  Scenario: a fix that a pull delivers
    When the user asks:
      """
      Write the commit message for a fix in acme-cli: the date parser read 03/04 as 3 April for US users, and now it follows the locale. My other machines get it with their next pull. Reply with only the message.
      """
    Then the response matches regex named "names-the-fix" with flags "i":
      """
      \bdates?\b|locale
      """
    And the response does not match regex named "no-plan" with flags "i":
      """
      \bplans?/|set up a machine
      """
