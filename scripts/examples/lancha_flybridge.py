#!/usr/bin/env python3
"""Obra de ejemplo 5: una lancha de 12,40 m con flybridge, de la construcción en el astillero a la botadura.

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que hacen la obra entera con la propia
app: los planos (perfil, cubierta, flybridge, distribución de las dos cubiertas, plano de formas,
sección maestra y estructura, cámara de máquinas, instalaciones y la curva de velocidad), el modelo
3D, el presupuesto medido desde los planos, la programación de la construcción y la memoria con los
cálculos de arquitectura naval (carena, estabilidad inicial, pesos, velocidad y autonomía).

    python3 scripts/examples/lancha_flybridge.py <carpeta de salida> <idioma es|en>
    python3 scripts/examples/lancha_flybridge.py <carpeta de salida> <idioma es|en> build2
    python3 scripts/examples/lancha_flybridge.py <carpeta de salida> <idioma es|en> docs
"""
import json, math, os, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "lancha-flybridge"
NAME = T("Lancha de 12,40 m con flybridge", "12.40 m flybridge motor yacht")

# ------------------------------------------------------------------ el casco (metros; x desde el espejo hacia proa, y a babor, z desde la flotación)
LOA, BH = 12.40, 2.025      # eslora del casco y semimanga en la cubierta
XB, XC = 6.6, 11.2          # donde la cubierta empieza a cerrarse y donde el pantoque llega a la roda
ZK = -0.70                  # la quilla (el casco, sin apéndices)
PLAT = 0.90                 # la plataforma de baño, a popa del espejo
def ysh(x):
    if x <= XB: return BH * (0.955 + 0.045 * x / XB)
    t = (x - XB) / (LOA - XB)
    return BH * math.sqrt(max(0.0, 1 - t ** 2.1))
def ych(x):
    if x <= 6.2: return 1.80 * (0.97 + 0.03 * x / 6.2)
    t = (x - 6.2) / (XC - 6.2)
    return 1.80 * math.sqrt(max(0.0, 1 - t ** 2)) if t < 1 else 0.0
def zsh(x): return 1.30 + 0.75 * (x / LOA) ** 1.8
def zch(x): return -0.16 + 0.78 * max(0.0, (x - 4.8) / (XC - 4.8)) ** 1.7 if x < XC else 0.62
def zk(x): return ZK if x <= 6.8 else ZK + (zsh(LOA) - ZK) * ((x - 6.8) / (LOA - 6.8)) ** 3.0
def half(x, z):
    """La semimanga del casco a la altura z en la sección x (0 por debajo de la quilla o por encima de la cubierta)."""
    k, c, s_ = zk(x), zch(x), zsh(x)
    yc, ys = ych(x), ysh(x)
    if z < k or z > s_: return 0.0
    if yc <= 1e-6 or c <= k: return ys * (z - k) / max(1e-6, s_ - k)
    if z <= c: return yc * (z - k) / (c - k)
    return yc + (ys - yc) * (z - c) / (s_ - c)
def integ(f, a, b, n=240):
    h = (b - a) / n
    return sum(f(a + (i + 0.5) * h) for i in range(n)) * h
def sec_area(x, zw=0.0, n=48):
    k = zk(x)
    if zw <= k: return 0.0
    h = (zw - k) / n
    return 2 * sum(half(x, k + (i + 0.5) * h) for i in range(n)) * h
def sec_zmom(x, zw=0.0, n=48):
    k = zk(x)
    if zw <= k: return 0.0
    h = (zw - k) / n
    return 2 * sum((k + (i + 0.5) * h) * half(x, k + (i + 0.5) * h) for i in range(n)) * h
def girth(x, ztop=None):
    """El contorno mojado de media sección por dos, de la quilla a ztop (o a la cubierta)."""
    k, c, s_ = zk(x), zch(x), zsh(x)
    yc, ys = ych(x), ysh(x)
    top = s_ if ztop is None else min(ztop, s_)
    if top <= k: return 0.0
    if yc <= 1e-6 or c <= k:
        return 2 * math.hypot(ys * (top - k) / (s_ - k), top - k)
    if top <= c: return 2 * math.hypot(yc * (top - k) / (c - k), top - k)
    return 2 * (math.hypot(yc, c - k) + math.hypot((ys - yc) * (top - c) / (s_ - c), top - c))

# la carena en la flotación de proyecto (z = 0), con la lancha a plena carga
VOL = integ(sec_area, 0, LOA)
DISP = VOL * 1.025                          # t
XS_WL = [i * 0.01 for i in range(int(LOA * 100) + 1) if half(i * 0.01, 0.0) > 0]
LWL = max(XS_WL) - min(XS_WL)
BWL = 2 * max(half(x, 0.0) for x in XS_WL)
AWP = integ(lambda x: 2 * half(x, 0.0), 0, LOA)
IT = integ(lambda x: 2 / 3 * half(x, 0.0) ** 3, 0, LOA)
LCB = integ(lambda x: x * sec_area(x), 0, LOA) / VOL
ZB = integ(sec_zmom, 0, LOA) / VOL
BM = IT / VOL
WS = integ(lambda x: girth(x, 0.0), 0, LOA)            # superficie mojada
HULL_S = integ(girth, 0, LOA)                           # fondo y costados
DECK_A = integ(lambda x: 2 * ysh(x), 0, LOA)            # la planta de la cubierta
F_HULL = round(HULL_S / DECK_A, 3)                      # superficie del casco por m² de planta
F_WS = round(WS / DECK_A, 3)
DEADRISE = math.degrees(math.atan((zch(0) - zk(0)) / ych(0)))

# los niveles
Z_COCK, Z_SAL, Z_LOW, Z_ROOF, Z_FLY, Z_HT = 0.62, 0.78, -0.40, 2.85, 2.95, 5.05
Z_FWD, Z_BUNK = 0.05, 0.60                  # el suelo del camarote de proa y la altura de las camas (el contorno de la cubierta inferior)
X_COCK, X_SAL = 3.20, 8.60                  # la bañera llega a 3,20; el salón, de 3,20 a 8,60
X_ER0, X_ER1 = 1.30, 5.60                   # la cámara de máquinas
X_CAB = 8.80                                # el mamparo del camarote de proa
X_COL = 11.00                               # el mamparo de colisión
FLY0, FLY1, FLYH = 0.40, 7.60, 1.85         # el flybridge: de 0,40 a 7,60 y 1,85 de semimanga
HT0, HT1 = 0.90, 4.60                       # el hardtop
P_KW, N_ENG = 370, 2                        # dos motores diésel de 370 kW
FUEL_L, WATER_L, HOLD_L = 1200, 400, 100

def dh_half(x):
    """La semimanga de la superestructura (el salón): la cubierta menos el pasillo lateral."""
    return max(0.0, ysh(x) - 0.38)

# ------------------------------------------------------------------ las entidades
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def pline(pts, l, closed=True, hz=0, z=0, mat=None, g=None, c=None):
    e = {"t": "polyline", "p": P(pts), "l": l}
    if closed: e["cl"] = True
    if hz: e["hz"] = round(hz, 3)
    if z: e["z"] = round(z, 3)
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
def circle(x, y, r, l, g=None, hz=0, z=0, mat=None):
    e = {"t": "circle", "p": P([(x, y)]), "r": r, "l": l}
    if g: e["g"] = g
    if hz: e["hz"] = round(hz, 3)
    if z: e["z"] = round(z, 3)
    if mat: e["mt"] = mat
    return e
def dim(a, b, through, l="Cotas"): return {"t": "dim", "p": P([a, b, through]), "l": l}
def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
def box(cx, cy, w, d): return rect(cx - w / 2, cy - d / 2, cx + w / 2, cy + d / 2)
def plan(layers, ents, message=""): return {"message": message, "ops": layers + [{"op": "add", "entities": ents}]}
def num(v, d=2):
    s = f"{v:,.{d}f}"
    return s.replace(",", "X").replace(".", ",").replace("X", ".") if ES else s
def frange(a, b, step):
    n = max(1, int(round(abs(b - a) / step)))
    return [a + (b - a) * i / n for i in range(n + 1)]

# los nombres BIM de los objetos que se cuentan
B_ENGINE = T("Motor diésel", "Diesel engine")
B_PROP = T("Hélice", "Propeller")
B_RUDDER = T("Timón", "Rudder")
B_STRUT = T("Arbotante", "Shaft strut")
B_FUEL = T("Depósito de combustible", "Fuel tank")
B_GEN = T("Grupo electrógeno", "Generator")
B_FAN = T("Ventilador de la cámara de máquinas", "Engine room fan")
B_SEACOCK = T("Grifo de fondo", "Seacock")
B_FIRE = T("Extinción automática", "Fixed fire extinguisher")
B_BULK = T("Mamparo estructural", "Structural bulkhead")
B_FLOOR = T("Varenga", "Floor")
B_PANEL = T("Cuadro eléctrico", "Electrical panel")
B_BATT = T("Batería", "Battery")
B_LIGHT = T("Punto de luz", "Light point")
B_WATER = T("Depósito de agua dulce", "Fresh water tank")
B_HOLD = T("Depósito de aguas negras", "Holding tank")
B_BILGE = T("Bomba de achique", "Bilge pump")
B_BED = T("Cama", "Berth")
B_GALLEY = T("Cocina", "Galley")
B_WC = T("Inodoro", "Toilet")
B_SHOWER = T("Ducha", "Shower")
B_BASIN = T("Lavabo", "Washbasin")
B_WINDOW = T("Ventana de la superestructura", "Deckhouse window")
B_WSCREEN = T("Parabrisas", "Windscreen")
B_PORT = T("Portillo del casco", "Hull port")
B_HATCH = T("Escotilla", "Deck hatch")
B_CLEAT = T("Cornamusa", "Cleat")
B_WINDLASS = T("Molinete", "Windlass")
B_HELM = T("Puesto de gobierno", "Helm station")
B_DOOR = T("Puerta corredera", "Sliding door")

# ------------------------------------------------------------------ contornos
def sheer_outline(x0=0.0, x1=LOA, off=0.0, step=0.1):
    """El contorno de la cubierta (de x0 a x1), cerrado por popa, con un margen hacia dentro."""
    xs = [x for x in frange(x0, x1, step)]
    port = [(x, max(0.0, ysh(x) - off)) for x in xs if ysh(x) - off > 0.02]
    if not port: return []
    return port + [(x, -y) for x, y in reversed(port)]
def level_outline(z, x0=0.0, x1=LOA, off=0.0, step=0.1):
    xs = frange(x0, x1, step)
    port = [(x, half(x, z) - off) for x in xs if half(x, z) - off > 0.02]
    if not port: return []
    return port + [(x, -y) for x, y in reversed(port)]
def profile_hull():
    """El perfil del casco: cubierta, roda, quilla y espejo."""
    top = [(x, zsh(x)) for x in frange(0, LOA, 0.2)]
    keel = [(x, zk(x)) for x in frange(LOA, 0, 0.2)]
    return top + keel

# ------------------------------------------------------------------ plano 01: el perfil exterior
WIN_SAL = [(3.55, 5.10), (5.35, 7.20)]       # las ventanas del salón (de x a x)
PORTS = [(6.3, 0.62), (7.3, 0.66), (9.3, 0.82), (10.0, 0.90)]   # portillos del casco: x y z del centro
def plan_profile():
    e = [pline(profile_hull(), "Casco", g=T("Casco", "Hull")),
         pline([(x, zch(x)) for x in frange(0, XC, 0.2)], "Pantoque", closed=False),
         pline([(x, 0.0) for x in (min(XS_WL), max(XS_WL))], "Flotación", closed=False),
         pline([(x, 0.18) for x in frange(0, LOA, 0.05) if half(x, 0.18) > 0], "Flotación", closed=False),
         pline(rect(-PLAT, 0.30, 0, 0.42), "Plataforma"),
         pline([(0, Z_COCK + 0.02), (0, zsh(0))], "Casco", closed=False)]
    # la superestructura: el salón, el parabrisas y el flybridge con su hardtop
    e += [pline([(X_COCK, zsh(X_COCK)), (X_COCK, Z_ROOF), (8.0, Z_ROOF), (X_SAL + 0.3, zsh(X_SAL + 0.3) + 0.25), (X_SAL + 0.3, zsh(X_SAL + 0.3))], "Superestructura", closed=False),
          pline([(7.55, Z_ROOF - 0.12), (8.0, Z_ROOF - 0.12), (X_SAL + 0.2, zsh(X_SAL + 0.3) + 0.36), (7.55, zsh(X_SAL) + 0.36)], "Ventanas", g=B_WSCREEN)]
    for x0, x1 in WIN_SAL:
        e.append(pline([(x0, 1.78), (x1, 1.78), (x1 - 0.15, 2.48), (x0 + 0.1, 2.48)], "Ventanas", g=B_WINDOW))
    for x, z in PORTS: e.append(pline([(x - 0.28, z - 0.07), (x + 0.28, z - 0.07), (x + 0.28, z + 0.07), (x - 0.28, z + 0.07)], "Portillos", g=B_PORT))
    e += [pline(rect(FLY0, Z_ROOF, FLY1, Z_FLY), "Flybridge"),
          pline([(FLY0, Z_FLY), (FLY0, Z_FLY + 0.55), (FLY1 - 0.3, Z_FLY + 0.55), (FLY1, Z_FLY + 0.25), (FLY1, Z_FLY)], "Flybridge", closed=False),
          pline([(6.95, Z_FLY + 0.50), (7.55, Z_FLY + 0.50), (7.35, Z_FLY + 0.88), (6.95, Z_FLY + 0.88)], "Ventanas"),
          pline(rect(HT0, HT_Z0 := Z_HT, HT1, Z_HT + 0.10), "Hardtop"),
          line((HT0 + 0.2, Z_FLY + 0.55), (HT0 + 0.2, Z_HT), "Hardtop"), line((HT1 - 0.4, Z_FLY + 0.55), (HT1 - 0.4, Z_HT), "Hardtop"),
          pline([(2.6, Z_HT + 0.10), (2.6, Z_HT + 0.45), (3.4, Z_HT + 0.45), (3.4, Z_HT + 0.10)], "Hardtop", closed=False)]   # el radar
    e += [line((x, zsh(x) + 0.02), (x, zsh(x) + 0.70), "Barandillas") for x in frange(X_SAL + 0.4, LOA - 0.25, 0.75)]
    e.append(pline([(x, zsh(x) + 0.70) for x in frange(X_SAL + 0.4, LOA - 0.25, 0.3)], "Barandillas", closed=False))
    # apéndices: el eje, el arbotante, la hélice y el timón
    e += [line((3.3, -0.42), (0.75, -0.85), "Ejes"), pline(box(1.35, -0.78, 0.08, 0.34), "Apéndices", g=B_STRUT),
          pline([(0.62, -0.55), (0.88, -0.55), (0.88, -1.16), (0.62, -1.16)], "Apéndices", g=B_PROP),
          pline([(0.05, -0.50), (0.45, -0.50), (0.45, -1.05), (0.05, -1.05)], "Apéndices", g=B_RUDDER)]
    e += [dim((-PLAT, -2.2), (LOA, -2.2), (0, -2.2)), dim((0, -1.85), (LOA, -1.85), (0, -1.85)), dim((min(XS_WL), -1.5), (max(XS_WL), -1.5), (0, -1.5)),
          dim((LOA + 0.6, -1.16), (LOA + 0.6, 0), (LOA + 1.2, 0)), dim((LOA + 0.6, 0), (LOA + 0.6, Z_HT + 0.45), (LOA + 1.6, 0)),
          text(-PLAT, Z_HT + 1.6, T("PERFIL EXTERIOR (ESTRIBOR)", "OUTBOARD PROFILE (STARBOARD)"), 0.42),
          text(-PLAT, Z_HT + 1.0, T(f"Eslora total {num(LOA + PLAT)} m (casco {num(LOA)} m) · manga {num(2 * BH)} m · calado {num(1.16)} m · desplazamiento a plena carga {num(DISP, 1)} t",
                                    f"Length overall {num(LOA + PLAT)} m (hull {num(LOA)} m) · beam {num(2 * BH)} m · draught {num(1.16)} m · full-load displacement {num(DISP, 1)} t"), 0.22),
          text(LOA + 1.7, -0.6, T("Calado", "Draught"), 0.18), text(LOA + 2.1, 1.2, T("Altura sobre la flotación", "Air draught"), 0.18, rot=90),
          text(1.0, -0.30, T("Flotación", "Waterline"), 0.16), text(6.0, 0.24, T("Línea de flotación pintada", "Boot top"), 0.13),
          text(-PLAT, 0.55, T("Plataforma de baño", "Swim platform"), 0.13), text(HT0 + 0.3, Z_HT + 0.62, T("Hardtop y radar", "Hardtop and radar"), 0.15),
          text(9.2, zsh(9.2) + 0.85, T("Barandilla de acero inoxidable", "Stainless steel rail"), 0.13)]
    return plan([layer("Casco", 7), layer("Pantoque", 8), layer("Flotación", 5), layer("Plataforma", 30), layer("Superestructura", 7), layer("Ventanas", 4),
                 layer("Portillos", 4), layer("Flybridge", 7), layer("Hardtop", 8), layer("Barandillas", 8), layer("Ejes", 1), layer("Apéndices", 1),
                 layer("Cotas", 5), layer("Textos", 7)], e, T("Perfil exterior", "Outboard profile"))
HT_Z0 = Z_HT

# ------------------------------------------------------------------ plano 02: la cubierta
CLEATS = [(0.35, 1.70), (0.35, -1.70), (6.9, 1.95), (6.9, -1.95), (11.4, 0.55), (11.4, -0.55)]
def deckhouse_outline():
    xs = frange(X_COCK, X_SAL, 0.2)
    port = [(x, dh_half(x)) for x in xs]
    return port + [(x, -y) for x, y in reversed(port)]
def plan_deck():
    e = [pline(sheer_outline(), "Casco", g=T("Casco", "Hull")),
         pline(sheer_outline(), "Cubierta"),
         pline(rect(-PLAT, -1.75, 0, 1.75), "Plataforma"),
         pline(sheer_outline(), "Regala", closed=False)]
    e.append(pline(sheer_outline(0, LOA, 0.0, 0.1)[:1] + [(0, -ysh(0))], "Regala", closed=False))   # (el espejo no lleva regala: solo los costados)
    e += [pline(rect(0.12, -ysh(0.1) + 0.12, X_COCK, ysh(0.1) - 0.12), "Bañera"),
          pline(deckhouse_outline(), "Superestructura"),
          pline(rect(FLY0, -FLYH, FLY1, FLYH), "Flybridge (contorno)"),
          pline(rect(HT0, -1.55, HT1, 1.55), "Hardtop (contorno)")]
    # la teca: la bañera, los pasillos y la plataforma
    e += [pline(rect(0.12, -ysh(0.1) + 0.12, X_COCK, ysh(0.1) - 0.12), "Teca"), pline(rect(-PLAT, -1.75, 0, 1.75), "Teca")]
    for sgn in (1, -1):
        xs = frange(X_COCK, X_SAL, 0.2)
        e.append(pline([(x, sgn * (ysh(x) - 0.06)) for x in xs] + [(x, sgn * dh_half(x)) for x in reversed(xs)], "Teca"))
    # la proa: solárium, escotillas, molinete y barandilla
    e += [pline([(8.95, -1.05), (10.35, -0.75), (10.35, 0.75), (8.95, 1.05)], "Tapicería"),
          pline(box(10.85, 0, 0.55, 0.55), "Escotillas", g=B_HATCH), pline(box(6.0, 0, 0.55, 0.55), "Escotillas", g=B_HATCH),
          pline(box(11.75, 0, 0.32, 0.42), "Equipo", g=B_WINDLASS), line((11.95, 0), (LOA + 0.35, 0), "Equipo")]
    for x, y in CLEATS: e.append(pline(box(x, y, 0.24, 0.08), "Equipo", g=B_CLEAT))
    for sgn in (1, -1):
        e.append(pline([(x, sgn * (ysh(x) - 0.04)) for x in frange(X_SAL - 2.0, LOA - 0.25, 0.2)], "Barandillas", closed=False))
    e += [dim((-PLAT, -2.6), (LOA, -2.6), (0, -3.1)), dim((XB, -ysh(XB)), (XB, ysh(XB)), (XB - 1.6, 0)),
          text(-PLAT, 3.6, T("PLANTA DE CUBIERTA", "DECK PLAN"), 0.42),
          text(-PLAT, 3.05, T("Bañera, pasillos y plataforma en teca · solárium en proa · el flybridge y el hardtop, a trazos", "Teak cockpit, side decks and platform · foredeck sunpad · flybridge and hardtop dashed"), 0.2),
          text(0.4, 0.3, T("Bañera", "Cockpit"), 0.2), text(9.05, 0.12, T("Solárium", "Sunpad"), 0.16), text(11.4, 0.35, T("Molinete", "Windlass"), 0.12)]
    return plan([layer("Casco", 7), layer("Cubierta", 8), layer("Regala", 8), layer("Plataforma", 30), layer("Bañera", 8), layer("Superestructura", 7),
                 layer("Flybridge (contorno)", 9), layer("Hardtop (contorno)", 9), layer("Teca", 30), layer("Tapicería", 6), layer("Escotillas", 4),
                 layer("Equipo", 1), layer("Barandillas", 8), layer("Cotas", 5), layer("Textos", 7)], e, T("Planta de cubierta", "Deck plan"))

# ------------------------------------------------------------------ plano 03: el flybridge
def plan_fly():
    e = [pline(rect(FLY0, -FLYH, FLY1, FLYH), "Flybridge", g=T("Flybridge", "Flybridge")),
         pline(rect(HT0, -1.55, HT1, 1.55), "Hardtop"),
         pline([(6.05, -1.35), (6.85, -1.35), (7.15, -0.95), (7.15, 0.2), (6.05, 0.2)], "Mobiliario", g=B_HELM),
         circle(6.6, -0.6, 0.20, "Mobiliario"),
         pline(rect(5.35, -1.25, 5.85, 0.1), "Tapicería"),
         pline(rect(4.6, 0.55, 7.25, 1.65), "Tapicería"),
         pline([(0.6, -1.65), (2.9, -1.65), (2.9, -1.2), (1.05, -1.2), (1.05, 1.2), (2.9, 1.2), (2.9, 1.65), (0.6, 1.65)], "Tapicería"),
         pline(box(1.95, 0, 1.1, 0.75), "Mobiliario"),
         pline(rect(3.5, -1.70, 4.35, -1.05), "Mobiliario", g=T("Mueble bar con nevera", "Wet bar with fridge")),
         pline(rect(3.3, 0.9, 4.3, 1.75), "Escalera")]
    for k in range(5): e.append(line((3.3, 0.9 + k * 0.17), (4.3, 0.9 + k * 0.17), "Escalera"))
    e.append(pline([(FLY0 + 0.05, FLYH - 0.05), (FLY1 - 0.05, FLYH - 0.05), (FLY1 - 0.05, -FLYH + 0.05), (FLY0 + 0.05, -FLYH + 0.05)], "Barandillas", closed=False))
    e += [dim((FLY0, -2.4), (FLY1, -2.4), (0, -2.8)), dim((FLY1 + 0.5, -FLYH), (FLY1 + 0.5, FLYH), (FLY1 + 1.0, 0)),
          text(FLY0, 3.0, T("FLYBRIDGE", "FLYBRIDGE"), 0.42),
          text(FLY0, 2.45, T("Puesto de gobierno con asiento doble, solárium, sofá en U con mesa, mueble bar y escalera a la bañera", "Helm with double seat, sunpad, U-shaped settee with table, wet bar and ladder to the cockpit"), 0.2),
          text(6.1, 0.35, T("Gobierno", "Helm"), 0.16), text(4.7, 1.75, T("Solárium", "Sunpad"), 0.14), text(1.1, 0.5, T("Mesa", "Table"), 0.14),
          text(3.35, 1.85, T("Escalera", "Ladder"), 0.14), text(3.5, -1.95, T("Bar", "Wet bar"), 0.14), text(HT0, 1.65, T("Hardtop (a trazos)", "Hardtop (dashed)"), 0.13)]
    return plan([layer("Flybridge", 7), layer("Hardtop", 9), layer("Mobiliario", 8), layer("Tapicería", 6), layer("Escalera", 8), layer("Barandillas", 8),
                 layer("Cotas", 5), layer("Textos", 7)], e, T("Flybridge", "Flybridge"))

# ------------------------------------------------------------------ plano 04: la cubierta principal (salón, cocina y gobierno interior)
def stairs(x0, y0, x1, y1, n, l="Escalera", along_x=True):
    e = [pline(rect(x0, y0, x1, y1), l)]
    for k in range(1, n):
        if along_x: e.append(line((x0 + (x1 - x0) * k / n, y0), (x0 + (x1 - x0) * k / n, y1), l))
        else: e.append(line((x0, y0 + (y1 - y0) * k / n), (x1, y0 + (y1 - y0) * k / n), l))
    return e
def plan_main():
    e = [pline(sheer_outline(), "Casco", g=T("Casco", "Hull")), pline(rect(-PLAT, -1.75, 0, 1.75), "Plataforma"),
         pline(deckhouse_outline(), "Mamparos")]
    e += [pline(rect(X_COCK + 0.05, -dh_half(X_COCK) + 0.06, X_SAL - 0.05, dh_half(X_COCK) - 0.06), "Suelos", g=T("Suelo del salón", "Saloon sole")),
          pline(rect(0.12, -ysh(0.1) + 0.12, X_COCK, ysh(0.1) - 0.12), "Suelos", g=T("Suelo de la bañera", "Cockpit sole"))]
    e += [pline(rect(X_COCK - 0.03, 0.05, X_COCK + 0.03, 1.40), "Puertas", g=B_DOOR),
          pline(rect(0.0, 1.15, 0.12, 1.65), "Puertas")]
    # la cocina en L a estribor, a popa
    e += [pline([(3.40, -1.62), (5.20, -1.62), (5.20, -1.02), (4.00, -1.02), (4.00, -0.35), (3.40, -0.35)], "Mobiliario", g=B_GALLEY),
          circle(4.35, -1.32, 0.11, "Mobiliario"), circle(4.65, -1.32, 0.11, "Mobiliario"), pline(box(3.70, -0.75, 0.38, 0.30), "Mobiliario"),
          pline(box(4.95, -1.32, 0.40, 0.45), "Mobiliario")]
    # el sofá en U con mesa a babor y el sofá a estribor
    e += [pline([(4.40, 1.65), (6.70, 1.65), (6.70, 0.85), (6.20, 0.85), (6.20, 1.20), (4.90, 1.20), (4.90, 0.70), (4.40, 0.70)], "Tapicería"),
          pline(box(5.55, 0.80, 1.05, 0.60), "Mobiliario"),
          pline(rect(5.50, -1.62, 7.00, -1.12), "Tapicería")]
    # el gobierno interior a estribor, a proa, y la bajada a los camarotes a babor
    e += [pline([(7.45, -1.50), (8.35, -1.50), (8.45, -1.10), (8.45, -0.55), (7.45, -0.55)], "Mobiliario", g=B_HELM),
          pline(box(7.05, -1.00, 0.50, 0.55), "Tapicería")]
    e += stairs(7.20, 0.05, 8.40, 0.85, 6)
    # la bañera: el banco de popa y la escalera al flybridge
    e += [pline(rect(0.15, -1.35, 0.65, 1.0), "Tapicería")] + stairs(1.95, -1.78, 3.15, -1.10, 6)
    e += [dim((0, -2.5), (X_COCK, -2.5), (0, -2.9)), dim((X_COCK, -2.5), (X_SAL, -2.5), (0, -2.9)),
          text(-PLAT, 3.3, T("CUBIERTA PRINCIPAL", "MAIN DECK"), 0.42),
          text(-PLAT, 2.75, T("Bañera con banco y escalera al flybridge · salón con cocina en L, sofá en U con mesa y gobierno interior · bajada a los camarotes", "Cockpit with bench and ladder to the flybridge · saloon with L-galley, U-settee with table and lower helm · stairs to the cabins"), 0.2),
          text(1.0, 0.2, T("Bañera", "Cockpit"), 0.2), text(3.45, -0.2, T("Cocina", "Galley"), 0.15), text(5.0, 1.75, T("Comedor", "Dinette"), 0.15),
          text(7.45, -0.4, T("Gobierno", "Helm"), 0.15), text(7.25, 0.95, T("A camarotes", "To cabins"), 0.14), text(1.95, -2.0, T("Al flybridge", "To flybridge"), 0.14),
          text(X_COCK + 0.1, 1.5, T("Puerta corredera", "Sliding door"), 0.12)]
    return plan([layer("Casco", 7), layer("Plataforma", 30), layer("Mamparos", 7), layer("Suelos", 9), layer("Puertas", 4), layer("Mobiliario", 8),
                 layer("Tapicería", 6), layer("Escalera", 8), layer("Cotas", 5), layer("Textos", 7)], e, T("Cubierta principal", "Main deck"))

# ------------------------------------------------------------------ plano 05: la cubierta inferior (camarotes, aseo y cámara de máquinas)
def plan_lower():
    hull = level_outline(Z_BUNK, 0.0, LOA, 0.06)
    e = [pline(hull, "Casco", g=T("Casco", "Hull"))]
    yb = lambda x: half(x, Z_BUNK) - 0.06
    for x, g in ((X_ER0, B_BULK), (X_ER1, B_BULK), (X_CAB, B_BULK), (X_COL, B_BULK)):
        e.append(line((x, -yb(x)), (x, yb(x)), "Mamparos", g=g))
    e += [line((X_ER1, 0.45), (X_CAB, 0.45), "Mamparos"), line((6.0, -0.45), (X_CAB, -0.45), "Mamparos"), line((7.0, 0.45), (7.0, yb(7.0)), "Mamparos"),
          line((6.0, -0.45), (6.0, -yb(6.0)), "Mamparos")]
    # los suelos de los camarotes, del aseo y del pasillo
    e += [pline(level_outline(Z_FWD, X_CAB + 0.05, X_COL - 0.05, 0.05), "Suelos", g=T("Camarote de proa", "Forward cabin")),
          pline(rect(6.05, -1.05, X_CAB - 0.05, -0.5), "Suelos", g=T("Camarote de invitados", "Guest cabin")),
          pline(rect(7.05, 0.5, X_CAB - 0.05, 1.10), "Suelos", g=T("Aseo", "Head")),
          pline(rect(X_ER1 + 0.05, -0.42, X_CAB - 0.05, 0.42), "Suelos", g=T("Pasillo", "Passage"))]
    # las camas: la doble en isla y las dos individuales
    e += [pline([(9.0, -0.72), (10.2, -0.66), (10.75, -0.40), (10.75, 0.40), (10.2, 0.66), (9.0, 0.72)], "Mobiliario", g=B_BED),
          pline(rect(6.15, -1.40, 8.05, -1.05), "Mobiliario", g=B_BED), pline(rect(6.15, -0.92, 8.05, -0.57), "Mobiliario", g=B_BED)]
    # el aseo: inodoro, lavabo y ducha
    e += [pline(box(7.35, 1.15, 0.38, 0.50), "Sanitarios", g=B_WC), pline(box(7.95, 1.25, 0.45, 0.35), "Sanitarios", g=B_BASIN),
          pline(rect(8.15, 0.55, X_CAB - 0.05, 1.05), "Sanitarios", g=B_SHOWER)]
    e += stairs(X_ER1 + 1.6, 0.05, X_ER1 + 2.8, 0.42, 6)
    # la cámara de máquinas (en planta, el contorno de los motores)
    for y in (0.85, -0.85): e.append(pline(rect(3.40, y - 0.38, 4.85, y + 0.38), "Máquinas"))
    e += [dim((0, -2.4), (X_ER0, -2.4), (0, -2.8)), dim((X_ER0, -2.4), (X_ER1, -2.4), (0, -2.8)), dim((X_ER1, -2.4), (X_CAB, -2.4), (0, -2.8)),
          dim((X_CAB, -2.4), (X_COL, -2.4), (0, -2.8)),
          text(-0.2, 3.1, T("CUBIERTA INFERIOR", "LOWER DECK"), 0.42),
          text(-0.2, 2.55, T("Camarote de proa con cama doble en isla · camarote de invitados con dos camas · aseo con ducha · cámara de máquinas y pañol a popa", "Forward cabin with island double berth · guest cabin with two singles · head with shower · engine room and lazarette aft"), 0.2),
          text(9.2, 0.82, T("Camarote de proa", "Forward cabin"), 0.15), text(6.15, -1.62, T("Invitados", "Guests"), 0.15), text(7.1, 1.55, T("Aseo", "Head"), 0.15),
          text(2.3, 1.45, T("Cámara de máquinas", "Engine room"), 0.15), text(0.1, 0.1, T("Pañol", "Lazarette"), 0.13), text(X_COL + 0.1, 0.1, T("Caja de cadenas", "Chain locker"), 0.12)]
    return plan([layer("Casco", 7), layer("Mamparos", 7), layer("Suelos", 9), layer("Mobiliario", 8), layer("Sanitarios", 4), layer("Escalera", 8),
                 layer("Máquinas", 1), layer("Cotas", 5), layer("Textos", 7)], e, T("Cubierta inferior", "Lower deck"))

# ------------------------------------------------------------------ plano 06: el plano de formas
STATIONS = [round(LOA * k / 10, 3) for k in range(11)]
WLS = [-0.4, -0.2, 0.0, 0.3, 0.6]
def plan_lines():
    e = []
    oy = -4.2                       # la planta de semimangas, debajo del perfil
    bx = LOA + 3.2                  # la caja de cuadernas, a la derecha
    # el perfil: quilla, pantoque, cubierta y flotaciones
    e += [pline([(x, zsh(x)) for x in frange(0, LOA, 0.2)], "Formas", closed=False), pline([(x, zk(x)) for x in frange(0, LOA, 0.2)], "Formas", closed=False),
          pline([(x, zch(x)) for x in frange(0, XC, 0.2)], "Formas", closed=False), line((0, zk(0)), (0, zsh(0)), "Formas")]
    for z in WLS: e.append(line((-0.3, z), (LOA + 0.3, z), "Flotaciones"))
    for x in STATIONS: e.append(line((x, ZK - 0.2), (x, zsh(x) + 0.2), "Cuadernas"))
    # la planta de semimangas: cubierta, pantoque y flotaciones
    e += [pline([(x, oy + ysh(x)) for x in frange(0, LOA, 0.1)], "Formas", closed=False), pline([(x, oy + ych(x)) for x in frange(0, XC, 0.1)], "Formas", closed=False),
          line((-0.3, oy), (LOA + 0.3, oy), "Flotaciones")]
    for z in WLS:
        pts = [(x, oy + half(x, z)) for x in frange(0, LOA, 0.05) if half(x, z) > 0]
        if len(pts) > 1: e.append(pline(pts, "Flotaciones", closed=False))
    for x in STATIONS: e.append(line((x, oy), (x, oy + BH + 0.1), "Cuadernas"))
    # la caja de cuadernas: a la izquierda las de popa (0 a 5), a la derecha las de proa (5 a 10)
    for k, x in enumerate(STATIONS):
        sgn = -1 if k <= 5 else 1
        if k == 0 or zsh(x) <= zk(x): continue
        zs = frange(zk(x), zsh(x), 0.04)
        e.append(pline([(bx + sgn * half(x, z), z) for z in zs] + [(bx + sgn * half(x, zsh(x) - 1e-6), zsh(x))], "Cuadernas (caja)", closed=False))
    e.append(pline([(bx - half(0.0, z), z) for z in frange(zk(0), zsh(0), 0.04)], "Cuadernas (caja)", closed=False))
    e += [line((bx, ZK - 0.3), (bx, zsh(LOA) + 0.3), "Flotaciones")] + [line((bx - 2.3, z), (bx + 2.3, z), "Flotaciones") for z in WLS]
    for k, x in enumerate(STATIONS): e += [text(x - 0.1, zsh(x) + 0.3, str(k), 0.18), text(x - 0.1, oy - 0.45, str(k), 0.18)]
    e += [text(0, 3.6, T("PLANO DE FORMAS", "LINES PLAN"), 0.42),
          text(0, 3.05, T(f"Casco en V profunda con pantoque vivo: {num(DEADRISE, 0)}° de astilla muerta en el espejo · cuadernas 0 (espejo) a 10 (proa), cada {num(LOA / 10)} m · flotaciones cada 0,20 y 0,30 m",
                          f"Deep-V hard-chine hull: {num(DEADRISE, 0)}° deadrise at the transom · stations 0 (transom) to 10 (bow), every {num(LOA / 10)} m · waterlines every 0.20 and 0.30 m"), 0.2),
          text(0, -1.3, T("Perfil", "Profile"), 0.2), text(0, oy - 0.9, T("Semimangas", "Half-breadths"), 0.2), text(bx - 2.3, ZK - 0.75, T("Caja de cuadernas: popa | proa", "Body plan: aft | forward"), 0.2),
          text(LOA + 0.4, 0.04, T("Flotación de proyecto", "Design waterline"), 0.13)]
    return plan([layer("Formas", 7), layer("Flotaciones", 5), layer("Cuadernas", 8), layer("Cuadernas (caja)", 7), layer("Textos", 7)], e, T("Plano de formas", "Lines plan"))

# ------------------------------------------------------------------ plano 07: la sección maestra y la estructura
FLOORS = [round(x, 2) for x in frange(1.6, 10.6, 0.6)]
STRINGERS = [0.55, 1.25]
def plan_structure():
    e = []
    # la sección maestra en x = 5,0, a la izquierda (escala doble: se dibuja ×2)
    xs, S = 5.0, 2.0
    ox, oz = -7.5, 1.0
    def P2(y, z): return (ox + y * S, oz + z * S)
    zs = frange(zk(xs), zsh(xs), 0.04)
    for sgn in (1, -1):
        e.append(pline([P2(sgn * half(xs, z), z) for z in zs] + [P2(sgn * ysh(xs), zsh(xs))], "Sección", closed=False))
        e.append(pline([P2(sgn * (half(xs, z) - 0.05), z + 0.02) for z in zs if half(xs, z) > 0.06], "Sección", closed=False))
        for ys in STRINGERS:
            zb = zk(xs) + (zch(xs) - zk(xs)) * ys / ych(xs)
            e.append(pline([P2(sgn * (ys - 0.06), zb + 0.02), P2(sgn * (ys - 0.05), zb + 0.24), P2(sgn * (ys + 0.05), zb + 0.24), P2(sgn * (ys + 0.06), zb + 0.02)], "Largueros (sección)", closed=False))
        e.append(pline([P2(sgn * dh_half(xs), zsh(xs)), P2(sgn * dh_half(xs), Z_ROOF), P2(0, Z_ROOF)], "Sección", closed=False))
        e.append(pline([P2(sgn * FLYH, Z_ROOF), P2(sgn * FLYH, Z_FLY + 0.55)], "Sección", closed=False))
    e += [line(P2(-1.3, Z_SAL), P2(1.3, Z_SAL), "Sección"), line(P2(-FLYH, Z_FLY), P2(FLYH, Z_FLY), "Sección"),
          line(P2(-ysh(xs), zsh(xs)), P2(-dh_half(xs), zsh(xs)), "Sección"), line(P2(ysh(xs), zsh(xs)), P2(dh_half(xs), zsh(xs)), "Sección"),
          line(P2(-2.2, 0), P2(2.2, 0), "Flotación")]
    notes = [(T("Fondo: macizo, 6 × biaxial 800 g/m² y gelcoat (≈ 12 mm)", "Bottom: solid, 6 × biaxial 800 g/m² and gelcoat (≈ 12 mm)"), -0.5),
             (T("Costados: sándwich con núcleo de PVC de 20 mm", "Topsides: sandwich with a 20 mm PVC core"), 0.6),
             (T("Largueros en sombrero de copa, rellenos de espuma", "Foam-filled top-hat stringers"), -0.1),
             (T("Cubierta, superestructura y flybridge: sándwich de 25 mm", "Deck, deckhouse and flybridge: 25 mm sandwich"), 2.2)]
    for k, (t_, z) in enumerate(notes): e.append(text(ox + 4.6, oz + z * S, t_, 0.22))
    e.append(text(ox - 4.2, oz + (Z_FLY + 1.1) * S, T(f"SECCIÓN MAESTRA (cuaderna en x = {num(xs, 1)} m, escala doble)", f"MIDSHIP SECTION (station at x = {num(xs, 1)} m, double scale)"), 0.3))
    # la estructura en planta, a la derecha: largueros, varengas y mamparos
    px, py = 6.5, -3.6
    hull = sheer_outline()
    e.append(pline([(px + x, py + y) for x, y in hull], "Casco"))
    for ys in STRINGERS:
        for sgn in (1, -1):
            xs_ = [x for x in frange(0.2, 10.6, 0.2) if half(x, -0.25) > ys + 0.08]
            if xs_: e.append(line((px + xs_[0], py + sgn * ys), (px + xs_[-1], py + sgn * ys), "Largueros", g=T("Larguero", "Stringer")))
    for x in FLOORS:
        if half(x, -0.25) > 0.3: e.append(pline(rect(px + x - 0.03, py - half(x, -0.25) + 0.05, px + x + 0.03, py + half(x, -0.25) - 0.05), "Varengas", g=B_FLOOR))
    for x in (X_ER0, X_ER1, X_CAB, X_COL):
        w = ysh(x) - 0.04
        e.append(pline(rect(px + x - 0.05, py - w, px + x + 0.05, py + w), "Mamparos", g=B_BULK))
    e += [text(px, py + 2.6, T("ESTRUCTURA EN PLANTA", "STRUCTURE PLAN"), 0.3),
          text(px, py + 2.15, T(f"Cuatro largueros, {len([x for x in FLOORS if half(x, -0.25) > 0.3])} varengas cada 0,60 m y cuatro mamparos estructurales laminados al casco", f"Four stringers, {len([x for x in FLOORS if half(x, -0.25) > 0.3])} floors every 0.60 m and four structural bulkheads bonded to the hull"), 0.22),
          dim((px, py - 2.6), (px + LOA, py - 2.6), (px, py - 3.0))]
    return plan([layer("Sección", 7), layer("Largueros (sección)", 1), layer("Flotación", 5), layer("Casco", 8), layer("Largueros", 1), layer("Varengas", 3),
                 layer("Mamparos", 7), layer("Cotas", 5), layer("Textos", 7)], e, T("Sección maestra y estructura", "Midship section and structure"))

# ------------------------------------------------------------------ plano 08: la cámara de máquinas y la propulsión
SEACOCKS = [(2.9, 0.35), (2.9, -0.35), (5.0, 0.55), (5.0, -0.55)]
def plan_engine():
    e = []
    w = lambda x: half(x, -0.1)
    e.append(pline(level_outline(-0.1, 0.0, X_ER1 + 0.4, 0.0) or [], "Casco"))
    e += [line((X_ER0, -w(X_ER0)), (X_ER0, w(X_ER0)), "Mamparos"), line((X_ER1, -w(X_ER1)), (X_ER1, w(X_ER1)), "Mamparos")]
    for y in (0.85, -0.85):
        e += [pline(rect(3.40, y - 0.38, 4.85, y + 0.38), "Motores", g=B_ENGINE), pline(rect(3.05, y - 0.22, 3.40, y + 0.22), "Motores"),
              line((3.05, y), (0.80, y * 0.95), "Ejes", g=T("Línea de ejes", "Shaft line")),
              pline(box(0.75, y * 0.95, 0.10, 0.62), "Apéndices", g=B_PROP), pline(box(1.35, y * 0.95, 0.12, 0.10), "Apéndices", g=B_STRUT),
              pline(box(0.25, y * 0.95, 0.40, 0.06), "Apéndices", g=B_RUDDER),
              pline(rect(2.0, y + (0.45 if y > 0 else -1.10), 3.25, y + (1.10 if y > 0 else -0.45)), "Depósitos", g=B_FUEL)]
    e += [pline(rect(2.10, -0.30, 2.85, 0.30), "Equipos", g=B_GEN), circle(5.25, 1.20, 0.14, "Equipos", g=B_FAN), circle(5.25, -1.20, 0.14, "Equipos", g=B_FAN),
          pline(box(5.30, 0.0, 0.25, 0.25), "Equipos", g=B_FIRE)]
    for x, y in SEACOCKS: e.append(circle(x, y, 0.07, "Equipos", g=B_SEACOCK))
    e += [line((3.4, 0.85), (1.6, 1.55), "Escapes"), line((3.4, -0.85), (1.6, -1.55), "Escapes"), line((1.6, 1.55), (0.0, 1.55), "Escapes"), line((1.6, -1.55), (0.0, -1.55), "Escapes")]
    # el perfil de la línea de ejes, debajo
    oz = -4.0
    e += [pline([(x, oz + zk(x)) for x in frange(0, X_ER1 + 0.4, 0.2)], "Casco", closed=False), line((0, oz + zk(0)), (0, oz + Z_COCK), "Casco"),
          line((-0.3, oz), (X_ER1 + 0.5, oz), "Flotación"), pline(rect(3.40, oz - 0.40, 4.85, oz + 0.35), "Motores"), pline(rect(3.05, oz - 0.38, 3.40, oz - 0.05), "Motores"),
          line((3.05, oz - 0.30), (0.75, oz - 0.85), "Ejes"), pline([(0.62, oz - 0.55), (0.88, oz - 0.55), (0.88, oz - 1.16), (0.62, oz - 1.16)], "Apéndices"),
          pline([(0.05, oz - 0.50), (0.45, oz - 0.50), (0.45, oz - 1.05), (0.05, oz - 1.05)], "Apéndices"), pline(box(1.35, oz - 0.78, 0.08, 0.34), "Apéndices"),
          text(3.1, oz + 0.5, T(f"Ángulo del eje: {num(math.degrees(math.atan(0.55 / 2.3)), 0)}°", f"Shaft angle: {num(math.degrees(math.atan(0.55 / 2.3)), 0)}°"), 0.15)]
    e += [dim((0, -2.3), (X_ER1, -2.3), (0, -2.7)),
          text(0, 3.0, T("CÁMARA DE MÁQUINAS Y PROPULSIÓN", "ENGINE ROOM AND PROPULSION"), 0.38),
          text(0, 2.5, T(f"Dos motores diésel de {P_KW} kW con inversor 2:1 y línea de ejes, hélices de 4 palas, timones, dos depósitos de {FUEL_L // 2} L y grupo de 9 kW",
                         f"Two {P_KW} kW diesel engines with 2:1 gearboxes and shaft lines, 4-blade propellers, rudders, two {FUEL_L // 2} L tanks and a 9 kW generator"), 0.18),
          text(3.5, 1.35, T("Motor de babor", "Port engine"), 0.13), text(3.5, -1.45, T("Motor de estribor", "Starboard engine"), 0.13), text(2.15, 0.38, T("Grupo", "Generator"), 0.13),
          text(2.05, 2.05, T("Combustible", "Fuel"), 0.13), text(0, oz + 0.9, T("Perfil de la línea de ejes", "Shaft line profile"), 0.2)]
    return plan([layer("Casco", 8), layer("Mamparos", 7), layer("Motores", 1), layer("Ejes", 1), layer("Apéndices", 1), layer("Depósitos", 2), layer("Equipos", 3),
                 layer("Escapes", 8), layer("Flotación", 5), layer("Cotas", 5), layer("Textos", 7)], e, T("Cámara de máquinas y propulsión", "Engine room and propulsion"))

# ------------------------------------------------------------------ plano 09: las instalaciones (electricidad y fontanería)
LIGHTS = [(9.6, 0.0), (10.4, 0.0), (6.6, -1.0), (7.6, -1.0), (7.6, 1.0), (6.5, 0.0), (5.8, 0.0), (2.6, 0.0), (4.3, 0.0),
          (3.8, -1.0), (4.6, -1.0), (4.6, 1.0), (5.6, 1.0), (6.6, 1.0), (6.4, -1.0), (7.7, -0.9), (7.6, 0.4), (1.0, 1.2), (1.0, -1.2), (2.4, 1.2), (2.4, -1.2)]
def plan_systems():
    e = [pline(level_outline(Z_BUNK, 0.0, LOA, 0.06), "Casco")]
    for x in (X_ER0, X_ER1, X_CAB, X_COL): e.append(line((x, -half(x, Z_BUNK) + 0.06), (x, half(x, Z_BUNK) - 0.06), "Casco"))
    # la electricidad: el cuadro, las baterías y las líneas
    panel = (7.9, -0.25)
    e += [pline(box(*panel, 0.30, 0.20), "Electricidad", g=B_PANEL)]
    batts = [(0.45, 0.9), (0.45, 0.4), (0.45, -0.4), (0.45, -0.9)]
    for b in batts: e.append(pline(box(*b, 0.30, 0.20), "Electricidad", g=B_BATT))
    for x, y in LIGHTS: e.append(circle(x, y, 0.07, "Electricidad", g=B_LIGHT))
    runs = [[panel, (7.9, 0.0), (X_ER1, 0.0), (0.45, 0.0), (0.45, 0.9)], [(0.45, 0.0), (0.45, -0.9)], [(7.9, 0.0), (10.4, 0.0)],
            [(6.5, 0.0), (6.5, -1.0), (7.6, -1.0)], [(7.6, 0.0), (7.6, 1.0)], [(4.3, 0.0), (4.3, -1.0), (3.8, -1.0)], [(4.6, 0.0), (4.6, 1.0), (6.6, 1.0)],
            [(2.4, 0.0), (2.4, 1.2), (1.0, 1.2)], [(2.4, 0.0), (2.4, -1.2), (1.0, -1.2)]]
    for r in runs: e.append(pline(r, "Cableado", closed=False))
    # la fontanería: el agua dulce, la bomba, el calentador y las aguas negras
    e += [pline(rect(6.2, -0.40, 7.3, 0.40), "Fontanería (equipos)", g=B_WATER), pline(rect(7.35, 0.55, 7.95, 0.85), "Fontanería (equipos)", g=B_HOLD),
          circle(5.9, 0.25, 0.10, "Fontanería (equipos)", g=T("Bomba de agua a presión", "Pressure water pump")),
          pline(box(1.0, 0.2, 0.45, 0.35), "Fontanería (equipos)", g=T("Calentador", "Water heater"))]
    for x, y in ((1.0, 0.0), (4.2, 0.0), (8.3, 0.0)): e.append(circle(x, y, 0.09, "Fontanería (equipos)", g=B_BILGE))
    pipes = [[(6.2, 0.25), (5.9, 0.25), (1.0, 0.25)], [(4.3, 0.25), (4.3, 1.0)], [(3.75, 0.25), (3.75, -1.0)], [(7.3, 0.15), (8.6, 0.15), (8.6, -0.8)],
             [(8.4, 0.7), (7.95, 0.7)], [(7.35, 0.7), (7.1, 0.7), (7.1, 1.25)], [(1.0, -0.09), (1.0, -0.6), (1.4, -0.6), (1.4, -1.4)], [(4.2, -0.09), (4.2, -1.6)], [(8.3, -0.09), (8.3, -1.3)]]
    for p_ in pipes: e.append(pline(p_, "Fontanería", closed=False))
    e += [text(0, 3.0, T("INSTALACIONES", "SYSTEMS"), 0.42),
          text(0, 2.45, T("Electricidad a 24 V y 230 V (cuadro, cuatro baterías, puntos de luz y líneas) · agua dulce, agua caliente, aguas negras y achique", "24 V and 230 V electrics (panel, four batteries, lights and runs) · fresh water, hot water, holding tank and bilge"), 0.2),
          text(7.65, -0.55, T("Cuadro", "Panel"), 0.13), text(0.15, 1.15, T("Baterías", "Batteries"), 0.13), text(6.25, -0.6, T("Agua dulce", "Fresh water"), 0.13),
          text(7.3, 0.95, T("Negras", "Holding"), 0.12), text(0.7, 0.55, T("Calentador", "Heater"), 0.12)]
    return plan([layer("Casco", 8), layer("Electricidad", 1), layer("Cableado", 1), layer("Fontanería (equipos)", 5), layer("Fontanería", 5), layer("Textos", 7)], e,
                T("Instalaciones", "Systems"))

# ------------------------------------------------------------------ los pesos, la estabilidad y la velocidad
WEIGHTS = [   # nombre, t, x (desde el espejo), z (sobre la flotación)
    (T("Casco laminado con refuerzos y mamparos", "Laminated hull with stringers and bulkheads"), 3.15, 4.6, -0.05),
    (T("Cubierta, superestructura, flybridge y hardtop", "Deck, deckhouse, flybridge and hardtop"), 2.05, 4.4, 2.30),
    (T("Motores con inversor (2)", "Engines with gearboxes (2)"), 2.30, 4.1, -0.20),
    (T("Ejes, hélices, timones y escapes", "Shafts, propellers, rudders and exhausts"), 0.40, 1.7, -0.55),
    (T("Grupo electrógeno, depósitos e instalaciones", "Generator, tanks and systems"), 0.95, 3.6, 0.05),
    (T("Interiores, cocina, aseo y tapicería", "Interiors, galley, head and upholstery"), 1.40, 5.6, 0.70),
    (T("Equipo de cubierta, cristales y electrónica", "Deck gear, glazing and electronics"), 0.58, 5.0, 2.50),
    (T("Combustible (1.200 L)", "Fuel (1,200 L)"), 1.01, 2.6, -0.20),
    (T("Agua dulce (400 L)", "Fresh water (400 L)"), 0.40, 6.75, -0.30),
    (T("Tripulación y pasaje (8 personas)", "Crew and passengers (8 people)"), 0.60, 3.2, 1.60),
    (T("Pertrechos y equipaje", "Stores and luggage"), 0.30, 4.5, 0.50),
]
W_TOT = sum(w for _, w, _, _ in WEIGHTS)
LCG = sum(w * x for _, w, x, _ in WEIGHTS) / W_TOT
VCG = sum(w * z for _, w, _, z in WEIGHTS) / W_TOT
GM = (ZB + BM) - VCG
LIGHT = sum(w for n_, w, _, _ in WEIGHTS[:7])
C_CROUCH = 160
def speed_kn(p_kw, w_t): return C_CROUCH * math.sqrt(p_kw * 1.341 / (w_t * 2204.6))
V_MAX = speed_kn(N_ENG * P_KW, W_TOT)
V_CRU = speed_kn(N_ENG * P_KW * 0.75, W_TOT)
SFC = 215                                   # g/kWh
L_H = N_ENG * P_KW * 0.75 * SFC / 1000 / 0.84
RANGE = FUEL_L * 0.9 / L_H * V_CRU

def plan_perf():
    e = []
    sx, sy = 0.012, 0.12                    # m de plano por kW y por nudo
    e += [line((0, 0), (800 * sx, 0), "Ejes del gráfico"), line((0, 0), (0, 36 * sy), "Ejes del gráfico")]
    for k in range(0, 801, 100): e += [line((k * sx, 0), (k * sx, -0.08), "Ejes del gráfico"), text(k * sx - 0.15, -0.35, str(k), 0.16)]
    for v in range(0, 37, 5): e += [line((0, v * sy), (-0.08, v * sy), "Ejes del gráfico"), text(-0.55, v * sy - 0.07, str(v), 0.16), line((0, v * sy), (800 * sx, v * sy), "Rejilla")]
    for w_, l_ in ((W_TOT, "Curva (plena carga)"), (LIGHT + 0.5, "Curva (media carga)")):
        e.append(pline([(p * sx, speed_kn(p, w_) * sy) for p in range(250, N_ENG * P_KW + 1, 10)], l_, closed=False))
    for p_, v_, t_ in ((N_ENG * P_KW, V_MAX, T("Máxima", "Top")), (N_ENG * P_KW * 0.75, V_CRU, T("Crucero (75 %)", "Cruise (75 %)"))):
        e += [circle(p_ * sx, v_ * sy, 0.08, "Puntos"), text(p_ * sx + 0.15, v_ * sy - 0.35, f"{t_}: {num(v_, 1)} kn", 0.18)]
    e += [text(3.5, -0.8, T("Potencia total al eje (kW)", "Total shaft power (kW)"), 0.2), text(-1.0, 1.3, T("Velocidad (nudos)", "Speed (knots)"), 0.2, rot=90),
          text(0, 36 * sy + 1.4, T("PESOS Y PRESTACIONES", "WEIGHTS AND PERFORMANCE"), 0.38),
          text(0, 36 * sy + 0.9, T(f"Velocidad en planeo por la fórmula de Crouch (C = {C_CROUCH}): a plena carga ({num(W_TOT, 1)} t) y a media carga ({num(LIGHT + 0.5, 1)} t)",
                                   f"Planing speed by Crouch's formula (C = {C_CROUCH}): full load ({num(W_TOT, 1)} t) and half load ({num(LIGHT + 0.5, 1)} t)"), 0.18)]
    # el cuadro de pesos, a la derecha
    tx, ty = 11.0, 36 * sy
    e += [text(tx, ty + 0.2, T("Cuadro de pesos", "Weight estimate"), 0.25),
          text(tx, ty - 0.25, T("Partida", "Item"), 0.15), text(tx + 6.0, ty - 0.25, "t", 0.15), text(tx + 6.8, ty - 0.25, "x (m)", 0.15), text(tx + 7.8, ty - 0.25, "z (m)", 0.15)]
    for k, (n_, w_, x_, z_) in enumerate(WEIGHTS):
        yy = ty - 0.6 - k * 0.33
        e += [text(tx, yy, n_, 0.14), text(tx + 6.0, yy, num(w_), 0.14), text(tx + 6.8, yy, num(x_), 0.14), text(tx + 7.8, yy, num(z_), 0.14)]
    yy = ty - 0.6 - len(WEIGHTS) * 0.33 - 0.1
    e += [line((tx, yy + 0.27), (tx + 8.6, yy + 0.27), "Ejes del gráfico"),
          text(tx, yy, T("Plena carga", "Full load"), 0.15), text(tx + 6.0, yy, num(W_TOT), 0.15), text(tx + 6.8, yy, num(LCG), 0.15), text(tx + 7.8, yy, num(VCG), 0.15),
          text(tx, yy - 0.5, T(f"Carena: {num(DISP, 2)} t, centro a {num(LCB)} m del espejo · KM = {num(ZB + BM)} m · GM = {num(GM)} m", f"Hull: {num(DISP, 2)} t, centre {num(LCB)} m from the transom · KM = {num(ZB + BM)} m · GM = {num(GM)} m"), 0.15),
          text(tx, yy - 0.85, T(f"Autonomía a crucero: {num(L_H, 0)} L/h, {num(RANGE, 0)} millas con el 10 % de reserva", f"Cruising range: {num(L_H, 0)} L/h, {num(RANGE, 0)} nm with a 10 % reserve"), 0.15)]
    return plan([layer("Ejes del gráfico", 7), layer("Rejilla", 9), layer("Curva (plena carga)", 1), layer("Curva (media carga)", 5), layer("Puntos", 1), layer("Textos", 7)], e,
                T("Pesos y prestaciones", "Weights and performance"))

# ------------------------------------------------------------------ el modelo 3D
LIFT = 0.9
def plan_model():
    e = [pline(rect(-4, -5, LOA + 4, 5), "Agua", hz=0.02, z=-0.01, mat="glass", g=T("Mar", "Sea"))]
    dz = 0.12
    z = ZK
    while z < zsh(LOA) - 1e-6:
        zc = z + dz / 2
        lay, mat = ("Obra viva", None) if zc < 0.0 else ("Flotación", None) if zc < 0.2 else ("Casco", "plaster")
        if zc < Z_COCK or lay != "Casco":
            out = level_outline(zc, 0.0, LOA, 0.0, 0.1)
            if out: e.append(pline(out, lay, hz=dz, z=z, mat=mat))
        else:   # por encima del suelo de la bañera: la bañera hueca (las bordas) y el resto macizo
            fwd = level_outline(zc, X_COCK, LOA, 0.0, 0.1)
            if fwd: e.append(pline(fwd, lay, hz=dz, z=z, mat=mat))
            for sgn in (1, -1):
                xs = [x for x in frange(0.0, X_COCK, 0.2) if half(x, zc) > 0.15]
                if xs: e.append(pline([(x, sgn * half(x, zc)) for x in xs] + [(x, sgn * (half(x, zc) - 0.12)) for x in reversed(xs)], lay, hz=dz, z=z, mat=mat))
            if half(0.0, zc) > 0.15: e.append(pline(rect(0.0, -half(0.0, zc) + 0.12, 0.12, half(0.0, zc) - 0.12), lay, hz=dz, z=z, mat=mat))
        z += dz
    e += [pline(rect(0.12, -ysh(0.1) + 0.12, X_COCK, ysh(0.1) - 0.12), "Teca", hz=0.03, z=Z_COCK, mat="wood"),
          pline(rect(-PLAT, -1.75, 0, 1.75), "Teca", hz=0.12, z=0.30, mat="wood")]
    # la superestructura con sus ventanas y el parabrisas
    zb = zsh(X_COCK) - 0.05
    e.append(pline(deckhouse_outline(), "Superestructura", hz=Z_ROOF - zb, z=zb, mat="plaster"))
    for x0, x1 in WIN_SAL:
        for sgn in (1, -1):
            e.append(pline([(x, sgn * (dh_half(x) + 0.005)) for x in (x0, x1)] + [(x, sgn * (dh_half(x) + 0.04)) for x in (x1, x0)], "Ventanas", hz=0.65, z=1.80, mat="glass"))
    e.append(pline([(X_SAL - 0.05, -dh_half(X_SAL) + 0.1), (X_SAL + 0.02, -dh_half(X_SAL) + 0.1), (X_SAL + 0.02, dh_half(X_SAL) - 0.1), (X_SAL - 0.05, dh_half(X_SAL) - 0.1)],
                   "Ventanas", hz=0.55, z=1.95, mat="glass"))
    # el flybridge, la barandilla, el puesto, el hardtop y el radar
    e += [pline(rect(FLY0, -FLYH, FLY1, FLYH), "Flybridge", hz=0.12, z=Z_ROOF, mat="plaster")]
    for sgn in (1, -1): e.append(pline(rect(FLY0, sgn * FLYH - 0.06, FLY1, sgn * FLYH + 0.06 if sgn > 0 else sgn * FLYH + 0.06), "Flybridge", hz=0.50, z=Z_FLY, mat="plaster"))
    e += [pline(rect(FLY0, -FLYH, FLY0 + 0.1, FLYH), "Flybridge", hz=0.50, z=Z_FLY, mat="plaster"),
          pline([(6.05, -1.35), (6.85, -1.35), (7.15, -0.95), (7.15, 0.2), (6.05, 0.2)], "Flybridge", hz=0.95, z=Z_FLY, mat="plaster"),
          pline(rect(4.6, 0.55, 7.25, 1.65), "Tapicería", hz=0.35, z=Z_FLY, mat="tile"),
          pline([(0.6, -1.65), (2.9, -1.65), (2.9, -1.2), (1.05, -1.2), (1.05, 1.2), (2.9, 1.2), (2.9, 1.65), (0.6, 1.65)], "Tapicería", hz=0.42, z=Z_FLY, mat="tile"),
          pline(rect(6.95, -1.55, 7.6, 1.55), "Ventanas", hz=0.35, z=Z_FLY + 0.5, mat="glass"),
          pline(rect(HT0, -1.55, HT1, 1.55), "Hardtop", hz=0.10, z=Z_HT, mat="plaster")]
    for x, y in ((HT0 + 0.2, 1.45), (HT0 + 0.2, -1.45), (HT1 - 0.4, 1.45), (HT1 - 0.4, -1.45)):
        e.append(pline(box(x, y, 0.08, 0.08), "Barandillas", hz=Z_HT - Z_FLY, z=Z_FLY, mat="metal"))
    e.append(circle(3.0, 0, 0.35, "Hardtop", hz=0.32, z=Z_HT + 0.1, mat="plaster"))
    # la barandilla de proa (montantes y pasamanos)
    for sgn in (1, -1):
        for x in frange(X_SAL + 0.4, LOA - 0.3, 0.75):
            e.append(pline(box(x, sgn * (ysh(x) - 0.05), 0.04, 0.04), "Barandillas", hz=0.70, z=zsh(x), mat="metal"))
        xs = frange(X_SAL + 0.4, LOA - 0.3, 0.3)
        for xa, xb in zip(xs, xs[1:]):
            ya, yb = sgn * (ysh(xa) - 0.05), sgn * (ysh(xb) - 0.05)
            e.append(pline([(xa, ya - 0.02), (xb, yb - 0.02), (xb, yb + 0.02), (xa, ya + 0.02)], "Barandillas", hz=0.04, z=zsh(xa) + 0.68, mat="metal"))
    for en in e:   # todo, 0,9 m más arriba: la obra viva queda sobre la cota 0 y el render la enseña
        if "hz" in en: en["z"] = round(en.get("z", 0) + LIFT, 3)
    return plan([layer("Agua", 4), layer("Obra viva", 1), layer("Flotación", 5), layer("Casco", 7), layer("Teca", 30), layer("Superestructura", 7), layer("Ventanas", 4),
                 layer("Flybridge", 7), layer("Tapicería", 6), layer("Hardtop", 7), layer("Barandillas", 8)], e, T("Modelo 3D", "3D model"))

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.LAM", "labor", "Laminador", "Laminator", "h", 27.00)
res("MO.CAR", "labor", "Carpintero de ribera", "Boat joiner", "h", 30.00)
res("MO.MEC", "labor", "Mecánico naval", "Marine engineer", "h", 34.00)
res("MO.ELE", "labor", "Electricista naval", "Marine electrician", "h", 32.00)
res("MO.FON", "labor", "Fontanero naval", "Marine plumber", "h", 28.00)
res("MO.TAP", "labor", "Tapicero", "Upholsterer", "h", 26.00)
res("MO.PIN", "labor", "Pintor", "Painter", "h", 26.00)
res("MO.AYU", "labor", "Ayudante de astillero", "Yard hand", "h", 20.00)
res("MO.ING", "labor", "Ingeniero naval", "Naval architect", "h", 55.00)
res("EQ.TRA", "equipment", "Travel lift de 35 t", "35 t travel lift", "h", 140.00)
res("EQ.MOL", "equipment", "Juego de moldes del casco y la cubierta (amortización por unidad)", "Hull and deck moulds (cost per unit)", "ud", 21000.00)
res("MT.GEL", "material", "Gelcoat isoftálico NPG", "ISO-NPG gelcoat", "kg", 9.20)
res("MT.FV", "material", "Tejido biaxial de fibra de vidrio", "Biaxial glass fabric", "kg", 6.40)
res("MT.RES", "material", "Resina viniléster", "Vinylester resin", "kg", 4.60)
res("MT.NUC", "material", "Núcleo de PVC de 20 mm", "20 mm PVC core", "m2", 46.00)
res("MT.MAD", "material", "Contrachapado marino chapado", "Veneered marine plywood", "m2", 135.00)
res("MT.TEC", "material", "Tarima de teca de 12 mm", "12 mm teak decking", "m2", 285.00)
res("MT.REG", "material", "Regala de acero inoxidable con tornillería", "Stainless steel rubbing strake with fixings", "m", 58.00)
res("MT.PLA", "material", "Plataforma de baño con escalera telescópica", "Swim platform with telescopic ladder", "m2", 420.00)
res("MT.MOT", "material", "Motor diésel de 370 kW con inversor 2:1", "370 kW diesel engine with 2:1 gearbox", "ud", 78500.00)
res("MT.EJE", "material", "Eje de acero inoxidable con bocina, prensaestopas y acoplamiento", "Stainless shaft with stern tube, seal and coupling", "m", 1450.00)
res("MT.HEL", "material", "Hélice de bronce de 4 palas", "4-blade bronze propeller", "ud", 2950.00)
res("MT.ARB", "material", "Arbotante de bronce", "Bronze shaft strut", "ud", 1150.00)
res("MT.TIM", "material", "Timón con mecha y sistema hidráulico", "Rudder with stock and hydraulic steering", "ud", 3400.00)
res("MT.TDC", "material", "Depósito de combustible de acero inoxidable de 600 L", "600 L stainless fuel tank", "ud", 3200.00)
res("MT.VEN", "material", "Ventilador de la cámara de máquinas", "Engine room fan", "ud", 380.00)
res("MT.GEN", "material", "Grupo electrógeno de 9 kW insonorizado", "9 kW sound-shielded generator", "ud", 16800.00)
res("MT.CUA", "material", "Cuadro eléctrico con toma de puerto, cargador e inversor", "Electrical panel with shore power, charger and inverter", "ud", 7600.00)
res("MT.BAT", "material", "Batería AGM de 200 Ah", "200 Ah AGM battery", "ud", 430.00)
res("MT.CAB", "material", "Cable marino estañado (multipolar)", "Tinned marine cable (multicore)", "m", 14.50)
res("MT.LUZ", "material", "Punto de luz LED con su interruptor", "LED light point with switch", "ud", 95.00)
res("MT.TUB", "material", "Tubería y manguera con accesorios", "Pipe and hose with fittings", "m", 16.00)
res("MT.DAG", "material", "Depósito de agua de 400 L con bomba a presión y calentador", "400 L water tank with pressure pump and heater", "ud", 2350.00)
res("MT.DNG", "material", "Depósito de aguas negras de 100 L con bomba de vaciado", "100 L holding tank with discharge pump", "ud", 1150.00)
res("MT.BOM", "material", "Bomba de achique automática con alarma", "Automatic bilge pump with alarm", "ud", 290.00)
res("MT.GRI", "material", "Grifo de fondo de bronce con pasacascos", "Bronze seacock with through-hull", "ud", 210.00)
res("MT.EXT", "material", "Extinción automática de la cámara de máquinas", "Engine room fixed fire extinguisher", "ud", 1950.00)
res("MT.CAM", "material", "Cama con somier, colchón y lencería", "Berth with base, mattress and linen", "ud", 1350.00)
res("MT.TAP", "material", "Tapicería náutica con espuma", "Marine upholstery with foam", "m2", 165.00)
res("MT.COC", "material", "Módulo de cocina (placa, horno, fregadero, nevera y encimera)", "Galley module (hob, oven, sink, fridge and worktop)", "ud", 8200.00)
res("MT.WC", "material", "Inodoro eléctrico marino", "Marine electric toilet", "ud", 1350.00)
res("MT.DUC", "material", "Plato y grifería de ducha con mampara", "Shower tray, mixer and screen", "ud", 980.00)
res("MT.LAV", "material", "Lavabo con grifería y mueble", "Washbasin with mixer and vanity", "ud", 720.00)
res("MT.VTA", "material", "Ventana de vidrio templado tintado con marco", "Tinted tempered glass window with frame", "ud", 1650.00)
res("MT.PAR", "material", "Parabrisas de vidrio laminado con limpiaparabrisas", "Laminated windscreen with wipers", "ud", 5200.00)
res("MT.POR", "material", "Portillo de acero inoxidable practicable", "Opening stainless steel hull port", "ud", 560.00)
res("MT.ESC", "material", "Escotilla de cubierta de aluminio", "Aluminium deck hatch", "ud", 820.00)
res("MT.BAR", "material", "Barandilla de acero inoxidable de 25 mm", "25 mm stainless steel rail", "m", 175.00)
res("MT.COR", "material", "Cornamusa de acero inoxidable", "Stainless steel cleat", "ud", 115.00)
res("MT.MOL", "material", "Molinete con ancla de 25 kg y 60 m de cadena", "Windlass with 25 kg anchor and 60 m chain", "ud", 5300.00)
res("MT.PUE", "material", "Puesto de gobierno con electrónica (plotter, radar, piloto y VHF)", "Helm station with electronics (plotter, radar, autopilot and VHF)", "ud", 16500.00)
res("MT.AIN", "material", "Imprimación epoxi y antiincrustante", "Epoxy primer and antifouling", "m2", 38.00)
res("MT.CER", "material", "Certificación CE por organismo notificado y documentación", "CE certification by a notified body and documents", "ud", 6800.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [("01", T("Casco", "Hull")), ("02", T("Cubierta, superestructura y flybridge", "Deck, deckhouse and flybridge")), ("03", T("Propulsión y gobierno", "Propulsion and steering")),
      ("04", T("Instalaciones", "Systems")), ("05", T("Interiores", "Interiors")), ("06", T("Cristales, equipo de cubierta y electrónica", "Glazing, deck gear and electronics")),
      ("07", T("Botadura, pruebas y certificación", "Launch, trials and certification"))]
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
P_PROF, P_DECK, P_FLY, P_MAIN, P_LOW, P_LINES, P_STR, P_ENG, P_SYS, P_PERF = range(10)
def pn(i): return T(f"plano {i + 1:02d}", f"plan {i + 1:02d}")

fh, fw = num(F_HULL, 3), num(F_WS, 3)
item("01.001", "01", "Preparación del molde y gelcoat del casco", "Mould preparation and hull gelcoat", "m2", [("MO.LAM", 0.30), ("MO.AYU", 0.20), ("MT.GEL", 0.75)],
     [mp(P_DECK, "Casco", "area", T(f"Planta del casco × {fh}: fondo y costados ({pn(P_DECK)})", f"Hull plan area × {fh}: bottom and topsides ({pn(P_DECK)})"), F_HULL)])
item("01.002", "01", "Laminado del casco: fondo macizo y costados en sándwich", "Hull lamination: solid bottom and sandwich topsides", "m2",
     [("MO.LAM", 2.4), ("MO.AYU", 1.2), ("MT.FV", 6.5), ("MT.RES", 7.8), ("MT.NUC", 0.55), ("%MA", 2)],
     [mp(P_DECK, "Casco", "area", T(f"Planta del casco × {fh} ({pn(P_DECK)})", f"Hull plan area × {fh} ({pn(P_DECK)})"), F_HULL)], ["01.001"])
item("01.003", "01", "Largueros en sombrero de copa rellenos de espuma", "Foam-filled top-hat stringers", "m", [("MO.LAM", 1.3), ("MO.AYU", 0.6), ("MT.FV", 2.8), ("MT.RES", 3.4)],
     [mp(P_STR, "Largueros", "length", T(f"Los cuatro largueros ({pn(P_STR)})", f"The four stringers ({pn(P_STR)})"))], ["01.002"])
item("01.004", "01", "Varengas y bancadas de los motores", "Floors and engine beds", "ud", [("MO.LAM", 3.0), ("MO.AYU", 1.5), ("MT.FV", 5.5), ("MT.RES", 6.6), ("MT.NUC", 0.3)],
     [mb(P_STR, B_FLOOR, T(f"Varengas cada 0,60 m ({pn(P_STR)})", f"Floors every 0.60 m ({pn(P_STR)})"))], ["01.003"])
item("01.005", "01", "Mamparos estructurales laminados al casco", "Structural bulkheads bonded to the hull", "ud",
     [("MO.LAM", 9.0), ("MO.CAR", 6.0), ("MT.MAD", 4.0), ("MT.FV", 11.0), ("MT.RES", 13.2)],
     [mb(P_STR, B_BULK, T(f"Pañol, cámara de máquinas, camarote y colisión ({pn(P_STR)})", f"Lazarette, engine room, cabin and collision ({pn(P_STR)})"))], ["01.003"])
item("01.006", "01", "Amortización del juego de moldes", "Mould set amortisation", "ud", [("EQ.MOL", 1)], [mn(T("Por unidad construida", "Per unit built"), 1)])
item("02.001", "02", "Cubierta y superestructura laminadas en sándwich", "Sandwich-laminated deck and deckhouse", "m2",
     [("MO.LAM", 2.2), ("MO.AYU", 1.0), ("MT.GEL", 0.75), ("MT.FV", 4.8), ("MT.RES", 5.8), ("MT.NUC", 1.05), ("%MA", 2)],
     [mp(P_DECK, "Cubierta", "area", T(f"Planta de la cubierta × 1,40: costados y techo de la superestructura ({pn(P_DECK)})", f"Deck plan area × 1.40: deckhouse sides and roof ({pn(P_DECK)})"), 1.4)], ["01.006"])
item("02.002", "02", "Flybridge y hardtop laminados", "Laminated flybridge and hardtop", "m2",
     [("MO.LAM", 2.6), ("MO.AYU", 1.2), ("MT.GEL", 0.75), ("MT.FV", 4.8), ("MT.RES", 5.8), ("MT.NUC", 1.05)],
     [mp(P_FLY, "Flybridge", "area", T(f"Suelo del flybridge × 1,30 con su borda ({pn(P_FLY)})", f"Flybridge sole × 1.30 with its bulwark ({pn(P_FLY)})"), 1.3),
      mp(P_FLY, "Hardtop", "area", T(f"Hardtop ({pn(P_FLY)})", f"Hardtop ({pn(P_FLY)})"))], ["02.001"])
item("02.003", "02", "Unión casco-cubierta pegada y atornillada, con regala de inoxidable", "Bonded and bolted hull-deck joint with stainless rubbing strake", "m",
     [("MO.LAM", 0.8), ("MO.AYU", 0.8), ("MT.REG", 1)], [mp(P_DECK, "Regala", "length", T(f"El canto de la cubierta, de popa a proa por los dos costados ({pn(P_DECK)})", f"The deck edge, stern to bow on both sides ({pn(P_DECK)})"))],
     ["03.001", "03.006", "01.005"])
item("02.004", "02", "Plataforma de baño con escalera telescópica", "Swim platform with telescopic ladder", "m2", [("MO.LAM", 1.5), ("MO.CAR", 1.0), ("MT.PLA", 1)],
     [mp(P_DECK, "Plataforma", "area", T(f"Plataforma ({pn(P_DECK)})", f"Platform ({pn(P_DECK)})"))], ["02.003"])
item("02.005", "02", "Tarima de teca en la bañera, los pasillos y la plataforma", "Teak decking in the cockpit, side decks and platform", "m2", [("MO.CAR", 2.8), ("MT.TEC", 1.08)],
     [mp(P_DECK, "Teca", "area", T(f"Bañera, pasillos y plataforma ({pn(P_DECK)})", f"Cockpit, side decks and platform ({pn(P_DECK)})"))], ["02.004"])
item("03.001", "03", "Motor diésel de 370 kW con inversor, alineado sobre su bancada", "370 kW diesel engine with gearbox, aligned on its bed", "ud",
     [("MO.MEC", 40), ("MO.AYU", 20), ("MT.MOT", 1), ("EQ.TRA", 1.0)], [mb(P_ENG, B_ENGINE, T(f"Babor y estribor ({pn(P_ENG)})", f"Port and starboard ({pn(P_ENG)})"))], ["01.004"])
item("03.002", "03", "Línea de ejes: eje, bocina, prensaestopas y acoplamiento", "Shaft line: shaft, stern tube, seal and coupling", "m", [("MO.MEC", 6), ("MT.EJE", 1)],
     [mp(P_ENG, "Ejes", "length", T(f"Las dos líneas, del inversor a la hélice ({pn(P_ENG)})", f"Both lines, gearbox to propeller ({pn(P_ENG)})"))], ["03.001"])
item("03.003", "03", "Hélice de bronce de 4 palas", "4-blade bronze propeller", "ud", [("MO.MEC", 2), ("MT.HEL", 1)], [mb(P_ENG, B_PROP, T(f"Dos hélices ({pn(P_ENG)})", f"Two propellers ({pn(P_ENG)})"))], ["03.002"])
item("03.004", "03", "Arbotante de bronce", "Bronze shaft strut", "ud", [("MO.MEC", 4), ("MO.LAM", 2), ("MT.ARB", 1)], [mb(P_ENG, B_STRUT, T(f"Uno por eje ({pn(P_ENG)})", f"One per shaft ({pn(P_ENG)})"))], ["03.002"])
item("03.005", "03", "Timón con mecha y gobierno hidráulico", "Rudder with stock and hydraulic steering", "ud", [("MO.MEC", 8), ("MT.TIM", 1)],
     [mb(P_ENG, B_RUDDER, T(f"Dos timones ({pn(P_ENG)})", f"Two rudders ({pn(P_ENG)})"))], ["01.004"])
item("03.006", "03", "Depósito de combustible de inoxidable de 600 L", "600 L stainless fuel tank", "ud", [("MO.MEC", 6), ("MO.AYU", 4), ("MT.TDC", 1), ("MT.TUB", 6)],
     [mb(P_ENG, B_FUEL, T(f"A los costados de la cámara de máquinas ({pn(P_ENG)})", f"Outboard in the engine room ({pn(P_ENG)})"))], ["01.004"])
item("03.007", "03", "Ventilador de la cámara de máquinas con su toma", "Engine room fan with intake", "ud", [("MO.ELE", 2), ("MT.VEN", 1)], [mb(P_ENG, B_FAN, f"({pn(P_ENG)})")], ["03.001"])
item("03.008", "03", "Grupo electrógeno de 9 kW insonorizado", "9 kW sound-shielded generator", "ud", [("MO.MEC", 14), ("MO.ELE", 6), ("MT.GEN", 1)], [mb(P_ENG, B_GEN, f"({pn(P_ENG)})")], ["03.001"])
item("04.001", "04", "Cuadro eléctrico con toma de puerto, cargador e inversor", "Electrical panel with shore power, charger and inverter", "ud", [("MO.ELE", 28), ("MT.CUA", 1)],
     [mb(P_SYS, B_PANEL, f"({pn(P_SYS)})")], ["01.005"])
item("04.002", "04", "Batería AGM de 200 Ah", "200 Ah AGM battery", "ud", [("MO.ELE", 1.5), ("MT.BAT", 1)], [mb(P_SYS, B_BATT, T(f"Dos de arranque y dos de servicio ({pn(P_SYS)})", f"Two engine and two house ({pn(P_SYS)})"))], ["04.001"])
item("04.003", "04", "Líneas de cable marino estañado", "Tinned marine cable runs", "m", [("MO.ELE", 0.35), ("MT.CAB", 2.5)],
     [mp(P_SYS, "Cableado", "length", T(f"Recorridos × 2,5 cables por recorrido ({pn(P_SYS)})", f"Runs × 2.5 cables per run ({pn(P_SYS)})"), 1)], ["04.001"])
item("04.004", "04", "Punto de luz LED", "LED light point", "ud", [("MO.ELE", 0.8), ("MT.LUZ", 1)], [mb(P_SYS, B_LIGHT, T(f"Camarotes, salón, bañera y cámara ({pn(P_SYS)})", f"Cabins, saloon, cockpit and engine room ({pn(P_SYS)})"))], ["04.003"])
item("04.005", "04", "Fontanería de agua dulce, caliente, negras y achique", "Fresh, hot, black water and bilge plumbing", "m", [("MO.FON", 0.6), ("MT.TUB", 1.1)],
     [mp(P_SYS, "Fontanería", "length", T(f"Recorridos de tubería ({pn(P_SYS)})", f"Pipe runs ({pn(P_SYS)})"))], ["01.005"])
item("04.006", "04", "Depósito de agua de 400 L con bomba a presión y calentador", "400 L water tank with pressure pump and heater", "ud", [("MO.FON", 10), ("MT.DAG", 1)],
     [mb(P_SYS, B_WATER, f"({pn(P_SYS)})")], ["04.005"])
item("04.007", "04", "Depósito de aguas negras de 100 L", "100 L holding tank", "ud", [("MO.FON", 6), ("MT.DNG", 1)], [mb(P_SYS, B_HOLD, f"({pn(P_SYS)})")], ["04.005"])
item("04.008", "04", "Bomba de achique automática con alarma", "Automatic bilge pump with alarm", "ud", [("MO.FON", 2), ("MO.ELE", 1), ("MT.BOM", 1)],
     [mb(P_SYS, B_BILGE, T(f"Pañol, cámara de máquinas y proa ({pn(P_SYS)})", f"Lazarette, engine room and bow ({pn(P_SYS)})"))], ["04.005"])
item("04.009", "04", "Grifo de fondo con pasacascos", "Seacock with through-hull", "ud", [("MO.FON", 1.5), ("MT.GRI", 1)], [mb(P_ENG, B_SEACOCK, f"({pn(P_ENG)})")], ["01.002"])
item("04.010", "04", "Extinción automática de la cámara de máquinas", "Engine room fixed fire extinguisher", "ud", [("MO.MEC", 4), ("MT.EXT", 1)], [mb(P_ENG, B_FIRE, f"({pn(P_ENG)})")], ["03.008"])
item("05.001", "05", "Carpintería interior: forros, muebles y suelos en contrachapado chapado", "Interior joinery: linings, furniture and soles in veneered plywood", "m2",
     [("MO.CAR", 9.0), ("MO.AYU", 3.0), ("MT.MAD", 2.6), ("%MA", 2)],
     [mp(P_MAIN, "Suelos", "area", T(f"Suelos de la cubierta principal ({pn(P_MAIN)})", f"Main deck soles ({pn(P_MAIN)})")),
      mp(P_LOW, "Suelos", "area", T(f"Suelos de la cubierta inferior ({pn(P_LOW)})", f"Lower deck soles ({pn(P_LOW)})"))], ["04.003", "04.005"])
item("05.002", "05", "Cama con somier, colchón y lencería", "Berth with base, mattress and linen", "ud", [("MO.CAR", 4), ("MT.CAM", 1)],
     [mb(P_LOW, B_BED, T(f"La doble de proa y las dos de invitados ({pn(P_LOW)})", f"The forward double and two guest singles ({pn(P_LOW)})"))], ["05.001"])
item("05.003", "05", "Tapicería de sofás, asientos y solárium", "Upholstery of settees, seats and sunpads", "m2", [("MO.TAP", 2.5), ("MT.TAP", 1.1)],
     [mp(P_MAIN, "Tapicería", "area", T(f"Salón y bañera ({pn(P_MAIN)})", f"Saloon and cockpit ({pn(P_MAIN)})")),
      mp(P_FLY, "Tapicería", "area", T(f"Flybridge ({pn(P_FLY)})", f"Flybridge ({pn(P_FLY)})")),
      mp(P_DECK, "Tapicería", "area", T(f"Solárium de proa ({pn(P_DECK)})", f"Foredeck sunpad ({pn(P_DECK)})"))], ["05.001"])
item("05.004", "05", "Módulo de cocina con placa, horno, fregadero y nevera", "Galley module with hob, oven, sink and fridge", "ud", [("MO.CAR", 16), ("MO.FON", 4), ("MO.ELE", 4), ("MT.COC", 1)],
     [mb(P_MAIN, B_GALLEY, f"({pn(P_MAIN)})")], ["05.001"])
item("05.005", "05", "Inodoro eléctrico marino", "Marine electric toilet", "ud", [("MO.FON", 4), ("MT.WC", 1)], [mb(P_LOW, B_WC, f"({pn(P_LOW)})")], ["05.001"])
item("05.006", "05", "Ducha con plato, grifería y mampara", "Shower with tray, mixer and screen", "ud", [("MO.FON", 5), ("MT.DUC", 1)], [mb(P_LOW, B_SHOWER, f"({pn(P_LOW)})")], ["05.001"])
item("05.007", "05", "Lavabo con grifería y mueble", "Washbasin with mixer and vanity", "ud", [("MO.FON", 3), ("MT.LAV", 1)], [mb(P_LOW, B_BASIN, f"({pn(P_LOW)})")], ["05.001"])
item("06.001", "06", "Ventana de la superestructura de vidrio templado tintado", "Tinted tempered glass deckhouse window", "ud", [("MO.CAR", 5), ("MT.VTA", 1)],
     [mb(P_PROF, B_WINDOW, T(f"Las del perfil × 2 costados ({pn(P_PROF)})", f"Those on the profile × 2 sides ({pn(P_PROF)})"), 2)], ["02.003"])
item("06.002", "06", "Parabrisas de vidrio laminado con limpiaparabrisas", "Laminated windscreen with wipers", "ud", [("MO.CAR", 10), ("MT.PAR", 1)], [mb(P_PROF, B_WSCREEN, f"({pn(P_PROF)})")], ["02.003"])
item("06.003", "06", "Portillo del casco practicable", "Opening hull port", "ud", [("MO.CAR", 3), ("MT.POR", 1)],
     [mb(P_PROF, B_PORT, T(f"Los del perfil × 2 costados ({pn(P_PROF)})", f"Those on the profile × 2 sides ({pn(P_PROF)})"), 2)], ["02.003"])
item("06.004", "06", "Escotilla de cubierta de aluminio", "Aluminium deck hatch", "ud", [("MO.CAR", 3), ("MT.ESC", 1)], [mb(P_DECK, B_HATCH, f"({pn(P_DECK)})")], ["02.003"])
item("06.005", "06", "Barandilla de acero inoxidable", "Stainless steel rail", "m", [("MO.MEC", 1.2), ("MT.BAR", 1)],
     [mp(P_DECK, "Barandillas", "length", T(f"Proa y pasillos ({pn(P_DECK)})", f"Bow and side decks ({pn(P_DECK)})")),
      mp(P_FLY, "Barandillas", "length", T(f"Flybridge ({pn(P_FLY)})", f"Flybridge ({pn(P_FLY)})"))], ["02.005"])
item("06.006", "06", "Cornamusa de acero inoxidable", "Stainless steel cleat", "ud", [("MO.MEC", 1.0), ("MT.COR", 1)], [mb(P_DECK, B_CLEAT, T(f"Proa, través y popa ({pn(P_DECK)})", f"Bow, midships and stern ({pn(P_DECK)})"))], ["02.003"])
item("06.007", "06", "Molinete con ancla de 25 kg y 60 m de cadena", "Windlass with 25 kg anchor and 60 m of chain", "ud", [("MO.MEC", 8), ("MO.ELE", 3), ("MT.MOL", 1)],
     [mb(P_DECK, B_WINDLASS, f"({pn(P_DECK)})")], ["02.003"])
item("06.008", "06", "Puesto de gobierno con electrónica de navegación", "Helm station with navigation electronics", "ud", [("MO.ELE", 24), ("MO.MEC", 12), ("MT.PUE", 1)],
     [mb(P_MAIN, B_HELM, T(f"El interior ({pn(P_MAIN)})", f"The lower helm ({pn(P_MAIN)})")), mb(P_FLY, B_HELM, T(f"El del flybridge ({pn(P_FLY)})", f"The flybridge helm ({pn(P_FLY)})"))], ["04.003"])
item("07.001", "07", "Imprimación epoxi y antiincrustante de la obra viva", "Epoxy primer and antifouling below the waterline", "m2", [("MO.PIN", 0.6), ("MT.AIN", 1)],
     [mp(P_DECK, "Casco", "area", T(f"Planta del casco × {fw}: la superficie mojada ({pn(P_DECK)})", f"Hull plan area × {fw}: the wetted surface ({pn(P_DECK)})"), F_WS)], ["02.003"])
item("07.002", "07", "Botadura con travel lift y puesta a flote", "Launch with the travel lift", "ud", [("EQ.TRA", 3), ("MO.AYU", 6), ("MO.MEC", 3)], [mn(T("Una botadura", "One launch"), 1)], ["07.001"])
item("07.003", "07", "Pruebas de mar, ajuste de motores y prueba de estabilidad", "Sea trials, engine tuning and inclining test", "ud", [("MO.ING", 16), ("MO.MEC", 24), ("MO.ELE", 8)],
     [mn(T("Pruebas en el mar", "Trials at sea"), 1)], ["07.002"])
item("07.004", "07", "Certificación CE de categoría B y documentación del barco", "Category B CE certification and owner's documents", "ud", [("MO.ING", 24), ("MT.CER", 1)],
     [mn(T("Un barco", "One boat"), 1)], ["07.003"])
item("07.005", "07", "Seguridad y salud, y gestión de residuos del astillero", "Health and safety, and yard waste management", "ud", [("MO.AYU", 60)], [mn(T("Toda la construcción", "Whole build"), 1)])

# ------------------------------------------------------------------ el guion
def call(method, path, body=None, save=None):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    if save: c["save"] = save
    return c

D_ = {k: os.path.join(OUT, v) for k, v in {"planos": T("01-planos", "01-plans"), "render": "02-render", "pres": T("03-presupuesto", "03-budget"),
                                          "prog": T("04-programacion", "04-schedule"), "docs": T("05-documentos", "05-documents"), "data": T("datos", "data")}.items()}
for d_ in D_.values(): os.makedirs(d_, exist_ok=True)
B30 = os.path.join(OUT, T("Lancha con flybridge.b30", "Flybridge motor yacht.b30"))

SHEETS = [T("01 Perfil exterior", "01 Outboard profile"), T("02 Planta de cubierta", "02 Deck plan"), T("03 Flybridge", "03 Flybridge"),
          T("04 Cubierta principal", "04 Main deck"), T("05 Cubierta inferior", "05 Lower deck"), T("06 Plano de formas", "06 Lines plan"),
          T("07 Sección maestra y estructura", "07 Midship section and structure"), T("08 Cámara de máquinas y propulsión", "08 Engine room and propulsion"),
          T("09 Instalaciones", "09 Systems"), T("10 Pesos y prestaciones", "10 Weights and performance")]
NSH = len(SHEETS)
P_MODEL = NSH
calls = [call("POST", "/api/v1/projects", {"new": NAME})]
for i, fn in enumerate([plan_profile, plan_deck, plan_fly, plan_main, plan_lower, plan_lines, plan_structure, plan_engine, plan_systems, plan_perf]):
    calls.append(call("POST", f"/api/v1/plans/{i}/draw", {"name": SHEETS[i], "json": fn()}))
calls.append(call("POST", f"/api/v1/plans/{P_MODEL}/draw", {"name": T("Modelo 3D", "3D model"), "json": plan_model()}))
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
calls.append(call("PATCH", "/api/v1/schedule", {"start": "2027-01-11", "week": "1111100", "hours_per_day": 8, "crew": 3}))
SCHED = {   # el casco y la cubierta se laminan a la vez en sus moldes; la cubierta se une cuando están dentro los motores y los depósitos
    "01.006": (1, []), "01.001": (3, [("01.006", "FS", 0)]), "01.002": (12, [("01.001", "FS", 0)]), "01.003": (5, [("01.002", "FS", 0)]),
    "01.004": (5, [("01.003", "SS", 2)]), "01.005": (4, [("01.003", "FS", 0)]),
    "02.001": (16, [("01.001", "SS", 3)]), "02.002": (8, [("02.001", "SS", 8)]),
    "03.001": (4, [("01.004", "FS", 0)]), "03.002": (3, [("03.001", "FS", 0)]), "03.003": (1, [("03.002", "FS", 0)]), "03.004": (2, [("03.002", "SS", 1)]),
    "03.005": (3, [("01.004", "FS", 0)]), "03.006": (2, [("01.004", "FS", 0)]), "03.007": (1, [("03.001", "FS", 0)]), "03.008": (2, [("03.001", "FS", 0)]),
    "04.009": (2, [("01.002", "FS", 0)]), "04.001": (5, [("01.005", "FS", 0)]), "04.003": (12, [("04.001", "SS", 1)]), "04.002": (1, [("04.001", "FS", 0)]),
    "04.004": (4, [("04.003", "SS", 6)]), "04.005": (8, [("01.005", "FS", 0)]), "04.006": (2, [("04.005", "SS", 3)]), "04.007": (1, [("04.005", "SS", 3)]),
    "04.008": (1, [("04.005", "FS", 0)]), "04.010": (1, [("03.008", "FS", 0)]),
    "02.003": (4, [("03.001", "FS", 0), ("03.006", "FS", 0), ("01.005", "FS", 0), ("02.001", "FS", 0), ("04.005", "SS", 4)]),
    "05.001": (22, [("02.003", "FS", 0), ("04.003", "SS", 4)]), "05.002": (2, [("05.001", "FS", 0)]), "05.003": (6, [("05.001", "SS", 14)]),
    "05.004": (4, [("05.001", "SS", 12)]), "05.005": (1, [("05.001", "SS", 14)]), "05.006": (1, [("05.001", "SS", 14)]), "05.007": (1, [("05.001", "SS", 14)]),
    "02.004": (3, [("02.003", "FS", 0)]), "02.005": (6, [("02.004", "FS", 0)]),
    "06.001": (4, [("02.003", "FS", 0)]), "06.002": (2, [("06.001", "FS", 0)]), "06.003": (2, [("02.003", "FS", 0)]), "06.004": (1, [("02.003", "FS", 0)]),
    "06.005": (4, [("02.005", "FS", 0), ("02.002", "FS", 0)]), "06.006": (1, [("02.003", "FS", 0)]), "06.007": (2, [("02.003", "FS", 0)]),
    "06.008": (6, [("04.003", "FS", 0), ("06.002", "FS", 0)]),
    "07.001": (3, [("05.001", "FS", 0), ("06.008", "FS", 0), ("06.005", "FS", 0)]), "07.002": (1, [("07.001", "FS", 0)]), "07.003": (4, [("07.002", "FS", 0)]),
    "07.004": (3, [("07.003", "FS", 0)]), "07.005": (0, []),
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
    c2.append(call("PATCH", "/api/v1/schedule/07.005", {"duration": days, "predecessors": [{"code": "01.006", "type": "SS", "lag": 0}]}))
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
    c2.append(call("POST", "/api/v1/render", {"plan": P_MODEL, "yaw": -40, "pitch": 15, "zoom": 2.0,
                                              "snapshot": os.path.join(D_["render"], T("Vista 3D del modelo", "3D model view") + ".png")}))
    c2.append(call("GET", "/api/v1/project", save=os.path.join(D_["data"], "project.json")))
    c2.append(call("GET", "/api/v1/plans", save=os.path.join(D_["data"], "plans.json")))
    return c2

AREAS = {"saloon": (X_SAL - X_COCK) * 2 * dh_half(X_COCK), "cockpit": X_COCK * 2 * (ysh(0.1) - 0.12), "fly": (FLY1 - FLY0) * 2 * FLYH}
meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D_, "plans": SHEETS, "script": "lancha_flybridge.py",
        "about": T("Lancha de 12,40 m con flybridge, diseñada para este ejemplo: el casco, los planos, los cálculos, el presupuesto\ny la programación de la construcción son propios.",
                   "12.40 m flybridge motor yacht, designed for this example: the hull, drawings, calculations, budget\nand build schedule are our own."),
        "plans_text": T("diez láminas A3 (perfil, cubiertas, formas, estructura, máquinas, instalaciones y prestaciones): PDF de todas, cada una en PNG y en DXF",
                        "ten A3 sheets (profile, decks, lines, structure, engines, systems and performance): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria descriptiva y de cálculo (Word) y el cuadro de pesos (Excel)", "the description and calculations (Word) and the weight estimate (Excel)"),
        "built": {"ground": round(AREAS["saloon"] + AREAS["cockpit"], 2), "upper": round(AREAS["fly"], 2)},
        "areas": [[T("Salón (cubierta principal)", "Saloon (main deck)"), round(AREAS["saloon"], 2)], [T("Bañera", "Cockpit"), round(AREAS["cockpit"], 2)],
                  [T("Flybridge", "Flybridge"), round(AREAS["fly"], 2)], [T("Eslora total", "Length overall"), round(LOA + PLAT, 2), "m"],
                  [T("Manga", "Beam"), round(2 * BH, 2), "m"], [T("Desplazamiento a plena carga", "Full-load displacement"), round(DISP, 1), "t"],
                  [T("Velocidad máxima", "Top speed"), round(V_MAX, 1), T("nudos", "knots")], [T("Velocidad de crucero", "Cruising speed"), round(V_CRU, 1), T("nudos", "knots")]]}
json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)

if len(sys.argv) > 3 and sys.argv[3] == "build2":
    json.dump({"calls": build2()}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build2")
elif len(sys.argv) <= 3:
    print("ok", len(calls), "llamadas;", OUT)
    print(f"Δ carena {DISP:.2f} t, pesos {W_TOT:.2f} t (rosca {LIGHT:.2f}), LCB {LCB:.2f} LCG {LCG:.2f}, KB {ZB - ZK:.2f} BM {BM:.2f} VCG {VCG:.2f} GM {GM:.2f}, "
          f"LWL {LWL:.2f} BWL {BWL:.2f}, casco {HULL_S:.1f} m² ({F_HULL}), mojada {WS:.1f} m² ({F_WS}), Vmax {V_MAX:.1f} Vcru {V_CRU:.1f} kn, {L_H:.0f} L/h, {RANGE:.0f} mn")

# ------------------------------------------------------------------ segunda pasada: la memoria y los cuadros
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
    pem = tree["amount"]
    weeks = round(sch["working_days"] / 5)
    md = [f"# {T('Memoria descriptiva y de cálculo', 'Description and calculations')}", "", f"## {NAME}", "",
          T("Obra de ejemplo de BIM30. Todo (planos, cálculos, presupuesto, programación y estos documentos) se ha hecho con la propia app, por su API.",
            "BIM30 sample project. Everything (drawings, calculations, budget, schedule and these documents) was made with the app itself, through its API."), "",
          f"## 1. {T('Objeto', 'Purpose')}", "",
          T(f"Construcción en astillero de una lancha a motor de {num(LOA)} m de casco con flybridge, de categoría de diseño B (mar abierto), en poliéster reforzado con fibra de vidrio sobre moldes. "
            "Esta memoria describe el barco, justifica su carena, su estabilidad inicial y sus prestaciones, y resume el presupuesto y el plazo de la construcción.",
            f"Yard construction of a {num(LOA)} m (hull) motor yacht with a flybridge, design category B (offshore), in glass-reinforced polyester on moulds. "
            "This report describes the boat, justifies its hull, initial stability and performance, and summarises the build budget and schedule."), "",
          f"## 2. {T('Características principales', 'Main particulars')}", "",
          f"| {T('Característica', 'Particular')} | {T('Valor', 'Value')} |", "|---|---|",
          f"| {T('Eslora total (con plataforma)', 'Length overall (with platform)')} | {num(LOA + PLAT)} m |", f"| {T('Eslora del casco', 'Hull length')} | {num(LOA)} m |",
          f"| {T('Eslora en la flotación', 'Waterline length')} | {num(LWL)} m |", f"| {T('Manga máxima', 'Maximum beam')} | {num(2 * BH)} m |",
          f"| {T('Manga en la flotación', 'Waterline beam')} | {num(BWL)} m |", f"| {T('Calado (hélices)', 'Draught (propellers)')} | 1,16 m |" if ES else "| Draught (propellers) | 1.16 m |",
          f"| {T('Desplazamiento a plena carga', 'Full-load displacement')} | {num(DISP, 1)} t |", f"| {T('Motores', 'Engines')} | 2 × {P_KW} kW {T('diésel', 'diesel')} |",
          f"| {T('Combustible / agua / negras', 'Fuel / water / holding')} | {FUEL_L} / {WATER_L} / {HOLD_L} L |", f"| {T('Plazas (día / noche)', 'Persons (day / night)')} | 12 / 4 |",
          f"| {T('Categoría de diseño', 'Design category')} | B |", "",
          f"## 3. {T('Descripción', 'Description')}", "",
          f"- {T('Casco', 'Hull')}: " + T(f"en V profunda con pantoque vivo ({num(DEADRISE, 0)}° de astilla muerta en el espejo), fondo macizo de seis capas de biaxial de 800 g/m² y costados en sándwich con núcleo de PVC; cuatro largueros, varengas cada 0,60 m y cuatro mamparos estructurales.",
                                          f"deep-V hard-chine ({num(DEADRISE, 0)}° deadrise at the transom), solid bottom of six layers of 800 g/m² biaxial and sandwich topsides with a PVC core; four stringers, floors every 0.60 m and four structural bulkheads."),
          f"- {T('Cubierta y flybridge', 'Deck and flybridge')}: " + T("cubierta, superestructura, flybridge y hardtop en sándwich de 25 mm; bañera, pasillos y plataforma en teca; barandilla de inoxidable.",
                                                                      "deck, deckhouse, flybridge and hardtop in 25 mm sandwich; teak cockpit, side decks and platform; stainless steel rail."),
          f"- {T('Distribución', 'Layout')}: " + T("bañera con banco y escalera al flybridge; salón con cocina en L, sofá en U y gobierno interior; abajo, camarote de proa con cama doble en isla, camarote de invitados con dos camas y aseo con ducha; cámara de máquinas y pañol a popa.",
                                                   "cockpit with bench and ladder to the flybridge; saloon with L-galley, U-settee and lower helm; below, a forward cabin with an island double berth, a guest cabin with two singles and a head with shower; engine room and lazarette aft."),
          f"- {T('Propulsión', 'Propulsion')}: " + T(f"dos motores diésel de {P_KW} kW con inversor 2:1 y línea de ejes, hélices de bronce de cuatro palas, arbotantes y dos timones con gobierno hidráulico; grupo electrógeno de 9 kW.",
                                                     f"two {P_KW} kW diesel engines with 2:1 gearboxes and shaft lines, four-blade bronze propellers, struts and two rudders with hydraulic steering; 9 kW generator."),
          f"- {T('Instalaciones', 'Systems')}: " + T("24 V y 230 V con toma de puerto, cargador e inversor; agua dulce a presión con calentador, aguas negras, tres bombas de achique y extinción automática en la cámara de máquinas.",
                                                     "24 V and 230 V with shore power, charger and inverter; pressurised fresh water with heater, holding tank, three bilge pumps and a fixed fire extinguisher in the engine room."), "",
          f"## 4. {T('Cálculos', 'Calculations')}", "",
          f"### 4.1 {T('Carena', 'Hull hydrostatics')}", "",
          T(f"Las formas del casco (plano 06) se integran sección a sección hasta la flotación de proyecto: volumen de carena {num(VOL, 2)} m³, desplazamiento {num(DISP, 2)} t en agua de mar, centro de carena a {num(LCB)} m del espejo y a {num(ZB - ZK)} m sobre la quilla (KB). "
            f"Superficie de la flotación {num(AWP, 1)} m² ({num(AWP * 1.025 / 100, 3)} t por cm de inmersión); superficie mojada {num(WS, 1)} m².",
            f"The hull lines (plan 06) are integrated section by section up to the design waterline: displaced volume {num(VOL, 2)} m³, displacement {num(DISP, 2)} t in sea water, centre of buoyancy {num(LCB)} m from the transom and {num(ZB - ZK)} m above the keel (KB). "
            f"Waterplane area {num(AWP, 1)} m² ({num(AWP * 1.025 / 100, 3)} t per cm immersion); wetted surface {num(WS, 1)} m²."), "",
          f"### 4.2 {T('Pesos y centro de gravedad', 'Weights and centre of gravity')}", "",
          f"| {T('Partida', 'Item')} | {T('Peso (t)', 'Weight (t)')} | x (m) | z (m) |", "|---|---:|---:|---:|"]
    for n_, w_, x_, z_ in WEIGHTS: md.append(f"| {n_} | {num(w_)} | {num(x_)} | {num(z_)} |")
    md += [f"| **{T('Plena carga', 'Full load')}** | **{num(W_TOT)}** | **{num(LCG)}** | **{num(VCG)}** |", "",
           T(f"El peso a plena carga ({num(W_TOT, 2)} t) coincide con el desplazamiento de la carena ({num(DISP, 2)} t): el barco flota en su flotación de proyecto. "
             f"El centro de gravedad queda a {num(LCG)} m del espejo, {num(abs(LCG - LCB), 2)} m {'a proa' if LCG > LCB else 'a popa'} del centro de carena: un ligero asiento, que se corrige con los flaps.",
             f"The full-load weight ({num(W_TOT, 2)} t) matches the hull displacement ({num(DISP, 2)} t): the boat floats at its design waterline. "
             f"The centre of gravity is {num(LCG)} m from the transom, {num(abs(LCG - LCB), 2)} m {'forward' if LCG > LCB else 'aft'} of the centre of buoyancy: a slight trim, corrected with the trim tabs."), "",
           f"### 4.3 {T('Estabilidad inicial', 'Initial stability')}", "",
           T(f"Radio metacéntrico BM = I / V = {num(IT, 2)} / {num(VOL, 2)} = {num(BM)} m; KM = KB + BM = {num(ZB - ZK + BM)} m sobre la quilla. "
             f"Con el centro de gravedad a {num(VCG - ZK)} m sobre la quilla, la altura metacéntrica es GM = {num(GM)} m, holgada para un barco de recreo de esta eslora (la norma ISO 12217-1 la comprueba con la prueba de estabilidad tras la botadura).",
             f"Metacentric radius BM = I / V = {num(IT, 2)} / {num(VOL, 2)} = {num(BM)} m; KM = KB + BM = {num(ZB - ZK + BM)} m above the keel. "
             f"With the centre of gravity {num(VCG - ZK)} m above the keel, the metacentric height is GM = {num(GM)} m, ample for a pleasure boat of this length (ISO 12217-1 checks it with the inclining test after launch)."), "",
           f"### 4.4 {T('Velocidad y autonomía', 'Speed and range')}", "",
           T(f"Por la fórmula de Crouch para cascos de planeo, V = C · √(P / Δ) con C = {C_CROUCH}: a plena potencia ({N_ENG * P_KW} kW) y plena carga, {num(V_MAX, 1)} nudos; a crucero (75 %), {num(V_CRU, 1)} nudos. "
             f"A crucero los motores gastan unos {num(L_H, 0)} L/h ({SFC} g/kWh): con el 10 % de reserva, la autonomía es de {num(RANGE, 0)} millas. La curva está en el plano 10.",
             f"By Crouch's formula for planing hulls, V = C · √(P / Δ) with C = {C_CROUCH}: at full power ({N_ENG * P_KW} kW) and full load, {num(V_MAX, 1)} knots; at cruise (75 %), {num(V_CRU, 1)} knots. "
             f"At cruise the engines burn about {num(L_H, 0)} L/h ({SFC} g/kWh): with a 10 % reserve the range is {num(RANGE, 0)} nautical miles. The curve is on plan 10."), "",
           T("Son cálculos de anteproyecto: el barco real lo firma un ingeniero naval, con la prueba de estabilidad y las pruebas de mar.",
             "These are preliminary design calculations: the real boat is signed off by a naval architect, with the inclining test and sea trials."), "",
           f"## 5. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Coste de construcción', 'Build cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Precio de venta (con gastos generales y beneficio)', 'Sale price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T(f"Precios orientativos, sin el IVA ni el impuesto de matriculación. El capítulo de propulsión es el mayor: los dos motores, solo de compra, son el {num(100 * N_ENG * R['MT.MOT'][3] / pem, 0)} % del coste.",
             f"Indicative prices, without VAT or registration tax. Propulsion is the largest chapter: the two engines alone, at purchase price, are {num(100 * N_ENG * R['MT.MOT'][3] / pem, 0)} % of the cost."), "",
           f"## 6. {T('Plazo de construcción', 'Build schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y botadura con pruebas y certificación hasta el {fdate(sch['finish'])}: {sch['working_days']} días laborables (unas {weeks} semanas). El casco y la cubierta se laminan a la vez en sus moldes; la cubierta se une al casco cuando están dentro los motores, los depósitos y los mamparos.",
             f"Start on {fdate(sch['start'])}; launch, trials and certification until {fdate(sch['finish'])}: {sch['working_days']} working days (about {weeks} weeks). Hull and deck are laminated at the same time in their moulds; the deck is joined to the hull once the engines, tanks and bulkheads are in."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 7. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D_['planos'])}: {T('diez láminas A3 en PDF, PNG y DXF', 'ten A3 sheets as PDF, PNG and DXF')}.",
           f"- {os.path.basename(D_['render'])}: {T('la vista 3D del modelo', 'the 3D model view')}.",
           f"- {os.path.basename(D_['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D_['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D_['docs'])}: {T('esta memoria y el cuadro de pesos en Excel', 'this report and the weight estimate in Excel')}.",
           f"- {os.path.basename(B30)}: {T('el barco entero, que se abre con BIM30', 'the whole boat, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md),
                                               "path": os.path.join(D_["docs"], T("Memoria descriptiva y de cálculo", "Description and calculations") + ".docx")})]
    rows = [[n_, w_, x_, z_, round(w_ * x_, 3), round(w_ * z_, 3)] for n_, w_, x_, z_ in WEIGHTS]
    rows.append([T("Plena carga", "Full load"), round(W_TOT, 3), round(LCG, 3), round(VCG, 3), round(W_TOT * LCG, 3), round(W_TOT * VCG, 3)])
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T(f"Cuadro de pesos: {num(W_TOT, 2)} t a plena carga, carena de {num(DISP, 2)} t, GM = {num(GM)} m",
                                                                 f"Weight estimate: {num(W_TOT, 2)} t at full load, {num(DISP, 2)} t displacement, GM = {num(GM)} m"),
                                                   "sheet": T("Pesos", "Weights"),
                                                   "columns": [T("Partida", "Item"), T("Peso (t)", "Weight (t)"), "x (m)", "z (m)", T("Momento x (t·m)", "x moment (t·m)"), T("Momento z (t·m)", "z moment (t·m)")],
                                                   "rows": rows, "path": os.path.join(D_["docs"], T("Cuadro de pesos", "Weight estimate") + ".xlsx")}))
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
    meta["naval"] = {"loa": round(LOA + PLAT, 2), "hull": LOA, "lwl": round(LWL, 2), "beam": round(2 * BH, 2), "bwl": round(BWL, 2), "draught": 1.16,
                     "displacement_t": round(DISP, 2), "volume_m3": round(VOL, 2), "lcb": round(LCB, 2), "kb": round(ZB - ZK, 3), "bm": round(BM, 3), "kg": round(VCG - ZK, 3),
                     "gm": round(GM, 3), "awp": round(AWP, 2), "wetted": round(WS, 1), "deadrise": round(DEADRISE, 1), "weights": [[n_, w_, x_, z_] for n_, w_, x_, z_ in WEIGHTS],
                     "weight_t": round(W_TOT, 2), "lcg": round(LCG, 2), "vcg": round(VCG, 3), "power_kw": N_ENG * P_KW, "v_max": round(V_MAX, 1), "v_cruise": round(V_CRU, 1),
                     "fuel_lh": round(L_H), "range_nm": round(RANGE), "fuel_l": FUEL_L, "water_l": WATER_L, "crouch": C_CROUCH, "sheets": [5, 6, 9]}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
