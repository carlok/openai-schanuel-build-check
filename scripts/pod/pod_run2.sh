#!/bin/bash
# Second stage: the two heaviest modules were OOM-killed (137) when built side by side under the 128 GB cgroup.
# Wait for the current lake pass to end, build each heavy module alone, then the full target, Join and axioms.
export PATH=$HOME/.elan/bin:$PATH
cd /workspace/oai/trial || exit 1
command -v lake || { echo "no lake"; exit 1; }
L=/workspace/oai/pod2.log; exec >> $L 2>&1
echo "== stage 2 start $(date -u +%FT%TZ)"
( while true; do echo "$(date -u +%T) cg=$(( $(cat /sys/fs/cgroup/memory.current 2>/dev/null || echo 0)/1073741824 ))GB $(ps -eo rss,args --sort=-rss | awk '/bin\/lean /{printf "%dGB:%s ", $1/1048576, $3}' | sed 's#/workspace/oai/trial/OAI/NumberTheory/Transcendence/##g')"; sleep 60; done ) > /workspace/oai/mem2.log 2>&1 &
W=$!
while pgrep -f "lake build OAI.NumberTheory.Transcendence.Schanuel" > /dev/null; do sleep 30; done
echo "first pass ended $(date -u +%T): built $(grep -c 'Built OAI' /workspace/oai/build-3.log), errors: $(grep '^error' /workspace/oai/build-3.log | sort | uniq -c | tr '\n' ' ')"
P=OAI.NumberTheory.Transcendence.Deep.Absolute
for M in PPOmegaAction PPProjective; do
  s=$(date +%s)
  LEAN_NUM_THREADS=4 lake build $P.$M > /workspace/oai/build-$M.log 2>&1; rc=$?
  echo "$M alone: rc $rc after $(( $(date +%s)-s ))s"; grep '^error' /workspace/oai/build-$M.log | head -3 | cut -c1-300
done
s=$(date +%s)
LEAN_NUM_THREADS=2 lake build OAI.NumberTheory.Transcendence.Schanuel > /workspace/oai/build-final.log 2>&1; rc=$?
echo "full target: rc $rc after $(( $(date +%s)-s ))s; built $(grep -c 'Built OAI' /workspace/oai/build-final.log); errors $(grep -c '^error' /workspace/oai/build-final.log); sorry $(grep -c 'uses .sorry' /workspace/oai/build-final.log)"
grep '^error' /workspace/oai/build-final.log | head -5 | cut -c1-300
if [ $rc = 0 ]; then
  lake env lean ../Join.lean > /workspace/oai/join.log 2>&1; echo "join rc $?"
  grep -v push_neg /workspace/oai/join.log | tail -12
fi
kill $W
echo "== stage 2 end $(date -u +%FT%TZ) rc $rc"
