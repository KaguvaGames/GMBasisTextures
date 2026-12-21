# Notes for developers

## Where things are

E = `source/GMBasisTextures_gml/extensions/GMBasisTextures`, S = `E/source`.

| | |
|---|---|
| `S/spec.gmidl` | the native functions. extgen makes `S/code_gen`, the script `GMBasisTextures_API` and most of `E/*.yy` from it |
| `S/src/core/basis_core.*` | reads KTX2 files and turns them into what `texturegroup_add` takes. No GameMaker in it |
| `S/src/core/jobs.*` | up to three threads |
| `S/src/native` | the functions of the spec |
| `S/src/web/basis_web.cpp` | the same core as WebAssembly |
| `S/third_party` | the transcoder and Zstandard's decoder as they come from their authors ([VERSION.txt](../source/GMBasisTextures_gml/extensions/GMBasisTextures/source/third_party/VERSION.txt)) |
| `extensions/GMBasisTexturesWeb` | HTML5 only: worker, sprites and the way to the graphics card, written by hand. `tools/make_web_yy.py` makes its .yy |
| `datafiles/basistextures` | the three WebAssembly modules, from `tools/web/build_wasm.sh` |
| `scripts/GMBasisTextures_Tools` | all public functions, for both |
| `tools/convert` | the program `gmbasis` |
| `scripts/scr_bt_*`, `objects/obj_bt_app` | demo and self-test. `tools/gen_demo_yy.py` and `tools/gen_sprites.py` make their .yy files, `tools/make_files.sh` the test files |

## How it works on Windows, macOS, Linux, Android and iOS

1. A thread turns the file into a DDS file (BC7, DXT5), an ASTC file or GameMaker's raw format, in memory.
2. `texturegroup_add` takes that buffer, with a description of all sprites. The buffer must live as long as the group.
3. `texturegroup_get_status` tells when it is ready: one frame later at the earliest. Before that, GameMaker draws rubbish.

A runner that doesn't take a format says nothing: it draws black or rubbish. So in the first frames of the game, four known colours in each possible format are drawn and read back (`__basis_probe_*`).

What GameMaker's runtime 2024.14.4 takes, tested with hand-made files:

| | takes | doesn't |
|---|---|---|
| Windows | DDS with `DX10` header: 98 (BC7 UNORM); `DXT5`. With smaller levels | 99, 77, 71: rubbish. ASTC: rubbish. **`DXT1` freezes the game** |
| macOS | `DXT5`, without smaller levels | everything else is black |
| Linux | nothing | the runner calls `glCompressedTexImage2D` with the format 0 (`GL_INVALID_ENUM`) |
| Android | ASTC, says the runner's own code, if the device reports `GL_KHR_texture_compression_astc_ldr` | the emulator doesn't report it, so this was never seen |
| iOS | ASTC, probably; never seen | the simulator: black |

## How it works on HTML5

GameMaker's web runner uploads image elements when they are first drawn, with `gl.texImage2D(..., image)`. `GMBasisTexturesWeb.js` gives the game's own WebGL context a `texImage2D` that sees our pages (a 1 x 1 canvas that carries the data) and calls `compressedTexImage2D` for them. All other calls go through unchanged. Sprites come from `sprite_add` with an empty SVG picture that never reaches the graphics card, and then their frames are pointed at the page. The runner's fields have short names in a finished game, but keep their order; the first look at each frame checks that all ten numbers are what they must be, and gives `NotSupported` if a new runner is different.

## Build

| | |
|---|---|
| glue code, after a change of the spec | `tools/mac/extgen.sh` |
| Windows | `tools/windows/build.ps1`; with Igor and the self-test: `task.ps1` |
| macOS, with the self-test | `tools/mac/run_mac.sh` |
| Linux | `tools/linux/build.sh` (Ubuntu 22.04 for its older glibc) |
| Android | `tools/windows/android.ps1`, then `apk.ps1` (`-Android` and `-Runtime` say where the tools are) |
| iOS | `tools/mac/ios_build.sh`, then `ios_sim.sh` |
| HTML5 | `tools/web/build_wasm.sh` (needs emsdk), then `run_web.sh` |
| `gmbasis` | `tools/convert/get_encoder.sh`, then CMake |

Never run `gm-cli resourcetool` on the project. Igor builds a copy, never this folder.

## Test

- `bash tests/run.sh`: the core with the address and undefined behaviour sanitizers, with good, cut and damaged files. `ROUNDS=1500` for longer.
- The demo tests itself with `GMBASISTEXTURES_AUTOTEST=1`, `-autotest` or `?autotest=1`, writes `gmbasistextures_autotest_log.txt` (last line `RESULT=PASS` or `FAIL`) and a picture of each page.

## Traps that cost time

- `basisu_transcoder.cpp` 2.50 doesn't compile without its HDR part, nor without XUASTC. The native libraries keep both. For the web, `tools/web/small_transcoder.pl` takes them out: 405 KB become 219 KB (gzip), and 106 or 115 KB with only one output format.
- The library writes 8 bytes at once to the output and wants it aligned, but a DDS header for BC7 has 148 bytes. The core uses its own memory then.
- Zstandard undefines its own macro `ZSTD_isError`, so that one name gets its prefix in another way on Apple's systems.
- GameMaker's Mac runner uses a new `gpu_set_texrepeat` one draw late when the texture stays the same.
- extgen's C++ writes into buffers without telling GameMaker how much: `buffer_set_used_size` afterwards.
- `texturegroup_delete` while a sprite still shows the group's texture gives rubbish. `basis_free` puts replaced sprites back first.
- The web runner reads `gpu_set_tex_mip_enable` when its command list ends, not when something is drawn, and a texture that was first drawn without it never gets smaller levels. `GMBasisTexturesWeb.js` works around that for its own textures.
- `sprite_duplicate` on HTML5 draws the picture anew through a 2D canvas, and half transparent pixels change a little. `basis_replace_sprites` keeps the exact page instead.
- Headless Edge with software drawing offers all five formats but unpacks ASTC on the processor: its times say nothing. `GPU=d3d11` measures the real graphics card.
- `basisu_transcoder.cpp` is one very large file: a busy computer needs minutes for it, three times for Android.
