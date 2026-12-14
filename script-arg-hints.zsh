# Copyright (c) 2026 Abdulrahman Aljoudi (aaljoudi)
# SPDX-License-Identifier: MIT

# script-arg-hints.zsh
#
# Shows ghost-text argument hints for executable script files.
#
# Expected script format:
#   line 1: anything (typically a shebang)
#   line 2: usage comment, e.g.
#           # ./run <testName> <numIterations> <outFile>
#
# Source this file from ~/.zshrc.

# Give a useful error when accidentally sourced by another shell.
if [ -z "${ZSH_VERSION:-}" ]; then
    printf "%s\n" "Ghost Args requires Zsh; source it from your .zshrc." >&2
    return 1
fi

zmodload -F zsh/system b:sysread

typeset -g SCRIPT_ARG_HINT_STYLE="${SCRIPT_ARG_HINT_STYLE:-fg=8}"
typeset -g _SCRIPT_ARG_HINT_LAST_TEXT=""
typeset -g _SCRIPT_ARG_HINT_LAST_HIGHLIGHT=""

_script_arg_hint_clear() {
    emulate -L zsh

    # Remove only the highlight entry created by this plugin.
    if [[ -n "$_SCRIPT_ARG_HINT_LAST_HIGHLIGHT" ]]; then
        local -a kept_highlights
        local highlight
        local -i removed=0

        # Use literal comparison rather than a pattern subtraction.  Styles are
        # user-configurable and can legally contain glob metacharacters.
        for highlight in "${region_highlight[@]}"; do
            if (( ! removed )) && [[ "$highlight" == "$_SCRIPT_ARG_HINT_LAST_HIGHLIGHT" ]]; then
                removed=1
            else
                kept_highlights+=("$highlight")
            fi
        done
        region_highlight=("${kept_highlights[@]}")
        _SCRIPT_ARG_HINT_LAST_HIGHLIGHT=""
    fi

    # Clear POSTDISPLAY only if it still contains our own hint.
    # This reduces interference with other ZLE plugins.
    if [[ -n "$_SCRIPT_ARG_HINT_LAST_TEXT" && "$POSTDISPLAY" == "$_SCRIPT_ARG_HINT_LAST_TEXT" ]]; then
        POSTDISPLAY=""
    fi

    _SCRIPT_ARG_HINT_LAST_TEXT=""
}

_script_arg_hint_is_redirection() {
    emulate -L zsh
    setopt extendedglob

    # zsh's lexer keeps a file-descriptor prefix attached (for example, 2>),
    # so remove only leading decimal digits before comparing the operator.
    local operator=${1##[0-9]#}
    case "$operator" in
        '<'|'>'|'>>'|'>|'|'<>'|'>&'|'<&'|'<<'|'<<-'|'<<<'|'&>'|'&>>') return 0 ;;
        *) return 1 ;;
    esac
}

# Load the usage metadata an executable documents on line 2.
# On success, set reply to its placeholders. On failure, set REPLY to the
# reason, which ghost-args-check reports. Never executes or evaluates the file.
_script_arg_hint_read_usage() {
    emulate -L zsh
    setopt extendedglob
    local cmd=$1 cmd_path=$1
    reply=()

    # Resolve the two ways users commonly invoke a script without spelling a
    # literal path: ~/relative/path and a command found through PATH. Avoid
    # eval-style expansion here; command text must never be executed by a
    # redraw hook.
    if [[ "$cmd" == '~/'* ]]; then
        cmd_path="$HOME/${cmd#\~/}"
    elif [[ "$cmd" != */* ]]; then
        cmd_path="${commands[$cmd]-}"
        [[ -n "$cmd_path" ]] || { REPLY="not an executable file on PATH"; return 1 }
    fi
    [[ -e "$cmd_path" ]] || { REPLY="$cmd_path does not exist"; return 1 }
    [[ -f "$cmd_path" ]] || { REPLY="$cmd_path is not a regular file"; return 1 }
    [[ -r "$cmd_path" ]] || { REPLY="$cmd_path is not readable"; return 1 }
    [[ -x "$cmd_path" ]] || { REPLY="$cmd_path is not executable; run: chmod +x ${(q-)cmd_path}"; return 1 }

    # Read one bounded block without launching sed/head on every keypress.
    # Line-by-line reads would scan an entire binary that lacks early newlines.
    local file_head second_line
    sysread -s 4096 file_head < "$cmd_path" 2>/dev/null || { REPLY="$cmd_path could not be read"; return 1 }
    [[ "$file_head" == *$'\n'* ]] || { REPLY="$cmd_path has no line 2 within its first 4 KiB"; return 1 }
    second_line="${${file_head#*$'\n'}%%$'\n'*}"

    # Tolerate CRLF line endings and indentation.
    second_line="${second_line%$'\r'}"
    second_line="${second_line##[[:space:]]#}"

    [[ "$second_line" == \#* ]] || { REPLY="line 2 is not a # usage comment"; return 1 }

    # Remove "#" and whitespace immediately after it.
    local usage="${second_line#\#}"
    usage="${usage##[[:space:]]#}"

    # Usage comments are untrusted file content: never render terminal controls.
    [[ "$usage" != *[[:cntrl:]]* ]] || { REPLY="line 2 contains control characters"; return 1 }

    # The specification format is intentionally simple:
    #   ./run <testName> <numIterations> <outFile>
    #
    # Split on whitespace rather than shell operators, because <name>
    # is documentation syntax here, not input-redirection syntax.
    local -a usage_words
    usage_words=(${=usage})

    # Locate the first placeholder instead of assuming the command occupies a
    # single whitespace-delimited word. This lets a quoted executable path (or
    # its basename in the usage comment) contain spaces.
    local -i first_arg=${usage_words[(i)\<*]}
    (( first_arg > 1 && first_arg <= ${#usage_words} )) || {
        REPLY="line 2 needs a command name followed by <placeholders>, e.g. # ./${cmd:t} <name>"
        return 1
    }

    # Make sure the usage comment refers to this script by comparing the final
    # path component, so ./run, run, and /abs/path/run all match.
    local documented_cmd="${(Q)${(j: :)usage_words[1,first_arg - 1]}}"
    [[ "${documented_cmd:t}" == "${cmd:t}" || "${documented_cmd:t}" == "${cmd_path:t}" ]] || {
        REPLY="line 2 documents ${documented_cmd}, not ${cmd:t}"
        return 1
    }

    reply=("${(@)usage_words[first_arg,-1]}")
}

# Explain the hint a command would get, or why it gets none.
#   ghost-args-check ./run
ghost-args-check() {
    emulate -L zsh
    if (( $# != 1 )); then
        print -u2 -r -- "Usage: ghost-args-check <command>"
        return 2
    fi
    local REPLY
    local -a reply
    if _script_arg_hint_read_usage "$1"; then
        print -r -- "$1 ${(j: :)reply}"
    else
        print -u2 -r -- "ghost-args: $1: $REPLY"
        return 1
    fi
}

_script_arg_hint_update() {
    emulate -L zsh
    setopt extendedglob
    unsetopt globsubst

    _script_arg_hint_clear

    # Keep hints visually attached to what the user is currently typing.
    # If the cursor is in the middle of the command, don't show a hint.
    (( CURSOR == ${#BUFFER} )) || return 0

    # Parse the current command line using zsh's shell-word lexer. Quoted
    # strings count as one argument, and operators remain distinguishable from
    # quoted operator characters.
    local -a words
    words=("${(@z)BUFFER}")

    (( ${#words} >= 1 )) || return 0

    # Work with the simple command at the cursor, not necessarily the first
    # command in BUFFER. This covers common forms such as:
    #   make setup && ./run <args>
    #   printf x | ./run <args>
    local -i command_start=1
    local -i i
    for (( i = 1; i <= ${#words}; ++i )); do
        case "${words[i]}" in
            ';'|'&'|'&&'|'|'|'|&'|'||'|$'\n') command_start=$(( i + 1 )) ;;
        esac
    done

    (( command_start <= ${#words} )) || return 0

    # Permit environment assignments, redirections, and command prefixes such
    # as sudo or env before the executable. A redirection consumes the
    # following lexer token as its target. A prefix's options (sudo -E) are
    # skipped; option values (sudo -u user) are not modeled.
    local -i after_prefix=0
    while (( command_start <= ${#words} )); do
        local candidate="${(Q)words[command_start]}"
        if [[ "$candidate" == [A-Za-z_][A-Za-z0-9_]#=* ]]; then
            (( ++command_start ))
        elif _script_arg_hint_is_redirection "${words[command_start]}"; then
            (( command_start += 2 ))
        elif [[ "$candidate" == (sudo|doas|env|command|exec|nohup|nice|time|noglob|nocorrect) ]]; then
            (( ++command_start ))
            after_prefix=1
        elif (( after_prefix )) && [[ "$candidate" == -* ]]; then
            (( ++command_start ))
        else
            break
        fi
    done

    (( command_start <= ${#words} )) || return 0

    # Remove shell quoting from the command token.
    local cmd="${(Q)words[command_start]}"

    # Keep the loader's results out of the user's global reply variables.
    local REPLY
    local -a reply placeholders
    _script_arg_hint_read_usage "$cmd" || return 0
    placeholders=("${reply[@]}")

    # Count real arguments after the command, excluding redirection operators
    # and their targets wherever they occur in the simple command.
    local -i entered_args=0
    for (( i = command_start + 1; i <= ${#words}; ++i )); do
        if _script_arg_hint_is_redirection "${words[i]}"; then
            (( ++i ))
        else
            (( ++entered_args ))
        fi
    done

    # Show the placeholders that remain. For example, with the usage
    # "./run <testName> <numIterations> <outFile>" and the buffer
    # "./run pizza", show " <numIterations> <outFile>".
    (( entered_args < ${#placeholders} )) || return 0
    local hint=" ${(j: :)placeholders[entered_args + 1,-1]}"

    # Usage hints take priority over history suggestions for this command only.
    # Remove the autosuggestion's highlight before taking over shared display.
    if (( $+functions[_zsh_autosuggest_highlight_reset] )); then
        _zsh_autosuggest_highlight_reset
    fi
    POSTDISPLAY="$hint"
    _SCRIPT_ARG_HINT_LAST_TEXT="$hint"

    # Highlight only the non-editable ghost-text portion.
    local -i start=${#BUFFER}
    local -i end=$(( start + ${#POSTDISPLAY} ))

    _SCRIPT_ARG_HINT_LAST_HIGHLIGHT="$start $end $SCRIPT_ARG_HINT_STYLE"
    region_highlight+=("$_SCRIPT_ARG_HINT_LAST_HIGHLIGHT")

    return 0
}

# zsh-autosuggestions can redraw asynchronously, without running the normal
# pre-redraw hook. Its public widgets must refresh hints after their response,
# and must never mistake our documentation for an accept-able history value.
_script_arg_hint_autosuggest_widget() {
    _script_arg_hint_clear
    "_script_arg_hint_original${funcstack[1]}" "$@"
    local -i hint_widget_status=$?
    _script_arg_hint_update
    # Async suggestion responses need their own refresh; ordinary keystrokes
    # are redrawn by ZLE after the widget returns.
    if [[ ${funcstack[1]} == _zsh_autosuggest_widget_suggest ]]; then
        zle -R
    fi
    return $hint_widget_status
}

_script_arg_hint_setup_autosuggestions() {
    emulate -L zsh
    local action widget_function
    for action in modify suggest accept partial_accept execute clear; do
        widget_function="_zsh_autosuggest_widget_$action"
        (( $+functions[$widget_function] )) || continue
        # Function copies preserve the plugin's existing implementation and
        # avoid nested wrappers when .zshrc is sourced more than once.
        if [[ "$functions[$widget_function]" != "$functions[_script_arg_hint_autosuggest_widget]" ]]; then
            functions[_script_arg_hint_original${widget_function}]="$functions[$widget_function]"
            functions[$widget_function]="$functions[_script_arg_hint_autosuggest_widget]"
        fi
    done
}

# Register the updater with ZLE's redraw hook.
if [[ -o interactive ]]; then
    zmodload zsh/zle
    autoload -Uz add-zsh-hook add-zle-hook-widget
    _script_arg_hint_setup_autosuggestions
    add-zsh-hook precmd _script_arg_hint_setup_autosuggestions
    add-zle-hook-widget -d line-pre-redraw _script_arg_hint_update 2>/dev/null
    add-zle-hook-widget line-pre-redraw _script_arg_hint_update
    add-zle-hook-widget -d line-finish _script_arg_hint_clear 2>/dev/null
    add-zle-hook-widget line-finish _script_arg_hint_clear
fi
