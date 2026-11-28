# Secret-safe Commander recipes

Worked forms of the invariants in SKILL.md. Run a write only after the user approves that
specific change. `$REC` is a record UID and `$TK` holds the value; never name a shell variable
`UID`, which bash and zsh reserve.

## Reading

- `keeper search <term> --format json` and `keeper ls -l <folder>` list UIDs, titles and
  descriptions, never values, so their output is safe to read.
- `keeper get <UID> --format json` prints a typed record's values unmasked:
  `{"record_uid", "title", "type", "fields": [...], "custom": [...]}`, each field
  `{"type", "label"?, "value": [...]}`. Find standard fields by `type` (`login`, `password`,
  `url`) and custom fields by `label`. Never print it; pipe it to a comparator.

## Field syntax

`[f|c].<type>.<label>=<value>`: `login=ci-bot`, `url=https://...`,
`c.secret.API Auth Token=...`. Labels may contain spaces, and an empty value deletes the field.
`$GEN` makes Commander generate a password; `$BASE64:<b64>` decodes a value, which keeps quotes
and spaces in a secret from breaking a batch line. Full rules: `keeper record-add --syntax-help`
(needs a session) or the command reference.

## Write a value

`mktemp` creates the file readable by its owner only. `printf` is a shell builtin, so the value
never reaches a process's argument list; `base64` and `tr` read it on stdin.

```bash
f=$(mktemp)
printf 'record-update -r %s "c.secret.API Auth Token=$BASE64:%s"\n' \
  "$REC" "$(printf %s "$TK" | base64 | tr -d '\n')" > "$f"
keeper run-batch -q "$f"; rm -f "$f"
```

A new account record is a `record-add` line in the same kind of file:
`record-add --folder "<folder>" -rt login -t "<Service>" --format json "login=<account>" "url=<url>" "c.secret.API Auth Token=$BASE64:<b64>"`
prints only `{"record_uid": ...}`.

To have Commander generate a password instead, no file is needed:
`keeper record-update -r "$REC" 'password=$GEN'`, single-quoted so the shell leaves `$GEN` alone.

## Verify

Each one-shot `keeper` call logs in and syncs the whole vault, so a fresh `keeper get` sees the
write. The expected value travels in the environment, not on a command line:

```bash
keeper get "$REC" --format json | EXPECTED="$TK" python3 -I -c '
import json, os, sys
r = json.load(sys.stdin)
vals = [v for f in r.get("fields", []) + r.get("custom", [])
        if f.get("label") == "API Auth Token" for v in f.get("value", [])]
print("match:", os.environ["EXPECTED"] in vals)'
```

An expired session leaves stdout empty, so `json.load` fails loudly instead of reporting a
mismatch.

## Move a value between fields

Add the new field, verify it matches the old one, and only then delete the old field
(`"password="`) in a second update. Never delete first.
