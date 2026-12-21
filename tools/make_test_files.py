"""Pictures that make_files.sh turns into the demo's and the self-test's .ktx2 files: python tools/make_test_files.py <folder>     needs Pillow"""
import pathlib, sys
from PIL import Image

ART, OUT = pathlib.Path(__file__).resolve().parents[1] / 'art', pathlib.Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
FOUR = [(230, 40, 40), (40, 200, 60), (40, 80, 230), (240, 220, 40)]


def quarters(w, h):
    im = Image.new('RGB', (w, h))
    for i, c in enumerate(FOUR):
        im.paste(c, ((i & 1) * w // 2, (i >> 1) * h // 2, w // 2 + (i & 1) * w // 2, h // 2 + (i >> 1) * h // 2))
    return im


quarters(64, 64).save(OUT / 'four.png')
quarters(30, 18).save(OUT / 'odd.png')
Image.new('RGB', (64, 64), FOUR[2]).save(OUT / 'blue.png')
# 2048 x 2048, as full as the page of a real game
hills, robots, tree, cloud = [Image.open(ART / f).convert('RGBA') for f in ('single/bg_hills.png', 'spr_robot_strip8.png', 'spr_tree.png', 'spr_cloud.png')]
big = Image.new('RGBA', (2048, 2048))
big.paste(hills, (0, 0))
big.paste(hills.transpose(Image.FLIP_LEFT_RIGHT).resize((768, 432), Image.LANCZOS), (1280, 0))
big.paste(robots.resize((2048, 256), Image.LANCZOS), (0, 720))
big.paste(robots.resize((1536, 192), Image.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT), (0, 976))
for i in range(5):
    big.paste(tree.resize((400, 500), Image.LANCZOS).rotate(i * 3), (i * 410, 1170))
for i in range(4):
    big.paste(cloud.resize((500, 250), Image.LANCZOS).rotate(i * 5), (i * 512, 1690))
for i in range(6):
    big.paste(robots.crop((i * 128, 0, i * 128 + 128, 128)), (1280 + i * 128, 440))
big.save(OUT / 'big.png', optimize=True)
hills.convert('RGB').save(OUT / 'hills.png', optimize=True)
