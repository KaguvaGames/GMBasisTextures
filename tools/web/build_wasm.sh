#!/bin/bash
# Compiles the transcoder to WebAssembly on the Mac (emsdk 4.0.15) and puts the modules into datafiles/basistextures. From the
# laptop, Git Bash. A browser needs only the one that makes the format its graphics card reads:
#   basis_astc.wasm  phones, tablets, newer Macs. Also makes plain pixels
#   basis_bc7.wasm   most computers
#   basis_full.wasm  all formats, for what is left
set -e
cd "$(dirname "$0")/../.."
S=source/GMBasisTextures_gml/extensions/GMBasisTextures/source; D=source/GMBasisTextures_gml/datafiles/basistextures
tar cf - tools/web/small_transcoder.pl -C $S src third_party | ssh -o LogLevel=ERROR macmini 'rm -rf /tmp/gmbasis/wasm && mkdir -p /tmp/gmbasis/wasm && cd /tmp/gmbasis/wasm && tar xf -' 2>/dev/null
ssh -o LogLevel=ERROR macmini '~/tools/heavy.sh bash -s' <<'R'
source ~/tools/emsdk/emsdk_env.sh >/dev/null 2>&1; cd /tmp/gmbasis/wasm
mkdir small; cp third_party/transcoder/* small/; ln -s third_party/zstd zstd
perl tools/web/small_transcoder.pl < third_party/transcoder/basisu_transcoder.cpp > small/basisu_transcoder.cpp
export B="-DNDEBUG -DBASISD_SUPPORT_XUASTC=0 -DBASISD_SUPPORT_UASTC_HDR=0 -DBASISD_SUPPORT_ATC=0 -DBASISD_SUPPORT_PVRTC2=0 -DBASISD_SUPPORT_PVRTC1=0 -DBASISD_SUPPORT_FXT1=0 -DBASISD_SUPPORT_ETC2_EAC_RG11=0 -DBASISD_SUPPORT_ASTC_HIGHER_OPAQUE_QUALITY=0 -DBASISD_SUPPORT_KTX2=1 -DBASISD_SUPPORT_KTX2_ZSTD=1 -fvisibility=hidden -ffunction-sections -fdata-sections -fno-strict-aliasing -ffile-prefix-map=$PWD=."
one() { n=$1; shift; mkdir $n; O=${O:--Oz}
  em++ -std=c++17 $O $B "$@" -fignore-exceptions -fno-rtti -Wall -isystem small -Isrc/core -c src/core/basis_core.cpp -o $n/c.o &&
  em++ -std=c++17 $O $B "$@" -fno-exceptions -fno-rtti -Wall -c src/web/basis_web.cpp -o $n/w.o &&
  em++ -std=c++17 $O $B "$@" -fno-exceptions -fno-rtti -w -c small/basisu_transcoder.cpp -o $n/t.o &&
  emcc -O2 -w -DNDEBUG -fvisibility=hidden -ffunction-sections -c third_party/zstd/zstddeclib.c -o $n/z.o &&
  em++ $O $n/*.o -o basis_$n.wasm -sSTANDALONE_WASM --no-entry -sALLOW_MEMORY_GROWTH=1 -sMAXIMUM_MEMORY=2GB -sINITIAL_MEMORY=4MB -sSTACK_SIZE=512KB -sMALLOC=emmalloc -sFILESYSTEM=0 -sERROR_ON_UNDEFINED_SYMBOLS=0 -sEXPORTED_FUNCTIONS=_malloc,_free -Wl,--gc-sections; }
ASTC="-DBASISD_SUPPORT_BC7=0 -DBASISD_SUPPORT_DXT1=0 -DBASISD_SUPPORT_DXT5A=0 -DBASISD_SUPPORT_ETC2_EAC_A8=0"
BC7="-DBASISD_SUPPORT_ASTC=0 -DBASISD_SUPPORT_DXT1=0 -DBASISD_SUPPORT_DXT5A=0 -DBASISD_SUPPORT_ETC2_EAC_A8=0"
one astc $ASTC & one bc7 $BC7 & one full & wait
for f in *.wasm; do echo "$f $(stat -f %z $f) bytes, gzipped $(gzip -9c $f | wc -c)"; done
R
mkdir -p $D
scp -q macmini:/tmp/gmbasis/wasm/basis_\*.wasm $D/ 2>/dev/null
ssh -o LogLevel=ERROR macmini 'rm -rf /tmp/gmbasis/wasm'
ls -la $D
