# MoonWare terminal look: prompt, command colours and the system banner.
# Only active inside the MoonWare session. Delete this file to go back to plain fish.
if status is-interactive; and test "$MOONWARE_SESSION" = v2
    set -g fish_greeting
    set -g fish_color_command 55edfa --bold
    set -g fish_color_param e5f6ff
    set -g fish_color_keyword ff7182
    set -g fish_color_quote f8e55a
    set -g fish_color_operator ff8696
    set -g fish_color_error ff5266 --underline
    set -g fish_color_autosuggestion 75859e
    set -g fish_color_comment 8b9db5
    set -g fish_color_selection --background=741b33
    set -g fish_pager_color_prefix 55edfa --bold
    set -g fish_pager_color_selected_background --background=741b33
    set -g __fish_git_prompt_showdirtystate 1
    set -g __fish_git_prompt_char_dirtystate '*'

    function fish_prompt
        set -l ok $status
        set -l arrow 55edfa
        test $ok -ne 0; and set arrow ff5266
        echo
        echo -s (set_color ff5266) '▰▰ ' (set_color f8e55a) 'NC ' (set_color 62758c) '// ' (set_color 55edfa) (prompt_pwd --full-length-dirs 99) (set_color ff8696) (fish_git_prompt ' %s')
        echo -ns (set_color $arrow) '❯❯ ' (set_color normal)
    end
    function fish_right_prompt
        test "$CMD_DURATION" -gt 5000 2>/dev/null; and echo -ns (set_color f8e55a) (math -s1 $CMD_DURATION / 1000) s (set_color normal)
    end

    if isatty stdout; and type -q fastfetch
        fastfetch -c ~/MoonWare-v2/session/shell/fastfetch.jsonc
    end
end
