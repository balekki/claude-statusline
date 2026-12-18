#!/bin/bash
# Live Terminal tab title for Claude Code.
# Working: a random animation (moon / equalizer / shooting star) with a running timer.
# Permission: blinking. Done: static "<icon> project · bitti 3m". Session start: project name.
input=$(cat)
event=$(jq -r '.hook_event_name // empty' <<<"$input")
ntype=$(jq -r '.notification_type // empty' <<<"$input")
proj=$(basename "$(jq -r '.cwd // empty' <<<"$input")")
ANIM=~/.claude/hooks/tab-anim.sh

# Nearest ancestor with a terminal: that is the claude process, and its tty is the tab.
p=$PPID; tty=""; owner=""
while [ -n "$p" ] && [ "$p" -gt 1 ]; do
  t=$(ps -o tty= -p "$p" 2>/dev/null | tr -d ' ')
  if [ -n "$t" ] && [ "$t" != "??" ]; then tty="/dev/$t"; owner=$p; break; fi
  p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
done
[ -w "$tty" ] || exit 0

S=~/.claude/hooks/.tabstate; mkdir -p "$S"; F="$S/$(basename "$tty")"
pid=""; style=""; start=""; mode=""
# Hooks can fire at the same time; take a per-tab lock so they run one after another.
L="$F.lock"; n=0
until mkdir "$L" 2>/dev/null; do
  n=$((n + 1)); [ "$n" -gt 40 ] && { rm -rf "$L"; continue; }; sleep 0.05
done
trap 'rmdir "$L" 2>/dev/null' EXIT
[ -f "$F" ] && . "$F"
save() { printf 'pid=%s\nstyle=%s\nstart=%s\nmode=%s\n' "$pid" "$style" "$start" "$mode" > "$F"; }
stop_anim() { pkill -f "tab-anim.sh $tty " 2>/dev/null; pid=""; }
run_anim() {
  nohup bash "$ANIM" "$tty" "$style" "$1" "$proj" "$start" "$owner" >/dev/null 2>&1 </dev/null &
  pid=$!; mode=$1; save
  sleep 0.05
}
title() { printf '\033]0;%s\007' "$1" > "$tty"; }

case "$event" in
  SessionStart)
    stop_anim; mode=idle; save; title "$proj" ;;
  UserPromptSubmit)
    stop_anim; styles=(moon eq star); style=${styles[$((RANDOM % 3))]}; start=$(date +%s); run_anim work ;;
  PostToolUse)
    [ "$mode" = perm ] || exit 0
    stop_anim; run_anim work ;;
  Notification)
    [ "$ntype" = "permission_prompt" ] || exit 0
    [ -z "$style" ] && style=moon; [ -z "$start" ] && start=$(date +%s)
    stop_anim; run_anim perm ;;
  Stop)
    stop_anim; mode=done; save
    el=$(( $(date +%s) - ${start:-$(date +%s)} ))
    if [ "$el" -ge 60 ]; then d="$((el/60))m"; else d="${el}s"; fi
    case "$style" in moon) ic="🌕";; eq) ic="▁▂▃▅▇";; star) ic="✨";; *) ic="✨";; esac
    title "$ic $proj · bitti $d" ;;
esac
exit 0
