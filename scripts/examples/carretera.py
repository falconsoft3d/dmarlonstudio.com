#!/usr/bin/env python3
"""Obra de ejemplo 7: una carretera de 10 km entre dos núcleos.

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que construyen la obra entera con la
propia app: el trazado en planta (rectas y curvas circulares), el levantamiento de una franja de
±160 m a lo largo del eje, la rasante con sus acuerdos parabólicos, el cálculo perfil a perfil del
desmonte y el terraplén con sus taludes, la curva de masas, los perfiles longitudinales y
transversales, la sección tipo, el esquema de drenaje y defensas, el presupuesto medido desde el
terreno, la programación, la memoria y los cuadros.

    python3 scripts/examples/carretera.py <carpeta de salida> <idioma es|en>            (build)
    python3 scripts/examples/carretera.py <carpeta de salida> <idioma es|en> build2     (con la tabla de perfiles)
    python3 scripts/examples/carretera.py <carpeta de salida> <idioma es|en> build3     (exportar)
    python3 scripts/examples/carretera.py <carpeta de salida> <idioma es|en> docs
"""
import bisect, json, math, os, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
PASS = sys.argv[3] if len(sys.argv) > 3 else "build"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "carretera-10-km"
NAME = T("Carretera de 10 km entre dos núcleos", "10 km road between two villages")
ROAD = T("Carretera de enlace", "Link road")

# ------------------------------------------------------------------ el trazado en planta (metros)
LENGTH = 10000.0
HEAD0 = math.radians(10)       # el rumbo del primer tramo
SEGS = [("T", 700), ("C", 850, 60), ("T", 1000), ("C", 1000, -100), ("T", 900), ("C", 900, 62), ("T", 1200), ("C", 1100, -22), ("T", 0)]
def alignment(step=10.0):
    """Los puntos del eje (cada [step] m, también en las curvas) y la lista de alineaciones."""
    x = y = 0.0
    h = HEAD0
    pts, al, s = [(0.0, 0.0)], [], 0.0
    for sg in SEGS:
        if sg[0] == "T":
            L = sg[1] or LENGTH - s
            n = max(1, int(round(L / step)))
            for k in range(1, n + 1): pts.append((x + math.cos(h) * L * k / n, y + math.sin(h) * L * k / n))
            al.append(("T", s, s + L, 0, 0))
        else:
            R, ang = sg[1], math.radians(sg[2])
            L = R * abs(ang)
            n = max(2, int(round(L / step)))
            sgn = 1 if ang > 0 else -1
            cx, cy = x - sgn * R * math.sin(h), y + sgn * R * math.cos(h)
            a0 = math.atan2(y - cy, x - cx)
            for k in range(1, n + 1):
                a = a0 + ang * k / n
                pts.append((cx + R * math.cos(a), cy + R * math.sin(a)))
            al.append(("C", s, s + L, R, sg[2]))
            h += ang
        x, y = pts[-1]
        s += L
    return pts, al
RAW, ALIGN = alignment()
X0 = 1000 - min(p[0] for p in RAW)
Y0 = 1000 - min(p[1] for p in RAW)
AXIS = [(round(x + X0, 3), round(y + Y0, 3)) for x, y in RAW]
CUM = [0.0]
for i in range(1, len(AXIS)): CUM.append(CUM[-1] + math.dist(AXIS[i - 1], AXIS[i]))
LENGTH = CUM[-1]
def at(s):
    """El punto del eje a [s] m y la normal a la izquierda (antes del origen y tras el final, en la prolongación del eje)."""
    if s < 0 or s > LENGTH:
        (x, y), (nx, ny) = at(0.0 if s < 0 else LENGTH)
        d = s if s < 0 else s - LENGTH
        return (x + ny * d, y - nx * d), (nx, ny)
    i = max(1, min(len(AXIS) - 1, bisect.bisect_left(CUM, s)))
    (ax, ay), (bx, by) = AXIS[i - 1], AXIS[i]
    t = (s - CUM[i - 1]) / max(1e-9, CUM[i] - CUM[i - 1])
    dx, dy = bx - ax, by - ay
    l = math.hypot(dx, dy)
    return (ax + dx * t, ay + dy * t), (-dy / l, dx / l)

# ------------------------------------------------------------------ el terreno
RIVER_S, HILL_S = 4250.0, 7350.0
(RX, RY), (RNX, RNY) = at(RIVER_S)       # el arroyo cruza el eje en el PK 4+250, casi en perpendicular
(HX, HY), (HNX, HNY) = at(HILL_S)
HX, HY = HX + HNX * 260, HY + HNY * 260   # un cerro a 260 m a la izquierda del PK 7+350
def zt(x, y):
    u, v = x - X0, y - Y0
    z = 182 + 0.0045 * u + 0.006 * v + 11 * math.sin(u / 880) * math.cos(v / 1250) + 6.5 * math.sin((u + v) / 540) + 2.2 * math.sin(u / 160) * math.cos(v / 210)
    along = (x - RX) * RNY - (y - RY) * RNX      # la distancia al arroyo (cruza el eje en perpendicular, por la normal)
    z -= 15.0 * math.exp(-along ** 2 / (2 * 210 ** 2))
    z += 24.0 * math.exp(-((x - HX) ** 2 + (y - HY) ** 2) / (2 * 520 ** 2))
    return round(z, 2)
OFFS = [-160, -120, -90, -65, -45, -30, -18, -8, 0, 8, 18, 30, 45, 65, 90, 120, 160]
POINTS = []
for k in range(-4, int(LENGTH // 25) + 6):   # 100 m más allá de cada extremo
    (px, py), (nx, ny) = at(k * 25.0)
    for o in OFFS:
        x, y = px + nx * o, py + ny * o
        POINTS.append([f"T{len(POINTS) + 1:04d}", round(x, 3), round(y, 3), zt(x, y)])
def ground(s):
    (x, y), _ = at(s)
    return zt(x, y)

# ------------------------------------------------------------------ la sección y la rasante
LANE, SHOULDER, BERM = 3.5, 1.5, 0.75
PAVED = 2 * LANE + 2 * SHOULDER           # 10,00 m
WIDTH = PAVED + 2 * BERM                  # 11,50 m de plataforma
CROSSFALL, CUT_SLOPE, FILL_SLOPE, SWELL, TOPSOIL = 2.0, 1.0, 1.5, 1.20, 0.30
STEP = 20.0
KV_CREST, KV_SAG = 6000.0, 4500.0         # los parámetros de los acuerdos (convexo y cóncavo)
PVI_S = [0, 700, 1450, 2250, 3050, 3800, 4600, 5350, 6150, 6950, 7750, 8600, 10000]
SHIFT = float(os.environ.get("ROAD_SHIFT", "-0.35"))
def smooth(s, win=760):
    n = 17
    return sum(ground(min(LENGTH, max(0.0, s - win / 2 + win * k / (n - 1)))) for k in range(n)) / n
def make_pvis():
    pv = [[float(s), round(smooth(s) + SHIFT, 2)] for s in PVI_S]
    pv[-1][0] = round(LENGTH, 3)
    pv[0][1], pv[-1][1] = round(ground(0) + 0.6, 2), round(ground(LENGTH) + 0.6, 2)
    for i in range(1, len(pv)):   # la pendiente, 5 % como mucho
        g = (pv[i][1] - pv[i - 1][1]) / (pv[i][0] - pv[i - 1][0])
        if abs(g) > 0.05: pv[i][1] = round(pv[i - 1][1] + math.copysign(0.05, g) * (pv[i][0] - pv[i - 1][0]), 2)
    out = []
    for i, (s, z) in enumerate(pv):
        L = 0
        if 0 < i < len(pv) - 1:
            g1 = (z - pv[i - 1][1]) / (s - pv[i - 1][0])
            g2 = (pv[i + 1][1] - z) / (pv[i + 1][0] - s)
            kv = KV_CREST if g2 < g1 else KV_SAG
            L = max(80, round(kv * abs(g2 - g1) / 10) * 10)
            L = min(L, 0.8 * min(s - pv[i - 1][0], pv[i + 1][0] - s))
        out.append([round(s, 3), z, L])
    return out
PVIS = make_pvis()
def grade_of(i): return (PVIS[i + 1][1] - PVIS[i][1]) / (PVIS[i + 1][0] - PVIS[i][0])

# Las obras de drenaje transversal: en los fondos de vaguada del terreno, donde la carretera va en terraplén
def odts():
    out, ss = [], [k * 10.0 for k in range(int(LENGTH // 10) + 1)]
    g = [ground(s) for s in ss]
    for i in range(30, len(ss) - 30):
        if g[i] == min(g[i - 30:i + 31]) and all(abs(ss[i] - o) > 600 for o in out): out.append(ss[i])
    return out
ODT = odts()

# ------------------------------------------------------------------ JSON del CAD
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def pline(pts, l, closed=False, c=None, g=None):
    e = {"t": "polyline", "p": P(pts), "l": l}
    if closed: e["cl"] = True
    if c: e["c"] = c
    if g: e["g"] = g
    return e
def line(a, b, l, c=None):
    e = {"t": "line", "p": P([a, b]), "l": l}
    if c: e["c"] = c
    return e
def text(x, y, s, h, l=None, rot=0, c=None):
    e = {"t": "text", "p": P([(x, y)]), "x": s, "h": h, "l": l or L_TXT}
    if rot: e["rot"] = round(rot, 2)
    if c: e["c"] = c
    return e
def circle(x, y, r, l): return {"t": "circle", "p": P([(x, y)]), "r": r, "l": l}
def dim(a, b, through, l=None): return {"t": "dim", "p": P([a, b, through]), "l": l or L_DIM}
def plan(layers, ents, extra=None): return {"message": "", "ops": layers + (extra or []) + [{"op": "add", "entities": ents}]}
def num(v, d=2):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t
def pk(s):
    s = round(s)
    k = int(math.floor(s / 1000 + 1e-9))
    return f"{k}+{int(round(s - k * 1000)):03d}"

L_TXT, L_DIM, L_NORTH, L_AXIS = T("Textos", "Text"), T("Cotas", "Dimensions"), T("Norte", "North"), T("EJE", "AXIS")
L_DRAIN, L_SIGN, L_GRID = T("Drenaje", "Drainage"), T("Señalización y defensas", "Signs and barriers"), T("Cuadrícula", "Grid")
L_PAVE, L_SOIL, L_CHART = T("Firme", "Pavement"), T("Terreno", "Ground"), T("Gráfico", "Chart")
LAYERS = [layer(L_TXT, 7), layer(L_DIM, 140), layer(L_NORTH, 7)]
ORIGIN, DEST = T("Núcleo de origen", "Start village"), T("Núcleo de destino", "End village")

def north(e, x, y, s):
    e.append(pline([(x, y), (x + s * 0.33, y - s * 0.17), (x, y + s), (x - s * 0.33, y - s * 0.17)], L_NORTH, closed=True))
    e.append(text(x - s * 0.18, y + s * 1.15, "N", s * 0.38, L_NORTH))

def stretch_box(a, b, margin=230):
    xs, ys = [], []
    s = a
    while s <= b + 1e-6:
        (x, y), _ = at(s)
        xs.append(x); ys.append(y)
        s += 20
    return [round(min(xs) - margin), round(min(ys) - margin), round(max(xs) + margin), round(max(ys) + margin)]
STRETCH = [(0, 2500), (2500, 5000), (5000, 7500), (7500, LENGTH)]

def plan_general():
    e = []
    xs, ys = [p[0] for p in AXIS], [p[1] for p in AXIS]
    x0, y1 = min(xs), max(ys)
    e.append(text(x0 - 150, y1 + 420, T(f"{ROAD}: planta general del trazado, {num(LENGTH / 1000, 2)} km, plataforma de {num(WIDTH)} m",
                                       f"{ROAD}: general plan of the route, {num(LENGTH / 1000, 2)} km, {num(WIDTH)} m formation"), 95))
    north(e, max(xs) + 120, y1 + 120, 240)
    (sx, sy), _ = at(0)
    (ex, ey), _ = at(LENGTH)
    e.append(circle(sx, sy, 60, L_TXT)); e.append(text(sx - 120, sy - 210, ORIGIN + " (PK 0+000)", 70))
    e.append(circle(ex, ey, 60, L_TXT)); e.append(text(ex - 900, ey + 120, DEST + f" (PK {pk(LENGTH)})", 70))
    (rx, ry), (rnx, rny) = at(RIVER_S)
    e.append(pline([(rx - rny * 900 - rnx * 0, ry + rnx * 900), (rx + rny * 900, ry - rnx * 900)], L_DRAIN, c=5, g=T("Arroyo", "Stream")))
    e.append(text(rx + rny * 600 + 40, ry - rnx * 600, T("Arroyo", "Stream"), 60, L_DRAIN, c=5))
    for kind, a, b, R, ang in ALIGN:   # las curvas, con su radio
        if kind != "C": continue
        (mx, my), (mnx, mny) = at((a + b) / 2)
        side = 1 if ang < 0 else -1
        e.append(text(mx + mnx * 170 * side - 150, my + mny * 170 * side, f"R = {num(R, 0)} m", 60))
    for a, b in STRETCH:   # los tramos de las plantas de detalle
        bx = stretch_box(a, b)
        e.append(pline([(bx[0], bx[1]), (bx[2], bx[1]), (bx[2], bx[3]), (bx[0], bx[3])], L_GRID, closed=True, c=9))
        e.append(text(bx[0] + 30, bx[3] - 90, T(f"Tramo PK {pk(a)} a {pk(b)}", f"Stretch {pk(a)} to {pk(b)}"), 55, L_GRID, c=9))
    return plan(LAYERS + [layer(L_DRAIN, 5), layer(L_GRID, 9)], e)

def plan_stretch(k):
    a, b = STRETCH[k]
    bx = stretch_box(a, b)
    e = []
    e.append(text(bx[0] + 40, bx[3] + 60, T(f"Planta del tramo {k + 1}: PK {pk(a)} a {pk(b)}. Desmonte (naranjas) y terraplén (verdes) por profundidades; curvas de nivel cada 2 m",
                                          f"Plan of stretch {k + 1}: {pk(a)} to {pk(b)}. Cut (oranges) and fill (greens) by depth; contours every 2 m"), 30))
    north(e, bx[2] - 90, bx[3] - 230, 120)
    for kind, s0, s1, R, ang in ALIGN:   # los datos de las curvas del tramo
        if kind != "C" or s1 < a or s0 > b: continue
        (mx, my), (mnx, mny) = at(max(a, min(b, (s0 + s1) / 2)))
        side = 1 if ang < 0 else -1   # por fuera de la curva
        lab = f"R = {num(R, 0)} m · L = {num(s1 - s0, 1)} m"
        tl = len(lab) * 20 * 0.55
        cx, cy = mx + mnx * 150 * side, my + mny * 150 * side
        e.append(text(cx - tl / 2, cy - 10, lab, 20))
        e.append(text(cx - tl / 2, cy - 42, f"PK {pk(s0)} – {pk(s1)}", 16))
    for s in ODT:
        if a <= s <= b:
            (x, y), (nx, ny) = at(s)
            e.append(line((x - nx * 60, y - ny * 60), (x + nx * 60, y + ny * 60), L_DRAIN, c=5))
            e.append(text(x + nx * 66, y + ny * 66, T(f"ODT PK {pk(s)}: tubo Ø1.800", f"Culvert {pk(s)}: Ø1,800 pipe"), 16, L_DRAIN, c=5))
    if a <= RIVER_S <= b:
        (rx, ry), (rnx, rny) = at(RIVER_S)
        e.append(pline([(rx - rny * 600, ry + rnx * 600), (rx + rny * 600, ry - rnx * 600)], L_DRAIN, c=5, g=T("Arroyo", "Stream")))
    return plan(LAYERS + [layer(L_DRAIN, 5)], e, [{"op": "window", "box": bx}])

def plan_typical():
    """La sección tipo: plataforma, firme, cuneta en desmonte y taludes, en metros."""
    e = []
    b = WIDTH / 2
    cf = CROSSFALL / 100
    def zt_(o): return -cf * abs(o)          # la superficie (bombeo a dos aguas)
    layers_ = [(T("Rodadura AC16 surf D", "Surface course AC16 surf D"), 0.05), (T("Intermedia AC22 bin S", "Binder course AC22 bin S"), 0.07),
               (T("Zahorra artificial", "Crushed aggregate base"), 0.25), (T("Suelo seleccionado (explanada E2)", "Selected soil (E2 formation)"), 0.50)]
    depth = 0
    wtop = PAVED / 2
    for i, (nm, t) in enumerate(layers_):
        w0 = wtop + (0.0 if i < 2 else BERM * 0.6 if i == 2 else BERM)
        top = [(o, zt_(o) - depth) for o in (-w0, 0, w0)]
        bot = [(o, zt_(o) - depth - t) for o in (-w0 - t * 1.5, 0, w0 + t * 1.5)]
        e.append(pline(top + bot[::-1], L_PAVE, closed=True, c=8 if i < 2 else 2 if i == 2 else 30))
        depth += t
    # la plataforma: bermas y taludes; a la izquierda, desmonte con cuneta; a la derecha, terraplén
    ze = zt_(b)
    e.append(pline([(-b, ze), (-b - 1.0, ze - 0.5), (-b - 1.5, ze - 0.2), (-b - 1.5 - 3.6 * CUT_SLOPE, ze - 0.2 + 3.6), (-b - 1.5 - 3.6 * CUT_SLOPE - 4, ze - 0.2 + 3.6 + 0.6)], L_SOIL, c=30))
    e.append(pline([(b, ze), (b + 4.2 * FILL_SLOPE, ze - 4.2), (b + 4.2 * FILL_SLOPE + 4, ze - 4.5)], L_SOIL, c=3))
    e.append(line((0, 0.6), (0, -2.4), L_AXIS, c=1))
    e.append(text(-1.0, 0.75, T("Eje", "Axis"), 0.32, L_AXIS))
    y = 1.8
    for x0, x1, lab in [(-b, -PAVED / 2, T("berma", "berm")), (-PAVED / 2, -LANE, T("arcén", "shoulder")), (-LANE, 0, T("carril", "lane")),
                        (0, LANE, T("carril", "lane")), (LANE, PAVED / 2, T("arcén", "shoulder")), (PAVED / 2, b, T("berma", "berm"))]:
        e.append(dim((x0, ze), (x1, ze), (x0, y)))
        e.append(text((x0 + x1) / 2 - len(lab) * 0.09, y + 0.55, lab, 0.26))
    e.append(dim((-b, ze), (b, ze), (-b, y + 1.4)))
    e.append(text(-2.6, y + 2.3, T(f"Plataforma {num(WIDTH)} m · bombeo {num(CROSSFALL, 0)} %", f"Formation {num(WIDTH)} m · crossfall {num(CROSSFALL, 0)} %"), 0.36))
    e.append(text(-b - 8.5, ze + 2.4, T(f"Desmonte {num(CUT_SLOPE, 0)}:1", f"Cut {num(CUT_SLOPE, 0)}:1"), 0.34))
    e.append(text(-b - 3.6, ze - 1.3, T("Cuneta triangular revestida", "Lined V-ditch"), 0.26))
    e.append(text(b + 3.6, ze - 1.2, T(f"Terraplén {num(FILL_SLOPE, 1)}:1", f"Fill {num(FILL_SLOPE, 1)}:1"), 0.34))
    e.append(text(-11, 4.9, T("Sección tipo (en desmonte a la izquierda y en terraplén a la derecha)", "Typical section (cut on the left and fill on the right)"), 0.5))
    # el detalle del firme: los espesores, 10 veces más grandes
    dx, dy = 9.0, 4.0
    e.append(text(dx, dy + 0.5, T("Detalle del firme (sin escala)", "Pavement detail (not to scale)"), 0.32))
    z = dy
    for i, (nm, t) in enumerate(layers_):
        h = max(0.55, t * 4)
        e.append(pline([(dx, z), (dx + 2.4, z), (dx + 2.4, z - h), (dx, z - h)], L_PAVE, closed=True, c=8 if i < 2 else 2 if i == 2 else 30))
        e.append(text(dx + 2.7, z - h / 2 - 0.1, f"{nm}: {num(t * 100, 0)} cm", 0.24))
        z -= h
    return plan(LAYERS + [layer(L_PAVE, 8), layer(L_SOIL, 30), layer(L_AXIS, 1)], e)

def plan_mass(road):
    """La curva de masas (Brückner): el volumen acumulado de desmonte menos terraplén, y las barras por cada 500 m."""
    st = road["stations"]
    e = []
    vmax = max(abs(s["mass"]) for s in st) or 1
    ky = 1400.0 / vmax          # unidades de dibujo por m³
    kx = 0.75                   # el PK, a 3/4 (para que quepa a 1:25.000)
    e.append(text(0, 1900, T("Diagrama de masas (curva de Brückner): desmonte acumulado − terraplén acumulado, en m³",
                             "Mass haul diagram (Brückner curve): cumulative cut − cumulative fill, in m³"), 120))
    e.append(line((0, 0), (LENGTH * kx, 0), L_GRID, c=8))
    step = 10 ** math.floor(math.log10(vmax / 2))
    step = step * (2 if vmax / step > 8 else 1)
    vlo = min(s["mass"] for s in st)
    v = math.floor(min(0.0, vlo) / step) * step
    while v <= vmax + 1e-6:
        e.append(line((0, v * ky), (LENGTH * kx, v * ky), L_GRID, c=9))
        e.append(text(-1050, v * ky - 30, num(v, 0), 70, L_GRID))
        v += step
    for k in range(0, int(LENGTH // 1000) + 1):
        e.append(line((k * 1000 * kx, -1500), (k * 1000 * kx, 1500), L_GRID, c=9))
        e.append(text(k * 1000 * kx - 150, -1680, pk(k * 1000), 75, L_GRID))
    e.append(pline([(s["pk"] * kx, s["mass"] * ky) for s in st], L_CHART, c=1))
    mx = max(st, key=lambda s: s["mass"])
    mn = min(st, key=lambda s: s["mass"])
    e.append(text(mx["pk"] * kx - 300, mx["mass"] * ky + 70, T(f"máx. {num(mx['mass'], 0)} m³", f"max. {num(mx['mass'], 0)} m³"), 70, L_CHART))
    e.append(text(mn["pk"] * kx - 300, mn["mass"] * ky - 160, T(f"mín. {num(mn['mass'], 0)} m³", f"min. {num(mn['mass'], 0)} m³"), 70, L_CHART))
    # las barras: desmonte (arriba) y terraplén (abajo) de cada 500 m, en otra escala
    by = -2550
    bars = []
    for k in range(int(math.ceil(LENGTH / 500))):
        a, b = k * 500, min(LENGTH, (k + 1) * 500)
        sa = min(st, key=lambda s: abs(s["pk"] - a))
        sb = min(st, key=lambda s: abs(s["pk"] - b))
        bars.append((a, b, sb["cut"] - sa["cut"], sb["fill"] - sa["fill"]))
    bmax = max(max(c, f) for _, _, c, f in bars) or 1
    kb = 520 / bmax
    e.append(line((0, by), (LENGTH * kx, by), L_GRID, c=8))
    e.append(text(0, by + 620, T("Desmonte (arriba) y terraplén (abajo) de cada 500 m, en m³", "Cut (above) and fill (below) of each 500 m, in m³"), 80))
    for a, b, c, f in bars:
        a, b = a * kx, b * kx
        for v, col in ((c, 30), (-f, 3)):
            if abs(v) < 1: continue
            e.append(pline([(a + 30, by), (b - 30, by), (b - 30, by + v * kb), (a + 30, by + v * kb)], L_CHART, closed=True, c=col))
            for k in range(1, 12): e.append(line((a + 30 + (b - a - 60) * k / 12, by), (a + 30 + (b - a - 60) * k / 12, by + v * kb), L_CHART, c=col))
        e.append(text(a + 40, by + max(c * kb, 0) + 40, num(c, 0), 46, L_CHART))
        e.append(text(a + 40, by - max(f * kb, 0) - 95, num(f, 0), 46, L_CHART))
    return plan(LAYERS + [layer(L_GRID, 9), layer(L_CHART, 1)], e)

def runs(st, cond):
    """Los tramos seguidos (PK de inicio y final) donde se cumple [cond] en los perfiles."""
    out, start = [], None
    for i, s in enumerate(st):
        ok = s.get("ok") and cond(s)
        if ok and start is None: start = s["pk"]
        if (not ok or i == len(st) - 1) and start is not None:
            end = s["pk"] if ok else st[i - 1]["pk"]
            if end > start: out.append((start, end))
            start = None
    return out

def plan_scheme(road):
    """El esquema lineal: desmonte y terraplén, cunetas, bajantes, ODT, barreras, curvas y pendientes, en dos filas de 5 km."""
    st = road["stations"]
    e = []
    BAND, TH, LAB = 130.0, 34.0, 1500.0
    rows = [T("Desmonte / terraplén", "Cut / fill"), T("Altura máx. (m)", "Max. height (m)"), T("Cunetas", "Ditches"), T("Bajantes", "Down drains"),
            T("ODT", "Culverts"), T("Barrera de seguridad", "Safety barrier"), T("Alineaciones", "Alignment"), T("Pendientes", "Grades")]
    cut_runs, fill_runs = runs(st, lambda s: s["diff"] < 0), runs(st, lambda s: s["diff"] >= 0)
    barrier = runs(st, lambda s: s["diff"] > 3.0)
    e.append(text(-LAB, 2 * (len(rows) + 2) * BAND + 120, T("Esquema de drenaje, señalización y defensas (a lo largo del eje)", "Drainage, signs and barriers scheme (along the axis)"), 62))
    for half in range(2):
        a0, a1 = half * 5000.0, min(LENGTH, (half + 1) * 5000.0)
        oy = (1 - half) * (len(rows) + 2) * BAND
        X = lambda s: s - a0
        Y = lambda r: oy + (len(rows) - r) * BAND
        for r, nm in enumerate(rows):
            e.append(text(-LAB + 20, Y(r) - BAND * 0.62, nm, TH))
            e.append(line((-LAB, Y(r)), (X(a1), Y(r)), L_GRID, c=8))
        e.append(line((-LAB, Y(len(rows))), (X(a1), Y(len(rows))), L_GRID, c=8))
        e.append(line((-LAB, Y(0)), (-LAB, Y(len(rows))), L_GRID, c=8))
        e.append(line((0, Y(0)), (0, Y(len(rows))), L_GRID, c=8))
        for k in range(int(a0 // 500), int(a1 // 500) + 1):
            s = k * 500.0
            if s > a1 + 1: break
            e.append(line((X(s), Y(len(rows))), (X(s), Y(len(rows)) - 40), L_GRID, c=8))
            e.append(text(X(s) - 70, Y(len(rows)) - 90, pk(s), 30, L_GRID))
        def band(r, s0, s1, c, lab=None, hatch=True):
            s0, s1 = max(a0, s0), min(a1, s1)
            if s1 <= s0: return
            y = Y(r) - BAND * 0.78
            e.append(pline([(X(s0), y), (X(s1), y), (X(s1), y + BAND * 0.56), (X(s0), y + BAND * 0.56)], L_CHART, closed=True, c=c))
            if hatch:   # relleno: un rayado denso
                n = max(1, int((s1 - s0) / 12))
                for k in range(1, n): e.append(line((X(s0 + (s1 - s0) * k / n), y), (X(s0 + (s1 - s0) * k / n), y + BAND * 0.56), L_CHART, c=c))
            if lab and s1 - s0 > 250: e.append(text(X((s0 + s1) / 2) - len(lab) * TH * 0.28, y + BAND * 0.62, lab, TH * 0.8))
        for s0, s1 in cut_runs: band(0, s0, s1, 30)
        for s0, s1 in fill_runs: band(0, s0, s1, 3)
        for s0, s1 in cut_runs + fill_runs:   # la altura máxima de cada tramo
            if min(a1, s1) - max(a0, s0) < 200: continue
            seg = [s for s in st if s0 <= s["pk"] <= s1 and s.get("ok")]
            h = max(abs(s["diff"]) for s in seg)
            e.append(text(X((max(a0, s0) + min(a1, s1)) / 2) - 60, Y(1) - BAND * 0.62, num(h, 1), TH))
        for s0, s1 in cut_runs: band(2, s0, s1, 5)
        for s in st:   # una bajante cada 100 m donde el terraplén pasa de 2 m
            if a0 <= s["pk"] <= a1 and s.get("ok") and s["diff"] > 2.0 and int(round(s["pk"])) % 100 == 0:
                e.append(line((X(s["pk"]), Y(3) - BAND * 0.8), (X(s["pk"]), Y(3) - BAND * 0.25), L_CHART, c=5))
        for s in ODT:
            if a0 <= s <= a1:
                e.append(circle(X(s), Y(4) - BAND * 0.5, 32, L_CHART))
                e.append(text(X(s) + 45, Y(4) - BAND * 0.62, f"PK {pk(s)} Ø1.800" if ES else f"{pk(s)} Ø1,800", TH * 0.8))
        for s0, s1 in barrier: band(5, s0, s1, 1)
        for kind, s0, s1, R, ang in ALIGN:
            band(6, s0, s1, 9 if kind == "T" else 4, (T("recta", "straight") if kind == "T" else f"R {num(R, 0)}"), hatch=False)
        for i in range(len(PVIS) - 1):
            s0, s1 = PVIS[i][0], PVIS[i + 1][0]
            g = grade_of(i) * 100
            band(7, s0 + 15, s1 - 15, 1 if g > 0 else 6, ("+" if g > 0 else "") + num(g, 2) + " %", hatch=False)
    return plan(LAYERS + [layer(L_GRID, 9), layer(L_CHART, 1)], e)

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.CAP", "labor", "Capataz de obra civil", "Civil works foreman", "h", 27.20)
res("MO.TOP", "labor", "Topógrafo con estación total y GNSS", "Surveyor with total station and GNSS", "h", 38.00)
res("MO.OF1", "labor", "Oficial 1ª", "Skilled tradesman", "h", 24.50)
res("MO.PEO", "labor", "Peón especializado", "Skilled labourer", "h", 20.40)
res("EQ.BUL", "equipment", "Bulldozer de cadenas 220 kW con ripper", "220 kW crawler dozer with ripper", "h", 118.00)
res("EQ.RET", "equipment", "Excavadora hidráulica de cadenas 35 t", "35 t crawler excavator", "h", 92.00)
res("EQ.MAR", "equipment", "Martillo hidráulico sobre excavadora", "Excavator-mounted hydraulic breaker", "h", 104.00)
res("EQ.PAL", "equipment", "Pala cargadora de neumáticos 200 kW", "200 kW wheel loader", "h", 76.00)
res("EQ.DUM", "equipment", "Dúmper articulado 30 t", "30 t articulated dump truck", "h", 82.00)
res("EQ.CAM", "equipment", "Camión basculante 4 ejes, 26 t", "4-axle 26 t tipper truck", "h", 54.00)
res("EQ.MOT", "equipment", "Motoniveladora 160 kW", "160 kW motor grader", "h", 86.00)
res("EQ.CVI", "equipment", "Rodillo vibratorio autopropulsado 18 t", "18 t self-propelled vibratory roller", "h", 64.00)
res("EQ.CNE", "equipment", "Compactador de neumáticos 21 t", "21 t pneumatic-tyred roller", "h", 60.00)
res("EQ.CIS", "equipment", "Camión cisterna de agua 10 m³", "10 m³ water bowser", "h", 46.00)
res("EQ.EXT", "equipment", "Extendedora de aglomerado sobre cadenas", "Tracked asphalt paver", "h", 128.00)
res("EQ.BAR", "equipment", "Camión con barredora y regador de betún", "Sweeper and bitumen sprayer truck", "h", 72.00)
res("EQ.GRU", "equipment", "Grúa autopropulsada 40 t", "40 t mobile crane", "h", 98.00)
res("EQ.HID", "equipment", "Equipo de hidrosiembra sobre camión", "Truck-mounted hydroseeder", "h", 92.00)
res("EQ.PIN", "equipment", "Máquina de pintar marcas viales", "Road marking machine", "h", 68.00)
res("EQ.HIN", "equipment", "Hincadora de postes", "Post driver", "h", 58.00)
res("MT.AGU", "material", "Agua para compactación", "Water for compaction", "m3", 1.20)
res("MT.EXP", "material", "Explosivo y accesorios de voladura (por m³ de roca)", "Explosives and blasting accessories (per m³ of rock)", "m3", 1.65)
res("MT.CAN", "material", "Canon de vertido de tierras limpias en vertedero autorizado", "Clean soil tipping fee at a licensed tip", "m3", 2.40)
res("MT.SSE", "material", "Suelo seleccionado de préstamo, a pie de obra", "Selected borrow soil, delivered", "m3", 5.80)
res("MT.ZAH", "material", "Zahorra artificial ZA 0/32", "Crushed aggregate ZA 0/32", "t", 9.40)
res("MT.C60", "material", "Emulsión bituminosa C60BF4 IMP", "C60BF4 prime coat emulsion", "kg", 0.52)
res("MT.C60T", "material", "Emulsión bituminosa C60B3 ADH", "C60B3 tack coat emulsion", "kg", 0.48)
res("MT.AC22", "material", "Mezcla bituminosa AC22 bin S, a pie de obra", "AC22 bin S asphalt mix, delivered", "t", 41.00)
res("MT.AC16", "material", "Mezcla bituminosa AC16 surf D con betún 50/70, a pie de obra", "AC16 surf D asphalt mix with 50/70 binder, delivered", "t", 47.50)
res("MT.HM2", "material", "Hormigón HM-20 para cunetas y soleras", "C20 plain concrete for ditches and beds", "m3", 82.00)
res("MT.HA3", "material", "Hormigón HA-30 para embocaduras", "C30 reinforced concrete for headwalls", "m3", 112.00)
res("MT.TUB", "material", "Tubo de hormigón armado Ø1.800 mm, clase 135", "Ø1,800 mm class 135 reinforced concrete pipe", "m", 340.00)
res("MT.BAJ", "material", "Bajante prefabricada de hormigón con embocadura", "Precast concrete down drain with inlet", "ud", 210.00)
res("MT.PIN", "material", "Pintura acrílica blanca y microesferas de vidrio", "White acrylic paint and glass beads", "kg", 2.10)
res("MT.SEN", "material", "Señal vertical reflectante nivel 2 con poste galvanizado", "Class 2 reflective road sign with galvanised post", "ud", 186.00)
res("MT.BIO", "material", "Barrera metálica simple BMSNA4/T con postes cada 4 m", "BMSNA4/T single steel barrier with posts every 4 m", "m", 24.50)
res("MT.HIT", "material", "Hito de arista de PVC con reflectantes", "PVC edge marker post with reflectors", "ud", 9.80)
res("MT.SEM", "material", "Semillas, mulch y estabilizante para hidrosiembra", "Hydroseeding seed, mulch and tackifier mix", "m2", 0.62)
res("MT.ENS", "material", "Ensayos de control de calidad (lote)", "Quality control tests (batch)", "ud", 420.00)
res("MT.SYS", "material", "Seguridad y salud: señalización de obra, protecciones y formación (mes)", "Health and safety: work-zone signs, protections and training (month)", "ud", 4800.00)
res("MT.RES", "material", "Gestión de residuos de construcción (mes)", "Construction waste management (month)", "ud", 1350.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [
    ("01", T("Explanación", "Earthworks")),
    ("02", T("Drenaje", "Drainage")),
    ("03", T("Firmes", "Pavement")),
    ("04", T("Señalización, balizamiento y defensas", "Signs, markings and barriers")),
    ("05", T("Integración ambiental", "Landscaping")),
    ("06", T("Gestión de residuos", "Waste management")),
    ("07", T("Seguridad y salud", "Health and safety")),
]
ITEMS = []
def item(code, ch, es, en, unit, bd, meas):
    ITEMS.append(dict(code=code, ch=ch, name=T(es, en), unit=unit, bd=bd, meas=meas))
P_GEN, P_S1, P_S2, P_S3, P_S4, P_L1, P_L2, P_L3, P_L4, P_X1, P_X2, P_TYP, P_MASS, P_SCH, P_3D = range(15)
def me(measure, comment, factor=None):
    d = {"plan": P_GEN, "measure": measure, "comment": comment, "layer": L_AXIS}
    if factor is not None: d["factor"] = factor
    return d
def mn(comment, n=None, length=None, width=None, height=None):
    d = {"comment": comment}
    for k, v in (("n", n), ("length", length), ("width", width), ("height", height)):
        if v is not None: d[k] = round(v, 4) if isinstance(v, float) else v
    return d
ROCK = 0.18   # lo que se estima de roca en el desmonte (con martillo o voladura)
SLOPES = T("Taludes: superficie ocupada − plataforma", "Slopes: affected area − formation")
item("01.001", "01", "Replanteo topográfico del eje, bordes de plataforma y pies de talud", "Survey setting out of the axis, formation edges and slope toes", "km",
     [("MO.TOP", 24), ("MO.PEO", 24)], [mn(T("Longitud del eje (plano 01)", "Axis length (plan 01)"), length=round(LENGTH / 1000, 4))])
item("01.002", "01", "Desbroce y limpieza del terreno, con carga", "Site clearing and grubbing, with loading", "m2",
     [("MO.PEO", 0.0015), ("EQ.BUL", 0.0012), ("EQ.PAL", 0.0006)],
     [me("earth-area", T("Superficie ocupada por la carretera y sus taludes (plano 01)", "Area taken by the road and its slopes (plan 01)"))])
item("01.003", "01", "Retirada de la tierra vegetal (30 cm) y acopio para los taludes", "Topsoil stripping (30 cm) and stockpiling for the slopes", "m3",
     [("MO.PEO", 0.003), ("EQ.BUL", 0.006), ("EQ.PAL", 0.005)],
     [me("earth-area", T(f"Superficie ocupada × {num(TOPSOIL)} m", f"Affected area × {num(TOPSOIL)} m"), TOPSOIL)])
item("01.004", "01", "Excavación en desmonte en tierra, con bulldozer, excavadora y transporte a terraplén", "Cut in soil, with dozer, excavator and haul to fill", "m3",
     [("MO.CAP", 0.0015), ("EQ.BUL", 0.004), ("EQ.RET", 0.007), ("EQ.DUM", 0.011), ("%MA", 2)],
     [me("cut", T(f"Desmonte de la traza × {num(1 - ROCK)} (en tierra) (perfiles, láminas 10 y 11)", f"Road cut × {num(1 - ROCK)} (soil) (sections, sheets 10 and 11)"), round(1 - ROCK, 4))])
item("01.005", "01", "Excavación en desmonte en roca con martillo y voladura controlada", "Cut in rock with breaker and controlled blasting", "m3",
     [("MO.CAP", 0.004), ("EQ.RET", 0.012), ("EQ.MAR", 0.022), ("EQ.DUM", 0.012), ("MT.EXP", 1), ("%MA", 2)],
     [me("cut", T(f"Desmonte de la traza × {num(ROCK)} (en roca)", f"Road cut × {num(ROCK)} (rock)"), ROCK)])
item("01.006", "01", "Terraplén con material de la traza, en tongadas de 30 cm compactadas al 98 % PM", "Embankment with site-won material, in 30 cm layers compacted to 98 % MP", "m3",
     [("MO.CAP", 0.0015), ("EQ.MOT", 0.0035), ("EQ.CVI", 0.005), ("EQ.CIS", 0.002), ("MT.AGU", 0.08), ("%MA", 2)],
     [me("fill", T("Terraplén de la traza (perfiles, láminas 10 y 11)", "Road fill (sections, sheets 10 and 11)"))])
item("01.007", "01", "Carga y transporte a vertedero autorizado del sobrante, con canon", "Loading and haulage of the surplus to a licensed tip, with tipping fee", "m3",
     [("EQ.PAL", 0.010), ("EQ.CAM", 0.040), ("MT.CAN", 1)],
     [me("haul", T(f"Desmonte − terraplén, esponjado × {num(SWELL)} (lámina 13)", f"Cut − fill, swollen × {num(SWELL)} (sheet 13)"))])
item("01.008", "01", "Refino y perfilado de taludes de desmonte y terraplén", "Trimming of cut and fill slopes", "m2", [("MO.PEO", 0.008), ("EQ.RET", 0.005)],
     [me("earth-area", SLOPES), mn(T("Menos la plataforma", "Minus the formation"), n=-1, length=round(LENGTH, 3), width=WIDTH)])
item("01.009", "01", "Coronación de terraplén y capa de forma con suelo seleccionado (explanada E2), 50 cm", "Selected-soil capping layer (E2 formation), 50 cm", "m3",
     [("MO.CAP", 0.002), ("MT.SSE", 1.05), ("EQ.MOT", 0.004), ("EQ.CVI", 0.006), ("EQ.CIS", 0.002), ("MT.AGU", 0.08)],
     [mn(T("Bajo el firme, en toda la traza", "Under the pavement, along the whole road"), length=round(LENGTH, 3), width=WIDTH, height=0.50)])
item("03.001", "03", "Zahorra artificial en base, 25 cm, compactada al 100 % PM", "Crushed aggregate base, 25 cm, compacted to 100 % MP", "m3",
     [("MO.PEO", 0.01), ("MT.ZAH", 2.25), ("EQ.MOT", 0.008), ("EQ.CVI", 0.009), ("EQ.CIS", 0.003)],
     [mn(T("Calzada y arcenes, con su sobreancho", "Carriageway and shoulders, with the extra width"), length=round(LENGTH, 3), width=PAVED + 0.9, height=0.25)])
item("03.002", "03", "Riego de imprimación con emulsión C60BF4 IMP, 1,0 kg/m²", "Prime coat with C60BF4 IMP emulsion, 1.0 kg/m²", "m2",
     [("EQ.BAR", 0.0004), ("MT.C60", 1.0)], [mn(T("Sobre la zahorra", "On the aggregate base"), length=round(LENGTH, 3), width=PAVED + 0.3)])
item("03.003", "03", "Mezcla bituminosa AC22 bin S en capa intermedia, 7 cm", "AC22 bin S binder course, 7 cm", "t",
     [("MO.OF1", 0.04), ("MO.PEO", 0.08), ("MT.AC22", 1), ("EQ.EXT", 0.008), ("EQ.CVI", 0.008), ("EQ.CNE", 0.008)],
     [mn(T("Calzada y arcenes × 7 cm × 2,45 t/m³", "Carriageway and shoulders × 7 cm × 2.45 t/m³"), n=2.45, length=round(LENGTH, 3), width=PAVED + 0.15, height=0.07)])
item("03.004", "03", "Riego de adherencia con emulsión C60B3 ADH, 0,5 kg/m²", "Tack coat with C60B3 ADH emulsion, 0.5 kg/m²", "m2",
     [("EQ.BAR", 0.0003), ("MT.C60T", 0.5)], [mn(T("Sobre la capa intermedia", "On the binder course"), length=round(LENGTH, 3), width=PAVED)])
item("03.005", "03", "Mezcla bituminosa AC16 surf D en capa de rodadura, 5 cm", "AC16 surf D surface course, 5 cm", "t",
     [("MO.OF1", 0.04), ("MO.PEO", 0.08), ("MT.AC16", 1), ("EQ.EXT", 0.009), ("EQ.CVI", 0.009), ("EQ.CNE", 0.009)],
     [mn(T("Calzada y arcenes × 5 cm × 2,45 t/m³", "Carriageway and shoulders × 5 cm × 2.45 t/m³"), n=2.45, length=round(LENGTH, 3), width=PAVED, height=0.05)])
item("04.001", "04", "Marca vial reflexiva de 10 cm (eje y bordes)", "10 cm reflective road marking (centre and edge lines)", "m",
     [("MO.OF1", 0.002), ("MO.PEO", 0.002), ("EQ.PIN", 0.0015), ("MT.PIN", 0.072)], [mn(T("Línea de eje y dos de borde", "Centre line and two edge lines"), n=3, length=round(LENGTH, 3))])
item("04.002", "04", "Señal vertical reflectante, con poste y cimentación", "Reflective road sign, with post and footing", "ud",
     [("MO.OF1", 0.6), ("MO.PEO", 0.6), ("MT.SEN", 1), ("MT.HM2", 0.05)], [mn(T("Curvas, cruces y limitaciones (una cada 250 m)", "Bends, junctions and limits (one every 250 m)"), n=int(LENGTH // 250))])
item("04.004", "04", "Hito de arista de PVC, cada 50 m a cada lado", "PVC edge marker post, every 50 m on each side", "ud",
     [("MO.PEO", 0.15), ("MT.HIT", 1)], [mn(T("Cada 50 m, a los dos lados", "Every 50 m, on both sides"), n=2 * (int(LENGTH // 50) + 1))])
item("05.001", "05", "Extendido de tierra vegetal de la obra en taludes, 20 cm", "Spreading site topsoil on the slopes, 20 cm", "m2", [("MO.PEO", 0.004), ("EQ.RET", 0.003)],
     [me("earth-area", SLOPES), mn(T("Menos la plataforma", "Minus the formation"), n=-1, length=round(LENGTH, 3), width=WIDTH)])
item("05.002", "05", "Hidrosiembra de taludes", "Slope hydroseeding", "m2", [("EQ.HID", 0.0012), ("MT.SEM", 1), ("MO.PEO", 0.003)],
     [me("earth-area", SLOPES), mn(T("Menos la plataforma", "Minus the formation"), n=-1, length=round(LENGTH, 3), width=WIDTH)])

def build1_items():
    return [it for it in ITEMS]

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
B30 = os.path.join(OUT, T("Carretera de 10 km.b30", "10 km road.b30"))

SHEETS = [T("01 Planta general del trazado", "01 General plan of the route")]
SHEETS += [T(f"{k + 2:02d} Planta del tramo {k + 1}: PK {pk(a)} a {pk(b)}", f"{k + 2:02d} Plan of stretch {k + 1}: {pk(a)} to {pk(b)}") for k, (a, b) in enumerate(STRETCH)]
SHEETS += [T(f"{k + 6:02d} Perfil longitudinal del tramo {k + 1}", f"{k + 6:02d} Long profile of stretch {k + 1}") for k in range(4)]
SHEETS += [T("10 Perfiles transversales: PK 0+000 a 5+000", "10 Cross sections: 0+000 to 5+000"), T(f"11 Perfiles transversales: PK 5+500 a {pk(LENGTH)}", f"11 Cross sections: 5+500 to {pk(LENGTH)}")]
SHEETS += [T("12 Sección tipo y firme", "12 Typical section and pavement"), T("13 Diagrama de masas", "13 Mass haul diagram"),
           T("14 Esquema de drenaje, señalización y defensas", "14 Drainage, signs and barriers scheme")]
NSHEETS = len(SHEETS)
EARTH = {"points": POINTS, "level": None, "swell": SWELL, "cut_slope": CUT_SLOPE, "fill_slope": FILL_SLOPE, "contour_step": 2}
def road_api(start=0.0, pts=None):
    return [{"name": ROAD, "axis_points": P(pts or AXIS), "layer": L_AXIS, "width": WIDTH, "crossfall": CROSSFALL, "step": STEP, "start": start, "pvis": PVIS}]
SHOW_GEN = {"zones": False, "contours": True, "points": False, "labels": False, "triangles": False, "design_contours": False, "stations": True}
SHOW_ZONES = dict(SHOW_GEN, zones=True)

if PASS == "build":
    calls = [call("POST", "/api/v1/projects", {"new": NAME})]
    calls.append(call("POST", f"/api/v1/plans/{P_GEN}/draw", {"name": SHEETS[0], "json": plan_general()}))
    calls.append(call("PUT", f"/api/v1/plans/{P_GEN}/earth", dict(EARTH, roads=road_api(), contour_step=5, show=SHOW_GEN)))
    for k in range(4):
        calls.append(call("POST", f"/api/v1/plans/{P_S1 + k}/draw", {"name": SHEETS[1 + k], "json": plan_stretch(k)}))
        calls.append(call("PUT", f"/api/v1/plans/{P_S1 + k}/earth", dict(EARTH, roads=road_api(), show=SHOW_ZONES)))
    calls.append(call("GET", f"/api/v1/plans/{P_GEN}/earth", save=os.path.join(D["data"], "earth.json")))
    calls.append(call("GET", f"/api/v1/plans/{P_GEN}/earth/road", save=os.path.join(D["data"], "road.json")))
    calls.append(call("POST", "/api/v1/save", {"path": B30}))
    json.dump({"calls": calls}, open(os.path.join(OUT, "build.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build", len(calls))

def load(name): return json.load(open(os.path.join(D["data"], name)))

if PASS == "build2":
    earth = load("earth.json")
    road = load("road.json")
    axis = earth["roads"][0]["axis"]
    c2 = [call("POST", "/api/v1/projects", {"path": B30})]
    for k, (a, b) in enumerate(STRETCH):
        c2.append(call("POST", f"/api/v1/plans/{P_GEN}/earth/section", {"into": "new", "name": SHEETS[5 + k], "road": axis, "profile": True, "from": a, "to": b,
                                                                        "v_scale": 20, "text": 15, "tick": 100, "step": 5,
                                                                        "title": T(f"Perfil longitudinal PK {pk(a)} a {pk(b)}  ·  escalas H 1:10.000, V 1:500",
                                                                                   f"Long profile {pk(a)} to {pk(b)}  ·  scales H 1:10,000, V 1:500")},
                       save=os.path.join(D["data"], f"long-{k + 1}.json")))
    for k, (a, b) in enumerate([(0, 5000), (5500, LENGTH)]):
        c2.append(call("POST", f"/api/v1/plans/{P_GEN}/earth/section", {"into": "new", "name": SHEETS[9 + k], "road": axis, "every": 500, "from": a, "to": b + 1,
                                                                        "half_width": 42, "v_scale": 1, "text": 1.5, "tick": 10, "columns": 4},
                       save=os.path.join(D["data"], f"cross-{k + 1}.json")))
    c2.append(call("POST", f"/api/v1/plans/{P_TYP}/draw", {"name": SHEETS[11], "json": plan_typical()}))
    c2.append(call("POST", f"/api/v1/plans/{P_MASS}/draw", {"name": SHEETS[12], "json": plan_mass(road)}))
    c2.append(call("POST", f"/api/v1/plans/{P_SCH}/draw", {"name": SHEETS[13], "json": plan_scheme(road)}))
    # la vista 3D: el paso del arroyo (PK 3+900 a 4+650), con su terreno y su carretera
    a3, b3 = 3900.0, 4650.0
    i0, i1 = bisect.bisect_left(CUM, a3), bisect.bisect_right(CUM, b3)
    sub = [p for p in POINTS if any(math.dist((p[1], p[2]), AXIS[i]) < 175 for i in range(i0, i1, 3))]
    c2.append(call("POST", f"/api/v1/plans/{P_3D}/draw", {"name": T("Vista 3D: el paso del arroyo (PK 3+900 a 4+650)", "3D view: the stream crossing (3+900 to 4+650)"),
                                                          "json": plan([], [])}))
    c2.append(call("PUT", f"/api/v1/plans/{P_3D}/earth", dict(EARTH, points=sub, roads=road_api(round(CUM[i0], 3), AXIS[i0:i1]), show=SHOW_ZONES)))
    # el presupuesto: las partidas medidas desde la carretera, y las que salen de la tabla de perfiles
    st = road["stations"]
    cut_runs, fill_runs = runs(st, lambda s: s["diff"] < 0), runs(st, lambda s: s["diff"] >= 0)
    cut_len = sum(b - a for a, b in cut_runs)
    barrier = runs(st, lambda s: s["diff"] > 3.0)
    drains = sum(1 for s in st if s.get("ok") and s["diff"] > 2.0 and int(round(s["pk"])) % 100 == 0)
    def width_at(s0):
        s = min(st, key=lambda x: abs(x["pk"] - s0))
        return s["left"] + s["right"]
    odt_len = [round(width_at(s) + 4, 1) for s in ODT]
    extra = []
    extra.append(dict(code="02.001", ch="02", name=T("Cuneta triangular revestida de hormigón HM-20, 1,5 m de ancho, en desmonte", "C20 concrete-lined V-ditch, 1.5 m wide, in cuttings"), unit="m",
                      bd=[("MO.OF1", 0.16), ("MO.PEO", 0.16), ("MT.HM2", 0.11), ("EQ.RET", 0.01), ("%MA", 2)],
                      meas=[mn(T(f"Tramos en desmonte, a los dos lados (lámina 14): {len(cut_runs)} tramos", f"Lengths in cut, both sides (sheet 14): {len(cut_runs)} stretches"), n=2, length=round(cut_len, 2))]))
    extra.append(dict(code="02.002", ch="02", name=T("Obra de drenaje transversal con tubo de hormigón armado Ø1.800 mm sobre solera", "Cross culvert with Ø1,800 mm reinforced concrete pipe on a concrete bed"), unit="m",
                      bd=[("MO.OF1", 0.9), ("MO.PEO", 0.9), ("MT.TUB", 1.0), ("MT.HM2", 0.65), ("EQ.GRU", 0.18), ("EQ.RET", 0.25), ("%MA", 2)],
                      meas=[mn(T(f"ODT en el PK {pk(s)}: ancho del terraplén + 4 m", f"Culvert at {pk(s)}: fill width + 4 m"), length=L) for s, L in zip(ODT, odt_len)]))
    extra.append(dict(code="02.003", ch="02", name=T("Embocadura de ODT con aletas de hormigón HA-30", "Culvert headwall with C30 concrete wing walls"), unit="ud",
                      bd=[("MO.OF1", 14), ("MO.PEO", 14), ("MT.HA3", 9.5), ("EQ.GRU", 2), ("%MA", 3)], meas=[mn(T("Dos por ODT", "Two per culvert"), n=2 * len(ODT))]))
    extra.append(dict(code="02.004", ch="02", name=T("Bajante prefabricada en talud de terraplén, con arqueta", "Precast down drain on fill slopes, with chamber"), unit="ud",
                      bd=[("MO.OF1", 2.5), ("MO.PEO", 2.5), ("MT.BAJ", 1), ("MT.HM2", 0.3)], meas=[mn(T("Una cada 100 m donde el terraplén pasa de 2 m (lámina 14)", "One every 100 m where the fill is above 2 m (sheet 14)"), n=drains)]))
    extra.append(dict(code="04.003", ch="04", name=T("Barrera de seguridad metálica BMSNA4/T, nivel de contención N2", "BMSNA4/T steel safety barrier, N2 containment"), unit="m",
                      bd=[("MO.OF1", 0.08), ("MO.PEO", 0.08), ("MT.BIO", 1), ("EQ.HIN", 0.02)],
                      meas=[mn(T(f"Terraplenes de más de 3 m, a los dos lados (lámina 14): PK {pk(a)} a {pk(b)}", f"Fills higher than 3 m, both sides (sheet 14): {pk(a)} to {pk(b)}"), n=2, length=round(b - a + 40, 1)) for a, b in barrier]))
    months = 14
    extra.append(dict(code="06.001", ch="06", name=T("Gestión de residuos de construcción y demolición", "Construction and demolition waste management"), unit=T("mes", "month"), bd=[("MT.RES", 1)],
                      meas=[mn(T("Durante la obra", "During the works"), n=months)]))
    extra.append(dict(code="07.001", ch="07", name=T("Seguridad y salud de la obra", "Health and safety of the works"), unit=T("mes", "month"), bd=[("MT.SYS", 1)], meas=[mn(T("Durante la obra", "During the works"), n=months)]))
    extra.append(dict(code="07.002", ch="07", name=T("Control de calidad: compactación, firmes y hormigones", "Quality control: compaction, pavement and concrete"), unit="ud", bd=[("MT.ENS", 1)],
                      meas=[mn(T("Un lote cada 250 m de carretera", "One batch every 250 m of road"), n=int(LENGTH // 250))]))
    allitems = sorted(ITEMS + extra, key=lambda x: x["code"])
    for code, name in CH: c2.append(call("POST", "/api/v1/chapters", {"name": name, "code": code}))
    made = set()
    for it in allitems:
        c2.append(call("POST", "/api/v1/items", {"chapter": it["ch"], "code": it["code"], "name": it["name"], "unit": it["unit"], "quantity": 0}))
        for rc, q in it["bd"]:
            kind, rname, unit, price = R[rc]
            body = {"code": rc, "quantity": q}
            if rc not in made: body.update({"kind": kind, "name": rname, "unit": unit, "price": price}); made.add(rc)
            c2.append(call("POST", f"/api/v1/items/{it['code']}/resources", body))
        for m in it["meas"]: c2.append(call("POST", f"/api/v1/items/{it['code']}/measurements", dict(m, chapter=it["ch"])))
    c2.append(call("POST", "/api/v1/save", {"path": B30}))
    c2.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree-pre.json")))
    json.dump({"calls": c2}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    json.dump([it["code"] for it in allitems], open(os.path.join(D["data"], "items-codes.json"), "w"))
    print("ok build2", len(c2))

# la programación: duración por el rendimiento de un equipo al día
RATES = {"01.002": 16000, "01.003": 2600, "01.004": 2200, "01.005": 650, "01.006": 2000, "01.007": 1800, "01.008": 4000, "01.009": 1500,
         "02.001": 160, "02.002": 6, "02.004": 3, "03.001": 1100, "03.002": 30000, "03.003": 1100, "03.004": 30000, "03.005": 1000,
         "04.001": 9000, "04.002": 10, "04.003": 300, "04.004": 120, "05.001": 6000, "05.002": 9000}
def walk(n, out):
    if n.get("children"):
        for c in n["children"]: walk(c, out)
    else: out[n["code"]] = n

if PASS == "build3":
    tree = load("tree-pre.json")
    q = {}
    walk(tree, q)
    def days(code, lo=1):
        if code not in RATES or code not in q: return lo
        return max(lo, math.ceil(q[code].get("quantity", 0) / RATES[code]))
    c3 = [call("POST", "/api/v1/projects", {"path": B30})]
    c3.append(call("PATCH", "/api/v1/schedule", {"start": "2027-04-05", "week": "1111100", "hours_per_day": 9, "crew": 1}))
    S = {
        "01.001": (days("01.001", 8), []), "01.002": (days("01.002"), [("01.001", "SS", 3)]), "01.003": (days("01.003"), [("01.002", "SS", 4)]),
        "02.002": (days("02.002"), [("01.003", "SS", 5)]), "02.003": (days("02.003", 8), [("02.002", "SS", 10)]),
        "01.004": (days("01.004"), [("01.003", "SS", 8)]), "01.005": (days("01.005"), [("01.004", "SS", 15)]),
        "01.006": (days("01.006"), [("01.004", "SS", 6), ("02.002", "SS", 12)]), "01.007": (days("01.007"), [("01.004", "SS", 20)]),
        "01.008": (days("01.008"), [("01.006", "SS", 25)]), "01.009": (days("01.009"), [("01.006", "SS", 30)]),
        "02.001": (days("02.001"), [("01.008", "SS", 10)]), "02.004": (days("02.004"), [("01.008", "SS", 15)]),
        "03.001": (days("03.001"), [("01.009", "SS", 20)]), "03.002": (days("03.002", 2), [("03.001", "FF", 1)]),
        "03.003": (days("03.003"), [("03.001", "FS", 0)]), "03.004": (days("03.004", 2), [("03.003", "FF", 1)]), "03.005": (days("03.005"), [("03.003", "FS", 2)]),
        "04.001": (days("04.001", 3), [("03.005", "FS", 2)]), "04.002": (days("04.002"), [("03.005", "SS", 5)]), "04.003": (days("04.003"), [("03.005", "SS", 3)]),
        "04.004": (days("04.004"), [("04.003", "SS", 2)]), "05.001": (days("05.001"), [("01.008", "SS", 20)]), "05.002": (days("05.002"), [("05.001", "SS", 5)]),
        "07.002": (1, [("03.005", "FF", 0)]),
    }
    for code, (d, ps) in S.items():
        if code in q: c3.append(call("PATCH", f"/api/v1/schedule/{code}", {"duration": d, "predecessors": [{"code": p, "type": t, "lag": l} for p, t, l in ps]}))
    c3.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule-pre.json")))
    c3.append(call("POST", "/api/v1/save", {"path": B30}))
    json.dump({"calls": c3}, open(os.path.join(OUT, "build3.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build3", len(c3))

if PASS == "build4":
    pre = load("schedule-pre.json")
    c4 = [call("POST", "/api/v1/projects", {"path": B30})]
    for code in ("06.001", "07.001"):
        c4.append(call("PATCH", f"/api/v1/schedule/{code}", {"duration": pre["working_days"], "predecessors": [{"code": "01.001", "type": "SS", "lag": 0}]}))
    c4.append(call("POST", "/api/v1/save", {"path": B30}))
    c4.append(call("POST", "/api/v1/export", {"format": "plans-pdf", "plans": list(range(NSHEETS)), "path": os.path.join(D["planos"], T("Planos", "Plans") + ".pdf")}))
    for i, name in enumerate(SHEETS):
        c4.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": i, "dpi": 120, "number": f"{i + 1:02d}/{NSHEETS:02d}", "path": os.path.join(D["planos"], "png", f"{i + 1:02d}.png")}))
        c4.append(call("POST", "/api/v1/export", {"format": "dxf", "plan": i, "path": os.path.join(D["planos"], "dxf", name + ".dxf")}))
    pres = T("Presupuesto", "Budget")
    for fmt_, ext in [("pdf", "pdf"), ("report-xlsx", "xlsx"), ("bc3", "bc3"), ("docx", "docx"), ("pptx", "pptx"), ("apu-pdf", "pdf")]:
        nm = pres + (T(" (análisis de precios)", " (unit price analysis)") if fmt_ == "apu-pdf" else T(" (informe)", " (report)") if fmt_ == "report-xlsx" else "")
        c4.append(call("POST", "/api/v1/export", {"format": fmt_, "path": os.path.join(D["pres"], nm + "." + ext)}))
    c4.append(call("POST", "/api/v1/export", {"format": "xlsx", "path": os.path.join(D["pres"], pres + " (BIM30 Excel).xlsx")}))
    c4.append(call("POST", "/api/v1/export", {"format": "schedule-xml", "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xml")}))
    codes = json.load(open(os.path.join(D["data"], "items-codes.json")))
    for code in codes:   # las partidas medidas desde la carretera: la lámina 01 con su eje resaltado
        c4.append(call("GET", f"/api/v1/items/{code}", save=os.path.join(D["data"], "items", code + ".json")))
        if code in ("01.002", "01.004", "01.006", "01.007"):
            c4.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": P_GEN, "item": code, "dpi": 80, "number": f"{P_GEN + 1:02d}/{NSHEETS:02d}",
                                                      "path": os.path.join(D["data"], "items", f"{code}-{P_GEN + 1:02d}.png")}))
    c4.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule.json")))
    c4.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree.json")))
    c4.append(call("POST", "/api/v1/render", {"plan": P_3D, "yaw": -20, "pitch": 24, "zoom": 2.3,
                                              "snapshot": os.path.join(D["render"], T("Vista 3D del paso del arroyo", "3D view of the stream crossing") + ".png")}))
    c4.append(call("GET", "/api/v1/project", save=os.path.join(D["data"], "project.json")))
    c4.append(call("GET", "/api/v1/plans", save=os.path.join(D["data"], "plans.json")))
    c4.append(call("GET", f"/api/v1/plans/{P_GEN}/earth", save=os.path.join(D["data"], "earth.json")))
    c4.append(call("GET", f"/api/v1/plans/{P_GEN}/earth/road", save=os.path.join(D["data"], "road.json")))
    json.dump({"calls": c4}, open(os.path.join(OUT, "build4.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build4", len(c4))

meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D, "plans": SHEETS, "script": "carretera.py",
        "about": T("Carretera de 10 km entre dos núcleos, diseñada para este ejemplo:\nel trazado, el terreno, la rasante, el cálculo de volúmenes, el presupuesto y la programación son propios.",
                   "10 km road between two villages, designed for this example:\nthe route, the terrain, the grade line, the volume calculation, the budget and the schedule are our own."),
        "plans_text": T("catorce láminas A3 (planta general, plantas por tramos, perfiles longitudinales y transversales, sección tipo, diagrama de masas y esquema de drenaje y defensas): PDF de todas, cada una en PNG y en DXF",
                        "fourteen A3 sheets (general plan, stretch plans, long and cross sections, typical section, mass haul diagram and drainage and barriers scheme): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria de la carretera (Word) y los cuadros de puntos, perfiles y volúmenes (Excel)", "the road report (Word) and the tables of points, sections and volumes (Excel)"),
        "built": {"ground": round(LENGTH * WIDTH)},
        "headline": {"value": "10 km", "label": T(f"de carretera, con {num(WIDTH)} m de plataforma", f"of road, with an {num(WIDTH)} m formation")},
        "areas": [[T("Plataforma", "Formation"), round(LENGTH * WIDTH)], [T("Calzada y arcenes", "Carriageway and shoulders"), round(LENGTH * PAVED)]]}
json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)

# ------------------------------------------------------------------ última pasada: la memoria y los cuadros
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"

if PASS == "docs":
    sch, tree, prj = load("schedule.json"), load("tree.json"), load("project.json")
    earth, road = load("earth.json"), load("road.json")
    rd = earth["roads"][0]
    st = road["stations"]
    pem = tree["amount"]
    weeks = round(sch["working_days"] / 5)
    cuts = [s for s in st if s.get("ok")]
    hmax_c = min(s["diff"] for s in cuts)
    hmax_f = max(s["diff"] for s in cuts)
    md = [f"# {T('Memoria de la carretera', 'Road report')}", "", f"## {NAME}", "",
          T("Obra de ejemplo de BIM30. Toda la obra (el trazado, el levantamiento, la rasante, el cálculo de volúmenes perfil a perfil, los perfiles, el presupuesto, la programación y estos documentos) se ha hecho con la propia app, por su API.",
            "BIM30 sample project. The whole project (the route, the survey, the grade line, the cross-section volume calculation, the sections, the budget, the schedule and these documents) was made with the app itself, through its API."), "",
          f"## 1. {T('Objeto', 'Purpose')}", "",
          T(f"Carretera convencional de {num(LENGTH / 1000, 2)} km entre dos núcleos, de una calzada con dos carriles de {num(LANE)} m, arcenes de {num(SHOULDER)} m y bermas de {num(BERM)} m: plataforma de {num(WIDTH)} m. "
            "La memoria describe el trazado en planta y en alzado, justifica el movimiento de tierras y el balance, y resume el drenaje, el firme, la señalización, el presupuesto y el plazo.",
            f"Two-lane rural road of {num(LENGTH / 1000, 2)} km between two villages, with {num(LANE)} m lanes, {num(SHOULDER)} m shoulders and {num(BERM)} m berms: an {num(WIDTH)} m formation. "
            "This report describes the horizontal and vertical alignment, justifies the earthworks and the balance, and summarises the drainage, the pavement, the signs, the budget and the schedule."), "",
          f"## 2. {T('Trazado en planta', 'Horizontal alignment')}", "",
          f"| {T('Alineación', 'Element')} | {T('PK inicio', 'Start')} | {T('PK final', 'End')} | {T('Longitud', 'Length')} | {T('Radio', 'Radius')} | {T('Ángulo', 'Angle')} |", "|---|---|---|---:|---:|---:|"]
    for kind, a, b, Rr, ang in ALIGN:
        md.append(f"| {T('Recta', 'Straight') if kind == 'T' else T('Curva', 'Curve')} | {pk(a)} | {pk(b)} | {num(b - a, 1)} m | {num(Rr, 0) + ' m' if Rr else '—'} | {num(abs(ang), 0) + '°' if ang else '—'} |")
    md += ["", T(f"Radios de 850 a 1.100 m: velocidad de proyecto de 80 km/h. El eje es una polilínea del plano (capa {L_AXIS}) con un vértice cada 10 m en las curvas.",
                 f"Radii of 850 to 1,100 m: 80 km/h design speed. The axis is a polyline of the plan (layer {L_AXIS}) with a vertex every 10 m along the curves."), "",
           f"## 3. {T('Trazado en alzado', 'Vertical alignment')}", "",
           f"| {T('Vértice', 'Vertex')} | PK | {T('Cota', 'Level')} | {T('Pendiente de salida', 'Outgoing grade')} | {T('Acuerdo', 'Vertical curve')} |", "|---|---|---:|---:|---:|"]
    for i, (s, z, L) in enumerate(PVIS):
        g = f"{num(grade_of(i) * 100, 2)} %" if i < len(PVIS) - 1 else "—"
        md.append(f"| V{i} | {pk(s)} | {num(z)} | {g} | {(num(L, 0) + ' m') if L else '—'} |")
    md += ["", T(f"Pendiente máxima del 5 %. Acuerdos parabólicos de parámetro {num(KV_CREST, 0)} (convexos) y {num(KV_SAG, 0)} (cóncavos). La app calcula la cota de la rasante en cada perfil, también dentro de los acuerdos.",
                 f"Maximum grade 5 %. Parabolic vertical curves with K = {num(KV_CREST, 0)} (crest) and {num(KV_SAG, 0)} (sag). The app works out the grade level at every section, inside the curves too."), "",
           f"## 4. {T('Terreno y movimiento de tierras', 'Ground and earthworks')}", "",
           T(f"Levantamiento de una franja de ±160 m: {len(POINTS)} puntos (un perfil cada 25 m), triangulado por la app ({earth['summary']['triangles']} triángulos). "
             f"Un perfil transversal cada {num(STEP, 0)} m ({len(st)} perfiles): la plataforma con su bombeo del {num(CROSSFALL, 0)} % y los taludes ({num(CUT_SLOPE, 0)}:1 en desmonte, {num(FILL_SLOPE, 1)}:1 en terraplén) hasta cortar el terreno; "
             "el volumen entre dos perfiles, por la media de sus áreas.",
             f"Survey of a ±160 m strip: {len(POINTS)} points (a section every 25 m), triangulated by the app ({earth['summary']['triangles']} triangles). "
             f"A cross section every {num(STEP, 0)} m ({len(st)} sections): the formation with its {num(CROSSFALL, 0)} % crossfall and the slopes ({num(CUT_SLOPE, 0)}:1 in cut, {num(FILL_SLOPE, 1)}:1 in fill) down or up to the ground; "
             "the volume between two sections, by the average of their areas."), "",
           f"| {T('Concepto', 'Item')} | {T('Valor', 'Value')} |", "|---|---:|",
           f"| {T('Desmonte (en banco)', 'Cut (in situ)')} | {num(rd['cut'], 0)} m³ |",
           f"| {T('Terraplén (compactado)', 'Fill (compacted)')} | {num(rd['fill'], 0)} m³ |",
           f"| {T('Sobrante en banco', 'Surplus in situ')} | {num(rd['cut'] - rd['fill'], 0)} m³ |",
           f"| {T('Sobrante esponjado a vertedero', 'Swollen surplus to the tip')} (× {num(SWELL)}) | {num(max(0, rd['cut'] - rd['fill']) * SWELL, 0)} m³ |",
           f"| {T('Superficie ocupada', 'Area taken')} | {num(rd['area'], 0)} m² |",
           f"| {T('Desmonte más alto en el eje', 'Deepest cut on the axis')} | {num(-hmax_c, 2)} m |",
           f"| {T('Terraplén más alto en el eje', 'Highest fill on the axis')} | {num(hmax_f, 2)} m |", "",
           T("El diagrama de masas (lámina 13) muestra que los desmontes de los cerros compensan los terraplenes de las vaguadas en distancias cortas; lo que sobra va a vertedero autorizado.",
             "The mass haul diagram (sheet 13) shows that the cuts through the hills balance the fills across the valleys over short distances; the surplus goes to a licensed tip."), "",
           f"| PK | {T('Terreno', 'Ground')} | {T('Rasante', 'Grade')} | {T('Diferencia', 'Difference')} | {T('Área desmonte', 'Cut area')} | {T('Área terraplén', 'Fill area')} | {T('Masa acumulada', 'Mass ordinate')} |",
           "|---|---:|---:|---:|---:|---:|---:|"]
    for s in st:
        if int(round(s["pk"])) % 500 == 0 or s is st[-1]:
            md.append(f"| {pk(s['pk'])} | {num(s['ground'])} | {num(s['grade'])} | {num(s['diff'])} | {num(s['cut_area'], 1)} m² | {num(s['fill_area'], 1)} m² | {num(s['mass'], 0)} m³ |")
    md += ["", f"## 5. {T('Drenaje, firme y señalización', 'Drainage, pavement and signs')}", "",
           T(f"{len(ODT)} obras de drenaje transversal con tubo de Ø1.800 mm en los fondos de vaguada (PK {', '.join(pk(s) for s in ODT)}), cunetas triangulares revestidas en los desmontes y bajantes en los terraplenes de más de 2 m (lámina 14). "
             "Firme sobre explanada E2 de suelo seleccionado (50 cm): 25 cm de zahorra artificial, 7 cm de AC22 bin S y 5 cm de AC16 surf D, con sus riegos (lámina 12). "
             "Marcas viales de eje y bordes, señales verticales, hitos de arista cada 50 m y barrera de seguridad en los terraplenes de más de 3 m.",
             f"{len(ODT)} cross culverts with Ø1,800 mm pipes at the valley bottoms ({', '.join(pk(s) for s in ODT)}), lined V-ditches along the cuttings and down drains on fills higher than 2 m (sheet 14). "
             "Pavement on an E2 formation of selected soil (50 cm): 25 cm of crushed aggregate base, 7 cm of AC22 bin S and 5 cm of AC16 surf D, with their coats (sheet 12). "
             "Centre and edge markings, road signs, edge marker posts every 50 m and safety barrier on fills higher than 3 m."), "",
           f"## 6. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Presupuesto de ejecución material', 'Construction cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Presupuesto de contrata (con gastos generales y beneficio)', 'Contract price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T(f"Repercusión: {money(pem / (LENGTH / 1000))} por km. Precios orientativos. Las mediciones de la explanación salen de la carretera: si cambian el eje o la rasante, se ponen al día solas.",
             f"Cost per km: {money(pem / (LENGTH / 1000))}. Indicative prices. The earthworks quantities come from the road: if the axis or the grade line changes, they update by themselves."), "",
           f"## 7. {T('Plazo de ejecución', 'Construction schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables (unas {weeks} semanas). Cada duración sale de la medición y del rendimiento de un equipo.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days (about {weeks} weeks). Each duration comes from the quantity and the output of one crew."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 8. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D['planos'])}: {T('catorce láminas A3 en PDF, PNG y DXF', 'fourteen A3 sheets as PDF, PNG and DXF')}.",
           f"- {os.path.basename(D['render'])}: {T('el paso del arroyo en 3D', 'the stream crossing in 3D')}.",
           f"- {os.path.basename(D['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D['docs'])}: {T('esta memoria y los cuadros de puntos y perfiles', 'this report and the tables of points and sections')}.",
           f"- {os.path.basename(B30)}: {T('la obra entera, que se abre con BIM30', 'the whole project, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md), "path": os.path.join(D["docs"], T("Memoria de la carretera", "Road report") + ".docx")})]
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T(f"Levantamiento: {len(POINTS)} puntos (coordenadas y cotas en m)", f"Survey: {len(POINTS)} points (coordinates and levels in m)"),
                                                   "sheet": T("Puntos", "Points"), "columns": [T("Punto", "Point"), "X", "Y", T("Cota", "Level")], "rows": [[p[0], p[1], p[2], p[3]] for p in POINTS],
                                                   "path": os.path.join(D["docs"], T("Puntos del terreno", "Survey points") + ".xlsx")}))
    rows = [[pk(s["pk"]), s["x"], s["y"], s.get("ground", ""), s.get("grade", ""), s.get("diff", ""), s.get("cut_area", ""), s.get("fill_area", ""), s.get("left", ""), s.get("right", ""),
             s["cut"], s["fill"], s["mass"]] for s in st]
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T(f"Perfiles transversales cada {num(STEP, 0)} m: cotas, áreas, taludes, volúmenes acumulados y curva de masas", f"Cross sections every {num(STEP, 0)} m: levels, areas, slopes, cumulative volumes and mass haul"),
                                                   "sheet": T("Perfiles", "Sections"),
                                                   "columns": ["PK", "X", "Y", T("Terreno", "Ground"), T("Rasante", "Grade"), T("Diferencia", "Difference"), T("Área desmonte", "Cut area"), T("Área terraplén", "Fill area"),
                                                               T("Talud izq.", "Left slope end"), T("Talud dcho.", "Right slope end"), T("Desmonte acum.", "Cum. cut"), T("Terraplén acum.", "Cum. fill"), T("Masa", "Mass")],
                                                   "rows": rows, "path": os.path.join(D["docs"], T("Perfiles y volúmenes", "Sections and volumes") + ".xlsx")}))
    srows = [[t["code"], ("" if t["level"] == 0 else "   ") + t["name"], t["duration"], fdate(t["start"]), fdate(t["finish"]),
              ", ".join(f"{p['code']} {p['type']}" + (f"+{p['lag']}" if p["lag"] else "") for p in (t.get("predecessors") or [])),
              T("Sí", "Yes") if t.get("critical") else ""] for t in sch["tasks"]]
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T(f"Programación: del {fdate(sch['start'])} al {fdate(sch['finish'])}, {sch['working_days']} días laborables",
                                                                 f"Schedule: {fdate(sch['start'])} to {fdate(sch['finish'])}, {sch['working_days']} working days"),
                                                   "sheet": T("Programación", "Schedule"),
                                                   "columns": [T("Código", "Code"), T("Actividad", "Activity"), T("Días", "Days"), T("Inicio", "Start"), T("Fin", "Finish"), T("Predecesoras", "Predecessors"), T("Crítica", "Critical")],
                                                   "rows": srows, "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xlsx")}))
    json.dump({"calls": docs}, open(os.path.join(OUT, "docs.json"), "w"), ensure_ascii=False, indent=1)
    secs = []
    for k in range(4): secs += load(f"long-{k + 1}.json")["sections"]
    meta["earthworks"] = {"summary": {k: earth["summary"][k] for k in ("cut", "fill", "balance", "haul", "borrow", "area", "cut_area", "fill_area", "triangles", "cell")},
                          "points": len(POINTS), "swell": SWELL, "cut_slope": CUT_SLOPE, "fill_slope": FILL_SLOPE, "topsoil": TOPSOIL, "pads": [],
                          "sections": secs, "sheets": [5, 9, 11, 12, 13]}
    meta["show_plans"] = NSHEETS
    meta["road"] = {"length": round(LENGTH, 2), "width": WIDTH, "paved": PAVED, "crossfall": CROSSFALL, "step": STEP, "cut": rd["cut"], "fill": rd["fill"],
                    "alignment": [{"kind": k, "start": round(a, 2), "end": round(b, 2), "radius": Rr, "angle": ang} for k, a, b, Rr, ang in ALIGN],
                    "pvis": [{"pk": s, "level": z, "curve": L, "grade": round(grade_of(i) * 100, 3) if i < len(PVIS) - 1 else None} for i, (s, z, L) in enumerate(PVIS)],
                    "stations": [{k: s.get(k) for k in ("pk", "ground", "grade", "diff", "cut_area", "fill_area", "mass")} for s in st if int(round(s["pk"])) % 500 == 0 or s is st[-1]],
                    "culverts": [round(s, 1) for s in ODT], "mass_max": max(s["mass"] for s in st), "mass_min": min(s["mass"] for s in st)}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs))
