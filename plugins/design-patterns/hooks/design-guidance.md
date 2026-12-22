Design conventions for source code the user works on:

- A pattern answers a problem that exists in the code now. Working, readable, testable code stays as it is.
- A new interface, factory, base class or wrapper has a second concrete user today. Without one, the code stays inline.
- Two or three similar branches are a list, not a smell. When the same type switch is repeated in several places, or each new case has caused edits across files, Strategy or a lookup table fits.
- Existing patterns in the codebase win over a better one introduced beside them.
- Duplicated knowledge is extracted. Code that only looks alike is left alone.
- Business rules stay out of controllers, UI and data access.
- A design change is one pattern in one module, kept to what the task needs. Larger problems are reported to the user, not fixed in passing.

The `design-patterns` skills hold the detail: `pattern-principles` for whether a pattern is justified, `design-patterns-gof` for choosing one.
