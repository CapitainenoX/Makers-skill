#!/usr/bin/env bash
# Install the Maker skills into Claude Code or Google Antigravity.
#   ./install.sh                        -> ~/.claude/skills          (Claude Code, everywhere)
#   ./install.sh --project              -> ./.claude/skills          (Claude Code, this repo only)
#   ./install.sh --antigravity          -> ~/.gemini/config/skills   (Antigravity, all workspaces)
#   ./install.sh --antigravity --project -> ./.agents/skills         (Antigravity, this workspace)
#   ./install.sh --link     -> symlink instead of copy (for developing the skills)
#   ./install.sh --yes      -> replace existing skills without asking (for agents / scripts)
set -euo pipefail

SRC="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/skills"
TARGET=claude
SCOPE=global
MODE=copy
YES=0

for arg in "$@"; do
  case "$arg" in
    --project)     SCOPE=project ;;
    --antigravity) TARGET=antigravity ;;
    --link)        MODE=link ;;
    --yes|-y)      YES=1 ;;
    -h|--help)     sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

case "$TARGET/$SCOPE" in
  claude/global)       DEST="$HOME/.claude/skills" ;;
  claude/project)      DEST="$PWD/.claude/skills" ;;
  antigravity/global)  DEST="$HOME/.gemini/config/skills" ;;
  antigravity/project) DEST="$PWD/.agents/skills" ;;
esac

[ -d "$SRC" ] || { echo "error: $SRC not found — run this from the repo" >&2; exit 1; }
mkdir -p "$DEST"

for skill in "$SRC"/*/; do
  name="$(basename "$skill")"
  target="$DEST/$name"
  if [ -e "$target" ] || [ -L "$target" ]; then
    if [ "$YES" = 1 ]; then reply=y; else
      printf 'replace existing %s ? [y/N] ' "$target"
      read -r reply < /dev/tty || reply=n
    fi
    case "$reply" in [yY]*) rm -rf "$target" ;; *) echo "  skipped $name"; continue ;; esac
  fi
  if [ "$MODE" = link ]; then ln -s "${skill%/}" "$target"; else cp -R "${skill%/}" "$target"; fi
  echo "  installed $name"
done

chmod +x "$DEST/maker/toolbelt/mk" "$DEST/maker/toolbelt/doctor.sh" 2>/dev/null || true

cat <<MSG

Installed to $DEST

Next:
  1. Check the host:   bash "$DEST/maker/toolbelt/doctor.sh"
  2. Required:         ffmpeg (with libass)
     Strongly advised: yt-dlp
     Optional:         whisper, rembg, edge-tts/kokoro/piper, node (Remotion)
  3. In Claude Code or Antigravity:  "make me a short about <topic>"  or  /maker

MSG
