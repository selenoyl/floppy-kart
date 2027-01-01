#!/bin/bash
# Packs the game like a release and tries it out with the release engine.
#   run.sh GODOT WORKING_FOLDER
# First it loads every script and starts every map, then it plays two and a half
# minutes of every shooter map with robots. "closed with" has to be 0 every time:
# 139 is a crash, even when it is only while closing.
set -e
cd "$(dirname "$0")/../.."
work=$2/check_release
rm -rf "$work"; mkdir -p "$work/src/builds/windows" "$work/home"
tar --exclude=./builds --exclude=./.git -cf - . | tar -C "$work/src" -xf -
cp tools/check_release/check.gd tools/check_release/battle.gd "$work/src/"
python3 - "$work/src/project.godot" <<'P'
import sys
path = sys.argv[1]
text = open(path).read()
line = 'ReleaseCheck="*res://check.gd"\nReleaseBattle="*res://battle.gd"\n'
text = text.replace('[autoload]\n', '[autoload]\n\n' + line, 1) if '[autoload]' in text else text.replace('[display]', '[autoload]\n\n' + line + '\n[display]', 1)
open(path, 'w').write(text)
P
"$1" --headless --path "$work/src" --export-pack Windows "$work/game.pck" > "$work/export.txt" 2>&1
cp ~/.local/share/godot/export_templates/4.8.stable/linux_release.x86_64 "$work/game"
chmod +x "$work/game"
cd "$work"
set +e
for part in 0 1 2 3; do
  (mkdir -p "home$part"; PART=$part HOME=$work/home$part timeout 80 ./game --headless --fixed-fps 60 > "part$part.txt" 2>&1
  code=$?; grep "^BAD\|scripts, \|^started\|SCRIPT ERROR" "part$part.txt"; echo "part $part closed with $code") &
done
wait
for map in 12 13 14 15; do
  (mkdir -p "home$map"; HALVES=5 LEVEL=$map SEED=$map HOME=$work/home$map timeout 110 ./game --headless --fixed-fps 60 > "battle$map.txt" 2>&1
  echo "battle $map closed with $?: $(grep played "battle$map.txt" | tail -1)") &
done
wait
