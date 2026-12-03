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
  * Python 3 and Vivado with the simulator tools installed.
  * On Windows, Vivado is detected automatically. Set XILINX_VIVADO to
    the directory containing Vivado's bin folder to select an installation.
  * On Linux, source Vivado's settings64.sh or set XILINX_VIVADO.
  * Vivado tool startup is slower than nvc: expect roughly 15-40 s per test.

Negative tests abort via `severity failure` at simulation start; xsim stops
and exits nonzero, which is classified as "expected abort".

Usage:  python run_tb_tests_vivado.py (Windows) or python3 run_tb_tests_vivado.py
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
    EXPECT_FAIL, ABORT_MSG, archive_trace, check_trace, dump_trace, set_init_file,
)

# --------------------------------------------------------------------------
# Vivado tool locations and knobs
# --------------------------------------------------------------------------

TOOL_NAMES = ("xvhdl", "xelab", "xsim")


def registered_vivado_roots():
    import winreg

    uninstall_key = r"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
    for hive in (winreg.HKEY_LOCAL_MACHINE, winreg.HKEY_CURRENT_USER):
        for view in (winreg.KEY_WOW64_64KEY, winreg.KEY_WOW64_32KEY):
            try:
                with winreg.OpenKey(hive, uninstall_key, 0, winreg.KEY_READ | view) as products:
                    for index in range(winreg.QueryInfoKey(products)[0]):
                        try:
                            key = winreg.EnumKey(products, index)
                            with winreg.OpenKey(products, key) as product:
                                name = winreg.QueryValueEx(product, "DisplayName")[0]
                                if not isinstance(name, str) or "vivado" not in name.casefold():
                                    continue
                                location = winreg.QueryValueEx(product, "InstallLocation")[0]
                        except OSError:
                            continue
                        if isinstance(location, str) and location.strip():
                            yield pathlib.Path(os.path.expandvars(location.strip().strip('"')))
            except OSError:
                continue


def windows_vivado_bins():
    drives = getattr(os, "listdrives", lambda: [os.environ.get("SystemDrive", "C:") + "\\"])
    parents = (pathlib.Path(drive) for drive in drives())
    common_roots = [parent / label for parent in parents for label in ("AMDDesignTools", "Xilinx", "AMD")]
    if os.environ.get("ProgramFiles"):
        program_files = pathlib.Path(os.environ["ProgramFiles"])
        common_roots.extend(program_files / label for label in ("AMDDesignTools", "Xilinx", "AMD"))

    roots = dict.fromkeys([*registered_vivado_roots(), *common_roots])
    # Older installers use Vivado/<version>, newer ones use <version>/Vivado.
    for root in roots:
        yield root / "bin"
        for layout in ("20??.*/Vivado/bin", "Vivado/20??.*/bin", "20??.*/bin"):
            try:
                yield from sorted(root.glob(layout), reverse=True)
            except OSError:
                continue


def tools_in(directory):
    if os.name != "nt":
        return tuple(shutil.which(name, path=str(directory)) for name in TOOL_NAMES)

    tools = []
    for name in TOOL_NAMES:
        launchers = (directory / (name + ext) for ext in (".bat", ".exe", ".cmd"))
        tools.append(next((str(file) for file in launchers if file.is_file()), None))
    return tuple(tools)


def find_vivado_tools():
    if os.environ.get("XILINX_VIVADO"):
        tools = tools_in(pathlib.Path(os.environ["XILINX_VIVADO"]) / "bin")
        if all(tools):
            return tools

    tools = tuple(shutil.which(name) for name in TOOL_NAMES)
    if all(tools) and (os.name != "nt" or len({pathlib.Path(tool).parent for tool in tools}) == 1):
        return tools

    if os.name == "nt":
        for directory in windows_vivado_bins():
            tools = tools_in(directory)
            if all(tools):
                return tools

    return (None, None, None)


XVHDL, XELAB, XSIM = find_vivado_tools()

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
    env = None
    if os.name == "nt":
        tool_dir = pathlib.Path(cmd[0]).resolve().parent
        if tool_dir.name.casefold() == "bin":
            env = dict(os.environ, XILINX_VIVADO=str(tool_dir.parent))
    try:
        proc = subprocess.run(
            cmd, cwd=BASE, timeout=timeout, capture_output=True, text=True,
            errors="replace", env=env,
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

    # xvhdl defaults to VHDL-1993; the sources use VHDL-2008.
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
        print("Set XILINX_VIVADO to the installation directory containing Vivado's bin folder.")
        return 1

    print(f"Using Vivado simulator from {pathlib.Path(XVHDL).parent}", flush=True)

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
            archive_trace(rel)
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
