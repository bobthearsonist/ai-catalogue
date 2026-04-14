# God Object / God Class

## Definition

A single class or module that accumulates excessive responsibilities, becoming the central hub that most of the codebase depends on. It knows too much, does too much, and changes for too many reasons.

Also known as: Blob, Monster Class, Kitchen Sink.

## Symptoms (language-agnostic)

- File exceeds 300+ lines with 8+ public methods spanning unrelated concerns
- Class/module has fields and dependencies from multiple domains (DB, HTTP, logging, rendering, business rules)
- Most other modules import or depend on this one
- Changes to unrelated features require editing the same file
- Constructor or initialization requires many dependencies (5+)
- Developers avoid touching the file because "it breaks everything"
- Test setup for the class is enormous -- dozens of mocks, fixtures, or stubs

## Detection Heuristics

- **Size**: File length > 300 LOC AND method count > 8
- **Dependency fan-in**: Many modules import this one (central node in dependency graph)
- **Dependency fan-out**: Module imports from 5+ unrelated packages/domains
- **Unrelated fields**: Instance variables span multiple concerns (e.g., `db_connection`, `http_client`, `logger`, `template_engine` in the same class)
- **Method grouping**: Methods cluster into 3+ unrelated responsibility groups
- **Change frequency**: File appears in > 30% of recent commits across unrelated features

See also: `signatures/detection-heuristics.yaml` for regex-level rules.

## Typical Causes

- **Incremental growth**: "Just add one more method" repeated over months/years
- **Unclear ownership**: No team or individual owns the module's scope
- **Fear of new files**: Developers add to existing classes rather than creating new ones
- **Missing architecture**: No layering or domain boundaries to guide placement
- **Prototype-to-production**: Quick prototype class never gets decomposed

## Remediation Direction

1. **Identify responsibility clusters**: Group methods and fields by concern
2. **Extract classes/modules**: Each cluster becomes its own module with a focused interface
3. **Apply Facade** (GoF): If callers need a unified entry point, the original class becomes a thin facade delegating to extracted modules
4. **Apply Mediator** (GoF): If the god object coordinates between components, extract coordination logic into a mediator
5. **Apply Single Responsibility Principle**: Each extracted module should have one reason to change

## Related Patterns

| Pattern | How It Helps |
|---|---|
| **Facade** | Provides unified interface to extracted subsystem components |
| **Mediator** | Extracts coordination logic between components |
| **Strategy** | Extracts algorithm variations that were inlined in the god object |
| **Observer** | Decouples notification logic that was centralized in the god object |
