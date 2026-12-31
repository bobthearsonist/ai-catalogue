---
name: dotfiles-workflow
description: Change dotfiles, installed apps and machine setup where every machine gets them, not just on this one. Use when editing zshrc, gitconfig, ssh config or another dotfile, adding a git identity or credential helper, adding or removing a Homebrew package, cask or tap, editing a Brewfile or an Ansible playbook that sets machines up, or when setting up a new machine.
---

# Dotfiles workflow

A setting that is changed only on this machine is lost on the next one. The dotfiles repository holds
the files, and one or more playbooks install software and link the files into place.
`~/ai/local.yaml` says where they are:

```yaml
dotfiles:
  repo: <checkout of the dotfiles repository>
  playbooks:                    # repositories that set a machine up
    - <checkout>
```

If the block is missing, ask the user. Then read the README of the repository that you're about to
change: it owns the setup steps and the layout, so correct it there when it is out of date.

## Before you edit

- **Is the file a link?** `ls -l ~/.zshrc` shows whether it points into the repository. If it does,
  edit the repository's file on a branch. If it's a plain file, the machine isn't set up yet: say so
  before you change anything.
- **The links point into the main checkout.** Switching its branch changes the running shell and git
  configuration, so work in a separate worktree.
- **Keep machine-only values out.** Work identities, host names and tokens go in a file that the
  shared one includes and git ignores.

## Add a dotfile

1. Add the file to the dotfiles repository.
2. Add it to the list of files that each playbook links, or it exists on no other machine. With
   `geerlingguy.dotfiles` that is `dotfiles_files`.
3. Merge the dotfiles change before the playbook change. A playbook can fail on a link whose source
   doesn't exist yet.

## Add or remove a package

Some setups list packages twice, in a Brewfile and in a playbook's variables
(`homebrew_installed_packages`, `homebrew_cask_apps`, `homebrew_taps`). Search both repositories for
the package's neighbours, change every list that you find, and add the tap when the package needs
one. Installing it by hand helps only this machine.

## Shell startup files

The order matters more than the content:

- Code that needs `compinit`, such as completions, goes after it.
- SDKMAN's block stays last in `.zshrc`, as its installer says.
- Whatever changes `PATH` last wins, so the version manager whose shims must come first goes last.

After a change, start a new shell and check that it is as fast as before: `time zsh -i -c exit`.

## Git identities and credential helpers

Git tries credential helpers in the order in which they are configured, and an empty `helper =` line
clears the ones before it. So the order of the blocks matters. Use `includeIf` for a second identity,
then check it in a real repository with `git config --show-origin user.email`.

## Run a playbook

Run only the part that you changed, by its tag, and show the user what will change first:
`ansible-playbook main.yml --tags <tag> --check --diff`. A real run that asks for an administrator
password is the user's to start.

For the Herdr app's mods and layouts, use `herdr-config`.
