#!/bin/bash
# Run integration tests headlessly. Tests must exit with 0/1.
# Usage: ./test.sh [project]   — omit to run all projects
#   ./test.sh game_text
#   ./test.sh game_2d
#   ./test.sh

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="$SCRIPT_DIR/godot"

_run_tests() {
    local project="$1"
    local scene="$2"
    local project_dir="$SCRIPT_DIR/$project"

    echo ""
    echo ">>> $project: importing..."
    "$GODOT" --headless --path "$project_dir" --import 2>&1 | grep -E "DONE|ERROR" || true

    echo ">>> $project: running tests..."
    "$GODOT" --headless --path "$project_dir" "$scene" 2>&1
    return $?
}

PROJECTS=(
    "game_text res://tests/integration/test_startup.tscn"
    "game_2d   res://tests/integration/test_startup.tscn"
)

FILTER="${1:-}"
OVERALL=0

for entry in "${PROJECTS[@]}"; do
    read -r proj scene <<< "$entry"
    [[ -n "$FILTER" && "$proj" != "$FILTER" ]] && continue
    _run_tests "$proj" "$scene" || OVERALL=1
done

echo ""
if [[ $OVERALL -eq 0 ]]; then
    echo "=== ALL TESTS PASSED ==="
else
    echo "=== TESTS FAILED ==="
    exit 1
fi
