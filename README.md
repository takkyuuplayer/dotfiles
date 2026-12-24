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

### Plugins

Claude Code uses `dot_claude/settings.json`. Manage Codex plugins separately with the Codex CLI and jq.

```bash
$ make codex/dump  # save enabled AVAILABLE plugins outside the bundled and primary runtime marketplaces
$ make codex       # same as make codex/plugins
```

`codex/plugins.txt` stores one unpinned `plugin@marketplace` per line. Register any custom
marketplaces separately. Installation adds missing plugins and leaves disabled or extra plugins
alone. A failed remote listing or empty selection leaves the saved file unchanged.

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

- `gh merge-ready` : squash-merges Dependabot PRs whose checks have passed or that have no checks. See `gh merge-ready --help`.

## mise

`dot_config/mise/mise.lock` fixes each tool in `dot_config/mise/config.toml` to one version, download
URL and checksum, for `macos-arm64` only. chezmoi links it to `~/.config/mise/mise.lock`, so mise
writes its changes into this repository:

```bash
$ make mise             # install what the lock says
$ mise use -g go@latest # add a tool, then commit dot_config/mise
$ mise up               # upgrade ahead of the monthly update, then commit mise.lock
```

On the first day of each month the `Update mise lock` workflow moves the lock to the newest version
released at least 7 days ago (`minimum_release_age`). It commits to `main` after checking that only
versions, checksums and allowed URLs changed, and that no version went down. Then run `git pull` and
`make mise`.

The workflow updates only the tools named in it, today `node`. Other tools stay on their locked
version until you run `mise up` on the Mac and commit `dot_config/mise`. To add a tool to the monthly
update, add its name and its download site at the top of the workflow. This does not work for npm
tools, because their extra lock files are refused.

The push fails if a branch rule stops GitHub Actions from pushing to `main`.

## Neovim

`dot_config/nvim/init.lua` uses no plugins, so starting `nvim` never runs code fetched from the network.
It is set up for reading code only: jumping with the built-in LSP client, and opening GitHub pages with `gh`. It needs Neovim 0.13 or later.

Language servers are not installed automatically. Install one when it is needed:

```bash
$ mise use -g go:golang.org/x/tools/gopls
$ mise use -g npm:typescript # 7 or later, which includes the language server for TypeScript and JavaScript
$ mise use -g rust-analyzer
$ mise use gem:ruby-lsp # in each Ruby repository
```

Start `nvim` in the directory of the project, like opening a folder in VS Code. Every language server uses
that directory for the whole session, in the version that its mise config selects. This has some limits:

- Open another repository in another `nvim`. Jumps may not work in files of a second repository.
- For Rust, start at the workspace root, because rust-analyzer may not find the project from a subdirectory.
- Outside a git repository, no language server starts.

ruby-lsp and rust-analyzer run code of the repository, so `nvim` asks once before starting them in a new
one. The question is about the outermost repository around the start directory. Trusted directories are
listed in `~/.local/state/nvim/lsp_trusted_dirs`, one per line. Each covers everything under it, so a parent
directory can be added by hand; this applies from the next start. Trusting a repository also means trusting
the directories above it, because Bundler can use a `Gemfile` there, and Cargo and rustup read
`.cargo/config.toml` and `rust-toolchain.toml` there, so keep repositories under a directory that only
you write to.

`,p` finds files (`:Find name`, completed with Tab) and `,gg` searches them (`:Grep pattern`, one regular
expression that needs no quotes).

## VS Code

Link the settings, keybindings and snippets, then install the extensions with:

```bash
$ make vscode
```

It needs the `code` command and VS Code 1.125 or later. It asks before replacing an existing file, and
installs nothing unless `settings.json` is linked.

`extensions.allowed` in `vscode/settings.json` is the only list of extensions. VS Code blocks every extension
that is not in it, so also list the dependencies of an extension and the members of an extension pack.

- To add an extension, add its lowercase ID with the value `true`, then run `make vscode/extensions`.
  Installed extensions are skipped, not updated.
- To remove an extension, delete its ID, then run `code --uninstall-extension <id>`.

Do not write comments in `settings.json`, because `make vscode/extensions` cannot read them and stops.

## macOS security

`make mac` applies basic security settings in case the Mac is lost or left unattended:
the firewall and locking the screen when idle (`MAC_IDLE_LOCK_MINUTES`, 3 by default).
FileVault and Find My Mac cannot be turned on by a script, so it only checks them and
opens System Settings when they are off. It exits non-zero while any item is not satisfied.

```bash
$ make mac
```
