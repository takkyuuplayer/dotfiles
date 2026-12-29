# dotfiles

Managed by [chezmoi](https://www.chezmoi.io/)

## Install

### macOS

Install [Homebrew](https://docs.brew.sh/Installation) first. On an Apple Silicon Mac, use the `.pkg`
installer from the [latest release](https://github.com/Homebrew/brew/releases/latest).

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

- `~/.agents/skills` : the directory itself, since Codex reads that path
- `~/.claude/skills/<skill>` : one link per skill, the only user-level location Claude Code reads

### Plugins

Claude Code uses `dot_claude/settings.json`. Manage Codex plugins separately with the Codex CLI and jq.

```bash
$ make codex/dump  # save enabled AVAILABLE plugins from openai-curated-remote
$ make codex       # same as make codex/plugins
```

`codex/plugins.txt` stores one unpinned `plugin@marketplace` per line. Only the
`openai-curated-remote` marketplace is accepted. Installation adds missing plugins and leaves disabled or extra plugins
alone. A failed remote listing or empty selection leaves the saved file unchanged.

### Third-party skills

Skills are managed directly in this repository. Review the content of a third-party skill before copying
it into `dot_agents/skills/`, keep its license next to it, and record its source here:

- `grilling` : [mattpocock/skills@5863806](https://github.com/mattpocock/skills/tree/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/productivity/grilling), MIT

Run `make link` afterwards so that a newly added skill also reaches `~/.claude/skills`.

### Repository-specific agent overrides

`dot_agents/overrides/` contains optional, reusable instructions that no agent reads on its own.
Copy an override into a repository only when it is needed:

```bash
$ cp ~/.agents/overrides/Onboarding.md /path/to/repository/AGENTS.override.md
```

Add repository-specific instructions to the copied `AGENTS.override.md`. If an improvement is useful
across multiple repositories, apply it to `overrides/Onboarding.md` as well.

## Git safeguards

The Git template requires Gitleaks for commits, including `gwip`. Template changes apply to new
repositories. Existing repositories keep their own hooks. `git import-hook` replaces hooks with
the same names.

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

- `gh merge-ready` : squash-merges Dependabot PRs whose checks have passed. Use `--allow-no-checks` to include PRs without checks after 10 minutes. See `gh merge-ready --help`.

## mise

`dot_config/mise/config.toml` holds the settings shared by every project, such as `minimum_release_age`.
Language runtimes are managed in each project, not here:

```bash
$ mise use node@lts # in the project that needs it
```

## Neovim

`dot_config/nvim/init.lua` uses no plugins, so starting `nvim` never runs code fetched from the network.
It is set up for reading code only: jumping with the built-in LSP client, and opening GitHub pages with `gh`. It needs Neovim 0.13 or later.

Language servers are not installed automatically. Install one when it is needed:

```bash
$ mise use -g go:golang.org/x/tools/gopls
$ mise use -g rust-analyzer
$ mise use gem:ruby-lsp # in each Ruby repository
$ mise use node@lts npm:typescript # in each TypeScript or JavaScript repository
```

TypeScript must be 7 or later, which includes the language server. It runs on the Node.js of the project.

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

## macOS security

`make mac` applies basic security settings in case the Mac is lost or left unattended:
the firewall and locking the screen when idle (`MAC_IDLE_LOCK_MINUTES`, 3 by default).
FileVault and Find My Mac cannot be turned on by a script, so it only checks them and
opens System Settings when they are off. It exits non-zero while any item is not satisfied.

```bash
$ make mac
```
