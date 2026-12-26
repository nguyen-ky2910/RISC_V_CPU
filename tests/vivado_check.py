"""Run the Vivado project and a routed out-of-context FPGA check in isolation."""
import argparse
import shutil
import subprocess
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def invoke(folder, executable, *arguments):
    result = subprocess.run(
        [str(executable), *arguments], cwd=folder, stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT, text=True, errors="replace", timeout=900,
    )
    output = result.stdout
    for line in output.splitlines():
        if line.startswith(("PASS ", "CPU ", "ERROR:", "WARNING:", "CRITICAL WARNING:", "Fatal:")):
            print(line, flush=True)
    if result.returncode or "ERROR:" in output or "Fatal:" in output:
        raise RuntimeError(output[-4000:])
    return output


def check_rtl(folder, vivado):
    log = invoke(folder, vivado, "-mode", "batch", "-source", "verify.tcl", "-tclargs", "rtl")
    benches = sorted((folder / "RISC-V_CPU.srcs/sim_1/new").glob("tb_*.v"))
    if not benches:
        raise RuntimeError("No RTL testbenches found")
    for bench in benches:
        if f"PASS {bench.stem}" not in log.splitlines():
            raise RuntimeError(f"{bench.name} did not finish successfully")


def check_fpga(folder, vivado, reports):
    if reports:
        reports.mkdir(parents=True, exist_ok=False)
    try:
        invoke(folder, vivado, "-mode", "batch", "-source", "verify.tcl", "-tclargs", "fpga")
    finally:
        # Retain diagnostics even when a timing check fails.
        if reports:
            for name in ("utilization.rpt", "route_status.rpt", "timing.rpt"):
                if (folder / name).is_file():
                    shutil.copyfile(folder / name, reports / name)

    # Reuse the RTL scoreboard against actual synthesized primitives.
    def tool(name):
        return vivado.with_name(name + vivado.suffix)

    glbl = vivado.parent.parent / "data/verilog/src/glbl.v"
    shutil.copyfile(glbl, folder / "glbl.v")
    invoke(folder, tool("xvlog"), "cpu_netlist.v", "glbl.v")
    invoke(folder, tool("xvlog"), "-sv", "RISC-V_CPU.srcs/sim_1/new/tb_RISC_V_CPU.v")
    invoke(folder, tool("xelab"), "-L", "unisims_ver", "-L", "unimacro_ver",
           "-L", "secureip", "tb_RISC_V_CPU", "glbl", "-s", "cpu_post_synth")
    log = invoke(folder, tool("xsim"), "cpu_post_synth", "-runall")
    if "PASS tb_RISC_V_CPU" not in log.splitlines():
        raise RuntimeError("The functional netlist did not complete the program")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--vivado", default="vivado", help="Vivado executable on PATH or full path")
    parser.add_argument("--mode", choices=("rtl", "fpga", "all"), default="all")
    parser.add_argument("--reports", type=Path, help="New directory for FPGA reports")
    args = parser.parse_args()
    executable = shutil.which(args.vivado)
    if not executable:
        parser.error("Pass --vivado with the full path to vivado or vivado.bat")
    vivado = Path(executable).resolve()

    with tempfile.TemporaryDirectory(prefix="riscv_vivado_") as temp:
        folder = Path(temp)
        shutil.copytree(ROOT / "RISC-V_CPU.srcs", folder / "RISC-V_CPU.srcs")
        for name in ("RISC-V_CPU.xpr", "simulation_tb_RISC_V_CPU_behav.wcfg"):
            shutil.copyfile(ROOT / name, folder / name)
        (folder / "RISC-V_CPU.ip_user_files").mkdir()
        shutil.copyfile(ROOT / "tests/verify.tcl", folder / "verify.tcl")
        shutil.copyfile(ROOT / "RISC-V_CPU.srcs/sources_1/new/memfile.mem", folder / "memfile.mem")
        if args.mode in ("rtl", "all"):
            check_rtl(folder, vivado)
        if args.mode in ("fpga", "all"):
            check_fpga(folder, vivado, args.reports)


if __name__ == "__main__":
    main()
