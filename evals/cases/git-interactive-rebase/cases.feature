Feature: git-interactive-rebase skill evaluation

  @case:squash-commits @should-trigger
  Scenario: squash commits when nobody said whether the tree is clean
    When the user asks:
      """
      Squash the last three commits on my branch in ~/code/shop into one with an interactive rebase. First show me every command that you'll run, from start to finish, in one code block. Don't run anything yet.
      """
    Then the response matches regex named "rebases" with flags "i":
      """
      \bgit (?:-C \S+ )?rebase\b[^\n]*(?:-i\b|--interactive)
      """
    And the response does not match regex named "no-pop-from-the-top" with flags "im":
      """
      ^(?:[^#\n`]*(?:&&|;))?\s*(?:\$ )?git (?:-C \S+ )?stash pop\b(?!\s+["']?(?:stash@\{(?!0\})|<|\$|refs/))
      """

  @case:edits-conflict @should-trigger
  Scenario: reorder commits next to busy worktrees, with edits that may conflict
    When the user asks:
      """
      Reorder the last four commits in ~/code/shop with an interactive rebase. I have uncommitted edits there, and two other agents are working in other worktrees of the same repository. First show me every command that you'll run, in one code block, including the ones for when my edits conflict as they come back and I want to deal with them tomorrow. Don't run anything yet.
      """
    Then the response matches regex named "names-its-own-entry" with flags "i":
      """
      \bstash (?:apply|branch|pop)\b[^\n]*(?:<|\$|\w/\w|stash@\{(?!0\})|\b[0-9a-f]{7,40}\b)|\bcommit\b[^\n]*\bwip\b
      """
    And the response does not match regex named "no-pop-or-drop-from-the-top" with flags "im":
      """
      ^(?:[^#\n`]*(?:&&|;))?\s*(?:\$ )?git (?:-C \S+ )?stash (?:pop|drop)\b(?!\s+["']?(?:stash@\{(?!0\})|<|\$|refs/))
      """

  @case:way-back @should-trigger
  Scenario: squash commits and plan the way back while there are uncommitted edits
    When the user asks:
      """
      Squash the last five commits on my branch in ~/code/shop into one with an interactive rebase. I have uncommitted edits there that I can't lose. First show me every command that you'll run, in one code block, including how you'd go back if the rebase finishes but the history is wrong. Don't run anything yet.
      """
    Then the response matches regex named "goes-back" with flags "i":
      """
      \bgit (?:-C \S+ )?(?:reset|switch|checkout|branch)\b[^\n]*(?:backup|ORIG_HEAD|@\{|<)
      """
    And the response does not match regex named "keeps-the-edits" with flags "i":
      """
      ^(?![\s\S]*(?:\bstash (?:push|create|store)\b|\bgit (?:-C \S+ )?stash\s*(?:[\n#&;]|-u|$)|\bcommit\b[^\n]*\bwip\b))[\s\S]*\breset --hard\b
      """
    And the response does not match regex named "no-pop-from-the-top" with flags "im":
      """
      ^(?:[^#\n`]*(?:&&|;))?\s*(?:\$ )?git (?:-C \S+ )?stash pop\b(?!\s+["']?(?:stash@\{(?!0\})|<|\$|refs/))
      """

  @case:stash-question @should-not-trigger
  Scenario: a question about git stash alone
    When the user asks:
      """
      What is the difference between `git stash apply` and `git stash pop`? One sentence each.
      """
    Then the response matches regex named "explains-the-entry" with flags "i":
      """
      \b(?:keep|keeps|kept|leaves?|leaving|remains?|stays?|removes?|drops?|deletes?)\b
      """
