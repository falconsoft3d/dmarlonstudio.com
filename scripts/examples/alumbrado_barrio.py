#!/usr/bin/env python3
"""Obra de ejemplo 9: el alumbrado público y el arbolado de un barrio, en el SIG.

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que construyen la obra entera con la
propia app: el plano ubicado en la Tierra (latitud y longitud de su origen) sobre un mapa de
OpenStreetMap, las calles reales del barrio (de OpenStreetMap, en data/chamberi_calles.geojson) y,
a lo largo de ellas, un inventario inventado para el ejemplo: las farolas (con su tipo, altura,
potencia, circuito y lo que se hace con cada una), los árboles de las aceras (especie, perímetro y
actuación), los bancos y las papeleras de la plaza y los cuadros de mando. Cada lámina colorea los
puntos por uno de sus datos (el mapa de colores del SIG); el presupuesto cuenta los puntos por sus
datos (las farolas que se sustituyen, los árboles que se plantan…) y mide las canalizaciones.

    python3 scripts/examples/alumbrado_barrio.py <carpeta de salida> <idioma es|en>            (build)
    python3 scripts/examples/alumbrado_barrio.py <carpeta de salida> <idioma es|en> build2     (exportar)
    python3 scripts/examples/alumbrado_barrio.py <carpeta de salida> <idioma es|en> docs
"""
import json, math, os, random, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
PASS = sys.argv[3] if len(sys.argv) > 3 else "build"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
SLUG = "alumbrado-arbolado-barrio"
NAME = T("Alumbrado público y arbolado de un barrio", "Street lighting and trees of a neighbourhood")
PLACE = T("Chamberí, Madrid", "Chamberí, Madrid")

# ------------------------------------------------------------------ la proyección (la misma que la app)
R_E = 6378137.0
LAT0, LON0 = 40.4300, -3.7065          # el origen del plano: la esquina suroeste de la zona
K0 = math.cos(math.radians(LAT0))
def merc(lat, lon):
    return R_E * math.radians(lon), R_E * math.log(math.tan(math.pi / 4 + math.radians(lat) / 2))
MX0, MY0 = merc(LAT0, LON0)
def local(lat, lon):
    x, y = merc(lat, lon)
    return (x - MX0) * K0, (y - MY0) * K0
def latlon(e, n):
    x, y = e / K0 + MX0, n / K0 + MY0
    return round(math.degrees(2 * math.atan(math.exp(y / R_E)) - math.pi / 2), 7), round(math.degrees(x / R_E), 7)
W, H = local(40.4350, -3.6990)        # la zona: unos 636 × 556 m
W, H = round(W, 1), round(H, 1)

# ------------------------------------------------------------------ las calles (OpenStreetMap)
GEO = json.load(open(os.path.join(HERE, "data", "chamberi_calles.geojson")))
STREETS = []   # (nombre, tipo, [(x, y)])
for f in GEO["features"]:
    pts = [local(la, lo) for lo, la in f["geometry"]["coordinates"]]
    STREETS.append((f["properties"].get("name", ""), f["properties"]["highway"], pts))
HALF = {"secondary": 10.0, "tertiary": 8.0, "residential": 6.0, "living_street": 4.0, "pedestrian": 3.0, "unclassified": 5.0}
def inside(p, m=6.0): return m < p[0] < W - m and m < p[1] < H - m
def walk(pts, step, start):
    """Los puntos cada [step] m a lo largo de la polilínea (con su dirección), desde [start]."""
    out, s_next, acc = [], start, 0.0
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        L = math.hypot(bx - ax, by - ay)
        if L < 1e-9: continue
        ux, uy = (bx - ax) / L, (by - ay) / L
        while s_next <= acc + L:
            t = s_next - acc
            out.append(((ax + ux * t, ay + uy * t), (ux, uy)))
            s_next += step
        acc += L
    return out
def dist_seg(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    L2 = dx * dx + dy * dy
    t = 0 if L2 < 1e-12 else max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / L2))
    return math.hypot(p[0] - a[0] - dx * t, p[1] - a[1] - dy * t)
def near_other_street(p, me, r):
    """Si [p] cae en la calzada de otra calle (o en un cruce)."""
    for i, (n, hw, pts) in enumerate(STREETS):
        if i == me: continue
        for a, b in zip(pts, pts[1:]):
            if dist_seg(p, a, b) < HALF.get(hw, 5) + r: return True
    return False
def too_close(p, items, r): return any(math.hypot(p[0] - q[0], p[1] - q[1]) < r for q in items)

# la plaza de Olavide: el anillo de calle que la rodea; su centro y su radio
ring = [p for n, hw, pts in STREETS if n == "Plaza de Olavide" for p in pts]
PCX = sum(p[0] for p in ring) / len(ring)
PCY = sum(p[1] for p in ring) / len(ring)
PR = min(math.hypot(p[0] - PCX, p[1] - PCY) for p in ring) - 6   # el borde de la plaza (dentro de la acera)
def in_plaza(p, m=0.0): return math.hypot(p[0] - PCX, p[1] - PCY) < PR + 10 + m

RNG = random.Random(9)

# ------------------------------------------------------------------ el inventario (inventado para el ejemplo)
K = {k: T(es, en) for k, es, en in [
    ("el", "elemento", "element"), ("id", "id", "id"), ("st", "calle", "street"), ("ty", "tipo", "type"), ("h", "altura", "height"),
    ("w", "potencia", "power"), ("led", "LED", "LED"), ("ac", "actuación", "action"), ("ci", "circuito", "circuit"), ("sp", "especie", "species"),
    ("pe", "perímetro", "girth"), ("cm", "cuadro", "panel"), ("mo", "modelo", "model")]}
V = {k: T(es, en) for k, es, en in [
    ("lamp", "farola", "street lamp"), ("tree", "árbol", "tree"), ("bench", "banco", "bench"), ("bin", "papelera", "litter bin"), ("panel", "cuadro", "control panel"),
    ("replace", "sustituir", "replace"), ("keep", "mantener", "keep"), ("new", "nueva", "new"), ("plant", "plantar", "plant"), ("prune", "podar", "prune"),
    ("conserve", "conservar", "keep"), ("col9", "columna de 9 m", "9 m column"), ("arm6", "brazo mural de 6 m", "6 m wall bracket"), ("col4", "columna de 4 m", "4 m column")]}
SPECIES = [T("Plátano de sombra", "London plane"), T("Almez", "Hackberry"), T("Sófora", "Pagoda tree"), T("Olmo de Siberia", "Siberian elm"),
           T("Aligustre", "Glossy privet"), T("Peral de flor", "Callery pear"), T("Cinamomo", "Chinaberry")]
STREET_SP = {}
def species_of(name):
    if name not in STREET_SP: STREET_SP[name] = SPECIES[len(STREET_SP) % len(SPECIES)]
    return STREET_SP[name]

LAMPS, TREES, FURN, PANELS, TRENCH = [], [], [], [], []
# las farolas: en las calles con tráfico, columnas de 9 m enfrentadas; en las de barrio, brazos murales al
# tresbolillo; en las calles de coexistencia y la plaza, columnas de 4 m nuevas (hoy no tienen luz propia)
for si, (name, hw, pts) in enumerate(STREETS):
    if hw not in HALF: continue
    step = {"secondary": 38, "tertiary": 36, "residential": 34, "living_street": 22, "pedestrian": 20}.get(hw, 34)
    for j, ((x, y), (ux, uy)) in enumerate(walk(pts, step, step / 2)):
        sides = [1, -1] if hw in ("secondary", "tertiary") else [1 if j % 2 else -1]
        for sd in sides:
            o = HALF[hw] - 1.0
            p = (x - uy * o * sd, y + ux * o * sd)
            if not inside(p) or too_close(p, [q["p"] for q in LAMPS], 13) or near_other_street(p, si, 1.0): continue
            if hw in ("living_street", "pedestrian") or (name == "Plaza de Olavide"):
                ty, h, w0, led, ac = "col4", 4, 0, 30, "new"
            elif hw in ("secondary", "tertiary"):
                ty, h, w0, led = "col9", 9, RNG.choice([150, 150, 150, 250]), 60
                ac = "keep" if RNG.random() < 0.25 else "replace"
            else:
                ty, h, w0, led = "arm6", 6, RNG.choice([70, 100, 100]), 40
                ac = "keep" if RNG.random() < 0.3 else "replace"
            if ac == "keep": w0 = led          # ya es LED
            LAMPS.append({"p": p, "st": name, "ty": ty, "h": h, "w": w0, "led": led, "ac": ac})
# los árboles: en alcorques a lo largo de las aceras de las calles de barrio y de tráfico
for si, (name, hw, pts) in enumerate(STREETS):
    if hw not in ("residential", "tertiary", "secondary") or not name or sum(map(ord, name)) % 3 == 0: continue   # un tercio de las calles, sin árboles
    for j, ((x, y), (ux, uy)) in enumerate(walk(pts, 12, 6)):
        for sd in (1, -1):
            o = HALF[hw] - 2.2
            p = (x - uy * o * sd, y + ux * o * sd)
            if not inside(p, 8) or in_plaza(p) or near_other_street(p, si, 3.5) or too_close(p, [q["p"] for q in LAMPS], 4) or too_close(p, [q["p"] for q in TREES], 9): continue
            r = RNG.random()
            ac = "conserve" if r < 0.52 else "prune" if r < 0.80 else "replace" if r < 0.90 else "plant"
            TREES.append({"p": p, "st": name, "sp": species_of(name), "pe": 0 if ac == "plant" else RNG.choice([45, 60, 75, 90, 110, 130, 150]), "ac": ac})
# la plaza: árboles en corro, bancos y papeleras entre ellos
for i in range(12):
    a = 2 * math.pi * i / 12
    TREES.append({"p": (PCX + math.cos(a) * PR * 0.78, PCY + math.sin(a) * PR * 0.78), "st": "Plaza de Olavide", "sp": SPECIES[0],
                  "pe": 0 if i in (3, 8) else RNG.choice([110, 130, 150, 170]), "ac": "plant" if i in (3, 8) else "conserve" if i % 3 else "prune"})
    b = a + math.pi / 12
    FURN.append({"p": (PCX + math.cos(b) * PR * 0.78, PCY + math.sin(b) * PR * 0.78), "el": "bench"})
    if i % 2 == 0: FURN.append({"p": (PCX + math.cos(b) * PR * 0.55, PCY + math.sin(b) * PR * 0.55), "el": "bin"})
for i in range(6):   # el corro interior de farolas de la plaza
    a = 2 * math.pi * (i + 0.5) / 6
    LAMPS.append({"p": (PCX + math.cos(a) * PR * 0.45, PCY + math.sin(a) * PR * 0.45), "st": "Plaza de Olavide", "ty": "col4", "h": 4, "w": 0, "led": 30, "ac": "new"})
# los cuadros de mando: tres, en esquinas; cada farola va al más cercano y a uno de sus dos circuitos
for e, n in [(W * 0.24, H * 0.30), (W * 0.70, H * 0.28), (W * 0.50, H * 0.74)]:
    best = min((dist_seg((e, n), a, b), a, b) for _, hw, pts in STREETS if hw in ("residential", "tertiary") for a, b in zip(pts, pts[1:]))
    _, a, b = best
    L = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
    t = max(0, min(1, ((e - a[0]) * (b[0] - a[0]) + (n - a[1]) * (b[1] - a[1])) / L ** 2))
    px, py = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
    nx, ny = -(b[1] - a[1]) / L, (b[0] - a[0]) / L
    PANELS.append({"p": (px + nx * 5.5, py + ny * 5.5), "id": f"CM-{len(PANELS) + 1}"})
for lp in LAMPS:
    k = min(range(len(PANELS)), key=lambda i: math.dist(lp["p"], PANELS[i]["p"]))
    lp["ci"] = f"C{k + 1}.{1 if lp['p'][0] < PANELS[k]['p'][0] else 2}"
for i, lp in enumerate(sorted(LAMPS, key=lambda q: (-q["p"][1], q["p"][0]))): lp["id"] = f"L{i + 1:03d}"
for i, t in enumerate(sorted(TREES, key=lambda q: (-q["p"][1], q["p"][0]))): t["id"] = f"A{i + 1:03d}" if ES else f"T{i + 1:03d}"
for i, f in enumerate(FURN): f["id"] = ("B" if f["el"] == "bench" else "P" if ES else "W") + f"{i + 1:02d}"
# las canalizaciones nuevas: por la acera de las calles con farolas nuevas, de la primera a la última
for si, (name, hw, pts) in enumerate(STREETS):
    news = [lp for lp in LAMPS if lp["ac"] == "new" and lp["st"] == name and not in_plaza(lp["p"], -8)]
    if len(news) < 2 or hw not in ("living_street", "pedestrian"): continue
    line = [p for p in pts if inside(p, 4)]
    if len(line) < 2: continue
    TRENCH.append({"pts": line, "st": name})
# y el anillo de la plaza, que lleva las seis farolas del corro
TRENCH.append({"pts": [(PCX + math.cos(2 * math.pi * i / 24) * PR * 0.45, PCY + math.sin(2 * math.pi * i / 24) * PR * 0.45) for i in range(25)], "st": "Plaza de Olavide"})

def lamp_data(lp):
    return {K["el"]: V["lamp"], K["id"]: lp["id"], K["st"]: lp["st"], K["ty"]: V[lp["ty"]], K["h"]: lp["h"], K["w"]: lp["w"], K["led"]: lp["led"],
            K["ac"]: V[lp["ac"]], K["ci"]: lp["ci"]}
def tree_data(t):
    d = {K["el"]: V["tree"], K["id"]: t["id"], K["st"]: t["st"], K["sp"]: t["sp"], K["ac"]: V[t["ac"]]}
    if t["pe"]: d[K["pe"]] = t["pe"]
    return d
def furn_data(f):
    return {K["el"]: V[f["el"]], K["id"]: f["id"], K["mo"]: T("Banco de madera y fundición", "Wood and cast iron bench") if f["el"] == "bench" else T("Papelera de 60 l", "60 l litter bin")}
def panel_data(c):
    n = sum(1 for lp in LAMPS if lp["ci"].startswith("C" + c["id"][-1] + "."))
    return {K["el"]: V["panel"], K["cm"]: c["id"], T("farolas", "lamps"): n, T("circuitos", "circuits"): 2}
def pt(p, d, tag=None):
    la, lo = latlon(*p)
    o = {"lat": la, "lon": lo, "data": d}
    if tag: o["tag"] = tag
    return o

# ------------------------------------------------------------------ las láminas: un plano cada una, con su mapa y su color
L_AREA, L_LAMP, L_TREE, L_FURN, L_PANEL, L_TRENCH, L_STREET = (T("ÁMBITO", "AREA"), T("FAROLAS", "LAMPS"), T("ARBOLADO", "TREES"), T("MOBILIARIO", "FURNITURE"),
                                                               T("CUADROS", "PANELS"), T("CANALIZACIÓN", "DUCTS"), T("CALLES", "STREETS"))
ASPECT = 1.65   # la zona de dibujo de la lámina A3
def win(cx, cy, h):
    w = h * ASPECT
    return [round(cx - w / 2, 2), round(cy - h / 2, 2), round(cx + w / 2, 2), round(cy + h / 2, 2)]
MAIN = win(W / 2, H / 2, H - 16)          # 1:2500
SITE = win(W / 2, H / 2, 1060)           # 1:5000
PLAZA = win(PCX, PCY, 104)               # 1:500
SHEETS = [   # nombre, mapa, opacidad, ventana, colorear por, rotular por, qué lleva
    (T("Situación", "Location"), "topo", 0.55, SITE, "", "", ["area", "streets"]),
    (T("Alumbrado: actuación en cada farola", "Lighting: action at each lamp"), "osm", 0.5, MAIN, K["ac"], "", ["lamps"]),
    (T("Alumbrado: potencia actual (W)", "Lighting: current power (W)"), "osm", 0.45, MAIN, K["w"], "", ["lamps"]),
    (T("Alumbrado: cuadros, circuitos y canalizaciones", "Lighting: panels, circuits and ducts"), "osm", 0.45, MAIN, K["ci"], K["cm"], ["lamps", "panels", "trench"]),
    (T("Arbolado: especies", "Trees: species"), "osm", 0.45, MAIN, K["sp"], "", ["trees"]),
    (T("Arbolado: actuación en cada árbol", "Trees: action at each tree"), "osm", 0.45, MAIN, K["ac"], "", ["trees"]),
    (T("Plaza de Olavide: arbolado, mobiliario y alumbrado", "Plaza de Olavide: trees, furniture and lighting"), "osm", 0.6, PLAZA, K["el"], K["id"], ["lamps", "trees", "furn", "trench"]),
    (T("Inventario completo", "Full inventory"), "osm", 0.55, MAIN, K["el"], "", ["lamps", "trees", "furn", "panels"]),
]
P_LAMPS, P_CIRC, P_TREES, P_PLAZA, P_ALL = 1, 3, 5, 6, 7

def sheet_calls(i, sh):
    name, base, op, wnd, color_by, label_by, what = sh
    c = []
    ents = []
    if "area" in what: ents.append({"t": "pline", "p": [[0, 0], [W, 0], [W, H], [0, H]], "cl": True, "l": L_AREA, "c": 1})
    if "trench" in what:
        for tr in TRENCH: ents.append({"t": "pline", "p": [[round(x, 2), round(y, 2)] for x, y in tr["pts"]], "l": L_TRENCH, "c": 30, "g": T("Canalización", "Duct"), "d": {K["st"]: tr["st"]}})
    if "area" in what and i == 0:
        ents.append({"t": "text", "p": [[W + 18, H - 30]], "x": T("Zona de la obra", "Project area"), "h": 14, "l": L_AREA})
    ops = [{"op": "layer", "name": L_AREA, "color": 1}, {"op": "layer", "name": L_TRENCH, "color": 30}, {"op": "add", "entities": ents},
           {"op": "window", "box": wnd}]
    c.append(("POST", f"/api/v1/plans/{i}/draw", {"name": name, "json": {"units": "m", "ops": ops}}))
    c.append(("PUT", f"/api/v1/plans/{i}/gis", {"lat": LAT0, "lon": LON0, "rot": 0, "base": base, "opacity": op, "color_by": color_by, "label_by": label_by}))
    if "streets" in what:
        c.append(("POST", f"/api/v1/plans/{i}/gis/points", {"geojson": GEO, "layer": L_STREET, "color": 8}))
    if "lamps" in what:
        c.append(("POST", f"/api/v1/plans/{i}/gis/points", {"layer": L_LAMP, "color": 2, "points": [pt(lp["p"], lamp_data(lp), T("Farola", "Lamp")) for lp in LAMPS]}))
    if "trees" in what:
        c.append(("POST", f"/api/v1/plans/{i}/gis/points", {"layer": L_TREE, "color": 3, "points": [pt(t["p"], tree_data(t), T("Árbol", "Tree")) for t in TREES]}))
    if "furn" in what:
        c.append(("POST", f"/api/v1/plans/{i}/gis/points", {"layer": L_FURN, "color": 4, "points": [pt(f["p"], furn_data(f)) for f in FURN]}))
    if "panels" in what:
        c.append(("POST", f"/api/v1/plans/{i}/gis/points", {"layer": L_PANEL, "color": 6, "points": [pt(cm["p"], panel_data(cm), T("Cuadro de mando", "Control panel")) for cm in PANELS]}))
    return c

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.OF1", "labor", "Oficial 1ª electricista", "Qualified electrician", "h", 24.50)
res("MO.AYU", "labor", "Ayudante electricista", "Electrician's mate", "h", 21.00)
res("MO.PEO", "labor", "Peón ordinario", "Labourer", "h", 19.20)
res("MO.JAR", "labor", "Oficial jardinero", "Qualified gardener", "h", 22.80)
res("EQ.CES", "equipment", "Camión con cesta elevadora de 12 m", "Truck with 12 m aerial platform", "h", 48.00)
res("EQ.RET", "equipment", "Retroexcavadora mixta", "Backhoe loader", "h", 46.00)
res("EQ.GRU", "equipment", "Camión grúa", "Crane truck", "h", 52.00)
res("MT.LED60", "material", "Luminaria vial LED 60 W, 3000 K, regulable", "60 W LED road luminaire, 3000 K, dimmable", "ud", 285.00)
res("MT.LED40", "material", "Luminaria LED 40 W para brazo mural", "40 W LED luminaire for wall bracket", "ud", 228.00)
res("MT.LED30", "material", "Luminaria LED 30 W de estilo fernandino", "30 W LED heritage-style lantern", "ud", 310.00)
res("MT.COL4", "material", "Columna de fundición de 4 m con su base", "4 m cast iron column with base", "ud", 265.00)
res("MT.CIM", "material", "Cimentación de columna: hormigón HM-20, pernos y arqueta", "Column foundation: HM-20 concrete, bolts and pit", "ud", 96.00)
res("MT.TUB", "material", "Tubo corrugado de doble pared de 90 mm", "90 mm double-wall corrugated duct", "m", 2.10)
res("MT.HOR", "material", "Hormigón HM-20 y reposición de baldosa", "HM-20 concrete and paving reinstatement", "m", 14.80)
res("MT.RVK", "material", "Conductor RV-K 0,6/1 kV 4 × 6 mm²", "RV-K 0.6/1 kV 4 × 6 mm² cable", "m", 4.60)
res("MT.CUA", "material", "Cuadro de mando con reloj astronómico y telegestión", "Control panel with astronomical clock and remote management", "ud", 2950.00)
res("MT.ARB", "material", "Árbol de 16-18 cm de perímetro en contenedor", "16-18 cm girth container tree", "ud", 145.00)
res("MT.TUT", "material", "Tutor, riego de implantación y tierra vegetal", "Stake, establishment watering and topsoil", "ud", 26.00)
res("MT.REJ", "material", "Rejilla de alcorque de fundición de 1,2 × 1,2 m", "1.2 × 1.2 m cast iron tree grate", "ud", 165.00)
res("MT.BAN", "material", "Banco de madera y fundición con respaldo", "Wood and cast iron bench with backrest", "ud", 420.00)
res("MT.PAP", "material", "Papelera de 60 l con poste", "60 l litter bin with post", "ud", 145.00)
res("MT.RES", "material", "Gestión de residuos (luminarias RAEE, restos vegetales y tierras)", "Waste management (WEEE luminaires, green waste and soil)", "ud", 1850.00)
res("MT.SYS", "material", "Medidas de seguridad y salud", "Health and safety measures", "ud", 3200.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [
    ("01", T("Alumbrado público", "Street lighting")),
    ("02", T("Arbolado", "Trees")),
    ("03", T("Mobiliario urbano", "Street furniture")),
    ("04", T("Seguridad, salud y residuos", "Health, safety and waste")),
]
ITEMS = []
def item(code, ch, es, en, unit, bd, meas):
    ITEMS.append(dict(code=code, ch=ch, name=T(es, en), unit=unit, bd=bd, meas=meas))
def me(plan, layer, data, comment, measure="count", factor=None):
    m = {"plan": plan, "layer": layer, "measure": measure, "comment": comment}
    if data: m["data"] = data
    if factor: m["factor"] = factor
    return m
def mn(comment, n): return {"comment": comment, "n": n}
A = K["ac"]
item("01.001", "01", "Desmontaje de luminaria existente de vapor de sodio, con su equipo, y traslado a gestor de residuos",
     "Removal of an existing sodium luminaire with its gear, and transport to a waste manager", "ud",
     [("MO.OF1", 0.35), ("MO.AYU", 0.35), ("EQ.CES", 0.35)],
     [me(P_LAMPS, L_LAMP, {A: V["replace"]}, T("Farolas a sustituir (SIG)", "Lamps to replace (GIS)"))])
item("01.002", "01", "Luminaria vial LED de 60 W en columna existente de 9 m, conectada y regulada",
     "60 W LED road luminaire on an existing 9 m column, connected and set", "ud",
     [("MT.LED60", 1), ("MO.OF1", 0.6), ("MO.AYU", 0.6), ("EQ.CES", 0.6), ("%MA", 2)],
     [me(P_LAMPS, L_LAMP, {A: V["replace"], K["h"]: "9"}, T("Columnas de 9 m a sustituir (SIG)", "9 m columns to replace (GIS)"))])
item("01.003", "01", "Luminaria LED de 40 W en brazo mural existente de 6 m, conectada y regulada",
     "40 W LED luminaire on an existing 6 m wall bracket, connected and set", "ud",
     [("MT.LED40", 1), ("MO.OF1", 0.5), ("MO.AYU", 0.5), ("EQ.CES", 0.5), ("%MA", 2)],
     [me(P_LAMPS, L_LAMP, {A: V["replace"], K["h"]: "6"}, T("Brazos murales a sustituir (SIG)", "Wall brackets to replace (GIS)"))])
item("01.004", "01", "Punto de luz nuevo: columna de fundición de 4 m, cimentación, arqueta y luminaria LED de 30 W",
     "New light point: 4 m cast iron column, foundation, pit and 30 W LED lantern", "ud",
     [("MT.COL4", 1), ("MT.CIM", 1), ("MT.LED30", 1), ("MO.OF1", 1.6), ("MO.AYU", 1.6), ("EQ.GRU", 0.5), ("%MA", 2)],
     [me(P_LAMPS, L_LAMP, {A: V["new"]}, T("Farolas nuevas (SIG)", "New lamps (GIS)"))])
item("01.005", "01", "Canalización bajo acera con dos tubos de 90 mm en zanja de 0,40 × 0,60 m, con reposición del pavimento",
     "Duct under the pavement with two 90 mm tubes in a 0.40 × 0.60 m trench, with paving reinstatement", "m",
     [("MT.TUB", 2.1), ("MT.HOR", 1), ("MO.PEO", 0.45), ("MO.OF1", 0.1), ("EQ.RET", 0.08), ("%MA", 2)],
     [me(P_CIRC, L_TRENCH, None, T("Canalizaciones nuevas (lámina 04)", "New ducts (sheet 04)"), "length")])
item("01.006", "01", "Línea de alumbrado con conductor RV-K 0,6/1 kV 4 × 6 mm² por canalización",
     "Lighting line with RV-K 0.6/1 kV 4 × 6 mm² cable in the duct", "m",
     [("MT.RVK", 1), ("MO.OF1", 0.05), ("MO.AYU", 0.05)],
     [me(P_CIRC, L_TRENCH, None, T("La canalización y un 10 % de entradas a las farolas", "The duct and 10 % for the lamp connections"), "length", 1.1)])
item("01.007", "01", "Cuadro de mando con reloj astronómico, telegestión y dos circuitos, conectado",
     "Control panel with astronomical clock, remote management and two circuits, connected", "ud",
     [("MT.CUA", 1), ("MO.OF1", 6), ("MO.AYU", 6)],
     [me(P_CIRC, L_PANEL, None, T("Cuadros de mando (SIG)", "Control panels (GIS)"))])
item("02.001", "02", "Plantación de árbol de 16-18 cm de perímetro en alcorque existente, con tutor y riego de implantación",
     "Planting of a 16-18 cm girth tree in an existing tree pit, with stake and establishment watering", "ud",
     [("MT.ARB", 1), ("MT.TUT", 1), ("MO.JAR", 1.2), ("MO.PEO", 0.6), ("EQ.GRU", 0.15)],
     [me(P_TREES, L_TREE, {A: V["plant"]}, T("Alcorques vacíos (SIG)", "Empty tree pits (GIS)")),
      me(P_TREES, L_TREE, {A: V["replace"]}, T("Árboles que se sustituyen (SIG)", "Trees replaced (GIS)"))])
item("02.002", "02", "Apeo y destoconado de árbol seco o enfermo, con retirada de restos",
     "Felling and stump removal of a dead or diseased tree, with removal of the debris", "ud",
     [("MO.JAR", 2.2), ("MO.PEO", 2.2), ("EQ.GRU", 0.8)],
     [me(P_TREES, L_TREE, {A: V["replace"]}, T("Árboles que se sustituyen (SIG)", "Trees replaced (GIS)"))])
item("02.003", "02", "Poda de formación y mantenimiento de árbol de alineación, con plataforma elevadora",
     "Formative and maintenance pruning of a street tree, with aerial platform", "ud",
     [("MO.JAR", 1.1), ("MO.PEO", 1.1), ("EQ.CES", 0.6)],
     [me(P_TREES, L_TREE, {A: V["prune"]}, T("Árboles que se podan (SIG)", "Trees to prune (GIS)"))])
item("02.004", "02", "Rejilla de alcorque de fundición de 1,2 × 1,2 m, colocada",
     "1.2 × 1.2 m cast iron tree grate, fitted", "ud",
     [("MT.REJ", 1), ("MO.PEO", 0.5)],
     [me(P_TREES, L_TREE, {A: V["plant"]}, T("Alcorques vacíos (SIG)", "Empty tree pits (GIS)")),
      me(P_TREES, L_TREE, {A: V["replace"]}, T("Árboles que se sustituyen (SIG)", "Trees replaced (GIS)"))])
item("03.001", "03", "Banco de madera y fundición con respaldo, anclado al pavimento", "Wood and cast iron bench with backrest, anchored to the paving", "ud",
     [("MT.BAN", 1), ("MO.PEO", 1.0)],
     [me(P_PLAZA, L_FURN, {K["el"]: V["bench"]}, T("Bancos de la plaza (SIG)", "Benches in the square (GIS)"))])
item("03.002", "03", "Papelera de 60 l con poste, anclada", "60 l litter bin with post, anchored", "ud",
     [("MT.PAP", 1), ("MO.PEO", 0.5)],
     [me(P_PLAZA, L_FURN, {K["el"]: V["bin"]}, T("Papeleras de la plaza (SIG)", "Litter bins in the square (GIS)"))])
item("04.001", "04", "Seguridad y salud de la obra: señalización de las zonas de trabajo en la calle, protecciones y vigilancia",
     "Site health and safety: signs for the street work zones, protections and supervision", "ud",
     [("MT.SYS", 1)], [mn(T("Estudio básico de seguridad y salud", "Basic health and safety study"), 1)])
item("04.002", "04", "Gestión de residuos: luminarias (RAEE), restos vegetales y tierras de las zanjas",
     "Waste management: luminaires (WEEE), green waste and trench soil", "ud",
     [("MT.RES", 1)], [mn(T("Estudio de gestión de residuos", "Waste management study"), 1)])

# ------------------------------------------------------------------ el guion
def call(method, path, body=None, save=None):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    if save: c["save"] = save
    return c

D = {k: os.path.join(OUT, v) for k, v in {"planos": T("01-planos", "01-plans"), "render": "02-render", "pres": T("03-presupuesto", "03-budget"),
                                           "prog": T("04-programacion", "04-schedule"), "docs": T("05-documentos", "05-documents"), "data": "datos"}.items()}
for d in D.values(): os.makedirs(d, exist_ok=True)
B30 = os.path.join(OUT, T("Alumbrado y arbolado del barrio.b30", "Neighbourhood lighting and trees.b30"))

def build():
    calls = [call("POST", "/api/v1/projects", {"new": NAME})]
    for i, sh in enumerate(SHEETS):
        for m, p, b in sheet_calls(i, sh): calls.append(call(m, p, b))
    for i in range(len(SHEETS)): calls.append(call("GET", f"/api/v1/plans/{i}/gis", save=os.path.join(D["data"], f"gis-{i}.json")))
    for code, name in CH: calls.append(call("POST", "/api/v1/chapters", {"name": name, "code": code}))
    made = set()
    for it in ITEMS:
        calls.append(call("POST", "/api/v1/items", {"chapter": it["ch"], "code": it["code"], "name": it["name"], "unit": it["unit"], "quantity": 0}))
        for rc, q in it["bd"]:
            kind, rname, unit, price = R[rc]
            body = {"code": rc, "quantity": round(q, 4)}
            if rc not in made: body.update({"kind": kind, "name": rname, "unit": unit, "price": price}); made.add(rc)
            calls.append(call("POST", f"/api/v1/items/{it['code']}/resources", body))
        for m in it["meas"]: calls.append(call("POST", f"/api/v1/items/{it['code']}/measurements", dict(m, chapter=it["ch"])))
    calls.append(call("PATCH", "/api/v1/schedule", {"start": "2027-03-01", "week": "1111100", "hours_per_day": 8, "crew": 1}))
    S = {   # días y predecesoras: primero los cuadros y las zanjas, luego las farolas; el arbolado, en su época (en paralelo)
        "01.007": (8, []), "01.005": (12, [("01.007", "SS", 3)]), "01.006": (6, [("01.005", "SS", 5)]),
        "01.004": (10, [("01.005", "SS", 7)]), "01.001": (9, [("01.007", "FS", 0)]), "01.002": (8, [("01.001", "SS", 2)]),
        "01.003": (10, [("01.001", "SS", 4)]),
        "02.002": (4, []), "02.001": (5, [("02.002", "FS", 0)]), "02.004": (4, [("02.001", "SS", 1)]), "02.003": (10, []),
        "03.001": (3, [("01.004", "FS", 0)]), "03.002": (2, [("03.001", "SS", 1)]),
        "04.001": (1, []), "04.002": (1, [("01.003", "FS", 0)]),
    }
    for it in ITEMS:
        d, ps = S[it["code"]]
        calls.append(call("PATCH", f"/api/v1/schedule/{it['code']}", {"duration": d, "predecessors": [{"code": p, "type": t, "lag": l} for p, t, l in ps]}))
    calls.append(call("POST", "/api/v1/save", {"path": B30}))
    return calls

def build2():
    c2 = [call("POST", "/api/v1/projects", {"path": B30})]
    n = len(SHEETS)
    c2.append(call("POST", "/api/v1/export", {"format": "plans-pdf", "plans": list(range(n)), "path": os.path.join(D["planos"], T("Planos", "Plans") + ".pdf")}))
    for i, sh in enumerate(SHEETS):
        c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": i, "dpi": 120, "number": f"{i + 1:02d}/{n:02d}", "path": os.path.join(D["planos"], "png", f"{i + 1:02d}.png")}))
        c2.append(call("POST", "/api/v1/export", {"format": "dxf", "plan": i, "path": os.path.join(D["planos"], "dxf", sh[0].replace(":", " -") + ".dxf")}))
    c2.append(call("POST", "/api/v1/export", {"format": "geojson", "plan": P_ALL, "path": os.path.join(D["docs"], T("Inventario", "Inventory") + ".geojson")}))
    pres = T("Presupuesto", "Budget")
    for fmt_, ext in [("pdf", "pdf"), ("report-xlsx", "xlsx"), ("bc3", "bc3"), ("docx", "docx"), ("pptx", "pptx"), ("apu-pdf", "pdf")]:
        nm = pres + (T(" (análisis de precios)", " (unit price analysis)") if fmt_ == "apu-pdf" else T(" (informe)", " (report)") if fmt_ == "report-xlsx" else "")
        c2.append(call("POST", "/api/v1/export", {"format": fmt_, "path": os.path.join(D["pres"], nm + "." + ext)}))
    c2.append(call("POST", "/api/v1/export", {"format": "xlsx", "path": os.path.join(D["pres"], pres + " (BIM30 Excel).xlsx")}))
    c2.append(call("POST", "/api/v1/export", {"format": "schedule-xml", "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xml")}))
    for it in ITEMS:   # el presupuesto enlazado con el SIG: la lámina con los puntos de la partida resaltados
        plans = sorted({m["plan"] for m in it["meas"] if "plan" in m})
        if not plans: continue
        c2.append(call("GET", f"/api/v1/items/{it['code']}", save=os.path.join(D["data"], "items", it["code"] + ".json")))
        for p in plans:
            c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": p, "item": it["code"], "dpi": 100,
                                                      "path": os.path.join(D["data"], "items", f"{it['code']}-{p + 1:02d}.png")}))
    c2.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule.json")))
    c2.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree.json")))
    c2.append(call("POST", "/api/v1/screenshot", {"view": "gis", "plan": P_LAMPS, "file": os.path.join(D["render"], T("La pestaña SIG de BIM30", "The GIS tab of BIM30") + ".png")}))
    c2.append(call("GET", "/api/v1/project", save=os.path.join(D["data"], "project.json")))
    c2.append(call("GET", "/api/v1/plans", save=os.path.join(D["data"], "plans.json")))
    return c2

def counts(rows, key):
    o = {}
    for r in rows: o[r[key]] = o.get(r[key], 0) + 1
    return o
HOURS = 4100            # horas de encendido al año
EUR_KWH = 0.16
def kw_before(): return sum((lp["w"] * (1.15 if lp["ac"] == "replace" else 1.0)) for lp in LAMPS if lp["ac"] != "new") / 1000   # el sodio con su equipo (+15 %)
def kw_after(): return sum(lp["led"] for lp in LAMPS) / 1000
def num(v, d=1):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t

meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D, "plans": [s[0] for s in SHEETS], "script": "alumbrado_barrio.py", "script_data": ["data/chamberi_calles.geojson"], "show_plans": len(SHEETS),
        "about": T("El alumbrado público y el arbolado de unas manzanas de Chamberí (Madrid), en el SIG de BIM30: las calles son las de OpenStreetMap\n"
                   "(© colaboradores de OpenStreetMap, ODbL) y el inventario de farolas, árboles y mobiliario, el presupuesto y la programación son inventados para el ejemplo.",
                   "The street lighting and trees of a few blocks of Chamberí (Madrid), in BIM30's GIS: the streets are OpenStreetMap's\n"
                   "(© OpenStreetMap contributors, ODbL) and the inventory of lamps, trees and furniture, the budget and the schedule are made up for the example."),
        "plans_text": T("ocho láminas A3 sobre el mapa (situación, alumbrado por actuación, por potencia y por circuitos, arbolado por especies y por actuación, la plaza e inventario completo): PDF de todas, cada una en PNG y en DXF",
                        "eight A3 sheets over the map (location, lighting by action, by power and by circuit, trees by species and by action, the square and the full inventory): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria (Word), el inventario en Excel y en GeoJSON (para cualquier SIG)", "the report (Word), the inventory as Excel and as GeoJSON (for any GIS)"),
        "built": {"lamps": len(LAMPS), "trees": len(TREES)},
        "headline": {"value": f"{len(LAMPS) + len(TREES) + len(FURN) + len(PANELS)}", "label": T("puntos con datos sobre el mapa", "points with data on the map")}}

if PASS == "build":
    calls = build()
    json.dump({"calls": calls}, open(os.path.join(OUT, "build.json"), "w"), ensure_ascii=False, indent=1)
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok", len(calls), "llamadas;", "farolas", len(LAMPS), counts(LAMPS, "ac"), "árboles", len(TREES), counts(TREES, "ac"), "mobiliario", len(FURN),
          "zanja m", round(sum(sum(math.dist(a, b) for a, b in zip(t["pts"], t["pts"][1:])) for t in TRENCH), 1), "kW", round(kw_before(), 2), "->", round(kw_after(), 2))
elif PASS == "build2":
    json.dump({"calls": build2()}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build2")

# ------------------------------------------------------------------ última pasada: la memoria y el inventario
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"
def walk_tree(n, out):
    if n.get("children"):
        for c in n["children"]: walk_tree(c, out)
    else: out[n["code"]] = n

if PASS == "docs":
    dd = D["data"]
    sch = json.load(open(os.path.join(dd, "schedule.json")))
    tree = json.load(open(os.path.join(dd, "tree.json")))
    prj = json.load(open(os.path.join(dd, "project.json")))
    gis = [json.load(open(os.path.join(dd, f"gis-{i}.json"))) for i in range(len(SHEETS))]
    pem = tree["amount"]
    q = {}
    walk_tree(tree, q)
    kb, ka = kw_before(), kw_after()
    save_kwh = (kb - ka) * HOURS
    la_c, lo_c = latlon(W / 2, H / 2)
    lamp_ac = counts(LAMPS, "ac")
    tree_ac = counts(TREES, "ac")
    md = [f"# {T('Memoria', 'Report')}", "", f"## {NAME}", "", f"*{PLACE}*", "",
          T("Proyecto de ejemplo de BIM30. Todo (las láminas sobre el mapa, el presupuesto, la programación y estos documentos) se ha hecho con la propia app, por su API: "
            "el plano se ubica en la Tierra, las calles llegan en GeoJSON, cada farola, árbol, banco o cuadro es un punto con sus datos, cada lámina los colorea por uno de ellos y el presupuesto los cuenta por sus datos.",
            "BIM30 sample project. Everything (the sheets over the map, the budget, the schedule and these documents) was made with the app itself, through its API: "
            "the plan is located on Earth, the streets come as GeoJSON, every lamp, tree, bench or panel is a point with its data, each sheet colours them by one field and the budget counts them by their data."), "",
          T("Las calles son las de OpenStreetMap (© colaboradores de OpenStreetMap, ODbL). El inventario, las actuaciones y los precios son inventados para el ejemplo.",
            "The streets are OpenStreetMap's (© OpenStreetMap contributors, ODbL). The inventory, the actions and the prices are made up for the example."), "",
          f"## 1. {T('Objeto y situación', 'Purpose and location')}", "",
          T(f"Renovar el alumbrado público de unas manzanas del barrio (pasar de vapor de sodio a LED, dar luz a las calles de coexistencia y a la plaza) y poner al día su arbolado y el mobiliario de la plaza. "
            f"La zona mide {num(W, 0)} × {num(H, 0)} m; su centro está en {num(la_c, 5)}, {num(lo_c, 5)} (WGS84), y el origen del plano, en la esquina suroeste, en {num(LAT0, 4)}, {num(LON0, 4)}.",
            f"Renew the street lighting of a few blocks of the neighbourhood (from sodium to LED, with light for the shared streets and the square) and bring its trees and the square's furniture up to date. "
            f"The area is {num(W, 0)} × {num(H, 0)} m; its centre is at {num(la_c, 5)}, {num(lo_c, 5)} (WGS84), and the plan's origin, at the south-west corner, at {num(LAT0, 4)}, {num(LON0, 4)}."), "",
          f"## 2. {T('Inventario', 'Inventory')}", "",
          f"| {T('Elemento', 'Element')} | {T('Cantidad', 'Quantity')} | {T('Actuación', 'Action')} |", "|---|---:|---|",
          f"| {T('Farolas', 'Street lamps')} | {len(LAMPS)} | " + ", ".join(f"{V[k]} {v}" for k, v in sorted(lamp_ac.items())) + " |",
          f"| {T('Árboles', 'Trees')} | {len(TREES)} | " + ", ".join(f"{V[k]} {v}" for k, v in sorted(tree_ac.items())) + " |",
          f"| {T('Bancos', 'Benches')} | {sum(1 for f in FURN if f['el'] == 'bench')} | {T('nuevos', 'new')} |",
          f"| {T('Papeleras', 'Litter bins')} | {sum(1 for f in FURN if f['el'] == 'bin')} | {T('nuevas', 'new')} |",
          f"| {T('Cuadros de mando', 'Control panels')} | {len(PANELS)} | {T('nuevos', 'new')} |", "",
          T("Cada punto lleva sus datos (clave y valor) y se exporta en GeoJSON con ellos (05-documentos), para abrirlo en cualquier SIG.",
            "Each point carries its data (key and value) and is exported as GeoJSON with it (05-documents), to open it in any GIS."), "",
          f"## 3. {T('Alumbrado', 'Lighting')}", "",
          T(f"Las calles con tráfico llevan columnas de 9 m enfrentadas; las de barrio, brazos murales de 6 m al tresbolillo; las calles de coexistencia y la plaza, columnas de fundición de 4 m nuevas, "
            f"con su canalización ({num(q['01.005']['quantity'], 0)} m). Tres cuadros de mando con reloj astronómico y telegestión, de dos circuitos cada uno (lámina 04).",
            f"The streets with traffic have facing 9 m columns; the local streets, staggered 6 m wall brackets; the shared streets and the square, new 4 m cast iron columns, "
            f"with their duct ({num(q['01.005']['quantity'], 0)} m). Three control panels with astronomical clock and remote management, two circuits each (sheet 04)."), "",
          f"| | {T('Potencia instalada', 'Installed power')} | {T('Consumo al año', 'Yearly consumption')} |", "|---|---:|---:|",
          f"| {T('Hoy (sodio, con su equipo)', 'Today (sodium, with its gear)')} | {num(kb, 2)} kW | {num(kb * HOURS, 0)} kWh |",
          f"| {T('Con LED (también las farolas nuevas)', 'With LED (also the new lamps)')} | {num(ka, 2)} kW | {num(ka * HOURS, 0)} kWh |",
          f"| **{T('Ahorro', 'Saving')}** | **{num(kb - ka, 2)} kW** | **{num(save_kwh, 0)} kWh · {money(save_kwh * EUR_KWH)}** |", "",
          T(f"Con {num(HOURS, 0)} horas de encendido al año y {num(EUR_KWH, 2)} €/kWh. La lámina 03 colorea cada farola por su potencia de hoy (5 intervalos iguales).",
            f"With {num(HOURS, 0)} lighting hours a year and €{num(EUR_KWH, 2)}/kWh. Sheet 03 colours each lamp by its power today (5 equal classes)."), "",
          f"## 4. {T('Arbolado y mobiliario', 'Trees and furniture')}", "",
          T(f"{len(TREES)} árboles en alcorques a lo largo de las aceras y en corro en la plaza, de {len(set(t['sp'] for t in TREES))} especies (lámina 05). Se plantan los alcorques vacíos, se sustituyen los secos o enfermos y se podan los que lo necesitan (lámina 06). "
            "La plaza recibe bancos y papeleras nuevos entre los árboles y un corro de farolas de 4 m (lámina 07).",
            f"{len(TREES)} trees in pits along the pavements and in a ring in the square, of {len(set(t['sp'] for t in TREES))} species (sheet 05). The empty pits are planted, the dead or diseased trees replaced and those that need it pruned (sheet 06). "
            "The square gets new benches and litter bins between the trees and a ring of 4 m lamps (sheet 07)."), "",
          f"| {T('Especie', 'Species')} | {T('Árboles', 'Trees')} |", "|---|---:|"]
    for sp, n in sorted(counts(TREES, "sp").items(), key=lambda kv: -kv[1]): md.append(f"| {sp} | {n} |")
    md += ["", f"## 5. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Presupuesto de ejecución material', 'Construction cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Presupuesto de contrata (con gastos generales y beneficio)', 'Contract price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T("Las mediciones del alumbrado, del arbolado y del mobiliario cuentan los puntos del SIG por sus datos (por ejemplo, las farolas con «actuación = sustituir» y «altura = 9»); las canalizaciones se miden en el plano. Si cambia el inventario, el presupuesto se pone al día.",
             "The lighting, tree and furniture quantities count the GIS points by their data (for example, the lamps with “action = replace” and “height = 9”); the ducts are measured on the plan. If the inventory changes, the budget updates."), "",
           f"## 6. {T('Plazo', 'Schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables. Primero los cuadros y las zanjas; las farolas, calle a calle, sin dejar ninguna a oscuras; el arbolado, en paralelo.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days. First the panels and the trenches; the lamps street by street, never leaving one dark; the trees in parallel."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 7. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D['planos'])}: {T('ocho láminas A3 sobre el mapa, en PDF, PNG y DXF', 'eight A3 sheets over the map, as PDF, PNG and DXF')}.",
           f"- {os.path.basename(D['render'])}: {T('la pestaña SIG de BIM30', 'the GIS tab of BIM30')}.",
           f"- {os.path.basename(D['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D['docs'])}: {T('esta memoria y el inventario en Excel y en GeoJSON', 'this report and the inventory as Excel and GeoJSON')}.",
           f"- {os.path.basename(B30)}: {T('el proyecto entero, que se abre con BIM30', 'the whole project, which opens in BIM30')}.", "",
           T("Mapas: © OpenStreetMap (calles) y © OpenTopoMap (CC-BY-SA, situación).", "Maps: © OpenStreetMap (streets) and © OpenTopoMap (CC-BY-SA, location).")]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md), "path": os.path.join(D["docs"], T("Memoria", "Report") + ".docx")})]
    rows = []
    for lp in sorted(LAMPS, key=lambda r: r["id"]):
        la, lo = latlon(*lp["p"])
        rows.append([lp["id"], V["lamp"], lp["st"], la, lo, V[lp["ty"]], lp["h"], lp["w"] or "", lp["led"], V[lp["ac"]], lp["ci"], ""])
    for t in sorted(TREES, key=lambda r: r["id"]):
        la, lo = latlon(*t["p"])
        rows.append([t["id"], V["tree"], t["st"], la, lo, "", "", "", "", V[t["ac"]], "", t["sp"] + (f" · {t['pe']} cm" if t["pe"] else "")])
    for f in FURN:
        la, lo = latlon(*f["p"])
        rows.append([f["id"], V[f["el"]], "Plaza de Olavide", la, lo, "", "", "", "", T("nuevo", "new"), "", ""])
    for c in PANELS:
        la, lo = latlon(*c["p"])
        rows.append([c["id"], V["panel"], "", la, lo, "", "", "", "", T("nuevo", "new"), "", ""])
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T("Inventario: cada punto con su latitud y longitud (WGS84) y sus datos", "Inventory: every point with its latitude and longitude (WGS84) and its data"),
                                                   "sheet": T("Inventario", "Inventory"),
                                                   "columns": [K["id"], T("Elemento", "Element"), T("Calle", "Street"), T("Latitud", "Latitude"), T("Longitud", "Longitude"), T("Tipo", "Type"),
                                                               T("Altura (m)", "Height (m)"), T("Potencia hoy (W)", "Power today (W)"), T("LED (W)", "LED (W)"), T("Actuación", "Action"),
                                                               T("Circuito", "Circuit"), T("Especie", "Species")],
                                                   "rows": rows, "path": os.path.join(D["docs"], T("Inventario", "Inventory") + ".xlsx")}))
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
    meta["gis"] = {"center": [la_c, lo_c], "origin": [LAT0, LON0], "size_m": [W, H],
                   "lamps": len(LAMPS), "lamp_actions": {V[k]: v for k, v in lamp_ac.items()},
                   "trees": len(TREES), "tree_actions": {V[k]: v for k, v in tree_ac.items()},
                   "species": [{"name": sp, "count": n} for sp, n in sorted(counts(TREES, "sp").items(), key=lambda kv: -kv[1])],
                   "benches": sum(1 for f in FURN if f["el"] == "bench"), "bins": sum(1 for f in FURN if f["el"] == "bin"), "panels": len(PANELS),
                   "duct_m": q["01.005"]["quantity"], "kw_before": round(kb, 2), "kw_after": round(ka, 2), "kwh_saved": round(save_kwh), "eur_saved": round(save_kwh * EUR_KWH),
                   "sheets": [{"name": s[0], "base": s[1], "color_by": s[4], "legend": gis[i].get("legend", [])} for i, s in enumerate(SHEETS)],
                   "geojson": T("Inventario", "Inventory") + ".geojson"}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
