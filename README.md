# GMBasisTextures

Basis Universal (KTX2) textures for GameMaker that **stay compressed on the graphics card**: a quarter of the memory of a normal texture page, and the game hardly waits while it loads. Every function starts with `basis_`.

- **One small file for every device.** It becomes BC7, BC3, BC1, ASTC or ETC2, whatever the player's graphics card reads, or plain pixels where nothing else works.
- **Real sprites:** `draw_sprite`, `image_index`, collisions, nine slices, and textures for `vertex_submit`.
- **In the background:** another thread does the work. A page of 2048 x 2048 takes 1 to 3 ms of the game's time on Windows and macOS, instead of 52 to 139 ms for the same PNG file with `sprite_add`; in a browser 26 ms instead of 170.
- **`gmbasis`**, a program for Windows, macOS and Linux, makes the files from PNGs, or straight from the texture groups of your project.
- **Safe with bad files:** cut and damaged ones give a clear error.

```gml
texture = basis_load("level1.ktx2", function(_tex, _ok)
{
    if (_ok) basis_replace_sprites(_tex);            // the project's sprites get their pictures from the file
});

if (basis_is_ready(texture)) draw_sprite(basis_get_sprite(texture, "spr_tree"), 0, 100, 400);
```

![GameMaker's own page on the left, a .ktx2 file on the right](docs/pictures/sprites.png)

[The guide](docs/GUIDE.md) explains every function. [Notes for developers](docs/HANDOFF.md) say how it is built and tested.

## When to use it

**A good choice for:**

- Games with many large pictures that run out of graphics memory: a page takes 4.2 MB instead of 16.8 MB.
- Loading levels without a stop: a 2048 x 2048 page held the game for 5.8 ms on a Pixel 9, against 88 ms with sprite_add.
- One picture file for Windows, Mac, phones and browsers, each using the format its graphics card reads.

**Better with something else:**

- The smallest web download: PNG or WebP pages with 256 colours are usually as small or smaller, and need no extra 106 to 219 KB.
- Only compressing your project's pages on one native platform: YoYo Games' GM-GPUTextureCompression does it with no code.
- Pixel art, thin text and Linux games: compression can hurt fine details, and on Linux it saves no memory.

## What is possible, and what isn't

GameMaker has no official way to give the graphics card a compressed texture. This is what works in runtime 2024.14.4:

| Platform | On the graphics card | Smaller levels (mipmaps) | How we know |
|---|---|---|---|
| Windows | **BC7** or BC3: a quarter of the memory | yes | tested |
| macOS | **BC3**: a quarter | no | tested |
| HTML5 | **ASTC, BC7, BC3, BC1 or ETC2**, whatever the browser has: a quarter, or an eighth | yes, for sides that are powers of two | tested: BC7, BC3 and BC1 on a real graphics card, ASTC and ETC2 only with software drawing |
| Android | **ASTC**: a quarter, if the device reports it; else plain pixels | no | tested on a real Pixel 9 (Mali graphics). The emulator has no ASTC and gets plain pixels |
| iOS | **ASTC**: a quarter | no | tested on a real iPhone 13. The simulator has no ASTC and gets plain pixels |
| Linux | plain pixels: **no memory is saved**. A bug in GameMaker's runner stops every compressed texture | no | tested |

"Plain pixels" still saves download size and the game's time. At the start of the game the extension draws four known colours in each possible format and reads them back, so it never uses a format that doesn't really work.

## Is it worth it?

**For memory and loading: yes**, on Windows, macOS and in browsers.

**For a smaller web download: mostly no**, if your pages already have 256 colours. That is the honest result of our measurements:

| | Cartoon sprites, 1024 x 512 | Background, 1280 x 720 | A game's page, 2048 x 2048, half full |
|---|---|---|---|
| PNG, full colour (GameMaker's default) | 86 KB | 304 KB | 2358 KB |
| PNG, 256 colours | 24 KB, 34.8 dB | 49 KB, 35.7 dB | 387 KB, 28.8 dB |
| WebP, 256 colours | 19 KB, 34.8 dB | 40 KB, 35.7 dB | 322 KB, 28.8 dB |
| KTX2 `etc1s`, highest quality | 32 KB, 25.2 dB | 45 KB, 32.5 dB | 292 KB, 26.6 dB |
| KTX2 `uastc` | 64 KB, 36.4 dB | 263 KB, 49.7 dB | 1125 KB, 37.5 dB |
| KTX2 `xuastc6` (not on HTML5) | 45 KB, 30.0 dB | 88 KB, 43.0 dB | 401 KB, 31.6 dB |
| KTX2 `xuastc8` (not on HTML5) | 30 KB, 26.6 dB | 54 KB, 39.8 dB | 242 KB, 27.6 dB |

dB is the likeness to the original: 25 has visible blocks, 30 is hard to see, 36 looks the same.

- A web game also downloads the transcoder: 106 KB, 115 KB or 219 KB (gzip).
- So on the web, take GMBasisTextures when **memory** is the problem (many large pages, phones that close the tab), or when full-colour PNG pages are what you ship today. Pages with 256 colours stay the better choice for the shortest download.
- Before the first frame, keep a small normal page. Load the `.ktx2` files after the game has started.

### Measured

Loading, the fastest of five tries. "Game waits" is time in which no frame can be drawn.

| 2048 x 2048 | Size | Game waits | Other thread | On the graphics card |
|---|---|---|---|---|
| **Windows** (Intel HD 630): PNG, full colour | 1508 KB | 139 ms | | 16.8 MB |
| KTX2 `etc1s` | 300 KB | 2.7 ms | 95 ms | 4.2 MB (BC7) |
| KTX2 `uastc` | 798 KB | 2.8 ms | 75 ms | 4.2 MB (BC7) |
| **macOS** (M1): PNG, full colour | 1508 KB | 52 ms | | 16.8 MB |
| KTX2 `etc1s` | 300 KB | 1.0 ms | 10 ms | 4.2 MB (BC3) |
| KTX2 `uastc` | 798 KB | 1.2 ms | 53 ms | 4.2 MB (BC3) |
| **iPhone 13**: PNG, full colour | 1508 KB | 88 ms | | 16.8 MB |
| KTX2 `etc1s` | 300 KB | 2.2 ms | 28 ms | 4.2 MB (ASTC) |
| KTX2 `uastc` | 798 KB | 4.9 ms | 51 ms | 4.2 MB (ASTC) |
| **Pixel 9**: PNG, full colour | 1508 KB | 88 ms | | 16.8 MB |
| KTX2 `etc1s` | 300 KB | 5.8 ms | 33 ms | 4.2 MB (ASTC) |
| KTX2 `uastc` | 798 KB | 5.6 ms | 28 ms | 4.2 MB (ASTC) |
| **Linux** (virtual machine): PNG, full colour | 1508 KB | 187 ms | | 16.8 MB |
| KTX2 `etc1s` | 300 KB | 15 ms | 49 ms | 16.8 MB (plain pixels) |
| **HTML5** (Edge, Intel Iris Xe): PNG, full colour | 1508 KB | 170 ms | | 16.8 MB |
| KTX2 `etc1s` | 300 KB | 26 ms | 368 ms | 4.2 MB (BC7) |
| KTX2 `uastc` | 798 KB | 32 ms | 294 ms | 4.2 MB (BC7) |

PNG files were loaded with `sprite_add`. The computers were also doing other work, the HTML5 one very much, so take the times as a rough guide.

Memory of one page of 2048 x 2048: 16.8 MB as a normal page, 4.2 MB with BC7, BC3 or ASTC, 2.1 MB with BC1 or ETC2 without transparency.

## Results of the tests

The demo tests itself. It draws loaded sprites, frames, nine slices, repeated textures and smaller levels, reads the pixels back and compares them with the project's own sprites. It loads cut and damaged files, frees textures at every moment, and calls everything in the wrong order.

| Platform | Passed | Failed | Where |
|---|---|---|---|
| Windows | 274 | 0 | a real PC, Direct3D 11 |
| macOS | 273 | 0 | a real M1 Mac |
| Linux | 240 | 0 | Ubuntu 24.04, virtual machine |
| HTML5 | 388 | 0 | headless Edge, all five formats, drawn in software |
| HTML5 | 326 | 0 | headless Edge with a real Intel graphics card (BC7, BC3, BC1) |
| Android | 240 | 0 | emulator (arm64, Android 15) |
| Android | 272 | 0 | a real Pixel 9 (ASTC) |
| iOS | 240 | 0 | simulator |
| iOS | 272 | 0 | a real iPhone 13 (ASTC) |
| The program `gmbasis` | 61 | 0 | on Windows, macOS and Linux |

- **The C++ alone:** more than 180,000 checks with 16,500 damaged files, with the address and undefined behaviour sanitizers.
- **Unpacked pixels are the same, byte for byte,** on all platforms.

**Never tried:** Android phones without ASTC, an Intel Mac, AMD and NVIDIA graphics cards, Firefox, Safari and Chrome, and games compiled with YYC.

## Install

Copy these into your project: the extensions `GMBasisTextures`, `GMBasisTexturesWeb` and `ExtensionCore`, and the scripts `GMBasisTextures_API`, `GMBasisTextures_Tools`, `ExtensionCore_api` and `ExtensionCore_exports`. For HTML5 also the Included Files `basistextures`, only for HTML5. GameMaker 2024.14.

With the game, give the text of [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).

It adds to a game:

| | |
|---|---|
| Windows | 1.2 MB |
| macOS (Intel and Apple) | 2.9 MB |
| Linux | 1.6 MB |
| Android | 1.6 to 2.1 MB for each processor type |
| iOS | 1.6 MB or less |
| HTML5 | 6 KB of JavaScript, and one of 106, 115 or 219 KB (gzip) when the first texture is loaded |

## Limits

- Only `.ktx2` files with Basis Universal data. Not `.basis`, not KTX2 files with other data, no HDR, cube maps or 3D textures.
- HTML5 reads `etc1s` and `uastc` files only. The other kinds would make the transcoder twice as large.
- HTML5: the sprites use names and an order of fields inside GameMaker's web runner. If a new version changes them, the texture fails with `NotSupported` and nothing else breaks.
- Precise collision masks become boxes.
- Smaller levels: only on Windows and HTML5.
- `basis_replace_sprites` doesn't change tile sets, fonts or Spine sprites.
- Compressed formats lose a little quality. Pixel art and thin text suffer first: take `uastc`, or leave them on a normal page.

## Other ways

- **YoYo Games' own [GM-GPUTextureCompression](https://github.com/YoYoGames/GM-GPUTextureCompression)** compresses the texture pages of your project while the game is built (BC7, BC3, ASTC). It needs no code in the game and saves the same memory. It has no HTML5, doesn't make the download smaller by packing the blocks as Basis Universal does, needs a build for each kind of graphics card, and doesn't load files during play. If you only want your pages compressed on the graphics card of one native platform, take that one.
- GameMaker's own `texturegroup_add` loads PNG and QOIF files during play, without compression on the graphics card.

## Demo

[source/GMBasisTextures_gml/GMBasisTextures.yyp](source/GMBasisTextures_gml/GMBasisTextures.yyp)

| | |
|---|---|
| ![A floor in 3D](docs/pictures/floor.png) | ![Size and time](docs/pictures/measure.png) |

## Support

GMBasisTextures is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free, also for games that you sell: [LICENSE](LICENSE). Your credits must show this line:

    Uses GMBasisTextures by Kaguva Games

The transcoder of Basis Universal is used under the Apache License 2.0, and Zstandard under its BSD licence: [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt). "Basis Universal" is a trademark of Binomial LLC. Binomial has nothing to do with GMBasisTextures and doesn't recommend it.
