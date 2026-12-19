#!/usr/bin/env bash

# Add task functions here, before the dispatch code.
sample-1() {
    local arg
    printf 'sample-1 received %d argument(s)\n' "$#"
    for arg in "$@"; do
        printf '  %q\n' "$arg"
    done
}

# #######################################################################

if (( $# == 0 )); then
    printf 'Usage: bash %s <function-name> [args...]\n' "$0" >&2
    exit 2
fi

function_name=$1
shift

if ! declare -F -- "$function_name" >/dev/null; then
    printf 'Unknown function: %s\n' "$function_name" >&2
    exit 2
fi

"$function_name" "$@"
