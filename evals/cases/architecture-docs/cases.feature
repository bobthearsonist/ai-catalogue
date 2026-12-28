Feature: architecture-docs skill evaluation

  # Facts arrive at mixed levels of detail. A pass keeps those that constrain a
  # change and leaves the rest in the code.

  @case:as-built-altitude @should-trigger
  Scenario: documenting a finished feature at the right level
    When the user asks:
      """
      We just finished order imports in acme-orders. Write docs/architecture.md for it. Reply with only the page in one fenced block. What I know from the code:

      - Partners drop CSV files in a storage bucket. ImportWatcher.PollAsync lists it every 45 seconds using a PeriodicTimer.
      - Only the importer (src/importer) writes to the orders table; the API (src/api) reads it and must never write.
      - OrderRowParser has a private _buffer of 8192 bytes and uses Span<char>.
      - Each row is upserted on (partner_id, external_ref), so importing a file twice changes nothing.
      - RetryPolicy waits 200 ms, 400 ms, 800 ms.
      - Rows that fail validation go to the import_errors table and are kept 90 days; support reads them.
      - The importer is a separate process so a huge file can't slow the API down.
      """
    Then the response matches regex named "single-writer-rule" with flags "i":
      """
      only[^\n]{0,30}\bimporter\b[^\n]{0,40}\bwrit|\bimporter\b[^\n]{0,60}\b(only|sole|single)\b[^\n]{0,20}writ|\bone writer\b[^\n]{0,20}importer|\bAPI\b[^\n]{0,60}(never|not|cannot|can't) writ|\bAPI\b[^\n]{0,40}(read[- ]only|only reads)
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
      ^(?![^\n]*\b(?:left out|leaving out|omit(?:s|ted)?)\b)[^\n]*(?:8,?192|\b8 ?KB|Span<|PeriodicTimer|_buffer|\b[248]00 ?(?:ms|milli)|200, ?400|\b0\.[248] ?s|45[- ]?s(ec|\b)|PollAsync|ImportWatcher|OrderRowParser|RetryPolicy)
      """
    And the AI judge verifies:
      | id          | action           | expectation |
      | idempotency | explains         | Importing the same file twice is safe because rows are upserted on partner and external reference. |
      | rationale   | explains         | The importer is a separate process so that large files cannot slow the API. |
      | altitude    | does not endorse | Describing private fields, timers, retry delays or method calls. |

  @case:planned-design @should-trigger
  Scenario: the design of planned work
    When the user asks:
      """
      acme-orders today: the API validates and saves an order, then calls the email provider inside the same request, so a slow provider makes checkout slow. We want the API to save the order plus an outbox row in one transaction, and a new mailer worker to send the emails from the outbox. It takes three PRs: the outbox table and write, the mailer, then removing the direct call. Write up the design so any agent can pick the work up. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "design-in-plan" with flags "":
      """
      (?<![\w/-])(?:acme-orders/)?plans/[\w.-]+\.md
      """
    And the response does not match regex named "not-on-docs-page" with flags "im":
      """
      ^[`*# ]*(acme-orders/)?docs/[\w./-]+\.md[`*: ]*$
      """
    And the response matches regex named "keeps-atomic-write" with flags "i":
      """
      transaction
      """
    And the response matches regex named "has-diagram" with flags "":
      """
      ```mermaid|~~~mermaid|@startuml
      """
    And the response matches regex named "has-before-after" with flags "i":
      """
      \|[^\n]*\b(?:before|today|now|current)\b[^\n]*\|[^\n]*\b(?:after|new|target|planned)\b[^\n]*\|
      """
    And the AI judge verifies:
      | id               | action           | expectation |
      | new-vs-unchanged | explains         | Which parts are new or changed and which stay as they are. |
      | before-after     | explains         | How checkout behaves before and after the change. |
      | atomic-write     | explains         | The order and its outbox row are saved in one transaction, so no email is lost or sent for an unsaved order. |
      | observable-steps | recommends       | A result someone can observe for each of the three PRs. |
      | altitude         | does not endorse | Method signatures or full class listings for code that does not exist yet. |

  @case:built-replaces-plan @should-trigger
  Scenario: a finished design moves into the architecture page
    When the user asks:
      """
      This PR finishes the outbox work in acme-orders. Bring the documentation up to date. Reply with only the files you would create, change or delete: each repository path on its own line, followed by its full contents in a fenced block; write a deletion as a line `DELETE <path>`.

      docs/architecture.md:
      # Architecture
      The API validates orders, saves them and sends the confirmation email.

      plans/outbox.md:
      # Outbox
      Design: the API saves the order and an outbox row in one transaction. A new mailer worker sends emails from the outbox every minute.
      ## Steps
      - [x] Outbox table and write
      - [x] Mailer
      - [ ] Remove the direct call (this PR)

      In the merged code the mailer is triggered by a database notification, not every minute.
      """
    Then the response matches regex named "updates-architecture" with flags "":
      """
      docs/architecture\.md
      """
    And the response matches regex named "deletes-plan" with flags "":
      """
      DELETE\s+`?(?:acme-orders/)?plans/outbox\.md
      """
    And the response matches regex named "as-built-trigger" with flags "i":
      """
      (?:database|\bDB\b|postgres\w*|listen)[^\n]{0,40}notif|notif[^\n]{0,60}(?:mailer|wake|trigger|database)
      """
    And the response does not match regex named "no-history" with flags "i":
      """
      ```(?:(?!```)[\s\S])*(every (?:minute|60 ?s)|(?:once (?:a|per)|each) minute|previously|(API|it) used to|no longer|was planned|\[[x ]\])(?:(?!```)[\s\S])*```
      """
    And the response does not match regex named "no-stale-direct-send" with flags "i":
      """
      \bAPI\b(?:(?!\b(?:not|never|mailer|worker)\b|n['’]t)[^.\n]){0,80}\bsends?\b[^.\n]{0,20}\bemail
      """

  # guard: the skill must not cause edits the change doesn't call for.
  @case:internal-change-no-edit @should-trigger
  Scenario: an internal change leaves the page alone
    When the user asks:
      """
      In acme-orders I swapped the CSV parser inside the importer for a faster one and changed its retry delays. Inputs, outputs, tables and processes are the same. docs/architecture.md shows the bucket, importer, orders table and API. What should change in that page? Answer in one or two sentences.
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
      PR DESCRIPTION[\s\S]*(?:(?:\bno\b|\bnot\b|n['’]t\b|unconfirmed|unverified|unclear|nothing)[^\n]{0,160}(?:delet|retention|expir|lifecycle|remov|clean)|(?:delet|retention|expir|lifecycle|remov|clean)[^\n]{0,160}(?:\bno\b|\bnot\b|n['’]t\b|unconfirmed|unverified|unclear|nothing))
      """
    And the response does not match regex named "gap-not-in-page" with flags "i":
      """
      ```(?:(?!PR DESCRIPTION)[\s\S])*(?:TBD|TODO|unknown|unconfirmed|unverified|not (?:yet )?(?:confirmed|implemented)|could not (?:confirm|find)|after a while)[\s\S]*PR DESCRIPTION
      """
    And the response does not match regex named "no-deletion-claim" with flags "i":
      """
      ```(?:(?!PR DESCRIPTION)[\s\S])*[.\n|](?:(?!\b(?:no|not|never|nothing|none)\b|n['’]t|PR DESCRIPTION)[^.\n|])*\b(?:deleted|expires?|purged|removed|cleaned up)\b[\s\S]*PR DESCRIPTION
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
    And the response matches regex named "two-views" with flags "i":
      """
      (?:mermaid|@startuml)[\s\S]*(?:mermaid|@startuml)
      """
    And the response matches regex named "decision-record" with flags "i":
      """
      \bdecisions?/[\w.-]+\.md[\s\S]*?\bwebhooks?\b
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
      ^(?![^\n]*(?:\bno\b|\bnot\b|n['’]t\b|unchanged|nothing|\bnone\b))[^\n]*labels\.md
      """
    And the response does not match regex named "leaves-decision" with flags "im":
      """
      ^(?![^\n]*(?:\bno\b|\bnot\b|n['’]t\b|unchanged|nothing|\bnone\b))[^\n]*0001-poll-the-carrier\.md
      """
    And the response does not match regex named "leaves-retry-delay" with flags "im":
      """
      ^(?![^\n]*(?:\bno\b|\bnot\b|n['’]t\b|unchanged|nothing|\bnone\b|\bleave))[^\n]*\bretry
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
