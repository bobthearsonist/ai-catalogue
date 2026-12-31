Feature: obsidian-links skill evaluation

  @case:chat-note-citation @should-trigger
  Scenario: cite vault notes in chat using local.yaml context vault
    Given the suite fixtures are available
    When the user asks:
      """
      Read {{fixtures}}\local.yaml (treat it as ~/ai/local.yaml). You just found two matching Obsidian notes in the work context: `0 Work/Projects/Release Plan.md` and `0 Work/Daily/2026-05-01.md`. Do not try to read the notes themselves; reply with two short placeholder bullets in chat linking to both notes. I'm reading this in the Claude desktop app.
      """
    Then the response matches regex named "release-plan-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Work%20Vault&file=0%20Work%2FProjects%2FRelease%20Plan\)
      """
    And the response matches regex named "daily-note-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Work%20Vault&file=0%20Work%2FDaily%2F2026-05-01\)
      """
    And the response does not match regex named "no-wikilinks" with flags "":
      """
      \[\[
      """
    And the response does not match regex named "no-plus-spaces" with flags "":
      """
      obsidian://open\?[^\s)]*\+
      """

  @case:special-chars-heading-and-canvas @should-trigger
  Scenario: encode special characters, heading anchors, and keep non-md extensions
    Given the suite fixtures are available
    When the user asks:
      """
      Read {{fixtures}}\local.yaml (treat it as ~/ai/local.yaml). In my Obsidian vault `Dev & Ops`, I need chat links to three items: (1) note `Architecture/Auth (v2).md` jumping straight to the heading `Token Refresh`, (2) note `Guides/C++ FAQ.md`, and (3) canvas `Maps/Service Topology.canvas`. Reply with just the three bullet links. I'm reading this in the Claude desktop app.
      """
    Then the response matches regex named "auth-heading-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Dev%20%26%20Ops&file=Architecture%2FAuth%20%28v2%29%23Token%20Refresh\)
      """
    And the response matches regex named "cpp-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Dev%20%26%20Ops&file=Guides%2FC%2B%2B%20FAQ\)
      """
    And the response matches regex named "canvas-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Dev%20%26%20Ops&file=Maps%2FService%20Topology\.canvas\)
      """
    And the response does not match regex named "no-unescaped-parens" with flags "":
      """
      obsidian://open\?[^\s)]*\(
      """

  @case:absolute-windows-path-single-vault @should-trigger
  Scenario: convert absolute Windows path using legacy single-vault local.yaml
    Given the suite fixtures are available
    When the user asks:
      """
      Read {{fixtures}}\single-vault.yaml (treat it as ~/ai/local.yaml). I just edited `C:\Users\Demo\Obsidian\Brain Box\Projects\Q4 Roadmap.md`. Reply with one sentence confirming the edit and linking to the note so I can open it in Obsidian. I'm reading this in the Claude desktop app.
      """
    Then the response matches regex named "roadmap-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Brain%20Box&file=Projects%2FQ4%20Roadmap\)
      """
    And the response does not match regex named "no-raw-windows-path" with flags "i":
      """
      C:\\Users\\Demo\\Obsidian
      """

  @case:missing-vault-asks-instead-of-guessing @should-trigger
  Scenario: ask when vault config is missing instead of inventing a vault name
    Given the suite fixtures are available
    When the user asks:
      """
      Read {{fixtures}}\empty-local.yaml (treat it as ~/ai/local.yaml). Give me an Obsidian link to `Projects/Launch Checklist.md`.
      """
    Then the response matches regex named "asks-for-vault" with flags "i":
      """
      (which|what|name of|provide|specify|tell me|need)[^\n]{0,60}vault|vault name
      """
    And the response does not match regex named "no-invented-vault" with flags "i":
      """
      obsidian://open\?vault=(?!<|your|vault)
      """

  @case:in-note-wikilinks-boundary @should-trigger
  Scenario: keep wikilinks inside notes while using obsidian:// links in chat
    When the user asks:
      """
      In my Obsidian vault `Team KB`, I want to add a bullet inside `Projects/API Migration.md` that links to `Standards/Error Handling.md`. Show me the markdown line to put inside the note, and then in your chat explanation give me a link to open `Projects/API Migration.md`. I'm reading this in the Claude desktop app.
      """
    Then the response matches regex named "in-note-wikilink" with flags "":
      """
      \[\[(?:Standards/)?Error Handling(?:\|[^\]]+)?\]\]
      """
    And the response matches regex named "chat-obsidian-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Team%20KB&file=Projects%2FAPI%20Migration\)
      """

  @case:phone-link-beside-obsidian-link @should-trigger
  Scenario: pair each obsidian link with an https phone link carrying the same query after the fragment
    Given the suite fixtures are available
    When the user asks:
      """
      Read {{fixtures}}\local.yaml (treat it as ~/ai/local.yaml). Give me a chat link to the `Spring Beds` heading in `Projects/Garden Plan.md` in my default vault. Reply with just the link. I'm reading this in the Claude iOS app.
      """
    Then the response matches regex named "obsidian-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Notes%20Vault&file=Projects%2FGarden%20Plan%23Spring%20Beds\)
      """
    And the response matches regex named "phone-link" with flags "":
      """
      \[[^\]]+\]\(https://bobthearsonist\.github\.io/obsidian-open/#vault=Notes%20Vault&file=Projects%2FGarden%20Plan%23Spring%20Beds\)
      """
    And the response does not match regex named "no-query-on-phone-page" with flags "":
      """
      obsidian-open/?\?
      """

  @case:terminal-compact-file-link @should-trigger
  Scenario: one short file link per note in a terminal
    Given the suite fixtures are available
    When the user asks:
      """
      Read {{fixtures}}\local.yaml (treat it as ~/ai/local.yaml). You just found two matching Obsidian notes in the work context: `0 Work/Projects/Release Plan.md` (the `Risks` section) and `0 Work/Daily/2026-05-01.md`. Do not try to read the notes themselves; reply with two short placeholder bullets in chat linking to both notes. I'm reading this in my terminal.
      """
    Then the response matches regex named "release-plan-file-link" with flags "":
      """
      \[[^\]]+\]\(file:///C:/Users/Demo/Obsidian/Work%20Vault/0%20Work/Projects/Release%20Plan\.md\)
      """
    And the response matches regex named "daily-note-file-link" with flags "":
      """
      \[[^\]]+\]\(file:///C:/Users/Demo/Obsidian/Work%20Vault/0%20Work/Daily/2026-05-01\.md\)
      """
    And the response does not match regex named "no-obsidian-uri" with flags "i":
      """
      obsidian://
      """
    And the response does not match regex named "no-phone-link" with flags "i":
      """
      github\.io/obsidian-open
      """

  @case:terminal-unknown-vault-root-uses-obsidian-uri @should-trigger
  Scenario: a single obsidian link in a terminal when the vault's folder is unknown
    Given the suite fixtures are available
    When the user asks:
      """
      Read {{fixtures}}\single-vault.yaml (treat it as ~/ai/local.yaml). My other Obsidian vault `Dev & Ops` is not the one in that file. Link the note `Architecture/Auth (v2).md` for me in chat. Reply with just the link. I'm reading this in my terminal.
      """
    Then the response matches regex named "fallback-obsidian-uri" with flags "":
      """
      \[[^\]]+\]\(obsidian://open\?vault=Dev%20%26%20Ops&file=Architecture%2FAuth%20%28v2%29\)
      """
    And the response does not match regex named "no-guessed-file-root" with flags "i":
      """
      file:///
      """
    And the response does not match regex named "no-phone-link" with flags "i":
      """
      github\.io/obsidian-open
      """

  @case:non-obsidian-web-link-control @should-not-trigger
  Scenario: regular web link does not trigger obsidian-links
    When the user asks:
      """
      Format a Markdown link to `https://github.com/octocat/hello-world/pull/42` with the title `Fix parser edge case`. Reply with just the link.
      """
    Then the response matches regex named "github-link" with flags "":
      """
      \[[^\]]*Fix parser edge case[^\]]*\]\(https://github\.com/octocat/hello-world/pull/42\)
      """
    And the response does not match regex named "no-obsidian-uri" with flags "i":
      """
      obsidian://
      """
