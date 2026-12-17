#!/usr/bin/env python3
"""Brent-Kung vs Kogge-Stone prefix graphs (W = 8).

The black-cell positions are computed with the same generate conditions as
4.1.3.Brent_Kung_Adder.sv and 4.1.4.Kogge_Stone_Adder.sv, so the figure
always matches the RTL.
"""
from pathlib import Path

from svgkit import Fig, INK, GREY

OUT = Path(__file__).resolve().parents[1] / "diagrams" / "bka_vs_ksa_w8.svg"
W = 8
WIRE = "#9a9a9a"


def clog2(n):
    return (n - 1).bit_length()


def bka_cells(width):
    """(level, i, j): G/P[i] combined with G/P[j] at that level (4.1.3 rules)."""
    lv = clog2(width)
    cells = []
    for s in range(lv):                       # up-sweep
        for i in range(width):
            if (i + 1) % (1 << (s + 1)) == 0:
                cells.append((s, i, i - (1 << s)))
    for d in range(lv - 1):                   # down-sweep
        dist = 1 << (lv - 2 - d)
        for j in range(width):
            if j >= 3 * dist - 1 and (j + 1) % (2 * dist) == dist:
                cells.append((lv + d, j, j - dist))
    return cells, 2 * lv - 1


def ksa_cells(width):
    st = clog2(width)
    cells = [(s, i, i - (1 << s)) for s in range(st) for i in range(width) if i >= (1 << s)]
    return cells, st


def panel(f, x_left, title, cells, levels, level_names):
    step = 46
    cx = lambda bit: x_left + 92 + (W - 1 - bit) * step
    y_bit, y_pg, y_l0, dy = 92, 116, 160, 42
    n_rows = 5                                  # common height for both panels
    y_c = y_l0 + n_rows * dy - 10

    f.text(x_left + 92 + (W - 1) * step / 2, 60, title, size=14, weight="bold")
    f.text(x_left + 70, y_bit + 4, "bit", size=11, anchor="end", color=GREY)
    f.text(x_left + 70, y_pg + 4, "(p, g)", size=11, anchor="end", color=GREY)
    for lvl in range(levels):
        f.text(x_left + 70, y_l0 + lvl * dy + 4, level_names[lvl], size=11, anchor="end", color=GREY)

    sq = 12
    for bit in range(W):
        x = cx(bit)
        f.text(x, y_bit + 4, str(bit), size=12, weight="bold")
        f.rect(x - sq / 2, y_pg - sq / 2, sq, sq, name=f"pg{bit}")
        f.line([(x, y_pg + sq / 2), (x, y_c - 16)], color=WIRE, sw=1.0, name=f"wire{bit}")
        f.text(x, y_c, f"c{bit + 1}", size=11, mono=True)

    def src_y(level):
        return y_pg + sq / 2 if level == 0 else y_l0 + (level - 1) * dy

    for level, i, j in cells:
        f.line([(cx(j), src_y(level)), (cx(i), y_l0 + level * dy)], color=INK, sw=1.3,
               name=f"L{level}:{i}<-{j}")
    have = {(level, i) for level, i, _ in cells}
    for level, i, _ in cells:
        f.dot(cx(i), y_l0 + level * dy, r=4.6)
    for level, _, j in cells:                    # tap from a pass-through wire
        if level > 0 and (level - 1, j) not in have:
            f.dot(cx(j), src_y(level), r=2.6, fill=INK)

    f.text(x_left + 92 + (W - 1) * step / 2, y_c + 30,
           f"{len(cells)} black cells  ·  {levels} prefix levels", size=12, color=GREY)
    return y_c


def main():
    f = Fig(1000, 500)
    f.text(30, 30, "Parallel-prefix carry networks (W = 8)", size=16, anchor="start", weight="bold")

    bka, nb = bka_cells(W)
    ksa, nk = ksa_cells(W)
    assert (len(bka), nb, len(ksa), nk) == (11, 5, 17, 3)
    panel(f, 20, "Brent–Kung  (bka_addsub)", bka, nb, ["up 0", "up 1", "up 2", "down 0", "down 1"])
    y_c = panel(f, 520, "Kogge–Stone  (ksa_addsub)", ksa, nk, ["level 0", "level 1", "level 2"])

    # legend / equations (shared)
    y = y_c + 72
    f.rect(30, y - 10, 10, 10, name="legend-sq")
    f.text(48, y, "pre-processing:  p = a XOR b′,  g = a AND b′,  b′ = b XOR ctrl", size=12, anchor="start")
    f.dot(520, y - 5, r=4.6)
    f.text(532, y, "black cell:  (G, P) ∘ (G′, P′) = (G + P·G′,  P·P′)", size=12, anchor="start")
    f.dot(520, y + 21, r=2.6)
    f.text(532, y + 26, "tap from a pass-through wire", size=12, anchor="start")
    f.text(30, y + 26, "carry:  cᵢ₊₁ = Gᵢ:₀ + Pᵢ:₀·c₀,  c₀ = ctrl;   sum:  sᵢ = pᵢ XOR cᵢ", size=12, anchor="start")
    f.text(30, y + 52, "result[W+1:W] (sign/zero extension) is formed from the carry-out outside the prefix tree.",
           size=12, anchor="start", color=GREY)
    f.save(OUT, "bka_vs_ksa_w8")


if __name__ == "__main__":
    main()
