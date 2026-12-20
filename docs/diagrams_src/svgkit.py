#!/usr/bin/env python3
"""Minimal academic SVG builder shared by all diagram generators.

Design system follows IEEE / modern textbook digital-IC conventions:
  * White canvas, soft rounded geometry, crisp hairline guides
  * Colorblind-safe restrained palette (deep slate + blue + teal + amber),
    always paired with shape/dash so figures remain readable in grayscale
  * Clear typography hierarchy, generous whitespace, zero long prose inside
  * Automatic collision verification via `Fig.check()` before saving
"""
from html import escape

SANS = "Inter, 'Segoe UI', Helvetica, Arial, sans-serif"
MONO = "'JetBrains Mono', Consolas, Menlo, 'DejaVu Sans Mono', monospace"

# Print- & colorblind-safe academic palette
INK      = "#0F172A"   # primary ink / active borders
SUB      = "#475569"   # secondary labels
MUTED    = "#94A3B8"   # guides, inactive wires, ticks
RULE     = "#E2E8F0"   # hairline dividers / subtle grid
SURFACE  = "#F8FAFC"   # neutral panel / band tint
FILL     = "#F1F5F9"   # neutral block fill

BLUE     = "#1D4ED8"   # primary accent
BLUE_BG  = "#EFF6FF"
BLUE_BD  = "#93C5FD"

TEAL     = "#0F766E"   # secondary semantic (carry / radix-2 / pass)
TEAL_BG  = "#F0FDFA"
TEAL_BD  = "#5EEAD4"

AMBER    = "#B45309"   # tertiary highlight (critical path / HA / extra bit)
AMBER_BG = "#FFFBEB"
AMBER_BD = "#FCD34D"

# Back-compat aliases
GREY        = SUB
LIGHT       = RULE
ACCENT      = BLUE
ACCENT_FILL = BLUE_BG


class Fig:
    def __init__(self, width, height):
        self.w, self.h = width, height
        self.defs = []
        self.items = []
        self.boxes = []   # (x0, y0, x1, y1, name)
        self.segs = []    # ((x0, y0), (x1, y1), name)
        self.texts = []   # (x0, y0, x1, y1, string)

    # ------------------------------------------------------------ primitives
    def rect(self, x, y, w, h, fill="#FFFFFF", stroke=INK, sw=1.2, rx=0,
             dash=None, name="box", collide=True, opacity=None):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        r = f' rx="{rx:.1f}" ry="{rx:.1f}"' if rx else ""
        op = f' opacity="{opacity:.2f}"' if opacity is not None else ""
        sc = f'stroke="{stroke}" stroke-width="{sw}"' if stroke else 'stroke="none"'
        self.items.append(
            f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" '
            f'fill="{fill}" {sc}{r}{d}{op}/>'
        )
        if collide:
            self.boxes.append((x, y, x + w, y + h, name))
        return (x, y, w, h)

    def poly(self, pts, fill="#FFFFFF", stroke=INK, sw=1.3, name="poly", collide=True):
        p = " ".join(f"{a:.1f},{b:.1f}" for a, b in pts)
        self.items.append(
            f'<polygon points="{p}" fill="{fill}" stroke="{stroke}" '
            f'stroke-width="{sw}" stroke-linejoin="round"/>'
        )
        if collide:
            xs = [a for a, _ in pts]
            ys = [b for _, b in pts]
            self.boxes.append((min(xs), min(ys), max(xs), max(ys), name))

    def line(self, pts, arrow=False, arrow_start=False, color=INK, sw=1.3,
             dash=None, name="wire", collide=True, marker="arr"):
        p = " ".join(f"{a:.1f},{b:.1f}" for a, b in pts)
        m_end = f' marker-end="url(#{marker})"' if arrow else ""
        m_start = f' marker-start="url(#{marker})"' if arrow_start else ""
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.items.append(
            f'<polyline points="{p}" fill="none" stroke="{color}" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round"{d}{m_start}{m_end}/>'
        )
        if collide:
            for a, b in zip(pts, pts[1:]):
                self.segs.append((a, b, name))

    def dot(self, x, y, r=4.0, fill=INK, stroke=None, sw=0):
        st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        self.items.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{fill}"{st}/>')

    def ring(self, x, y, r=4.0, stroke=INK, fill="#FFFFFF", sw=1.5):
        self.dot(x, y, r=r, fill=fill, stroke=stroke, sw=sw)

    def clk_tri(self, x, y, size=6.0, side="bottom", color=SUB):
        """Standard flip-flop clock-edge caret."""
        if side == "bottom":
            pts = [(x - size, y), (x, y - size * 1.15), (x + size, y)]
        elif side == "left":
            pts = [(x, y - size), (x + size * 1.15, y), (x, y + size)]
        else:
            pts = [(x - size, y), (x, y + size * 1.15), (x + size, y)]
        self.line(pts, color=color, sw=1.2, collide=False)

    def text(self, x, y, s, size=11.5, anchor="middle", mono=False, color=INK,
             weight="normal", italic=False, collide=True):
        fam = MONO if mono else SANS
        st = ' font-style="italic"' if italic else ""
        self.items.append(
            f'<text x="{x:.1f}" y="{y:.1f}" font-family="{fam}" font-size="{size}" '
            f'font-weight="{weight}" fill="{color}" text-anchor="{anchor}"{st} '
            f'xml:space="preserve">{escape(s)}</text>'
        )
        if collide:
            cw = (0.58 if mono else 0.53) * size
            if weight in ("bold", "600"):
                cw *= 1.05
            tw = cw * len(s)
            x0 = {"start": x, "middle": x - tw / 2, "end": x - tw}[anchor]
            self.texts.append((x0, y - 0.78 * size, x0 + tw, y + 0.22 * size, s))

    def boxed(self, x, y, w, h, lines=(), fill="#FFFFFF", stroke=INK, sw=1.3, rx=6,
              name=None, size=11, title=None, title_size=11.5, mono_lines=True,
              color=INK, title_color=None, line_color=SUB, dash=None):
        """Rounded block with crisp hierarchy between title and compact detail lines."""
        self.rect(x, y, w, h, fill=fill, stroke=stroke, sw=sw, rx=rx, dash=dash,
                  name=name or (title or (lines[0] if lines else "box")))
        rows = ([title] if title else []) + list(lines)
        if not rows:
            return
        step = max(size, title_size) + 4.5
        y0 = y + h / 2 - (len(rows) - 1) * step / 2 + size * 0.35
        for k, s in enumerate(rows):
            is_title = title is not None and k == 0
            self.text(
                x + w / 2, y0 + k * step, s,
                size=title_size if is_title else size,
                mono=(mono_lines and not is_title),
                weight="600" if is_title else "normal",
                color=(title_color or color) if is_title else line_color,
            )

    def badge(self, x, y, s, fill=BLUE_BG, stroke=BLUE_BD, color=BLUE, size=10,
              mono=False, anchor="middle", pad_x=7, h=18):
        """Compact pill label for stage counts / cycle annotations."""
        cw = (0.58 if mono else 0.53) * size
        tw = cw * len(s) + 2 * pad_x
        x0 = {"start": x, "middle": x - tw / 2, "end": x - tw}[anchor]
        self.rect(x0, y - h / 2, tw, h, fill=fill, stroke=stroke, sw=1.0, rx=h / 2,
                  collide=False)
        self.text(x0 + tw / 2, y + size * 0.36, s, size=size, mono=mono,
                  color=color, weight="600", collide=False)

    def span_arrow(self, x0, x1, y, label, color=BLUE, size=10, marker="arr_blue", above=True):
        """IEEE-style horizontal dimension bracket (e.g. latency span)."""
        self.line([(x0, y), (x1, y)], arrow=True, arrow_start=True, color=color,
                  sw=1.2, marker=marker, collide=False)
        ly = y - 5 if above else y + 12
        self.text((x0 + x1) / 2, ly, label, size=size, color=color, weight="600", collide=False)

    def header(self, title, subtitle=None, x=28, y=28):
        self.text(x, y, title, size=15.5, anchor="start", weight="bold", color=INK)
        if subtitle:
            self.text(x, y + 18, subtitle, size=10.5, anchor="start", color=SUB)
        rule_y = y + (29 if subtitle else 13)
        self.line([(x, rule_y), (self.w - x, rule_y)], color=RULE, sw=1.0, collide=False)
        return rule_y

    # ------------------------------------------------------------ checking
    @staticmethod
    def _seg_hits_rect(a, b, r, shrink):
        x0, y0, x1, y1 = r[0] + shrink, r[1] + shrink, r[2] - shrink, r[3] - shrink
        if x0 >= x1 or y0 >= y1:
            return False
        (ax, ay), (bx, by) = a, b
        dx, dy = bx - ax, by - ay
        t0, t1 = 0.0, 1.0
        for p, q in ((-dx, ax - x0), (dx, x1 - ax), (-dy, ay - y0), (dy, y1 - ay)):
            if p == 0:
                if q < 0:
                    return False
            else:
                t = q / p
                if p < 0:
                    t0 = max(t0, t)
                else:
                    t1 = min(t1, t)
                if t0 > t1:
                    return False
        return t1 - t0 > 1e-6

    def check(self, label):
        errs = []
        for a, b, sn in self.segs:
            for r in self.boxes:
                if self._seg_hits_rect(a, b, r, 1.2):
                    errs.append(f"line '{sn}' {a}->{b} enters box '{r[4]}'")
            for t in self.texts:
                if self._seg_hits_rect(a, b, t, -1.0):
                    errs.append(f"line '{sn}' {a}->{b} crosses text '{t[4]}'")
        for i, t in enumerate(self.texts):
            for u in self.texts[i + 1:]:
                if t[0] < u[2] and u[0] < t[2] and t[1] < u[3] and u[1] < t[3]:
                    errs.append(f"text '{t[4]}' overlaps text '{u[4]}'")
            for r in self.boxes:
                inside = (t[0] >= r[0] + 1.5 and t[2] <= r[2] - 1.5
                          and t[1] >= r[1] + 0.5 and t[3] <= r[3] - 0.5)
                outside = t[2] <= r[0] or t[0] >= r[2] or t[3] <= r[1] or t[1] >= r[3]
                if not (inside or outside):
                    errs.append(f"text '{t[4]}' straddles box '{r[4]}'")
            if t[0] < 0 or t[2] > self.w or t[1] < 0 or t[3] > self.h:
                errs.append(f"text '{t[4]}' outside canvas")
        if errs:
            raise SystemExit(f"[{label}] layout check failed:\n  " + "\n  ".join(errs))

    # ------------------------------------------------------------ output
    def _arrow_marker(self, mid, color, size=6.5):
        return (
            f'<marker id="{mid}" viewBox="0 0 10 10" refX="8.8" refY="5" '
            f'markerWidth="{size}" markerHeight="{size}" orient="auto-start-reverse">'
            f'<path d="M0,1.2 L9.2,5 L0,8.8 z" fill="{color}"/></marker>'
        )

    def save(self, path, label):
        self.check(label)
        markers = "".join([
            self._arrow_marker("arr", INK, 6.5),
            self._arrow_marker("arr_sub", SUB, 6.0),
            self._arrow_marker("arr_blue", BLUE, 6.0),
            self._arrow_marker("arr_teal", TEAL, 6.0),
            self._arrow_marker("arr_amber", AMBER, 6.0),
        ])
        extra = "\n".join(self.defs)
        head = (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
            f'viewBox="0 0 {self.w} {self.h}">\n'
            f'<defs>{markers}{extra}</defs>\n'
            f'<rect width="{self.w}" height="{self.h}" fill="#FFFFFF"/>\n'
        )
        path.write_text(head + "\n".join(self.items) + "\n</svg>\n", encoding="utf-8")
        print(f"wrote {path.name} (layout check passed: {len(self.boxes)} boxes, "
              f"{len(self.segs)} segments, {len(self.texts)} labels)")
