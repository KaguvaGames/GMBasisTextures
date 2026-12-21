"""Writes GMBasisTexturesWeb.yy from the functions of GMBasisTexturesWeb.js: python tools/make_web_yy.py"""
import json, pathlib, re

EXT = pathlib.Path(__file__).resolve().parents[1] / 'source/GMBasisTextures_gml/extensions/GMBasisTexturesWeb'
TEXT = {'name', 'what'}
RETURNS_TEXT = {'__basis_web_formats', '__basis_web_inspect', '__basis_web_message', '__basis_web_empty'}
HTML5 = 17179869216
functions = []
for name, args in re.findall(r'^function (\w+)\((.*?)\)', (EXT / 'GMBasisTexturesWeb.js').read_text(encoding='utf-8'), re.M):
    args = [a.strip() for a in args.split(',') if a.strip()]
    functions.append({"$GMExtensionFunction": "", "%Name": name, "argCount": 0, "args": [1 if a in TEXT else 2 for a in args], "documentation": "", "externalName": name, "help": "", "hidden": True,
                      "kind": 5, "name": name, "resourceType": "GMExtensionFunction", "resourceVersion": "2.0", "returnType": 1 if name in RETURNS_TEXT else 2})
empty = {k: None for k in ("androidactivityinject", "androidinject", "androidmanifestinject", "gradleinject", "iosplistinject", "tvosplistinject", "options")}
yy = {"$GMExtension": "", "%Name": "GMBasisTexturesWeb", "androidactivityinject": None, "androidclassname": "", "androidcodeinjection": "", "androidinject": None, "androidmanifestinject": None, "androidPermissions": [],
      "androidProps": False, "androidsourcedir": "", "author": "Kaguva Games", "classname": "", "copyToTargets": HTML5, "description": "", "exportToGame": True, "extensionVersion": "1.0.0",
      "files": [{"$GMExtensionFile": "v1", "%Name": "", "constants": [], "copyToTargets": HTML5, "filename": "GMBasisTexturesWeb.js", "final": "", "functions": functions, "init": "", "kind": 5, "name": "", "origname": "",
                 "ProxyFiles": [], "resourceType": "GMExtensionFile", "resourceVersion": "2.0", "uncompress": False, "usesRunnerInterface": False}],
      "gradleinject": None, "hasConvertedCodeInjection": True, "helpfile": "", "HTML5CodeInjection": "", "html5Props": False, "IncludedResources": [], "installdir": "", "iosCocoaPodDependencies": "", "iosCocoaPods": "",
      "ioscodeinjection": "", "iosdelegatename": "", "iosplistinject": None, "iosProps": False, "iosSystemFrameworkEntries": [], "iosThirdPartyFrameworkEntries": [], "license": "", "maccompilerflags": "", "maclinkerflags": "",
      "macsourcedir": "", "name": "GMBasisTexturesWeb", "options": [], "optionsFile": "options.json", "packageId": "", "parent": {"name": "GMBasisTextures", "path": "GMBasisTextures.yyp"}, "productId": "", "resourceType": "GMExtension",
      "resourceVersion": "2.0", "sourcedir": "", "supportedTargets": -1, "tvosclassname": None, "tvosCocoaPodDependencies": "", "tvosCocoaPods": "", "tvoscodeinjection": "", "tvosdelegatename": "", "tvosmaccompilerflags": "",
      "tvosmaclinkerflags": "", "tvosplistinject": None, "tvosProps": False, "tvosSystemFrameworkEntries": [], "tvosThirdPartyFrameworkEntries": []}
(EXT / 'GMBasisTexturesWeb.yy').write_text(json.dumps(yy, indent=2) + '\n', encoding='utf-8', newline='\n')
print(len(functions), 'functions')
