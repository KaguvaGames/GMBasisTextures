#!/bin/bash
# From the laptop: writes third_party/gmbasistextures_names.h, which gives every global name of Zstandard's decoder the prefix gmb_.
# On iOS all extensions of a game end in one program: another one may hold its own copy of this library. Run it after an update.
set -e
cd "$(dirname "$0")/../.."
S=source/GMBasisTextures_gml/extensions/GMBasisTextures/source/third_party
ssh macmini 'cat > /tmp/gmb_names.c; for a in arm64 x86_64; do xcrun clang -arch $a -std=gnu11 -O1 -w -c /tmp/gmb_names.c -o /tmp/gmb_names_$a.o; xcrun nm -gjU /tmp/gmb_names_$a.o; done | grep "^_" | sed "s/^_//" | sort -u; rm /tmp/gmb_names.c /tmp/gmb_names_*.o' < $S/zstd/zstddeclib.c > _names.txt
{
  echo "// Made by tools/mac/make_names.sh: every global name of Zstandard's decoder gets a prefix, so that another extension with"
  echo '// its own copy cannot clash with ours in one program (iOS). Included before every file that uses it.'
  echo '#pragma once'
  grep -v '^ZSTD_isError$' _names.txt | sed 's/.*/#define & gmb_&/'
  cat <<'T'
#if defined(__APPLE__)
// Zstandard undefines this one itself: its name changes in the object file
#if defined(__cplusplus)
extern "C" unsigned ZSTD_isError(__SIZE_TYPE__ code) __asm__("_gmb_ZSTD_isError");
#else
unsigned ZSTD_isError(__SIZE_TYPE__ code) __asm__("_gmb_ZSTD_isError");
#endif
#endif
T
} > $S/gmbasistextures_names.h
wc -l $S/gmbasistextures_names.h; rm _names.txt
