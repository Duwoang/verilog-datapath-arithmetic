#!/usr/bin/env python3
"""Dadda reduction tree dot diagram for radix4_dadda_multiplier (W = 8).

Runs the exact same reduction algorithm as scripts/gen_dadda.py (5 Booth-R4
partial-product rows -> 4 -> 3 -> 2), so every dot, FA, and HA matches the
generated RTL in 4.2.5.Parallel_Radix_4_Dadda.v.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))

import gen_dadda  # noqa: E402
from svgkit import Fig, INK, GREY, LIGHT, ACCENT, ACCENT_FILL  # noqa: E402

OUT = Path(__file__).resolve().parents[1] / "diagrams" / "dadda_tree_w8.svg"
W = 8
PROD_W = 2 * W


def trace_stages(width):
    """Return snapshots before each stage + final state, with exact FA/HA ops."""
    num_rows = (width // 2) + 1
    targets = gen_dadda.dadda_targets(num_rows)

    cols = [[] for _ in range(2 * width)]
    for col in range(2 * width):
        for r in range(num_rows):
            if col >= 2 * r:
                cols[col].append(("pp", r))

    snapshots = []
    total_fa = 0
    total_ha = 0

    for tgt in targets:
        before = [list(c) for c in cols]
        ops = {}  # col -> [(kind, count_consumed), ...]
        for col in range(2 * width):
            while len(cols[col]) > tgt:
                excess = len(cols[col]) - tgt
                if excess >= 2 and len(cols[col]) >= 3:
                    consumed = [cols[col].pop(0) for _ in range(3)]
                    assert all(k != "s_new" and k != "c_new" for k, _ in consumed)
                    cols[col].append(("s_new", col))
                    if col + 1 < 2 * width:
                        cols[col + 1].append(("c_new", col))
                    ops.setdefault(col, []).append(("FA", 3))
                    total_fa += 1
                else:
                    consumed = [cols[col].pop(0) for _ in range(2)]
                    assert all(k != "s_new" and k != "c_new" for k, _ in consumed)
                    cols[col].append(("s_new", col))
                    if col + 1 < 2 * width:
                        cols[col + 1].append(("c_new", col))
                    ops.setdefault(col, []).append(("HA", 2))
                    total_ha += 1
        # Promote newly created bits to settled sum/carry kinds for next band
        for col in range(2 * width):
            cols[col] = [
                ("s" if k == "s_new" else "c" if k == "c_new" else k, info)
                for k, info in cols[col]
            ]
        snapshots.append((tgt, before, ops))

    return snapshots, cols, targets, total_fa, total_ha


def draw_dot(f, x, y, kind, r=4.4):
    if kind == "pp":
        f.dot(x, y, r=r, fill=INK)
    elif kind == "s":
        f.dot(x, y, r=r, fill=ACCENT)
    elif kind == "c":
        f.items.append(
            f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="#ffffff" '
            f'stroke="{ACCENT}" stroke-width="1.6"/>'
        )
    else:
        raise ValueError(f"unknown dot kind: {kind}")


def main():
    snapshots, final_cols, targets, total_fa, total_ha = trace_stages(W)
    assert targets == [4, 3, 2] and total_fa == 27 and total_ha == 3

    f = Fig(980, 685)
    f.text(30, 32, "Dadda reduction tree dot diagram  (W = 8, radix-4 Booth, 5 rows -> 2 rows)",
           size=15, anchor="start", weight="bold")
    f.text(30, 52, "Matches scripts/gen_dadda.py exactly: 3 stages (4 -> 3 -> 2), 27 FA + 3 HA, zero same-stage dependencies.",
           size=11, anchor="start", color=GREY)

    x_right = 928
    step = 46
    cx = lambda col: x_right - col * step
    x_lbl = 165

    # Column header
    y_hdr = 82
    f.text(x_lbl, y_hdr, "bit column", size=10, anchor="end", color=GREY)
    for col in range(PROD_W):
        f.text(cx(col), y_hdr, str(col), size=11, mono=True, weight="bold")

    # Subtle vertical column guides
    f.line([(x_lbl + 16, y_hdr + 10), (x_right + 16, y_hdr + 10)], color=LIGHT, sw=1.0, collide=False)

    # Vertical positions for the 3 reduction bands + final 2-row band
    dy = 17
    band_specs = [
        (115, "Input (5 rows)", "Stage 1 -> max 4"),
        (258, "After stage 1 (<=4)", "Stage 2 -> max 3"),
        (390, "After stage 2 (<=3)", "Stage 3 -> max 2"),
    ]

    for (tgt, before, ops), (y_top, lbl_main, lbl_sub) in zip(snapshots, band_specs):
        fa_n = sum(1 for v in ops.values() for k, _ in v if k == "FA")
        ha_n = sum(1 for v in ops.values() for k, _ in v if k == "HA")
        max_h = max(len(c) for c in before)
        mid_y = y_top + (max_h - 1) * dy / 2

        f.text(x_lbl, mid_y - 12, lbl_main, size=12, anchor="end", weight="bold")
        f.text(x_lbl, mid_y + 6, lbl_sub, size=11, anchor="end", color=ACCENT)
        f.text(x_lbl, mid_y + 22, f"{fa_n} FA, {ha_n} HA", size=10, anchor="end", mono=True, color=GREY)

        # Draw vertical rounded pills behind dots for each FA/HA
        for col, col_ops in ops.items():
            x = cx(col)
            row_idx = 0
            for kind, n_dots in col_ops:
                px = x - 8.5
                py = y_top + row_idx * dy - 8.5
                pw = 17.0
                ph = (n_dots - 1) * dy + 17.0
                dash = "3,2" if kind == "HA" else None
                fill = ACCENT_FILL if kind == "FA" else "#f8fbff"
                d_attr = f' stroke-dasharray="{dash}"' if dash else ""
                f.items.append(
                    f'<rect x="{px:.1f}" y="{py:.1f}" width="{pw:.1f}" height="{ph:.1f}" '
                    f'rx="8" ry="8" fill="{fill}" stroke="{ACCENT}" stroke-width="1.2"{d_attr}/>'
                )
                row_idx += n_dots

        # Draw dots
        for col in range(PROD_W):
            x = cx(col)
            for idx, (kind, _) in enumerate(before[col]):
                draw_dot(f, x, y_top + idx * dy, kind)

        # Draw column height labels underneath each band
        y_cnt = y_top + max_h * dy + 6
        f.text(x_lbl, y_cnt, "height", size=9, anchor="end", color=GREY)
        for col in range(PROD_W):
            h = len(before[col])
            color = ACCENT if col in ops else GREY
            f.text(cx(col), y_cnt, str(h), size=9, mono=True, color=color)

        # Horizontal separator line below band
        y_sep = y_cnt + 14
        f.line([(30, y_sep), (x_right + 16, y_sep)], color=LIGHT, sw=0.8, collide=False)

    # Final 2 rows band
    y_fin = 510
    mid_fin = y_fin + dy / 2
    f.text(x_lbl, mid_fin - 5, "Final (2 rows)", size=12, anchor="end", weight="bold")
    f.text(x_lbl, mid_fin + 12, "dadda_row0 + row1", size=10, anchor="end", mono=True, color=GREY)

    for col in range(PROD_W):
        x = cx(col)
        for idx, (kind, _) in enumerate(final_cols[col]):
            draw_dot(f, x, y_fin + idx * dy, kind)

    y_fcnt = y_fin + 2 * dy + 6
    f.text(x_lbl, y_fcnt, "height", size=9, anchor="end", color=GREY)
    for col in range(PROD_W):
        f.text(cx(col), y_fcnt, str(len(final_cols[col])), size=9, mono=True, color=GREY)

    # Final 16-bit CPA box
    f.boxed(cx(PROD_W - 1) - 18, y_fcnt + 14, (PROD_W - 1) * step + 36, 32,
            ["16-bit Carry-Propagate Adder  (dadda_row0 + dadda_row1 -> result[15:0])"],
            fill="#f4f4f4", stroke=INK, size=11, mono_lines=False)

    # Legend at bottom
    y_leg = 630
    lx = 60
    f.dot(lx, y_leg - 3, r=4.4, fill=INK)
    f.text(lx + 12, y_leg + 1, "original pp[r][c] bit", size=10, anchor="start", color=INK)

    lx = 215
    f.dot(lx, y_leg - 3, r=4.4, fill=ACCENT)
    f.text(lx + 12, y_leg + 1, "sum bit (same col)", size=10, anchor="start", color=INK)

    lx = 365
    f.items.append(f'<circle cx="{lx:.1f}" cy="{y_leg - 3:.1f}" r="4.4" fill="#ffffff" stroke="{ACCENT}" stroke-width="1.6"/>')
    f.text(lx + 12, y_leg + 1, "carry bit (from col-1)", size=10, anchor="start", color=INK)

    lx = 535
    f.items.append(f'<rect x="{lx:.1f}" y="{y_leg - 13:.1f}" width="18" height="20" rx="6" ry="6" fill="{ACCENT_FILL}" stroke="{ACCENT}" stroke-width="1.2"/>')
    f.text(lx + 26, y_leg + 1, "Full Adder (3 -> 2)", size=10, anchor="start", color=INK)

    lx = 700
    f.items.append(f'<rect x="{lx:.1f}" y="{y_leg - 13:.1f}" width="18" height="20" rx="6" ry="6" fill="#f8fbff" stroke="{ACCENT}" stroke-width="1.2" stroke-dasharray="3,2"/>')
    f.text(lx + 26, y_leg + 1, "Half Adder (2 -> 2)", size=10, anchor="start", color=INK)

    # Footnote
    f.text(30, 666,
           "Note: pp[r] has guaranteed 0s at col < 2r (omitted). Carry out of col 15 is dropped (mod 2^16). In each stage, carries from col-1 wait untouched for the next stage.",
           size=9.5, anchor="start", color=GREY)

    f.save(OUT, "dadda_tree_w8")


if __name__ == "__main__":
    main()
