#!/bin/bash
# Animates a Terminal tab title. Runs in the background until killed, its owner process exits, or 3 hours pass.
# Usage: tab-anim.sh <tty> <style> <work|perm> <project> <start_epoch> <owner_pid>
tty=$1; style=$2; mode=$3; proj=$4; start=$5; owner=$6
case "$style" in
  moon)  W=(🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘); P=(🌘 🌑) ;;
  eq)    W=(▂▅▇▃ ▅▇▃▂ ▇▃▂▅ ▃▂▅▇ ▂▃▇▅ ▃▇▅▂); P=(▇▇▇▇ ▁▁▁▁) ;;
  star)  W=(); P=(🟠 ⚫️) ;;
esac
state=~/.claude/hooks/.tabstate/$(basename "$tty")
end=$(( $(date +%s) + 10800 )); i=0
while :; do
  now=$(date +%s)
  [ "$now" -gt "$end" ] && exit 0
  [ -n "$owner" ] && ! kill -0 "$owner" 2>/dev/null && exit 0
  # Only the animator recorded in the state file may draw; any stale one quits.
  [ "$i" -gt 0 ] && ! grep -qx "pid=$$" "$state" 2>/dev/null && exit 0
  el=$(( now - start )); t=$(printf '%d:%02d' $((el/60)) $((el%60)))
  if [ "$mode" = perm ]; then
    title="${P[$((i % 2))]} izin? · $proj"; delay=0.7
  elif [ "$style" = star ]; then
    n=${#proj}; k=$(( i % (n + 1) )); title="${proj:0:k}✦${proj:k} · $t"; delay=0.25
  else
    title="${W[$((i % ${#W[@]}))]} $proj · $t"; delay=0.4
  fi
  printf '\033]0;%s\007' "$title" > "$tty" 2>/dev/null || exit 0
  i=$((i + 1)); sleep "$delay"
done
