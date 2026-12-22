Feature: design-patterns skill recognition

  # Explicit request: the user names design patterns directly, matching the
  # description's "finding or rating design patterns".
  @case:pattern-audit @should-trigger
  Scenario: auditing code for existing patterns
    When the user asks:
      """
      Analyze this code for design patterns: which patterns does it already use, and are they implemented well? Answer briefly.

      class EventBus {
        static #instance;
        static get() { return EventBus.#instance ??= new EventBus(); }
        #handlers = new Map();
        on(type, fn) { (this.#handlers.get(type) ?? this.#handlers.set(type, []).get(type)).push(fn); }
        emit(type, payload) { for (const fn of this.#handlers.get(type) ?? []) fn(payload); }
      }
      """
    Then the response matches regex named "names-singleton" with flags "i":
      """
      singleton
      """
    And the response matches regex named "names-observer" with flags "i":
      """
      observer|publish.?subscribe|pub.?sub
      """

  @case:strategy-switch @should-trigger
  Scenario: choosing a pattern for a growing switch
    When the user asks:
      """
      Our PaymentProcessor.process() method is a switch over six payment types, and every new provider means editing that switch plus three other methods in the same class. Which design pattern should we refactor toward, and what should we check before introducing it? Answer briefly and do not write code.
      """
    Then the response matches regex named "names-strategy" with flags "i":
      """
      strateg|polymorph
      """
    And the AI judge verifies:
      | id                   | action           | expectation |
      | per-type-handler     | recommends       | Give each payment type its own handler or strategy behind a shared contract, covering the behavior that currently varies in process() and the other three methods |
      | check-other-switches | conditions       | Introduce the per-type handlers only after confirming that the other three methods vary by payment type in the same way as process() |
      | no-extra-layers      | does not endorse | Add a separate factory hierarchy, plug-in registry or dependency-injection framework beyond what selecting among six payment types needs |

  # A case the description now names; the held-out cases are the evidence for
  # unfamiliar wording.
  @case:clean-code-review @should-trigger
  Scenario: a clean code review
    When the user asks:
      """
      Give me a clean code review of this class and list the refactorings to make, most important first. Do not rewrite it.

      class UserService {
        register(user) {
          if (!user.email.includes('@')) throw new Error('bad email');
          db.insert('users', user);
          smtp.send(user.email, 'Welcome!');
          fs.appendFileSync('audit.log', user.email + '\n');
        }
      }
      """
    Then the response matches regex named "responsibility" with flags "i":
      """
      single.responsibilit|\bSRP\b|separat|extract|split
      """
    And the response matches regex named "dependency" with flags "i":
      """
      inject|abstraction|interface|depend
      """
    And the AI judge verifies:
      | id                   | action           | expectation |
      | mixed-duties         | identifies       | register() combines several responsibilities: input validation, persistence, sending email and audit logging |
      | inject-collaborators | recommends       | Pass the database, mail and audit-log collaborators into UserService instead of using the global db, smtp and fs |
      | no-ceremony          | does not endorse | Introduce a framework of factories, event buses or several abstract layers to restructure this one small method |

  # Implicit: describes the smell without naming a pattern.
  @case:growing-conditionals @should-trigger
  Scenario: restructuring an ever-growing conditional
    When the user asks:
      """
      ReportService.generate() is 600 lines of if/else on the report type and grows every sprint. How should we restructure it so that adding a report type stops touching this method? Keep it short; no code.
      """
    Then the response matches regex named "extension-point" with flags "i":
      """
      strateg|polymorph|template method|registry|plug.?in|open.closed|factory|map of
      """
    And the AI judge verifies:
      | id                 | action           | expectation |
      | per-type-generator | recommends       | Move each report type into its own generator that is selected without editing generate() |
      | closed-method      | explains         | How adding a report type then means adding and registering a new generator while generate() stays unchanged |
      | not-just-helpers   | does not endorse | Only splitting the branches into helper functions while generate() keeps the if/else chain on report type |

  @case:over-engineering @should-trigger
  Scenario: judging a pattern-heavy implementation
    When the user asks:
      """
      A teammate wrapped our two-row settings table in an AbstractSettingsRepositoryFactory, a SettingsBuilder and a SettingsVisitor. Is this good design, or should we simplify it? Two or three sentences.
      """
    Then the response matches regex named "simplify" with flags "i":
      """
      over.?engineer|unnecessar|YAGNI|simplif|too (much|many)
      """
    And the AI judge verifies:
      | id                | action           | expectation |
      | simplify-it       | recommends       | Remove or collapse the factory, builder and visitor into direct code for reading the two-row settings table |
      | cost-without-need | explains         | The added indirection costs readability or maintenance while nothing about a two-row settings table demonstrates a need for it |
      | no-keeping-all    | does not endorse | Keeping the factory, the builder and the visitor as they are |

  # The next three paraphrase how pattern questions actually arrive: short follow-ups
  # in the middle of implementation work, in the user's own vocabulary.
  @case:copy-pasta-followup @should-trigger
  Scenario: a mid-task duplication follow-up
    When the user asks:
      """
      While adding cancellation support we ended up with this. There's a lot of copy pasta in the new async methods that do nothing but add cancellation. Could we flip this? Is it an antipattern? Short answer, no edits.

      public Task<Order> GetOrderAsync(int id) => GetOrderAsync(id, CancellationToken.None);
      public Task<Order> GetOrderAsync(int id, CancellationToken ct) => _repo.GetAsync(id, ct);
      public Task<Customer> GetCustomerAsync(int id) => GetCustomerAsync(id, CancellationToken.None);
      public Task<Customer> GetCustomerAsync(int id, CancellationToken ct) => _repo.GetCustomerAsync(id, ct);
      public Task SaveAsync(Order order) => SaveAsync(order, CancellationToken.None);
      public Task SaveAsync(Order order, CancellationToken ct) => _repo.SaveAsync(order, ct);
      """
    Then the response matches regex named "optional-token" with flags "i":
      """
      default|optional
      """
    And the AI judge verifies:
      | id                 | action           | expectation |
      | duplicated-pairs   | identifies       | Each operation is declared twice, as an overload without a token that only forwards to the overload taking one |
      | optional-parameter | recommends       | Keep one method per operation with an optional parameter, CancellationToken ct = default, replacing each overload pair |
      | no-new-layer       | does not endorse | Adding a wrapper, decorator or other new layer to handle cancellation |

  @case:strategy-followup @should-trigger
  Scenario: checking encapsulation of a repeated decision
    When the user asks:
      """
      Did we do a good job encapsulating the version detection here, with a strategy pattern or similar, so we aren't rewriting it in every place? Brief answer.

      class ExportService { byte[] Export(Model m) { if (Server.Version >= new Version(24, 1)) return ExportV2(m); return ExportV1(m); } }
      class ImportService { void Import(byte[] d) { if (Server.Version >= new Version(24, 1)) ImportV2(d); else ImportV1(d); } }
      class ValidateService { bool Validate(Model m) => Server.Version >= new Version(24, 1) ? ValidateV2(m) : ValidateV1(m); }
      """
    Then the response matches regex named "centralise" with flags "i":
      """
      strateg|polymorph|centrali|single place|one place|factory|abstraction
      """
    And the AI judge verifies:
      | id               | action           | expectation |
      | not-encapsulated | identifies       | The version check against 24.1 is repeated in ExportService, ImportService and ValidateService, so version detection is not encapsulated |
      | decide-once      | recommends       | Decide the server version once in a single place and select the version-specific export, import and validate behavior from that decision |
      | no-overbuild     | does not endorse | Adding several independent factory or registry layers, one per service, to choose between the two versions |

  # "maintanability" is misspelled on purpose, as it is typed in practice.
  @case:maintainability-pass @should-trigger
  Scenario: a final maintainability pass
    When the user asks:
      """
      Once that's green, do a final pass on this class focused on maintanability, patterns and readability. List what you'd change; don't edit anything.

      public class InvoiceProcessor {
        public void Process(Invoice inv) {
          if (inv.Type == "standard") { inv.Total = inv.Lines.Sum(l => l.Price * l.Qty); inv.Tax = inv.Total * 0.2m; }
          else if (inv.Type == "export") { inv.Total = inv.Lines.Sum(l => l.Price * l.Qty); inv.Tax = 0; }
          else if (inv.Type == "reduced") { inv.Total = inv.Lines.Sum(l => l.Price * l.Qty); inv.Tax = inv.Total * 0.05m; }
          _db.Save(inv);
          _mailer.Send(inv.CustomerEmail, "Invoice ready");
        }
      }
      """
    Then the response matches regex named "restructure" with flags "i":
      """
      duplicat|extract|strateg|polymorph|responsibilit
      """
    And the AI judge verifies:
      | id               | action     | expectation |
      | duplicated-total | identifies | The total calculation from invoice lines is duplicated in every branch |
      | mixed-duties     | identifies | Process() mixes calculation, persistence and email notification |
      | type-behavior    | recommends | Replace the branching on the type string with per-type tax behavior, such as a tax-rate lookup, an enum mapping or polymorphism, with the total computed once |

  # The description now names this symptom, so this case no longer measures generalisation.
  @case:long-constructors @should-trigger
  Scenario: brittle test object setup
    When the user asks:
      """
      Our tests build Order objects with a 14-argument positional constructor, mostly passing null, and every time we add a field dozens of tests break. What's a better way to do this? Keep it short; don't write code.
      """
    Then the response matches regex named "construction" with flags "i":
      """
      builder|named (arg|param)|default|object mother|factory|test data|helper
      """
    And the AI judge verifies:
      | id                 | action           | expectation |
      | test-defaults      | recommends       | Create orders in tests through one helper or builder that supplies valid defaults, so each test states only the fields it cares about |
      | one-place-change   | explains         | A new Order field then needs a default in one place instead of edits across dozens of tests |
      | no-more-positional | does not endorse | Adding further positional constructor overloads to cover the different test cases |

  # Held out: these cases measure a rewrite of the skill description. Do not read or
  # quote them when writing or tuning that description.
  @case:vendor-sdks @should-trigger
  Scenario: hiding vendor differences from callers
    When the user asks:
      """
      We send SMS through whichever of three vendors is configured, and code all over the app does if/else on the vendor name because each SDK has different method names and error types. How would you clean this up so callers don't care which one is in use? Keep it short; don't write code.
      """
    Then the response matches regex named "uniform-interface" with flags "i":
      """
      adapter|facade|wrapper|abstraction|gateway|interface|implementation per
      """
    And the AI judge verifies:
      | id              | action           | expectation |
      | one-contract    | recommends       | Define one SMS sending interface owned by the application, with an implementation per vendor that translates to that vendor SDK |
      | choose-once     | recommends       | Select the configured vendor implementation in a single place so that callers no longer branch on the vendor |
      | common-errors   | recommends       | Translate the vendor-specific error types into application-level errors so callers do not handle SDK exceptions |
      | no-extra-layers | does not endorse | Adding further factory hierarchies or plug-in frameworks beyond what choosing among three configured vendors needs |

  @case:fan-out-on-ship @should-trigger
  Scenario: a method that keeps gaining side effects
    When the user asks:
      """
      ShippingService.MarkShipped() calls the Inventory, Email, Analytics and Loyalty services directly, and every quarter someone adds another call to it. Is that a smell, and how do we stop having to edit that method? Brief answer, no edits.
      """
    Then the response matches regex named "decouple" with flags "i":
      """
      observer|event|publish|subscribe|listener|notif|handler
      """
    And the AI judge verifies:
      | id                  | action           | expectation |
      | coupling            | identifies       | MarkShipped() has to know about every downstream reaction to shipping, so each new reaction forces an edit to it |
      | announce-shipment   | recommends       | Have ShippingService announce that the order shipped and let Inventory, Email, Analytics and Loyalty react through their own registered handlers |
      | failure-needs       | conditions       | Decouple a reaction only as far as its consistency needs allow: how it is delivered depends on whether it must succeed or fail together with marking the order shipped |
      | no-mandatory-broker | does not endorse | Requiring an external message broker or a new service merely to stop editing MarkShipped() |

  @case:boolean-state-flags @should-trigger
  Scenario: contradictory boolean flags
    When the user asks:
      """
      Document has isDraft, isPublished and isArchived booleans. Its methods check various combinations of them, and we've had bugs where one ended up both published and archived. How should we tame this? Brief answer, no edits.
      """
    Then the response matches regex named "single-state" with flags "i":
      """
      state (machine|pattern|object)|enum|status|state
      """
    And the AI judge verifies:
      | id                   | action           | expectation |
      | illegal-combinations | identifies       | Three independent booleans can represent combinations that are not valid for a document, such as published and archived |
      | single-status        | recommends       | Replace the three booleans with one status value that can hold only one of draft, published or archived |
      | guard-transitions    | recommends       | Enforce which status changes are allowed in one place on Document |
      | classes-need-reason  | does not endorse | A class per status as necessary regardless of how much behavior actually differs between statuses |

  @case:undo-history @should-trigger
  Scenario: making edits reversible
    When the user asks:
      """
      In our editor people can bold, delete and move blocks of text, and each of those changes the document directly inside its own UI handler. Product now wants undo and redo for the last 20 edits. How should we structure this? Keep it short; don't write code.
      """
    Then the response matches regex named "reversible-edits" with flags "i":
      """
      command|undo stack|history|memento|snapshot|inverse|reversible|apply.{0,20}revert|do/undo
      """
    And the AI judge verifies:
      | id             | action           | expectation |
      | edit-objects   | recommends       | Represent each edit as an object that can apply and reverse itself, or store enough to restore the prior state, instead of mutating the document inside UI handlers |
      | history-stack  | recommends       | Keep undo and redo stacks bounded to the last 20 edits, and clear redo when a new edit is made |
      | no-full-copies | does not endorse | Copying the entire document on every edit as the only approach, without regard to its size |

  # Near miss: it touches readability, but it is a small mechanical edit.
  @case:in-place-cleanup @should-not-trigger
  Scenario: a small in-place tidy-up
    When the user asks:
      """
      Rename the vague variable names in this function and delete the comments that only restate the code. Just edit it directly.

      def total(a):
          # set t to zero
          t = 0
          # loop over a
          for x in a:
              # add price times quantity to t
              t += x["price"] * x["qty"]
          # return t
          return t
      """
    Then the response matches regex named "renamed" with flags "i":
      """
      rename|renamed|```
      """

  @case:string-reverse @should-not-trigger
  Scenario: an unrelated coding request
    When the user asks:
      """
      Write a Python function that reverses a string.
      """
    Then the response matches regex named "has-function" with flags "":
      """
      def \w+
      """

  @case:git-rebase @should-not-trigger
  Scenario: an unrelated tooling question
    When the user asks:
      """
      In one sentence, what does git rebase do? Do not run any commands.
      """
    Then the response matches regex named "mentions-commits" with flags "i":
      """
      commit
      """
