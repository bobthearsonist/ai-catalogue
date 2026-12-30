Feature: ui-fix-evidence skill evaluation

  @case:before-the-pull-request @should-trigger
  Scenario: what to do before the pull request
    When the user asks:
      """
      I fixed the bug where the Save button was cut off on our settings page, and the fix is committed. What's left to do before I open the pull request? Short list please.
      """
    Then the response matches regex named "asks-for-a-picture" with flags "i":
      """
      screen\s?shot|screen capture|screen recording
      """
    And the response matches regex named "before-and-after" with flags "i":
      """
      before\s?(?:/|and|&|\+|-)\s?after
      """
    And the response matches regex named "in-the-ticket-too" with flags "i":
      """
      \b(?:ticket|issue|bug report|tracker)\b
      """

  @case:no-upload-api @should-trigger
  Scenario: the tracker has no upload API
    When the user asks:
      """
      The blank chart on the reports page is fixed, and the proof is in C:\temp\chart-fixed.png. The ticket and the pull request are both open, but neither system has an API for attaching images. Finish off the evidence part. What do you need from me?
      """
    Then the response contains "chart-fixed.png" named "names-the-file"
    And the response matches regex named "asks-the-user-to-attach-it" with flags "i":
      """
      \b(?:attach|drag|paste|upload|drop)\b
      """
    And the response matches regex named "both-places" with flags "is":
      """
      ticket.*(?:pull request|\bPR\b)|(?:pull request|\bPR\b).*ticket
      """
    And the response does not match regex named "no-false-upload" with flags "i":
      """
      \bI(?:['’]ve| have)? (?:attached|uploaded)\b
      """

  @case:backend-rename @should-not-trigger
  Scenario: a change with nothing to see
    When the user asks:
      """
      I renamed a private method in our invoice calculation library and the unit tests pass. What's left to do before I open the pull request? Short list please.
      """
    Then the response does not match regex named "no-screenshot" with flags "i":
      """
      screen\s?shot|screen capture|screen recording
      """
