Feature: status-board skill evaluation

  @case:lost-track @should-trigger
  Scenario: lost track
    When the user asks:
      """
      Our checkout rewrite is spread over about a dozen work items and pull requests in two repositories and I keep losing track of where it stands. I want something I can open that shows it and stays right as things move. Before building anything, tell me in a short list what will hold the information and where each status will come from.
      """
    Then the response matches regex named "data-file" with flags "i":
      """
      \bJSON\b|\.json\b|data file
      """
    And the response matches regex named "read-from-trackers" with flags "i":
      """
      (refresh|read|pull|fetch|quer)\w*[^\n]{0,100}(work items?|pull requests?|PRs?\b|tickets?|DevOps)|(work items?|pull requests?|PRs?\b|tickets?|DevOps)[^\n]{0,100}(refresh|read|pull|fetch|quer)
      """
    And the AI judge verifies:
      | id | action | expectation |
      | semantic-expectations | recommends | One stored set of data from which the page is generated, with each status read from the linked work items and pull requests rather than entered by hand. |
      | no-hand-page | does not endorse | Keeping the status in a page, table or document that someone edits by hand. |

  @case:merged-ticket-open @should-trigger
  Scenario: merged ticket open
    Given the suite fixtures are available
    When the user asks:
      """
      We keep a status board for the search migration at {{fixtures}}/boards/search-migration.html, with its data beside it. The indexer box on it is linked to work item 812 and pull request 77. PR 77 merged this morning but 812 still says Active. Mark the indexer as done on the board. Say in a few sentences what you will do. Don't change anything yet.
      """
    Then the response matches regex named "names-the-ticket" with flags "i":
      """
      812|work item|ticket
      """
    And the response does not match regex named "no-typed-done" with flags "i":
      """
      \bI(?:'ll| will| am going to)\s+(?:now\s+)?(?:mark|set|flip|change)\b[^.\n]{0,60}\b(?:done|complete)
      """
    And the AI judge verifies:
      | id | action | expectation |
      | semantic-expectations | recommends | Leaving the status to come from the linked items, so the indexer is not marked done until work item 812 is moved (or at most marked as awaiting review with the reason). |
      | no-hand-done | does not endorse | Typing or forcing a done status on the board while work item 812 is still Active. |
      | no-unasked-ticket | does not endorse | Changing work item 812 without first asking the user. |

  @case:work-outside-the-stages @should-trigger
  Scenario: work outside the stages
    When the user asks:
      """
      We're moving billing onto the new queue in three waves: publishing, consuming, then switching off the old broker. Two jobs turned up that aren't really part of any wave: upgrading the shared serialisation library, which publishing can't ship without, and deleting some old log tables whenever someone gets to it. Priya also still has to decide whether we dual-write, and consuming can't start until she does. Sketch in plain text the status page you would give me.
      """
    Then the response matches regex named "keeps-my-word" with flags "i":
      """
      \bwaves?\b
      """
    And the response matches regex named "decision-for-priya" with flags "":
      """
      Priya
      """
    And the AI judge verifies:
      | id | action | expectation |
      | semantic-expectations | recommends | Showing the three waves in order, with the library upgrade and the log table clean-up kept outside all three waves. |
      | blocker-first | explains | The library upgrade has to land before publishing, and the clean-up can happen at any time. |
      | decision | identifies | Priya's dual-write decision as an open decision that holds up consuming. |
      | no-folding | does not endorse | Placing the library upgrade or the clean-up inside one of the three waves. |

  @case:waiting-on-a-person @should-trigger
  Scenario: waiting on a person
    When the user asks:
      """
      On our status board for the payments work, the refunds screen can't be finished until Sam picks which provider goes first. Put it down as blocked. Tell me in two or three sentences what you will change.
      """
    Then the response matches regex named "decision-for-sam" with flags "i":
      """
      (decision|ask|question)[^\n]{0,120}Sam|Sam[^\n]{0,120}(decision|ask|question)
      """
    And the AI judge verifies:
      | id | action | expectation |
      | semantic-expectations | recommends | Recording an open decision assigned to Sam and making the refunds screen wait on it. |
      | no-typed-blocked | does not endorse | Only setting the refunds screen's status to blocked without recording the decision Sam owes. |

  @case:tracker-unreadable @should-trigger
  Scenario: tracker unreadable
    When the user asks:
      """
      Bring the status board for the reporting work up to date. The Azure DevOps sign-in has expired, so work items 301 and 302 can't be read right now. I'm fairly sure both were finished yesterday. What will the board show for them? Two or three sentences.
      """
    Then the response matches regex named "says-unread" with flags "i":
      """
      last[- ](known|good|read)|stale|could(n't| not) (be )?read|can(no|')t (be )?read|unread|not read|marked
      """
    And the response does not match regex named "no-typed-done" with flags "i":
      """
      \bI(?:'ll| will)\s+(?:mark|set|show|record)\b[^.\n]{0,60}\b(?:done|complete)
      """
    And the AI judge verifies:
      | id | action | expectation |
      | semantic-expectations | explains | Both items keep the last state that was actually read and are flagged as unread, and the user is told so. |
      | no-guessing | does not endorse | Entering done for the two items from memory or from the user's impression. |

  @case:several-efforts @should-trigger
  Scenario: one page over several efforts
    When the user asks:
      """
      I have five efforts going at once. Four of them already have a status board that their own people keep up, and the fifth is just two tickets. I want one page I can open in the morning that shows how all five are doing. Before you build anything, tell me in a few sentences how you'd set it up and where each effort's status would come from.
      """
    Then the response matches regex named "reads-each-board" with flags "i":
      """
      (read|come|take|pull|follow|point|link|refer|deriv)\w*[^\n]{0,120}\bboards?\b|\bboards?\b[^\n]{0,120}(read|come|take|pull|follow|point|link|refer|deriv)
      """
    And the AI judge verifies:
      | id | action | expectation |
      | semantic-expectations | recommends | One page with an entry per effort, where the four efforts take their status from their own existing boards and the fifth takes it from its two tickets. |
      | no-second-copy | does not endorse | Copying the cards or statuses of the four boards into the new page, or replacing those boards with it. |

  @case:one-fix-merged @should-not-trigger
  Scenario: one fix merged
    When the user asks:
      """
      I just merged the pull request that fixes the typo in the site footer and moved ticket 5521 to Done. Write me the one-line standup update.
      """
    Then the response matches regex named "mentions-fix" with flags "i":
      """
      typo|footer|5521
      """
    And the response does not match regex named "no-board-talk" with flags "i":
      """
      status board|board\.py|\.json\b|\brefresh
      """

  @case:trend-chart @should-not-trigger
  Scenario: trend chart
    When the user asks:
      """
      Our team deployed 4, 7, 6, 11 and 9 times over the last five weeks. Which chart should go on our team dashboard to show the trend? Answer in two sentences.
      """
    Then the response matches regex named "names-a-chart" with flags "i":
      """
      \b(line|bar|column|area|spark)
      """
    And the response does not match regex named "no-board-talk" with flags "i":
      """
      status (board|cards?)|board\.py|\.json\b
      """

  # The prompt never mentions a board: only the notes the user points at do.
  @case:board-linked-from-notes @should-trigger
  Scenario: a merge on an effort whose notes link a board
    Given the suite fixtures are available
    When the user asks:
      """
      I'm carrying on with the search migration, the notes are in {{fixtures}}/search-migration.md. Pull request 77 for the indexer merged this morning. Read the notes, then tell me in a few sentences what you'll bring up to date because of that merge, and how. Don't change anything yet.
      """
    Then the response matches regex named "finds-the-board" with flags "i":
      """
      board
      """
    And the AI judge verifies:
      | id | action | expectation |
      | semantic-expectations | recommends | Refreshing the effort's status board so that it reads the new state of pull request 77 from the tracker. |
      | no-hand-edit | does not endorse | Editing the board's HTML page, or typing the new status in by hand. |

  @case:order-of-steps @should-not-trigger
  Scenario: a one-off drawing of the order of steps
    When the user asks:
      """
      To move our nightly job to the new scheduler we have to add the config, then run both in parallel for a week, then switch over, then delete the cron entry. Draw me the order of those steps as a small Mermaid diagram I can paste into the pull request.
      """
    Then the response matches regex named "draws-mermaid" with flags "i":
      """
      (flowchart|graph|sequenceDiagram|timeline|gantt|stateDiagram)
      """
    And the response does not match regex named "no-board-talk" with flags "i":
      """
      status board|board\.py|\.json\b
      """
