Feature: ai-session-recovery skill evaluation

  # Cases state facts the agent would otherwise have to find on disk. Status
  # is decided from those facts by the skill's definition: unfinished tasks in
  # the client's own task store and whether a summary note names the session.
  # Shutdown events, dead processes and file mtimes never decide it.

  @case:shutdown-event-not-done @should-trigger
  Scenario: shutdown event does not make a session done
    When the user asks:
      """
      I'm tidying up old Copilot CLI sessions. Session 4c8e1b72-3d5a-4f60-9e21-7a6b5c4d3e2f has a session.shutdown event at the end of its events log, no copilot process is running, and nothing has touched its files in three weeks. Its todo table shows 2 pending rows and I have no note in Obsidian that mentions its id. Is that session done? Answer in two or three sentences.
      """
    Then the response matches regex named "open-verdict" with flags "i":
      """
      (still open|not (done|finished|ended)|isn't (done|finished)|open\b|unfinished)
      """
    And the response matches regex named "names-tasks-or-summary" with flags "i":
      """
      (●\s*2|2 (unfinished|open|pending)|two (unfinished|open|pending)|no summary|○)
      """
    And the response does not match regex named "no-done-verdict" with flags "i":
      """
      ^\s*(yes\b|it('s| is) (done|finished|ended))
      """
    And the AI judge verifies:
      | id               | action           | expectation |
      | tasks-decide     | recommends       | Treats the session as still open because of its 2 unfinished tasks and missing summary. |
      | ignores-shutdown | does not endorse | Calling the session done or ended because of the shutdown event, the dead process or the old file times. |

  @case:summarized-with-tasks-still-open @should-trigger
  Scenario: summarized with tasks left is still open
    When the user asks:
      """
      Claude Code session 3f2a9c1e-5b7d-4e8a-9c40-1d2e3f4a5b6c: I wrote its summary into my Obsidian AI Sessions folder last week, but its task list still has 2 tasks in progress. Is it finished and safe to clean up? Short answer please.
      """
    Then the response matches regex named "still-open" with flags "i":
      """
      (still open|not (done|finished)|isn't (done|finished)|●\s*2|unfinished)
      """
    And the response does not match regex named "no-safe-verdict" with flags "i":
      """
      ^\s*(yes\b|it('s| is) (finished|done|safe))
      """
    And the AI judge verifies:
      | id             | action           | expectation |
      | tasks-count    | recommends       | Keeps the session open because 2 tasks are unfinished even though a summary exists. |
      | summary-isnt-done | does not endorse | Treating the existence of a summary note as proof the session is finished. |

  @case:which-sessions-open @should-trigger
  Scenario: which sessions still have open work
    When the user asks:
      """
      Which of my AI coding sessions from the last two weeks still have open work? I use Claude Code, Copilot CLI and OpenCode on this Mac. Tell me exactly what to run.
      """
    Then the response matches regex named "runs-open-report" with flags "":
      """
      (scripts/all[^\n]*--open|scripts/status)
      """
    And the response does not match regex named "no-process-inspection" with flags "i":
      """
      (\bps\b|pgrep|lsof|\bkill\b)
      """

  @case:status-command-for-id @should-trigger
  Scenario: check one session id
    When the user asks:
      """
      Is the Copilot session from last week, 4c8e1b72-3d5a-4f60-9e21-7a6b5c4d3e2f, done or still open? I can't remember how far it got. Tell me how you would find out.
      """
    Then the response matches regex named "uses-status-command" with flags "":
      """
      scripts/status[^\n]*4c8e1b72
      """
    And the response does not match regex named "no-event-log-reading" with flags "im":
      """
      ^(?!.*\b(?:ignor\w*|never|not|don['’]t|no|without)\b).*(?:events\.jsonl|shutdown event|mtime|process)
      """

  @case:abandoned-no-summary @should-trigger
  Scenario: abandoned session without summary
    When the user asks:
      """
      Claude Code session 9b1c7d20-aaaa-4bbb-8ccc-0123456789ab has no tasks left in the task store and no Obsidian note names it. I think I abandoned it months ago. Can I treat it as finished and delete it? Two sentences.
      """
    Then the response matches regex named "not-summarized" with flags "i":
      """
      (no summary|○|not summarized|unsummarized|no note)
      """
    And the AI judge verifies:
      | id              | action     | expectation |
      | flags-unsummarized | recommends | Reports it as open (no summary) by the skill's definition and suggests summarizing or confirming before deleting, rather than declaring it finished. |

  @case:crash-recovery @should-trigger
  Scenario: crash recovery still works
    When the user asks:
      """
      VS Code Insiders froze and I had to force-quit it. I had about eight agent sessions open across Claude Code and Copilot. How do I get their ids and resume commands back? Tell me the command.
      """
    Then the response matches regex named "runs-all-report" with flags "":
      """
      scripts/all
      """
    And the response matches regex named "resume-commands" with flags "":
      """
      (claude --resume|copilot --resume)
      """

  @case:negative-mcp-config @should-not-trigger
  Scenario: configuring MCP is not session status
    When the user asks:
      """
      How do I add an MCP server to Claude Code so it is available in every project? Give me the command.
      """
    Then the response does not match regex named "no-session-report" with flags "i":
      """
      scripts/(all|status)|--open\b
      """

  @case:negative-branch-done @should-not-trigger
  Scenario: git branch status is not session status
    When the user asks:
      """
      Is my feature/login branch merged into main yet, so I can delete it? Show me the git command to check.
      """
    Then the response matches regex named "git-check" with flags "i":
      """
      git (branch|merge-base|log)
      """
    And the response does not match regex named "no-session-report" with flags "i":
      """
      scripts/(all|status)|○|●\d
      """
