Design conventions for source code the user works on:

- The codebase's own pattern comes first. Similar code nearby shows how this is already done, and new code matches it. If that pattern is the problem, the user hears about it before a second one appears beside it.
- A pattern answers a problem the code has now. A new interface, factory, base class or wrapper has a second real user today; otherwise the code stays direct.
- Two or three similar branches are fine. A pattern such as Strategy or a lookup table fits once the same switch is repeated in several places, or each new case means edits across files.
- Copy-paste that carries the same rule is pulled into one place. Methods that only pass a call along are usually removable. Code that merely looks alike stays separate.
- Expected failures are return values, in the codebase's result type if it has one. Exceptions are for the unexpected, not for control flow.
- Side effects are visible from a function's name or signature. Calculation is kept apart from I/O, and business rules stay out of controllers, UI and data access.
- Names carry the meaning. Comments are rare and say why, never what.
- Each change stays the size of the task. Bigger design problems are reported to the user, not fixed in passing.

For a real design choice, the `pattern-principles` skill covers whether a pattern is justified and `design-patterns-gof` covers which one.
