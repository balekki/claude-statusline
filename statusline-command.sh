#!/bin/bash
# Claude Code status line:
# model │ project │ worktree │ branch │ session time │ context │ lines │ cost │ 5h │ 7d

export LC_NUMERIC=C
input=$(cat)
[ -z "$input" ] && { echo ""; exit 0; }

e=$'\033'
C() { printf '%s[%sm%s%s[0m' "$e" "$1" "$2" "$e"; }

dim="38;5;240"; cyan="38;5;75"; red="38;5;203"; amber="38;5;215"
green="38;5;114"; violet="38;5;141"; magenta="38;5;176"; gold="38;5;180"
white="38;5;252"

heat() { if [ "$1" -ge 80 ]; then echo "$red"; elif [ "$1" -ge 50 ]; then echo "$amber"; else echo "$green"; fi; }
fmt_tokens() {
  if [ "$1" -ge 1000000 ]; then awk -v t="$1" 'BEGIN{printf "%.1fM", t/1000000}'
  else awk -v t="$1" 'BEGIN{printf "%dk", (t/1000)+0.5}'; fi
}

get() { jq -r "$1 // empty" <<<"$input"; }

parts=()

# Model
model=$(get '.model.display_name'); [ -z "$model" ] && model=$(get '.model.id')
[ -n "$model" ] && parts+=("$(C "$gold" "$model")")

# Project folder name
proj=$(get '.workspace.project_dir'); [ -z "$proj" ] && proj=$(get '.cwd')
[ -n "$proj" ] && parts+=("$(C "$white" "$(basename "$proj")")")

# Git
cwd=$(get '.cwd')
if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  branch=$(git -C "$cwd" rev-parse --abbrev-ref HEAD 2>/dev/null)
  if [ -n "$branch" ]; then
    gitdir=$(git -C "$cwd" rev-parse --git-dir 2>/dev/null)
    if [[ "$gitdir" =~ /worktrees/([^/]+)/?$ ]]; then
      parts+=("$(C "$dim" "wt:")$(C "$magenta" "${BASH_REMATCH[1]}")")
    fi
    b="$(C "$cyan" "$branch")"
    [ -n "$(git -C "$cwd" status --porcelain 2>/dev/null | head -1)" ] && b+="$(C "$red" "*")"
    parts+=("$b")
  fi
fi

# Session elapsed time
ms=$(get '.cost.total_duration_ms')
if [ -n "$ms" ]; then
  mins=$(( ${ms%.*} / 60000 ))
  if [ "$mins" -ge 60 ]; then t=$(printf '%dh%02dm' $((mins/60)) $((mins%60))); else t="${mins}m"; fi
  parts+=("$(C "$violet" "$t")")
fi

# Context usage: real tokens in context, colour + warning from used_percentage
pct=$(get '.context_window.used_percentage'); size=$(get '.context_window.context_window_size')
if [ -n "$pct" ] && [ -n "$size" ] && [ "${size%.*}" -gt 0 ]; then
  p=${pct%.*}
  used=$(jq -r '.context_window.current_usage | ((.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0))' <<<"$input" 2>/dev/null)
  [ -z "$used" ] || [ "$used" = "0" ] && used=$(awk -v p="$pct" -v s="$size" 'BEGIN{printf "%d", p/100*s+0.5}')
  ctx="$(C "$(heat "$p")" "$(fmt_tokens "$used")/$(fmt_tokens "${size%.*}") ${p}%")"
  [ "$p" -ge 80 ] && ctx+=" $(C "$red" "⚠ compact yakın")"
  parts+=("$ctx")
fi

# Lines changed this session
la=$(get '.cost.total_lines_added'); lr=$(get '.cost.total_lines_removed')
if [ -n "$la$lr" ] && [ "${la:-0}${lr:-0}" != "00" ]; then
  parts+=("$(C "$green" "+${la:-0}") $(C "$red" "−${lr:-0}")")
fi

# Session cost
cost=$(get '.cost.total_cost_usd')
[ -n "$cost" ] && parts+=("$(C "$gold" "$(awk -v c="$cost" 'BEGIN{printf "$%.2f", c}')")")

# Prompt cache: warm -> minutes until it expires, cold -> tokens the next message must re-read
cw=$(jq -r '.prompt_cache.warm | tostring' <<<"$input"); seen=$(get '.prompt_cache.caching_observed')
if [ "$cw" = "true" ]; then
  exp=$(get '.prompt_cache.expires_at')
  if [ -n "$exp" ]; then
    left=$(( (${exp%.*} - $(date +%s)) / 60 )); [ "$left" -lt 0 ] && left=0
    col=$green; [ "$left" -le 10 ] && col=$amber
    parts+=("$(C "$dim" "cache ")$(C "$col" "${left}m")")
  fi
elif [ "$cw" = "false" ] && [ "$seen" = "true" ]; then
  rc=$(get '.prompt_cache.recache_tokens_if_cold')
  seg="$(C "$red" "cache soğuk")"
  [ -n "$rc" ] && seg+="$(C "$dim" " ↻$(fmt_tokens "${rc%.*}")")"
  parts+=("$seg")
fi

# Open pull request for this branch
prn=$(get '.pr.number')
if [ -n "$prn" ]; then
  st=$(get '.pr.review_state'); col=$cyan
  case "$st" in approved) col=$green;; changes_requested) col=$red;; esac
  parts+=("$(C "$col" "PR #$prn")")
fi

# Rate limits
r=$(get '.rate_limits.five_hour.used_percentage')
if [ -n "$r" ]; then r=${r%.*}; parts+=("$(C "$dim" "5h ")$(C "$(heat "$r")" "${r}%")"); fi
w=$(get '.rate_limits.seven_day.used_percentage')
if [ -n "$w" ]; then
  w=${w%.*}; seg="$(C "$dim" "7d ")$(C "$(heat "$w")" "${w}%")"
  wr=$(get '.rate_limits.seven_day.resets_at')
  [ -n "$wr" ] && seg+="$(C "$dim" " ↻$(LC_TIME=tr_TR.UTF-8 date -r "${wr%.*}" '+%a %H:%M' 2>/dev/null)")"
  parts+=("$seg")
fi

sep="$(C "$dim" "  │  ")"
out=""; for i in "${!parts[@]}"; do [ "$i" -gt 0 ] && out+="$sep"; out+="${parts[$i]}"; done
printf '%s\n' "$out"
