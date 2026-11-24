# AI Session Recovery

_Generated {{generated}} · {{count}} sessions across {{projects}} projects · grouped by project, newest first._

{{#has_stale}}> `↻` means a matching summary may be stale because the session remained active for more than one hour afterward.

{{/has_stale}}
{{#has_forks}}> `⑂` means a resume forked this session and the empty fork stubs were hidden; the row shown is the newest session with messages.

{{/has_forks}}
{{#groups}}
## {{project}}

| Date | Client | Description | Resume |
|------|--------|-------------|--------|
{{#rows}}| {{date}} | {{client}} | {{desc}} | `{{resume}}` |
{{/rows}}
{{/groups}}
