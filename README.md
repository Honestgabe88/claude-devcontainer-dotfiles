# claude-devcontainer-dotfiles

Auto-installed into every VS Code dev container via the `dotfiles.repository`
user setting. Wires Claude Code hooks that play sounds on the Windows host:

- **Stop** (Claude finished a task) → soft chime
- **Notification / permission_prompt** (Claude needs approval) → gentle knock

The hooks `curl http://host.docker.internal:2718/play/...`, served by
`sound-server.ps1` running on the host (see the `gabriel_hooks` folder on the
host machine). No mounts, no audio packages, no per-project setup.

Files:

- `install.sh` — run by VS Code on container create; merges the hooks into the
  container's `~/.claude/settings.json` (idempotent).
- `claude-sound.sh` — the hook command; curl with wget/terminal-bell fallback.
