#!/usr/bin/env python3
"""Generate publication-grade SVG diagrams for:
  - booth_r2_datapath.svg       (classic left->right RTL schematic w/ ALU trapezoid & FF clk triangles)
  - srt_r4_digit_selection.svg  (Parhami-style piecewise residual recurrence plot + sequence flow)
  - lzc_tree_w16.svg            (proportional bit-strip + highlighted winning tree path)
  - seq_waveforms.svg           (WaveDrom/IEEE timing diagram w/ inline latency span arrows)

All diagrams use svgkit.Fig layout verification and mirror the actual RTL.
"""
import re
import subprocess
from pathlib import Path

from svgkit import (
    Fig, INK, SUB, MUTED, RULE, SURFACE, FILL,
    BLUE, BLUE_BG, BLUE_BD, TEAL, TEAL_BG, TEAL_BD, AMBER, AMBER_BG, AMBER_BD,
)

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "diagrams"


# --------------------------------------------------------------------------
# 1. Sequential Booth radix-2 datapath (4.2.2 booth_radix2)
# --------------------------------------------------------------------------
def booth_r2():
    f = Fig(960, 456)
    f.header("Sequential Booth Radix-2 Multiplier  (booth_radix2)",
             "W+1 iterations  ·  Q_reg[W:0] extended for unsigned MSB = 1  ·  latency W+2 cycles")

    # Left: inputs -> Sign/Mag unit
    f.text(44, 152, "a, b", size=11, anchor="start", mono=True, weight="600", color=INK)
    f.text(44, 168, "a_signed, b_signed", size=9.5, anchor="start", mono=True, color=SUB)
    f.boxed(44, 190, 148, 92, ["|a| → M_reg", "|b| → Q_reg", "sign = sₐ ⊕ s_b"],
            title="Sign / Mag", fill=SURFACE, stroke=SUB, size=10, title_size=11)

    # Top: M_reg with clock caret
    f.boxed(274, 86, 156, 48, ["|a|  [W+1:0]"], title="M_reg",
            fill=BLUE_BG, stroke=BLUE, sw=1.3, size=10, title_size=11, title_color=BLUE)
    f.clk_tri(286, 134, size=5.5, side="bottom", color=BLUE)

    # Center: Classic trapezoid ALU (+/-)
    alu_pts = [(274, 174), (430, 174), (408, 232), (296, 232)]
    f.poly(alu_pts, fill="#FFFFFF", stroke=INK, sw=1.5, name="ALU")
    f.text(352, 200, "ADD / SUB", size=11.5, weight="bold", color=INK)
    f.text(352, 217, "A_reg ± M_reg", size=9.5, mono=True, color=SUB)

    # Booth Decode block (right of ALU)
    f.boxed(492, 174, 164, 58, ["01: +M   10: −M", "00, 11: keep"],
            title="Booth Decode", fill=SURFACE, stroke=SUB, size=9.5, title_size=10.5)

    # Control FSM block (top right, compact & aligned)
    f.boxed(724, 86, 192, 62, ["count = 0 … W", "start / rst → load"],
            title="Control", fill=SURFACE, stroke=SUB, dash="4,2", size=9.5, title_size=11)

    # Unified Shift Register Bar: A_reg | Q_reg | Qm1 with clock carets
    ry, rh = 286, 52
    f.rect(256, ry, 148, rh, fill=BLUE_BG, stroke=BLUE, sw=1.4, rx=5, name="A_reg")
    f.text(330, ry + 22, "A_reg", size=11, weight="600", color=BLUE)
    f.text(330, ry + 39, "[W+1:0]", size=9.5, mono=True, color=SUB)

    f.rect(404, ry, 148, rh, fill=BLUE_BG, stroke=BLUE, sw=1.4, rx=0, name="Q_reg")
    f.text(478, ry + 22, "Q_reg", size=11, weight="600", color=BLUE)
    f.text(478, ry + 39, "[W:0]", size=9.5, mono=True, color=SUB)

    f.rect(552, ry, 62, rh, fill=AMBER_BG, stroke=AMBER, sw=1.4, rx=5, name="Qm1")
    f.text(583, ry + 22, "Qm1", size=11, weight="600", color=AMBER)
    f.text(583, ry + 39, "1 bit", size=9.5, mono=True, color=SUB)

    # Shift-right visual indicator right underneath the register bar (white halo clears |b| wire)
    f.span_arrow(276, 594, ry + rh + 16, "", color=SUB, size=9.5, marker="arr_sub", above=False)
    f.rect(334, ry + rh + 18, 200, 15, fill="#FFFFFF", stroke=None, collide=False)
    f.text(434, ry + rh + 29, ">>> 1  (arithmetic shift right)", size=9.0, color=SUB, weight="600", collide=False)
    f.clk_tri(272, ry + rh, size=5.5, side="bottom", color=BLUE)
    f.text(285, ry + rh - 5, "clk", size=8.0, anchor="start", mono=True, color=MUTED, collide=False)

    # Right: Output sign-restore block
    f.boxed(694, 280, 200, 66, ["mag = {A_next[W−1:0], Q_reg[W:1]}", "res = sign ? −mag : mag"],
            title="Output (last cycle)", fill=TEAL_BG, stroke=TEAL, sw=1.3, size=8.8,
            title_size=10.5, title_color=TEAL)

    # ---- Orthogonal Manhattan wiring ----
    # Inputs into Sign/Mag
    f.line([(118, 174), (118, 190)], arrow=True, name="in_sm")
    # |a| -> M_reg
    f.line([(192, 214), (226, 214), (226, 110), (274, 110)], arrow=True, name="mag_a")
    f.text(232, 102, "|a|", size=9.5, anchor="start", mono=True, color=SUB)
    # |b| -> Q_reg (clean bottom bus, clears shift arrow label)
    f.line([(118, 282), (118, 386), (478, 386), (478, ry + rh)], arrow=True, name="mag_b")
    f.text(126, 378, "|b|", size=9.5, anchor="start", mono=True, color=SUB)
    # sign -> Output (clean lower rail)
    f.line([(72, 282), (72, 418), (794, 418), (794, 346)], arrow=True, name="sign_out")
    f.text(82, 410, "sign", size=9.5, anchor="start", mono=True, color=SUB)
    # M_reg -> ALU
    f.line([(352, 134), (352, 174)], arrow=True, name="M_to_ALU")
    # A_reg -> ALU
    f.line([(316, ry), (316, 232)], arrow=True, name="A_to_ALU")
    f.text(308, 263, "A", size=9.5, anchor="end", mono=True, color=SUB)
    # ALU -> A_reg (A_next)
    f.line([(380, 232), (380, ry)], arrow=True, color=BLUE, sw=1.5, marker="arr_blue", name="Anext_A")
    # Branch A_next -> Output
    f.dot(380, 256, r=3.0, fill=BLUE)
    f.line([(380, 256), (734, 256), (734, 280)], arrow=True, color=BLUE, sw=1.3,
           marker="arr_blue", name="Anext_out")
    f.text(448, 249, "A_next", size=9.5, anchor="start", mono=True, color=BLUE, weight="600")
    # {Q0, Qm1} -> Booth Decode
    f.line([(552, ry), (552, 232)], arrow=True, name="q0_qm1")
    f.text(560, 272, "{Q₀,Qm1}", size=9.2, anchor="start", mono=True, color=SUB)
    # Booth Decode -> ALU (op lands flush on slanted ALU edge at x=419)
    f.line([(492, 203), (419, 203)], arrow=True, color=SUB, marker="arr_sub", name="op", collide=False)
    f.text(456, 196, "op", size=9.5, mono=True, color=SUB)
    # Control -> Output (done)
    f.line([(794, 148), (794, 280)], arrow=True, color=SUB, dash="4,2", marker="arr_sub", name="done_ctrl")
    f.text(802, 214, "done", size=9.5, anchor="start", mono=True, color=SUB)
    # Output -> result
    f.line([(894, 313), (944, 313)], arrow=True, color=TEAL, sw=1.6, marker="arr_teal", name="res_out")
    f.text(900, 304, "result", size=9.2, anchor="start", mono=True, color=TEAL, weight="600")
    f.text(900, 329, "[2W−1:0]", size=8.2, anchor="start", mono=True, color=MUTED)

    f.save(OUT / "booth_r2_datapath.svg", "booth_r2")


# --------------------------------------------------------------------------
# 2. SRT radix-4 divider (4.3.4 srt_radix4_divider) — Parhami residual plot
# --------------------------------------------------------------------------
def srt_r4():
    f = Fig(960, 444)
    f.header("SRT Radix-4 Divider  (srt_radix4_divider)",
             "Full-precision thresholds  ·  digit set {−2, −1, 0, +1, +2}  ·  latency W/2 + 2 cycles")

    # ---- Panel (a): Piecewise-linear residual recurrence plot ----
    f.rect(28, 72, 578, 344, fill="#FFFFFF", stroke=RULE, sw=1.0, rx=10, collide=False)
    f.text(46, 96, "(a)", size=11, anchor="start", weight="bold", color=BLUE)
    f.text(72, 96, "Residual recurrence:  r_next = r′ − q·d", size=12, anchor="start", weight="600")

    # Plot coordinates (generous left/right margins inside card a)
    px0, px1 = 86, 548
    py_mid = 238
    sx = (px1 - px0) / 5.0          # r'/d in [-2.5, +2.5]
    sy = 96.0                       # 1.0 * d vertically
    X = lambda v: px0 + (v + 2.5) * sx
    Y = lambda v: py_mid - v * sy

    # Shaded invariant band |r_next| <= 2/3 d (dashed) & actual capture [-0.5d, +0.5d] (soft blue)
    f.rect(px0, Y(2 / 3), px1 - px0, Y(-2 / 3) - Y(2 / 3), fill=SURFACE, stroke=None, collide=False)
    f.rect(px0, Y(0.5), px1 - px0, Y(-0.5) - Y(0.5), fill=BLUE_BG, stroke=None, collide=False)
    for bv in (2 / 3, -2 / 3):
        f.line([(px0, Y(bv)), (px1, Y(bv))], color=AMBER_BD, sw=1.0, dash="4,3", collide=False)

    # Vertical threshold lines
    for tv in (-1.5, -0.5, 0.5, 1.5):
        f.line([(X(tv), Y(1.0)), (X(tv), Y(-1.0))], color=RULE, sw=1.0, dash="3,3", collide=False)

    # Axes
    f.line([(px0, py_mid), (px1 + 10, py_mid)], arrow=True, color=SUB, sw=1.1, marker="arr_sub", collide=False)
    f.line([(X(0), Y(-1.02)), (X(0), Y(1.12))], arrow=True, color=SUB, sw=1.1, marker="arr_sub", collide=False)
    f.text(px1 + 14, py_mid + 4, "r′/d", size=10, anchor="start", mono=True, color=SUB)
    f.text(X(0) + 8, Y(1.10), "r_next/d", size=9.5, anchor="start", mono=True, color=SUB)

    # Sawtooth segments: (lo, hi, q, closed_lo, closed_hi, color)
    segs = [
        (-2.5, -1.5, -2, True,  True,  TEAL),
        (-1.5, -0.5, -1, False, True,  INK),
        (-0.5,  0.5,  0, False, False, BLUE),
        ( 0.5,  1.5,  1, True,  False, INK),
        ( 1.5,  2.5,  2, True,  True,  TEAL),
    ]
    for lo, hi, q, c_lo, c_hi, col in segs:
        f.line([(X(lo), Y(lo - q)), (X(hi), Y(hi - q))], color=col, sw=2.6, collide=False)
        if c_lo:
            f.dot(X(lo), Y(lo - q), r=3.6, fill=col)
        else:
            f.ring(X(lo), Y(lo - q), r=3.6, stroke=col, fill="#FFFFFF", sw=1.7)
        if c_hi:
            f.dot(X(hi), Y(hi - q), r=3.6, fill=col)
        else:
            f.ring(X(hi), Y(hi - q), r=3.6, stroke=col, fill="#FFFFFF", sw=1.7)
        q_lbl = f"+{q}" if q > 0 else ("−" + str(-q) if q < 0 else "0")
        f.badge(X((lo + hi) / 2), Y(0.84), f"q = {q_lbl}",
                fill=BLUE_BG if q == 0 else (TEAL_BG if abs(q) == 2 else SURFACE),
                stroke=BLUE_BD if q == 0 else (TEAL_BD if abs(q) == 2 else "#CBD5E1"),
                color=col, size=9.5, pad_x=7)

    # Axis ticks
    for tv, lbl in [(-1.5, "−1.5"), (-0.5, "−0.5"), (0.5, "+0.5"), (1.5, "+1.5")]:
        f.line([(X(tv), py_mid - 4), (X(tv), py_mid + 4)], color=SUB, sw=1.1, collide=False)
        f.text(X(tv), py_mid + 16, lbl, size=9.5, mono=True, color=SUB)
    for yv, lbl in [(2 / 3, "+2/3"), (0.5, "+1/2"), (-0.5, "−1/2"), (-2 / 3, "−2/3")]:
        y_pos = Y(yv) + (1.5 if abs(yv) > 0.6 else 5.5)
        f.text(px0 - 8, y_pos, lbl, size=8.5, anchor="end", mono=True,
               color=AMBER if abs(yv) > 0.6 else BLUE)

    # Compact key row inside (a)
    f.rect(52, 376, 14, 10, fill=BLUE_BG, stroke=BLUE_BD, sw=0.8, rx=2, collide=False)
    f.text(72, 385, "|r_next| ≤ 0.5d", size=9.5, anchor="start", mono=True, color=BLUE)
    f.line([(206, 381), (228, 381)], color=AMBER_BD, sw=1.4, dash="4,3", collide=False)
    f.text(234, 385, "±⅔d invariant", size=9.5, anchor="start", color=AMBER)
    f.text(586, 385, "d = d_norm ∈ [0.5, 1)", size=9.5, anchor="end", mono=True, color=MUTED)
    f.text(52, 403, "r′ = 4·r + next 2 bits of |a|   ·   b = 0 → div_by_zero = 1", size=9.2, anchor="start",
           mono=True, color=MUTED)

    # ---- Panel (b): Clean 4-step sequence flowchart ----
    f.rect(624, 72, 308, 344, fill="#FFFFFF", stroke=RULE, sw=1.0, rx=10, collide=False)
    f.text(642, 96, "(b)", size=11, anchor="start", weight="bold", color=BLUE)
    f.text(668, 96, "Iteration flow", size=12, anchor="start", weight="600")

    steps = [
        ("1. Normalize (LZC)", ["d_norm = |b| << lzc", "r₀ = top(|a| << lzc)"], SURFACE, SUB),
        ("2. SRT Step",        ["select q ∈ {−2..+2}", "shift Q+/Q−, update r"], BLUE_BG, BLUE),
        ("3. Correct",         ["q = Q+ − Q−", "r < 0: q−1, r+d_norm"], SURFACE, SUB),
        ("4. Restore",         ["rem = r >> lzc", "apply sign(a, b)"], TEAL_BG, TEAL),
    ]
    bx, bw, bh, gap = 650, 224, 56, 22
    for k, (t, ls, bg, bd) in enumerate(steps):
        by = 114 + k * (bh + gap)
        f.boxed(bx, by, bw, bh, ls, title=t, fill=bg, stroke=bd, sw=1.3, rx=7,
                size=9.5, title_size=10.5, title_color=bd if k in (1, 3) else INK)
        if k:
            f.line([(bx + bw / 2, by - gap), (bx + bw / 2, by)], arrow=True,
                   color=SUB, marker="arr_sub", name=f"seq{k}")

    # Loop-back arrow on step 2 (W/2 + 1 iterations)
    y_s2 = 114 + (bh + gap)
    f.line([(bx + bw, y_s2 + 14), (bx + bw + 32, y_s2 + 14),
            (bx + bw + 32, y_s2 + bh - 14), (bx + bw, y_s2 + bh - 14)],
           arrow=True, color=BLUE, sw=1.3, marker="arr_blue", name="loop_back")
    f.badge(bx + bw + 32, y_s2 + bh / 2, "W/2+1", fill=BLUE_BG, stroke=BLUE_BD,
            color=BLUE, size=8.5, mono=True, pad_x=5, h=16)

    f.save(OUT / "srt_r4_digit_selection.svg", "srt_r4")


# --------------------------------------------------------------------------
# 3. Leading-count tree (4.4.2 leading_count_tree) — proportional bit strip
# --------------------------------------------------------------------------
def lzc_tree():
    f = Fig(960, 412)
    f.header("Recursive Leading-Count Tree  (leading_count_tree)",
             "FANIN = 4, mode = LZC  ·  proportional bit widths reveal the trailing odd group")

    def panel(x0, pw, tag, title, width, groups, data, sel_idx, pos):
        bits = data.replace("_", "")
        assert len(bits) == width

        f.rect(x0, 72, pw, 314, fill="#FFFFFF", stroke=RULE, sw=1.0, rx=10, collide=False)
        f.text(x0 + 18, 96, tag, size=11, anchor="start", weight="bold", color=BLUE)
        f.text(x0 + 44, 96, title, size=12, anchor="start", weight="600")

        # Proportional bit-strip input bar
        bar_x, bar_w, bar_y, bar_h = x0 + 24, pw - 48, 120, 34
        bit_w = bar_w / width
        first_one = bits.find("1")
        for b_idx, ch in enumerate(bits):
            bx = bar_x + b_idx * bit_w
            if b_idx == first_one:
                bf, tc = BLUE, "#FFFFFF"
            elif first_one == -1 or b_idx < first_one:
                bf, tc = FILL, SUB
            else:
                bf, tc = "#FFFFFF", MUTED
            f.rect(bx, bar_y, bit_w, bar_h, fill=bf, stroke=RULE, sw=0.8, collide=False)
            f.text(bx + bit_w / 2, bar_y + 21, ch, size=10.5, mono=True,
                   weight="bold" if b_idx == first_one else "normal", color=tc)

        # Group divider borders & leaf nodes scaled proportionally
        centers = []
        leaf_y, leaf_h = 192, 54
        cur_b = 0
        for k, (hi, lo) in enumerate(groups):
            gw_bits = hi - lo + 1
            gx = bar_x + cur_b * bit_w
            gw = gw_bits * bit_w
            chosen = k == sel_idx
            seg = bits[cur_b: cur_b + gw_bits]
            v = "1" if "1" in seg else "0"

            # Outer group border on bit strip
            f.rect(gx, bar_y, gw, bar_h, fill="none",
                   stroke=BLUE if chosen else SUB, sw=1.8 if chosen else 1.1, collide=False)
            f.text(gx + gw / 2, bar_y - 6, f"[{hi}:{lo}]", size=8.5, mono=True,
                   color=BLUE if chosen else MUTED)

            # Leaf box centered beneath group (clean gap even for 1-bit odd tail)
            lw = max(gw - 10, 44)
            lx = gx + gw / 2 - lw / 2
            if lx + lw > bar_x + bar_w + 6:
                lx = bar_x + bar_w + 6 - lw
            lcx = lx + lw / 2

            # Short connector from bit-strip group to leaf
            f.line([(gx + gw / 2, bar_y + bar_h), (lcx, leaf_y)],
                   color=BLUE if chosen else MUTED, sw=1.6 if chosen else 1.0,
                   arrow=True, marker="arr_blue" if chosen else "arr_sub", collide=False)

            leaf_lines = [f"v={v}", f"p={pos-lo}"] if chosen else [f"v={v}"]
            f.boxed(lx, leaf_y, lw, leaf_h, leaf_lines,
                    title=f"G{k} ({gw_bits}b)",
                    fill=BLUE_BG if chosen else SURFACE,
                    stroke=BLUE if chosen else "#CBD5E1",
                    sw=1.5 if chosen else 1.0, rx=6,
                    size=8.6, title_size=9.2,
                    title_color=BLUE if chosen else SUB,
                    line_color=BLUE if chosen else MUTED)
            centers.append((lcx, chosen))
            cur_b += gw_bits

        # Priority select node
        py, ph = 278, 42
        px, pw_n = x0 + 68, pw - 136
        for k, (cx_l, chosen) in enumerate(centers):
            tx = px + pw_n * (k + 0.5) / len(centers)
            mid = (leaf_y + leaf_h + py) / 2
            f.line([(cx_l, leaf_y + leaf_h), (cx_l, mid), (tx, mid), (tx, py)],
                   color=BLUE if chosen else MUTED, sw=1.9 if chosen else 1.0,
                   arrow=True, marker="arr_blue" if chosen else "arr_sub", collide=False)

        f.boxed(px, py, pw_n, ph,
                [f"G{sel_idx}  →  pos = {pos}"],
                title="Priority Select (MSB first)",
                fill="#FFFFFF", stroke=INK, sw=1.3, rx=7, size=10, title_size=10)

        # Output badge
        cnt = width - 1 - pos
        f.line([(x0 + pw / 2, py + ph), (x0 + pw / 2, 342)],
               color=TEAL, sw=1.7, arrow=True, marker="arr_teal", collide=False)
        f.badge(x0 + pw / 2, 356, f"count = {width}−1−{pos} = {cnt}",
                fill=TEAL_BG, stroke=TEAL_BD, color=TEAL, size=10, mono=True, pad_x=12, h=24)

    panel(28, 442, "(a)", "W = 16, FANIN = 4  →  GROUP_W = 4", 16,
          [(15, 12), (11, 8), (7, 4), (3, 0)], "0010_0101_0000_0000", 0, 13)
    panel(490, 442, "(b)", "W = 10, FANIN = 4  →  GROUP_W = 3 (odd tail)", 10,
          [(9, 7), (6, 4), (3, 1), (0, 0)], "00_0000_0001", 3, 0)

    f.save(OUT / "lzc_tree_w16.svg", "lzc_tree")


# --------------------------------------------------------------------------
# 4. start -> done timing diagram (WaveDrom / IEEE standard)
# --------------------------------------------------------------------------
NAMES = [
    ("r4", "booth_radix4"),
    ("s4", "srt_radix4_divider"),
    ("sa", "shift_add_multiplier"),
    ("rs", "restoring_divider"),
    ("nr", "non_restoring_divider"),
    ("s2", "srt_radix2_divider"),
    ("r2", "booth_radix2"),
]
FORMULA = {"booth_radix4": "W/2+2", "srt_radix4_divider": "W/2+2", "booth_radix2": "W+2"}


def measured_done_cycles():
    out = subprocess.run(["make", "-s", "trace"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    first = {}
    for line in out.splitlines():
        m = re.match(r"CYC=(\d+)", line)
        if not m:
            continue
        cyc = int(m.group(1))
        for key, val in re.findall(r"(\w\w)=([01])", line):
            if val == "1" and key not in first:
                first[key] = cyc
    return {name: first[key] for key, name in NAMES}


def seq_waveforms():
    done = measured_done_cycles()
    n_cyc = 12
    f = Fig(960, 412)
    f.header("Sequential Handshake Latency  (W = 8)",
             "Measured via Verilator trace_seq.sv (a = 171, b = 3, unsigned)  ·  C0 captures start")

    xl, x0, dx = 34, 240, 52
    xe = x0 + n_cyc * dx - 10
    top, row = 98, 32

    # Alternating subtle cycle columns
    for c in range(n_cyc):
        xc_l = x0 + c * dx
        if c % 2 == 0:
            f.rect(xc_l, 74, dx, (len(NAMES) + 2) * row + 8, fill=SURFACE, stroke=None, collide=False)
        xc_mid = xc_l + dx / 2
        f.text(xc_mid, 82, f"C{c}", size=9.5, mono=True,
               color=BLUE if c == 0 else MUTED, weight="600" if c == 0 else "normal")
        f.line([(xc_mid, 88), (xc_mid, top + (len(NAMES) + 2) * row - 10)],
               color=RULE, sw=1.0, dash="3,3", collide=False)

    # clk
    y_hi, y_lo = top - 7, top + 7
    pts = [(x0 - 16, y_hi), (x0, y_hi), (x0, y_lo)]
    for c in range(n_cyc):
        xc = x0 + c * dx + dx / 2
        pts += [(xc, y_lo), (xc, y_hi), (xc + dx / 2, y_hi), (xc + dx / 2, y_lo)]
    f.text(xl, top + 4, "clk", size=11, anchor="start", mono=True, weight="600", color=INK)
    f.line(pts, color=SUB, sw=1.35, collide=False)

    # start pulse
    ys = top + row
    f.text(xl, ys + 4, "start", size=11, anchor="start", mono=True, weight="600", color=BLUE)
    f.rect(x0, ys - 7, dx, 14, fill=BLUE_BG, stroke=None, collide=False)
    f.line([(x0 - 16, ys + 7), (x0, ys + 7), (x0, ys - 7), (x0 + dx, ys - 7),
            (x0 + dx, ys + 7), (xe, ys + 7)], color=BLUE, sw=1.8, collide=False)

    # done waveforms color-coded by latency class
    class_style = {
        6:  (BLUE,  BLUE_BG,  BLUE_BD,  "arr_blue"),
        9:  (TEAL,  TEAL_BG,  TEAL_BD,  "arr_teal"),
        10: (AMBER, AMBER_BG, AMBER_BD, "arr_amber"),
    }
    x_c0 = x0 + dx / 2
    for k, (_, name) in enumerate(NAMES):
        y = top + (k + 2) * row
        d = done[name]
        lat = d + 1
        col, bg, bd, mk = class_style.get(lat, (SUB, SURFACE, RULE, "arr_sub"))
        xd = x0 + d * dx + dx / 2

        # Soft fill under done == 1 region
        f.rect(xd, y - 7, xe - xd, 14, fill=bg, stroke=None, collide=False)
        f.text(xl, y + 4, name, size=10.5, anchor="start", mono=True, color=INK)
        f.line([(x0 - 16, y + 7), (xd, y + 7), (xd, y - 7), (xe, y - 7)],
               color=col, sw=1.8, collide=False)
        f.dot(xd, y - 7, r=2.6, fill=col)

        # Inline span arrow inside the idle window showing exact cycle count
        if k in (0, 2, 6):
            f.span_arrow(x_c0, xd - 2, y - 1, f"{lat} cycles", color=col, size=9,
                         marker=mk, above=True)

        f.badge(xe + 38, y, FORMULA.get(name, "W+1"),
                fill=bg, stroke=bd, color=col, size=9, mono=True, pad_x=7, h=17)

    # Clean compact footer legend
    yb = 392
    f.dot(36, yb - 3, r=3.5, fill=BLUE)
    f.text(46, yb, "radix-4 (W/2+2)", size=9.5, anchor="start", color=BLUE)
    f.dot(186, yb - 3, r=3.5, fill=TEAL)
    f.text(196, yb, "1-bit / iter (W+1)", size=9.5, anchor="start", color=TEAL)
    f.dot(336, yb - 3, r=3.5, fill=AMBER)
    f.text(346, yb, "booth_r2 extra bit (W+2)", size=9.5, anchor="start", color=AMBER)
    f.text(926, yb, "done holds until next start", size=9.5, anchor="end", color=MUTED)

    f.save(OUT / "seq_waveforms.svg", "seq_waveforms")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    booth_r2()
    srt_r4()
    lzc_tree()
    seq_waveforms()


if __name__ == "__main__":
    main()
