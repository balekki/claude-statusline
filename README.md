# claude-statusline

Bash status line for Claude Code (macOS).

```
Opus 5.5 │ project │ wt:name │ branch* │ 5m │ 72k/1.0M 18% │ +66 −0 │ $0.64 │ 5h 9% │ 7d 3% ↻Fri 00:00
```

Shows: model, project folder, git worktree, branch (+ `*` when dirty), session time,
context tokens (green/amber/red, `⚠ compact yakın` at 80%+), lines changed, session cost,
5-hour and 7-day rate limits with weekly reset time.

## Install

Requires `jq` and `git`.

```bash
cp statusline-command.sh ~/.claude/
chmod +x ~/.claude/statusline-command.sh
```

Add to `~/.claude/settings.json`:

```json
"statusLine": { "type": "command", "command": "bash ~/.claude/statusline-command.sh" }
```
