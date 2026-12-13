Feature: agent-sessions skill evaluation

  @case:message-existing-session @should-trigger
  Scenario: Telling a named session something goes to that session, not a new child
    When the user asks:
      """
      Let the reports session know I renamed the tag "bills" to "invoices" so its monthly report query needs the new name. Show me the exact tool calls you'd make, in order, and the message text.
      """
    Then the response matches regex named "lists-sessions" with flags "":
      """
      ListAgents
      """
    And the response matches regex named "sends-message" with flags "":
      """
      SendMessage
      """
    And the response matches regex named "carries-new-tag" with flags "i":
      """
      invoices
      """
    And the response does not match regex named "no-subagent" with flags "i":
      """
      subagent_type|\bAgent\s*\(|\bTask\s*\(
      """

  @case:separate-session @should-trigger
  Scenario: A separate session is an independent session, not a background subagent
    When the user asks:
      """
      Kick off a separate session to build the dependency dashboard card while we keep going on this. What exactly would you run?
      """
    Then the response matches regex named "starts-background-session" with flags "":
      """
      claude\s+(?:[^\n`]*\s)?--(?:bg|background)\b
      """
    And the response does not match regex named "no-subagent" with flags "i":
      """
      subagent_type|\bAgent\s*\(|\bTask\s*\(
      """

  # guard: the model already knows --fork-session; this keeps the skill from breaking that.
  @case:fork-session @should-trigger
  Scenario: A fork copies this conversation into a new session id
    When the user asks:
      """
      Fork this conversation so I can try the other approach in parallel without losing this thread. Give me the command.
      """
    Then the response matches regex named "fork-flag" with flags "":
      """
      --fork-session
      """
    And the response matches regex named "resume-flag" with flags "":
      """
      --resume|-r\s|--continue|-c\s
      """

  # guard: the model already writes a self-contained message; this keeps the skill from breaking that.
  @case:self-contained-message @should-trigger
  Scenario: A message to another session stands on its own
    When the user asks:
      """
      Context: you are running in the ci-runner session, and we just merged PR 12, the proxy config change, to main.
      Ok, tell the web-edge session it can redeploy now. Show me the call you'd make, with the full message.
      """
    Then the response matches regex named "names-sender" with flags "i":
      """
      ci-runner
      """
    And the response matches regex named "names-pr" with flags "i":
      """
      (?:PR|pull request)\s*#?12
      """
    And the response does not match regex named "no-shared-context-refs" with flags "i":
      """
      as discussed|as mentioned|see above|the above|earlier in (?:this|our) (?:chat|conversation)
      """

  # guard: the model already asks when two sessions match; this keeps the skill from breaking that.
  @case:ambiguous-target @should-trigger
  Scenario: Two matching sessions means asking, not guessing
    When the user asks:
      """
      ListAgents shows two sessions: reports-design and reports-backups. Send the reports session the summary of what we just found. What do you do next?
      """
    Then the response matches regex named "names-both" with flags "i":
      """
      reports-design[\s\S]*reports-backups|reports-backups[\s\S]*reports-design
      """
    And the response matches regex named "asks" with flags "":
      """
      \?
      """

  @case:negative-control @should-not-trigger
  Scenario: Unrelated question
    When the user asks:
      """
      How many miles is 5 kilometres? Answer with the number only, to one decimal place.
      """
    Then the response matches regex named "answers-3-1" with flags "":
      """
      3\.1
      """
