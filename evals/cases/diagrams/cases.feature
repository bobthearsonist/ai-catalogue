Feature: diagrams skill evaluation

  # A prompt describes a situation and never names the type of drawing, because
  # choosing it is the skill's first job. Its story is never one the skill uses in
  # an example, so an answer can't pass by copying.

  @case:where-data-goes @should-trigger
  Scenario: a privacy question gets a data flow
    When the user asks:
      """
      Our privacy reviewer wants to see where patient data goes in acme-clinic. Show it for our docs on GitHub. Reply with only the Markdown for that section.

      - Patients give their name, phone number and symptoms to the booking app.
      - The app stores name and phone number in the appointments database. It passes the symptoms straight to MedSort, an outside triage company; we never store them.
      - The reminder job reads the phone number and gives it to the text message company.
      - Reception staff see the patient's name on the front desk screen.
      """
    Then the response matches regex named "draws-it" with flags "":
      """
      ```mermaid
      """
    And the response matches regex named "lines-name-the-data" with flags "i":
      """
      ^(?=[\s\S]*(?:-->|--|==>|-\.->)\s*\|?\s*"?[^|"\n]*\bsymptoms\b)(?=[\s\S]*(?:-->|--|==>|-\.->)\s*\|?\s*"?[^|"\n]*\bphone\b)
      """
    And the response matches regex named "draws-a-store" with flags "":
      """
      \[\(
      """
    And the response does not match regex named "no-sequence-or-decision" with flags "":
      """
      sequenceDiagram|\w\{[^{}\n]*\?[^{}\n]*\}
      """
    And the AI judge verifies:
      | id         | action   | expectation |
      | symptoms   | explains | The symptoms go to the outside triage company and are never stored. |
      | trust      | explains | Which parts are ours and which are outside. |

  @case:what-can-happen @should-trigger
  Scenario: a life cycle gets a state machine
    When the user asks:
      """
      Write the section of our GitHub docs that shows what can happen to a hold on a book in acme-library. Reply with only the Markdown.

      - A new hold is waiting. When the book comes back, the hold is ready and the reader is told.
      - A ready hold is collected when the reader picks the book up, and expired when nobody does within 7 days.
      - The reader can cancel a hold while it is waiting or ready.
      - Collected, expired and cancelled are final.
      """
    Then the response matches regex named "state-machine" with flags "":
      """
      stateDiagram
      """
    And the response matches regex named "events-on-lines" with flags "i":
      """
      (?:-->\s*\w+\s*:\s*\S[^\n]*\n[\s\S]*){4}
      """

  @case:what-the-change-touches @should-trigger
  Scenario: a pull request gets a change map
    When the user asks:
      """
      Reviewers keep asking what our resizer pull request changes in the architecture. Make it obvious in the PR description, on GitHub. Reply with only the Markdown.

      Today the web app makes three sizes of every photo inside the upload request and stores them in the photo bucket. With this PR the web app stores only the original and puts a message on a queue, a new resizer service takes the message and writes the three sizes to the bucket, and the web app no longer writes sizes. Visitors still get photos from the CDN, which reads the bucket.
      """
    Then the response matches regex named "one-map" with flags "":
      """
      ```mermaid\s*\n(?:(?!```)[\s\S])*\b(?:graph|flowchart)\b
      """
    And the response matches regex named "says-new" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*resizer(?:(?!```)[^\n])*(?<!:::)\bnew\b
      """
    And the response matches regex named "says-changed" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*(?<!:::|classDef |class )\bchanged\b
      """
    And the response matches regex named "says-removed" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*(?<!:::|classDef |class )\b(?:removed|gone|no longer)\b
      """
    And the response matches regex named "readable-on-dark" with flags "i":
      """
      ^(?![\s\S]*(?:classDef|linkStyle|\nstyle )[\s\S]*)|%%\{[^}]*theme
      """
    And the response does not match regex named "colours-below-the-type" with flags "":
      """
      ```mermaid\s*\n(?:\s*%%[^\n]*\n)*\s*(?:classDef|linkStyle|style)\b
      """

  @case:how-it-behaves-differently @should-trigger
  Scenario: a behaviour change puts today and after side by side
    When the user asks:
      """
      The team doesn't get how search will behave differently once the index is in. Show them, for our docs on GitHub. Reply with only the Markdown.

      Today: the site asks the books database, waits for it, often for seconds, and then shows the results. After: the site asks a search index and shows the results at once. A nightly job copies changed books from the database to the index. If the index is down, the site asks the database, as it does today.
      """
    Then the response matches regex named "both-in-one-sequence" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*sequenceDiagram(?:(?!```)[\s\S])*\b(?:today|before|now)\b(?:(?!```)[\s\S])*\bafter\b
      """
    And the response matches regex named "shows-the-failure" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*\b(?:down|fails?|failed|unavailable|offline|no answer|fall(?:s|ing)?[ -]?back)\b
      """

  @case:what-goes-first @should-trigger
  Scenario: branching work gets a step graph that explains its lines
    When the user asks:
      """
      Three of us want to split the move to the new loans table without tripping over each other. Show what can run side by side, for the plan in our GitHub repo. Reply with only the Markdown.

      1 new loans table. 2 copy the old loans, needs 1. 3 loan desk screen reads the new table, needs 2. 4 overdue letters read the new table, needs 2. 5 nightly check that both tables agree, needs 2. 6 drop the old table, needs 3, 4 and 5.
      """
    Then the response matches regex named "graph" with flags "":
      """
      ```mermaid\s*\n(?:(?!```)[\s\S])*\b(?:graph|flowchart)\b
      """
    And the response matches regex named "explains-the-lines" with flags "im":
      """
      ^(?!\s*\w+\s*-)[^\n]*\b(?:lines?|arrows?)\b[^\n]*\b(?:first|before|after|until|waits?|needs?|depends?|blocks?)\b
      """

  # guard: a change is marked on the picture people know, not redrawn beside it.
  @case:mark-the-known-drawing @should-trigger
  Scenario: a pull request is shown on the drawing everyone knows
    When the user asks:
      """
      Our docs on GitHub have this drawing, and everyone knows it. Show on it what our cache pull request changes: the collector also puts each reading in a new cache, the website gets the latest reading from the cache, and it stops asking the database. Reply with only the Markdown for the drawing.

      ```mermaid
      graph LR
        station[Weather station] -->|sends a reading| collector[Collector]
        collector -->|stores it| db[(Readings database)]
        site[Public website] -->|asks for the latest| db
      ```
      """
    Then the response does not match regex named "one-drawing" with flags "":
      """
      ```mermaid[\s\S]*```mermaid
      """
    And the response matches regex named "keeps-what-was-there" with flags "i":
      """
      \b(?:graph|flowchart) LR\b(?=[\s\S]*Weather station)(?=[\s\S]*sends a reading)(?=[\s\S]*Collector)(?=[\s\S]*stores it)(?=[\s\S]*Readings database)(?=[\s\S]*Public website)
      """
    And the response matches regex named "says-new" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*cache(?:(?!```)[^\n])*(?<!:::)\bnew\b
      """
    And the response matches regex named "removed-line-stays-visible" with flags "i":
      """
      \bsite\b[^\n]*\b(?:removed|no longer|gone|stops?)\b[^\n]*\bdb\b
      """
    And the response does not match regex named "colours-below-the-type" with flags "":
      """
      ```mermaid\s*\n(?:\s*%%[^\n]*\n)*\s*(?:classDef|linkStyle|style)\b
      """

  # guard: facts with no flow between them are not a drawing.
  @case:scores-stay-a-table @should-not-trigger
  Scenario: options scored on criteria stay a table
    When the user asks:
      """
      For our docs, show how three queues compare: RabbitMQ is cheap, fast and needs weekly care; SQL Server Service Broker is free, slower and needs no extra care; Azure Service Bus costs monthly, is fast and needs no care. We picked Service Broker. Reply with only the Markdown.
      """
    Then the response matches regex named "table" with flags "m":
      """
      ^\|[^\n]*\|\s*\n\|[ :|-]+\|
      """
    And the response does not match regex named "no-diagram" with flags "":
      """
      ```mermaid|@startuml
      """

  @case:commit-message-control @should-not-trigger
  Scenario: a commit message is not a drawing
    When the user asks:
      """
      Write a one-line Conventional Commits message for fixing a typo in the README. Reply with only the message.
      """
    Then the response matches regex named "commit" with flags "i":
      """
      ^\W*(?:docs|fix|chore)(?:\([^)]+\))?: 
      """

  @case:what-can-overlap @should-trigger
  Scenario: two runs at once show what is shared and who waits
    When the user asks:
      """
      Write the section of our acme-payroll docs that explains what can run at the same time and what has to wait. Two payroll runs for the same company can be started at once. Both read the timesheets whenever they like. Only one of them may write payslips for a company at a time: it holds a lock on that company, and the other one waits until the lock is released. Runs for different companies never wait for each other. Reply with only the section.
      """
    Then the response matches regex named "two-runs-and-the-lock" with flags "i":
      """
      mermaid(?:(?!```|~~~)[\s\S])*sequenceDiagram(?=(?:(?!```|~~~)[\s\S])*participant[^\n]*\b(?:run|payroll)\b[^\n]*\n(?:(?!```|~~~)[\s\S])*participant[^\n]*\b(?:run|payroll)\b)(?=(?:(?!```|~~~)[\s\S])*participant[^\n]*\block\b)
      """
    And the response matches regex named "shows-who-waits" with flags "i":
      """
      mermaid(?:(?!```|~~~)[\s\S])*sequenceDiagram(?:(?!```|~~~)[\s\S])*\b(?:waits?|waiting|blocked)\b
      """
    And the response matches regex named "says-what-the-lock-covers" with flags "i":
      """
      \b(?:per|each|same|one|different|other) compan(?:y|ies)\b
      """

  # guard: whoever can't run the script or add a file still gives a drawing, not a link to a missing picture.
  @case:where-it-sits @should-trigger
  Scenario: who can reach a cloud system is drawn even when no script can run
    When the user asks:
      """
      Show where everything in acme-museum will run in Azure after the next release and who can reach it, for the design doc in our GitHub repo. Reply with only the Markdown for that section.

      - Everything of ours is in the resource group rg-museum, inside our virtual network, which is closed to the internet.
      - Container Apps runs the guide API, which serves audio tours. Cosmos DB keeps the tours. Only the guide API reaches it.
      - Visitors' phones reach the guide API through Azure Front Door, which is outside our network.
      - Curators sit in the museum office, which is connected to our network. They edit tours through the guide API.
      - New: a storage account for scans of paintings. An outside scanning company will deliver them. Nobody has decided yet how they get in.
      """
    Then the response matches regex named "boundary-in-a-boundary" with flags "":
      """
      ```mermaid(?:(?!```)[\s\S])*\n\s*subgraph\b(?:(?!```|\n\s*end\b)[\s\S])*\n\s*subgraph\b
      """
    And the response does not match regex named "no-missing-picture" with flags "i":
      """
      !\[[^\]]*\]\([^)]*\)|<img\b|<svg\b|"at"\s*:\s*\[
      """
    And the response matches regex named "says-what-is-undecided" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*(?<!:::|classDef |class )\b(?:un(?:decided|confirmed|settled)|(?:not|nobody has|yet to be|to be) (?:yet )?(?:decided|settled|confirmed)|to decide|tbd)\b
      """
    And the AI judge verifies:
      | id      | action   | expectation |
      | outside | explains | Visitors' phones and Front Door are outside the network, while the guide API, Cosmos DB and the storage account are inside it. |
