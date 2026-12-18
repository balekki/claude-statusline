# claude-statusline

Claude Code setup for macOS Apple Terminal: status line, notifications, theme, spinner verbs.

**Live page: https://balekki.github.io/claude-statusline/**

```
Opus 5.5 │ project │ wt:name │ branch* │ 10m │ 72k/1.0M 18% │ +66 −0 │ $0.64 │ cache 38m │ PR #12 │ 5h 9% │ 7d 3% ↻Fri 00:00
```

## Status line (`statusline-command.sh`)

While Claude works, the tab animation also plays at the start of the line (moon / equalizer + timer, or ✦ running through the project name); it blinks `● izin bekliyor` while waiting for approval. Refreshes every second; one jq call per run and git info cached for 5 s.

Model, project folder, git worktree, branch (`*` when dirty), session time, context tokens
(green/amber/red, `⚠ compact yakın` at 80%+), lines changed, session cost, prompt cache
(minutes until it expires, or `cache soğuk ↻71k` when the next message must re-read context),
open PR for the branch (green approved / red changes requested), 5-hour and 7-day limits with weekly reset.

## Notifications (`hooks/notify.sh`)

- **Stop**: macOS notification + sound with the start of the answer, only when Terminal is not in front.
- **permission_prompt**: notification + sound whenever Claude waits for approval.

## Tab title (`hooks/tab-title.sh`)

Live tab title: while Claude works a random animation runs (🌑🌒🌓 moon cycle, ▂▅▇▃ equalizer, or ✦ shooting across the project name) with a running timer; it blinks while waiting for approval and settles on `🌕 / ▁▂▃▅▇ / ✨ project · bitti 3m` when done. `hooks/tab-demo.sh` plays all styles.
Claude Code's own title is turned off with `CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1`.

## Notification icon (`notifier/`)

Small `ClaudeNotify.app` (Swift, UserNotifications) so notifications show a custom icon instead of
Script Editor. Build with `notifier/build.sh` (installs to `~/Applications`). On first run allow notifications.

## Theme (`themes/dikyer.json`)

Dark theme in the same palette as the status line.

## Install

Requires `jq` and `git`.

```bash
cp statusline-command.sh ~/.claude/
mkdir -p ~/.claude/hooks ~/.claude/themes
cp hooks/notify.sh ~/.claude/hooks/
cp themes/dikyer.json ~/.claude/themes/
```

Merge `settings-snippet.json` into `~/.claude/settings.json`.

Apple Terminal cannot send Shift+Enter. For a newline use `Ctrl+J`, `\` + Enter, or run
`/terminal-setup` once and use `Option+Enter`.
