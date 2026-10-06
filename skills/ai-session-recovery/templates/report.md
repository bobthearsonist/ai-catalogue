# AI Session Recovery

_Generated {{generated}} · {{count}} sessions across {{projects}} projects · grouped by project, newest first._

{{#has_stale}}> `↻` means a matching summary may be stale because the session remained active for more than one hour afterward.

{{/has_stale}}
{{#groups}}
## {{project}}

| Date | Client | Description | Resume |
|------|--------|-------------|--------|
{{#rows}}| {{date}} | {{client}} | {{desc}} | `{{resume}}` |
{{/rows}}
{{/groups}}
