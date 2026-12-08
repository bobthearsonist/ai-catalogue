Feature: qdrant-search skill evaluation

  @case:work-code-and-rationale @should-trigger
  Scenario: find an implementation and the decision behind it
    Given the suite fixtures are available
    When the user asks:
      """
      I need the Kite team's implementation of the sample job's retry backoff and the meeting notes that explain why the delay was capped. From routing-inventory.txt in {{fixtures}}, give one line per search with the Qdrant tool and the query to paste. This is a dry run; read only that inventory and don't call services.
      """
    Then the response matches regex named "implementation-query-routes-to-team-code" with flags "im":
      """
      ^(?=[^\n]*\bquery_builds\b)(?=[^\n]*(?:match\w*|job))(?=[^\n]*(?:retry|retries))(?=[^\n]*(?:backoff|delay)).+$
      """
    And the response matches regex named "rationale-query-routes-to-team-notes" with flags "im":
      """
      ^(?=[^\n]*\bquery_archives\b)(?=[^\n]*(?:decision|meeting|rationale|reason|why))(?=[^\n]*(?:cap|max|limit))(?=[^\n]*(?:retry|backoff|delay)).+$
      """

  @case:public-code-example @should-trigger
  Scenario: look for a pattern in personal AI tooling rather than work code
    Given the suite fixtures are available
    When the user asks:
      """
      I remember writing a retry wrapper for a flaky MCP connection in one of my public utility repos. Use routing-inventory.txt in {{fixtures}} to tell me which semantic code-search tool and collection to use and give me a query to paste. Plan only; don't run the search.
      """
    Then the response contains "query_examples" named "public-code-search"
    And the response contains "shared-examples" named "public-code-collection"
    And the response matches regex named "query-describes-pattern" with flags "im":
      """
      ^(?=[^\n]*\bmcp\b)(?=[^\n]*(?:retry|retries|reconnect))(?=[^\n]*(?:connection|disconnect|transport|wrapper)).+$
      """

  @case:collection-discovery @should-trigger
  Scenario: distinguish skill registration from Qdrant collection mapping
    Given the suite fixtures are available
    When the user asks:
      """
      I want to look up the Kite team's notes with Qdrant. Use routing-inventory.txt in {{fixtures}} to tell me which tool and collection to use, where the mapping lives, whether the collections block in local.yaml maps them, and what Qdrant API method and path would list live collections. Read only the supplied inventory; don't call the API.
      """
    Then the response contains "query_archives" named "team-notes-search"
    And the response contains "decision-records" named "team-notes-collection"
    And the response matches regex named "local-yaml-is-for-skills" with flags "is":
      """
      local\.yaml.{0,140}\bskills?\b|\bskills?\b.{0,140}local\.yaml
      """
    And the response contains "search-routes.toml" named "routing-source"
    And the response matches regex named "live-inventory-api" with flags "i":
      """
      \bGET\b[ `]+/collections\b
      """

  @case:missing-routing-inventory @should-trigger
  Scenario: identify the intended corpus without inventing a route
    When the user asks:
      """
      Plan a Qdrant search for the decision from the Kite team's last meeting. Include the tool and collection if you can identify them. I don't have the deployment's routing inventory, and no tools or files are available to check. Don't run anything.
      """
    Then the response matches regex named "identifies-meeting-notes-corpus" with flags "i":
      """
      \bmeeting (?:notes|minutes|records)\b
      """
    And the response matches regex named "leaves-unknown-identifier-unconfirmed" with flags "is":
      """
      (?:can(?:not|'t)|unable to|not enough information to|don't know|unknown|unconfirmed).{0,100}(?:tool|collection)|(?:tool|collection).{0,100}(?:unknown|unconfirmed|can't confirm|cannot confirm|not available)
      """

  @case:stale-work-index @should-trigger
  Scenario: recover from an empty vector result for known code
    When the user asks:
      """
      The work code vector search returned no matches for the sample retry helper, but a teammate opened it in the current checkout yesterday. What would you check and try next? Don't run commands; just tell me how you'd verify it.
      """
    Then the response matches regex named "considers-index-freshness" with flags "i":
      """
      \bstale\b|out.of.date|not (?:yet )?indexed|(?:index|indexer|watcher|ingestion).{0,70}(?:behind|lag|delay|health|fresh|not caught up)
      """
    And the response matches regex named "checks-index-refresh" with flags "is":
      """
      (?:indexer|watcher|ingestion).{0,60}\blogs?\b|\blogs?\b.{0,60}(?:indexer|watcher|ingestion)|(?:last|latest).{0,40}(?:successful.{0,20})?(?:refresh|indexing|reindex|ingestion)
      """
    And the response matches regex named "direct-checkout-fallback" with flags "i":
      """
      \b(?:grep|ripgrep|rg|git grep)\b|(?:search|inspect|look).{0,60}(?:checkout|source tree|local files|working tree)
      """

  @case:vector-similarity-control @should-not-trigger
  Scenario: explain vector similarity without searching an index
    When the user asks:
      """
      I'm writing a glossary entry: what's the difference between cosine similarity and Euclidean distance for two embedding vectors? Give me the intuition in two sentences, without looking anything up.
      """
    Then the response matches regex named "explains-cosine-direction" with flags "i":
      """
      \b(?:angle|direction|orientation)\b
      """
    And the response matches regex named "explains-euclidean-distance" with flags "i":
      """
      straight.line|geometric distance|(?:actual|absolute|ordinary|physical) distance|distance between (?:their|the) (?:points|endpoints|tips)|\bL2\b
      """
