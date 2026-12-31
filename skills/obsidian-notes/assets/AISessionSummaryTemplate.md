---
type: ai-session
status: active
_template: obsidian-notes
created: <% tp.date.now("YYYY-MM-DD HH:mm:ss") %>
modified: <% tp.date.now("YYYY-MM-DD HH:mm:ss") %>
context: personal
tags:
  - ai-session
  - date/<% tp.date.now("YYYY") %>/<% tp.date.now("MM") %>/<% tp.date.now("DD") %>
---

# <% tp.file.title.split(" ").slice(1).join(" ") %>
**Time:** <% tp.date.now("HH:mm") %> | **Tokens:** <tokens> | **Cost:** <cost> | **Turns:** <turns> | **Tools Used:** <tools-used>
**Harness:** <harness> | **Model:** <model> | **Session:** <session-id>

> [!summary] Session Summary
> One-line summary of the session.

## Session Visual

```visual-notes
```

### Tools Used
- 

### Outcomes
- [x] Outcome summary #ai-tooling ✅ <% tp.date.now("YYYY-MM-DD") %>

### Next Steps
- [ ] Follow-up task #ai-tooling
