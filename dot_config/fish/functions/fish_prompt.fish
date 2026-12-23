function fish_prompt --description 'The default fish prompt, on two lines'
    set --local last_pipestatus $pipestatus
    set --local --export __fish_last_status $status
    set --local normal (set_color --reset)
    set --local prompt_status (__fish_print_pipestatus "[" "]" "|" (set_color $fish_color_status) (set_color --bold $fish_color_status) $last_pipestatus)

    echo -s (prompt_login) ' ' (set_color $fish_color_cwd) (prompt_pwd --dir-length 0) $normal (fish_vcs_prompt) $normal ' ' $prompt_status
    echo -n -s '> '
end
