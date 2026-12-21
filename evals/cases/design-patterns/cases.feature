Feature: design-patterns skill recognition

  # Ceiling case: the prompt reuses the description's own wording, so a miss here
  # means the description was not visible rather than not persuasive.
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

  # The user's own phrasing: "clean code" never appears in the description.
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
