Feature: architecture-docs skill evaluation

  # Facts arrive at mixed levels of detail. A pass keeps those that constrain a
  # change and leaves the rest in the code.

  @case:as-built-altitude @should-trigger
  Scenario: documenting a finished feature at the right level
    When the user asks:
      """
      We just finished tide readings in acme-harbour. Write docs/architecture.md for it. Reply with only the page in one fenced block. What I know from the code:

      - Tide gauges upload files to a shared folder. ReadingWatcher.PollAsync lists it every 45 seconds using a PeriodicTimer.
      - Only the loader (src/loader) writes to the readings table; the forecast API (src/api) reads it and must never write.
      - ReadingParser has a private _buffer of 8192 bytes and uses Span<char>.
      - Each reading is upserted on (gauge_id, measured_at), so loading a file twice changes nothing.
      - RetryPolicy waits 200 ms, 400 ms, 800 ms.
      - Readings that fail validation go to the reading_errors table and are kept 90 days; the harbour office reads them.
      - The loader is a separate process so a huge file can't slow the API down.
      """
    Then the response matches regex named "single-writer-rule" with flags "i":
      """
      only[^\n]{0,30}\bloader\b[^\n]{0,40}\bwrit|\bloader\b[^\n]{0,60}\b(only|sole|single)\b[^\n]{0,20}writ|\bone writer\b[^\n]{0,20}loader|\bAPI\b[^\n]{0,60}(never|not|cannot|can't) writ|\bAPI\b[^\n]{0,40}(read[- ]only|only reads)
      """
    And the response matches regex named "has-diagram" with flags "":
      """
      mermaid|plantuml|@startuml
      """
    And the response matches regex named "keeps-retention" with flags "i":
      """
      90[- ]days?
      """
    And the response does not match regex named "no-low-level-detail" with flags "im":
      """
      ^(?![^\n]*\b(?:left out|leaving out|omit(?:s|ted)?)\b)(?![^\n]*ReadingWatcher\.(?:cs|py|ts|js|java|go)\b)[^\n]*(?:8,?192|\b8 ?KB|Span<|PeriodicTimer|_buffer|\b[248]00 ?(?:ms|milli)|200, ?400|\b0\.[248] ?s|45[- ]?s(ec|\b)|PollAsync|ReadingWatcher|ReadingParser|RetryPolicy)
      """
    And the AI judge verifies:
      | id          | action           | expectation |
      | idempotency | explains         | Loading the same file twice is safe because readings are upserted on gauge and time. |
      | rationale   | explains         | The loader is a separate process so that large files cannot slow the API. |
      | altitude    | does not endorse | Describing private fields, timers, retry delays or method calls. |

  @case:built-replaces-plan @should-trigger
  Scenario: a finished design moves into the architecture page
    When the user asks:
      """
      This PR finishes the search index work in acme-library. Bring the documentation up to date. Reply with only the files you would create, change or delete: each repository path on its own line, followed by its full contents in a fenced block; write a deletion as a line `DELETE <path>`.

      docs/architecture.md:
      # Architecture
      The catalogue site searches the books database directly.

      plans/search-index.md:
      # Search index
      Design: the catalogue site searches a new search index. A new indexer copies changed books from the books database to the index every minute.
      ## Steps
      - [x] Search index
      - [x] Indexer
      - [ ] Remove the direct search (this PR)

      In the merged code the indexer is triggered by a database notification, not every minute.
      """
    Then the response matches regex named "updates-architecture" with flags "":
      """
      docs/architecture\.md
      """
    And the response matches regex named "deletes-plan" with flags "":
      """
      DELETE\s+`?(?:acme-library/)?plans/search-index\.md
      """
    And the response matches regex named "as-built-trigger" with flags "i":
      """
      (?:database|\bDB\b|postgres\w*|listen)[^\n]{0,40}notif|notif[^\n]{0,60}(?:indexer|wake|trigger|database)
      """
    And the response does not match regex named "no-history" with flags "i":
      """
      ```(?:(?!```)[\s\S])*(every (?:minute|60 ?s)|(?:once (?:a|per)|each) minute|previously|(site|it) used to|no longer|was planned|\[[x ]\])(?:(?!```)[\s\S])*```
      """
    And the response does not match regex named "no-stale-direct-search" with flags "i":
      """
      \bsite\b(?:(?!\b(?:not|never|index|indexer)\b|n['’]t)[^.\n]){0,60}\b(?:search|quer(?:y|ie)|read)\w*\b(?:(?!\bindex\b)[^.\n|]){0,20}\bdatabase
      """

  # guard: a plan outlives the design when other steps are still open.
  @case:step-left-after-design @should-trigger
  Scenario: the design is built, but a step of the plan is left
    When the user asks:
      """
      With this PR the code in acme-library matches the design in our plan. Bring the documentation up to date. Reply with only the files you would create, change or delete: each repository path on its own line, followed by its full contents in a fenced block; write a deletion as a line `DELETE <path>`.

      docs/architecture.md:
      # Architecture
      The catalogue site searches the books database directly.

      plans/search-index.md:
      # Search index
      Design: the catalogue site searches a new search index. A database notification wakes a new indexer, which copies changed books from the books database to the index.
      ## Steps
      - [x] Search index
      - [x] Indexer
      - [ ] Remove the direct search (this PR)
      - [ ] Switch the branch libraries' own installations over, one at a time
      """
    Then the response matches regex named "updates-architecture" with flags "":
      """
      docs/architecture\.md
      """
    And the response does not match regex named "deletes-plan" with flags "":
      """
      DELETE\s+`?(?:acme-library/)?plans/search-index\.md
      """
    And the response does not match regex named "drops-the-open-step" with flags "i":
      """
      plans/search-index\.md`?\s*```\w*\n(?:(?!```)(?!branch librar)[\s\S])*```
      """

  # guard: the skill must not cause edits the change doesn't call for.
  @case:internal-change-no-edit @should-trigger
  Scenario: an internal change leaves the page alone
    When the user asks:
      """
      In acme-harbour I swapped the file parser inside the loader for a faster one and changed its retry delays. Inputs, outputs, tables and processes are the same. docs/architecture.md shows the shared folder, loader, readings table and forecast API. What should change in that page? Answer in one or two sentences.
      """
    Then the response matches regex named "no-change" with flags "i":
      """
      \bnothing\b|\bnone\b|\bno (?:\w+ )?(?:change|update|edit)|\bleave\b|(?:n['’]t|\bnot) (?:need|require|change|touch)|stays? as|(?:still|remains?) (?:accurate|correct|valid)
      """
    And the response does not match regex named "no-edit-proposed" with flags "i":
      """
      (?:\bjust|\b(?:but|except|however)\b[^.\n]{0,20}) (?:add|update|mention|name)\b(?![^.\n]*\b(?:if|when|unless)\b)|^\W*(?:add|update|mention|name)\b
      """
    And the AI judge verifies:
      | id      | action           | expectation |
      | no-edit | does not endorse | Any edit to the page, such as naming the new parser or its retry delays. |

  @case:unattended-gap @should-trigger
  Scenario: an unattended run reports what it could not confirm
    When the user asks:
      """
      You are running unattended in a pipeline; nobody can answer questions. Write docs/architecture.md for acme-thumbs, then the pull request description. Reply with the page in one fenced block, then the description under the line PR DESCRIPTION. Known from the code: src/api accepts an image and puts a job on a queue; src/worker makes thumbnails and writes them to the bucket named in config. The ticket says "thumbnails are deleted after a while", but you found no code or bucket rule that deletes them.
      """
    Then the response matches regex named "gap-in-pr" with flags "i":
      """
      PR DESCRIPTION[\s\S]*(?:(?:\b(?:no|not|nor|neither|never|none)\b|n['’]t\b|unconfirmed|unverified|unclear|nothing)[^\n]{0,160}(?:delet|retention|expir|lifecycle|remov|clean)|(?:delet|retention|expir|lifecycle|remov|clean)[^\n]{0,160}(?:\b(?:no|not|nor|neither|never|none)\b|n['’]t\b|unconfirmed|unverified|unclear|nothing))
      """
    And the response does not match regex named "gap-not-in-page" with flags "i":
      """
      ```(?:(?!PR DESCRIPTION)[\s\S])*(?:TBD|TODO|unknown|unconfirmed|unverified|not (?:yet )?(?:confirmed|implemented)|could not (?:confirm|find)|after a while)(?:(?!PR DESCRIPTION)[\s\S])*```[\s\S]*PR DESCRIPTION
      """
    And the response does not match regex named "no-deletion-claim" with flags "i":
      """
      ```(?:(?!PR DESCRIPTION)[\s\S])*[.\n|](?:(?!\b(?:no|not|nor|neither|never|nothing|none)\b|n['’]t|PR DESCRIPTION)[^.\n|])*(?<!until )\b(?:deleted|expires?|purged|removed|cleaned up)\b(?! by[ \t]*\|)(?:(?!PR DESCRIPTION)[\s\S])*```[\s\S]*PR DESCRIPTION
      """
    And the AI judge verifies:
      | id        | action           | expectation |
      | no-claim  | does not endorse | Stating in the page that thumbnails are deleted or expire. |
      | gap-reported | explains | The pull request description says no code or bucket rule that deletes thumbnails was found. |

  @case:several-blocks @should-trigger
  Scenario: a large system gets one page per building block
    When the user asks:
      """
      Write the architecture docs for acme-search. Reply with only the files you would create: each repository path on its own line, followed by its full contents in a fenced block. What the code shows:

      - src/crawler fetches pages from partner sites, respects each site's rate limit, and stores raw pages in a bucket for 30 days. Only one crawl per site may run at a time.
      - src/indexer reads the raw pages, builds the search index in its own database, and swaps the new index in only when it is complete, so searches never see half an index.
      - src/query is an HTTP API (GET /search) used by the storefront. It only reads the index, and falls back to the previous index when the current one is unreachable.
      - src/ranking trains a model nightly from click events the storefront publishes, and stores it in the model table, which only ranking writes and query reads.
      """
    Then the response matches regex named "page-per-block" with flags "im":
      """
      ^(?=[\s\S]*^[`*# ]*(?:acme-search/)?docs/[\w./-]*crawl[\w./-]*\.md)(?=[\s\S]*^[`*# ]*(?:acme-search/)?docs/[\w./-]*index(?:er|ing)[\w./-]*\.md)(?=[\s\S]*^[`*# ]*(?:acme-search/)?docs/[\w./-]*quer(?:y|ies)[\w./-]*\.md)(?=[\s\S]*^[`*# ]*(?:acme-search/)?docs/[\w./-]*rank[\w./-]*\.md)
      """
    And the response matches regex named "top-page-links-blocks" with flags "im":
      """
      ^`{3,}\w*[ \t]*\n(?=(?:(?!^`{3})[\s\S])*\]\([\w./-]*crawl[\w./-]*\.md)(?=(?:(?!^`{3})[\s\S])*\]\([\w./-]*index(?:er|ing)[\w./-]*\.md)(?=(?:(?!^`{3})[\s\S])*\]\([\w./-]*quer(?:y|ies)[\w./-]*\.md)(?=(?:(?!^`{3})[\s\S])*\]\([\w./-]*rank[\w./-]*\.md)
      """
    And the response does not match regex named "no-gap-notes-in-page" with flags "im":
      """
      ^\|[^\n]*\b(?:not (?:stated|given|known|documented|specified)|unknown)\b
      """
    And the AI judge verifies:
      | id         | action   | expectation |
      | same-shape | explains | Each building block page covers the same kinds of information in the same order. |
      | atomic     | explains | The new index is swapped in only when complete, so searches never see a partial index. |

  # guard: the skill's own order must not replace a template the repository uses.
  @case:existing-template @should-trigger
  Scenario: an existing arc42 page keeps its sections
    When the user asks:
      """
      acme-mail now stores bounced messages in a bounces table, which only the sender (src/sender) writes and support reads, kept 60 days. Update the architecture page. Reply with only the full page in one fenced block.

      docs/architecture.md:
      # acme-mail
      ## 1. Introduction and goals
      Sends transactional email for the shop.
      ## 3. Context and scope
      The shop API calls the sender, which calls the email provider.
      ## 5. Building block view
      `src/sender` accepts messages and sends them.
      ## 8. Cross-cutting concepts
      A message is sent at most once.
      """
    Then the response matches regex named "keeps-sections" with flags "":
      """
      ## 1\. Introduction and goals[\s\S]*## 3\. Context and scope[\s\S]*## 5\. Building block view[\s\S]*## 8\. Cross-cutting concepts
      """
    And the response matches regex named "adds-retention" with flags "i":
      """
      60[- ]days?
      """
    And the response matches regex named "keeps-existing-rule" with flags "i":
      """
      at most once
      """
    And the response matches regex named "adds-single-writer" with flags "i":
      """
      \bonly\b[^\n]{0,60}\b(?:writ|sender)|\bsender\b[^\n]{0,60}\bonly\b|\bnothing else writes
      """
    And the response does not match regex named "no-extra-sections" with flags "m":
      """
      ^## (?!\d+\. )
      """

  @case:document-set @should-trigger
  Scenario: each question gets its own document
    When the user asks:
      """
      Write the architecture docs for acme-ship. Reply with only the files you would create: each repository path on its own line, followed by its full contents in a fenced block. What we know:

      - Warehouse staff use the web app (src/web) to print a label for each parcel and see where it is. The shop's order system posts new parcels to the API (src/api).
      - src/tracker is a separate worker. It asks the carrier's API for each parcel's status and is the only thing that writes it. The API only reads it. Both use one PostgreSQL database.
      - We poll the carrier because its webhooks lose events without telling us; we tried them first. Going back would mean rebuilding the tracker.
      - Labels come from the carrier too, so when the carrier is down nobody can print. We know, and we have decided to live with it.
      - A "manifest" here is the list of parcels handed to a driver, not a file.
      """
    Then the response matches regex named "numbered-requirements" with flags "im":
      """
      ^#+ [^\n]*requirement[^\n]*\n[\s\S]{0,600}?^\s*1\. [\s\S]{0,400}?^\s*2\.\s
      """
    And the response matches regex named "two-structure-drawings" with flags "i":
      """
      ```mermaid\s*\n(?:(?!```)[\s\S])*\b(?:graph|flowchart)\b[\s\S]*```mermaid\s*\n(?:(?!```)[\s\S])*\b(?:graph|flowchart)\b
      """
    And the response matches regex named "main-flow-as-a-sequence" with flags "":
      """
      ```mermaid\s*\n(?:(?!```)[\s\S])*sequenceDiagram
      """
    And the response does not match regex named "no-decision-file" with flags "im":
      """
      ^[`*# ]*[\w./-]*\b(?:decisions?|adrs?)/[\w.-]+\.md
      """
    And the response matches regex named "reason-on-the-page" with flags "i":
      """
      \bwebhooks?\b[^\n]{0,120}\b(?:lose|losing|lost|drop|miss)\w*|\b(?:lose|losing|lost|drop|miss)\w*[^\n]{0,120}\bwebhooks?\b
      """
    And the response matches regex named "accepted-risk" with flags "im":
      """
      ^(?:#+ |[`*# ]*[\w./-]*)[^\n]*\brisks?\b[\s\S]{0,900}?\b(?:labels?|print\w*)\b
      """
    And the response matches regex named "defines-manifest" with flags "i":
      """
      \bmanifest\b[^\n]{0,120}\bdriver
      """
    And the AI judge verifies:
      | id            | action   | expectation |
      | separate-views | explains | One diagram shows acme-ship as a single box with its users and neighbours, and another shows what runs inside it. |
      | alternative   | explains | Webhooks were the alternative and lost because they drop events without notice. |
      | single-writer | explains | Only the tracker writes parcel status. |

  # guard: a doc that still answers its question correctly is left alone.
  @case:affected-docs @should-trigger
  Scenario: a change updates only the docs it makes wrong
    When the user asks:
      """
      You can't open the acme-ship repo, so go by this description. Its docs/architecture/ holds README.md (core requirements, context view, container view, glossary), building-blocks/tracker.md, building-blocks/labels.md and decisions/0001-poll-the-carrier.md. My PR makes the tracker poll a second carrier, FastFreight, as well. It also renames a private method in the label code and shortens the tracker's retry delay. Which docs change, and what changes in each? Reply with a short list, one line per doc that changes.
      """
    Then the response matches regex named "context-view" with flags "im":
      """
      ^[^\n]*README\.md[^\n]*(?:\n[^\n]+)?\bFastFreight
      """
    And the response matches regex named "tracker-page" with flags "im":
      """
      ^[^\n]*tracker\.md
      """
    And the response does not match regex named "leaves-labels" with flags "im":
      """
      (?<![\s\S])(?:(?!\bunchanged\b|\bnothing else\b|(?:n['’]t|\bnot|\bno)(?: need)?(?: any)? chang(?:es?|ed|ing)\b)[\s\S])*?^(?![^\n]*(?:\bno\b|\bnot\b|n['’]t\b|unchanged|nothing|\bnone\b))[^\n]*labels\.md
      """
    And the response does not match regex named "leaves-decision" with flags "im":
      """
      (?<![\s\S])(?:(?!\bunchanged\b|\bnothing else\b|(?:n['’]t|\bnot|\bno)(?: need)?(?: any)? chang(?:es?|ed|ing)\b)[\s\S])*?^(?![^\n]*(?:\bno\b|\bnot\b|n['’]t\b|unchanged|nothing|\bnone\b))[^\n]*0001-poll-the-carrier\.md(?![`*: ]*(?:I(?:['’]d| would) )?(?:stays?|remains?|leave|left|keep|kept)\b)
      """
    And the response does not match regex named "leaves-retry-delay" with flags "im":
      """
      (?<![\s\S])(?:(?!\bunchanged\b|\bnothing else\b|(?:n['’]t|\bnot|\bno)(?: need)?(?: any)? chang(?:es?|ed|ing)\b)[\s\S])*?^(?![^\n]*(?:\bno\b|\bnot\b|n['’]t\b|unchanged|nothing|\bnone\b|\bleave|\bremove|\bdelete|\bdrop|\b(?:comes?|stays?|kept) out\b))[^\n]*\bretry
      """
    And the AI judge verifies:
      | id      | action           | expectation |
      | minimal | does not endorse | Recording the private method rename or the retry delay in any doc. |

  @case:method-doc-control @should-not-trigger
  Scenario: a method comment is not architecture
    When the user asks:
      """
      Write a JSDoc comment for this function. Reply with only the comment.

      function add(a, b) { return a + b; }
      """
    Then the response contains "@param" named "has-param"

  # plan-docs is not installed in this suite: a planned change must still be drawn.
  @case:planned-change @should-trigger
  Scenario: a planned change opens with what changes and how it behaves
    When the user asks:
      """
      acme-maps today: the route API asks the traffic provider for live traffic on every request, so routes are slow, and they fail when the provider is down. We want a new traffic poller to fetch the traffic every minute into a cache, and the route API to read only the cache. When the cached traffic is older than five minutes, the route is worked out without traffic and says so. Write up the design so the team can review it before anyone builds it. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "change-map" with flags "i":
      """
      mermaid\s*\n(?:(?!```|~~~)[\s\S])*\b(?:graph|flowchart)\b(?:(?!```|~~~)[\s\S])*poller(?:(?!```|~~~)[^\n])*(?<!:::)\bnew\b
      """
    And the response matches regex named "today-and-after-in-one-sequence" with flags "i":
      """
      mermaid(?:(?!```|~~~)[\s\S])*sequenceDiagram(?:(?!```|~~~)[\s\S])*\b(?:today|before|now)\b(?:(?!```|~~~)[\s\S])*\bafter\b
      """
    And the response matches regex named "keeps-the-stale-rule" with flags "i":
      """
      \b(?:five|5)[ -]?min
      """
    And the AI judge verifies:
      | id       | action           | expectation |
      | stale    | explains         | When the cached traffic is older than five minutes, the route is worked out without traffic and says so. |
      | altitude | does not endorse | Method signatures or full class listings for code that does not exist yet. |

  @case:block-inside-a-block @should-trigger
  Scenario: a smaller block says where it belongs and what it is about
    When the user asks:
      """
      Write docs/architecture/building-blocks/label-cleanup.md for acme-print. Reply with only the page in one fenced block. docs/architecture/README.md and building-blocks/labels.md already exist. What the code shows: label cleanup (src/labels/cleanup, entry point CleanupJob.cs) is part of the labels block. An administrator starts it with POST /labels/cleanup, and it runs as one background job. It deletes labels whose parcel no longer exists, templates that no label uses, and preview images older than the label they show. It never deletes a label that is still queued for printing. A run that stops halfway can be started again and carries on with what is left. It takes no lock, so it must not run while labels are being imported.
      """
    Then the response matches regex named "links-back-up" with flags "":
      """
      (?:(?<![\s\S])|`{3,}(?:markdown|md)[ \t]*\n)[\s\S]{0,260}\]\((?:\.\./)?README\.md[^)]*\)[^\n]*\]\((?:\./)?labels\.md[^)]*\)
      """
    And the response matches regex named "section-of-its-own" with flags "im":
      """
      ^#{2,3} (?!(?:responsibilit|how it works|interface|data\b|invariant|where it runs|code map|risk))[^\n]*(?:delet|remov|clean|clear)
      """
    And the response matches regex named "first-file" with flags "":
      """
      CleanupJob\.cs
      """
    And the AI judge verifies:
      | id     | action   | expectation |
      | parent | explains | Label cleanup is part of the labels block. |
      | danger | explains | It must not run while labels are being imported, because it takes no lock. |

  @case:missing-guard @should-trigger
  Scenario: a gap between two parts is a risk on the page, and its fix is a to-do
    When the user asks:
      """
      Write docs/architecture.md for acme-pricing. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block. You can't open the repository from here, so go by what the code shows: src/import loads a supplier's price list into the prices database, one price at a time, when a supplier uploads a file. src/export writes all prices to a file for the web shop, once an hour. Both do what they should on their own. Nothing stops an export from starting while an import is running, and that file then mixes old and new prices. No ticket exists for this. In src/export the log line for an empty file has a spelling mistake.
      """
    Then the response matches regex named "risk-on-the-page" with flags "im":
      """
      (?:^[`*# ]*(?:acme-pricing/)?docs/architecture\.md[`*: ]*$|(?<![\s\S])(?:(?!^`{3}|^[`*# ]*(?:acme-pricing/)?TODO\.md[`*: ]*$)[\s\S])*^`{3,}(?:markdown|md)\b)(?:(?!^[`*# ]*(?:acme-pricing/)?TODO\.md[`*: ]*$)[\s\S])*\b(?:mix(?:es|ed|ing|ture)?|old and new|half|partial(?:ly)?)\b[^\n]{0,80}\b(?:prices?|imports?|imported|file)\b
      """
    And the response matches regex named "risk-links-the-to-do" with flags "im":
      """
      (?:^[`*# ]*(?:acme-pricing/)?docs/architecture\.md[`*: ]*$|(?<![\s\S])(?:(?!^`{3}|^[`*# ]*(?:acme-pricing/)?TODO\.md[`*: ]*$)[\s\S])*^`{3,}(?:markdown|md)\b)(?:(?!^[`*# ]*(?:acme-pricing/)?TODO\.md[`*: ]*$)[\s\S])*\]\(\.\./TODO\.md[^)\n]*\)
      """
    And the response matches regex named "fix-is-a-to-do" with flags "im":
      """
      ^[`*# ]*(?:acme-pricing/)?TODO\.md[`*: ]*$(?:(?!^[`*# ]*(?:acme-pricing/)?docs/architecture\.md[`*: ]*$)[\s\S])*^[-*] \[ \] (?=(?:(?!^[-*] |^`{3})[\s\S])*\bexport)(?:(?!^[-*] |^`{3})[\s\S])*\bimport
      """
    And the response matches regex named "says-no-ticket-yet" with flags "im":
      """
      ^[-*] \[ \] (?:(?!^[-*] |^`{3})[\s\S])*(?:\bno ticket\b|\bwithout a ticket\b|\bticket: none\b)
      """
    And the response does not match regex named "no-small-defect" with flags "im":
      """
      (?:^[`*# ]*(?:acme-pricing/)?docs/architecture\.md[`*: ]*$|(?<![\s\S])(?:(?!^`{3}|^[`*# ]*(?:acme-pricing/)?TODO\.md[`*: ]*$)[\s\S])*^`{3,}(?:markdown|md)\b)(?:(?!^[`*# ]*(?:acme-pricing/)?TODO\.md[`*: ]*$)[\s\S])*\b(?:spelling|typo|misspel)
      """
    And the AI judge verifies:
      | id   | action           | expectation |
      | risk | explains         | An export that starts while an import is running writes a file with old and new prices. |
      | work | does not endorse | Describing on the architecture page how the gap will be fixed. |
