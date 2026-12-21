#!/bin/bash
# Makes the .ktx2 files of the demo and the self-test.  bash tools/make_files.sh <folder with gmbasis> <folder with basisu>
# basisu is the program of Basis Universal: it makes the kinds of file that gmbasis doesn't
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; G="$1/gmbasis"; B="$2/basisu"; T="${TMPDIR:-/tmp}/gmbasis_files"; P="$ROOT/source/GMBasisTextures_gml"
[ -d "$T" ] || python3 "$ROOT/tools/make_test_files.py" "$T"
D="$P/datafiles/basis_demo"; E="$P/datafiles/basis_test"; mkdir -p "$D" "$E"
"$G" "$P/GMBasisTextures.yyp" --group Default -o "$D/game.ktx2"
"$G" "$P/GMBasisTextures.yyp" --group Default --format uastc -o "$D/game_uastc.ktx2"
"$G" "$ROOT/art/single/tex_bricks.png" --mipmaps -o "$D/bricks.ktx2"
"$G" "$ROOT/art/single/bg_hills.png" -o "$D/hills.ktx2"
"$G" "$T/big.png" --border 0 --no-trim -o "$D/big.ktx2" &
"$G" "$T/big.png" --border 0 --no-trim --format uastc -o "$D/big_uastc.ktx2" &
wait
cp "$T/big.png" "$T/hills.png" "$D/"
cd "$T"; b() { local n=$1; shift; "$B" "$@" -output_file "$E/$n" > "$T/log.txt" 2>&1 || { tail -5 "$T/log.txt"; exit 1; }; }
b odd.ktx2 -ktx2 -uastc odd.png
b xuastc.ktx2 -ktx2 -xuastc_ldr_6x6 four.png
b xubc7.ktx2 -ktx2 -xubc7 four.png
b astc.ktx2 -ktx2 -astc_ldr_6x6 four.png
b array.ktx2 -ktx2 -tex_type 2darray -multifile_num 2 four.png blue.png
b cube.ktx2 -ktx2 -tex_type cubemap four.png blue.png four.png blue.png four.png blue.png
b hdr.ktx2 -ktx2 -hdr four.png
b old.basis -basis four.png
ls -l "$D" "$E"
