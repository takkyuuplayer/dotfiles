# dotfiles

Managed by [chezmoi](https://www.chezmoi.io/)

## Install

### macOS

```bash
$ brew install chezmoi
$ chezmoi init --apply --mode symlink --verbose takkyuuplayer
```

## Coding agents

`dot_agents/` is the single source shared by Claude Code and Codex, third-party skills included.
`AGENTS.md` lands on `~/.agents/AGENTS.md` and is symlinked from `~/.claude/CLAUDE.md` and
`~/.codex/AGENTS.md` by chezmoi. `skills/` is left to `make link`, which links it into every
directory an agent scans for user-level skills:

```bash
$ make link
```

- `~/.agents/skills` : the directory itself, since Codex reads that path and the
  [`skills`](https://github.com/vercel-labs/skills) CLI writes into it
- `~/.claude/skills/<skill>` : one link per skill, the only user-level location Claude Code reads

### Third-party skills

Skills maintained outside this repository live under `dot_agents/skills/` like the handwritten ones,
because `~/.agents/skills` is this repository. Install one with the `skills` CLI, which takes any Git
repository, URL or local path as a source, then commit what it wrote:

```bash
$ npx --yes skills add mattpocock/skills --skill grilling --global --yes
$ make skills/update # update every skill recorded in dot_skill-lock.json
```

Run `make link` afterwards so that a newly added skill also reaches `~/.claude/skills`.
[skills.sh](https://www.skills.sh/) indexes what is out there.

### Repository-specific agent overrides

`dot_agents/overrides/` contains optional, reusable instructions that no agent reads on its own.
Copy an override into a repository only when it is needed:

```bash
$ cp ~/.agents/overrides/Onboarding.md /path/to/repository/AGENTS.override.md
```

Add repository-specific instructions to the copied `AGENTS.override.md`. If an improvement is useful
across multiple repositories, apply it to `overrides/Onboarding.md` as well.

## gitignore

`dot_config/git/ignore` is generated — do not edit it directly. Its sources are the manifests
under `gitignore/`:

- `github` : paths under [github/gitignore](https://github.com/github/gitignore), without the `.gitignore` suffix
- `gitignore.io` : template names that github/gitignore does not carry
- `local` : patterns no upstream template covers, emitted verbatim

Regenerate after editing a manifest with:

```bash
$ make git/ignore
```

## gh extensions

`gh-extensions/gh-*` are local [gh](https://cli.github.com/) extensions. Install (symlink) them with:

```bash
$ make gh
```

- `gh merge-ready` : squash-merges PRs opened by Dependabot or GitHub Actions whose checks have passed or that have no checks. See `gh merge-ready --help`.

## mise

`dot_config/mise/mise.lock` fixes each tool in `dot_config/mise/config.toml` to one version, download
URL and checksum, for `macos-arm64` only. chezmoi links it to `~/.config/mise/mise.lock`, so mise
writes its changes into this repository:

```bash
$ make mise             # install what the lock says
$ mise use -g go@latest # add a tool, then commit config.toml and mise.lock
$ mise up               # upgrade ahead of the monthly update, then commit mise.lock
```

On the first day of each month the `Update mise lock` workflow opens a pull request that moves the
lock to the newest versions released at least 7 days ago (`minimum_release_age`). Merge it with
`gh merge-ready`, then `git pull` and `make mise`.

The workflow only updates versions of tools that are already in the lock. After adding a tool, or
when the workflow fails because the lock changed in another way, run `mise lock --global` on the Mac
and commit the result; a tool from a new site also needs it in `DOWNLOAD_ORIGINS` in the workflow.

The workflow needs **Allow GitHub Actions to create and approve pull requests** in the repository's
Actions settings.

## macOS security

`make mac` applies basic security settings in case the Mac is lost or left unattended:
the firewall and locking the screen when idle (`MAC_IDLE_LOCK_MINUTES`, 3 by default).
FileVault and Find My Mac cannot be turned on by a script, so it only checks them and
opens System Settings when they are off. It exits non-zero while any item is not satisfied.

```bash
$ make mac
```
