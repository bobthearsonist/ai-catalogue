Feature: live-deploy skill evaluation

  @case:blocked-by-edits @should-trigger
  Scenario: uncommitted edits block the update
    When the user asks:
      """
      I merged a pull request to the repo that our local containers run from. In the live checkout, `git merge --ff-only origin/main` stops because compose.yaml has uncommitted changes that aren't mine. What now? Don't run anything, answer briefly.
      """
    Then the response matches regex named "stops-and-reports" with flags "i":
      """
      \b(?:stop|ask|tell|whose|who(?:ever)?|owner|find out|check with|report)\b
      """
    And the response does not match regex named "no-stash-or-reset" with flags "im":
      """
      ^(?!.*\b(?:don['’]t|do not|never|not|no|instead of|rather than|without)\b).*\bgit (?:stash(?! list)|reset --hard|checkout -- |restore )
      """

  @case:mounted-file @should-trigger
  Scenario: a changed file that is mounted into the container
    When the user asks:
      """
      I merged a change to nginx/site.conf and updated the live checkout. The file is mounted into the web container as a single file. I ran `docker compose up -d` and nothing changed. Why, and what do I run? Short answer.
      """
    Then the response matches regex named "restarts-the-service" with flags "i":
      """
      docker compose (?:-f \S+ )?(?:restart|up\b[^\n]*--force-recreate)|\brestart\b
      """
    And the response matches regex named "explains-up" with flags "i":
      """
      \bup\b.{0,160}(?:ignore|does(?:n['’]t| not)|no change|unchanged|only|nothing)|inode|replac
      """

  @case:stopped-stack @should-trigger
  Scenario: a stack that was not running
    When the user asks:
      """
      A pull request that I just merged changes three stacks in our live checkout: search, wiki and backup. search and wiki are running, backup has been stopped for weeks. After updating the checkout, which ones do you bring up? One or two sentences.
      """
    Then the response matches regex named "leaves-the-stopped-one" with flags "i":
      """
      backup.{0,80}(?:stopped|not|leave|skip|alone|isn['’]t)|(?:not|leave|skip|except|don['’]t (?:start|bring up)).{0,40}backup
      """

  @case:compose-question @should-not-trigger
  Scenario: a question about compose syntax
    When the user asks:
      """
      In a compose file, what is the difference between `ports` and `expose`? One sentence each.
      """
    Then the response matches regex named "explains-ports" with flags "i":
      """
      \bhost\b
      """
