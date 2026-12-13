#!/usr/bin/env python3
"""
Port MIAOW's VCS DirectC call sites to Icarus Verilog conventions.

VCS DirectC: .v/.vp files contain `extern "C" void f(...);` declarations
and call f(...) bare from Verilog. Icarus needs system tasks/functions,
which our generated VPI shim registers as $c_<name>.

This script rewrites the four DirectC files:
  - deletes `extern "C" ...;` lines (and `extern "C" {`-style block heads)
  - rewrites bare calls of the known C functions to $c_<name>(...)
Run from anywhere; idempotent.
"""
import re, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__)))
from gen_shim import parse_headers

ROOT = os.path.expanduser("~/Desktop/gpu-dev/meow-gpu")
FILES = [
    "src/verilog/tb/gpu_tb.v",
    "src/verilog/tb/dispatcher_wrapper/dispatcher_soft.v",
    "src/verilog/tb/dispatcher_wrapper/dispatcher_hard_host.v",
    "src/verilog/rtl/tracemon/tracemon.vp",
]

def main():
    names = sorted({f[0] for f in parse_headers()}, key=len, reverse=True)
    changed = 0
    for rel in FILES:
        path = os.path.join(ROOT, rel)
        text = open(path, encoding="utf-8").read()
        orig = text
        # strip extern "C" declarations (may span multiple lines up to the ';')
        text = re.sub(r'extern\s+"C"[^;]*;\n', "", text)
        # rename bare calls; skip already-prefixed $c_ forms
        for n in names:
            text = re.sub(r"(?<![\$\w])%s\(" % n, "$c_%s(" % n, text)
        if text != orig:
            open(path, "w", encoding="utf-8").write(text)
            changed += 1
            print("patched", rel)
        else:
            print("unchanged", rel)
    print("%d files changed" % changed)

if __name__ == "__main__":
    main()
