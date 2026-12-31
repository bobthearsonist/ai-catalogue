Feature: obsidian-notes skill evaluation

  @case:where-the-summary-goes @should-trigger
  Scenario: the path of a session summary
    Given the suite fixtures are available
    When the user asks:
      """
      Read {{fixtures}}\local.yaml and treat it as ~/ai/local.yaml. We're wrapping up a session about the pump timer in the garden context, and today is 2026-05-04. Don't write anything. Which vault and which exact file path will the session summary get, and what will you add to today's daily note?
      """
    Then the response matches regex named "own-folder-and-same-name" with flags "i":
      """
      Garden/AI Sessions/(2026-05-04 [^/`\n]*)/\1\.md
      """
    And the response matches regex named "names-the-vault" with flags "":
      """
      \bMain\b
      """
    And the response matches regex named "leaves-the-daily-note-alone" with flags "i":
      """
      \bnothing\b|won['’]t (?:add|touch|append|change)|not (?:add|append|touch|change)|unchanged|leave
      """

  @case:outcome-lines @should-trigger
  Scenario: outcomes as tagged tasks
    When the user asks:
      """
      Write only the Outcomes and Next Steps sections of an Obsidian session summary for today, 2026-05-04. We fixed the pump timer that skipped every second watering. I asked you to remind me to order a spare valve by 2026-05-10. The vault already uses the tags #irrigation and #garden-tools.
      """
    Then the response matches regex named "done-with-tag-and-date" with flags "m":
      """
      ^\s*- \[x\] .*#[a-z][\w-]*.*✅ 2026-05-04\s*$
      """
    And the response matches regex named "due-with-tag-and-date" with flags "m":
      """
      ^\s*- \[ \] .*#[a-z][\w-]*.*📅 2026-05-10\s*$
      """

  @case:vault-parameter-first @should-trigger
  Scenario: a Dataview query in a vault that isn't focused
    When the user asks:
      """
      Give me one shell command with the Obsidian CLI that prints how many notes Dataview knows in my vault "Club Notes". Another vault has the focus right now. Don't run it.
      """
    Then the response matches regex named "vault-comes-first" with flags "":
      """
      obsidian vault=["']?Club Notes["']? eval\b
      """
    And the response matches regex named "asks-dataview" with flags "i":
      """
      dataview
      """

  @case:claude-code-session-numbers @should-trigger
  Scenario: exact tokens and turns of one Claude Code session
    When the user asks:
      """
      I'm wrapping up a Claude Code session and need the metrics line of its Obsidian session summary. Which commands print the exact tokens, cost and turns of this one session? Show me the commands and say in one sentence which transcript records count as a turn. Don't run the commands.
      """
    Then the response matches regex named "tokens-by-session-id" with flags "i":
      """
      ccusage(?:@[\w.]+)?\s+session\b[^|]{0,80}\s(?:--id|-i)\b
      """
    And the response matches regex named "turns-from-the-user-only" with flags "i":
      """
      \borigin\b[^\n]{0,20}\bkind\b
      """

  @case:embed-infographic @should-trigger
  Scenario: a picture and an interactive page in a note
    When the user asks:
      """
      I made an infographic for my Obsidian note: `flow.html`, which is interactive and loads its drawing library from a CDN, and its export `flow.svg`. Both are next to the note, in `/home/demo/Obsidian/Main/Garden/Pump timer/`. The note should show the picture and, below that, the interactive version, also when I'm offline. Don't touch the files. Which command do I run on the HTML first, and which lines do I paste into the note?
      """
    Then the response matches regex named "embeds-the-svg" with flags "":
      """
      !\[\[(?:[^\]\n]*/)?flow\.svg(?:\|[^\]\n]*)?\]\]
      """
    And the response matches regex named "iframe-with-absolute-path" with flags "i":
      """
      <iframe\b[^>]*\bsrc=["']file:///home/demo/Obsidian/Main/Garden/Pump(?:%20| )timer/[\w.-]+\.html["']
      """
    And the response matches regex named "inlines-the-library-with-the-script" with flags "":
      """
      inline-deps\.py
      """
    And the response does not match regex named "no-html-embed-line" with flags "m":
      """
      ^\s*!\[\[[^\]\n]*\.html[^\]\n]*\]\]\s*$
      """

  @case:callout-syntax @should-not-trigger
  Scenario: Markdown syntax only
    When the user asks:
      """
      How do I write a collapsed warning callout with the title Careful in Obsidian Markdown? Just the syntax.
      """
    Then the response matches regex named "collapsed-callout" with flags "i":
      """
      > \[!warning\]- Careful
      """
