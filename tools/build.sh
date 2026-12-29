#!/bin/bash
# Rebuilds every table: collision layout, 3D models, artwork and sounds.
set -e; cd "$(dirname "$0")"; mkdir -p ../game/assets/{common,space,moon,mars,neon,forest,machine,blockforge}
for t in ${@:-space moon mars neon forest machine blockforge}; do
  echo "== $t"; export TABLE=$t
  case $t in
    neon|forest|machine|blockforge) python3 arena.py >/dev/null;;
    *) python3 layout.py; python3 meshes.py >/dev/null; python3 art.py;;
  esac
done
python3 audio.py
