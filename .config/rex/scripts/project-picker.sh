#!/usr/bin/env bash
# fzf popup behind ctrl+s p. Projects live in rex/init.lua's `project` action;
# this lists them, then hands the choice back to that action to build or jump.

set -euo pipefail

choice=$(rex do project list=true |
    jq -r '.[] | "\(.name)\t\(if .running then "● running" else "" end)"' |
    fzf --margin 5% --color=bw --reverse --header "open project" \
        --delimiter '\t' --with-nth 1,2 | cut -f1) || exit 0
[[ -z $choice ]] && exit 0

rex do project name="$choice" >/dev/null
