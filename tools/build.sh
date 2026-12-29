#!/bin/bash
# Rebuilds every table: collision layout, 3D models, artwork and sounds.
set -e; cd "$(dirname "$0")"; mkdir -p ../game/assets/{common,space,moon,mars}
for t in ${@:-space moon mars}; do echo "== $t"; TABLE=$t python3 layout.py; TABLE=$t python3 meshes.py >/dev/null; TABLE=$t python3 art.py; done
python3 audio.py
