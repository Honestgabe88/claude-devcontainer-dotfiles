#!/bin/sh
# Dev container dotfiles installer (run automatically by VS Code on container
# creation via the "dotfiles.installCommand" user setting).
#
# Wires Claude Code sound hooks into the container's ~/.claude/settings.json:
#   Stop                              -> play "task complete" sound
#   Notification (permission_prompt)  -> play "permission needed" sound
# Sounds actually play on the Windows host: the hook scripts curl a tiny
# sound server at http://host.docker.internal:2718 (see gabriel_hooks repo).
#
# Idempotent, and never fails container creation: always exits 0.

set -u

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

SETTINGS_DIR="$HOME/.claude"
SETTINGS="$SETTINGS_DIR/settings.json"
mkdir -p "$SETTINGS_DIR"
[ -f "$SETTINGS" ] || printf '{}\n' > "$SETTINGS"

export CLAUDE_SETTINGS_FILE="$SETTINGS"
export CLAUDE_DOTFILES_DIR="$DOTFILES_DIR"

if command -v python3 >/dev/null 2>&1; then
  python3 <<'PYEOF'
import json, os

path = os.environ["CLAUDE_SETTINGS_FILE"]
dotfiles = os.environ["CLAUDE_DOTFILES_DIR"]

with open(path) as f:
    settings = json.load(f)

hooks = settings.setdefault("hooks", {})

def ensure(event, matcher, command):
    entries = hooks.setdefault(event, [])
    for entry in entries:
        for h in entry.get("hooks", []):
            if "claude-sound" in h.get("command", ""):
                h["command"] = command  # refresh path on reinstall
                return
    entry = {"hooks": [{"type": "command", "command": command}]}
    if matcher is not None:
        entry["matcher"] = matcher
    entries.append(entry)

ensure("Stop", None, f"sh {dotfiles}/claude-sound.sh complete")
ensure("Notification", "permission_prompt", f"sh {dotfiles}/claude-sound.sh permission")

with open(path, "w") as f:
    json.dump(settings, f, indent=2)
    f.write("\n")
print("claude sound hooks installed")
PYEOF
elif command -v node >/dev/null 2>&1; then
  node <<'JSEOF'
const fs = require("fs");
const path = process.env.CLAUDE_SETTINGS_FILE;
const dotfiles = process.env.CLAUDE_DOTFILES_DIR;

const settings = JSON.parse(fs.readFileSync(path, "utf8"));
settings.hooks = settings.hooks || {};

function ensure(event, matcher, command) {
  const entries = (settings.hooks[event] = settings.hooks[event] || []);
  for (const entry of entries)
    for (const h of entry.hooks || [])
      if ((h.command || "").includes("claude-sound")) {
        h.command = command; // refresh path on reinstall
        return;
      }
  const entry = { hooks: [{ type: "command", command }] };
  if (matcher !== null) entry.matcher = matcher;
  entries.push(entry);
}

ensure("Stop", null, `sh ${dotfiles}/claude-sound.sh complete`);
ensure("Notification", "permission_prompt", `sh ${dotfiles}/claude-sound.sh permission`);

fs.writeFileSync(path, JSON.stringify(settings, null, 2) + "\n");
console.log("claude sound hooks installed");
JSEOF
else
  echo "claude sound hooks: neither python3 nor node found; hooks NOT installed" >&2
fi

exit 0
