"""Makes the demo's sprites (.yy and frames) from art/: python tools/gen_sprites.py          needs Pillow"""
import pathlib, uuid
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / 'source/GMBasisTextures_gml/sprites'
# file, name, frames, origin, frames per second, nine slice (left, top, right, bottom), texture group, separate page
SPRITES = [
    ('spr_robot_strip8.png', 'spr_robot', 8, (64, 120), 12, None, 'Default', False),
    ('spr_coin_strip8.png', 'spr_coin', 8, (32, 32), 12, None, 'Default', False),
    ('spr_tree.png', 'spr_tree', 1, (96, 236), 0, None, 'Default', False),
    ('spr_cloud.png', 'spr_cloud', 1, (128, 64), 0, None, 'Default', False),
    ('spr_glow.png', 'spr_glow', 1, (64, 64), 0, None, 'Default', False),
    ('spr_button.png', 'spr_button', 1, (0, 0), 0, (30, 30, 30, 34), 'Default', False),
    ('single/tex_bricks.png', 'tex_bricks', 1, (0, 0), 0, None, 'World', True),
    ('single/bg_hills.png', 'bg_hills', 1, (0, 0), 0, None, 'World', False),
]


def uid(text):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, 'gmbasistextures/' + text))


def main():
    for file, name, count, (ox, oy), fps, nine, group, separate in SPRITES:
        sheet = Image.open(ROOT / 'art' / file).convert('RGBA')
        w, h, folder, layer = sheet.width // count, sheet.height, OUT / name, uid(name + '/layer')
        frames, keys, box = [], [], None
        for i in range(count):
            f, im = uid(f'{name}/{i}'), sheet.crop((i * w, 0, i * w + w, h))
            (folder / 'layers' / f).mkdir(parents=True, exist_ok=True)
            im.save(folder / f'{f}.png', optimize=True)
            im.save(folder / 'layers' / f / f'{layer}.png', optimize=True)
            b = im.getchannel('A').getbbox() or (0, 0, w, h)
            box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
            frames.append(f'    {{"$GMSpriteFrame":"v1","%Name":"{f}","name":"{f}","resourceType":"GMSpriteFrame","resourceVersion":"2.0",}},')
            keys.append(f'            {{"$Keyframe<SpriteFrameKeyframe>":"","Channels":{{"0":{{"$SpriteFrameKeyframe":"","Id":{{"name":"{f}","path":"sprites/{name}/{name}.yy",}},"resourceType":"SpriteFrameKeyframe","resourceVersion":"2.0",}},}},'
                        f'"Disabled":false,"id":"{uid(f"{name}/key{i}")}","IsCreationKey":false,"Key":{i}.0,"Length":1.0,"resourceType":"Keyframe<SpriteFrameKeyframe>","resourceVersion":"2.0","Stretch":false,}},')
        nl = '\n'
        slices = 'null' if nine is None else ('{"$GMNineSliceData":"","bottom":%d,"enabled":true,"guideColour":[4294902015,4294902015,4294902015,4294902015,],"highlightColour":1728023040,"highlightStyle":0,"left":%d,'
                                              '"resourceType":"GMNineSliceData","resourceVersion":"2.0","right":%d,"tileMode":[0,0,0,0,0,],"top":%d,}' % (nine[3], nine[0], nine[2], nine[1]))
        text = f'''{{
  "$GMSprite":"v2",
  "%Name":"{name}",
  "bboxMode":0,
  "bbox_bottom":{box[3] - 1},
  "bbox_left":{box[0]},
  "bbox_right":{box[2] - 1},
  "bbox_top":{box[1]},
  "collisionKind":1,
  "collisionTolerance":0,
  "DynamicTexturePage":false,
  "edgeFiltering":false,
  "For3D":{str(separate).lower()},
  "frames":[
{nl.join(frames)}
  ],
  "gridX":0,
  "gridY":0,
  "height":{h},
  "HTile":false,
  "layers":[
    {{"$GMImageLayer":"","%Name":"{layer}","blendMode":0,"displayName":"default","isLocked":false,"name":"{layer}","opacity":100.0,"resourceType":"GMImageLayer","resourceVersion":"2.0","visible":true,}},
  ],
  "name":"{name}",
  "nineSlice":{slices},
  "origin":9,
  "parent":{{"name":"Sprites","path":"folders/Demo/Sprites.yy",}},
  "preMultiplyAlpha":false,
  "resourceType":"GMSprite",
  "resourceVersion":"2.0",
  "sequence":{{
    "$GMSequence":"v1",
    "%Name":"{name}",
    "autoRecord":true,
    "backdropHeight":768,
    "backdropImageOpacity":0.5,
    "backdropImagePath":"",
    "backdropWidth":1366,
    "backdropXOffset":0.0,
    "backdropYOffset":0.0,
    "events":{{"$KeyframeStore<MessageEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MessageEventKeyframe>","resourceVersion":"2.0",}},
    "eventStubScript":null,
    "eventToFunction":{{}},
    "length":{count}.0,
    "lockOrigin":false,
    "moments":{{"$KeyframeStore<MomentsEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MomentsEventKeyframe>","resourceVersion":"2.0",}},
    "name":"{name}",
    "playback":1,
    "playbackSpeed":{fps}.0,
    "playbackSpeedType":0,
    "resourceType":"GMSequence",
    "resourceVersion":"2.0",
    "seqHeight":{h}.0,
    "seqWidth":{w}.0,
    "showBackdrop":true,
    "showBackdropImage":false,
    "timeUnits":1,
    "tracks":[
      {{"$GMSpriteFramesTrack":"","builtinName":0,"events":[],"inheritsTrackColour":true,"interpolation":1,"isCreationTrack":false,"keyframes":{{"$KeyframeStore<SpriteFrameKeyframe>":"","Keyframes":[
{nl.join(keys)}
          ],"resourceType":"KeyframeStore<SpriteFrameKeyframe>","resourceVersion":"2.0",}},"modifiers":[],"name":"frames","resourceType":"GMSpriteFramesTrack","resourceVersion":"2.0","spriteId":null,"trackColour":0,"tracks":[],"traits":0,}},
    ],
    "visibleRange":null,
    "volume":1.0,
    "xorigin":{ox},
    "yorigin":{oy},
  }},
  "swatchColours":null,
  "swfPrecision":0.5,
  "textureGroupId":{{"name":"{group}","path":"texturegroups/{group}",}},
  "type":0,
  "VTile":false,
  "width":{w},
}}'''
        (folder / f'{name}.yy').write_text(text, encoding='utf-8', newline='\n')
        print(name, w, h, count)


main()
