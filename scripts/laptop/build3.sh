#!/bin/bash
# no network; build the missing modules one at a time, then the target, Join and the axioms
export ELAN_HOME=/work/elan LEAN_NUM_THREADS=1; cd /work/trial
(getent hosts github.com && echo NETWORK_UP) || echo "network: none"
( while sleep 10; do ps -eo rss=,args= | awk '/lean/ && /\.lean/ {s+=$1; if($1>m)m=$1; n++} END{print systime(), n+0, int(m/1024), int(s/1024)}'; done ) > /work/mem3.log &
W=$!; S=$(date +%s)
miss=$(sed -e 's#^lean/##' -e 's#\.lean$##' /in/closure.txt | while read p; do [ -e ".lake/build/lib/lean/$p.olean" ] || echo "$p" | tr / .; done)
echo "missing $(echo "$miss" | grep -c .)"
for m in $miss; do
  p=$(echo $m | tr . /); [ -e ".lake/build/lib/lean/$p.olean" ] && continue
  t=$(date +%s); lake build "$m" > /work/b3-one.log 2>&1; r=$?
  echo "$m rc $r $(( $(date +%s)-t ))s peak $(awk '{if($3>x)x=$3} END{print x}' /work/mem3.log)MB"
  [ $r = 0 ] || grep -m3 '^error' /work/b3-one.log | cut -c1-300
  cat /work/b3-one.log >> /work/build-3.log
done
lake build OAI.NumberTheory.Transcendence.Schanuel > /work/build-final.log 2>&1; rc=$?
kill $W
echo "final: rc $rc after $(( $(date +%s)-S ))s; errors $(grep -c '^error' /work/build-final.log); sorry $(grep -c 'uses .sorry' /work/build-final.log)"
grep -m6 '^error' /work/build-final.log | cut -c1-300
if [ $rc = 0 ]; then
  echo "--- join"; lake env lean /in/Join.lean 2>&1 | grep -v push_neg | tail -12; echo "join rc ${PIPESTATUS[0]}"
fi
echo "peak $(( $(cat /sys/fs/cgroup/memory.peak) >> 20 )) MB"; grep oom /sys/fs/cgroup/memory.events; echo BUILD3_END
