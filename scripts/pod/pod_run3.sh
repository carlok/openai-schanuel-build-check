#!/bin/bash
# Stage 3 on the 256 GB memory-optimized pod, same network volume: install Lean, build the heavy module alone,
# then the rest of the target, then Join.lean (which prints the axioms).
L=/workspace/oai/pod3.log; exec >> $L 2>&1
echo "== stage 3 start $(date -u +%FT%TZ) on $(uname -m), $(nproc) vCPU, cgroup $(( $(cat /sys/fs/cgroup/memory.max)/1000000000 )) GB"
command -v git >/dev/null && command -v curl >/dev/null || { apt-get update -qq && apt-get install -y -qq git curl >/dev/null; }
[ -x "$HOME/.elan/bin/elan" ] || curl -sSfL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh | sh -s -- -y --default-toolchain none >/dev/null
export PATH="$HOME/.elan/bin:$PATH"
cd /workspace/oai/trial || exit 1
lean --version || exit 1
( while true; do echo "$(date -u +%T) cg=$(( $(cat /sys/fs/cgroup/memory.current)/1000000000 ))GB $(ps -eo rss,args --sort=-rss | awk '/bin\/lean /{printf "%dGB:%s ", $1/1000000, $3}' | sed 's#/workspace/oai/trial/OAI/NumberTheory/Transcendence/##g')"; sleep 60; done ) > /workspace/oai/mem3.log 2>&1 &
W=$!
s=$(date +%s)
LEAN_NUM_THREADS=4 lake build OAI.NumberTheory.Transcendence.Deep.Absolute.PPOmegaAction > /workspace/oai/build3-PPOmegaAction.log 2>&1; rc=$?
echo "PPOmegaAction alone: rc $rc after $(( $(date +%s)-s ))s"; grep '^error' /workspace/oai/build3-PPOmegaAction.log | head -3 | cut -c1-300
s=$(date +%s)
LEAN_NUM_THREADS=3 lake build OAI.NumberTheory.Transcendence.Schanuel > /workspace/oai/build3-final.log 2>&1; rc=$?
echo "full target: rc $rc after $(( $(date +%s)-s ))s; built $(grep -c 'Built OAI' /workspace/oai/build3-final.log); errors $(grep -c '^error' /workspace/oai/build3-final.log); sorry $(grep -c 'uses .sorry' /workspace/oai/build3-final.log)"
grep '^error' /workspace/oai/build3-final.log | head -5 | cut -c1-300
if [ $rc = 0 ]; then
  lake env lean ../Join.lean > /workspace/oai/join.log 2>&1; echo "join rc $?"
  grep -v push_neg /workspace/oai/join.log | tail -12
fi
kill $W
echo "== stage 3 end $(date -u +%FT%TZ) rc $rc"
