#!/bin/bash
# Claude Code status line (refreshes every second):
# [anim] model │ project │ worktree │ branch │ time │ context │ lines │ cost │ cache │ PR │ 5h │ 7d
# While Claude works, the same animation as the tab title plays here (moon / equalizer / shooting star).

export LC_NUMERIC=C
input=$(cat)
[ -z "$input" ] && { echo ""; exit 0; }

e=$'\033'
C() { printf '%s[%sm%s%s[0m' "$e" "$1" "$2" "$e"; }
dim="38;5;240"; cyan="38;5;75"; red="38;5;203"; amber="38;5;215"
green="38;5;114"; violet="38;5;141"; magenta="38;5;176"; gold="38;5;180"; white="38;5;252"

heat() { if [ "$1" -ge 80 ]; then echo "$red"; elif [ "$1" -ge 50 ]; then echo "$amber"; else echo "$green"; fi; }
fmt_tokens() {
  if [ "$1" -ge 1000000 ]; then awk -v t="$1" 'BEGIN{printf "%.1fM", t/1000000}'
  else awk -v t="$1" 'BEGIN{printf "%dk", (t/1000)+0.5}'; fi
}

# One jq call for every field (the script runs every second).
IFS=$'\t' read -r model proj cwd dur_ms pct size used la lr cost cw seen exp rc prn prst r5 r7 r7reset <<<"$(jq -r '[
  (.model.display_name // .model.id // ""),
  (.workspace.project_dir // .cwd // ""),
  (.cwd // ""),
  (.cost.total_duration_ms // ""),
  (.context_window.used_percentage // ""),
  (.context_window.context_window_size // ""),
  ((.context_window.current_usage // {}) | ((.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0))),
  (.cost.total_lines_added // ""),
  (.cost.total_lines_removed // ""),
  (.cost.total_cost_usd // ""),
  (.prompt_cache.warm | tostring),
  (.prompt_cache.caching_observed | tostring),
  (.prompt_cache.expires_at // ""),
  (.prompt_cache.recache_tokens_if_cold // ""),
  (.pr.number // ""),
  (.pr.review_state // ""),
  (.rate_limits.five_hour.used_percentage // ""),
  (.rate_limits.seven_day.used_percentage // ""),
  (.rate_limits.seven_day.resets_at // "")
] | map(tostring | if . == "" then "-" else . end) | @tsv' <<<"$input")"
v() { [ "$1" = "-" ] && echo "" || echo "$1"; }
model=$(v "$model"); proj=$(v "$proj"); cwd=$(v "$cwd"); dur_ms=$(v "$dur_ms"); pct=$(v "$pct"); size=$(v "$size")
la=$(v "$la"); lr=$(v "$lr"); cost=$(v "$cost"); exp=$(v "$exp"); rc=$(v "$rc"); prn=$(v "$prn"); prst=$(v "$prst")
r5=$(v "$r5"); r7=$(v "$r7"); r7reset=$(v "$r7reset")
now=$(date +%s)
pname=$(basename "$proj")

# Animation state written by hooks/tab-title.sh for this terminal tab.
astyle=""; amode=""; astart=""
p=$PPID
while [ -n "$p" ] && [ "$p" -gt 1 ]; do
  t=$(ps -o tty= -p "$p" 2>/dev/null | tr -d ' ')
  if [ -n "$t" ] && [ "$t" != "??" ]; then
    f=~/.claude/hooks/.tabstate/$t
    if [ -f "$f" ]; then
      astyle=$(sed -n 's/^style=//p' "$f"); amode=$(sed -n 's/^mode=//p' "$f"); astart=$(sed -n 's/^start=//p' "$f")
    fi
    break
  fi
  p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
done

parts=()
anim=""
if [ "$amode" = work ] || [ "$amode" = perm ]; then
  el=$(( now - ${astart:-$now} )); timer=$(printf '%d:%02d' $((el/60)) $((el%60)))
  if [ "$amode" = perm ]; then
    if [ $((now % 2)) -eq 0 ]; then anim="$(C "$amber" "● izin bekliyor")"; else anim="$(C "$dim" "○ izin bekliyor")"; fi
  else
    case "$astyle" in
      moon) M=(🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘); anim="${M[$((now % 8))]} $(C "$violet" "$timer")" ;;
      eq)   Q=(▂▅▇▃ ▅▇▃▂ ▇▃▂▅ ▃▂▅▇ ▂▃▇▅ ▃▇▅▂); anim="$(C "$gold" "${Q[$((now % 6))]}") $(C "$violet" "$timer")" ;;
      star) anim="$(C "$violet" "$timer")" ;;
    esac
  fi
fi
[ -n "$anim" ] && parts+=("$anim")

# Model
[ -n "$model" ] && parts+=("$(C "$gold" "$model")")

# Project (a ✦ runs through the name while the shooting-star animation is on)
if [ -n "$pname" ]; then
  if [ "$amode" = work ] && [ "$astyle" = star ]; then
    n=${#pname}; k=$(( now % (n + 1) ))
    parts+=("$(C "$white" "${pname:0:k}")$(C "$gold" "✦")$(C "$white" "${pname:k}")")
  else
    parts+=("$(C "$white" "$pname")")
  fi
fi

# Git (cached for 5 s so it does not run every second)
if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  gc="${TMPDIR:-/tmp}/claude-sl-git-$(printf '%s' "$cwd" | md5 -q 2>/dev/null || cksum <<<"$cwd" | cut -d' ' -f1)"
  if [ ! -f "$gc" ] || [ $(( now - $(stat -f %m "$gc" 2>/dev/null || echo 0) )) -ge 5 ]; then
    branch=$(git -C "$cwd" rev-parse --abbrev-ref HEAD 2>/dev/null)
    wt=""; dirty=""
    if [ -n "$branch" ]; then
      gitdir=$(git -C "$cwd" rev-parse --git-dir 2>/dev/null)
      [[ "$gitdir" =~ /worktrees/([^/]+)/?$ ]] && wt="${BASH_REMATCH[1]}"
      [ -n "$(git -C "$cwd" status --porcelain 2>/dev/null | head -1)" ] && dirty=1
    fi
    printf '%s\t%s\t%s\n' "${branch:--}" "${wt:--}" "${dirty:--}" > "$gc"
  fi
  IFS=$'\t' read -r branch wt dirty < "$gc"
  [ "$wt" != "-" ] && parts+=("$(C "$dim" "wt:")$(C "$magenta" "$wt")")
  if [ "$branch" != "-" ]; then
    b="$(C "$cyan" "$branch")"; [ "$dirty" = 1 ] && b+="$(C "$red" "*")"; parts+=("$b")
  fi
fi

# Session elapsed time
if [ -n "$dur_ms" ]; then
  mins=$(( ${dur_ms%.*} / 60000 ))
  if [ "$mins" -ge 60 ]; then t=$(printf '%dh%02dm' $((mins/60)) $((mins%60))); else t="${mins}m"; fi
  parts+=("$(C "$violet" "$t")")
fi

# Context
if [ -n "$pct" ] && [ -n "$size" ] && [ "${size%.*}" -gt 0 ]; then
  p=${pct%.*}
  [ "${used:-0}" = "0" ] && used=$(awk -v p="$pct" -v s="$size" 'BEGIN{printf "%d", p/100*s+0.5}')
  ctx="$(C "$(heat "$p")" "$(fmt_tokens "$used")/$(fmt_tokens "${size%.*}") ${p}%")"
  [ "$p" -ge 80 ] && ctx+=" $(C "$red" "⚠ compact yakın")"
  parts+=("$ctx")
fi

# Lines changed
if [ -n "$la$lr" ] && [ "${la:-0}${lr:-0}" != "00" ]; then
  parts+=("$(C "$green" "+${la:-0}") $(C "$red" "−${lr:-0}")")
fi

# Cost
[ -n "$cost" ] && parts+=("$(C "$gold" "$(awk -v c="$cost" 'BEGIN{printf "$%.2f", c}')")")

# Prompt cache
if [ "$cw" = "true" ] && [ -n "$exp" ]; then
  left=$(( (${exp%.*} - now) / 60 )); [ "$left" -lt 0 ] && left=0
  col=$green; [ "$left" -le 10 ] && col=$amber
  parts+=("$(C "$dim" "cache ")$(C "$col" "${left}m")")
elif [ "$cw" = "false" ] && [ "$seen" = "true" ]; then
  seg="$(C "$red" "cache soğuk")"; [ -n "$rc" ] && seg+="$(C "$dim" " ↻$(fmt_tokens "${rc%.*}")")"
  parts+=("$seg")
fi

# Pull request
if [ -n "$prn" ]; then
  col=$cyan; case "$prst" in approved) col=$green;; changes_requested) col=$red;; esac
  parts+=("$(C "$col" "PR #$prn")")
fi

# Rate limits
[ -n "$r5" ] && { r=${r5%.*}; parts+=("$(C "$dim" "5h ")$(C "$(heat "$r")" "${r}%")"); }
if [ -n "$r7" ]; then
  w=${r7%.*}; seg="$(C "$dim" "7d ")$(C "$(heat "$w")" "${w}%")"
  [ -n "$r7reset" ] && seg+="$(C "$dim" " ↻$(LC_TIME=tr_TR.UTF-8 date -r "${r7reset%.*}" '+%a %H:%M' 2>/dev/null)")"
  parts+=("$seg")
fi

sep="$(C "$dim" "  │  ")"
out=""; for i in "${!parts[@]}"; do [ "$i" -gt 0 ] && out+="$sep"; out+="${parts[$i]}"; done
printf '%s\n' "$out"
