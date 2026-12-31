---
name: herdr-config
description: Customize the Herdr desktop app so that the change reaches every machine. Use when changing how its sidebar, spaces list or Agents list looks or behaves, when adding, editing, installing or updating a mod, layout, theme, key binding or setting, when setting Herdr up on another machine, or when a customization is missing there. Not for using Herdr as it is, such as finding, opening, focusing or moving tabs and sessions.
---

# Herdr Config

Keep Herdr's mods and layouts in the user's dotfiles repository, and let the machine setup link them
into `~/.config/herdr-app`. A change that exists only in the live folder is lost to the other
machines.

`~/ai/local.yaml` says where both are:

```yaml
dotfiles:
  repo: <checkout of the dotfiles repository>
  playbooks:                    # repositories that set a machine up and create the links
    - <checkout>
```

If the block is missing, ask the user where they keep their dotfiles, or whether this machine's live
folder is the only copy.

Read `.config/herdr-app/README.md` in the dotfiles repository first, if there is one. It says what is
shared, what each mod changes from upstream, and how to update one. Herdr's own reference is
`~/.config/herdr-app/AGENTS.md`.

## Where a change goes

| Change | Where |
| ------ | ----- |
| A shared mod or layout | The dotfiles repository, through a branch and pull request |
| A new mod, layout, theme, `keys.json` or `settings.json` | The same, plus its README table and a link in every playbook |
| One of Herdr's built-in mods | Copy it under a new name first (`mod.clone`), then treat it as a new mod. Herdr overwrites built-in mods when it starts |
| Installing the app or adding WSL | The playbooks |
| Spaces, tabs, colors, `shared.json` | Nowhere: they belong to one machine and Herdr rewrites them |

If a file under `~/.config/herdr-app` is a plain file but the README lists it as linked, the machine
is not set up yet: run its playbook's dotfiles step instead of editing the copy.

## Making the change

1. The live links point into the main checkout of the dotfiles repository, so switching its branch
   changes the running app. Work in a separate worktree.
2. Test there without touching the running app: link the changed folders into an empty folder and
   start `herdr-app` with `HERDR_APP_HOME` set to it. That window still controls the user's real
   terminals, so close only the window. Require a passing `herdr-app check <mod folder>` and an empty
   `errors` list from `herdr-app status`.
3. For a new linked file, merge the dotfiles pull request before the playbook ones. A playbook can
   fail on a link whose source does not exist.
4. After the merge, update the main checkout and run the playbook's dotfiles step on each machine
   that needs a new link. Name any machine you could not update.

The terminal UI (`herdr`) is a separate product with its own settings. None of this applies to it.
