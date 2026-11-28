# Vault organization and secret-safe writes

The vault is organized folder → service → account (see SKILL.md). This page holds
the recipes for reading and writing it without a secret ever reaching a terminal, a
transcript or a log.

## Rules for handling values

- Capture secrets into shell variables or pipe them between processes. Never `echo` them,
  never print `keeper get` output whole, and `unset` variables when done.
- Verify by shape, not by looking: length, prefix (`$argon2id$`), or equality of SHA-256
  hashes between two copies.
- Don't discard Commander's stderr wholesale (`2>/dev/null`): an expired session then looks
  like an empty result. Filter only the harmless `FutureWarning` lines.
- Commander puts values on its own command line (`"password=$X"`), visible to local `ps` for
  the call's duration. That is accepted on a single-user machine; never do it on a shared host.

## Shapes

- `keeper search <term> --format json` → `[{"uid": ..., "name": <title>, "type": "record", "details": ...}]`
- `keeper get <UID> --format json` → `{"title", "type", "fields": [...], "custom": [...]}`,
  each field `{"type", "label"?, "value": [...]}`. Typed fields are found by `type`
  (`login`, `password`, `url`); custom fields by `label`.
- `keeper ls -l <folder>` lists UID, type, title and description (`login @ url`), no values.

## Field syntax for record-add / record-update

`[f|c].<type>.<label>=<value>`, for example `"login=svc-example"`, `"url=https://..."`,
`"c.secret.API Auth Token=$TK"`. Labels may contain spaces. An empty value deletes the field
(`"password="`). Full rules: `keeper record-add --syntax-help`.

## Recipes

**Add an account record** (prints only `{"record_uid": ...}`):

```bash
keeper record-add --folder services -rt login -t "Example App" -n "<what it is for>" --format json \
  "login=<account>" "url=<service url>" "c.secret.API Auth Token=$TK"
```

**Add or replace a token on an existing record:**

```bash
keeper record-update -r <UID> "c.secret.API Auth Token=$TK"
```

**Move a value between fields** (for example from `password` into the hidden field): add the
new field, read it back and compare with the original in memory, and only then delete the old
field with a second `record-update`. Never delete first.

**Generate a password and its argon2 digest without displaying either:**
`authelia crypto hash generate argon2 --random --random.length 32` (run in a pinned
container with `--network none`) prints `Random Password:` and `Digest:` lines; capture both
with `sed -n 's/^Random Password: //p'` and store the password in `password` and the digest in
a `secret` field.

## Sessions

On macOS, Commander keeps a persistent login in `~/.keeper/config.json`
(keychain-backed), so one-shot `keeper <cmd>` calls work non-interactively. Commander uses
`~/.keeper/` whenever that directory exists; an older
`~/Library/Application Support/.keeper/config.json` may also be present but is stale. When it expires, a call tries biometric login, fails, and prints
`Persistent login is not working in this non-interactive ...` on stderr with nothing on
stdout. Stop and ask the user to run `keeper login` in their own terminal (it prompts
interactively); then retry.
