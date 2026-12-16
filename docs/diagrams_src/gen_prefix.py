#!/usr/bin/env python3
"""Generate an exact 8-bit Brent-Kung vs Kogge-Stone prefix-graph SVG
directly from the Verilog generate conditions in 4.1.3 and 4.1.4.
"""
from pathlib import Path

OUT_PATH = Path(__file__).resolve().parents[1] / "diagrams" / "bka_vs_ksa_w8.svg"
W = 8


def bka_cells(width: int):
    """Exact Black Cell set matching 4.1.3.Brent_Kung_Adder.sv."""
    levels = (width - 1).bit_length()  # $clog2(8) = 3
    cells = []  # list of (stage_idx, target_i, src_j)
    # Up-sweep: s = 0..levels-1
    for s in range(levels):
        dist = 1 << s
        for i in range(width):
            if (i + 1) % (1 << (s + 1)) == 0:
                cells.append((s, i, i - dist))
    # Down-sweep: d = 0..levels-2
    for d in range(levels - 1):
        dist = 1 << (levels - 2 - d)
        stage = levels + d
        for j in range(width):
            if (j >= 3 * dist - 1) and (((j + 1) % (2 * dist)) == dist):
                cells.append((stage, j, j - dist))
    return cells, 2 * levels - 1  # 5 stages


def ksa_cells(width: int):
    """Exact Black Cell set matching 4.1.4.Kogge_Stone_Adder.sv."""
    stages = (width - 1).bit_length()  # 3
    cells = []
    for s in range(stages):
        dist = 1 << s
        for i in range(width):
            if i >= dist:
                cells.append((s, i, i - dist))
    return cells, stages


def col_x(x0: float, step: float, bit: int) -> float:
    return x0 + (W - 1 - bit) * step


def render_panel(title: str, subtitle: str, x_left: float, cells, n_stages: int, accent: str) -> str:
    step = 51.0
    x0 = x_left + 90.0  # bit 7 (leaves generous left margin for row labels)
    y_in = 144.0
    y_pg = 182.0
    y_stage0 = 232.0
    stage_dy = 46.0 if n_stages == 5 else 78.0
    y_carry = 474.0
    y_sum = 530.0

    lines = []
    lines.append(f'<rect x="{x_left}" y="72" width="510" height="546" rx="6" fill="#ffffff" stroke="#cbd5e1" stroke-width="1.2"/>')
    lines.append(f'<text x="{x_left + 255}" y="95" text-anchor="middle" font-size="14" font-weight="700" fill="#0f172a">{title}</text>')
    lines.append(f'<text x="{x_left + 255}" y="113" text-anchor="middle" font-size="11" fill="#475569">{subtitle}</text>')

    # Row labels
    lines.append(f'<g font-size="10.5" fill="#64748b" text-anchor="end">')
    lines.append(f'  <text x="{x0 - 18}" y="{y_in + 4}">a_i, b_eff_i</text>')
    lines.append(f'  <text x="{x0 - 18}" y="{y_pg + 4}">(p_i, g_i)</text>')
    for s in range(n_stages):
        ys = y_stage0 + s * stage_dy
        lbl = f"Up {s}" if (n_stages == 5 and s < 3) else (f"Dn {s-3}" if n_stages == 5 else f"Stg {s}")
        lines.append(f'  <text x="{x0 - 18}" y="{ys + 4}">{lbl}</text>')
    lines.append(f'  <text x="{x0 - 18}" y="{y_carry + 4}">c_{{i+1}}</text>')
    lines.append(f'  <text x="{x0 - 18}" y="{y_sum + 4}">s_i</text>')
    lines.append('</g>')

    # Bit headers & vertical rails
    for b in range(W):
        xb = col_x(x0, step, b)
        lines.append(f'<text x="{xb}" y="{y_in - 6}" text-anchor="middle" font-size="11" font-weight="700" fill="#0f172a">{b}</text>')
        lines.append(f'<line x1="{xb}" y1="{y_in + 4}" x2="{xb}" y2="{y_sum - 14}" stroke="#cbd5e1" stroke-width="1.3"/>')
        # Pre-processing (p_i, g_i) square
        lines.append(f'<rect x="{xb - 6}" y="{y_pg - 6}" width="12" height="12" fill="#f8fafc" stroke="#334155" stroke-width="1.2"/>')

    # ctrl rail entering c0 -> s0, plus carry diamonds
    x_ctrl = col_x(x0, step, 0) + 34.0
    lines.append(f'<text x="{x_ctrl}" y="{y_carry - 14}" text-anchor="middle" font-size="10" font-weight="700" fill="#334155">ctrl (c0)</text>')
    lines.append(f'<line x1="{x_ctrl}" y1="{y_carry - 8}" x2="{x_ctrl}" y2="{y_carry}" stroke="#334155" stroke-width="1.3"/>')
    lines.append(f'<line x1="{x_ctrl}" y1="{y_carry}" x2="{col_x(x0, step, 0) + 8}" y2="{y_sum - 11}" stroke="#475569" stroke-width="1.3" marker-end="url(#arr)"/>')

    # Diagonal prefix wires + black cells
    for (s, i, j) in cells:
        y_prev = y_pg if s == 0 else (y_stage0 + (s - 1) * stage_dy)
        y_cur = y_stage0 + s * stage_dy
        xi = col_x(x0, step, i)
        xj = col_x(x0, step, j)
        lines.append(f'<line x1="{xj}" y1="{y_prev + 5}" x2="{xi}" y2="{y_cur}" stroke="{accent}" stroke-width="1.7"/>')

    for (s, i, _) in cells:
        y_cur = y_stage0 + s * stage_dy
        xi = col_x(x0, step, i)
        lines.append(f'<circle cx="{xi}" cy="{y_cur}" r="5.5" fill="#0f172a" stroke="#ffffff" stroke-width="1.2"/>')

    # Carry diamonds c[i+1] at col i, feeding s_{i+1} at col i+1 (and c[8] -> ext)
    for i in range(W):
        xi = col_x(x0, step, i)
        lines.append(f'<polygon points="{xi},{y_carry-7} {xi+7},{y_carry} {xi},{y_carry+7} {xi-7},{y_carry}" fill="#94a3b8" stroke="#0f172a" stroke-width="1.1"/>')
        if i < W - 1:
            x_next = col_x(x0, step, i + 1)
            lines.append(f'<line x1="{xi - 4}" y1="{y_carry + 4}" x2="{x_next + 8}" y2="{y_sum - 11}" stroke="#475569" stroke-width="1.3" marker-end="url(#arr)"/>')
        else:
            # c[8] -> extended result[9:8]
            lines.append(f'<line x1="{xi}" y1="{y_carry + 7}" x2="{xi}" y2="{y_sum + 24}" stroke="#0f172a" stroke-width="1.3" marker-end="url(#arr)"/>')
            lines.append(f'<rect x="{xi - 34}" y="{y_sum + 26}" width="88" height="20" rx="3" fill="#f1f5f9" stroke="#475569" stroke-width="1"/>')
            lines.append(f'<text x="{xi + 10}" y="{y_sum + 40}" text-anchor="middle" font-size="10" font-weight="600" fill="#0f172a">c8 -&gt; result[9:8]</text>')

    # Sum XOR circles / boxes
    for i in range(W):
        xi = col_x(x0, step, i)
        lines.append(f'<rect x="{xi - 13}" y="{y_sum - 10}" width="26" height="20" rx="3" fill="#f8fafc" stroke="{accent}" stroke-width="1.2"/>')
        lines.append(f'<text x="{xi}" y="{y_sum + 4}" text-anchor="middle" font-size="10.5" font-weight="700" fill="#0f172a">s{i}</text>')

    lines.append(f'<text x="{x_left + 255}" y="604" text-anchor="middle" font-size="10.5" fill="#475569">{len(cells)} Black Cells · {n_stages} Prefix Stages · s_i = p_i XOR c_i</text>')
    return "\n".join(lines)


def main():
    b_cells, b_stages = bka_cells(W)
    k_cells, k_stages = ksa_cells(W)
    svg = [
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 636" width="1080" height="636" font-family="Segoe UI, Arial, sans-serif">',
        '  <defs>',
        '    <marker id="arr" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5.5" markerHeight="5.5" orient="auto-start-reverse">',
        '      <path d="M 0 1 L 10 5 L 0 9 z" fill="#475569"/>',
        '    </marker>',
        '  </defs>',
        '  <rect width="1080" height="636" fill="#ffffff"/>',
        '  <text x="540" y="30" text-anchor="middle" font-size="17" font-weight="700" fill="#0f172a">8-bit Parallel Prefix Trees: Brent-Kung (bka_addsub) vs Kogge-Stone (ksa_addsub)</text>',
        '  <text x="540" y="50" text-anchor="middle" font-size="11.5" fill="#475569">Square = (p_i, g_i) pre-processing  |  Black circle = Black cell  |  Gray diamond = Carry out c_{i+1} (c_i routes to s_i)</text>',
        render_panel("Brent-Kung Adder (W=8)", "Up-sweep + Down-sweep: 11 cells, 5 stages", 20.0, b_cells, b_stages, "#2563eb"),
        render_panel("Kogge-Stone Adder (W=8)", "Minimum-depth prefix: 17 cells, 3 stages", 550.0, k_cells, k_stages, "#0f766e"),
        '</svg>',
    ]
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text("\n".join(svg) + "\n", encoding="utf-8")
    print(f"Wrote {OUT_PATH} ({len(b_cells)} BKA cells, {len(k_cells)} KSA cells)")


if __name__ == "__main__":
    main()
