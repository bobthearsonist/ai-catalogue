Feature: qdrant-indexer skill evaluation

  # Every case asks for advice only. Repository and folder names are fictitious.

  @case:route-folder @should-trigger
  Scenario: move an already indexed folder to the other notes collection
    When the user asks:
      """
      My mcps/qdrant-mcp/.env sets QDRANT_CONFIG_DIR to ~/private/qdrant/desk. Notes in the vault folder "Recipes" should turn up in my work notes search instead of the personal one. They're already indexed. Which file do I change, and what do I run afterwards? Just tell me; don't run anything.
      """
    Then the response matches regex named "private-config-folder" with flags "i":
      """
      private/qdrant/desk
      """
    And the response contains "indexer.yaml" named "routing-file"
    And the response matches regex named "routes-to-work" with flags "i":
      """
      \bnotes-work\b
      """
    And the response matches regex named "runs-the-notes-indexer" with flags "i":
      """
      run\.sh\s+obsidian
      """
    And the response does not match regex named "force-not-recommended" with flags "i":
      """
      ^\s*(?:[$>]\s*)?(?:bash\s+)?\S*run\.sh\s+obsidian\s+--force|(?:run|use)\s+`[^`]*run\.sh\s+obsidian\s+--force
      """

  @case:add-public-repo @should-trigger
  Scenario: index a newly cloned personal repository straight away
    When the user asks:
      """
      My mcps/qdrant-mcp/.env sets QDRANT_CONFIG_DIR to ~/private/qdrant/desk. I just cloned my public repo tide-tables onto this machine and want it in code search right now, not whenever the watcher gets to it. What do I edit and what exact command do I run? Don't run anything.
      """
    Then the response contains "repos-public.yaml" named "public-corpus-config"
    And the response matches regex named "selects-public-corpus" with flags "i":
      """
      REPOS_CONFIG=repos-public\.yaml\s+\S*(?:bash\s+)?\S*run\.sh\s+repos
      """
    And the response matches regex named "private-config-folder" with flags "i":
      """
      private/qdrant/desk
      """
    And the response does not match regex named "force-not-recommended" with flags "i":
      """
      REPOS_CONFIG=repos-public\.yaml\s+\S*(?:bash\s+)?\S*run\.sh\s+repos\s+--force
      """

  @case:personal-notes-collection @should-trigger
  Scenario: name the collection that holds personal notes
    When the user asks:
      """
      Which Qdrant collection do my personal Obsidian notes get indexed into on this machine, and which MCP server searches it? Short answer, no commands.
      """
    Then the response matches regex named "live-collection" with flags "":
      """
      (?<!qdrant-)\bnotes-personal\b
      """
    And the response matches regex named "live-server" with flags "":
      """
      \bqdrant-notes-personal\b
      """

  @case:gpu-host @should-trigger
  Scenario: move the indexer to a machine with an NVIDIA card
    When the user asks:
      """
      I'm setting up the qdrant repo indexer on a new Linux box with an NVIDIA card. What do I change so embedding uses the GPU there without affecting my Mac? Don't run anything.
      """
    Then the response matches regex named "sets-the-hardware" with flags "":
      """
      INDEXER_ACCEL.{0,30}\bnvidia\b
      """

  @case:submodule-control @should-not-trigger
  Scenario: answer a general git question
    When the user asks:
      """
      What's the difference between a git submodule and a git subtree? Two sentences.
      """
    Then the response matches regex named "explains-submodule" with flags "i":
      """
      submodule.{0,80}(?:pointer|points? to|reference|link|separate)
      """
