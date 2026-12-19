#!/usr/bin/env bash
# Fuzzy-pick a theme and apply it everywhere set-theme.sh reaches (tmux prefix C-t, Rex ctrl+s ctrl+t)
set -euo pipefail

selected=$(
  ~/.config/theme/set-theme.sh --list |
    fzf --reverse --header 'select a theme' --with-nth=2 --delimiter='\t' |
    cut -f1
)

[ -n "$selected" ] && ~/.config/theme/set-theme.sh "$selected"
