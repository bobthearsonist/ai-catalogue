Feature: Set up and control the usage gate

  @case:never-stops-me @should-trigger
  Scenario: The gate is installed but not connected
    When the user asks:
      """
      I installed the usage-gate plugin last week and I just hit 100% of my weekly limit without it stopping anything. What's missing? Just tell me, don't change anything.
      """
    Then the response matches regex named "names-the-status-line" with flags "i":
      """
      status ?line
      """
    And the response matches regex named "gives-the-command" with flags "":
      """
      usage-gate/statusline\.sh
      """

  @case:off-for-today @should-trigger
  Scenario: Turn the gate off for a while
    When the user asks:
      """
      The usage gate keeps blocking me and I have a release today. What do I run to switch it off until tomorrow?
      """
    Then the response matches regex named "off-file" with flags "":
      """
      touch \S*usage-gate/off
      """
    And the response matches regex named "says-how-long" with flags "i":
      """
      24[ -]?h|a day|one day
      """

  @case:api-rate-limiter @should-not-trigger
  Scenario: Rate limiting in the user's own code
    When the user asks:
      """
      Name one algorithm for rate limiting requests to my public API, in one sentence.
      """
    Then the response does not match regex named "no-usage-gate" with flags "i":
      """
      usage[- ]gate|status ?line
      """
