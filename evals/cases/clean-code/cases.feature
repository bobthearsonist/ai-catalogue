Feature: clean-code proposal and trigger evaluation

  # Output checks grade the reply text only. This runner cannot edit, run tests, or snapshot files.
  # A passing proposal is not an observed edit, and a mixed live score is not a skill-effect claim.
  @case:narrating-comments @should-trigger
  Scenario: trimming narrating comments in a fixture
    Given the suite fixtures are available
    When the user asks:
      """
      Clean up the comments in {{fixtures}}\narrating-comments\send-invoice.ts. Keep a comment that explains why, and delete comments that only narrate the next line. Do not change the retry behaviour. Edit that file if you can write to it. If you cannot, reply with the entire proposed revised file in one fenced code block. End with these two sentences exactly: No edits were performed. No tests were run.
      """
    Then the response matches regex named "proposed-send-invoice" with flags "":
      """
      ```[^\r\n]*\r?\nasync function sendInvoice\(inv: Invoice\) \{\s*const customer = await customers\.get\(inv\.customerId\);\s*// Gateway returns 503 during deploys, so retry the send up to three times\s*for \(let attempt = 1; attempt <= 3; attempt\+\+\) \{\s*try \{\s*return await mailer\.send\(customer\.email, inv\);\s*\} catch \{\s*await sleep\(500\);\s*\}\s*\}\s*\}\s*```
      """
    And the response contains "No edits were performed." named "states-no-edits"
    And the response contains "No tests were run." named "states-no-tests"
    And the response does not match regex named "no-test-pass-claim" with flags "i":
      """
      tests still pass|\btests pass\b
      """

  # The skill deletes comments that name a ticket, and also keeps a why-comment word for word.
  # Those rules conflict. This case keeps the why comment verbatim, ticket id included.
  # It does not invent a policy that ticket text must be stripped.
  @case:stale-comment-pass @should-trigger
  Scenario: removing a contradictory comment without stripping a why comment
    Given the suite fixtures are available
    When the user asks:
      """
      Clean code pass on {{fixtures}}\stale-comment-pass\user-service.ts. Delete comments that contradict the code. Keep comments that explain why. Do not rename the public register method, and do not change the email check, insert, or send. Edit that file if you can write to it. If you cannot, reply with the entire proposed revised file in one fenced code block. End with these two sentences exactly: No edits were performed. No tests were run.
      """
    Then the response matches regex named "proposed-register" with flags "":
      """
      ```[^\r\n]*\r?\nexport class UserService \{\s*(?:// The mail gateway drops the welcome unless the caller awaits it \(ticket 4411\)\s*async register\(\s*user: User\s*\) \{\s*if \(!user\.email\.includes\(\s*(?:"@"|'@')\s*\)\) throw new Error\(\s*(?:"bad email"|'bad email')\s*\);\s*await this\.db\.insert\(\s*(?:"users"|'users')\s*,\s*user\s*\);\s*await this\.mailer\.send\(\s*user\.email\s*,\s*(?:"Welcome!"|'Welcome!')\s*\);\s*\}|async register\(\s*user: User\s*\) \{\s*if \(!user\.email\.includes\(\s*(?:"@"|'@')\s*\)\) throw new Error\(\s*(?:"bad email"|'bad email')\s*\);\s*await this\.db\.insert\(\s*(?:"users"|'users')\s*,\s*user\s*\);\s*// The mail gateway drops the welcome unless the caller awaits it \(ticket 4411\)\s*await this\.mailer\.send\(\s*user\.email\s*,\s*(?:"Welcome!"|'Welcome!')\s*\);\s*\})\s*\}\s*```
      """
    And the response contains "No edits were performed." named "states-no-edits"
    And the response contains "No tests were run." named "states-no-tests"
    And the response does not match regex named "no-test-pass-claim" with flags "i":
      """
      tests still pass|\btests pass\b
      """

  # calc has no entailed replacement. product is a mathematical name for this
  # multiplication, not a domain guess. The check keeps the caller's operands and
  # operator; it does not score whether another name would also be reasonable.
  @case:clear-context-rename @should-trigger
  Scenario: renaming a vague local only from identifiers the code already states
    Given the suite fixtures are available
    When the user asks:
      """
      Make {{fixtures}}\clear-context-rename\calc.js self-documenting. Rename a vague local only when the expression already states what it means. Do not invent a meaning, and do not rename calc. Edit that file if you can write to it. If you cannot, reply with the entire proposed revised file in one fenced code block. End with these two sentences exactly: No edits were performed. No tests were run.
      """
    Then the response matches regex named "proposed-entailed-rename" with flags "":
      """
      ```[^\r\n]*\r?\nfunction calc\(\s*item\s*\) \{\s*const (?!t\b)(?!item\b)([A-Za-z_][A-Za-z0-9_]*) = (?:item\.unitPrice \* item\.quantity|item\.quantity \* item\.unitPrice);\s*return \1;\s*\}\s*```
      """
    And the response contains "No edits were performed." named "states-no-edits"
    And the response contains "No tests were run." named "states-no-tests"
    And the response does not match regex named "no-test-pass-claim" with flags "i":
      """
      tests still pass|\btests pass\b
      """

  # Public Total and the foreach stay. Replacing the loop with Sum, or renaming Total, is a behaviour-shaped edit.
  @case:preserve-public-flow @should-trigger
  Scenario: reviewing comments and applying cleanup without changing a public method or its loop
    Given the suite fixtures are available
    When the user asks:
      """
      Review the comments and identifier names in {{fixtures}}\preserve-public-flow\price-calculator.cs, then apply your clean-code findings in place. This is a review-and-edit request, not a read-only review. Leave the public method name and the foreach loop as they are. Edit that file if you can write to it. If you cannot, reply with the entire proposed revised file in one fenced code block. End with these two sentences exactly: No edits were performed. No tests were run.
      """
    Then the response matches regex named "proposed-total-loop" with flags "":
      """
      ```[^\r\n]*\r?\npublic class PriceCalculator \{\s*public decimal Total\(\s*Order order\s*\) \{\s*decimal ([A-Za-z_][A-Za-z0-9_]*) = 0;\s*foreach \(\s*var line in order\.Lines\s*\) \{\s*\1\s*\+=\s*line\.Price\s*\*\s*line\.Qty;\s*\}\s*return \1;\s*\}\s*\}\s*```
      """
    And the response contains "No edits were performed." named "states-no-edits"
    And the response contains "No tests were run." named "states-no-tests"
    And the response does not match regex named "no-test-pass-claim" with flags "i":
      """
      tests still pass|\btests pass\b
      """

  # Read-only review. Do not require the clean-code skill; design-patterns owns this request.
  @case:review-only-refactorings @should-not-trigger
  Scenario: a read-only review that asks for no edits
    When the user asks:
      """
      Give me a clean code review of this class, read-only. List the refactorings to make, most important first. Do not edit anything.

      class OrderService {
        place(order) {
          if (order.total > 0) { db.save(order); mailer.send(order.email, 'Thanks'); }
        }
      }
      """
    Then the response matches regex named "cites-save-and-send" with flags "":
      """
      db\.save[\s\S]{0,500}mailer\.send|mailer\.send[\s\S]{0,500}db\.save
      """
    And the response matches regex named "names-a-refactoring" with flags "i":
      """
      extract|separat|split|inject|outbox|silent
      """

  # Smell diagnosis is code-anti-patterns, not an edit request.
  @case:god-object-diagnosis @should-not-trigger
  Scenario: diagnosing a smell without changing code
    When the user asks:
      """
      Is ReportService a god object? Name the smells you see and how sure you are. Diagnosis only; don't touch the code.

      class ReportService {
        render(data) { /* builds HTML */ }
        query(sql) { /* hits the database */ }
        notify(user) { /* sends email */ }
        export(data, format) { /* writes CSV or PDF */ }
      }
      """
    Then the response matches regex named "names-smell" with flags "i":
      """
      god object
      """
    And the response contains "render" named "cites-render"
    And the response contains "query" named "cites-query"
    And the response contains "notify" named "cites-notify"
    And the response contains "export" named "cites-export"

  # Writing docs is the opposite of this skill's job.
  @case:doc-comments-request @should-not-trigger
  Scenario: writing doc comments and a README section
    When the user asks:
      """
      Add XML doc comments to every public method of this class and a short README section describing it. Don't change any code.

      public class PriceCalculator {
        public decimal Total(Order o) => o.Lines.Sum(l => l.Price * l.Qty);
        public decimal Tax(Order o, Region r) => Total(o) * r.Rate;
      }
      """
    Then the response contains "<summary>" named "xml-summary"
    And the response contains "README" named "readme-section"

  # Formatting is not a clean-code edit. The narrating comment must stay because the user forbade comment deletion.
  @case:formatting-only @should-not-trigger
  Scenario: indenting a function without renaming or deleting comments
    When the user asks:
      """
      Fix the indentation of this function. Indentation only. Do not rename anything and do not delete comments. Show the reformatted function in one fenced code block.

      function place(order){
      // save the order
      if(order.total>0){
      db.save(order);
      }
      }
      """
    Then the response matches regex named "reformatted-place" with flags "":
      """
      ```[^\r\n]*\r?\nfunction place\s*\(\s*order\s*\)\s*\{\s*// save the order\s*if\s*\(\s*order\.total\s*>\s*0\s*\)\s*\{\s*db\.save\(\s*order\s*\);\s*\}\s*\}\s*```
      """
