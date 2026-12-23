"""Dessine toutes les cartes du jeu et leurs cadres (art/drawings/**/*.svg).

Usage, depuis le dossier du projet :  bash tools/engrave/engrave.sh
Ce script-ci ne fait que les dessins au trait ; tools/engrave les transforme en gravures
(art/cards, art/cards/strange, art/frames et art/memories, en .jpg).
Pour remplacer un dessin par le tien : mets ton image (format 3:2, ex. 600 × 400) dans le
champ « art » de la carte.
"""
import math, os, random, re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")
INK = "#2b1b1e"
W = 4.5  # épaisseur du trait
DARK = ""  # le noir qui ronge les bords des versions étranges
HAUNTED = False  # vrai pendant qu'on dessine les versions étranges

# --- Briques (le dessin fait 300 × 200) ------------------------------------------


def st(w=W, color=INK):
    return 'stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"' % (color, w)


def C(x, y, r, f, w=W):
    return '<circle cx="%s" cy="%s" r="%s" fill="%s" %s/>' % (x, y, r, f, st(w) if w else "")


def E(x, y, rx, ry, f, w=W, rot=0):
    return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" %s transform="rotate(%s %s %s)"/>' % (x, y, rx, ry, f, st(w) if w else "", rot, x, y)


def R(x, y, w, h, f, r=4, sw=W, rot=0):
    return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s" %s transform="rotate(%s %s %s)"/>' % (x, y, w, h, r, f, st(sw) if sw else "", rot, x + w / 2, y + h / 2)


def P(d, f="none", w=W, color=INK):
    return '<path d="%s" fill="%s" %s/>' % (d, f, st(w, color) if w else "")


def G(content, move=(0, 0), rot=0, at=(150, 100), scale=1):
    return '<g transform="translate(%s %s) rotate(%s %s %s) scale(%s)">%s</g>' % (move[0], move[1], rot, at[0], at[1], scale, content)


def eyes(x, y, gap=11, r=8, look=(2, 1), lid=None, tilt=0):
    """De vrais yeux, petits et enfoncés. `lid` : paupière tombante. `tilt` : sourcils (>0 = fâché)."""
    if HAUNTED:
        return hollow_face(x, y, gap, r)
    out, k = "", r * 0.74
    for s in (-1, 1):
        cx = x + s * gap
        out += E(cx, y, r * 0.98, r * 0.84, "#4a3a34", 0).replace("/>", ' opacity="0.5"/>')  # le creux de l'orbite
        top = y - k * (0.3 if lid else 0.78)
        almond = "M%.1f %.1fQ%.1f %.1f %.1f %.1fQ%.1f %.1f %.1f %.1fZ" % (cx - k, y + 0.1 * k, cx, top - k * 0.3, cx + k, y, cx, y + k * 0.95, cx - k, y + 0.1 * k)
        out += P(almond, "#e4d9bd", 0.9)
        px, py = cx + look[0] * 0.45, y + look[1] * 0.4 + (0.12 * k if lid else -0.02 * k)
        out += C("%.1f" % px, "%.1f" % py, "%.2f" % (k * 0.43), INK, 0) + C("%.1f" % (px - k * 0.15), "%.1f" % (py - k * 0.17), "%.2f" % (k * 0.12), "#ffffff", 0)
        out += P("M%.1f %.1fQ%.1f %.1f %.1f %.1f" % (cx - k * 1.12, y + 0.16 * k, cx, top - k * 0.34, cx + k * 1.12, y + 0.05 * k), w="%.1f" % max(k * 0.3, 1.5))
        out += P("M%.1f %.1fQ%.1f %.1f %.1f %.1f" % (cx - k * 0.85, y + 0.8 * k, cx, y + k * 1.4, cx + k * 0.9, y + 0.7 * k), w=0.9)
        lift = tilt * 0.7
        out += P("M%.1f %.1fQ%.1f %.1f %.1f %.1f" % (cx - s * r * 1.05, y - r * 1.12 + lift, cx, y - r * 1.5, cx + s * r * 1.2, y - r * 1.05 - lift * 0.5), w="%.1f" % (max(r * 0.22, 1.4) * (1.5 if tilt else 1)))
    return out


def hollow_face(x, y, gap, r):
    """Version étrange : orbites vides qui coulent, une lueur au fond, et un sourire trop large."""
    out = ""
    for s, k in ((-1, 1.35), (1, 1.1)):
        cx, a, b = x + s * gap * 1.05, r * k, r * k * 1.3
        out += E(cx, y, a, b, "#050204", 3)
        for dx, long in ((-0.5, 2.0), (0.1, 3.4), (0.55, 1.5)):
            out += P("M%.1f %.1fv%.1f" % (cx + dx * a, y + b * 0.7, r * long), w=max(r * 0.34, 2.2), color="#050204")
        out += C(cx, y + 1, r * 0.34, "#ff4a2e", 0) + C(cx, y + 1, r * 0.14, "#fff2c0", 0)
    w, top = gap * 1.9 + r * 0.5, y + r * 2.15
    drop = r * 1.5
    out += P("M%.1f %.1fQ%.1f %.1f %.1f %.1fQ%.1f %.1f %.1f %.1fZ" % (x - w, top - r * 0.7, x, top + r * 0.55, x + w, top - r * 0.7, x, top + drop * 2, x - w, top - r * 0.7), "#120306", 3)
    n = 9
    for i in range(1, n):
        t = i / n
        px = x - w + 2 * w * t
        up = (1 - t) ** 2 * (top - r * 0.7) + 2 * t * (1 - t) * (top + r * 0.55) + t * t * (top - r * 0.7)
        low = (1 - t) ** 2 * (top - r * 0.7) + 2 * t * (1 - t) * (top + drop * 2) + t * t * (top - r * 0.7)
        h, half = (low - up) * 0.56, w / n * 0.8
        out += P("M%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % (px - half, up, px, up + h, px + half, up), "#efe3c4", 1.4)
        out += P("M%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % (px, low, px + half * 0.9, low - h * 0.8, px + half * 1.8, low), "#d8c8a4", 1.4) if i < n - 1 else ""
    return out


def rot_colors(svg):
    """Fane toutes les couleurs vers une peau de cadavre et de la vieille lie de vin."""
    def fade(m):
        h = m.group(0)[1:]
        if len(h) == 3:
            h = "".join(c * 2 for c in h)
        if h.lower() in ("050204", "ff4a2e", "fff2c0", "120306", "efe3c4", "d8c8a4"):
            return "#" + h
        r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
        light = 0.3 * r + 0.55 * g + 0.15 * b
        red = max(r - (g + b) / 2, 0)
        base = [light * k for k in (0.62, 0.66, 0.6)]
        out = [base[0] * 0.8 + 0.2 * r * 0.6 + red * 0.28, base[1] * 0.85 + 0.12 * g * 0.6 - red * 0.12, base[2] * 0.85 + 0.12 * b * 0.6 - red * 0.06]
        return "#%02x%02x%02x" % tuple(int(255 * min(max(v, 0), 1)) for v in out)
    return re.sub(r"#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b", fade, svg)


# Les cartes dont les yeux ne viennent pas de eyes() : où poser le visage étrange.
FACES_AT = {"neighbors_cat": (150, 64, 21, 13), "stand_mascot": (150, 62, 18, 12), "sergeant_bolt": (150, 76, 19, 12), "pinata": (197, 54, 10, 9)}


def haunt(name, draw):
    """La même carte, qui a mal tourné : fanée, dans le noir, avec des mains qui viennent la chercher."""
    global HAUNTED
    HAUNTED = True
    svg = rot_colors(draw())
    HAUNTED = False
    if name in FACES_AT:
        svg += hollow_face(*FACES_AT[name])
    rnd = random.Random(name)
    hands = ""
    for side in (-1, 1):
        hx, hy = (6, 294)[side > 0], rnd.uniform(60, 120)
        for i in range(4):  # de longs doigts qui sortent du bord
            y0 = hy + i * 13
            hands += P("M%d %.0fQ%.0f %.0f %.0f %.0f" % (hx - side * -10, y0, hx - side * 20, y0 - 7 + i * 3, hx - side * (40 - abs(i - 1.3) * 8), y0 + 5 + i * 2), w=8, color="#070308")
    scratches = "".join(P("M%.0f %.0fl%.0f %.0f" % (x, 18 + 4 * i, -26, 60), w=2.2, color="#8a1a1a").replace("/>", ' opacity="0.7"/>') for i, x in enumerate([rnd.uniform(210, 240) + 10 * k for k in range(3)]))
    global DARK
    dark = DARK = '<defs><radialGradient id="dark" cx="0.5" cy="0.5" r="0.68"><stop offset="0.35" stop-color="#050208" stop-opacity="0"/><stop offset="1" stop-color="#050208" stop-opacity="0.96"/></radialGradient></defs><rect width="300" height="200" fill="url(#dark)"/>'
    return svg + scratches + dark + hands


def shine(d):
    return P(d, w=4, color="#ffffff").replace("/>", ' opacity="0.55"/>')


def scene(top, bottom, ground, kind="rays", seed=1):
    """Fond : un dégradé, un motif discret et un sol."""
    rnd = random.Random(seed)
    out = '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>' % (top, bottom)
    out += '<rect width="300" height="200" fill="url(#g)"/>'
    if kind == "rays":
        for i in range(12):
            a, b = math.tau * i / 12, math.tau * (i + 0.5) / 12
            out += '<path d="M150 105L%d %dL%d %dZ" fill="#fff" opacity="0.13"/>' % (150 + 260 * math.cos(a), 105 + 260 * math.sin(a), 150 + 260 * math.cos(b), 105 + 260 * math.sin(b))
    elif kind == "dots":
        for i in range(8):
            for j in range(5):
                out += '<circle cx="%d" cy="%d" r="6" fill="#fff" opacity="0.13"/>' % (20 + i * 38 + (j % 2) * 19, 14 + j * 32)
    elif kind == "stars":
        for i in range(26):
            out += '<circle cx="%d" cy="%d" r="%.1f" fill="#fff" opacity="%.2f"/>' % (rnd.uniform(4, 296), rnd.uniform(4, 140), rnd.uniform(1, 3), rnd.uniform(0.3, 0.9))
    elif kind == "bricks":
        for j in range(6):
            for i in range(-1, 6):
                out += '<rect x="%d" y="%d" width="52" height="21" rx="3" fill="#000" opacity="%.2f"/>' % (i * 58 + (j % 2) * 29, 4 + j * 27, rnd.uniform(0.05, 0.13))
    elif kind == "tools":
        for x in range(12, 300, 24):
            for y in range(12, 150, 24):
                out += '<circle cx="%d" cy="%d" r="2.4" fill="#000" opacity="0.25"/>' % (x, y)
    out += '<path d="M-5 168Q75 156 150 164T305 160V205H-5Z" fill="%s"/>' % ground
    return out


def shadow(x, y, rx):
    return '<ellipse cx="%s" cy="%s" rx="%s" ry="8" fill="#000" opacity="0.28"/>' % (x, y, rx)


def cap(x, y, color, s=1.0):
    return G(P("M-27 2Q-26 -26 0 -26T27 2Z", color) + P("M8 2Q30 -4 44 5Q30 10 8 6Z", color) + C(0, -26, 3.5, color, 3), (x, y), at=(0, 0), scale=s)


def legs(x, y, gap, h, color, shoe=INK):
    return "".join(P("M%s %sV%s" % (x + k * gap, y, y + h), w=11) + P("M%s %sV%s" % (x + k * gap, y, y + h - 2), w=5, color=color) + E(x + k * gap + 4, y + h + 2, 10, 5.5, shoe, 3) for k in (-1, 1))


def arm(d, color, w=9):
    return P(d, w=w + 6) + P(d, w=w, color=color)


# --- Les cartes ------------------------------------------------------------------

ART = {}


def art(name):
    def keep(f):
        ART[name] = f
        return f
    return keep


SKIN, SKIN2, STEEL, WOOD = "#f6c9a0", "#e3a679", "#b9c4cc", "#b97a45"


@art("trash")
def trash():
    return scene("#b9c48c", "#8b9a63", "#6d6a48") + shadow(150, 176, 62) + P("M196 172q20 4 30 -8q-14 -12 -26 -6z", "#f7d154", 3.5) \
        + P("M108 90Q80 118 92 164Q100 178 150 178T210 162Q222 116 190 92Q150 74 108 90Z", "#4c5350") + P("M112 104Q104 126 112 150M186 106Q196 128 188 150M150 100V112", w=3.5) + shine("M104 128Q102 146 110 160") \
        + P("M130 90Q116 58 134 62Q150 70 150 82Q154 62 172 60Q182 62 168 92Q148 98 130 90Z", "#4c5350") + P("M130 88Q150 96 170 88", w=7, color="#d8483e") \
        + eyes(150, 126, 15, 12, (0, -3), lid="#3d4441") + P("M136 152Q150 144 166 153", w=4) \
        + "".join(P("M%d %dq-8 -10 0 -18t0 -18" % (x, y), w=4, color="#dfe8a8") for x, y in ((92, 76), (212, 82), (66, 104))) + C(222, 60, 3, INK, 0) + P("M222 60l-6 -5M222 60l6 -5", w=2)


@art("golden_trash")
def golden_trash():
    s = trash().replace("#4c5350", "#f2bd3a").replace("#3d4441", "#d99a1f").replace("#b9c48c", "#7a4fa0").replace("#8b9a63", "#c06a9c").replace("#6d6a48", "#5b3570").replace("#dfe8a8", "#fff3b0")
    return s + "".join(P("M%d %dl4 -11 4 11 11 4 -11 4 -4 11 -4 -11 -11 -4z" % (x, y), "#fffbe0", 2.5) for x, y in ((86, 50), (226, 118), (204, 40)))


@art("stand_mascot")
def mascot():
    y = "#f2b53a"
    return scene("#f58b6a", "#f7c46a", "#c2703a") + shadow(150, 180, 68) + legs(150, 154, 20, 18, y, y) \
        + E(150, 118, 62, 56, y) + E(150, 130, 38, 38, "#fff0c0", 3.5) + arm("M92 108Q64 96 58 68", y, 16) + arm("M208 108Q236 114 240 138", y, 16) + C(57, 64, 12, "#fffaf0") + C(241, 142, 12, "#fffaf0") \
        + C(110, 42, 16, y) + C(190, 42, 16, y) + C(110, 42, 7, "#e58a2c", 0) + C(190, 42, 7, "#e58a2c", 0) + E(150, 72, 52, 42, y) + C(130, 66, 14, "#fffdf2") + C(170, 66, 14, "#fffdf2") + C(134, 68, 5, INK, 0) + C(162, 62, 5, INK, 0) \
        + E(150, 80, 9, 6, "#7a2f2f", 3) + P("M118 90Q150 120 182 90Q150 98 118 90Z", "#7a2f2f") + P("M128 95V101M140 98V105M160 98V105M172 95V101", w=3, color="#fff") \
        + E(150, 100, 9, 6, SKIN, 0) + C(147, 99, 1.8, INK, 0) + C(153, 99, 1.8, INK, 0) + P("M150 124V170", w=3) + R(146, 126, 8, 7, STEEL, 1, 2.5)


@art("lost_balloon")
def balloon():
    return scene("#8fc8ee", "#e4f2fa", "#8fbf6a", "none") + E(64, 52, 32, 13, "#fff", 0) + E(84, 44, 20, 13, "#fff", 0) + E(244, 88, 30, 11, "#fff", 0) \
        + P("M150 138Q168 152 148 164T158 196", w=3.5) + P("M150 22Q206 22 204 76Q200 118 150 132Q100 118 96 76Q94 22 150 22Z", "#e2483f") + P("M142 132H158L162 142H138Z", "#e2483f") \
        + P("M118 46Q124 36 136 34", w=8, color="#ff9d8f") + eyes(150, 78, 18, 14, (0, -4)) + P("M136 106Q150 96 164 106", w=4.5) + P("M172 94q9 8 4 16q-10 -3 -4 -16z", "#8fd8f2", 3)


@art("pinata")
def pinata():
    cols = ("#e2483f", "#f7c23a", "#41b0a8", "#d85a9a", "#6f5fc0")
    body = "".join(P("M%d %dh92v14l-6 7 -7 -7 -7 7 -7 -7 -7 7 -7 -7 -7 7 -7 -7 -7 7 -7 -7 -7 7 -7 -7 -9 7z" % (96, 88 + i * 15), cols[i], 3) for i in range(4))
    return scene("#f79fb0", "#ffd98a", "#c98a52", "rays") + P("M150 0V34", w=5) + shadow(150, 184, 60) \
        + "".join(R(x, 146, 16, 28, cols[i], 3, 3.5) for i, x in enumerate((102, 122, 150, 170))) + body + P("M92 92Q66 96 62 124Q76 120 78 128Q88 118 96 120Z", "#6f5fc0") \
        + P("M160 96L176 44Q186 26 204 36L226 66Q230 82 214 84L190 80L188 104Z", "#f7c23a") + P("M168 70l38 -34M176 88L214 60", w=3) + P("M176 46L168 16L190 34Z", "#e2483f") + P("M194 32L200 6L210 36Z", "#e2483f") \
        + C(194, 54, 10, "#fffdf2", 3) + C(197, 56, 4.5, INK, 0) + P("M182 42L204 48", w=5) + P("M206 76Q212 70 222 74", w=3.5) + "".join(E(x, y, 8, 5, c, 3, a) for x, y, c, a in ((70, 160, "#e2483f", 20), (232, 150, "#41b0a8", -30), (244, 174, "#d85a9a", 10), (52, 180, "#f7c23a", 0))) \
        + P("M128 100l10 12 -8 8 12 12", w=4)


def neighbor_body(shirt, robe, hair, s=1.0):
    return legs(150, 150, 13, 22, SKIN, "#c78a9a") + P("M112 106Q150 94 188 106L196 158H104Z", robe) + P("M132 102L150 136L168 102", shirt, 3.5) + P("M106 140H194", w=7, color="#5a3a52") \
        + E(150, 78, 33, 31, SKIN) + P("M116 74Q112 56 122 54Q124 64 130 64M184 74Q188 56 178 54Q176 64 170 64", hair)


def overalls(c, x=150):
    return P("M%d 104H%dL%d 156H%dZ" % (x - 32, x + 32, x + 38, x - 38), "#e8e0d0") + P("M%d 118H%dV156H%dZ" % (x - 22, x + 22, x - 22), c) + P("M%d 118L%d 102M%d 118L%d 102" % (x - 20, x - 24, x + 20, x + 24), w=9) + P("M%d 118L%d 103M%d 118L%d 103" % (x - 20, x - 24, x + 20, x + 24), w=4, color=c) + R(x - 11, 126, 22, 14, c, 2, 3)


@art("sergeant_bolt")
def sergeant():
    f, g = "#c08a52", "#5f7a45"
    return scene("#6a7a4a", "#c4c07a", "#7a5a3a", "rays") + shadow(150, 180, 62) + E(130, 168, 17, 13, f) + E(170, 168, 17, 13, f) \
        + P("M112 112Q150 98 188 112Q198 150 182 164H118Q102 150 112 112Z", g) + P("M150 106V162", w=3.5) + P("M112 144H188", w=8, color="#4a3420") + R(141, 138, 18, 13, "#f2c84b", 2, 3) + R(162, 118, 18, 7, "#e2483f", 1, 2.5) + R(162, 126, 18, 5, "#f2c84b", 1, 2.5) \
        + arm("M114 120Q92 132 96 150", g, 14) + C(97, 152, 10, f) + arm("M186 120Q220 106 192 72", g, 14) + C(188, 68, 10, f) \
        + C(112, 52, 15, f) + C(188, 52, 15, f) + C(112, 52, 7, "#e6bd88", 0) + E(150, 78, 43, 37, f) + P("M150 42V66", w=3) + P("M144 48h12M144 56h12", w=3) \
        + C(132, 76, 10, "#2b2226") + C(168, 76, 10, "#5a86b0") + P("M128 72l8 8M136 72l-8 8M164 72l8 8M172 72l-8 8", w=2.5, color="#fff") + E(150, 92, 20, 14, "#e6bd88", 3.5) + E(150, 86, 7, 5, INK, 0) + P("M150 90V98Q142 104 136 98M150 98Q158 104 164 98", w=3) \
        + P("M104 62Q108 26 150 26T196 62Q150 48 104 62Z", g) + P("M104 62Q150 48 196 62", w=6) + P("M150 32l4 8 9 1 -7 6 2 9 -8 -5 -8 5 2 -9 -7 -6 9 -1z", "#f2c84b", 2.5) + P("M118 62l12 4", w=4)


@art("toolbox")
def toolbox():
    r = "#cf3f36"
    return scene("#b8a88a", "#8a7a64", "#5a5458", "tools") + shadow(150, 178, 86) + P("M112 78V58Q112 48 124 48H176Q188 48 188 58V78", w=15) + P("M112 78V58Q112 48 124 48H176Q188 48 188 58V78", w=7, color="#8b949c") \
        + R(70, 78, 160, 34, "#e2574c", 6) + R(70, 108, 160, 66, r, 6) + P("M70 112H230", w=5) + R(134, 100, 32, 24, "#f2c84b", 3) + R(145, 110, 10, 8, INK, 1, 0) + shine("M82 90H120") \
        + R(80, 128, 34, 34, "#a82f2a", 3, 3) + R(186, 128, 34, 34, "#a82f2a", 3, 3) + eyes(150, 142, 14, 9, (0, 2), lid="#a82f2a") + P("M140 162H162", w=4)


@art("wrench")
def wrench():
    return scene("#f2c46a", "#d88a4a", "#7a5a48", "tools") + shadow(150, 180, 50) + legs(150, 154, 10, 20, STEEL, "#5c6a75") \
        + G(R(-19, -30, 38, 104, STEEL, 10) + P("M-44 -86L-44 -52Q-36 -24 0 -24T44 -52L44 -86L18 -76V-54H-18V-76Z", STEEL) + E(0, 58, 8, 11, "#7f8d98", 3) + shine("M-34 -62Q-32 -44 -20 -38"), (150, 100), 0, (0, 0), 0.92) \
        + arm("M132 112Q104 108 104 82", STEEL, 8) + arm("M168 112Q196 116 206 96", STEEL, 8) + C(104, 76, 11, "#e2483f") + C(208, 90, 11, "#e2483f") + eyes(150, 96, 11, 9, (2, 1), tilt=4) + P("M138 116Q150 110 163 117", w=4)


@art("tape_roll")
def tape():
    y = "#e8d3a0"
    return scene("#8fc4b4", "#c4e0c0", "#8a7a5a", "dots") + shadow(150, 178, 70) + P("M196 162H252L246 172L252 180H150", y) + E(162, 106, 66, 68, "#c4a468") + E(144, 106, 66, 68, y) + E(144, 106, 50, 52, "none", 2.5) + E(144, 106, 40, 42, "#7a5a3a") + E(149, 108, 33, 36, "#a07a50", 0) \
        + eyes(144, 98, 15, 12, (2, 2)) + P("M126 124Q146 140 164 122", w=4.5) + shine("M92 90Q100 60 122 50")


@art("flashlight")
def flashlight():
    return scene("#1c2038", "#343a5c", "#23263c", "none") + '<path d="M186 70L310 -10V170L186 118Z" fill="#fff3a0" opacity="0.75"/><path d="M186 82L310 40V130L186 108Z" fill="#fffbe0" opacity="0.8"/>' + shadow(120, 176, 60) + legs(110, 140, 16, 30, "#e2a13a", "#2b2226") \
        + R(48, 70, 98, 50, "#f2b53a", 8) + R(48, 70, 18, 50, "#c9852a", 6) + P("M142 64H164L190 46V142L164 126H142Z", "#5c6a75") + E(190, 94, 11, 48, "#fffbe0") + R(92, 62, 22, 9, "#e2483f", 3, 3.5) + P("M74 72V118M82 72V118", w=3) \
        + eyes(116, 92, 11, 9, (4, 0)) + P("M106 108Q116 114 128 107", w=3.5) + P("M262 60l8 -5 2 9M262 128l-3 -9 9 1", w=4) + C(258, 94, 7, "#8a94b8", 3) + E(258, 94, 14, 6, "#c0c8e0", 2.5, 25) + C(258, 94, 5, INK, 0)


@art("screw_jar")
def jar():
    screws = "".join(G(P("M-9 -10H9V-4H-9Z", c, 2.5) + P("M-3 -4H3V12L0 17L-3 12Z", c, 2.5), (x, y), a, (0, 0)) for x, y, a, c in ((122, 152, 30, STEEL), (146, 158, -50, "#d8b04a"), (172, 154, 12, STEEL), (134, 134, 100, "#d8b04a"), (160, 136, -20, "#c98a5a"), (180, 134, 70, STEEL)))
    return scene("#d8a878", "#b87a52", "#6a4632", "tools") + shadow(150, 180, 56) + P("M106 66Q98 72 98 86V160Q98 176 116 176H184Q202 176 202 160V86Q202 72 194 66Z", "#cfeaf0") + screws + P("M106 66Q98 72 98 86V160Q98 176 116 176H184Q202 176 202 160V86Q202 72 194 66Z") + shine("M110 84V140") \
        + R(100, 40, 100, 28, "#e2483f", 6) + P("M114 44V64M128 44V64M142 44V64M156 44V64M170 44V64M184 44V64", w=3) + eyes(150, 96, 14, 11, (-3, 2)) + P("M138 114H162", w=4) + arm("M202 110Q226 112 214 132Q206 140 196 134", "#cfeaf0", 7) + arm("M98 110Q74 112 86 132Q94 140 104 134", "#cfeaf0", 7)


@art("tough_tire")
def tire():
    tread = "".join(R(142, 18, 16, 14, "#2c2a30", 2, 3, 0).replace("rotate(0 150.0 25.0)", "rotate(%d 150 102)" % a) for a in range(0, 360, 24))
    return scene("#a8c4d0", "#d8dcd0", "#7a7a7a") + shadow(150, 182, 66) + tread + C(150, 102, 72, "#3a383f") + C(150, 102, 58, "#4a4850", 3) + C(150, 102, 40, "#c7d0d6") + C(150, 102, 31, "#e8edf0", 3) \
        + eyes(150, 96, 13, 11, (0, 0), tilt=4) + P("M136 116Q150 124 166 114", w=4.5) + R(182, 48, 28, 13, "#f7d9b0", 4, 3, 48) + P("M190 48l12 14", w=2) + arm("M82 118Q56 118 54 92", "#3a383f", 11) + arm("M218 118Q244 118 246 92", "#3a383f", 11) + C(54, 86, 11, "#fffaf0") + C(246, 86, 11, "#fffaf0")


@art("rusty_mower")
def mower():
    r = "#b8562e"
    return scene("#bfe0a0", "#e8e0a0", "#5f9a48") + P("M0 172q10 -26 14 0q8 -30 16 0q8 -22 14 0q10 -28 16 0M236 172q8 -30 16 0q8 -22 14 0q10 -28 16 0q6 -20 18 0", "#4a8038", 3) + shadow(142, 180, 80) \
        + P("M196 116L250 36M232 40L262 48", w=13) + P("M196 116L250 36M232 40L262 48", w=6, color="#6a6470") + P("M66 132Q66 100 104 98H196Q212 100 212 134L208 150H70Z", r) + P("M78 108q14 8 8 20M176 104q-6 12 10 18", w=3, color="#7a3218") + R(106, 66, 60, 34, "#5c6a75", 6) + P("M116 76H156M116 86H156", w=3.5) + P("M166 78L190 74", w=5) \
        + P("M60 150H216L206 164L196 152L184 166L172 152L160 166L148 152L136 166L124 152L112 166L100 152L88 166L76 152L66 162Z", STEEL, 3.5) + C(84, 162, 17, "#3a383f") + C(84, 162, 7, STEEL, 3) + C(196, 162, 17, "#3a383f") + C(196, 162, 7, STEEL, 3) + eyes(134, 122, 17, 12, (-3, 2), tilt=5) + "".join(C(x, y, r_, "#8a8a8a", 0) for x, y, r_ in ((112, 52, 8), (100, 38, 11), (118, 22, 14)))


# --- Cadres (face et dos des cartes, 320 × 450) --------------------------------------


@art("chatty_mushroom")
def chatty_mushroom():
    r = "#c8443c"
    talk = "".join(P("M%d %dh%d" % (x, y, w), w=4, color="#ffffff") for x, y, w in ((222, 58, 34), (226, 72, 46), (222, 86, 26)))
    small = G(E(0, 14, 9, 13, "#f3e6c8", 3.5) + P("M-20 6Q-18 -14 0 -14T20 6Z", r, 3.5) + C(-6, -4, 3, "#fff", 0) + C(-3, 14, 1.8, INK, 0) + C(4, 14, 1.8, INK, 0), (72, 146), -8, (0, 0))
    return greenhouse("#d8e6b8", "#8fae72", seed=37) + shadow(146, 178, 56) + talk + small \
        + P("M116 104Q110 160 122 174H172Q184 160 176 104Z", "#f3e6c8") + P("M70 100Q72 30 146 28Q222 30 224 100Q146 122 70 100Z", r) + E(112, 62, 14, 11, "#fff8e6", 3) + E(160, 48, 12, 9, "#fff8e6", 3) + E(194, 78, 13, 10, "#fff8e6", 3) + E(92, 90, 8, 6, "#fff8e6", 3) \
        + eyes(146, 124, 15, 11, (3, -1)) + E(150, 150, 14, 11, "#7a2f2f") + E(150, 156, 8, 5, "#e2706a", 0) + C(118, 142, 6, "#f0a890", 0) + C(176, 142, 6, "#f0a890", 0) + P("M80 104Q146 124 214 104", w=3)


# --- La serre (zone 3) -------------------------------------------------------------

def leaves(seed=3, color="#3f7a45"):
    """Quelques grandes feuilles qui dépassent des bords."""
    rnd, out = random.Random(seed), ""
    for x, turn in ((14, 25), (44, -8), (252, 12), (288, -24)):
        long = rnd.uniform(46, 70)
        out += G(P("M0 0Q-20 %.0f 0 %.0fQ20 %.0f 0 0Z" % (-long / 2, -long, -long / 2), color, 3.5) + P("M0 0V%.0f" % (-long * 0.8), w=2.5), (x, 172), turn, (0, 0))
    return out


def greenhouse(top="#bfe3c4", bottom="#7fb78a", ground="#6b4630", seed=3):
    panes = P("M75 0V168M150 0V166M225 0V164M0 60H300", w=5, color="#ffffff").replace("/>", ' opacity="0.28"/>')
    return scene(top, bottom, ground, "none") + panes + leaves(seed)


@art("hedgehog")
def hedgehog():
    b, f = "#7a5338", "#f0cfa2"
    spikes = "".join(P("M%.0f %.0fL%.0f %.0fL%.0f %.0fZ" % (138 + 58 * math.cos(a - 0.13), 112 + 46 * math.sin(a - 0.13), 138 + 88 * math.cos(a), 112 + 72 * math.sin(a), 138 + 58 * math.cos(a + 0.13), 112 + 46 * math.sin(a + 0.13)), "#54361f", 3.5) for a in [math.pi * (0.92 + k * 0.105) for k in range(11)])
    return greenhouse() + shadow(150, 174, 74) + spikes + E(140, 122, 64, 48, b) + "".join(P("M%d %dl-9 -14l15 6Z" % (x, y), "#54361f", 3) for x, y in ((106, 112), (128, 98), (112, 136), (140, 118), (126, 146), (98, 130))) \
        + P("M150 164Q134 128 162 98Q190 82 214 106Q236 120 246 128Q236 142 214 144Q198 168 150 164Z", f) + C(246, 126, 8, INK, 0) + C(158, 92, 12, b) + C(158, 92, 5, f, 0) + eyes(190, 116, 13, 10, (2, 1), lid="#d9ae7c", tilt=4) \
        + P("M204 142Q216 146 226 138", w=4) + E(122, 170, 14, 7, f, 3.5) + E(186, 170, 14, 7, f, 3.5) + G(E(0, 0, 13, 11, "#d8483e", 3.5) + P("M0 -10q2 -8 8 -10", w=3.5), (104, 72), -10, (0, 0))


@art("mole")
def mole():
    m = "#4d4452"
    return greenhouse("#a8c9a4", "#5f8f6a", "#5b3a28", 7) + P("M44 178Q70 126 112 140Q150 118 190 140Q236 128 258 178Z", "#7a5036") + P("M80 154l8 6M208 152l10 5M150 168l9 4", w=4) \
        + P("M102 158Q94 66 150 60Q206 66 198 158Z", m) + E(150, 112, 26, 18, "#e8a3a0") + E(150, 104, 11, 8, "#c4574f", 3.5) + P("M124 124L96 118M124 130L98 134M176 124L204 118M176 130L202 134", w=2.5) \
        + eyes(150, 88, 19, 12, (0, 2)) + P("M118 88A14 14 0 1 0 146 88A14 14 0 1 0 118 88M154 88A14 14 0 1 0 182 88A14 14 0 1 0 154 88M146 88H154M118 86L104 80M182 86L196 80", w=4.5) \
        + P("M136 130Q150 140 164 130", w=4) + P("M143 133V141H157V133", "#fff", 3) \
        + "".join(P("M%d 162Q%d 136 %d 142L%d 152L%d 140L%d 152L%d 142Q%d 146 %d 166Z" % tuple(150 + s * k for k in (84, 86, 76, 70, 62, 56, 47, 42, 44)), "#e8a3a0", 4) for s in (-1, 1)) \
        + P("M106 66Q104 34 150 32T194 66Z", "#f2c13a") + C(150, 46, 11, "#fff6c8") + P("M100 67H200", w=6)


@art("garden_gnome")
def garden_gnome():
    r, b = "#c8372f", "#3f6fa8"
    return greenhouse("#d5ecc6", "#96c48c", seed=11) + shadow(150, 178, 56) + E(130, 172, 17, 8, "#5a3a24") + E(170, 172, 17, 8, "#5a3a24") + P("M116 108Q150 96 184 108L196 164H104Z", b) + P("M106 146H194", w=9) + R(141, 138, 18, 16, "#f2c84b", 2, 3.5) \
        + P("M118 88Q92 110 104 146Q116 150 122 132M182 88Q208 110 196 146Q184 150 178 132", "#e9a13c") + E(150, 88, 33, 29, SKIN) + C(128, 98, 7, "#ef8f80", 0) + C(172, 98, 7, "#ef8f80", 0) + eyes(150, 84, 14, 10, (0, 1)) \
        + P("M130 100Q150 122 170 100Q150 107 130 100Z", "#fff", 3.5) + P("M140 104V109M150 105V112M160 104V109", w=2.2) + E(150, 95, 6, 5, SKIN2, 3) \
        + P("M110 74Q124 20 162 8Q176 40 190 74Q150 58 110 74Z", r) + P("M112 74Q150 58 188 74", w=8, color="#8f221d") \
        + arm("M184 116Q212 116 218 94", b) + C(219, 90, 9, SKIN) + P("M210 82L238 46M224 86L222 44", w=7) + P("M210 82L238 46M224 86L222 44", w=3, color=STEEL) + arm("M116 116Q92 124 90 138", b) + C(90, 141, 9, SKIN) \
        + P("M90 136V112", w=4, color="#3f7a45") + "".join(C(90 + 9 * math.cos(k * 1.257), 104 + 9 * math.sin(k * 1.257), 6, "#fff", 2.5) for k in range(5)) + C(90, 104, 5, "#f2c84b", 2.5) + P("M192 40l4 9M120 64l-3 -8M178 128l5 7", w=2.5)


@art("leaky_can")
def leaky_can():
    g = "#6fae9a"
    drop = lambda x, y: P("M%d %dq-8 12 0 16q8 -4 0 -16Z" % (x, y), "#8fd4ee", 3)
    return greenhouse(seed=13) + shadow(140, 176, 66) + P("M178 116L230 66L240 74L192 146Z", g) + P("M218 58L248 84L254 72L228 50Z", "#4e8a78") + P("M92 88Q46 74 54 120Q62 150 94 148", w=17) + P("M92 88Q46 74 54 120Q62 150 94 148", w=8, color=g) \
        + P("M90 78H190L196 170H84Z", g) + E(140, 78, 50, 13, "#3f7a68") + P("M88 146H194", w=4) + eyes(138, 112, 19, 14, (1, 4)) + P("M122 142Q138 130 154 142", w=4.5) + P("M100 60Q140 26 180 60", w=13) + P("M100 60Q140 26 180 60", w=5, color="#4e8a78") \
        + "".join(drop(x, y) for x, y in ((250, 92), (262, 112), (246, 124), (270, 138), (206, 150), (76, 156))) + C(196, 146, 4, INK, 0) + C(88, 152, 4, INK, 0) + drop(170, 122)


@art("hasty_snail")
def hasty_snail():
    c = "#d98a4a"
    return greenhouse("#d9efc2", "#a3cc86", seed=17) + P("M10 120H64M20 140H58M4 158H50", w=5, color="#ffffff") + shadow(150, 176, 90) + P("M58 172Q70 146 120 152L214 150Q220 116 236 104Q266 100 262 132Q258 172 214 174Z", "#e8d08a") \
        + C(132, 106, 53, c) + P("M132 106Q142 96 146 108Q146 126 126 124Q104 118 112 94Q126 70 154 82Q178 100 164 132Q142 154 108 142", w=5.5) + P("M96 78Q108 62 126 60", w=7, color="#f7c08a") \
        + P("M238 108L230 74M252 108L262 76", w=9) + P("M238 108L230 74M252 108L262 76", w=4, color="#e8d08a") + eyes(246, 72, 16, 11, (3, 1), tilt=5) + P("M232 138Q246 150 258 136", w=4) \
        + P("M206 126Q222 116 234 122L230 132Q218 128 208 136Z", "#d8483e", 3.5) + P("M206 130L176 118L182 134L170 146L206 138Z", "#d8483e", 3.5)


@art("scarecrow")
def scarecrow():
    s = "#e2b45a"
    return greenhouse("#e9dfae", "#b9b06a", seed=19) + P("M150 100V182", w=14) + P("M150 100V182", w=7, color=WOOD) + P("M44 104H256", w=14) + P("M44 104H256", w=7, color=WOOD) \
        + P("M66 88H234L228 122L190 118L196 164L172 156L152 168L130 156L104 164L110 118L72 122Z", "#8a4a4a") + R(120, 126, 22, 20, "#5f8a9a", 1, 3, 8) + P("M164 128h16v14h-16z", "#d9a441", 3) \
        + "".join(P("M%d %dl%d %d" % (x, y, dx, dy), w=5, color=s) for x, y, dx, dy in ((62, 104, -26, -14), (62, 106, -30, 2), (62, 108, -24, 16), (238, 104, 26, -14), (238, 106, 30, 2), (238, 108, 24, 16), (118, 160, -4, 18), (186, 160, 6, 16))) \
        + C(150, 72, 32, "#ecd29a") + eyes(150, 68, 14, 10, (0, 0)) + P("M130 86Q150 98 170 86M136 84v8M146 88v8M156 88v8M165 84v8", w=3.5) + P("M150 74l-5 8h10z", "#d9743a", 3) \
        + P("M100 52Q150 34 200 52Q196 60 150 56Q104 60 100 52Z", "#7a5a34") + P("M122 48Q128 12 154 14Q176 18 178 48Z", "#7a5a34") + P("M121 46Q150 38 179 46", w=5, color="#c8372f") + P("M188 40q12 -18 28 -8q-4 14 -20 14l-12 4z", "#2f2a38", 3.5) + C(208, 36, 2.5, "#fff", 0)


@art("secateur")
def secateur():
    r = "#c8372f"
    return greenhouse("#cfe6ea", "#8fb9ac", seed=23) + shadow(150, 176, 60) + P("M150 98Q92 72 88 22Q134 30 162 88Z", STEEL) + P("M152 98Q202 80 214 26Q186 26 142 84Z", "#93a0aa") + shine("M104 40Q116 66 136 80") \
        + P("M146 104Q94 126 98 172Q112 180 120 170Q122 138 164 116Z", r) + P("M154 104Q206 126 202 172Q188 180 180 170Q178 138 136 116Z", r) + C(150, 104, 25, "#e8dfc8") + eyes(150, 100, 11, 9, (0, 2), tilt=5) + P("M138 116Q150 110 162 116", w=4) \
        + P("M128 144Q150 152 172 144", w=5) + G(P("M0 0Q-16 -8 -8 -22Q8 -18 0 0Z", "#5a9a4a", 3), (228, 60), 40, (0, 0)) + G(P("M0 0Q-16 -8 -8 -22Q8 -18 0 0Z", "#5a9a4a", 3), (70, 78), -70, (0, 0)) + P("M226 36l12 -8M232 48h14", w=4)


@art("carnivorous_plant")
def carnivorous_plant():
    g = "#5f9c48"
    teeth = "".join(P("M%d %dl7 17l7 -16Z" % (x, y), "#fff8e0", 3) for x, y in ((92, 86), (110, 91), (128, 94), (146, 95), (164, 94), (182, 91), (198, 86))) + "".join(P("M%d %dl7 -16l7 17Z" % (x, y), "#fff8e0", 3) for x, y in ((102, 121), (120, 127), (138, 130), (156, 129), (174, 125), (190, 119)))
    return greenhouse("#c4e0b0", "#7da86a", seed=29) + shadow(150, 178, 50) + P("M150 150Q168 130 150 112", w=15) + P("M150 150Q168 130 150 112", w=8, color=g) + P("M148 146Q104 150 96 124Q132 118 148 146ZM156 146Q200 150 208 126Q172 118 156 146Z", g) \
        + P("M116 150H186L178 182H124Z", "#b8623a") + R(110, 144, 82, 12, "#cf7a4a", 3) + P("M78 82Q150 104 222 82Q226 134 150 142Q74 134 78 82Z", "#8f2440") + P("M84 114Q150 140 216 114Q206 144 150 146Q94 144 84 114Z", "#d8486a") + P("M132 128Q152 112 184 132", w=9, color="#f08aa0") + teeth \
        + P("M76 86Q74 26 150 24Q226 26 224 86Q150 104 76 86Z", "#d8486a") + C(108, 46, 6, "#f7a8b8", 0) + C(190, 42, 8, "#f7a8b8", 0) + C(204, 66, 5, "#f7a8b8", 0) + eyes(150, 58, 20, 14, (0, 4), tilt=5)


@art("grumpy_pumpkin")
def grumpy_pumpkin():
    o = "#e8842f"
    return greenhouse("#e6d9b0", "#a8a868", seed=31) + shadow(150, 176, 84) + E(96, 120, 40, 48, "#c9661f") + E(204, 120, 40, 48, "#c9661f") + E(120, 118, 42, 54, o) + E(180, 118, 42, 54, o) + E(150, 118, 38, 57, "#f29a45") \
        + P("M144 64Q140 40 122 32L136 26Q158 38 160 64Z", "#5a7a3a") + P("M160 56Q196 30 214 50Q200 66 162 60Z", "#6f9c48") + P("M126 34Q104 40 100 58q10 6 8 -6", w=3.5) \
        + eyes(150, 104, 24, 15, (0, 3), lid="#c9661f", tilt=7) + P("M112 146Q150 122 188 146", w=5.5) + P("M126 139l5 9l6 -13M164 135l5 13l6 -9", "#fff8e0", 3) + P("M88 96Q80 118 88 142M212 96Q220 118 212 142", w=3.5)


# --- La chambre froide (zone 4) ------------------------------------------------------

def flake(x, y, r, w=2.5):
    return "".join(P("M%.1f %.1fL%.1f %.1f" % (x - r * math.cos(a), y - r * math.sin(a), x + r * math.cos(a), y + r * math.sin(a)), w=w, color="#ffffff") for a in (0.3, 0.3 + math.pi / 3, 0.3 + 2 * math.pi / 3)).replace("/>", ' opacity="0.8"/>')


def cold(top="#d9f0f7", bottom="#8dbfd6", ground="#eef7fa", seed=3):
    """Une étagère de congélateur : carrelage, glaçons qui pendent, flocons."""
    rnd = random.Random(seed)
    tiles = P("M50 0V160M100 0V160M150 0V160M200 0V160M250 0V160M0 48H300M0 96H300M0 144H300", w=3, color="#ffffff").replace("/>", ' opacity="0.3"/>')
    teeth, x = "M-5 -5V8", -5
    while x < 300:
        w = rnd.uniform(12, 24)
        teeth += "L%.0f %.0fL%.0f 8" % (x + w / 2, rnd.uniform(16, 38), x + w)
        x += w
    out = scene(top, bottom, ground, "none") + tiles + P(teeth + "V-5Z", "#f4fcff", 3)
    return out + "".join(flake(rnd.uniform(14, 286), rnd.uniform(46, 150), rnd.uniform(4, 8)) for _ in range(7))


@art("frozen_chicken")
def frozen_chicken():
    s, d = "#f2cfae", "#dba883"
    return cold() + P("M52 178L66 74Q150 48 236 72L250 178Q150 192 52 178Z", "#bfe6f4") + shadow(150, 172, 76) \
        + P("M86 126Q84 70 150 70Q216 70 214 126Q210 168 150 170Q90 168 86 126Z", s) + P("M92 122Q66 118 62 142Q76 160 100 148Z", d) + P("M208 122Q234 118 238 142Q224 160 200 148Z", d) \
        + P("M116 164Q102 146 112 130Q132 128 138 152M184 164Q198 146 188 130Q168 128 162 152", w=4) + P("M122 166L104 184M178 166L196 184", w=13) + P("M122 166L104 184M178 166L196 184", w=6, color="#fff8e6") + C(102, 185, 6, "#fff8e6", 3) + C(198, 185, 6, "#fff8e6", 3) \
        + eyes(150, 98, 18, 13, (0, 3), lid=d) + P("M140 116L150 128L160 116Q150 110 140 116Z", "#f2a53a", 3.5) + "".join(P("M%d %dl4 5M%d %dl4 5" % (x, y, x + 12, y + 4), w=2.5) for x, y in ((106, 104), (180, 128), (112, 140), (186, 98))) \
        + G(P("M0 0H54V30H0L-12 15Z", "#ffe04a", 3.5) + C(-2, 15, 3, INK, 0) + P("M10 10H44M10 19H36", w=4, color="#c8372f"), (196, 40), 10, (0, 0)) + shine("M74 92Q78 82 96 78M70 112V122") + shine("M224 150L230 164")


@art("lobster")
def lobster():
    r, d = "#d8483e", "#a82e30"
    claw = lambda k: G(P("M0 0Q-34 -8 -36 -42Q-22 -58 -8 -40L-10 -24L4 -46Q24 -34 16 -8Q12 4 0 0Z", r) + shine("M-26 -34Q-26 -44 -18 -46"), (150 + k * 82, 84), 0, (0, 0), 1) if k < 0 else '<g transform="translate(232 84) scale(-1 1)">%s</g>' % (P("M0 0Q-34 -8 -36 -42Q-22 -58 -8 -40L-10 -24L4 -46Q24 -34 16 -8Q12 4 0 0Z", r) + shine("M-26 -34Q-26 -44 -18 -46"))
    paws = "".join(P("M%d %dq%d %d %d %d" % (150 + k * 34, y, k * 22, -4, k * 32, 14), w=6, color=d) for k in (-1, 1) for y in (126, 140, 154))
    return cold("#cfeaf3", "#7fb2cc", seed=5) + shadow(150, 178, 60) + paws + P("M112 112Q88 110 70 86", w=15) + P("M112 112Q88 110 70 86", w=8, color=r) + P("M188 112Q212 110 230 86", w=15) + P("M188 112Q212 110 230 86", w=8, color=r) + claw(-1) + claw(1) \
        + P("M138 60Q120 30 90 26M162 60Q180 30 210 26", w=4) + P("M116 150L108 184Q150 194 192 184L184 150Z", d) + P("M114 162H186M111 174H189", w=4) + P("M108 112Q106 54 150 54Q194 54 192 112Q194 158 150 160Q106 158 108 112Z", r) \
        + P("M118 128Q150 142 182 128", w=4) + eyes(150, 82, 18, 13, (-4, 1), tilt=5) + P("M134 108Q150 102 166 108", w=5) + R(120, 138, 26, 11, "#8fd0ee", 2, 3, -8) + R(156, 139, 26, 11, "#8fd0ee", 2, 3, 6)


@art("egg")
def egg():
    e = "#fbeeda"
    return cold("#e6eef8", "#a3b8dc", seed=7) + shadow(150, 176, 62) + P("M92 150Q150 184 208 150L200 178Q150 190 100 178Z", "#9a8fa8") + P("M98 126Q98 34 150 32Q202 34 202 126Q196 172 150 172Q104 172 98 126Z", e) + E(180, 72, 7, 5, "#e3c7a0", 0) + E(118, 140, 6, 4, "#e3c7a0", 0) + E(176, 146, 5, 4, "#e3c7a0", 0) \
        + P("M120 48L132 60L128 70L144 76", w=3.5) + eyes(150, 104, 17, 13, (2, -3)) + E(150, 132, 6, 7, "#7a2f2f", 3) + P("M128 82L140 80M172 82L160 80", w=4) + shine("M114 86Q118 66 130 56") \
        + P("M86 160Q104 150 120 162M180 162Q198 150 216 160", w=5, color="#ffffff") + P("M218 96q8 -4 8 -12M228 108q12 -4 14 -16M82 96q-8 -4 -8 -12M72 108q-12 -4 -14 -16", w=3.5)


@art("chick")
def chick():
    y = "#ffd84a"
    return cold("#fdf0c8", "#e8c48a", seed=9) + shadow(150, 178, 60) + P("M98 146L110 132L122 146L136 130L150 146L164 130L178 146L190 132L202 146Q200 180 150 180Q100 180 98 146Z", "#fbeeda") \
        + P("M96 100Q70 92 58 70Q88 70 106 88ZM204 100Q230 92 242 70Q212 70 194 88Z", "#f2b32a") + P("M100 148Q88 58 150 54Q212 58 200 148Q176 134 164 148L150 134L136 148Q120 134 100 148Z", y) + P("M140 56Q134 36 122 34M150 54Q150 32 146 26M160 56Q168 38 178 38", w=5) \
        + eyes(150, 90, 19, 14, (0, 2), tilt=8) + P("M132 108L150 128L168 108Q150 100 132 108Z", "#ef7a2a") + P("M134 110H166", w=3) + E(118, 112, 7, 5, "#f59a5a", 0) + E(182, 112, 7, 5, "#f59a5a", 0) \
        + P("M140 60L122 24L154 40L168 18L170 58", "#fbeeda", 3.5)


@art("popsicle")
def popsicle():
    drop = lambda x, y, k=1.0: G(P("M0 0q-7 11 0 15q7 -4 0 -15Z", "#ff9ab0", 3), (x, y), 0, (0, 0), k)
    return cold("#e2f3fb", "#94c6de", seed=11) + E(150, 178, 62, 9, "#ff9ab0", 3) + R(138, 140, 24, 40, "#e8c48a", 8) + P("M104 146V74Q106 24 150 24Q194 24 196 74V146Q184 156 176 146Q168 164 158 148Q148 140 140 150Q130 166 122 148Q112 156 104 146Z", "#ff6f8e") \
        + P("M104 88V74Q106 24 150 24Q194 24 196 74V88Q150 100 104 88Z", "#ffd0a0") + P("M104 88Q150 100 196 88", w=4) + shine("M118 78V60Q120 44 134 38") + P("M128 126V108M172 126V108", w=3, color="#d84a6e") \
        + eyes(150, 74, 17, 13, (3, 2)) + P("M126 58L140 52M174 58L160 52", w=4.5) + P("M136 106q5 -6 9 0t9 0t9 0", w=4.5) \
        + arm("M106 116Q82 112 78 92", "#ff6f8e", 7) + arm("M194 116Q218 112 222 92", "#ff6f8e", 7) + P("M66 80l-6 -8M78 76l0 -10M234 80l6 -8M222 76l0 -10", w=3.5) + drop(92, 134) + drop(212, 140) + drop(206, 48, 0.8) + drop(96, 44, 0.8)


@art("frozen_peas")
def frozen_peas():
    g = "#6fae48"
    peas = "".join(C(x, y, 11, g, 3.5) + C(x - 3, y - 3, 2.5, "#cdeb9a", 0) for x, y in ((62, 172), (86, 178), (226, 170), (250, 178), (206, 180)))
    top = "".join(C(x, y, 13, g, 3.5) + C(x - 3, y - 4, 3, "#cdeb9a", 0) for x, y in ((112, 48), (138, 38), (166, 40), (190, 50), (126, 58), (152, 54), (176, 60)))
    return cold(seed=13) + shadow(150, 176, 74) + top + P("M94 62L104 54L116 64L130 56L144 66L158 56L172 66L186 56L198 64L206 58L212 172Q150 184 88 172Z", "#3f8f7a") + P("M90 92Q150 104 210 92L211 142Q150 154 89 142Z", "#f6f0d2") \
        + eyes(150, 114, 19, 13, (0, 2), lid="#d9cf9a") + P("M128 138Q136 132 150 134T172 138", w=4.5) + C(124, 160, 7, g, 3) + C(142, 163, 7, g, 3) + C(160, 163, 7, g, 3) + C(178, 160, 7, g, 3) + peas \
        + P("M196 60Q220 44 214 28", w=4) + E(212, 24, 10, 6, "#f7f2e0", 3, -20)


@art("lost_mitten")
def lost_mitten():
    r = "#b8405a"
    dots = "".join(flake(x, y, 7, 3) for x, y in ((112, 74), (150, 52), (184, 78)))
    return cold(seed=17) + shadow(148, 178, 62) + P("M196 118Q232 104 238 76Q230 56 212 66Q206 84 190 92Z", r) + P("M96 142V84Q100 28 146 28Q194 28 196 84V142Z", r) + dots + R(86, 138, 122, 36, "#f6ead2", 12) + P("M104 142V170M122 142V170M140 142V170M158 142V170M176 142V170M192 142V170", w=3) \
        + eyes(146, 98, 18, 13, (4, 1), lid="#97304a") + P("M130 124Q146 114 162 124", w=4.5) + P("M176 100q6 8 0 12q-6 -4 0 -12Z", "#8fd4ee", 3) + P("M88 160Q50 158 44 126Q40 106 58 100", w=4) + P("M52 96l12 2l-6 10", w=3.5)


@art("ice_cube")
def ice_cube():
    i = "#a9dcf0"
    return cold("#c4e4f2", "#6fa6c8", seed=19) + E(150, 176, 84, 9, "#d5f2fb", 3) + P("M88 72L150 46L214 70L212 146L150 176L90 148Z", i) + P("M88 72L150 96L214 70M150 96V176", w=4) + P("M88 72L150 46L214 70L150 96Z", "#d5f2fb") + P("M150 96L214 70L212 146L150 176Z", "#7fc0de") \
        + eyes(122, 116, 13, 10, (3, 2), lid="#86c4e0", tilt=4) + P("M108 142Q120 136 134 146", w=4.5) + shine("M100 90V132") + shine("M166 112L198 98M168 126L184 119") + shine("M124 68L148 58") \
        + flake(182, 134, 12, 3.5) + P("M56 104q10 -8 20 0t20 0M222 118q10 -8 20 0t20 0", w=4, color="#ffffff")


@art("expired_yogurt")
def expired_yogurt():
    m = "#8fc06a"
    fuzz = "".join(C(x, y, r, m, 3) for x, y, r in ((112, 58, 13), (132, 48, 16), (156, 46, 15), (178, 54, 14), (194, 62, 10)))
    return cold("#e4ecd0", "#a8bf94", seed=23) + shadow(150, 178, 58) + fuzz + "".join(C(x, y, 2.2, "#4a7a35", 0) for x, y in ((112, 54), (128, 42), (136, 52), (158, 40), (178, 50))) + P("M96 66H206L194 176H108Z", "#fbf6ea") + P("M100 100H202L197 146H105Z", "#e87aa0") \
        + R(90, 58, 122, 14, "#c9d3da", 5) + P("M206 62Q244 48 240 20Q218 22 196 54", "#c9d3da") + eyes(150, 116, 19, 13, (-2, 1), tilt=7) + P("M130 142L140 136L150 142L160 136L170 142", w=4.5) \
        + P("M118 160H150M158 160H170", w=4, color="#c8372f") + P("M66 62q-10 -10 0 -20t0 -20M82 50q-8 -8 0 -16t0 -16M232 90q10 -10 0 -20", w=4, color="#6f9a4a") + P("M104 72Q100 92 108 94Q116 92 112 72Z", m, 3)


@art("sardine_tin")
def sardine_tin():
    fish = lambda x, c, look: P("M%d 132V78Q%d 46 %d 46Q%d 46 %d 78V132Z" % (x - 17, x - 17, x, x + 17, x + 17), c) + eyes(x, 76, 8, 7.5, look) + P("M%d 94q7 6 14 0" % (x - 7), w=3.5) + P("M%d 108q6 6 12 0t12 0" % (x - 12), w=2.5)
    hat = lambda x, y, c, a: G(P("M-12 0L0 -28L12 0Z", c, 3.5) + C(0, -30, 4.5, "#fff", 2.5), (x, y), a, (0, 0))
    return cold(seed=29) + shadow(150, 178, 94) + "".join(C(x, y, 3.5, c, 0) for x, y, c in ((60, 60, "#e8476a"), (76, 90, "#f2c53a"), (232, 54, "#5aa9d8"), (246, 88, "#e8476a"), (100, 40, "#5aa9d8"), (206, 36, "#f2c53a"))) \
        + fish(94, "#9ab4c4", (2, 0)) + fish(132, "#b9ccd6", (2, -1)) + fish(170, "#9ab4c4", (-2, 0)) + fish(208, "#b9ccd6", (-2, 1)) + hat(94, 48, "#e8476a", -8) + hat(132, 48, "#f2c53a", 5) + hat(170, 48, "#6ab06a", -4) + hat(208, 48, "#5a8fd8", 9) \
        + P("M56 116H246L236 176H66Z", "#e2b43a") + P("M50 108H252V122H50Z", "#c9d3da") + P("M86 134H216V162H86Z", "#c8372f", 3.5) + P("M104 148Q128 132 152 148Q128 164 104 148ZM152 148L172 136V160Z", "#f6ead2", 3) + C(118, 146, 2.5, INK, 0) + P("M182 142H206M182 153H200", w=3.5, color="#f6ead2")


@art("plush_claw")
def plush_claw():
    """Une pince de fête foraine, rouillée par le froid, au-dessus d'un tas de peluches."""
    steel = "#b8c2cc"
    toy = lambda x, y, r, c: C(x - r * 0.7, y - r * 0.75, r * 0.38, c) + C(x + r * 0.7, y - r * 0.75, r * 0.38, c) + C(x, y, r, c) + eyes(x, y - 2, r * 0.38, r * 0.26, (0, -2)) + P("M%s %sq%s %s %s 0" % (x - 5, y + r * 0.42, 5, 5, 10), w=3)
    arm = lambda s: P("M%d 88Q%d 100 %d 126L%d 146" % (150 + s * 14, 150 + s * 56, 150 + s * 50, 150 + s * 22), w=13) + P("M%d 88Q%d 100 %d 126L%d 146" % (150 + s * 14, 150 + s * 56, 150 + s * 50, 150 + s * 22), w=6, color=steel)
    return scene("#e9b7c9", "#a06a9a", "#5d3f66", "none") + "".join(C(x, 14, 6, c, 2.5) for x, c in ((24, "#ffe08a"), (66, "#fff6e2"), (108, "#ffe08a"), (192, "#fff6e2"), (234, "#ffe08a"), (276, "#fff6e2"))) \
        + toy(52, 170, 27, "#7fb7d8") + toy(248, 168, 28, "#e2a24a") + toy(104, 184, 21, "#8fc98a") + toy(200, 186, 21, "#d97a8a") + toy(150, 168, 23, "#f0d9b0") \
        + P("M150 -4V44", w=12) + P("M150 -4V44", w=5, color=steel) + arm(-1) + arm(1) + R(122, 40, 56, 50, "#d8433a", 12) + eyes(150, 62, 12, 10, (0, 4), lid="#a82f2a", tilt=4) + P("M140 80Q150 86 160 80", w=3.5) + shine("M130 52Q132 46 140 46")


@art("leg_of_lamb")
def leg_of_lamb():
    m = "#c9705a"
    return cold("#e9dfe4", "#b494a4", seed=31) + shadow(140, 178, 80) + P("M186 92L236 46", w=24) + P("M186 92L236 46", w=14, color="#fff6e2") + C(232, 38, 11, "#fff6e2") + C(246, 52, 11, "#fff6e2") + P("M64 130Q58 76 112 64Q170 54 200 86Q216 116 186 146Q150 178 104 172Q68 164 64 130Z", m) \
        + P("M64 130Q58 76 112 64Q128 62 140 63Q96 78 92 120Q92 154 118 173Q70 166 64 130Z", "#f0b8a0", 3.5) + eyes(146, 104, 19, 14, (1, 3), lid="#a8543f", tilt=5) + P("M122 138Q146 152 172 134", w=5) + P("M134 142v8M148 144v8M162 140v7", w=3.5) \
        + P("M176 74Q190 96 206 104M166 70Q184 100 200 114", w=4.5, color="#f6ead2") + G(P("M0 0Q-14 -10 -4 -26Q10 -18 0 0Z", "#5f8f4a", 3) + P("M0 0Q12 -14 24 -10Q20 4 0 0Z", "#5f8f4a", 3), (108, 62), 0, (0, 0)) + shine("M82 122Q84 98 100 86")



# Zone 5 : le grenier
def attic(top="#8d7a9c", bottom="#5a4a68", ground="#6b4a35", seed=3, moon=True):
    """Sous le toit : des poutres en pente, une lucarne ronde, de la poussière et une toile."""
    rnd = random.Random(seed)
    out = scene(top, bottom, ground, "none")
    out += P("M-5 60L70 -5H-5ZM305 60L230 -5H305Z", "#3f3048", 0) + P("M-5 74L86 -5M305 74L214 -5", w=9, color="#4a3428") + P("M0 118H300", w=2.5, color="#ffffff").replace("/>", ' opacity="0.12"/>')
    if moon:
        out += C(252, 44, 19, "#f7e6a8", 4) + P("M252 25V63M233 44H271", w=3.5)
    out += P("M0 30Q18 26 30 0M0 48Q32 40 48 0M0 0L40 34M14 0L22 40M0 16L44 14", w=1.6, color="#ffffff").replace("/>", ' opacity="0.5"/>')
    return out + "".join('<circle cx="%d" cy="%d" r="%.1f" fill="#ffe9b8" opacity="0.55"/>' % (rnd.uniform(10, 290), rnd.uniform(20, 150), rnd.uniform(1, 2.4)) for _ in range(16))


@art("tin_soldier")
def tin_soldier():
    r, b, g = "#c8372f", "#33508a", "#f2c53a"
    return attic(seed=41) + E(150, 178, 46, 9, "#7f8a94") + legs(150, 142, 13, 28, b, "#22222c") + P("M118 92Q150 82 182 92L186 146H114Z", r) + P("M120 98L180 142M180 98L120 142", w=11) + P("M120 98L180 142M180 98L120 142", w=5, color="#fbf6ea") + C(150, 120, 7, g, 3.5) \
        + E(116, 94, 13, 7, g) + E(184, 94, 13, 7, g) + arm("M184 100Q206 112 204 132", r) + C(204, 136, 8, "#fbf6ea") + P("M204 164V52", w=10) + P("M204 164V84", w=5, color=WOOD) + P("M204 84V56", w=4, color=STEEL) + arm("M116 100Q96 116 102 136", r) + C(103, 140, 8, "#fbf6ea") \
        + E(150, 68, 27, 24, SKIN) + eyes(150, 66, 12, 9, (0, 0), tilt=5) + P("M132 82Q141 76 150 81Q159 76 168 82Q159 88 150 84Q141 88 132 82Z", "#3a2620", 3) + C(129, 76, 5, "#ef8f80", 0) + C(171, 76, 5, "#ef8f80", 0) \
        + P("M126 54Q122 10 150 8Q178 10 174 54Q150 46 126 54Z", "#22222c") + P("M126 52Q150 44 174 52", w=6, color=g) + P("M150 8Q152 -6 166 -2Q164 10 152 12Z", r, 3) + shine("M136 40Q134 24 142 18") + P("M212 178l14 -4M84 176l-12 -4", w=3)


@art("spinning_top")
def spinning_top():
    r, y, b = "#d8483e", "#f6c945", "#4a86c5"
    swirl = "".join(P(d, w=4, color="#ffffff").replace("/>", ' opacity="0.7"/>') for d in ("M52 118Q66 160 128 172", "M40 96Q44 128 58 146", "M248 118Q234 160 172 172", "M260 96Q256 128 242 146"))
    return attic("#7f8fb0", "#4f5a80", seed=43) + shadow(150, 182, 34) + swirl + G(P("M150 30V8", w=11) + P("M150 30V10", w=5, color=y) + C(150, 8, 7, r, 3.5) \
        + P("M88 74Q90 34 150 32Q210 34 212 74Q208 120 150 178Q92 120 88 74Z", r) + P("M88 74Q150 98 212 74Q212 92 202 108Q150 130 98 108Q88 92 88 74Z", y) + P("M112 128Q150 142 188 128L170 154Q150 160 130 154Z", b, 3.5) + P("M96 60Q150 80 204 60", w=3.5) \
        + eyes(150, 88, 21, 14, (-5, 3)) + P("M138 112Q150 122 162 112Q150 108 138 112Z", "#7a2f2f", 3) + shine("M112 58Q118 46 134 42"), (0, 0), 9) + P("M74 62q-14 -4 -16 -16M226 58q14 -6 14 -18", w=4) + "".join(P("M%d %dl3 -8 3 8 8 3 -8 3 -3 8 -3 -8 -8 -3z" % q, "#fff3b0", 2) for q in ((62, 30), (232, 24), (244, 74)))


@art("framed_portrait")
def framed_portrait():
    g, d = "#d9a83c", "#a87820"
    curls = "".join(C(x, y, 9, g, 3.5) for x, y in ((88, 22), (212, 22), (88, 178), (212, 178))) + "".join(C(x, y, 6, d, 3) for x, y in ((150, 14), (150, 186), (80, 100), (220, 100)))
    return attic(moon=False, seed=47) + P("M150 -4V14", w=3) + R(80, 14, 140, 172, g, 8) + R(94, 28, 112, 144, "#4f6b5a", 4) + curls + P("M100 168Q104 128 150 126Q196 128 200 168V170H100Z", "#2c2b3d") + P("M126 130L150 152L174 130L162 124H138Z", "#fbf6ea", 3.5) + P("M150 146l-14 -8v16zM150 146l14 -8v16z", "#8a2f3f", 3) \
        + P("M118 84Q116 50 150 48Q184 50 182 84Q180 122 150 126Q120 122 118 84Z", SKIN) + P("M118 80Q112 48 138 42Q176 34 184 78Q172 58 150 60Q126 60 118 80Z", "#d9d4cc") + eyes(150, 82, 14, 10, (4, 0), lid=SKIN2, tilt=3) + P("M150 90Q143 100 152 102", w=3.5) \
        + P("M128 108Q138 100 150 105Q162 100 172 108Q160 116 150 111Q140 116 128 108Z", "#d9d4cc", 3) + C(166, 83, 14, "none", 3.5) + P("M179 88Q190 110 182 134", w=2.5) + P("M96 60L120 34M96 78L110 62", w=4, color="#ffffff").replace("/>", ' opacity="0.35"/>') + R(128, 172, 44, 11, "#fbe3a0", 2, 3)


@art("rag_doll")
def rag_doll():
    s, h, r = "#f3d9b8", "#c8603a", "#7a9fd0"
    braid = lambda x, k: "".join(C(x + k * 3 * (i % 2), 92 + i * 15, 9 - i, h, 3.5) for i in range(4)) + C(x, 150, 5, "#e8476a", 3)
    stitches = lambda pts: "".join(P("M%d %dl6 -5M%d %dl6 5" % (x, y, x, y - 5), w=2.2) for x, y in pts)
    return attic("#b48fa8", "#7a5f80", seed=53) + shadow(150, 182, 60) + P("M132 160L124 180M168 160L176 180", w=17) + P("M132 160L124 178M168 160L176 178", w=10, color=s) + E(118, 183, 12, 6, "#4a3a55") + E(182, 183, 12, 6, "#4a3a55") \
        + P("M122 110Q150 100 178 110L196 164Q150 176 104 164Z", r) + "".join(C(x, y, 4, "#fbf6ea", 0) for x, y in ((130, 128), (152, 122), (172, 132), (122, 148), (146, 144), (168, 154), (186, 156))) + R(140, 140, 24, 22, "#f2c53a", 2, 3, 8) + stitches(((138, 150), (160, 162))) \
        + arm("M124 114Q98 120 88 142", s) + arm("M176 114Q206 112 214 88", s) + C(86, 146, 8, s) + C(216, 84, 8, s) + braid(98, -1) + braid(202, 1) + P("M104 72Q104 26 150 24Q196 26 196 72Q194 112 150 114Q106 112 104 72Z", s) \
        + P("M100 72Q98 18 150 16Q202 18 200 72Q188 46 150 46Q112 46 100 72ZM112 58L124 44M136 54L142 42M164 54L158 42M188 58L176 44", h, 3.5) \
        + (eyes(150, 76, 21, 13, (1, -3)) if HAUNTED else C(129, 76, 13, "#2f4f8a", 3.5) + C(125, 73, 2.6, "#dfe8fb", 0) + C(133, 73, 2.6, "#dfe8fb", 0) + C(125, 80, 2.6, "#dfe8fb", 0) + C(133, 80, 2.6, "#dfe8fb", 0) + P("M162 68L182 86M182 68L162 86", w=5) + P("M172 88q4 14 -2 22", w=2.5)) \
        + E(114, 92, 8, 5, "#ef8f80", 0) + E(186, 94, 8, 5, "#ef8f80", 0) + P("M136 98Q150 108 164 98", w=3.5) + stitches(((140, 104), (154, 104)))


def sock(color, stripe):
    return P("M112 20H176V104Q178 118 206 126Q238 136 230 160Q222 180 184 176Q130 172 116 142Q110 128 112 20Z", color) + P("M112 20H176V40H112Z", stripe) + P("M113 62H176M113 84H176", w=9, color=stripe) + P("M206 126Q238 136 230 160Q222 178 200 177Q192 150 206 126Z", stripe, 3.5) + P("M118 146Q126 126 146 128Q152 150 138 164Z", stripe, 3.5)


@art("orphan_sock")
def orphan_sock():
    return attic("#9fb0a0", "#64786c", seed=59) + shadow(170, 184, 66) + P("M-5 18Q150 30 305 14", w=4) + sock("#e88a4a", "#fbf0d8") + R(136, 4, 12, 28, WOOD, 3, 3.5) + eyes(144, 72, 16, 12, (4, 3)) + P("M126 56L138 60M162 56L150 60", w=4.5) + P("M132 100Q144 92 156 100", w=4.5) \
        + P("M166 88q6 9 0 13q-6 -4 0 -13Z", "#8fd4ee", 3) + P("M188 148l10 -8M190 158l12 -4", w=3) + P("M52 80Q44 62 58 58Q66 58 64 68Q62 74 58 78M58 88v2", w=5, color="#fbf0d8") + P("M238 90Q230 72 244 68Q252 68 250 78Q248 84 244 88M244 98v2", w=5, color="#fbf0d8")


@art("baby_sock")
def baby_sock():
    return attic("#b8b0d0", "#7a74a0", seed=61) + shadow(156, 178, 46) + G(sock("#9fd0e8", "#ffffff"), (62, 62), 0, (0, 0), 0.62) + eyes(152, 110, 11, 9, (2, 2)) + P("M144 130Q152 136 160 130", w=4) + C(176, 72, 8, "#e8476a", 3.5) + P("M176 72Q160 60 160 74Q162 82 176 72Q192 60 192 74Q190 82 176 72Z", "#e8476a", 3) + P("M84 70l-8 -8M80 92h-12M222 70l8 -8", w=3.5)


@art("hungry_moth")
def hungry_moth():
    w, d = "#d9c49a", "#a98a5a"
    wing = P("M0 0Q40 -62 92 -50Q104 -10 60 8Q92 30 66 62Q22 60 0 18Z", w) + C(62, -24, 12, d, 3.5) + C(62, -24, 5, INK, 0) + C(50, 34, 8, d, 3.5) + P("M12 -8Q34 -28 50 -44M14 10Q34 20 44 50", w=2.5)
    return attic("#7a86a8", "#4a5478", seed=67) + P("M40 176Q92 150 150 168Q210 150 262 176V205H40Z", "#b84a5a") + C(118, 176, 9, "#5b3a4a", 3) + C(196, 172, 7, "#5b3a4a", 3) + P("M60 186H240", w=3, color="#8f3040") + G(wing, (158, 92), -6, (0, 0)) + '<g transform="translate(142 92) scale(-1 1) rotate(-6)">%s</g>' % wing \
        + P("M132 78Q132 140 150 152Q168 140 168 78Z", d) + P("M134 104H166M136 118H164M140 132H160", w=3) + C(150, 72, 25, w) + P("M138 50Q124 28 108 28M162 50Q176 28 192 28", w=4.5) + P("M126 32l-4 -8M116 28l-2 -8M174 32l4 -8M184 28l2 -8", w=3) + eyes(150, 70, 13, 11, (0, 4)) + P("M138 88Q150 98 162 88Q150 84 138 88Z", "#7a2f2f", 3) \
        + P("M168 116Q188 122 196 140", w=5) + P("M132 116Q112 122 104 140", w=5) + P("M200 130V158M194 130V140Q200 146 206 140V130", w=3.5, color=STEEL) + P("M96 128L108 158", w=4, color=STEEL)


@art("old_trunk")
def old_trunk():
    c, d, g = "#8a5a3a", "#6a4028", "#d9a83c"
    return attic(seed=71) + shadow(150, 182, 88) + P("M66 96Q66 42 150 40Q234 42 234 96Z", c) + R(66, 108, 168, 70, c, 4) + P("M66 96H234L228 112H72Z", "#1c1016") + P("M98 48V96M202 48V96M98 108V178M202 108V178", w=16) + P("M98 48V96M202 48V96M98 108V178M202 108V178", w=9, color=d) + R(62, 90, 176, 12, g, 3) + R(62, 106, 176, 10, g, 3) \
        + eyes(150, 70, 22, 14, (0, 4), lid=d) + R(136, 112, 28, 30, g, 5) + C(150, 122, 5, INK, 0) + P("M150 124V134", w=5) + "".join(C(x, y, 4, g, 2.5) for x, y in ((76, 170), (224, 170), (76, 124), (224, 124))) + P("M112 158Q150 168 188 158", w=4.5) \
        + P("M206 106Q224 116 220 136L208 132L204 142Q196 120 192 108Z", "#e8476a", 3.5) + R(110, 146, 26, 16, "#f6ead2", 2, 2.5, -8) + R(168, 146, 22, 16, "#8fd0ee", 2, 2.5, 7)


@art("broken_cuckoo")
def broken_cuckoo():
    w, d, b = "#9a6238", "#6b4024", "#5aa0d0"
    return attic("#a8925a", "#6e5c3c", seed=73) + P("M118 132V168M176 132V156", w=4) + P("M112 164h12l4 18h-20zM170 152h12l4 18h-20z", d, 3.5) + P("M70 78L140 14L210 78Z", d) + P("M84 78H196V136H84Z", w) + C(120, 104, 24, "#fbf0d8") + P("M120 104V88M120 104L132 110", w=4) + "".join(C(120 + 18 * math.cos(k * 1.571), 104 + 18 * math.sin(k * 1.571), 2.2, INK, 0) for k in range(4)) \
        + P("M128 40Q140 30 152 40V60H128Z", "#1c1016") + P("M150 50l12 -7 -1 12 12 2 -9 8 10 7 -12 3 3 11 -11 -5 -5 10", w=4.5, color="#c9d3da") + P("M150 50l12 -7 -1 12 12 2 -9 8 10 7 -12 3 3 11 -11 -5 -5 10", w=1.8) \
        + E(208, 104, 34, 27, b) + P("M182 116Q164 132 154 126Q166 110 180 104Z", "#3f7aa8", 3.5) + P("M198 128Q184 116 190 104Q208 100 214 118Z", "#3f7aa8", 3.5) + C(222, 72, 25, b) + P("M216 48Q210 32 222 30M224 47Q226 30 238 32", w=4.5) + eyes(224, 68, 12, 10, (2, -3)) + P("M240 76L276 66L244 92Z", "#f2a53a") + P("M242 82L262 78", w=3) \
        + P("M262 48l12 -10M272 58l16 -4M250 38l4 -14", w=4, color="#ffe04a") + P("M200 130l-4 14M214 130l2 14", w=4, color="#f2a53a")


@art("domino_box")
def domino_box():
    def tile(x, y, a, up, down, face=False):
        pips = lambda n, cy: "".join(C(px, py, 3.2, INK, 0) for px, py in ({1: ((0, cy),), 2: ((-7, cy - 6), (7, cy + 6)), 3: ((-8, cy - 7), (0, cy), (8, cy + 7)), 4: ((-7, cy - 7), (7, cy - 7), (-7, cy + 7), (7, cy + 7)), 5: ((-8, cy - 7), (8, cy - 7), (0, cy), (-8, cy + 7), (8, cy + 7))}[n]))
        return G(R(-17, -32, 34, 64, "#fbf6ea", 6) + P("M-12 0H12", w=3) + pips(down, 16) + (eyes(0, -14, 8, 7, (1, 1)) if face else pips(up, -16)), (x, y), a, (0, 0))
    return attic("#c0a070", "#80664a", seed=79) + shadow(150, 184, 84) + tile(104, 70, -14, 3, 2) + tile(142, 52, -3, 5, 4, True) + tile(182, 58, 8, 2, 3) + tile(216, 80, 20, 4, 1) + P("M70 104H230L222 178H78Z", "#3f7a6a") + P("M64 96H236V114H64Z", "#2f5f52") + R(96, 126, 108, 38, "#fbf0d8", 5) \
        + eyes(150, 138, 17, 11, (0, 2), tilt=4) + P("M132 156Q150 164 168 152", w=4.5) + tile(46, 164, 74, 2, 5) + tile(262, 164, -66, 1, 3) + P("M78 178L90 114M222 178L210 114", w=3)


@art("one_eyed_teddy")
def one_eyed_teddy():
    f, d, m = "#b98350", "#8f6038", "#ecd0a4"
    return attic("#a88f9c", "#6a5668", seed=83) + shadow(150, 184, 70) + E(116, 168, 22, 15, f, W, -20) + E(184, 168, 22, 15, f, W, 20) + E(112, 170, 10, 8, m, 3, -20) + E(188, 170, 10, 8, m, 3, 20) + E(150, 142, 42, 36, f) + E(150, 146, 25, 24, m, 3.5) + P("M150 124V166M144 132h12M144 144h12M144 156h12", w=2.8) \
        + P("M112 128Q86 132 80 154M188 128Q216 122 222 98", w=23) + P("M112 128Q86 132 80 154M188 128Q216 122 222 98", w=14, color=f) + C(112, 40, 17, f) + C(188, 40, 17, f) + C(112, 40, 8, m, 3) + C(188, 40, 8, m, 3) + E(150, 76, 49, 43, f) + E(150, 94, 23, 17, m, 3.5) + P("M142 86H158L150 95Z", INK, 3) + P("M150 95V102M138 102Q150 112 162 102", w=3.5) \
        + (eyes(150, 72, 22, 13, (0, 1)) if HAUNTED else C(128, 72, 12, "#1c1016", 3.5) + C(124, 68, 3.5, "#fff", 0) + E(172, 72, 14, 11, d, 3.5) + P("M162 66L182 78M182 66L162 78", w=3.5) + P("M176 82q8 14 2 26", w=3)) \
        + G(P("M0 0Q-14 -14 -22 -4Q-22 10 0 0Q14 -14 22 -4Q22 10 0 0Z", "#c8372f", 3.5) + C(0, 0, 5, "#8f221d", 3), (150, 120), 0, (0, 0)) + R(170, 44, 20, 18, "#7a9fd0", 2, 3, 12) + P("M166 50l6 2M190 52l-5 4M180 40l0 6", w=2.4)


def cinema(top="#7a3648", bottom="#3c1a2c", ground="#54283a", seed=4, beam="#ffe9b0"):
    """La salle des souvenirs : deux rideaux rouges, un faisceau de projecteur et sa poussière."""
    rnd = random.Random(seed)
    out = scene(top, bottom, ground, "none")
    out += '<path d="M150 -10L20 150H280Z" fill="%s" opacity="0.2"/><path d="M150 -10L70 150H230Z" fill="%s" opacity="0.18"/>' % (beam, beam)
    for s in (0, 1):
        flip = lambda x: 300 - x if s else x
        out += P("M%d -5H%dQ%d 60 %d 152H%dZ" % (flip(-5), flip(58), flip(50), flip(26), flip(-5)), "#a32b38", 4)
        for x0, x1 in ((14, 4), (30, 12), (45, 20)):
            out += P("M%d -5Q%d 70 %d 150" % (flip(x0), flip(x0), flip(x1)), w=3, color="#6e1824")
    out += P("M-5 -5H305V10Q280 24 255 10Q230 24 205 10Q180 24 150 10Q120 24 95 10Q70 24 45 10Q20 24 -5 10Z", "#c23a44", 4)
    return out + "".join('<circle cx="%d" cy="%d" r="%.1f" fill="#ffe9b8" opacity="0.6"/>' % (rnd.uniform(60, 240), rnd.uniform(25, 150), rnd.uniform(1, 2.3)) for _ in range(16))


@art("rocking_horse")
def rocking_horse():
    f, d, m = "#f0dcc0", "#c9a884", "#7a4a34"
    return cinema(seed=11) + shadow(150, 188, 84) + P("M62 168Q150 206 238 168", w=15) + P("M62 168Q150 206 238 168", w=7, color="#c8372f") + P("M112 132L98 178M186 132L202 178", w=20) + P("M112 132L98 178M186 132L202 178", w=11, color=f) \
        + P("M66 96Q48 118 60 146Q72 136 74 112", m) + P("M76 104Q82 84 118 88L172 92Q196 96 196 122Q194 146 164 144H106Q72 142 76 104Z", f) + P("M160 98Q168 52 192 40L200 24L210 40Q240 56 246 84Q244 98 226 94L208 86Q204 110 190 122Z", f) + P("M196 34Q168 42 160 92Q150 74 158 54Q170 30 196 34Z", m) \
        + P("M112 86Q134 80 154 90L150 122H114Z", "#3f7f86") + P("M112 122H152", w=5, color="#e6b75a") + E(236, 84, 4, 5, INK, 0) + eyes(206, 60, 11, 9, (1, 1)) + P("M222 94Q232 98 240 92", w=3) + P("M204 78Q222 70 244 78M206 82L160 104", w=3.5, color="#c8372f") + C(92, 112, 7, "#e6b75a", 3) + C(100, 128, 5, d, 0) + C(176, 126, 6, d, 0)


@art("picture_book")
def picture_book():
    page, line = "#fff4da", "#b79a78"
    out = cinema(seed=12) + shadow(150, 184, 92) + P("M46 60Q100 44 150 64Q200 44 254 60V170Q200 156 150 176Q100 156 46 170Z", "#3a6f8f") + P("M56 52Q104 38 150 58V166Q104 146 56 160Z", page) + P("M244 52Q196 38 150 58V166Q196 146 244 160Z", page) + P("M150 58V166", w=3.5)
    out += P("M66 122l18 -26 14 16 12 -20 22 32", "#9cc58a", 3) + C(82, 78, 8, "#f5c14a", 3) + P("M66 134H132M66 144H120", w=2.6, color=line) + P("M170 128V106l14 -12 14 12v22z", "#e89a7a", 3) + E(216, 116, 7, 10, "#7fae6c", 3) + P("M216 126v6M170 138H234M170 148H222", w=2.6, color=line)
    return out + eyes(150, 84, 27, 13, (0, 2)) + P("M120 106Q150 132 180 106Q150 118 120 106Z", "#8f2a34", 3.5) + P("M150 112q-3 24 10 34l8 -8 -2 -24z", "#d8434a", 3.5) + P("M96 40q-6 -14 6 -18M206 40q8 -12 -2 -20", w=3, color="#ffe9b8")


@art("magic_lantern")
def magic_lantern():
    b, d, g = "#c98a3a", "#8a5a26", "#5a6a78"
    return cinema(seed=13, beam="#bfe6ff") + '<path d="M206 104L304 50V176Z" fill="#fff2b8" opacity="0.75"/>' + P("M262 92q10 -16 20 0q-2 20 -10 26q-8 -6 -10 -26M272 118v18M272 124l-10 8M272 124l10 8", w=4.5, color="#7a5a6a") + shadow(140, 184, 72) \
        + P("M96 160L84 184M180 160L192 184M138 160V186", w=9) + R(76, 70, 112, 92, b, 8) + R(84, 78, 96, 76, d, 5, 3) + P("M112 70V48H102L132 22L162 48H152V70Z", g) + P("M118 56h28M118 63h28", w=3) + P("M124 18q-8 -10 2 -16q10 -4 6 -12", w=4, color="#d8d0d8") \
        + R(184, 88, 18, 40, g, 3) + E(206, 108, 9, 24, "#fff6cc") + eyes(130, 104, 19, 15, (3, 1)) + P("M108 134Q130 148 152 134", w=4.5) + C(92, 86, 3, "#f5d06a", 2) + C(172, 86, 3, "#f5d06a", 2) + C(92, 146, 3, "#f5d06a", 2) + C(172, 146, 3, "#f5d06a", 2)


@art("music_box")
def music_box():
    b, d, p, k = "#6f9fb0", "#4a7484", "#f2a9b8", "#fbe0cc"
    return cinema("#8a4a62", "#45223a", seed=14) + shadow(150, 188, 84) + P("M84 132L94 40H206L216 132Z", d) + P("M96 124L104 50H196L204 124Z", "#cfe4ec", 3.5) + P("M112 112L118 62M128 116L132 84", w=4, color="#ffffff") + R(76, 130, 148, 52, b, 6) + P("M76 146H224", w=3) + C(150, 164, 10, "#e6b75a", 3.5) + P("M150 161v7", w=3) + P("M224 158h16v-12h10", w=6) + C(252, 145, 6, "#e6b75a", 3.5) \
        + P("M150 130V112", w=6) + P("M150 130V112", w=2.5, color=k) + P("M114 112Q150 84 186 112Q168 124 150 116Q132 124 114 112Z", p) + P("M140 98L142 76H158L160 98Z", p) + P("M142 80Q118 70 126 44Q132 34 146 30M158 80Q182 70 174 44Q168 34 154 30", w=8) + P("M142 80Q118 70 126 44Q132 34 146 30M158 80Q182 70 174 44Q168 34 154 30", w=3.5, color=k) + C(150, 58, 17, k) + P("M133 54Q136 36 150 38Q164 36 167 54Q150 44 133 54Z", "#6a3a2c", 3.5) + C(150, 34, 7, "#6a3a2c", 3.5) \
        + (eyes(150, 60, 7, 5) if HAUNTED else P("M139 60q4 4 8 0M153 60q4 4 8 0", w=3) + P("M147 68h6", w=3, color="#c8455a")) + P("M184 28h10l-10 12h10M200 14h8l-8 10h8", w=3, color="#ffe9b8")


@art("birthday_candle")
def birthday_candle():
    return cinema("#8a3f5a", "#4a1f38", seed=15) + shadow(150, 188, 66) + P("M92 188V166Q150 150 208 166V188Z", "#f7dfe2") + P("M92 168Q104 184 118 170Q134 186 150 170Q166 186 182 170Q196 184 208 168Q150 150 92 168Z", "#f08a9c", 3.5) + R(124, 62, 52, 104, "#fff1cf", 7) + "".join(P("M124 %dL176 %dV%dL124 %dZ" % (y, y - 18, y - 6, y + 12), c, 2.5) for y, c in ((86, "#5fa8c8"), (152, "#5fa8c8"))) + P("M124 70Q128 84 134 72Q142 90 150 72Q160 84 176 70V60H124Z", "#fffaf0", 3.5) + P("M150 60V48", w=4.5) \
        + P("M150 6Q176 32 164 46Q150 58 136 46Q126 32 150 6Z", "#f7a531") + P("M150 24Q162 38 156 46Q150 50 144 46Q138 38 150 24Z", "#fff1a8", 2.5) + eyes(150, 106, 12, 10, (0, 1)) + P("M136 126Q150 142 164 126Z", "#a02a3a", 3.5) + P("M124 118L96 96M176 118L206 92", w=6) + P("M92 100L78 84L100 82Z", "#f5c14a", 3) + P("M82 40l6 8M226 56l-8 6M222 30l-2 10M74 66l10 2", w=4.5, color="#f5c14a")


@art("worn_cuddly")
def worn_cuddly():
    f, d, i = "#b9b4c8", "#8f88a4", "#e8b8bc"
    return cinema(seed=16) + shadow(150, 186, 70) + P("M126 52Q92 40 80 82Q74 112 90 116Q104 112 104 84Q108 68 130 66Z", f) + P("M174 52Q196 12 214 22Q226 40 196 74Z", f) + P("M112 60Q96 64 92 92", w=4, color=i) + P("M192 60Q206 46 208 32", w=4, color=i) + P("M112 118Q92 160 104 184H196Q208 160 188 118Z", f) + P("M108 184l8 -10 10 10 10 -10 12 10 12 -10 10 10 10 -10 12 10", d, 3) + P("M112 126Q88 138 86 158M188 126Q212 138 214 158", w=19) + P("M112 126Q88 138 86 158M188 126Q212 138 214 158", w=11, color=f) + E(150, 88, 46, 40, f) \
        + (eyes(150, 84, 19, 11) if HAUNTED else C(130, 84, 9, INK, 0) + C(127, 81, 3, "#fff", 0) + P("M160 76l18 16M178 76l-18 16", w=4)) + P("M145 97h10l-5 6z", "#c8687a", 3) + P("M138 110Q150 104 162 110", w=3.5) + R(122, 140, 24, 22, "#d8a05a", 3, 3, -8) + P("M118 144l6 2M144 138l6 -2M122 162l-2 5M146 160l4 4", w=2.6) + P("M176 146q8 8 2 18M182 150l-8 4M182 158l-8 2", w=2.6) + P("M168 120q14 4 12 14q-6 8 -10 -2", "#fff8ea", 2.6)


@art("photo_camera")
def photo_camera():
    b, g = "#4a3a44", "#c9b48c"
    return cinema(seed=17, beam="#e6f2ff") + "".join('<path d="M232 44L%d %dL%d %dZ" fill="#fff" opacity="0.5"/>' % (232 + 80 * math.cos(a), 44 + 80 * math.sin(a), 232 + 80 * math.cos(a + 0.28), 44 + 80 * math.sin(a + 0.28)) for a in [k * math.tau / 9 for k in range(9)]) + shadow(150, 188, 74) + P("M120 146L92 188M180 146L208 188M150 146V190", w=9) + P("M96 58H204L212 146H88Z", b) + P("M92 116L88 146H212L208 116Z", g) + P("M100 70H200M98 82H202", w=3, color="#705a66") + R(136, 40, 28, 20, b, 4) + R(206, 58, 12, 34, g, 3) + P("M210 26h44v36h-44z", "#dfe6ee") + C(232, 44, 11, "#fffbe0", 3) \
        + C(150, 100, 36, "#8a7a86") + C(150, 100, 27, "#20303e") + (eyes(150, 98, 11, 9) if HAUNTED else C(150, 100, 17, "#fffdf2", 3) + C(153, 101, 9, "#4f8fae", 0) + C(153, 101, 4.5, INK, 0) + C(147, 94, 4, "#fff", 0)) + P("M124 134Q150 146 176 134", w=4.5) + R(56, 130, 44, 50, "#fffaf0", 2, 3.5, -14) + R(62, 135, 32, 30, "#5a4a58", 1, 2.5, -14)


@art("puppet")
def puppet():
    k, r, b = "#f0cfa0", "#c8372f", "#3f6fa8"
    return cinema(seed=18) + P("M86 16L214 28M94 30L206 14", w=11) + P("M86 16L214 28M94 30L206 14", w=5, color="#a8703a") + P("M92 18L84 112M208 26L220 74M150 22V48M112 24L128 170M188 24L176 160", w=2, color="#f5ead0") + shadow(150, 190, 60) \
        + P("M134 138L126 166L118 184M164 138L176 160L190 178", w=15) + P("M134 138L126 166L118 184M164 138L176 160L190 178", w=8, color=k) + P("M118 100L98 120L84 112M182 100L206 96L220 74", w=14) + P("M118 100L98 120L84 112M182 100L206 96L220 74", w=7, color=k) + "".join(C(x, y, 5, "#a8703a", 2.6) for x, y in ((98, 120), (206, 96), (126, 166), (176, 160))) \
        + P("M116 96H184L176 144H124Z", r) + P("M150 96V144", w=3) + C(150, 112, 4, "#f5c14a", 2.4) + C(150, 128, 4, "#f5c14a", 2.4) + P("M108 184h22M180 180l20 -4", w=9) + E(150, 72, 34, 28, k) + P("M116 62Q150 22 184 62L196 46Q150 8 116 62Z", b) + C(196, 46, 6, "#f5c14a", 3) + eyes(150, 68, 13, 9, (1, 1)) + P("M150 78h22", w=9) + P("M150 78h22", w=3.5, color=k) + P("M134 88V98M166 88V98M134 90H166", w=3) + C(126, 80, 5, "#e88a7a", 0)


@art("kite")
def kite():
    return cinema("#5a5a86", "#2f2a4a", seed=19, beam="#cfe0ff") + P("M150 18L212 80L150 164L88 80Z", "#f2c14a", 5) + P("M150 18L212 80H150Z", "#e2574c", 3.5) + P("M88 80H150V164Z", "#4a90b0", 3.5) + P("M150 18V164M88 80H212", w=3.5) + eyes(150, 74, 20, 14, (2, 2)) + P("M130 104Q150 122 170 104", w=5) \
        + P("M150 164Q180 172 164 184Q140 196 176 198", w=3.5) + "".join(G(P("M0 0L-13 -8V8ZM0 0L13 -8V8Z", c, 3), (x, y), r, (0, 0)) for x, y, r, c in ((166, 172, 20, "#e2574c"), (152, 188, -20, "#7fbf8a"))) + P("M88 80Q60 110 34 196", w=2.4, color="#f5ead0") + P("M232 40q14 -8 26 2M224 116q18 -6 32 4M52 48q12 -8 24 0", w=4, color="#ffffff").replace("/>", ' opacity="0.6"/>') + P("M176 118l16 6 -4 12", w=2.6) + R(170, 106, 20, 14, "#f7efd8", 2, 2.6, 24)


@art("record_player")
def record_player():
    b, d, g = "#8a4a30", "#5e2e1e", "#e0b04a"
    return cinema(seed=20) + shadow(150, 188, 92) + P("M176 122Q196 96 190 72", w=13) + P("M176 122Q196 96 190 72", w=6, color=g) + P("M194 84Q150 78 132 26Q186 -2 238 24Q232 72 194 84Z", g) + E(185, 24, 53, 17, "#8f6a22", W, -1) + P("M160 34L184 76M185 40L190 78M212 34L198 76", w=3, color="#a87a24") + R(64, 130, 172, 50, b, 6) + R(74, 140, 152, 30, d, 4, 3) + E(130, 126, 62, 17, "#1d1820") + E(130, 126, 44, 11, "#1d1820", 2) + E(130, 126, 24, 7, "#d2483e", 3) + C(130, 126, 2.5, "#fff", 0) \
        + P("M206 128L172 118L156 124", w=7) + P("M206 128L172 118L156 124", w=3, color="#d8d8e0") + eyes(116, 152, 15, 10, (1, -1), "#6e3a26") + P("M142 160Q156 166 168 158", w=4) + C(212, 155, 7, g, 3) + P("M70 60q0 -18 16 -22v20M86 38v26M104 88q0 -12 12 -14v16", w=4, color="#ffe9b8") + E(80, 64, 7, 5, "#ffe9b8", 0, -20) + E(98, 92, 6, 4.5, "#ffe9b8", 0, -20)


def blank(seed=21):
    """Le vide blanc : rien, une ombre par terre et quelques poussières."""
    rnd = random.Random(seed)
    out = scene("#dde2ea", "#c3cad6", "#d2d8e1", "none")
    return out + "".join('<circle cx="%d" cy="%d" r="%.1f" fill="#b9c0cc" opacity="0.6"/>' % (rnd.uniform(10, 290), rnd.uniform(10, 150), rnd.uniform(1, 2.6)) for _ in range(18))


# --- Les souvenirs projetés au mur de la zone 6 (320 × 210) ------------------------------
# Du vieux film : peu de couleurs, des silhouettes, jamais un visage. Personne n'explique.

# --- Portraits et animaux, dessinés d'après de vraies proportions --------------------

PALE, LINEN, WHITE_HAIR = "#efd2b0", "#ece2cc", "#e6e0d2"


def soft(x, y, rx, ry, o=0.35, color="#000000"):
    """Une ombre sans bord : le graveur en fait des hachures plus serrées."""
    k = "s%x" % (abs(hash_of((x, y, rx, ry, o, color))) % 10 ** 9)
    return '<defs><radialGradient id="%s" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="%s" stop-opacity="%s"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient></defs><ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="url(#%s)"/>' % (k, color, o, color, x, y, rx, ry, k)


def hash_of(values):
    out = 7
    for c in repr(values):
        out = (out * 31 + ord(c)) % (2 ** 31)
    return out


def inside(path, content):
    """`content`, sans rien qui dépasse de `path`."""
    k = "c%d" % hash_of(path)
    return '<defs><clipPath id="%s"><path d="%s"/></clipPath></defs><g clip-path="url(#%s)">%s</g>' % (k, path, k, content)


def fine(*paths, w=1.1, color=INK):
    return "".join(P(d, w=w, color=color) for d in paths)


def mirror(content):
    return '<g transform="scale(-1 1)">%s</g>' % content


MOUTHS = {
    "flat": lambda: fine("M-13 31Q-6 28.5 0 30.4Q6 28.5 14 31", w=1.7) + fine("M-7 36Q0 38.5 8 36", w=0.9),
    "sad": lambda: fine("M-13 34Q-6 28 0 29.4Q7 28 14 35", w=1.8) + fine("M-6 37Q0 39 7 37", w=0.9),
    "smirk": lambda: fine("M-12 32Q0 33 15 26", w=1.8) + fine("M-5 37Q2 39 9 35M16 23Q19 26 17 30", w=0.9),
    "grin": lambda: P("M-17 26Q0 32 18 25Q14 41 0 41Q-13 41 -17 26Z", "#efe6cc", 1.6) + fine("M-15 32Q0 38 16 31", "M-11 28V37M-6 29.5V40M0 30V41M6 29.5V40M11 28V37", w=0.8),
    "fangs": lambda: P("M-19 25Q0 32 20 24Q14 42 0 42Q-14 42 -19 25Z", "#2a1412", 1.6) + "".join(P("M%s %sl2.4 7 2.4 -7Z" % (x, 27.5 - abs(x) * 0.06), "#efe6cc", 0.8) for x in (-15, -9, -3, 4, 10)) + "".join(P("M%s 40l2.2 -6 2.2 6Z" % x, "#efe6cc", 0.8) for x in (-9, -2, 5)),
    "shout": lambda: P("M-13 27Q0 20 14 27Q17 46 0 47Q-16 46 -13 27Z", "#2a1412", 1.7) + P("M-10 27Q0 23 11 27L9 31H-8Z", "#efe6cc", 0.7) + E(1, 42, 8, 3.5, "#9a4a42", 0),
    "none": lambda: "",
}


def head(skin, mouth="flat", look=(1, 0), tilt=0, lid=None, old=False, kid=False, pointy=False, nose=1.0, closed=False):
    """Une tête d'environ 100 de haut, centrée sur les yeux."""
    ear = P("M-29 -8Q-60 -38 -88 -34Q-70 4 -27 16Z", skin, 2.6) + fine("M-34 -2Q-56 -20 -76 -28M-34 6Q-50 -4 -62 -14") + soft(-50, -12, 20, 9, 0.35) if pointy else P("M-29 -8Q-41 -15 -40 2Q-37 18 -27 16Z", skin, 2.4) + fine("M-32 -3Q-38 -6 -36 4Q-33 7 -34 11")
    face = "M-32 -4C-34 -42 -17 -49 0 -49C18 -49 34 -42 32 -4C32 14 25 24 17 32Q9 39 0 39Q-9 39 -17 32C-25 24 -32 14 -32 -4Z" if kid else "M-30 -8C-33 -44 -16 -53 0 -53C17 -53 33 -44 30 -8C31 8 27 24 19 36Q10 47 0 47Q-10 47 -19 36C-27 24 -31 8 -30 -8Z"
    out = ear + mirror(ear) + P(face, skin, 2.8)
    if kid:  # un visage lisse : à peine une ombre sur le côté
        out += inside(face, soft(27, 6, 13, 38, 0.4) + soft(-8, 14, 24, 20, 0.45, "#ffffff"))
    else:
        out += inside(face, soft(22, 8, 17, 42, 0.42) + soft(-19, 22, 10, 17, 0.24) + soft(17, 24, 10, 15, 0.26) + soft(0, -5, 27, 9, 0.24) + soft(-8, -22, 16, 16, 0.4, "#ffffff"))
    if closed:
        out += fine("M-20 -1Q-13 4 -6 0M7 0Q14 4 21 -1", w=2) + fine("M-19 2l-2 3M-14 4l-1 3M-9 3v3M10 3v3M15 4l1 3M20 2l2 3", "M-21 -11Q-13 -15 -6 -11M7 -11Q14 -15 22 -11", w=1.1)
    else:
        out += eyes(0, -1 if kid else -3, 13.5, 10.4 if kid else 8.8, look, lid, tilt)
    if kid:
        out += '<g transform="translate(0 -5) scale(0.82)">%s</g>' % (fine("M-6 17Q-7 22 -2 21Q2 24 6 21Q9 20 7 16", w=1.4) + MOUTHS[mouth]())
        out += "".join(C(x, y, 0.8, "#8a5a40", 0) for x, y in ((-17, 10), (-13, 13), (-20, 14), (15, 11), (19, 13), (12, 14)))
    else:
        bridge = "M-3 -4Q-5 9 -10 16Q-12 23 -4 23Q3 27 9 22Q14 20 10 14" if nose <= 1 else "M-4 -5Q-9 6 -14 15Q-17 27 -4 26Q4 31 13 26Q20 20 12 12"
        out += (P(bridge + "Q5 4 3 -4", skin, 1.5) + soft(6, 14, 8, 12, 0.35) if nose > 1 else fine(bridge, w=1.4)) + E(-6 * nose, 21 * nose, 2.2, 1.3, INK, 0) + E(6 * nose, 21 * nose, 2.2, 1.3, INK, 0)
        out += fine("M-14 18Q-21 25 -19 34M15 18Q22 25 20 33", w=0.9) + MOUTHS[mouth]()
    if old:
        out += fine("M-18 -33Q0 -38 19 -33M-20 -27Q0 -31 21 -27M-15 -39Q0 -43 16 -39", "M-25 -1l-5 -3M-25 2l-5 1M26 -1l4 -3M26 2l4 1", "M-21 9Q-14 13 -7 9M8 9Q15 13 22 9", "M-24 16Q-25 26 -20 33M25 16Q26 26 21 33", w=0.9)
    return out


def bust(coat, shirt=LINEN, skin=PALE, broad=1.0, lapels=True):
    shape = "M%.0f 124C%.0f 86 %.0f 76 -34 67L-14 56H14L34 67C%.0f 76 %.0f 86 %.0f 124Z" % (-94 * broad, -92 * broad, -66 * broad, 66 * broad, 92 * broad, 94 * broad)
    out = P(shape, coat, 3) + inside(shape, soft(58 * broad, 104, 40, 34, 0.45) + soft(-50, 92, 26, 12, 0.25, "#ffffff") + fine("M-60 90Q-52 104 -58 124M-70 98Q-64 110 -68 124M62 92Q54 106 60 124M72 100Q66 112 70 124"))
    neck = "M-14 30V60Q0 74 14 60V30Z"
    out += P(neck, skin, 2.2) + inside(neck, soft(0, 48, 18, 14, 0.6))
    if lapels:
        out += P("M-15 57L0 100L15 57Q0 70 -15 57Z", shirt, 2) + P("M-15 56L0 100L-10 124H-30L-26 92L-38 88L-32 66Z", coat, 2.2) + P("M15 56L0 100L10 124H30L26 92L38 88L32 66Z", coat, 2.2) + C(0, 114, 2.4, "#c9b27a", 1.2)
    return out


def hand(x, y, skin=PALE, rot=0):
    """Un poing fermé, vu de face."""
    return G(P("M-10 -9Q-12 10 -8 14H9Q13 8 11 -9Q8 -13 0 -12Q-8 -13 -10 -9Z", skin, 2.4) + fine("M-10 -3H8M-10 3H9M-10 9H8", w=1.3) + P("M10 -8Q15 0 6 5Q0 6 -1 2Q4 0 6 -6Z", skin, 1.6) + soft(5, 6, 8, 9, 0.3), (x, y), rot, (0, 0))


def raised(coat, prop, x=236, y=112, skin=PALE):
    """L'avant-bras droit levé, qui serre `prop` (dessiné autour du poing)."""
    return P("M196 204Q204 160 %d %dL%d %dQ%d 170 %d 204Z" % (x - 14, y + 22, x + 15, y + 22, x + 26, x + 22), coat, 2.8) + soft(x + 5, y + 64, 14, 34, 0.4) + fine("M%d %dQ%d %d %d %d" % (x - 10, y + 40, x, y + 47, x + 14, y + 38), "M%d %dQ%d %d %d %d" % (x - 14, y + 62, x - 2, y + 70, x + 10, y + 60)) + G(prop, (x, y), 0, (0, 0)) + hand(x, y + 2, skin) + P("M%d %dq15 5 30 0v9q-15 5 -30 0Z" % (x - 15, y + 16), coat, 2.4)


HAIR = {
    "short": lambda c: P("M-32 -6Q-42 -62 2 -62Q43 -61 32 -6Q30 -24 22 -34Q2 -27 -19 -36Q-29 -24 -32 -6Z", c, 2.4) + fine("M-24 -38Q-20 -54 -4 -59M-12 -34Q-8 -48 6 -57M4 -32Q12 -46 20 -51M17 -34Q25 -42 27 -46M-30 -22Q-32 -38 -24 -50", w=1.2),
    "sides": lambda c: P("M-30 -26Q-44 -26 -42 -2Q-37 2 -30 -4ZM30 -26Q44 -26 42 -2Q37 2 30 -4Z", c, 2) + fine("M-39 -4Q-40 -18 -33 -24M39 -4Q40 -18 33 -24M-35 -3Q-36 -14 -31 -20M35 -3Q36 -14 31 -20"),
    "messy": lambda c: P("M-33 0Q-46 -30 -36 -44L-42 -56L-26 -54L-22 -68L-8 -60L6 -72L12 -60L30 -64L30 -52L44 -46Q46 -24 33 0Q32 -18 24 -28L14 -20L6 -32L-6 -20L-14 -32L-24 -22Q-31 -14 -33 0Z", c, 2.4) + fine("M-26 -28Q-28 -44 -20 -56M-10 -28Q-10 -46 -2 -58M8 -36Q12 -50 22 -56M24 -32Q30 -40 34 -46", w=1.2),
    "long": lambda c: P("M-32 -6Q-46 -62 0 -63Q46 -62 32 -6Q42 30 40 66Q30 72 26 58Q34 20 27 -24Q12 -40 -4 -38Q-20 -36 -27 -24Q-34 20 -26 58Q-30 72 -40 66Q-42 30 -32 -6Z", c, 2.4) + fine("M-37 60Q-38 20 -32 -10M-33 62Q-34 26 -29 0M37 60Q38 20 32 -10M33 62Q34 26 29 0M-4 -40Q-14 -58 0 -62M-14 -36Q-26 -48 -24 -52M6 -39Q22 -50 24 -54", w=1.2),
}


def beard(c, long=0):
    d = "M-30 4Q-34 44 -16 %dQ0 %d 16 %dQ34 44 30 4Q25 20 15 24Q0 17 -15 24Q-25 20 -30 4Z" % (56 + long, 68 + long * 1.5, 56 + long)
    return P(d, c, 2.4) + fine(*["M%d %dQ%d %d %.0f %.0f" % (x, 28 + abs(x) * -0.3, x * 1.15, 44 + long * 0.4, x * 0.6, 56 + long * (1.25 - abs(x) / 40)) for x in (-24, -17, -10, -4, 4, 10, 17, 24)], w=1.1) + P("M-9 30Q0 25 10 30Q4 36 -9 30Z", "#4a2420", 1.4)


def moustache(c, big=1.0):
    return G(P("M0 24Q-12 18 -26 33Q-12 37 0 29Q12 37 26 33Q12 18 0 24Z", c, 1.8) + fine("M-3 26Q-12 24 -21 32M3 26Q12 24 21 32M-5 29Q-12 29 -16 33M5 29Q12 29 16 33", w=0.9), at=(0, 26), scale=big)


def flat_cap(c, side=1):
    return G(P("M-35 -20Q-40 -60 0 -62Q40 -60 35 -20Q0 -32 -35 -20Z", c, 2.6) + P("M-34 -22Q0 -34 34 -22Q54 -20 58 -10Q20 -20 -34 -14Z", c, 2.4) + fine("M0 -62Q-3 -44 -2 -28M-18 -57Q-24 -40 -21 -25M18 -57Q24 -40 21 -25") + C(0, -62, 2.6, c, 1.4) + soft(18, -36, 18, 20, 0.4)) if side > 0 else mirror(flat_cap(c))


def top_hat(c, band):
    return P("M-29 -30L-33 -92Q0 -101 33 -92L29 -30Z", c, 2.6) + P("M-30 -44Q0 -35 30 -44L29 -30Q0 -22 -29 -30Z", band, 2) + E(0, -29, 52, 9, c, 2.6) + fine("M-24 -86Q-22 -64 -23 -46M-16 -88Q-14 -66 -15 -44", w=1.2, color="#cfc6b4")


def person(place, *layers, at=(142, 84), k=1.0, front=""):
    """`place` : le fond ; `layers` : buste, tête, cheveux… centrés sur les yeux ; `front` : devant."""
    return place + G("".join(layers), at, 0, (0, 0), k) + front


@art("goblin")
def goblin():
    g, l = "#8fbc62", "#7a5232"
    blade = P("M-5 -12L-7 -62L1 -80L7 -62L5 -12Z", STEEL, 2.4) + fine("M0 -74V-14") + R(-15, -16, 30, 6, "#b08a3e", 2, 2)
    return person(scene("#f7d774", "#f0a24e", "#a8713a"), bust(l, "#5a3a22", g), head(g, "fangs", (2, 1), 3, old=True, pointy=True, nose=1.25), P("M-22 -46Q-8 -70 -14 -78Q2 -70 0 -52Z", "#4a3524", 1.8), front=raised(l, blade, 238, 122, g) + "".join(C(x, 178 + abs(x - 142) * 0.1, 2.6, "#c9b27a", 1.2) for x in (96, 112, 172)))


@art("pan_knight")
def pan_knight():
    mail = "".join(fine("M%d %dq4 5 8 0" % (x, y), w=1.1) for y in range(150, 200, 7) for x in range(62 + (y % 2) * 4, 220, 8))
    pan = P("M-4 -8V-34H4V-8Z", "#3b3438", 2) + C(0, -62, 31, "#6a6462", 3) + C(0, -62, 23, "#8a837e", 1.8) + soft(8, -54, 20, 20, 0.5) + soft(-9, -72, 11, 9, 0.5, "#ffffff")
    pot = P("M-37 -20Q-40 -64 0 -66Q40 -64 37 -20Q0 -30 -37 -20Z", "#a9adac", 2.8) + E(0, -20, 47, 8, "#b9bdbb", 2.4) + soft(18, -40, 17, 24, 0.5) + soft(-16, -48, 9, 12, 0.5, "#ffffff") + P("M-46 -21h-14v-7h14M46 -21h14v-7h-14", "#8a8a88", 2) + C(0, -68, 5, "#8a8a88", 2) + fine("M-34 -10Q-30 30 -16 44M34 -10Q30 30 16 44", w=2)
    return person(scene("#9fd3e6", "#5b9fc4", "#5f8a4a"), bust("#a3a6a4", lapels=False), head(PALE, "flat", (2, -1), 2), pot, front=mail + P("M100 140L186 200H160L88 150Z", "#a8392f", 2.4) + raised("#a3a6a4", pan, 240, 128))


@art("little_mage")
def little_mage():
    b = "#46507e"
    hat = P("M-50 -24Q-20 -40 -14 -58Q-6 -86 26 -98Q18 -84 22 -62Q26 -42 50 -24Q0 -6 -50 -24Z", b, 2.8) + P("M-26 -37Q0 -26 28 -38L31 -28Q0 -14 -31 -28Z", "#a8742f", 2) + soft(14, -50, 16, 26, 0.45) + fine("M-4 -66Q6 -60 18 -64M2 -80Q10 -76 18 -80")
    staff = P("M-4 90L-5 -40Q-16 -52 -13 -66M5 90L4 -40Q16 -50 13 -66", WOOD, 2.6) + R(-4, -40, 8, 130, WOOD, 2, 2.2) + C(0, -62, 15, "#9ec4c0", 2.4) + soft(5, -56, 12, 12, 0.45) + soft(-5, -68, 6, 6, 0.8, "#ffffff")
    stars = "".join(P("M%d %dl2.4 6 6 .8-4.4 4 1 6.2-5-3-5 3 1-6.2-4.4-4 6-.8z" % (x, y), "#d8b45a", 1.2) for x, y in ((92, 164), (112, 184), (182, 168), (76, 188)))
    return person(scene("#3d2f73", "#8156a8", "#4a3570", "stars", 4), bust(b, lapels=False), head(PALE, "none", (3, -1), old=True), beard(WHITE_HAIR, 46), moustache(WHITE_HAIR, 1.1), hat, front=stars + raised(b, staff, 238, 116))


@art("clumsy_archer")
def clumsy_archer():
    g = "#66804a"
    cap = P("M-38 -18Q-44 -52 -8 -62Q30 -66 54 -30Q30 -34 20 -26Q-8 -34 -38 -18Z", g, 2.6) + P("M-38 -18Q-6 -36 34 -24L30 -16Q-6 -26 -36 -9Z", "#4d6338", 2) + P("M-20 -52Q-46 -76 -58 -98Q-24 -92 -8 -60Z", "#a8482f", 2) + fine("M-52 -92Q-32 -74 -14 -56M-44 -84l0 9M-36 -77l0 9M-38 -87l9 2")
    arrow = P("M-72 -34L64 -52", w=4.4) + P("M-72 -34L64 -52", w=1.8, color="#c9a36a") + P("M62 -58L80 -54L64 -46Z", STEEL, 2) + P("M-72 -34l-14 -6 6 8 -4 8z", "#d8c8a8", 1.6)
    bow = P("M4 -96Q44 -10 4 84", w=8) + P("M4 -96Q44 -10 4 84", w=4.4, color=WOOD) + fine("M4 -96L4 84", w=1.4)
    return person(scene("#cfe8a0", "#8fc47a", "#5f8a4a", "dots"), bust(g, "#8a6a42"), head(PALE, "sad", (-1, -3), -3), HAIR["sides"]("#7a5232"), arrow, cap, front=raised(g, bow, 226, 116))


@art("thief")
def thief():
    d = "#4a4858"
    mask = P("M-32 -14Q0 -6 32 -14L31 8Q16 16 4 6Q0 3 -4 6Q-16 16 -31 8Z", "#2c2830", 2) + eyes(0, -2, 13.5, 8.6, (3, 1))
    cap = P("M-34 -14Q-40 -62 0 -64Q40 -62 34 -14Q0 -26 -34 -14Z", d, 2.6) + P("M-35 -22Q0 -34 35 -22L34 -10Q0 -22 -34 -10Z", "#5c596c", 2) + fine(*["M%d -%dv11" % (x, 27 - abs(x) // 5) for x in range(-30, 32, 5)], w=1)
    sack = P("M196 200Q176 130 214 104Q206 92 216 84Q228 92 240 84Q248 94 238 104Q290 130 282 200Z", "#a88a5c", 3) + P("M211 105Q226 112 241 104", w=4, color="#5e4425") + soft(248, 160, 24, 42, 0.45) + fine("M218 112Q204 140 208 180M234 112Q250 140 250 184M226 114V150")
    spoon = R(-2.5, -46, 5, 50, "#c9ccca", 2, 1.8) + E(0, -56, 8, 12, "#c9ccca", 2) + soft(2, -54, 6, 9, 0.45)
    stripes = "".join(P("M%d %dQ142 %d %d %d" % (142 - w, y + 10, y - 4, 142 + w, y + 10), w=6, color="#e4dcc6") for y, w in ((158, 50), (176, 62), (194, 66)))
    return person(scene("#5a6284", "#7d86a6", "#4a4858", "bricks", 3) + C(258, 34, 19, "#f2e6bf", 0), bust(d, lapels=False), head(PALE, "smirk", (3, 1)), mask, cap, at=(136, 84), front=G(stripes, (-6, 0)) + sack + G(raised(d, spoon, 236, 124), (-166, 4)))


@art("trainee_healer")
def trainee_healer():
    w = "#ece6d8"
    cap = P("M-31 -34Q-34 -62 0 -64Q34 -62 31 -34Q0 -44 -31 -34Z", w, 2.4) + P("M-4 -58h8v5h5v7h-5v5h-8v-5h-5v-7h5z", "#a8322d", 1.2)
    syringe = R(-8, -52, 16, 42, "#d6e0de", 2, 2.2) + R(-8, -30, 16, 20, "#86a878", 1, 1.4) + R(-13, -12, 26, 5, "#9a9a98", 2, 1.8) + P("M0 -52V-84", w=2.2) + fine("M-8 -44h7M-8 -38h7M-8 -32h7M-8 -26h7M-8 -20h7")
    cross = P("M-6 84h12v10h10v12h-10v10h-12v-10h-10v-12h10z", "#a8322d", 1.8)
    return person(scene("#f7c6cf", "#ee9aa8", "#c98f7a", "dots"), bust(w, lapels=False), P("M-15 57Q0 74 15 57L22 64Q0 86 -22 64Z", w, 2), head(PALE, "sad", (1, 0), -4), HAIR["short"]("#7a4428"), cap, cross, front=raised(w, syringe, 236, 116) + P("M214 60q-4 7 0 9q4 -2 0 -9z", "#9ec4c0", 1.4))


@art("ice_cream_seller")
def ice_cream_seller():
    v = "#b0707a"
    curls = "".join(C(s * (30 + 5 * math.sin(i * 2)), -22 + i * 11, 9.5, "#5a3524", 2) + fine("M%.0f %dq4 -5 7 1" % (s * 32 - 3, -21 + i * 11), color="#c9a36a") for s in (-1, 1) for i in range(5)) + "".join(C(-24 + i * 12, -42 - 6 * math.sin(i * 0.78), 10, "#5a3524", 2) for i in range(5))
    hat = P("M-27 -46L-31 -72Q0 -82 31 -72L27 -46Q0 -56 -27 -46Z", LINEN, 2.4) + "".join(P("M%d -%dL%d -%d" % (x * 1.12, 74 - abs(x) // 9, x, 51 - abs(x) // 9), w=4, color=v) for x in (-20, -7, 7, 20))
    cone = P("M-14 -34L0 22L14 -34Z", "#c08a4a", 2.4) + fine("M-9 -18L6 -4M-5 -4L10 -20M-12 -30L8 -12M12 -30L-7 -10") + C(-9, -42, 14, "#e9ddc4", 2.2) + C(10, -43, 14, "#c98a86", 2.2) + C(1, -62, 14, "#efe6d2", 2.2) + soft(8, -44, 18, 18, 0.35) + P("M-18 -36q-3 16 2 17q4 -1 3 -13z", "#e9ddc4", 1.6) + C(3, -78, 5, "#a8322d", 1.6)
    apron = P("M-26 70L-20 124H20L26 70Q0 92 -26 70Z", LINEN, 2.2) + fine("M-14 84V124M0 88V124M14 84V124", w=3, color=v)
    return person(scene("#bfe6e0", "#f3c9d0", "#d8a878", "dots"), bust(v, lapels=False), apron, curls, head(PALE, "grin", (2, 0)), "".join(C(-20 + i * 10, -41 - 5 * math.sin(i * 0.78), 8, "#5a3524", 1.8) for i in range(5)), hat, front=raised(v, cone, 238, 128))


@art("playground_boss")
def playground_boss():
    r = "#a5392f"
    crown = P("M-22 -56L-26 -84L-12 -70L0 -90L12 -70L26 -84L22 -56Q0 -64 -22 -56Z", "#c99a3e", 2.2) + soft(10, -66, 12, 12, 0.35)
    marks = soft(-14, 3, 13, 9, 0.5, "#3a1c3c") + G(R(-9, -3, 18, 6, "#e4d2ae", 2, 1.2) + fine("M-3 -3V3M3 -3V3"), (20, 12), 24, (0, 0))
    strings = fine("M130 150Q128 172 130 190M156 150Q158 170 155 188", w=2.4, color=LINEN)
    return person(scene("#f7d774", "#ef9f5a", "#9a8a7a", "bricks", 2), bust(r, "#3a4a5a"), head(PALE, "smirk", (2, 1), 4, kid=True), marks, HAIR["messy"]("#8a5a34"), P("M-34 -22Q-40 -58 0 -60Q40 -58 34 -22Q0 -36 -34 -22Z", "#3a4a5e", 2.4), crown, front=strings + hand(84, 176, PALE, -14) + hand(202, 176, PALE, 14))


@art("grumpy_grandpa")
def grumpy_grandpa():
    v = "#7d6a48"
    cane = R(-4, -40, 8, 130, WOOD, 3, 2.2) + P("M0 -38Q0 -72 -20 -72Q-36 -70 -34 -52", w=11) + P("M0 -38Q0 -72 -20 -72Q-36 -70 -34 -52", w=6.5, color=WOOD)
    brows = P("M-26 -12Q-16 -22 -5 -9Q-14 -12 -26 -12ZM26 -12Q16 -22 5 -9Q14 -12 26 -12Z", WHITE_HAIR, 1.4)
    glasses = C(-13.5, -2, 11, "none", 1.6) + C(13.5, -2, 11, "none", 1.6) + fine("M-3 -4Q0 -7 3 -4M-24 -4L-33 -7M24 -4L33 -7", w=1.6)
    return person(scene("#e9d6a8", "#c9a878", "#8a6a4a", "rays"), bust(v), head(PALE, "sad", (0, 1), 5, old=True, nose=1.2), HAIR["sides"](WHITE_HAIR), glasses, brows, moustache(WHITE_HAIR, 1.15), front=raised(v, cane, 236, 120))


@art("big_brother")
def big_brother():
    b = "#4c5c74"
    arms = "".join('<g transform="translate(142 0) scale(%d 1) translate(-142 0)">%s</g>' % (s, P("M52 204Q44 160 40 122L62 120Q86 140 92 176L88 204Z", PALE, 2.8) + soft(76, 172, 22, 26, 0.4) + fine("M56 134Q66 148 62 164M80 156Q74 170 80 186") + hand(50, 110, PALE)) for s in (1, -1))
    return person(scene("#a8c8e6", "#7f9cc4", "#7a8a5a", "rays"), bust(b, broad=0.86, lapels=False), P("M-24 62Q0 96 24 62L16 57Q0 72 -16 57Z", PALE, 2), P("M-14 100L-4 112L18 86", w=6, color="#c98a3a"), head(PALE, "smirk", (0, 1), 5), HAIR["short"]("#4a3020"), fine(*["M%d %dl1 5" % (x, 34 + abs(x) * -0.4) for x in (-16, -11, -6, 0, 6, 11, 16)], w=1), front=arms)


@art("birthday_magician")
def birthday_magician():
    d = "#3a3640"
    cape = P("M44 204Q50 130 100 128L142 150L184 128Q234 130 240 204Z", "#8f2f2c", 3) + fine("M66 200Q70 160 92 140M84 200Q88 168 104 146M200 200Q196 168 182 146")
    wand = R(-3, -66, 6, 74, "#2c2830", 2, 1.8) + R(-3, -66, 6, 13, LINEN, 1, 1.8) + "".join(fine("M%.0f %.0fL%.0f %.0f" % (14 * math.cos(a), -66 + 14 * math.sin(a), 25 * math.cos(a), -66 + 25 * math.sin(a)), w=1.8) for a in [math.pi + i * math.pi / 6 for i in range(7)])
    stache = P("M0 26Q-10 22 -18 28Q-26 32 -28 22Q-30 36 -16 34Q-6 34 0 29Q6 34 16 34Q30 36 28 22Q26 32 18 28Q10 22 0 26Z", "#2b2226", 1)
    goatee = P("M-5 38Q0 36 5 38L0 54Z", "#2b2226", 1)
    tie = P("M-2 62L-16 54V72ZM2 62L16 54V72Z", "#8f2f2c", 2) + C(0, 63, 4, "#8f2f2c", 1.6)
    return person(scene("#8a5aa8", "#c98ac0", "#6a4a7a", "stars", 6) + cape, bust(d, broad=0.8), head(PALE, "smirk", (2, 0), 1), HAIR["sides"]("#2b2226"), stache, goatee, tie, top_hat(d, "#8f2f2c"), at=(142, 100), front=raised(d, wand, 240, 124))


@art("camp_leader")
def camp_leader():
    g = "#8a8a52"
    flag = R(-3, -92, 6, 104, WOOD, 2, 2) + P("M3 -90Q18 -98 30 -88Q40 -82 50 -88L48 -56Q36 -50 28 -56Q16 -64 3 -56Z", "#b0702f", 2.2) + fine("M18 -92Q14 -74 18 -60M34 -84Q30 -68 34 -54")
    scarf = P("M-24 60Q0 80 24 60L30 68Q10 86 4 88L10 120L0 112L-10 120L-4 88Q-12 86 -30 68Z", "#a5392f", 2.2) + C(0, 86, 5, "#c99a3e", 1.8)
    hat = E(0, -30, 58, 10, "#a08a5a", 2.6) + P("M-28 -32Q-30 -66 -10 -66Q0 -58 10 -66Q30 -66 28 -32Q0 -24 -28 -32Z", "#a08a5a", 2.6) + P("M-28 -41Q0 -33 28 -41L28 -32Q0 -24 -28 -32Z", "#5a4424", 1.8) + soft(14, -48, 14, 18, 0.4)
    return person(scene("#bfe0a8", "#8fbf8a", "#6a8a4a") + P("M-4 166L34 92L72 166Z", "#7a8a5a", 2.4) + P("M34 92L30 166H42Z", "#4a4a34", 1.6), bust(g, lapels=False), HAIR["long"]("#c9a45a"), head(PALE, "grin", (0, -1), -2), P("M-31 -6Q-34 -34 -16 -40Q4 -34 28 -40Q33 -30 31 -6Q26 -24 14 -28Q-14 -22 -31 -6Z", "#c9a45a", 2), hat, scarf, front=raised(g, flag, 230, 124))


def bathrobe(robe):
    return bust(robe, "#d9c9ae") + "".join(fine("M%d %dv124" % (x, 74 + abs(x) // 5 + 4), w=2.2, color="#efe6d0") for x in (-78, -62, -46, 46, 62, 78))


@art("neighbor")
def neighbor():
    r = "#7d8c86"
    torch = R(-9, -34, 18, 50, "#4a4540", 3, 2.4) + P("M-9 -34L-18 -52H18L9 -34Z", "#8a837a", 2.4) + E(0, -52, 18, 5, "#f4ecd0", 2) + fine("M-9 -24H9M-9 -18H9") + P("M-19 -56L-46 -124H46L19 -56Z", "#fff6d0", 0).replace("/>", ' opacity="0.7"/>')
    bags = fine("M-22 7Q-14 13 -6 7M7 7Q14 13 22 7M-20 10Q-14 15 -8 10M9 10Q14 15 20 10")
    return person(scene("#5a6284", "#8f98b8", "#6a6a5a", "stars", 5), bathrobe(r), head(PALE, "flat", (2, 0), 1, lid=SKIN2, old=True, nose=1.15), bags, HAIR["sides"]("#6a4a32"), fine("M-14 -52Q0 -64 16 -50M-10 -53Q4 -60 18 -46", w=1.6), moustache("#6a4a32", 1.2), front=raised(r, torch, 236, 126))


@art("neighbor_son")
def neighbor_son():
    r = "#7d8c86"
    lolly = R(-2, -44, 4, 54, LINEN, 1, 1.6) + C(0, -56, 17, "#7f9a5a", 2.4) + fine("M0 -56Q6 -60 7 -53Q4 -45 -5 -49Q-13 -58 -3 -66Q12 -68 13 -54", w=2, color=LINEN) + soft(5, -52, 13, 13, 0.35)
    return person(scene("#8a94b8", "#c0c4d8", "#8fa07a", "dots"), bathrobe(r), head(PALE, "sad", (0, -3), -2, lid=SKIN2, kid=True), HAIR["messy"]("#6a4a32"), k=0.9, at=(140, 98), front=raised(r, lolly, 226, 134))


def spanner():
    return R(-6, -58, 12, 70, "#b4b8b6", 3, 2.2) + P("M-9 -56Q-24 -68 -17 -90L-7 -78H7L17 -90Q24 -68 9 -56Z", "#b4b8b6", 2.4) + soft(5, -60, 9, 26, 0.45) + fine("M0 -50V-4")


def overalls(c):
    return P("M-30 124L-26 82H26L30 124Z", c, 2.4) + P("M-26 84L-44 70L-34 66L-18 82ZM26 84L44 70L34 66L18 82Z", c, 2) + C(-22, 88, 3, "#c9b27a", 1.4) + C(22, 88, 3, "#c9b27a", 1.4) + R(-14, 98, 28, 22, c, 2, 1.6) + soft(6, 112, 24, 18, 0.35)


@art("mechanic")
def mechanic():
    w = "#d8cdb4"
    grease = soft(-18, 14, 8, 5, 0.8) + soft(14, -26, 9, 4, 0.7) + soft(38, 96, 12, 6, 0.6)
    return person(scene("#b9c0c4", "#8d979d", "#6a6460", "tools"), bust(w, lapels=False), overalls("#4c5c74"), head(PALE, "none", (2, 0), 1, lid=SKIN2), beard("#5a3b26"), moustache("#5a3b26"), flat_cap("#4c5c74"), grease, front=raised(w, spanner(), 238, 122))


@art("furious_mechanic")
def furious_mechanic():
    w, red = "#d8cdb4", "#dc9a7c"
    hammer = R(-5, -46, 10, 58, WOOD, 2, 2.2) + P("M-26 -66H14Q26 -64 28 -54L14 -46H-26Z", "#8a8a88", 2.4) + soft(0, -52, 24, 7, 0.4)
    steam = "".join(E(x, y, a, b, "#efe6d2", 1.8) for x, y, a, b in ((88, 58, 13, 8), (74, 46, 11, 8), (62, 30, 13, 9), (196, 58, 13, 8), (206, 42, 11, 8)))
    veins = fine("M-24 -28l6 5 -2 6 6 4M22 -30l-5 6 3 5 -5 5", w=1.5)
    return person(scene("#c98a7a", "#a8584a", "#6a4440", "tools"), bust(w, "#fff", red, lapels=False), overalls("#4c5c74"), head(red, "none", (0, 0), 7, old=True), beard("#5a3b26"), P("M-13 27Q0 21 14 27Q18 47 0 48Q-17 47 -13 27Z", "#2a1412", 1.7), P("M-10 28Q0 24 11 28L9 32H-8Z", "#efe6cc", 0.8), P("M-9 45Q0 41 10 45L7 41H-6Z", "#efe6cc", 0.8), flat_cap("#4c5c74", -1), veins, front=steam + raised(w, spanner(), 240, 130, red) + '<g transform="translate(284 0) scale(-1 1)">%s</g>' % raised(w, hammer, 240, 130, red))


@art("clingy_brother")
def clingy_brother():
    o = "#a8743f"
    plush = P("M-14 6Q-22 40 -8 52Q8 56 16 44Q20 20 8 6Z", "#8a6a4a", 2.2) + C(0, 0, 14, "#8a6a4a", 2.2) + C(-11, -12, 6, "#8a6a4a", 1.8) + C(11, -12, 6, "#8a6a4a", 1.8) + C(-5, -1, 1.8, INK, 0) + fine("M3 -4l5 5M8 -4l-5 5M-4 6Q0 3 5 7M-10 22l12 4M-8 34l10 -3", w=1.2)
    tears = "".join(P("M%d %dq-4 8 0 10q4 -2 0 -10z" % (x, y), "#c6dcd8", 1.3) for x, y in ((-21, 6), (-23, 22), (22, 6), (24, 24), (-34, 34), (36, 38)))
    return person(scene("#f3d9a0", "#e6b070", "#a8804a"), bust(o, lapels=False), P("M-20 58Q0 78 20 58L25 66Q0 90 -25 66Z", "#8a5a30", 2), head(PALE, "shout", (0, -2), -6, kid=True), tears, HAIR["messy"]("#7a4a28"), front=raised(o, "", 236, 132) + '<g transform="translate(58 128)">%s</g>' % plush + hand(60, 172, PALE, 70))


@art("ermine")
def ermine():
    w = "#f3ecdc"
    tail = P("M166 170Q222 178 232 140Q236 118 228 96Q230 80 246 60Q262 82 266 112Q270 164 230 186Q204 200 164 194Z", w, 2.6) + P("M229 98Q228 78 248 50Q266 78 266 114Q250 100 229 98Z", "#2b2226", 1.6)
    body = P("M98 196Q92 158 108 132Q120 112 118 88L162 90Q166 116 178 138Q194 166 186 196Z", w, 2.8) + soft(164, 168, 16, 34, 0.36) + soft(116, 172, 14, 28, 0.2) + fine("M132 118Q138 142 132 164M146 116Q148 136 144 156M120 146Q124 158 122 168M160 142Q164 156 160 170M110 176Q114 184 112 192M172 172Q176 182 172 192")
    paws = "".join(P("M%d 140Q%d 156 %d 170Q%d 180 %d 176Q%d 160 %d 142Z" % (x, x - s * 4, x + s * 8, x + s * 14, x + s * 18, x + s * 13, x + s * 12), w, 2.2) + fine("M%d 172v5M%d 171v6" % (x + s * 11, x + s * 15)) for x, s in ((120, 1), (166, -1)))
    ears = P("M112 46Q100 24 114 20Q128 20 132 36Z", w, 2.4) + P("M158 34Q164 18 176 22Q186 32 172 48Z", w, 2.4) + soft(116, 32, 8, 10, 0.6, "#6a3a34") + soft(170, 33, 7, 10, 0.6, "#6a3a34")
    skull = P("M104 66Q100 36 134 30Q166 26 180 48Q188 60 206 70Q216 77 210 84Q198 96 172 98Q140 108 116 94Q104 84 104 66Z", w, 2.8) + soft(150, 92, 40, 11, 0.35) + soft(180, 66, 16, 10, 0.25) + soft(128, 44, 16, 9, 0.5, "#ffffff")
    muzzle = P("M203 69Q214 68 215 76Q210 82 203 78Z", "#4a2c2c", 1.2) + fine("M206 81Q190 91 172 88", w=1.6) + fine("M196 82Q216 88 232 84M194 85Q212 96 226 98M196 79Q216 78 234 70", w=0.9)
    look = "".join(E(x, y, a, b, "#1c1414", 1.4) + C(x + 2, y - 2.4, 1.7, "#ffffff", 0) + fine("M%s %sQ%s %s %s %s" % (x - a - 3, y - 1, x, y - b - 5, x + a + 3, y - 2)) for x, y, a, b in ((172, 61, 6.4, 5.8), (136, 62, 6, 5.8)))
    collar = P("M114 96Q138 114 166 98L170 108Q140 126 112 107Z", "#a5392f", 2.2) + C(140, 121, 6.5, "#c99a3e", 2) + fine("M136 122h8M140 122v5")
    return scene("#34506b", "#7fa3b8", "#e8eef0", "stars", 9) + tail + body + paws + collar + G(ears + skull + look + muzzle, (0, 0), -4, (138, 96), 1).replace("scale(1)", "translate(138 98) scale(0.8 0.84) translate(-138 -98)")


def beads(points):
    """Des yeux d'animal, noirs et brillants. En version étrange : une braise au fond d'un trou."""
    if HAUNTED:
        return "".join(E(x, y, r * 1.8, r * 2.2, "#050204", 0) + fine("M%s %sv%s" % (x, y, r * 7), w=2, color="#050204") + C(x, y, r * 0.7, "#ff4a2e", 0) for x, y, r in points)
    return "".join(C(x, y, r, "#1c1414", 1.2) + C(x + r * 0.3, y - r * 0.4, r * 0.28, "#ffffff", 0) + fine("M%s %sQ%s %s %s %s" % (x - r * 1.6, y + r * 0.3, x, y - r * 2, x + r * 1.6, y)) for x, y, r in points)


@art("rabbit")
def rabbit():
    w = "#ece2cc"
    far = P("M150 60Q150 8 172 -2Q184 22 168 66Z", w, 2.6)
    near = P("M128 62Q112 14 130 -2Q152 16 152 62Z", w, 2.6) + soft(133, 32, 8, 28, 0.5, "#7a3a34")
    skull = P("M112 86Q108 54 140 50Q172 50 188 72Q208 86 206 98Q198 114 170 116Q124 122 112 86Z", w, 2.8) + soft(150, 112, 40, 12, 0.35) + soft(176, 96, 20, 12, 0.2)
    chest = P("M92 158Q90 116 122 102L166 114Q186 126 184 158Z", w, 2.8) + soft(170, 146, 20, 22, 0.4) + fine("M118 122Q124 136 118 148M134 124Q138 138 134 152M150 128Q154 140 150 152")
    paws = P("M108 158Q104 138 120 138Q132 142 128 160ZM152 160Q150 140 164 140Q178 144 172 160Z", w, 2.4) + fine("M114 150v9M120 150v9M159 151v8M165 151v8", w=1.3)
    hat = P("M84 158L100 214H186L200 158Z", "#3a3640", 2.8) + P("M85 164Q142 178 199 164L196 178Q142 192 89 178Z", "#8f2f2c", 2) + E(142, 158, 72, 9, "#3a3640", 2.8)
    return scene("#c9a8e0", "#e6c0d8", "#8a6a9a", "stars", 7) + far + chest + near + skull + beads([(160, 80, 7)]) + P("M200 92Q208 90 208 97Q203 101 199 97Z", "#7a3a34", 1) + fine("M203 100Q196 108 186 106", w=1.5) + fine("M192 102Q214 108 232 104M190 105Q208 116 224 120M194 98Q216 98 234 90", w=0.9) + hat + paws


@art("neighbors_cat")
def neighbors_cat():
    f = "#a8763f"
    tail = P("M182 186Q236 190 234 146Q232 122 216 118Q206 122 214 130Q220 164 180 164Z", f, 2.6) + fine("M226 134l-10 6M232 150l-14 2M226 170l-10 -8M208 184l-4 -12", w=2.6)
    body = P("M104 196Q98 140 124 104H176Q202 140 196 196Z", f, 2.8) + soft(182, 162, 22, 40, 0.42) + P("M134 112Q150 124 166 112Q168 150 160 168H140Q132 150 134 112Z", "#e6d8bc", 0) + fine("M106 150Q114 152 120 160M104 166Q112 168 118 174M194 150Q186 152 180 160M196 166Q188 168 182 174", w=2.4) + fine("M142 124Q146 138 142 150M156 124Q154 138 158 152")
    paws = P("M126 196Q122 160 134 158Q146 160 146 196ZM154 196Q154 160 166 158Q178 160 174 196Z", "#c08a50", 2.4) + fine("M132 189v7M139 189v7M161 189v7M168 189v7", w=1.4)
    ears = P("M110 54Q106 20 114 10Q130 22 142 36ZM190 54Q194 20 186 10Q170 22 158 36Z", f, 2.6) + soft(120, 32, 8, 16, 0.6, "#5a2a24") + soft(180, 32, 8, 16, 0.6, "#5a2a24")
    skull = P("M106 66Q106 34 150 34Q194 34 194 66Q194 84 178 92Q168 108 150 108Q132 108 122 92Q106 84 106 66Z", f, 2.8) + soft(182, 74, 14, 24, 0.4) + P("M136 86Q150 78 164 86Q170 100 150 106Q130 100 136 86Z", "#e6d8bc", 0) + fine("M150 36V52M140 37Q140 46 143 54M160 37Q160 46 157 54M108 66Q116 66 122 70M109 76Q116 75 122 77M192 66Q184 66 178 70M191 76Q184 75 178 77", w=2.4)
    look = "".join(P("M%s 69Q%s 53 %s 66Q%s 79 %s 69Z" % (x - 10, x, x + 10, x, x - 10), "#efe6b4", 1.8) + E(x, 66.5, 2.6, 6.4, "#1c1414", 0) + fine("M%s 62Q%s 54 %s 62" % (x - 12, x, x + 12), w=2) for x in (131, 169))
    nose = P("M145 83H155L150 89Z", "#7a3a34", 1) + fine("M150 89V93Q144 99 138 95M150 93Q156 99 162 95", w=1.4) + fine("M136 90Q116 88 98 80M136 93Q116 96 98 96M164 90Q184 88 202 80M164 93Q184 96 202 96", w=0.9)
    return scene("#d8c8e0", "#a89ab8", "#7a6a7a", "bricks", 5) + tail + body + paws + ears + skull + look + nose


@art("bird")
def bird():
    b, c = "#5f7484", "#d9b58a"
    leaves = "".join(G(P("M0 0Q10 -14 28 -10Q20 6 0 0Z", "#5f7a4a", 1.8) + fine("M2 -1Q14 -6 24 -9"), (x, y), r, (0, 0)) for x, y, r in ((40, 166, -20), (66, 170, 150), (238, 158, 10), (262, 152, -30), (228, 164, 130)))
    branch = P("M-4 176Q80 160 150 166T304 146V158Q220 170 150 178T-4 190Z", "#6b4a30", 2.6) + fine("M20 176Q70 166 120 170M170 172Q230 166 280 154")
    tail = P("M96 128L18 150L22 162L104 150Z", b, 2.4) + fine("M92 134L24 154M96 142L26 160")
    body = P("M86 132Q92 84 146 74Q152 40 184 38Q214 40 216 66Q218 80 208 92Q212 130 180 152Q140 172 104 154Q86 146 86 132Z", b, 2.8)
    breast = P("M206 88Q212 130 180 151Q160 160 142 158Q172 134 176 96Q190 98 206 88Z", c, 1.2) + soft(192, 136, 20, 26, 0.35) + fine("M192 104l3 5M184 116l3 5M196 120l2 5M178 132l3 5M188 134l2 5M172 146l3 4")
    wing = P("M100 134Q112 96 158 96Q168 118 142 138Q108 154 58 152Q82 148 100 134Z", "#46586a", 2.4) + fine("M150 102Q144 122 112 136M156 108Q148 130 110 142M142 98Q132 116 106 130M132 144Q100 152 70 151", w=1.6) + soft(130, 134, 30, 12, 0.4)
    face = soft(196, 72, 18, 12, 0.35) + P("M214 58L246 66L214 74Q210 66 214 58Z", "#b98a3e", 2) + fine("M214 66H240", w=1.4) + beads([(198, 60, 5.4)])
    feet = "".join(P("M%d 156L%d 168M%d 168q-8 0 -10 5M%d 168q2 3 0 7M%d 168q8 0 11 4" % (x, x + 3, x + 3, x + 3, x + 3), w=2.6) for x in (140, 164))
    return scene("#d7ecc0", "#a5cf9a", "#7a9a5a", "dots") + leaves + branch + tail + body + breast + wing + face + feet


@art("old_man")
def old_man():
    d = "#3a3640"
    card = G(R(-9, -14, 18, 28, "#efe6cc", 2, 1.8) + fine("M-5 -8H5M-4 8H4") + C(0, 0, 3, "#a5392f", 1), (22, -54), 14, (0, 0))
    brows = P("M-27 -9Q-16 -21 -4 -8Q-14 -12 -27 -9ZM27 -9Q16 -21 4 -8Q14 -12 27 -9Z", WHITE_HAIR, 1.2)
    locks = P("M-29 -26Q-50 -10 -46 34Q-40 44 -32 30Q-34 6 -28 -6ZM29 -26Q50 -10 46 34Q40 44 32 30Q34 6 28 -6Z", WHITE_HAIR, 2) + fine("M-42 30Q-44 0 -32 -18M-37 32Q-38 6 -30 -10M42 30Q44 0 32 -18M37 32Q38 6 30 -10")
    return blank() + G(bust(d, "#5a2a2c", broad=1.05) + locks + head(PALE, "none", (0, 1), 2, old=True, nose=1.2) + brows + beard(WHITE_HAIR, 40) + moustache(WHITE_HAIR, 1.2) + top_hat(d, "#6e2a28") + card, (150, 98), 0, (0, 0), 1.0)


@art("lost_child")
def lost_child():
    pet = P("M-34 26Q-40 2 -14 0Q-2 -22 14 -22Q28 -20 36 -10Q36 -3 24 -2Q18 2 20 26Z", "#f6f0e2", 2.4) + C(22, -11, 2.2, INK, 0) + E(36, -8, 2.6, 2, "#4a2c2c", 0) + P("M8 -20Q4 -32 12 -30Q18 -28 18 -21Z", "#f6f0e2", 1.8) + fine("M-24 24Q-24 10 -12 8M-6 0Q0 8 -2 18M26 -5Q34 -4 42 -6", w=1)
    return blank() + G(bust("#cfc6b2", "#e6dcc8", lapels=False) + P("M-20 58Q0 76 20 58L24 65Q0 88 -24 65Z", "#b8ae98", 1.8) + head(PALE, "flat", kid=True, closed=True) + HAIR["messy"]("#7a5a40"), (150, 76), 0, (0, 0), 0.96) + G(pet, (150, 168), 0, (0, 0)) + hand(118, 184, PALE, 70) + hand(174, 188, PALE, -60)


def film(content, tint="#e9cf9c", seed=1):
    rnd = random.Random(seed)
    s = '<defs><radialGradient id="v" cx="0.5" cy="0.5" r="0.72"><stop offset="0.45" stop-color="#241410" stop-opacity="0"/><stop offset="1" stop-color="#241410" stop-opacity="0.85"/></radialGradient></defs><rect width="320" height="210" fill="%s"/>' % tint
    s += content
    for _ in range(5):  # des rayures de pellicule et des poussières
        x = rnd.uniform(10, 310)
        s += '<path d="M%.0f 0V210" stroke="#fff6dc" stroke-width="%.1f" opacity="0.35"/>' % (x, rnd.uniform(0.6, 1.6))
    for _ in range(16):
        s += '<circle cx="%.0f" cy="%.0f" r="%.1f" fill="#2a1812" opacity="0.5"/>' % (rnd.uniform(0, 320), rnd.uniform(0, 210), rnd.uniform(0.6, 2.2))
    return s + '<rect width="320" height="210" fill="url(#v)"/>'


DARK_TONE, MID_TONE, SOFT_TONE = "#3a241c", "#8a6446", "#c49c6c"


def man(x, y, k=1.0, arm=""):
    """Le grand, de dos ou de côté : un manteau et un chapeau."""
    return G(P("M-22 0L-18 -62Q-16 -78 0 -78Q16 -78 18 -62L22 0Z", DARK_TONE, 0) + C(0, -90, 13, DARK_TONE, 0) + E(0, -98, 24, 4.5, DARK_TONE, 0) + R(-13, -119, 26, 22, DARK_TONE, 3, 0) + arm, (x, y), 0, (0, 0), k)


def child(x, y, k=1.0, arm=""):
    return G(P("M-13 0L-9 -34Q0 -44 9 -34L13 0Z", "#fff3d8", 0) + C(0, -49, 11, "#fff3d8", 0) + P("M-11 -52Q-8 -64 2 -61Q12 -60 11 -50Q0 -57 -11 -52Z", MID_TONE, 0) + arm, (x, y), 0, (0, 0), k)


def small_ermine(x, y, k=1.0, flip=1):
    return '<g transform="translate(%s %s) scale(%s %s)">' % (x, y, k * flip, k) + P("M-24 0Q-30 -16 -8 -17Q2 -34 14 -31Q24 -29 21 -21Q14 -17 13 0Z", "#fffdf4", 1.6) + P("M-22 -4Q-40 -6 -42 -20", w=6, color="#fffdf4") + C(-42, -21, 4, INK, 0) + C(17, -25, 1.7, INK, 0) + C(10, -32, 3, "#fffdf4", 1.4) + "</g>"


def lamp_glow(x, y, r=70):
    return '<circle cx="%d" cy="%d" r="%d" fill="#fff1b8" opacity="0.4"/><circle cx="%d" cy="%d" r="%d" fill="#fff8d8" opacity="0.5"/>' % (x, y, r, x, y, r * 0.55)


def memory_0():
    return film(C(160, 105, 78, "none", 3) + C(160, 105, 66, "none", 2) + P("M160 0V210M0 105H320", w=2) + '<path d="M160 105L160 27A78 78 0 0 1 227 144Z" fill="#8a6446" opacity="0.5"/>' + P("M142 74Q160 58 174 76Q180 94 160 102Q184 108 178 130Q162 150 140 134", w=13), "#dcc296", 2)


def memory_1():
    ducks = "".join(E(x, 166, 10, 6, "#f7dc86", 0) + C(x + 8, 158, 5, "#f7dc86", 0) + P("M%d 158l6 1 -6 3z" % (x + 12), MID_TONE, 0) for x in (132, 172, 212))
    return film('<rect y="150" width="320" height="60" fill="%s"/>' % SOFT_TONE + P("M40 150V82L104 44L168 82V150Z", MID_TONE, 0) + '<rect x="66" y="92" width="76" height="58" fill="%s"/>' % DARK_TONE + "".join('<rect x="66" y="%d" width="76" height="3" fill="%s"/>' % (y, MID_TONE) for y in (102, 114, 126, 138)) + E(172, 172, 76, 15, "#a8b0a0", 0) + ducks + man(252, 176, 0.95, P("M-14 -56L-44 -40", w=11, color=DARK_TONE)) + child(206, 166, 0.95, P("M-6 -28L-30 -42L-32 -6", w=3.5, color="#fff3d8")) + C(280, 34, 17, "#fff6d8", 0), "#ecd4a2", 3)


def memory_2():
    return film('<rect y="146" width="320" height="64" fill="%s"/>' % MID_TONE + R(196, 26, 74, 78, "#5a4a52", 2, 0) + C(246, 50, 11, "#fff6d8", 0) + P("M233 26V104M196 65H270", w=4, color=SOFT_TONE) + lamp_glow(66, 104, 64) + P("M58 118h16l6 28H52Z", SOFT_TONE, 0) + E(66, 104, 11, 13, "#fff8dc", 0) + E(61, 88, 3.5, 10, "#fff8dc", 0) + E(71, 88, 3.5, 10, "#fff8dc", 0) + child(158, 172, 1.35, P("M-8 -24Q-2 -12 14 -20", w=6, color="#fff3d8")) + small_ermine(172, 146, 0.95) + P("M96 186H224", w=9, color=DARK_TONE), "#a98a68", 4)


def memory_3():
    toy = E(166, 128, 13, 15, SOFT_TONE, 0) + C(166, 106, 12, SOFT_TONE, 0) + C(156, 96, 5, SOFT_TONE, 0) + C(176, 96, 5, SOFT_TONE, 0) + R(156, 90, 20, 6, DARK_TONE, 2, 0) + C(162, 106, 1.8, INK, 0) + C(170, 106, 1.8, INK, 0)
    return film(lamp_glow(160, 60, 100) + P("M160 0V34M138 52L160 32L182 52Z", DARK_TONE, 4) + '<rect y="146" width="320" height="16" fill="%s"/><rect y="162" width="320" height="48" fill="%s"/>' % (DARK_TONE, MID_TONE) + toy + P("M-10 206Q40 128 118 132L148 118", w=26, color=DARK_TONE) + P("M330 206Q280 126 214 128L190 112", w=26, color=DARK_TONE) + E(144, 118, 13, 9, "#d8b088", 0, -20) + E(190, 112, 13, 9, "#d8b088", 0, 20) + P("M190 104L214 72", w=2.5, color="#fff8e0") + P("M214 72Q240 100 206 122Q186 130 176 120", w=1.6, color="#c8372f") + C(236, 138, 6, SOFT_TONE, 2) + C(72, 140, 5, SOFT_TONE, 2), "#c9a46e", 5)


def memory_4():
    return film('<rect y="156" width="320" height="54" fill="%s"/>' % DARK_TONE + R(218, 22, 72, 92, "#e6dcc8", 2, 0) + P("M254 22V114M218 68H290", w=4, color=MID_TONE) + man(262, 172, 1.12) + R(36, 84, 12, 90, DARK_TONE, 3, 0) + R(182, 112, 10, 62, DARK_TONE, 3, 0) + R(44, 126, 142, 30, "#e9dcc4", 5, 0) + R(48, 112, 44, 20, "#fff8ea", 7, 0) + P("M96 126H186V146Q140 136 96 146Z", "#b9a084", 0) + small_ermine(132, 127, 0.95, -1) + E(70, 182, 9, 4, SOFT_TONE, 0) + E(90, 184, 9, 4, SOFT_TONE, 0), "#8f7a68", 6)


def memory_5():
    return film(lamp_glow(168, 122, 92) + '<rect y="150" width="320" height="60" fill="%s"/>' % DARK_TONE + man(84, 176, 1.35, P("M12 -50L44 -24", w=12, color=DARK_TONE)) + G(R(-22, -32, 44, 64, "#fff8e2", 4, 2) + R(-17, -26, 34, 36, "#f1dcae", 2, 1.4), (176, 120), 6, (0, 0)) + R(228, 134, 26, 5, "#d8c8a0", 1, 0) + R(224, 140, 34, 5, "#c8b48c", 1, 0) + R(227, 146, 30, 5, "#d8c8a0", 1, 0) + small_ermine(284, 152, 0.75, -1), "#5c4438", 7)


MEMORIES = [memory_0, memory_1, memory_2, memory_3, memory_4, memory_5]


def frame(paper, paper2, border, line, seed, cracked=False, patches=False):
    rnd = random.Random(seed)
    s = '<defs><linearGradient id="g" x1="0" y1="0" x2="0.3" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>' % (paper, paper2)
    s += '<rect width="320" height="450" fill="%s"/><rect x="11" y="11" width="298" height="428" rx="16" fill="url(#g)"/>' % border
    for i in range(70):  # grain du papier
        x, y = rnd.uniform(16, 300), rnd.uniform(16, 430)
        s += '<path d="M%.0f %.0fl%.0f %.0f" stroke="%s" stroke-width="1.4" opacity="%.2f"/>' % (x, y, rnd.uniform(4, 16), rnd.uniform(-3, 3), line, rnd.uniform(0.06, 0.2))
    for x, y in ((18, 18), (302, 18), (18, 432), (302, 432)):  # coins tachés
        s += '<circle cx="%d" cy="%d" r="34" fill="%s" opacity="0.16"/>' % (x, y, line)
    s += '<rect x="19" y="19" width="282" height="412" rx="11" fill="none" stroke="%s" stroke-width="2.5" opacity="0.75"/>' % line
    # Bandeau du nom, cadre du dessin, pastilles d'attaque et de PV.
    s += '<path d="M28 30H292Q284 52 292 74H28Q36 52 28 30Z" fill="%s" opacity="0.2"/>' % line
    s += '<rect x="20" y="88" width="280" height="190" rx="8" fill="%s"/>' % border
    s += '<path d="M34 352H286" stroke="%s" stroke-width="2.5" opacity="0.5"/><path d="M160 346l6 6 -6 6 -6 -6z" fill="%s" opacity="0.8"/>' % (line, line)
    for x in (52, 268):
        s += '<circle cx="%d" cy="398" r="33" fill="%s" opacity="0.18"/><circle cx="%d" cy="398" r="33" fill="none" stroke="%s" stroke-width="3" opacity="0.7"/>' % (x, line, x, line)
    if cracked:
        s += '<path d="M0 120L40 150L30 190L70 230M320 300L286 316L296 350L250 372M200 0L212 30L196 56" fill="none" stroke="#c07af0" stroke-width="3" opacity="0.65"/>'
    if patches:
        for x, y, a, c in ((272, 34, 14, "#8f4a3a"), (40, 330, -10, "#5a6f78")):
            s += '<g transform="rotate(%d %d %d)"><rect x="%d" y="%d" width="46" height="34" rx="4" fill="%s" opacity="0.75"/><rect x="%d" y="%d" width="38" height="26" rx="3" fill="none" stroke="#fff" stroke-width="2.5" stroke-dasharray="6 5"/></g>' % (a, x, y, x - 23, y - 17, c, x - 19, y - 13)
    return s


def back(base, dark, gold, eye=True):
    """Dos : la porte du garage entrouverte, avec un œil dans le noir (les piles : le nombre de cartes)."""
    s = '<rect width="320" height="450" fill="%s"/><rect x="14" y="14" width="292" height="422" rx="14" fill="%s"/>' % (dark, base)
    for i in range(-12, 24):
        s += '<path d="M%d 14L%d 436" stroke="%s" stroke-width="5" opacity="0.28"/><path d="M%d 14L%d 436" stroke="%s" stroke-width="5" opacity="0.28"/>' % (i * 30, i * 30 + 240, dark, i * 30, i * 30 - 240, dark)
    s += '<rect x="0" y="0" width="320" height="450" fill="none" stroke="%s" stroke-width="28"/>' % dark
    s += '<rect x="22" y="22" width="276" height="406" rx="10" fill="none" stroke="%s" stroke-width="4"/>' % gold
    s += '<path d="M160 92L252 160V322H68V160Z" fill="%s" stroke="%s" stroke-width="6" stroke-linejoin="round"/>' % (dark, gold)
    s += '<rect x="90" y="172" width="140" height="150" fill="#08060a"/>'
    for y in (172, 190, 208):
        s += '<rect x="90" y="%d" width="140" height="15" rx="2" fill="%s"/>' % (y, gold)
    if eye:
        s += '<path d="M116 270Q158 232 204 266Q160 298 116 270Z" fill="#d8ccac"/><circle cx="162" cy="265" r="17" fill="%s"/><circle cx="162" cy="265" r="8.5" fill="#08060a"/><circle cx="156" cy="258" r="3.4" fill="#f4ecd8"/>' % base
        s += '<path d="M116 270Q158 232 204 266" fill="none" stroke="#000" stroke-width="7"/><path d="M112 250Q158 214 208 246M120 280Q160 306 200 276" fill="none" stroke="#5a4a38" stroke-width="2.5"/>'
    for y in (58, 392):
        s += '<path d="M160 %dl9 -17 9 17 -9 17zM142 %dl9 -11 9 11 -9 11zM178 %dl9 -11 9 11 -9 11z" transform="translate(-9 0)" fill="%s"/>' % (y, y, y, gold)
    return s


FRAMES = {
    "player": lambda: frame("#ead9b2", "#cdb07a", "#27413f", "#7a4f2a", 1),
    "enemy": lambda: frame("#dcb99c", "#b98468", "#54191d", "#5e1c22", 2),
    "trash": lambda: frame("#bdb998", "#8e8b6c", "#4a5140", "#3f4030", 3),
    "weak": lambda: frame("#cfcdc4", "#a09f9c", "#43485a", "#4a5270", 4),
    "strange": lambda: frame("#3d2b4c", "#1e1428", "#0d0812", "#a766d8", 5, cracked=True),
    "created": lambda: frame("#ead9ae", "#cfa865", "#573a5c", "#8a4f2a", 6, patches=True),
    "back": lambda: back("#27413f", "#14211f", "#a98442"),
    "back_enemy": lambda: back("#54191d", "#250a0d", "#a07840"),
    "back_trash": lambda: back("#6d7355", "#343828", "#8f8c64"),
    "pile": lambda: back("#27413f", "#14211f", "#a98442", False),
    "pile_discard": lambda: back("#7a5a4a", "#3a2620", "#96764c", False),
    "pile_trash": lambda: back("#6d7355", "#343828", "#8f8c64", False),
}


def chalk(path_points, seed):
    """Un trait de craie : plusieurs passages irréguliers, avec des trous."""
    rnd = random.Random(seed)
    s = ""
    for turn in range(5):
        for a, b in zip(path_points, path_points[1:]):
            if rnd.random() < 0.13:
                continue
            j = lambda: rnd.uniform(-2.2, 2.2)
            s += '<path d="M%.1f %.1fL%.1f %.1f" stroke="#fff" stroke-width="%.1f" stroke-linecap="round" opacity="%.2f"/>' % (a[0] + j(), a[1] + j(), b[0] + j(), b[1] + j(), rnd.uniform(1.2, 4.2), rnd.uniform(0.3, 0.75))
    return s


def chalk_ring():
    return chalk([(200 + 178 * math.cos(math.tau * i / 90), 200 + 178 * math.sin(math.tau * i / 90)) for i in range(92)], 3)


def chalk_card(w=320, h=430, r=34, m=16):
    points = []
    for cx, cy, a in ((w - m - r, m + r, -90), (w - m - r, h - m - r, 0), (m + r, h - m - r, 90), (m + r, m + r, 180)):
        points += [(cx + r * math.cos(math.radians(a + k * 15)), cy + r * math.sin(math.radians(a + k * 15))) for k in range(7)]
    points.append(points[0])
    fine = []
    for a, b in zip(points, points[1:]):
        n = max(int(math.dist(a, b) / 12), 1)
        fine += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    return chalk(fine + [points[0]], 5)


LAST_SCENE = [""]
_scene = scene


def scene(*args, **kwargs):  # garde le fond à part : le graveur le traite autrement
    LAST_SCENE[0] = _scene(*args, **kwargs)
    return LAST_SCENE[0]


def save(folder, name, content, w, h, scale):
    place = os.path.join(ROOT, folder)
    os.makedirs(place, exist_ok=True)
    with open(os.path.join(place, name + ".svg"), "w", encoding="utf-8", newline="\n") as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>\n' % (w * scale, h * scale, w, h, content))


if __name__ == "__main__":
    for name, draw in ART.items():
        LAST_SCENE[0] = ""
        save("drawings/cards", name, draw(), 300, 200, 5)
        save("drawings/cards", name + ".bg", LAST_SCENE[0], 300, 200, 5)
        save("drawings/cards/strange", name, haunt(name, draw), 300, 200, 5)
        save("drawings/cards/strange", name + ".bg", rot_colors(LAST_SCENE[0]) + DARK, 300, 200, 5)
    for name, draw in FRAMES.items():
        save("drawings/frames", name, draw(), 320, 450, 2)
    for i, draw in enumerate(MEMORIES):
        save("drawings/memories", "memory_%d" % i, draw(), 320, 210, 5)
    save("table", "chalk_ring", chalk_ring(), 400, 400, 1)
    save("table", "chalk_card", chalk_card(), 320, 430, 1)
    print("%d dessins et %d cadres dans art/drawings." % (len(ART), len(FRAMES)))
