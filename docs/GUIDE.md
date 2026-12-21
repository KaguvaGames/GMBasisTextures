# GMBasisTextures: the guide

1. [Make a file](#1-make-a-file)
2. [Load and draw it](#2-load-and-draw-it)
3. [Give your project's sprites their pictures from a file](#3-give-your-projects-sprites-their-pictures-from-a-file)
4. [3D: textures, repeating, smaller levels](#4-3d-textures-repeating-smaller-levels)
5. [Which file format](#5-which-file-format)
6. [HTML5](#6-html5)
7. [Errors](#7-errors)
8. [All functions](#8-all-functions)

Words used here: a *page* is one large picture with many sprites on it. A *level* (mipmap) is the same picture at half, a quarter ... of the size. *Transcoding* turns the file into the format of the player's graphics card.

## 1. Make a file

The program `gmbasis` is in the folder `bin` for Windows, macOS and Linux. On macOS and Linux it may need `chmod +x gmbasis` first.

```
gmbasis MyGame.yyp --group Level1 -o level1.ktx2
```

takes all sprites of the texture group `Level1` of a project: pictures, origins, speeds, collision boxes and nine slices. It only reads the project.

```
gmbasis robot_strip8.png tree.png coins -o game.ktx2
gmbasis bricks.png --mipmaps -o bricks.ktx2
```

takes PNG files and folders of PNG files. `_strip8` at the end of a name means 8 frames beside each other, as in GameMaker.

| Option | |
|---|---|
| `-o file.ktx2` | the result. If one page isn't enough, there are `file_1.ktx2`, `file_2.ktx2` ... too |
| `--group NAME` | of a project: only this texture group. More than once: several |
| `--format F` | `etc1s` (default), `uastc`, or for the native platforms only `xuastc4` to `xuastc12`, `xubc7`, `astc4` to `astc12`. See [section 5](#5-which-file-format) |
| `--quality 1-100` | default 75. Higher looks better and is larger |
| `--effort 0-10` | default 4. Higher takes longer, and is a bit smaller or better |
| `--mipmaps` | with smaller levels. Makes the page's sides powers of two |
| `--linear` | the pictures are data and not colours, such as normal maps |
| `--max-size N` | the largest side of a page, default 2048 |
| `--pot` | sides that are powers of two |
| `--border N` | pixels around each picture, default 2 |
| `--no-trim` | keeps empty edges |
| `--origin X,Y` or `--origin centre` | of PNG files |
| `--speed N` | of PNG files: frames per second, default 30 |
| `--png` | also writes the page as a PNG, to look at |

`gmbasis info file.ktx2` shows what is in a file, `gmbasis unpack file.ktx2 picture.png` makes a picture of it.

Put the file into the Included Files of your project. **Then take the sprites out of the project, or make them tiny:** otherwise the game ships both.

## 2. Load and draw it

```gml
// Create
texture = basis_load("game.ktx2", function(_tex, _ok)
{
    if (_ok) sprite_index = basis_get_sprite(_tex, "robot");
    else show_debug_message(basis_get_error(_tex));
});

// Draw
if (basis_is_ready(texture)) draw_sprite(basis_get_sprite(texture, "tree"), 0, 100, 400);

// Clean Up
basis_free(texture);
```

- Loading takes some frames. The transcoding is on another thread, so the game goes on.
- What you get are real sprites: `draw_sprite`, `draw_sprite_ext`, `draw_sprite_stretched`, `image_index`, collisions and `sprite_get_width` work with them.
- `basis_free` deletes these sprites. Stop using them before (`sprite_index = -1`), and never call `sprite_delete` on them.
- Without a name, `basis_get_sprite(texture)` is the whole page. Files that another program made have only that.
- A buffer works too, for a file that came from your server. Keep the buffer until the texture is ready.
- Keep the texture in a variable that lives as long as you need it.

**Collisions** use the box, an ellipse or a diamond. A precise mask needs the picture in the game's memory, which is what this extension avoids: such sprites get their box.

## 3. Give your project's sprites their pictures from a file

Your code and rooms can go on using the project's sprites:

```gml
basis_load("level1.ktx2", function(_tex, _ok) { if (_ok) basis_replace_sprites(_tex); });
```

Every sprite in the file gives its picture to the project's sprite of the same name, everywhere in the game. `basis_free` puts the old ones back. So the project can hold a tiny stand-in for each large sprite.

## 4. 3D: textures, repeating, smaller levels

```gml
texture = basis_load("bricks.ktx2");
...
gpu_set_texrepeat(true);
gpu_set_tex_mip_enable(mip_on);
if (basis_is_ready(texture)) vertex_submit(floor_model, pr_trianglelist, basis_get_texture(texture));
```

- One picture in a file, made with `--no-trim --border 0` or `--mipmaps`, fills its texture: texture coordinates go from 0 to 1. If its sides can't be divided by 4, the texture is a bit larger: `basis_get_uvs` tells how much of it the picture fills.
- **Smaller levels** work on Windows and HTML5. GameMaker ignores those of a loaded file on the other platforms, so there they are left out. On HTML5 they are used whenever `gpu_set_texfilter(true)` is on, also without `gpu_set_tex_mip_enable`.
- **Repeating on HTML5** needs sides that are powers of two (`--pot`), as always in GameMaker's HTML5.

## 5. Which file format

| | `etc1s` | `uastc` |
|---|---|---|
| For | backgrounds, painted and photographic pictures, everything that must be small | sprites with sharp outlines, text, pixel art |
| Size | small | 2 to 5 times larger |
| Looks | visible blocks when you look closely | hard to tell from the original |
| On the graphics card | the same for both | |

Look at your pictures in both. The demo shows them beside the original, and its button switches.

- `xuastc6`, `xuastc8` and `xubc7` are newer formats of Basis Universal: often a better picture for the size than `etc1s`. They work on Windows, macOS, Linux, Android and iOS, **not on HTML5**, where their code would add too much to the download.
- `astc4` to `astc12` are ready for phones without transcoding, and large.

## 6. HTML5

- Copy the folder `basistextures` into your Included Files too. A browser loads one of its three files, the one its graphics card needs: 106 KB, 115 KB or 219 KB (as sent, with gzip).
- `basis_prepare()` fetches that file early, for example while a menu is shown.
- Only `etc1s` and `uastc` files.
- `basis_load` also takes a web address. `basis_get_info` only takes a buffer.
- `option_html5_webgl` must be on ("Required" is best).

## 7. Errors

`basis_load` returns `undefined` when an argument is wrong. A file that can't be loaded calls the callback with `false`, and `basis_get_error(texture)` says why. The other functions return a negative `BasisError` or nothing, and `basis_last_error()` tells what was wrong.

| `BasisError` | |
|---|---|
| `Ok` 0 | |
| `InvalidHandle` -1 | not a texture, or it was freed |
| `InvalidArgument` -2 | |
| `OutOfMemory` -3 | |
| `NotFinished` -4 | still loading |
| `NotSupported` -5 | a format or a kind of file that doesn't work here |
| `FileNotFound` -6 | |
| `DamagedData` -7 | not a KTX2 file, cut or damaged |
| `BufferTooSmall` -8, `Cancelled` -9 | used inside |
| `LoadFailed` -10 | GameMaker or the browser didn't take the texture |

Damaged files never crash the game. A changed byte in the middle of a picture can't always be noticed: KTX2 files have no checksum for that, so the picture is wrong then.

## 8. All functions

### Loading

**`basis_load(source, [callback], [options])`** loads a `.ktx2` file: a file name, a web address (HTML5), or a buffer. Returns the texture, a struct that you give to the other functions.
- `callback(texture, ok)` comes once.
- `options.format`: a `BasisFormat` instead of the best one. `options.mipmaps`: `false` leaves the smaller levels out. `options.picture`: which picture of a file with several (an array texture), default 0.

**`basis_free(texture)`** frees the texture and its sprites. It also stops one that is still loading: its callback never comes then.

**`basis_free_all()`** does that with all textures.

**`basis_decode(source, callback, [options])`** gives plain pixels in a buffer, 4 bytes each: red, green, blue, alpha. `callback(buffer, width, height, message)`: the buffer is yours, delete it; it is -1 when it failed. `options.level`: 1 = half the size, 2 = a quarter ..., if the file has them. `options.picture` as above. Returns `BasisError.Ok` or an error.

**`basis_replace_sprites(texture)`** see [section 3](#3-give-your-projects-sprites-their-pictures-from-a-file). Returns how many sprites were replaced.

**`basis_prepare()`** fetches the transcoder ahead of time. Only does something on HTML5.

### What was loaded

**`basis_is_ready(texture)`** true when it can be drawn.

**`basis_get_status(texture)`** a `BasisStatus`: `None` (freed or not a texture), `Loading`, `Ready` or `Failed`.

**`basis_get_error(texture)`** why it failed, or `""`.

**`basis_get_sprite(texture, [name])`** a sprite, or the whole page without a name. -1 when there is none.

**`basis_get_sprites(texture)`** the names of all sprites in the file.

**`basis_get_texture(texture)`** for `vertex_submit`, `draw_primitive_begin_texture` and shaders. -1 when it isn't ready.

**`basis_get_uvs(texture)`** `[0, 0, right, bottom]`: how much of the texture the picture fills.

**`basis_get_width(texture)`**, **`basis_get_height(texture)`** the page's size in pixels.

**`basis_get_format(texture)`** the `BasisFormat` that it has on the graphics card.

**`basis_get_memory(texture)`** its bytes on the graphics card.

**`basis_get_load_time(texture)`** a struct with milliseconds: `transcode` (on another thread), `main` (on the game's thread), `total` (from `basis_load` until it was ready).

### General

**`basis_get_info(source)`** what a file says about itself: a struct with `width`, `height`, `levels`, `pictures`, `source` (a `BasisSource`), `block_width`, `block_height`, `alpha`, `srgb` and `sprites` (names). `undefined` if it can't be read.

**`basis_best_format()`** the `BasisFormat` that `basis_load` picks on this device. In the first frames of the game it isn't known yet; `basis_load` waits for it by itself.

**`basis_format_is_supported(format)`** can this device draw that format through GameMaker?

**`basis_format_name(format)`** `"RGBA"`, `"BC1"`, `"BC3"`, `"BC7"`, `"ETC2"` or `"ASTC"`.

**`basis_last_error()`**, **`basis_last_error_code()`** what went wrong last.

**`basis_get_version()`** the version of the extension.

`BasisFormat`: `Rgba` 0, `Bc1` 1, `Bc3` 2, `Bc7` 3, `Etc2` 4, `Astc` 5. `BasisSource`: `Etc1s` 0, `Uastc` 1, `Xuastc` 2, `Astc` 3, `Xubc7` 4, `Hdr` 5.

Functions that begin with `__basis_` are for the extension itself.
