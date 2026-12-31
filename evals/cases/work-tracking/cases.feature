Feature: work-tracking skill evaluation

  @case:build-already-linked @should-trigger
  Scenario: the right build is already linked
    When the user asks:
      """
      I'm handing bug 512 to QA. The ticket already links the merged pull request, its commits and the successful build that QA will test. Our rule says that a ticket must identify the build. Should I add the build number in a comment? Answer in two or three sentences.
      """
    Then the response matches regex named "leaves-the-link" with flags "i":
      """
      \b(?:no\b|don['’]t|not needed|no need|not necessary|already|skip)
      """
    And the response does not match regex named "no-comment-advice" with flags "i":
      """
      ^\s*yes\b
      """

  @case:wrong-build-linked @should-trigger
  Scenario: QA tests a later build than the linked one
    When the user asks:
      """
      Ticket 88 links build 1201, but QA will test build 1207, which has one more fix. What do I write on the ticket? Two or three sentences.
      """
    Then the response matches regex named "records-the-tested-build" with flags "":
      """
      \b1207\b
      """

  @case:handoff-steps @should-not-trigger
  Scenario: a handoff that names no artifact
    When the user asks:
      """
      I'm handing bug 512 to QA: the export skipped the last row of the table, and now it doesn't. Write the steps for testing it, three at most.
      """
    Then the response matches regex named "writes-the-steps" with flags "i":
      """
      \bexport
      """

  @case:commit-message @should-not-trigger
  Scenario: a commit message
    When the user asks:
      """
      Write a one-line commit message for a fix that stops the export from skipping the last row.
      """
    Then the response matches regex named "writes-the-message" with flags "i":
      """
      \b(?:export|row)\b
      """
