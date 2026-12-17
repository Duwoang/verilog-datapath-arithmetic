#!/usr/bin/env python3
"""Minimal SVG builder shared by the diagram generators.

Every box, line segment and text label is recorded so that `Fig.check()` can
verify the layout before the file is written:
  * no line segment enters the interior of a box (lines may end on a border),
  * no line segment crosses a text label,
  * no two text labels overlap,
  * a text label is either fully inside a box or fully outside it.
A violation raises an error, so a diagram with touching lines/blocks is never
written to docs/diagrams/.
"""
from html import escape

SANS = "Helvetica, Arial, sans-serif"
MONO = "Menlo, Consolas, 'DejaVu Sans Mono', monospace"

INK = "#1a1a1a"      # lines, borders, main text
GREY = "#6b6b6b"     # secondary text
LIGHT = "#c8c8c8"    # guides, inactive
FILL = "#f4f4f4"     # neutral box fill
ACCENT = "#1f5fa8"   # single accent colour
ACCENT_FILL = "#e8f0fa"


class Fig:
    def __init__(self, width, height):
        self.w, self.h = width, height
        self.items = []
        self.boxes = []   # (x0, y0, x1, y1, name)
        self.segs = []    # ((x0, y0), (x1, y1), name)
        self.texts = []   # (x0, y0, x1, y1, string)

    # ------------------------------------------------------------ primitives
    def rect(self, x, y, w, h, fill="#ffffff", stroke=INK, sw=1.2, name="box", collide=True, dash=None):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.items.append(
            f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" '
            f'fill="{fill}" stroke="{stroke}" stroke-width="{sw}"{d}/>')
        if collide:
            self.boxes.append((x, y, x + w, y + h, name))
        return (x, y, w, h)

    def poly(self, pts, fill="#ffffff", stroke=INK, sw=1.2, name="poly"):
        p = " ".join(f"{a:.1f},{b:.1f}" for a, b in pts)
        self.items.append(f'<polygon points="{p}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')
        xs = [a for a, _ in pts]
        ys = [b for _, b in pts]
        self.boxes.append((min(xs), min(ys), max(xs), max(ys), name))

    def line(self, pts, arrow=False, color=INK, sw=1.2, dash=None, name="wire", collide=True):
        p = " ".join(f"{a:.1f},{b:.1f}" for a, b in pts)
        m = ' marker-end="url(#arr)"' if arrow else ""
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.items.append(
            f'<polyline points="{p}" fill="none" stroke="{color}" stroke-width="{sw}"{d}{m}/>')
        if collide:
            for a, b in zip(pts, pts[1:]):
                self.segs.append((a, b, name))

    def dot(self, x, y, r=4.0, fill=INK):
        self.items.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{fill}"/>')

    def text(self, x, y, s, size=12, anchor="middle", mono=False, color=INK,
             weight="normal", italic=False, collide=True):
        fam = MONO if mono else SANS
        st = ' font-style="italic"' if italic else ""
        self.items.append(
            f'<text x="{x:.1f}" y="{y:.1f}" font-family="{fam}" font-size="{size}" '
            f'font-weight="{weight}" fill="{color}" text-anchor="{anchor}"{st} xml:space="preserve">{escape(s)}</text>')
        if collide:
            cw = (0.60 if mono else 0.56) * size
            if weight == "bold":
                cw *= 1.06
            tw = cw * len(s)
            x0 = {"start": x, "middle": x - tw / 2, "end": x - tw}[anchor]
            self.texts.append((x0, y - 0.78 * size, x0 + tw, y + 0.22 * size, s))

    def boxed(self, x, y, w, h, lines, fill="#ffffff", stroke=INK, name=None, size=12,
              title=None, mono_lines=True, color=INK):
        """Box with an optional bold title and centred text lines."""
        self.rect(x, y, w, h, fill=fill, stroke=stroke, name=name or (title or lines[0]))
        rows = ([title] if title else []) + list(lines)
        step = size + 5
        y0 = y + h / 2 - (len(rows) - 1) * step / 2 + size * 0.35
        for k, s in enumerate(rows):
            is_title = title is not None and k == 0
            self.text(x + w / 2, y0 + k * step, s, size=size,
                      mono=(mono_lines and not is_title), weight="bold" if is_title else "normal",
                      color=color)

    # ------------------------------------------------------------ checking
    @staticmethod
    def _seg_hits_rect(a, b, r, shrink):
        x0, y0, x1, y1 = r[0] + shrink, r[1] + shrink, r[2] - shrink, r[3] - shrink
        if x0 >= x1 or y0 >= y1:
            return False
        (ax, ay), (bx, by) = a, b
        # Liang-Barsky clipping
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
                if self._seg_hits_rect(a, b, r, 1.0):
                    errs.append(f"line '{sn}' {a}->{b} enters box '{r[4]}'")
            for t in self.texts:
                if self._seg_hits_rect(a, b, t, -1.5):
                    errs.append(f"line '{sn}' {a}->{b} crosses text '{t[4]}'")
        for i, t in enumerate(self.texts):
            for u in self.texts[i + 1:]:
                if t[0] < u[2] and u[0] < t[2] and t[1] < u[3] and u[1] < t[3]:
                    errs.append(f"text '{t[4]}' overlaps text '{u[4]}'")
            for r in self.boxes:
                inside = t[0] >= r[0] + 2 and t[2] <= r[2] - 2 and t[1] >= r[1] + 1 and t[3] <= r[3] - 1
                outside = t[2] <= r[0] or t[0] >= r[2] or t[3] <= r[1] or t[1] >= r[3]
                if not (inside or outside):
                    errs.append(f"text '{t[4]}' straddles box '{r[4]}'")
            if t[0] < 0 or t[2] > self.w or t[1] < 0 or t[3] > self.h:
                errs.append(f"text '{t[4]}' outside canvas")
        if errs:
            raise SystemExit(f"[{label}] layout check failed:\n  " + "\n  ".join(errs))

    # ------------------------------------------------------------ output
    def save(self, path, label):
        self.check(label)
        head = (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
            f'viewBox="0 0 {self.w} {self.h}">\n'
            '<defs><marker id="arr" viewBox="0 0 10 10" refX="10" refY="5" markerWidth="7" '
            'markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" '
            f'fill="{INK}"/></marker></defs>\n'
            f'<rect width="{self.w}" height="{self.h}" fill="#ffffff"/>\n')
        path.write_text(head + "\n".join(self.items) + "\n</svg>\n", encoding="utf-8")
        print(f"wrote {path.name} (layout check passed: {len(self.boxes)} boxes, "
              f"{len(self.segs)} segments, {len(self.texts)} labels)")
