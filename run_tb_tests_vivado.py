#!/usr/bin/env python3
"""
Runs all .asm test files in tb/ one after another in the behavioral CPU,
using the Vivado simulator (xsim batch flow) instead of nvc.

Per asm file:
  1. swaps the init_memory(...) path in src/RISCV.vhd (same as the nvc runner),
  2. compiles with xvhdl, elaborates with xelab, runs with `xsim -R`,
  3. classifies the result with the SAME EXPECT/UNEXPECT/EXPECT_FAIL tables.

The tables and helpers are imported from run_tb_tests.py, so both runners
always verify against identical expectations. Keep this file next to
run_tb_tests.py.

Requirements:
  * Vivado's bin directory on PATH first, e.g.
        source /opt/Xilinx/Vivado/<version>/settings64.sh        (Linux)
        set PATH=C:\\Xilinx\\Vivado\\<version>\\bin;%PATH%         (Windows)
    (or export XILINX_VIVADO=/path/to/Vivado/<version>)
  * Vivado tool startup is slower than nvc: expect roughly 15-40 s per test.

Negative tests abort via `severity failure` at simulation start; xsim stops
and exits nonzero, which is classified as "expected abort".

Usage:  python3 run_tb_tests_vivado.py
"""

import os
import pathlib
import re
import shutil
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from run_tb_tests import (                                    # noqa: E402
    BASE, RISCV, TB, TRACE, SOURCES,
    EXPECT_FAIL, ABORT_MSG, check_trace, dump_trace, set_init_file,
)

# --------------------------------------------------------------------------
# Vivado tool locations and knobs
# --------------------------------------------------------------------------

def find_tool(name):
    exe = shutil.which(name)
    if exe:
        return exe
    xv = os.environ.get("XILINX_VIVADO")          # set by settings64.sh
    if xv:
        # shutil.which resolves .bat/.exe via PATHEXT on Windows, so this
        # picks the right launcher instead of the Unix xvhdl shell script
        return shutil.which(name, path=str(pathlib.Path(xv) / "bin"))
    return None


XVHDL = find_tool("xvhdl")
XELAB = find_tool("xelab")
XSIM  = find_tool("xsim")

# xelab top unit: entity(architecture) in src/RISCV.vhd. Plain "riscv" works
# (single architecture) and is safe with the .bat argument parsing on
# Windows; override with the XELAB_TOP env var if needed.
TOP  = os.environ.get("XELAB_TOP", "riscv")
SNAP = "riscv_sim"

TIMEOUT_COMPILE_S = 600        # xvhdl
TIMEOUT_ELAB_S    = 600        # xelab
TIMEOUT_RUN_S     = 180        # xsim

# artifacts the Vivado tools leave in the repo root
ARTIFACT_DIRS  = [BASE / "xsim.dir", BASE / ".Xil"]
ARTIFACT_GLOBS = ["*.wdb", "*.pb", "xvhdl.jou", "xvhdl.log",
                  "xelab.jou", "xelab.log", "xsim.jou", "xsim.log",
                  "webtalk.jou", "webtalk.log"]


def run_step(cmd, timeout):
    """Run one Vivado CLI step in the repo root. Returns (rc, output)."""
    try:
        proc = subprocess.run(
            cmd, cwd=BASE, timeout=timeout, capture_output=True, text=True,
            errors="replace",
        )
        return proc.returncode, proc.stdout + proc.stderr
    except subprocess.TimeoutExpired:
        return None, f"TIMEOUT after {timeout}s: {' '.join(cmd[:2])} ..."


def wipe_vivado_artifacts():
    for d in ARTIFACT_DIRS:
        if d.is_dir():
            shutil.rmtree(d)
    for pat in ARTIFACT_GLOBS:
        for f in BASE.glob(pat):
            f.unlink()


def run_one(asm_path):
    """
    compile -> elaborate -> simulate for one test.
    Returns (rc, output, stage) where stage names the failing step.
    """
    # fresh library/snapshot per test so no stale units survive
    wipe_vivado_artifacts()
    # stale trace from the previous test must not leak into this one
    TRACE.unlink(missing_ok=True)

    # --2008 is required: the sources use VHDL-2008 (to_hex_string,
    # to_binary_string); xvhdl would otherwise default to VHDL-1993
    rc, out = run_step([XVHDL, "--2008"] + [str(s) for s in SOURCES],
                       TIMEOUT_COMPILE_S)
    if rc != 0 or rc is None:
        return rc, out, "compile (xvhdl)"

    rc, out = run_step([XELAB, TOP, "-s", SNAP], TIMEOUT_ELAB_S)
    if rc != 0 or rc is None:
        return rc, out, "elaborate (xelab)"

    rc, out = run_step([XSIM, SNAP, "-R"], TIMEOUT_RUN_S)
    return rc, out, "simulate (xsim)"


def main() -> int:
    if not (XVHDL and XELAB and XSIM):
        print("Vivado simulator tools not found: xvhdl / xelab / xsim")
        print("Put the Vivado 'bin' directory on PATH first, e.g.")
        print("    source /opt/Xilinx/Vivado/<version>/settings64.sh")
        print("or export XILINX_VIVADO=/path/to/Vivado/<version>")
        return 1

    asm_files = sorted(TB.rglob("*.asm"))
    if not asm_files:
        print(f"No .asm files found in {TB}")
        return 1

    original = RISCV.read_text(encoding="utf-8")
    results = []

    try:
        for asm in asm_files:
            rel = asm.relative_to(TB).as_posix()
            print(f"--- {rel} " + "-" * max(1, 50 - len(rel)))
            set_init_file(asm)
            rc, out, stage = run_one(asm)
            expected_fail = rel in EXPECT_FAIL

            missing = []
            if rc == 0 and not expected_fail:
                missing = check_trace(rel)

            # a `severity failure` report also shows up as 'Failure' in the
            # xsim console even if the exit code could not be relied on;
            # but only a failure during simulation counts as the intended
            # abort - compile/elaborate errors must fail the test
            sim = stage == "simulate (xsim)"
            aborted = rc is not None and sim and (
                rc != 0 or re.search(r"(?im)^\s*(Failure|ERROR|FATAL)", out)
            )

            if rc is None:                                    # timeout
                status = "FAIL"
            elif aborted and expected_fail:
                pat = ABORT_MSG.get(rel)
                if pat is None or re.search(pat, out, re.IGNORECASE):
                    status = "PASS (expected abort)"
                else:
                    status = "FAIL (aborted for wrong reason)"
            elif aborted:
                status = f"FAIL (aborted in {stage})"
            elif rc is not None and rc != 0:
                # compile/elaborate error: always a fail, never an "abort"
                status = f"FAIL (error in {stage})"
            elif expected_fail:
                status = "FAIL (should have aborted!)"
            elif missing:
                status = "FAIL (trace mismatch)"
            else:
                status = "PASS"

            results.append((rel, status))
            tail = "\n".join(out.strip().splitlines()[-5:])
            print(f"    {status}")
            if status.startswith("FAIL"):
                print("    " + tail.replace("\n", "\n    "))
                for m in missing:
                    print(f"    {m}")
                if missing:
                    dump_trace()

            # show useful assert messages even on expected failure
            if expected_fail and aborted:
                print("    " + tail.replace("\n", "\n    "))
    finally:
        RISCV.write_text(original, encoding="utf-8", newline="\n")
        wipe_vivado_artifacts()
        TRACE.unlink(missing_ok=True)
        print(f"\n(Restored original {RISCV.name}, removed Vivado artifacts)")

    print("\n================ SUMMARY ================")
    failed = 0
    for name, status in results:
        print(f"  {status:24s} {name}")
        if status.startswith("FAIL"):
            failed += 1
    print(f"  {len(results) - failed}/{len(results)} passed")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
