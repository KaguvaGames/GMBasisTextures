"""Run by tools/mac/extgen.sh: writes GMBasisTexturesWeb.yy again and checks what extgen made of GMBasisTextures.yy."""
import json, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
subprocess.check_call([sys.executable, str(ROOT / 'tools/make_web_yy.py')])
E = ROOT / 'source/GMBasisTextures_gml/extensions/GMBasisTextures'
yy = json.loads(re.sub(r',(\s*[}\]])', r'\1', (E / 'GMBasisTextures.yy').read_text(encoding='utf-8')))
names = [f['name'] for f in yy['files'][0]['functions']]
assert '__basis_native_version' in names and 'KTX2' in yy['description'], 'GMBasisTextures.yy is not as it should be'
print(yy['extensionVersion'], len(names), 'native functions')
