#!/bin/zsh
# Run one MIAOW unit test (e.g. test_000_mov_b32) with the Icarus-built
# MEOW-GPU simulator, then compare against the gold trace.
# Usage: run_unit_test.sh [test_name]   (default: test_000_mov_b32)
set -e
TEST=${1:-test_000_mov_b32}
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SIM="$ROOT/src/verilog/build/meow_sim"
TD="$ROOT/src/sw/miaow_unit_tests/$TEST"

[ -x "$SIM" ] || { echo "ERROR: $SIM not built - run scripts/iverilog-port/build_iverilog.sh first"; exit 1; }
[ -d "$TD" ] || { echo "ERROR: test dir $TD missing"; exit 1; }

mkdir -p "$ROOT/build/tests/$TEST"
cp -r "$TD"/kernel_* "$ROOT/build/tests/$TEST/"
cd "$ROOT/build/tests/$TEST"

echo "== running $TEST under vvp =="
vvp "$SIM" +KILLTIME=60000 2>&1 | tee run.log | grep -E 'ERROR|error|Trace|FINISH|finish|pass|PASS|fail|FAIL' | head -30 || true

echo "== trace comparison =="
for k in kernel_*; do
  for g in "$k"/*_trace_*; do
    [ -f "$g" ] || continue
    name=$(basename "$g")
    echo "--- $name"
    perl "$ROOT/src/verilog/tb/tracefile_cmp.pl" "$g" "$k/tracemon_${name##*_trace_}.out" 2>&1 | tail -5 || true
  done
done
