#!/bin/bash
# From the laptop: sends the C++ sources to the Mac and tests it there
cd "$(dirname "$0")/../.."; S="source/GMBasisTextures_gml/extensions/GMBasisTextures/source/src source/GMBasisTextures_gml/extensions/GMBasisTextures/source/third_party"
tar cf - tests $S | ssh macmini 'mkdir -p ~/Github/GMBasisTextures && cd ~/Github/GMBasisTextures && rm -rf '$S' && tar xf -' && ssh macmini "SAN=$SAN bash ~/Github/GMBasisTextures/tests/run.sh $*"
