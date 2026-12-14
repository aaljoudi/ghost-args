#!/bin/zsh
# Copyright (c) 2026 Abdulrahman Aljoudi (aaljoudi)
# SPDX-License-Identifier: MIT

emulate -L zsh
setopt errexit nounset pipefail

typeset test_dir=${0:A:h}
typeset project_dir=${test_dir:h}

source "$project_dir/script-arg-hints.zsh"

typeset -gi tests_run=0

fail() {
    print -u2 -r -- "FAIL: $1"
    return 1
}

assert_equal() {
    local expected=$1 actual=$2 description=$3
    (( ++tests_run ))
    [[ "$actual" == "$expected" ]] || fail "$description (expected ${(qqq)expected}, got ${(qqq)actual})"
}

update_for() {
    BUFFER=$1
    CURSOR=${#BUFFER}
    POSTDISPLAY=""
    region_highlight=()
    _SCRIPT_ARG_HINT_LAST_TEXT=""
    _SCRIPT_ARG_HINT_LAST_HIGHLIGHT=""
    _script_arg_hint_update
}

typeset script="$test_dir/fixtures/hint-script"
typeset spaced_script="$test_dir/fixtures/script with spaces"

update_for "$script"
assert_equal ' <first> <second> <third>' "$POSTDISPLAY" 'shows all arguments'
assert_equal "${#BUFFER} $(( ${#BUFFER} + ${#POSTDISPLAY} )) $SCRIPT_ARG_HINT_STYLE" \
    "$region_highlight[1]" 'highlights the ghost text'

update_for "$script alpha"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'advances after one argument'

update_for "$script \"alpha beta\""
assert_equal ' <second> <third>' "$POSTDISPLAY" 'counts a quoted value as one argument'

update_for "$script \"unfinished"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'tolerates an unfinished quote during editing'

update_for "\"$spaced_script\" value"
assert_equal ' <two>' "$POSTDISPLAY" 'supports a quoted executable path'

typeset old_path=$PATH
PATH="$test_dir/fixtures:$PATH"
rehash
update_for 'hint-script'
assert_equal ' <first> <second> <third>' "$POSTDISPLAY" 'resolves an executable through PATH'
PATH=$old_path
rehash

typeset old_home=$HOME
HOME="$test_dir/fixtures"
update_for '~/hint-script alpha'
assert_equal ' <second> <third>' "$POSTDISPLAY" 'resolves a path beneath home'
HOME=$old_home

update_for "true && $script alpha"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'uses the command after a boolean operator'

update_for "print x | $script"
assert_equal ' <first> <second> <third>' "$POSTDISPLAY" 'uses the command after a pipeline'

update_for "MODE=test $script alpha beta"
assert_equal ' <third>' "$POSTDISPLAY" 'skips leading environment assignments'

update_for "$script > output.log"
assert_equal ' <first> <second> <third>' "$POSTDISPLAY" 'does not count a redirection as an argument'

update_for "$script alpha 2> errors.log"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'ignores a file-descriptor redirection after an argument'

update_for "> output.log $script alpha"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'supports a redirection before the executable'

update_for "sudo $script alpha"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'skips a sudo prefix'

update_for "sudo -E env MODE=test nohup $script"
assert_equal ' <first> <second> <third>' "$POSTDISPLAY" 'skips stacked prefixes, their options, and assignments'

update_for "time $script alpha beta"
assert_equal ' <third>' "$POSTDISPLAY" 'skips a time prefix'

update_for "sudo"
assert_equal '' "$POSTDISPLAY" 'shows nothing for a prefix alone'

REPLY=user-value
reply=(user values)
update_for "$script"
assert_equal 'user-value|user values' "$REPLY|$reply" 'leaves global reply variables untouched'

BUFFER=$script
CURSOR=${#BUFFER}
POSTDISPLAY=' other-plugin'
region_highlight=('0 1 bold')
_SCRIPT_ARG_HINT_LAST_TEXT=""
_SCRIPT_ARG_HINT_LAST_HIGHLIGHT=""
_script_arg_hint_update
assert_equal ' <first> <second> <third>' "$POSTDISPLAY" 'usage hints take priority over another plugin display'
assert_equal '0 1 bold' "$region_highlight[1]" 'preserves unrelated highlights'

BUFFER='not-a-real-command-for-ghost-args'
CURSOR=${#BUFFER}
POSTDISPLAY=' other-plugin'
_SCRIPT_ARG_HINT_LAST_TEXT=''
_SCRIPT_ARG_HINT_LAST_HIGHLIGHT=''
_script_arg_hint_update
assert_equal ' other-plugin' "$POSTDISPLAY" 'preserves other suggestions for commands without usage hints'

update_for "$script"
typeset own_highlight=$_SCRIPT_ARG_HINT_LAST_HIGHLIGHT
region_highlight=('0 1 bold' "$own_highlight" '2 3 underline')
_script_arg_hint_clear
assert_equal '' "$POSTDISPLAY" 'clears owned ghost text'
assert_equal '0 1 bold|2 3 underline' "${(j:|:)region_highlight}" 'clears only the owned highlight'

update_for "$script alpha beta gamma"
assert_equal '' "$POSTDISPLAY" 'hides the hint when all arguments are present'

update_for "$script"
CURSOR=$(( ${#BUFFER} - 1 ))
_script_arg_hint_update
assert_equal '' "$POSTDISPLAY" 'hides the hint when the cursor is not at the end'

# Temporary fixtures cover untrusted input without touching the checkout.
typeset temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/ghost-args-unit.XXXXXXXX")
trap 'rm -rf "$temp_dir"' EXIT
cp "$script" "$temp_dir/hint-script"
chmod -x "$temp_dir/hint-script"
update_for "$temp_dir/hint-script"
assert_equal '' "$POSTDISPLAY" 'ignores non-executable files'
chmod +x "$temp_dir/hint-script"
printf '#!/bin/sh\n# ./hint-script <first> <second>\r\n' > "$temp_dir/hint-script"
update_for "$temp_dir/hint-script"
assert_equal ' <first> <second>' "$POSTDISPLAY" 'supports CRLF usage comments'
printf '#!/bin/sh\n# ./hint-script <first>\033[2J\n' > "$temp_dir/hint-script"
update_for "$temp_dir/hint-script"
assert_equal '' "$POSTDISPLAY" 'rejects terminal control characters in comments'
printf '#!/bin/sh\n# ./different-name <first>\n' > "$temp_dir/hint-script"
update_for "$temp_dir/hint-script"
assert_equal '' "$POSTDISPLAY" 'ignores usage for another command'
printf '#!/bin/sh\n# ./hint-script <only>' > "$temp_dir/hint-script"
update_for "$temp_dir/hint-script"
assert_equal ' <only>' "$POSTDISPLAY" 'supports a usage comment without a final newline'
{ printf '#!'; head -c 200000 /dev/zero | tr '\0' x; printf '\n# ./hint-script <late>\n' } > "$temp_dir/hint-script"
update_for "$temp_dir/hint-script"
assert_equal '' "$POSTDISPLAY" 'reads only a bounded prefix of large executables'
update_for "$script \$(touch $temp_dir/should-not-exist)"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'counts a substitution without executing it'
assert_equal 'no' "$([[ -e "$temp_dir/should-not-exist" ]] && print yes || print no)" 'never executes command substitutions'
update_for "$script ''"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'counts an empty quoted argument'
update_for "$script ';'"
assert_equal ' <second> <third>' "$POSTDISPLAY" 'quoted operators are arguments'
update_for "$script alpha "
assert_equal ' <second> <third>' "$POSTDISPLAY" 'trailing space does not add an argument'

check() {
    local output
    output=$(ghost-args-check "$@" 2>&1) && print -r -- "ok: $output" || print -r -- "$output"
}
assert_equal "ok: $script <first> <second> <third>" "$(check "$script")" 'check reports the hint'
assert_equal "ghost-args: $temp_dir/missing: $temp_dir/missing does not exist" \
    "$(check "$temp_dir/missing")" 'check reports a missing file'
printf '#!/bin/sh\n# ./hint-script <first>\n' > "$temp_dir/hint-script"
chmod -x "$temp_dir/hint-script"
assert_equal "ghost-args: $temp_dir/hint-script: $temp_dir/hint-script is not executable; run: chmod +x $temp_dir/hint-script" \
    "$(check "$temp_dir/hint-script")" 'check suggests chmod'
chmod +x "$temp_dir/hint-script"
printf '#!/bin/sh\necho hi\n' > "$temp_dir/hint-script"
assert_equal "ghost-args: $temp_dir/hint-script: line 2 is not a # usage comment" \
    "$(check "$temp_dir/hint-script")" 'check reports a missing usage comment'
printf '#!/bin/sh\n# usage notes\n' > "$temp_dir/hint-script"
assert_equal "ghost-args: $temp_dir/hint-script: line 2 needs a command name followed by <placeholders>, e.g. # ./hint-script <name>" \
    "$(check "$temp_dir/hint-script")" 'check reports missing placeholders'
printf '#!/bin/sh\n# ./other <first>\n' > "$temp_dir/hint-script"
assert_equal "ghost-args: $temp_dir/hint-script: line 2 documents ./other, not hint-script" \
    "$(check "$temp_dir/hint-script")" 'check reports a name mismatch'
assert_equal 'ghost-args: not-a-real-command-for-ghost-args: not an executable file on PATH' \
    "$(check not-a-real-command-for-ghost-args)" 'check reports an unknown command'

assert_equal 'yes' "$(zsh -fc 'source "$1/ghost-args.plugin.zsh" && (( $+functions[_script_arg_hint_update] )) && print yes' _ "$project_dir")" \
    'plugin-manager entry point loads the plugin'

print -r -- "PASS: $tests_run assertions"
