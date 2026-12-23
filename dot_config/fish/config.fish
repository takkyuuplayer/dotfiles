umask 0022

if test -x /opt/homebrew/bin/brew
    /opt/homebrew/bin/brew shellenv fish | source
end

# Later calls go first in PATH, so the order matches the old .zprofile.
fish_add_path --global --move --path /opt/homebrew/opt/curl/bin
fish_add_path --global --move --path $HOME/go/bin
if test -d $HOME/.deno
    set --global --export DENO_INSTALL $HOME/.deno
    fish_add_path --global --move --path $DENO_INSTALL/bin
end
fish_add_path --global --move --path $HOME/.cargo/bin
fish_add_path --global --move --path $HOME/.local/bin
fish_add_path --global --move --path --append $HOME/.docker/bin

set --global --export EDITOR vim
set --global --export PAGER less
set --global --export LESS "-FgiJKMRW -z-4 --incsearch --mouse --use-color -DSky -DPkw"
set --global --export LESSHISTFILE (set -q XDG_STATE_HOME; and echo $XDG_STATE_HOME; or echo $HOME/.local/state)/less/history
mkdir -p (path dirname $LESSHISTFILE) 2>/dev/null
# man の太字/下線は overstrike なので less 側で着色する (旧 LESS_TERMCAP_* の代替)
set --global --export MANPAGER "less -Dd+r -Du+g"
set --global --export LANGUAGE en_US.UTF-8
set --global --export LANG en_US.UTF-8
set --global --export LC_ALL en_US.UTF-8

if status is-interactive
    set --global fish_greeting
    fish_vi_key_bindings

    # Abbreviations kept from the oh-my-zsh git, terraform and brew plugins:
    # only the ones that appeared in the zsh history more than a few times.
    abbr --add ga git add
    abbr --add gaa git add --all
    abbr --add gc git commit --verbose
    abbr --add gclean git clean --interactive -d
    abbr --add gd git diff
    abbr --add gfa git fetch --all --tags --prune --jobs=10
    abbr --add glog git log --oneline --decorate --graph
    abbr --add gst git status
    abbr --add gwip 'git add -A; git commit --no-verify --no-gpg-sign --message "--wip-- [skip ci]"'
    abbr --add ggl --function _abbr_git_pull_current_branch
    abbr --add ggpush --function _abbr_git_push_current_branch
    abbr --add tfa terraform apply
    abbr --add tfi terraform init
    abbr --add tfp terraform plan
    abbr --add bup brew upgrade
    abbr --add la ls -lAh

    abbr --add awslocal aws --endpoint-url=http://localhost:4566 --cli-auto-prompt
    abbr --add docker-balus 'docker system prune -fa && docker volume ls -q | xargs docker volume rm'
    abbr --add docker-run-here 'docker run --volume=$PWD:/srv:cached -w=/srv'
    abbr --add vimtutor vimtutor ja

    if type -q fzf
        fzf --fish | source
        bind --mode insert ctrl-\] ghq-fzf
        bind ctrl-\] ghq-fzf
    end

    if type -q git-wt
        git wt --init fish | source
    end
end

if test -f $HOME/.config/fish/local.fish
    source $HOME/.config/fish/local.fish
end
