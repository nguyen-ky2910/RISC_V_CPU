"""Run the self-checking testbenches with Icarus Verilog in a temporary directory."""
from pathlib import Path
import shutil
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]
RTL = ROOT / "RISC-V_CPU.srcs" / "sources_1" / "new"
SIM = ROOT / "RISC-V_CPU.srcs" / "sim_1" / "new"
SOURCES = sorted(p for p in RTL.glob("*.v") if p.name != "RISC_CLAUDE.v")


def compile_test(folder, bench):
    # Short names also work with Windows Icarus builds in deep project paths.
    shutil.copyfile(bench, folder / bench.name)
    subprocess.run(
        ["iverilog", "-g2012", "-Wall", "-s", bench.stem, "-o", "test.vvp",
         *(p.name for p in SOURCES), bench.name],
        cwd=folder, input=b"", check=True, timeout=60,
    )


def simulate(folder):
    result = subprocess.run(
        ["vvp", "-n", "test.vvp"], cwd=folder, input="", stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT, text=True, timeout=20,
    )
    if result.returncode or "ERROR:" in result.stdout or "FATAL:" in result.stdout:
        raise RuntimeError(result.stdout)
    return result.stdout


def main():
    with tempfile.TemporaryDirectory(prefix="riscv_") as tmp:
        folder = Path(tmp)
        for source in SOURCES:
            shutil.copyfile(source, folder / source.name)
        shutil.copyfile(RTL / "memfile.mem", folder / "memfile.mem")
        for bench in sorted(SIM.glob("tb_*.v")):
            compile_test(folder, bench)
            log = simulate(folder)
            marker = f"PASS {bench.stem}"
            if marker not in log.splitlines():
                raise RuntimeError(f"{bench.name} did not complete\n{log}")
            print(marker)


if __name__ == "__main__":
    main()
