#!/bin/bash
# Claude Code macOS notifications for Apple Terminal.
# Stop: notifies only when Terminal is not the frontmost app.
# Notification (permission_prompt): always notifies.
input=$(cat)
event=$(jq -r '.hook_event_name // empty' <<<"$input")
proj=$(basename "$(jq -r '.cwd // empty' <<<"$input")")

# Match the icons to this tab's current animation style (set by tab-title.sh).
style=""
p=$PPID
while [ -n "$p" ] && [ "$p" -gt 1 ]; do
  t=$(ps -o tty= -p "$p" 2>/dev/null | tr -d ' ')
  if [ -n "$t" ] && [ "$t" != "??" ]; then
    f=~/.claude/hooks/.tabstate/$t; [ -f "$f" ] && style=$(sed -n 's/^style=//p' "$f"); break
  fi
  p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
done
case "$style" in
  moon) done_ic="🌕"; perm_ic="🌘" ;;
  eq)   done_ic="▁▂▃▅▇"; perm_ic="▇▇▇▇" ;;
  star) done_ic="✨"; perm_ic="🟠" ;;
  *)    done_ic="✨"; perm_ic="🟠" ;;
esac

front=$(lsappinfo info -only bundleid "$(lsappinfo front)" 2>/dev/null | sed -n 's/.*bundleID="\(.*\)".*/\1/p')

case "$event" in
  Stop)
    [ "$front" = "com.apple.Terminal" ] && exit 0
    msg=$(jq -r '.last_assistant_message // "İş bitti."' <<<"$input" | tr '\n' ' ' | sed 's/[*`#]//g' | cut -c1-140)
    title="$done_ic Claude bitirdi · $proj"; sound="Glass" ;;
  Notification)
    msg=$(jq -r '.message // "Claude seni bekliyor."' <<<"$input")
    title="$perm_ic Claude izin istiyor · $proj"; sound="Ping" ;;
  *) exit 0 ;;
esac

APP=~/Applications/ClaudeNotify.app/Contents/MacOS/ClaudeNotify
if [ -x "$APP" ]; then
  "$APP" "$title" "$msg" "$sound" >/dev/null 2>&1
else
  osascript -e 'on run argv
  display notification (item 1 of argv) with title (item 2 of argv) sound name (item 3 of argv)
end run' -- "$msg" "$title" "$sound" >/dev/null 2>&1
fi
exit 0
