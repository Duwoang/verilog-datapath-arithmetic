#!/usr/bin/env python3
"""Generate clean academic SVG diagrams for Booth R2, SRT R4, LZC Tree, and
Verilator-traced sequential waveforms."""
from pathlib import Path

OUT_DIR = Path(__file__).resolve().parents[1] / "diagrams"


def write_booth_r2():
    svg = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 980 460" width="980" height="460" font-family="Segoe UI, Arial, sans-serif">
  <defs>
    <marker id="arr" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#334155"/>
    </marker>
  </defs>
  <rect width="980" height="460" fill="#ffffff"/>
  <text x="490" y="30" text-anchor="middle" font-size="17" font-weight="700" fill="#0f172a">Sequential Booth Radix-2 Datapath (booth_radix2)</text>
  <text x="490" y="50" text-anchor="middle" font-size="11.5" fill="#475569">Q_reg[W:0] adds 1 MSB bit so unsigned inputs with MSB=1 (e.g. 128) are never read as negative</text>

  <!-- Operand Prep -->
  <rect x="28" y="80" width="210" height="145" rx="6" fill="#f8fafc" stroke="#334155" stroke-width="1.3"/>
  <text x="133" y="102" text-anchor="middle" font-size="12.5" font-weight="700" fill="#0f172a">1. Magnitude &amp; Sign Prep</text>
  <text x="133" y="124" text-anchor="middle" font-size="11" fill="#334155">Inputs: a, b, a_signed, b_signed</text>
  <text x="133" y="146" text-anchor="middle" font-size="11" font-family="Consolas, monospace" fill="#1e40af">a_mag[W+1:0] = |a|</text>
  <text x="133" y="166" text-anchor="middle" font-size="11" font-family="Consolas, monospace" fill="#1e40af">b_mag[W:0]   = |b|</text>
  <text x="133" y="192" text-anchor="middle" font-size="10.5" fill="#475569">result_sign = sign(a) XOR sign(b)</text>
  <text x="133" y="210" text-anchor="middle" font-size="10" fill="#64748b">Latched on posedge clk (start=1)</text>

  <!-- Registers M, A, Q, Qm1 -->
  <rect x="290" y="80" width="150" height="48" rx="5" fill="#f1f5f9" stroke="#334155" stroke-width="1.3"/>
  <text x="365" y="102" text-anchor="middle" font-size="12" font-weight="700" fill="#0f172a">M_reg [W+1:0]</text>
  <text x="365" y="118" text-anchor="middle" font-size="10.5" fill="#475569">Multiplicand |a|</text>

  <rect x="475" y="80" width="150" height="48" rx="5" fill="#f1f5f9" stroke="#334155" stroke-width="1.3"/>
  <text x="550" y="102" text-anchor="middle" font-size="12" font-weight="700" fill="#0f172a">A_reg [W+1:0]</text>
  <text x="550" y="118" text-anchor="middle" font-size="10.5" fill="#475569">Accumulator (init 0)</text>

  <rect x="290" y="315" width="225" height="52" rx="5" fill="#eff6ff" stroke="#2563eb" stroke-width="1.3"/>
  <text x="402" y="337" text-anchor="middle" font-size="12" font-weight="700" fill="#1e3a8a">Q_reg [W:0]  (W+1 bits)</text>
  <text x="402" y="354" text-anchor="middle" font-size="10.5" fill="#1e40af">Shift right 1: {A_next[0], Q_reg[W:1]}</text>

  <rect x="540" y="315" width="90" height="52" rx="5" fill="#eff6ff" stroke="#2563eb" stroke-width="1.3"/>
  <text x="585" y="337" text-anchor="middle" font-size="12" font-weight="700" fill="#1e3a8a">Qm1</text>
  <text x="585" y="354" text-anchor="middle" font-size="10.5" fill="#1e40af">Q_reg[0]</text>

  <!-- Booth Decode + Add/Sub ALU -->
  <rect x="290" y="170" width="145" height="90" rx="6" fill="#f8fafc" stroke="#334155" stroke-width="1.3"/>
  <text x="362" y="191" text-anchor="middle" font-size="11.5" font-weight="700" fill="#0f172a">Booth Decode</text>
  <g font-size="10.5" font-family="Consolas, monospace" fill="#334155">
    <text x="304" y="210">01 : +M_reg</text>
    <text x="304" y="227">10 : -M_reg</text>
    <text x="304" y="244">00/11 :  0</text>
  </g>

  <polygon points="470,175 630,175 605,245 495,245" fill="#f0fdf4" stroke="#0f766e" stroke-width="1.5"/>
  <text x="550" y="205" text-anchor="middle" font-size="12" font-weight="700" fill="#0f766e">Add / Sub</text>
  <text x="550" y="224" text-anchor="middle" font-size="11" font-family="Consolas, monospace" fill="#115e59">A_next</text>

  <!-- Control & Counter -->
  <rect x="720" y="80" width="230" height="125" rx="6" fill="#f8fafc" stroke="#334155" stroke-width="1.3"/>
  <text x="835" y="102" text-anchor="middle" font-size="12.5" font-weight="700" fill="#0f172a">Control &amp; Counter</text>
  <text x="835" y="126" text-anchor="middle" font-size="11" fill="#334155">count: 0 .. WIDTH</text>
  <text x="835" y="146" text-anchor="middle" font-size="11" font-weight="700" fill="#0f172a">Latency: WIDTH + 2 cycles</text>
  <text x="835" y="166" text-anchor="middle" font-size="10.5" fill="#475569">(W=8 -&gt; 10 cyc, W=32 -&gt; 34 cyc)</text>
  <text x="835" y="188" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#0f766e">count == WIDTH -&gt; done = 1</text>

  <!-- Output Stage -->
  <rect x="720" y="280" width="230" height="110" rx="6" fill="#f8fafc" stroke="#334155" stroke-width="1.3"/>
  <text x="835" y="302" text-anchor="middle" font-size="12.5" font-weight="700" fill="#0f172a">Output Assembly</text>
  <text x="835" y="324" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#1e40af">mag = {A_next[W-1:0], Q_reg[W:1]}</text>
  <text x="835" y="352" text-anchor="middle" font-size="11" fill="#0f172a">result = result_sign ? -mag : mag</text>
  <text x="835" y="376" text-anchor="middle" font-size="10" fill="#64748b">Registered on final cycle</text>

  <!-- Note Box -->
  <rect x="28" y="275" width="225" height="122" rx="6" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1.2"/>
  <text x="140" y="296" text-anchor="middle" font-size="11.5" font-weight="700" fill="#0f172a">Why +1 bit in Q_reg?</text>
  <text x="140" y="316" text-anchor="middle" font-size="10.2" fill="#334155">b = 8'd128: 8b Q reads MSB as -128.</text>
  <text x="140" y="334" text-anchor="middle" font-size="10.2" font-family="Consolas, monospace" fill="#1e40af">9b Q = 0_1000_0000:</text>
  <text x="140" y="352" text-anchor="middle" font-size="10.2" font-family="Consolas, monospace" fill="#334155">(Q7,Q6)=10 -&gt; -M*2^7</text>
  <text x="140" y="369" text-anchor="middle" font-size="10.2" font-family="Consolas, monospace" fill="#334155">(Q8,Q7)=01 -&gt; +M*2^8</text>
  <text x="140" y="387" text-anchor="middle" font-size="10.5" font-weight="700" fill="#0f766e">Net contribution = +128*M</text>

  <!-- Arrows -->
  <line x1="238" y1="104" x2="286" y2="104" stroke="#334155" stroke-width="1.4" marker-end="url(#arr)"/>
  <path d="M 238,164 L 264,164 L 264,340 L 286,340" fill="none" stroke="#334155" stroke-width="1.4" marker-end="url(#arr)"/>
  <path d="M 133,225 L 133,255 L 250,255 L 250,425 L 835,425 L 835,394" fill="none" stroke="#64748b" stroke-width="1.3" marker-end="url(#arr)"/>
  <text x="500" y="418" text-anchor="middle" font-size="10.5" fill="#475569">result_sign</text>

  <line x1="365" y1="128" x2="495" y2="173" stroke="#334155" stroke-width="1.3" marker-end="url(#arr)"/>
  <line x1="550" y1="128" x2="550" y2="171" stroke="#334155" stroke-width="1.3" marker-end="url(#arr)"/>
  <line x1="435" y1="215" x2="478" y2="215" stroke="#334155" stroke-width="1.4" marker-end="url(#arr)"/>

  <!-- Feedback bus: A_next -> A_reg (>>>1) & Q_reg[W] -->
  <path d="M 550,245 L 550,275 L 665,275 L 665,104 L 629,104" fill="none" stroke="#0f766e" stroke-width="1.5" marker-end="url(#arr)"/>
  <text x="674" y="195" font-size="10.5" fill="#0f766e">A_next &gt;&gt;&gt; 1</text>
  <path d="M 550,275 L 402,275 L 402,311" fill="none" stroke="#2563eb" stroke-width="1.4" marker-end="url(#arr)"/>
  <text x="468" y="295" font-size="10.5" fill="#2563eb">A_next[0] -&gt; Q[W]</text>

  <!-- Q_reg[0] & Qm1 -> Booth Decode -->
  <path d="M 515,341 L 536,341" fill="none" stroke="#2563eb" stroke-width="1.4" marker-end="url(#arr)"/>
  <path d="M 585,367 L 585,392 L 362,392 L 362,264" fill="none" stroke="#334155" stroke-width="1.3" marker-end="url(#arr)"/>
  <text x="470" y="386" text-anchor="middle" font-size="10.5" fill="#334155">{Q_reg[0], Qm1}</text>

  <!-- A_next & Q_reg -> Output -->
  <path d="M 665,275 L 690,275 L 690,320 L 716,320" fill="none" stroke="#334155" stroke-width="1.4" marker-end="url(#arr)"/>
  <path d="M 630,350 L 716,350" fill="none" stroke="#334155" stroke-width="1.4" marker-end="url(#arr)"/>
  <line x1="835" y1="205" x2="835" y2="276" stroke="#0f766e" stroke-width="1.4" marker-end="url(#arr)"/>
  <text x="843" y="246" font-size="10.5" fill="#0f766e">count == W -&gt; write</text>
</svg>
'''
    (OUT_DIR / "booth_r2_datapath.svg").write_text(svg, encoding="utf-8")


def write_srt_r4():
    svg = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 440" width="1000" height="440" font-family="Segoe UI, Arial, sans-serif">
  <rect width="1000" height="440" fill="#ffffff"/>
  <text x="500" y="30" text-anchor="middle" font-size="17" font-weight="700" fill="#0f172a">SRT Radix-4 Divider: Normalization &amp; Digit Selection (srt_radix4_divider)</text>
  <text x="500" y="50" text-anchor="middle" font-size="11.5" fill="#475569">Note: RTL compares full-precision rem_shifted against exact thresholds (rather than a truncated P-D lookup table)</text>

  <!-- Left Panel -->
  <rect x="25" y="72" width="365" height="340" rx="6" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1.2"/>
  <text x="207" y="96" text-anchor="middle" font-size="13.5" font-weight="700" fill="#0f172a">1. LZC Normalization &amp; Alignment</text>

  <rect x="42" y="114" width="331" height="58" rx="5" fill="#ffffff" stroke="#334155" stroke-width="1.1"/>
  <text x="207" y="135" text-anchor="middle" font-size="11.5" font-weight="700" fill="#1e3a8a">Divisor Normalization via LZC</text>
  <text x="207" y="155" text-anchor="middle" font-size="11" font-family="Consolas, monospace" fill="#334155">d_norm = |b| &lt;&lt; lzc   (d_norm in [0.5, 1))</text>

  <rect x="42" y="186" width="331" height="72" rx="5" fill="#ffffff" stroke="#334155" stroke-width="1.1"/>
  <text x="207" y="207" text-anchor="middle" font-size="11.5" font-weight="700" fill="#0f172a">Safe Initial Partial Remainder</text>
  <text x="207" y="226" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#334155">a_aligned = {{W{1'b0}}, |a|} &lt;&lt; lzc</text>
  <text x="207" y="245" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#0f766e">rem_reg &lt;= a_aligned[2W-1 : W+2] (&lt; 0.5*d_norm)</text>

  <rect x="42" y="272" width="331" height="124" rx="5" fill="#ffffff" stroke="#334155" stroke-width="1.1"/>
  <text x="207" y="294" text-anchor="middle" font-size="11.5" font-weight="700" fill="#0f172a">On-the-Fly Conversion &amp; Correction</text>
  <text x="207" y="314" text-anchor="middle" font-size="10.5" fill="#334155">W/2 + 1 compute cycles (W/2 + 2 total)</text>
  <text x="207" y="334" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#334155">q_raw = q_pos - q_neg</text>
  <text x="207" y="354" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#334155">rem &lt; 0 ? q=q_raw-1, rem+=d_norm : keep</text>
  <text x="207" y="374" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#334155">remainder = (rem_corr &gt;&gt; lzc) with sign(a)</text>

  <!-- Right Panel -->
  <rect x="410" y="72" width="565" height="340" rx="6" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1.2"/>
  <text x="692" y="96" text-anchor="middle" font-size="13.5" font-weight="700" fill="#0f172a">2. Digit Selection (rem_shifted = 4*rem + next 2 bits)</text>

  <!-- Number line -->
  <line x1="445" y1="195" x2="940" y2="195" stroke="#0f172a" stroke-width="2"/>
  <rect x="445" y="138" width="96" height="40" rx="4" fill="#fee2e2" stroke="#b91c1c"/>
  <rect x="541" y="138" width="96" height="40" rx="4" fill="#ffedd5" stroke="#c2410c"/>
  <rect x="637" y="138" width="110" height="40" rx="4" fill="#f1f5f9" stroke="#475569"/>
  <rect x="747" y="138" width="96" height="40" rx="4" fill="#dbeafe" stroke="#1d4ed8"/>
  <rect x="843" y="138" width="97" height="40" rx="4" fill="#d1fae5" stroke="#047857"/>

  <g font-size="12.5" font-weight="700" text-anchor="middle">
    <text x="493" y="163" fill="#991b1b">q = -2</text>
    <text x="589" y="163" fill="#9a3412">q = -1</text>
    <text x="692" y="163" fill="#334155">q = 0</text>
    <text x="795" y="163" fill="#1e40af">q = +1</text>
    <text x="891" y="163" fill="#065f46">q = +2</text>
  </g>
  <g stroke="#0f172a" stroke-width="1.8">
    <line x1="541" y1="186" x2="541" y2="204"/>
    <line x1="637" y1="186" x2="637" y2="204"/>
    <line x1="692" y1="188" x2="692" y2="202"/>
    <line x1="747" y1="186" x2="747" y2="204"/>
    <line x1="843" y1="186" x2="843" y2="204"/>
  </g>
  <g font-size="11" font-weight="700" fill="#0f172a" text-anchor="middle">
    <text x="541" y="220">-1.5 d</text>
    <text x="637" y="220">-0.5 d</text>
    <text x="692" y="220">0</text>
    <text x="747" y="220">+0.5 d</text>
    <text x="843" y="220">+1.5 d</text>
  </g>

  <rect x="438" y="242" width="510" height="154" rx="5" fill="#ffffff" stroke="#cbd5e1"/>
  <text x="693" y="264" text-anchor="middle" font-size="12" font-weight="700" fill="#0f172a">Next Remainder &amp; Redundant Digit Update</text>
  <line x1="455" y1="274" x2="930" y2="274" stroke="#e2e8f0"/>
  <g font-size="11" fill="#334155" font-family="Consolas, monospace">
    <text x="462" y="294">rem_shifted &gt;= +1.5*d_norm : q=+2, rem_next = rem_shifted - 2*d_norm</text>
    <text x="462" y="316">rem_shifted &gt;= +0.5*d_norm : q=+1, rem_next = rem_shifted -   d_norm</text>
    <text x="462" y="338">rem_shifted &gt;  -0.5*d_norm : q= 0, rem_next = rem_shifted</text>
    <text x="462" y="360">rem_shifted &gt;  -1.5*d_norm : q=-1, rem_next = rem_shifted +   d_norm</text>
    <text x="462" y="382">else                       : q=-2, rem_next = rem_shifted + 2*d_norm</text>
  </g>
</svg>
'''
    (OUT_DIR / "srt_r4_digit_selection.svg").write_text(svg, encoding="utf-8")


def write_lzc_tree():
    svg = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1040 470" width="1040" height="470" font-family="Segoe UI, Arial, sans-serif">
  <defs>
    <marker id="arr" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5.5" markerHeight="5.5" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#334155"/>
    </marker>
  </defs>
  <rect width="1040" height="470" fill="#ffffff"/>
  <text x="520" y="30" text-anchor="middle" font-size="17" font-weight="700" fill="#0f172a">Recursive Leading-Count Tree (leading_count_tree): Even &amp; Non-Divisible Widths</text>
  <text x="520" y="50" text-anchor="middle" font-size="11.5" fill="#475569">GROUP_W = ceil(W / FANIN)  |  g_start = max(W - (g+1)*GROUP_W, 0)  |  count = valid ? (W - 1 - pos) : W</text>

  <!-- LEFT: W=16, FANIN=4 -->
  <rect x="20" y="70" width="490" height="378" rx="6" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1.2"/>
  <text x="265" y="94" text-anchor="middle" font-size="13.5" font-weight="700" fill="#0f172a">(a) Divisible Example: W = 16, FANIN = 4 (GROUP_W = 4)</text>
  <text x="265" y="113" text-anchor="middle" font-size="11" font-family="Consolas, monospace" fill="#334155">data = 16'b0010_0101_0000_0000, mode = 0 (LZC)</text>

  <g font-size="10.5" text-anchor="middle">
    <rect x="35" y="135" width="104" height="72" rx="5" fill="#ecfdf5" stroke="#0f766e" stroke-width="1.6"/>
    <text x="87" y="155" font-weight="700" fill="#0f766e">G0: [15:12]</text>
    <text x="87" y="172" font-family="Consolas, monospace" fill="#0f172a">0010 (v=1)</text>
    <text x="87" y="188" fill="#334155">g_start = 12</text>
    <text x="87" y="202" font-weight="700" fill="#0f766e">pos = 1</text>

    <rect x="152" y="135" width="104" height="72" rx="5" fill="#ffffff" stroke="#64748b"/>
    <text x="204" y="155" font-weight="700" fill="#334155">G1: [11:8]</text>
    <text x="204" y="172" font-family="Consolas, monospace" fill="#0f172a">0101 (v=1)</text>
    <text x="204" y="188" fill="#475569">g_start = 8</text>
    <text x="204" y="202" fill="#475569">pos = 2</text>

    <rect x="269" y="135" width="104" height="72" rx="5" fill="#ffffff" stroke="#94a3b8"/>
    <text x="321" y="155" font-weight="700" fill="#64748b">G2: [7:4]</text>
    <text x="321" y="172" font-family="Consolas, monospace" fill="#64748b">0000 (v=0)</text>
    <text x="321" y="188" fill="#64748b">g_start = 4</text>

    <rect x="386" y="135" width="104" height="72" rx="5" fill="#ffffff" stroke="#94a3b8"/>
    <text x="438" y="155" font-weight="700" fill="#64748b">G3: [3:0]</text>
    <text x="438" y="172" font-family="Consolas, monospace" fill="#64748b">0000 (v=0)</text>
    <text x="438" y="188" fill="#64748b">g_start = 0</text>
  </g>

  <rect x="85" y="255" width="360" height="70" rx="5" fill="#ffffff" stroke="#334155" stroke-width="1.2"/>
  <text x="265" y="278" text-anchor="middle" font-size="12" font-weight="700" fill="#0f172a">Priority Select (First valid group g=0..3)</text>
  <text x="265" y="298" text-anchor="middle" font-size="11" font-family="Consolas, monospace" fill="#0f766e">G0 wins -&gt; position = 12 + 1 = 13</text>
  <text x="265" y="315" text-anchor="middle" font-size="10.5" fill="#475569">All 4 groups have uniform THIS_W = 4</text>

  <rect x="115" y="370" width="300" height="58" rx="5" fill="#ecfdf5" stroke="#0f766e" stroke-width="1.4"/>
  <text x="265" y="395" text-anchor="middle" font-size="12" font-weight="700" fill="#0f766e">count = 16 - 1 - 13 = 2</text>
  <text x="265" y="415" text-anchor="middle" font-size="10.5" fill="#115e59">Exact LZC for 0010_0101_0000_0000</text>

  <line x1="87" y1="207" x2="180" y2="251" stroke="#0f766e" stroke-width="1.6" marker-end="url(#arr)"/>
  <line x1="204" y1="207" x2="230" y2="251" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arr)"/>
  <line x1="321" y1="207" x2="300" y2="251" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arr)"/>
  <line x1="438" y1="207" x2="350" y2="251" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arr)"/>
  <line x1="265" y1="325" x2="265" y2="366" stroke="#334155" stroke-width="1.5" marker-end="url(#arr)"/>

  <!-- RIGHT: W=10, FANIN=4 -->
  <rect x="530" y="70" width="490" height="378" rx="6" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1.2"/>
  <text x="775" y="94" text-anchor="middle" font-size="13.5" font-weight="700" fill="#0f172a">(b) Odd Boundary Case: W = 10, FANIN = 4 (GROUP_W = 3)</text>
  <text x="775" y="113" text-anchor="middle" font-size="11" font-family="Consolas, monospace" fill="#334155">data = 10'b00_0000_0001, mode = 0 (expected LZC = 9)</text>

  <g font-size="10.5" text-anchor="middle">
    <rect x="545" y="135" width="104" height="72" rx="5" fill="#ffffff" stroke="#94a3b8"/>
    <text x="597" y="155" font-weight="700" fill="#64748b">G0: [9:7] (3b)</text>
    <text x="597" y="172" font-family="Consolas, monospace" fill="#64748b">000 (v=0)</text>
    <text x="597" y="188" fill="#64748b">g_start = 7</text>

    <rect x="662" y="135" width="104" height="72" rx="5" fill="#ffffff" stroke="#94a3b8"/>
    <text x="714" y="155" font-weight="700" fill="#64748b">G1: [6:4] (3b)</text>
    <text x="714" y="172" font-family="Consolas, monospace" fill="#64748b">000 (v=0)</text>
    <text x="714" y="188" fill="#64748b">g_start = 4</text>

    <rect x="779" y="135" width="104" height="72" rx="5" fill="#ffffff" stroke="#94a3b8"/>
    <text x="831" y="155" font-weight="700" fill="#64748b">G2: [3:1] (3b)</text>
    <text x="831" y="172" font-family="Consolas, monospace" fill="#64748b">000 (v=0)</text>
    <text x="831" y="188" fill="#64748b">g_start = 1</text>

    <rect x="896" y="135" width="104" height="72" rx="5" fill="#eff6ff" stroke="#2563eb" stroke-width="1.6"/>
    <text x="948" y="155" font-weight="700" fill="#1e40af">G3: [0:0] (1b)</text>
    <text x="948" y="172" font-family="Consolas, monospace" fill="#0f172a">1 (v=1)</text>
    <text x="948" y="188" font-weight="700" fill="#2563eb">g_start = 0</text>
    <text x="948" y="202" font-weight="700" fill="#2563eb">(CLAMPED)</text>
  </g>

  <rect x="575" y="255" width="400" height="86" rx="5" fill="#ffffff" stroke="#334155" stroke-width="1.2"/>
  <text x="775" y="276" text-anchor="middle" font-size="12" font-weight="700" fill="#0f172a">Why Clamping g_start Prevents Underflow</text>
  <text x="775" y="296" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#b91c1c">Buggy: 10 - 4*3 + 0 = -2 (mod 16 = 14 -&gt; LZC=11)</text>
  <text x="775" y="315" text-anchor="middle" font-size="10.5" font-family="Consolas, monospace" fill="#0f766e">Fixed: max(10 - 4*3, 0) + 0 = 0 (pos = 0)</text>
  <text x="775" y="332" text-anchor="middle" font-size="10" fill="#475569">Trailing group G3 has THIS_W = 1 &lt; GROUP_W = 3</text>

  <rect x="625" y="370" width="300" height="58" rx="5" fill="#eff6ff" stroke="#2563eb" stroke-width="1.4"/>
  <text x="775" y="395" text-anchor="middle" font-size="12" font-weight="700" fill="#1e40af">count = 10 - 1 - 0 = 9</text>
  <text x="775" y="415" text-anchor="middle" font-size="10.5" fill="#1e3a8a">Verified exhaustively in dut_odd (2048 cases)</text>

  <line x1="597" y1="207" x2="690" y2="251" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arr)"/>
  <line x1="714" y1="207" x2="740" y2="251" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arr)"/>
  <line x1="831" y1="207" x2="800" y2="251" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arr)"/>
  <line x1="948" y1="207" x2="860" y2="251" stroke="#2563eb" stroke-width="1.6" marker-end="url(#arr)"/>
  <line x1="775" y1="341" x2="775" y2="366" stroke="#334155" stroke-width="1.5" marker-end="url(#arr)"/>
</svg>
'''
    (OUT_DIR / "lzc_tree_w16.svg").write_text(svg, encoding="utf-8")


def write_seq_waveforms():
    # Exact cycle traces measured from Verilator 5.020 (trace_seq.sv, W=8):
    # CYC=0..11:
    # start: 1 at C0, 0 at C1..C11
    # done=1 transitions: booth_radix4 @ C5, srt_radix4 @ C5, shift_add @ C8,
    # restoring @ C8, non_restoring @ C8, srt_radix2 @ C8, booth_radix2 @ C9.
    traces = [
        ("booth_radix4 (W/2+2 = 6)",        5, "#0f766e"),
        ("srt_radix4_divider (W/2+2 = 6)",  5, "#0f766e"),
        ("shift_add_multiplier (W+1 = 9)",  8, "#2563eb"),
        ("restoring_divider (W+1 = 9)",     8, "#2563eb"),
        ("non_restoring_divider (W+1 = 9)", 8, "#2563eb"),
        ("srt_radix2_divider (W+1 = 9)",    8, "#2563eb"),
        ("booth_radix2 (W+2 = 10)",         9, "#b91c1c"),
    ]
    n_cyc = 12
    x0 = 255
    dx = 62
    lines = [
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1030 490" width="1030" height="490" font-family="Segoe UI, Arial, sans-serif">',
        '  <rect width="1030" height="490" fill="#ffffff"/>',
        '  <text x="515" y="28" text-anchor="middle" font-size="17" font-weight="700" fill="#0f172a">Verilator-Traced Sequential Timing (WIDTH = 8): start -&gt; done</text>',
        '  <text x="515" y="48" text-anchor="middle" font-size="11.5" fill="#475569">Traced with docs/diagrams_src/trace_seq.sv in Verilator 5.020 (a=171, b=3). C0 = start capture edge; latency includes C0 and done edge.</text>',
    ]
    # Vertical grid
    for c in range(n_cyc):
        xc = x0 + c * dx
        lines.append(f'  <line x1="{xc}" y1="68" x2="{xc}" y2="462" stroke="#e2e8f0" stroke-width="1" stroke-dasharray="3,3"/>')
        lines.append(f'  <text x="{xc}" y="64" text-anchor="middle" font-size="10.5" font-weight="700" fill="#64748b">C{c}</text>')

    # clk row (y_low=102, y_high=82)
    lines.append('  <text x="20" y="96" font-size="12" font-weight="700" fill="#0f172a">clk</text>')
    clk_pts = [f"M{x0 - 25},102"]
    for c in range(n_cyc):
        xc = x0 + c * dx
        clk_pts.append(f"L{xc},102 L{xc},82 L{xc + dx//2},82 L{xc + dx//2},102")
    lines.append(f'  <path d="{" ".join(clk_pts)}" fill="none" stroke="#334155" stroke-width="1.7"/>')

    # start row (y_low=140, y_high=120)
    lines.append('  <text x="20" y="135" font-size="12" font-weight="700" fill="#1e40af">start</text>')
    lines.append(f'  <path d="M{x0 - 25},140 L{x0 - 15},140 L{x0 - 15},120 L{x0 + dx - 15},120 L{x0 + dx - 15},140 L{x0 + (n_cyc-1)*dx + 30},140" fill="none" stroke="#2563eb" stroke-width="2"/>')

    # 7 module done rows
    y_start = 178
    row_dy = 41
    for idx, (label, done_cyc, color) in enumerate(traces):
        y_low = y_start + idx * row_dy
        y_high = y_low - 18
        x_done = x0 + done_cyc * dx
        x_end = x0 + (n_cyc - 1) * dx + 30
        lines.append(f'  <text x="20" y="{y_low - 4}" font-size="11.5" font-weight="600" fill="#0f172a">{label}</text>')
        lines.append(f'  <path d="M{x0 - 25},{y_low} L{x_done},{y_low} L{x_done},{y_high} L{x_end},{y_high}" fill="none" stroke="{color}" stroke-width="2"/>')
        lines.append(f'  <circle cx="{x_done}" cy="{y_high}" r="3.5" fill="{color}"/>')
        lines.append(f'  <text x="{x_done + 8}" y="{y_high - 3}" font-size="10" font-weight="700" fill="{color}">C{done_cyc}</text>')

    lines.append('  <text x="515" y="480" text-anchor="middle" font-size="11" fill="#475569">done remains asserted until the next start pulse; asserting start mid-operation restarts immediately.</text>')
    lines.append('</svg>')
    (OUT_DIR / "seq_waveforms.svg").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    write_booth_r2()
    write_srt_r4()
    write_lzc_tree()
    write_seq_waveforms()
    print("Wrote booth_r2_datapath.svg, srt_r4_digit_selection.svg, lzc_tree_w16.svg, seq_waveforms.svg")


if __name__ == "__main__":
    main()
