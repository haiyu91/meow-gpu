# MEOW-GPU

MEOW-GPU is a derivative of [MIAOW](https://github.com/VerticalResearchGroup/miaow),
the open-source implementation of the AMD Southern Islands GPU ISA
(Vertical Research Group, University of Wisconsin-Madison).

## Why this fork exists

Upstream MIAOW builds and simulates only with Synopsys VCS (its Verilog calls
C testbench helpers directly — the "DirectC" feature). This fork ports the
whole project to **Icarus Verilog**, so the GPU can be built and simulated
with a fully open-source toolchain.

## What was changed (vs upstream master)

All changes live in `scripts/iverilog-port/` plus a handful of RTL/TB patches:

| Change | Files |
|--------|-------|
| VPI shim auto-generated from `wave.h`/`tracemon.h`: registers 60 C helper functions as `$c_*` system functions/tasks | `scripts/iverilog-port/gen_shim.py` → `vpi_shim.c` |
| Rewrites VCS DirectC call sites (bare `f(...)` → `$c_f(...)`, drops `extern "C"` lines) | `scripts/iverilog-port/port_iverilog.py` |
| Full-GPU + module build flow replacing VCS | `scripts/iverilog-port/build_iverilog.sh` |
| Unit-test runner (siagen kernels + gold-trace compare) without VCS | `scripts/iverilog-port/run_unit_test.sh` |
| `mem2tracemon_store_en` widened to `[3:0]` (VCS tolerated a scalar/index mismatch) | `src/verilog/rtl/tracemon/tracemon.vp` |
| Invalid `NUMOFCU` parameter override on the `memory` instance removed | `src/verilog/tb/gpu_tb.v` |
| `$vcdplus*` (VCS) → `$dumpfile`/`$dumpvars` (IEEE VCD) in all testbenches | `src/verilog/tb/*/*.v` |

## Building

Requirements: Icarus Verilog ≥ 13, clang, perl, make.

```sh
./scripts/iverilog-port/build_iverilog.sh        # full GPU → src/verilog/build/meow_sim
```

Notes:
- `ivl` can take 10+ minutes and several GB of RAM; build with a raised
  stack limit (`ulimit -s 65532`) if you see segfaults in `ivl`.
- The VPI shim (`build/meow_shim.vpi`) is compiled automatically.

### Verilator (alternative, much faster simulation)

Requirements: Verilator ≥ 5.054, clang/clang++, python3, perl, make.

```sh
ulimit -s 65532                                  # 8 MB default stack is not enough
./scripts/iverilog-port/build_verilator.sh       # full GPU → src/verilog/obj_dir/build/meow_verilator
cd src/verilog && ./obj_dir/build/meow_verilator +KILLTIME=60000
```

Verilator cannot bind runtime-registered VPI system functions, so the same
`$c_*` helper calls are bound through DPI-C instead: `gen_shim.py` also
emits `dpi_imports.v` (import declarations) and `dpi_shim.c` (`extern "C"`
wrappers around the original `wave.c`/`tracemon.c` helpers).

## Running

```sh
# one unit test (gold traces live in src/sw/miaow_unit_tests/<test>/)
./scripts/iverilog-port/run_unit_test.sh test_000_mov_b32

# full-GPU simulation of a kernel
cd src/verilog && vvp build/meow_sim +KILLTIME=60000
```

## License

Original work Copyright (c) 2014, Vertical Research Group, University of
Wisconsin-Madison (BSD 3-clause — see `COPYING`). Port changes carry the
same license. The name MEOW-GPU is used without endorsement from the
original authors, per BSD 3-clause clause 3.
