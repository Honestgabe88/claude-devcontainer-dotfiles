#!/bin/sh
# Claude Code hook: ask the sound server on the Windows host to play a sound.
# Usage: claude-sound.sh complete|permission
# Falls back to the terminal bell if the server is unreachable.
# Always exits 0 so a sound failure never blocks Claude.

URL="http://host.docker.internal:2718/play/$1"

if command -v curl >/dev/null 2>&1; then
  curl -fsS -m 3 "$URL" >/dev/null 2>&1 && exit 0
elif command -v wget >/dev/null 2>&1; then
  wget -q -T 3 -O /dev/null "$URL" >/dev/null 2>&1 && exit 0
fi

printf '\a' > /dev/tty 2>/dev/null || printf '\a'
exit 0
