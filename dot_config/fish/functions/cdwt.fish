function cdwt
    set --local dir (git worktree list --porcelain | string replace -rf '^worktree (.*)$' '$1' | fzf)
    test -n "$dir"; and cd "$dir"
end
