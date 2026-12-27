"""Sequential reference for reproducible RV32I data-dependency tests."""
import random

MASK = 0xffffffff
LENGTH = 225


def signed(value):
    return value - (1 << 32) if value & (1 << 31) else value


def alu(funct3, x, y, alternate):
    operations = (
        x - y if alternate else x + y,
        x << (y & 31),
        int(signed(x) < signed(y)),
        int(x < y),
        x ^ y,
        (signed(x) if alternate else x) >> (y & 31),
        x | y,
        x & y,
    )
    return operations[funct3] & MASK


def program(seed):
    """Return encoded words and expected register/store events in program order."""
    rng = random.Random(seed)
    words, events = [], []
    regs = [0] * 32
    memory = bytearray(1024)
    for n in range(LENGTH):
        kind = rng.choice(["r", "i", "i", "r", "load", "store", "load", "store"])
        if n < 16:
            kind = "i"
        # A small register set and overlapping addresses encourage dependencies.
        rs1 = rng.randrange(16)
        rs2 = rng.randrange(16)
        rd = n + 1 if n < 15 else rng.randrange(16)
        f = rng.randrange(8)
        imm = rng.randrange(-2048, 2048)
        alternate = rng.randrange(2) if f in (0, 5) else 0
        if kind == "i":
            if f == 0:
                alternate = 0  # ADDI has no SUBI variant
            if f in (1, 5):
                imm = (alternate << 10) | (imm & 31)
            value = alu(f, regs[rs1], imm & MASK, alternate)
            word = ((imm & 0xfff) << 20) | (rs1 << 15) | (f << 12) | (rd << 7) | 0x13
        elif kind == "r":
            value = alu(f, regs[rs1], regs[rs2], alternate)
            word = (alternate << 30) | (rs2 << 20) | (rs1 << 15) | (f << 12) | (rd << 7) | 0x33
        else:
            f = rng.choice([0, 1, 2, 4, 5] if kind == "load" else [0, 1, 2])
            size = 1 << (f & 3)
            address = rng.randrange(64 // size) * size
            region = slice(address, address + size)
            if kind == "load":
                value = int.from_bytes(memory[region], "little", signed=f < 4) & MASK
                word = (address << 20) | (f << 12) | (rd << 7) | 0x03
            else:
                word = ((address >> 5) << 25) | (rs2 << 20) | (f << 12) | ((address & 31) << 7) | 0x23
                memory[region] = regs[rs2].to_bytes(4, "little")[:size]
                events.append(f"M {address:08x} {regs[rs2]:08x} {f}")

        if kind != "store" and rd != 0:
            regs[rd] = value
            events.append(f"W {rd} {value:08x} {n * 4:08x}")
        words.append(f"{word:08x}")

    return words, events, list(range(0, LENGTH * 4, 4))


def branches():
    """Exercise both outcomes of each RV32I branch with back-to-back producers."""
    words, events = [], []
    pcs = []
    for f in (0, 1, 4, 5, 6, 7):
        for x, y in ((-1, 1), (1, -1), (0, 0)):
            taken = {
                0: x == y, 1: x != y,
                4: x < y, 5: x >= y,
                6: (x & MASK) < (y & MASK), 7: (x & MASK) >= (y & MASK),
            }[f]
            pc = 4 * len(words)
            path = (0, 1, 2, 5) if taken else range(6)
            pcs.extend(pc + 4 * i for i in path)
            words.extend([
                f"{((x & 0xfff) << 20) | 0x93:08x}",   # addi x1,x0,x
                f"{((y & 0xfff) << 20) | 0x113:08x}",  # addi x2,x0,y
                f"{0x00208663 | (f << 12):08x}",       # branch x1,x2,+12
                "00100193", "00200213",                # skipped when taken
                "00300293",                            # common destination
            ])
            events.append(f"W 1 {x & MASK:08x} {pc:08x}")
            events.append(f"W 2 {y & MASK:08x} {pc + 4:08x}")
            if not taken:
                events.append(f"W 3 00000001 {pc + 12:08x}")
                events.append(f"W 4 00000002 {pc + 16:08x}")
            events.append(f"W 5 00000003 {pc + 20:08x}")
    return words, events, pcs


def control_flow(seed):
    """Call a subroutine, return through a loaded link and cross a taken branch."""
    rng = random.Random(seed)
    words = []
    expected = []
    pcs = []
    for _ in range(10):
        base = 4 * len(words)
        value = rng.randrange(1, 2048)
        offset = 4 * rng.randrange(32)
        # Wrong-path words include illegal instructions as well as stores.
        # The target addresses are relative to each 13-word block.
        words.extend([
            f"{(value << 20) | 0xf93:08x}",  # addi x31,x0,value
            "018000ef",                      # jal x1,+24 -> word 7
            "001f8f13",                      # addi x30,x31,1 (return)
            "01ef9663",                      # bne x31,x30,+12 -> word 6
            "ffffffff",
            "01f02023",
            "0180006f",                      # jal x0,+24 -> word 12
            f"{((offset >> 5) << 25) | (1 << 20) | ((offset & 31) << 7) | 0x2023:08x}",
            f"{(offset << 20) | 0x2103:08x}",  # lw x2,offset(x0)
            "00110067",                      # jalr x0,1(x2) -> word 2
            "ffffffff",
            "01f02023",
            "00000197",                      # auipc x3,0
        ])
        pcs.extend(base + 4 * i for i in (0, 1, 7, 8, 9, 2, 3, 6, 12))
        link = base + 8
        expected.extend([
            f"W 31 {value:08x} {base:08x}",
            f"W 1 {link:08x} {base + 4:08x}",
            f"M {offset:08x} {link:08x} 2",
            f"W 2 {link:08x} {base + 32:08x}",
            f"W 30 {value + 1:08x} {base + 8:08x}",
            f"W 3 {base + 48:08x} {base + 48:08x}",
        ])
    return words, expected, pcs
