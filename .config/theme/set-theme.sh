#!/usr/bin/env bash
# Apply one theme key across ghostty, rex, claude code, tmux, nvim, tuicr, and vicinae
set -euo pipefail

THEME_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GHOSTTY_THEME_FILE="$HOME/.config/ghostty/theme.conf"
GHOSTTY_THEMES_DIR="/Applications/Ghostty.app/Contents/Resources/ghostty/themes"
CLAUDE_THEME_FILE="$HOME/.claude/themes/current.json"
TMUX_ACTIVE_FILE="$HOME/.config/tmux/theme-active.conf"
CURRENT_FILE="$THEME_DIR/current"
UKIYO_APPLY="$HOME/.config/tmux/plugins/tmux-ukiyo/scripts/ukiyo.sh"
FLAG_ICONS="$HOME/.config/tmux/scripts/window-flag-icons.sh"
TUICR_TEMPLATE="$HOME/.config/tuicr/config.toml.in"
TUICR_CONFIG="$HOME/.config/tuicr/config.toml"

# key|Label|ghostty theme name|mode|tuicr theme|value
# tuicr ships its own 23 themes, so this column names the closest bundled one rather
# than generating a local theme file. Six match exactly; the rest are nearest-match
# (tuicr has no kanagawa, rose-pine, dracula, or nightfox-family theme). To make one
# exact, drop a local theme file in ~/.config/tuicr/themes/<name>.toml and use its
# name here - see docs/CONFIG.md in agavra/tuicr for the required palette keys.
# mode=native -> value is the @ukiyo-theme string (tmux-ukiyo ships this family)
# mode=colors -> value is space-separated name=hex pairs for @ukiyo-color-*
# ponytail: selection uses each theme's "bright black" ANSI slot (distinct from bg_bar) so
# the active window/pane border is actually visible, not identical to inactive. Everforest's
# own bright-black (#a6b0a0) was too light to read, so its selection below is its real bg4
# surface tone instead - not sourced from ghostty like the rest of this file.
# highlight must NOT match selection: ukiyo draws the current window's flags as
# fg=highlight on bg=selection (scripts/ukiyo.sh window-status-current-format), so equal
# values render the zoom "Z" as invisible-but-space-taking. Hence highlight=accent here.
THEMES="
kanagawa-wave|Kanagawa Wave|Kanagawa Wave|native|tokyo-night-storm|kanagawa/wave
catppuccin-mocha|Catppuccin Mocha|Catppuccin Mocha|native|catppuccin-mocha|catppuccin/mocha
tokyonight-storm|Tokyo Night Storm|TokyoNight Storm|native|tokyo-night-storm|tokyonight/storm
rose-pine-moon|Rose Pine Moon|Rose Pine Moon|native|catppuccin-macchiato|rose-pine/moon
dracula|Dracula|Dracula|native|catppuccin-mocha|dracula/classic
gruvbox-dark|Gruvbox Dark|Gruvbox Dark|native|gruvbox-dark|gruvbox/dark
nord|Nord|Nord|native|nord-dark|nord/default
solarized-dark|Solarized Dark|iTerm2 Solarized Dark|native|solarized-dark|solarized/dark
onedark|OneDark|Atom One Dark|native|onedark|onedark/dark
everforest-dark-hard|Everforest Dark Hard|Everforest Dark Hard|colors|everforest-dark|text=#d3c6aa bg_bar=#2d353b bg_pane=#1e2326 highlight=#7fbbb3 selection=#495156 info=#83c092 accent=#7fbbb3 notice=#dbbc7f error=#e67e80 muted=#d699b6 alert=#dbbc7f
gruvbox-material-dark|Gruvbox Material Dark|Gruvbox Material Dark|colors|gruvbox-dark|text=#d4be98 bg_bar=#32302f bg_pane=#282828 highlight=#7daea3 selection=#7c6f64 info=#89b482 accent=#7daea3 notice=#d8a657 error=#ea6962 muted=#d3869b alert=#d8a657
nightfox|Nightfox|Nightfox|colors|tokyo-night-storm|text=#cdcecf bg_bar=#2b3b51 bg_pane=#192330 highlight=#719cd6 selection=#575860 info=#63cdcf accent=#719cd6 notice=#dbc074 error=#c94f6d muted=#9d79d6 alert=#dbc074
duskfox|Duskfox|Duskfox|colors|catppuccin-macchiato|text=#e0def4 bg_bar=#433c59 bg_pane=#232136 highlight=#569fba selection=#544d8a info=#9ccfd8 accent=#569fba notice=#f6c177 error=#eb6f92 muted=#c4a7e7 alert=#f6c177
nordfox|Nordfox|Nordfox|colors|nord-dark|text=#cdcecf bg_bar=#3e4a5b bg_pane=#2e3440 highlight=#81a1c1 selection=#53648d info=#88c0d0 accent=#81a1c1 notice=#ebcb8b error=#bf616a muted=#b48ead alert=#ebcb8b
carbonfox|Carbonfox|Carbonfox|colors|dark|text=#f2f4f8 bg_bar=#2a2a2a bg_pane=#161616 highlight=#78a9ff selection=#484848 info=#33b1ff accent=#78a9ff notice=#08bdba error=#ee5396 muted=#be95ff alert=#08bdba
terafox|Terafox|Terafox|colors|everforest-dark|text=#e6eaea bg_bar=#293e40 bg_pane=#152528 highlight=#5a93aa selection=#4e5157 info=#a1cdd8 accent=#5a93aa notice=#fda47f error=#e85c51 muted=#ad5c7c alert=#fda47f
"

usage() {
  echo "Usage: $(basename "$0") [--list] <theme-key>" >&2
  exit 1
}

if [ "${1:-}" = "--list" ]; then
  echo "$THEMES" | sed '/^$/d' | awk -F'|' '{print $1"\t"$2}'
  exit 0
fi

key="${1:-}"
[ -n "$key" ] || usage

line="$(echo "$THEMES" | awk -F'|' -v k="$key" '$1==k')"
[ -n "$line" ] || {
  echo "Unknown theme: $key (try --list)" >&2
  exit 1
}

IFS='|' read -r _ label ghostty_name mode tuicr_theme value <<<"$line"
semantic_names="text bg_bar bg_pane highlight selection info accent notice error muted alert"

# Ghostty has no CLI/signal reload, so simulate its own reload_config keybind
printf 'theme = %s\n' "$ghostty_name" >"$GHOSTTY_THEME_FILE"
osascript -e 'tell application "System Events" to keystroke "r" using {command down, option down}' 2>/dev/null || true

ghostty_theme="$GHOSTTY_THEMES_DIR/$ghostty_name"

# rex: import the same Ghostty theme into every connected Rex app. Import is idempotent
# (re-importing reuses the existing custom theme). Pinned to dark because every theme here
# is dark; on "system", a light macOS shows Rex's light theme under nvim's dark one.
if [ -f "$ghostty_theme" ] && command -v rex >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
  { rex --autostart=false client ls --json 2>/dev/null || true; } |
    jq -r '.clients[]? | select(.info.kind == "app" and .connection_state == "connected") | .client_id' 2>/dev/null |
    while read -r client; do
      rex --autostart=false -C "$client" do client.theme.import path="$ghostty_theme" >/dev/null 2>&1 || true
      rex --autostart=false -C "$client" do client.appearance.switch_mode mode=dark >/dev/null 2>&1 || true
    done
fi

# claude code: rewrite the one custom theme settings.json points at (custom:current).
# Claude watches ~/.claude/themes, so running sessions recolor without a restart.
# palette 8 for the border: Ghostty's selection-background equals the text color in some themes.
if [ -f "$ghostty_theme" ]; then
  ghostty_key() { awk -v k="$1" '$1 == k { print $3; exit }' "$ghostty_theme"; }
  ghostty_palette() { awk -v n="$1" '$1 == "palette" { split($3, a, "="); if (a[1] == n) { print a[2]; exit } }' "$ghostty_theme"; }
  mkdir -p "$(dirname "$CLAUDE_THEME_FILE")"
  tmp="$(mktemp "$CLAUDE_THEME_FILE.XXXXXX")"
  cat >"$tmp" <<EOF
{
  "name": "Dotfiles: $label",
  "base": "dark",
  "overrides": {
    "claude": "$(ghostty_palette 4)",
    "text": "$(ghostty_key foreground)",
    "error": "$(ghostty_palette 1)",
    "success": "$(ghostty_palette 2)",
    "warning": "$(ghostty_palette 3)",
    "promptBorder": "$(ghostty_palette 8)"
  }
}
EOF
  mv "$tmp" "$CLAUDE_THEME_FILE"
fi

# Persist to theme-active.conf too, so tmux picks the same theme back up after a server restart
{
  if [ "$mode" = "native" ]; then
    echo "set -g @ukiyo-theme \"$value\""
    for name in $semantic_names; do
      echo "set -gu @ukiyo-color-${name//_/-}"
    done
  else
    echo 'set -gu @ukiyo-theme'
    for pair in $value; do
      name="${pair%%=*}"
      hex="${pair#*=}"
      echo "set -g @ukiyo-color-${name//_/-} \"$hex\""
    done
  fi
} >"$TMUX_ACTIVE_FILE"

if tmux info >/dev/null 2>&1; then
  tmux source-file "$TMUX_ACTIVE_FILE"
  tmux run-shell "$UKIYO_APPLY"
  # ukiyo.sh just rewrote window-status-format, wiping the zoom glyph - put it back
  if [ -x "$FLAG_ICONS" ]; then
    "$FLAG_ICONS"
  fi
  tmux display-message "Theme: $label"
fi

# tuicr: regenerate config from the template with the theme line on top.
# Like nvim, running instances are not reloaded - tuicr reads config only at startup.
if [ -f "$TUICR_TEMPLATE" ]; then
  {
    printf 'theme = "%s"\n' "$tuicr_theme"
    cat "$TUICR_TEMPLATE"
  } >"$TUICR_CONFIG"
fi

# vicinae: theme ids are the keys above, see gen-vicinae-themes.sh. Best-effort -
# the CLI needs the server running, and a dead server must not abort the switch.
if command -v vicinae >/dev/null 2>&1; then
  vicinae theme set "$key" >/dev/null 2>&1 || true
fi

# nvim: state only, intentionally not reloaded live (see lua/plugins/theme.lua)
echo "$key" >"$CURRENT_FILE"
