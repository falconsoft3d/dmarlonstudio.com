#!/usr/bin/env python3
"""Obra de ejemplo 10: una casa sobre una cascada, de tres niveles, con sus terrazas en voladizo.

Inspirada en la Casa de la Cascada (Frank Lloyd Wright, 1936-1939), pero redibujada con planos propios y
aproximados: la distribución, las medidas, la estructura, las instalaciones, el presupuesto y la programación
son del ejemplo, no de la casa real.

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que hacen la obra entera con la propia app:
20 láminas (emplazamiento sobre el terreno, plantas, cubiertas, alzados, secciones, el perfil del arroyo y de
la cascada, la estructura con los dos voladizos calculados por la app y las instalaciones de electricidad,
fontanería, saneamiento y climatización), el modelo 3D con el terreno y el agua, el presupuesto medido desde
los planos, la programación, la memoria con el cálculo de los voladizos y los cuadros en Excel.

    python3 scripts/examples/casa_cascada.py <carpeta de salida> <idioma es|en>
    python3 scripts/examples/casa_cascada.py <carpeta de salida> <idioma es|en> build2
    python3 scripts/examples/casa_cascada.py <carpeta de salida> <idioma es|en> docs
"""
import json, math, os, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "casa-cascada"
NAME = T("Casa sobre la cascada", "House over the waterfall")

def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
def box(cx, cy, w, d): return rect(cx - w / 2, cy - d / 2, cx + w / 2, cy + d / 2)
def area(p): return abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))) / 2
def centroid(p):
    xs = [q[0] for q in p]; ys = [q[1] for q in p]
    return ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2)
def num(v, d=2):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t

# ------------------------------------------------------------------ el sitio (metros; X al este, Y al norte, Z sobre el borde de la cascada)
# El arroyo baja de norte a sur entre x = -2 y x = 12 y cae 4,5 m por el borde de roca (y = 0) a la poza.
CH0, CH1 = -2.0, 12.0          # las orillas del cauce
FALL = 4.5                     # la altura de la cascada
WATER_UP, WATER_POOL = -0.10, -4.60
def zt(x, y):
    """La cota del terreno: el cauce, las orillas que suben, la ladera del norte y la caída de la cascada."""
    out = max(0.0, CH0 - x, x - CH1)                 # lo que se aleja del cauce
    z = -0.40 + 0.02 * max(y, 0) + min(out * 0.55, 7.0)
    if y > 12: z += (y - 12) * 0.42 * min(1.0, out / 3.0)   # la ladera (el cauce sigue hacia el norte)
    if y < 0:   # al sur del borde: la poza y el arroyo que sigue bajando
        f = max(0.0, min(1.0, 1 - out / 12.0))
        z -= (FALL + 0.5) * f + 0.08 * (-y)
        if out == 0 and y > -14: z = -5.10 + 0.01 * (-y)
    return round(z, 3)
POINTS = []
for j in range(26):
    for i in range(23):
        x, y = -20 + i * 2.5, -22 + j * 2.5
        if -0.6 < y < 0.6: continue
        POINTS.append([f"T{len(POINTS) + 1:03d}", round(x, 2), round(y, 2), zt(x, y)])
for x in [CH0 - 2 + k * 1.0 for k in range(19)]:   # el borde de la cascada: dos filas de puntos muy juntas
    POINTS.append([f"T{len(POINTS) + 1:03d}", round(x, 2), 0.25, zt(x, 0.25)])
    POINTS.append([f"T{len(POINTS) + 1:03d}", round(x, 2), -0.25, zt(x, -0.25)])
EARTH = {"points": POINTS, "level": None, "swell": 1.25, "cut_slope": 1.0, "fill_slope": 1.5, "contour_step": 1.0}

# ------------------------------------------------------------------ la casa: tres niveles y sus terrazas
Z1, Z2, Z3, ZR = 3.20, 6.40, 9.40, 12.40     # cotas de los suelos y de la cubierta alta
SL = 0.25                                   # canto de los forjados
TH_ST, TH_GL = 0.45, 0.08                    # muro de piedra y cerramiento de vidrio
CORE = rect(14, 6, 19, 16)                  # el núcleo de piedra: cocina, escalera y chimenea
CORE3 = rect(14, 13, 19, 16)                # en la planta tercera solo sube la escalera
L1_ROOMS = [   # nombre, polígono
    (T("Sala", "Living room"), rect(0, 3, 14, 13)),
    (T("Cocina", "Kitchen"), rect(14, 6, 19, 11)),
    (T("Escalera y chimenea", "Stair and chimney"), rect(14, 11, 19, 16)),
    (T("Vestíbulo de entrada", "Entrance hall"), rect(6, 13, 11, 16)),
]
L1_TERR = [(T("Terraza sur", "South terrace"), rect(-1.5, -2.5, 15.5, 3)), (T("Terraza oeste", "West terrace"), rect(-5, 6, 0, 11))]
L2_ROOMS = [
    (T("Dormitorio principal", "Main bedroom"), rect(4, 7.5, 11, 13)),
    (T("Vestidor", "Dressing room"), rect(11, 7.5, 14, 10.5)),
    (T("Baño principal", "Main bathroom"), rect(11, 10.5, 14, 13)),
    (T("Dormitorio 2", "Bedroom 2"), rect(0, 7.5, 4, 13)),
    (T("Dormitorio 3", "Bedroom 3"), rect(14, 9, 19, 13)),
    (T("Baño 2", "Bathroom 2"), rect(14, 6, 19, 9)),
    (T("Escalera", "Stair"), rect(14, 13, 19, 16)),
]
L2_TERR = [(T("Terraza alta", "Upper terrace"), rect(3, 2.5, 13, 7.5))]
L3_ROOMS = [
    (T("Estudio", "Study"), rect(10, 9, 19, 13)),
    (T("Galería", "Gallery"), rect(10, 13, 14, 16)),
    (T("Escalera", "Stair"), rect(14, 13, 19, 16)),
]
L3_TERR = [(T("Terraza del estudio", "Study terrace"), rect(10, 5.5, 16, 9))]
LEVELS = [(T("Planta primera", "First floor"), Z1, L1_ROOMS, L1_TERR), (T("Planta segunda", "Second floor"), Z2, L2_ROOMS, L2_TERR),
          (T("Planta tercera", "Third floor"), Z3, L3_ROOMS, L3_TERR)]
def outline(rooms): return [p for _, p in rooms]
BUILT = [round(sum(area(p) for _, p in rs), 2) for _, _, rs, _ in LEVELS]
TERRACES = round(sum(area(p) for _, _, _, ts in LEVELS for _, p in ts), 2)

# los muros: de piedra (los del norte, el núcleo y la chimenea) y de vidrio (los que miran al arroyo)
def win(at_, w, h=2.0, sill=0.4, op="fixed"): return {"k": "window", "op": op, "at": round(at_, 3), "w": w, "h": h, "sill": sill}
def door(at_, w, h=2.2, op="simple"): return {"k": "door", "op": op, "at": round(at_, 3), "w": w, "h": h}
L1_STONE = [([(0, 13), (6, 13)], []), ([(11, 13), (14, 13)], []), ([(6, 16), (11, 16)], [door(2.5, 1.2, 2.3)]),
            ([(6, 13), (6, 16)], []), ([(11, 13), (11, 16)], [])]
L1_GLASS = [([(0, 3), (14, 3)], [door(3.0, 2.4, 2.4, "double"), door(11.0, 2.4, 2.4, "double")] + [win(x, 1.6) for x in (1.2, 5.2, 7.0, 8.8)]),
            ([(0, 3), (0, 13)], [door(5.5, 1.8, 2.4, "double")] + [win(y, 1.6) for y in (1.4, 3.3, 7.6, 9.4)])]
L2_STONE = [([(0, 13), (14, 13)], []), ([(11, 7.5), (11, 13)], [door(1.5, 0.8, 2.1), door(4.2, 0.8, 2.1)]), ([(4, 7.5), (4, 13)], [door(4.6, 0.9, 2.1)]),
            ([(11, 10.5), (14, 10.5)], [])]
L2_GLASS = [([(0, 7.5), (14, 7.5)], [win(1.8, 1.4, 1.9, 0.5), door(5.5, 2.0, 2.3, "double"), win(8.5, 1.4, 1.9, 0.5), win(12.5, 1.2, 1.4, 1.0)]),
            ([(0, 7.5), (0, 13)], [win(2.7, 1.6, 1.6, 0.8)])]
L3_STONE = [([(10, 16), (14, 16)], []), ([(10, 13), (10, 16)], []), ([(19, 9), (19, 13)], [win(2.0, 1.2, 1.2, 1.0)])]
L3_GLASS = [([(10, 9), (19, 9)], [door(3.0, 1.8, 2.3, "double"), win(6.0, 1.6, 1.6, 0.8)]), ([(10, 9), (10, 13)], [win(2.0, 1.6, 1.6, 0.8)]),
            ([(10, 13), (14, 13)], [door(2.0, 0.9, 2.1)])]
# los huecos del núcleo, a lo largo de su contorno desde (14, 6)
CORE_OPS = {1: [door(27.0, 0.9, 2.1), win(13.0, 1.2, 1.2, 1.0)], 2: [door(24.0, 0.9, 2.1), win(5.0, 1.2, 1.4, 0.9)],
            3: [door(2.5, 0.9, 2.1), door(14.5, 0.9, 2.1)]}
HATCH = rect(5.5, 3.3, 8.5, 6.3)       # la escalera colgante: baja de la sala al arroyo
PIERS = [(x, y) for x in (1.5, 5.0, 9.0, 12.5) for y in (3.0, 11.0)]   # los machones de piedra, sobre las rocas del cauce
PIER_W, PIER_D = 1.0, 1.6
BEAMS_X = (1.5, 5.0, 9.0, 12.5)        # las vigas del voladizo principal (de norte a sur)
BEAM_B, BEAM_H = 0.40, 1.20
B1_Y0, B1_Y1 = 13.0, -2.5               # de la entrada a la punta de la terraza sur
B2_X = (4.0, 7.5, 11.0)                 # las vigas de la terraza alta
B2_B, B2_H = 0.40, 1.00
B2_Y0, B2_Y1 = 13.0, 2.5

# ------------------------------------------------------------------ JSON del CAD
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def wall(pts, th, h, ops=(), closed=False, l="Muros", mat=None, g=None, z=0):
    e = {"t": "wall", "p": P(pts), "hz": h, "l": l, "xd": {"th": th, "ops": list(ops)}}
    if closed: e["cl"] = True
    if mat: e["mt"] = mat
    if g: e["g"] = g
    if z: e["z"] = z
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
def dim(a, b, through, l="Cotas"): return {"t": "dim", "p": P([a, b, through]), "l": l}
def plan(layers, ents, message="", window=None):
    ops = layers + [{"op": "add", "entities": ents}]
    if window: ops.append({"op": "window", "box": list(window)})   # el trozo que enseña la lámina (y su escala)
    return {"message": message, "ops": ops}
def ctext(x, y, s, h, l="Textos"): return text(x - len(s) * h * 0.27, y, s, h, l)

def north(x, y, s=1.0):
    return [line((x, y - s), (x, y + s), "Textos"), line((x, y + s), (x - 0.35 * s, y + 0.3 * s), "Textos"),
            line((x, y + s), (x + 0.35 * s, y + 0.3 * s), "Textos"), text(x - 0.25 * s, y + 1.3 * s, "N", 0.6 * s)]

def stream_outline(l="Arroyo"):
    """El cauce y la poza vistos en planta, con el borde de la cascada."""
    e = [line((CH0, 40), (CH0, 0), l), line((CH1, 40), (CH1, 0), l), line((CH0 - 2.5, 0), (CH1 + 2.5, 0), l),
         pline([(CH0 - 3, 0), (CH0 - 4, -6), (CH0 - 3, -13), (CH1 + 2, -14), (CH1 + 4, -7), (CH1 + 3, 0)], l)]
    for k in range(6):   # el agua que cae: trazos cortos bajo el borde
        x = CH0 + 1 + k * 2.4
        e.append(line((x, -0.3), (x, -1.6), l))
    return e

def parapet(p, rooms):
    """El antepecho de una terraza: sus bordes libres, sin el que toca la casa (una polilínea abierta)."""
    cx, cy = centroid(p)
    def inside(q, x, y): return q[0][0] < x < q[2][0] and q[0][1] < y < q[2][1]
    for i in range(4):
        a, b = p[i], p[(i + 1) % 4]
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        ox, oy = mx + (0.3 if mx > cx + 1e-6 else -0.3 if mx < cx - 1e-6 else 0), my + (0.3 if my > cy + 1e-6 else -0.3 if my < cy - 1e-6 else 0)
        if any(inside(q, ox, oy) for _, q in rooms): return [p[(i + 1 + k) % 4] for k in range(4)]
    return p + [p[0]]
def level_plan(k, labels=True, furniture=True, l_room="Recintos", l_terr="Terrazas", mat=False):
    """Una planta: los muros de piedra y de vidrio, el núcleo, los recintos y las terrazas con su antepecho."""
    name, z, rooms, terr = LEVELS[k]
    stone, glass = [(L1_STONE, L1_GLASS), (L2_STONE, L2_GLASS), (L3_STONE, L3_GLASS)][k]
    h = (Z2 - Z1) - SL if k < 2 else (ZR - Z3) - SL
    e = [wall(CORE if k < 2 else CORE3, TH_ST, h, CORE_OPS[k + 1], closed=True, l="Muros de piedra", mat="stone" if mat else None, g=T("Núcleo de piedra", "Stone core"), z=z if mat else 0)]
    for pts, ops in stone: e.append(wall(pts, TH_ST, h, ops, l="Muros de piedra", mat="stone" if mat else None, z=z if mat else 0))
    for pts, ops in glass: e.append(wall(pts, TH_GL, h, ops, l="Cerramientos de vidrio", mat="glass" if mat else None, g=T("Carpintería de acero con vidrio", "Steel-framed glazing"), z=z if mat else 0))
    for nm, p in rooms:
        e.append(pline(p, l_room, g=nm))
        if labels:
            cx, cy = centroid(p)
            e.append(ctext(cx, cy + 0.15, nm, 0.32, "Recintos (nombres)"))
            e.append(ctext(cx, cy - 0.45, f"{num(area(p))} m²", 0.26, "Recintos (nombres)"))
    for nm, p in terr:
        e.append(pline(p, l_terr, g=nm))
        e.append(pline(parapet(p, rooms), "Antepechos", closed=False))
        if labels:
            cx, cy = centroid(p)
            e.append(ctext(cx, cy, nm, 0.32, "Recintos (nombres)"))
            e.append(ctext(cx, cy - 0.6, f"{num(area(p))} m²", 0.26, "Recintos (nombres)"))
    return e

LEVEL_LAYERS = [layer("Muros de piedra", 33), layer("Cerramientos de vidrio", 4), layer("Recintos", 9), layer("Terrazas", 2), layer("Antepechos", 8),
                layer("Recintos (nombres)", 7), layer("Mobiliario", 8), layer("Cotas", 5), layer("Textos", 7)]

def furniture(k):
    e = []
    if k == 0:
        e += [pline(rect(1.0, 8.5, 4.2, 9.4), "Mobiliario"), pline(rect(1.0, 9.4, 1.9, 12.0), "Mobiliario"), pline(rect(2.2, 10.2, 3.6, 11.4), "Mobiliario"),
              pline(rect(9.0, 9.6, 12.4, 10.8), "Mobiliario"), pline(rect(12.0, 11.2, 13.6, 12.6), "Mobiliario"),
              pline(HATCH, "Mobiliario"), text(5.7, 4.6, T("Escalera al arroyo", "Stair to the stream"), 0.24),
              pline(rect(14.4, 6.4, 15.1, 10.6), "Mobiliario"), pline(rect(15.1, 6.4, 18.6, 7.1), "Mobiliario")]
        for k2 in range(6): e.append(line((5.5, 3.3 + k2 * 0.5), (8.5, 3.3 + k2 * 0.5), "Mobiliario"))
    if k == 1:
        e += [pline(rect(6.2, 9.5, 8.4, 11.6), "Mobiliario"), pline(rect(0.6, 9.8, 2.2, 11.8), "Mobiliario"), pline(rect(15.0, 10.0, 16.6, 12.0), "Mobiliario"),
              pline(rect(12.3, 11.0, 13.7, 12.6), "Mobiliario"), circle(11.6, 11.2, 0.25, "Mobiliario"), pline(rect(14.4, 6.4, 16.0, 7.2), "Mobiliario")]
    if k == 2:
        e += [pline(rect(12.0, 10.2, 15.0, 11.4), "Mobiliario"), pline(rect(16.0, 11.8, 18.6, 12.6), "Mobiliario")]
    for k2 in range(8):   # la escalera del núcleo
        e.append(line((14.5, 13.5 + k2 * 0.3), (16.5, 13.5 + k2 * 0.3), "Mobiliario"))
    return e

def level_dims(k):
    e = []
    if k == 0:
        e += [dim((-1.5, -2.5), (15.5, -2.5), (0, -4.0)), dim((0, 3), (14, 3), (0, 1.2)), dim((15.5, -2.5), (15.5, 3), (17.5, 0)), dim((19, 6), (19, 16), (20.6, 0)),
              dim((-5, 6), (0, 6), (0, 4.6))]
    elif k == 1:
        e += [dim((3, 2.5), (13, 2.5), (0, 1.0)), dim((13, 2.5), (13, 7.5), (16.6, 0)), dim((0, 13), (19, 13), (0, 17.4))]
    else:
        e += [dim((10, 5.5), (16, 5.5), (0, 4.2)), dim((16, 5.5), (16, 9), (20.6, 0)), dim((10, 16), (19, 16), (0, 17.4))]
    return e

def plan_level(k):
    name, z, _, _ = LEVELS[k]
    e = level_plan(k) + furniture(k) + level_dims(k) + north(24, 12)
    if k == 0: e += stream_outline("Arroyo")
    e += [text(-5, 19, f"{name.upper()} · +{num(z)}", 0.7), text(-5, 18, T("Muros de piedra arenisca de 45 cm; cerramientos de acero y vidrio", "45 cm sandstone walls; steel and glass enclosures"), 0.35)]
    lay = LEVEL_LAYERS + ([layer("Arroyo", 4)] if k == 0 else [])
    return plan(lay, e, name, (-7, -5.5, 27, 20.5) if k == 0 else None)

# ---- 01 emplazamiento: el terreno (curvas de la app), el arroyo, la cascada y la huella de la casa
def plan_site():
    e = stream_outline("Arroyo")
    for _, _, rooms, terr in LEVELS[:1]:
        for _, p in rooms + terr: e.append(pline(p, "Huella de la casa"))
    e.append(pline(CORE, "Huella de la casa"))
    e += [pline([(24, 40), (22, 26), (19, 18), (17, 16)], "Camino", closed=False), pline([(27, 40), (25, 26), (22, 18), (19.5, 16.5)], "Camino", closed=False),
          text(24.5, 30, T("Camino de acceso", "Driveway"), 0.6, rot=72),
          text(CH0 + 2, 24, T("Arroyo", "Stream"), 0.8, rot=90), text(CH0 + 1, -9, T("Poza", "Pool"), 0.8),
          text(CH1 + 3.2, -1.2, T(f"Cascada · {num(FALL)} m", f"Waterfall · {num(FALL)} m"), 0.6),
          text(37, 35, T("EMPLAZAMIENTO", "SITE PLAN"), 0.9), text(37, 33.6, T("Curvas de nivel cada 1 m", "1 m contours"), 0.5),
          text(37, 32.4, T(f"Topografía de {len(POINTS)} puntos: la app", f"{len(POINTS)}-point survey: the app"), 0.45),
          text(37, 31.6, T("triangula el terreno y traza las curvas", "triangulates the ground and draws the contours"), 0.45)]
    e += north(42, 22, 1.6)
    return plan([layer("Arroyo", 4), layer("Huella de la casa", 1), layer("Camino", 8), layer("Textos", 7)], e, T("Emplazamiento", "Site plan"), (-20, -15.5, 52, 38.5))

# ---- 02 el arroyo: cimentación, machones y escalera colgante
def plan_foundation():
    e = stream_outline("Arroyo")
    for x, y in PIERS:
        e.append(pline(box(x, y, PIER_W, PIER_D), "Machones", hz=Z1 - SL - BEAM_H + 0.4, z=-0.4, g=T("Machón de piedra", "Stone pier")))
        e.append(pline(box(x, y, PIER_W + 0.6, PIER_D + 0.6), "Zapatas en roca", hz=0.6, z=-1.0, g=T("Encepado anclado a la roca", "Footing anchored to the rock")))
    e.append(pline(CORE, "Muros de piedra", hz=Z1, z=0))
    e.append(pline(rect(13.7, 5.7, 19.3, 16.3), "Zapatas en roca", hz=0.7, z=-0.7, g=T("Zapata corrida del núcleo", "Core strip footing")))
    e += [pline(rect(5.5, 3.3, 8.5, 6.3), "Escalera colgante"), text(5.6, 6.6, T("Escalera colgante al arroyo", "Hanging stair to the stream"), 0.3),
          pline(rect(5.6, 2.0, 8.4, 3.3), "Escalera colgante")]
    for k in range(5): e.append(line((5.5, 2.0 + k * 0.26), (8.5, 2.0 + k * 0.26), "Escalera colgante"))
    for x, y in PIERS: e.append(text(x - 0.45, y + 1.0, "M" + str(PIERS.index((x, y)) + 1), 0.3))
    e += [text(-5, 19, T("NIVEL DEL ARROYO · CIMENTACIÓN", "STREAM LEVEL · FOUNDATIONS"), 0.7),
          text(-5, 18, T("Machones de mampostería sobre encepados de hormigón anclados a la roca con barras de 25 mm", "Masonry piers on concrete footings anchored to the rock with 25 mm bars"), 0.35),
          dim((1.5, 3), (12.5, 3), (0, 1.0)), dim((12.5, 3), (12.5, 11), (14.2, 0)), text(-1.5, -16.5, T("Cotas del agua: arroyo −0,10 · poza −4,60", "Water levels: stream −0.10 · pool −4.60"), 0.35)]
    e += north(24, 12)
    return plan([layer("Arroyo", 4), layer("Machones", 33), layer("Zapatas en roca", 8), layer("Muros de piedra", 33), layer("Escalera colgante", 6),
                 layer("Cotas", 5), layer("Textos", 7)], e, T("Nivel del arroyo", "Stream level"), (-8, -17.5, 27, 20.5))

# ---- 06 cubiertas
ROOFS = [(T("Cubierta de la sala", "Living room roof"), rect(-0.5, 2.0, 14.5, 7.5), Z2),          # la que no tapa la planta segunda
         (T("Cubierta de los dormitorios", "Bedrooms roof"), rect(-0.5, 7.0, 10.0, 13.5), Z3),
         (T("Cubierta alta", "Upper roof"), rect(9.5, 8.5, 19.5, 16.5), ZR),
         (T("Cubierta del núcleo", "Core roof"), rect(13.7, 5.7, 19.3, 8.5), Z3)]
def plan_roofs():
    e = []
    for nm, p, z in ROOFS:
        e.append(pline(p, "Cubiertas", g=nm))
        cx, cy = centroid(p)
        e += [ctext(cx, cy + 0.2, nm, 0.32, "Textos"), ctext(cx, cy - 0.5, f"+{num(z)}", 0.3, "Textos")]
    e += [pline(rect(14, 13, 16.5, 16), "Chimenea"), text(14.2, 16.4, T("Chimenea +14,50", "Chimney +14.50"), 0.3)]
    for x, y in ((0.0, 2.3), (14.0, 2.3), (0.0, 13.2), (19.2, 16.2)): e.append(circle(x, y, 0.18, "Bajantes"))
    e += [text(-5, 19, T("PLANTA DE CUBIERTAS", "ROOF PLAN"), 0.7),
          text(-5, 18, T("Cubiertas planas transitables con pendiente del 1,5 % a las gárgolas", "Flat roofs with a 1.5 % fall to the spouts"), 0.35),
          dim((-0.5, 2.0), (19.5, 2.0), (0, 0.4))]
    e += north(24, 12)
    return plan([layer("Cubiertas", 2), layer("Chimenea", 33), layer("Bajantes", 5), layer("Cotas", 5), layer("Textos", 7)], e, T("Cubiertas", "Roofs"))

# ---- alzados y secciones (dibujados en x / z)
def slab(x0, x1, z, l="Forjados"): return pline(rect(x0, z - SL, x1, z), l)
def water_fall(x0, x1, l="Agua"):
    e = [line((x0, 0), (x1, 0), l), line((x0 - 6, WATER_POOL), (x1 + 6, WATER_POOL), l)]
    for k in range(int((x1 - x0) / 0.6) + 1):
        x = x0 + k * 0.6
        e.append(line((x, 0), (x + 0.15 * math.sin(k), WATER_POOL + 0.2), l))
    return e

def plan_elev_south():
    e = []
    # el terreno visto: el borde de la cascada y las orillas
    e += [pline([(-20, zt(-20, -1)), (CH0 - 4, zt(CH0 - 4, -1)), (CH0, WATER_POOL), (CH1, WATER_POOL), (CH1 + 4, zt(CH1 + 4, -1)), (34, zt(34, -1))], "Terreno", closed=False),
          pline([(-20, zt(-20, 2)), (CH0, 0.0), (CH1, 0.0), (34, zt(34, 2))], "Terreno", closed=False)]
    e += water_fall(CH0, CH1)
    # los machones y las vigas vistas, los forjados, los antepechos y los vidrios
    for x in BEAMS_X: e.append(pline(rect(x - PIER_W / 2, -0.4, x + PIER_W / 2, Z1 - SL - BEAM_H), "Piedra"))
    e += [slab(-1.5, 15.5, Z1), pline(rect(-1.5, Z1, 15.5, Z1 + 1.0), "Antepechos"),
          slab(3, 13, Z2), pline(rect(3, Z2, 13, Z2 + 0.95), "Antepechos"),
          slab(10, 16, Z3), pline(rect(10, Z3, 16, Z3 + 0.95), "Antepechos"),
          slab(-0.5, 10.0, Z3, "Forjados"), slab(9.5, 19.5, ZR), pline(rect(14, -0.4, 19, ZR - SL), "Piedra"), pline(rect(14.4, ZR, 16.1, 14.5), "Piedra")]
    for x0, x1, z0, z1 in ((0, 14, Z1 + 1.0, Z2 - SL), (0, 3, Z2 + 0.1, Z3 - SL), (13, 14, Z2 + 0.1, Z3 - SL), (10, 10.1, Z3, ZR - SL), (16, 19, Z3 + 0.95, ZR - SL)):
        e.append(pline(rect(x0, z0, x1, z1), "Vidrio"))
        for k in range(1, int((x1 - x0) / 0.9)): e.append(line((x0 + k * 0.9, z0), (x0 + k * 0.9, z1), "Vidrio"))
    for k in range(int((ZR - 0.4) / 0.6)): e.append(line((14, -0.4 + 0.6 * (k + 1)), (19, -0.4 + 0.6 * (k + 1)), "Piedra"))
    e += [text(-20, 16, T("ALZADO SUR · SOBRE LA CASCADA", "SOUTH ELEVATION · OVER THE WATERFALL"), 0.8),
          dim((-1.5, WATER_POOL), (-1.5, Z1), (-4, 0)), dim((-1.5, Z1), (-1.5, ZR), (-4, 0)), text(20, Z1 - 0.1, f"+{num(Z1)}", 0.35),
          text(20, Z2 - 0.1, f"+{num(Z2)}", 0.35), text(20, Z3 - 0.1, f"+{num(Z3)}", 0.35), text(20, ZR - 0.1, f"+{num(ZR)}", 0.35),
          text(CH0 + 1, WATER_POOL - 1.0, T("Poza −4,60", "Pool −4.60"), 0.35)]
    return plan([layer("Terreno", 8), layer("Agua", 4), layer("Piedra", 33), layer("Forjados", 2), layer("Antepechos", 2), layer("Vidrio", 4),
                 layer("Cotas", 5), layer("Textos", 7)], e, T("Alzado sur", "South elevation"))

def plan_elev_west():
    e = []
    # de sur (izquierda) a norte (derecha): la coordenada horizontal es y
    gy = [(-20, zt(-6, -20)), (-0.3, zt(-6, -0.3)), (0.3, zt(-6, 0.3)), (16, zt(-6, 16)), (40, zt(-6, 40))]
    e += [pline(gy, "Terreno", closed=False), line((-14, WATER_POOL), (0, WATER_POOL), "Agua"), line((0, WATER_POOL), (0, 0), "Agua"), line((0, WATER_UP), (30, WATER_UP), "Agua")]
    e += [slab(-2.5, 13, Z1), pline(rect(-2.5, Z1, -2.3, Z1 + 1.0), "Antepechos"), slab(2.5, 13, Z2), pline(rect(2.5, Z2, 2.7, Z2 + 0.95), "Antepechos"),
          slab(5.5, 16, Z3), slab(7.0, 13.5, Z3), slab(8.5, 16.5, ZR), pline(rect(13, -0.4, 16, ZR - SL), "Piedra"), pline(rect(13, ZR, 16, 14.5), "Piedra"),
          pline(rect(3, Z1, 13, Z2 - SL), "Vidrio"), pline(rect(7.5, Z2, 13, Z3 - SL), "Vidrio"), pline(rect(9, Z3, 13, ZR - SL), "Vidrio"),
          pline(rect(6, Z1 + 1.0, 11, Z2 - SL), "Vidrio")]
    for y in (3.0, 11.0): e.append(pline(rect(y - PIER_D / 2, -0.4, y + PIER_D / 2, Z1 - SL - BEAM_H), "Piedra"))
    e.append(pline([(-2.5, Z1 - SL), (-2.5, Z1 - SL - 0.5), (3, Z1 - SL - BEAM_H), (13, Z1 - SL - BEAM_H), (13, Z1 - SL)], "Forjados", closed=False))
    e += [text(-9.5, 16, T("ALZADO OESTE", "WEST ELEVATION"), 0.8), dim((-2.5, Z1), (3, Z1), (0, Z1 + 2.2)), text(-2.5, Z1 + 2.6, T("Voladizo 5,50 m", "5.50 m cantilever"), 0.35)]
    return plan([layer("Terreno", 8), layer("Agua", 4), layer("Piedra", 33), layer("Forjados", 2), layer("Antepechos", 2), layer("Vidrio", 4), layer("Cotas", 5), layer("Textos", 7)],
                e, T("Alzado oeste", "West elevation"), (-10, -6.5, 26, 17))

def plan_section_a():
    """Norte-sur por x = 5: la sala con la escalera colgante, la terraza sur sobre la cascada y la terraza alta."""
    e = []
    gy = [(-20, zt(5, -20)), (-0.3, zt(5, -0.3)), (0.3, zt(5, 0.3)), (16, zt(5, 16)), (22, zt(16, 22)), (40, zt(16, 40))]
    e += [pline(gy, "Terreno", closed=False), line((-14, WATER_POOL), (0, WATER_POOL), "Agua"), line((0, WATER_UP), (26, WATER_UP), "Agua")]
    for k in range(6): e.append(line((0.05, -0.2 - k * 0.7), (0.25, -0.5 - k * 0.7), "Agua"))
    # la viga del voladizo (canto variable hacia la punta), el forjado y los machones
    e += [pline([(-2.5, Z1 - SL), (-2.5, Z1 - SL - 0.55), (3, Z1 - SL - BEAM_H), (13, Z1 - SL - BEAM_H), (13, Z1 - SL)], "Sección", closed=True),
          pline(rect(-2.5, Z1 - SL, 13, Z1), "Sección"), pline(rect(-2.5, Z1, -2.3, Z1 + 1.0), "Sección")]
    for y in (3.0, 11.0): e.append(pline(rect(y - PIER_D / 2, -0.4, y + PIER_D / 2, Z1 - SL - BEAM_H), "Sección"))
    e += [pline([(2.5, Z2 - SL), (2.5, Z2 - SL - 0.4), (7.5, Z2 - SL - B2_H), (13, Z2 - SL - B2_H), (13, Z2 - SL)], "Sección"),
          pline(rect(2.5, Z2 - SL, 13, Z2), "Sección"), pline(rect(2.5, Z2, 2.7, Z2 + 0.95), "Sección"),
          pline(rect(7.0, Z3 - SL, 13.5, Z3), "Sección"), pline(rect(12.8, Z1, 13.25, Z3 - SL), "Sección"),
          pline(rect(12.8, Z2, 13.25, Z3 - SL), "Sección"), line((3, Z1), (3, Z2 - SL - B2_H), "Vidrio"), line((7.5, Z2), (7.5, Z3 - SL), "Vidrio"),
          pline(rect(13, Z1, 16, Z1 + 0.1), "Sección")]
    for k in range(10):   # la escalera colgante, de la sala al arroyo
        y = 3.3 + k * 0.3
        e.append(line((y, Z1 - SL - k * (Z1 - SL) / 10), (y + 0.3, Z1 - SL - k * (Z1 - SL) / 10), "Sección"))
    e += [text(-15.5, 16, T("SECCIÓN A-A · NORTE-SUR POR LA SALA", "SECTION A-A · NORTH-SOUTH THROUGH THE LIVING ROOM"), 0.8),
          dim((-2.5, Z1 + 1.6), (3, Z1 + 1.6), (0, Z1 + 1.6)), dim((2.5, Z3 + 0.6), (7.5, Z3 + 0.6), (0, Z3 + 0.6)),
          text(-2.4, Z1 + 2.1, T("Voladizo de 5,50 m", "5.50 m cantilever"), 0.32), text(2.6, Z3 + 1.1, T("Voladizo de 5,00 m", "5.00 m cantilever"), 0.32),
          text(4.0, 1.2, T("Escalera al arroyo", "Stair to the stream"), 0.32), text(-12, WATER_POOL + 0.4, T("Poza", "Pool"), 0.4),
          text(4.0, Z1 + 0.8, T("Sala", "Living room"), 0.4), text(8.0, Z2 + 0.8, T("Dormitorio principal", "Main bedroom"), 0.4)]
    return plan([layer("Terreno", 8), layer("Agua", 4), layer("Sección", 7), layer("Vidrio", 4), layer("Cotas", 5), layer("Textos", 7)], e, "A-A", (-16, -6.5, 26, 17))

def plan_section_b():
    """Este-oeste por y = 9: la terraza oeste, la sala, los dormitorios, el estudio y el núcleo de piedra."""
    e = []
    gx = [(-20, zt(-20, 9)), (CH0, zt(CH0, 9)), (CH1, zt(CH1, 9)), (34, zt(34, 9))]
    e += [pline(gx, "Terreno", closed=False), line((CH0, WATER_UP), (CH1, WATER_UP), "Agua")]
    e += [pline(rect(-5, Z1 - SL, 14, Z1), "Sección"), pline(rect(-5, Z1, -4.8, Z1 + 1.0), "Sección"),
          pline(rect(0, Z2 - SL, 14, Z2), "Sección"), pline(rect(10, Z3 - SL, 19, Z3), "Sección"), pline(rect(-0.5, Z3 - SL, 10, Z3), "Sección"),
          pline(rect(9.5, ZR - SL, 19.5, ZR), "Sección"), pline(rect(18.55, zt(19, 9), 19.0, ZR - SL), "Sección"), pline(rect(14, zt(14, 9), 14.45, ZR - SL), "Sección"),
          line((0, Z1), (0, Z2 - SL), "Vidrio"), line((0, Z2), (0, Z3 - SL), "Vidrio"), line((10, Z3), (10, ZR - SL), "Vidrio"),
          pline(rect(4, Z2, 4.1, Z3 - SL), "Sección"), pline(rect(11, Z2, 11.1, Z3 - SL), "Sección")]
    for x in BEAMS_X: e.append(pline(rect(x - BEAM_B / 2, Z1 - SL - BEAM_H, x + BEAM_B / 2, Z1 - SL), "Sección"))
    for x in BEAMS_X: e.append(pline(rect(x - PIER_W / 2, -0.4, x + PIER_W / 2, Z1 - SL - BEAM_H), "Piedra"))
    e += [text(-20, 16, T("SECCIÓN B-B · ESTE-OESTE", "SECTION B-B · EAST-WEST"), 0.8), text(4, Z1 + 0.8, T("Sala", "Living room"), 0.4),
          text(1, Z2 + 0.8, T("Dormitorio 2", "Bedroom 2"), 0.4), text(12, Z3 + 0.8, T("Estudio", "Study"), 0.4), text(15, Z1 + 0.8, T("Cocina", "Kitchen"), 0.4),
          text(-4.8, Z1 + 1.4, T("Terraza oeste", "West terrace"), 0.35), dim((-5, Z1), (0, Z1), (0, Z1 - 1.8))]
    return plan([layer("Terreno", 8), layer("Agua", 4), layer("Sección", 7), layer("Piedra", 33), layer("Vidrio", 4), layer("Cotas", 5), layer("Textos", 7)], e, "B-B")

# ---- estructura: planta de vigas del nivel 1 y los dos voladizos (barras «EST b×h» que calcula la app)
def plan_structure():
    e = []
    for x in BEAMS_X:
        e.append(pline(rect(x - BEAM_B / 2, B1_Y1, x + BEAM_B / 2, B1_Y0), "Vigas", hz=BEAM_H, z=Z1 - SL - BEAM_H, g=T(f"Viga V1 {int(BEAM_B * 100)}×{int(BEAM_H * 100)}", f"Beam V1 {int(BEAM_B * 100)}×{int(BEAM_H * 100)}")))
        e.append(text(x + 0.3, 6.5, f"V1 {int(BEAM_B * 100)}×{int(BEAM_H * 100)}", 0.3, rot=90))
    for x in B2_X:
        e.append(pline(rect(x - B2_B / 2, B2_Y1, x + B2_B / 2, B2_Y0), "Vigas de la planta segunda", hz=B2_H, z=Z2 - SL - B2_H, g=T("Viga V2 40×100", "Beam V2 40×100")))
    e.append(pline(rect(-1.5, -2.5, 15.5, 13), "Forjados", hz=SL, z=Z1 - SL, g=T("Losa del nivel 1", "Level 1 slab")))
    e.append(pline(rect(-5, 6, 0, 11), "Forjados", hz=SL, z=Z1 - SL, g=T("Losa de la terraza oeste", "West terrace slab")))
    e.append(pline(rect(0, 2.5, 14, 13), "Forjados", hz=SL, z=Z2 - SL, g=T("Losa del nivel 2", "Level 2 slab")))
    e.append(pline(rect(10, 5.5, 19, 16), "Forjados", hz=SL, z=Z3 - SL, g=T("Losa del nivel 3", "Level 3 slab")))
    e.append(pline(rect(-0.5, 7.0, 10.0, 13.5), "Forjados", hz=SL, z=Z3 - SL, g=T("Losa de cubierta de los dormitorios", "Bedrooms roof slab")))
    e.append(pline(rect(9.5, 8.5, 19.5, 16.5), "Forjados", hz=SL, z=ZR - SL, g=T("Losa de la cubierta alta", "Upper roof slab")))
    e.append(pline(HATCH, "Huecos"))
    for x, y in PIERS: e.append(pline(box(x, y, PIER_W, PIER_D), "Machones"))
    e.append(pline(CORE, "Machones"))
    for y in (3.0, 11.0): e.append(line((-2, y), (16, y), "Ejes"))
    for x in BEAMS_X: e.append(line((x, -4), (x, 14.5), "Ejes"))
    e += [text(-5, 19, T("ESTRUCTURA · VIGAS Y LOSAS", "STRUCTURE · BEAMS AND SLABS"), 0.7),
          text(-5, 18, T("Hormigón HA-30 y acero B 500 S · losas macizas de 25 cm · vigas V1 de 40×120 y V2 de 40×100", "C30 concrete and B500S steel · 25 cm solid slabs · V1 beams 40×120 and V2 beams 40×100"), 0.35),
          dim((1.5, -2.5), (12.5, -2.5), (0, -4.2)), dim((15.5, -2.5), (15.5, 3), (17.2, 0)), dim((15.5, 3), (15.5, 11), (17.2, 0))]
    e += north(24, 12)
    return plan([layer("Forjados", 9), layer("Vigas", 1), layer("Vigas de la planta segunda", 6), layer("Machones", 33), layer("Huecos", 8), layer("Ejes", 8),
                 layer("Cotas", 5), layer("Textos", 7)], e, T("Estructura", "Structure"))

# el voladizo principal: la viga V1 de la entrada (s = 0) a la punta de la terraza (s = 15,5), en dos machones
B1_L = B1_Y0 - B1_Y1            # 15,5 m
B1_SUP = (B1_Y0 - 11.0, B1_Y0 - 3.0)    # 2 m y 10 m
B1_CANT = B1_L - B1_SUP[1]
B2_L = B2_Y0 - B2_Y1            # 10,5 m
B2_SUP = (0.0, B2_Y0 - 7.5)     # el muro norte y el muro de los dormitorios
B2_CANT = B2_L - B2_SUP[1]
S1, S2 = f"EST {int(BEAM_B * 100)}x{int(BEAM_H * 100)}", f"EST {int(B2_B * 100)}x{int(B2_H * 100)}"
def beam_entities(L, sups, sec):
    xs = sorted({0.0, L, *sups})
    return [line((a, 0), (b, 0), sec) for a, b in zip(xs, xs[1:])]

def plan_beam(k):
    L, sups, sec, cant = (B1_L, B1_SUP, S1, B1_CANT) if k == 1 else (B2_L, B2_SUP, S2, B2_CANT)
    e = beam_entities(L, sups, sec)
    e += [dim((0, 0), (sups[0], 0), (0, -1.8)) if sups[0] > 0 else None, dim((sups[0], 0), (sups[1], 0), (0, -1.8)), dim((sups[1], 0), (L, 0), (0, -1.8))]
    if k == 1:
        e += [text(0, 4.6, T("VOLADIZO PRINCIPAL · VIGA V1 (4 iguales, cada 3,50 m)", "MAIN CANTILEVER · BEAM V1 (4 equal, every 3.50 m)"), 0.5),
              text(0, 3.8, T(f"Sección {int(BEAM_B * 100)}×{int(BEAM_H * 100)} cm · HA-30 (E = 30 GPa) · apoyos en los machones M2 y M1 · voladizo de {num(B1_CANT)} m sobre la cascada",
                             f"{int(BEAM_B * 100)}×{int(BEAM_H * 100)} cm section · C30 (E = 30 GPa) · bearing on piers M2 and M1 · {num(B1_CANT)} m cantilever over the waterfall"), 0.3),
              text(sups[0] - 0.6, -0.9, T("Machón M2", "Pier M2"), 0.28), text(sups[1] - 0.6, -0.9, T("Machón M1", "Pier M1"), 0.28),
              text(L - 2.2, 0.6, T("Antepecho", "Parapet"), 0.28), text(0, 0.6, T("Entrada", "Entrance"), 0.28)]
    else:
        e += [text(0, 4.6, T("VOLADIZO DE LA TERRAZA ALTA · VIGA V2 (3 iguales, cada 3,50 m)", "UPPER TERRACE CANTILEVER · BEAM V2 (3 equal, every 3.50 m)"), 0.5),
              text(0, 3.8, T(f"Sección 40×100 cm · HA-30 · apoyos en el muro norte y en el de los dormitorios · voladizo de {num(B2_CANT)} m",
                             f"40×100 cm section · C30 · bearing on the north wall and the bedroom wall · {num(B2_CANT)} m cantilever"), 0.3),
              text(-0.6, -0.9, T("Muro norte", "North wall"), 0.28), text(sups[1] - 0.6, -0.9, T("Muro de los dormitorios", "Bedroom wall"), 0.28)]
    lay = [layer(sec, 1 if k == 1 else 6), layer("Cotas", 5), layer("Textos", 7)]
    return plan(lay, [x for x in e if x], T("Voladizo", "Cantilever"))

# las cargas (CTE DB-SE-AE): por metro de viga
GAMMA_C = 25.0
B1_W, B2_W = 3.5, 3.5                       # ancho que carga cada viga
G_SLAB, G_FIN, Q_USE = SL * GAMMA_C, 1.5, 3.0   # kN/m²: losa, solado de piedra sobre arena y uso (terrazas y sala)
def beam_loads(k):
    w, b, h = (B1_W, BEAM_B, BEAM_H) if k == 1 else (B2_W, B2_B, B2_H)
    g = (G_SLAB + G_FIN) * w + b * h * GAMMA_C
    q = Q_USE * w
    par = 0.20 * 1.0 * GAMMA_C * w          # el antepecho de hormigón de la punta (20 cm × 1 m)
    return round(g, 3), round(q, 3), round(par, 3)
def combo_loads(k, cid):
    L, sups = (B1_L, B1_SUP) if k == 1 else (B2_L, B2_SUP)
    g, q, par = beam_loads(k)
    if cid == "elu1": qa, qc, pc = 1.35 * g + 1.5 * q, 1.35 * g + 1.5 * q, 1.35 * par
    elif cid == "elu2": qa, qc, pc = 0.90 * g, 1.35 * g + 1.5 * q, 1.35 * par   # vuelco: poco peso atrás, todo en el voladizo
    else: qa, qc, pc = g + q, g + q, par
    lines = [{"from": [0, 0], "to": [sups[1], 0], "q": round(qa, 3), "dir": "down"}, {"from": [sups[1], 0], "to": [L, 0], "q": round(qc, 3), "dir": "down"}]
    return [{"at": [L, 0], "value": round(pc, 3), "dir": "down"}], lines
def supports(k):
    sups = B1_SUP if k == 1 else B2_SUP
    return [{"at": [sups[0], 0], "type": "pin"}, {"at": [sups[1], 0], "type": "rollx"}]
COMBOS = [   # id, nombre, fórmula
    ("elu1", T("ELU 1 · todo cargado", "ULS 1 · fully loaded"), "1,35 G + 1,50 Q" if ES else "1.35 G + 1.50 Q"),
    ("elu2", T("ELU 2 · vuelco", "ULS 2 · overturning"), T("0,90 G atrás · 1,35 G + 1,50 Q en el voladizo", "0.90 G behind · 1.35 G + 1.50 Q on the cantilever")),
    ("els", T("ELS · flecha", "SLS · deflection"), "G + Q"),
]

# ---- instalaciones: dos plantas lado a lado (la primera a la izquierda, la segunda a la derecha)
OX = 28.0
def both_levels():
    e = []
    for k, ox in ((0, 0.0), (1, OX)):
        for x in level_plan(k, labels=True):
            y = json.loads(json.dumps(x))
            if ox: y["p"] = [[p[0] + ox, p[1]] for p in y["p"]]
            y["l"] = {"Muros de piedra": "Base", "Cerramientos de vidrio": "Base", "Recintos": "Recintos", "Terrazas": "Terrazas", "Antepechos": "Base",
                      "Recintos (nombres)": "Recintos (nombres)"}.get(y["l"], "Base")
            y.pop("g", None) if y["l"] == "Base" else None
            e.append(y)
        e.append(text(ox - 5, 17.5, LEVELS[k][0].upper(), 0.6))
    return e
INST_BASE = [layer("Base", 8), layer("Recintos", 9, False), layer("Terrazas", 9, False), layer("Recintos (nombres)", 8), layer("Textos", 7), layer("Cotas", 5)]
def rooms_of(k): return LEVELS[k][2]

B_DOWN = T("Downlight LED empotrado", "Recessed LED downlight")
B_WALL = T("Aplique de pared", "Wall light")
B_EXT = T("Luminaria exterior estanca", "Outdoor sealed light")
B_SW = T("Interruptor", "Switch")
B_SOCK = T("Toma de corriente 16 A", "16 A receptacle")
B_PANEL = T("Cuadro general de mando y protección", "Main distribution board")
B_SMOKE = T("Detector de humo", "Smoke alarm")
def plan_electric():
    e = both_levels()
    n = {"down": 0, "sock": 0}
    for k, ox in ((0, 0.0), (1, OX)):
        for nm, p in rooms_of(k):
            x0, y0 = p[0]; x1, y1 = p[2]
            w, d = x1 - x0, y1 - y0
            nx, ny = max(1, round(w / 3.0)), max(1, round(d / 3.0))
            for i in range(nx):
                for j in range(ny):
                    cx, cy = x0 + w * (i + 0.5) / nx + ox, y0 + d * (j + 0.5) / ny
                    e += [circle(cx, cy, 0.16, "Alumbrado", B_DOWN), circle(cx, cy, 0.06, "Alumbrado")]
            e.append(circle(x0 + 0.35 + ox, y0 + 0.6, 0.12, "Mecanismos", B_SW))
            per = 2 * (w + d)
            for s in range(max(2, int(per / 5))):   # tomas a lo largo de los muros
                t = (s + 0.5) / max(2, int(per / 5)) * per
                if t < w: px, py = x0 + t, y0 + 0.15
                elif t < w + d: px, py = x1 - 0.15, y0 + (t - w)
                elif t < 2 * w + d: px, py = x1 - (t - w - d), y1 - 0.15
                else: px, py = x0 + 0.15, y1 - (t - 2 * w - d)
                e += [pline(box(px + ox, py, 0.3, 0.3), "Tomas", g=B_SOCK)]
        for nm, p in LEVELS[k][3]:
            for q in p: e.append(circle(q[0] + ox + (0.4 if q[0] < 5 else -0.4), q[1] + (0.4 if q[1] < 5 else -0.4), 0.18, "Alumbrado exterior", B_EXT))
        e.append(circle(1.0 + ox, 12.2, 0.18, "Detectores", B_SMOKE))
        e.append(circle(16.5 + ox, 14.5, 0.18, "Detectores", B_SMOKE))
    e += [pline(rect(18.2, 7.4, 18.8, 8.6), "Cuadro", g=B_PANEL), text(16.2, 8.8, T("Cuadro", "Board"), 0.3)]
    # las líneas de los circuitos: del cuadro a cada recinto (en planta, por el techo)
    for k, ox in ((0, 0.0), (1, OX)):
        for nm, p in rooms_of(k):
            cx, cy = centroid(p)
            e.append(pline([(18.5 + ox, 8.0), (18.5 + ox, cy), (cx + ox, cy)], "Circuitos", closed=False))
    e += [circle(18.5 + OX, 8.0, 0.22, "Cuadro"), text(19.0 + OX, 7.6, T("Montante", "Riser"), 0.26)]
    e += [text(-5, 19.2, T("ELECTRICIDAD · ALUMBRADO, TOMAS Y CIRCUITOS", "ELECTRICAL · LIGHTING, RECEPTACLES AND CIRCUITS"), 0.7),
          text(-5, -5, T("Cuadro en la cocina; circuitos por el techo hasta cada recinto. Luminarias estancas IP65 en las terrazas.",
                         "Board in the kitchen; circuits through the ceiling to each room. IP65 sealed fittings on the terraces."), 0.35)]
    return plan(INST_BASE + [layer("Alumbrado", 2), layer("Alumbrado exterior", 30), layer("Mecanismos", 6), layer("Tomas", 1), layer("Detectores", 1),
                             layer("Cuadro", 5), layer("Circuitos", 3)], e, T("Electricidad", "Electrical"))

B_WC = T("Inodoro", "WC")
B_BASIN = T("Lavabo", "Washbasin")
B_SHOWER = T("Ducha", "Shower")
B_BATH = T("Bañera", "Bathtub")
B_SINK = T("Fregadero", "Kitchen sink")
B_TANK = T("Acumulador de ACS de 300 l", "300 l hot water cylinder")
B_SPRING = T("Captación del manantial con depósito de 5 m³", "Spring intake with 5 m³ tank")
FIXTURES = [   # nivel, nombre BIM, x, y
    (0, B_SINK, 16.0, 6.8), (0, B_BASIN, 15.0, 15.0),
    (1, B_WC, 13.4, 12.4), (1, B_BASIN, 12.0, 12.6), (1, B_BATH, 12.4, 11.0), (1, B_WC, 18.4, 6.6), (1, B_BASIN, 18.4, 8.4), (1, B_SHOWER, 15.0, 6.8),
]
def plan_plumbing():
    e = both_levels()
    for k, bim, x, y in FIXTURES:
        ox = OX if k else 0
        e.append(pline(box(x + ox, y, 0.5, 0.5), "Aparatos", g=bim))
    e += [pline(box(18.0, 14.8, 0.7, 0.7), "Aparatos", g=B_TANK), text(16.4, 15.8, T("ACS", "DHW"), 0.3),
          pline(box(20.6, 19.2, 1.4, 1.4), "Captación", g=B_SPRING), text(17.6, 20.2, T("Manantial y depósito", "Spring and tank"), 0.35)]
    # el agua fría: del depósito al núcleo y a cada aparato; la caliente, del acumulador
    e.append(pline([(20.6, 18.5), (18.8, 16.2), (18.8, 6.4)], "Agua fría", closed=False))
    for k, bim, x, y in FIXTURES:
        ox = OX if k else 0
        e.append(pline([(18.8 + ox, 6.4), (18.8 + ox, y), (x + ox, y)], "Agua fría", closed=False))
        if bim != B_WC: e.append(pline([(18.0 + ox, 14.8), (17.6 + ox, y + 0.25), (x + ox, y + 0.25)], "Agua caliente", closed=False))
    e += [circle(18.8 + OX, 6.4, 0.2, "Agua fría"), text(19.2 + OX, 5.9, T("Montantes", "Risers"), 0.26), circle(18.0 + OX, 14.8, 0.2, "Agua caliente")]
    e += [text(-5, 19.2, T("FONTANERÍA · AGUA FRÍA Y CALIENTE", "PLUMBING · COLD AND HOT WATER"), 0.7),
          text(-5, -5, T("Agua del manantial por gravedad; tubería de polietileno reticulado (PEX) de 20 a 32 mm; acumulador de 300 l con la bomba de calor.",
                         "Spring water by gravity; 20 to 32 mm cross-linked polyethylene (PEX) pipe; 300 l cylinder heated by the heat pump."), 0.35)]
    return plan(INST_BASE + [layer("Aparatos", 4), layer("Captación", 5), layer("Agua fría", 5), layer("Agua caliente", 1)], e, T("Fontanería", "Plumbing"))

B_SEPTIC = T("Depuradora compacta de oxidación total (6 habitantes)", "Packaged extended-aeration treatment plant (6 people)")
B_MH = T("Arqueta de registro", "Inspection chamber")
B_SPOUT = T("Gárgola de pluviales", "Rainwater spout")
def plan_drainage():
    e = both_levels()
    stacks = [(18.6, 6.4), (13.6, 12.6)]
    for x, y in stacks:
        e.append(circle(x, y, 0.15, "Bajantes"))
        e.append(circle(x + OX, y, 0.15, "Bajantes"))
    for k, bim, x, y in FIXTURES:
        ox = OX if k else 0
        sx, sy = min(stacks, key=lambda s: abs(s[0] - x) + abs(s[1] - y))
        e.append(pline([(x + ox, y), (sx + ox, y), (sx + ox, sy)], "Fecales", closed=False))
    e += [pline([(18.6, 6.4), (20.5, 6.4), (21.5, 0.0), (22.5, -2.4)], "Fecales", closed=False), pline([(13.6, 12.6), (13.6, 16.8), (20.5, 16.8), (20.5, 6.4)], "Fecales", closed=False),
          pline(box(23.0, -3.4, 2.4, 1.6), "Depuración", g=B_SEPTIC), text(24.5, -3.6, T("Depuradora", "Treatment plant"), 0.35),
          pline([(21.8, -3.8), (19.0, -5.0), (16.5, -4.6)], "Vertido depurado", closed=False), text(19.2, -5.8, T("Vertido depurado al arroyo", "Treated outfall to the stream"), 0.3)]
    for x, y in ((20.5, 6.4), (20.5, 16.8), (21.5, 0.0)): e.append(pline(box(x, y, 0.6, 0.6), "Arquetas", g=B_MH))
    for x, y in ((0.0, 2.3), (14.0, 2.3), (-0.5, 13.2), (19.2, 16.2), (-1.5, -2.5), (15.5, -2.5)): e.append(circle(x, y, 0.2, "Pluviales", B_SPOUT))
    e += [text(-5, 19.2, T("SANEAMIENTO · FECALES Y PLUVIALES", "DRAINAGE · FOUL AND RAINWATER"), 0.7),
          text(-5, -5, T("Fecales por gravedad a una depuradora compacta en la orilla este, lejos del cauce; pluviales de las cubiertas por gárgolas al arroyo.",
                         "Foul water by gravity to a packaged treatment plant on the east bank, away from the channel; roof rainwater through spouts to the stream."), 0.35)]
    e += stream_outline("Base")
    return plan(INST_BASE + [layer("Fecales", 30), layer("Bajantes", 30), layer("Arquetas", 8), layer("Depuración", 5), layer("Vertido depurado", 4), layer("Pluviales", 4)],
                e, T("Saneamiento", "Drainage"))

B_HP = T("Bomba de calor aire-agua de 14 kW", "14 kW air-to-water heat pump")
B_MANI = T("Colector de suelo radiante", "Underfloor heating manifold")
B_VMC = T("Recuperador de calor de doble flujo", "Heat-recovery ventilation unit")
def plan_hvac():
    e = both_levels()
    for k, ox in ((0, 0.0), (1, OX)):
        for nm, p in rooms_of(k):
            x0, y0 = p[0]; x1, y1 = p[2]
            if (x1 - x0) * (y1 - y0) < 6: continue
            e.append(pline(rect(x0 + 0.3 + ox, y0 + 0.3, x1 - 0.3 + ox, y1 - 0.3), "Suelo radiante", g=T("Suelo radiante", "Underfloor heating")))
            k2, xx = 0, x0 + 0.6
            while xx < x1 - 0.6:   # el serpentín, dibujado a 0,6 m (el real va a 15 cm)
                e.append(line((xx + ox, y0 + 0.5), (xx + ox, y1 - 0.5), "Serpentín"))
                xx += 0.6; k2 += 1
        e.append(pline(box(17.0 + ox, 12.2, 0.8, 0.3), "Equipos", g=B_MANI))
    e += [pline(box(22.0, 10.0, 1.2, 0.5), "Equipos", g=B_HP), text(20.6, 10.7, T("Bomba de calor", "Heat pump"), 0.3),
          pline(box(16.2 + OX, 15.4, 1.0, 0.6), "Equipos", g=B_VMC), text(14.2 + OX, 16.2, T("Ventilación con recuperación", "Heat-recovery ventilation"), 0.3),
          pline([(22.0, 10.0), (19.2, 10.0), (17.0, 12.2)], "Impulsión y retorno", closed=False), pline([(17.0, 12.2), (17.0 + OX, 12.2)], "Impulsión y retorno", closed=False),
          text(-5, 19.2, T("CLIMATIZACIÓN · SUELO RADIANTE Y VENTILACIÓN", "HVAC · UNDERFLOOR HEATING AND VENTILATION"), 0.7),
          text(-5, -5, T("Suelo radiante bajo el enlosado de piedra (como el agua caliente de la casa), con bomba de calor aire-agua y ventilación con recuperación de calor.",
                         "Underfloor heating under the stone paving, with an air-to-water heat pump and heat-recovery ventilation."), 0.35)]
    return plan(INST_BASE + [layer("Suelo radiante", 1), layer("Serpentín", 1), layer("Equipos", 5), layer("Impulsión y retorno", 30)], e, T("Climatización", "HVAC"))

# ---- el modelo 3D: la casa con sus losas y sus muros a su cota, el terreno (el de la app) y el agua
def plan_model():
    e = []
    for k in range(3): e += [x for x in level_plan(k, labels=False, mat=True) if x["t"] == "wall"]
    for x, y in PIERS: e.append(pline(box(x, y, PIER_W, PIER_D), "Piedra", hz=Z1 - SL - BEAM_H + 0.4, z=-0.4, mat="stone", g=T("Machón de piedra", "Stone pier")))
    for x in BEAMS_X: e.append(pline(rect(x - BEAM_B / 2, B1_Y1 + 0.6, x + BEAM_B / 2, B1_Y0), "Hormigón", hz=BEAM_H, z=Z1 - SL - BEAM_H, mat="concrete"))
    slabs = [(rect(-1.5, -2.5, 15.5, 13), Z1), (rect(-5, 6, 0, 11), Z1), (rect(6, 13, 11, 16), Z1), (rect(0, 2.5, 14, 13), Z2), (rect(10, 5.5, 19, 16), Z3),
             (rect(-0.5, 7.0, 10.0, 13.5), Z3), (rect(9.5, 8.5, 19.5, 16.5), ZR), (rect(13.7, 5.7, 19.3, 8.5), Z3), (rect(-0.5, 2.0, 14.5, 2.6), Z2)]
    for p, z in slabs: e.append(pline(p, "Hormigón", hz=SL, z=z - SL, mat="plaster", g=T("Losa", "Slab")))
    for _, z, rooms, terr in LEVELS:   # los antepechos de las terrazas, en sus bordes libres
        for _, p in terr: e.append(wall(parapet(p, rooms), 0.22, 1.0, l="Hormigón", mat="plaster", z=z))
    e += [pline(rect(14, 13, 16.5, 16), "Piedra", hz=14.5 + 0.4, z=-0.4, mat="stone", g=T("Chimenea", "Chimney")),
          pline(CORE, "Piedra", hz=Z1 + 0.4, z=-0.4, mat="stone", g=T("Base del núcleo", "Core base")),
          pline(rect(CH0, 0.2, CH1, 34), "Agua", hz=0.02, z=WATER_UP, mat="glass", g=T("Arroyo", "Stream")),
          pline(rect(CH0 - 0.5, -0.12, CH1 + 0.5, 0.12), "Agua", hz=FALL - 0.1, z=WATER_POOL, mat="glass", g=T("Cascada", "Waterfall")),
          pline(rect(CH0 - 3, -13, CH1 + 3, -0.12), "Agua", hz=0.02, z=WATER_POOL, mat="glass", g=T("Poza", "Pool")),
          ]
    return plan([layer("Muros de piedra", 33), layer("Cerramientos de vidrio", 4), layer("Piedra", 33), layer("Hormigón", 2), layer("Agua", 4), layer("Terreno", 3)],
                e, T("Modelo 3D", "3D model"))

# ------------------------------------------------------------------ las láminas
SHEETS = [
    T("01 Emplazamiento: el arroyo y la cascada", "01 Site plan: the stream and the waterfall"),
    T("02 Nivel del arroyo: machones y cimentación", "02 Stream level: piers and foundations"),
    T("03 Planta primera: sala, cocina y terrazas", "03 First floor: living room, kitchen and terraces"),
    T("04 Planta segunda: dormitorios y terraza alta", "04 Second floor: bedrooms and upper terrace"),
    T("05 Planta tercera: estudio y galería", "05 Third floor: study and gallery"),
    T("06 Cubiertas", "06 Roofs"),
    T("07 Alzado sur, sobre la cascada", "07 South elevation, over the waterfall"),
    T("08 Alzado oeste", "08 West elevation"),
    T("09 Sección A-A (norte-sur)", "09 Section A-A (north-south)"),
    T("10 Sección B-B (este-oeste)", "10 Section B-B (east-west)"),
    T("11 Perfiles del arroyo y de la cascada", "11 Profiles of the stream and the waterfall"),
    T("12 Estructura: vigas y losas", "12 Structure: beams and slabs"),
    T("13 Voladizo principal: viga V1", "13 Main cantilever: beam V1"),
    T("14 Voladizo principal: cargas y flectores (ELU 1)", "14 Main cantilever: loads and bending (ULS 1)"),
    T("15 Voladizo principal: cortantes (ELU 1)", "15 Main cantilever: shear (ULS 1)"),
    T("16 Voladizo principal: deformada y reacciones (ELS)", "16 Main cantilever: deflection and reactions (SLS)"),
    T("17 Voladizo de la terraza alta: viga V2 y flectores (ELU 1)", "17 Upper terrace cantilever: beam V2 and bending (ULS 1)"),
    T("18 Electricidad", "18 Electrical"),
    T("19 Fontanería y saneamiento", "19 Plumbing and drainage"),
    T("20 Climatización", "20 HVAC"),
]
NSH = len(SHEETS)
(P_SITE, P_FOUND, P_L1, P_L2, P_L3, P_ROOF, P_ES, P_EW, P_SA, P_SB, P_PROF, P_STR, P_B1, P_B1M, P_B1V, P_B1D, P_B2, P_ELE, P_PLU, P_HVAC) = range(NSH)
P_3D = NSH
P_DRAIN = P_PLU   # el saneamiento va en la misma lámina que la fontanería
def plan_plumb_drain():
    a, b = plan_plumbing(), plan_drainage()
    names = {x["name"] for x in a["ops"] if x.get("op") == "layer"}
    ops = [x for x in a["ops"] if x.get("op") == "layer"] + [x for x in b["ops"] if x.get("op") == "layer" and x["name"] not in names]
    ents = a["ops"][-1]["entities"] + [x for x in b["ops"][-1]["entities"] if x["l"] not in ("Base", "Recintos", "Terrazas", "Recintos (nombres)") and not (x["t"] == "text" and "·" in x.get("x", "") and x["p"][0][1] > 19)]
    ents = [x for x in ents if not (x["t"] == "text" and x["p"][0][1] == -5 and x is not None)]
    ents += [text(-5, 19.8, T("FONTANERÍA Y SANEAMIENTO", "PLUMBING AND DRAINAGE"), 0.7),
             text(-5, -7, T("Agua del manantial por gravedad (PEX); ACS con la bomba de calor. Fecales a una depuradora compacta en la orilla este; pluviales por gárgolas al arroyo.",
                            "Spring water by gravity (PEX); hot water from the heat pump. Foul water to a packaged treatment plant on the east bank; rainwater through spouts to the stream."), 0.35)]
    ents = [x for x in ents if not (x["t"] == "text" and x["x"] in (T("FONTANERÍA · AGUA FRÍA Y CALIENTE", "PLUMBING · COLD AND HOT WATER"), T("SANEAMIENTO · FECALES Y PLUVIALES", "DRAINAGE · FOUL AND RAINWATER")))]
    return {"message": T("Fontanería y saneamiento", "Plumbing and drainage"), "ops": ops + [{"op": "add", "entities": ents}]}
def plan_title(title):
    return plan([layer("Textos", 7)], [text(0, 6.5, title, 0.5)], title)
DRAW = {P_SITE: plan_site, P_FOUND: plan_foundation, P_L1: lambda: plan_level(0), P_L2: lambda: plan_level(1), P_L3: lambda: plan_level(2),
        P_ROOF: plan_roofs, P_ES: plan_elev_south, P_EW: plan_elev_west, P_SA: plan_section_a, P_SB: plan_section_b,
        P_PROF: lambda: plan([layer("Textos", 7)], [], T("Perfiles", "Profiles")),
        P_STR: plan_structure, P_B1: lambda: plan_beam(1),
        P_B1M: lambda: plan_title(T("VIGA V1 · CARGAS Y FLECTORES · ELU 1 (1,35 G + 1,50 Q)", "BEAM V1 · LOADS AND BENDING · ULS 1 (1.35 G + 1.50 Q)")),
        P_B1V: lambda: plan_title(T("VIGA V1 · CORTANTES · ELU 1", "BEAM V1 · SHEAR · ULS 1")),
        P_B1D: lambda: plan_title(T("VIGA V1 · DEFORMADA Y REACCIONES · ELS (G + Q)", "BEAM V1 · DEFLECTED SHAPE AND REACTIONS · SLS (G + Q)")),
        P_B2: lambda: plan_beam(2), P_ELE: plan_electric, P_PLU: plan_plumb_drain, P_HVAC: plan_hvac}

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.OF1", "labor", "Oficial 1ª de construcción", "Skilled builder", "h", 24.50)
res("MO.PEO", "labor", "Peón ordinario", "Laborer", "h", 19.80)
res("MO.CAN", "labor", "Oficial cantero", "Stonemason", "h", 28.50)
res("MO.FER", "labor", "Oficial ferrallista", "Steel fixer", "h", 25.00)
res("MO.ENC", "labor", "Oficial encofrador", "Formwork carpenter", "h", 25.00)
res("MO.CER", "labor", "Oficial cerrajero", "Metalworker", "h", 26.00)
res("MO.ELE", "labor", "Oficial electricista", "Electrician", "h", 25.50)
res("MO.FON", "labor", "Oficial fontanero", "Plumber", "h", 25.50)
res("MO.CLI", "labor", "Oficial de climatización", "HVAC technician", "h", 27.00)
res("MO.IMP", "labor", "Oficial impermeabilizador", "Roofer", "h", 24.00)
res("EQ.RET", "equipment", "Retroexcavadora de orugas con martillo", "Tracked excavator with breaker", "h", 68.00)
res("EQ.GRU", "equipment", "Grúa autopropulsada 40 t", "40 t mobile crane", "h", 95.00)
res("EQ.BOM", "equipment", "Bomba de hormigón", "Concrete pump", "h", 120.00)
res("EQ.PER", "equipment", "Perforadora de anclajes", "Anchor drilling rig", "h", 85.00)
res("EQ.APE", "equipment", "Apeo y cimbra de los voladizos", "Propping and falsework for the cantilevers", "m2", 22.00)
res("MT.HA30", "material", "Hormigón HA-30/B/20/IIa", "C30 concrete", "m3", 98.00)
res("MT.HL", "material", "Hormigón de limpieza HL-150", "Blinding concrete", "m3", 68.00)
res("MT.B500", "material", "Acero corrugado B 500 S", "B500S reinforcing steel", "kg", 1.05)
res("MT.ENC", "material", "Encofrado de madera para vigas y losas", "Timber formwork for beams and slabs", "m2", 9.50)
res("MT.ANC", "material", "Anclaje a la roca: barra de 25 mm inyectada con lechada", "Rock anchor: 25 mm grouted bar", "m", 32.00)
res("MT.PIE", "material", "Piedra arenisca local en mampuesto", "Local sandstone rubble", "m3", 85.00)
res("MT.MOR", "material", "Mortero de cal hidráulica", "Hydraulic lime mortar", "m3", 145.00)
res("MT.LAJ", "material", "Losa de piedra arenisca de 4 cm", "4 cm sandstone flag", "m2", 48.00)
res("MT.VID", "material", "Carpintería de acero con vidrio laminar bajo emisivo", "Steel-framed low-e laminated glazing", "m2", 395.00)
res("MT.PTA", "material", "Puerta de acero y vidrio", "Steel and glass door", "ud", 1450.00)
res("MT.IMP", "material", "Impermeabilización bicapa con lámina de betún y protección", "Two-layer bitumen membrane with protection", "m2", 28.00)
res("MT.AIS", "material", "Aislamiento de XPS de 10 cm", "10 cm XPS insulation", "m2", 14.50)
res("MT.PNT", "material", "Pintura al silicato para hormigón, color ocre", "Ochre silicate paint for concrete", "l", 11.50)
res("MT.CAB", "material", "Cable, tubo y caja por punto de luz o toma", "Cable, conduit and box per point", "ud", 24.00)
res("MT.DOWN", "material", "Downlight LED de 9 W", "9 W LED downlight", "ud", 28.00)
res("MT.EXT", "material", "Luminaria exterior estanca IP65", "IP65 outdoor sealed light", "ud", 86.00)
res("MT.INT", "material", "Interruptor con marco", "Switch with plate", "ud", 9.80)
res("MT.TOM", "material", "Toma de corriente 16 A con marco", "16 A receptacle with plate", "ud", 8.40)
res("MT.DET", "material", "Detector de humo óptico a 230 V", "230 V optical smoke alarm", "ud", 34.00)
res("MT.CGMP", "material", "Cuadro general de 48 módulos con sus protecciones", "48-module main board with its protection", "ud", 1250.00)
res("MT.PEX", "material", "Tubería PEX con aislamiento, de 20 a 32 mm", "Insulated 20 to 32 mm PEX pipe", "m", 7.80)
res("MT.WC", "material", "Inodoro de porcelana con cisterna", "Porcelain WC with cistern", "ud", 285.00)
res("MT.LAV", "material", "Lavabo con grifería", "Washbasin with taps", "ud", 245.00)
res("MT.DUC", "material", "Plato de ducha y grifería termostática", "Shower tray and thermostatic mixer", "ud", 420.00)
res("MT.BAN", "material", "Bañera de hierro fundido con grifería", "Cast-iron bathtub with taps", "ud", 980.00)
res("MT.FRE", "material", "Fregadero de acero con grifería", "Steel kitchen sink with tap", "ud", 310.00)
res("MT.ACU", "material", "Acumulador de ACS de 300 l", "300 l hot water cylinder", "ud", 1350.00)
res("MT.CAP", "material", "Captación de manantial con depósito de 5 m³ y filtros", "Spring intake with 5 m³ tank and filters", "ud", 4200.00)
res("MT.PVC", "material", "Tubo de PVC de saneamiento de 110 a 160 mm", "110 to 160 mm PVC drain pipe", "m", 12.50)
res("MT.ARQ", "material", "Arqueta de registro de 60 × 60", "60 × 60 inspection chamber", "ud", 145.00)
res("MT.DEP", "material", "Depuradora compacta de oxidación total, 6 habitantes", "Packaged extended-aeration plant, 6 people", "ud", 3650.00)
res("MT.GAR", "material", "Gárgola de acero inoxidable", "Stainless steel spout", "ud", 95.00)
res("MT.SR", "material", "Suelo radiante: panel, tubo PE-Xa y mortero", "Underfloor heating: panel, PE-Xa pipe and screed", "m2", 38.00)
res("MT.COL", "material", "Colector de suelo radiante con caja", "Underfloor heating manifold with cabinet", "ud", 420.00)
res("MT.BDC", "material", "Bomba de calor aire-agua de 14 kW", "14 kW air-to-water heat pump", "ud", 8900.00)
res("MT.VMC", "material", "Recuperador de calor de doble flujo con conductos", "Heat-recovery ventilation unit with ducts", "ud", 4600.00)
res("MT.SYS", "material", "Seguridad y salud: protecciones colectivas, redes sobre el arroyo e instalaciones", "Health and safety: edge protection, nets over the stream and site facilities", "ud", 9800.00)
res("MT.RES", "material", "Gestión de residuos y protección del arroyo (barreras de sedimentos)", "Waste management and stream protection (silt barriers)", "ud", 5400.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [("01", T("Protección del arroyo y movimiento de tierras", "Stream protection and earthworks")), ("02", T("Cimentación y machones", "Foundations and piers")),
      ("03", T("Estructura de hormigón", "Concrete structure")), ("04", T("Muros de piedra", "Stone walls")), ("05", T("Cubiertas y terrazas", "Roofs and terraces")),
      ("06", T("Carpintería de acero y vidrio", "Steel windows and glazing")), ("07", T("Electricidad", "Electrical")), ("08", T("Fontanería", "Plumbing")),
      ("09", T("Saneamiento y depuración", "Drainage and treatment")), ("10", T("Climatización", "HVAC")), ("11", T("Acabados", "Finishes")),
      ("12", T("Seguridad, salud y residuos", "Health, safety and waste"))]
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

item("01.001", "01", "Desvío provisional del arroyo con ataguía de sacos y tubo, mantenimiento y retirada", "Temporary stream diversion with sandbag cofferdam and pipe, upkeep and removal", "ud",
     [("MO.PEO", 60), ("EQ.RET", 10)], [mn(T("Durante la cimentación de los machones", "While the piers are founded"), 1)])
item("01.002", "01", "Excavación en roca para los encepados, con martillo y retirada", "Rock excavation for the footings, with breaker and removal", "m3",
     [("MO.PEO", 1.2), ("EQ.RET", 0.45)], [mp(P_FOUND, "Zapatas en roca", "volume", T(f"Encepados ({pn(P_FOUND)})", f"Footings ({pn(P_FOUND)})"), 1.15)], ["01.001"])
item("02.001", "02", "Encepado de hormigón HA-30 armado sobre roca, con limpieza", "C30 reinforced concrete footing on rock, with blinding", "m3",
     [("MO.OF1", 1.4), ("MO.PEO", 1.4), ("MT.HA30", 1.05), ("MT.HL", 0.12), ("MT.B500", 60), ("EQ.BOM", 0.15)],
     [mp(P_FOUND, "Zapatas en roca", "volume", T(f"Encepados de los machones y del núcleo ({pn(P_FOUND)})", f"Pier and core footings ({pn(P_FOUND)})"))], ["01.002"])
item("02.002", "02", "Anclaje a la roca con barra de 25 mm inyectada, de 4 m", "Rock anchor with 25 mm grouted bar, 4 m long", "ud",
     [("MO.OF1", 1.5), ("EQ.PER", 1.0), ("MT.ANC", 4)], [mn(T("Cuatro por encepado de machón", "Four per pier footing"), len(PIERS) * 4)], ["01.002"])
item("02.003", "02", "Machón de mampostería de arenisca con mortero de cal", "Sandstone rubble pier with lime mortar", "m3",
     [("MO.CAN", 6.5), ("MO.PEO", 4.0), ("MT.PIE", 1.15), ("MT.MOR", 0.3)], [mp(P_FOUND, "Machones", "volume", T(f"Machones M1 a M8 ({pn(P_FOUND)})", f"Piers M1 to M8 ({pn(P_FOUND)})"))], ["02.001"])
item("03.001", "03", "Viga de hormigón HA-30 de los voladizos, armada (B 500 S, 160 kg/m³), encofrada y apeada", "C30 cantilever beam, reinforced (B500S, 160 kg/m³), formed and propped", "m3",
     [("MO.FER", 2.4), ("MO.ENC", 3.2), ("MO.OF1", 1.0), ("MO.PEO", 1.5), ("MT.HA30", 1.05), ("MT.B500", 160), ("MT.ENC", 6.5), ("EQ.BOM", 0.2)],
     [mp(P_STR, "Vigas", "volume", T(f"Vigas V1 40×120 ({pn(P_STR)})", f"V1 40×120 beams ({pn(P_STR)})")),
      mp(P_STR, "Vigas de la planta segunda", "volume", T(f"Vigas V2 40×100 ({pn(P_STR)})", f"V2 40×100 beams ({pn(P_STR)})"))], ["02.003"])
item("03.002", "03", "Losa maciza de hormigón HA-30 de 25 cm, armada (22 kg/m²), encofrada y apeada", "25 cm C30 solid slab, reinforced (22 kg/m²), formed and propped", "m2",
     [("MO.FER", 0.35), ("MO.ENC", 0.55), ("MO.OF1", 0.2), ("MO.PEO", 0.3), ("MT.HA30", 0.26), ("MT.B500", 22), ("MT.ENC", 1.05), ("EQ.APE", 1.0), ("EQ.BOM", 0.03)],
     [mp(P_STR, "Forjados", "area", T(f"Losas de los tres niveles y de las cubiertas ({pn(P_STR)})", f"Slabs of the three levels and the roofs ({pn(P_STR)})"))], ["03.001"])
item("03.003", "03", "Antepecho de hormigón armado de 20 cm y 1 m de alto, de cantos redondeados", "20 cm reinforced concrete parapet, 1 m high, with rounded edges", "m",
     [("MO.ENC", 0.9), ("MO.FER", 0.4), ("MT.HA30", 0.21), ("MT.B500", 14), ("MT.ENC", 2.2)],
     [mp(P_L1, "Antepechos", "length", T(f"Terrazas de la planta primera ({pn(P_L1)})", f"First floor terraces ({pn(P_L1)})")),
      mp(P_L2, "Antepechos", "length", T(f"Terraza alta ({pn(P_L2)})", f"Upper terrace ({pn(P_L2)})")),
      mp(P_L3, "Antepechos", "length", T(f"Terraza del estudio ({pn(P_L3)})", f"Study terrace ({pn(P_L3)})"))], ["03.002"])
item("03.004", "03", "Escalera colgante de hormigón y acero, de la sala al arroyo", "Hanging concrete and steel stair from the living room to the stream", "ud",
     [("MO.CER", 40), ("MO.OF1", 24), ("MT.B500", 650), ("MT.HA30", 1.2)], [mn(T("La escalera colgante (plano 02)", "The hanging stair (plan 02)"), 1)], ["03.002"])
item("04.001", "04", "Muro de mampostería de arenisca de 45 cm con mortero de cal, a dos caras", "45 cm sandstone rubble wall with lime mortar, fair-faced both sides", "m2",
     [("MO.CAN", 2.6), ("MO.PEO", 1.6), ("MT.PIE", 0.5), ("MT.MOR", 0.13)],
     [mp(P_L1, "Muros de piedra", "side", T(f"Planta primera ({pn(P_L1)})", f"First floor ({pn(P_L1)})")),
      mp(P_L2, "Muros de piedra", "side", T(f"Planta segunda ({pn(P_L2)})", f"Second floor ({pn(P_L2)})")),
      mp(P_L3, "Muros de piedra", "side", T(f"Planta tercera ({pn(P_L3)})", f"Third floor ({pn(P_L3)})"))], ["03.002"])
item("04.002", "04", "Chimenea de mampostería de arenisca con hogar sobre la roca", "Sandstone rubble chimney with a hearth on the rock", "ud",
     [("MO.CAN", 90), ("MO.PEO", 60), ("MT.PIE", 18), ("MT.MOR", 4)], [mn(T("La chimenea del núcleo", "The core chimney"), 1)], ["04.001"])
item("05.001", "05", "Cubierta plana: aislamiento XPS, impermeabilización bicapa y protección", "Flat roof: XPS insulation, two-layer membrane and protection", "m2",
     [("MO.IMP", 0.45), ("MO.PEO", 0.2), ("MT.AIS", 1.05), ("MT.IMP", 1.1)], [mp(P_ROOF, "Cubiertas", "area", T(f"Cubiertas ({pn(P_ROOF)})", f"Roofs ({pn(P_ROOF)})"))], ["03.002"])
item("05.002", "05", "Terraza: impermeabilización bajo enlosado de arenisca sobre arena", "Terrace: membrane under sandstone flags on sand", "m2",
     [("MO.IMP", 0.4), ("MO.CAN", 0.6), ("MT.IMP", 1.1), ("MT.LAJ", 1.05)],
     [mp(P_L1, "Terrazas", "area", T(f"Terrazas sur y oeste ({pn(P_L1)})", f"South and west terraces ({pn(P_L1)})")),
      mp(P_L2, "Terrazas", "area", T(f"Terraza alta ({pn(P_L2)})", f"Upper terrace ({pn(P_L2)})")),
      mp(P_L3, "Terrazas", "area", T(f"Terraza del estudio ({pn(P_L3)})", f"Study terrace ({pn(P_L3)})"))], ["05.001"])
item("05.003", "05", "Gárgola de acero inoxidable", "Stainless steel spout", "ud", [("MO.IMP", 1.0), ("MT.GAR", 1)],
     [mb(P_PLU, B_SPOUT, T(f"Gárgolas ({pn(P_PLU)})", f"Spouts ({pn(P_PLU)})"))], ["05.001"])
item("06.001", "06", "Cerramiento de carpintería de acero con vidrio laminar bajo emisivo, de suelo a techo", "Floor-to-ceiling steel-framed glazing with low-e laminated glass", "m2",
     [("MO.CER", 1.6), ("MT.VID", 1.0)],
     [mp(P_L1, "Cerramientos de vidrio", "side", T(f"Planta primera ({pn(P_L1)})", f"First floor ({pn(P_L1)})")),
      mp(P_L2, "Cerramientos de vidrio", "side", T(f"Planta segunda ({pn(P_L2)})", f"Second floor ({pn(P_L2)})")),
      mp(P_L3, "Cerramientos de vidrio", "side", T(f"Planta tercera ({pn(P_L3)})", f"Third floor ({pn(P_L3)})"))], ["04.001"])
item("06.002", "06", "Puerta de acero y vidrio a las terrazas", "Steel and glass door to the terraces", "ud", [("MO.CER", 4.0), ("MT.PTA", 1)],
     [mp(P_L1, "Cerramientos de vidrio", "doors", T(f"Planta primera ({pn(P_L1)})", f"First floor ({pn(P_L1)})")),
      mp(P_L2, "Cerramientos de vidrio", "doors", T(f"Planta segunda ({pn(P_L2)})", f"Second floor ({pn(P_L2)})")),
      mp(P_L3, "Cerramientos de vidrio", "doors", T(f"Planta tercera ({pn(P_L3)})", f"Third floor ({pn(P_L3)})"))], ["06.001"])
item("07.001", "07", "Cuadro general de mando y protección de 48 módulos", "48-module main distribution board", "ud", [("MO.ELE", 8), ("MT.CGMP", 1)],
     [mb(P_ELE, B_PANEL, T(f"Cuadro ({pn(P_ELE)})", f"Board ({pn(P_ELE)})"))], ["04.001"])
item("07.002", "07", "Punto de luz con downlight LED de 9 W, cable y tubo", "Lighting point with 9 W LED downlight, cable and conduit", "ud", [("MO.ELE", 0.9), ("MT.CAB", 1), ("MT.DOWN", 1)],
     [mb(P_ELE, B_DOWN, T(f"Downlights ({pn(P_ELE)})", f"Downlights ({pn(P_ELE)})"))], ["07.001"])
item("07.003", "07", "Luminaria exterior estanca IP65 en las terrazas", "IP65 outdoor sealed light on the terraces", "ud", [("MO.ELE", 1.0), ("MT.CAB", 1), ("MT.EXT", 1)],
     [mb(P_ELE, B_EXT, T(f"Terrazas ({pn(P_ELE)})", f"Terraces ({pn(P_ELE)})"))], ["07.001"])
item("07.004", "07", "Toma de corriente 16 A con cable, tubo y caja", "16 A receptacle with cable, conduit and box", "ud", [("MO.ELE", 0.7), ("MT.CAB", 1), ("MT.TOM", 1)],
     [mb(P_ELE, B_SOCK, T(f"Tomas ({pn(P_ELE)})", f"Receptacles ({pn(P_ELE)})"))], ["07.001"])
item("07.005", "07", "Interruptor con cable, tubo y caja", "Switch with cable, conduit and box", "ud", [("MO.ELE", 0.6), ("MT.CAB", 1), ("MT.INT", 1)],
     [mb(P_ELE, B_SW, T(f"Interruptores ({pn(P_ELE)})", f"Switches ({pn(P_ELE)})"))], ["07.001"])
item("07.006", "07", "Detector de humo óptico a 230 V", "230 V optical smoke alarm", "ud", [("MO.ELE", 0.5), ("MT.DET", 1)],
     [mb(P_ELE, B_SMOKE, T(f"Detectores ({pn(P_ELE)})", f"Smoke alarms ({pn(P_ELE)})"))], ["07.001"])
item("08.001", "08", "Captación del manantial con depósito de 5 m³, filtros y conducción", "Spring intake with 5 m³ tank, filters and supply line", "ud", [("MO.FON", 24), ("MO.PEO", 16), ("MT.CAP", 1)],
     [mb(P_PLU, B_SPRING, T(f"Manantial ({pn(P_PLU)})", f"Spring ({pn(P_PLU)})"))])
item("08.002", "08", "Tubería de PEX aislada de agua fría y caliente", "Insulated PEX pipe for cold and hot water", "m", [("MO.FON", 0.25), ("MT.PEX", 1.05)],
     [mp(P_PLU, "Agua fría", "length", T(f"Agua fría ({pn(P_PLU)})", f"Cold water ({pn(P_PLU)})")),
      mp(P_PLU, "Agua caliente", "length", T(f"Agua caliente ({pn(P_PLU)})", f"Hot water ({pn(P_PLU)})"))], ["04.001"])
for code, bim, es, en, rc, t in (("08.003", B_WC, "Inodoro de porcelana con cisterna, colocado", "Porcelain WC with cistern, installed", "MT.WC", 2.5),
                                ("08.004", B_BASIN, "Lavabo con grifería, colocado", "Washbasin with taps, installed", "MT.LAV", 2.0),
                                ("08.005", B_SHOWER, "Plato de ducha con grifería termostática", "Shower tray with thermostatic mixer", "MT.DUC", 3.0),
                                ("08.006", B_BATH, "Bañera de hierro fundido con grifería", "Cast-iron bathtub with taps", "MT.BAN", 4.0),
                                ("08.007", B_SINK, "Fregadero de acero con grifería", "Steel kitchen sink with tap", "MT.FRE", 2.0),
                                ("08.008", B_TANK, "Acumulador de ACS de 300 l, conectado a la bomba de calor", "300 l hot water cylinder, connected to the heat pump", "MT.ACU", 6.0)):
    item(code, "08", es, en, "ud", [("MO.FON", t), (rc, 1)], [mb(P_PLU, bim, T(f"Aparatos ({pn(P_PLU)})", f"Fixtures ({pn(P_PLU)})"))], ["08.002"])
item("09.001", "09", "Red de fecales de PVC de 110 a 160 mm, colgada y enterrada", "110 to 160 mm PVC foul drainage, hung and buried", "m", [("MO.FON", 0.35), ("MO.PEO", 0.2), ("MT.PVC", 1.05)],
     [mp(P_PLU, "Fecales", "length", T(f"Fecales ({pn(P_PLU)})", f"Foul drains ({pn(P_PLU)})")),
      mp(P_PLU, "Vertido depurado", "length", T(f"Vertido depurado ({pn(P_PLU)})", f"Treated outfall ({pn(P_PLU)})"))], ["02.003"])
item("09.002", "09", "Arqueta de registro de 60 × 60", "60 × 60 inspection chamber", "ud", [("MO.OF1", 3), ("MO.PEO", 3), ("MT.ARQ", 1)],
     [mb(P_PLU, B_MH, T(f"Arquetas ({pn(P_PLU)})", f"Chambers ({pn(P_PLU)})"))], ["09.001"])
item("09.003", "09", "Depuradora compacta de oxidación total para 6 habitantes, enterrada", "Buried packaged extended-aeration plant for 6 people", "ud", [("MO.FON", 16), ("EQ.RET", 6), ("MT.DEP", 1)],
     [mb(P_PLU, B_SEPTIC, T(f"Depuradora ({pn(P_PLU)})", f"Treatment plant ({pn(P_PLU)})"))], ["09.001"])
item("10.001", "10", "Suelo radiante con panel aislante, tubo PE-Xa y mortero", "Underfloor heating with insulation panel, PE-Xa pipe and screed", "m2", [("MO.CLI", 0.35), ("MT.SR", 1.0)],
     [mp(P_HVAC, "Suelo radiante", "area", T(f"Recintos con suelo radiante ({pn(P_HVAC)})", f"Rooms with underfloor heating ({pn(P_HVAC)})"))], ["04.001"])
item("10.002", "10", "Colector de suelo radiante con caja y cabezales", "Underfloor heating manifold with cabinet and heads", "ud", [("MO.CLI", 4), ("MT.COL", 1)],
     [mb(P_HVAC, B_MANI, T(f"Colectores ({pn(P_HVAC)})", f"Manifolds ({pn(P_HVAC)})"))], ["10.001"])
item("10.003", "10", "Bomba de calor aire-agua de 14 kW, instalada en la orilla este", "14 kW air-to-water heat pump, installed on the east bank", "ud", [("MO.CLI", 16), ("MT.BDC", 1)],
     [mb(P_HVAC, B_HP, T(f"Bomba de calor ({pn(P_HVAC)})", f"Heat pump ({pn(P_HVAC)})"))], ["10.002"])
item("10.004", "10", "Ventilación con recuperación de calor de doble flujo, con conductos", "Heat-recovery ventilation with ducts", "ud", [("MO.CLI", 24), ("MT.VMC", 1)],
     [mb(P_HVAC, B_VMC, T(f"Recuperador ({pn(P_HVAC)})", f"Ventilation unit ({pn(P_HVAC)})"))], ["10.001"])
item("11.001", "11", "Solado de losas de arenisca de 4 cm, interior", "4 cm sandstone flag flooring, indoors", "m2", [("MO.CAN", 0.65), ("MO.PEO", 0.3), ("MT.LAJ", 1.05)],
     [mp(P_L1, "Recintos", "area", T(f"Planta primera ({pn(P_L1)})", f"First floor ({pn(P_L1)})")),
      mp(P_L2, "Recintos", "area", T(f"Planta segunda ({pn(P_L2)})", f"Second floor ({pn(P_L2)})")),
      mp(P_L3, "Recintos", "area", T(f"Planta tercera ({pn(P_L3)})", f"Third floor ({pn(P_L3)})"))], ["10.001"])
item("11.002", "11", "Pintura al silicato color ocre en hormigón visto (antepechos y cantos)", "Ochre silicate paint on exposed concrete (parapets and edges)", "m2", [("MO.OF1", 0.25), ("MT.PNT", 0.35)],
     [mp(P_L1, "Antepechos", "length", T(f"Antepechos de la planta primera, dos caras ({pn(P_L1)})", f"First floor parapets, both faces ({pn(P_L1)})"), 2.4),
      mp(P_L2, "Antepechos", "length", T(f"Antepechos de la planta segunda ({pn(P_L2)})", f"Second floor parapets ({pn(P_L2)})"), 2.4),
      mp(P_L3, "Antepechos", "length", T(f"Antepechos de la planta tercera ({pn(P_L3)})", f"Third floor parapets ({pn(P_L3)})"), 2.4)], ["03.003"])
item("12.001", "12", "Seguridad y salud: protecciones, redes sobre el arroyo e instalaciones de obra", "Health and safety: edge protection, nets over the stream and site facilities", "ud",
     [("MT.SYS", 1)], [mn(T("Toda la obra", "Whole works"), 1)])
item("12.002", "12", "Gestión de residuos y protección del arroyo con barreras de sedimentos", "Waste management and stream protection with silt barriers", "ud",
     [("MT.RES", 1)], [mn(T("Toda la obra", "Whole works"), 1)])

# ------------------------------------------------------------------ el guion
def call(method, path, body=None, save=None):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    if save: c["save"] = save
    return c

D_ = {k: os.path.join(OUT, v) for k, v in {"planos": T("01-planos", "01-plans"), "render": "02-render", "pres": T("03-presupuesto", "03-budget"),
                                          "prog": T("04-programacion", "04-schedule"), "docs": T("05-documentos", "05-documents"), "data": T("datos", "data")}.items()}
for d_ in D_.values(): os.makedirs(d_, exist_ok=True)
B30 = os.path.join(OUT, T("Casa sobre la cascada.b30", "House over the waterfall.b30"))

calls = [call("POST", "/api/v1/projects", {"new": NAME})]
for i in range(NSH):
    calls.append(call("POST", f"/api/v1/plans/{i}/draw", {"name": SHEETS[i], "json": DRAW[i]()}))
calls.append(call("POST", f"/api/v1/plans/{P_3D}/draw", {"name": T("Modelo 3D", "3D model"), "json": plan_model()}))
# el terreno: en el emplazamiento (curvas) y en el modelo 3D (la superficie); los perfiles del arroyo, de la app
calls.append(call("PUT", f"/api/v1/plans/{P_SITE}/earth", dict(EARTH, show={"zones": False, "contours": True, "points": False, "labels": False})))
calls.append(call("PUT", f"/api/v1/plans/{P_3D}/earth", dict(EARTH, show={"zones": False, "contours": False, "points": False, "labels": False})))
PROFILES = [(T("Eje del arroyo (norte-sur, x = 5)", "Stream axis (north-south, x = 5)"), [(5, 26), (5, -14)]),
            (T("Transversal por la sala (y = 8)", "Cross section through the living room (y = 8)"), [(-14, 8), (26, 8)]),
            (T("Transversal bajo la cascada (y = −6)", "Cross section below the waterfall (y = −6)"), [(-14, -6), (26, -6)])]
calls.append(call("POST", f"/api/v1/plans/{P_SITE}/earth/section",
                  {"into": P_PROF, "v_scale": 1, "text": 1.0, "tick": 5, "columns": 3, "sections": [{"name": n, "path": P(p)} for n, p in PROFILES]},
                  save=os.path.join(D_["data"], "profiles.json")))
# el cálculo de los dos voladizos: cada combinación con sus resultados; los diagramas, en sus láminas
def set_loads(k, cid):
    pl_, ll_ = combo_loads(k, cid)
    return call("PUT", f"/api/v1/plans/{P_B1 if k == 1 else P_B2}/structure", {"e_gpa": 30, "supports": supports(k), "hinges": [], "point_loads": pl_, "line_loads": ll_})
for k in (1, 2):
    pb_ = P_B1 if k == 1 else P_B2
    for cid, _, _ in COMBOS:
        calls.append(set_loads(k, cid))
        calls.append(call("GET", f"/api/v1/plans/{pb_}/analyze", save=os.path.join(D_["data"], f"calc-v{k}-{cid}.json")))
calls.append(set_loads(1, "elu1"))
calls.append(call("POST", f"/api/v1/plans/{P_B1}/analyze", {"draw": ["model", "M"], "into": P_B1M}))
calls.append(call("POST", f"/api/v1/plans/{P_B1}/analyze", {"draw": ["V"], "into": P_B1V}))
calls.append(set_loads(1, "els"))
calls.append(call("POST", f"/api/v1/plans/{P_B1}/analyze", {"draw": ["D", "R"], "into": P_B1D}))
calls.append(set_loads(1, "elu1"))   # la viga de la obra se queda con la combinación de cálculo
calls.append(set_loads(2, "elu1"))
calls.append(call("POST", f"/api/v1/plans/{P_B2}/analyze", {"draw": ["model", "M"]}))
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
calls.append(call("PATCH", "/api/v1/schedule", {"start": "2027-04-05", "week": "1111100", "hours_per_day": 8, "crew": 4}))
SCHED = {   # días laborables y vínculos: con el arroyo desviado en el estiaje; los voladizos apeados hasta que el hormigón coge su resistencia
    "01.001": (10, []), "01.002": (12, [("01.001", "SS", 5)]),
    "02.001": (15, [("01.002", "SS", 4)]), "02.002": (10, [("02.001", "SS", 3)]), "02.003": (25, [("02.001", "SS", 6)]),
    "03.001": (30, [("02.003", "FS", 0)]), "03.002": (45, [("03.001", "SS", 10)]), "03.003": (15, [("03.002", "FS", 0)]), "03.004": (15, [("03.002", "FS", 5)]),
    "04.001": (60, [("03.002", "SS", 20)]), "04.002": (25, [("04.001", "SS", 15)]),
    "05.001": (15, [("03.002", "FS", 0)]), "05.002": (20, [("05.001", "SS", 5)]), "05.003": (3, [("05.001", "FS", 0)]),
    "06.001": (30, [("04.001", "FS", -10)]), "06.002": (10, [("06.001", "SS", 10)]),
    "07.001": (3, [("04.001", "FS", 0)]), "07.002": (12, [("07.001", "FS", 0)]), "07.003": (4, [("07.002", "SS", 4)]), "07.004": (10, [("07.002", "SS", 2)]),
    "07.005": (5, [("07.004", "SS", 2)]), "07.006": (2, [("07.002", "FS", 0)]),
    "08.001": (15, []), "08.002": (15, [("04.001", "FS", 0)]),
    **{f"08.00{k}": (3, [("08.002", "FS", 0)]) for k in range(3, 9)},
    "09.001": (12, [("02.003", "FS", 0)]), "09.002": (4, [("09.001", "SS", 4)]), "09.003": (8, [("09.001", "SS", 6)]),
    "10.001": (15, [("08.002", "SS", 5)]), "10.002": (3, [("10.001", "SS", 5)]), "10.003": (5, [("10.002", "FS", 0)]), "10.004": (8, [("10.001", "FS", 0)]),
    "11.001": (30, [("10.001", "FS", 0)]), "11.002": (10, [("06.001", "FS", 0)]),
    "12.001": (0, []), "12.002": (0, []),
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
    for code in ("12.001", "12.002"):
        c2.append(call("PATCH", f"/api/v1/schedule/{code}", {"duration": days, "predecessors": [{"code": "01.001", "type": "SS", "lag": 0}]}))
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
    c2.append(call("POST", "/api/v1/render", {"plan": P_3D, "yaw": RENDER[0], "pitch": RENDER[1], "zoom": RENDER[2],
                                              "snapshot": os.path.join(D_["render"], T("Vista 3D de la casa sobre la cascada", "3D view of the house over the waterfall") + ".png")}))
    c2.append(call("GET", "/api/v1/project", save=os.path.join(D_["data"], "project.json")))
    c2.append(call("GET", "/api/v1/plans", save=os.path.join(D_["data"], "plans.json")))
    return c2
RENDER = (-140, 15, 2.1)

AREAS = [[f"{lv} · {n}", round(area(p), 2)] for lv, _, rs, ts in LEVELS for n, p in rs + ts]
meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D_, "plans": SHEETS, "script": "casa_cascada.py", "show_plans": NSH,
        "about": T("Casa de tres niveles sobre una cascada, inspirada en la Casa de la Cascada de Frank Lloyd Wright (1936-1939) y redibujada para este ejemplo:\n"
                   "los planos son propios y aproximados, y la estructura, las instalaciones, el presupuesto y la programación son del ejemplo.",
                   "Three-level house over a waterfall, inspired by Frank Lloyd Wright's Fallingwater (1936-1939) and redrawn for this example:\n"
                   "the drawings are our own and approximate, and the structure, services, budget and schedule belong to the example."),
        "plans_text": T("veinte láminas A3 (emplazamiento, plantas, cubiertas, alzados, secciones, perfiles del arroyo, estructura con los voladizos calculados e instalaciones): PDF de todas, cada una en PNG y en DXF",
                        "twenty A3 sheets (site, floor plans, roofs, elevations, sections, stream profiles, structure with the cantilevers analysed, and services): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria con el cálculo de los voladizos (Word), el cálculo de la estructura y la programación (Excel)", "the report with the cantilever analysis (Word), the structural analysis and the schedule (Excel)"),
        "built": {"ground": BUILT[0], "upper": round(BUILT[1] + BUILT[2], 2)}, "areas": AREAS}
json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)

if len(sys.argv) > 3 and sys.argv[3] == "build2":
    json.dump({"calls": build2()}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build2")
elif len(sys.argv) <= 3:
    g1, q1, p1 = beam_loads(1); g2, q2, p2 = beam_loads(2)
    print("ok", len(calls), "llamadas;", OUT, f"· {len(POINTS)} puntos · construido {BUILT} · terrazas {TERRACES}")
    print(f"  V1: g={g1} q={q1} antepecho={p1} · V2: g={g2} q={q2} antepecho={p2}")

# ------------------------------------------------------------------ tercera pasada: la memoria (con el cálculo de los voladizos) y los cuadros
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"

# el armado: con el flector y el cortante de la app, la armadura que pide y la que lleva (HA-30, B 500 S)
FCD, FYD = 30 / 1.5 * 1000, 500 / 1.15 * 1000     # kN/m²
REBAR = {1: {"top": (6, 25), "stirrups": (10, 0.15, 2)}, 2: {"top": (6, 25), "stirrups": (12, 0.15, 2)}}
def design(k, calc):
    b, h = (BEAM_B, BEAM_H) if k == 1 else (B2_B, B2_H)
    d = h - 0.06
    m = max(abs(x["m_max"]) for x in calc["members"])
    v = max(abs(x["v_max"]) for x in calc["members"])
    n_, phi = REBAR[k]["top"]
    as_ = n_ * math.pi * (phi / 1000) ** 2 / 4
    x_ = as_ * FYD / (0.8 * b * FCD)
    mrd = as_ * FYD * (d - 0.4 * x_)
    as_req = m / (FYD * 0.9 * d)
    sd, ss, legs = REBAR[k]["stirrups"]
    vrd = legs * math.pi * (sd / 1000) ** 2 / 4 / ss * 0.9 * d * FYD
    return {"beam": "V1" if k == 1 else "V2", "section": f"{int(b * 100)}×{int(h * 100)}", "m_ed": round(m, 1), "m_rd": round(mrd, 1), "as_req_cm2": round(as_req * 1e4, 1),
            "as_cm2": round(as_ * 1e4, 1), "bars": f"{n_}Ø{phi}", "v_ed": round(v, 1), "v_rd": round(vrd, 1), "stirrups": f"Ø{sd} c/{int(ss * 100)}",
            "ratio_m": round(m / mrd, 3), "ratio_v": round(v / vrd, 3)}

if len(sys.argv) > 3 and sys.argv[3] == "docs":
    dd = D_["data"]
    sch = json.load(open(os.path.join(dd, "schedule.json")))
    tree = json.load(open(os.path.join(dd, "tree.json")))
    prj = json.load(open(os.path.join(dd, "project.json")))
    calc = {(k, cid): json.load(open(os.path.join(dd, f"calc-v{k}-{cid}.json"))) for k in (1, 2) for cid, _, _ in COMBOS}
    des = {k: design(k, calc[(k, "elu1")]) for k in (1, 2)}
    lim = {k: 2 * ((B1_CANT if k == 1 else B2_CANT) * 1000) / 250 for k in (1, 2)}   # flecha de un voladizo: L/250 con la luz doble
    qty = {}
    for it in ITEMS:
        p = os.path.join(dd, "items", it["code"] + ".json")
        if os.path.exists(p): qty[it["code"]] = json.load(open(p))["used_in"][0]["quantity"]
    pem = tree["amount"]
    built = sum(BUILT)
    weeks = round(sch["working_days"] / 5)
    g1, q1, p1 = beam_loads(1); g2, q2, p2 = beam_loads(2)
    def reac(k, cid): return calc[(k, cid)]["reactions"]
    md = [f"# {T('Memoria del proyecto', 'Project report')}", "", f"## {NAME}", "",
          T("Obra de ejemplo de BIM30, hecha entera con la propia app por su API: los planos, el terreno, el cálculo de los voladizos, el presupuesto, la programación y estos documentos. "
            "La casa se inspira en la Casa de la Cascada de Frank Lloyd Wright (1936-1939), pero los planos son propios y aproximados.",
            "BIM30 sample project, made entirely with the app itself through its API: the drawings, the ground, the cantilever analysis, the budget, the schedule and these documents. "
            "The house is inspired by Frank Lloyd Wright's Fallingwater (1936-1939), but the drawings are our own and approximate."), "",
          f"## 1. {T('La casa', 'The house')}", "",
          T(f"Una vivienda de tres niveles anclada a la roca de la orilla de un arroyo, justo sobre una cascada de {num(FALL)} m. Un núcleo de piedra (cocina, escalera y chimenea) sube por la orilla; "
            f"de él y de ocho machones de mampostería apoyados en las rocas del cauce salen las losas de hormigón, que vuelan sobre el agua en terrazas: la terraza sur vuela {num(B1_CANT)} m sobre la cascada "
            f"y la terraza alta, {num(B2_CANT)} m. Los muros que miran al arroyo son de acero y vidrio; los demás, de arenisca del lugar.",
            f"A three-level house anchored to the rock on the bank of a stream, right above a {num(FALL)} m waterfall. A stone core (kitchen, stair and chimney) rises from the bank; "
            f"from it and from eight rubble piers bearing on the rocks of the stream bed come the concrete slabs, which fly over the water as terraces: the south terrace cantilevers {num(B1_CANT)} m over the falls "
            f"and the upper terrace {num(B2_CANT)} m. The walls facing the stream are steel and glass; the rest, local sandstone."), "",
          f"| {T('Nivel', 'Level')} | {T('Cota', 'Level (m)')} | {T('Superficie útil', 'Floor area')} | {T('Terrazas', 'Terraces')} |", "|---|---:|---:|---:|"]
    for (nm, z, rs, ts), b_ in zip(LEVELS, BUILT):
        md.append(f"| {nm} | +{num(z)} | {num(b_)} m² | {num(sum(area(p) for _, p in ts))} m² |")
    md += [f"| **{T('Total', 'Total')}** | | **{num(built)} m²** | **{num(TERRACES)} m²** |", "",
           f"## 2. {T('El terreno, el arroyo y la cascada', 'The ground, the stream and the waterfall')}", "",
           T(f"El levantamiento tiene {len(POINTS)} puntos; la app los triangula, traza las curvas de nivel cada metro (plano 01) y saca los perfiles del arroyo y de la cascada (plano 11). "
             f"El arroyo corre de norte a sur por un cauce de {num(CH1 - CH0, 0)} m, a la cota −0,10, y cae al borde de roca a la poza, a −4,60. "
             "Durante la cimentación se desvía con una ataguía y un tubo, en el estiaje, con barreras de sedimentos aguas abajo.",
             f"The survey has {len(POINTS)} points; the app triangulates them, draws the 1 m contours (plan 01) and cuts the profiles of the stream and the waterfall (plan 11). "
             f"The stream runs north to south in a {num(CH1 - CH0, 0)} m channel at −0.10 and drops over the rock ledge into the pool at −4.60. "
             "During the foundations it is diverted with a cofferdam and a pipe, in the dry season, with silt barriers downstream."), "",
           f"## 3. {T('La estructura y el cálculo de los voladizos', 'The structure and the cantilever analysis')}", "",
           T(f"Losas macizas de hormigón HA-30 de 25 cm sobre vigas de canto: cuatro vigas V1 de {int(BEAM_B * 100)}×{int(BEAM_H * 100)} cm bajo la planta primera, cada 3,50 m, "
             f"que apoyan en los machones M1 a M8 y vuelan {num(B1_CANT)} m sobre la cascada, y tres vigas V2 de 40×100 cm bajo la terraza alta, que vuelan {num(B2_CANT)} m. "
             "La app calcula cada viga como un pórtico plano (pestaña Estructura, por la API): los apoyos, las cargas de cada combinación, los axiles, cortantes y flectores, la deformada y las reacciones.",
             f"25 cm C30 solid slabs on downstand beams: four V1 beams of {int(BEAM_B * 100)}×{int(BEAM_H * 100)} cm under the first floor, every 3.50 m, "
             f"bearing on piers M1 to M8 and cantilevering {num(B1_CANT)} m over the falls, and three 40×100 cm V2 beams under the upper terrace, cantilevering {num(B2_CANT)} m. "
             "The app analyses each beam as a plane frame (Structure tab, through the API): the supports, the loads of each combination, the axial, shear and bending forces, the deflected shape and the reactions."), "",
           f"### 3.1 {T('Cargas por viga (CTE DB-SE-AE)', 'Loads per beam (Eurocode-style)')}", "",
           f"| {T('Viga', 'Beam')} | {T('Ancho que carga', 'Tributary width')} | G (kN/m) | Q (kN/m) | {T('Antepecho en la punta', 'Parapet at the tip')} |", "|---|---:|---:|---:|---:|",
           f"| V1 | {num(B1_W)} m | {num(g1)} | {num(q1)} | {num(p1)} kN |", f"| V2 | {num(B2_W)} m | {num(g2)} | {num(q2)} | {num(p2)} kN |", "",
           T(f"G: losa de 25 cm ({num(G_SLAB)} kN/m²), solado de piedra sobre arena ({num(G_FIN)} kN/m²) y el peso de la viga; Q: {num(Q_USE)} kN/m² (sala y terrazas). "
             "Combinaciones: ELU 1, 1,35 G + 1,50 Q en toda la viga; ELU 2 (vuelco), 0,90 G detrás del machón y 1,35 G + 1,50 Q en el voladizo; ELS, G + Q para la flecha.",
             f"G: 25 cm slab ({num(G_SLAB)} kN/m²), stone paving on sand ({num(G_FIN)} kN/m²) and the beam's self-weight; Q: {num(Q_USE)} kN/m² (living room and terraces). "
             "Combinations: ULS 1, 1.35 G + 1.50 Q on the whole beam; ULS 2 (overturning), 0.90 G behind the pier and 1.35 G + 1.50 Q on the cantilever; SLS, G + Q for deflection."), "",
           f"### 3.2 {T('Resultados de la app', 'Results from the app')}", "",
           f"| {T('Viga', 'Beam')} | {T('Combinación', 'Combination')} | {T('Flector máx.', 'Max moment')} | {T('Cortante máx.', 'Max shear')} | {T('Flecha máx.', 'Max deflection')} | {T('Reacciones', 'Reactions')} |",
           "|---|---|---:|---:|---:|---|"]
    for k in (1, 2):
        for cid, cname, _ in COMBOS:
            s = calc[(k, cid)]["summary"]
            rs = " · ".join(f"{num(r['ry'], 1)} kN" for r in reac(k, cid))
            md.append(f"| V{k} | {cname} | {num(s['m_max'], 1)} kN·m | {num(s['v_max'], 1)} kN | {num(s['deflection_max_mm'], 1)} mm | {rs} |")
    md += ["", T(f"La flecha de la punta con G + Q es de {num(calc[(1, 'els')]['summary']['deflection_max_mm'], 1)} mm en V1 y de {num(calc[(2, 'els')]['summary']['deflection_max_mm'], 1)} mm en V2, "
                 f"por debajo de L/250 con la luz doble del voladizo ({num(lim[1], 0)} y {num(lim[2], 0)} mm). Con la fluencia del hormigón la flecha a largo plazo puede triplicarse: "
                 "los voladizos se hormigonan con contraflecha y se desapean a los 28 días.",
                 f"The tip deflection under G + Q is {num(calc[(1, 'els')]['summary']['deflection_max_mm'], 1)} mm on V1 and {num(calc[(2, 'els')]['summary']['deflection_max_mm'], 1)} mm on V2, "
                 f"below L/250 with twice the cantilever span ({num(lim[1], 0)} and {num(lim[2], 0)} mm). Concrete creep may triple the long-term deflection: "
                 "the cantilevers are cast with a camber and the props are struck at 28 days."), "",
           f"### 3.3 {T('Armado (HA-30, B 500 S)', 'Reinforcement (C30, B500S)')}", "",
           f"| {T('Viga', 'Beam')} | {T('Sección', 'Section')} | M Ed | {T('As necesaria', 'As required')} | {T('Armadura superior', 'Top bars')} | M Rd | V Ed | {T('Estribos', 'Stirrups')} | V Rd | {T('Aprovechamiento', 'Utilisation')} |",
           "|---|---|---:|---:|---|---:|---:|---|---:|---:|"]
    for k in (1, 2):
        d_ = des[k]
        md.append(f"| {d_['beam']} | {d_['section']} | {num(d_['m_ed'], 1)} kN·m | {num(d_['as_req_cm2'], 1)} cm² | {d_['bars']} ({num(d_['as_cm2'], 1)} cm²) | {num(d_['m_rd'], 1)} kN·m | "
                  f"{num(d_['v_ed'], 1)} kN | {d_['stirrups']} | {num(d_['v_rd'], 1)} kN | {num(100 * max(d_['ratio_m'], d_['ratio_v']), 0)} % |")
    r2 = reac(1, "elu2")
    md += ["", T(f"En la combinación de vuelco las reacciones de V1 son {', '.join(num(r['ry'], 1) + ' kN' for r in r2)}: "
                 + ("el machón de atrás queda comprimido, pero se ancla igual a la roca con cuatro barras de 25 mm por si el uso cambia." if min(r["ry"] for r in r2) >= 0 else
                    "el machón de atrás tira hacia arriba y se ancla a la roca con cuatro barras de 25 mm inyectadas."),
                 f"Under the overturning combination the V1 reactions are {', '.join(num(r['ry'], 1) + ' kN' for r in r2)}: "
                 + ("the back pier stays in compression, but it is still anchored to the rock with four 25 mm bars in case the use changes." if min(r["ry"] for r in r2) >= 0 else
                    "the back pier pulls upwards and is anchored to the rock with four grouted 25 mm bars.")), "",
           (T(f"En la viga V2 el apoyo del muro norte tira hacia arriba con {num(-min(r['ry'] for r in reac(2, 'elu2')), 1)} kN en la combinación de vuelco: "
              "la viga se ata al muro de piedra con un zuncho de hormigón y barras pasantes de 20 mm, que cosen el muro hasta la losa de abajo.",
              f"On beam V2 the north wall support pulls upwards with {num(-min(r['ry'] for r in reac(2, 'elu2')), 1)} kN under the overturning combination: "
              "the beam is tied to the stone wall with a concrete ring beam and 20 mm through bars that stitch the wall down to the slab below.")
            if min(r["ry"] for r in reac(2, "elu2")) < 0 else ""), "",
           f"## 4. {T('Las instalaciones', 'The building services')}", "",
           f"- {T('Electricidad', 'Electrical')}: " + T("cuadro general en la cocina, downlights LED en todos los recintos, luminarias estancas IP65 en las terrazas, tomas a lo largo de los muros y detectores de humo (plano 18).",
                                                       "main board in the kitchen, LED downlights in every room, IP65 sealed fittings on the terraces, receptacles along the walls and smoke alarms (plan 18)."),
           f"- {T('Fontanería', 'Plumbing')}: " + T("agua del manantial por gravedad desde un depósito de 5 m³, tubería de PEX aislada y un acumulador de 300 l calentado por la bomba de calor (plano 19).",
                                                    "spring water by gravity from a 5 m³ tank, insulated PEX pipe and a 300 l cylinder heated by the heat pump (plan 19)."),
           f"- {T('Saneamiento', 'Drainage')}: " + T("las fecales bajan por gravedad a una depuradora compacta de oxidación total en la orilla este, lejos del cauce, que vierte el agua depurada aguas abajo; las pluviales de las cubiertas salen por gárgolas al arroyo (plano 19).",
                                                     "foul water runs by gravity to a packaged extended-aeration treatment plant on the east bank, away from the channel, which discharges the treated water downstream; roof rainwater leaves through spouts into the stream (plan 19)."),
           f"- {T('Climatización', 'HVAC')}: " + T("suelo radiante bajo el enlosado de piedra con una bomba de calor aire-agua de 14 kW y ventilación con recuperación de calor (plano 20).",
                                                   "underfloor heating under the stone paving with a 14 kW air-to-water heat pump and heat-recovery ventilation (plan 20)."), "",
           f"## 5. {T('Mediciones desde los planos', 'Quantities from the drawings')}", "",
           T("El presupuesto se mide en los planos: el hormigón de las vigas por el volumen de su capa, las losas por su área, los muros de piedra y los vidrios por su cara (sin los huecos), "
             "las terrazas y los suelos por el área de los recintos, los aparatos por su nombre BIM y las tuberías por la longitud de sus capas.",
             "The budget is measured on the drawings: the beams' concrete from the volume of their layer, the slabs from their area, the stone walls and the glazing from their face (without the openings), "
             "the terraces and floors from the room areas, the fixtures by their BIM name and the pipes from the length of their layers."), "",
           f"| {T('Partida', 'Item')} | {T('Cantidad', 'Quantity')} |", "|---|---:|"]
    for it in ITEMS:
        if it["code"] in qty and any("plan" in m for m in it["meas"]):
            md.append(f"| {it['code']} {it['name']} | {num(qty[it['code']])} {it['unit']} |")
    md += ["", f"## 6. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Presupuesto de ejecución material', 'Construction cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Presupuesto de contrata (con gastos generales y beneficio)', 'Contract price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T(f"Repercusión: {money(pem / built)} por m² útil. Precios orientativos.", f"Cost per m² of floor area: {money(pem / built)}. Indicative prices."), "",
           f"## 7. {T('Plazo de ejecución', 'Construction schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables (unas {weeks} semanas). El arroyo se desvía en el estiaje para cimentar los machones; "
             "los voladizos se hormigonan apeados y no se desapean hasta que el hormigón coge su resistencia; la piedra sube con la estructura.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days (about {weeks} weeks). The stream is diverted in the dry season to found the piers; "
             "the cantilevers are cast on props, which stay until the concrete gains its strength; the stonework rises with the structure."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 8. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D_['planos'])}: {T('veinte láminas A3 en PDF, PNG y DXF', 'twenty A3 sheets as PDF, PNG and DXF')}.",
           f"- {os.path.basename(D_['render'])}: {T('la vista 3D de la casa sobre la cascada', 'the 3D view of the house over the waterfall')}.",
           f"- {os.path.basename(D_['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D_['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D_['docs'])}: {T('esta memoria y el cálculo de la estructura en Excel', 'this report and the structural analysis in Excel')}.",
           f"- {os.path.basename(B30)}: {T('la obra entera, que se abre con BIM30', 'the whole project, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md),
                                               "path": os.path.join(D_["docs"], T("Memoria de la casa sobre la cascada", "House over the waterfall report") + ".docx")})]
    rows = []
    for k in (1, 2):
        for cid, cname, _ in COMBOS:
            for m in calc[(k, cid)]["members"]:
                rows.append([f"V{k}", cname, m["index"] + 1, m["section"], round(m["from"][0], 2), round(m["to"][0], 2), m["length"], m["v_max"], m["m_max"]])
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T("Cálculo de los voladizos: cortantes y flectores por tramo y combinación", "Cantilever analysis: shear and bending per span and combination"),
                                                   "sheet": T("Tramos", "Spans"),
                                                   "columns": [T("Viga", "Beam"), T("Combinación", "Combination"), T("Tramo", "Span"), T("Sección", "Section"), T("Desde (m)", "From (m)"),
                                                               T("Hasta (m)", "To (m)"), T("Longitud (m)", "Length (m)"), T("Cortante (kN)", "Shear (kN)"), T("Flector (kN·m)", "Moment (kN·m)")],
                                                   "rows": rows, "path": os.path.join(D_["docs"], T("Cálculo de la estructura", "Structural analysis") + ".xlsx")}))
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
    # lo que enseña la página del cálculo (el mismo formato que la nave y el puente)
    groups = []
    for k in (1, 2):
        mx = {"n_max": 0, "n_min": 0, "m_max": 0, "ratio": 0, "combo": ""}
        for cid in ("elu1", "elu2"):
            s = calc[(k, cid)]["summary"]
            mx["n_max"] = max(mx["n_max"], s["n_max"]); mx["n_min"] = min(mx["n_min"], s["n_min"])
            if s["m_max"] > mx["m_max"]: mx["m_max"], mx["combo"] = s["m_max"], cid
        d_ = des[k]
        groups.append({"name": T(f"Viga {d_['beam']} ({d_['bars']}, estribos {d_['stirrups']})", f"Beam {d_['beam']} ({d_['bars']}, stirrups {d_['stirrups']})"),
                       "section": d_["section"], "ratio": max(d_["ratio_m"], d_["ratio_v"]), "combo": mx["combo"], "n_max": mx["n_max"], "n_min": mx["n_min"], "m_max": mx["m_max"]})
    meta["analysis"] = {"combos": [{"id": cid, "name": cname, "formula": f, "summary": calc[(1, cid)]["summary"], "classification": calc[(1, cid)]["classification"]} for cid, cname, f in COMBOS],
                        "groups": groups, "deflection_limit_mm": round(lim[1], 1),
                        "loads_text": T(f"Viga V1 (cada 3,50 m): G = {num(g1)} kN/m (losa de 25 cm, solado de piedra y su peso), Q = {num(q1)} kN/m y {num(p1)} kN del antepecho en la punta; voladizo de {num(B1_CANT)} m. "
                                        f"El aprovechamiento es el del armado (flector o cortante) con HA-30 y B 500 S.",
                                        f"Beam V1 (every 3.50 m): G = {num(g1)} kN/m (25 cm slab, stone paving and self-weight), Q = {num(q1)} kN/m and {num(p1)} kN from the parapet at the tip; {num(B1_CANT)} m cantilever. "
                                        f"Utilisation is that of the reinforcement (bending or shear) with C30 and B500S."),
                        "reactions": reac(1, "elu1"), "sheets": [P_B1, P_B1M, P_B1V, P_B1D, P_B2]}
    meta["design"] = des
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
    for k in (1, 2):
        print(" ", des[k], {cid: calc[(k, cid)]["summary"]["deflection_max_mm"] for cid, _, _ in COMBOS})
