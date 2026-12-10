#!/usr/bin/env python3
"""Obra de ejemplo 2: nave industrial de 20 × 36 m con cerchas Pratt (720 m²).

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que construyen la obra entera con
la propia app: los planos (diez láminas), el cálculo de la estructura (las cargas, sus
combinaciones y los axiles, cortantes y flectores del pórtico tipo, dibujados como láminas),
el modelo 3D, el presupuesto medido desde los planos, la programación, la memoria en Word
y los cuadros en Excel.

    python3 scripts/examples/nave_industrial.py <carpeta de salida> <idioma es|en>
    python3 scripts/examples/nave_industrial.py <carpeta de salida> <idioma es|en> docs

Deja en la carpeta build.json (la obra, el cálculo y las exportaciones) y, en la segunda
pasada, docs.json (la memoria y los cuadros, con los resultados del cálculo y la programación).
"""
import json, math, os, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "nave-industrial"
NAME = T("Nave industrial con cerchas Pratt", "Industrial shed with Pratt trusses")

# ------------------------------------------------------------------ la geometría (metros)
SPAN, LEN, BAY = 20.0, 36.0, 6.0          # luz, longitud y separación de los pórticos
NP = int(LEN / BAY) + 1                   # 7 pórticos
HE = 7.0                                  # el cordón inferior (altura libre bajo cercha)
DE = 1.0                                  # el canto de la cercha en el apoyo
SLOPE = 0.10                              # la pendiente de la cubierta: 10 %
HC = HE + DE                              # la cabeza de los pilares: 8,00 m
HR = HC + SLOPE * SPAN / 2                # la cumbrera: 9,00 m
PITCH_DEG = round(math.degrees(math.atan(SLOPE)), 3)
NPAN = 8                                  # los paños de la cercha (de 2,50 m)
DX = SPAN / NPAN
CL = 0.2                                  # el eje del cerramiento, por fuera de los pilares
POSTS = [5.0, 10.0, 15.0]                 # los pilares de los hastiales (IPE 220)
YS = [i * BAY for i in range(NP)]         # los ejes de los pórticos

# Las secciones del pórtico tipo (comprobadas con el cálculo: ver la memoria)
S_COL, S_TOP, S_BOT, S_DIA, S_VER = "HEB240", "2L80x8", "2L70x7", "2L60x6", "2L50x5"
KGM = {"HEB240": 83.2, "2L80x8": 2 * 9.63, "2L70x7": 2 * 7.38, "2L60x6": 2 * 5.42, "2L50x5": 2 * 3.77}
KG_PURLIN, KG_POST, KG_BRACE = 12.9, 26.2, 2.47   # IPE 140, IPE 220 y redondo de 20 mm

def top(x): return HC + SLOPE * min(x, SPAN - x)

# ------------------------------------------------------------------ JSON del CAD
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def wall(pts, th, h, ops=(), z=0, closed=False, layer_="Fachada", mat=None, g=None):
    e = {"t": "wall", "p": P(pts), "hz": h, "l": layer_, "xd": {"th": th, "ops": list(ops)}}
    if closed: e["cl"] = True
    if z: e["z"] = z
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
def circle(x, y, r, l): return {"t": "circle", "p": P([(x, y)]), "r": r, "l": l}
def dim(a, b, through, l="Cotas"): return {"t": "dim", "p": P([a, b, through]), "l": l}
def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
def box(cx, cy, w, d): return rect(cx - w / 2, cy - d / 2, cx + w / 2, cy + d / 2)
def plan(layers, ents, message=""):
    return {"message": message, "ops": layers + [{"op": "add", "entities": ents}]}
def num(v, d=2):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t

def axes(ents, x0=-3.0, y0=-3.5):
    """Los ejes: A y B (los pilares de cada pórtico) y 1…7 (los pórticos)."""
    for i, x in enumerate([0.0, SPAN]):
        ents.append(line((x, y0 + 1.2), (x, LEN + 1.6), "Ejes"))
        ents.append(circle(x, y0 + 0.6, 0.6, "Ejes"))
        ents.append(text(x - 0.22, y0 + 0.4, "AB"[i], 0.5, "Ejes"))
    for j, y in enumerate(YS):
        ents.append(line((x0 + 1.2, y), (SPAN + 1.6, y), "Ejes"))
        ents.append(circle(x0 + 0.6, y, 0.6, "Ejes"))
        ents.append(text(x0 + 0.42, y - 0.22, str(j + 1), 0.5, "Ejes"))

# ---- la fachada: un muro cerrado de panel sándwich por fuera de los pilares, con sus huecos
FACADE = [(-CL, -CL), (SPAN + CL, -CL), (SPAN + CL, LEN + CL), (-CL, LEN + CL)]
SEG = [SPAN + 2 * CL, LEN + 2 * CL, SPAN + 2 * CL, LEN + 2 * CL]
def at(seg, off): return round(sum(SEG[:seg]) + off, 3)
DOOR_W, DOOR_H = 4.5, 5.0
WIN_W, WIN_H, WIN_SILL = 3.0, 1.0, 5.5
BAYS_MID = [YS[i] + BAY / 2 for i in range(NP - 1)]
FACADE_OPS = [{"k": "door", "op": "garage", "at": at(0, 12.5 + CL), "w": DOOR_W, "h": DOOR_H},          # puerta seccional (fachada principal)
              {"k": "door", "op": "simple", "at": at(0, 6.0 + CL), "w": 1.0, "h": 2.1},                 # puerta peatonal
              {"k": "door", "op": "simple", "at": at(2, SPAN + CL - 10.0), "w": 1.0, "h": 2.1, "sd": -1}]   # salida de emergencia (fachada posterior)
for y in BAYS_MID:
    FACADE_OPS.append({"k": "window", "op": "fixed", "at": at(1, y + CL), "w": WIN_W, "h": WIN_H, "sill": WIN_SILL})
    FACADE_OPS.append({"k": "window", "op": "fixed", "at": at(3, LEN + CL - y), "w": WIN_W, "h": WIN_H, "sill": WIN_SILL})
N_WIN = 2 * len(BAYS_MID)

LIGHTS = [(x, y) for x in (5.0, 10.0, 15.0) for y in BAYS_MID]

# ------------------------------------------------------------------ los planos
def plan_general():
    e = []
    axes(e)
    e.append(wall(FACADE, 0.08, HC, FACADE_OPS, closed=True, mat="metal", g=T("Cerramiento de panel sándwich", "Sandwich panel cladding")))
    for x in (0.0, SPAN):
        for y in YS:
            e.append(pline(box(x, y, 0.24, 0.24), "Pilares", hz=HC, mat="metal", g="HEB 240"))
    for y in (0.0, LEN):
        for x in POSTS:
            e.append(pline(box(x, y, 0.11, 0.22), "Pilares", hz=HC, mat="metal", g="IPE 220"))
    e.append(pline(rect(0, 0, SPAN, LEN), "Solera", hz=0.2, z=-0.2, mat="concrete", g=T("Solera de hormigón", "Concrete slab")))
    for x in (5.0, 10.0, 15.0):   # las juntas de la solera (paños de 5 × 6 m)
        e.append(line((x, 0), (x, LEN), "Juntas"))
    for y in YS[1:-1]:
        e.append(line((0, y), (SPAN, y), "Juntas"))
    for x, y in LIGHTS:
        e.append(circle(x, y, 0.35, "Alumbrado"))
        e.append(line((x - 0.25, y - 0.25), (x + 0.25, y + 0.25), "Alumbrado (símbolo)"))
        e.append(line((x - 0.25, y + 0.25), (x + 0.25, y - 0.25), "Alumbrado (símbolo)"))
    e += [dim((-CL, -CL), (SPAN + CL, -CL), (0, -5.2)), dim((SPAN + CL, -CL), (SPAN + CL, LEN + CL), (SPAN + 4.2, 0)),
          dim((0, LEN), (SPAN, LEN), (0, LEN + 2.6))]
    for i in range(NP - 1):
        e.append(dim((SPAN, YS[i]), (SPAN, YS[i + 1]), (SPAN + 2.6, 0)))
    e += [text(4.2, 19.0, T("NAVE DIÁFANA", "OPEN-PLAN SHED"), 0.7), text(4.2, 17.8, f"{num(SPAN * LEN)} m²  ·  {T('altura libre', 'clear height')} {num(HE)} m", 0.45),
          text(4.2, 16.9, T("Solera de hormigón HA-25 de 20 cm, juntas cada 5 × 6 m", "20 cm C25 concrete slab, joints every 5 × 6 m"), 0.35),
          text(10.6, -1.4, T(f"Puerta seccional {num(DOOR_W)} × {num(DOOR_H)}", f"Sectional door {num(DOOR_W)} × {num(DOOR_H)}"), 0.35),
          text(4.6, -1.4, T("Puerta peatonal", "Pedestrian door"), 0.35),
          text(7.6, LEN + 0.9, T("Salida de emergencia", "Emergency exit"), 0.35),
          text(SPAN + 0.9, 11.5, T(f"Ventanas fijas {num(WIN_W)} × {num(WIN_H)}, antepecho {num(WIN_SILL)} m", f"Fixed windows {num(WIN_W)} × {num(WIN_H)}, sill {num(WIN_SILL)} m"), 0.3, rot=90),
          text(1.0, 1.0, T("Luminarias LED 150 W a 7 m", "150 W LED high-bay lights at 7 m"), 0.3, "Alumbrado")]
    return plan([layer("Ejes", 8), layer("Fachada", 7), layer("Pilares", 5), layer("Solera", 8), layer("Juntas", 9), layer("Alumbrado", 2), layer("Alumbrado (símbolo)", 2),
                 layer("Cotas", 5), layer("Textos", 7)], e, T("Planta general", "General plan"))

ROOF = rect(-0.3, -0.3, SPAN + 0.3, LEN + 0.3)
SKY = [box(x, y, 1.0, 3.0) for x in (3.75, 16.25) for y in BAYS_MID]
DOWNPIPES = [(x, y) for x in (-0.3, SPAN + 0.3) for y in (0.0, LEN / 2, LEN)]
def plan_roof():
    e = [pline(ROOF, "Cubierta", pt=-PITCH_DEG, g=T("Panel sándwich de cubierta", "Roof sandwich panel")),
         line((SPAN / 2, -0.3), (SPAN / 2, LEN + 0.3), "Cumbrera")]
    for k in range(NPAN + 1):   # las correas, en los nudos del cordón superior
        x = k * DX
        e.append(line((x, -0.3), (x, LEN + 0.3), "Correas"))
    for p in SKY: e.append(pline(p, "Lucernarios", g=T("Lucernario de policarbonato", "Polycarbonate rooflight")))
    for x in (-0.3, SPAN + 0.3): e.append(line((x, -0.3), (x, LEN + 0.3), "Canalones"))
    for x, y in DOWNPIPES: e.append(circle(x, y, 0.15, "Bajantes"))
    for y0 in (0.0, LEN - BAY):   # las cruces de San Andrés en los vanos extremos
        for a, b in (((0, y0), (SPAN / 2, y0 + BAY)), ((SPAN / 2, y0), (0, y0 + BAY)), ((SPAN / 2, y0), (SPAN, y0 + BAY)), ((SPAN, y0), (SPAN / 2, y0 + BAY))):
            e.append(line(a, b, "Arriostramiento"))
    for x, sgn in ((SPAN / 4, -1), (3 * SPAN / 4, 1)):   # la pendiente: 10 % hacia los canalones
        e.append(line((x - 1.2 * sgn, LEN / 2 + 1.6), (x + 1.2 * sgn, LEN / 2 + 1.6), "Textos"))
        e.append(line((x + 1.2 * sgn, LEN / 2 + 1.6), (x + 0.85 * sgn, LEN / 2 + 1.85), "Textos"))
        e.append(line((x + 1.2 * sgn, LEN / 2 + 1.6), (x + 0.85 * sgn, LEN / 2 + 1.35), "Textos"))
        e.append(text(x - 0.5, LEN / 2 + 2.0, "10 %", 0.45))
    e += [text(SPAN / 2 + 0.3, LEN + 1.0, T("Cumbrera", "Ridge"), 0.4),
          text(0.4, LEN + 1.0, T("Canalón", "Gutter"), 0.35), text(3.0, LEN / 2 - 1.6, T("Correas IPE 140 cada 2,50 m", "IPE 140 purlins every 2.50 m"), 0.35, rot=90),
          text(4.6, 3.0, T("Lucernarios 1,00 × 3,00", "Rooflights 1.00 × 3.00"), 0.35),
          text(SPAN / 2 - 3.5, 2.2, T("Arriostramiento Ø20", "Ø20 bracing"), 0.35),
          dim((-0.3, -0.3), (SPAN + 0.3, -0.3), (0, -2.0)), dim((SPAN + 0.3, -0.3), (SPAN + 0.3, LEN + 0.3), (SPAN + 2.2, 0))]
    return plan([layer("Cubierta", 7), layer("Cumbrera", 1), layer("Correas", 8), layer("Lucernarios", 4), layer("Canalones", 5), layer("Bajantes", 5),
                 layer("Arriostramiento", 6), layer("Cotas", 5), layer("Textos", 7)], e, T("Planta de cubierta", "Roof plan"))

def plan_elevations():
    e = []
    # el alzado principal (el hastial, con la puerta seccional)
    e.append(pline([(0, 0), (SPAN, 0), (SPAN, HC), (SPAN / 2, HR), (0, HC)], "Alzado"))
    e.append(line((-2, 0), (SPAN + 2, 0), "Terreno"))
    e.append(pline(rect(12.5 - DOOR_W / 2, 0, 12.5 + DOOR_W / 2, DOOR_H), "Carpintería"))
    for k in range(1, 8): e.append(line((12.5 - DOOR_W / 2, k * DOOR_H / 8), (12.5 + DOOR_W / 2, k * DOOR_H / 8), "Carpintería"))
    e.append(pline(rect(5.5, 0, 6.5, 2.1), "Carpintería"))
    for k in range(1, 9): e.append(line((0, k * 0.9), (SPAN, k * 0.9) if k * 0.9 < HC else (SPAN, HC), "Panel")) if k * 0.9 < HC else None
    for x in POSTS: e.append(line((x, 0), (x, top(x)), "Ejes"))
    e += [dim((SPAN, 0), (SPAN, HC), (SPAN + 1.5, 0)), dim((SPAN, 0), (SPAN / 2, HR), (SPAN + 3.0, 0)),
          text(0, -1.4, T("ALZADO PRINCIPAL", "FRONT ELEVATION"), 0.6), text(10.2, 5.4, T("Puerta seccional", "Sectional door"), 0.35)]
    # el alzado lateral (las ventanas y el panel)
    ox = SPAN + 8
    e.append(pline(rect(ox, 0, ox + LEN, HC), "Alzado"))
    e.append(line((ox - 2, 0), (ox + LEN + 2, 0), "Terreno"))
    e.append(line((ox, HC + 0.15), (ox + LEN, HC + 0.15), "Alzado"))
    for y in BAYS_MID: e.append(pline(rect(ox + y - WIN_W / 2, WIN_SILL, ox + y + WIN_W / 2, WIN_SILL + WIN_H), "Carpintería"))
    e.append(pline(rect(ox + 2.5, 0, ox + 3.5, 2.1), "Carpintería"))
    for y in YS: e.append(line((ox + y, 0), (ox + y, HC), "Ejes"))
    for k in range(1, 9):
        if k * 0.9 < HC: e.append(line((ox, k * 0.9), (ox + LEN, k * 0.9), "Panel"))
    e += [dim((ox, 0), (ox + LEN, 0), (ox, -2.4)), text(ox, -1.4, T("ALZADO LATERAL", "SIDE ELEVATION"), 0.6),
          text(ox + 0.5, HC + 0.6, T("Panel sándwich de fachada 40 mm, bandas de 1 m", "40 mm wall sandwich panel, 1 m bands"), 0.35)]
    return plan([layer("Alzado", 7), layer("Terreno", 8), layer("Carpintería", 4), layer("Panel", 9), layer("Ejes", 8), layer("Cotas", 5), layer("Textos", 7)],
                [x for x in e if x], T("Alzados", "Elevations"))

# ---- el pórtico tipo: las barras (capas EST <sección>), sus cotas y sus textos
XN = [k * DX for k in range(NPAN + 1)]
INNER = XN[1:-1]
def portal_entities():
    e = []
    for x in (0.0, SPAN): e.append(line((x, 0), (x, HC), "EST " + S_COL))
    e.append(pline([(0, HC), (SPAN / 2, HR), (SPAN, HC)], "EST " + S_TOP, closed=False))
    e.append(line((0, HE), (SPAN, HE), "EST " + S_BOT))
    for x in INNER: e.append(line((x, HE), (x, top(x)), "EST " + S_VER))
    for k in range(NPAN):   # Pratt: las diagonales bajan hacia el centro (traccionadas con la carga hacia abajo)
        a, b = XN[k], XN[k + 1]
        e.append(line((a, top(a)), (b, HE), "EST " + S_DIA) if b <= SPAN / 2 else line((a, HE), (b, top(b)), "EST " + S_DIA))
    return e
HINGES = [(x, HE) for x in INNER] + [(x, top(x)) for x in INNER]
SUPPORTS = [{"at": [0, 0], "type": "fixed"}, {"at": [SPAN, 0], "type": "fixed"}]

def plan_portal():
    e = portal_entities()
    e += [dim((0, 0), (SPAN, 0), (0, -1.6)), dim((0, 0), (0, HE), (-1.6, 0)), dim((0, HE), (0, HC), (-1.6, 0)), dim((SPAN / 2, HE), (SPAN / 2, HR), (SPAN / 2 + 1.0, 0))]
    for k in range(NPAN): e.append(dim((XN[k], HE), (XN[k + 1], HE), (0, HE - 0.9)))
    e += [text(0, HR + 2.0, T("PÓRTICO TIPO · CERCHA PRATT", "TYPICAL FRAME · PRATT TRUSS"), 0.6),
          text(0, HR + 1.2, T(f"Pórticos cada {num(BAY)} m (ejes 1 a 7) · pendiente {num(SLOPE * 100, 0)} % · acero S275", f"Frames every {num(BAY)} m (axes 1 to 7) · {num(SLOPE * 100, 0)} % slope · S275 steel"), 0.35),
          text(SPAN / 2 - 4.5, HR + 0.35, T(f"Cordón superior {S_TOP}", f"Top chord {S_TOP}"), 0.3),
          text(SPAN / 2 - 4.0, HE - 2.2, T(f"Cordón inferior {S_BOT}", f"Bottom chord {S_BOT}"), 0.3),
          text(3.0, HE + 1.6, T(f"Diagonales {S_DIA}", f"Diagonals {S_DIA}"), 0.3), text(13.2, HE + 1.6, T(f"Montantes {S_VER}", f"Verticals {S_VER}"), 0.3),
          text(0.4, 3.0, T(f"Pilar {S_COL}", f"Column {S_COL}"), 0.3, rot=90), text(SPAN + 0.4, 3.0, T(f"Pilar {S_COL}", f"Column {S_COL}"), 0.3, rot=90),
          text(-1.0, -0.9, T("Empotrado", "Fixed base"), 0.3), text(SPAN - 1.0, -0.9, T("Empotrado", "Fixed base"), 0.3),
          text(0, -3.0, T("Nudos de la cercha articulados; cordones unidos a los pilares. Capas EST: la app calcula estas barras.",
                          "Truss joints pinned; chords connected to the columns. EST layers: the app analyses these bars."), 0.3)]
    return plan([layer("EST " + S_COL, 4), layer("EST " + S_TOP, 5), layer("EST " + S_BOT, 5), layer("EST " + S_DIA, 1), layer("EST " + S_VER, 3),
                 layer("Cotas", 5), layer("Textos", 7)], e, T("Pórtico tipo", "Typical frame"))

Z1, Z1H, Z2, Z2H, VA = 1.8, 0.7, 1.2, 0.6, 0.4
COLS = [(x, y) for x in (0.0, SPAN) for y in YS]
GPOSTS = [(x, y) for y in (0.0, LEN) for x in POSTS]
def plan_foundations():
    e = []
    axes(e)
    for x, y in COLS:
        e.append(pline(box(x, y, Z1, Z1), "Zapatas", hz=Z1H, z=-0.8, mat="concrete", g="Z1"))
        e.append(pline(box(x, y, 0.45, 0.45), "Placas", g=T("Placa de anclaje 450×450×22", "450×450×22 base plate")))
    for x, y in GPOSTS:
        e.append(pline(box(x, y, Z2, Z2), "Zapatas", hz=Z2H, z=-0.7, mat="concrete", g="Z2"))
        e.append(pline(box(x, y, 0.3, 0.35), "Placas", g=T("Placa de anclaje 300×350×15", "300×350×15 base plate")))
    # las vigas de atado: por los lados largos (entre zapatas Z1) y por los hastiales (Z1–Z2–Z2–Z2–Z1)
    for x in (0.0, SPAN):
        for i in range(NP - 1):
            e.append(pline(rect(x - VA / 2, YS[i] + Z1 / 2, x + VA / 2, YS[i + 1] - Z1 / 2), "Vigas de atado", hz=VA, z=-0.5, mat="concrete", g="VA 40×40"))
    for y in (0.0, LEN):
        xs = [(0.0, Z1)] + [(x, Z2) for x in POSTS] + [(SPAN, Z1)]
        for (xa, wa), (xb, wb) in zip(xs, xs[1:]):
            e.append(pline(rect(xa + wa / 2, y - VA / 2, xb - wb / 2, y + VA / 2), "Vigas de atado", hz=VA, z=-0.5, mat="concrete", g="VA 40×40"))
    # la red de pluviales: de las bajantes a dos colectores y a la acometida
    for x, xc in ((-0.3, -1.5), (SPAN + 0.3, SPAN + 1.5)):
        for _, y in [d for d in DOWNPIPES if d[0] == x]:
            e.append(line((x, y), (xc, y), "Saneamiento"))
        e.append(line((xc, LEN), (xc, -3.0), "Saneamiento"))
    e.append(line((-1.5, -3.0), (SPAN + 1.5, -3.0), "Saneamiento"))
    e.append(circle(SPAN + 1.5, -3.0, 0.3, "Saneamiento"))
    e += [text(1.3, 1.4, f"Z1 {num(Z1)} × {num(Z1)} × {num(Z1H)}", 0.35), text(5.7, 1.0, f"Z2 {num(Z2)} × {num(Z2)} × {num(Z2H)}", 0.35),
          text(0.5, 9.0, T("VA 40 × 40", "TB 40 × 40"), 0.35, rot=90),
          text(SPAN + 2.0, -2.6, T("Acometida de pluviales", "Storm drain connection"), 0.35),
          text(2.0, LEN / 2, T("Hormigón HA-25 sobre 10 cm de limpieza · terreno de 200 kPa", "C25 concrete on 10 cm blinding · 200 kPa bearing capacity"), 0.4),
          dim((0, 0), (SPAN, 0), (0, -5.2))]
    return plan([layer("Ejes", 8), layer("Zapatas", 7), layer("Vigas de atado", 8), layer("Placas", 1), layer("Saneamiento", 4), layer("Cotas", 5), layer("Textos", 7)],
                e, T("Cimentación", "Foundations"))

def plan_model():
    e = [wall(FACADE, 0.08, HC, FACADE_OPS, closed=True, layer_="Fachada", mat="metal", g=T("Panel sándwich de fachada", "Wall sandwich panel")),
         pline(ROOF, "Cubierta", hz=0.12, z=HC - 0.12, mat="metal", g=T("Panel sándwich de cubierta", "Roof sandwich panel"), pt=-PITCH_DEG),
         pline(rect(-12, -18, SPAN + 12, LEN + 12), "Terreno", hz=0.02, z=-0.01, mat="grass", g=T("Parcela", "Plot")),
         pline(rect(-6, -16, SPAN + 6, -0.25), "Terreno", hz=0.03, z=-0.01, mat="concrete", g=T("Patio de maniobras", "Yard"))]
    return plan([layer("Fachada", 7), layer("Cubierta", 5), layer("Terreno", 3)], e, T("Modelo 3D", "3D model"))

# ------------------------------------------------------------------ las cargas y las combinaciones (CTE DB-SE-AE)
G_ROOF = 0.40     # kN/m²: panel sándwich, correas y peso propio de la cercha
SNOW = 0.60       # kN/m²: nieve
WIND_Q = 0.70     # kN/m²: presión dinámica por la exposición (qb · ce)
CPE_W, CPE_L, CPE_R = 0.8, -0.4, -0.6   # barlovento, sotavento y succión en cubierta
g = G_ROOF * BAY
s = SNOW * BAY
w_win, w_lee, w_roof = WIND_Q * CPE_W * BAY, -WIND_Q * CPE_L * BAY, -WIND_Q * CPE_R * BAY   # kN/m: presión, succión hacia fuera y succión hacia arriba

def roof_load(q):
    """La carga vertical de la cubierta (kN/m; positiva hacia abajo), en los nudos del cordón superior:
    las correas apoyan en ellos (cada nudo, su ancho de 2,50 m; los de los extremos, la mitad)."""
    d = "down" if q >= 0 else "up"
    return [{"at": [x, round(top(x), 3)], "value": round(abs(q) * DX * (0.5 if x in (0.0, SPAN) else 1), 3), "dir": d} for x in XN]
def wind_cols(f):
    return [{"from": [0, 0], "to": [0, HC], "q": round(f * w_win, 3), "dir": "right"}, {"from": [SPAN, 0], "to": [SPAN, HC], "q": round(f * w_lee, 3), "dir": "right"}]

COMBOS = [   # id, nombre, fórmula, cargas
    ("elu3", T("ELU 3 · viento con succión", "ULS 3 · wind uplift"), "0,80 G + 1,50 V" if ES else "0.80 G + 1.50 W",
     roof_load(0.8 * g - 1.5 * w_roof), wind_cols(1.5)),
    ("elu2", T("ELU 2 · viento dominante", "ULS 2 · wind leading"), "1,35 G + 1,50 V + 0,75 N" if ES else "1.35 G + 1.50 W + 0.75 S",
     roof_load(1.35 * g + 0.75 * s - 1.5 * w_roof), wind_cols(1.5)),
    ("elu1", T("ELU 1 · nieve dominante", "ULS 1 · snow leading"), "1,35 G + 1,50 N" if ES else "1.35 G + 1.50 S",
     roof_load(1.35 * g + 1.5 * s), []),
    ("els", T("ELS · flecha", "SLS · deflection"), "G + N" if ES else "G + S", roof_load(g + s), []),
]

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.OF1", "labor", "Oficial 1ª de construcción", "Skilled builder", "h", 24.50)
res("MO.PEO", "labor", "Peón ordinario", "Laborer", "h", 19.80)
res("MO.MON", "labor", "Oficial montador de estructura metálica", "Steel erector", "h", 26.50)
res("MO.AYM", "labor", "Ayudante montador", "Erector's helper", "h", 22.00)
res("MO.ELE", "labor", "Oficial electricista", "Electrician", "h", 25.50)
res("MO.FON", "labor", "Oficial fontanero", "Plumber", "h", 25.50)
res("EQ.RET", "equipment", "Retroexcavadora mixta", "Backhoe loader", "h", 48.00)
res("EQ.CAM", "equipment", "Camión basculante 14 t", "14 t dump truck", "h", 42.00)
res("EQ.GRU", "equipment", "Grúa autopropulsada 40 t", "40 t mobile crane", "h", 95.00)
res("EQ.PLA", "equipment", "Plataforma elevadora de tijera 12 m", "12 m scissor lift", "h", 18.00)
res("EQ.VIB", "equipment", "Vibrador de aguja", "Poker vibrator", "h", 4.50)
res("EQ.FRA", "equipment", "Fratasadora mecánica", "Power trowel", "h", 9.50)
res("MT.HA25", "material", "Hormigón HA-25/B/20/IIa", "C25 ready-mix concrete", "m3", 92.00)
res("MT.HL15", "material", "Hormigón de limpieza HL-150", "Blinding concrete", "m3", 78.00)
res("MT.ACE", "material", "Acero corrugado B500S", "B500S rebar", "kg", 1.05)
res("MT.S275", "material", "Acero S275JR en perfiles, con imprimación", "S275JR steel sections, primed", "kg", 1.32)
res("MT.RED", "material", "Redondo de acero S275 con tensores", "S275 round bar with turnbuckles", "kg", 1.60)
res("MT.PLA", "material", "Placa de anclaje con pernos", "Base plate with anchor bolts", "ud", 68.00)
res("MT.GRA", "material", "Grava 40/80", "40/80 gravel", "m3", 22.00)
res("MT.FIB", "material", "Fibras de polipropileno", "Polypropylene fibres", "kg", 6.20)
res("MT.PSC", "material", "Panel sándwich de cubierta 40 mm", "40 mm roof sandwich panel", "m2", 27.50)
res("MT.PSF", "material", "Panel sándwich de fachada 40 mm", "40 mm wall sandwich panel", "m2", 29.00)
res("MT.POL", "material", "Placa de policarbonato celular 16 mm", "16 mm multiwall polycarbonate", "m2", 34.00)
res("MT.CAN", "material", "Canalón de chapa prelacada", "Pre-painted steel gutter", "m", 21.50)
res("MT.BAJ", "material", "Bajante de PVC Ø110", "Ø110 PVC downpipe", "m", 9.80)
res("MT.PSE", "material", "Puerta seccional industrial motorizada 4,5 × 5 m", "Motorised industrial sectional door 4.5 × 5 m", "ud", 4650.00)
res("MT.PPE", "material", "Puerta peatonal de acero con barra antipánico", "Steel pedestrian door with panic bar", "ud", 420.00)
res("MT.VEN", "material", "Ventana fija de aluminio con policarbonato 3 × 1 m", "Fixed aluminium window, polycarbonate, 3 × 1 m", "ud", 265.00)
res("MT.LUM", "material", "Luminaria LED industrial 150 W", "150 W industrial LED high-bay", "ud", 148.00)
res("MT.ELE", "material", "Cuadro, líneas y tomas de la nave", "Distribution board, circuits and sockets", "ud", 3400.00)
res("MT.PVC", "material", "Tubo de PVC Ø160 y arquetas", "Ø160 PVC pipe and pits", "m", 16.50)
res("MT.EXT", "material", "Extintor de polvo ABC 6 kg con señal", "6 kg ABC powder extinguisher with sign", "ud", 58.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [
    ("01", T("Movimiento de tierras", "Earthworks")),
    ("02", T("Cimentación", "Foundations")),
    ("03", T("Estructura metálica", "Steel structure")),
    ("04", T("Cubierta", "Roof")),
    ("05", T("Cerramientos", "Cladding")),
    ("06", T("Solera", "Ground slab")),
    ("07", T("Carpintería", "Doors and windows")),
    ("08", T("Instalaciones", "Building services")),
    ("09", T("Gestión de residuos y seguridad", "Waste and site safety")),
]
ITEMS = []
def item(code, ch, es, en, unit, bd, meas, preds=()):
    ITEMS.append(dict(code=code, ch=ch, name=T(es, en), unit=unit, bd=bd, meas=meas, preds=list(preds)))
def mp(plan, layer, measure, comment=None, factor=None):
    d = {"plan": plan, "layer": layer, "measure": measure}
    if comment: d["comment"] = comment
    if factor: d["factor"] = factor
    return d
def mn(comment, n=None, length=None, width=None, height=None):
    d = {"comment": comment}
    for k, v in (("n", n), ("length", length), ("width", width), ("height", height)):
        if v is not None: d[k] = v
    return d

P_GEN, P_ROOF, P_ELEV, P_PORTAL, P_FOUND = 0, 1, 2, 3, 4
item("01.001", "01", "Desbroce y limpieza del terreno", "Site clearing", "m2", [("MO.PEO", 0.015), ("EQ.RET", 0.012)],
     [mn(T("Huella de la nave y un margen de 3 m", "Shed footprint plus a 3 m margin"), 1, SPAN + 6, LEN + 6)])
item("01.002", "01", "Excavación de pozos y zanjas de cimentación", "Excavation of footing pits and trenches", "m3", [("MO.PEO", 0.2), ("EQ.RET", 0.1), ("EQ.CAM", 0.05)],
     [mp(P_FOUND, "Zapatas", "volume", T("Zapatas Z1 y Z2 (plano 05)", "Footings Z1 and Z2 (plan 05)")),
      mp(P_FOUND, "Vigas de atado", "volume", T("Vigas de atado (plano 05)", "Tie beams (plan 05)"))], ["01.001"])
item("02.001", "02", "Hormigón de limpieza HL-150, 10 cm", "Blinding concrete, 10 cm", "m2", [("MO.OF1", 0.05), ("MO.PEO", 0.05), ("MT.HL15", 0.105)],
     [mp(P_FOUND, "Zapatas", "area", T("Fondo de las zapatas (plano 05)", "Footing bottoms (plan 05)")),
      mp(P_FOUND, "Vigas de atado", "area", T("Fondo de las vigas de atado (plano 05)", "Tie beam bottoms (plan 05)"))], ["01.002"])
item("02.002", "02", "Zapata aislada de hormigón armado HA-25", "C25 reinforced pad footing", "m3",
     [("MO.OF1", 0.6), ("MO.PEO", 0.6), ("MT.HA25", 1.05), ("MT.ACE", 40), ("EQ.VIB", 0.3), ("%MA", 2)],
     [mp(P_FOUND, "Zapatas", "volume", T("Zapatas Z1 y Z2 (plano 05)", "Footings Z1 and Z2 (plan 05)"))], ["02.001"])
item("02.003", "02", "Viga de atado de hormigón armado HA-25, 40 × 40", "C25 reinforced tie beam, 40 × 40", "m3",
     [("MO.OF1", 0.9), ("MO.PEO", 0.9), ("MT.HA25", 1.05), ("MT.ACE", 85), ("EQ.VIB", 0.3), ("%MA", 2)],
     [mp(P_FOUND, "Vigas de atado", "volume", T("Vigas de atado (plano 05)", "Tie beams (plan 05)"))], ["02.002"])
item("02.004", "02", "Placa de anclaje de acero S275 con pernos", "S275 base plate with anchor bolts", "ud", [("MO.MON", 0.8), ("MT.PLA", 1)],
     [mp(P_FOUND, "Placas", "count", T("Pilares y pilares de hastial (plano 05)", "Columns and gable posts (plan 05)"))], ["02.001"])
steel = []
for sec, nm_es, nm_en in ((S_COL, "Pilares", "Columns"), (S_TOP, "Cordón superior", "Top chord"), (S_BOT, "Cordón inferior", "Bottom chord"),
                          (S_DIA, "Diagonales", "Diagonals"), (S_VER, "Montantes", "Verticals")):
    steel.append(mp(P_PORTAL, "EST " + sec, "length", T(f"{nm_es} {sec}: longitud × {num(KGM[sec])} kg/m × {NP} pórticos (plano 04)",
                                                         f"{nm_en} {sec}: length × {num(KGM[sec])} kg/m × {NP} frames (plan 04)"), round(KGM[sec] * NP, 3)))
item("03.001", "03", "Acero S275JR en pórticos (pilares HEB y cerchas de angulares), montado", "S275JR steel in frames (HEB columns and angle trusses), erected", "kg",
     [("MO.MON", 0.022), ("MO.AYM", 0.022), ("MT.S275", 1.05), ("EQ.GRU", 0.004), ("%MA", 2)], steel, ["02.003"])
item("03.002", "03", "Acero S275JR en pilares de hastial IPE 220", "S275JR steel in IPE 220 gable posts", "kg",
     [("MO.MON", 0.02), ("MO.AYM", 0.02), ("MT.S275", 1.05), ("EQ.GRU", 0.003)],
     [mn(T("6 pilares de hastial de 8,5 m × 26,2 kg/m", "6 gable posts of 8.5 m × 26.2 kg/m"), 6, 8.5, KG_POST)], ["03.001"])
item("03.003", "03", "Correas de cubierta IPE 140", "IPE 140 roof purlins", "kg", [("MO.MON", 0.015), ("MO.AYM", 0.015), ("MT.S275", 1.05), ("EQ.PLA", 0.004)],
     [mp(P_ROOF, "Correas", "length", T(f"Correas: longitud × {num(KG_PURLIN)} kg/m (plano 02)", f"Purlins: length × {num(KG_PURLIN)} kg/m (plan 02)"), KG_PURLIN)], ["03.001"])
item("03.004", "03", "Arriostramiento de cubierta con redondo Ø20 y tensores", "Ø20 round bar roof bracing with turnbuckles", "kg", [("MO.MON", 0.04), ("MT.RED", 1.05)],
     [mp(P_ROOF, "Arriostramiento", "length", T(f"Cruces de San Andrés: longitud × {num(KG_BRACE)} kg/m (plano 02)", f"Cross bracing: length × {num(KG_BRACE)} kg/m (plan 02)"), KG_BRACE)], ["03.003"])
item("04.001", "04", "Cubierta de panel sándwich de 40 mm", "40 mm sandwich panel roof", "m2", [("MO.MON", 0.18), ("MO.AYM", 0.18), ("MT.PSC", 1.05), ("EQ.PLA", 0.05)],
     [mp(P_ROOF, "Cubierta", "area", T("Faldones en verdadera magnitud (plano 02)", "Roof slopes, true area (plan 02)")),
      mp(P_ROOF, "Lucernarios", "area", T("A deducir: lucernarios (plano 02)", "Less: rooflights (plan 02)"), -1)], ["03.004"])
item("04.002", "04", "Lucernario de policarbonato celular 16 mm", "16 mm multiwall polycarbonate rooflight", "m2", [("MO.MON", 0.4), ("MT.POL", 1.1)],
     [mp(P_ROOF, "Lucernarios", "area", T("Lucernarios (plano 02)", "Rooflights (plan 02)"))], ["04.001"])
item("04.003", "04", "Canalón de chapa prelacada", "Pre-painted steel gutter", "m", [("MO.MON", 0.3), ("MT.CAN", 1.05)],
     [mp(P_ROOF, "Canalones", "length", T("Canalones (plano 02)", "Gutters (plan 02)"))], ["04.001"])
item("04.004", "04", "Bajante de PVC Ø110", "Ø110 PVC downpipe", "m", [("MO.FON", 0.25), ("MT.BAJ", 1.05)],
     [mp(P_ROOF, "Bajantes", "count", T("Bajantes (plano 02) × 8 m", "Downpipes (plan 02) × 8 m"), HC)], ["04.003"])
item("05.001", "05", "Cerramiento de panel sándwich de fachada de 40 mm", "40 mm wall sandwich panel cladding", "m2", [("MO.MON", 0.22), ("MO.AYM", 0.22), ("MT.PSF", 1.05), ("EQ.PLA", 0.06)],
     [mp(P_GEN, "Fachada", "side", T("Fachadas hasta 8 m, sin huecos (plano 01)", "Walls up to 8 m, less openings (plan 01)")),
      mn(T("Piñones de los dos hastiales", "Gable triangles, both ends"), 2, SPAN, (HR - HC) / 2)], ["04.001"])
item("06.001", "06", "Encachado de grava 40/80 de 20 cm", "20 cm 40/80 gravel sub-base", "m2", [("MO.PEO", 0.05), ("EQ.RET", 0.01), ("MT.GRA", 0.22)],
     [mp(P_GEN, "Solera", "area", T("Superficie de la nave (plano 01)", "Shed floor area (plan 01)"))], ["05.001"])
item("06.002", "06", "Solera de hormigón HA-25 de 20 cm con fibras, fratasada", "20 cm C25 fibre-reinforced slab, power-floated", "m2",
     [("MO.OF1", 0.12), ("MO.PEO", 0.12), ("MT.HA25", 0.21), ("MT.FIB", 0.9), ("EQ.FRA", 0.05), ("%MA", 2)],
     [mp(P_GEN, "Solera", "area", T("Superficie de la nave (plano 01)", "Shed floor area (plan 01)"))], ["06.001"])
item("06.003", "06", "Corte y sellado de juntas de retracción", "Sawn and sealed contraction joints", "m", [("MO.OF1", 0.06), ("MO.PEO", 0.06)],
     [mp(P_GEN, "Juntas", "length", T("Juntas de la solera (plano 01)", "Slab joints (plan 01)"))], ["06.002"])
item("07.001", "07", "Puerta seccional industrial motorizada de 4,5 × 5 m", "Motorised 4.5 × 5 m industrial sectional door", "ud", [("MO.MON", 12), ("MT.PSE", 1)],
     [mn(T("Fachada principal (plano 01)", "Front elevation (plan 01)"), 1)], ["05.001"])
item("07.002", "07", "Puerta peatonal de acero con barra antipánico", "Steel pedestrian door with panic bar", "ud", [("MO.MON", 2.5), ("MT.PPE", 1)],
     [mn(T("Entrada y salida de emergencia (plano 01)", "Entrance and emergency exit (plan 01)"), 2)], ["05.001"])
item("07.003", "07", "Ventana fija de aluminio con policarbonato de 3 × 1 m", "Fixed 3 × 1 m aluminium window with polycarbonate", "ud", [("MO.MON", 1.5), ("MT.VEN", 1)],
     [mp(P_GEN, "Fachada", "windows", T("Ventanas de las fachadas laterales (plano 01)", "Side wall windows (plan 01)"))], ["05.001"])
item("08.001", "08", "Luminaria LED industrial de 150 W a 7 m", "150 W LED high-bay light at 7 m", "ud", [("MO.ELE", 1.2), ("MT.LUM", 1), ("EQ.PLA", 0.5)],
     [mp(P_GEN, "Alumbrado", "count", T("Luminarias (plano 01)", "Lights (plan 01)"))], ["06.002"])
item("08.002", "08", "Instalación eléctrica de la nave: cuadro, líneas y tomas", "Shed electrical installation: board, circuits and sockets", "ud", [("MO.ELE", 56), ("MT.ELE", 1)],
     [mn(T("Toda la nave", "Whole shed"), 1)], ["05.001"])
item("08.003", "08", "Red de pluviales enterrada de PVC Ø160 con arquetas", "Buried Ø160 PVC storm drain with pits", "m", [("MO.FON", 0.3), ("MO.PEO", 0.3), ("EQ.RET", 0.03), ("MT.PVC", 1.05)],
     [mp(P_FOUND, "Saneamiento", "length", T("Red de pluviales (plano 05)", "Storm drainage (plan 05)"))], ["01.002"])
item("08.004", "08", "Extintor de polvo ABC de 6 kg con su señal", "6 kg ABC extinguisher with sign", "ud", [("MO.PEO", 0.25), ("MT.EXT", 1)],
     [mn(T("Junto a las puertas y en el centro de la nave", "By the doors and mid-shed"), 4)], ["07.002"])
item("09.001", "09", "Gestión de residuos de construcción", "Construction waste management", "ud", [("MO.PEO", 16), ("EQ.CAM", 6)], [mn(T("Toda la obra", "Whole works"), 1)], ["01.001"])
item("09.002", "09", "Seguridad y salud en la obra", "Site health and safety", "ud", [("MO.OF1", 24), ("MO.PEO", 24)], [mn(T("Toda la obra", "Whole works"), 1)], ["01.001"])

# ------------------------------------------------------------------ el guion
def call(method, path, body=None, save=None, allow_fail=False):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    if save: c["save"] = save
    if allow_fail: c["allow_fail"] = True
    return c

D = {k: os.path.join(OUT, v) for k, v in {"planos": T("01-planos", "01-plans"), "render": "02-render", "pres": T("03-presupuesto", "03-budget"),
                                         "prog": T("04-programacion", "04-schedule"), "docs": T("05-documentos", "05-documents"), "data": T("datos", "data")}.items()}
for d_ in D.values(): os.makedirs(d_, exist_ok=True)
B30 = os.path.join(OUT, T("Nave industrial.b30", "Industrial shed.b30"))

SHEETS = [
    T("01 Planta general", "01 General plan"), T("02 Planta de cubierta", "02 Roof plan"), T("03 Alzados", "03 Elevations"),
    T("04 Pórtico tipo: cercha Pratt", "04 Typical frame: Pratt truss"), T("05 Cimentación y pluviales", "05 Foundations and storm drainage"),
    T("06 Cargas del pórtico (ELU 1)", "06 Frame loads (ULS 1)"), T("07 Axiles (ELU 1)", "07 Axial forces (ULS 1)"),
    T("08 Cortantes (ELU 1)", "08 Shear forces (ULS 1)"), T("09 Flectores (ELU 1)", "09 Bending moments (ULS 1)"),
    T("10 Deformada y reacciones (ELS)", "10 Deflected shape and reactions (SLS)"),
]
calls = [call("POST", "/api/v1/projects", {"new": NAME})]
for i, fn in enumerate([plan_general, plan_roof, plan_elevations, plan_portal, plan_foundations]):
    calls.append(call("POST", f"/api/v1/plans/{i}/draw", {"name": SHEETS[i], "json": fn()}))
# el cálculo del pórtico tipo: cada combinación, sus resultados y, de la nieve, los diagramas en láminas
by_id = {c[0]: c for c in COMBOS}
def set_loads(cid):
    return call("PUT", f"/api/v1/plans/{P_PORTAL}/structure", {"e_gpa": 210, "supports": SUPPORTS, "hinges": [list(h) for h in HINGES], "point_loads": by_id[cid][3], "line_loads": by_id[cid][4]})
for cid in ("elu3", "elu2", "elu1"):
    calls.append(set_loads(cid))
    calls.append(call("GET", f"/api/v1/plans/{P_PORTAL}/structure", save=os.path.join(D["data"], f"structure-{cid}.json")))
    calls.append(call("GET", f"/api/v1/plans/{P_PORTAL}/analyze", save=os.path.join(D["data"], f"calc-{cid}.json")))
for k, what in ((5, ["model"]), (6, ["N"]), (7, ["V"]), (8, ["M"])):
    calls.append(call("POST", f"/api/v1/plans/{P_PORTAL}/analyze", {"draw": what, "into": "new", "name": SHEETS[k]}))
calls.append(set_loads("els"))
calls.append(call("GET", f"/api/v1/plans/{P_PORTAL}/analyze", save=os.path.join(D["data"], "calc-els.json")))
calls.append(call("POST", f"/api/v1/plans/{P_PORTAL}/analyze", {"draw": ["D", "R"], "into": "new", "name": SHEETS[9]}))
calls.append(set_loads("elu1"))   # el pórtico de la obra se queda con la combinación de la nieve
# los títulos y las leyendas de las láminas del cálculo
def legend(k, lines):
    ents = [text(0, -2.2 - 0.7 * j, s_, 0.5 if j == 0 else 0.35) for j, s_ in enumerate(lines)]
    return call("POST", f"/api/v1/plans/{k}/draw", {"json": plan([layer("Textos", 7)], ents)})
f1 = by_id["elu1"][2]
calls.append(legend(5, [T(f"Cargas de la combinación ELU 1: {f1}", f"Loads of combination ULS 1: {f1}"),
                        T(f"G = {num(G_ROOF)} kN/m² · N = {num(SNOW)} kN/m² · pórticos cada {num(BAY)} m: {num((1.35 * g + 1.5 * s) * DX)} kN por nudo (correas cada {num(DX)} m) en los nudos del cordón superior",
                          f"G = {num(G_ROOF)} kN/m² · S = {num(SNOW)} kN/m² · frames every {num(BAY)} m: {num(1.35 * g + 1.5 * s)} kN/m on the top chord"),
                        T("Pilares empotrados en la base; nudos de la cercha articulados.", "Columns fixed at the base; truss joints pinned.")]))
calls.append(legend(6, [T(f"Axiles en kN · ELU 1: {f1}", f"Axial forces in kN · ULS 1: {f1}"),
                        T("En rojo, tracción (+); en azul, compresión (−).", "Red: tension (+); blue: compression (−).")]))
calls.append(legend(7, [T(f"Cortantes en kN · ELU 1: {f1}", f"Shear forces in kN · ULS 1: {f1}")]))
calls.append(legend(8, [T(f"Flectores en kN·m · ELU 1: {f1}", f"Bending moments in kN·m · ULS 1: {f1}"),
                        T("Dibujados del lado traccionado de la barra.", "Drawn on the tension side of the bar.")]))
calls.append(legend(9, [T(f"Deformada (exagerada) y reacciones en kN y kN·m · ELS: {by_id['els'][2]}", f"Deflected shape (exaggerated) and reactions in kN and kN·m · SLS: {by_id['els'][2]}"),
                        T(f"Flecha admisible de la cercha: L/300 = {num(SPAN * 1000 / 300, 1)} mm.", f"Allowable truss deflection: L/300 = {num(SPAN * 1000 / 300, 1)} mm.")]))
calls.append(call("POST", "/api/v1/plans/10/draw", {"name": T("Modelo 3D", "3D model"), "json": plan_model()}))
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
calls.append(call("PATCH", "/api/v1/schedule", {"start": "2027-04-05", "week": "1111100", "hours_per_day": 8, "crew": 2}))
SCHED = {   # días laborables y vínculos: la estructura espera al hormigón; la cubierta, a la estructura
    "01.001": (2, []), "01.002": (4, [("01.001", "FS", 0)]),
    "02.001": (2, [("01.002", "SS", 2)]), "02.002": (5, [("02.001", "SS", 1)]), "02.004": (2, [("02.002", "SS", 2)]),
    "02.003": (4, [("02.002", "FS", 0)]), "08.003": (4, [("02.003", "SS", 1)]),
    "03.001": (10, [("02.003", "FS", 7)]), "03.002": (2, [("03.001", "FS", 0)]), "03.003": (4, [("03.001", "SS", 6)]), "03.004": (2, [("03.003", "FS", 0)]),
    "04.001": (8, [("03.004", "FS", 0)]), "04.002": (2, [("04.001", "SS", 4)]), "04.003": (3, [("04.001", "FS", 0)]), "04.004": (2, [("04.003", "FS", 0)]),
    "05.001": (10, [("04.001", "SS", 3)]),
    "06.001": (3, [("05.001", "SS", 4)]), "06.002": (5, [("06.001", "FS", 0)]), "06.003": (2, [("06.002", "FS", 3)]),
    "07.001": (2, [("05.001", "FS", 0)]), "07.002": (1, [("05.001", "FS", 0)]), "07.003": (2, [("05.001", "SS", 5)]),
    "08.001": (4, [("06.003", "FS", 0)]), "08.002": (8, [("05.001", "SS", 5)]), "08.004": (1, [("08.001", "FS", 0)]),
    "09.001": (0, []), "09.002": (0, []),
}
for it in ITEMS:
    d, ps = SCHED.get(it["code"], (None, [(p, "FS", 0) for p in it["preds"]]))
    body = {"predecessors": [{"code": p, "type": t, "lag": l} for p, t, l in ps]}
    if d: body.update({"duration": d})
    calls.append(call("PATCH", f"/api/v1/schedule/{it['code']}", body))
calls.append(call("POST", "/api/v1/save", {"path": B30}))
calls.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule-pre.json")))
json.dump({"calls": calls}, open(os.path.join(OUT, "build.json"), "w"), ensure_ascii=False, indent=1)

# segunda parte del guion: la gestión de residuos y la seguridad duran toda la obra (se sabe al programar el resto)
def build2():
    pre = json.load(open(os.path.join(D["data"], "schedule-pre.json")))
    days = pre["working_days"]
    c2 = [call("POST", "/api/v1/projects", {"path": B30})]
    for code in ("09.001", "09.002"):
        c2.append(call("PATCH", f"/api/v1/schedule/{code}", {"duration": days, "predecessors": [{"code": "01.001", "type": "SS", "lag": 0}]}))
    c2.append(call("POST", "/api/v1/save", {"path": B30}))
    c2.append(call("POST", "/api/v1/export", {"format": "plans-pdf", "plans": list(range(10)), "path": os.path.join(D["planos"], T("Planos", "Plans") + ".pdf")}))
    for i, name in enumerate(SHEETS):
        c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": i, "dpi": 120, "number": f"{i + 1:02d}/10", "path": os.path.join(D["planos"], "png", f"{i + 1:02d}.png")}))
        c2.append(call("POST", "/api/v1/export", {"format": "dxf", "plan": i, "path": os.path.join(D["planos"], "dxf", name + ".dxf")}))
    pres = T("Presupuesto", "Budget")
    for fmt_, ext in [("pdf", "pdf"), ("report-xlsx", "xlsx"), ("bc3", "bc3"), ("docx", "docx"), ("pptx", "pptx"), ("apu-pdf", "pdf")]:
        nm = pres + (T(" (análisis de precios)", " (unit price analysis)") if fmt_ == "apu-pdf" else T(" (informe)", " (report)") if fmt_ == "report-xlsx" else "")
        c2.append(call("POST", "/api/v1/export", {"format": fmt_, "path": os.path.join(D["pres"], nm + "." + ext)}))
    c2.append(call("POST", "/api/v1/export", {"format": "xlsx", "path": os.path.join(D["pres"], pres + " (BIM30 Excel).xlsx")}))
    c2.append(call("POST", "/api/v1/export", {"format": "schedule-xml", "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xml")}))
    for it in ITEMS:   # el presupuesto enlazado con los planos
        linked = sorted({m["plan"] for m in it["meas"] if "plan" in m})
        if not linked: continue
        c2.append(call("GET", f"/api/v1/items/{it['code']}", save=os.path.join(D["data"], "items", it["code"] + ".json")))
        for p in linked:
            c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": p, "item": it["code"], "dpi": 80, "number": f"{p + 1:02d}/10",
                                                      "path": os.path.join(D["data"], "items", f"{it['code']}-{p + 1:02d}.png")}))
    c2.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule.json")))
    c2.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree.json")))
    c2.append(call("POST", "/api/v1/render", {"plan": 10, "yaw": -128, "pitch": 16, "zoom": 2.4,
                                              "snapshot": os.path.join(D["render"], T("Vista 3D del modelo", "3D model view") + ".png")}))
    c2.append(call("GET", "/api/v1/project", save=os.path.join(D["data"], "project.json")))
    c2.append(call("GET", "/api/v1/plans", save=os.path.join(D["data"], "plans.json")))
    return c2

meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D, "plans": SHEETS, "script": "nave_industrial.py",
        "about": T("Nave industrial diáfana de 20 × 36 m con pórticos de cerchas Pratt, diseñada para este ejemplo: los planos,\nel cálculo de la estructura, el presupuesto y la programación son propios.",
                   "Open-plan 20 × 36 m industrial shed with Pratt truss frames, designed for this example: the drawings,\nthe structural analysis, the budget and the schedule are our own."),
        "plans_text": T("diez láminas A3 (las cinco últimas, el cálculo): PDF de todas, cada una en PNG y en DXF", "ten A3 sheets (the last five, the analysis): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria descriptiva y de cálculo (Word) y el cálculo barra a barra (Excel)", "the project description and calculations (Word) and the member-by-member analysis (Excel)"),
        "built": {"ground": SPAN * LEN},
        "areas": [[T("Nave diáfana", "Open-plan shed"), round(SPAN * LEN, 2)], [T("Cubierta (en verdadera magnitud)", "Roof (true area)"), round((SPAN + 0.6) * (LEN + 0.6) / math.cos(math.atan(SLOPE)), 2)],
                  [T("Fachadas (hasta 8 m)", "Walls (up to 8 m)"), round(2 * (SPAN + LEN + 4 * CL) * HC, 2)]]}
json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)

if len(sys.argv) > 3 and sys.argv[3] == "build2":
    json.dump({"calls": build2()}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build2")
elif len(sys.argv) <= 3:
    print("ok", len(calls), "llamadas;", OUT)


# ------------------------------------------------------------------ segunda pasada: la memoria (con el cálculo) y los cuadros
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"
def pct(v): return num(100 * v, 0) + " %"

def calc_data():
    dd = D["data"]
    calc = {c[0]: json.load(open(os.path.join(dd, f"calc-{c[0]}.json"))) for c in COMBOS}
    groups = {}   # por sección: el aprovechamiento máximo de las tres combinaciones ELU y cuál manda
    names = {S_COL: T("Pilares", "Columns"), S_TOP: T("Cordón superior", "Top chord"), S_BOT: T("Cordón inferior", "Bottom chord"),
             S_DIA: T("Diagonales", "Diagonals"), S_VER: T("Montantes", "Verticals")}
    for cid in ("elu1", "elu2", "elu3"):
        for m in calc[cid]["members"]:
            g = groups.setdefault(m["section"], {"name": names.get(m["section"], m["section"]), "section": m["section"], "ratio": 0, "combo": "", "n_max": 0, "n_min": 0, "m_max": 0})
            g["n_max"] = max(g["n_max"], m["n_max"]); g["n_min"] = min(g["n_min"], m["n_min"]); g["m_max"] = max(g["m_max"], m["m_max"])
            if m.get("steel_ratio", 0) > g["ratio"]: g["ratio"], g["combo"] = m["steel_ratio"], cid
    order = [S_COL, S_TOP, S_BOT, S_DIA, S_VER]
    return calc, [groups[k] for k in order if k in groups]

if len(sys.argv) > 3 and sys.argv[3] == "docs":
    dd = D["data"]
    sch = json.load(open(os.path.join(dd, "schedule.json")))
    tree = json.load(open(os.path.join(dd, "tree.json")))
    prj = json.load(open(os.path.join(dd, "project.json")))
    calc, groups = calc_data()
    pem = tree["amount"]
    area_ = SPAN * LEN
    weeks = round(sch["working_days"] / 5)
    cn = {c[0]: c for c in COMBOS}
    els = calc["els"]["summary"]
    lim = SPAN * 1000 / 300
    reac = calc["els"]["reactions"]
    ry = max(abs(r["ry"]) for r in reac)
    w_foot = Z1 * Z1 * Z1H * 25
    sigma = (ry + w_foot) / (Z1 * Z1)
    md = [f"# {T('Memoria descriptiva y de cálculo', 'Project description and structural calculations')}", "", f"## {NAME}", "",
          T("Obra de ejemplo de BIM30. Toda la obra (planos, cálculo de la estructura, presupuesto, programación y estos documentos) se ha hecho con la propia app, por su API.",
            "BIM30 sample project. The whole project (drawings, structural analysis, budget, schedule and these documents) was made with the app itself, through its API."), "",
          f"## 1. {T('Objeto', 'Purpose')}", "",
          T(f"Nave industrial diáfana de {num(SPAN, 0)} × {num(LEN, 0)} m ({num(area_)} m²) para almacén o taller, con estructura de acero de pórticos con cerchas Pratt, "
            "cerramiento y cubierta de panel sándwich y solera de hormigón. Esta memoria describe la obra, justifica la estructura y resume su presupuesto y su plazo.",
            f"Open-plan {num(SPAN, 0)} × {num(LEN, 0)} m industrial shed ({num(area_)} m²) for storage or a workshop, with a steel structure of frames with Pratt trusses, "
            "sandwich panel walls and roof and a concrete ground slab. This report describes the works, justifies the structure and summarises its budget and schedule."), "",
          f"## 2. {T('Descripción', 'Description')}", "",
          f"- {T('Pórticos', 'Frames')}: {NP} {T('pórticos cada', 'frames every')} {num(BAY)} m; {T('pilares', 'columns')} {S_COL} {T('empotrados en la base, de', 'fixed at the base,')} {num(HC)} m; "
          + T(f"cercha Pratt de {num(SPAN)} m de luz, {num(DE)} m de canto en el apoyo y {num(HR - HE)} m en la cumbrera, con paños de {num(DX)} m.",
              f"Pratt truss spanning {num(SPAN)} m, {num(DE)} m deep at the support and {num(HR - HE)} m at the ridge, with {num(DX)} m panels."),
          f"- {T('Cubierta', 'Roof')}: " + T(f"a dos aguas con el {num(SLOPE * 100, 0)} % de pendiente, panel sándwich de 40 mm sobre correas IPE 140 en los nudos, 12 lucernarios de policarbonato y canalones a los lados largos.",
                                             f"gabled, {num(SLOPE * 100, 0)} % slope, 40 mm sandwich panel on IPE 140 purlins at the nodes, 12 polycarbonate rooflights and gutters along the long sides."),
          f"- {T('Fachadas', 'Walls')}: " + T(f"panel sándwich de 40 mm hasta {num(HC)} m; puerta seccional de {num(DOOR_W)} × {num(DOOR_H)} m, dos puertas peatonales y {N_WIN} ventanas fijas.",
                                              f"40 mm sandwich panel up to {num(HC)} m; a {num(DOOR_W)} × {num(DOOR_H)} m sectional door, two pedestrian doors and {N_WIN} fixed windows."),
          f"- {T('Cimentación', 'Foundations')}: " + T(f"zapatas aisladas Z1 de {num(Z1)} × {num(Z1)} × {num(Z1H)} m bajo los pilares y Z2 bajo los pilares de hastial, unidas con vigas de atado de 40 × 40.",
                                                      f"Z1 pad footings {num(Z1)} × {num(Z1)} × {num(Z1H)} m under the columns and Z2 under the gable posts, joined by 40 × 40 tie beams."),
          f"- {T('Solera', 'Slab')}: " + T("hormigón HA-25 de 20 cm con fibras sobre encachado de grava, fratasada, con juntas cada 5 × 6 m.", "20 cm fibre-reinforced C25 concrete on a gravel sub-base, power-floated, joints every 5 × 6 m."), "",
          f"## 3. {T('Cálculo de la estructura', 'Structural analysis')}", "",
          T("El pórtico tipo (plano 04) se ha calculado con la pestaña Estructura de la app: un cálculo elástico de primer orden en el plano, por el método de la rigidez, "
            "con los pilares empotrados, los nudos de la cercha articulados y los cordones unidos a los pilares. Las barras de acero se comprueban a tracción, a pandeo "
            "(curva b, con la longitud entre nudos) y a flexión (S275, γM0 = 1,05). Es un predimensionado: el proyecto de ejecución lo firma un técnico con su propio cálculo.",
            "The typical frame (plan 04) was analysed with the app's Structure tab: a first-order elastic plane analysis with the stiffness method, with the columns "
            "fixed at the base, the truss joints pinned and the chords connected to the columns. Steel bars are checked for tension, buckling (curve b, with the length "
            "between nodes) and bending (S275, γM0 = 1.05). It is a preliminary design: the construction design is signed by an engineer with their own calculations."), "",
          f"### 3.1 {T('Acciones', 'Actions')}", "",
          f"| {T('Acción', 'Action')} | kN/m² | {T('Por pórtico', 'Per frame')} |", "|---|---:|---|",
          f"| {T('Permanente G (panel, correas y cercha)', 'Permanent G (panel, purlins and truss)')} | {num(G_ROOF)} | {num(g)} kN/m · {num(g * DX)} kN {T('por nudo', 'per node')} |",
          f"| {T('Nieve N', 'Snow S')} | {num(SNOW)} | {num(s)} kN/m · {num(s * DX)} kN {T('por nudo', 'per node')} |",
          f"| {T('Viento V: presión dinámica', 'Wind W: peak pressure')} | {num(WIND_Q)} | — |",
          f"| {T('Viento: barlovento (cpe +0,8)', 'Wind: windward (cpe +0.8)')} | {num(WIND_Q * CPE_W)} | {num(w_win)} kN/m {T('en el pilar', 'on the column')} |",
          f"| {T('Viento: sotavento (cpe −0,4)', 'Wind: leeward (cpe −0.4)')} | {num(-WIND_Q * CPE_L)} | {num(w_lee)} kN/m {T('en el pilar', 'on the column')} |",
          f"| {T('Viento: succión en cubierta (cpe −0,6)', 'Wind: roof uplift (cpe −0.6)')} | {num(-WIND_Q * CPE_R)} | {num(w_roof)} kN/m {T('hacia arriba', 'upwards')} |", "",
          f"### 3.2 {T('Combinaciones y resultados', 'Combinations and results')}", "",
          f"| {T('Combinación', 'Combination')} | {T('Fórmula', 'Formula')} | {T('Tracción máx.', 'Max. tension')} | {T('Compresión máx.', 'Max. compression')} | {T('Cortante máx.', 'Max. shear')} | {T('Flector máx.', 'Max. moment')} | {T('Aprovechamiento', 'Utilisation')} |",
          "|---|---|---:|---:|---:|---:|---:|"]
    for cid in ("elu1", "elu2", "elu3", "els"):
        sm = calc[cid]["summary"]
        md.append(f"| {cn[cid][1]} | {cn[cid][2]} | {num(sm['n_max'], 1)} kN | {num(sm['n_min'], 1)} kN | {num(sm['v_max'], 1)} kN | {num(sm['m_max'], 1)} kN·m | {pct(sm.get('steel_ratio_max', 0))} |")
    md += ["", T(f"La estructura es {calc['elu1']['classification'].lower()}: {calc['elu1']['summary']['bars']} barras y {calc['elu1']['summary']['nodes']} nudos.",
                 f"The structure is {calc['elu1']['classification'].lower()}: {calc['elu1']['summary']['bars']} bars and {calc['elu1']['summary']['nodes']} nodes."), "",
           f"### 3.3 {T('Comprobación de las barras', 'Member checks')}", "",
           f"| {T('Barras', 'Members')} | {T('Sección', 'Section')} | {T('Tracción máx.', 'Max. tension')} | {T('Compresión máx.', 'Max. compression')} | {T('Aprovechamiento', 'Utilisation')} | {T('Manda', 'Governing')} |", "|---|---|---:|---:|---:|---|"]
    for gr in groups:
        md.append(f"| {gr['name']} | {gr['section']} | {num(gr['n_max'], 1)} kN | {num(gr['n_min'], 1)} kN | {pct(gr['ratio'])} | {cn[gr['combo']][1] if gr['combo'] else '—'} |")
    md += ["", T("Todas las barras cumplen (aprovechamiento por debajo del 100 %). Con viento y succión (ELU 3) el cordón inferior pasa a compresión: se arriostra con la cruz de San Andrés y las correas.",
                 "Every member passes (utilisation below 100 %). Under wind uplift (ULS 3) the bottom chord goes into compression: it is braced by the cross bracing and the purlins."), "",
           f"### 3.4 {T('Flecha', 'Deflection')}", "",
           T(f"Con {cn['els'][2]} (ELS), el desplazamiento máximo es de {num(els['deflection_max_mm'], 1)} mm, por debajo de L/300 = {num(lim, 1)} mm.",
             f"Under {cn['els'][2]} (SLS) the maximum displacement is {num(els['deflection_max_mm'], 1)} mm, below L/300 = {num(lim, 1)} mm."), "",
           f"### 3.5 {T('Reacciones y cimentación', 'Reactions and foundations')}", "",
           f"| {T('Combinación', 'Combination')} | {T('Apoyo', 'Support')} | Rx (kN) | Ry (kN) | M (kN·m) |", "|---|---|---:|---:|---:|"]
    for cid in ("elu1", "elu3", "els"):
        for k, r in enumerate(calc[cid]["reactions"]):
            md.append(f"| {cn[cid][1]} | {'AB'[k]} | {num(r['rx'], 1)} | {num(r['ry'], 1)} | {num(r.get('rm', 0), 1)} |")
    md += ["", T(f"Zapata Z1 con la carga de servicio: ({num(ry, 1)} kN + {num(w_foot, 1)} kN de su peso) / {num(Z1 * Z1)} m² = {num(sigma, 1)} kPa, por debajo de los 200 kPa admisibles del terreno.",
                 f"Footing Z1 under service load: ({num(ry, 1)} kN + {num(w_foot, 1)} kN self-weight) / {num(Z1 * Z1)} m² = {num(sigma, 1)} kPa, below the 200 kPa allowable bearing pressure."), "",
           T("Los diagramas de axiles, cortantes y flectores, la deformada y las reacciones están en los planos 06 a 10, dibujados por la app desde el cálculo.",
             "The axial, shear and bending diagrams, the deflected shape and the reactions are in plans 06 to 10, drawn by the app from the analysis."), "",
           f"## 4. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Presupuesto de ejecución material', 'Construction cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Presupuesto de contrata (con gastos generales y beneficio)', 'Contract price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T(f"Repercusión: {money(pem / area_)} por m² construido. Precios orientativos.", f"Cost per built m²: {money(pem / area_)}. Indicative prices."), "",
           f"## 5. {T('Plazo de ejecución', 'Construction schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables (unas {weeks} semanas). La estructura espera siete días al hormigón de la cimentación; la cubierta y las fachadas siguen al montaje.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days (about {weeks} weeks). The steelwork waits seven days for the foundation concrete; the roof and walls follow the erection."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 6. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D['planos'])}: {T('diez láminas A3 en PDF, PNG y DXF (las cinco últimas, el cálculo)', 'ten A3 sheets as PDF, PNG and DXF (the last five, the analysis)')}.",
           f"- {os.path.basename(D['render'])}: {T('la vista 3D del modelo', 'the 3D model view')}.",
           f"- {os.path.basename(D['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D['docs'])}: {T('esta memoria y el cálculo barra a barra en Excel', 'this report and the member-by-member analysis in Excel')}.",
           f"- {os.path.basename(B30)}: {T('la obra entera, que se abre con BIM30', 'the whole project, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md),
                                               "path": os.path.join(D["docs"], T("Memoria descriptiva y de cálculo", "Project description and calculations") + ".docx")})]
    rows = []
    for cid in ("elu1", "elu2", "elu3", "els"):
        for m in calc[cid]["members"]:
            rows.append([cn[cid][1], m["index"] + 1, m["section"], f"({num(m['from'][0])}; {num(m['from'][1])})", f"({num(m['to'][0])}; {num(m['to'][1])})",
                         round(m["length"], 3), round(m["n_max"], 2), round(m["n_min"], 2), round(m["v_max"], 2), round(m["m_max"], 2), round(m.get("steel_ratio", 0) * 100, 1)])
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T("Cálculo del pórtico tipo: esfuerzos y aprovechamiento de cada barra", "Typical frame analysis: forces and utilisation of every member"),
                                                   "sheet": T("Barras", "Members"),
                                                   "columns": [T("Combinación", "Combination"), T("Barra", "Member"), T("Sección", "Section"), T("Desde", "From"), T("Hasta", "To"), T("Longitud (m)", "Length (m)"),
                                                               T("Tracción (kN)", "Tension (kN)"), T("Compresión (kN)", "Compression (kN)"), T("Cortante (kN)", "Shear (kN)"), T("Flector (kN·m)", "Moment (kN·m)"), T("Aprovechamiento (%)", "Utilisation (%)")],
                                                   "rows": rows, "path": os.path.join(D["docs"], T("Cálculo de la estructura", "Structural analysis") + ".xlsx")}))
    srows = [[t["code"], ("" if t["level"] == 0 else "   ") + t["name"], t["duration"], fdate(t["start"]), fdate(t["finish"]),
              ", ".join(f"{p['code']} {p['type']}" + (f"+{p['lag']}" if p["lag"] else "") for p in (t.get("predecessors") or [])),
              T("Sí", "Yes") if t.get("critical") else ""] for t in sch["tasks"]]
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T(f"Programación: del {fdate(sch['start'])} al {fdate(sch['finish'])}, {sch['working_days']} días laborables",
                                                                 f"Schedule: {fdate(sch['start'])} to {fdate(sch['finish'])}, {sch['working_days']} working days"),
                                                   "sheet": T("Programación", "Schedule"),
                                                   "columns": [T("Código", "Code"), T("Actividad", "Activity"), T("Días", "Days"), T("Inicio", "Start"), T("Fin", "Finish"),
                                                               T("Predecesoras", "Predecessors"), T("Crítica", "Critical")], "rows": srows,
                                                   "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xlsx")}))
    json.dump({"calls": docs}, open(os.path.join(OUT, "docs.json"), "w"), ensure_ascii=False, indent=1)
    # lo que enseña la página del cálculo
    meta["analysis"] = {"combos": [{"id": c[0], "name": c[1], "formula": c[2], "summary": calc[c[0]]["summary"], "classification": calc[c[0]]["classification"]} for c in COMBOS],
                        "groups": groups, "deflection_limit_mm": round(lim, 1), "loads": {"g": G_ROOF, "s": SNOW, "w": WIND_Q, "bay": BAY},
                        "reactions": calc["elu1"]["reactions"], "sheets": [5, 6, 7, 8, 9]}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
