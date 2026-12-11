#!/usr/bin/env python3
"""Obra de ejemplo 6: movimiento de tierras de una parcela de 5 ha (250 × 200 m).

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que construyen la obra entera con
la propia app: el levantamiento topográfico (546 puntos cada 10 m), las plataformas de proyecto
(la de la nave, la del patio de maniobras y la balsa de laminación) con sus taludes, el cálculo
del desmonte y del terraplén, los perfiles longitudinales y transversales, el presupuesto medido
desde el terreno (cada partida, de su plataforma), la programación, la memoria y los cuadros.

    python3 scripts/examples/movimiento_tierras.py <carpeta de salida> <idioma es|en>
    python3 scripts/examples/movimiento_tierras.py <carpeta de salida> <idioma es|en> build2
    python3 scripts/examples/movimiento_tierras.py <carpeta de salida> <idioma es|en> docs
"""
import json, math, os, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "movimiento-tierras"
NAME = T("Movimiento de tierras de una parcela de 5 ha", "Earthworks for a 5 ha site")

# ------------------------------------------------------------------ el terreno (metros)
W, H = 250.0, 200.0           # la parcela: 5 ha
STEP = 10.0                   # el levantamiento: un punto cada 10 m
def zt(x, y):
    """La cota del terreno natural: una ladera que sube al noreste, con un cerro, una loma y una vaguada."""
    z = 99.0 + 0.022 * x + 0.018 * y
    z += 5.5 * math.exp(-((x - 200) ** 2 + (y - 165) ** 2) / (2 * 38 ** 2))      # el cerro del noreste
    z += 2.2 * math.exp(-((x - 60) ** 2 + (y - 170) ** 2) / (2 * 30 ** 2))       # la loma del noroeste
    z -= 3.0 * math.exp(-((y - 35 - 0.12 * x) ** 2) / (2 * 16 ** 2)) * (0.6 + 0.4 * x / 250)   # la vaguada del sur
    z += 0.35 * math.sin(x / 23) * math.cos(y / 31)
    return round(z, 3)
POINTS = []
for j in range(int(H / STEP) + 1):
    for i in range(int(W / STEP) + 1):
        x, y = i * STEP, j * STEP
        POINTS.append([f"P{len(POINTS) + 1:03d}", x, y, zt(x, y)])

def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
# Las plataformas (polilíneas cerradas en la capa PLATAFORMAS, a su cota) y los taludes
PADS = [
    ("A", T("Plataforma A · nave logística", "Pad A · logistics warehouse"), rect(20, 110, 200, 185), 105.20),
    ("B", T("Plataforma B · patio de maniobras y aparcamiento", "Pad B · yard and parking"), rect(60, 25, 200, 92), 102.80),
    ("C", T("Balsa de laminación", "Stormwater detention pond"), rect(8, 10, 48, 50), 96.50),
]
CUT_SLOPE, FILL_SLOPE, SWELL, TOPSOIL = 1.0, 1.5, 1.25, 0.30
PAD_AREA = {k: (p[1][0] - p[0][0]) * (p[2][1] - p[1][1]) for k, _, p, _ in PADS}
# Los perfiles: longitudinales (oeste a este) y transversales (sur a norte), y los de la balsa
LONG = [("A-A'", [(0, 135), (W, 135)]), ("B-B'", [(0, 45), (W, 45)])]
CROSS = [("1-1'", [(40, 0), (40, H)]), ("2-2'", [(100, 0), (100, H)]), ("3-3'", [(160, 0), (160, H)]), ("4-4'", [(190, 0), (190, H)])]
POND = [("5-5'", [(0, 30), (75, 30)]), ("6-6'", [(28, 0), (28, 80)])]
BASES = [("BR-1", 5.0, 195.0), ("BR-2", 245.0, 195.0), ("BR-3", 245.0, 5.0)]   # las bases de replanteo

# ------------------------------------------------------------------ JSON del CAD
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def pline(pts, l, closed=True, c=None, g=None):
    e = {"t": "polyline", "p": P(pts), "l": l}
    if closed: e["cl"] = True
    if c: e["c"] = c
    if g: e["g"] = g
    return e
def line(a, b, l, c=None):
    e = {"t": "line", "p": P([a, b]), "l": l}
    if c: e["c"] = c
    return e
def text(x, y, s, h, l=None, rot=0):
    e = {"t": "text", "p": P([(x, y)]), "x": s, "h": h, "l": l or T("Textos", "Text")}
    if rot: e["rot"] = rot
    return e
def circle(x, y, r, l): return {"t": "circle", "p": P([(x, y)]), "r": r, "l": l}
def dim(a, b, through, l=None): return {"t": "dim", "p": P([a, b, through]), "l": l or T("Cotas", "Dimensions")}
def plan(layers, ents, message=""): return {"message": message, "ops": layers + [{"op": "add", "entities": ents}]}
def num(v, d=2):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t

L_SITE, L_TXT, L_SEC, L_NORTH = T("Parcela", "Site"), T("Textos", "Text"), T("Perfiles", "Sections"), T("Norte", "North")
L_SET, L_FLOW, L_DIM = T("Replanteo", "Setting out"), T("Circulación de tierras", "Earth haulage"), T("Cotas", "Dimensions")
LAYERS = [layer(L_SITE, 7), layer(L_TXT, 7), layer(L_NORTH, 7), layer(L_DIM, 140)]

def site(e, title):
    e.append(pline(rect(0, 0, W, H), L_SITE, g=T("Límite de la parcela", "Site boundary")))
    nx, ny = W + 14, H - 22   # el norte
    e.append(pline([(nx, ny), (nx + 4, ny - 2), (nx, ny + 12), (nx - 4, ny - 2)], L_NORTH))
    e.append(text(nx - 2.2, ny + 14, "N", 4.5, L_NORTH))
    e.append(text(0, H + 4, title, 3.6))
    e.append(dim((0, 0), (W, 0), (0, -6), L_DIM))
    e.append(dim((W, 0), (W, H), (W + 6, 0), L_DIM))

def pad_labels(e, levels=True):
    for k, nm, p, lv in PADS:
        cx = (p[0][0] + p[1][0]) / 2
        cy = (p[1][1] + p[2][1]) / 2
        h = 3.2 if k != "C" else 2.0
        lab = nm if k != "C" else T("Balsa", "Pond")
        e.append(text(cx - len(lab) * h * 0.31, cy + 1.5, lab, h))
        if levels: e.append(text(cx - 3.2 * h * 0.62, cy - h - 1.5, "+" + num(lv), h))

def sections(e, which):
    for nm, (a, b) in which:
        e.append(line(a, b, L_SEC))
        e.append(text(a[0] + (1.5 if a[0] < 1 else -2), a[1] + (1.5 if a[1] < 1 else 1.5), nm.split("-")[0], 4.0, L_SEC))
        e.append(text(b[0] - (6 if b[0] >= W - 1 else 2), b[1] + (-6 if b[1] >= H - 1 else 1.5), nm.split("-")[1], 4.0, L_SEC))

# ------------------------------------------------------------------ los planos
def plan_survey():
    e = []
    site(e, T("Levantamiento topográfico: 546 puntos cada 10 m, curvas de nivel cada 0,5 m", "Topographic survey: 546 points every 10 m, contours every 0.5 m"))
    for nm, x, y in BASES:
        e.append(circle(x, y, 1.6, L_SET))
        e.append(text(x + 2.2, y + 1.6, nm, 3.0, L_SET))
    return plan(LAYERS + [layer(L_SET, 1)], e)

def plan_project():
    e = []
    site(e, T(f"Plataformas de proyecto y taludes (desmonte {num(CUT_SLOPE, 0)}:1, terraplén {num(FILL_SLOPE, 1)}:1); en rojo, las curvas del terreno acabado",
              f"Design pads and slopes (cut {num(CUT_SLOPE, 0)}:1, fill {num(FILL_SLOPE, 1)}:1); in red, the finished ground contours"))
    pad_labels(e)
    sections(e, LONG + CROSS)
    return plan(LAYERS + [layer(L_SEC, 5)], e)

def plan_cutfill():
    e = []
    site(e, T("Desmonte y terraplén: profundidad de la excavación (naranjas) y altura del relleno (verdes)",
              "Cut and fill: depth of the excavation (oranges) and height of the fill (greens)"))
    pad_labels(e)
    return plan(LAYERS, e)

def plan_setting_out():
    e = []
    site(e, T("Replanteo de las plataformas: coordenadas de los vértices y bases de replanteo", "Setting out the pads: vertex coordinates and survey control points"))
    pad_labels(e)
    k = 0
    rows = []
    for key, nm, p, lv in PADS:
        e.append(pline(p, L_SET, g=nm))
        for (x, y) in p:
            k += 1
            vid = f"V{k}"
            ox = -9 if x < 100 else 1.5
            e.append(circle(x, y, 0.9, L_SET))
            e.append(text(x + ox, y + 1.4, vid, 2.6, L_SET))
            rows.append((vid, key, x, y, lv))
    for nm, x, y in BASES:
        e.append(circle(x, y, 1.6, L_SET))
        e.append(text(x + 2.2, y + 1.6, nm, 3.0, L_SET))
    # el cuadro de coordenadas, a la derecha de la parcela
    tx0, ty = W + 30, H - 6
    e.append(text(tx0, ty, T("Vértice  Plataforma        X           Y         Cota", "Vertex   Pad               X           Y         Level"), 2.8, L_SET))
    for vid, key, x, y, lv in rows:
        ty -= 5.2
        e.append(text(tx0, ty, f"{vid:<7}  {key:<10}  {num(x):>10}  {num(y):>10}  {num(lv):>8}", 2.8, L_SET))
    ty -= 9
    for nm, x, y in BASES:
        e.append(text(tx0, ty, f"{nm:<7}  {T('base', 'base'):<10}  {num(x):>10}  {num(y):>10}  {num(zt(x, y)):>8}", 2.8, L_SET))
        ty -= 5.2
    return plan(LAYERS + [layer(L_SET, 1)], e)

def arrow(e, a, b, lab, at=None):
    e.append(line(a, b, L_FLOW))
    dx, dy = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dy)
    ux, uy = dx / l, dy / l
    e.append(pline([(b[0] - ux * 6 + uy * 2.5, b[1] - uy * 6 - ux * 2.5), b, (b[0] - ux * 6 - uy * 2.5, b[1] - uy * 6 + ux * 2.5)], L_FLOW, closed=False))
    mx, my = at or ((a[0] + b[0]) / 2 + 2, (a[1] + b[1]) / 2 + 2)
    e.append(text(mx, my, lab, 3.4, L_FLOW))

def plan_flow(earth):
    """La circulación de las tierras: del desmonte de la nave y de la balsa a los terraplenes, y lo que sobra, a vertedero."""
    e = []
    site(e, T("Circulación de tierras: de los desmontes a los terraplenes y el sobrante a vertedero",
              "Earth haulage: from the cuts to the fills and the surplus to the tip"))
    pad_labels(e, levels=False)
    pads = {p["name"]: p for p in earth["pads"]}
    pa, pb, pc = pads[PADS[0][1]], pads[PADS[1][1]], pads[PADS[2][1]]
    a_b = min(pa["cut"] - pa["fill"], pb["fill"] - pb["cut"])     # lo que sobra en A llena B
    c_b = max(0, min(pc["cut"], pb["fill"] - pb["cut"] - a_b))    # y la balsa, lo que falta
    s = earth["summary"]
    arrow(e, (180, 160), (95, 135), T(f"{num(pa['fill'], 0)} m³ dentro de A", f"{num(pa['fill'], 0)} m³ within A"), (100, 160))
    arrow(e, (185, 125), (150, 72), T(f"{num(a_b, 0)} m³ de A a B", f"{num(a_b, 0)} m³ from A to B"), (170, 100))
    arrow(e, (30, 38), (82, 52), T(f"{num(c_b, 0)} m³ de la balsa a B", f"{num(c_b, 0)} m³ from the pond to B"), (14, 60))
    arrow(e, (20, 18), (-30, 18), T(f"{num(s['haul'], 0)} m³ esponjados a vertedero", f"{num(s['haul'], 0)} m³ (swollen) to the tip"), (-70, 8))
    return plan(LAYERS + [layer(L_FLOW, 5)], e)

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.CAP", "labor", "Capataz de movimiento de tierras", "Earthworks foreman", "h", 26.80)
res("MO.TOP", "labor", "Topógrafo con estación total y GNSS", "Surveyor with total station and GNSS", "h", 38.00)
res("MO.PEO", "labor", "Peón especializado", "Skilled labourer", "h", 20.40)
res("MO.OF1", "labor", "Oficial 1ª", "Skilled tradesman", "h", 24.50)
res("EQ.BUL", "equipment", "Bulldozer de cadenas 160 kW", "160 kW crawler dozer", "h", 98.00)
res("EQ.RET", "equipment", "Excavadora hidráulica de cadenas 30 t", "30 t crawler excavator", "h", 86.00)
res("EQ.PAL", "equipment", "Pala cargadora de neumáticos 180 kW", "180 kW wheel loader", "h", 72.00)
res("EQ.DUM", "equipment", "Dúmper articulado 25 t", "25 t articulated dump truck", "h", 78.00)
res("EQ.CAM", "equipment", "Camión basculante 4 ejes, 26 t", "4-axle 26 t tipper truck", "h", 54.00)
res("EQ.MOT", "equipment", "Motoniveladora 140 kW", "140 kW motor grader", "h", 82.00)
res("EQ.CVI", "equipment", "Rodillo vibratorio autopropulsado 18 t", "18 t self-propelled vibratory roller", "h", 64.00)
res("EQ.CIS", "equipment", "Camión cisterna de agua 10 m³", "10 m³ water bowser", "h", 46.00)
res("EQ.HID", "equipment", "Equipo de hidrosiembra sobre camión", "Truck-mounted hydroseeder", "h", 92.00)
res("MT.AGU", "material", "Agua para compactación", "Water for compaction", "m3", 1.20)
res("MT.SEM", "material", "Mezcla de semillas, mulch y estabilizante para hidrosiembra", "Hydroseeding seed, mulch and tackifier mix", "m2", 0.62)
res("MT.CAN", "material", "Canon de vertido de tierras limpias en vertedero autorizado", "Clean soil tipping fee at a licensed tip", "m3", 2.40)
res("MT.PEA", "material", "Lámina de polietileno de alta densidad (PEAD) 1,5 mm", "1.5 mm HDPE geomembrane", "m2", 6.80)
res("MT.GEO", "material", "Geotextil de polipropileno 300 g/m²", "300 g/m² polypropylene geotextile", "m2", 1.45)
res("MT.HM2", "material", "Hormigón HM-20 para cunetas", "C20 plain concrete for ditches", "m3", 82.00)
res("MT.ENS", "material", "Ensayo Proctor modificado y densidades in situ (lote)", "Modified Proctor test and in-situ densities (batch)", "ud", 310.00)
res("MT.SYS", "material", "Seguridad y salud: señalización, balizamiento y protecciones", "Health and safety: signs, fencing and protections", "ud", 6200.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [
    ("01", T("Trabajos previos y replanteo", "Site preparation and setting out")),
    ("02", T("Excavaciones", "Excavation")),
    ("03", T("Terraplenes", "Embankments")),
    ("04", T("Transporte y gestión de tierras", "Haulage and soil management")),
    ("05", T("Explanadas, taludes y drenaje", "Formation, slopes and drainage")),
    ("06", T("Balsa de laminación", "Detention pond")),
    ("07", T("Control de calidad y seguridad", "Quality control and safety")),
]
ITEMS = []
def item(code, ch, es, en, unit, bd, meas):
    ITEMS.append(dict(code=code, ch=ch, name=T(es, en), unit=unit, bd=bd, meas=meas))
P_SURVEY, P_PROJ, P_CF, P_LONG, P_CROSS, P_POND, P_SET, P_FLOW = range(8)
L_PAD = T("PLATAFORMAS", "PLATFORMS")
def me(measure, comment, pad=None, factor=None):
    d = {"plan": P_PROJ, "measure": measure, "comment": comment}
    if pad: d.update({"layer": L_PAD, "bim": PADS["ABC".index(pad)][1]})
    if factor is not None: d["factor"] = factor
    return d
def mn(comment, n=None, length=None, width=None, height=None):
    d = {"comment": comment}
    for k, v in (("n", n), ("length", length), ("width", width), ("height", height)):
        if v is not None: d[k] = v
    return d
nA, nB, nC = (T("plataforma A", "pad A"), T("plataforma B", "pad B"), T("la balsa", "the pond"))
item("01.001", "01", "Replanteo topográfico de plataformas y taludes", "Survey setting out of pads and slopes", "m2", [("MO.TOP", 0.0012), ("MO.PEO", 0.0012)],
     [me("area", T("Superficie de las plataformas (plano 02)", "Pad areas (plan 02)"), p) for p in "ABC"])
item("01.002", "01", "Desbroce y limpieza del terreno, hasta 25 cm, con carga", "Site clearing and grubbing up to 25 cm, with loading", "m2",
     [("MO.PEO", 0.002), ("EQ.BUL", 0.0018), ("EQ.PAL", 0.0008)],
     [me("earth-area", T("Superficie afectada por el movimiento de tierras (plano 02)", "Area affected by the earthworks (plan 02)"))])
item("01.003", "01", "Retirada de la tierra vegetal (30 cm) y acopio para su reutilización", "Topsoil stripping (30 cm) and stockpiling for reuse", "m3",
     [("MO.PEO", 0.004), ("EQ.BUL", 0.008), ("EQ.PAL", 0.006)],
     [me("earth-area", T(f"Superficie afectada × {num(TOPSOIL)} m", f"Affected area × {num(TOPSOIL)} m"), factor=TOPSOIL)])
for i, (pad, es, en) in enumerate([("A", "Excavación en desmonte de la plataforma A, con bulldozer y excavadora", "Bulk excavation of pad A, with dozer and excavator"),
                                   ("B", "Excavación en desmonte de la plataforma B", "Bulk excavation of pad B")]):
    item(f"02.00{i + 1}", "02", es, en, "m3", [("MO.CAP", 0.002), ("EQ.BUL", 0.006), ("EQ.RET", 0.009), ("EQ.DUM", 0.012), ("%MA", 2)],
         [me("cut", T(f"Desmonte de la {('plataforma ' + pad)} y sus taludes (plano 03)", f"Cut of pad {pad} and its slopes (plan 03)"), pad)])
item("02.003", "02", "Excavación de la balsa de laminación con taludes 1:1, con excavadora", "Excavation of the detention pond with 1:1 slopes, by excavator", "m3",
     [("MO.CAP", 0.003), ("EQ.RET", 0.016), ("EQ.DUM", 0.014), ("%MA", 2)],
     [me("cut", T("Desmonte de la balsa (planos 03 y 06)", "Pond cut (plans 03 and 06)"), "C")])
for i, pad in enumerate("AB"):
    item(f"03.00{i + 1}", "03", f"Terraplén de la plataforma {pad} con tierras de la obra, en tongadas de 30 cm compactadas al 98 % PM",
         f"Pad {pad} embankment with site-won soil, in 30 cm layers compacted to 98 % MP", "m3",
         [("MO.CAP", 0.002), ("EQ.DUM", 0.008), ("EQ.MOT", 0.004), ("EQ.CVI", 0.006), ("EQ.CIS", 0.002), ("MT.AGU", 0.08), ("%MA", 2)],
         [me("fill", T(f"Terraplén de la plataforma {pad} y sus taludes (plano 03)", f"Fill of pad {pad} and its slopes (plan 03)"), pad)])
item("04.001", "04", "Carga y transporte a vertedero autorizado de las tierras sobrantes, hasta 10 km", "Loading and haulage of the surplus soil to a licensed tip, up to 10 km", "m3",
     [("EQ.PAL", 0.012), ("EQ.CAM", 0.045)],
     [me("haul", T(f"Desmonte − terraplén, esponjado × {num(SWELL)} (plano 03)", f"Cut − fill, swollen × {num(SWELL)} (plan 03)"))])
item("04.002", "04", "Canon de vertido de tierras limpias", "Clean soil tipping fee", "m3", [("MT.CAN", 1)],
     [me("haul", T("El mismo volumen esponjado", "The same swollen volume"))])
item("05.001", "05", "Refino y compactación de la explanada de las plataformas al 98 % PM", "Trimming and compaction of the pad formation to 98 % MP", "m2",
     [("EQ.MOT", 0.003), ("EQ.CVI", 0.003), ("EQ.CIS", 0.001), ("MT.AGU", 0.01)],
     [me("area", T("Plataforma A (plano 02)", "Pad A (plan 02)"), "A"), me("area", T("Plataforma B (plano 02)", "Pad B (plan 02)"), "B")])
item("05.002", "05", "Refino y perfilado de taludes de desmonte y terraplén", "Trimming of cut and fill slopes", "m2", [("MO.PEO", 0.01), ("EQ.RET", 0.006)],
     [me("earth-area", T("Superficie afectada (plano 02)", "Affected area (plan 02)")),
      me("area", T("Menos las plataformas", "Minus the pads"), "A", -1), me("area", T("Menos las plataformas", "Minus the pads"), "B", -1),
      me("area", T("Menos el fondo de la balsa", "Minus the pond bottom"), "C", -1)])
item("05.003", "05", "Hidrosiembra de taludes con extendido previo de tierra vegetal", "Slope hydroseeding over spread topsoil", "m2", [("EQ.HID", 0.0015), ("MT.SEM", 1), ("MO.PEO", 0.004)],
     [me("earth-area", T("Los mismos taludes (plano 02)", "The same slopes (plan 02)")),
      me("area", T("Menos las plataformas", "Minus the pads"), "A", -1), me("area", T("Menos las plataformas", "Minus the pads"), "B", -1),
      me("area", T("Menos el fondo de la balsa", "Minus the pond bottom"), "C", -1)])
item("05.004", "05", "Cuneta triangular de hormigón HM-20 en pie de talud, 1,0 m de ancho", "C20 concrete V-ditch at the slope toe, 1.0 m wide", "m",
     [("MO.OF1", 0.18), ("MO.PEO", 0.18), ("MT.HM2", 0.09), ("%MA", 2)],
     [me("length", T("Perímetro de la plataforma A (plano 02)", "Perimeter of pad A (plan 02)"), "A"), me("length", T("Perímetro de la plataforma B", "Perimeter of pad B"), "B")])
item("06.001", "06", "Geotextil de protección 300 g/m² en fondo y taludes de la balsa", "300 g/m² protection geotextile on the pond bottom and slopes", "m2",
     [("MO.OF1", 0.012), ("MO.PEO", 0.012), ("MT.GEO", 1.1)],
     [me("area", T("Fondo de la balsa y taludes (× 1,45)", "Pond bottom and slopes (× 1.45)"), "C", 1.45)])
item("06.002", "06", "Impermeabilización de la balsa con lámina de PEAD 1,5 mm soldada", "Pond lining with welded 1.5 mm HDPE geomembrane", "m2",
     [("MO.OF1", 0.02), ("MO.PEO", 0.02), ("MT.PEA", 1.12)],
     [me("area", T("Fondo de la balsa y taludes (× 1,45)", "Pond bottom and slopes (× 1.45)"), "C", 1.45)])
item("07.001", "07", "Control de compactación: Proctor modificado y densidades in situ por lote de 5.000 m²", "Compaction control: modified Proctor and in-situ densities per 5,000 m² batch", "ud",
     [("MT.ENS", 1)], [mn(T("Plataformas A y B en lotes de 5.000 m²", "Pads A and B in 5,000 m² batches"), math.ceil((PAD_AREA["A"] + PAD_AREA["B"]) / 5000))])
item("07.002", "07", "Seguridad y salud durante el movimiento de tierras", "Health and safety during the earthworks", "ud", [("MT.SYS", 1)], [mn(T("Toda la obra", "The whole job"), 1)])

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
B30 = os.path.join(OUT, T("Movimiento de tierras 5 ha.b30", "Earthworks 5 ha.b30"))

SHEETS = [
    T("01 Estado actual: topografía", "01 Existing ground: survey"),
    T("02 Proyecto: plataformas y taludes", "02 Design: pads and slopes"),
    T("03 Desmonte y terraplén", "03 Cut and fill"),
    T("04 Perfiles longitudinales", "04 Long sections"),
    T("05 Perfiles transversales", "05 Cross sections"),
    T("06 Balsa de laminación: perfiles", "06 Detention pond: sections"),
    T("07 Replanteo de las plataformas", "07 Pad setting out"),
    T("08 Circulación de tierras", "08 Earth haulage"),
]
EARTH = {"points": POINTS, "level": None, "swell": SWELL, "cut_slope": CUT_SLOPE, "fill_slope": FILL_SLOPE, "contour_step": 0.5}
PADS_API = [{"name": nm, "points": P(p), "level": lv, "layer": L_PAD} for _, nm, p, lv in PADS]

calls = [call("POST", "/api/v1/projects", {"new": NAME})]
calls.append(call("POST", f"/api/v1/plans/{P_SURVEY}/draw", {"name": SHEETS[0], "json": plan_survey()}))
calls.append(call("PUT", f"/api/v1/plans/{P_SURVEY}/earth", dict(EARTH, show={"zones": False, "contours": True, "points": True, "labels": True})))
calls.append(call("POST", f"/api/v1/plans/{P_PROJ}/draw", {"name": SHEETS[1], "json": plan_project()}))
calls.append(call("PUT", f"/api/v1/plans/{P_PROJ}/earth", dict(EARTH, pads=PADS_API, show={"zones": False, "contours": True, "points": False, "labels": False, "design_contours": True})))
calls.append(call("POST", f"/api/v1/plans/{P_CF}/draw", {"name": SHEETS[2], "json": plan_cutfill()}))
calls.append(call("PUT", f"/api/v1/plans/{P_CF}/earth", dict(EARTH, pads=PADS_API, show={"zones": True, "contours": False, "points": False, "labels": False, "design_contours": True})))
calls.append(call("GET", f"/api/v1/plans/{P_PROJ}/earth", save=os.path.join(D["data"], "earth.json")))
def sec_body(name, lst, vs, text_h, tick, columns=1):
    return {"into": "new", "name": name, "v_scale": vs, "text": text_h, "tick": tick, "columns": columns, "sections": [{"name": n, "path": P(p)} for n, p in lst]}
calls.append(call("POST", f"/api/v1/plans/{P_PROJ}/earth/section", sec_body(SHEETS[3], LONG, 5, 2.0, 10), save=os.path.join(D["data"], "sections-long.json")))
calls.append(call("POST", f"/api/v1/plans/{P_PROJ}/earth/section", sec_body(SHEETS[4], CROSS, 5, 2.2, 10, 2), save=os.path.join(D["data"], "sections-cross.json")))
calls.append(call("POST", f"/api/v1/plans/{P_PROJ}/earth/section", sec_body(SHEETS[5], POND, 2, 1.2, 2), save=os.path.join(D["data"], "sections-pond.json")))
calls.append(call("POST", f"/api/v1/plans/{P_SET}/draw", {"name": SHEETS[6], "json": plan_setting_out()}))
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
calls.append(call("POST", "/api/v1/save", {"path": B30}))
calls.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree-pre.json")))
json.dump({"calls": calls}, open(os.path.join(OUT, "build.json"), "w"), ensure_ascii=False, indent=1)

# segunda parte: con los volúmenes ya calculados, la lámina de la circulación de tierras y la programación
RATES = {   # rendimiento por día de un equipo
    "01.002": ("m2", 9000), "01.003": ("m3", 1400), "02.001": ("m3", 1300), "02.002": ("m3", 1300), "02.003": ("m3", 700),
    "03.001": ("m3", 1100), "03.002": ("m3", 1100), "04.001": ("m3", 1500), "05.001": ("m2", 6000), "05.002": ("m2", 1800),
    "05.003": ("m2", 3500), "05.004": ("m", 120), "06.001": ("m2", 900), "06.002": ("m2", 600),
}
def walk(n, out):
    if n.get("children"):
        for c in n["children"]: walk(c, out)
    else: out[n["code"]] = n
def build2():
    earth = json.load(open(os.path.join(D["data"], "earth.json")))
    tree = json.load(open(os.path.join(D["data"], "tree-pre.json")))
    q = {}
    walk(tree, q)
    def days(code, lo=1):
        if code not in RATES or code not in q: return lo
        return max(lo, math.ceil(q[code].get("quantity", 0) / RATES[code][1]))
    c2 = [call("POST", "/api/v1/projects", {"path": B30})]
    c2.append(call("POST", f"/api/v1/plans/{P_FLOW}/draw", {"name": SHEETS[7], "json": plan_flow(earth)}))
    c2.append(call("PUT", f"/api/v1/plans/{P_FLOW}/earth", dict(EARTH, pads=PADS_API, show={"zones": True, "contours": False, "points": False, "labels": False})))
    c2.append(call("PATCH", "/api/v1/schedule", {"start": "2027-03-01", "week": "1111100", "hours_per_day": 9, "crew": 1}))
    S = {   # duración y vínculos: primero el desbroce, luego desmontar la nave mientras se rellena el patio
        "01.001": (3, []), "01.002": (days("01.002"), [("01.001", "SS", 1)]), "01.003": (days("01.003"), [("01.002", "SS", 2)]),
        "02.001": (days("02.001"), [("01.003", "SS", 3)]), "02.002": (days("02.002"), [("02.001", "SS", 2)]),
        "03.002": (days("03.002"), [("02.001", "SS", 3)]), "03.001": (days("03.001"), [("02.001", "SS", 5)]),
        "02.003": (days("02.003"), [("03.002", "SS", 2)]), "04.001": (days("04.001"), [("02.001", "SS", 6)]), "04.002": (1, [("04.001", "FF", 0)]),
        "05.001": (days("05.001"), [("03.001", "FS", 0), ("03.002", "FS", 0)]), "05.002": (days("05.002"), [("05.001", "SS", 2)]),
        "05.003": (days("05.003"), [("05.002", "FS", 0)]), "05.004": (days("05.004"), [("05.001", "SS", 4)]),
        "06.001": (days("06.001"), [("02.003", "FS", 0)]), "06.002": (days("06.002"), [("06.001", "SS", 1)]),
        "07.001": (1, [("05.001", "FF", 0)]),
    }
    for it in ITEMS:
        if it["code"] not in S: continue
        d, ps = S[it["code"]]
        c2.append(call("PATCH", f"/api/v1/schedule/{it['code']}", {"duration": d, "predecessors": [{"code": p, "type": t, "lag": l} for p, t, l in ps]}))
    c2.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule-pre.json")))
    c2.append(call("POST", "/api/v1/save", {"path": B30}))
    return c2

def build3():
    pre = json.load(open(os.path.join(D["data"], "schedule-pre.json")))
    c3 = [call("POST", "/api/v1/projects", {"path": B30})]
    c3.append(call("PATCH", "/api/v1/schedule/07.002", {"duration": pre["working_days"], "predecessors": [{"code": "01.001", "type": "SS", "lag": 0}]}))
    c3.append(call("POST", "/api/v1/save", {"path": B30}))
    n = len(SHEETS)
    c3.append(call("POST", "/api/v1/export", {"format": "plans-pdf", "plans": list(range(n)), "path": os.path.join(D["planos"], T("Planos", "Plans") + ".pdf")}))
    for i, name in enumerate(SHEETS):
        c3.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": i, "dpi": 120, "number": f"{i + 1:02d}/{n:02d}", "path": os.path.join(D["planos"], "png", f"{i + 1:02d}.png")}))
        c3.append(call("POST", "/api/v1/export", {"format": "dxf", "plan": i, "path": os.path.join(D["planos"], "dxf", name + ".dxf")}))
    pres = T("Presupuesto", "Budget")
    for fmt_, ext in [("pdf", "pdf"), ("report-xlsx", "xlsx"), ("bc3", "bc3"), ("docx", "docx"), ("pptx", "pptx"), ("apu-pdf", "pdf")]:
        nm = pres + (T(" (análisis de precios)", " (unit price analysis)") if fmt_ == "apu-pdf" else T(" (informe)", " (report)") if fmt_ == "report-xlsx" else "")
        c3.append(call("POST", "/api/v1/export", {"format": fmt_, "path": os.path.join(D["pres"], nm + "." + ext)}))
    c3.append(call("POST", "/api/v1/export", {"format": "xlsx", "path": os.path.join(D["pres"], pres + " (BIM30 Excel).xlsx")}))
    c3.append(call("POST", "/api/v1/export", {"format": "schedule-xml", "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xml")}))
    for it in ITEMS:   # el presupuesto enlazado con el terreno: la lámina 03 con la plataforma de la partida resaltada
        if not any("plan" in m for m in it["meas"]): continue
        c3.append(call("GET", f"/api/v1/items/{it['code']}", save=os.path.join(D["data"], "items", it["code"] + ".json")))
        c3.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": P_PROJ, "item": it["code"], "dpi": 80, "number": f"{P_PROJ + 1:02d}/{n:02d}",
                                                  "path": os.path.join(D["data"], "items", f"{it['code']}-{P_PROJ + 1:02d}.png")}))
    c3.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule.json")))
    c3.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree.json")))
    c3.append(call("POST", "/api/v1/render", {"plan": P_CF, "yaw": -118, "pitch": 26, "zoom": 1.6,
                                              "snapshot": os.path.join(D["render"], T("Vista 3D del terreno acabado", "3D view of the finished ground") + ".png")}))
    c3.append(call("GET", "/api/v1/project", save=os.path.join(D["data"], "project.json")))
    c3.append(call("GET", "/api/v1/plans", save=os.path.join(D["data"], "plans.json")))
    c3.append(call("GET", f"/api/v1/plans/{P_PROJ}/earth?points=1", save=os.path.join(D["data"], "earth.json")))
    return c3

meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D, "plans": SHEETS, "script": "movimiento_tierras.py",
        "about": T("Explanación de una parcela de 5 ha (250 × 200 m) para una nave logística, su patio y una balsa de laminación, diseñada para este ejemplo:\nel terreno, las plataformas, el cálculo de volúmenes, el presupuesto y la programación son propios.",
                   "Grading of a 5 ha site (250 × 200 m) for a logistics warehouse, its yard and a detention pond, designed for this example:\nthe terrain, the pads, the volume calculation, the budget and the schedule are our own."),
        "plans_text": T("ocho láminas A3 (topografía, plataformas, desmonte y terraplén, perfiles, replanteo y circulación de tierras): PDF de todas, cada una en PNG y en DXF",
                        "eight A3 sheets (survey, pads, cut and fill, sections, setting out and earth haulage): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria del movimiento de tierras (Word) y los cuadros de puntos, volúmenes y perfiles (Excel)", "the earthworks report (Word) and the tables of points, volumes and sections (Excel)"),
        "built": {"ground": W * H},
        "headline": {"value": "5 ha", "label": T("de parcela explanada (250 × 200 m)", "site graded (250 × 200 m)")},
        "areas": [[T("Parcela", "Site"), W * H]] + [[nm, PAD_AREA[k]] for k, nm, _, _ in PADS]}
json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)

if len(sys.argv) > 3 and sys.argv[3] == "build2":
    json.dump({"calls": build2()}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build2")
elif len(sys.argv) > 3 and sys.argv[3] == "build3":
    json.dump({"calls": build3()}, open(os.path.join(OUT, "build3.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build3")
elif len(sys.argv) <= 3:
    print("ok", len(calls), "llamadas;", OUT)


# ------------------------------------------------------------------ última pasada: la memoria y los cuadros
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"

if len(sys.argv) > 3 and sys.argv[3] == "docs":
    dd = D["data"]
    sch = json.load(open(os.path.join(dd, "schedule.json")))
    tree = json.load(open(os.path.join(dd, "tree.json")))
    prj = json.load(open(os.path.join(dd, "project.json")))
    earth = json.load(open(os.path.join(dd, "earth.json")))
    secs = [(k, json.load(open(os.path.join(dd, f"sections-{k}.json")))) for k in ("long", "cross", "pond")]
    sm = earth["summary"]
    pem = tree["amount"]
    weeks = round(sch["working_days"] / 5)
    zs = [p[3] for p in POINTS]
    md = [f"# {T('Memoria del movimiento de tierras', 'Earthworks report')}", "", f"## {NAME}", "",
          T("Obra de ejemplo de BIM30. Toda la obra (el levantamiento, las plataformas, el cálculo de volúmenes, los perfiles, el presupuesto, la programación y estos documentos) se ha hecho con la propia app, por su API.",
            "BIM30 sample project. The whole project (the survey, the pads, the volume calculation, the sections, the budget, the schedule and these documents) was made with the app itself, through its API."), "",
          f"## 1. {T('Objeto', 'Purpose')}", "",
          T(f"Explanación de una parcela de {num(W, 0)} × {num(H, 0)} m ({num(W * H / 10000, 1)} ha) para implantar una nave logística, su patio de maniobras y aparcamiento y una balsa de laminación de pluviales. "
            "La memoria describe el terreno, las plataformas y sus taludes, justifica los volúmenes de desmonte y terraplén, el balance de tierras y resume el presupuesto y el plazo.",
            f"Grading of a {num(W, 0)} × {num(H, 0)} m site ({num(W * H / 10000, 1)} ha) for a logistics warehouse, its yard and parking and a stormwater detention pond. "
            "This report describes the ground, the pads and their slopes, justifies the cut and fill volumes and the earth balance, and summarises the budget and the schedule."), "",
          f"## 2. {T('El terreno', 'The ground')}", "",
          T(f"Levantamiento topográfico de {len(POINTS)} puntos en una malla de {num(STEP, 0)} m, triangulado por la app (Delaunay, {sm['triangles']} triángulos). "
            f"El terreno sube del suroeste (cota {num(min(zs))}) al noreste, donde hay un cerro (cota {num(max(zs))}); al noroeste, una loma, y al sur, una vaguada que recoge las aguas.",
            f"Topographic survey of {len(POINTS)} points on a {num(STEP, 0)} m grid, triangulated by the app (Delaunay, {sm['triangles']} triangles). "
            f"The ground rises from the south-west (level {num(min(zs))}) to the north-east, where there is a hill (level {num(max(zs))}); to the north-west, a ridge, and to the south, a swale that collects the water."), "",
          f"## 3. {T('Plataformas y taludes', 'Pads and slopes')}", "",
          f"| {T('Plataforma', 'Pad')} | {T('Cota', 'Level')} | {T('Superficie', 'Area')} | {T('Desmonte', 'Cut')} | {T('Terraplén', 'Fill')} |", "|---|---:|---:|---:|---:|"]
    for p in earth["pads"]:
        md.append(f"| {p['name']} | {num(p['level'])} | {num(p['area'], 0)} m² | {num(p.get('cut', 0), 0)} m³ | {num(p.get('fill', 0), 0)} m³ |")
    md += [f"| **{T('Total (con los taludes)', 'Total (with the slopes)')}** | | | **{num(sm['cut'], 0)} m³** | **{num(sm['fill'], 0)} m³** |", "",
           T(f"Taludes de {num(CUT_SLOPE, 0)}:1 en desmonte y de {num(FILL_SLOPE, 1)}:1 en terraplén (horizontal por vertical), hasta cortar el terreno. "
             "Cada volumen es el de su plataforma con sus taludes: la app los integra en una malla de " + num(sm["cell"], 2) + " m, cortando cada triángulo por la línea donde el proyecto corta al terreno.",
             f"Slopes of {num(CUT_SLOPE, 0)}:1 in cut and {num(FILL_SLOPE, 1)}:1 in fill (horizontal to vertical), down or up to the ground. "
             "Each volume is that of its pad with its slopes: the app integrates them on a " + num(sm["cell"], 2) + " m grid, splitting each triangle along the line where the design meets the ground."), "",
           f"## 4. {T('Balance de tierras', 'Earth balance')}", "",
           f"| {T('Concepto', 'Item')} | {T('Volumen', 'Volume')} |", "|---|---:|",
           f"| {T('Desmonte (en banco)', 'Cut (in situ)')} | {num(sm['cut'], 0)} m³ |",
           f"| {T('Terraplén (compactado)', 'Fill (compacted)')} | {num(sm['fill'], 0)} m³ |",
           f"| {T('Sobrante en banco', 'Surplus in situ')} | {num(sm['cut'] - sm['fill'], 0)} m³ |",
           f"| {T('Sobrante esponjado (×', 'Swollen surplus (×')} {num(SWELL)}) {T('a vertedero', 'to the tip')} | {num(sm['haul'], 0)} m³ |",
           f"| {T('Superficie afectada (desbroce)', 'Affected area (clearing)')} | {num(sm['area'], 0)} m² |",
           f"| {T('Tierra vegetal retirada', 'Topsoil stripped')} ({num(TOPSOIL)} m) | {num(sm['area'] * TOPSOIL, 0)} m³ |", "",
           T("El desmonte de la nave (el cerro) y de la balsa se lleva a los terraplenes del patio y del extremo oeste de la nave (lámina 08); lo que sobra va a un vertedero autorizado. "
             "La tierra vegetal se acopia para extenderla en los taludes antes de la hidrosiembra.",
             "The cut of the warehouse pad (the hill) and of the pond goes to the fills of the yard and of the west end of the warehouse pad (sheet 08); the surplus goes to a licensed tip. "
             "The topsoil is stockpiled to spread it on the slopes before hydroseeding."), "",
           f"## 5. {T('Perfiles', 'Sections')}", "",
           f"| {T('Perfil', 'Section')} | {T('Longitud', 'Length')} | {T('Área de desmonte', 'Cut area')} | {T('Área de terraplén', 'Fill area')} | {T('Cota mín.', 'Min. level')} | {T('Cota máx.', 'Max. level')} |",
           "|---|---:|---:|---:|---:|---:|"]
    for _, s in secs:
        for x in s["sections"]:
            md.append(f"| {x['name']} | {num(x['length'], 1)} m | {num(x['cut_area'], 1)} m² | {num(x['fill_area'], 1)} m² | {num(x['z_min'])} | {num(x['z_max'])} |")
    md += ["", T("Los perfiles (láminas 04 a 06) los dibuja la app desde el terreno triangulado y las plataformas, con la guitarra de distancias, cotas y diferencias.",
                 "The sections (sheets 04 to 06) are drawn by the app from the triangulated ground and the pads, with the table of distances, levels and differences."), "",
           f"## 6. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Presupuesto de ejecución material', 'Construction cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Presupuesto de contrata (con gastos generales y beneficio)', 'Contract price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T(f"Repercusión: {money(pem / (W * H))} por m² de parcela y {money(pem / sm['cut'])} por m³ de desmonte. Precios orientativos. "
             "Las mediciones de las partidas salen del terreno: si cambia una plataforma, se ponen al día solas.",
             f"Cost per site m²: {money(pem / (W * H))}, and {money(pem / sm['cut'])} per m³ of cut. Indicative prices. "
             "The item quantities come from the terrain: if a pad changes, they update by themselves."), "",
           f"## 7. {T('Plazo de ejecución', 'Construction schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables (unas {weeks} semanas). Cada duración sale del volumen medido y del rendimiento de un equipo; "
             "el patio se rellena con lo que se desmonta en la nave, y la balsa se impermeabiliza al terminar su excavación.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days (about {weeks} weeks). Each duration comes from the measured volume and the output of one crew; "
             "the yard is filled with what is cut on the warehouse pad, and the pond is lined once it is dug."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 8. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D['planos'])}: {T('ocho láminas A3 en PDF, PNG y DXF', 'eight A3 sheets as PDF, PNG and DXF')}.",
           f"- {os.path.basename(D['render'])}: {T('el terreno acabado en 3D', 'the finished ground in 3D')}.",
           f"- {os.path.basename(D['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D['docs'])}: {T('esta memoria y los cuadros de puntos, volúmenes y perfiles', 'this report and the tables of points, volumes and sections')}.",
           f"- {os.path.basename(B30)}: {T('la obra entera, que se abre con BIM30', 'the whole project, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md),
                                               "path": os.path.join(D["docs"], T("Memoria del movimiento de tierras", "Earthworks report") + ".docx")})]
    rows = [[p[0], p[1], p[2], p[3]] for p in POINTS]
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T(f"Levantamiento topográfico: {len(POINTS)} puntos (coordenadas y cotas en m)", f"Topographic survey: {len(POINTS)} points (coordinates and levels in m)"),
                                                   "sheet": T("Puntos", "Points"), "columns": [T("Punto", "Point"), "X", "Y", T("Cota", "Level")], "rows": rows,
                                                   "path": os.path.join(D["docs"], T("Puntos del terreno", "Survey points") + ".xlsx")}))
    vrows = [[p["name"], p["level"], round(p["area"], 2), round(p.get("cut", 0), 2), round(p.get("fill", 0), 2), round(p.get("cut_area", 0), 2), round(p.get("fill_area", 0), 2)] for p in earth["pads"]]
    vrows.append([T("Total", "Total"), "", "", round(sm["cut"], 2), round(sm["fill"], 2), round(sm["cut_area"], 2), round(sm["fill_area"], 2)])
    for _, s in secs:
        for x in s["sections"]:
            vrows.append([T("Perfil ", "Section ") + x["name"], "", round(x["length"], 2), round(x["cut_area"], 2), round(x["fill_area"], 2), x["z_min"], x["z_max"]])
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T("Volúmenes por plataforma (m³ y m²) y áreas de cada perfil (m²)", "Volumes per pad (m³ and m²) and areas of each section (m²)"),
                                                   "sheet": T("Volúmenes", "Volumes"),
                                                   "columns": [T("Plataforma o perfil", "Pad or section"), T("Cota", "Level"), T("Superficie o longitud", "Area or length"), T("Desmonte", "Cut"),
                                                               T("Terraplén", "Fill"), T("Área en desmonte / cota mín.", "Cut area / min. level"), T("Área en terraplén / cota máx.", "Fill area / max. level")],
                                                   "rows": vrows, "path": os.path.join(D["docs"], T("Volúmenes y perfiles", "Volumes and sections") + ".xlsx")}))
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
    meta["earthworks"] = {"summary": {k: sm[k] for k in ("cut", "fill", "balance", "haul", "borrow", "area", "cut_area", "fill_area", "triangles", "cell")},
                          "points": len(POINTS), "swell": SWELL, "cut_slope": CUT_SLOPE, "fill_slope": FILL_SLOPE, "topsoil": TOPSOIL,
                          "pads": [{k: p.get(k, 0) for k in ("name", "level", "area", "cut", "fill")} for p in earth["pads"]],
                          "sections": [x for _, s in secs for x in s["sections"]], "sheets": [2, 3, 4, 5]}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
