# This file is in conf.d, not config.fish, so that it runs before Homebrew's
# vendor_conf.d/mise-activate.fish. Run after mise, `brew shellenv` would move
# Homebrew ahead of the tools that mise manages.
if test -x /opt/homebrew/bin/brew
    /opt/homebrew/bin/brew shellenv fish | source
end

# Later calls go first in PATH, so the order matches the old .zprofile.
fish_add_path --global --move --path /opt/homebrew/opt/curl/bin
fish_add_path --global --move --path $HOME/go/bin
