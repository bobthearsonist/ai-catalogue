# AI Session Recovery

_Generated {{generated}} · {{count}} sessions across {{projects}} projects · grouped by project, newest first._

{{#has_status}}> {{open_count}} open. `●N` unfinished tasks · `○` no summary · `↻` summary stale (session stayed active >1h after it) · `✓` summarized.

{{/has_status}}
{{#has_forks}}> `⑂` means a resume forked this session and the empty fork stubs were hidden; the row shown is the newest session with messages.

{{/has_forks}}
{{#groups}}
## {{project}}

| Date | Client | Open | Description | Resume |
|------|--------|------|-------------|--------|
{{#rows}}| {{date}} | {{client}} | {{open}} | {{desc}} | `{{resume}}` |
{{/rows}}
{{/groups}}
