# Classic user@host[cwd] prompt in the desktop's colours: frame in
# `structure`, data (the directory) in `accent`, identity in `fg`, and the
# prompt mark turns `alert` when the last command failed. Colours come from
# ~/.config/theme/fish.fish (rendered by theme-set); without it the prompt
# falls back to the terminal's ANSI palette, which ghostty also themes.
function fish_prompt
    set -l last_status $status

    set -g cachypunk_structure red
    set -g cachypunk_accent cyan
    set -g cachypunk_alert brred
    set -g cachypunk_fg normal
    set -g cachypunk_fg_dim brblack
    test -r ~/.config/theme/fish.fish; and source ~/.config/theme/fish.fish

    set -l frame (set_color $cachypunk_structure)
    set -l user_color (set_color $cachypunk_fg)
    test (id -u) -eq 0; and set user_color (set_color --bold $cachypunk_alert)
    set -l mark_color $frame
    test $last_status -ne 0; and set mark_color (set_color --bold $cachypunk_alert)

    # A status tag like the game's labels, only when something failed
    set -l tag ''
    test $last_status -ne 0
    and set tag (set_color $cachypunk_alert)"ERR $last_status "

    set -l normal (set_color normal)
    echo -n -s $tag \
        $user_color $USER $frame @ $user_color $hostname \
        $frame [ (set_color $cachypunk_accent) (prompt_pwd --dir-length=0) $frame ] \
        ' ' $mark_color '> ' $normal
end
