#!/bin/bash
# 操作の説明の動画を作る：tools/film.sh <id>…（id は scripts/ui/lessons.gd。何も書かないと全部）。4つずつ同時に
cd "$(dirname "$0")/.." || exit 1
export G=${GODOT:-~/godot/Godot_v4.8-stable_linux.x86_64}
one() {
	id=$1; out=/tmp/film/$id; mkdir -p "$out" assets/lessons; find "$out" -name '*.png' -delete
	LP_NUM_THREADS=2 GALLIUM_OVERRIDE_CPU_CAPS=sse4.1 GALLIUM_DRIVER=llvmpipe timeout 170 xvfb-run -a -s "-screen 0 1920x1080x24" $G --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1920x1080 --fixed-fps 60 res://tools/test.tscn -- film "$id" > /tmp/film/$id.log 2>&1
	grep -h "FILM\|SCRIPT ERROR" -A2 /tmp/film/$id.log | head -5
	ffmpeg -y -loglevel error -framerate 20 -i "$out/%03d.png" -c:v libtheora -q:v 7 -pix_fmt yuv420p assets/lessons/$id.ogv
}
export -f one
[ $# -eq 0 ] && set -- $(grep -oP '^\t\["\K\w+' scripts/ui/lessons.gd)
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'one {}'
