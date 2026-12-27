# Coding-agent live activity

Shows Claude Code / Codex status in the notch: **Working · tool name**, **Approve?** (orange, high priority) when a permission prompt is waiting, **Done** (green) at the end of a turn. Same idea as claude-island / Vibe Island, built on Atoll's existing extension RPC (`ws://127.0.0.1:9020`), so the app needs no changes.

Requirements: Atoll running, Settings ▸ Extensions ▸ third-party extensions **on**. Python 3.9+, stdlib only.

## Claude Code (`~/.claude/settings.json`)

```json
{
  "hooks": {
    "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "python3 /ABS/PATH/tools/agent-activity/atoll_agent_hook.py claude" }] }],
    "PreToolUse":       [{ "hooks": [{ "type": "command", "command": "python3 /ABS/PATH/tools/agent-activity/atoll_agent_hook.py claude" }] }],
    "Notification":     [{ "hooks": [{ "type": "command", "command": "python3 /ABS/PATH/tools/agent-activity/atoll_agent_hook.py claude" }] }],
    "Stop":             [{ "hooks": [{ "type": "command", "command": "python3 /ABS/PATH/tools/agent-activity/atoll_agent_hook.py claude" }] }],
    "SessionEnd":       [{ "hooks": [{ "type": "command", "command": "python3 /ABS/PATH/tools/agent-activity/atoll_agent_hook.py claude" }] }]
  }
}
```

## Codex (`~/.codex/config.toml`)

```toml
notify = ["python3", "/ABS/PATH/tools/agent-activity/atoll_agent_hook.py", "codex"]
```

## Behaviour

- One activity per session (`claude-<session id prefix>`), updated in place.
- Only the project folder's basename is sent, never the full path or prompt text.
- 1 s timeout. If Atoll is off or refuses, the script logs one line to stderr and exits 0, so it never blocks the agent.

Tests: `cd tools/agent-activity && python3 -m unittest`
