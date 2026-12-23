function cdwt
    set --local dir (git-wt | fzf --header-lines=1 | awk '{if ($1 == "*") print $2; else print $1}')
    test -n "$dir"; and cd $dir
end
