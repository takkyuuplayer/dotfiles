function diff --wraps diff
    if type -q colordiff
        colordiff -u $argv
    else
        command diff -u $argv
    end
end
