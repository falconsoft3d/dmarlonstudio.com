#!/usr/bin/env python3
"""Obra de ejemplo 3: el proyecto eléctrico de una casa de una planta (160 m²).

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que hacen la obra entera con la
propia app: los planos de la instalación (distribución, alumbrado, tomas, canalizaciones, esquema
unifilar, derivación individual y puesta a tierra, leyenda), el presupuesto medido desde los planos
(los mecanismos y las luminarias se cuentan por su nombre BIM; los cables, por la longitud de cada
circuito), la programación, la memoria con el cálculo de los circuitos y los cuadros en Excel.

    python3 scripts/examples/casa_electrica.py <carpeta de salida> <idioma es|en>
    python3 scripts/examples/casa_electrica.py <carpeta de salida> <idioma es|en> build2
    python3 scripts/examples/casa_electrica.py <carpeta de salida> <idioma es|en> docs

El cálculo sigue el Reglamento Electrotécnico para Baja Tensión (ITC-BT-15, 19, 25 y 26): la previsión
de cargas de cada circuito (I = n · Ia · Fs · Fu), su protección, la sección por intensidad y por caída
de tensión y la resistencia de la puesta a tierra.
"""
import json, math, os, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "casa-electrica"
NAME = T("Casa de una planta: proyecto eléctrico", "Single-storey house: electrical design")

# ------------------------------------------------------------------ la casa (metros; ejes de los muros)
W, D = 16.0, 10.0
H = 2.70                      # altura libre
EXT, INT = 0.25, 0.10         # espesores: fachada y tabique
def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
def area(p): return abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))) / 2
def centroid(p):
    xs = [q[0] for q in p]; ys = [q[1] for q in p]
    return ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2)

ROOMS = [   # nombre, polígono, zona (día o noche)
    (T("Dormitorio principal", "Main bedroom"), rect(0, 5.6, 4.2, 10), "n"),
    (T("Baño principal", "Main bathroom"), rect(4.2, 7.6, 7.2, 10), "n"),
    (T("Baño", "Bathroom"), rect(4.2, 5.6, 7.2, 7.6), "n"),
    (T("Pasillo", "Hallway"), rect(0, 4.4, 7.2, 5.6), "n"),
    (T("Dormitorio 2", "Bedroom 2"), rect(0, 0, 3.6, 4.4), "n"),
    (T("Dormitorio 3", "Bedroom 3"), rect(3.6, 0, 7.2, 4.4), "n"),
    (T("Vestíbulo", "Entrance hall"), rect(7.2, 0, 9.6, 5.6), "d"),
    (T("Despacho", "Study"), rect(9.6, 0, 13.2, 3.0), "d"),
    (T("Lavadero", "Laundry"), rect(13.2, 0, 16, 3.0), "d"),
    (T("Cocina", "Kitchen"), rect(9.6, 3.0, 16, 5.6), "d"),
    (T("Salón comedor", "Living and dining"), rect(7.2, 5.6, 16, 10), "d"),
]
BUILT = round(sum(area(r[1]) for r in ROOMS), 2)

SEG0 = [0, W, W + D, 2 * W + D]
def at(seg, off): return round(SEG0[seg] + off, 3)
def door(at_, w, h=2.1, op="simple", sd=0, hg=False):
    d = {"k": "door", "op": op, "at": at_, "w": w, "h": h}
    if sd: d["sd"] = -1
    if hg: d["hg"] = "e"
    return d
def window(at_, w, h=1.2, sill=0.9, op="double"): return {"k": "window", "op": op, "at": at_, "w": w, "h": h, "sill": sill}

FACADE = rect(0, 0, W, D)
FACADE_OPS = [window(at(0, 1.8), 1.2), window(at(0, 5.4), 1.2), door(at(0, 8.4), 1.0, 2.1),
              window(at(0, 11.4), 1.2), window(at(0, 14.6), 0.8, 1.0, 1.1, "single"),
              window(at(1, 4.3), 1.2, 1.0, 1.1), window(at(1, 8.0), 1.6),
              window(at(2, 2.2), 1.5), door(at(2, 6.4), 2.4, 2.1, "sliding"), window(at(2, 10.3), 0.6, 0.6, 1.5, "single"), window(at(2, 13.9), 1.5)]
PARTS = [   # tabiques: eje y huecos de paso (desplazamiento desde el primer punto, ancho)
    ([(0, 4.4), (7.2, 4.4)], [(2.8, 0.8), (4.4, 0.8)]),
    ([(3.6, 0), (3.6, 4.4)], []),
    ([(0, 5.6), (7.2, 5.6)], [(3.6, 0.8), (5.0, 0.7)]),
    ([(4.2, 5.6), (4.2, 10)], [(3.2, 0.7)]),
    ([(4.2, 7.6), (7.2, 7.6)], []),
    ([(7.2, 0), (7.2, 10)], [(5.0, 1.0)]),
    ([(9.6, 0), (9.6, 5.6)], [(1.5, 0.8), (4.3, 0.8)]),
    ([(9.6, 3.0), (16, 3.0)], [(5.0, 0.8)]),
    ([(13.2, 0), (13.2, 3.0)], []),
    ([(7.2, 5.6), (9.6, 5.6)], [(1.2, 0.9)]),
]

# ------------------------------------------------------------------ JSON del CAD
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def wall(pts, th, h, ops=(), closed=False, l="Muros", mat=None, g=None):
    e = {"t": "wall", "p": P(pts), "hz": h, "l": l, "xd": {"th": th, "ops": list(ops)}}
    if closed: e["cl"] = True
    if mat: e["mt"] = mat
    if g: e["g"] = g
    return e
def pline(pts, l, closed=True, hz=0, z=0, mat=None, g=None, c=None, pt=0):
    e = {"t": "polyline", "p": P(pts), "l": l}
    if closed: e["cl"] = True
    if pt: e["pt"] = pt
    if hz: e["hz"] = hz
    if z: e["z"] = z
    if mat: e["mt"] = mat
    if g: e["g"] = g
    if c: e["c"] = c
    return e
def line(a, b, l, c=None):
    e = {"t": "line", "p": P([a, b]), "l": l}
    if c: e["c"] = c
    return e
def text(x, y, s, h, l="Textos", rot=0):
    e = {"t": "text", "p": P([(x, y)]), "x": s, "h": h, "l": l}
    if rot: e["rot"] = rot
    return e
def circle(x, y, r, l, g=None):
    e = {"t": "circle", "p": P([(x, y)]), "r": r, "l": l}
    if g: e["g"] = g
    return e
def arc(x, y, r, a0, a1, l, g=None):
    e = {"t": "arc", "p": P([(x, y)]), "r": r, "a0": a0, "a1": a1, "l": l}
    if g: e["g"] = g
    return e
def dim(a, b, through, l="Cotas"): return {"t": "dim", "p": P([a, b, through]), "l": l}
def box(cx, cy, w, d): return rect(cx - w / 2, cy - d / 2, cx + w / 2, cy + d / 2)
def plan(layers, ents, message=""): return {"message": message, "ops": layers + [{"op": "add", "entities": ents}]}
def num(v, d=2):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t

def shell(lw="Muros", lp="Tabiques", labels=True, sub=False, h=0.2, lt="Recintos (nombres)"):
    """Los muros con sus huecos y los nombres de los recintos: la base de cada plano."""
    e = [wall(FACADE, EXT, H, FACADE_OPS, closed=True, l=lw)]
    for pts, holes in PARTS:
        e.append(wall(pts, INT, H, [door(off, w, 2.03) for off, w in holes], l=lp))
    if labels:
        for name, poly, _ in ROOMS:
            cx, cy = centroid(poly)
            y0 = min(q[1] for q in poly)
            # en los planos de la instalación, el nombre va abajo, lejos de las luminarias del centro
            yl = cy + 0.12 if sub else (y0 + 0.14 if cy - y0 < 1.0 else cy - 0.75)
            e.append(text(cx - len(name) * h * 0.26, yl, name, h, lt))
            if sub: e.append(text(cx - 0.45, cy - h * 1.3, f"{num(area(poly))} m²", h * 0.8, lt))
    return e

# ------------------------------------------------------------------ los símbolos (cada uno, con su nombre BIM en el primer objeto)
B_DOWN = T("Downlight LED empotrado", "Recessed LED downlight")
B_CEIL = T("Plafón LED de techo", "LED ceiling light")
B_PEND = T("Lámpara colgante", "Pendant light")
B_WALL = T("Aplique de pared", "Wall light")
B_SW = T("Interruptor", "Switch")
B_SW2 = T("Conmutador", "Two-way switch")
B_SMOKE = T("Detector de humo", "Smoke alarm")
B_FAN = T("Extractor de baño", "Bathroom exhaust fan")
B_SOCK = T("Toma de corriente 16 A", "16 A receptacle")
B_WET = T("Toma de zona húmeda", "Wet-area receptacle")
B_S25 = T("Toma de 25 A", "25 A receptacle")
B_PANEL = T("Cuadro general de mando y protección", "Main distribution board")
B_CPM = T("Caja de protección y medida", "Meter and service box")
B_HPU = T("Bomba de calor (unidad exterior)", "Heat pump (outdoor unit)")
B_IDU = T("Unidad interior de pared", "Wall-mounted indoor unit")
B_WH = T("Termo eléctrico 100 l", "100 l electric water heater")
B_ROD = T("Pica de tierra", "Earth rod")
B_PIT = T("Arqueta de puesta a tierra", "Earthing pit")

def sym_light(kind, x, y, l, ang=90):
    if kind == "down": return [circle(x, y, 0.13, l, B_DOWN), circle(x, y, 0.05, l)]
    if kind == "ceil": return [circle(x, y, 0.2, l, B_CEIL), line((x - 0.14, y - 0.14), (x + 0.14, y + 0.14), l), line((x - 0.14, y + 0.14), (x + 0.14, y - 0.14), l)]
    if kind == "pend": return [circle(x, y, 0.17, l, B_PEND), circle(x, y, 0.07, l), line((x, y + 0.17), (x, y + 0.34), l)]
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))     # aplique: medio círculo hacia ang
    return [arc(x, y, 0.16, ang - 90, ang + 90, l, B_WALL), line((x - 0.16 * s, y + 0.16 * c), (x + 0.16 * s, y - 0.16 * c), l),
            line((x, y), (x + 0.16 * c, y + 0.16 * s), l)]
def sym_switch(x, y, l, two=False):
    e = [circle(x, y, 0.07, l, B_SW2 if two else B_SW), line((x + 0.05, y + 0.05), (x + 0.2, y + 0.2), l), line((x + 0.2, y + 0.2), (x + 0.26, y + 0.14), l)]
    if two: e += [line((x - 0.05, y - 0.05), (x - 0.2, y - 0.2), l), line((x - 0.2, y - 0.2), (x - 0.26, y - 0.14), l)]
    return e
def sym_smoke(x, y, l): return [circle(x, y, 0.17, l, B_SMOKE), text(x - 0.12, y - 0.05, T("DH", "SA"), 0.1, l)]
def sym_fan(x, y, l): return [pline(box(x, y, 0.34, 0.34), l, g=B_FAN), circle(x, y, 0.12, l), line((x - 0.12, y), (x + 0.12, y), l)]
def sym_socket(kind, x, y, ang, l):
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    b = {"gen": B_SOCK, "wet": B_WET, "25": B_S25}[kind]
    e = [arc(x, y, 0.14, ang - 90, ang + 90, l, b), line((x - 0.14 * s, y + 0.14 * c), (x + 0.14 * s, y - 0.14 * c), l),
         line((x + 0.14 * c, y + 0.14 * s), (x + 0.26 * c, y + 0.26 * s), l)]
    if kind == "wet": e.append(arc(x, y, 0.07, ang - 90, ang + 90, l))
    if kind == "25":
        mx, my = x + 0.22 * c, y + 0.22 * s
        e.append(line((mx - 0.07 * s, my + 0.07 * c), (mx + 0.07 * s, my - 0.07 * c), l))
    return e

# ------------------------------------------------------------------ la instalación: los puntos de cada circuito
# Alumbrado: (circuito, tipo, x, y, ángulo de los apliques)
LIGHTS = [
    ("C1", "down", 8.4, 1.8), ("C1", "down", 8.4, 3.9),                                                  # vestíbulo
    ("C1", "down", 8.2, 7.0), ("C1", "down", 9.7, 7.0), ("C1", "down", 11.2, 7.0),                       # estar
    ("C1", "down", 8.2, 8.8), ("C1", "down", 9.7, 8.8), ("C1", "down", 11.2, 8.8),
    ("C1", "pend", 13.8, 7.7),                                                                           # comedor
    ("C1", "down", 10.7, 3.95), ("C1", "down", 10.7, 5.0), ("C1", "down", 14.9, 3.95), ("C1", "down", 14.9, 5.0),   # cocina
    ("C1", "pend", 12.4, 4.62), ("C1", "pend", 13.6, 4.62),                                              # isla
    ("C1", "ceil", 11.4, 1.5), ("C1", "ceil", 14.6, 1.5),                                                # despacho y lavadero
    ("C1", "wall", 7.8, -0.3, 270), ("C1", "wall", 9.0, -0.3, 270),                                      # porche de entrada
    ("C1", "wall", 8.0, 10.3, 90), ("C1", "wall", 11.2, 10.3, 90),                                       # terraza
    ("C6", "down", 1.4, 5.0), ("C6", "down", 3.6, 5.0), ("C6", "down", 5.8, 5.0),                        # pasillo
    ("C6", "ceil", 2.1, 7.8), ("C6", "ceil", 1.8, 2.4), ("C6", "ceil", 5.4, 2.4),                        # dormitorios
    ("C6", "down", 5.7, 8.3), ("C6", "down", 5.7, 9.4), ("C6", "wall", 7.07, 8.9, 180),                  # baño principal
    ("C6", "down", 5.3, 6.5), ("C6", "down", 6.3, 6.5), ("C6", "wall", 7.07, 6.05, 180),                 # baño
]
SMOKE = [("C1", 10.45, 7.9), ("C6", 2.1, 8.9), ("C6", 1.8, 3.3), ("C6", 5.4, 3.3), ("C6", 2.5, 5.0)]
FANS = [("C6", 4.9, 9.45), ("C6", 6.8, 7.25)]
SWITCHES = [   # (circuito, conmutador, x, y, las luces que manda)
    ("C1", True, 7.55, 0.3, [(8.4, 1.8), (8.4, 3.9)]), ("C1", True, 9.05, 5.4, [(8.4, 3.9)]),
    ("C1", False, 9.25, 0.3, [(7.8, -0.3), (9.0, -0.3)]),
    ("C1", False, 9.05, 5.85, [(8.2, 7.0), (9.7, 7.0), (11.2, 7.0)]), ("C1", False, 9.25, 5.85, [(8.2, 8.8), (9.7, 8.8), (11.2, 8.8)]),
    ("C1", False, 15.75, 6.0, [(13.8, 7.7)]), ("C1", False, 11.0, 9.75, [(8.0, 10.3), (11.2, 10.3)]),
    ("C1", False, 9.75, 3.65, [(10.7, 3.95), (10.7, 5.0), (14.9, 3.95), (14.9, 5.0)]), ("C1", False, 9.75, 3.4, [(12.4, 4.62), (13.6, 4.62)]),
    ("C1", False, 9.75, 0.85, [(11.4, 1.5)]), ("C1", False, 14.0, 2.8, [(14.6, 1.5)]),
    ("C6", True, 6.95, 4.65, [(5.8, 5.0), (3.6, 5.0), (1.4, 5.0)]), ("C6", True, 0.35, 5.35, [(1.4, 5.0)]),
    ("C6", False, 3.05, 5.85, [(2.1, 7.8)]), ("C6", False, 2.2, 4.15, [(1.8, 2.4)]), ("C6", False, 3.85, 4.15, [(5.4, 2.4)]),
    ("C6", False, 4.35, 8.2, [(5.7, 8.3), (5.7, 9.4), (4.9, 9.45)]), ("C6", False, 4.35, 7.95, [(7.07, 8.9)]),
    ("C6", False, 5.55, 5.75, [(5.3, 6.5), (6.3, 6.5), (6.8, 7.25)]), ("C6", False, 5.75, 5.75, [(7.07, 6.05)]),
]
# Tomas: (circuito, tipo, x, y, ángulo hacia el recinto)
SOCKETS = [
    ("C2", "gen", 7.33, 2.8, 0),                                                                         # vestíbulo
    ("C2", "gen", 7.33, 6.8, 0), ("C2", "gen", 7.33, 9.2, 0), ("C2", "gen", 9.4, 5.73, 90), ("C2", "gen", 10.6, 5.73, 90),
    ("C2", "gen", 11.6, 9.82, 270), ("C2", "gen", 15.82, 9.2, 180),                                      # salón comedor
    ("C2", "gen", 9.73, 2.5, 0), ("C2", "gen", 10.2, 0.2, 90), ("C2", "gen", 12.4, 0.2, 90), ("C2", "gen", 13.07, 2.0, 180),   # despacho
    ("C2", "gen", 9.73, 5.2, 0), ("C2", "gen", 11.0, 3.13, 90),                                          # cocina: frigorífico y campana
    ("C7", "gen", 0.2, 6.75, 0), ("C7", "gen", 0.2, 8.85, 0), ("C7", "gen", 4.07, 6.8, 180), ("C7", "gen", 1.5, 5.73, 90),   # dormitorio principal
    ("C7", "gen", 0.2, 2.15, 0), ("C7", "gen", 3.0, 0.2, 90), ("C7", "gen", 3.47, 2.4, 180),             # dormitorio 2
    ("C7", "gen", 7.07, 2.6, 180), ("C7", "gen", 3.73, 1.5, 0), ("C7", "gen", 6.6, 0.2, 90),             # dormitorio 3
    ("C7", "gen", 0.2, 5.0, 0),                                                                          # pasillo
    ("C5", "wet", 7.07, 9.45, 180), ("C5", "wet", 7.07, 6.6, 180),                                       # baños
    ("C5", "wet", 10.4, 3.13, 90), ("C5", "wet", 12.8, 3.13, 90), ("C5", "wet", 15.82, 4.6, 180),        # encimera
    ("C3", "25", 11.6, 3.13, 90), ("C3", "25", 13.4, 3.13, 90),                                          # placa y horno
    ("C4.1", "gen", 13.65, 0.2, 90), ("C4.2", "gen", 15.82, 3.6, 180), ("C4.3", "gen", 15.45, 2.87, 270),   # lavadora, lavavajillas y termo
    ("C10", "gen", 14.25, 0.2, 90),                                                                      # secadora
]
HPU = (16.5, 6.45)            # la bomba de calor, fuera, en la fachada este
IDU = [(7.4, 8.0, 0), (0.75, 5.78, 90), (0.25, 3.1, 0), (7.02, 3.4, 180)]   # unidades interiores: salón y dormitorios
WH = (15.6, 2.0)              # el termo, en el lavadero
PANEL = (7.35, 1.2)           # el cuadro, en el vestíbulo junto a la entrada
LABEL_D = {"C1": 1, "C6": 1}

CIRC = {   # código: nombre, Ia por punto (W), Fs, Fu, PIA (A), sección (mm²), tubo (mm), diferencial, AFDD, color
    "C1": (T("Alumbrado de la zona de día", "Day-zone lighting"), 200, 0.75, 0.5, 10, 1.5, 16, "ID1", False, 2),
    "C6": (T("Alumbrado de la zona de noche", "Night-zone lighting"), 200, 0.75, 0.5, 10, 1.5, 16, "ID1", True, 30),
    "C2": (T("Tomas de uso general (día)", "General receptacles (day)"), 3450, 0.2, 0.25, 16, 2.5, 20, "ID1", False, 4),
    "C7": (T("Tomas de uso general (noche)", "General receptacles (night)"), 3450, 0.2, 0.25, 16, 2.5, 20, "ID1", True, 140),
    "C3": (T("Cocina y horno", "Cooktop and oven"), 5400, 0.5, 0.75, 25, 6, 25, "ID2", False, 1),
    "C4.1": (T("Lavadora", "Washing machine"), 3450, 1, 0.75, 16, 2.5, 20, "ID2", False, 6),
    "C4.2": (T("Lavavajillas", "Dishwasher"), 3450, 1, 0.75, 16, 2.5, 20, "ID2", False, 6),
    "C4.3": (T("Termo eléctrico", "Water heater"), 3450, 1, 0.75, 16, 2.5, 20, "ID2", False, 6),
    "C10": (T("Secadora", "Dryer"), 3450, 1, 0.75, 16, 2.5, 20, "ID2", False, 6),
    "C5": (T("Baños y encimera de la cocina", "Bathrooms and kitchen worktop"), 3450, 0.4, 0.5, 16, 2.5, 20, "ID3", False, 5),
    "C9": (T("Climatización (bomba de calor)", "Heat pump"), 3100, 1, 1, 25, 6, 25, "ID3", False, 3),
}
ORDER = list(CIRC)
RCD = {"ID1": ("AC", ["C1", "C6", "C2", "C7"]), "ID2": ("A", ["C3", "C4.1", "C4.2", "C4.3", "C10"]), "ID3": ("A", ["C5", "C9"])}
B_RCD = {"AC": T("Diferencial 40 A 30 mA clase AC", "40 A 30 mA type AC RCD"), "A": T("Diferencial 40 A 30 mA clase A", "40 A 30 mA type A RCD")}
def b_breaker(c):
    nm, ia, fs, fu, a, *_ , afdd, col = CIRC[c]
    return T(f"Dispositivo contra arcos (AFDD) {a} A", f"{a} A arc-fault device (AFDD)") if afdd else T(f"PIA {a} A", f"{a} A MCB")
B_IGA = T("IGA 40 A", "40 A main breaker")
B_SPD = T("Protector de sobretensiones", "Surge protector")

def points_of(c):
    """Los puntos de un circuito (los que cuentan en la previsión y por los que pasa su línea)."""
    pts = [(x, y) for cc, k, x, y, *_ in LIGHTS if cc == c] + [(x, y) for cc, x, y in SMOKE if cc == c] + [(x, y) for cc, x, y in FANS if cc == c]
    pts += [(x, y) for cc, k, x, y, a in SOCKETS if cc == c]
    if c == "C9": pts.append(HPU)
    return pts
def switches_of(c): return [(x, y) for cc, two, x, y, _ in SWITCHES if cc == c]

def manh(a, b): return abs(a[0] - b[0]) + abs(a[1] - b[1])
def route(c, k):
    """La línea del circuito, como un árbol desde el cuadro (como con las cajas de registro): cada punto se une al más
    cercano de los ya conectados, en dos tramos ortogonales por el techo. Devuelve los tramos (de, a)."""
    todo = points_of(c) + switches_of(c)
    done, edges = [PANEL], []
    while todo:
        r, q = min(((r, q) for r in todo for q in done), key=lambda rq: manh(*rq))
        todo.remove(r); done.append(r); edges.append((q, r))
    return edges
def edge_pts(q, r, k):
    return [q, (r[0], q[1]), r] if abs(q[1] - r[1]) > 1e-6 and abs(q[0] - r[0]) > 1e-6 else [q, r]
def plen(pts): return sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:]))
ROUTES = {c: route(c, k) for k, c in enumerate(ORDER)}

# ------------------------------------------------------------------ el cálculo (ITC-BT-25 y 19): previsión, protección, sección y caída de tensión
U = 230.0
GAMMA = 48.0                                     # conductividad del cobre a 70 °C (m/Ω·mm²)
IZ_B1 = {1.5: 17.5, 2.5: 24.0, 4: 32.0, 6: 41.0, 10: 57.0, 16: 76.0}   # admisible, 2 conductores cargados de PVC bajo tubo empotrado (UNE-HD 60364-5-52)
DROP_SW, DROP_SOCK, RISE = 1.6, 2.4, 2.0          # bajadas a los mecanismos y la subida del cuadro al techo
def calc_circuit(c):
    nm, ia, fs, fu, a, s, tube, rcd, afdd, col = CIRC[c]
    loads = points_of(c)
    n = len(loads)
    p = n * ia * fs * fu
    i = p / U
    # la caída de tensión, tramo a tramo: cada tramo lleva la intensidad de los puntos que cuelgan de él
    edges = ROUTES[c]
    kids = {}
    for q, r in edges: kids.setdefault(q, []).append(r)
    def load(node): return (i / n if node in loads else 0) + sum(load(r) for r in kids.get(node, []))
    drop = 2 * RISE * i / (GAMMA * s)            # la subida del cuadro al techo, con toda la intensidad
    dist = {PANEL: RISE}
    du = {PANEL: drop}
    final = DROP_SOCK if c not in ("C1", "C6") else 0.0
    for q, r in edges:
        dist[r] = dist[q] + manh(q, r)
        du[r] = du[q] + 2 * manh(q, r) * load(r) / (GAMMA * s)
    worst = max(loads, key=lambda r: du[r] + 2 * final * (i / n) / (GAMMA * s))
    du_max = (du[worst] + 2 * final * (i / n) / (GAMMA * s)) / U * 100
    ln = sum(manh(q, r) for q, r in edges) + RISE + (len(switches_of(c)) * DROP_SW if c in ("C1", "C6") else n * DROP_SOCK)
    return {"code": c, "name": nm, "points": n, "ia_w": ia, "fs": fs, "fu": fu, "power_w": round(p), "current_a": round(i, 2), "breaker_a": a,
            "section_mm2": s, "tube_mm": tube, "iz_a": IZ_B1[s], "length_m": round(ln, 1), "far_m": round(dist[worst] + final, 1), "drop_pct": round(du_max, 2),
            "rcd": rcd, "afdd": afdd, "ok": i <= a <= IZ_B1[s] and du_max <= 3.0}
CALC = [calc_circuit(c) for c in ORDER]
P_GRADE, I_IGA = 9200, 40          # electrificación elevada (ITC-BT-10): hay climatización
S_DI = 10
PLOT = rect(-4.5, -7.5, 20.5, 14.0)
CPM_AT = (12.0, -7.5)
DI_BURIED = [(12.0, -7.3), (12.0, -2.5), (7.6, -2.5), (7.6, -0.125)]
DI_INSIDE = [(7.6, -0.125), (7.6, 1.2), (PANEL[0] + 0.1, 1.2)]
L_DI = plen(DI_BURIED) + plen(DI_INSIDE) + 2 * 1.0
DU_DI = 2 * L_DI * (P_GRADE / U) / (GAMMA * S_DI) / U * 100
RING = rect(-0.3, -0.3, W + 0.3, D + 0.3)
RODS = [(W + 0.3, -0.3), (-0.3, D + 0.3)]
PIT = (6.9, -0.9)
LPT = [(6.9, -0.9), (7.45, -0.9), (7.45, 1.2)]
RHO, L_ROD = 150.0, 2.0
L_RING = plen(RING + [RING[0]])
R_RING = 2 * RHO / L_RING
R_ROD = RHO / L_ROD
R_EARTH = 1 / (1 / R_RING + len(RODS) / R_ROD)

# ------------------------------------------------------------------ los planos
LAY_BASE = [layer("Muros", 8), layer("Tabiques", 9), layer("Recintos (nombres)", 9)]
CIR_COL = {c: CIRC[c][9] for c in ORDER}

def furniture():
    f = "Mobiliario"
    return [pline(rect(0.15, 7.0, 2.15, 8.6), f), pline(rect(0.15, 6.5, 0.6, 6.95), f), pline(rect(0.15, 8.65, 0.6, 9.1), f), pline(rect(0.3, 9.35, 3.8, 9.85), f),
            pline(rect(0.15, 1.0, 2.05, 1.9), f), pline(rect(0.2, 3.75, 2.2, 4.3), f), pline(rect(5.2, 1.4, 7.1, 2.3), f), pline(rect(4.9, 3.75, 7.0, 4.3), f),
            pline(rect(9.2, 5.75, 11.0, 6.1), f), pline(rect(8.6, 8.1, 11.0, 9.0), f), pline(rect(9.2, 7.0, 10.4, 7.6), f),
            pline(rect(12.9, 7.2, 14.7, 8.2), f),
            pline(rect(10.0, 3.1, 13.6, 3.7), f), pline(rect(15.3, 3.1, 15.9, 5.4), f), pline(rect(11.8, 4.3, 14.2, 4.95), f), pline(rect(9.7, 4.85, 10.35, 5.5), f),
            circle(6.7, 8.1, 0.2, f), pline(rect(6.6, 8.6, 7.1, 9.2), f), pline(rect(4.35, 9.0, 5.6, 9.85), f),
            circle(4.7, 6.2, 0.2, f), pline(rect(5.4, 6.8, 7.1, 7.5), f), pline(rect(6.6, 5.75, 7.1, 6.4), f),
            pline(rect(10.0, 2.2, 11.6, 2.85), f), pline(rect(12.7, 0.3, 13.1, 2.6), f),
            pline(rect(13.35, 0.15, 13.95, 0.75), f), pline(rect(13.95, 0.15, 14.55, 0.75), f)]

def plan_layout():
    e = shell(lw="Muros", lp="Tabiques", sub=True, lt="Textos")
    for name, poly, z in ROOMS:
        e.append(pline(poly, "Recintos", g=name))
    e += furniture()
    e += [dim((0, D), (4.2, D), (0, D + 0.8)), dim((4.2, D), (7.2, D), (0, D + 0.8)), dim((7.2, D), (W, D), (0, D + 0.8)), dim((0, D), (W, D), (0, D + 1.5)),
          dim((0, 0), (0, 4.4), (-0.9, 0)), dim((0, 4.4), (0, 5.6), (-0.9, 0)), dim((0, 5.6), (0, D), (-0.9, 0)), dim((0, 0), (0, D), (-1.6, 0)),
          dim((W, 0), (W, 3.0), (W + 0.9, 0)), dim((W, 3.0), (W, 5.6), (W + 0.9, 0)), dim((W, 5.6), (W, D), (W + 0.9, 0)),
          text(0, -1.3, T(f"Superficie útil {num(BUILT)} m² · altura libre {num(H)} m", f"Floor area {num(BUILT)} m² · ceiling height {num(H)} m"), 0.3)]
    return plan([layer("Muros", 7), layer("Tabiques", 8), layer("Recintos", 3), layer("Mobiliario", 9), layer("Cotas", 5), layer("Textos", 7)], e,
                T("Distribución y superficies", "Layout and areas"))

def labels(c, x, y, ang=None):
    if ang is None: return text(x + 0.2, y + 0.12, c, 0.12, "Rótulos de circuito")
    cx, cy = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    return text(x + 0.34 * cx - 0.1, y + 0.34 * cy - 0.05, c, 0.12, "Rótulos de circuito")

def plan_lighting():
    e = shell()
    for c, k, x, y, *a in LIGHTS:
        e += sym_light(k, x, y, "Alumbrado " + c, a[0] if a else 90)
        e.append(labels(c, x, y))
    for c, x, y in SMOKE: e += sym_smoke(x, y, "Detectores"); e.append(labels(c, x, y))
    for c, x, y in FANS: e += sym_fan(x, y, "Extractores"); e.append(labels(c, x, y))
    for c, two, x, y, lights in SWITCHES:
        e += sym_switch(x, y, "Mecanismos de alumbrado", two)
        prev = (x, y)
        for q in lights:   # el mando: del interruptor a sus luces
            e.append(line(prev, q, "Mandos", c=CIR_COL[c]))
            prev = q
    e += sym_panel()
    e += [text(0, -1.0, T("ALUMBRADO · C1 zona de día · C6 zona de noche (con AFDD) · detectores de humo interconectados",
                          "LIGHTING · C1 day zone · C6 night zone (with AFDD) · interconnected smoke alarms"), 0.26),
          text(0, -1.45, T("Interruptores a 1,10 m del suelo; luminarias LED; extractores de los baños con temporizador.",
                           "Switches at 1.10 m above the floor; LED fittings; bathroom fans with timer."), 0.2)]
    return plan(LAY_BASE + [layer("Alumbrado C1", 2), layer("Alumbrado C6", 30), layer("Mecanismos de alumbrado", 7), layer("Mandos", 8),
                            layer("Detectores", 1), layer("Extractores", 4), layer("Cuadro", 1), layer("Rótulos de circuito", 8), layer("Textos", 7)], e,
                T("Alumbrado", "Lighting"))

def sym_panel():
    x, y = PANEL
    return [pline(rect(x - 0.1, y - 0.35, x + 0.1, y + 0.35), "Cuadro", g=B_PANEL), line((x - 0.1, y - 0.35), (x + 0.1, y + 0.35), "Cuadro"),
            text(x + 0.18, y - 0.05, "CGMP" if ES else "MDB", 0.14, "Cuadro")]

def plan_power():
    e = shell()
    for c, k, x, y, a in SOCKETS:
        e += sym_socket(k, x, y, a, "Tomas " + c)
        e.append(labels(c, x, y, a))
    hx, hy = HPU
    e += [pline(box(hx, hy, 0.5, 1.1), "Climatización", g=B_HPU), circle(hx, hy, 0.2, "Climatización"), labels("C9", hx + 0.1, hy + 0.5)]
    for x, y, a in IDU:
        w_, d_ = (0.25, 0.9) if a in (0, 180) else (0.9, 0.25)
        e += [pline(box(x, y, w_, d_), "Climatización", g=B_IDU), line((x - w_ / 2, y - d_ / 2), (x + w_ / 2, y + d_ / 2), "Climatización")]
    wx, wy = WH
    e += [circle(wx, wy, 0.3, "Agua caliente", g=B_WH), text(wx - 0.08, wy - 0.08, "T", 0.18, "Agua caliente")]
    e += sym_panel()
    e += [text(0, -1.0, T("TOMAS DE CORRIENTE Y USOS · C2/C7 uso general · C3 cocina y horno · C4.1–C4.3 lavadora, lavavajillas y termo · C5 zonas húmedas · C9 bomba de calor · C10 secadora",
                          "RECEPTACLES AND APPLIANCES · C2/C7 general · C3 cooktop and oven · C4.1–C4.3 washer, dishwasher and water heater · C5 wet areas · C9 heat pump · C10 dryer"), 0.24),
          text(0, -1.45, T("Tomas a 0,30 m del suelo (1,10 m en la encimera y en los baños); todas con toma de tierra y diferencial de 30 mA.",
                           "Receptacles at 0.30 m above the floor (1.10 m at the worktop and in the bathrooms); all earthed and on 30 mA RCDs."), 0.2),
          text(hx + 0.45, hy - 0.2, T("Bomba de calor 1×4", "1×4 heat pump"), 0.16, "Climatización")]
    lays = [layer("Tomas " + c, CIR_COL[c]) for c in ORDER if any(s[0] == c for s in SOCKETS)]
    return plan(LAY_BASE + lays + [layer("Climatización", 5), layer("Agua caliente", 1), layer("Cuadro", 1),
                                   layer("Rótulos de circuito", 8), layer("Textos", 7)], e, T("Tomas de corriente y usos", "Receptacles and appliances"))

def plan_runs():
    e = shell()
    for k, c in enumerate(ORDER):
        for q, r in ROUTES[c]:
            e.append(pline(edge_pts(q, r, k), "Circuito " + c, closed=False))
        q, r = max(ROUTES[c], key=lambda qr: manh(PANEL, qr[1]))
        e.append(text(r[0] + 0.12, r[1] - 0.25, c, 0.14, "Rótulos de circuito"))
    e += sym_panel()
    y = -1.0
    e.append(text(0, y, T("CANALIZACIONES · cada circuito, en árbol desde el cuadro, por el techo (tubo corrugado empotrado y cajas de registro)",
                          "CONDUIT RUNS · each circuit, as a tree from the board, through the ceiling (embedded corrugated conduit and junction boxes)"), 0.24))
    for k, cl in enumerate(CALC):
        col, row = k % 4, k // 4
        e.append(line((col * 4.2, -1.75 - 0.4 * row), (col * 4.2 + 0.5, -1.75 - 0.4 * row), "Circuito " + cl["code"]))
        e.append(text(col * 4.2 + 0.6, -1.83 - 0.4 * row, f"{cl['code']} · 2×{num(cl['section_mm2'], 1)}+T · Ø{cl['tube_mm']} · {num(cl['length_m'], 1)} m", 0.16))
    return plan(LAY_BASE + [layer("Circuito " + c, CIR_COL[c]) for c in ORDER] + [layer("Cuadro", 1), layer("Rótulos de circuito", 8), layer("Textos", 7)],
                e, T("Canalizaciones y circuitos", "Conduit runs and circuits"))

def plan_single_line():
    e = []
    L = "Esquema"
    def dev(x, y, w, h, bim, label, l=L):
        return [pline(box(x, y, w, h), l, g=bim), line((x - w / 2, y - h / 2), (x + w / 2, y + h / 2), l), text(x + w / 2 + 0.12, y - 0.1, label, 0.22, "Textos")]
    e += [pline(box(1.5, 15.0, 1.6, 1.0), L, g=B_CPM), text(1.0, 14.9, "CPM", 0.3, "Textos"),
          line((1.5, 14.5), (1.5, 12.6), L),
          text(1.75, 13.4, T(f"Derivación individual RZ1-K 2×{S_DI}+T{S_DI} mm² Cu, tubo Ø32 · {num(L_DI, 1)} m · ΔU {num(DU_DI)} %",
                             f"Service cable RZ1-K 2×{S_DI}+E{S_DI} mm² Cu, Ø32 conduit · {num(L_DI, 1)} m · voltage drop {num(DU_DI)} %"), 0.22, "Textos")]
    e += dev(1.5, 12.0, 0.6, 1.1, B_IGA, T("IGA 40 A 2P", "Main breaker 40 A 2P"))
    e += [line((1.5, 11.45), (1.5, 10.0), L), line((1.5, 11.0), (4.0, 11.0), L)]
    e += dev(4.0, 11.6, 0.6, 1.1, B_SPD, T("Protector de sobretensiones transitorias y permanentes", "Transient and permanent surge protector"))
    e.append(line((4.0, 11.05), (4.0, 11.0), L))
    xs, x = {}, 2.0
    groups = []
    for rid, (cls, cs) in RCD.items():
        x0 = x
        for c in cs: xs[c] = x; x += 2.3
        groups.append((rid, cls, cs, x0, x - 2.3))
        x += 0.6
    e.append(line((1.5, 10.0), (groups[-1][4], 10.0), L))
    for rid, cls, cs, x0, x1 in groups:
        xm = (x0 + x1) / 2
        e += [line((xm, 10.0), (xm, 9.2), L)]
        e += dev(xm, 8.6, 0.7, 1.2, B_RCD[cls], f"{rid} · " + T(f"40 A 30 mA clase {cls}", f"40 A 30 mA type {cls}"))
        e += [circle(xm, 8.6, 0.16, L), line((xm, 8.0), (xm, 7.2), L), line((x0, 7.2), (x1, 7.2), L)]
        for c in cs:
            cx = xs[c]
            cl = next(k for k in CALC if k["code"] == c)
            e += [line((cx, 7.2), (cx, 6.0), L), pline(box(cx, 5.5, 0.5, 1.0), L, g=b_breaker(c)), line((cx - 0.25, 5.0), (cx + 0.25, 6.0), L),
                  line((cx, 5.0), (cx, 3.6), L), circle(cx, 3.45, 0.15, L)]
            e.append(text(cx + 0.32, 5.35, (("AFDD " if cl["afdd"] else "") + f"{cl['breaker_a']} A"), 0.2, "Textos"))
            for dx, s_, hh in ((-0.05, f"{c} · {cl['name']}", 0.2),
                               (0.28, f"2×{num(cl['section_mm2'], 1)}+T mm² · Ø{cl['tube_mm']} · {cl['points']} " + T("puntos", "points"), 0.18),
                               (0.56, f"{num(cl['power_w'], 0)} W · {num(cl['current_a'], 1)} A · {num(cl['length_m'], 1)} m · ΔU {num(cl['drop_pct'])} %", 0.18)):
                e.append(text(cx + dx, 3.0 - len(s_) * hh * 0.5, s_, hh, "Textos", rot=90))   # el texto, de abajo arriba, hasta el circuito
    e += [text(0, 17.0, T("ESQUEMA UNIFILAR DEL CUADRO GENERAL DE MANDO Y PROTECCIÓN", "SINGLE-LINE DIAGRAM OF THE MAIN DISTRIBUTION BOARD"), 0.5, "Textos"),
          text(0, 16.3, T(f"Electrificación elevada · {num(P_GRADE, 0)} W · {num(U, 0)} V monofásica · {len(ORDER)} circuitos · cada circuito con su PIA; los de los dormitorios, con detección de arco (AFDD)",
                          f"High electrification · {num(P_GRADE, 0)} W · {num(U, 0)} V single-phase · {len(ORDER)} circuits · an MCB per circuit; the bedroom circuits with arc-fault detection (AFDD)"), 0.26, "Textos")]
    return plan([layer("Esquema", 7), layer("Textos", 7)], e, T("Esquema unifilar", "Single-line diagram"))

def plan_service():
    e = shell(labels=False)
    e += [pline(PLOT, "Parcela"), text(PLOT[0][0] + 0.3, PLOT[0][1] + 0.3, T("Límite de la parcela (vallado)", "Plot boundary (fence)"), 0.24, "Textos"),
          pline(box(CPM_AT[0], CPM_AT[1], 0.8, 0.35), "Acometida", g=B_CPM),
          text(CPM_AT[0] + 0.6, CPM_AT[1] + 0.2, T("CPM en hornacina del vallado (lectura desde la calle)", "Meter box in the fence niche (read from the street)"), 0.22, "Textos"),
          pline(DI_BURIED, "Derivación individual (enterrada)", closed=False), pline(DI_INSIDE, "Derivación individual (interior)", closed=False),
          text(12.2, -5.0, T(f"Derivación individual: zanja con tubo Ø90 y RZ1-K 2×{S_DI}+T{S_DI} mm²", f"Service cable: trench with Ø90 duct and RZ1-K 2×{S_DI}+E{S_DI} mm²"), 0.22, "Textos")]
    e += sym_panel()
    e.append(pline(RING, "Puesta a tierra (anillo)"))
    for x, y in RODS:
        e += [circle(x, y, 0.18, "Puesta a tierra (picas)", g=B_ROD), line((x - 0.25, y), (x + 0.25, y), "Puesta a tierra (picas)"), line((x, y - 0.25), (x, y + 0.25), "Puesta a tierra (picas)")]
    e += [pline(box(PIT[0], PIT[1], 0.4, 0.4), "Puesta a tierra (arqueta)", g=B_PIT), pline(LPT, "Línea principal de tierra", closed=False),
          text(0.3, D + 0.7, T(f"Anillo de cobre desnudo de 35 mm² bajo la cimentación ({num(L_RING, 1)} m) y 2 picas de 2 m", f"35 mm² bare copper ring under the foundations ({num(L_RING, 1)} m) and 2 rods of 2 m"), 0.24, "Textos"),
          text(PIT[0] - 4.8, PIT[1] - 0.6, T("Arqueta con puente de comprobación · línea principal de tierra de 16 mm² al cuadro", "Pit with test link · 16 mm² main earthing conductor to the board"), 0.2, "Textos"),
          text(0, -9.0, T(f"Terreno ρ = {num(RHO, 0)} Ω·m · R anillo = 2ρ/L = {num(R_RING)} Ω · R pica = ρ/L = {num(R_ROD, 1)} Ω · R total = {num(R_EARTH)} Ω",
                          f"Soil ρ = {num(RHO, 0)} Ω·m · R ring = 2ρ/L = {num(R_RING)} Ω · R rod = ρ/L = {num(R_ROD, 1)} Ω · R total = {num(R_EARTH)} Ω"), 0.26, "Textos")]
    return plan(LAY_BASE[:2] + [layer("Parcela", 3), layer("Acometida", 1), layer("Derivación individual (enterrada)", 6), layer("Derivación individual (interior)", 6),
                                layer("Cuadro", 1), layer("Puesta a tierra (anillo)", 3), layer("Puesta a tierra (picas)", 3), layer("Puesta a tierra (arqueta)", 3),
                                layer("Línea principal de tierra", 3), layer("Textos", 7)], e,
                T("Acometida, derivación individual y puesta a tierra", "Service, service cable and earthing"))

N_DOWN = sum(1 for l in LIGHTS if l[1] == "down"); N_CEIL = sum(1 for l in LIGHTS if l[1] == "ceil")
N_PEND = sum(1 for l in LIGHTS if l[1] == "pend"); N_WALL = sum(1 for l in LIGHTS if l[1] == "wall")
N_SW = sum(1 for s in SWITCHES if not s[1]); N_SW2 = sum(1 for s in SWITCHES if s[1])
N_GEN = sum(1 for s in SOCKETS if s[1] == "gen"); N_WET = sum(1 for s in SOCKETS if s[1] == "wet"); N_25 = sum(1 for s in SOCKETS if s[1] == "25")
LEGEND = [   # símbolo, nombre, circuito, altura, cantidad
    (lambda x, y: sym_light("down", x, y, "Leyenda"), B_DOWN, "C1 · C6", T("techo", "ceiling"), N_DOWN),
    (lambda x, y: sym_light("ceil", x, y, "Leyenda"), B_CEIL, "C1 · C6", T("techo", "ceiling"), N_CEIL),
    (lambda x, y: sym_light("pend", x, y, "Leyenda"), B_PEND, "C1", T("techo", "ceiling"), N_PEND),
    (lambda x, y: sym_light("wall", x, y, "Leyenda", 90), B_WALL, "C1 · C6", "2,10 m" if ES else "2.10 m", N_WALL),
    (lambda x, y: sym_switch(x, y, "Leyenda"), B_SW, "C1 · C6", "1,10 m" if ES else "1.10 m", N_SW),
    (lambda x, y: sym_switch(x, y, "Leyenda", True), B_SW2, "C1 · C6", "1,10 m" if ES else "1.10 m", N_SW2),
    (lambda x, y: sym_smoke(x, y, "Leyenda"), B_SMOKE, "C1 · C6", T("techo", "ceiling"), len(SMOKE)),
    (lambda x, y: sym_fan(x, y, "Leyenda"), B_FAN, "C6", T("techo", "ceiling"), len(FANS)),
    (lambda x, y: sym_socket("gen", x, y, 90, "Leyenda"), B_SOCK, "C2 · C7 · C4 · C10", "0,30 m" if ES else "0.30 m", N_GEN),
    (lambda x, y: sym_socket("wet", x, y, 90, "Leyenda"), B_WET, "C5", "1,10 m" if ES else "1.10 m", N_WET),
    (lambda x, y: sym_socket("25", x, y, 90, "Leyenda"), B_S25, "C3", "0,30 m" if ES else "0.30 m", N_25),
    (lambda x, y: [pline(box(x, y, 0.5, 0.25), "Leyenda"), line((x - 0.25, y - 0.125), (x + 0.25, y + 0.125), "Leyenda")], B_IDU, "C9", "2,20 m" if ES else "2.20 m", len(IDU)),
    (lambda x, y: [pline(box(x, y, 0.5, 0.35), "Leyenda"), circle(x, y, 0.13, "Leyenda")], B_HPU, "C9", T("exterior", "outdoor"), 1),
    (lambda x, y: [circle(x, y, 0.2, "Leyenda"), text(x - 0.06, y - 0.06, "T", 0.13, "Leyenda")], B_WH, "C4.3", "1,80 m" if ES else "1.80 m", 1),
    (lambda x, y: [pline(rect(x - 0.08, y - 0.25, x + 0.08, y + 0.25), "Leyenda"), line((x - 0.08, y - 0.25), (x + 0.08, y + 0.25), "Leyenda")], B_PANEL, "—", "1,60 m" if ES else "1.60 m", 1),
]
def plan_legend():
    e = [text(0, 1.2, T("LEYENDA DE SÍMBOLOS", "SYMBOL LEGEND"), 0.45),
         text(1.0, 0.3, T("Elemento", "Item"), 0.24), text(7.6, 0.3, T("Circuito", "Circuit"), 0.24), text(10.6, 0.3, T("Altura", "Height"), 0.24), text(12.6, 0.3, T("Uds.", "Qty"), 0.24),
         line((0, 0), (13.6, 0), "Textos")]
    for k, (fn, nm, cc, hh, q) in enumerate(LEGEND):
        y = -0.6 - 0.7 * k
        e += fn(0.4, y)
        e += [text(1.0, y - 0.1, nm, 0.22), text(7.6, y - 0.1, cc, 0.22), text(10.6, y - 0.1, hh, 0.22), text(12.8, y - 0.1, str(q), 0.22)]
    # el alzado de las alturas de los mecanismos
    ox = 16.0
    e += [line((ox, -10.6), (ox + 8.0, -10.6), "Alturas"), line((ox, -10.6 + H), (ox + 8.0, -10.6 + H), "Alturas"),
          text(ox, 1.2, T("ALTURAS DE MONTAJE", "MOUNTING HEIGHTS"), 0.45), text(ox + 0.1, -10.6 + H + 0.15, T("Techo", "Ceiling"), 0.2), text(ox + 0.1, -10.95, T("Suelo", "Floor"), 0.2)]
    for x, hgt, nm in ((ox + 1.0, 1.10, B_SW), (ox + 2.5, 0.30, B_SOCK), (ox + 4.0, 1.10, B_WET), (ox + 5.5, 2.20, B_IDU), (ox + 7.0, 1.60, T("Cuadro", "Board"))):
        e += [line((x, -10.6), (x, -10.6 + hgt), "Alturas"), circle(x, -10.6 + hgt, 0.08, "Alturas"),
              text(x + 0.12, -10.6 + hgt / 2, f"{num(hgt)} m", 0.18), text(x - 0.1, -10.6 + H + 0.9, nm, 0.16, rot=90)]
    return plan([layer("Leyenda", 7), layer("Alturas", 5), layer("Textos", 7)], e, T("Leyenda y alturas", "Legend and heights"))

def plan_model():
    e = [wall(FACADE, EXT, H, FACADE_OPS, closed=True, mat="plaster", g=T("Fachada", "Facade"))]
    for pts, holes in PARTS:
        e.append(wall(pts, INT, H, [door(off, w, 2.03) for off, w in holes], l="Tabiques", mat="plaster"))
    e += [pline(rect(-0.5, -0.5, W + 0.5, D + 0.5), "Cubierta", hz=0.15, z=H, mat="roof", pt=22, g=T("Tejado a cuatro aguas", "Hipped roof")),
          pline(rect(-6, -9, W + 6, D + 6), "Terreno", hz=0.02, z=-0.01, mat="grass", g=T("Parcela", "Plot")),
          pline(rect(6.8, -3.0, 10.0, -0.125), "Terreno", hz=0.03, z=-0.01, mat="stone", g=T("Porche", "Porch")),
          pline(box(HPU[0], HPU[1], 0.5, 1.1), "Climatización", hz=0.8, mat="concrete", g=B_HPU)]
    return plan([layer("Muros", 7), layer("Tabiques", 8), layer("Cubierta", 1), layer("Terreno", 3), layer("Climatización", 5)], e, T("Modelo 3D", "3D model"))

SHEETS = [T("01 Distribución y superficies", "01 Layout and areas"), T("02 Alumbrado", "02 Lighting"), T("03 Tomas de corriente y usos", "03 Receptacles and appliances"),
          T("04 Canalizaciones y circuitos", "04 Conduit runs and circuits"), T("05 Esquema unifilar", "05 Single-line diagram"),
          T("06 Acometida y puesta a tierra", "06 Service and earthing"), T("07 Leyenda y alturas", "07 Legend and heights")]
NSH = len(SHEETS)
P_LAY, P_LIGHT, P_POW, P_RUN, P_SLD, P_SRV, P_LEG, P_3D = range(8)
PLAN_FNS = [plan_layout, plan_lighting, plan_power, plan_runs, plan_single_line, plan_service, plan_legend]

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.ELE", "labor", "Oficial 1ª electricista", "Electrician", "h", 25.50)
res("MO.AYE", "labor", "Ayudante electricista", "Electrician's helper", "h", 21.00)
res("MO.ALB", "labor", "Oficial 1ª albañil", "Bricklayer", "h", 24.50)
res("MO.PEO", "labor", "Peón ordinario", "Laborer", "h", 19.80)
res("MO.FRI", "labor", "Oficial frigorista", "Refrigeration technician", "h", 27.00)
res("EQ.MIN", "equipment", "Miniexcavadora", "Mini excavator", "h", 38.00)
res("MT.CPM", "material", "Caja de protección y medida CPM2-D2/4 con fusibles", "CPM2-D2/4 meter and service box with fuses", "ud", 185.00)
res("MT.HOR", "material", "Hornacina prefabricada para la CPM", "Precast niche for the meter box", "ud", 160.00)
res("MT.T90", "material", "Tubo corrugado de doble pared Ø90", "Ø90 twin-wall corrugated duct", "m", 3.10)
res("MT.ARE", "material", "Arena para el asiento del tubo", "Sand bedding", "m3", 19.50)
res("MT.T32", "material", "Tubo corrugado Ø32", "Ø32 corrugated conduit", "m", 1.15)
res("MT.T25", "material", "Tubo corrugado Ø25", "Ø25 corrugated conduit", "m", 0.62)
res("MT.T20", "material", "Tubo corrugado Ø20", "Ø20 corrugated conduit", "m", 0.45)
res("MT.T16", "material", "Tubo corrugado Ø16", "Ø16 corrugated conduit", "m", 0.38)
res("MT.RZ10", "material", "Cable RZ1-K 0,6/1 kV de 10 mm²", "RZ1-K 0.6/1 kV 10 mm² cable", "m", 2.65)
res("MT.H15", "material", "Cable H07Z1-K de 1,5 mm²", "H07Z1-K 1.5 mm² cable", "m", 0.32)
res("MT.H25", "material", "Cable H07Z1-K de 2,5 mm²", "H07Z1-K 2.5 mm² cable", "m", 0.48)
res("MT.H6", "material", "Cable H07Z1-K de 6 mm²", "H07Z1-K 6 mm² cable", "m", 1.15)
res("MT.H16", "material", "Cable H07Z1-K de 16 mm² (verde y amarillo)", "H07Z1-K 16 mm² cable (green and yellow)", "m", 2.90)
res("MT.CU35", "material", "Conductor de cobre desnudo de 35 mm²", "35 mm² bare copper conductor", "m", 4.80)
res("MT.PICA", "material", "Pica de acero cobreado de 2 m", "2 m copper-bonded earth rod", "ud", 18.50)
res("MT.ARQ", "material", "Arqueta de puesta a tierra con puente de comprobación", "Earthing pit with test link", "ud", 62.00)
res("MT.SOLD", "material", "Soldadura aluminotérmica", "Exothermic weld", "ud", 9.50)
res("MT.CREG", "material", "Caja de registro empotrable 100 × 100", "100 × 100 flush junction box", "ud", 1.60)
res("MT.CMEC", "material", "Caja de mecanismo universal", "Universal flush box", "ud", 0.45)
res("MT.CGMP", "material", "Caja del cuadro de 36 módulos con puerta", "36-module board enclosure with door", "ud", 58.00)
res("MT.IGA", "material", "Interruptor general automático 2P 40 A", "40 A 2P main breaker", "ud", 44.00)
res("MT.SOB", "material", "Protector de sobretensiones transitorias y permanentes 2P", "Transient and permanent surge protector 2P", "ud", 145.00)
res("MT.IDAC", "material", "Interruptor diferencial 2P 40 A 30 mA clase AC", "40 A 30 mA type AC RCD 2P", "ud", 38.00)
res("MT.IDA", "material", "Interruptor diferencial 2P 40 A 30 mA clase A", "40 A 30 mA type A RCD 2P", "ud", 75.00)
res("MT.P10", "material", "Interruptor automático 1P+N 10 A", "10 A 1P+N MCB", "ud", 9.50)
res("MT.P16", "material", "Interruptor automático 1P+N 16 A", "16 A 1P+N MCB", "ud", 9.80)
res("MT.P25", "material", "Interruptor automático 1P+N 25 A", "25 A 1P+N MCB", "ud", 11.20)
res("MT.AFDD", "material", "Dispositivo de detección de arco con interruptor automático 1P+N", "Arc-fault detection device with 1P+N MCB", "ud", 115.00)
res("MT.INT", "material", "Interruptor de gama media con marco", "Mid-range switch with plate", "ud", 9.80)
res("MT.CON", "material", "Conmutador de gama media con marco", "Mid-range two-way switch with plate", "ud", 11.20)
res("MT.TOM", "material", "Toma de corriente 16 A 2P+T con marco", "16 A 2P+E receptacle with plate", "ud", 8.40)
res("MT.TOMH", "material", "Toma de corriente 16 A 2P+T con tapa (IP44)", "16 A 2P+E receptacle with lid (IP44)", "ud", 12.60)
res("MT.T25A", "material", "Toma de corriente 25 A 2P+T", "25 A 2P+E receptacle", "ud", 17.50)
res("MT.DOWN", "material", "Downlight LED empotrable de 9 W", "9 W recessed LED downlight", "ud", 18.50)
res("MT.PLAF", "material", "Plafón LED de techo de 24 W", "24 W LED ceiling light", "ud", 34.00)
res("MT.COLG", "material", "Lámpara colgante LED de 15 W", "15 W LED pendant light", "ud", 62.00)
res("MT.APL", "material", "Aplique LED de 10 W IP44", "10 W IP44 LED wall light", "ud", 39.00)
res("MT.DET", "material", "Detector de humo óptico a 230 V interconectable, con batería", "230 V interconnectable optical smoke alarm with battery", "ud", 34.00)
res("MT.EXT", "material", "Extractor de baño de 100 m³/h con temporizador", "100 m³/h bathroom fan with timer", "ud", 68.00)
res("MT.BDC", "material", "Bomba de calor multi-split 1×4 de 8 kW (unidad exterior)", "8 kW 1×4 multi-split heat pump (outdoor unit)", "ud", 2950.00)
res("MT.UI", "material", "Unidad interior de pared de 2,5 kW", "2.5 kW wall-mounted indoor unit", "ud", 395.00)
res("MT.LFR", "material", "Línea frigorífica aislada y cable de interconexión", "Insulated refrigerant line and interconnection cable", "m", 18.50)
res("MT.SOP", "material", "Soporte antivibratorio para la unidad exterior", "Anti-vibration bracket for the outdoor unit", "ud", 45.00)
res("MT.TER", "material", "Termo eléctrico de 100 l y 1.500 W", "100 l 1,500 W electric water heater", "ud", 245.00)
res("MT.CIE", "material", "Certificado de instalación, memoria técnica de diseño y tasas", "Installation certificate, design report and fees", "ud", 280.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [("01", T("Acometida y derivación individual", "Service and service cable")), ("02", T("Cuadro general de mando y protección", "Main distribution board")),
      ("03", T("Circuitos interiores", "Final circuits")), ("04", T("Mecanismos", "Switches and receptacles")),
      ("05", T("Alumbrado, extracción y detección", "Lighting, extraction and smoke alarms")), ("06", T("Climatización y agua caliente", "Heat pump and hot water")),
      ("07", T("Puesta a tierra", "Earthing")), ("08", T("Legalización, residuos y seguridad", "Certification, waste and safety"))]
ITEMS = []
def item(code, ch, es, en, unit, bd, meas, preds=()):
    ITEMS.append(dict(code=code, ch=ch, name=T(es, en), unit=unit, bd=bd, meas=meas, preds=list(preds)))
def mp(plan_, layer_, measure, comment=None, factor=None):
    d = {"plan": plan_, "layer": layer_, "measure": measure}
    if comment: d["comment"] = comment
    if factor: d["factor"] = factor
    return d
def mb(plan_, bim, comment=None, factor=None):
    d = {"plan": plan_, "bim": bim, "measure": "count"}
    if comment: d["comment"] = comment
    if factor: d["factor"] = factor
    return d
def mn(comment, n=None, length=None, width=None, height=None):
    d = {"comment": comment}
    for k, v in (("n", n), ("length", length), ("width", width), ("height", height)):
        if v is not None: d[k] = v
    return d
def pn(i): return T(f"plano {i + 1:02d}", f"plan {i + 1:02d}")

item("01.001", "01", "Zanja de 40 × 60 cm con tubo Ø90 para la derivación individual", "40 × 60 cm trench with Ø90 duct for the service cable", "m",
     [("MO.PEO", 0.35), ("EQ.MIN", 0.05), ("MT.T90", 1.05), ("MT.ARE", 0.08)],
     [mp(P_SRV, "Derivación individual (enterrada)", "length", T(f"Tramo enterrado ({pn(P_SRV)})", f"Buried run ({pn(P_SRV)})"))])
item("01.002", "01", "Caja de protección y medida CPM2-D2/4 en hornacina del vallado", "CPM2-D2/4 meter and service box in a fence niche", "ud",
     [("MO.ELE", 2.5), ("MO.AYE", 2.5), ("MO.ALB", 1.5), ("MT.CPM", 1), ("MT.HOR", 1)],
     [mb(P_SRV, B_CPM, T(f"CPM ({pn(P_SRV)})", f"Meter box ({pn(P_SRV)})"))], ["01.001"])
item("01.003", "01", "Derivación individual RZ1-K 2×10+T10 mm² con hilo de mando, bajo tubo", "RZ1-K 2×10+E10 mm² service cable with control wire, in conduit", "m",
     [("MO.ELE", 0.12), ("MO.AYE", 0.12), ("MT.RZ10", 3.15), ("MT.H15", 1.05), ("MT.T32", 0.3)],
     [mp(P_SRV, "Derivación individual (enterrada)", "length", T(f"Tramo enterrado ({pn(P_SRV)})", f"Buried run ({pn(P_SRV)})")),
      mp(P_SRV, "Derivación individual (interior)", "length", T(f"Tramo interior hasta el cuadro ({pn(P_SRV)})", f"Indoor run to the board ({pn(P_SRV)})")),
      mn(T("Subidas en la CPM y en el cuadro", "Rises at the meter box and the board"), 2, 1.0)], ["01.002"])
item("02.001", "02", "Caja del cuadro general de 36 módulos, empotrada, con su montaje y conexionado", "36-module flush board enclosure, installed and wired", "ud",
     [("MO.ELE", 3.0), ("MO.AYE", 1.5), ("MT.CGMP", 1), ("%MA", 2)], [mb(P_LIGHT, B_PANEL, T(f"Cuadro ({pn(P_LIGHT)})", f"Board ({pn(P_LIGHT)})"))])
item("02.002", "02", "Interruptor general automático 2P 40 A", "40 A 2P main breaker", "ud", [("MO.ELE", 0.3), ("MT.IGA", 1)],
     [mb(P_SLD, B_IGA, T(f"Esquema unifilar ({pn(P_SLD)})", f"Single-line diagram ({pn(P_SLD)})"))], ["02.001"])
item("02.003", "02", "Protector de sobretensiones transitorias y permanentes", "Transient and permanent surge protector", "ud", [("MO.ELE", 0.4), ("MT.SOB", 1)],
     [mb(P_SLD, B_SPD, T(f"Esquema unifilar ({pn(P_SLD)})", f"Single-line diagram ({pn(P_SLD)})"))], ["02.001"])
item("02.004", "02", "Interruptor diferencial 2P 40 A 30 mA clase AC", "40 A 30 mA type AC RCD", "ud", [("MO.ELE", 0.3), ("MT.IDAC", 1)],
     [mb(P_SLD, B_RCD["AC"], T(f"Esquema unifilar ({pn(P_SLD)})", f"Single-line diagram ({pn(P_SLD)})"))], ["02.001"])
item("02.005", "02", "Interruptor diferencial 2P 40 A 30 mA clase A", "40 A 30 mA type A RCD", "ud", [("MO.ELE", 0.3), ("MT.IDA", 1)],
     [mb(P_SLD, B_RCD["A"], T(f"Esquema unifilar ({pn(P_SLD)})", f"Single-line diagram ({pn(P_SLD)})"))], ["02.001"])
for code, a, rc in (("02.006", 10, "MT.P10"), ("02.007", 16, "MT.P16"), ("02.008", 25, "MT.P25")):
    item(code, "02", f"Interruptor automático 1P+N {a} A", f"{a} A 1P+N MCB", "ud", [("MO.ELE", 0.2), (rc, 1)],
         [mb(P_SLD, T(f"PIA {a} A", f"{a} A MCB"), T(f"Esquema unifilar ({pn(P_SLD)})", f"Single-line diagram ({pn(P_SLD)})"))], ["02.001"])
item("02.009", "02", "Dispositivo de detección de arco (AFDD) con interruptor automático, circuitos de los dormitorios", "Arc-fault detection device (AFDD) with MCB, bedroom circuits", "ud",
     [("MO.ELE", 0.3), ("MT.AFDD", 1)],
     [mb(P_SLD, T("Dispositivo contra arcos (AFDD) 10 A", "10 A arc-fault device (AFDD)"), T(f"C6, alumbrado ({pn(P_SLD)})", f"C6, lighting ({pn(P_SLD)})")),
      mb(P_SLD, T("Dispositivo contra arcos (AFDD) 16 A", "16 A arc-fault device (AFDD)"), T(f"C7, tomas ({pn(P_SLD)})", f"C7, receptacles ({pn(P_SLD)})"))], ["02.001"])
# los circuitos: por la longitud de su línea en el plano 04 y las bajadas a los mecanismos
def runs(cs, drop, what):
    m = [mp(P_RUN, "Circuito " + c, "length", T(f"{c}: línea desde el cuadro ({pn(P_RUN)})", f"{c}: run from the board ({pn(P_RUN)})")) for c in cs]
    n = sum(len(switches_of(c)) if c in ("C1", "C6") else len(points_of(c)) for c in cs)
    m.append(mn(T(f"Bajadas a {what} y subidas del cuadro", f"Drops to {what} and rises at the board"), 1, round(n * drop + len(cs) * RISE, 2)))
    return m
item("03.001", "03", "Circuito de 2×1,5+T mm² H07Z1-K bajo tubo corrugado Ø16 empotrado", "2×1.5+E mm² H07Z1-K circuit in Ø16 embedded conduit", "m",
     [("MO.ELE", 0.09), ("MO.AYE", 0.09), ("MT.H15", 3.15), ("MT.T16", 1.05)], runs(["C1", "C6"], DROP_SW, T("los interruptores", "the switches")), ["02.001"])
item("03.002", "03", "Circuito de 2×2,5+T mm² H07Z1-K bajo tubo corrugado Ø20 empotrado", "2×2.5+E mm² H07Z1-K circuit in Ø20 embedded conduit", "m",
     [("MO.ELE", 0.1), ("MO.AYE", 0.1), ("MT.H25", 3.15), ("MT.T20", 1.05)], runs(["C2", "C7", "C4.1", "C4.2", "C4.3", "C5", "C10"], DROP_SOCK, T("las tomas", "the receptacles")), ["02.001"])
item("03.003", "03", "Circuito de 2×6+T mm² H07Z1-K bajo tubo corrugado Ø25 empotrado", "2×6+E mm² H07Z1-K circuit in Ø25 embedded conduit", "m",
     [("MO.ELE", 0.12), ("MO.AYE", 0.12), ("MT.H6", 3.15), ("MT.T25", 1.05)], runs(["C3", "C9"], DROP_SOCK, T("las tomas", "the receptacles")), ["02.001"])
item("03.004", "03", "Caja de registro empotrable de 100 × 100 con regletas", "100 × 100 flush junction box with terminals", "ud", [("MO.ELE", 0.15), ("MT.CREG", 1)],
     [mn(T("Una por recinto y por zona de circuitos", "One per room and circuit zone"), len(ROOMS) * 2)])
item("03.005", "03", "Ayudas de albañilería: rozas, recibido de cajas y tapado", "Builder's work: chases, fixing boxes and making good", "m2",
     [("MO.ALB", 0.12), ("MO.PEO", 0.12), ("%MA", 3)], [mp(P_LAY, "Recintos", "area", T(f"Superficie útil de la casa ({pn(P_LAY)})", f"House floor area ({pn(P_LAY)})"))])
for code, bim, es, en, rc, t in (("04.001", B_SW, "Interruptor de gama media, con caja y marco", "Mid-range switch, with box and plate", "MT.INT", 0.35),
                                ("04.002", B_SW2, "Conmutador de gama media, con caja y marco", "Mid-range two-way switch, with box and plate", "MT.CON", 0.4)):
    item(code, "04", es, en, "ud", [("MO.ELE", t), (rc, 1), ("MT.CMEC", 1)], [mb(P_LIGHT, bim, T(f"Mecanismos de alumbrado ({pn(P_LIGHT)})", f"Lighting switches ({pn(P_LIGHT)})"))], ["03.001"])
for code, bim, es, en, rc in (("04.003", B_SOCK, "Toma de corriente 16 A 2P+T, con caja y marco", "16 A 2P+E receptacle, with box and plate", "MT.TOM"),
                              ("04.004", B_WET, "Toma de corriente 16 A 2P+T con tapa, en zonas húmedas", "16 A 2P+E receptacle with lid, wet areas", "MT.TOMH"),
                              ("04.005", B_S25, "Toma de corriente 25 A 2P+T para la cocina y el horno", "25 A 2P+E receptacle for the cooktop and oven", "MT.T25A")):
    item(code, "04", es, en, "ud", [("MO.ELE", 0.35), (rc, 1), ("MT.CMEC", 1)], [mb(P_POW, bim, T(f"Tomas ({pn(P_POW)})", f"Receptacles ({pn(P_POW)})"))], ["03.002"])
for code, bim, es, en, rc, t in (("05.001", B_DOWN, "Downlight LED de 9 W empotrado, colocado y conectado", "9 W recessed LED downlight, installed and connected", "MT.DOWN", 0.3),
                                ("05.002", B_CEIL, "Plafón LED de techo de 24 W", "24 W LED ceiling light", "MT.PLAF", 0.3),
                                ("05.003", B_PEND, "Lámpara colgante LED de 15 W", "15 W LED pendant light", "MT.COLG", 0.4),
                                ("05.004", B_WALL, "Aplique LED de 10 W IP44 (exterior y espejos)", "10 W IP44 LED wall light (outdoor and mirrors)", "MT.APL", 0.35),
                                ("05.005", B_SMOKE, "Detector de humo óptico a 230 V interconectado", "Interconnected 230 V optical smoke alarm", "MT.DET", 0.3),
                                ("05.006", B_FAN, "Extractor de baño de 100 m³/h con temporizador", "100 m³/h bathroom fan with timer", "MT.EXT", 1.2)):
    item(code, "05", es, en, "ud", [("MO.ELE", t), (rc, 1)], [mb(P_LIGHT, bim, T(f"Plano de alumbrado ({pn(P_LIGHT)})", f"Lighting plan ({pn(P_LIGHT)})"))], ["04.001"])
item("06.001", "06", "Bomba de calor multi-split 1×4 de 8 kW, unidad exterior sobre soporte", "8 kW 1×4 multi-split heat pump, outdoor unit on bracket", "ud",
     [("MO.FRI", 6), ("MO.ELE", 2), ("MT.BDC", 1), ("MT.SOP", 1)], [mb(P_POW, B_HPU, T(f"Fachada este ({pn(P_POW)})", f"East wall ({pn(P_POW)})"))], ["03.003"])
item("06.002", "06", "Unidad interior de pared de 2,5 kW con línea frigorífica de 6 m, desagüe y conexión", "2.5 kW wall indoor unit with 6 m refrigerant line, drain and connection", "ud",
     [("MO.FRI", 3.5), ("MT.UI", 1), ("MT.LFR", 6)], [mb(P_POW, B_IDU, T(f"Salón y dormitorios ({pn(P_POW)})", f"Living room and bedrooms ({pn(P_POW)})"))], ["06.001"])
item("06.003", "06", "Termo eléctrico de 100 l y 1.500 W, colgado y conectado", "100 l 1,500 W electric water heater, hung and connected", "ud",
     [("MO.ELE", 1.5), ("MT.TER", 1)], [mb(P_POW, B_WH, T(f"Lavadero ({pn(P_POW)})", f"Laundry ({pn(P_POW)})"))], ["03.002"])
item("07.001", "07", "Anillo de puesta a tierra de cobre desnudo de 35 mm² bajo la cimentación", "35 mm² bare copper earthing ring under the foundations", "m",
     [("MO.ELE", 0.08), ("MO.PEO", 0.08), ("MT.CU35", 1.05)], [mp(P_SRV, "Puesta a tierra (anillo)", "length", T(f"Anillo ({pn(P_SRV)})", f"Ring ({pn(P_SRV)})"))])
item("07.002", "07", "Pica de acero cobreado de 2 m, hincada y unida al anillo", "2 m copper-bonded earth rod, driven and bonded to the ring", "ud",
     [("MO.ELE", 0.5), ("MO.PEO", 0.5), ("MT.PICA", 1), ("MT.SOLD", 1)], [mb(P_SRV, B_ROD, T(f"Picas ({pn(P_SRV)})", f"Rods ({pn(P_SRV)})"))], ["07.001"])
item("07.003", "07", "Arqueta de puesta a tierra con puente de comprobación", "Earthing pit with test link", "ud",
     [("MO.ELE", 1.0), ("MO.PEO", 1.0), ("MT.ARQ", 1)], [mb(P_SRV, B_PIT, T(f"Arqueta ({pn(P_SRV)})", f"Pit ({pn(P_SRV)})"))], ["07.002"])
item("07.004", "07", "Línea principal de tierra de 16 mm² hasta el cuadro, bajo tubo", "16 mm² main earthing conductor to the board, in conduit", "m",
     [("MO.ELE", 0.1), ("MT.H16", 1.05), ("MT.T25", 1.05)],
     [mp(P_SRV, "Línea principal de tierra", "length", T(f"De la arqueta al cuadro ({pn(P_SRV)})", f"From the pit to the board ({pn(P_SRV)})")),
      mn(T("Subida al cuadro", "Rise to the board"), 1, 1.6)], ["07.003"])
item("08.001", "08", "Verificación inicial: aislamiento, continuidad, tierra y disparo de los diferenciales", "Initial verification: insulation, continuity, earth and RCD tripping", "ud",
     [("MO.ELE", 6)], [mn(T("Toda la instalación", "Whole installation"), 1)], ["05.001"])
item("08.002", "08", "Certificado de instalación eléctrica y memoria técnica de diseño", "Electrical installation certificate and design report", "ud",
     [("MO.ELE", 3), ("MT.CIE", 1)], [mn(T("Toda la instalación", "Whole installation"), 1)], ["08.001"])
item("08.003", "08", "Gestión de los residuos de la instalación", "Waste management", "ud", [("MO.PEO", 4)], [mn(T("Toda la obra", "Whole works"), 1)])
item("08.004", "08", "Seguridad y salud en la obra", "Site health and safety", "ud", [("MO.ELE", 4), ("MO.PEO", 4)], [mn(T("Toda la obra", "Whole works"), 1)])

# ------------------------------------------------------------------ el guion
def call(method, path, body=None, save=None):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    if save: c["save"] = save
    return c

D_ = {k: os.path.join(OUT, v) for k, v in {"planos": T("01-planos", "01-plans"), "render": "02-render", "pres": T("03-presupuesto", "03-budget"),
                                          "prog": T("04-programacion", "04-schedule"), "docs": T("05-documentos", "05-documents"), "data": T("datos", "data")}.items()}
for d_ in D_.values(): os.makedirs(d_, exist_ok=True)
B30 = os.path.join(OUT, T("Casa proyecto eléctrico.b30", "House electrical design.b30"))

calls = [call("POST", "/api/v1/projects", {"new": NAME})]
for i, fn in enumerate(PLAN_FNS):
    calls.append(call("POST", f"/api/v1/plans/{i}/draw", {"name": SHEETS[i], "json": fn()}))
calls.append(call("POST", f"/api/v1/plans/{P_3D}/draw", {"name": T("Modelo 3D", "3D model"), "json": plan_model()}))
for code, name in CH:
    calls.append(call("POST", "/api/v1/chapters", {"name": name, "code": code}))
made = set()
for it in ITEMS:
    calls.append(call("POST", "/api/v1/items", {"chapter": it["ch"], "code": it["code"], "name": it["name"], "unit": it["unit"], "quantity": 0}))
    for rc, q in it["bd"]:
        kind, rname, unit, price = R[rc]
        body = {"code": rc, "quantity": q}
        if rc not in made: body.update({"kind": kind, "name": rname, "unit": unit, "price": price}); made.add(rc)
        calls.append(call("POST", f"/api/v1/items/{it['code']}/resources", body))
    for m in it["meas"]:
        calls.append(call("POST", f"/api/v1/items/{it['code']}/measurements", dict(m, chapter=it["ch"])))
calls.append(call("PATCH", "/api/v1/schedule", {"start": "2027-05-03", "week": "1111100", "hours_per_day": 8, "crew": 2}))
SCHED = {   # días laborables y vínculos: la tierra va con la cimentación; las rozas esperan a la tabiquería; los mecanismos, a la pintura
    "07.001": (2, []), "07.002": (1, [("07.001", "FS", 0)]), "07.003": (1, [("07.002", "FS", 0)]),
    "01.001": (2, [("07.003", "FS", 0)]), "01.002": (1, [("01.001", "FS", 0)]), "01.003": (1, [("01.002", "FS", 0)]),
    "03.005": (5, [("07.001", "FS", 15)]), "03.004": (2, [("03.005", "SS", 2)]),
    "03.001": (3, [("03.005", "SS", 2)]), "03.002": (4, [("03.001", "SS", 1)]), "03.003": (1, [("03.002", "FS", 0)]),
    "07.004": (1, [("03.003", "FS", 0)]),
    "02.001": (1, [("03.003", "FS", 0)]), **{f"02.00{k}": (1, [("02.001", "FS", 0)]) for k in range(2, 10)},
    "06.001": (2, [("03.003", "FS", 0)]), "06.002": (3, [("06.001", "SS", 1)]), "06.003": (1, [("03.002", "FS", 0)]),
    "04.001": (2, [("03.002", "FS", 10)]), "04.002": (1, [("04.001", "SS", 0)]), "04.003": (2, [("04.001", "FS", 0)]), "04.004": (1, [("04.003", "SS", 1)]), "04.005": (1, [("04.003", "SS", 1)]),
    "05.001": (2, [("04.003", "FS", 0)]), "05.002": (1, [("05.001", "SS", 1)]), "05.003": (1, [("05.001", "FS", 0)]), "05.004": (1, [("05.001", "FS", 0)]),
    "05.005": (1, [("05.003", "FS", 0)]), "05.006": (1, [("05.003", "FS", 0)]),
    "08.001": (1, [("05.006", "FS", 0), ("02.009", "FS", 0), ("06.002", "FS", 0)]), "08.002": (1, [("08.001", "FS", 0)]),
    "08.003": (0, []), "08.004": (0, []),
}
for it in ITEMS:
    d, ps = SCHED.get(it["code"], (None, [(p, "FS", 0) for p in it["preds"]]))
    body = {"predecessors": [{"code": p, "type": t, "lag": l} for p, t, l in ps]}
    if d: body.update({"duration": d})
    calls.append(call("PATCH", f"/api/v1/schedule/{it['code']}", body))
calls.append(call("POST", "/api/v1/save", {"path": B30}))
calls.append(call("GET", "/api/v1/schedule", save=os.path.join(D_["data"], "schedule-pre.json")))
json.dump({"calls": calls}, open(os.path.join(OUT, "build.json"), "w"), ensure_ascii=False, indent=1)

def build2():
    pre = json.load(open(os.path.join(D_["data"], "schedule-pre.json")))
    days = pre["working_days"]
    c2 = [call("POST", "/api/v1/projects", {"path": B30})]
    for code in ("08.003", "08.004"):
        c2.append(call("PATCH", f"/api/v1/schedule/{code}", {"duration": days, "predecessors": [{"code": "07.001", "type": "SS", "lag": 0}]}))
    c2.append(call("POST", "/api/v1/save", {"path": B30}))
    c2.append(call("POST", "/api/v1/export", {"format": "plans-pdf", "plans": list(range(NSH)), "path": os.path.join(D_["planos"], T("Planos", "Plans") + ".pdf")}))
    for i, name in enumerate(SHEETS):
        c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": i, "dpi": 120, "number": f"{i + 1:02d}/{NSH:02d}", "path": os.path.join(D_["planos"], "png", f"{i + 1:02d}.png")}))
        c2.append(call("POST", "/api/v1/export", {"format": "dxf", "plan": i, "path": os.path.join(D_["planos"], "dxf", name + ".dxf")}))
    pres = T("Presupuesto", "Budget")
    for fmt_, ext in [("pdf", "pdf"), ("report-xlsx", "xlsx"), ("bc3", "bc3"), ("docx", "docx"), ("pptx", "pptx"), ("apu-pdf", "pdf")]:
        nm = pres + (T(" (análisis de precios)", " (unit price analysis)") if fmt_ == "apu-pdf" else T(" (informe)", " (report)") if fmt_ == "report-xlsx" else "")
        c2.append(call("POST", "/api/v1/export", {"format": fmt_, "path": os.path.join(D_["pres"], nm + "." + ext)}))
    c2.append(call("POST", "/api/v1/export", {"format": "xlsx", "path": os.path.join(D_["pres"], pres + " (BIM30 Excel).xlsx")}))
    c2.append(call("POST", "/api/v1/export", {"format": "schedule-xml", "path": os.path.join(D_["prog"], T("Programación", "Schedule") + ".xml")}))
    for it in ITEMS:   # el presupuesto enlazado con los planos
        linked = sorted({m["plan"] for m in it["meas"] if "plan" in m})
        if not linked: continue
        c2.append(call("GET", f"/api/v1/items/{it['code']}", save=os.path.join(D_["data"], "items", it["code"] + ".json")))
        for p in linked:
            c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": p, "item": it["code"], "dpi": 80, "number": f"{p + 1:02d}/{NSH:02d}",
                                                      "path": os.path.join(D_["data"], "items", f"{it['code']}-{p + 1:02d}.png")}))
    c2.append(call("GET", "/api/v1/schedule", save=os.path.join(D_["data"], "schedule.json")))
    c2.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D_["data"], "tree.json")))
    c2.append(call("POST", "/api/v1/render", {"plan": P_3D, "yaw": -132, "pitch": 22, "zoom": 2.4,
                                              "snapshot": os.path.join(D_["render"], T("Vista 3D del modelo", "3D model view") + ".png")}))
    c2.append(call("GET", "/api/v1/project", save=os.path.join(D_["data"], "project.json")))
    c2.append(call("GET", "/api/v1/plans", save=os.path.join(D_["data"], "plans.json")))
    return c2

meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D_, "plans": SHEETS, "script": "casa_electrica.py",
        "about": T("Casa de una planta de 160 m² diseñada para este ejemplo, con su instalación eléctrica completa: los planos,\nel cálculo de los circuitos, el presupuesto y la programación son propios.",
                   "Single-storey 160 m² house designed for this example, with its complete electrical installation: the drawings,\nthe circuit calculations, the budget and the schedule are our own."),
        "plans_text": T("siete láminas A3 (distribución, alumbrado, tomas, canalizaciones, unifilar, tierra y leyenda): PDF de todas, cada una en PNG y en DXF",
                        "seven A3 sheets (layout, lighting, receptacles, conduit runs, single-line diagram, earthing and legend): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria técnica con el cálculo eléctrico (Word) y el cálculo de los circuitos (Excel)", "the design report with the electrical calculations (Word) and the circuit calculations (Excel)"),
        "built": {"ground": BUILT},
        "areas": [[n, round(area(p), 2)] for n, p, _ in ROOMS]}
json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)

if len(sys.argv) > 3 and sys.argv[3] == "build2":
    json.dump({"calls": build2()}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build2")
elif len(sys.argv) <= 3:
    print("ok", len(calls), "llamadas;", OUT)
    for cl in CALC:
        print(f"  {cl['code']:5} n={cl['points']:2} P={cl['power_w']:5} I={cl['current_a']:5.2f} ≤ {cl['breaker_a']} ≤ {cl['iz_a']}  L={cl['length_m']:5.1f} far={cl['far_m']:5.1f}  ΔU={cl['drop_pct']:.2f} %  {'ok' if cl['ok'] else 'NO'}")
    print(f"  DI L={L_DI:.1f} ΔU={DU_DI:.2f} %   tierra R={R_EARTH:.2f} Ω (anillo {L_RING:.1f} m)")

# ------------------------------------------------------------------ segunda pasada: la memoria (con el cálculo) y los cuadros
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"

if len(sys.argv) > 3 and sys.argv[3] == "docs":
    dd = D_["data"]
    sch = json.load(open(os.path.join(dd, "schedule.json")))
    tree = json.load(open(os.path.join(dd, "tree.json")))
    prj = json.load(open(os.path.join(dd, "project.json")))
    qty = {}   # lo que la app ha medido en los planos
    for it in ITEMS:
        p = os.path.join(dd, "items", it["code"] + ".json")
        if os.path.exists(p): qty[it["code"]] = json.load(open(p))["used_in"][0]["quantity"]
    pem = tree["amount"]
    weeks = round(sch["working_days"] / 5)
    n_light = sum(c["points"] for c in CALC if c["code"] in ("C1", "C6"))
    n_sock = sum(c["points"] for c in CALC if c["code"] not in ("C1", "C6", "C9"))
    rcd_txt = {rid: f"{rid} ({T('clase', 'type')} {cls}): " + ", ".join(cs) for rid, (cls, cs) in RCD.items()}
    md = [f"# {T('Memoria técnica de diseño de la instalación eléctrica', 'Electrical installation design report')}", "", f"## {NAME}", "",
          T("Obra de ejemplo de BIM30. Toda la obra (planos, cálculo, presupuesto, programación y estos documentos) se ha hecho con la propia app, por su API.",
            "BIM30 sample project. The whole project (drawings, calculations, budget, schedule and these documents) was made with the app itself, through its API."), "",
          f"## 1. {T('Objeto', 'Purpose')}", "",
          T(f"Instalación eléctrica de baja tensión de una vivienda unifamiliar de una planta, de {num(BUILT)} m² útiles: tres dormitorios, dos baños, salón comedor, cocina, despacho y lavadero. "
            "Esta memoria describe la instalación, justifica sus circuitos y resume su presupuesto y su plazo, según el Reglamento Electrotécnico para Baja Tensión (REBT).",
            f"Low-voltage electrical installation of a {num(BUILT)} m² single-storey detached house: three bedrooms, two bathrooms, living and dining room, kitchen, study and laundry. "
            "This report describes the installation, justifies its circuits and summarises its budget and schedule, following the Spanish Low Voltage Regulations (REBT)."), "",
          f"## 2. {T('Previsión de potencia', 'Power demand')}", "",
          T(f"La vivienda tiene climatización por bomba de calor, así que su grado de electrificación es **elevado** (ITC-BT-10): {num(P_GRADE, 0)} W a {num(U, 0)} V, con un interruptor general de {I_IGA} A.",
            f"The house has heat-pump air conditioning, so its electrification grade is **high** (ITC-BT-10): {num(P_GRADE, 0)} W at {num(U, 0)} V, with a {I_IGA} A main breaker."), "",
          f"## 3. {T('Descripción de la instalación', 'Installation description')}", "",
          f"- {T('Acometida y medida', 'Service and metering')}: " + T("caja de protección y medida CPM2-D2/4 en una hornacina del vallado, leída desde la calle.",
                                                                     "CPM2-D2/4 meter and service box in a niche in the fence, read from the street."),
          f"- {T('Derivación individual', 'Service cable')}: " + T(f"RZ1-K 2×{S_DI}+T{S_DI} mm² de cobre con hilo de mando, en zanja con tubo Ø90 y dentro bajo tubo Ø32: {num(L_DI, 1)} m.",
                                                                   f"RZ1-K 2×{S_DI}+E{S_DI} mm² copper with control wire, in a trench with a Ø90 duct and indoors in Ø32 conduit: {num(L_DI, 1)} m."),
          f"- {T('Cuadro general', 'Main board')}: " + T(f"en el vestíbulo, junto a la entrada, a 1,60 m: IGA de {I_IGA} A, protector de sobretensiones transitorias y permanentes, tres diferenciales de 30 mA ({'; '.join(rcd_txt.values())}) y un interruptor automático por circuito. "
                                                         "Los circuitos de los dormitorios (C6 y C7) llevan además detección de arco (AFDD).",
                                                         f"in the entrance hall, next to the door, at 1.60 m: {I_IGA} A main breaker, transient and permanent surge protector, three 30 mA RCDs ({'; '.join(rcd_txt.values())}) and an MCB per circuit. "
                                                         "The bedroom circuits (C6 and C7) also have arc-fault detection (AFDD)."),
          f"- {T('Circuitos', 'Circuits')}: " + T(f"{len(ORDER)} circuitos con conductores H07Z1-K de cobre bajo tubo corrugado empotrado: {n_light} puntos de alumbrado (con los detectores y extractores) y {n_sock} tomas de corriente.",
                                                  f"{len(ORDER)} circuits with H07Z1-K copper conductors in embedded corrugated conduit: {n_light} lighting points (with the smoke alarms and fans) and {n_sock} receptacles."),
          f"- {T('Equipos', 'Equipment')}: " + T(f"bomba de calor multi-split 1×4 de 8 kW con {len(IDU)} unidades interiores, termo eléctrico de 100 l, {len(FANS)} extractores con temporizador y {len(SMOKE)} detectores de humo interconectados.",
                                                 f"8 kW 1×4 multi-split heat pump with {len(IDU)} indoor units, 100 l electric water heater, {len(FANS)} fans with timer and {len(SMOKE)} interconnected smoke alarms."),
          f"- {T('Puesta a tierra', 'Earthing')}: " + T(f"anillo de cobre desnudo de 35 mm² bajo la cimentación ({num(L_RING, 1)} m), {len(RODS)} picas de 2 m, arqueta con puente de comprobación y línea principal de tierra de 16 mm².",
                                                        f"35 mm² bare copper ring under the foundations ({num(L_RING, 1)} m), {len(RODS)} rods of 2 m, a pit with a test link and a 16 mm² main earthing conductor."), "",
          f"## 4. {T('Cálculo de los circuitos', 'Circuit calculations')}", "",
          T("Cada circuito se calcula con la previsión de la ITC-BT-25: la potencia es P = n · Ia · Fs · Fu (n puntos, Ia potencia prevista por punto, Fs simultaneidad y Fu utilización) "
            f"y la intensidad, I = P / U. Se comprueba que I ≤ In (el interruptor automático) ≤ Iz (la intensidad admisible del cable bajo tubo empotrado, UNE-HD 60364-5-52) "
            f"y que la caída de tensión no pasa del 3 %. La línea de cada circuito (plano 04) es un árbol desde el cuadro: cada punto se une al más cercano de los ya conectados, como con las cajas de registro. "
            f"La caída se suma tramo a tramo, ΔU = Σ 2 · L · I / (γ · S), con γ = {num(GAMMA, 0)} m/Ω·mm² y en cada tramo la intensidad de los puntos que cuelgan de él, hasta el punto más desfavorable. "
            "El circuito C4 se desdobla en tres de 16 A, como permite la ITC-BT-25.",
            "Each circuit is calculated with the ITC-BT-25 method: the power is P = n · Ia · Fs · Fu (n points, Ia expected power per point, Fs simultaneity and Fu utilisation) "
            f"and the current is I = P / U. It is checked that I ≤ In (the MCB) ≤ Iz (the current-carrying capacity of the cable in embedded conduit, IEC 60364-5-52) "
            f"and that the voltage drop stays within 3 %. Each circuit's run (plan 04) is a tree from the board: every point joins the nearest one already wired, as with junction boxes. "
            f"The drop is added run by run, ΔU = Σ 2 · L · I / (γ · S), with γ = {num(GAMMA, 0)} m/Ω·mm² and on each run the current of the points beyond it, up to the worst point. "
            "Circuit C4 is split into three 16 A circuits, as ITC-BT-25 allows."), "",
          f"| {T('Circuito', 'Circuit')} | {T('Puntos', 'Points')} | Ia (W) | Fs | Fu | P (W) | I (A) | In (A) | {T('Sección', 'Section')} | Iz (A) | {T('Línea (m)', 'Run (m)')} | {T('Al punto peor (m)', 'To worst point (m)')} | ΔU (%) | {T('Cumple', 'Passes')} |",
          "|---|---:|---:|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---|"]
    for cl in CALC:
        md.append(f"| {cl['code']} {cl['name']} | {cl['points']} | {num(cl['ia_w'], 0)} | {num(cl['fs'])} | {num(cl['fu'])} | {num(cl['power_w'], 0)} | {num(cl['current_a'])} | "
                  f"{'AFDD ' if cl['afdd'] else ''}{cl['breaker_a']} | 2×{num(cl['section_mm2'], 1)}+T · Ø{cl['tube_mm']} | {num(cl['iz_a'], 1)} | {num(cl['length_m'], 1)} | {num(cl['far_m'], 1)} | {num(cl['drop_pct'])} | {T('Sí', 'Yes') if cl['ok'] else 'No'} |")
    md += ["", T(f"Todos los circuitos cumplen. La caída de tensión mayor es la del circuito {max(CALC, key=lambda c: c['drop_pct'])['code']}: {num(max(c['drop_pct'] for c in CALC))} %.",
                 f"Every circuit passes. The largest voltage drop is circuit {max(CALC, key=lambda c: c['drop_pct'])['code']}'s: {num(max(c['drop_pct'] for c in CALC))} %."), "",
           f"### 4.1 {T('Derivación individual', 'Service cable')}", "",
           T(f"Con {num(P_GRADE, 0)} W, I = {num(P_GRADE / U)} A ≤ {I_IGA} A ≤ Iz = {num(IZ_B1[S_DI], 0)} A con {S_DI} mm². "
             f"Su caída de tensión, con L = {num(L_DI, 1)} m, es ΔU = {num(DU_DI)} %, por debajo del 1,5 % de la ITC-BT-15 para un solo usuario.",
             f"With {num(P_GRADE, 0)} W, I = {num(P_GRADE / U)} A ≤ {I_IGA} A ≤ Iz = {num(IZ_B1[S_DI], 0)} A with {S_DI} mm². "
             f"Its voltage drop, with L = {num(L_DI, 1)} m, is ΔU = {num(DU_DI)} %, below the 1.5 % ITC-BT-15 allows for a single user."), "",
           f"### 4.2 {T('Puesta a tierra', 'Earthing')}", "",
           T(f"Con un terreno de ρ = {num(RHO, 0)} Ω·m (ITC-BT-18): el anillo, R = 2ρ/L = 2 · {num(RHO, 0)} / {num(L_RING, 1)} = {num(R_RING)} Ω; cada pica, R = ρ/L = {num(R_ROD, 1)} Ω. "
             f"En paralelo, R = {num(R_EARTH)} Ω, muy por debajo de los 37 Ω recomendados para un edificio sin pararrayos y de los 800 Ω que, con diferenciales de 30 mA, limitan la tensión de contacto a 24 V.",
             f"With soil resistivity ρ = {num(RHO, 0)} Ω·m (ITC-BT-18): the ring, R = 2ρ/L = 2 · {num(RHO, 0)} / {num(L_RING, 1)} = {num(R_RING)} Ω; each rod, R = ρ/L = {num(R_ROD, 1)} Ω. "
             f"In parallel, R = {num(R_EARTH)} Ω, well below the 37 Ω recommended for a building without a lightning rod and the 800 Ω that, with 30 mA RCDs, keeps the touch voltage under 24 V."), "",
           f"## 5. {T('Mediciones desde los planos', 'Quantities from the drawings')}", "",
           T("El presupuesto se mide en los planos: los mecanismos, las luminarias, los detectores y los aparatos del cuadro se cuentan por su nombre BIM; los cables, por la longitud de la línea de cada circuito; "
             "la tierra y la derivación individual, por la longitud de sus capas; las ayudas de albañilería, por la superficie de los recintos.",
             "The budget is measured on the drawings: switches, fittings, smoke alarms and board devices are counted by their BIM name; the cables, from each circuit's run length; "
             "the earthing and the service cable, from their layers' lengths; the builder's work, from the room areas."), "",
           f"| {T('Partida', 'Item')} | {T('Cantidad', 'Quantity')} |", "|---|---:|"]
    for it in ITEMS:
        if it["code"] in qty and any("plan" in m for m in it["meas"]):
            md.append(f"| {it['code']} {it['name']} | {num(qty[it['code']])} {it['unit']} |")
    md += ["", f"## 6. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Presupuesto de ejecución material', 'Construction cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Presupuesto de contrata (con gastos generales y beneficio)', 'Contract price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T(f"Repercusión: {money(pem / BUILT)} por m² útil. Precios orientativos.", f"Cost per m² of floor area: {money(pem / BUILT)}. Indicative prices."), "",
           f"## 7. {T('Plazo de ejecución', 'Construction schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables (unas {weeks} semanas). La tierra se pone con la cimentación; "
             "las rozas esperan a la tabiquería y los mecanismos y las luminarias, a la pintura.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days (about {weeks} weeks). The earthing goes in with the foundations; "
             "the chases wait for the partitions, and the switches and fittings for the painting."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 8. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D_['planos'])}: {T('siete láminas A3 en PDF, PNG y DXF', 'seven A3 sheets as PDF, PNG and DXF')}.",
           f"- {os.path.basename(D_['render'])}: {T('la vista 3D del modelo', 'the 3D model view')}.",
           f"- {os.path.basename(D_['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D_['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D_['docs'])}: {T('esta memoria y el cálculo de los circuitos en Excel', 'this report and the circuit calculations in Excel')}.",
           f"- {os.path.basename(B30)}: {T('la obra entera, que se abre con BIM30', 'the whole project, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md),
                                               "path": os.path.join(D_["docs"], T("Memoria técnica de la instalación eléctrica", "Electrical design report") + ".docx")})]
    rows = [[cl["code"], cl["name"], cl["rcd"], cl["points"], cl["ia_w"], cl["fs"], cl["fu"], cl["power_w"], cl["current_a"], ("AFDD " if cl["afdd"] else "") + f"{cl['breaker_a']} A",
             f"2×{num(cl['section_mm2'], 1)}+T", cl["tube_mm"], cl["iz_a"], cl["length_m"], cl["far_m"], cl["drop_pct"], T("Sí", "Yes") if cl["ok"] else "No"] for cl in CALC]
    rows.append([T("DI", "Service"), T("Derivación individual", "Service cable"), "IGA 40 A", "", "", "", "", P_GRADE, round(P_GRADE / U, 2), f"{I_IGA} A",
                 f"2×{S_DI}+T", 32, IZ_B1[S_DI], round(L_DI, 1), round(L_DI, 1), round(DU_DI, 2), T("Sí", "Yes")])
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T("Cálculo de los circuitos: previsión (ITC-BT-25), protección, sección y caída de tensión", "Circuit calculations: demand (ITC-BT-25), protection, section and voltage drop"),
                                                   "sheet": T("Circuitos", "Circuits"),
                                                   "columns": [T("Circuito", "Circuit"), T("Nombre", "Name"), T("Diferencial", "RCD"), T("Puntos", "Points"), "Ia (W)", "Fs", "Fu", "P (W)", "I (A)",
                                                               T("Protección", "Protection"), T("Sección (mm²)", "Section (mm²)"), T("Tubo (mm)", "Conduit (mm)"), "Iz (A)", T("Línea (m)", "Run (m)"), T("Al punto peor (m)", "To worst point (m)"), "ΔU (%)", T("Cumple", "Passes")],
                                                   "rows": rows, "path": os.path.join(D_["docs"], T("Cálculo de los circuitos", "Circuit calculations") + ".xlsx")}))
    srows = [[t["code"], ("" if t["level"] == 0 else "   ") + t["name"], t["duration"], fdate(t["start"]), fdate(t["finish"]),
              ", ".join(f"{p['code']} {p['type']}" + (f"+{p['lag']}" if p["lag"] else "") for p in (t.get("predecessors") or [])),
              T("Sí", "Yes") if t.get("critical") else ""] for t in sch["tasks"]]
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T(f"Programación: del {fdate(sch['start'])} al {fdate(sch['finish'])}, {sch['working_days']} días laborables",
                                                                 f"Schedule: {fdate(sch['start'])} to {fdate(sch['finish'])}, {sch['working_days']} working days"),
                                                   "sheet": T("Programación", "Schedule"),
                                                   "columns": [T("Código", "Code"), T("Actividad", "Activity"), T("Días", "Days"), T("Inicio", "Start"), T("Fin", "Finish"),
                                                               T("Predecesoras", "Predecessors"), T("Crítica", "Critical")], "rows": srows,
                                                   "path": os.path.join(D_["prog"], T("Programación", "Schedule") + ".xlsx")}))
    json.dump({"calls": docs}, open(os.path.join(OUT, "docs.json"), "w"), ensure_ascii=False, indent=1)
    # lo que enseña la página del cálculo eléctrico
    meta["electrical"] = {"power_w": P_GRADE, "voltage": U, "main_breaker_a": I_IGA, "circuits": CALC,
                          "rcds": [{"id": rid, "type": cls, "circuits": cs} for rid, (cls, cs) in RCD.items()],
                          "service": {"section_mm2": S_DI, "length_m": round(L_DI, 1), "drop_pct": round(DU_DI, 2), "current_a": round(P_GRADE / U, 2)},
                          "earth": {"rho": RHO, "ring_m": round(L_RING, 1), "rods": len(RODS), "r_ring": round(R_RING, 2), "r_rod": round(R_ROD, 1), "r_total": round(R_EARTH, 2)},
                          "counts": {"lights": n_light, "receptacles": n_sock, "switches": N_SW + N_SW2},
                          "sheets": [1, 2, 3, 4, 5]}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
