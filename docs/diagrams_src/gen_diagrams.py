#!/usr/bin/env python3
"""Generate docs/diagrams/{booth_r2_datapath, srt_r4_digit_selection,
lzc_tree_w16, seq_waveforms}.svg.

All figures use svgkit.Fig, which refuses to write a file if a line touches a
block or a label (see svgkit.py). Signal names and widths follow the RTL.
"""
import re
import subprocess
from pathlib import Path

from svgkit import Fig, INK, GREY, LIGHT, FILL, ACCENT, ACCENT_FILL

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "diagrams"


# --------------------------------------------------------------------------
# Booth radix-2 (4.2.2 booth_radix2)
# --------------------------------------------------------------------------
def booth_r2():
    f = Fig(1000, 560)
    f.text(30, 30, "Sequential Booth radix-2 multiplier datapath (booth_radix2)", size=16,
           anchor="start", weight="bold")

    # blocks
    f.text(115, 132, "a, b, a_signed, b_signed", size=12, mono=True)
    f.boxed(30, 170, 170, 110, ["|a| → M_reg", "|b| → Q_reg", "sign = sa ⊕ sb"],
            title="Sign / magnitude", fill=FILL, size=12)
    f.boxed(300, 70, 170, 46, ["|a|, W+2 bits"], title="M_reg [W+1:0]", size=12)
    f.boxed(300, 170, 170, 60, ["A_next"], title="ADD / SUB", size=12)
    f.boxed(540, 170, 190, 60, ["01 → +M,  10 → −M", "00, 11 → keep"], title="Booth decode", size=12)
    f.boxed(260, 300, 150, 44, ["A_reg [W+1:0]"], size=12, fill=ACCENT_FILL, stroke=ACCENT)
    f.boxed(410, 300, 150, 44, ["Q_reg [W:0]"], size=12, fill=ACCENT_FILL, stroke=ACCENT)
    f.boxed(560, 300, 60, 44, ["Qm1"], size=12, fill=ACCENT_FILL, stroke=ACCENT)
    f.boxed(780, 70, 190, 80, ["count = 0 … W", "W+1 iterations"], title="Control", size=12)
    f.boxed(660, 410, 310, 70, ["mag = {A_next[W-1:0], Q_reg[W:1]}", "result = sign ? −mag : mag"],
            title="Output (last cycle)", size=12)

    # wires
    f.line([(115, 140), (115, 170)], arrow=True, name="in")
    f.line([(200, 200), (240, 200), (240, 93), (300, 93)], arrow=True, name="|a|")
    f.line([(115, 280), (115, 380), (485, 380), (485, 344)], arrow=True, name="|b|")
    f.line([(385, 116), (385, 170)], arrow=True, name="M")
    f.line([(320, 300), (320, 230)], arrow=True, name="A_reg->adder")
    f.line([(380, 230), (380, 300)], arrow=True, name="A_next->A_reg")
    f.line([(455, 230), (455, 252), (700, 252), (700, 410)], arrow=True, name="A_next->out")
    f.line([(560, 300), (560, 230)], arrow=True, name="Q0,Qm1")
    f.line([(540, 200), (470, 200)], arrow=True, name="op")
    f.line([(60, 280), (60, 445), (660, 445)], arrow=True, name="sign")
    f.line([(900, 150), (900, 410)], arrow=True, name="load")
    f.line([(815, 480), (815, 515)], arrow=True, name="result")

    # labels on wires
    f.text(505, 192, "op", size=11, color=GREY)
    f.text(568, 285, "{Q₀, Q₋₁}", size=11, anchor="start", mono=True, color=GREY)
    f.text(392, 272, "A_next", size=11, anchor="start", mono=True, color=GREY)
    f.text(330, 272, "A", size=11, anchor="start", mono=True, color=GREY)
    f.text(908, 285, "done", size=11, anchor="start", mono=True, color=GREY)
    f.text(72, 438, "sign", size=11, anchor="start", mono=True, color=GREY)
    f.text(825, 513, "result [2W-1:0]", size=11, anchor="start", mono=True, color=GREY)

    # caption
    f.text(30, 507, "Each cycle: A_reg ← A_next >>> 1,  Q_reg ← {A_next[0], Q_reg[W:1]},  Qm1 ← Q_reg[0].",
           size=12, anchor="start")
    f.text(30, 528, "Q_reg has W+1 bits so an unsigned b with MSB = 1 is not recoded as negative; "
                    "latency W+2 cycles.", size=12, anchor="start", color=GREY)
    f.save(OUT / "booth_r2_datapath.svg", "booth_r2")


# --------------------------------------------------------------------------
# SRT radix-4 (4.3.4 srt_radix4_divider)
# --------------------------------------------------------------------------
def srt_r4():
    f = Fig(1000, 470)
    f.text(30, 30, "SRT radix-4 divider: digit selection and iteration (srt_radix4_divider)", size=16,
           anchor="start", weight="bold")

    # (a) digit selection on the number line
    f.text(30, 70, "(a) Quotient digit vs. shifted partial remainder r′ = 4·r + next 2 dividend bits",
           size=13, anchor="start", weight="bold")
    x0, x1, y = 60, 600, 175
    scale = (x1 - x0) / 5.0                       # r'/d from -2.5 to +2.5
    X = lambda v: x0 + (v + 2.5) * scale
    regions = [(-2.5, -1.5, "q = −2", "r′ + 2d"), (-1.5, -0.5, "q = −1", "r′ + d"),
               (-0.5, 0.5, "q = 0", "r′"), (0.5, 1.5, "q = +1", "r′ − d"), (1.5, 2.5, "q = +2", "r′ − 2d")]
    for lo, hi, q, nxt in regions:
        fill = ACCENT_FILL if q == "q = 0" else FILL
        f.boxed(X(lo), 95, X(hi) - X(lo), 50, [f"r ← {nxt}"], title=q, fill=fill, size=11)
    f.line([(x0, y), (x1, y)], name="axis")
    for v, s in [(-1.5, "−1.5d"), (-0.5, "−0.5d"), (0, "0"), (0.5, "+0.5d"), (1.5, "+1.5d")]:
        f.line([(X(v), y - 6), (X(v), y + 6)], name=f"tick{s}")
        f.text(X(v), y + 24, s, size=12, mono=True)
    f.text(x1 + 8, y + 4, "r′", size=12, anchor="start", mono=True)
    rules = [
        "q = +2  if r′ ≥ +1.5d        q = +1  if r′ ≥ +0.5d",
        "q =  0  if r′ > −0.5d        q = −1  if r′ > −1.5d",
        "q = −2  otherwise",
    ]
    for k, s in enumerate(rules):
        f.text(60, 240 + k * 21, s, size=12, anchor="start")
    f.text(60, 318, "d = d_norm (divisor normalized to [0.5, 1)); thresholds are compared at full",
           size=12, anchor="start", color=GREY)
    f.text(60, 338, "precision, not via a truncated P-D table. The update keeps |r| ≤ 2/3·d.",
           size=12, anchor="start", color=GREY)
    f.text(60, 372, "b = 0: div_by_zero = 1, quotient = remainder = 0, done after the start cycle.",
           size=12, anchor="start", color=GREY)

    # (b) iteration flow
    f.text(660, 70, "(b) Sequence", size=13, anchor="start", weight="bold")
    steps = [
        ("Normalize (LZC)", ["d_norm = |b| << lzc", "r₀ = top bits of |a| << lzc"]),
        ("Iterate W/2 + 1 times", ["select q, update r", "Q+ / Q− digit shift-in"]),
        ("Correct", ["q = Q+ − Q−", "r < 0: q − 1, r + d_norm"]),
        ("De-normalize, sign", ["rem = r >> lzc", "apply signs of a, b"]),
    ]
    bx, bw, bh, gap = 660, 300, 64, 22
    for k, (t, ls) in enumerate(steps):
        by = 90 + k * (bh + gap)
        f.boxed(bx, by, bw, bh, ls, title=t, size=11, fill=ACCENT_FILL if k == 1 else "#ffffff",
                stroke=ACCENT if k == 1 else INK)
        if k:
            f.line([(bx + bw / 2, by - gap), (bx + bw / 2, by)], arrow=True, name=f"flow{k}")
    f.text(660, 450, "Latency: W/2 + 2 cycles.", size=12,
           anchor="start", color=GREY)
    f.save(OUT / "srt_r4_digit_selection.svg", "srt_r4")


# --------------------------------------------------------------------------
# Leading-count tree (4.4.2 leading_count_tree)
# --------------------------------------------------------------------------
def lzc_tree():
    f = Fig(1000, 500)
    f.text(30, 30, "Recursive leading-zero / leading-one counter (leading_count_tree)", size=16,
           anchor="start", weight="bold")

    def panel(x, w, title, width, groups, data, sel, pos, note):
        # groups: list of (hi, lo); sel: index of selected group; pos: global position
        f.text(x, 66, title, size=13, anchor="start", weight="bold")
        f.text(x, 90, f"data = {data}   (mode = LZC)", size=12, anchor="start", mono=True)
        n = len(groups)
        gw, gap = (w - (n - 1) * 14) / n, 14
        leaf_y, leaf_h = 112, 70
        centers = []
        for k, (hi, lo) in enumerate(groups):
            gx = x + k * (gw + gap)
            bits = data.replace("_", "")
            seg = bits[width - 1 - hi: width - lo]
            v = "1" if "1" in seg else "0"
            chosen = k == sel
            lines = [f"[{hi}:{lo}] {seg}", f"valid = {v}"]
            if chosen:
                lines.append(f"pos = {pos - lo}")
            f.boxed(gx, leaf_y, gw, leaf_h, lines, title=f"leaf G{k}", size=11,
                    fill=ACCENT_FILL if chosen else "#ffffff", stroke=ACCENT if chosen else INK)
            centers.append(gx + gw / 2)
        ry = 230
        f.boxed(x + 40, ry, w - 80, 60, [f"first valid group: G{sel}",
                                         f"position = g_start + local = {pos}"],
                title="Priority select (MSB group first)", size=11)
        for k, c in enumerate(centers):
            tx = x + 40 + (w - 80) * (k + 0.5) / n
            mid = (leaf_y + leaf_h + ry) / 2
            f.line([(c, leaf_y + leaf_h), (c, mid), (tx, mid), (tx, ry)], arrow=True, name=f"g{k}")
        cnt = width - 1 - pos
        f.boxed(x + 90, 330, w - 180, 50, [f"count = {width} − 1 − {pos} = {cnt}"],
                title="count = valid ? W−1−pos : W", size=11)
        f.line([(x + w / 2, ry + 60), (x + w / 2, 330)], arrow=True, name="cnt")
        for k, s in enumerate(note):
            f.text(x, 410 + k * 19, s, size=12, anchor="start", color=GREY if k else INK)

    panel(30, 440, "(a) W = 16, FANIN = 4  →  GROUP_W = 4", 16,
          [(15, 12), (11, 8), (7, 4), (3, 0)], "0010_0101_0000_0000", 0, 13,
          ["Each 4-bit group is a leaf (W ≤ FANIN).",
           "Wider inputs recurse: a group becomes a subtree."])
    panel(530, 440, "(b) W = 10, FANIN = 4  →  GROUP_W = 3", 10,
          [(9, 7), (6, 4), (3, 1), (0, 0)], "00_0000_0001", 3, 0,
          ["Last group is 1 bit wide: g_start = max(W − (g+1)·GROUP_W, 0).",
           "Without the clamp g_start underflows (bug in notes/bugs.md)."])
    f.save(OUT / "lzc_tree_w16.svg", "lzc_tree")


# --------------------------------------------------------------------------
# start -> done waveforms, measured with docs/diagrams_src/trace_seq.sv
# --------------------------------------------------------------------------
NAMES = [("r4", "booth_radix4"), ("s4", "srt_radix4_divider"), ("sa", "shift_add_multiplier"),
         ("rs", "restoring_divider"), ("nr", "non_restoring_divider"), ("s2", "srt_radix2_divider"),
         ("r2", "booth_radix2")]
FORMULA = {"booth_radix4": "W/2+2", "srt_radix4_divider": "W/2+2", "booth_radix2": "W+2"}


def measured_done_cycles():
    """Run `make trace` and return {module: first cycle with done = 1}."""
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
    f = Fig(1000, 470)
    f.text(30, 30, "start → done latency, W = 8 (measured with Verilator)", size=16, anchor="start",
           weight="bold")
    xl, x0, dx = 30, 250, 50
    xe = x0 + n_cyc * dx - 20
    top, row = 78, 34

    for c in range(n_cyc):
        xc = x0 + c * dx + dx / 2
        f.text(xc, 60, f"C{c}", size=11, color=GREY)
        f.line([(xc, 68), (xc, top + (len(NAMES) + 2) * row - 6)], color="#e3e3e3", sw=1.0,
               dash="3,3", name=f"grid{c}", collide=False)

    def label(k, s, mono=True):
        f.text(xl, top + k * row + 4, s, size=12, anchor="start", mono=mono)

    # clk
    y_hi, y_lo = top - 8, top + 8
    pts = [(x0 - 20, y_hi), (x0, y_hi), (x0, y_lo)]
    for c in range(n_cyc):
        xc = x0 + c * dx + dx / 2
        pts += [(xc, y_lo), (xc, y_hi), (xc + dx / 2, y_hi), (xc + dx / 2, y_lo)]
    label(0, "clk")
    f.line(pts, sw=1.3, name="clk")
    # start: high for one cycle around C0
    y = top + row
    label(1, "start")
    # set at the negedge before C0, cleared at the negedge after C0 (as in trace_seq.sv)
    f.line([(x0 - 20, y + 8), (x0, y + 8), (x0, y - 8), (x0 + dx, y - 8),
            (x0 + dx, y + 8), (xe, y + 8)], sw=1.3, color=ACCENT, name="start")

    for k, (_, name) in enumerate(NAMES):
        y = top + (k + 2) * row
        d = done[name]
        lat = d + 1
        formula = FORMULA.get(name, "W+1")
        label(k + 2, f"done  {name}")
        xd = x0 + d * dx + dx / 2
        f.line([(x0 - 20, y + 8), (xd, y + 8), (xd, y - 8), (xe, y - 8)], sw=1.3, name=f"done_{name}")
        f.text(xe + 8, y + 4, f"{lat} cycles ({formula})", size=11, anchor="start", color=GREY)

    yb = top + (len(NAMES) + 2) * row + 10
    f.text(30, yb, "C0 = clock edge that captures start. Latency counts C0 through the edge where done rises.",
           size=12, anchor="start")
    f.text(30, yb + 21, "done stays high until the next start; a start during an operation restarts it.",
           size=12, anchor="start", color=GREY)
    f.text(30, yb + 42, "Source: docs/diagrams_src/trace_seq.sv (a = 171, b = 3, unsigned), regenerated by this script.",
           size=12, anchor="start", color=GREY)
    f.save(OUT / "seq_waveforms.svg", "seq_waveforms")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    booth_r2()
    srt_r4()
    lzc_tree()
    seq_waveforms()


if __name__ == "__main__":
    main()
