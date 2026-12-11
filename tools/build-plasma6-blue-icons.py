#!/usr/bin/env python3
"""Plasma6-Blue: gerador do pacote de ícones (SVG escalável, KDE Plasma 6/KF6).

Estilo (a partir da imagem de referência):
  - placa arredondada azul em gradiente diagonal (#0B5ED7 -> #2B7FFF -> #5EA8FF)
  - brilho suave no topo e sombra discreta
  - pictograma branco geométrico centrado
  - pasta-assinatura: papel branco atrás, frente azul, curva azul-clara
    embaixo/direita e emblema engrenagem + letra K

Ações/status são monocromáticos (sem placa) para legibilidade em 16px,
como no Breeze Symbolic.
"""
import math, os, shutil

ROOT = os.path.join(os.path.dirname(__file__), "..")
THEME_NAME = "Plasma6-Blue"
# No WalOS o tema vai direto para o airootfs (como o WalOS-Breeze)
OUT = os.path.join(ROOT, "iso/airootfs/usr/share/icons", THEME_NAME)

BLUE1, BLUE2, BLUE3 = "#0B5ED7", "#2B7FFF", "#5EA8FF"
PALE = "#A9CDFF"
INK  = "#1E6FEB"      # ações/status
CUT  = "#2F7FFF"      # recorte sobre a placa (meio do gradiente)
WHITE = "#FFFFFF"

# ---------------------------------------------------------------- helpers
def gear(cx, cy, r_out, r_in, teeth=8, fill=WHITE):
    pts, step = [], math.pi / teeth
    for i in range(teeth * 4):
        r = r_out if i % 4 in (0, 1) else r_in
        a = i * step / 2 - math.pi / 2
        pts.append(f"{cx + r*math.cos(a):.1f},{cy + r*math.sin(a):.1f}")
    hole = (f"M{cx-r_in*0.45:.1f},{cy} ")
    return (f'<polygon points="{" ".join(pts)}" fill="{fill}"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r_in*0.45:.1f}" fill="{CUT}"/>') if fill == WHITE else \
           f'<polygon points="{" ".join(pts)}" fill="{fill}"/>'

def k_letter(x, y, w, h, fill=WHITE):
    """Letra K geométrica: barra vertical + braço superior + perna inferior."""
    t = w * 0.30
    stem = f'<polygon points="{x},{y} {x+t},{y} {x+t},{y+h} {x},{y+h}" fill="{fill}"/>'
    upper = (f'<polygon points="{x+t*0.4},{y+h*0.40} {x+w},{y} {x+w},{y+h*0.30} '
             f'{x+t},{y+h*0.58}" fill="{fill}"/>')
    lower = (f'<polygon points="{x+t*0.4},{y+h*0.48} {x+w*0.68},{y+h*0.72} {x+w},{y+h} '
             f'{x+w*0.60},{y+h} {x+t},{y+h*0.64}" fill="{fill}"/>')
    return stem + upper + lower

def defs(uid):
    return f'''<defs>
<linearGradient id="tile{uid}" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="{BLUE3}"/><stop offset=".45" stop-color="{BLUE2}"/><stop offset="1" stop-color="{BLUE1}"/>
</linearGradient>
<linearGradient id="front{uid}" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#3E8BFF"/><stop offset="1" stop-color="#166FE5"/>
</linearGradient>
<clipPath id="tileclip{uid}"><rect x="28" y="28" width="200" height="200" rx="46"/></clipPath>
<clipPath id="frontclip{uid}"><rect x="30" y="86" width="196" height="140" rx="20"/></clipPath>
</defs>'''

def tile(uid, glyph, grad="tile"):
    return f'''<rect x="30" y="36" width="200" height="200" rx="46" fill="#0A3D91" opacity=".22"/>
<rect x="28" y="28" width="200" height="200" rx="46" fill="url(#{grad}{uid})"/>
<g clip-path="url(#tileclip{uid})"><ellipse cx="128" cy="26" rx="140" ry="86" fill="#FFFFFF" opacity=".20"/></g>
{glyph}'''

def badge(cx, cy, inner):
    return (f'<circle cx="{cx}" cy="{cy}" r="34" fill="{WHITE}"/>'
            f'<circle cx="{cx}" cy="{cy}" r="34" fill="none" stroke="#0B5ED7" stroke-opacity=".18" stroke-width="3"/>'
            + inner)

def svg(uid, body, title):
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256">'
            f'<title>{title}</title>{defs(uid)}{body}</svg>\n')

def write(rel, content):
    p = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write(content)
    return p

# ---------------------------------------------------------------- glyphs (brancos sobre a placa)
def g_house():
    return (f'<polygon points="128,66 196,128 178,128 178,192 146,192 146,152 110,152 110,192 78,192 78,128 60,128" fill="{WHITE}"/>'
            f'<rect x="116" y="66" width="16" height="34" fill="{WHITE}"/>')

def g_monitor():
    return (f'<rect x="56" y="72" width="144" height="102" rx="10" fill="{WHITE}"/>'
            f'<rect x="68" y="84" width="120" height="78" rx="5" fill="{CUT}"/>'
            f'<polygon points="112,174 144,174 156,196 100,196" fill="{WHITE}"/>')

def g_trash():
    return (f'<rect x="76" y="74" width="104" height="16" rx="8" fill="{WHITE}"/>'
            f'<rect x="116" y="60" width="24" height="14" rx="5" fill="{WHITE}"/>'
            f'<polygon points="84,92 172,92 162,200 94,200" fill="{WHITE}"/>'
            f'<rect x="106" y="108" width="10" height="72" rx="5" fill="{CUT}"/>'
            f'<rect x="123" y="108" width="10" height="72" rx="5" fill="{CUT}"/>'
            f'<rect x="140" y="108" width="10" height="72" rx="5" fill="{CUT}"/>')

def g_terminal():
    return (f'<path d="M70 88 L112 122 L70 156" fill="none" stroke="{WHITE}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<rect x="122" y="146" width="58" height="14" rx="7" fill="{WHITE}"/>')

def g_envelope():
    return (f'<rect x="52" y="82" width="152" height="100" rx="10" fill="{WHITE}"/>'
            f'<path d="M58 90 L128 142 L198 90" fill="none" stroke="{CUT}" stroke-width="12" stroke-linejoin="round"/>')

def g_calendar():
    dots = "".join(f'<circle cx="{x}" cy="{y}" r="7" fill="{CUT}"/>' for x in (84, 128, 172) for y in (146, 176))
    return (f'<rect x="62" y="72" width="132" height="126" rx="12" fill="{WHITE}"/>'
            f'<rect x="62" y="72" width="132" height="36" rx="12" fill="{CUT}"/>'
            f'<rect x="86" y="54" width="12" height="30" rx="6" fill="{WHITE}"/><rect x="158" y="54" width="12" height="30" rx="6" fill="{WHITE}"/>' + dots)

def g_calculator():
    btns = "".join(f'<circle cx="{x}" cy="{y}" r="8" fill="{CUT}"/>' for x in (92, 128, 164) for y in (126, 152, 178))
    return (f'<rect x="76" y="52" width="104" height="152" rx="14" fill="{WHITE}"/>'
            f'<rect x="92" y="70" width="72" height="30" rx="6" fill="{CUT}"/>' + btns)

def g_note(midx=104):
    return (f'<rect x="{midx+26}" y="66" width="13" height="104" fill="{WHITE}"/>'
            f'<path d="M{midx+39} 66 C 78 76, 90 92, 104 96 L104 74 C 90 68, 78 62, {midx+39} 66 Z" fill="{WHITE}"/>'
            f'<ellipse cx="{midx}" cy="176" rx="30" ry="22" fill="{WHITE}" transform="rotate(-18 {midx} 176)"/>')

def g_music():
    return g_note(96) + g_note(150)

def g_play():
    return (f'<circle cx="128" cy="128" r="66" fill="none" stroke="{WHITE}" stroke-width="14"/>'
            f'<polygon points="112,96 112,160 168,128" fill="{WHITE}"/>')

def g_image():
    return (f'<rect x="52" y="66" width="152" height="124" rx="12" fill="{WHITE}"/>'
            f'<circle cx="92" cy="100" r="14" fill="{CUT}"/>'
            f'<polygon points="52,178 108,118 144,156 168,130 204,178" fill="{CUT}"/>')

def g_globe():
    return (f'<circle cx="128" cy="128" r="68" fill="none" stroke="{WHITE}" stroke-width="13"/>'
            f'<ellipse cx="128" cy="128" rx="32" ry="68" fill="none" stroke="{WHITE}" stroke-width="11"/>'
            f'<path d="M60 128 H196 M70 92 H186 M70 164 H186" stroke="{WHITE}" stroke-width="11" fill="none"/>')

def g_help():
    return (f'<circle cx="128" cy="128" r="70" fill="none" stroke="{WHITE}" stroke-width="14"/>'
            f'<path d="M106 104 C106 82, 150 82, 150 106 C150 124, 128 128, 128 144" fill="none" stroke="{WHITE}" stroke-width="15" stroke-linecap="round"/>'
            f'<circle cx="128" cy="168" r="10" fill="{WHITE}"/>')

def g_drive():
    return (f'<rect x="44" y="84" width="168" height="88" rx="14" fill="{WHITE}"/>'
            f'<circle cx="86" cy="128" r="26" fill="none" stroke="{CUT}" stroke-width="11"/>'
            f'<circle cx="86" cy="128" r="7" fill="{CUT}"/>'
            f'<rect x="128" y="104" width="62" height="13" rx="6" fill="{CUT}"/>'
            f'<rect x="128" y="130" width="44" height="13" rx="6" fill="{CUT}"/>'
            f'<circle cx="182" cy="156" r="8" fill="{CUT}"/>')

def g_printer():
    return (f'<rect x="78" y="56" width="100" height="58" rx="8" fill="{WHITE}"/>'
            f'<rect x="52" y="106" width="152" height="62" rx="12" fill="{WHITE}"/>'
            f'<rect x="76" y="148" width="104" height="56" rx="6" fill="{WHITE}"/>'
            f'<rect x="88" y="162" width="80" height="8" rx="4" fill="{CUT}"/><rect x="88" y="178" width="60" height="8" rx="4" fill="{CUT}"/>'
            f'<circle cx="182" cy="122" r="7" fill="{CUT}"/>')

def g_keyboard():
    keys = ""
    for row, y in enumerate((104, 130, 156)):
        n = 7 if row < 2 else 5
        x0 = 66 if row < 2 else 84
        for i in range(n):
            keys += f'<rect x="{x0+i*20}" y="{y}" width="13" height="13" rx="3" fill="{CUT}"/>'
    return (f'<rect x="46" y="84" width="164" height="92" rx="14" fill="{WHITE}"/>' + keys +
            f'<rect x="100" y="176" width="0" height="0"/>')

def g_mouse():
    return (f'<rect x="84" y="52" width="88" height="152" rx="44" fill="none" stroke="{WHITE}" stroke-width="14"/>'
            f'<path d="M84 118 H172" stroke="{WHITE}" stroke-width="12"/>'
            f'<rect x="120" y="72" width="16" height="30" rx="8" fill="{WHITE}"/>')

def g_speaker():
    return (f'<polygon points="62,106 100,106 146,66 146,190 100,150 62,150" fill="{WHITE}"/>'
            f'<path d="M164 96 C182 112, 182 144, 164 160 M182 78 C210 104, 210 152, 182 178" fill="none" stroke="{WHITE}" stroke-width="13" stroke-linecap="round"/>')

def g_store():
    """Sacola da loja com seta de download (Discover / Software Center)."""
    return (f'<path d="M100 88 C100 54 156 54 156 88" fill="none" stroke="{WHITE}" stroke-width="14"/>'
            f'<path d="M64 96 Q64 82 78 82 H178 Q192 82 192 96 L200 190 Q201 206 184 206 H72 Q55 206 56 190 Z" fill="{WHITE}"/>'
            f'<rect x="120" y="106" width="16" height="46" rx="6" fill="{CUT}"/>'
            f'<polygon points="98,144 158,144 128,180" fill="{CUT}"/>')

def g_sheet():
    grid = "".join(f'<path d="M76 {y} H180" stroke="{CUT}" stroke-width="7"/>' for y in (120, 148, 176))
    grid += "".join(f'<path d="M{x} 92 V200" stroke="{CUT}" stroke-width="7"/>' for x in (112, 146))
    return f'<rect x="62" y="62" width="132" height="132" rx="12" fill="{WHITE}"/>' + grid

def g_present():
    return (f'<rect x="58" y="62" width="140" height="98" rx="10" fill="{WHITE}"/>'
            f'<rect x="74" y="78" width="108" height="66" rx="6" fill="{CUT}"/>'
            f'<polygon points="76,144 116,104 142,130 158,114 180,144" fill="{WHITE}"/>'
            f'<path d="M84 160 L70 200 M172 160 L186 200 M128 160 V200" stroke="{WHITE}" stroke-width="12" stroke-linecap="round"/>')

def g_paint():
    dots = "".join(f'<circle cx="{x}" cy="{y}" r="9" fill="{CUT}"/>' for x, y in ((92, 104), (128, 88), (164, 104), (92, 140), (164, 140)))
    return (f'<ellipse cx="128" cy="134" rx="78" ry="66" fill="{WHITE}"/>'
            f'<ellipse cx="146" cy="160" rx="20" ry="15" fill="{CUT}" transform="rotate(-24 146 160)"/>' + dots)

def g_pen():
    return (f'<polygon points="128,52 176,118 128,204 80,118" fill="{WHITE}"/>'
            f'<circle cx="128" cy="118" r="17" fill="{CUT}"/>'
            f'<path d="M128 135 V196" stroke="{CUT}" stroke-width="9"/>')

def g_cone():
    return (f'<polygon points="128,58 168,176 88,176" fill="{WHITE}"/>'
            f'<path d="M108 122 H148 L158 150 H98 Z" fill="{CUT}"/>'
            f'<rect x="56" y="178" width="144" height="20" rx="9" fill="{WHITE}"/>')

def g_camera():
    return (f'<rect x="52" y="84" width="152" height="104" rx="16" fill="{WHITE}"/>'
            f'<rect x="96" y="62" width="64" height="26" rx="9" fill="{WHITE}"/>'
            f'<circle cx="128" cy="136" r="34" fill="none" stroke="{CUT}" stroke-width="13"/>'
            f'<circle cx="128" cy="136" r="11" fill="{CUT}"/>')

def g_chat():
    dots = "".join(f'<circle cx="{x}" cy="124" r="10" fill="{CUT}"/>' for x in (88, 128, 168))
    return (f'<path d="M52 76 Q52 60 68 60 H188 Q204 60 204 76 V148 Q204 164 188 164 H124 L84 200 V164 H68 Q52 164 52 148 Z" fill="{WHITE}"/>' + dots)

def g_code():
    return (f'<path d="M92 84 L52 128 L92 172" fill="none" stroke="{WHITE}" stroke-width="17" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="M164 84 L204 128 L164 172" fill="none" stroke="{WHITE}" stroke-width="17" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="M140 78 L116 178" stroke="{WHITE}" stroke-width="15" stroke-linecap="round"/>')

def g_gamepad():
    return (f'<path d="M76 84 H180 Q210 84 216 120 L224 164 Q227 190 200 190 Q182 190 168 172 H88 Q74 190 56 190 Q29 190 32 164 L40 120 Q46 84 76 84 Z" fill="{WHITE}"/>'
            f'<path d="M78 118 V150 M62 134 H94" stroke="{CUT}" stroke-width="12" stroke-linecap="round"/>'
            f'<circle cx="168" cy="120" r="9" fill="{CUT}"/><circle cx="190" cy="142" r="9" fill="{CUT}"/>')

def g_lock():
    return (f'<path d="M92 118 V92 C92 64, 164 64, 164 92 V118" fill="none" stroke="{WHITE}" stroke-width="17"/>'
            f'<rect x="64" y="112" width="128" height="92" rx="14" fill="{WHITE}"/>'
            f'<circle cx="128" cy="150" r="13" fill="{CUT}"/><rect x="121" y="156" width="14" height="24" rx="6" fill="{CUT}"/>')

def g_page(lines=True, label=None, label_fill="#D93A2B"):
    fold = f'<polygon points="168,52 206,90 168,90" fill="{CUT}"/>'
    body = (f'<path d="M76 48 H168 L204 84 V208 H76 Z" fill="{WHITE}"/>' + fold)
    if lines:
        for i, y in enumerate((118, 142, 166, 190)):
            body += f'<rect x="94" y="{y}" width="{92-(i%2)*26}" height="11" rx="5" fill="{CUT}"/>'
    if label:
        body += (f'<rect x="76" y="164" width="128" height="44" fill="{label_fill}"/>'
                 f'<text x="140" y="196" font-family="DejaVu Sans, Noto Sans, sans-serif" font-size="30" '
                 f'font-weight="bold" fill="{WHITE}" text-anchor="middle">{label}</text>')
    return body

def g_archive():
    return (f'<rect x="52" y="70" width="152" height="120" rx="12" fill="{WHITE}"/>'
            f'<rect x="52" y="70" width="152" height="34" rx="12" fill="{CUT}"/>'
            f'<rect x="110" y="92" width="36" height="30" rx="10" fill="{CUT}"/>'
            f'<rect x="120" y="101" width="16" height="14" rx="6" fill="{WHITE}"/>'
            f'<circle cx="128" cy="142" r="7" fill="{CUT}"/><circle cx="128" cy="162" r="7" fill="{CUT}"/><circle cx="128" cy="182" r="7" fill="{CUT}"/>')

def g_video():
    holes = "".join(f'<rect x="66" y="{y}" width="18" height="26" rx="5" fill="{CUT}"/>' for y in (84, 122, 160))
    holes += "".join(f'<rect x="172" y="{y}" width="18" height="26" rx="5" fill="{CUT}"/>' for y in (84, 122, 160))
    return (f'<rect x="52" y="66" width="152" height="124" rx="14" fill="{WHITE}"/>' + holes +
            f'<polygon points="112,104 112,152 156,128" fill="{CUT}"/>')

def g_wrench():
    return (f'<g transform="rotate(38 128 128)">'
            f'<rect x="116" y="104" width="24" height="96" rx="10" fill="{WHITE}"/>'
            f'<circle cx="128" cy="84" r="34" fill="{WHITE}"/>'
            f'<polygon points="128,42 152,66 138,84 118,84 104,66" fill="{CUT}"/></g>')

def g_sliders():
    s = ""
    for y, kx in ((92, 150), (128, 96), (164, 150)):
        s += (f'<rect x="56" y="{y-7}" width="144" height="14" rx="7" fill="{WHITE}"/>'
              f'<circle cx="{kx}" cy="{y}" r="17" fill="{WHITE}" stroke="{CUT}" stroke-width="7"/>')
    return s

def g_grid4():
    return "".join(f'<rect x="{x}" y="{y}" width="62" height="62" rx="14" fill="{WHITE}" opacity="{o}"/>'
                   for x, y, o in ((60, 60, 1), (134, 60, .72), (60, 134, .72), (134, 134, 1)))

def g_star(cx=168, cy=178, r=26):
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append(f"{cx+rr*math.cos(a):.1f},{cy+rr*math.sin(a):.1f}")
    return f'<polygon points="{" ".join(pts)}" fill="{WHITE}"/>'

def g_badge_down():
    return badge(182, 182, f'<path d="M182 158 V196 M166 182 L182 198 L198 182" stroke="{CUT}" stroke-width="11" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')

def g_badge_note():
    return badge(182, 182, f'<rect x="178" y="158" width="8" height="30" fill="{CUT}"/><path d="M186 158 C176 162 172 168 172 176 L186 172 Z" fill="{CUT}"/>'
                             f'<ellipse cx="166" cy="190" rx="11" ry="8" fill="{CUT}" transform="rotate(-18 166 190)"/>')

def g_badge_image():
    return badge(182, 182, f'<polygon points="160,198 178,176 188,188 196,180 206,198" fill="{CUT}"/>'
                             f'<circle cx="168" cy="168" r="6" fill="{CUT}"/>')

def g_badge_play():
    return badge(182, 182, f'<polygon points="172,166 172,198 198,182" fill="{CUT}"/>')

def g_badge_page():
    return badge(182, 182, "".join(f'<rect x="164" y="{y}" width="36" height="7" rx="3" fill="{CUT}"/>' for y in (166, 180, 194)))

# ---------------------------------------------------------------- símbolos das pastas
# Cada categoria de pasta tem o SEU pictograma branco sobre a frente azul
# (a letra K/engrenagem da imagem original era só referência de estilo).
def _star_pts(cx, cy, r, ri):
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else ri
        a = -math.pi / 2 + i * math.pi / 5
        pts.append(f"{cx+rr*math.cos(a):.1f},{cy+rr*math.sin(a):.1f}")
    return " ".join(pts)

FOLDER_SYMBOLS = {
    "": "",  # pasta genérica: frente limpa
    "home": (f'<polygon points="128,100 182,150 164,150 164,198 142,198 142,166 114,166 114,198 92,198 92,150 74,150" fill="{WHITE}"/>'),
    "download": (f'<rect x="119" y="98" width="18" height="58" rx="6" fill="{WHITE}"/>'
                 f'<polygon points="92,148 164,148 128,188" fill="{WHITE}"/>'
                 f'<rect x="80" y="194" width="96" height="13" rx="6" fill="{WHITE}"/>'),
    "document": (f'<path d="M92 96 H142 L166 120 V206 H92 Z" fill="{WHITE}"/>'
                 f'<polygon points="142,96 142,120 166,120" fill="{CUT}"/>'
                 f'<rect x="106" y="136" width="46" height="10" rx="5" fill="{CUT}"/>'
                 f'<rect x="106" y="158" width="46" height="10" rx="5" fill="{CUT}"/>'
                 f'<rect x="106" y="180" width="30" height="10" rx="5" fill="{CUT}"/>'),
    "music": (f'<rect x="142" y="98" width="13" height="78" fill="{WHITE}"/>'
              f'<path d="M155 98 C140 106 128 118 120 132 L120 108 C130 100 142 96 155 98 Z" fill="{WHITE}"/>'
              f'<ellipse cx="118" cy="182" rx="27" ry="20" fill="{WHITE}" transform="rotate(-18 118 182)"/>'),
    "image": (f'<polygon points="78,198 116,138 140,170 156,146 180,198" fill="{WHITE}"/>'
              f'<circle cx="104" cy="118" r="14" fill="{WHITE}"/>'),
    "video": (f'<polygon points="102,106 102,198 180,152" fill="{WHITE}"/>'),
    "star": (f'<polygon points="{_star_pts(128,152,52,22)}" fill="{WHITE}"/>'),
    "lock": (f'<path d="M106 148 V128 C106 104, 150 104, 150 128 V148" fill="none" stroke="{WHITE}" stroke-width="14"/>'
             f'<rect x="90" y="144" width="76" height="58" rx="12" fill="{WHITE}"/>'
             f'<circle cx="128" cy="166" r="9" fill="{CUT}"/><rect x="122" y="170" width="12" height="18" rx="5" fill="{CUT}"/>'),
    "search": (f'<circle cx="116" cy="144" r="34" fill="none" stroke="{WHITE}" stroke-width="15"/>'
               f'<path d="M142 170 L176 204" stroke="{WHITE}" stroke-width="18" stroke-linecap="round"/>'),
    "clock": (f'<circle cx="128" cy="152" r="48" fill="none" stroke="{WHITE}" stroke-width="13"/>'
              f'<path d="M128 152 V118 M128 152 L154 166" stroke="{WHITE}" stroke-width="12" stroke-linecap="round" fill="none"/>'),
    "share": (f'<path d="M128 122 L100 168 M128 122 L158 168" stroke="{WHITE}" stroke-width="11"/>'
              f'<circle cx="128" cy="108" r="15" fill="{WHITE}"/><circle cx="96" cy="178" r="15" fill="{WHITE}"/><circle cx="162" cy="178" r="15" fill="{WHITE}"/>'),
    "globe": (f'<circle cx="128" cy="152" r="50" fill="none" stroke="{WHITE}" stroke-width="11"/>'
              f'<ellipse cx="128" cy="152" rx="24" ry="50" fill="none" stroke="{WHITE}" stroke-width="9"/>'
              f'<path d="M78 152 H178 M86 124 H170 M86 180 H170" stroke="{WHITE}" stroke-width="9" fill="none"/>'),
}

def folder_body(symbol="", open_=False):
    rot = ' transform="rotate(-7 38 226)"' if open_ else ""
    back = (f'<path d="M46 92 V66 Q46 46 66 46 H114 Q132 46 144 58 L168 80 Q176 92 192 92 Z" fill="#EDF3FF" stroke="#C9DCFF" stroke-width="3"/>')
    front = (f'<g{rot}>'
             f'<rect x="32" y="94" width="196" height="140" rx="20" fill="#0A3D91" opacity=".25"/>'
             f'<rect x="30" y="86" width="196" height="140" rx="20" fill="url(#front0)"/>'
             f'<g clip-path="url(#frontclip0)">'
             f'<path d="M30 206 C96 228 164 198 226 160 V226 H30 Z" fill="{PALE}" opacity=".65"/>'
             f'<ellipse cx="90" cy="84" rx="120" ry="60" fill="#FFFFFF" opacity=".18"/></g>'
             f'{FOLDER_SYMBOLS[symbol]}</g>')
    return f'<rect x="48" y="230" width="164" height="9" rx="4" fill="#0A3D91" opacity=".16"/>{back}{front}'

# ---------------------------------------------------------------- ícones monocromáticos (ações/status)
def mono(glyph, title="Plasma6-Blue"):
    return svg("m", glyph.replace("currentColor", INK), title)

def write_mono(rel, glyph, title):
    write(rel, mono(glyph, title))

def stroke_arrow(d, color=INK, w=26):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'

A = "scalable/actions"; S = "scalable/status"; E = "scalable/emblems"
P = "scalable/places"; AP = "scalable/apps"; C = "scalable/categories"
D = "scalable/devices"; M = "scalable/mimetypes"

def build():
    if os.path.exists(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)

    # --- pastas: cada categoria com o seu pictograma sobre a frente azul
    folder_places = {
        "folder": "", "folder-home": "home", "user-home": "home",
        "folder-documents": "document", "folder-downloads": "download",
        "folder-music": "music", "folder-pictures": "image",
        "folder-videos": "video", "folder-favorites": "star",
        "folder-bookmarks": "star", "folder-locked": "lock",
        "folder-private": "lock", "folder-saved-search": "search",
        "folder-recent": "clock", "folder-history": "clock",
        "folder-remote": "globe", "folder-network": "globe",
        "folder-publicshare": "share", "folder-share": "share",
    }
    for name, sym in folder_places.items():
        write(f"{P}/{name}.svg", svg("0", folder_body(sym), name))
    write(f"{P}/folder-open.svg", svg("0", folder_body(open_=True), "Pasta aberta"))
    for name, glyph in [("user-desktop", g_monitor()),
                        ("user-trash", g_trash()), ("computer", g_monitor())]:
        write(f"{P}/{name}.svg", svg("1", tile("1", glyph), name))
    # Sem start-here aqui: quem fornece a logo do menu e o WalOS-Breeze
    # (herdado no index.theme), igual era com o Crystalline.

    # --- aplicativos
    app_glyphs = {
        "system-run": gear(128, 128, 74, 54) + f'<polygon points="118,110 118,146 148,128" fill="{WHITE}"/>',
        "preferences-system": gear(128, 128, 74, 54),
        "utilities-terminal": g_terminal(), "konsole": g_terminal(),
        "text-editor": g_page(), "org.kde.kate": g_page(),
        "internet-web-browser": g_globe(), "mail-message": g_envelope(),
        "x-office-calendar": g_calendar(), "accessories-calculator": g_calculator(),
        "multimedia-player": g_play(), "image-viewer": g_image(),
        "audio-x-generic": g_music(), "help-browser": g_help(),
        "system-file-manager": None,  # pasta-assinatura
        "system-software": badge(128, 128, f'<path d="M128 92 V142 M106 124 L128 146 L150 124" stroke="{CUT}" stroke-width="15" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'),
        # loja de aplicativos (Discover do Plasma e equivalentes)
        "org.kde.discover": g_store(), "software-center": g_store(),
        "applications-software": g_store(),
        # aplicativos comuns (nomes reais de .desktop) com desenho próprio
        "org.kde.okular": g_page(lines=False, label="PDF"),
        "libreoffice-calc": g_sheet(), "libreoffice-impress": g_present(),
        "libreoffice-draw": g_paint(), "gimp": g_paint(), "inkscape": g_pen(),
        "vlc": g_cone(), "obs": g_camera(), "steam": g_gamepad(),
        "discord": g_chat(), "telegram": g_chat(),
        "code": g_code(), "system-monitor": g_sliders(),
    }
    for name, glyph in app_glyphs.items():
        body = folder_body() if glyph is None else tile("2", glyph)
        write(f"{AP}/{name}.svg", svg("2" if glyph else "0", body, name))

    # --- categorias
    cat_glyphs = {
        "applications-all": g_grid4(), "applications-system": gear(128, 128, 72, 52),
        "preferences-system": g_sliders(), "internet": g_globe(),
        "multimedia": g_play(), "graphics": g_image(),
        "office": g_page(), "utilities-system": g_wrench(),
        "applications-software": g_store(),
        "settings": g_sliders(),
    }
    for name, glyph in cat_glyphs.items():
        write(f"{C}/{name}.svg", svg("3", tile("3", glyph), name))

    # --- dispositivos
    dev_glyphs = {
        "computer": g_monitor(), "drive-harddisk": g_drive(),
        "drive-removable-media": g_drive(), "printer": g_printer(),
        "input-keyboard": g_keyboard(), "input-mouse": g_mouse(),
        "audio-speakers": g_speaker(), "audio-card": g_speaker(),
    }
    for name, glyph in dev_glyphs.items():
        write(f"{D}/{name}.svg", svg("4", tile("4", glyph), name))

    # --- tipos MIME
    mime_glyphs = {
        "text-plain": g_page(), "text-x-generic": g_page(),
        "application-pdf": g_page(lines=False, label="PDF") + f'<rect x="94" y="118" width="92" height="11" rx="5" fill="{CUT}"/><rect x="94" y="142" width="64" height="11" rx="5" fill="{CUT}"/>',
        "image-x-generic": g_image(), "image-png": g_image(), "image-jpeg": g_image(),
        "video-x-generic": g_video(), "audio-x-generic": g_music(),
        "application-zip": g_archive(), "application-x-compressed": g_archive(),
        "inode-directory": None,
    }
    for name, glyph in mime_glyphs.items():
        body = folder_body() if glyph is None else tile("5", glyph)
        write(f"{M}/{name}.svg", svg("5" if glyph else "0", body, name))

    # --- ações (monocromático, sem placa)
    actions = {
        "go-home": f'<polygon points="128,72 208,136 182,136 182,206 148,206 148,162 108,162 108,206 74,206 74,136 48,136" fill="{INK}"/>',
        "go-next": stroke_arrow("M96 64 L168 128 L96 192"),
        "go-previous": stroke_arrow("M160 64 L88 128 L160 192"),
        "go-up": stroke_arrow("M64 160 L128 88 L192 160"),
        "list-add": stroke_arrow("M128 64 V192 M64 128 H192"),
        "list-remove": stroke_arrow("M64 128 H192"),
        "dialog-ok": stroke_arrow("M56 132 L108 184 L200 76"),
        "dialog-cancel": stroke_arrow("M72 72 L184 184 M184 72 L72 184"),
        "document-save": (f'<path d="M62 52 H158 L202 96 V204 H62 Z" fill="{INK}"/>'
                          f'<rect x="88" y="52" width="84" height="52" fill="white"/>'
                          f'<rect x="92" y="134" width="76" height="58" rx="6" fill="white"/>'),
        "document-open": None,  # pasta-assinatura (defs próprias, tratado abaixo)
        "edit-copy": (f'<rect x="88" y="66" width="108" height="122" rx="14" fill="none" stroke="{INK}" stroke-width="20"/>'
                      f'<rect x="60" y="92" width="108" height="122" rx="14" fill="{INK}"/>'),
        "edit-paste": (f'<rect x="66" y="60" width="124" height="140" rx="14" fill="{INK}"/>'
                       f'<rect x="104" y="44" width="48" height="30" rx="10" fill="{INK}"/>'
                       f'<rect x="84" y="96" width="88" height="12" rx="6" fill="white"/><rect x="84" y="126" width="62" height="12" rx="6" fill="white"/>'),
        "view-refresh": (f'<path d="M196 128 A68 68 0 1 1 176 72" fill="none" stroke="{INK}" stroke-width="24" stroke-linecap="round"/>'
                         f'<polygon points="176,34 206,74 160,84" fill="{INK}"/>'),
        "zoom-in": (f'<circle cx="112" cy="112" r="64" fill="none" stroke="{INK}" stroke-width="24"/>'
                    f'<path d="M160 160 L210 210" stroke="{INK}" stroke-width="28" stroke-linecap="round"/>'
                    f'<path d="M112 80 V144 M80 112 H144" stroke="{INK}" stroke-width="20" stroke-linecap="round"/>'),
        "edit-find": (f'<circle cx="112" cy="112" r="64" fill="none" stroke="{INK}" stroke-width="24"/>'
                      f'<path d="M160 160 L210 210" stroke="{INK}" stroke-width="28" stroke-linecap="round"/>'),
        "window-close": stroke_arrow("M72 72 L184 184 M184 72 L72 184"),
        "favorite": None,
        "download": stroke_arrow("M128 48 V168 M72 122 L128 178 L184 122 M52 204 H204"),
    }
    for name, glyph in actions.items():
        if glyph is None:
            continue
        write_mono(f"{A}/{name}.svg", glyph, name)
    write(f"{A}/document-open.svg", svg("0", f'<g transform="translate(0 18)">{folder_body()}</g>', "document-open"))

    # --- status
    status = {
        "battery": (f'<rect x="48" y="88" width="152" height="80" rx="18" fill="none" stroke="{INK}" stroke-width="16"/>'
                    f'<rect x="200" y="112" width="18" height="32" rx="6" fill="{INK}"/>'
                    f'<rect x="64" y="104" width="92" height="48" rx="8" fill="{INK}"/>'),
        "network-wired": (f'<rect x="56" y="84" width="144" height="88" rx="14" fill="{INK}"/>'
                          f'<rect x="76" y="104" width="104" height="12" rx="6" fill="white"/>'
                          f'<rect x="76" y="130" width="72" height="12" rx="6" fill="white"/>'
                          f'<rect x="114" y="172" width="28" height="34" fill="{INK}"/>'),
        "network-wireless": "".join(
            f'<path d="M{128-r} {196-r} A{r} {r} 0 0 1 {128+r} {196-r}" fill="none" stroke="{INK}" stroke-width="17" stroke-linecap="round"/>'
            for r in (34, 62, 90)) + f'<circle cx="128" cy="198" r="13" fill="{INK}"/>',
        "audio-volume-high": (f'<polygon points="52,104 96,104 148,60 148,196 96,152 52,152" fill="{INK}"/>'
                              f'<path d="M168 92 C188 110, 188 146, 168 164 M188 72 C218 100, 218 156, 188 184" fill="none" stroke="{INK}" stroke-width="17" stroke-linecap="round"/>'),
        "security-lock": (f'<path d="M92 118 V92 C92 60, 164 60, 164 92 V118" fill="none" stroke="{INK}" stroke-width="20"/>'
                          f'<rect x="60" y="112" width="136" height="96" rx="16" fill="{INK}"/>'
                          f'<circle cx="128" cy="152" r="14" fill="white"/><rect x="121" y="158" width="14" height="24" rx="6" fill="white"/>'),
        "dialog-information": (f'<circle cx="128" cy="128" r="84" fill="{INK}"/>'
                               f'<rect x="117" y="108" width="22" height="66" rx="10" fill="white"/>'
                               f'<circle cx="128" cy="86" r="13" fill="white"/>'),
        "dialog-warning": (f'<polygon points="128,52 216,200 40,200" fill="{INK}"/>'
                           f'<rect x="117" y="112" width="22" height="52" rx="10" fill="white"/>'
                           f'<circle cx="128" cy="180" r="12" fill="white"/>'),
    }
    for name, glyph in status.items():
        write_mono(f"{S}/{name}.svg", glyph, name)

    # --- emblemas
    star = []
    for i in range(10):
        r = 78 if i % 2 == 0 else 34
        a = -math.pi / 2 + i * math.pi / 5
        star.append(f"{128+r*math.cos(a):.1f},{128+r*math.sin(a):.1f}")
    write_mono(f"{E}/emblem-favorite.svg", f'<polygon points="{" ".join(star)}" fill="{INK}"/>', "emblem-favorite")
    write_mono(f"{E}/emblem-download.svg", stroke_arrow("M128 48 V168 M72 122 L128 178 L184 122 M52 208 H204"), "emblem-download")
    write_mono(f"{E}/emblem-symbolic-link.svg", stroke_arrow("M96 160 C96 100, 150 84, 196 84 M168 58 L198 82 L172 110"), "emblem-symbolic-link")

    # favorite como ação também (estrela)
    write_mono(f"{A}/favorite.svg", f'<polygon points="{" ".join(star)}" fill="{INK}"/>', "favorite")

    # --- aliases comuns do Plasma/KF6 (cópias, portáteis p/ zip)
    aliases = [
        (f"{P}/folder.svg", f"{P}/inode-directory.svg"),
        (f"{P}/folder-open.svg", f"{P}/folder-open-documents.svg"),
        (f"{AP}/text-editor.svg", f"{AP}/accessories-text-editor.svg"),
        (f"{AP}/utilities-terminal.svg", f"{AP}/org.kde.konsole.svg"),
        (f"{AP}/internet-web-browser.svg", f"{AP}/firefox.svg"),
        (f"{AP}/internet-web-browser.svg", f"{AP}/org.mozilla.firefox.svg"),
        (f"{AP}/system-file-manager.svg", f"{AP}/org.kde.dolphin.svg"),
        (f"{AP}/system-file-manager.svg", f"{AP}/system-folder.svg"),
        (f"{AP}/mail-message.svg", f"{AP}/org.kde.kmail.svg"),
        (f"{AP}/preferences-system.svg", f"{AP}/org.kde.systemsettings.svg"),
        (f"{AP}/preferences-system.svg", f"{AP}/system-settings.svg"),
        (f"{D}/drive-harddisk.svg", f"{D}/drive-harddisk-usb.svg"),
        (f"{M}/text-plain.svg", f"{M}/application-x-generic.svg"),
        # --- loja de aplicativos: todos os nomes comuns de .desktop p/ não quebrar
        (f"{AP}/org.kde.discover.svg", f"{AP}/gnome-software.svg"),
        (f"{AP}/org.kde.discover.svg", f"{AP}/org.gnome.Software.svg"),
        (f"{AP}/org.kde.discover.svg", f"{AP}/mintinstall.svg"),
        (f"{AP}/org.kde.discover.svg", f"{AP}/synaptic.svg"),
        (f"{AP}/org.kde.discover.svg", f"{AP}/pamac.svg"),
        (f"{AP}/org.kde.discover.svg", f"{AP}/discover.svg"),
        (f"{AP}/org.kde.discover.svg", f"{AP}/software-center.svg"),
        (f"{AP}/org.kde.discover.svg", f"{AP}/io.elementary.appcenter.svg"),
        (f"{AP}/org.kde.discover.svg", f"{AP}/package-manager.svg"),
        # --- navegador / correio
        (f"{AP}/internet-web-browser.svg", f"{AP}/chromium.svg"),
        (f"{AP}/internet-web-browser.svg", f"{AP}/chromium-browser.svg"),
        (f"{AP}/internet-web-browser.svg", f"{AP}/google-chrome.svg"),
        (f"{AP}/internet-web-browser.svg", f"{AP}/google-chrome-stable.svg"),
        (f"{AP}/internet-web-browser.svg", f"{AP}/epiphany.svg"),
        (f"{AP}/internet-web-browser.svg", f"{AP}/org.gnome.Epiphany.svg"),
        (f"{AP}/mail-message.svg", f"{AP}/thunderbird.svg"),
        (f"{AP}/mail-message.svg", f"{AP}/org.mozilla.Thunderbird.svg"),
        (f"{AP}/mail-message.svg", f"{AP}/evolution.svg"),
        (f"{AP}/mail-message.svg", f"{AP}/kmail.svg"),
        # --- escritório / editor / PDF
        (f"{AP}/text-editor.svg", f"{AP}/libreoffice-writer.svg"),
        (f"{AP}/text-editor.svg", f"{AP}/gedit.svg"),
        (f"{AP}/text-editor.svg", f"{AP}/org.gnome.TextEditor.svg"),
        (f"{AP}/text-editor.svg", f"{AP}/mousepad.svg"),
        (f"{AP}/org.kde.okular.svg", f"{AP}/okular.svg"),
        (f"{AP}/org.kde.okular.svg", f"{AP}/evince.svg"),
        (f"{AP}/org.kde.okular.svg", f"{AP}/org.gnome.Evince.svg"),
        (f"{AP}/accessories-calculator.svg", f"{AP}/gnome-calculator.svg"),
        (f"{AP}/accessories-calculator.svg", f"{AP}/org.gnome.Calculator.svg"),
        (f"{AP}/x-office-calendar.svg", f"{AP}/gnome-calendar.svg"),
        (f"{AP}/x-office-calendar.svg", f"{AP}/org.gnome.Calendar.svg"),
        # --- arquivos / terminal / configurações / monitor
        (f"{AP}/system-file-manager.svg", f"{AP}/nautilus.svg"),
        (f"{AP}/system-file-manager.svg", f"{AP}/org.gnome.Nautilus.svg"),
        (f"{AP}/system-file-manager.svg", f"{AP}/thunar.svg"),
        (f"{AP}/system-file-manager.svg", f"{AP}/pcmanfm.svg"),
        (f"{AP}/utilities-terminal.svg", f"{AP}/gnome-terminal.svg"),
        (f"{AP}/utilities-terminal.svg", f"{AP}/alacritty.svg"),
        (f"{AP}/utilities-terminal.svg", f"{AP}/xfce4-terminal.svg"),
        (f"{AP}/utilities-terminal.svg", f"{AP}/kitty.svg"),
        (f"{AP}/preferences-system.svg", f"{AP}/gnome-control-center.svg"),
        (f"{AP}/preferences-system.svg", f"{AP}/xfce4-settings-manager.svg"),
        (f"{AP}/system-monitor.svg", f"{AP}/plasma-systemmonitor.svg"),
        (f"{AP}/system-monitor.svg", f"{AP}/org.kde.plasma-systemmonitor.svg"),
        (f"{AP}/system-monitor.svg", f"{AP}/gnome-system-monitor.svg"),
        # --- mídia / imagem / código / bate-papo / ajuda
        (f"{AP}/image-viewer.svg", f"{AP}/eog.svg"),
        (f"{AP}/image-viewer.svg", f"{AP}/loupe.svg"),
        (f"{AP}/image-viewer.svg", f"{AP}/org.gnome.Loupe.svg"),
        (f"{AP}/image-viewer.svg", f"{AP}/gwenview.svg"),
        (f"{AP}/multimedia-player.svg", f"{AP}/totem.svg"),
        (f"{AP}/multimedia-player.svg", f"{AP}/org.gnome.Totem.svg"),
        (f"{AP}/gimp.svg", f"{AP}/org.gimp.GIMP.svg"),
        (f"{AP}/code.svg", f"{AP}/org.visualstudio.code.svg"),
        (f"{AP}/discord.svg", f"{AP}/org.telegram.desktop.svg"),
        (f"{AP}/help-browser.svg", f"{AP}/yelp.svg"),
        (f"{AP}/help-browser.svg", f"{AP}/org.gnome.Yelp.svg"),
        (f"{AP}/steam.svg", f"{AP}/steam-native.svg"),
    ]
    for src, dst in aliases:
        sp, dp = os.path.join(OUT, src), os.path.join(OUT, dst)
        if os.path.exists(sp):
            os.makedirs(os.path.dirname(dp), exist_ok=True)
            shutil.copyfile(sp, dp)

    index_theme()
    print(f"Tema gerado em {OUT}: {sum(len(fs) for _,_,fs in os.walk(OUT))} arquivos")

def index_theme():
    dirs = []
    for base in ("places", "apps", "categories", "devices", "mimetypes", "actions", "status", "emblems"):
        dirs.append(f"scalable/{base}")
    sections = "\n".join(
        f"[scalable/{b}]\nSize=256\nType=Scalable\nMinSize=16\nMaxSize=256\nContext={b.capitalize()}\n"
        for b in ("places", "apps", "categories", "devices", "mimetypes", "actions", "status", "emblems"))
    content = f"""[Icon Theme]
Name={THEME_NAME}
Name[pt_BR]=Plasma 6 Azul
Comment=Ícones azuis arredondados no estilo do Plasma 6 (pasta-assinatura com engrenagem e K)
Comment[pt_BR]=Ícones azuis arredondados no estilo do Plasma 6 (pasta-assinatura com engrenagem e K)
Comment[en]=Rounded blue icons in the Plasma 6 style (signature folder with gear and K emblem)
Inherits=WalOS-Breeze,breeze,hicolor
Example=folder
Directories={",".join(dirs)}

{sections}"""
    with open(os.path.join(OUT, "index.theme"), "w", encoding="utf-8") as f:
        f.write(content)

if __name__ == "__main__":
    build()
