#!/bin/bash
# Usage: GODOT=/path/to/godot tests/run.sh [test ...]   (default: play sim kick)
cd "$(dirname "$0")/.."; G=${GODOT:-godot}
timeout 120 $G --headless --path . --import >/dev/null 2>&1
E=$(timeout 30 $G --headless --path . --quit-after 5 2>&1 | head -c 20000 | grep -m5 -A2 -E "SCRIPT ERROR|Parse Error")
[ -n "$E" ] && { echo "$E"; exit 1; }
for t in ${@:-play arena update simtest kick}; do
  echo "== $t"; timeout ${LIMIT:-240} stdbuf -oL $G --headless --fixed-fps 60 --path . -s tests/$t.gd 2>&1 | head -c 200000 | grep -vE "^(Godot|$)" | sed 's/^PRINT //' | cut -c1-900 | head -80
done
