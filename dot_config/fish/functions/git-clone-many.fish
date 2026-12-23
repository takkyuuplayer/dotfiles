function git-clone-many
    set --local limit 30
    set -q argv[2]; and set limit $argv[2]
    gh repo list $argv[1] --limit $limit --no-archived --json url --jq '.[].url' | ghq get -p -P
end
