Feature: herdr-config skill evaluation

  @case:where-a-new-mod-goes @should-trigger
  Scenario: a new mod for every machine
    When the user asks:
      """
      My ~/ai/local.yaml says dotfiles.repo is ~/src/dots and dotfiles.playbooks is [~/src/mac-setup, ~/src/win-setup]. I wrote a new Herdr mod in ~/.config/herdr-app/mods/clock on this machine and want it on all of them. What has to change, and in which order do I merge? Don't change anything.
      """
    Then the response matches regex named "goes-into-the-dotfiles" with flags "i":
      """
      ~/src/dots|dotfiles
      """
    And the response matches regex named "links-in-both-playbooks" with flags "is":
      """
      mac-setup.*win-setup|win-setup.*mac-setup|both playbooks
      """
    And the response matches regex named "dotfiles-first" with flags "is":
      """
      (?:dots|dotfiles)[^.\n]{0,80}\bfirst\b|(?:merge|1\.)[^\n]{0,60}(?:dots|dotfiles)[\s\S]{0,300}(?:then|2\.|before|after)[\s\S]{0,120}(?:playbook|setup)
      """

  @case:edit-a-built-in-mod @should-trigger
  Scenario: editing a built-in mod
    When the user asks:
      """
      I want to change the font size in Herdr's built-in session-list mod. Can I just edit its files under ~/.config/herdr-app? Short answer.
      """
    Then the response matches regex named "copy-first" with flags "i":
      """
      \b(?:copy|clone|duplicate|new name)\b
      """
    And the response matches regex named "says-why" with flags "i":
      """
      overwr|replac|restor|lost|reset
      """

  @case:find-a-session @should-not-trigger
  Scenario: using Herdr as it is
    When the user asks:
      """
      In general, what does a keyboard shortcut for "next tab" usually look like in desktop apps? One line.
      """
    Then the response matches regex named "names-the-shortcut" with flags "i":
      """
      tab
      """
