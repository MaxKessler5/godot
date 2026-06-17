#!/bin/bash
# Run a project visually (requires xvfb).
# Usage: ./run.sh <project_dir> [-- extra godot args]
#   ./run.sh game_2d
#   ./run.sh game_2d -- --screenshot

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="$SCRIPT_DIR/godot"
PROJECT="${1:?Usage: ./run.sh <project_dir>}"
shift

if ! command -v xvfb-run &>/dev/null; then
    echo "ERROR: xvfb-run not found. Install: sudo apt install -y xvfb"
    exit 1
fi

xvfb-run -a "$GODOT" --path "$SCRIPT_DIR/$PROJECT" "$@" 2>&1
