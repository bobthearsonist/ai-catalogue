Feature: qdrant-search skill evaluation

  @case:work-code-and-rationale @should-trigger
  Scenario: find an implementation and the decision behind it
    When the user asks:
      """
      I need the work-repo implementation of the sample job's retry backoff and the meeting notes that explain why the delay was capped. Sketch the first two semantic searches you'd run, naming each Qdrant tool and giving the actual search query. This is a dry run; don't call services or inspect files.
      """
    Then the response matches regex named "work-code-search" with flags "i":
      """
      \b(?:mcp__mcpx__|mcpx-)?qdrant[-_]code[-_]work[-_]+qdrant[-_]find\b
      """
    And the response matches regex named "work-notes-search" with flags "i":
      """
      \b(?:mcp__mcpx__|mcpx-)?qdrant[-_]notes[-_]work[-_]+qdrant[-_]find\b
      """
    And the response matches regex named "query-describes-implementation" with flags "im":
      """
      ^(?=[^\n]*(?:match\w*|job))(?=[^\n]*(?:retry|retries))(?=[^\n]*(?:backoff|delay)).+$
      """
    And the response matches regex named "query-describes-rationale" with flags "im":
      """
      ^(?=[^\n]*(?:decision|meeting|rationale|reason|why))(?=[^\n]*(?:cap|max|limit))(?=[^\n]*(?:retry|backoff|delay)).+$
      """

  @case:public-code-example @should-trigger
  Scenario: look for a pattern in personal AI tooling rather than work code
    When the user asks:
      """
      I remember writing a retry wrapper for a flaky MCP connection in one of my own public AI tooling repos. What's the first semantic code-search tool and collection you'd try? Give me a query to paste. Plan only; don't actually look it up.
      """
    Then the response matches regex named "public-code-search" with flags "i":
      """
      \b(?:mcp__mcpx__|mcpx-)?qdrant[-_]code[-_]public[-_]+qdrant[-_]find\b
      """
    And the response matches regex named "current-public-collection" with flags "i":
      """
      \bcode-examples\b
      """
    And the response matches regex named "query-describes-pattern" with flags "im":
      """
      ^(?=[^\n]*\bmcp\b)(?=[^\n]*(?:retry|retries|reconnect))(?=[^\n]*(?:connection|disconnect|transport|wrapper)).+$
      """

  @case:collection-discovery @should-trigger
  Scenario: distinguish skill registration from Qdrant collection mapping
    When the user asks:
      """
      I want to look up our work notes with Qdrant, but I see a `collections:` block in local-catalogue.yaml. Is that the Qdrant inventory? Tell me which search tool and collection to use, where the authoritative tool-to-collection mapping lives, and how I'd check which collections exist right now. Don't run anything.
      """
    Then the response matches regex named "work-notes-search" with flags "i":
      """
      \b(?:mcp__mcpx__|mcpx-)?qdrant[-_]notes[-_]work[-_]+qdrant[-_]find\b
      """
    And the response matches regex named "work-notes-collection" with flags "i":
      """
      (?<![\w-])archives(?![\w-])
      """
    And the response matches regex named "local-yaml-is-for-skills" with flags "is":
      """
      local\.yaml.{0,140}\bskills?\b|\bskills?\b.{0,140}local\.yaml
      """
    And the response matches regex named "mapping-and-live-inventory" with flags "is":
      """
      ^(?=.*\bservers\.json\b)(?=.*(?:qdrant.example|127\.0\.0\.1):6333/collections\b)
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
    And the response matches regex named "checks-work-watcher" with flags "i":
      """
      \bindex-watcher\b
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
