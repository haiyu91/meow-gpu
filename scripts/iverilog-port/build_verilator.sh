#!/bin/zsh
# Build MEOW-GPU full-GPU simulation with Verilator (--binary).
# Reuses the same source list as the iverilog flow. The VPI shim
# (vpi_shim.c + wave.c + tracemon.c) is passed as C sources so its
# vlog_startup_routines registration runs at simulation init.
set -e
cd "$(dirname "$0")/../../src/verilog"
OUT=${OUT:-build/meow_verilator}

mkdir -p build
echo "== compiling full GPU with verilator =="
verilator --binary --timing -O2 -o "$OUT" \
  --timescale 1ns/1ns \
  --top-module gpu_tb \
  -Wno-fatal -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-PINMISSING \
  -Wno-UNOPTFLAT -Wno-CASEINCOMPLETE -Wno-lint \
  -y rtl/common/build \
  rtl/common/global_definitions.v rtl/common/issue_definitions.v \
  rtl/alu/alu_definitions.v rtl/lsu/lsu_definitions.v rtl/decode/decode_definitions.v \
  ../../scripts/iverilog-port/dpi_imports.v \
  ../../scripts/iverilog-port/dpi_shim.c tb/wave.c rtl/tracemon/tracemon.c \
  -CFLAGS -I../../src/verilog/tb -CFLAGS -Irtl/tracemon \
  tb/*.v tb/dispatcher_wrapper/*.v \
  rtl/compute_unit/build/*.v rtl/decode/build/*.v rtl/exec/build/*.v \
  rtl/fetch/build/*.v rtl/instr_buffer/build/*.v rtl/issue/build/*.v \
  rtl/lsu/build/*.v rtl/memory/build/*.v rtl/salu/build/*.v \
  rtl/sgpr/build/*.v rtl/alu/build/*.v rtl/simd/build/*.v rtl/simf/build/*.v \
  rtl/rfa/build/*.v rtl/tracemon/build/*.v rtl/vgpr/build/*.v \
  rtl/wavepool/build/*.v rtl/dispatcher/build/*.v \
  2>&1 | tee /tmp/meow_verilator_build.log \
       | grep -vE '%Warning-(WIDTHEXPAND|WIDTHTRUNC|PINMISSING|UNOPTFLAT)' | tail -30
rc=${pipestatus[1]}
if [ "$rc" -ne 0 ]; then
  echo "== FAILED (rc=$rc); full log: /tmp/meow_verilator_build.log =="
  exit "$rc"
fi
echo "== done: $OUT (wrapper in obj_dir) =="
