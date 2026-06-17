#!/bin/bash
# Install export templates (first run) then export the text game to ./web/.
# Usage: ./export.sh
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="$SCRIPT_DIR/godot"
TPZ="/tmp/godot_templates.tpz"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/4.6.3.stable"
WEB_OUT="$SCRIPT_DIR/web"

# Install templates if not already done
if [ ! -f "$TEMPLATE_DIR/version.txt" ]; then
    if [ ! -f "$TPZ" ]; then
        echo "ERROR: $TPZ not found. Download it first:"
        echo "  curl -L -o $TPZ https://github.com/godotengine/godot/releases/download/4.6.3-stable/Godot_v4.6.3-stable_export_templates.tpz"
        exit 1
    fi
    echo "Installing export templates..."
    mkdir -p "$TEMPLATE_DIR"
    unzip -o "$TPZ" -d "$TEMPLATE_DIR"
    echo "4.6.3.stable" > "$TEMPLATE_DIR/version.txt"
    echo "Templates installed."
fi

# Re-import to ensure assets are current
echo "Importing game_text..."
"$GODOT" --headless --path "$SCRIPT_DIR/game_text" --import 2>&1 | grep -E "DONE|ERROR" || true

# Export
mkdir -p "$WEB_OUT"
echo "Exporting to $WEB_OUT..."
"$GODOT" --headless --path "$SCRIPT_DIR/game_text" --export-release "Web" "$WEB_OUT/index.html" 2>&1

# Pre-compress for faster delivery (36 MB wasm → ~6 MB)
echo "Compressing..."
for f in "$WEB_OUT/index.wasm" "$WEB_OUT/index.js" "$WEB_OUT/index.pck"; do
    brotli --quality=11 --force -o "${f}.br" "$f"
done

# Write file-size benchmarks
python3 - <<'EOF'
import json, os
from pathlib import Path

root = Path(__file__).parent if '__file__' in dir() else Path('.')
web = Path(os.environ.get('WEB_OUT', 'web'))
out = {}
for name in ('index.wasm', 'index.js', 'index.pck'):
    raw = web / name
    br  = web / (name + '.br')
    out[name] = {
        'raw_bytes': raw.stat().st_size if raw.exists() else None,
        'br_bytes':  br.stat().st_size  if br.exists()  else None,
    }

bench_path = Path('benchmarks.json')
data = json.loads(bench_path.read_text()) if bench_path.exists() else {}
data['file_sizes'] = out
bench_path.write_text(json.dumps(data, indent=2) + '\n')
print('benchmarks.json updated')
EOF

echo ""
echo "Done. Open https://max-ms-7c86.tail6a971e.ts.net/play"
