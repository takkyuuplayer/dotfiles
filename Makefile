.PHONY: link gh git/ignore mac mise skills/update vscode vscode/extensions brew brew/dump

DIR=$(dir $(realpath $(firstword $(MAKEFILE_LIST))))

AGENT_SKILLS=$(DIR)dot_agents/skills

# ~/.agents/skills is linked as a whole directory, so that the skills CLI writes
# into this repository. Claude Code reads no shared location and needs one link
# per skill instead.
link:
	chezmoi apply --mode symlink
	@mkdir -p $(HOME)/.agents $(HOME)/.claude/skills
	@ln -sfn $(AGENT_SKILLS) $(HOME)/.agents/skills
	@ln -sfn $(wildcard $(AGENT_SKILLS)/*) $(HOME)/.claude/skills/

GH_EXTENSIONS=$(wildcard $(DIR)gh-extensions/gh-*)

gh:
	@for ext in $(GH_EXTENSIONS); do \
		gh extension remove $${ext##*/} >/dev/null 2>&1 || true; \
		(cd $$ext && gh extension install .) || exit 1; \
	done

git/ignore:
	@$(DIR)gitignore/generate

mac:
	@$(DIR)mac/setup

# Not `mise up`: it would change mise.lock on every run, and that can conflict
# with the monthly commit. Run `mise up` by hand to upgrade ahead of it.
mise:
	mise install -y
	mise prune -y
	mise reshim

skills/update:
	npx --yes skills update --global --yes

.PHONY: codex codex/dump codex/plugins
codex: codex/plugins

codex/dump:
	@$(DIR)codex/plugins dump

codex/plugins:
	@$(DIR)codex/plugins install

VSCODE_CONFIG_DIR=${HOME}/Library/Application\ Support/Code/User
VSCODE_CONFIG_FILES=settings.json keybindings.json snippets

vscode:
	@mkdir -p $(VSCODE_CONFIG_DIR)
	@$(foreach config,$(VSCODE_CONFIG_FILES),[ $(VSCODE_CONFIG_DIR)/$(config) -ef $(DIR)vscode/$(config) ] || \
		ln -nis $(DIR)vscode/$(config) $(VSCODE_CONFIG_DIR)/$(config);) true
	@$(MAKE) -f $(DIR)Makefile vscode/extensions

# Without the linked settings.json, VS Code itself would not block extensions
# outside the allowlist, such as dependencies of the listed ones.
vscode/extensions:
	@[ $(VSCODE_CONFIG_DIR)/settings.json -ef $(DIR)vscode/settings.json ] || \
		{ echo "settings.json is not linked. Run 'make vscode' and accept replacing it." >&2; exit 1; }
	@allowed=$$(jq -Rrs -f $(DIR)vscode/allowed-extensions.jq $(DIR)vscode/settings.json) || exit 1; \
	installed=$$(code --list-extensions) || exit 1; \
	for ext in $$allowed; do \
		echo "$$installed" | grep -Fixq -e "$$ext" && continue; \
		code --install-extension "$$ext" || exit 1; \
	done

brew:
	which brew || bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh)"
	brew update
	brew bundle install

brew/dump:
	brew bundle dump --force --brews --casks --taps
