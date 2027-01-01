#!/bin/bash
# Checks how every map and every vehicle looks, before each version. Takes about a minute.
# tools/check_looks/run.sh path/to/godot folder [map.tscn ...]
cd "$(dirname "$0")/../.."; python3 tools/check_scenes.py; G=$1; export OUT=$2 OMP_NUM_THREADS=1; shift 2; mkdir -p "$OUT/tris"
maps=("$@"); [ $# = 0 ] && maps=(levels/lab_track golf/golf_track west/west_track army/army_track mine/mine_track space/space_track house/house_track treehouse/treehouse_track highway/highway_track tropics/tropic_track moon/moon_track soccer/soccer_arena island/island_battle snow/snow_battle city/city_battle fort/fort_battle rink/roller_rink stunts/stunt_bowl breakroom/break_room training/training $(ls karts/bodies/*.tscn | sed 's/.tscn$//'))
printf '%s\n' "${maps[@]}" | xargs -P4 -n1 sh -c 'n=$(basename $1); timeout 58 '"$G"' --headless --path . -s tools/check_looks/dump.gd -- res://$1.tscn > $OUT/tris/$n.log 2>&1; timeout 58 python3 tools/check_looks/check.py $OUT/tris $n > $OUT/tris/$n.txt 2>&1; true' _
for m in "${maps[@]}"; do cat "$OUT/tris/$(basename $m).txt"; done
# Writing that is buried, sticks out or is flat on something round.
timeout 100 "$G" --headless --path . -s tests/round_text_check.gd -- $(printf 'res://%s.tscn ' "${maps[@]}" | tr ' ' '\n' | grep -v karts/) 2>/dev/null | grep "SUNK\|CURVED\|STICKSOUT\|FLOATS"; true
