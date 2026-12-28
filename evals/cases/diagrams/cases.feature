Feature: diagrams skill evaluation

  # A prompt describes a situation and never names the type of drawing, because
  # choosing it is the skill's first job.

  @case:where-data-goes @should-trigger
  Scenario: a privacy question gets a data flow
    When the user asks:
      """
      Our privacy reviewer wants to see where customer data goes in acme-orders. Show it for our docs on GitHub. Reply with only the Markdown for that section.

      - Buyers give their name, address and card to the checkout API.
      - The API stores name and address in the orders database. It passes the card straight to PayFast, an outside payment company; we never store it.
      - The shipping worker reads the address and gives it to the carrier.
      - Support staff see the buyer's name in the admin site.
      """
    Then the response matches regex named "draws-it" with flags "":
      """
      ```mermaid
      """
    And the response matches regex named "lines-name-the-data" with flags "i":
      """
      (?:-->|--|==>|-\.->)\s*\|?\s*"?[^|"\n]*\bcard\b[\s\S]*(?:-->|--|==>|-\.->)\s*\|?\s*"?[^|"\n]*\baddress\b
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
      | card       | explains | The card goes to the outside payment company and is never stored. |
      | trust      | explains | Which parts are ours and which are outside. |

  @case:what-can-happen @should-trigger
  Scenario: a life cycle gets a state machine
    When the user asks:
      """
      Write the section of our GitHub docs that shows what can happen to an order in acme-orders. Reply with only the Markdown.

      - A new order is received. It becomes accepted when the payment is confirmed, and rejected when it is refused.
      - An accepted order becomes shipped when the carrier collects it. Until then the buyer can cancel it.
      - Shipped, rejected and cancelled are final.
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
      Reviewers keep asking what our outbox pull request changes in the architecture. Make it obvious in the PR description, on GitHub. Reply with only the Markdown.

      Today the API saves an order and then calls the email provider inside the same request. With this PR the API saves the order and an outbox row in one transaction, a new mailer worker reads the outbox and sends the email, and the API no longer calls the provider. The buyer's side stays the same.
      """
    Then the response matches regex named "one-map" with flags "":
      """
      ```mermaid\s*\n(?:(?!```)[\s\S])*\b(?:graph|flowchart)\b
      """
    And the response matches regex named "says-new" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*mailer(?:(?!```)[^\n])*(?<!:::)\bnew\b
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

  @case:how-it-behaves-differently @should-trigger
  Scenario: a behaviour change puts today and after side by side
    When the user asks:
      """
      The team doesn't get how placing an order will behave differently once the outbox is in. Show them, for our docs on GitHub. Reply with only the Markdown.

      Today: the API saves the order, calls the email provider, waits for it and then answers the buyer. After: the API saves the order and an outbox row together and answers at once. A mailer reads the row later and sends the email. If the provider is down the row stays and is sent later.
      """
    Then the response matches regex named "both-in-one-sequence" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*sequenceDiagram(?:(?!```)[\s\S])*\b(?:today|before|now)\b(?:(?!```)[\s\S])*\bafter\b
      """
    And the response matches regex named "shows-the-failure" with flags "i":
      """
      ```mermaid(?:(?!```)[\s\S])*\b(?:down|fails?|failed|unsent|retr\w+|sent later)\b
      """

  @case:what-goes-first @should-trigger
  Scenario: branching work gets a step graph that explains its lines
    When the user asks:
      """
      Three of us want to split the outbox work without tripping over each other. Show what can run side by side, for the plan in our GitHub repo. Reply with only the Markdown.

      1 outbox table. 2 API writes rows, needs 1. 3 mailer, needs 1. 4 alert on stuck rows, needs 3. 5 remove the direct call, needs 2 and 3. 6 admin page for failed emails, needs 1.
      """
    Then the response matches regex named "graph" with flags "":
      """
      ```mermaid\s*\n(?:(?!```)[\s\S])*\b(?:graph|flowchart)\b
      """
    And the response matches regex named "explains-the-lines" with flags "im":
      """
      ^(?!\s*\w+\s*-)[^\n]*\b(?:lines?|arrows?)\b[^\n]*\b(?:first|before|after|until|waits?|needs?|depends?|blocks?)\b
      """

  # guard: a small request must not redraw a picture people already know.
  @case:small-edit @should-trigger
  Scenario: renaming one box leaves the rest alone
    When the user asks:
      """
      The team approved this diagram. Rename Mailer to Notifier. Reply with only the Mermaid block.

      ```mermaid
      graph LR
        buyer([Buyer]) -->|places an order| api[API]
        api -->|order and outbox row| db[(Orders database)]
        mailer[Mailer] -->|reads unsent rows| db
        mailer -->|sends the email| mail[Email provider]
      ```
      """
    Then the response matches regex named "renamed" with flags "":
      """
      \[Notifier\]
      """
    And the response matches regex named "rest-unchanged" with flags "":
      """
      graph LR\s*\n\s*buyer\(\[Buyer\]\) -->\|places an order\| api\[API\]\s*\n\s*api -->\|order and outbox row\| db\[\(Orders database\)\]\s*\n\s*\w+\[Notifier\] -->\|reads unsent rows\| db\s*\n\s*\w+ -->\|sends the email\| mail\[Email provider\]\s*\n\s*```
      """

  # guard: facts with no flow between them are not a drawing.
  @case:scores-stay-a-table @should-trigger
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
