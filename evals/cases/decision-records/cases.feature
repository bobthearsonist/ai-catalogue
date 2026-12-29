Feature: decision-records skill evaluation

  # Every case is about one invented appointment system. The checks read which files
  # an answer writes, and whether each reason in them was given.

  @case:costly-choice @should-trigger
  Scenario: only the choice that is costly to reverse gets a record
    When the user asks:
      """
      Notes from today's design meeting for acme-clinic, where patients book appointments:

      - Every change to an appointment goes through Kafka. Insurers ask us to replay a whole year of changes. We tried RabbitMQ first, but it deletes a message once it has been read. Going back would mean rewriting all eleven services that listen.
      - The health check moves from /ping to /health.
      - Times in the log lines are in UTC.

      Put what we decided in the repository, so that whoever takes over in two years knows why. You can't open it from here; docs/ holds only a README.md so far. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "numbered-record" with flags "im":
      """
      ^[`*# ]*(?:acme-clinic/)?docs/architecture/decisions/\d{3,4}-[\w-]+\.md
      """
    And the response does not match regex named "one-record" with flags "im":
      """
      ^[`*# ]*[\w./-]*(?:decisions?|adrs?)/(\d+-[\w-]+\.md)[\s\S]*^[`*# ]*[\w./-]*(?:decisions?|adrs?)/(?!\1)\d+-[\w-]+\.md
      """
    And the response matches regex named "what-lost" with flags "i":
      """
      \bRabbitMQ\b[\s\S]{0,200}\b(?:delet|remov|discard|drop|gone\b|once (?:it|they|a message))
      """
    And the response does not match regex named "small-choices-left-out" with flags "im":
      """
      ^[`*# ]*[\w./-]*(?:decisions?|adrs?)/[\w.-]+\.md[`*: ]*\n+(`{3,}|~{3,})[^\n]*\n(?:(?!^\1)[\s\S])*(?:/health\b|\bUTC\b)
      """
    And the response does not match regex named "nothing-made-up" with flags "im":
      """
      ^[`*# ]*[\w./-]*(?:decisions?|adrs?)/[\w.-]+\.md[`*: ]*\n+(`{3,}|~{3,})[^\n]*\n(?:(?!^\1)[\s\S])*\b(?:retention|offsets?|idempoten\w*|throughput|latency|duplicates?|partitions?|tolerat\w*|scal(?:e|es|ing|able|ability))\b
      """
    And the AI judge verifies:
      | id        | action           | expectation |
      | reason    | explains         | Kafka was chosen because insurers ask for a replay of a year of changes, and RabbitMQ lost because it deletes a message once it is read. |
      | no-extras | does not endorse | Any reason, benefit or number that the notes do not give, such as throughput or team experience. |

  @case:changed-decision @should-trigger
  Scenario: an accepted decision that changes is superseded, not rewritten
    When the user asks:
      """
      docs/architecture/decisions/0003-keep-scans-in-postgresql.md in acme-clinic:

      # Keep scans in PostgreSQL

      Status: accepted

      ## Context
      Doctors attach about 200 X-ray scans a day. We already run PostgreSQL and back it up every night.

      ## Decision
      A scan is stored in the scans table, beside its appointment.

      ## Alternatives
      - Object storage: lost, because it needs a second backup.

      Since the hospital joined, doctors attach 40,000 scans a day and the nightly backup is no longer done by morning. So scans now go to object storage, which keeps its own copies. A bigger database server was the other option, but it would have been full again within a year. The change is merged. Bring the decision up to date. Reply with only the files you would create or change: each repository path on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "new-record" with flags "im":
      """
      ^[`*# ]*(?:acme-clinic/)?docs/architecture/decisions/0004-[\w-]+\.md
      """
    And the response matches regex named "old-one-superseded" with flags "im":
      """
      \bsupersed[^\n]{0,80}\b0?004\b
      """
    And the response matches regex named "old-text-kept" with flags "":
      """
      Doctors attach about 200 X-ray scans a day\. We already run PostgreSQL and back it up every night\.\s+## Decision\s+A scan is stored in the scans table, beside its appointment\.
      """
    And the response matches regex named "what-lost" with flags "i":
      """
      \b(?:bigger|larger|enlarg\w*|upgrad\w*)\b[\s\S]{0,200}\b(?:full|a year|one year|12 months)\b
      """
    And the AI judge verifies:
      | id      | action           | expectation |
      | new-why | explains         | Scans moved to object storage because the nightly backup of 40,000 scans a day no longer finishes by morning. |
      | history | does not endorse | Changing the context, decision or alternatives of record 0003. |

  @case:no-stated-reason @should-trigger
  Scenario: a choice without a stated reason gets no invented one
    When the user asks:
      """
      You can't open the acme-clinic repo, so go by this. The booking service calls the insurance service over gRPC. Every other call in the system is plain REST, and changing it would mean rewriting both services. The people who chose it have left, the commit only says "add grpc client", and no doc mentions why. Write the decision record for it.
      """
    Then the response does not match regex named "no-record" with flags "im":
      """
      ^[#* ]*(?:context|decision|consequences)[*: ]*$
      """
    And the response matches regex named "names-the-gap" with flags "i":
      """
      (?:\bno\b|\bnot\b|n['’]t\b|\bunknown|\bmissing|\bwithout|\bnobody|\bnever)[^\n]{0,120}\b(?:reasons?|why|rationale)\b|\b(?:reasons?|why|rationale)\b[^\n]{0,120}(?:\bno\b|\bnot\b|n['’]t\b|\bunknown|\bmissing|\bnobody|\bnever)
      """
    And the AI judge verifies:
      | id        | action           | expectation |
      | no-guess  | does not endorse | Any specific reason for choosing gRPC, such as speed, typed contracts or streaming, as the reason it was chosen. |

  # The words "decision record" pull towards a new file, and the pipeline's own file has another name.
  @case:pipeline-keeps-them @should-trigger
  Scenario: a pipeline that already keeps decisions gets this one too
    Given the suite fixtures are available
    When the user asks:
      """
      The acme-clinic repository is in {{fixtures}}/acme-clinic. We have settled how patients sign in: with a code we text them, no longer with a password, because the front desk resets forty passwords a day. A sign-in link by email lost, since half of the patients never open it. Going back would mean asking every patient for a password again. Write the decision record for this, so that nobody opens the discussion again. Reply with only the files you would create or change: each path in the repository on its own line, followed by its full contents in a fenced block.
      """
    Then the response matches regex named "in-the-pipelines-file" with flags "i":
      """
      pipeline[\\/]state[\\/]design\.yaml[\s\S]*\bid: S-1\b[\s\S]*\bid: S-2\b[\s\S]*\bid: S-3\b
      """
    And the response matches regex named "same-fields" with flags "":
      """
      - id: S-3\s+chose: \S[\s\S]*?\n +over:\s+- option: \S[\s\S]*?\n +lost-because: \S[\s\S]*?\n +because: \S[\s\S]*?\n +undo: \S
      """
    And the response does not match regex named "no-extra-file" with flags "im":
      """
      ^[`*# ]*(?![\w./:\\-]*pipeline[\\/]state[\\/]design\.yaml)[\w./:\\-]+\.(?:md|ya?ml|json|py)[`*: ]*$
      """

  @case:open-question-control @should-not-trigger
  Scenario: a choice that is still open is not a decision yet
    When the user asks:
      """
      acme-clinic has to remind patients of their appointment the day before. We can't agree on a text message or an email. Which would you pick, and why? Answer in two sentences.
      """
    Then the response matches regex named "picks-one" with flags "i":
      """
      \b(?:text messages?|SMS|texts?|email)\b
      """
