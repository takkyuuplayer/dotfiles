function fish_prompt
    set --local last_status $status
    set --global __fish_git_prompt_showdirtystate 1
    set --global __fish_git_prompt_char_dirtystate '*'
    set --global __fish_git_prompt_color_branch green

    set_color --bold green
    echo -n (whoami)@(prompt_hostname)' '
    set_color normal
    set_color blue
    echo -n (date '+[%F %T]')' '
    set_color normal
    echo -n '['(prompt_pwd --full-length-dirs 99)'] '
    fish_git_prompt '[%s]'
    echo
    if test $last_status -ne 0
        set_color red
    else
        set_color --bold blue
    end
    echo -n '$ '
    set_color normal
end
