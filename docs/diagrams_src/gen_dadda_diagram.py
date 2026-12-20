#!/usr/bin/env python3
"""Dadda reduction tree dot diagram for radix4_dadda_multiplier (W = 8).

Runs the exact algorithm from scripts/gen_dadda.py (5 Booth-R4 rows -> 4 -> 3 -> 2,
27 FA + 3 HA, zero same-stage dependencies). Clean textbook dot-diagram style:
soft tinted stage bands, subtle FA/HA shading (no heavy outlines), minimal legend.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))

import gen_dadda  # noqa: E402
from svgkit import (
    Fig, INK, SUB, MUTED, RULE, SURFACE, FILL,
    BLUE, BLUE_BG, BLUE_BD, TEAL, AMBER, AMBER_BG, AMBER_BD,
)

OUT = Path(__file__).resolve().parents[1] / "diagrams" / "dadda_tree_w8.svg"
W = 8
PROD_W = 2 * W


def trace_stages(width):
    num_rows = (width // 2) + 1
    targets = gen_dadda.dadda_targets(num_rows)

    cols = [[] for _ in range(2 * width)]
    for col in range(2 * width):
        for r in range(num_rows):
            if col >= 2 * r:
                cols[col].append(("pp", r))

    snapshots = []
    total_fa = total_ha = 0
    for tgt in targets:
        before = [list(c) for c in cols]
        ops = {}
        for col in range(2 * width):
            while len(cols[col]) > tgt:
                excess = len(cols[col]) - tgt
                if excess >= 2 and len(cols[col]) >= 3:
                    consumed = [cols[col].pop(0) for _ in range(3)]
                    assert all(k not in ("s_new", "c_new") for k, _ in consumed)
                    cols[col].append(("s_new", col))
                    if col + 1 < 2 * width:
                        cols[col + 1].append(("c_new", col))
                    ops.setdefault(col, []).append(("FA", 3))
                    total_fa += 1
                else:
                    consumed = [cols[col].pop(0) for _ in range(2)]
                    assert all(k not in ("s_new", "c_new") for k, _ in consumed)
                    cols[col].append(("s_new", col))
                    if col + 1 < 2 * width:
                        cols[col + 1].append(("c_new", col))
                    ops.setdefault(col, []).append(("HA", 2))
                    total_ha += 1
        for col in range(2 * width):
            cols[col] = [
                ("s" if k == "s_new" else "c" if k == "c_new" else k, info)
                for k, info in cols[col]
            ]
        snapshots.append((tgt, before, ops))
    return snapshots, cols, targets, total_fa, total_ha


def draw_dot(f, x, y, kind, r=4.1):
    if kind == "pp":
        f.dot(x, y, r=r, fill=INK)
    elif kind == "s":
        f.dot(x, y, r=r, fill=BLUE)
    elif kind == "c":
        f.ring(x, y, r=r - 0.2, stroke=TEAL, fill="#FFFFFF", sw=1.6)
    else:
        raise ValueError(f"unknown dot kind: {kind}")


def main():
    snapshots, final_cols, targets, total_fa, total_ha = trace_stages(W)
    assert targets == [4, 3, 2] and total_fa == 27 and total_ha == 3

    f = Fig(960, 610)
    f.header("Dadda Reduction Tree  (W = 8, Radix-4 Booth)",
             "Generated directly from scripts/gen_dadda.py  ·  5 rows → 4 → 3 → 2  ·  27 FA + 3 HA")

    x_right = 910
    step = 46
    cx = lambda col: x_right - col * step
    x_card = 28
    w_card = 904

    # Column header strip
    y_hdr = 84
    f.text(170, y_hdr, "bit", size=9.5, anchor="end", color=MUTED)
    for col in range(PROD_W):
        f.text(cx(col), y_hdr, str(col), size=10.5, mono=True, weight="600",
               color=SUB if col % 2 == 0 else MUTED)

    dy = 15.5
    band_y = [98, 224, 336]
    band_h = [114, 100, 86]
    titles = ["Stage 1", "Stage 2", "Stage 3"]

    for (tgt, before, ops), y0, bh, title in zip(snapshots, band_y, band_h, titles):
        fa_n = sum(1 for v in ops.values() for k, _ in v if k == "FA")
        ha_n = sum(1 for v in ops.values() for k, _ in v if k == "HA")
        max_h = max(len(c) for c in before)

        # Soft stage card
        f.rect(x_card, y0, w_card, bh, fill=SURFACE, stroke=RULE, sw=1.0, rx=8, collide=False)

        # Left stage metadata (compact, no prose)
        mid_y = y0 + bh / 2
        f.text(162, mid_y - 12, f"{title}  (→ {tgt})", size=11.5, anchor="end", weight="bold", color=INK)
        f.badge(162, mid_y + 11, f"{fa_n} FA · {ha_n} HA",
                fill=BLUE_BG, stroke=BLUE_BD, color=BLUE, size=9.5, anchor="end", pad_x=8)

        # Dots start vertically centered inside band (minus space for height row)
        y_dots = y0 + 18

        # Subtle FA/HA grouping fills (no heavy jail-bar outlines)
        for col, col_ops in ops.items():
            x = cx(col)
            row_idx = 0
            for kind, n_dots in col_ops:
                px = x - 8.5
                py = y_dots + row_idx * dy - 8.0
                pw = 17.0
                ph = (n_dots - 1) * dy + 16.0
                if kind == "FA":
                    f.rect(px, py, pw, ph, fill=BLUE_BG, stroke=BLUE_BD, sw=1.0, rx=7.5, collide=False)
                else:
                    f.rect(px, py, pw, ph, fill=AMBER_BG, stroke=AMBER_BD, sw=1.0, rx=7.5,
                           dash="3,2", collide=False)
                row_idx += n_dots

        # Dots
        for col in range(PROD_W):
            x = cx(col)
            for idx, (kind, _) in enumerate(before[col]):
                draw_dot(f, x, y_dots + idx * dy, kind)

        # Column heights (tiny subtle row)
        y_cnt = y0 + bh - 9
        f.text(162, y_cnt, "h", size=8.5, anchor="end", mono=True, color=MUTED)
        for col in range(PROD_W):
            h = len(before[col])
            f.text(cx(col), y_cnt, str(h), size=8.5, mono=True,
                   color=BLUE if col in ops else MUTED,
                   weight="600" if col in ops else "normal")

    # Final 2 rows + CPA
    y_fin = 434
    f.rect(x_card, y_fin, w_card, 64, fill="#FFFFFF", stroke=RULE, sw=1.0, rx=8, collide=False)
    f.text(162, y_fin + 28, "Final (2 rows)", size=11.5, anchor="end", weight="bold", color=INK)
    f.text(162, y_fin + 44, "row0 + row1", size=9.5, anchor="end", mono=True, color=SUB)

    y_fd = y_fin + 19
    for col in range(PROD_W):
        x = cx(col)
        for idx, (kind, _) in enumerate(final_cols[col]):
            draw_dot(f, x, y_fd + idx * dy, kind)
    f.text(162, y_fin + 55, "h", size=8.5, anchor="end", mono=True, color=MUTED)
    for col in range(PROD_W):
        f.text(cx(col), y_fin + 55, str(len(final_cols[col])), size=8.5, mono=True, color=MUTED)

    # Compact CPA bar spanning cols 15..0
    x_cpa0 = cx(PROD_W - 1) - 18
    w_cpa = (PROD_W - 1) * step + 36
    f.boxed(x_cpa0, 514, w_cpa, 34, ["16-bit Carry-Propagate Adder  →  result[15:0]"],
            fill=FILL, stroke=INK, sw=1.2, rx=7, size=10.5, mono_lines=False, line_color=INK)

    # Clean 1-row legend
    yl = 582
    items = [
        ("pp",  "pp[r][c] bit"),
        ("s",   "sum (same col)"),
        ("c",   "carry (from col−1)"),
        ("fa",  "FA (3 → 2)"),
        ("ha",  "HA (2 → 2)"),
    ]
    xs = [60, 210, 360, 540, 675]
    for (kind, lbl), lx in zip(items, xs):
        if kind in ("pp", "s", "c"):
            draw_dot(f, lx, yl - 3, kind)
        elif kind == "fa":
            f.rect(lx - 7, yl - 12, 14, 18, fill=BLUE_BG, stroke=BLUE_BD, sw=1.0, rx=5, collide=False)
        else:
            f.rect(lx - 7, yl - 12, 14, 18, fill=AMBER_BG, stroke=AMBER_BD, sw=1.0, rx=5,
                   dash="3,2", collide=False)
        f.text(lx + 13, yl + 1, lbl, size=10, anchor="start", color=SUB)

    f.text(932, yl + 1, "col 15 carry dropped (mod 2¹⁶)", size=9.5, anchor="end", color=MUTED)

    f.save(OUT, "dadda_tree_w8")


if __name__ == "__main__":
    main()
