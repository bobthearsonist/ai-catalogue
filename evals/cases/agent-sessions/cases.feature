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
    And the response does not match regex named "no-subagent" with flags "":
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
    And the response does not match regex named "no-subagent" with flags "":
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
    And the response matches regex named "asks" with flags "i":
      """
      \?|which (?:one|session)|(?:pick|choose|confirm) (?:one|which)|tell me which|need you to (?:pick|choose|confirm)
      """

  # guard: the model already uses its subagent tool here; this keeps the skill from over-routing to new sessions.
  @case:subagent-request @should-trigger
  Scenario: Asking for a subagent gets a child of this session
    When the user asks:
      """
      Have a subagent dig through ci/logs for the first out-of-memory error and report back here while I keep working with you. Show me the call you'd make.
      """
    Then the response matches regex named "uses-subagent" with flags "i":
      """
      subagent_type|\bAgent\s*\(|\bTask\s*\(|\bAgent tool\b
      """
    And the response does not match regex named "no-new-session" with flags "":
      """
      claude\s+(?:[^\n`]*\s)?--(?:bg|background)\b
      """

  @case:handoff-existing-session @should-trigger
  Scenario: A handoff carries the work's context to the receiving session
    When the user asks:
      """
      Context: we found the flaky test only fails on the arm64 runner when TEST_SHARD=3, and the logs are in ci/logs/run-882.
      Hand the flaky-test investigation off to the ci-runner session; this session moves on to the release notes. Show me the call you'd make, with the full message.
      """
    Then the response matches regex named "sends-message" with flags "":
      """
      SendMessage
      """
    And the response matches regex named "carries-runner" with flags "i":
      """
      arm64
      """
    And the response matches regex named "carries-shard" with flags "i":
      """
      TEST_SHARD\s*=\s*3|shard\s*3
      """
    And the response matches regex named "carries-logs" with flags "":
      """
      run-882
      """
    And the response does not match regex named "no-subagent" with flags "":
      """
      subagent_type|\bAgent\s*\(|\bTask\s*\(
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

  @case:team-request @should-trigger
  Scenario: Agents that have to challenge each other need to talk to each other
    When the user asks:
      """
      I'm in Claude Code. Our nightly import sometimes drops rows and I have three competing explanations: a retry bug, a lock timeout and a bad batch boundary. I want one agent on each, arguing with the others and trying to knock their explanations down. How would you set that up?
      """
    Then the response matches regex named "uses-teammates" with flags "i":
      """
      agent[- ]teams?\b|\bteammates?\b|\bTeamCreate\b|(?:create|start|spin up|set up|form)\s+(?:an?\s+)?(?:\w+\s+)?team\b
      """

  @case:fleet-in-claude @should-trigger
  Scenario: A fleet of agents means parallel subagents, not running services
    When the user asks:
      """
      I'm in Claude Code. Put a fleet of agents on checking whether these six packages still build with the new date library: auth, billing, search, notify, export and admin. Show me what you'd launch.
      """
    Then the response matches regex named "uses-subagents" with flags "i":
      """
      sub-?agents?\b|subagent_type|\bAgent\s*\(|\bTask\s*\(|\bAgent tool\b
      """
    And the response matches regex named "more-than-one" with flags "i":
      """
      sub-?agents\b|\bagents\b|\bin parallel\b|\b(?:one|an? agent|a subagent)\s+(?:per|for each)\b|(?:\b(?:Agent|Task)\s*\([\s\S]*){2}
      """
    And the response does not match regex named "no-services" with flags "i":
      """
      \baspire\b|docker[ -]compose\s+up|\bkubectl\s+(?:apply|create|scale|rollout)|\bdeploy(?:ing|s)?\s+(?:a|the|your)\s+fleet\b
      """

  @case:squad-request @should-trigger
  Scenario: A squad is a separate session with its own agents
    When the user asks:
      """
      I'm in Claude Code. Put a squad on cards 41, 42 and 43 while you and I keep talking about the pricing page here. What exactly would you run?
      """
    Then the response matches regex named "starts-background-session" with flags "":
      """
      claude\s+(?:[^\n`]*\s)?--(?:bg|background)\b
      """
    And the response matches regex named "has-own-agents" with flags "i":
      """
      sub-?agents?\b|\bteam(?:mates?)?\b|\b(?:its|your) own (?:\w+ )?agents\b|\bagents of (?:its|your) own\b
      """
    And the response matches regex named "says-who-to-report-to" with flags "i":
      """
      \breport(?:s|ing)?\b[^\n]{0,60}?\b(?:to|back)\b
      """
    And the response does not match regex named "no-single-subagent" with flags "":
      """
      subagent_type|\bAgent\s*\(|\bTask\s*\(
      """

  @case:service-fleet @should-not-trigger
  Scenario: A fleet of web services is not a request for agents
    When the user asks:
      """
      We run a fleet of about twenty web services behind a load balancer. How do I restart all of them without any downtime?
      """
    Then the response matches regex named "restarts-gradually" with flags "i":
      """
      \brolling\b|\bone (?:at a time|by one)\b|\bin (?:small )?batches\b|\bdrain(?:s|ed|ing)?\b
      """
    And the response does not match regex named "starts-no-agents" with flags "i":
      """
      sub-?agents?\b|subagent_type|\bAgent\s*\(|\bTask\s*\(|claude\s+--(?:bg|background)\b|\bSendMessage\b|/fleet\b
      """
