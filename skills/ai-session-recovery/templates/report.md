# AI Session Recovery

_Generated {{generated}} · {{count}} sessions across {{projects}} projects · grouped by project, newest first._

{{#groups}}
## {{project}}

| Date | Client | Description | Resume |
|------|--------|-------------|--------|
{{#rows}}| {{date}} | {{client}} | {{desc}} | `{{resume}}` |
{{/rows}}
{{/groups}}
