#!/bin/bash
# Runs on the RunPod CPU pod (x86_64 Ubuntu). Finish the build of OpenAI's Schanuel development
# from the laptop's state, then compile Join.lean and print the axioms. Log: /workspace/oai/pod.log
set -u
exec > >(tee -a /workspace/oai/pod.log) 2>&1
cd /workspace/oai
echo "== start $(date -u +%FT%TZ) on $(uname -m), $(nproc) vCPU, $(free -g | awk '/Mem/{print $2}') GB"
sha256sum -c SHA256SUMS || { echo "TAR CHECKSUM FAILED"; exit 1; }

# 1. tools: git, curl, elan (official installer); toolchain from lean-toolchain
command -v git >/dev/null && command -v curl >/dev/null || { apt-get update -qq && apt-get install -y -qq git curl >/dev/null; }
[ -x "$HOME/.elan/bin/elan" ] || curl -sSfL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh | sh -s -- -y --default-toolchain none >/dev/null
export PATH="$HOME/.elan/bin:$PATH"

# 2. unpack sources + compiled OpenAI modules (no packages, no ARM toolchain)
mkdir -p trial && cd trial
[ -e lakefile.toml ] || tar -xzf ../oai-trial-state.tar.gz
lean --version

# 3. Mathlib at the pinned revision, from Mathlib's cache
lake exe cache get 2>&1 | tail -2

# 4. portability check: an OpenAI module built on the laptop must count as up to date here
t=$(date +%s); timeout 300 lake build OAI.NumberTheory.Transcendence.Geo.Log.DR 2>&1 | tail -2
echo "check took $(( $(date +%s)-t ))s (should be seconds; a rebuild means traces were not accepted)"
[ $(( $(date +%s)-t )) -lt 120 ] || { echo "STOP: laptop modules not accepted on this machine; not rebuilding from scratch without a decision"; exit 2; }
missing=$(sed -e 's#^lean/##' -e 's#\.lean$##' ../closure.txt | while read p; do [ -e ".lake/build/lib/lean/$p.olean" ] || echo x; done | wc -l)
echo "missing modules: $missing"

# 5. build; Lake's concurrency follows LEAN_NUM_THREADS; retry with fewer after an OOM kill
( while sleep 30; do echo "$(date -u +%T) $(ps -eo rss=,args= | awk '/lean/ && /\.lean/ {s+=$1; n++} END{print n+0, int(s/1048576)"GB"}') free $(free -g | awk '/Mem/{print $7}')GB"; done ) > /workspace/oai/mem.log &
W=$!; S=$(date +%s); rc=1
for T in 3 2 1 1; do
  LEAN_NUM_THREADS=$T lake build OAI.NumberTheory.Transcendence.Schanuel > /workspace/oai/build-$T.log 2>&1; rc=$?
  echo "threads $T: rc $rc after $(( $(date +%s)-S ))s; built $(grep -c 'Built OAI' /workspace/oai/build-$T.log); errors $(grep -c '^error' /workspace/oai/build-$T.log); sorry $(grep -c 'uses .sorry' /workspace/oai/build-$T.log)"
  grep '^error' /workspace/oai/build-$T.log | grep -v 'code 137' | head -5 | cut -c1-300
  [ $rc = 0 ] && break
done
kill $W

# 6. join + axioms
if [ $rc = 0 ]; then
  lake env lean ../Join.lean > /workspace/oai/join.log 2>&1; echo "join rc $?"
  grep -v push_neg /workspace/oai/join.log | tail -12
fi
echo "== end $(date -u +%FT%TZ) rc $rc"
