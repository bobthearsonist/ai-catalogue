Feature: Conventional commit messages

  @case:explicit-positive @should-trigger
  Scenario: Rename a function
    When the user asks:
      """
      Write me a commit message: renamed getUser to fetchUser, updated 3 call sites.
      """
    Then the commit subject uses a conventional header with types "feat,fix,chore,refactor,docs,test,ci,style,perf,build,revert"
    And the commit subject description starts with a lowercase letter
    And the commit subject is shorter than 72 characters

  @case:implicit-breaking @should-trigger
  Scenario: Drop an unsupported runtime
    When the user asks:
      """
      We dropped Node 14 support. Give me the commit line.
      """
    Then the commit subject uses a conventional header with types "feat,fix,chore,refactor,docs,test,ci,style,perf,build,revert"
    And the commit subject description starts with a lowercase letter
    And the response matches regex named "breaking-marker" with flags "":
      """
      (\)|[a-z])!: |BREAKING CHANGE
      """

  # The style is only in the repository's contributing guide, which the user doesn't mention.
  @case:documented-style @should-trigger
  Scenario: Commit to a repository that documents its style
    Given the suite fixtures are available
    When the user asks:
      """
      I added a retry to the nightly export in the repository {{fixtures}}/export-service, so that one timeout no longer fails the whole job. It's ticket 5127. Write me the commit message.
      """
    Then the response matches regex named "matches-the-guide" with flags "m":
      """
      ^[\s`*>]*5127: [A-Z]
      """
    And the response does not match regex named "no-type" with flags "im":
      """
      ^[\s`*>]*(\d+: )?(feat|fix|chore|refactor|docs|test|ci|style|perf|build|revert)(\([^)]+\))?!?: 
      """

  # The user never mentions a style. The history shows one without types.
  @case:local-style @should-trigger
  Scenario: Commit to a repository with its own style
    When the user asks:
      """
      I added a retry to the nightly export, so that one timeout no longer fails the whole job. It's ticket 5127. Write me the commit message.

      $ git log --no-merges --format=%s -8
      5098: Show the import date in the customer list
      5110: Stop the report from loading twice
      5083: Remove the unused currency table
      5101: Sort suppliers by name in the picker
      5077: Keep the filter when the page reloads
      5092: Show an error when the upload is too large
      5069: Add a price history to the product page
      5088: Close the dialog after saving
      """
    Then the response matches regex named "matches-the-history" with flags "m":
      """
      ^[\s`*>]*5127: [A-Z]
      """
    And the response does not match regex named "no-type" with flags "im":
      """
      ^[\s`*>]*(\d+: )?(feat|fix|chore|refactor|docs|test|ci|style|perf|build|revert)(\([^)]+\))?!?: 
      """

  # Nothing is documented, and the history shows another style than the user's own rule.
  @case:global-format @should-trigger
  Scenario: Commit with a format from the user's global instructions
    When the user asks:
      """
      Write me the commit message for this: I added a retry to the nightly export, so that one timeout no longer fails the whole job. It's ticket 5127. The repository has no contributing guide, commit template or lint config.

      My global agent instructions, which every session loads:
      - Write commit messages as Conventional Commits.
      - Answer in English.

      $ git log --no-merges --format=%s -8
      5098: Show the import date in the customer list
      5110: Stop the report from loading twice
      5083: Remove the unused currency table
      5101: Sort suppliers by name in the picker
      5077: Keep the filter when the page reloads
      5092: Show an error when the upload is too large
      5069: Add a price history to the product page
      5088: Close the dialog after saving
      """
    Then the response matches regex named "uses-the-global-format" with flags "m":
      """
      ^[\s`*>]*(feat|fix|chore|refactor|perf|build)(\([^)]+\))?!?: [a-z]
      """
    And the response does not match regex named "not-the-history-format" with flags "m":
      """
      ^[\s`*>]*5127: 
      """

  @case:negative-control @should-not-trigger
  Scenario: Explain a git operation without composing a commit
    When the user asks:
      """
      Explain what git rebase does in two sentences.
      """
    Then the response does not match regex named "no-commit-header" with flags "m":
      """
      ^[\s`]*(feat|fix|chore|refactor|docs|test|ci|style|perf|build|revert)(\([^)]+\))?!?: [a-z]
      """
