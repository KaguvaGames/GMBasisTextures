#!/bin/bash
# Tests the program gmbasis.  bash tests/convert_test.sh <gmbasis>
G="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; cd "$(dirname "$0")/.."; A="$PWD/art"; P="$PWD/source/GMBasisTextures_gml/GMBasisTextures.yyp"; T="$PWD/_work/convert"; rm -rf "$T"; mkdir -p "$T"; cd "$T"
good=0; bad=0
ok() { if [ "$1" = 0 ]; then good=$((good + 1)); else bad=$((bad + 1)); echo "FAILED $2"; [ -f log ] && head -3 log; fi; }
yes() { local n="$1"; shift; "$G" "$@" > log 2>&1; ok $? "$n"; }
no() { local n="$1"; shift; "$G" "$@" > log 2>&1; local r=$?; [ $r != 0 ] && [ $r -lt 100 ] && [ -s log ]; ok $? "$n: exit $r"; }
has() { grep -qi -- "$2" log; ok $? "$1: $2"; }
yes help --help
yes pngs "$A"/spr_*.png -o a.ktx2 --quality 50; yes info info a.ktx2; has info spr_robot; has info etc1s
yes folder "$A" -o b.ktx2 --max-size 2048; yes info2 info b.ktx2; has info2 spr_tree
yes project "$P" --group Default -o c.ktx2; yes info3 info c.ktx2; has info3 spr_button
no "a group that isn't there" "$P" --group Nothing -o x.ktx2
for f in etc1s uastc xuastc4 xuastc6 xuastc8 xuastc12 xubc7 astc4 astc8; do yes $f "$A/spr_robot_strip8.png" --format $f --effort 2 -o $f.ktx2; yes "unpack $f" unpack $f.ktx2 $f.png; [ -s $f.png ]; ok $? "$f.png"; done
yes mipmaps "$A/single/tex_bricks.png" --mipmaps -o m.ktx2; yes info4 info m.ktx2; has info4 "9 levels"
yes linear "$A/single/tex_bricks.png" --linear -o l.ktx2
yes pages "$A"/spr_tree.png "$A"/spr_glow.png "$A"/spr_cloud.png "$A"/spr_button.png --max-size 256 --pot -o p.ktx2; [ $(ls p*.ktx2 | wc -l) -ge 2 ]; ok $? "several pages: $(ls p*.ktx2 | tr "\\n" " ")"
mkdir -p "a folder/ñandú"; cp "$A/spr_coin_strip8.png" "a folder/ñandú/moneda ü.png"; yes "names with spaces and accents" "a folder/ñandú/moneda ü.png" -o "a folder/ñandú/salida ü.ktx2"; [ -s "a folder/ñandú/salida ü.ktx2" ]; ok $? "that file"
yes origin "$A/spr_tree.png" --origin 5,-7 --speed 24 --border 0 --no-trim --png -o o.ktx2
no "no arguments that make sense" --format; no "a format" "$A/spr_tree.png" --format dxt9 -o x.ktx2; no "quality" "$A/spr_tree.png" --quality 500 -o x.ktx2
no "a missing file" nothing.png -o x.ktx2; no "a missing project" nothing.yyp -o x.ktx2; no "too large" "$A/single/bg_hills.png" --max-size 256 -o x.ktx2; no "an unknown option" "$A/spr_tree.png" --banana -o x.ktx2
echo "not a picture" > bad.png; no "not a picture" bad.png -o x.ktx2; echo "not a project" > bad.yyp; no "not a project" bad.yyp -o x.ktx2; no "info of a wrong file" info bad.png; head -c 300 a.ktx2 > cut.ktx2; no "a cut file" unpack cut.ktx2 x.png
no "a folder that isn't there" "$A/spr_tree.png" -o nowhere/x.ktx2; [ ! -e x.ktx2 ]; ok $? "nothing was written"
cd /; rm -rf "$T"; rmdir "$T/.." 2>/dev/null
echo "$good good, $bad bad"; [ $bad = 0 ]
