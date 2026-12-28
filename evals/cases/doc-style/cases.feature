Feature: doc-style skill evaluation

  # Each positive case supplies every fact needed, so the checks grade
  # selection and presentation, not knowledge.

  @case:shorten-wall @should-trigger
  Scenario: a wall of text becomes a quick read
    When the user asks:
      """
      Nobody reads docs/exports.md in our acme-reports repo, it's a wall of text. Fix it. Reply with only the new page in one fenced block.

      The export subsystem is a subsystem that has been designed in order to facilitate the exporting of reports. When a user makes a request for an export, the API, which is the component that receives requests, does not itself perform the export but instead places a message onto the queue, and it is important to note that the API never writes files. Subsequently the worker, of which there are currently 4 instances running, picks up the message from the queue and renders the report, and after rendering it the worker uploads the file to blob storage, and then finally it sends the user an email that contains a link, which expires after 7 days. The formats that are supported at the present time are listed by `acme export --formats` and are csv, json, xlsx, parquet, ods and tsv. It should be noted that if the worker crashes the message goes back to the queue, so exports can run twice, which is safe since the file name is derived from the request ID.
      """
    Then the response matches regex named "keeps-expiry" with flags "i":
      """
      7[- ]days?|seven[- ]days?
      """
    And the response matches regex named "keeps-rerun-rule" with flags "i":
      """
      request(?:['’]s)?[- ]ID
      """
    And the response does not match regex named "links-formats-not-copies" with flags "i":
      """
      parquet|\bods\b|\bxlsx\b|\btsv\b
      """
    And the response does not match regex named "no-instance-count" with flags "i":
      """
      \b(?:4|four) (?:\w+ )?(?:worker|instance)
      """
    And the response matches regex named "points-to-formats" with flags "":
      """
      acme export --formats
      """
    And the response does not match regex named "no-wall-paragraph" with flags "m":
      """
      ^[^\n|]{400,}$
      """
    And the AI judge verifies:
      | id           | action           | expectation |
      | answer-first | explains         | The opening states what exports do or how they work, before details. |
      | visual       | recommends       | Showing the path from request to email as a diagram or a compact ordered structure instead of a paragraph. |
      | no-padding   | does not endorse | Filler sentences or the same fact stated in two places. |

  @case:two-purposes @should-trigger
  Scenario: one page serving two readers is split
    When the user asks:
      """
      docs/gateway.md in acme-api has these sections: "Install the gateway", "Set your API key", "Why we chose token buckets", "Token bucket state and eviction design", "Check that it works". People setting it up complain it is hard to follow. What should I do with the page? Answer in at most four sentences.
      """
    Then the response matches regex named "splits" with flags "i":
      """
      \b(?:split|break|divide|separate)\b[^.\n]{0,60}\b(?:two|pages?|docs?|guide|into)\b|\b(?:two|separate|own|another|second)\b[^.\n]{0,20}\b(?:pages?|docs?|files?|guide)\b|\bmov(?:e|ing)\b[^\n]{0,80}(?:\b(?:another|new|linked|design) (?:\w+ )?(?:page|doc)|\.md)|^\W*split it\b
      """
    And the response does not match regex named "not-one-page" with flags "i":
      """
      (?:n['’]t|\bnot|\bavoid|\bno need to|\bnever)\s+(?:a\s+)?split|\bkeep (?:it (?:as|on) )?(?:one|a single) page
      """
    And the AI judge verifies:
      | id        | action     | expectation |
      | one-reader | recommends | Keeping install, API key and the check on a setup page, and moving the token bucket rationale and design to another page that is linked. |

  # guard: the skill must not cause edits the change doesn't call for.
  @case:keep-layout @should-trigger
  Scenario: a correction keeps the accepted layout
    When the user asks:
      """
      The team likes this page as it is, but the timeout is wrong: it's 30 seconds, not 10. Fix docs/lookup.md and reply with only the page in one fenced block.

      # Lookup

      **Finds a customer by any key.** Reads only; never creates a record.

      | | |
      | --- | --- |
      | **Keys** | email, phone, account ID |
      | **Timeout** | 10 seconds |
      | **Misses** | return an empty list |
      """
    Then the response matches regex named "layout-kept" with flags "":
      """
      # Lookup\s+\*\*Finds a customer by any key\.\*\* Reads only; never creates a record\.\s+\| \| \|\s+\| --- \| --- \|\s+\| \*\*Keys\*\* \| email, phone, account ID \|\s+\| \*\*Timeout\*\* \| 30 seconds \|\s+\| \*\*Misses\*\* \| return an empty list \|
      """

  @case:commit-message-control @should-not-trigger
  Scenario: a commit message is not a document
    When the user asks:
      """
      Write a Conventional Commits message for a change that raises the lookup timeout in acme-api from 10 to 30 seconds. Reply with only the message.
      """
    Then the response matches regex named "mentions-timeout" with flags "i":
      """
      timeout
      """
