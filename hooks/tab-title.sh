#!/bin/bash
# Sets the Apple Terminal tab title from Claude Code hooks: "<icon> <project>".
# Hooks have no terminal of their own, so find the tty of the nearest ancestor that has one.
input=$(cat)
event=$(jq -r '.hook_event_name // empty' <<<"$input")
ntype=$(jq -r '.notification_type // empty' <<<"$input")
proj=$(basename "$(jq -r '.cwd // empty' <<<"$input")")

case "$event" in
  SessionStart)     icon="💤" ;;
  UserPromptSubmit) icon="⏳" ;;
  Stop)             icon="✦" ;;
  Notification)     [ "$ntype" = "permission_prompt" ] && icon="🔔" || exit 0 ;;
  *) exit 0 ;;
esac

p=$PPID; tty=""
while [ -n "$p" ] && [ "$p" -gt 1 ]; do
  t=$(ps -o tty= -p "$p" 2>/dev/null | tr -d ' ')
  if [ -n "$t" ] && [ "$t" != "??" ]; then tty="/dev/$t"; break; fi
  p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
done
[ -w "$tty" ] && printf '\033]0;%s %s\007' "$icon" "$proj" > "$tty"
exit 0
