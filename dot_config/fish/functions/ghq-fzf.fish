function ghq-fzf
    set --local selected_dir (ghq list | fzf --query=(commandline))
    if test -n "$selected_dir"
        commandline --replace "cd "(string escape -- (ghq root)/$selected_dir)
        commandline --function execute
    end
    commandline --function repaint
end
