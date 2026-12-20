#!/usr/bin/env python3
"""Brent-Kung vs Kogge-Stone parallel-prefix graphs (W = 8).

Black-cell positions match 4.1.3.Brent_Kung_Adder.sv and
4.1.4.Kogge_Stone_Adder.sv exactly. Follows textbook/IEEE prefix-graph style:
right-to-left bit ordering, highlighted c8 critical path, minimal symbol key.
"""
from pathlib import Path

from svgkit import (
    Fig, INK, SUB, MUTED, RULE, SURFACE,
    BLUE, BLUE_BG, BLUE_BD, TEAL,
)

OUT = Path(__file__).resolve().parents[1] / "diagrams" / "bka_vs_ksa_w8.svg"
W = 8


def clog2(n):
    return (n - 1).bit_length()


def bka_cells(width):
    """(level, i, j): combine bit i with prefix j at that level (4.1.3)."""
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


def crit_path_edges(cells, levels, target_bit):
    """Trace backward from (levels-1, target_bit) to find longest dependency edges."""
    by_node = {(lv, i): j for lv, i, j in cells}
    edges = set()
    nodes = set()

    def walk(lv, bit):
        if lv < 0:
            return
        if (lv, bit) in by_node:
            j = by_node[(lv, bit)]
            edges.add((lv, bit, j))
            nodes.add((lv, bit))
            # Pick deeper source for highlight (simple full cone for MSB carry)
            walk(lv - 1, bit)
            if bit == target_bit or lv >= 0:
                pass
        else:
            walk(lv - 1, bit)

    # Mark exact spine contributing to target_bit via up-most-recent cell
    cur = target_bit
    for lv in range(levels - 1, -1, -1):
        if (lv, cur) in by_node:
            j = by_node[(lv, cur)]
            edges.add((lv, cur, j))
            nodes.add((lv, cur))
            cur = j
    return edges, nodes


def panel(f, x_left, tag, title, cells, levels, level_names, badge_fill, badge_bd, badge_col):
    step = 45
    x_lbl = x_left + 58
    x_grid0 = x_left + 84
    cx = lambda bit: x_grid0 + (W - 1 - bit) * step
    x_mid = x_grid0 + (W - 1) * step / 2

    y_bit = 98
    y_pg = 124
    y_l0 = 166
    dy = 40
    n_rows = 5
    y_c = y_l0 + n_rows * dy - 12

    # Subtle panel frame
    pw = 448
    f.rect(x_left, 70, pw, 316, fill="#FFFFFF", stroke=RULE, sw=1.0, rx=10, collide=False)
    f.text(x_left + 16, 92, tag, size=11, anchor="start", weight="bold", color=BLUE)
    f.text(x_mid + 8, 92, title, size=12.5, anchor="middle", weight="600", color=INK)

    # Alternating subtle zebra stripes for prefix levels
    for lvl in range(levels):
        if lvl % 2 == 0:
            f.rect(x_left + 12, y_l0 + lvl * dy - dy / 2 + 1, pw - 24, dy - 2,
                   fill=SURFACE, stroke=None, rx=4, collide=False)

    # Row labels
    f.text(x_lbl, y_bit + 14, "bit", size=9.5, anchor="end", color=MUTED)
    f.text(x_lbl, y_pg + 4, "(p,g)", size=10, anchor="end", mono=True, color=SUB)
    for lvl in range(levels):
        f.text(x_lbl, y_l0 + lvl * dy + 3.5, level_names[lvl], size=9.5, anchor="end", color=SUB)

    sq = 11
    c_edges, c_nodes = crit_path_edges(cells, levels, W - 1)

    # Vertical bit columns
    for bit in range(W):
        x = cx(bit)
        f.text(x, y_bit + 14, str(bit), size=10.5, weight="600", color=INK)
        # (p,g) square node
        f.rect(x - sq / 2, y_pg - sq / 2, sq, sq, fill="#FFFFFF", stroke=SUB, sw=1.2, rx=2, collide=False)
        col = BLUE if bit == W - 1 else "#CBD5E1"
        sw = 1.6 if bit == W - 1 else 1.0
        f.line([(x, y_pg + sq / 2), (x, y_c - 15)], color=col, sw=sw, collide=False)
        f.text(x, y_c, f"c{bit + 1}", size=10.5, mono=True,
               weight="600" if bit == W - 1 else "normal",
               color=BLUE if bit == W - 1 else SUB)

    def src_y(level):
        return y_pg + sq / 2 if level == 0 else y_l0 + (level - 1) * dy

    # Non-critical diagonal prefix wires first
    for level, i, j in cells:
        if (level, i, j) not in c_edges:
            f.line([(cx(j), src_y(level)), (cx(i), y_l0 + level * dy)],
                   color=SUB, sw=1.25, collide=False)

    # Highlighted critical-path spine for c8
    for level, i, j in cells:
        if (level, i, j) in c_edges:
            f.line([(cx(j), src_y(level)), (cx(i), y_l0 + level * dy)],
                   color=BLUE, sw=2.1, collide=False)

    # Black cells (circles) & pass-through tap dots
    have = {(level, i) for level, i, _ in cells}
    for level, _, j in cells:
        if level > 0 and (level - 1, j) not in have:
            tap_col = BLUE if any(lv == level and src == j for lv, _, src in c_edges) else SUB
            f.dot(cx(j), src_y(level), r=2.6, fill=tap_col)

    for level, i, _ in cells:
        if (level, i) in c_nodes:
            f.dot(cx(i), y_l0 + level * dy, r=5.2, fill=BLUE, stroke="#FFFFFF", sw=1.1)
        else:
            f.dot(cx(i), y_l0 + level * dy, r=4.6, fill=INK, stroke="#FFFFFF", sw=0.8)

    # Metric pill badge at bottom of panel
    f.badge(x_mid, 370, f"{len(cells)} cells  ·  {levels} levels",
            fill=badge_fill, stroke=badge_bd, color=badge_col, size=10, pad_x=10)


def main():
    f = Fig(960, 446)
    f.header("Parallel-Prefix Carry Networks (W = 8)",
             "Same RTL generate rules as 4.1.3 / 4.1.4")

    bka, nb = bka_cells(W)
    ksa, nk = ksa_cells(W)
    assert (len(bka), nb, len(ksa), nk) == (11, 5, 17, 3)

    panel(f, 28, "(a)", "Brent–Kung  (bka_addsub)", bka, nb,
          ["up 0", "up 1", "up 2", "dn 0", "dn 1"],
          SURFACE, "#CBD5E1", SUB)
    panel(f, 484, "(b)", "Kogge–Stone  (ksa_addsub)", ksa, nk,
          ["lvl 0", "lvl 1", "lvl 2"],
          BLUE_BG, BLUE_BD, BLUE)

    # Minimal 1-row visual legend (no prose paragraphs)
    yl = 418
    f.rect(36, yl - 8, 10, 10, fill="#FFFFFF", stroke=SUB, sw=1.2, rx=2, collide=False)
    f.text(53, yl + 1, "p,g = a⊕b′, a·b′", size=10, anchor="start", mono=True, color=SUB)

    f.dot(210, yl - 3, r=4.6, fill=INK)
    f.text(221, yl + 1, "black cell (G+P·G′, P·P′)", size=10, anchor="start", color=SUB)

    f.dot(418, yl - 3, r=2.6, fill=SUB)
    f.text(429, yl + 1, "wire tap", size=10, anchor="start", color=SUB)

    f.line([(516, yl - 3), (540, yl - 3)], color=BLUE, sw=2.1, collide=False)
    f.dot(540, yl - 3, r=4.0, fill=BLUE)
    f.text(550, yl + 1, "c8 path", size=10, anchor="start", color=BLUE, weight="600")

    f.text(932, yl + 1, "c0 = ctrl  ·  si = pi ⊕ ci", size=10, anchor="end", mono=True, color=MUTED)

    f.save(OUT, "bka_vs_ksa_w8")


if __name__ == "__main__":
    main()
