---
name: keeper-commander
description: Keeper vault conventions and secret-safe use of the Keeper Commander CLI (keeper). Use when creating, updating or reading a Keeper record, storing a newly generated token or password in Keeper, referencing a Keeper secret from automation or config (keeper:// references, record UIDs), or when a keeper command fails with a login or persistent-login error. General secret hygiene is the security skill.
---

# Keeper Commander

How to organize the vault, and how to read and write it without a secret value reaching a
command line, a terminal, a transcript or a log.

If the vault already follows another convention, keep that one and ask before reorganizing it.

## Vault convention

- **Folder → service → account, one record per account.** Title = the service's short name,
  `login` = the account, `url` = the service URL. Titles repeat by design; Keeper's description
  (`login @ url`) tells the accounts apart.
- **A token belongs to the account it authenticates as**: a hidden custom field of type `secret`
  labelled `API Auth Token` on that account's record. Never a separate "<service> token" record,
  and never the `password` field unless it is the account's real password. Other machine secrets
  for the account are further labelled `secret` fields on the same record.
- **Search before adding** (`keeper search <service> --format json`) and update the account's
  record when it exists. Folder names, titles and UIDs live only in the vault: look them up, and
  never hardcode them in a skill.
- **Automation references a record by UID, never by title.** Secrets Manager notation is
  `keeper://<UID>/field/<type>` or `keeper://<UID>/custom_field/<label>`; a tool that resolves
  references itself (a lookup plugin, a script) may define a shorter form, so follow its docs.

## Invariants

- **Every vault write needs the user's explicit approval of that change.** Show the record,
  fields and labels, never values.
- **A secret value never appears on a command line or in output.** Commander takes field values
  as arguments, so pass them in a private batch file run with `keeper run-batch -q`, or let
  Commander generate them (`'password=$GEN'`). Without `-q`, run-batch logs each command it runs,
  values included.
- **Verify a write by comparison, not by looking.** `keeper get <UID> --format json` prints values
  unmasked; pipe it to a process that prints only whether the stored value matches.
- **Keep Commander's stderr.** A failed session reports only on stderr, so discarding it makes
  the failure look like an empty result.

Recipes and output shapes: [references/secret-safe-writes.md](references/secret-safe-writes.md).

## Sessions

One-shot `keeper <command>` calls rely on persistent login. When a call prints
`Persistent login is not working in this non-interactive environment`, stop and hand over: the
user runs `keeper shell`, logs in, and runs `this-device persistent-login on`. Never log in
yourself, ask for the master password, or retry in a loop; resume when the user confirms.
The login lives in Commander's data directory, resolved from `--data-dir`, then
`KEEPER_DATA_HOME`, then `~/.keeper/` if it exists, then the platform user-data directory; a
copy anywhere else is stale. Never read or edit it.

Commands that need the vault log in before parsing their arguments, `--help` included. Without a
session, read syntax from the
[command reference](https://docs.keeper.io/en/keeperpam/commander-cli/command-reference).

## Adjacent

- Containers and other unattended consumers read secrets through
  [Keeper Secrets Manager](https://docs.keeper.io/en/keeperpam/secrets-manager/integrations), not
  a Commander login.
- General secret handling: `security` skill.
