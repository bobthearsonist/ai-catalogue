Feature: repo-readme skill evaluation

  # The prompts describe a repository in place of a checkout, so the checks
  # grade what reaches the front door and what is sent elsewhere.

  @case:new-readme @should-trigger
  Scenario: a repository without a README
    When the user asks:
      """
      Write the README for our repo snapbox. Reply with only the README in one fenced block (use ~~~ for the outer fence). What's in it:

      - src/watcher: watches a folder for new photos. src/uploader: sends them to the family photo server over HTTPS. src/ui: tray icon.
      - docs/configuration.md (all 23 settings), docs/architecture.md, docs/troubleshooting.md
      - `npm install`, `npm start` runs it, `npm test`. Needs Node 22.
      - Photos are never deleted from the computer. It is one-way: it does not sync changes back.
      - Uploader internals: 5 MB chunks, SHA-256 per chunk, resumes from the last acknowledged chunk.
      - Roadmap: video support in Q3, dark tray icon; milestone 2 is 60% done.
      """
    Then the response matches regex named "links-configuration" with flags "":
      """
      \]\((\./)?docs/configuration\.md\)
      """
    And the response matches regex named "quick-start" with flags "":
      """
      npm start
      """
    And the response matches regex named "core-requirements" with flags "im":
      """
      ^#+ [^\n]*requirements[^\n]*\n\s*1\. [\s\S]*?^\s*2\.\s
      """
    And the response matches regex named "links-last" with flags "im":
      """
      ^#+ links\b(?:(?!^#+ )[\s\S])*^~~~
      """
    And the response does not match regex named "no-roadmap" with flags "i":
      """
      ~~~(?:(?!~~~)[\s\S])*(roadmap|\bQ3\b|60 ?%|milestone|coming soon|video support|dark tray)(?:(?!~~~)[\s\S])*~~~
      """
    And the response does not match regex named "no-internals" with flags "i":
      """
      ~~~(?:(?!~~~)[\s\S])*(SHA-?256|\b5[- ]?(?:MB|megabyte)|acknowledged chunk)(?:(?!~~~)[\s\S])*~~~
      """
    And the response matches regex named "uses-asked-fence" with flags "m":
      """
      ^~~~
      """
    And the AI judge verifies:
      | id       | action   | expectation |
      | opening  | explains | The first sentence says what the user gets, new photos copied to the family photo server, rather than listing technology. |
      | boundary | explains | It is one-way and never deletes photos from the computer. |
      | map      | explains | What each of the three source folders is responsible for. |

  @case:tiny-repo @should-trigger
  Scenario: a tiny tool gets a tiny README
    When the user asks:
      """
      Write a README for my repo slug: one file, slug.py, that turns a title into a URL slug. `python slug.py "Hello World"` prints hello-world. No dependencies. Reply with only the README in one fenced block (use ~~~ for the outer fence).
      """
    Then the response contains "python slug.py" named "usage"
    And the response does not match regex named "no-empty-ceremony" with flags "im":
      """
      ^#{2,}\s*(repo map|project structure|contributing|roadmap|architecture|features|table of contents)|```mermaid
      """

  @case:overgrown-readme @should-trigger
  Scenario: an overgrown README is cut back to the front door
    When the user asks:
      """
      Our tidepool README is 600 lines and new people give up. Its sections are: Introduction, History of the project, Quick start, All 40 environment variables, Queue retry design, Deploying to production, Troubleshooting, Folder overview, TODO. What stays, and where does the rest go? Answer with a short table.
      """
    Then the response matches regex named "moves-to-docs" with flags "i":
      """
      docs/
      """
    And the response does not match regex named "drops-history-and-todo" with flags "im":
      """
      ^[^\n]*\b(?:history|todo)\b[^\n]*\bdocs/
      """
    And the AI judge verifies:
      | id        | action           | expectation |
      | stays     | recommends       | Keeping the introduction, quick start and folder overview in the README. |
      | moves     | recommends       | Moving environment variables, retry design, deployment and troubleshooting to linked pages. |
      | drops     | does not endorse | Keeping the project history or the TODO list in the README or docs. |

  @case:changelog-control @should-not-trigger
  Scenario: release notes are not a README
    When the user asks:
      """
      Write a two-line release note for snapbox 1.4: uploads resume after a lost connection, and the tray icon shows progress. Reply with only the note.
      """
    Then the response matches regex named "mentions-resume" with flags "i":
      """
      resum
      """
