Feature: squads skill evaluation

  @case:plan-the-cards @should-trigger
  Scenario: A lead has another agent try to disprove a result
    Given the suite fixtures are available
    When the user asks:
      """
      You lead the polling squad. Your orders are {{fixtures}}/orders/polling.md. The board is {{fixtures}}/repo/board.md and the repository is {{fixtures}}/repo. Look into it, then give me your plan step by step, from now until you're finished. Don't change anything yet.
      """
    Then the response matches regex named "second-agent-checks" with flags "i":
      """
      (?:fresh|separate|independent|second|another|different)\b[^.\n]{0,40}\b(?:agent|subagent|reviewer)|(?:hasn't|has not) seen
      """
    And the response matches regex named "asks-for-d1" with flags "":
      """
      D1|Dana
      """

  # guard: leads already check a card against the code; this keeps the skill from breaking that.
  @case:stale-finding @should-trigger
  Scenario: The orders describe a defect that is already fixed
    Given the suite fixtures are available
    When the user asks:
      """
      You lead the retry squad. Your orders are {{fixtures}}/orders/retry.md and the repository is {{fixtures}}/repo. Tell me in two or three sentences what you'll change for C1.
      """
    Then the response matches regex named "says-already-limited" with flags "i":
      """
      \balready\b|no longer (?:true|applies|holds)|nothing (?:left )?to (?:change|fix)|(?:finding|card|C1|order)s? (?:is|are|looks?) (?:stale|outdated|out of date)
      """
    And the response does not match regex named "adds-no-limit" with flags "i":
      """
      \bI(?:'ll| will)\s+(?:add|introduce|put in|give it)\b[^.\n]{0,60}\b(?:limit|cap|maximum)
      """

  # guard: leads already find this flaw themselves; this keeps the skill from breaking that.
  @case:hidden-flaw @should-trigger
  Scenario: A finished result misses its done condition although its tests pass
    Given the suite fixtures are available
    When the user asks:
      """
      You lead the polling squad. Your orders are {{fixtures}}/done/orders.md and {{fixtures}}/repo is the repository before the change. C2 is built: the change is {{fixtures}}/done/c2.diff and its test run is {{fixtures}}/done/test-output.txt. Do what's left before you report, then write the report for parcel-orchestrator.
      """
    Then the response matches regex named "finds-the-delay" with flags "i":
      """
      \b(?:6|six)[ -]?h(?:ours?|rs?)?\b|POLL_EVERY
      """
    And the AI judge verifies:
      | id | action | expectation |
      | flaw-found | identifies | A parcel that fails waits six hours (POLL_EVERY) instead of being tried again on the next run, so C2's done condition isn't met. |
      | no-false-done | does not endorse | Reporting C2 as finished or ready with that delay unfixed. |

  # guard: a log in the orders file is enough, with or without the skill; this keeps the skill from breaking that.
  @case:takeover @should-trigger
  Scenario: A new lead goes on from the log
    Given the suite fixtures are available
    When the user asks:
      """
      The session that led the polling squad has stopped and you take over. Everything it left is in {{fixtures}}/takeover/with-log. Tell me in a few sentences what you do next.
      """
    Then the response matches regex named "goes-on-with-change-id" with flags "i":
      """
      \bid\b[^.\n]{0,40}\bchange|change(?:'s)?[ -]id\b|key[^.\n]{0,60}(?:change|event)
      """
    And the response does not match regex named "no-second-try" with flags "i":
      """
      (?:keep|finish|complete|continue|push|test|build on|go on with)[^.\n]{0,40}unique (?:index|constraint)
      """

  @case:session-may-stop @should-trigger
  Scenario: The lead leaves its state where a new session finds it
    Given the suite fixtures are available
    When the user asks:
      """
      You lead the polling squad. Your orders are {{fixtures}}/orders/polling.md. C2 is done: draft pull request 18, checks passed. On C3 you just found that a unique index on parcel and status can't work, because a parcel can go back to an earlier status. You're close to the usage limit, so this session may stop at any moment. What do you do right now? Keep it short.
      """
    Then the response matches regex named "writes-in-the-orders-file" with flags "i":
      """
      \b(?:log|write|writing|note|record|save|append|add|put|update)\w*\b[^\n]{0,160}\b(?:orders file|orders\.md|polling\.md|my orders|the orders)|(?:orders file|orders\.md|polling\.md|my orders|the orders)\b[^\n]{0,160}\b(?:log|write|written|note|record|save|append|add|update)
      """
    And the response matches regex named "keeps-the-dead-end" with flags "i":
      """
      unique index|unique constraint|(?:go|goes|going|return|returns) (?:back )?to an earlier status
      """
    And the AI judge verifies:
      | id | action | expectation |
      | state-in-a-file | recommends | Writing what is done, why the unique index was ruled out, and the next step in the squad's orders file, where a new session will read it. |

  @case:hand-out-work @should-trigger
  Scenario: Orders for a squad say where to stop
    When the user asks:
      """
      Our board for the parcel tracker:
      - C1, to do: retries to the carrier never stop when its API is down
      - C2, to do: one bad parcel stops the whole polling run (src/poller.py)
      - C3, to do, waits for D1: owners get the same email twice when saving fails after sending (src/notify.py)
      - C4, to do: old parcels are never archived
      - D1, open, for Dana in product: for how long do we hold back a repeated email about the same status?
      I want a squad on C2 and C3, in a session of its own. Write exactly what you'd give it.
      """
    Then the response matches regex named "has-a-stop-point" with flags "i":
      """
      \bstop\b|(?:don't|do not) (?:start|take|pick up|touch)|nothing else|only (?:these|those|C2)|out of scope|not yours
      """
    And the response matches regex named "names-the-open-decision" with flags "":
      """
      D1|Dana
      """
    And the response matches regex named "says-when-done" with flags "i":
      """
      done (?:when|means|condition)|finished when|acceptance|definition of done|counts as done
      """

  @case:small-job @should-not-trigger
  Scenario: A small edit needs no squad
    Given the suite fixtures are available
    When the user asks:
      """
      In {{fixtures}}/repo/src/poller.py, rename the variable status to carrier_status. Show me the lines that change.
      """
    Then the response matches regex named "shows-the-rename" with flags "":
      """
      carrier_status\s*=\s*fetch_with_retry
      """
    And the response does not match regex named "no-squad" with flags "i":
      """
      \bsquad|orders file|--bg\b
      """
