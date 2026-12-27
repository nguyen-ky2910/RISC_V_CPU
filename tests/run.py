"""Run the self-checking testbenches with Icarus Verilog in a temporary directory."""
from itertools import zip_longest
from pathlib import Path
import shutil
import subprocess
import tempfile

from reference import LENGTH, branches, control_flow, program


ROOT = Path(__file__).resolve().parents[1]
RTL = ROOT / "RISC-V_CPU.srcs" / "sources_1" / "new"
SIM = ROOT / "RISC-V_CPU.srcs" / "sim_1" / "new"
SOURCES = sorted(RTL.glob("*.v"))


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


def compare(folder, label, words, expected, pcs):
    # End with JAL x0,0 to keep the fetch address inside the test ROM.
    if len(words) > 255:
        raise ValueError("The generated program must leave room for the terminal jump")
    image = words + ["0000006f"] + ["00000013"] * (255 - len(words))
    (folder / "memfile.mem").write_text("\n".join(image) + "\n")
    lines = simulate(folder).splitlines()
    # Verify branches, stores, hints and writes to x0 even when no register changes.
    retired = [int(line[2:], 16) for line in lines if line.startswith("P ")]
    final_pc = 4 * len(words)
    if len(retired) < len(pcs) + 2:
        raise AssertionError(f"{label} did not reach and repeat its terminal jump")
    for index, pc in enumerate(retired):
        want = pcs[index] if index < len(pcs) else final_pc
        if pc != want:
            raise AssertionError(f"{label} retirement {index} expected PC {want}, got {pc}")
    actual = [line for line in lines if line.startswith(("W ", "M "))]
    for index, (want, got) in enumerate(zip_longest(expected, actual)):
        if want != got:
            raise AssertionError(f"{label} event {index} expected {want}, got {got}")
    return len(actual)


def check_programs(folder, count=48):
    compile_test(folder, ROOT / "tests" / "trace_cpu.v")
    compare(folder, "branches", *branches())
    print("PASS 18 branch cases")
    for seed in range(16):
        compare(folder, f"control flow {seed}", *control_flow(seed))
    print("PASS 16 jump and dependency programs")
    total = 0
    for seed in range(count):
        total += compare(folder, f"seed {seed}", *program(seed))
    print(f"PASS {count * LENGTH} generated instructions, {total} register/store events")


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
        check_programs(folder)


if __name__ == "__main__":
    main()
