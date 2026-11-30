#!/usr/bin/env bash
#
# Claude Code statusline — minimal colored-text style.
#
# SAFETY: reads only the JSON Claude Code sends on stdin plus the LOCAL git
# branch (via `git branch --show-current`, a read-only local query). No network
# access, no curl/wget, no eval of external input. All jq lookups use `// empty`
# so missing fields degrade to blank rather than erroring.

input=$(cat)

# ── Parse JSON ───────────────────────────────────────────────────────────────
cwd=$(echo "$input"        | jq -r '.workspace.current_dir // .cwd // empty')
model=$(echo "$input"      | jq -r '.model.display_name // empty')
repo_owner=$(echo "$input" | jq -r '.workspace.repo.owner // empty')
repo_name=$(echo "$input"  | jq -r '.workspace.repo.name // empty')
wt_name=$(echo "$input"    | jq -r '.worktree.name // .workspace.git_worktree // empty')
effort=$(echo "$input"     | jq -r '.effort.level // empty')
rl_5h=$(echo "$input"      | jq -r '.rate_limits.five_hour.used_percentage // empty')
rl_7d=$(echo "$input"      | jq -r '.rate_limits.seven_day.used_percentage // empty')
rl_5h_reset=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
rl_7d_reset=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')
ctx_pct=$(echo "$input"    | jq -r '.context_window.used_percentage // empty')
ctx_used=$(echo "$input"   | jq -r '.context_window.total_input_tokens // empty')
ctx_size=$(echo "$input"   | jq -r '.context_window.context_window_size // empty')
vim_mode=$(echo "$input"   | jq -r '.vim.mode // empty')
pr_num=$(echo "$input"     | jq -r '.pr.number // empty')
pr_state=$(echo "$input"   | jq -r '.pr.review_state // empty')
transcript=$(echo "$input" | jq -r '.transcript_path // empty')

# ── Color helpers (foreground only — no background blocks) ────────────────────
reset="\033[0m"
bold="\033[1m"
fg() { printf "\033[38;5;%sm" "$1"; }

SEP=" $(fg 240)·${reset} "   # dim dot separator

# ── Icons (Nerd Font) ─────────────────────────────────────────────────────────
I_WORKTREE=""   # repo-forked
I_REPO=""       # repo
I_BRANCH=""     # git branch
I_MODEL="󰚩"       # robot
I_EFFORT=""     # gauge / speedometer
I_QUOTA=""      # clock (time-window quota)
I_CTX=""        # graph

# ── Branch name (worktree name if present, else local git branch) ─────────────
branch=""
if [ -n "$wt_name" ]; then
  branch="$wt_name"
elif [ -n "$cwd" ]; then
  branch=$(git -C "$cwd" branch --show-current 2>/dev/null)
fi

# ── Build segments ────────────────────────────────────────────────────────────
parts=()

# 1. Vim mode (leftmost, only when active)
if [ -n "$vim_mode" ]; then
  case "$vim_mode" in
    NORMAL)  parts+=("$(fg 179)${bold}N${reset}") ;;
    INSERT)  parts+=("$(fg 71)${bold}I${reset}")  ;;
    VISUAL*) parts+=("$(fg 135)${bold}V${reset}") ;;
    *)       parts+=("$(fg 240)${bold}${vim_mode:0:1}${reset}") ;;
  esac
fi

# 2. Worktree indicator (only when in a worktree)
if [ -n "$wt_name" ]; then
  parts+=("$(fg 175)${I_WORKTREE} worktree${reset}")
fi

# 3. Repo  owner/name
if [ -n "$repo_owner" ] && [ -n "$repo_name" ]; then
  parts+=("$(fg 71)${I_REPO} ${repo_owner}/${repo_name}${reset}")
fi

# 4. Branch / worktree name
if [ -n "$branch" ]; then
  parts+=("$(fg 110)${I_BRANCH} ${branch}${reset}")
fi

# 5. PR badge (only when a PR exists)
if [ -n "$pr_num" ]; then
  case "$pr_state" in
    approved)          pr_color=71  ;;
    changes_requested) pr_color=167 ;;
    draft)             pr_color=240 ;;
    *)                 pr_color=75  ;;
  esac
  parts+=("$(fg "$pr_color") #${pr_num}${reset}")
fi

# 6. Model (Claude prefix stripped for brevity)
if [ -n "$model" ]; then
  short=$(echo "$model" | sed 's/Claude //;s/ ([^)]*)//g')
  parts+=("$(fg 141)${I_MODEL} ${short}${reset}")
fi

# 7. Effort level (color by intensity)
if [ -n "$effort" ]; then
  case "$effort" in
    low)    eff_color=109 ;;
    medium) eff_color=73  ;;
    high)   eff_color=179 ;;
    xhigh)  eff_color=172 ;;
    max)    eff_color=167 ;;
    *)      eff_color=245 ;;
  esac
  parts+=("$(fg "$eff_color")${I_EFFORT} ${effort}${reset}")
fi

# 7b. Running subagents with their own models. Claude Code always sends the
#     parent's model (even while viewing a subagent) and doesn't say which agent
#     is in view, so read the subagent transcripts next to the session's.
#     An agent counts as running until its last turn ends with end_turn; the
#     10-minute mtime cap drops agents that were killed mid-turn.
model_label() {
  echo "$1" | sed -E 's/^claude-([a-z]+)-([0-9]+)-([0-9]+).*/\1 \2.\3/' \
    | awk '{ print toupper(substr($0,1,1)) substr($0,2) }'
}
if [ -n "$transcript" ] && [ -d "${transcript%.jsonl}/subagents" ]; then
  now=$(date +%s)
  running=""
  for f in "${transcript%.jsonl}"/subagents/agent-*.jsonl; do
    [ -f "$f" ] || continue
    mtime=$(stat -f %m "$f" 2>/dev/null || stat -c %Y "$f" 2>/dev/null)
    [ -n "$mtime" ] && [ $(( now - mtime )) -le 600 ] || continue
    last=$(tail -n 50 "$f" | jq -rR 'fromjson? | select(.type == "assistant")
      | "\(.message.stop_reason // "")\t\(.message.model // "")"' 2>/dev/null | tail -n 1)
    [ "${last%%	*}" = "end_turn" ] && continue
    meta="${f%.jsonl}.meta.json"
    a_type=$(jq -r '.agentType // empty' "$meta" 2>/dev/null)
    a_model=$(jq -r '.model // empty' "$meta" 2>/dev/null)
    [ -n "$a_model" ] || a_model="${last#*	}"
    running="${running}${a_type:-agent} $(model_label "$a_model")"$'\n'
  done
  if [ -n "$running" ]; then
    sub_seg=$(printf "%s" "$running" | sort | uniq -c | sort -rn | awk '
      NR <= 3 { s = s (NR > 1 ? ", " : "") $2 " " $3 " " $4 ($1 > 1 ? " ×" $1 : "") }
      NR > 3  { extra += $1 }
      END     { if (extra) s = s " +" extra; print s }')
    parts+=("$(fg 183)⤷ ${sub_seg}${reset}")
  fi
fi

# 8. Quota usage — 5h / 7d rate limit, when available.
#    color: green < 50 < orange < 80 < red
color_pct() {
  local p="$1"
  if   [ "$p" -ge 80 ]; then echo 167
  elif [ "$p" -ge 50 ]; then echo 172
  else                       echo 71
  fi
}
# Time left until a window resets (epoch seconds) → " ↻2h13m", dimmed.
fmt_reset() {
  local left=$(( ${1%.*} - $(date +%s) ))
  [ "$left" -gt 0 ] || return 0
  local d=$(( left / 86400 )) h=$(( left % 86400 / 3600 )) m=$(( left % 3600 / 60 )) t
  if   [ "$d" -gt 0 ]; then t="${d}d${h}h"
  elif [ "$h" -gt 0 ]; then t="${h}h${m}m"
  else                      t="${m}m"
  fi
  printf " %s↻ %s%s" "$(fg 245)" "$t" "$reset"
}
if [ -n "$rl_5h" ]; then
  p5=$(printf "%.0f" "$rl_5h")
  quota_seg="$(fg "$(color_pct "$p5")")${I_QUOTA} 5h ${p5}%${reset}"
  [ -n "$rl_5h_reset" ] && quota_seg="${quota_seg}$(fmt_reset "$rl_5h_reset")"
  if [ -n "$rl_7d" ]; then
    p7=$(printf "%.0f" "$rl_7d")
    quota_seg="${quota_seg} $(fg 240)/${reset} $(fg "$(color_pct "$p7")")7d ${p7}%${reset}"
    [ -n "$rl_7d_reset" ] && quota_seg="${quota_seg}$(fmt_reset "$rl_7d_reset")"
  fi
  parts+=("$quota_seg")
fi

# 9. Context window usage — tokens consumed vs. the current model's limit.
fmt_tokens() {
  awk -v n="$1" 'BEGIN { if (n >= 1000) printf "%.1fk", n/1000; else printf "%d", n }'
}
if [ -n "$ctx_used" ] && [ -n "$ctx_size" ] && [ "$ctx_size" -gt 0 ]; then
  ctx_used_fmt=$(fmt_tokens "$ctx_used")
  ctx_size_fmt=$(fmt_tokens "$ctx_size")
  ctx_pct2=$(( ctx_used * 100 / ctx_size ))
  parts+=("$(fg "$(color_pct "$ctx_pct2")")${I_CTX} ${ctx_used_fmt}/${ctx_size_fmt} (${ctx_pct2}%)${reset}")
elif [ -n "$ctx_pct" ]; then
  pc=$(printf "%.0f" "$ctx_pct")
  parts+=("$(fg "$(color_pct "$pc")")${I_CTX} ${pc}%${reset}")
fi

# ── Join with separator ───────────────────────────────────────────────────────
out=""
for i in "${!parts[@]}"; do
  [ "$i" -gt 0 ] && out="${out}${SEP}"
  out="${out}${parts[$i]}"
done

printf "%b" "$out"
