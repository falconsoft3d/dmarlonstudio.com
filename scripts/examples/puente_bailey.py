#!/usr/bin/env python3
"""Obra de ejemplo 4: un puente de paneles tipo Bailey de 30,48 m sobre un río.

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que hacen la obra entera con la propia
app: los planos (planta, alzado, sección, celosía de cálculo, estribos), el cálculo de la celosía de un
lado (las cargas del tablero y de un camión de 30 t en dos posiciones, y los axiles, cortantes y
flectores dibujados como láminas), el modelo 3D, el presupuesto medido desde los planos, la
programación, la memoria de cálculo y los cuadros en Excel.

    python3 scripts/examples/puente_bailey.py <carpeta de salida> <idioma es|en>
    python3 scripts/examples/puente_bailey.py <carpeta de salida> <idioma es|en> build2
    python3 scripts/examples/puente_bailey.py <carpeta de salida> <idioma es|en> docs
"""
import json, math, os, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "puente-bailey"
NAME = T("Puente de paneles tipo Bailey", "Bailey-type panel bridge")

# ------------------------------------------------------------------ la geometría (metros)
PL, PH = 3.048, 1.45          # el panel: 10 pies de largo y 1,45 m de alto
NB = 10                       # los paneles de cada celosía: 30,48 m de luz
L = NB * PL
HP = PL / 2                   # los nudos: cada 1,524 m (las traviesas)
NN = 2 * NB + 1
XN = [k * HP for k in range(NN)]
ST = 2                        # doble piso
HT = ST * PH                  # 2,90 m de canto
ROAD = 3.28                   # la calzada entre guardalados
YT = [ROAD / 2 + 0.31, ROAD / 2 + 0.76]   # las dos celosías de cada lado (ejes)
YS = [-y for y in YT[::-1]] + YT         # las cuatro celosías
DECK_Z = 0.55                 # la rodadura, sobre el cordón inferior
S_CH, S_MID, S_WEB = "8UPN100", "8UPN100", "2IPE120"   # un lado: dos celosías de dos pisos, con cordones de refuerzo arriba y abajo
KG_UPN, KG_IPE = 10.6, 10.4
KN_REIN = 90 * 9.81 / 1000   # un cordón de refuerzo: 90 kg

def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def pline(pts, l, closed=True, hz=0, z=0, mat=None, g=None, c=None):
    e = {"t": "polyline", "p": P(pts), "l": l}
    if closed: e["cl"] = True
    if hz: e["hz"] = hz
    if z: e["z"] = z
    if mat: e["mt"] = mat
    if g: e["g"] = g
    if c: e["c"] = c
    return e
def line(a, b, l, g=None, c=None):
    e = {"t": "line", "p": P([a, b]), "l": l}
    if g: e["g"] = g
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
def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
def box(cx, cy, w, d): return rect(cx - w / 2, cy - d / 2, cx + w / 2, cy + d / 2)
def plan(layers, ents, message=""): return {"message": message, "ops": layers + [{"op": "add", "entities": ents}]}
def num(v, d=2):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t

B_PANEL = T("Panel Bailey", "Bailey panel")
B_POST = T("Poste extremo", "End post")
B_REIN = T("Cordón de refuerzo", "Chord reinforcement")
B_TRANS = T("Traviesa", "Transom")
B_SWAY = T("Tirante de arriostramiento", "Sway brace")
B_FRAME = T("Bastidor de arriostramiento", "Bracing frame")
B_BEAR = T("Placa de asiento", "Base plate")
B_SIGN = T("Señal de limitación de masa", "Weight limit sign")

# el terreno: el río, de orilla a orilla, y los estribos a cada lado
BANK = [(-7, 0.35), (-0.9, 0.35), (2.5, 0.0), (8.0, -3.4), (11.0, -4.2), (19.5, -4.2), (22.5, -3.4), (27.8, 0.0), (L + 0.9, 0.35), (L + 7, 0.35)]
WATER = -2.5
RIVER_X = (8.0 + (WATER + 3.4) / 3.4 * (2.5 - 8.0) * -1, 0)  # no se usa: ver water_x
def water_x():
    out = []
    for (x0, z0), (x1, z1) in zip(BANK, BANK[1:]):
        if (z0 - WATER) * (z1 - WATER) < 0: out.append(x0 + (WATER - z0) / (z1 - z0) * (x1 - x0))
    return out
WX = water_x()

# ------------------------------------------------------------------ los planos
def plan_site():
    e = []
    xa, xb = WX
    # el río (de sur a norte) y sus taludes
    e.append(pline([(xa, -16), (xa - 0.6, -6), (xa + 0.3, 6), (xa - 0.4, 16), (xb + 0.5, 16), (xb - 0.2, 6), (xb + 0.6, -6), (xb, -16)], "Río", g=T("Cauce", "Riverbed")))
    for x0, x1 in ((2.5, xa), (xb, 27.8)):
        for yy in range(-15, 16, 2):
            e.append(line((x0, yy), (x0 + (x1 - x0) * (0.5 if yy % 4 else 1.0), yy), "Taludes"))
        e += [line((x0, -16), (x0, 16), "Taludes"), line((x1, -16), (x1, 16), "Taludes")]
    # los caminos y las rampas de acceso
    for x0, x1 in ((-18, -0.9), (L + 0.9, L + 18)):
        e += [line((x0, -2.5), (x1, -2.5), "Camino"), line((x0, 2.5), (x1, 2.5), "Camino")]
    e += [pline(rect(-15, -2.0, -0.9, 2.0), "Rampas", g=T("Rampa de acceso", "Approach ramp")),
          pline(rect(L + 0.9, -2.0, L + 15, 2.0), "Rampas", g=T("Rampa de acceso", "Approach ramp"))]
    for x0, x1 in ((-15, -0.9), (L + 0.9, L + 15)):
        e += [line((x0, -2.2), (x1, -2.2), "Barrera"), line((x0, 2.2), (x1, 2.2), "Barrera")]
    for x, yy in ((-13.5, -3.0), (L + 13.5, 3.0)):
        e += [circle(x, yy, 0.45, "Señales", g=B_SIGN), text(x - 0.32, yy - 0.15, "30 t", 0.3, "Señales")]
    # el puente: tablero, celosías, traviesas, largueros, tirantes y bastidores
    e.append(pline(rect(0, -ROAD / 2, L, ROAD / 2), "Tablero", g=T("Tablero de madera", "Timber deck")))
    for y in (-ROAD / 2, ROAD / 2): e.append(line((0, y), (L, y), "Guardalados"))
    for y in YS: e.append(line((0, y), (L, y), "Celosías"))
    for x in XN: e.append(line((x, YS[0] - 0.25), (x, YS[-1] + 0.25), "Traviesas", g=B_TRANS))
    for y in (-1.35, -0.8, -0.25, 0.25, 0.8, 1.35): e.append(line((0, y), (L, y), "Largueros"))
    for b in range(NB):
        x0 = b * PL
        e += [line((x0, -YT[0]), (x0 + PL, YT[0]), "Tirantes", g=B_SWAY), line((x0, YT[0]), (x0 + PL, -YT[0]), "Tirantes", g=B_SWAY)]
    for b in range(NB + 1):
        for sgn in (-1, 1):
            e.append(pline(rect(b * PL - 0.12, sgn * YT[0], b * PL + 0.12, sgn * YT[1]) if sgn > 0 else rect(b * PL - 0.12, -YT[1], b * PL + 0.12, -YT[0]),
                           "Bastidores", g=B_FRAME))
    for x in (0.0, L):
        for y in YS: e.append(pline(box(x, y, 0.45, 0.45), "Apoyos", g=B_BEAR))
    for x0 in (-1.6, L - 1.4):   # los estribos, en planta
        e.append(pline(rect(x0, -3.2, x0 + 3.0, 3.2), "Estribos"))
    e += [dim((0, YS[-1] + 0.6), (L, YS[-1] + 0.6), (0, YS[-1] + 2.2)), dim((L + 1.5, -ROAD / 2), (L + 1.5, ROAD / 2), (L + 3.0, 0)),
          text(0, -18.0, T("PLANTA Y EMPLAZAMIENTO", "PLAN AND SITE"), 0.8),
          text(0, -19.1, T(f"Puente de paneles de {num(L)} m: dos celosías de dos pisos a cada lado, reforzadas (doble-doble reforzado), calzada de {num(ROAD)} m",
                          f"{num(L)} m panel bridge: two two-storey trusses each side, reinforced (double-double reinforced), {num(ROAD)} m roadway"), 0.45),
          text((xa + xb) / 2 - 0.8, -12.0, T("RÍO", "RIVER"), 0.6), text(-14.6, 2.6, T("Rampa de acceso", "Approach ramp"), 0.4),
          text(L + 1.5, 2.6, T("Rampa de acceso", "Approach ramp"), 0.4), text(-13.0, -4.0, T("Señal de 30 t", "30 t sign"), 0.35),
          text(3.0, 4.1, T("Traviesas cada 1,524 m · tirantes en cruz bajo el tablero · bastidores en cada unión de paneles", "Transoms every 1.524 m · cross sway braces under the deck · bracing frames at every panel joint"), 0.35)]
    return plan([layer("Río", 4), layer("Taludes", 8), layer("Camino", 8), layer("Rampas", 9), layer("Barrera", 1), layer("Señales", 1), layer("Tablero", 30),
                 layer("Guardalados", 6), layer("Celosías", 5), layer("Traviesas", 3), layer("Largueros", 9), layer("Tirantes", 8), layer("Bastidores", 2),
                 layer("Apoyos", 1), layer("Estribos", 7), layer("Cotas", 5), layer("Textos", 7)], e, T("Planta y emplazamiento", "Plan and site"))

def panel_lines(x0, y0, l):
    """Los montantes y las diagonales de un panel: en V desde las esquinas de arriba al centro de abajo."""
    return [line((x0 + HP, y0), (x0 + HP, y0 + PH), l), line((x0, y0 + PH), (x0 + HP, y0), l), line((x0 + HP, y0), (x0 + PL, y0 + PH), l)]

def plan_elevation():
    e = [pline(BANK, "Terreno", closed=False), line((WX[0], WATER), (WX[1], WATER), "Agua")]
    for k in range(6): e.append(line((WX[0] + 1 + k * 2.0, WATER - 0.15), (WX[0] + 1.8 + k * 2.0, WATER - 0.15), "Agua"))
    for b in range(NB):
        for s_ in range(ST):
            x0, y0 = b * PL, s_ * PH
            e.append(pline(rect(x0, y0, x0 + PL, y0 + PH), "Paneles", g=B_PANEL))
            e += panel_lines(x0, y0, "Paneles (celosía)")
    for b in range(NB):
        e += [pline(rect(b * PL + 0.05, -0.1, (b + 1) * PL - 0.05, 0), "Cordones de refuerzo", g=B_REIN),
              pline(rect(b * PL + 0.05, HT, (b + 1) * PL - 0.05, HT + 0.1), "Cordones de refuerzo", g=B_REIN)]
    for x, sgn in ((0.0, -1), (L, 1)):
        e.append(pline(rect(x, 0, x + 0.25 * sgn, PH) if sgn > 0 else rect(x - 0.25, 0, x, PH), "Postes extremos", g=B_POST))
        e.append(pline(box(x, -0.15, 0.6, 0.3), "Apoyos"))
    for x in XN: e.append(pline(box(x, 0.12, 0.16, 0.24), "Traviesas"))
    e.append(line((0, DECK_Z), (L, DECK_Z), "Tablero"))
    for x0 in (-0.4, L - 0.6):   # los estribos en alzado
        e.append(pline([(x0, -0.3), (x0 + 1.0, -0.3), (x0 + 1.0, -2.6), (x0 + 2.2 if x0 < 0 else x0 + 1.8, -2.6), (x0 + 2.2 if x0 < 0 else x0 + 1.8, -3.4),
                        (x0 - 1.2 if x0 < 0 else x0 - 0.8, -3.4), (x0 - 1.2 if x0 < 0 else x0 - 0.8, -2.6), (x0, -2.6)], "Estribos"))
    e += [dim((0, -0.3), (L, -0.3), (0, -6.0)), dim((L, 0), (L, PH), (L + 1.2, 0)), dim((L, PH), (L, HT), (L + 1.2, 0)), dim((L, 0), (L, HT), (L + 2.2, 0))]
    for b in range(NB): e.append(dim((b * PL, HT), ((b + 1) * PL, HT), (0, HT + 0.8)))
    e += [text(0, HT + 3.0, T("ALZADO (UN LADO)", "ELEVATION (ONE SIDE)"), 0.8),
          text(0, HT + 2.0, T(f"10 paneles de {num(PL, 3)} × {num(PH)} m por piso · dos pisos · dos celosías por lado: {NB * ST * 4} paneles · cordones de refuerzo arriba y abajo",
                              f"10 panels of {num(PL, 3)} × {num(PH)} m per storey · two storeys · two trusses per side: {NB * ST * 4} panels · chord reinforcement top and bottom"), 0.45),
          text(WX[0] + 0.5, WATER + 0.25, T("Nivel de aguas ordinarias", "Normal water level"), 0.35),
          text(-4.4, -1.6, T("Estribo", "Abutment"), 0.4), text(L + 1.6, -1.6, T("Estribo", "Abutment"), 0.4),
          text(-1.6, PH + 0.3, T("Poste extremo", "End post"), 0.3, rot=90)]
    return plan([layer("Terreno", 8), layer("Agua", 4), layer("Paneles", 5), layer("Paneles (celosía)", 5), layer("Cordones de refuerzo", 6), layer("Postes extremos", 1), layer("Apoyos", 1),
                 layer("Traviesas", 3), layer("Tablero", 30), layer("Estribos", 7), layer("Cotas", 5), layer("Textos", 7)], e, T("Alzado", "Elevation"))

def plan_section():
    e = []
    for y in YS:   # cada celosía: los dos pisos con sus cordones (dos UPN 100) y el montante
        e.append(pline(rect(y - 0.05, 0, y + 0.05, HT), "Celosías"))
        for z0, h in ((-0.1, 0.2), (PH - 0.1, 0.2), (HT - 0.1, 0.2)):
            e.append(pline(rect(y - 0.11, z0, y + 0.11, z0 + h), "Cordones"))
    e.append(pline(rect(YS[0] - 0.15, -0.3, YS[-1] + 0.15, 0.0), "Traviesas", g=B_TRANS))
    for y in (-1.35, -0.8, -0.25, 0.25, 0.8, 1.35): e.append(pline(box(y, 0.2, 0.12, 0.4), "Largueros"))
    e.append(pline(rect(-ROAD / 2, 0.4, ROAD / 2, DECK_Z), "Tablero"))
    for y in (-ROAD / 2 - 0.15, ROAD / 2 + 0.15): e.append(pline(box(y, DECK_Z + 0.1, 0.3, 0.3), "Guardalados"))
    for sgn in (-1, 1):
        e += [line((sgn * (YS[-1] + 0.1), -0.15), (sgn * YT[0], 1.2), "Tornapuntas"),
              line((sgn * YT[0], HT - 0.2), (sgn * YT[1], HT - 0.6), "Bastidores"), line((sgn * YT[0], HT - 0.6), (sgn * YT[1], HT - 0.2), "Bastidores"),
              line((sgn * YT[0], PH + 0.3), (sgn * YT[1], PH - 0.1), "Bastidores"), line((sgn * YT[0], PH - 0.1), (sgn * YT[1], PH + 0.3), "Bastidores")]
    e += [line((-YT[0], -0.25), (YT[0], -0.25), "Tirantes")]
    e += [dim((-ROAD / 2, DECK_Z + 0.3), (ROAD / 2, DECK_Z + 0.3), (0, HT + 0.9)), dim((YS[0], 0), (YS[-1], 0), (0, -1.0)),
          dim((YS[-1] + 0.4, 0), (YS[-1] + 0.4, PH), (YS[-1] + 0.9, 0)), dim((YS[-1] + 0.4, 0), (YS[-1] + 0.4, HT), (YS[-1] + 1.5, 0)),
          text(YS[0], HT + 2.2, T("SECCIÓN TRANSVERSAL", "CROSS SECTION"), 0.35),
          text(YS[0], HT + 1.6, T("Doble-doble reforzado: dos celosías de dos pisos a cada lado", "Double-double reinforced: two two-storey trusses on each side"), 0.18),
          text(-1.2, DECK_Z + 0.12, T("Tablero de madera 10 cm", "10 cm timber deck"), 0.13), text(-1.0, -0.65, T("Traviesa", "Transom"), 0.15),
          text(YS[-1] + 0.2, HT + 0.2, T("Cordón: 2 UPN 100 + refuerzo", "Chord: 2 UPN 100 + reinforcement"), 0.13), text(YT[0] - 0.95, 1.2, T("Tornapunta", "Raker"), 0.13),
          text(YT[0] - 0.1, HT + 0.5, T("Bastidor de arriostramiento", "Bracing frame"), 0.12), text(-ROAD / 2 + 0.05, DECK_Z + 0.45, T("Guardalado", "Ribband"), 0.12)]
    return plan([layer("Celosías", 5), layer("Cordones", 5), layer("Traviesas", 3), layer("Largueros", 9), layer("Tablero", 30), layer("Guardalados", 6),
                 layer("Tornapuntas", 2), layer("Bastidores", 2), layer("Tirantes", 8), layer("Cotas", 5), layer("Textos", 7)], e, T("Sección transversal", "Cross section"))

# ---- la celosía de un lado: las barras en capas EST <sección>
def truss_entities():
    e = [line((0, 0), (L, 0), "EST " + S_CH), line((0, PH), (L, PH), "EST " + S_MID), line((0, HT), (L, HT), "EST " + S_CH)]   # (cordones de la misma sección)
    for x in XN:
        for s_ in range(ST): e.append(line((x, s_ * PH), (x, (s_ + 1) * PH), "EST " + S_WEB))
    for b in range(NB):
        for s_ in range(ST):
            x0, y0 = b * PL, s_ * PH
            e += [line((x0, y0 + PH), (x0 + HP, y0), "EST " + S_WEB), line((x0 + HP, y0), (x0 + PL, y0 + PH), "EST " + S_WEB)]
    return e
HINGES = [(b * PL, s_ * PH) for b in range(1, NB) for s_ in range(ST + 1)]   # los pasadores de los paneles
SUPPORTS = [{"at": [0, 0], "type": "pin"}, {"at": [round(L, 3), 0], "type": "rollx"}]

def plan_truss():
    e = truss_entities()
    e += [dim((0, 0), (L, 0), (0, -1.4)), dim((0, 0), (0, PH), (-1.2, 0)), dim((0, PH), (0, HT), (-1.2, 0))]
    e += [text(0, HT + 2.2, T("CELOSÍA DE CÁLCULO (UN LADO)", "ANALYSIS TRUSS (ONE SIDE)"), 0.7),
          text(0, HT + 1.3, T(f"Cordones {S_CH}: dos celosías × (2 UPN 100 + 2 de refuerzo); el intermedio, los dos pisos atornillados; montantes y diagonales {S_WEB}",
                              f"Chords {S_CH}: two trusses × (2 UPN 100 + 2 reinforcing); the middle one, the two storeys bolted; verticals and diagonals {S_WEB}"), 0.4),
          text(0, -2.6, T("Apoyo fijo a la izquierda y móvil a la derecha; pasadores (rótulas) en las uniones de los paneles. Capas EST: la app calcula estas barras.",
                          "Pinned bearing on the left and sliding on the right; panel pins (hinges) at the panel joints. EST layers: the app analyses these bars."), 0.35)]
    return plan([layer("EST " + S_CH, 5), layer("EST " + S_WEB, 3), layer("Cotas", 5), layer("Textos", 7)], e,
                T("Celosía de cálculo", "Analysis truss"))

FOOT = (3.0, 6.4, 0.8)
def abutment(x0, sgn=1):
    """Un estribo: zapata, alzado (con la meseta de apoyo) y dos aletas. x0, el borde del tablero."""
    fx = (x0 - 1.6, x0 + 1.4) if sgn > 0 else (x0 - 1.4, x0 + 1.6)
    wx = (x0 - 0.4, x0 + 0.6) if sgn > 0 else (x0 - 0.6, x0 + 0.4)
    ax = (x0 - 3.4, x0 - 0.4) if sgn > 0 else (x0 + 0.4, x0 + 3.4)
    return [pline(rect(fx[0], -3.2, fx[1], 3.2), "Zapatas", hz=0.8, z=-3.4, mat="concrete", g=T("Zapata del estribo", "Abutment footing")),
            pline(rect(wx[0], -3.2, wx[1], 3.2), "Alzados", hz=2.6, z=-2.6, mat="concrete", g=T("Alzado del estribo", "Abutment wall")),
            pline(rect(ax[0], 2.8, ax[1], 3.2), "Aletas", hz=2.6, z=-2.6, mat="concrete", g=T("Aleta", "Wing wall")),
            pline(rect(ax[0], -3.2, ax[1], -2.8), "Aletas", hz=2.6, z=-2.6, mat="concrete", g=T("Aleta", "Wing wall"))]
def plan_abutment():
    e = abutment(0.0)
    for y in YS: e.append(pline(box(0.15, y, 0.45, 0.45), "Apoyos"))
    e.append(line((-3.6, 0), (-0.5, 0), "Drenaje"))
    # la sección por el eje, a la derecha
    ox = 9.0
    e += [pline([(ox - 1.6, -3.4), (ox + 1.4, -3.4), (ox + 1.4, -2.6), (ox + 0.6, -2.6), (ox + 0.6, -0.3), (ox - 0.4, -0.3), (ox - 0.4, 0.35),
                 (ox - 0.7, 0.35), (ox - 0.7, -2.6), (ox - 1.6, -2.6)], "Sección"),
          pline(rect(ox - 1.9, -3.5, ox + 1.7, -3.4), "Sección"), line((ox - 4.5, 0.35), (ox - 0.7, 0.35), "Terreno"),
          line((ox - 0.75, -2.4), (ox - 0.75, 0.2), "Impermeabilización"), line((ox - 1.0, -2.5), (ox - 4.0, -2.5), "Drenaje"),
          pline(rect(ox - 0.1, -0.3, ox + 0.4, -0.2), "Apoyos"), line((ox + 0.6, -0.3), (ox + 4.0, -0.3), "Terreno"),
          dim((ox - 1.6, -3.4), (ox + 1.4, -3.4), (ox, -4.3)), dim((ox + 1.4, -3.4), (ox + 1.4, -2.6), (ox + 2.1, 0)), dim((ox + 1.4, -2.6), (ox + 1.4, -0.3), (ox + 2.1, 0)),
          dim((-1.6, -3.2), (1.4, -3.2), (0, -4.3)), dim((1.4, -3.2), (1.4, 3.2), (2.2, 0)),
          text(-3.6, 4.2, T("ESTRIBO TIPO (DOS IGUALES) · PLANTA", "TYPICAL ABUTMENT (TWO ALIKE) · PLAN"), 0.4),
          text(ox - 3.0, 1.6, T("SECCIÓN POR EL EJE", "SECTION ON THE AXIS"), 0.4),
          text(-1.2, -1.6, T(f"Zapata {num(FOOT[0])} × {num(FOOT[1])} × {num(FOOT[2])}", f"Footing {num(FOOT[0])} × {num(FOOT[1])} × {num(FOOT[2])}"), 0.3),
          text(-3.4, 2.3, T("Aleta 0,40 m", "0.40 m wing wall"), 0.3), text(ox - 4.4, -2.2, T("Dren Ø160", "Ø160 drain"), 0.28),
          text(ox - 4.4, 0.55, T("Relleno del trasdós", "Backfill"), 0.28), text(ox + 0.8, -0.1, T("Placa de asiento", "Base plate"), 0.28),
          text(-3.6, -5.4, T("Hormigón HA-30 sobre 10 cm de limpieza · terreno de 200 kPa · impermeabilización y dren en el trasdós",
                             "C30 concrete on 10 cm blinding · 200 kPa bearing capacity · waterproofing and drain behind the wall"), 0.3)]
    return plan([layer("Zapatas", 7), layer("Alzados", 8), layer("Aletas", 8), layer("Apoyos", 1), layer("Drenaje", 4), layer("Impermeabilización", 6),
                 layer("Sección", 7), layer("Terreno", 8), layer("Cotas", 5), layer("Textos", 7)], e, T("Estribos", "Abutments"))

def plan_model():
    # el terreno: las orillas en bancales de escollera que bajan al cauce, el agua y los caminos (en el 3D, lo enterrado no se ve)
    e = [pline(rect(-14, -12, -0.9, 12), "Terreno", hz=0.02, z=-0.01, mat="grass"), pline(rect(L + 0.9, -12, L + 14, 12), "Terreno", hz=0.02, z=-0.01, mat="grass"),
         pline(rect(-14, -12, -0.9, 12), "Terreno", hz=4.5, z=-4.5, mat="stone"), pline(rect(L + 0.9, -12, L + 14, 12), "Terreno", hz=4.5, z=-4.5, mat="stone"),
         pline(rect(-0.9, -12, L + 0.9, 12), "Río", hz=0.05, z=-4.25, mat="stone", g=T("Cauce", "Riverbed")),
         pline(rect(WX[0], -12, WX[1], 12), "Río", hz=0.02, z=WATER, mat="glass", g=T("Río", "River")),
         pline(rect(-14, -2.0, -0.9, 2.0), "Camino", hz=0.03, z=0.0, mat="concrete"), pline(rect(L + 0.9, -2.0, L + 14, 2.0), "Camino", hz=0.03, z=0.0, mat="concrete"),
         pline(rect(0, -ROAD / 2, L, ROAD / 2), "Tablero", hz=0.15, z=0.4, mat="wood", g=T("Tablero", "Deck"))]
    for x0, x1, top in ((-0.9, 2.5, 0.0), (2.5, 5.2, -1.2), (5.2, 8.0, -2.6), (8.0, 11.0, -3.8)):   # los bancales, siguiendo el talud
        for a_, b_ in ((x0, x1), (L - x1, L - x0)):
            e.append(pline(rect(a_, -12, b_, 12), "Terreno", hz=top + 4.25, z=-4.25, mat="stone"))
    for x0, sgn in ((0.0, 1), (L, -1)):
        for en in abutment(x0, sgn): e.append(dict(en, z=en["z"] + 0.0))
    for y in YS:
        for zc, h in ((0, 0.12), (PH - 0.1, 0.2), (HT - 0.12, 0.12)):
            e.append(pline(rect(0, y - 0.07, L, y + 0.07), "Celosías", hz=h, z=zc, mat="metal"))
        for x in XN: e.append(pline(box(x, y, 0.1, 0.1), "Celosías", hz=HT, z=0, mat="metal"))
        for b in range(NB):   # las diagonales, como tramos de pilar inclinado: escalones finos
            for s_ in range(ST):
                for k in range(6):
                    t0 = k / 6
                    xa = b * PL + t0 * HP
                    e.append(pline(box(xa + HP / 12, y, HP / 6, 0.06), "Celosías", hz=PH / 6, z=s_ * PH + (1 - t0 - 1 / 6) * PH, mat="metal"))
                    xb_ = b * PL + HP + t0 * HP
                    e.append(pline(box(xb_ + HP / 12, y, HP / 6, 0.06), "Celosías", hz=PH / 6, z=s_ * PH + t0 * PH, mat="metal"))
    for sgn in (-1, 1):
        e.append(pline(rect(0, sgn * ROAD / 2 - 0.15, L, sgn * ROAD / 2 + 0.15), "Guardalados", hz=0.25, z=DECK_Z, mat="wood"))
    for en in e:   # todo, 4,5 m más arriba: el cauce queda sobre la cota 0 y el render lo enseña
        if "hz" in en: en["z"] = round(en.get("z", 0) + LIFT, 3)
    return plan([layer("Terreno", 3), layer("Río", 4), layer("Camino", 8), layer("Tablero", 30), layer("Zapatas", 7), layer("Alzados", 8), layer("Aletas", 8),
                 layer("Celosías", 5), layer("Guardalados", 6)], e, T("Modelo 3D", "3D model"))
LIFT = 4.5

# ------------------------------------------------------------------ las cargas (por lado) y las combinaciones
KN_PANEL = 270 * 9.81 / 1000             # un panel: 270 kg
G_PANELS = (2 * ST * KN_PANEL + 2 * 2 * KN_REIN) / PL * 1.10  # los paneles y refuerzos de un lado, con pasadores, bastidores y tornillería (+10 %): kN/m
G_DECK = (6 * 120 * 9.81 / 1000 / PL + 0.10 * ROAD * 6.5 + 2 * 0.3) / 2   # largueros, tablero de madera y guardalados: kN/m por lado
G_TRANS = 202 * 9.81 / 1000 / 2           # media traviesa por nudo y lado: kN
Q_UNIF = 2.0                              # kN/m² en la calzada (peatones y cargas menores)
TRUCK = [(-4.3, 60.0), (0.0, 120.0), (1.4, 120.0)]   # camión de 30 t: eje delantero y tándem (posición relativa, kN)
IMPACT = 1.25

G_LINE = G_PANELS + G_DECK + G_TRANS / HP   # todo el peso propio de un lado, en el cordón inferior: kN/m

def node_loads(g_f, q_f, truck_at):
    """Una carga repartida en el cordón inferior (el peso propio y la sobrecarga uniforme) y los ejes del camión en los nudos de las traviesas."""
    nodes = [0.0] * NN
    if truck_at is not None and q_f:
        for dx, p in TRUCK:
            x = truck_at + dx
            if not 0 <= x <= L: continue
            k = min(int(x / HP), NN - 2)
            t = (x - k * HP) / HP
            nodes[k] += q_f * IMPACT * p / 2 * (1 - t)
            nodes[k + 1] += q_f * IMPACT * p / 2 * t
    pl = [{"at": [round(XN[k], 3), 0], "value": round(v, 3), "dir": "down"} for k, v in enumerate(nodes) if v > 0.05]
    dl = [{"from": [0, 0], "to": [round(L, 3), 0], "q": round(g_f * G_LINE + q_f * Q_UNIF * ROAD / 2, 3), "dir": "down"}]
    return pl, dl

COMBOS = [   # id, nombre, fórmula, posición del camión (su eje central)
    ("elu1", T("ELU 1 · camión en el centro", "ULS 1 · truck at midspan"), "1,35 G + 1,50 Q" if ES else "1.35 G + 1.50 Q", L / 2 - 0.7),
    ("elu2", T("ELU 2 · camión junto al apoyo", "ULS 2 · truck near the bearing"), "1,35 G + 1,50 Q" if ES else "1.35 G + 1.50 Q", 1.0),
    ("els", T("ELS · flecha", "SLS · deflection"), "G + Q", L / 2 - 0.7),
]
FACT = {"elu1": (1.35, 1.5), "elu2": (1.35, 1.5), "els": (1.0, 1.0)}

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.OF1", "labor", "Oficial 1ª de construcción", "Skilled builder", "h", 24.50)
res("MO.PEO", "labor", "Peón ordinario", "Laborer", "h", 19.80)
res("MO.MON", "labor", "Oficial montador de estructura metálica", "Steel erector", "h", 26.50)
res("MO.AYM", "labor", "Ayudante montador", "Erector's helper", "h", 22.00)
res("MO.TOP", "labor", "Topógrafo", "Surveyor", "h", 32.00)
res("EQ.RET", "equipment", "Retroexcavadora mixta", "Backhoe loader", "h", 48.00)
res("EQ.CAM", "equipment", "Camión basculante 14 t", "14 t dump truck", "h", 42.00)
res("EQ.GRU", "equipment", "Grúa autopropulsada 40 t", "40 t mobile crane", "h", 95.00)
res("EQ.ROD", "equipment", "Rodillos y nariz de lanzamiento", "Launching rollers and nose", "h", 22.00)
res("EQ.GAT", "equipment", "Gatos hidráulicos para el descenso", "Hydraulic jacks for lowering", "h", 12.00)
res("EQ.VIB", "equipment", "Vibrador de aguja", "Poker vibrator", "h", 4.50)
res("EQ.COM", "equipment", "Rodillo compactador", "Compaction roller", "h", 38.00)
res("MT.HL15", "material", "Hormigón de limpieza HL-150", "Blinding concrete", "m3", 78.00)
res("MT.HA30", "material", "Hormigón HA-30/B/20/IIa", "C30 ready-mix concrete", "m3", 98.00)
res("MT.ACE", "material", "Acero corrugado B500S", "B500S rebar", "kg", 1.05)
res("MT.ENC", "material", "Encofrado de madera para muros", "Timber wall formwork", "m2", 18.00)
res("MT.IMP", "material", "Lámina impermeabilizante con geotextil", "Waterproofing membrane with geotextile", "m2", 9.50)
res("MT.DRE", "material", "Tubo dren Ø160 y grava filtrante", "Ø160 drain pipe and filter gravel", "m", 21.00)
res("MT.REL", "material", "Suelo seleccionado para rellenos", "Selected fill", "m3", 9.50)
res("MT.ZAH", "material", "Zahorra artificial", "Crushed aggregate base", "m3", 18.50)
res("MT.PAN", "material", "Panel Bailey galvanizado de 3,048 × 1,45 m", "Galvanised 3.048 × 1.45 m Bailey panel", "ud", 1150.00)
res("MT.PAS", "material", "Pasador de panel con pasador de seguridad", "Panel pin with safety clip", "ud", 28.00)
res("MT.PER", "material", "Perno de cordón con tuerca", "Chord bolt with nut", "ud", 18.00)
res("MT.POS", "material", "Poste extremo", "End post", "ud", 420.00)
res("MT.REF", "material", "Cordón de refuerzo galvanizado", "Galvanised chord reinforcement", "ud", 380.00)
res("MT.TRA", "material", "Traviesa con sus grapas", "Transom with clamps", "ud", 650.00)
res("MT.LAR", "material", "Larguero de acero", "Steel stringer", "m", 62.00)
res("MT.TAB", "material", "Tablero de madera tratada de 10 cm", "10 cm treated timber decking", "m2", 58.00)
res("MT.GUA", "material", "Guardalado de madera con sus pernos", "Timber ribband with bolts", "m", 45.00)
res("MT.BAS", "material", "Bastidor de arriostramiento", "Bracing frame", "ud", 145.00)
res("MT.TIR", "material", "Tirante de arriostramiento con tensor", "Sway brace with turnbuckle", "ud", 85.00)
res("MT.TOR", "material", "Tornapunta", "Raker", "ud", 65.00)
res("MT.APO", "material", "Placa de asiento con apoyo de neopreno", "Base plate with elastomeric bearing", "ud", 480.00)
res("MT.BAR", "material", "Barrera de seguridad metálica", "Steel safety barrier", "m", 38.00)
res("MT.SEN", "material", "Señal de limitación de masa con poste", "Weight limit sign with post", "ud", 145.00)
res("MT.PRU", "material", "Camiones lastrados y medición de flechas", "Ballasted trucks and deflection survey", "ud", 2400.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [("01", T("Movimiento de tierras", "Earthworks")), ("02", T("Estribos", "Abutments")), ("03", T("Puente de paneles", "Panel bridge")),
      ("04", T("Accesos", "Approaches")), ("05", T("Prueba de carga, residuos y seguridad", "Load test, waste and safety"))]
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
P_SITE, P_ELEV, P_SEC, P_TRUSS = 0, 1, 2, 3
P_ABUT = 9
def pn(i): return T(f"plano {i + 1:02d}", f"plan {i + 1:02d}")

item("01.001", "01", "Desbroce y limpieza de las márgenes", "Clearing the banks", "m2", [("MO.PEO", 0.015), ("EQ.RET", 0.012)],
     [mn(T("Las dos márgenes, en el ancho de la obra", "Both banks, across the works"), 2, 20, 12)])
item("01.002", "01", "Excavación de los estribos", "Abutment excavation", "m3", [("MO.PEO", 0.15), ("EQ.RET", 0.12), ("EQ.CAM", 0.06)],
     [mp(P_ABUT, "Zapatas", "volume", T(f"Zapatas × 2 estribos × 1,5 por los taludes ({pn(P_ABUT)})", f"Footings × 2 abutments × 1.5 for the slopes ({pn(P_ABUT)})"), 3.0)], ["01.001"])
item("01.003", "01", "Relleno del trasdós con suelo seleccionado compactado", "Compacted selected backfill", "m3", [("MO.PEO", 0.1), ("EQ.COM", 0.05), ("MT.REL", 1.15)],
     [mn(T("Trasdós de los dos estribos", "Behind both abutments"), 2, 6.4, 2.8, 2.6)], ["02.006"])
item("02.001", "02", "Hormigón de limpieza HL-150, 10 cm", "Blinding concrete, 10 cm", "m2", [("MO.OF1", 0.05), ("MO.PEO", 0.05), ("MT.HL15", 0.105)],
     [mp(P_ABUT, "Zapatas", "area", T(f"Fondo de las zapatas × 2 ({pn(P_ABUT)})", f"Footing bottoms × 2 ({pn(P_ABUT)})"), 2)], ["01.002"])
item("02.002", "02", "Zapata de hormigón armado HA-30", "C30 reinforced footing", "m3", [("MO.OF1", 0.5), ("MO.PEO", 0.5), ("MT.HA30", 1.05), ("MT.ACE", 60), ("EQ.VIB", 0.3), ("%MA", 2)],
     [mp(P_ABUT, "Zapatas", "volume", T(f"Zapatas × 2 estribos ({pn(P_ABUT)})", f"Footings × 2 abutments ({pn(P_ABUT)})"), 2)], ["02.001"])
item("02.003", "02", "Alzado y aletas de hormigón armado HA-30, encofrados a dos caras", "C30 reinforced wall and wing walls, two-face formwork", "m3",
     [("MO.OF1", 1.4), ("MO.PEO", 1.2), ("MT.HA30", 1.05), ("MT.ACE", 80), ("MT.ENC", 4.5), ("EQ.VIB", 0.4), ("%MA", 2)],
     [mp(P_ABUT, "Alzados", "volume", T(f"Alzados × 2 ({pn(P_ABUT)})", f"Walls × 2 ({pn(P_ABUT)})"), 2),
      mp(P_ABUT, "Aletas", "volume", T(f"Aletas × 2 ({pn(P_ABUT)})", f"Wing walls × 2 ({pn(P_ABUT)})"), 2)], ["02.002"])
item("02.004", "02", "Placa de asiento con apoyo de neopreno, nivelada y anclada", "Base plate with elastomeric bearing, levelled and anchored", "ud",
     [("MO.MON", 1.5), ("MO.AYM", 1.5), ("MT.APO", 1)], [mb(P_SITE, B_BEAR, T(f"Bajo cada celosía, en los dos extremos ({pn(P_SITE)})", f"Under every truss, at both ends ({pn(P_SITE)})"))], ["02.003"])
item("02.005", "02", "Impermeabilización del trasdós", "Waterproofing behind the walls", "m2", [("MO.OF1", 0.15), ("MT.IMP", 1.1)],
     [mn(T("Trasdós de los alzados y aletas", "Back of walls and wing walls"), 2, 12.4, None, 2.6)], ["02.003"])
item("02.006", "02", "Dren de trasdós Ø160 con grava filtrante", "Ø160 back drain with filter gravel", "m", [("MO.PEO", 0.3), ("MT.DRE", 1.05)],
     [mn(T("Pie del trasdós de los dos estribos", "Foot of both abutment backs"), 2, 6.4)], ["02.005"])
item("03.001", "03", "Panel Bailey galvanizado de 3,048 × 1,45 m, montado", "Galvanised 3.048 × 1.45 m Bailey panel, erected", "ud",
     [("MO.MON", 1.6), ("MO.AYM", 1.6), ("MT.PAN", 1), ("EQ.GRU", 0.25)],
     [mb(P_ELEV, B_PANEL, T(f"Paneles del alzado de un lado × 2 celosías × 2 lados ({pn(P_ELEV)})", f"Panels on one side's elevation × 2 trusses × 2 sides ({pn(P_ELEV)})"), 4)], ["02.002"])
item("03.002", "03", "Pasador de panel con su pasador de seguridad", "Panel pin with safety clip", "ud", [("MO.MON", 0.1), ("MT.PAS", 1)],
     [mb(P_ELEV, B_PANEL, T(f"Dos por panel ({pn(P_ELEV)})", f"Two per panel ({pn(P_ELEV)})"), 8)], ["03.001"])
item("03.003", "03", "Perno de cordón para el segundo piso", "Chord bolt for the second storey", "ud", [("MO.MON", 0.08), ("MT.PER", 1)],
     [mb(P_ELEV, B_PANEL, T(f"Cuatro por panel del segundo piso ({pn(P_ELEV)})", f"Four per second-storey panel ({pn(P_ELEV)})"), 8)], ["03.001"])
item("03.004", "03", "Poste extremo", "End post", "ud", [("MO.MON", 1.0), ("MO.AYM", 1.0), ("MT.POS", 1)],
     [mb(P_ELEV, B_POST, T(f"Postes del alzado × 2 celosías × 2 lados ({pn(P_ELEV)})", f"Posts on the elevation × 2 trusses × 2 sides ({pn(P_ELEV)})"), 4)], ["03.001"])
item("03.013", "03", "Cordón de refuerzo con sus tornillos", "Chord reinforcement with bolts", "ud", [("MO.MON", 0.6), ("MO.AYM", 0.6), ("MT.REF", 1)],
     [mb(P_ELEV, B_REIN, T(f"Arriba y abajo en cada panel del alzado × 2 celosías × 2 lados ({pn(P_ELEV)})", f"Top and bottom on every panel of the elevation × 2 trusses × 2 sides ({pn(P_ELEV)})"), 4)], ["03.001"])
item("03.005", "03", "Traviesa con sus grapas", "Transom with clamps", "ud", [("MO.MON", 0.8), ("MO.AYM", 0.8), ("MT.TRA", 1), ("EQ.GRU", 0.2)],
     [mb(P_SITE, B_TRANS, T(f"Traviesas cada 1,524 m ({pn(P_SITE)})", f"Transoms every 1.524 m ({pn(P_SITE)})"))], ["03.001"])
item("03.006", "03", "Largueros de acero", "Steel stringers", "m", [("MO.MON", 0.12), ("MO.AYM", 0.12), ("MT.LAR", 1)],
     [mp(P_SITE, "Largueros", "length", T(f"Seis líneas de largueros ({pn(P_SITE)})", f"Six stringer lines ({pn(P_SITE)})"))], ["03.012"])
item("03.007", "03", "Tablero de madera tratada de 10 cm", "10 cm treated timber decking", "m2", [("MO.MON", 0.25), ("MO.AYM", 0.25), ("MT.TAB", 1.05)],
     [mp(P_SITE, "Tablero", "area", T(f"Calzada entre guardalados ({pn(P_SITE)})", f"Roadway between ribbands ({pn(P_SITE)})"))], ["03.006"])
item("03.008", "03", "Guardalado de madera", "Timber ribband", "m", [("MO.MON", 0.1), ("MT.GUA", 1)],
     [mp(P_SITE, "Guardalados", "length", T(f"Los dos bordes del tablero ({pn(P_SITE)})", f"Both deck edges ({pn(P_SITE)})"))], ["03.007"])
item("03.009", "03", "Bastidor de arriostramiento", "Bracing frame", "ud", [("MO.MON", 0.4), ("MT.BAS", 1)],
     [mb(P_SITE, B_FRAME, T(f"En cada unión de paneles, a cada lado × 2 pisos ({pn(P_SITE)})", f"At every panel joint, each side × 2 storeys ({pn(P_SITE)})"), 2)], ["03.001"])
item("03.010", "03", "Tirante de arriostramiento con tensor", "Sway brace with turnbuckle", "ud", [("MO.MON", 0.4), ("MT.TIR", 1)],
     [mb(P_SITE, B_SWAY, T(f"En cruz en cada vano ({pn(P_SITE)})", f"Crossed in every bay ({pn(P_SITE)})"))], ["03.005"])
item("03.011", "03", "Tornapunta", "Raker", "ud", [("MO.MON", 0.3), ("MT.TOR", 1)],
     [mb(P_SITE, B_TRANS, T(f"Dos por traviesa ({pn(P_SITE)})", f"Two per transom ({pn(P_SITE)})"), 2)], ["03.005"])
item("03.012", "03", "Lanzamiento del puente con nariz y rodillos, y descenso a los apoyos", "Launching with nose and rollers, and lowering onto the bearings", "m",
     [("MO.MON", 1.2), ("MO.AYM", 1.2), ("MO.TOP", 0.15), ("EQ.ROD", 1.2), ("EQ.GAT", 0.4), ("EQ.GRU", 0.15)],
     [mn(T("Longitud del puente", "Bridge length"), 1, round(L, 3))], ["03.010", "02.004"])
item("04.001", "04", "Terraplén de las rampas de acceso", "Approach ramp embankment", "m3", [("MO.PEO", 0.08), ("EQ.RET", 0.04), ("EQ.COM", 0.04), ("MT.REL", 1.15)],
     [mp(P_SITE, "Rampas", "area", T(f"Rampas × 0,60 m de altura media ({pn(P_SITE)})", f"Ramps × 0.60 m mean height ({pn(P_SITE)})"), 0.6)], ["01.003"])
item("04.002", "04", "Firme de zahorra artificial de 25 cm", "25 cm crushed aggregate pavement", "m2", [("MO.PEO", 0.03), ("EQ.COM", 0.02), ("MT.ZAH", 0.27)],
     [mp(P_SITE, "Rampas", "area", T(f"Rampas de acceso ({pn(P_SITE)})", f"Approach ramps ({pn(P_SITE)})"))], ["04.001"])
item("04.003", "04", "Barrera de seguridad metálica en los accesos", "Steel safety barrier at the approaches", "m", [("MO.MON", 0.15), ("MT.BAR", 1)],
     [mp(P_SITE, "Barrera", "length", T(f"Bordes de las rampas ({pn(P_SITE)})", f"Ramp edges ({pn(P_SITE)})"))], ["04.002"])
item("04.004", "04", "Señal de limitación de masa de 30 t", "30 t weight limit sign", "ud", [("MO.PEO", 1.0), ("MT.SEN", 1)],
     [mb(P_SITE, B_SIGN, T(f"Una en cada acceso ({pn(P_SITE)})", f"One at each approach ({pn(P_SITE)})"))], ["04.002"])
item("05.001", "05", "Prueba de carga estática con camiones lastrados", "Static load test with ballasted trucks", "ud", [("MO.TOP", 8), ("MO.PEO", 8), ("MT.PRU", 1)],
     [mn(T("Antes de abrir al tráfico", "Before opening to traffic"), 1)], ["04.004"])
item("05.002", "05", "Gestión de residuos de construcción", "Construction waste management", "ud", [("MO.PEO", 12), ("EQ.CAM", 4)], [mn(T("Toda la obra", "Whole works"), 1)])
item("05.003", "05", "Seguridad y salud, con protección para trabajos sobre el río", "Health and safety, with protection for work over the river", "ud",
     [("MO.OF1", 30), ("MO.PEO", 30)], [mn(T("Toda la obra", "Whole works"), 1)])

# ------------------------------------------------------------------ el guion
def call(method, path, body=None, save=None):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    if save: c["save"] = save
    return c

D_ = {k: os.path.join(OUT, v) for k, v in {"planos": T("01-planos", "01-plans"), "render": "02-render", "pres": T("03-presupuesto", "03-budget"),
                                          "prog": T("04-programacion", "04-schedule"), "docs": T("05-documentos", "05-documents"), "data": T("datos", "data")}.items()}
for d_ in D_.values(): os.makedirs(d_, exist_ok=True)
B30 = os.path.join(OUT, T("Puente Bailey.b30", "Bailey bridge.b30"))

SHEETS = [T("01 Planta y emplazamiento", "01 Plan and site"), T("02 Alzado", "02 Elevation"), T("03 Sección transversal", "03 Cross section"),
          T("04 Celosía de cálculo", "04 Analysis truss"), T("05 Cargas (ELU 1)", "05 Loads (ULS 1)"), T("06 Axiles (ELU 1)", "06 Axial forces (ULS 1)"),
          T("07 Cortantes (ELU 2)", "07 Shear forces (ULS 2)"), T("08 Flectores (ELU 1)", "08 Bending moments (ULS 1)"),
          T("09 Deformada y reacciones (ELS)", "09 Deflected shape and reactions (SLS)"), T("10 Estribos", "10 Abutments")]
NSH = len(SHEETS)
calls = [call("POST", "/api/v1/projects", {"new": NAME})]
for i, fn in enumerate([plan_site, plan_elevation, plan_section, plan_truss]):
    calls.append(call("POST", f"/api/v1/plans/{i}/draw", {"name": SHEETS[i], "json": fn()}))
by_id = {c[0]: c for c in COMBOS}
def set_loads(cid):
    gf, qf = FACT[cid]
    pl, dl = node_loads(gf, qf, by_id[cid][3])
    return call("PUT", f"/api/v1/plans/{P_TRUSS}/structure", {"e_gpa": 210, "supports": SUPPORTS, "hinges": [[round(x, 3), round(y, 3)] for x, y in HINGES],
                                                              "point_loads": pl, "line_loads": dl})
for cid in ("elu2", "els", "elu1"):
    calls.append(set_loads(cid))
    calls.append(call("GET", f"/api/v1/plans/{P_TRUSS}/structure", save=os.path.join(D_["data"], f"structure-{cid}.json")))
    calls.append(call("GET", f"/api/v1/plans/{P_TRUSS}/analyze", save=os.path.join(D_["data"], f"calc-{cid}.json")))
calls.append(call("POST", f"/api/v1/plans/{P_TRUSS}/analyze", {"draw": ["model"], "into": "new", "name": SHEETS[4]}))
calls.append(call("POST", f"/api/v1/plans/{P_TRUSS}/analyze", {"draw": ["N"], "into": "new", "name": SHEETS[5]}))
calls.append(set_loads("elu2"))
calls.append(call("POST", f"/api/v1/plans/{P_TRUSS}/analyze", {"draw": ["V"], "into": "new", "name": SHEETS[6]}))
calls.append(set_loads("elu1"))
calls.append(call("POST", f"/api/v1/plans/{P_TRUSS}/analyze", {"draw": ["M"], "into": "new", "name": SHEETS[7]}))
calls.append(set_loads("els"))
calls.append(call("POST", f"/api/v1/plans/{P_TRUSS}/analyze", {"draw": ["D", "R"], "into": "new", "name": SHEETS[8]}))
calls.append(set_loads("elu1"))   # la celosía de la obra se queda con el camión en el centro
def legend(k, lines):
    ents = [text(0, -2.4 - 0.75 * j, s_, 0.55 if j == 0 else 0.4) for j, s_ in enumerate(lines)]
    return call("POST", f"/api/v1/plans/{k}/draw", {"json": plan([layer("Textos", 7)], ents)})
truck_txt = T(f"camión de 30 t (ejes de 60, 120 y 120 kN) con impacto ×{num(IMPACT)}, medio camión por lado", f"30 t truck (60, 120 and 120 kN axles) with ×{num(IMPACT)} impact, half the truck per side")
calls.append(legend(4, [T(f"Cargas de la combinación ELU 1: {by_id['elu1'][2]}", f"Loads of combination ULS 1: {by_id['elu1'][2]}"),
                        T(f"G: paneles {num(G_PANELS)}, tablero {num(G_DECK)} y traviesas {num(G_TRANS / HP)} kN/m por lado: {num(G_LINE)} kN/m en el cordón inferior",
                          f"G: panels {num(G_PANELS)}, deck {num(G_DECK)} and transoms {num(G_TRANS / HP)} kN/m per side: {num(G_LINE)} kN/m on the bottom chord"),
                        T(f"Q: {num(Q_UNIF)} kN/m² en la calzada ({num(Q_UNIF * ROAD / 2)} kN/m por lado) y el {truck_txt}, con el tándem en el centro",
                          f"Q: {num(Q_UNIF)} kN/m² on the roadway ({num(Q_UNIF * ROAD / 2)} kN/m per side) and the {truck_txt}, tandem at midspan"),
                        T(f"Repartida: 1,35 × {num(G_LINE)} + 1,50 × {num(Q_UNIF * ROAD / 2)} = {num(1.35 * G_LINE + 1.5 * Q_UNIF * ROAD / 2)} kN/m; los ejes, en los nudos de las traviesas",
                          f"Distributed: 1.35 × {num(G_LINE)} + 1.50 × {num(Q_UNIF * ROAD / 2)} = {num(1.35 * G_LINE + 1.5 * Q_UNIF * ROAD / 2)} kN/m; the axles at the transom nodes")]))
calls.append(legend(5, [T("Axiles en kN · ELU 1: camión en el centro", "Axial forces in kN · ULS 1: truck at midspan"),
                        T("En rojo, tracción (+); en azul, compresión (−).", "Red: tension (+); blue: compression (−).")]))
calls.append(legend(6, [T("Cortantes en kN · ELU 2: camión junto al apoyo", "Shear forces in kN · ULS 2: truck near the bearing")]))
calls.append(legend(7, [T("Flectores en kN·m · ELU 1: camión en el centro", "Bending moments in kN·m · ULS 1: truck at midspan"),
                        T("Los cordones son continuos dentro de cada panel; los pasadores, rótulas.", "Chords are continuous within each panel; the pins are hinges.")]))
calls.append(legend(8, [T("Deformada (exagerada) y reacciones en kN · ELS: G + Q", "Deflected shape (exaggerated) and reactions in kN · SLS: G + Q"),
                        T(f"Flecha admisible: L/300 = {num(L * 1000 / 300, 1)} mm.", f"Allowable deflection: L/300 = {num(L * 1000 / 300, 1)} mm.")]))
calls.append(call("POST", f"/api/v1/plans/{P_ABUT}/draw", {"name": SHEETS[9], "json": plan_abutment()}))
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
calls.append(call("PATCH", "/api/v1/schedule", {"start": "2027-06-07", "week": "1111100", "hours_per_day": 8, "crew": 2}))
SCHED = {   # el puente se monta en la orilla mientras curan los estribos; se lanza cuando están los apoyos
    "01.001": (2, []), "01.002": (4, [("01.001", "FS", 0)]),
    "02.001": (1, [("01.002", "FS", 0)]), "02.002": (3, [("02.001", "FS", 0)]), "02.003": (6, [("02.002", "FS", 2)]),
    "02.004": (2, [("02.003", "FS", 7)]), "02.005": (2, [("02.003", "FS", 3)]), "02.006": (1, [("02.005", "FS", 0)]), "01.003": (3, [("02.006", "FS", 0)]),
    "03.001": (8, [("02.002", "SS", 0)]), "03.002": (8, [("03.001", "SS", 0)]), "03.003": (4, [("03.001", "SS", 4)]), "03.004": (1, [("03.001", "FS", 0)]),
    "03.005": (3, [("03.001", "SS", 3)]), "03.013": (4, [("03.001", "SS", 4)]), "03.009": (3, [("03.001", "SS", 4)]), "03.010": (2, [("03.005", "FS", 0)]), "03.011": (1, [("03.005", "FS", 0)]),
    "03.012": (3, [("03.010", "FS", 0), ("03.011", "FS", 0), ("03.004", "FS", 0), ("03.009", "FS", 0), ("03.013", "FS", 0), ("02.004", "FS", 0)]),
    "03.006": (2, [("03.012", "FS", 0)]), "03.007": (3, [("03.006", "FS", 0)]), "03.008": (1, [("03.007", "FS", 0)]),
    "04.001": (3, [("01.003", "FS", 0)]), "04.002": (2, [("04.001", "FS", 0)]), "04.003": (1, [("04.002", "FS", 0)]), "04.004": (1, [("04.002", "FS", 0)]),
    "05.001": (1, [("03.008", "FS", 0), ("04.003", "FS", 0), ("04.004", "FS", 0)]),
    "05.002": (0, []), "05.003": (0, []),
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
    for code in ("05.002", "05.003"):
        c2.append(call("PATCH", f"/api/v1/schedule/{code}", {"duration": days, "predecessors": [{"code": "01.001", "type": "SS", "lag": 0}]}))
    c2.append(call("POST", "/api/v1/save", {"path": B30}))
    c2.append(call("POST", "/api/v1/export", {"format": "plans-pdf", "plans": list(range(NSH)), "path": os.path.join(D_["planos"], T("Planos", "Plans") + ".pdf")}))
    for i, name in enumerate(SHEETS):
        c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": i, "dpi": 120, "number": f"{i + 1:02d}/{NSH}", "path": os.path.join(D_["planos"], "png", f"{i + 1:02d}.png")}))
        c2.append(call("POST", "/api/v1/export", {"format": "dxf", "plan": i, "path": os.path.join(D_["planos"], "dxf", name + ".dxf")}))
    pres = T("Presupuesto", "Budget")
    for fmt_, ext in [("pdf", "pdf"), ("report-xlsx", "xlsx"), ("bc3", "bc3"), ("docx", "docx"), ("pptx", "pptx"), ("apu-pdf", "pdf")]:
        nm = pres + (T(" (análisis de precios)", " (unit price analysis)") if fmt_ == "apu-pdf" else T(" (informe)", " (report)") if fmt_ == "report-xlsx" else "")
        c2.append(call("POST", "/api/v1/export", {"format": fmt_, "path": os.path.join(D_["pres"], nm + "." + ext)}))
    c2.append(call("POST", "/api/v1/export", {"format": "xlsx", "path": os.path.join(D_["pres"], pres + " (BIM30 Excel).xlsx")}))
    c2.append(call("POST", "/api/v1/export", {"format": "schedule-xml", "path": os.path.join(D_["prog"], T("Programación", "Schedule") + ".xml")}))
    for it in ITEMS:
        linked = sorted({m["plan"] for m in it["meas"] if "plan" in m})
        if not linked: continue
        c2.append(call("GET", f"/api/v1/items/{it['code']}", save=os.path.join(D_["data"], "items", it["code"] + ".json")))
        for p in linked:
            c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": p, "item": it["code"], "dpi": 80, "number": f"{p + 1:02d}/{NSH}",
                                                      "path": os.path.join(D_["data"], "items", f"{it['code']}-{p + 1:02d}.png")}))
    c2.append(call("GET", "/api/v1/schedule", save=os.path.join(D_["data"], "schedule.json")))
    c2.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D_["data"], "tree.json")))
    c2.append(call("POST", "/api/v1/render", {"plan": 10, "yaw": -38, "pitch": 18, "zoom": 2.1,
                                              "snapshot": os.path.join(D_["render"], T("Vista 3D del modelo", "3D model view") + ".png")}))
    c2.append(call("GET", "/api/v1/project", save=os.path.join(D_["data"], "project.json")))
    c2.append(call("GET", "/api/v1/plans", save=os.path.join(D_["data"], "plans.json")))
    return c2

meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D_, "plans": SHEETS, "script": "puente_bailey.py",
        "about": T("Puente de paneles tipo Bailey de 30,48 m sobre un río, diseñado para este ejemplo: los planos, el cálculo\nde la celosía, el presupuesto y la programación son propios.",
                   "30.48 m Bailey-type panel bridge over a river, designed for this example: the drawings, the truss analysis,\nthe budget and the schedule are our own."),
        "plans_text": T("diez láminas A3 (cinco, el cálculo): PDF de todas, cada una en PNG y en DXF", "ten A3 sheets (five of them, the analysis): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria descriptiva y de cálculo (Word) y el cálculo barra a barra (Excel)", "the project description and calculations (Word) and the member-by-member analysis (Excel)"),
        "built": {"ground": round(L * ROAD, 2)},
        "areas": [[T("Calzada del puente", "Bridge roadway"), round(L * ROAD, 2)], [T("Rampas de acceso", "Approach ramps"), round(2 * 14.1 * 4.0, 2)],
                  [T("Luz entre apoyos", "Span between bearings") + " (m)", round(L, 2)]]}
json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)

if len(sys.argv) > 3 and sys.argv[3] == "build2":
    json.dump({"calls": build2()}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build2")
elif len(sys.argv) <= 3:
    print("ok", len(calls), "llamadas;", OUT, f"G paneles {G_PANELS:.2f} kN/m, tablero {G_DECK:.2f} kN/m por lado")

# ------------------------------------------------------------------ segunda pasada: la memoria y los cuadros
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"
def pct(v): return num(100 * v, 0) + " %"

def calc_data():
    dd = D_["data"]
    calc = {c[0]: json.load(open(os.path.join(dd, f"calc-{c[0]}.json"))) for c in COMBOS}
    names = {"ch": T("Cordones superior e inferior (reforzados)", "Top and bottom chords (reinforced)"), "mid": T("Cordón intermedio", "Middle chord"),
             "web": T("Montantes y diagonales", "Verticals and diagonals")}
    def kind(m):
        if abs(m["from"][1] - m["to"][1]) > 1e-3: return "web"
        return "mid" if abs(m["from"][1] - PH) < 1e-3 else "ch"
    groups = {}
    for cid in ("elu1", "elu2"):
        for m in calc[cid]["members"]:
            g = groups.setdefault(kind(m), {"name": names[kind(m)], "section": m["section"], "ratio": 0, "combo": "", "n_max": 0, "n_min": 0, "m_max": 0})
            g["n_max"] = max(g["n_max"], m["n_max"]); g["n_min"] = min(g["n_min"], m["n_min"]); g["m_max"] = max(g["m_max"], m["m_max"])
            if m.get("steel_ratio", 0) > g["ratio"]: g["ratio"], g["combo"] = m["steel_ratio"], cid
    return calc, [groups[k] for k in ("ch", "mid", "web") if k in groups]

if len(sys.argv) > 3 and sys.argv[3] == "check":
    calc, groups = calc_data()
    for c in COMBOS: print(c[0], calc[c[0]]["summary"], calc[c[0]]["classification"])
    for g in groups: print(g)

if len(sys.argv) > 3 and sys.argv[3] == "docs":
    dd = D_["data"]
    sch = json.load(open(os.path.join(dd, "schedule.json")))
    tree = json.load(open(os.path.join(dd, "tree.json")))
    prj = json.load(open(os.path.join(dd, "project.json")))
    calc, groups = calc_data()
    pem = tree["amount"]
    weeks = round(sch["working_days"] / 5)
    cn = {c[0]: c for c in COMBOS}
    els = calc["els"]["summary"]
    lim = L * 1000 / 300
    reac = calc["els"]["reactions"]
    ry = max(abs(r["ry"]) for r in reac)            # por lado
    w_ab = (FOOT[0] * FOOT[1] * FOOT[2] + 1.0 * 6.4 * 2.6 + 2 * 3.0 * 0.4 * 2.6) * 25
    sigma = (2 * ry + w_ab) / (FOOT[0] * FOOT[1])
    n_pan = NB * ST * 4
    md = [f"# {T('Memoria descriptiva y de cálculo', 'Project description and structural calculations')}", "", f"## {NAME}", "",
          T("Obra de ejemplo de BIM30. Toda la obra (planos, cálculo de la celosía, presupuesto, programación y estos documentos) se ha hecho con la propia app, por su API.",
            "BIM30 sample project. The whole project (drawings, truss analysis, budget, schedule and these documents) was made with the app itself, through its API."), "",
          f"## 1. {T('Objeto', 'Purpose')}", "",
          T(f"Puente de paneles tipo Bailey de {num(L)} m de luz y un carril de {num(ROAD)} m para cruzar un río, con estribos de hormigón armado y rampas de acceso. "
            "Es un puente desmontable, que se monta en la orilla y se lanza sobre el cauce sin apoyos intermedios. Esta memoria describe la obra, justifica la celosía y resume su presupuesto y su plazo.",
            f"Bailey-type panel bridge with a {num(L)} m span and a single {num(ROAD)} m lane to cross a river, with reinforced concrete abutments and approach ramps. "
            "It is a demountable bridge, assembled on the bank and launched over the river with no intermediate supports. This report describes the works, justifies the truss and summarises its budget and schedule."), "",
          f"## 2. {T('Descripción', 'Description')}", "",
          f"- {T('Celosías', 'Trusses')}: " + T(f"doble-doble reforzado: dos celosías de dos pisos a cada lado, {NB} paneles de {num(PL, 3)} × {num(PH)} m por piso ({n_pan} paneles), unidos con pasadores; los pisos, con pernos de cordón; cordones de refuerzo arriba y abajo; postes extremos en los apoyos.",
                                               f"double-double reinforced: two two-storey trusses on each side, {NB} panels of {num(PL, 3)} × {num(PH)} m per storey ({n_pan} panels), joined with pins; the storeys with chord bolts; chord reinforcement top and bottom; end posts at the bearings."),
          f"- {T('Tablero', 'Deck')}: " + T(f"{NN} traviesas cada {num(HP, 3)} m sobre los cordones inferiores, seis líneas de largueros, tablero de madera tratada de 10 cm y guardalados; tirantes en cruz y bastidores de arriostramiento.",
                                            f"{NN} transoms every {num(HP, 3)} m on the bottom chords, six stringer lines, 10 cm treated timber decking and ribbands; crossed sway braces and bracing frames."),
          f"- {T('Estribos', 'Abutments')}: " + T(f"de hormigón armado HA-30: zapata de {num(FOOT[0])} × {num(FOOT[1])} × {num(FOOT[2])} m, alzado de 1,00 m y aletas de 0,40 m, con placas de asiento y apoyos de neopreno, impermeabilización y dren en el trasdós.",
                                                f"C30 reinforced concrete: {num(FOOT[0])} × {num(FOOT[1])} × {num(FOOT[2])} m footing, 1.00 m wall and 0.40 m wing walls, with base plates and elastomeric bearings, waterproofing and a drain behind."),
          f"- {T('Accesos', 'Approaches')}: " + T("rampas de terraplén con firme de zahorra, barrera de seguridad y señal de limitación de masa de 30 t en cada lado.",
                                                  "embankment ramps with a crushed aggregate pavement, a safety barrier and a 30 t weight limit sign on each side."), "",
          f"## 3. {T('Cálculo de la celosía', 'Truss analysis')}", "",
          T("La celosía de un lado (plano 04) se ha calculado con la pestaña Estructura de la app: un cálculo elástico de primer orden en el plano, por el método de la rigidez. "
            f"Cada barra representa las dos celosías del lado: los cordones de arriba y de abajo, {S_CH} (dos UPN 100 por celosía y dos de refuerzo), y el intermedio, {S_MID} (los dos pisos atornillados); montantes y diagonales, {S_WEB}. "
            "Los cordones son continuos dentro de cada panel y los pasadores de las uniones son rótulas. Apoyo fijo a un lado y móvil al otro. "
            "Las barras se comprueban con acero S275 (γM0 = 1,05), a tracción, a pandeo (curva b, con la longitud entre nudos y el radio de giro del eje fuerte de cada perfil, porque van separados y unidos) y a flexión. "
            "Es un predimensionado: el puente real lo firma un técnico con las tablas del fabricante de los paneles.",
            "One side's truss (plan 04) was analysed with the app's Structure tab: a first-order elastic plane analysis with the stiffness method. "
            f"Each bar stands for the side's two trusses: the top and bottom chords, {S_CH} (two UPN 100 per truss plus two reinforcing), and the middle one, {S_MID} (the two storeys bolted together); verticals and diagonals, {S_WEB}. "
            "Chords are continuous within each panel and the pins at the joints are hinges. Pinned bearing on one end, sliding on the other. "
            "Members are checked with S275 steel (γM0 = 1.05) for tension, buckling (curve b, with the length between nodes and each profile's strong-axis radius, since they are spaced and joined) and bending. "
            "It is a preliminary design: the real bridge is signed by an engineer using the panel manufacturer's tables."), "",
          f"### 3.1 {T('Acciones (por lado)', 'Actions (per side)')}", "",
          f"| {T('Acción', 'Action')} | {T('Valor', 'Value')} |", "|---|---|",
          f"| {T('Paneles, pasadores y bastidores', 'Panels, pins and bracing frames')} | {num(G_PANELS)} kN/m |",
          f"| {T('Largueros, tablero y guardalados', 'Stringers, decking and ribbands')} | {num(G_DECK)} kN/m |",
          f"| {T('Traviesas', 'Transoms')} | {num(G_TRANS)} kN {T('por nudo', 'per node')} · {num(G_TRANS / HP)} kN/m |",
          f"| **{T('Peso propio, en el cordón inferior', 'Self-weight, on the bottom chord')}** | **{num(G_LINE)} kN/m** |",
          f"| {T('Camión de 30 t (medio por lado)', '30 t truck (half per side)')} | 30 + 60 + 60 kN × {num(IMPACT)} {T('de impacto', 'impact')} |",
          f"| {T('Sobrecarga uniforme', 'Uniform live load')} | {num(Q_UNIF)} kN/m² · {num(Q_UNIF * ROAD / 2)} kN/m |", "",
          f"### 3.2 {T('Combinaciones y resultados', 'Combinations and results')}", "",
          f"| {T('Combinación', 'Combination')} | {T('Fórmula', 'Formula')} | {T('Tracción máx.', 'Max. tension')} | {T('Compresión máx.', 'Max. compression')} | {T('Cortante máx.', 'Max. shear')} | {T('Flector máx.', 'Max. moment')} | {T('Aprovechamiento', 'Utilisation')} |",
          "|---|---|---:|---:|---:|---:|---:|"]
    for cid in ("elu1", "elu2", "els"):
        sm = calc[cid]["summary"]
        md.append(f"| {cn[cid][1]} | {cn[cid][2]} | {num(sm['n_max'], 1)} kN | {num(sm['n_min'], 1)} kN | {num(sm['v_max'], 1)} kN | {num(sm['m_max'], 1)} kN·m | {pct(sm.get('steel_ratio_max', 0))} |")
    md += ["", T(f"La celosía es {calc['elu1']['classification'].lower()}: {calc['elu1']['summary']['bars']} barras y {calc['elu1']['summary']['nodes']} nudos.",
                 f"The truss is {calc['elu1']['classification'].lower()}: {calc['elu1']['summary']['bars']} bars and {calc['elu1']['summary']['nodes']} nodes."), "",
           f"### 3.3 {T('Comprobación de las barras', 'Member checks')}", "",
           f"| {T('Barras', 'Members')} | {T('Sección', 'Section')} | {T('Tracción máx.', 'Max. tension')} | {T('Compresión máx.', 'Max. compression')} | {T('Aprovechamiento', 'Utilisation')} | {T('Manda', 'Governing')} |", "|---|---|---:|---:|---:|---|"]
    for gr in groups:
        md.append(f"| {gr['name']} | {gr['section']} | {num(gr['n_max'], 1)} kN | {num(gr['n_min'], 1)} kN | {pct(gr['ratio'])} | {cn[gr['combo']][1] if gr['combo'] else '—'} |")
    md += ["", T("Todas las barras cumplen (aprovechamiento por debajo del 100 %).", "Every member passes (utilisation below 100 %)."), "",
           f"### 3.4 {T('Flecha', 'Deflection')}", "",
           T(f"Con G + Q (ELS), la flecha máxima es de {num(els['deflection_max_mm'], 1)} mm, por debajo de L/300 = {num(lim, 1)} mm. A esta flecha elástica se suma la holgura de los pasadores, que se recoge con contraflecha al montar.",
             f"Under G + Q (SLS) the maximum deflection is {num(els['deflection_max_mm'], 1)} mm, below L/300 = {num(lim, 1)} mm. The pin clearance adds to this elastic deflection and is taken up with camber during assembly."), "",
           f"### 3.5 {T('Reacciones y estribos', 'Reactions and abutments')}", "",
           f"| {T('Combinación', 'Combination')} | {T('Apoyo', 'Bearing')} | Rx (kN) | Ry (kN) |", "|---|---|---:|---:|"]
    for cid in ("elu1", "elu2", "els"):
        for k, r in enumerate(calc[cid]["reactions"]):
            md.append(f"| {cn[cid][1]} | {T('Izquierdo', 'Left') if k == 0 else T('Derecho', 'Right')} | {num(r['rx'], 1)} | {num(r['ry'], 1)} |")
    md += ["", T(f"Estribo con la carga de servicio de los dos lados: (2 × {num(ry, 1)} kN + {num(w_ab, 1)} kN de su peso) / {num(FOOT[0] * FOOT[1])} m² = {num(sigma, 1)} kPa, por debajo de los 200 kPa admisibles del terreno.",
                 f"Abutment under the service load of both sides: (2 × {num(ry, 1)} kN + {num(w_ab, 1)} kN self-weight) / {num(FOOT[0] * FOOT[1])} m² = {num(sigma, 1)} kPa, below the 200 kPa allowable bearing pressure."), "",
           T("Los diagramas de axiles, cortantes y flectores, la deformada y las reacciones están en los planos 05 a 09, dibujados por la app desde el cálculo.",
             "The axial, shear and bending diagrams, the deflected shape and the reactions are in plans 05 to 09, drawn by the app from the analysis."), "",
           f"## 4. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Presupuesto de ejecución material', 'Construction cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Presupuesto de contrata (con gastos generales y beneficio)', 'Contract price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T(f"Repercusión: {money(pem / (L * ROAD))} por m² de calzada. Precios orientativos, con los paneles comprados (no alquilados).",
             f"Cost per m² of roadway: {money(pem / (L * ROAD))}. Indicative prices, with the panels bought (not hired)."), "",
           f"## 5. {T('Plazo de ejecución', 'Construction schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables (unas {weeks} semanas). El puente se monta en la orilla mientras cura el hormigón de los estribos y se lanza cuando están las placas de asiento.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days (about {weeks} weeks). The bridge is assembled on the bank while the abutment concrete cures and is launched once the base plates are in."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 6. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D_['planos'])}: {T('diez láminas A3 en PDF, PNG y DXF (cinco, el cálculo)', 'ten A3 sheets as PDF, PNG and DXF (five of them, the analysis)')}.",
           f"- {os.path.basename(D_['render'])}: {T('la vista 3D del modelo', 'the 3D model view')}.",
           f"- {os.path.basename(D_['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D_['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D_['docs'])}: {T('esta memoria y el cálculo barra a barra en Excel', 'this report and the member-by-member analysis in Excel')}.",
           f"- {os.path.basename(B30)}: {T('la obra entera, que se abre con BIM30', 'the whole project, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md),
                                               "path": os.path.join(D_["docs"], T("Memoria descriptiva y de cálculo", "Project description and calculations") + ".docx")})]
    rows = []
    for cid in ("elu1", "elu2", "els"):
        for m in calc[cid]["members"]:
            rows.append([cn[cid][1], m["index"] + 1, m["section"], f"({num(m['from'][0])}; {num(m['from'][1])})", f"({num(m['to'][0])}; {num(m['to'][1])})",
                         round(m["length"], 3), round(m["n_max"], 2), round(m["n_min"], 2), round(m["v_max"], 2), round(m["m_max"], 2), round(m.get("steel_ratio", 0) * 100, 1)])
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T("Cálculo de la celosía de un lado: esfuerzos y aprovechamiento de cada barra", "One side's truss analysis: forces and utilisation of every member"),
                                                   "sheet": T("Barras", "Members"),
                                                   "columns": [T("Combinación", "Combination"), T("Barra", "Member"), T("Sección", "Section"), T("Desde", "From"), T("Hasta", "To"), T("Longitud (m)", "Length (m)"),
                                                               T("Tracción (kN)", "Tension (kN)"), T("Compresión (kN)", "Compression (kN)"), T("Cortante (kN)", "Shear (kN)"), T("Flector (kN·m)", "Moment (kN·m)"), T("Aprovechamiento (%)", "Utilisation (%)")],
                                                   "rows": rows, "path": os.path.join(D_["docs"], T("Cálculo de la celosía", "Truss analysis") + ".xlsx")}))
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
    meta["analysis"] = {"combos": [{"id": c[0], "name": c[1], "formula": c[2], "summary": calc[c[0]]["summary"], "classification": calc[c[0]]["classification"]} for c in COMBOS],
                        "groups": groups, "deflection_limit_mm": round(lim, 1),
                        "loads_text": T(f"Cargas por lado: peso propio {num(G_LINE)} kN/m (paneles, tablero y traviesas) en el cordón inferior, {num(Q_UNIF)} kN/m² en la calzada y un camión de 30 t con impacto ×{num(IMPACT)}, con los ejes en los nudos.",
                                        f"Loads per side: self-weight {num(G_LINE)} kN/m (panels, deck and transoms) on the bottom chord, {num(Q_UNIF)} kN/m² on the roadway and a 30 t truck with ×{num(IMPACT)} impact, its axles at the nodes."),
                        "reactions": calc["elu1"]["reactions"], "sheets": [4, 5, 6, 7, 8]}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
