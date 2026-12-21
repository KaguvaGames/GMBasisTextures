#!/bin/bash
# Compiles the core with clang's sanitizers and feeds it files, good and damaged.  bash tests/run.sh          ROUNDS=2000 for longer
cd "$(dirname "$0")/.."; S=source/GMBasisTextures_gml/extensions/GMBasisTextures/source; D=source/GMBasisTextures_gml/datafiles; O="${TMPDIR:-/tmp}/gmbasistextures_core"; mkdir -p "$O"
F="-O1 -g -DNDEBUG -fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-strict-aliasing -DBASISD_SUPPORT_KTX2=1 -DBASISD_SUPPORT_KTX2_ZSTD=1 -DBASISD_SUPPORT_ATC=0 -DBASISD_SUPPORT_PVRTC1=0 -DBASISD_SUPPORT_PVRTC2=0 -DBASISD_SUPPORT_FXT1=0 -DBASISD_SUPPORT_ETC2_EAC_RG11=0"
mkdir -p "$O/zstd"; cp "$S"/third_party/zstd/* "$O/zstd/"; rm -rf "$O/transcoder"; cp -r "$S/third_party/transcoder" "$O/"
[ -f "$O/t.o" ] || clang++ -std=c++17 $F -w -c "$O/transcoder/basisu_transcoder.cpp" -o "$O/t.o" || exit 1
[ -f "$O/z.o" ] || clang -O1 -g -fsanitize=address -w -c "$O/zstd/zstddeclib.c" -o "$O/z.o" || exit 1
clang++ -std=c++17 $F -Wall -Wextra -isystem "$O/transcoder" -I "$S/src/core" tests/core_test.cpp "$S/src/core/basis_core.cpp" "$O/t.o" "$O/z.o" -o "$O/core_test" || exit 1
P=(); n=1; R=0
for f in "$D"/basis_demo/{game,game_uastc,bricks}.ktx2 "$D"/basis_test/*; do n=$((n + 1)); "$O/core_test" $n "$f" > "$O/$n.txt" 2>&1 & P+=($!); done
for p in "${P[@]}"; do wait $p || R=1; done
for ((i = 2; i <= n; i++)); do tail -40 "$O/$i.txt"; done
[ $R = 0 ] && echo CORE=PASS || echo CORE=FAIL
