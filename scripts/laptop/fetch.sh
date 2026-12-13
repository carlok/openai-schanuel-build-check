#!/bin/bash
# network on; runs only git, elan, Lake and Mathlib's cache tool, no OpenAI code
set -euo pipefail
export ELAN_HOME=/work/elan; mkdir -p /work/trial; cd /work
SHA=0a7d702ba75db81ba09de7600adeefcd637588c1
git init -q src; cd src; git remote add origin https://github.com/openai/math.git
git config core.sparseCheckout true; git config core.sparseCheckoutCone false
sed 's#^#/#' /in/closure.txt > .git/info/sparse-checkout
git fetch -q --depth 1 --filter=blob:none origin $SHA
git checkout -q FETCH_HEAD; git rev-parse HEAD
cd /work; mv src/lean/OAI src/lean/ComparatorChallenges trial/; rm -rf src
find trial -name '*.lean' | wc -l; find trial -name '*.lean' -print0 | xargs -0 cat | wc -l
cp /in/lakefile.toml trial/; echo leanprover/lean4:v4.34.1 > trial/lean-toolchain
cd trial; lean --version; MATHLIB_NO_CACHE_ON_UPDATE=1 lake update 2>&1 | tail -5
lake exe cache get 2>&1 | tail -3; rm -rf ~/.cache/mathlib
du -sh /work/elan .lake/packages; df -h /work | tail -1; echo FETCH_OK
