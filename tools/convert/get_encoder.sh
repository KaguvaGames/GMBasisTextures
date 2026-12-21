#!/bin/bash
# Fetches the encoder of Basis Universal 2.50 from its official repository, to compile gmbasis
set -e
cd "$(dirname "$0")"
git clone --depth 1 --branch v2_50 https://github.com/BinomialLLC/basis_universal.git basis_universal
test "$(git -C basis_universal rev-parse HEAD)" = 9bebe16726b3a61c8c213eeee3b7cffb462ef34e || { echo "this is not the expected version"; exit 1; }
