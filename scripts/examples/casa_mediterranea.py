#!/usr/bin/env python3
"""Obra de ejemplo 1: casa mediterránea de dos plantas (unos 122 m², 3 dormitorios, 3 baños).

Redibujada a partir de la planta comercial de un modelo de casa publicado en internet: la
distribución es la misma, las medidas son aproximadas y los planos son propios.

Escribe los guiones de la API de BIM30 (DMS_BUDGET_SCRIPT) que construyen la obra entera con
la propia app: 10 planos (láminas), el modelo 3D, el presupuesto medido desde los planos, la
programación, la memoria en Word, los cuadros en Excel y las exportaciones.

    python3 scripts/examples/casa_mediterranea.py <carpeta de salida> <idioma es|en>

Deja en la carpeta: build.json (la obra y las exportaciones), docs.json (después: la memoria
y los cuadros, con los datos de la programación) y render.json (el render con IA, aparte: cuesta).
"""
import json, math, os, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "casa-mediterranea"
NAME = T("Casa mediterránea de dos plantas", "Two-storey Mediterranean house")

# ------------------------------------------------------------------ la geometría (metros)
H0, SLAB, H1 = 2.45, 0.20, 2.40          # alturas: planta baja, forjado, planta alta
Z1 = H0 + SLAB                           # cota de la planta alta
EXT, INT = 0.20, 0.10                    # espesores: fachada y tabique

# Planta baja: el contorno (eje del muro de fachada), de abajo a la izquierda y en el sentido del reloj… al revés.
G = [(0, 0), (2.8, 0), (2.8, 1.9), (5.9, 1.9), (5.9, 1.0), (11.7, 1.0), (11.7, 5.3), (10.2, 5.3),
     (10.2, 8.55), (7.2, 8.55), (7.2, 10.2), (3.45, 10.2), (3.45, 8.1), (0, 8.1)]
# Planta alta
U = [(0, 1.9), (3.0, 1.9), (3.0, 1.2), (5.9, 1.2), (5.9, 2.9), (7.15, 2.9), (7.15, 7.9), (0, 7.9)]

def seglens(pts, closed=True):
    n = len(pts); out = []
    for i in range(n if closed else n - 1):
        a, b = pts[i], pts[(i + 1) % n]
        out.append(math.hypot(b[0] - a[0], b[1] - a[1]))
    return out

def at_of(pts, seg, off):
    """La distancia sobre el eje (desde el primer punto) del centro de un hueco: tramo y desplazamiento."""
    return round(sum(seglens(pts)[:seg]) + off, 3)

def door(pts, seg, off, w, h=2.1, op="simple", side=1, hinge_end=False):
    d = {"k": "door", "op": op, "at": at_of(pts, seg, off), "w": w, "h": h}
    if side < 0: d["sd"] = -1
    if hinge_end: d["hg"] = "e"
    return d

def window(pts, seg, off, w, h=1.2, sill=0.9, op="double"):
    return {"k": "window", "op": op, "at": at_of(pts, seg, off), "w": w, "h": h, "sill": sill}

# Huecos de la fachada de la planta baja (tramo, desplazamiento desde su inicio)
G_OPS = [
    door(G, 2, 0.95, 0.9, 2.1, side=-1),                 # entrada, bajo el porche
    window(G, 2, 2.35, 0.9),                             # junto a la entrada
    window(G, 4, 1.4, 1.2, 1.0, 1.1),                    # cocina
    door(G, 4, 4.2, 0.8, 2.1, side=-1),                  # a la galería de servicio
    window(G, 7, 1.6, 1.2),                              # comedor, a oriente
    window(G, 8, 1.6, 1.6),                              # comedor, al jardín
    door(G, 10, 1.8, 2.4, 2.1, op="sliding"),            # estar: corredera al jardín
    window(G, 12, 1.75, 1.5),                            # dormitorio principal
    window(G, 13, 7.2, 0.6, 0.6, 1.5, op="single"),      # baño principal
]
U_OPS = [
    window(U, 0, 1.45, 1.4),                             # dormitorio 3
    window(U, 2, 1.6, 0.6, 0.6, 1.5, op="single"),       # baño
    window(U, 5, 1.0, 0.8, 1.0, 1.0, op="single"),       # escalera
    window(U, 5, 3.4, 1.0),                              # sala de estar, a oriente
    door(U, 6, 1.9, 1.6, 2.1, op="sliding"),             # sala de estar: a la terraza
    window(U, 6, 5.7, 1.4),                              # dormitorio 2
]

# Tabiques: (puntos, huecos [desplazamiento, ancho])
G_PART = [
    ([(3.45, 1.9), (3.45, 8.1)], [(2.6, 0.8)]),          # dormitorio / vestíbulo
    ([(0, 3.9), (3.45, 3.9)], [(1.9, 0.7)]),              # vestidor / dormitorio
    ([(0, 1.9), (2.8, 1.9)], [(1.4, 0.7)]),               # baño / vestidor
    ([(4.8, 5.2), (7.2, 5.2)], []),                       # escalera y aseo
    ([(7.2, 5.2), (7.2, 2.9)], []),
    ([(4.8, 4.3), (7.2, 4.3)], []),
    ([(4.8, 5.2), (4.8, 4.3)], [(0.45, 0.7)]),            # puerta del aseo
]
U_PART = [
    ([(3.0, 1.9), (3.0, 7.9)], [(2.7, 0.75), (3.9, 0.75)]),   # dormitorios / pasillo
    ([(0, 5.2), (3.0, 5.2)], []),
    ([(3.0, 2.9), (5.9, 2.9)], [(1.6, 0.7)]),                 # baño
]

def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
def area(p):
    return abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))) / 2
def centroid(p):
    xs = [q[0] for q in p]; ys = [q[1] for q in p]
    return ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2)

# Recintos: nombre, polígono, ¿húmedo?
G_ROOMS = [
    (T("Dormitorio principal", "Main bedroom"), rect(0, 3.9, 3.45, 8.1), False),
    (T("Vestidor", "Walk-in closet"), rect(0, 1.9, 3.45, 3.9), False),
    (T("Baño principal", "Main bathroom"), rect(0, 0, 2.8, 1.9), True),
    (T("Estar", "Living room"), rect(3.45, 5.2, 7.2, 10.2), False),
    (T("Comedor", "Dining room"), rect(7.2, 5.3, 10.2, 8.55), False),
    (T("Cocina", "Kitchen"), [(5.9, 1.0), (11.7, 1.0), (11.7, 5.3), (7.2, 5.3), (7.2, 2.9), (5.9, 2.9)], False),
    (T("Vestíbulo", "Hall"), [(3.45, 1.9), (5.9, 1.9), (5.9, 2.9), (4.8, 2.9), (4.8, 5.2), (3.45, 5.2)], False),
    (T("Escalera", "Stairs"), rect(4.8, 2.9, 7.2, 4.3), False),
    (T("Aseo", "Powder room"), rect(4.8, 4.3, 7.2, 5.2), True),
]
U_ROOMS = [
    (T("Dormitorio 2", "Bedroom 2"), rect(0, 5.2, 3.0, 7.9), False),
    (T("Dormitorio 3", "Bedroom 3"), rect(0, 1.9, 3.0, 5.2), False),
    (T("Baño", "Bathroom"), rect(3.0, 1.2, 5.9, 2.9), True),
    (T("Pasillo", "Landing"), rect(3.0, 2.9, 4.9, 5.0), False),
    (T("Escalera", "Stairs"), rect(4.9, 2.9, 7.15, 5.0), False),
    (T("Sala de estar", "Family room"), rect(3.0, 5.0, 7.15, 7.9), False),
]
PORCH = rect(2.8, 0, 5.9, 1.9)
TERRACE = rect(3.45, 7.9, 7.2, 10.2)
YARD = [(8.55, 1.0), (8.55, -3.3), (11.7, -3.3), (11.7, 1.0)]   # galería de servicio (muro de cierre)

# ------------------------------------------------------------------ JSON del CAD
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def wall(pts, th, h, ops=(), z=0, closed=False, layer_="Muros", mat=None, g=None):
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
def arc(x, y, r, a0, a1, l): return {"t": "arc", "p": P([(x, y)]), "r": r, "a0": a0, "a1": a1, "l": l}
def dim(a, b, through, l="Cotas"): return {"t": "dim", "p": P([a, b, through]), "l": l}
def plan(layers, ents, message=""):
    return {"message": message, "ops": layers + [{"op": "add", "entities": ents}]}

def partitions(parts, z=0, h=H0, l="Tabiques", mat=None):
    out = []
    for pts, holes in parts:
        ops = [door(pts, 0, off, w, 2.03) for off, w in holes]
        out.append(wall(pts, INT, h, ops, z=z, layer_=l, mat=mat))
    return out

def room_labels(rooms, sub=True, h=0.2):
    out = []
    for name, poly, wet in rooms:
        cx, cy = centroid(poly)
        out.append(pline(poly, "Recintos baños" if wet else "Recintos"))
        out.append(text(cx - len(name) * h * 0.27, cy + 0.05, name, h, "Textos"))
        if sub: out.append(text(cx - 0.45, cy - h * 1.4, f"{area(poly):.2f} m²".replace(".", "," if ES else "."), h * 0.8, "Textos"))
    return out

def furniture_ground():
    f = "Mobiliario"
    o = [pline(rect(0.25, 5.3, 2.25, 6.9), f), pline(rect(0.25, 6.9, 0.55, 5.3), f),        # cama 160
         pline(rect(0.2, 4.1, 0.65, 4.6), f), pline(rect(0.2, 7.2, 0.65, 7.7), f),          # mesillas
         pline(rect(0.1, 2.0, 0.7, 3.8), f), pline(rect(1.2, 3.25, 2.9, 3.8), f),           # armarios del vestidor
         pline(rect(3.7, 8.6, 4.5, 10.0), f), pline(rect(5.0, 8.9, 6.0, 9.5), f),           # sofá y mesa baja
         pline(rect(6.2, 9.2, 6.9, 9.9), f), pline(rect(6.2, 8.2, 6.9, 8.9), f),            # butacas
         pline(rect(7.9, 6.3, 9.5, 7.3), f),                                                # mesa del comedor
         pline(rect(6.0, 1.1, 9.4, 1.7), f), pline(rect(11.1, 1.1, 11.6, 5.2), f),          # encimeras
         pline(rect(8.2, 2.9, 9.4, 3.8), f),                                                # isla
         circle(0.55, 0.4, 0.22, f), pline(rect(0.25, 0.1, 0.85, 0.25), f),                 # inodoro
         pline(rect(1.0, 0.1, 1.8, 0.55), f), pline(rect(1.9, 0.1, 2.7, 1.0), f),           # lavabo y ducha
         circle(5.3, 4.85, 0.2, f), pline(rect(6.4, 4.4, 7.1, 4.8), f)]                     # aseo
    return o

def furniture_upper():
    f = "Mobiliario"
    return [pline(rect(0.2, 6.9, 2.0, 7.8), f), pline(rect(0.2, 5.4, 2.0, 6.3), f),            # camas dormitorio 2
            pline(rect(0.2, 4.2, 2.0, 5.1), f), pline(rect(0.2, 2.0, 2.0, 2.9), f),            # camas dormitorio 3
            pline(rect(2.4, 5.3, 2.95, 6.6), f), pline(rect(2.4, 3.6, 2.95, 4.9), f),          # armarios
            pline(rect(3.5, 5.3, 4.3, 7.1), f), pline(rect(5.4, 6.0, 6.6, 7.0), f),            # sofá y mesa
            pline(rect(3.2, 1.3, 3.9, 2.0), f), circle(5.4, 1.5, 0.2, f), pline(rect(4.2, 1.3, 5.0, 1.75), f)]

def stairs(x0, y0, x1, y1, up_text, l="Escalera"):
    """Escalera en U: dos tramos a lo largo de x y una meseta al fondo."""
    o = [pline(rect(x0, y0, x1, y1), l, closed=True)]
    ym = (y0 + y1) / 2
    o.append(line((x0, ym), (x1 - 0.7, ym), l))
    n = 8
    for i in range(1, n + 1):
        x = x0 + (x1 - 0.7 - x0) * i / (n + 1)
        o.append(line((x, y0), (x, ym), l))
        o.append(line((x, ym), (x, y1), l))
    o.append(line((x1 - 0.7, y0), (x1 - 0.7, y1), l))
    o.append(text(x0 + 0.15, y0 + 0.12, up_text, 0.14, l))
    return o

LAYERS_ARCH = [layer("Muros", 7), layer("Tabiques", 8), layer("Recintos", 3), layer("Recintos baños", 4),
               layer("Mobiliario", 9), layer("Escalera", 6), layer("Cotas", 5), layer("Textos", 7), layer("Exterior", 8), layer("Galería", 8)]

def plan_ground():
    e = [wall(G, EXT, H0, G_OPS, closed=True, g=T("Fachada planta baja", "Ground floor facade"))]
    e += partitions(G_PART)
    e += room_labels(G_ROOMS)
    e += furniture_ground()
    e += stairs(4.8, 2.9, 7.2, 4.3, T("SUBE", "UP"))
    e.append(pline(PORCH, "Exterior"))
    e.append(text(3.75, 0.75, T("Porche", "Porch"), 0.2))
    e.append(text(3.7, 0.45, f"{area(PORCH):.2f} m²".replace(".", "," if ES else "."), 0.16))
    e.append(wall(YARD, 0.15, 1.8, [], layer_="Galería"))
    e.append(text(9.3, -1.3, T("Galería de servicio", "Service yard"), 0.2))
    # cotas
    for a, b in [(0, 3.45), (3.45, 7.2), (7.2, 10.2), (10.2, 11.7)]:
        e.append(dim((a, 10.2), (b, 10.2), (a, 11.0)))
    e.append(dim((0, 10.2), (11.7, 10.2), (0, 11.7)))
    for a, b in [(0, 1.9), (1.9, 3.9), (3.9, 8.1)]:
        e.append(dim((0, a), (0, b), (-0.9, a)))
    e.append(dim((0, 0), (0, 10.2), (-1.6, 0)))
    e.append(dim((11.7, 1.0), (11.7, 5.3), (12.5, 1.0)))
    e.append(dim((11.7, -3.3), (11.7, 1.0), (12.5, -3.3)))
    e.append(text(4.9, -0.6, "A", 0.3)); e.append(text(4.9, 11.3, "A", 0.3))
    e.append(line((5.2, -0.4), (5.2, 11.2), "Cotas", c=1))
    return plan(LAYERS_ARCH, e, T("Planta baja", "Ground floor"))

def plan_upper():
    e = [wall(U, EXT, H1, U_OPS, closed=True, g=T("Fachada planta alta", "Upper floor facade"))]
    e += partitions(U_PART, h=H1)
    e += room_labels(U_ROOMS)
    e += furniture_upper()
    e += stairs(4.9, 2.9, 7.15, 5.0, T("BAJA", "DOWN"))
    e.append(pline(TERRACE, "Exterior"))
    e.append(text(4.6, 9.2, T("Terraza", "Terrace"), 0.2))
    e.append(text(4.6, 8.9, f"{area(TERRACE):.2f} m²".replace(".", "," if ES else "."), 0.16))
    e.append(pline([(3.45, 7.9), (3.45, 10.2), (7.2, 10.2), (7.2, 7.9)], "Barandilla", closed=False))
    # la planta baja, en trazo fino debajo
    e.append(pline(G, "Planta inferior"))
    for a, b in [(0, 3.0), (3.0, 7.15)]:
        e.append(dim((a, 7.9), (b, 7.9), (a, 10.9)))
    e.append(dim((0, 7.9), (7.15, 7.9), (0, 11.6)))
    for a, b in [(1.9, 5.2), (5.2, 7.9)]:
        e.append(dim((0, a), (0, b), (-0.9, a)))
    e.append(dim((0, 1.9), (0, 7.9), (-1.6, 1.9)))
    e.append(dim((3.0, 1.2), (5.9, 1.2), (3.0, 0.3)))
    return plan(LAYERS_ARCH + [layer("Barandilla", 4), layer("Planta inferior", 9)], e, T("Planta alta", "Upper floor"))

# ------------------------------------------------------------------ cubiertas (a cuatro aguas, teja)
EAVE = 0.45
PITCH = 0.45                                    # la pendiente de los tejados: 45 % (unos 24°)
PITCH_DEG = round(math.degrees(math.atan(PITCH)), 2)
def hip(x0, y0, x1, y1, z, pitch=PITCH):
    """Una cubierta a cuatro aguas sobre un rectángulo: su contorno, la cumbrera y los limatesas (en planta), y la cumbrera en altura."""
    w, d = x1 - x0, y1 - y0
    h = min(w, d) / 2
    rise = h * pitch
    if w >= d:
        r0, r1 = (x0 + h, (y0 + y1) / 2), (x1 - h, (y0 + y1) / 2)
    else:
        r0, r1 = ((x0 + x1) / 2, y0 + h), ((x0 + x1) / 2, y1 - h)
    return {"box": (x0, y0, x1, y1), "ridge": (r0, r1), "z": z, "top": z + rise, "pitch": pitch}
ROOFS = [
    hip(-EAVE, 1.9 - EAVE, 7.15 + EAVE, 7.9 + EAVE, Z1 + H1 + 0.15),            # sobre la planta alta
    hip(7.15, 1.0 - EAVE, 11.7 + EAVE, 5.3 + EAVE, H0 + 0.25),                 # cocina
    hip(7.2, 5.3 + EAVE, 10.2 + EAVE, 8.55 + EAVE, H0 + 0.25),                 # comedor
    hip(-EAVE, -EAVE, 2.8 + EAVE, 1.9, H0 + 0.25),                             # baño principal
]
def roof_lines(r):
    x0, y0, x1, y1 = r["box"]; a, b = r["ridge"]
    return [[(x0, y0), a], [(x0, y1), a], [(x1, y0), b], [(x1, y1), b], [a, b]]
def roof_area(r):
    x0, y0, x1, y1 = r["box"]
    return (x1 - x0) * (y1 - y0) * math.sqrt(1 + r["pitch"] ** 2)

def plan_roof():
    e = []
    for r in ROOFS:
        x0, y0, x1, y1 = r["box"]
        e.append(pline(rect(x0, y0, x1, y1), "Cubierta", pt=PITCH_DEG))   # con pendiente: su área se mide en verdadera magnitud
        for a, b in roof_lines(r): e.append(line(a, b, "Limatesas"))
        e.append(pline([(x0 + 0.1, y0 + 0.1), (x1 - 0.1, y0 + 0.1), (x1 - 0.1, y1 - 0.1), (x0 + 0.1, y1 - 0.1)], "Canalones"))
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        e.append(text(cx - 0.6, y0 + 0.35, T(f"Teja cerámica · {round(PITCH * 100)} %", f"Clay tile · {round(PITCH * 100)} %"), 0.16))
    # la terraza sobre el estar (transitable) y el contorno de la planta baja
    e.append(pline(TERRACE, "Terraza"))
    e.append(text(4.4, 9.0, T("Terraza transitable", "Walkable terrace"), 0.2))
    e.append(pline(G, "Planta inferior"))
    e.append(dim((-EAVE, 1.9 - EAVE), (7.15 + EAVE, 1.9 - EAVE), (-EAVE, -1.6)))
    e.append(dim((-EAVE, 1.9 - EAVE), (-EAVE, 7.9 + EAVE), (-1.6, 1.9 - EAVE)))
    return plan([layer("Cubierta", 1), layer("Limatesas", 1), layer("Canalones", 5), layer("Terraza", 3),
                 layer("Planta inferior", 9), layer("Cotas", 5), layer("Textos", 7)], e, T("Planta de cubierta", "Roof plan"))

# ------------------------------------------------------------------ alzados y sección (por proyección)
def clip_seg(a, b, polys):
    """Lo que se ve de un segmento: sin los trozos dentro de los polígonos convexos que tiene delante."""
    cut = []
    dx, dy = b[0] - a[0], b[1] - a[1]
    for poly in polys:
        t0, t1 = 0.0, 1.0
        n = len(poly)
        # sentido del polígono
        s = sum(poly[i][0] * poly[(i + 1) % n][1] - poly[(i + 1) % n][0] * poly[i][1] for i in range(n))
        ok = True
        for i in range(n):
            p, q = poly[i], poly[(i + 1) % n]
            ex, ey = q[0] - p[0], q[1] - p[1]
            nx, ny = (ey, -ex) if s > 0 else (-ey, ex)          # normal hacia fuera
            num = nx * (a[0] - p[0]) + ny * (a[1] - p[1])
            den = nx * dx + ny * dy
            if abs(den) < 1e-12:
                if num > -1e-9: ok = False; break
                continue
            t = -num / den
            if den < 0: t0 = max(t0, t)
            else: t1 = min(t1, t)
        if ok and t1 - t0 > 1e-6: cut.append((t0, t1))
    cut.sort(); keep = []; cur = 0.0
    for c0, c1 in cut:
        if c0 > cur + 1e-6: keep.append((cur, c0))
        cur = max(cur, c1)
    if cur < 1 - 1e-6: keep.append((cur, 1.0))
    return [((a[0] + dx * u0, a[1] + dy * u0), (a[0] + dx * u1, a[1] + dy * u1)) for u0, u1 in keep]

def faces(view):
    """Las caras que se ven desde un lado: (u0, u1, z0, z1, profundidad, huecos[(u0,u1,z0,z1,puerta)])."""
    out = []
    def walls(pts, ops, z, h):
        n = len(pts); start = 0
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]
            L = math.hypot(b[0] - a[0], b[1] - a[1])
            dx, dy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
            nx, ny = dy, -dx                      # el contorno va al revés del reloj: la normal hacia fuera es (dy, -dx)
            want = {"S": (0, -1), "N": (0, 1), "E": (1, 0), "W": (-1, 0)}[view]
            if abs(nx - want[0]) < 1e-6 and abs(ny - want[1]) < 1e-6:
                proj = (lambda p: p[0]) if view in "SN" else (lambda p: p[1])
                depth = (a[1] if view == "S" else -a[1]) if view in "SN" else (-a[0] if view == "E" else a[0])
                u0, u1 = sorted((proj(a), proj(b)))
                hs = []
                for o in ops:
                    if start - 1e-9 <= o["at"] <= start + L + 1e-9:
                        c = proj((a[0] + dx * (o["at"] - start), a[1] + dy * (o["at"] - start)))
                        sill = o.get("sill", 0) if o["k"] == "window" else 0
                        hs.append((c - o["w"] / 2, c + o["w"] / 2, z + sill, z + sill + o["h"], o["k"] == "door", o.get("op")))
                if view in "NW":                     # mirando desde detrás: al revés
                    u0, u1 = -u1, -u0
                    hs = [(-h_[1], -h_[0]) + h_[2:] for h_ in hs]
                out.append((u0, u1, z, z + h, depth, hs))
            start += L
    walls(G, G_OPS, 0, Z1)      # el canto del forjado, en la fachada de abajo
    walls(U, U_OPS, Z1, H1)
    return out

def roof_profile(r, view):
    x0, y0, x1, y1 = r["box"]; a, b = r["ridge"]
    if view in "SN":
        lo, hi = (x0, x1); r0, r1 = sorted((a[0], b[0]))
        depth = (y0 if view == "S" else -y1)
    else:
        lo, hi = (y0, y1); r0, r1 = sorted((a[1], b[1]))
        depth = (-x1 if view == "E" else x0)
    if view in "NW": lo, hi, r0, r1 = -hi, -lo, -r1, -r0
    return [(lo, r["z"]), (hi, r["z"]), (r1, r["top"]), (r0, r["top"])], depth

def elevation(view, dx=0.0, title=""):
    ents = []
    fs = faces(view)
    roofs = [roof_profile(r, view) for r in ROOFS]
    items = [("f", f[4], f) for f in fs] + [("r", d, p) for p, d in roofs]
    for kind, depth, it in items:
        nearer = []
        for k2, d2, it2 in items:
            if it2 is it or d2 >= depth - 1e-6: continue
            if k2 == "f": nearer.append([(it2[0], it2[2]), (it2[1], it2[2]), (it2[1], it2[3]), (it2[0], it2[3])])
            else: nearer.append(it2)
        if kind == "f":
            u0, u1, z0, z1, _, hs = it
            segs = [((u0, z0), (u1, z0)), ((u1, z0), (u1, z1)), ((u1, z1), (u0, z1)), ((u0, z1), (u0, z0))]
            for h in hs:
                a0, a1, b0, b1 = h[0], h[1], h[2], h[3]
                segs += [((a0, b0), (a1, b0)), ((a1, b0), (a1, b1)), ((a1, b1), (a0, b1)), ((a0, b1), (a0, b0))]
                if h[4]:
                    if h[5] == "sliding": segs.append((((a0 + a1) / 2, b0), ((a0 + a1) / 2, b1)))
                    else: segs.append(((a0 + 0.08, b0), (a0 + 0.08, b1 - 0.08)))
                else:
                    segs.append((((a0 + a1) / 2, b0), ((a0 + a1) / 2, b1)))
                    segs.append(((a0, b0 - 0.05), (a1, b0 - 0.05)))
            lay = "Alzado"
        else:
            p = it
            segs = [(p[i], p[(i + 1) % len(p)]) for i in range(len(p))]
            for i in range(1, 6):    # las hiladas de teja, en el faldón
                zz = p[0][1] + (p[2][1] - p[0][1]) * i / 6
                t = (zz - p[0][1]) / (p[2][1] - p[0][1])
                segs.append(((p[0][0] + (p[3][0] - p[0][0]) * t, zz), (p[1][0] + (p[2][0] - p[1][0]) * t, zz)))
            lay = "Cubierta"
        for a, b in segs:
            for q0, q1 in clip_seg(a, b, nearer):
                ents.append(line((q0[0] + dx, q0[1]), (q1[0] + dx, q1[1]), lay))
    us = [f[0] for f in fs] + [f[1] for f in fs] + [p[0][0] for p, _ in roofs] + [p[1][0] for p, _ in roofs]
    lo, hi = min(us), max(us)
    ents.append(line((lo - 1.5 + dx, 0), (hi + 1.5 + dx, 0), "Terreno"))
    ents.append(text(lo + dx, -0.9, title, 0.3))
    # cotas de nivel
    for z, lab in [(0, "±0,00" if ES else "±0.00"), (Z1, f"+{Z1:.2f}".replace(".", "," if ES else ".")), (Z1 + H1, f"+{Z1 + H1:.2f}".replace(".", "," if ES else "."))]:
        ents.append(line((hi + 0.6 + dx, z), (hi + 1.4 + dx, z), "Cotas"))
        ents.append(text(hi + 0.7 + dx, z + 0.08, lab, 0.16))
    return ents, lo, hi

ELEV_LAYERS = [layer("Alzado", 7), layer("Cubierta", 1), layer("Terreno", 8), layer("Cotas", 5), layer("Textos", 7)]

def plan_elev_front():
    e, _, _ = elevation("S", 0, T("Alzado principal (sur)", "Front elevation (south)"))
    return plan(ELEV_LAYERS, e, T("Alzado principal", "Front elevation"))
def plan_elev_rear():
    e, _, _ = elevation("N", 0, T("Alzado posterior (norte)", "Rear elevation (north)"))
    return plan(ELEV_LAYERS, e, T("Alzado posterior", "Rear elevation"))
def plan_elev_sides():
    e1, _, hi1 = elevation("E", 0, T("Alzado oriente", "East elevation"))
    _, lo2, _ = elevation("W", 0, "")
    e2, _, _ = elevation("W", hi1 + 4.5 - lo2, T("Alzado poniente", "West elevation"))   # a la derecha, después de las cotas de nivel
    return plan(ELEV_LAYERS, e1 + e2, T("Alzados laterales", "Side elevations"))

def plan_section():
    """Corte A-A por x = 5,2 (por el vestíbulo, la escalera y el estar), mirando a oriente."""
    X = 5.2
    e = []
    def cut_walls(pts, z, h, closed=True, th=EXT):
        n = len(pts)
        for i in range(n if closed else n - 1):
            a, b = pts[i], pts[(i + 1) % n]
            if abs(a[0] - b[0]) < 1e-9: continue
            if min(a[0], b[0]) - 1e-9 <= X <= max(a[0], b[0]) + 1e-9 and abs(a[1] - b[1]) < 1e-9:
                y = a[1]
                e.append(pline(rect(y - th / 2, z, y + th / 2, z + h), "Corte", hz=0))
                for k in range(1, 6):   # rayado
                    zz = z + h * k / 6
                    e.append(line((y - th / 2, zz - 0.12), (y + th / 2, zz), "Rayado"))
    cut_walls(G, 0, H0)
    cut_walls(U, Z1, H1)
    for pts, _ in G_PART: cut_walls(pts, 0, H0, closed=False, th=INT)
    for pts, _ in U_PART: cut_walls(pts, Z1, H1, closed=False, th=INT)
    # solera, forjado y terraza
    e.append(pline(rect(0, -0.15, 10.2, 0), "Corte"))
    e.append(pline(rect(1.2 - EXT / 2, H0, 10.2, Z1), "Corte"))   # vuela sobre el porche
    e.append(pline([(7.9, Z1), (10.2, Z1), (10.2, Z1 + 1.0), (10.15, Z1 + 1.0), (10.15, Z1), (7.9, Z1)], "Alzado"))
    # cubierta a cuatro aguas sobre la planta alta
    r = ROOFS[0]; x0, y0, x1, y1 = r["box"]
    mid = (y0 + y1) / 2
    e.append(pline([(y0, r["z"]), (mid, r["top"]), (y1, r["z"])], "Corte", closed=False))
    e.append(pline([(y0, r["z"] - 0.2), (mid, r["top"] - 0.2), (y1, r["z"] - 0.2)], "Corte", closed=False))
    # la escalera (de y 2,9 a 4,3 en planta baja): un tramo que sube
    steps = 14; rise = Z1 / steps
    pts = []
    for i in range(steps):
        y = 2.9 + 1.4 * i / steps
        pts += [(y, rise * i), (y, rise * (i + 1))]
    e.append(pline(pts + [(4.3, Z1)], "Alzado", closed=False))
    e.append(line((-1, 0), (11.5, 0), "Terreno"))
    for z, lab in [(0, "±0,00" if ES else "±0.00"), (Z1, f"+{Z1:.2f}"), (Z1 + H1, f"+{Z1 + H1:.2f}"), (r["top"], f"+{r['top']:.2f}")]:
        e.append(line((10.8, z), (11.6, z), "Cotas"))
        e.append(text(10.9, z + 0.08, lab.replace(".", "," if ES else "."), 0.16))
    e.append(dim((-0.6, 0), (-0.6, H0), (-0.6, 0)))
    e.append(dim((-0.6, Z1), (-0.6, Z1 + H1), (-0.6, Z1)))
    e.append(text(0, -0.9, T("Corte A-A", "Section A-A"), 0.3))
    for name, y in [(T("Porche", "Porch"), 0.4), (T("Vestíbulo", "Hall"), 2.2), (T("Escalera", "Stairs"), 3.4), (T("Estar", "Living"), 7.5), (T("Dorm. 3", "Bed 3"), 3.6), (T("Sala", "Family"), 6.4)]:
        z = 1.2 if name not in (T("Dorm. 3", "Bed 3"), T("Sala", "Family")) else Z1 + 1.2
        e.append(text(y, z, name, 0.18))
    return plan([layer("Corte", 7), layer("Rayado", 8), layer("Alzado", 8), layer("Terreno", 8), layer("Cotas", 5), layer("Textos", 7)], e, T("Corte A-A", "Section A-A"))

# ------------------------------------------------------------------ cimentación
def strips(pts, w, closed=True):
    out = []
    n = len(pts)
    for i in range(n if closed else n - 1):
        a, b = pts[i], pts[(i + 1) % n]
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        dx, dy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        nx, ny = -dy * w / 2, dx * w / 2
        ex, ey = dx * w / 2, dy * w / 2      # se alargan medio ancho por cada lado: se cruzan en las esquinas
        out.append([(a[0] - ex + nx, a[1] - ey + ny), (b[0] + ex + nx, b[1] + ey + ny), (b[0] + ex - nx, b[1] + ey - ny), (a[0] - ex - nx, a[1] - ey - ny)])
    return out
def plan_foundations():
    e = []
    for p in strips(G, 0.5): e.append(pline(p, "Fundaciones", hz=0.6, z=-0.75, mat="concrete", g="F1"))
    for pts, _ in G_PART:
        for p in strips(pts, 0.4, closed=False): e.append(pline(p, "Fundaciones", hz=0.5, z=-0.65, mat="concrete", g="F2"))
    e.append(wall(G, EXT, 0.01, [], closed=True, layer_="Muros"))
    e.append(text(12.3, 8.0, T("F1: zapata corrida 50 × 60 cm, HA-25", "F1: strip footing 50 × 60 cm, C25"), 0.2))
    e.append(text(12.3, 7.6, T("F2: zapata corrida 40 × 50 cm, HA-25", "F2: strip footing 40 × 50 cm, C25"), 0.2))
    e.append(text(12.3, 7.2, T("Hormigón de limpieza HL-150, 10 cm", "Blinding concrete, 10 cm"), 0.2))
    e.append(text(12.3, 6.8, T("Acero B500S · recubrimiento 5 cm", "B500S steel · 5 cm cover"), 0.2))
    e.append(text(12.3, 6.4, T("Cota de cimentación −0,75 m", "Footing level −0.75 m"), 0.2))
    for a, b in [(0, 3.45), (3.45, 7.2), (7.2, 10.2), (10.2, 11.7)]:
        e.append(dim((a, 10.2), (b, 10.2), (a, 11.0)))
    e.append(dim((0, 0), (0, 10.2), (-1.2, 0)))
    return plan([layer("Fundaciones", 1), layer("Muros", 8), layer("Cotas", 5), layer("Textos", 7)], e, T("Planta de cimentación", "Foundation plan"))

# ------------------------------------------------------------------ instalaciones
DX_UP = 14.0   # la planta alta, a la derecha en las láminas de instalaciones
def shell(dx=0):
    e = [wall([(x + 0, y) for x, y in G], EXT, H0, G_OPS, closed=True, layer_="Base")]
    e += [wall(pts, INT, H0, [door(pts, 0, o, w, 2.03) for o, w in holes], layer_="Base") for pts, holes in G_PART]
    e += [wall([(x + DX_UP, y) for x, y in U], EXT, H1, U_OPS, closed=True, layer_="Base")]
    e += [wall([(x + DX_UP, y) for x, y in pts], INT, H1, [door(pts, 0, o, w, 2.03) for o, w in holes], layer_="Base") for pts, holes in U_PART]
    e.append(text(4.0, -1.2, T("Planta baja", "Ground floor"), 0.3))
    e.append(text(DX_UP + 2.5, -1.2, T("Planta alta", "Upper floor"), 0.3))
    return e
def lamp(x, y): return [circle(x, y, 0.15, "Electricidad"), line((x - 0.1, y - 0.1), (x + 0.1, y + 0.1), "Electricidad"), line((x - 0.1, y + 0.1), (x + 0.1, y - 0.1), "Electricidad")]
def socket(x, y, rot=0): return [arc(x, y, 0.12, rot, rot + 180, "Electricidad"), line((x - 0.12 * math.cos(math.radians(rot)), y - 0.12 * math.sin(math.radians(rot))), (x + 0.12 * math.cos(math.radians(rot)), y + 0.12 * math.sin(math.radians(rot))), "Electricidad")]
def switch(x, y): return [circle(x, y, 0.06, "Electricidad"), line((x, y), (x + 0.18, y + 0.18), "Electricidad")]
def plan_electrical():
    e = shell()
    def rooms(rs, dx):
        for name, poly, wet in rs:
            cx, cy = centroid(poly)
            e.extend(lamp(cx + dx, cy))
            xs = [q[0] for q in poly]; ys = [q[1] for q in poly]
            e.extend(socket(min(xs) + 0.4 + dx, min(ys) + 0.1, 0))
            if not wet and (max(xs) - min(xs)) > 2.5: e.extend(socket(max(xs) - 0.4 + dx, max(ys) - 0.1, 180))
            e.extend(switch(min(xs) + 0.25 + dx, cy - 0.6))
    rooms(G_ROOMS, 0); rooms(U_ROOMS, DX_UP)
    e.append(pline(rect(3.6, 2.0, 4.0, 2.4), "Electricidad")); e.append(text(3.6, 2.5, T("CGP / TD", "Main panel"), 0.16))
    e.append(text(DX_UP + 9, 7.5, T("Leyenda", "Legend"), 0.25))
    for i, (sym, lab) in enumerate([("lamp", T("Punto de luz", "Light point")), ("socket", T("Toma de corriente 16 A", "16 A socket")),
                                     ("switch", T("Interruptor", "Switch")), ("panel", T("Cuadro general (CGP / TD)", "Main distribution board"))]):
        y = 6.8 - i * 0.7; x = DX_UP + 9.2
        if sym == "lamp": e.extend(lamp(x, y))
        elif sym == "socket": e.extend(socket(x, y - 0.05))
        elif sym == "switch": e.extend(switch(x, y))
        else: e.append(pline(rect(x - 0.15, y - 0.15, x + 0.15, y + 0.15), "Electricidad"))
        e.append(text(x + 0.5, y - 0.08, lab, 0.18))
    e.append(text(DX_UP + 9, 3.6, T("Circuitos: C1 alumbrado, C2 tomas,", "Circuits: C1 lighting, C2 sockets,"), 0.16))
    e.append(text(DX_UP + 9, 3.3, T("C3 cocina y horno, C4 lavadora,", "C3 cooker and oven, C4 washer,"), 0.16))
    e.append(text(DX_UP + 9, 3.0, T("C5 baños y cocina (tomas)", "C5 bathrooms and kitchen (sockets)"), 0.16))
    return plan([layer("Base", 9), layer("Electricidad", 1), layer("Textos", 7)], e, T("Instalación eléctrica", "Electrical installation"))

WET = [("wc", 0.55, 0.4), ("lav", 1.4, 0.3), ("duc", 2.3, 0.55), ("wc", 5.3, 4.85), ("lav", 6.75, 4.6), ("frg", 7.7, 1.4), ("lav", 10.6, 1.4)]
WET_UP = [("wc", 5.4, 1.5), ("lav", 4.6, 1.5), ("duc", 3.55, 1.65)]
def plan_plumbing():
    e = shell()
    # alcantarillado: de cada aparato a una cámara y a la unión domiciliaria (al frente)
    C1, C2, UD = (2.4, -0.8), (7.6, -0.8), (5.0, -2.4)
    for k, x, y in WET:
        tgt = C1 if x < 4 else C2
        e.append(line((x, y), (x, tgt[1] if abs(x - tgt[0]) > 0.1 else tgt[1]), "Alcantarillado"))
        e.append(line((x, tgt[1]), tgt, "Alcantarillado"))
        e.append(circle(x, y, 0.08, "Símbolos"))
    for k, x, y in WET_UP:   # la bajante del baño de arriba
        e.append(circle(x + DX_UP, y, 0.08, "Símbolos"))
        e.append(line((x + DX_UP, y), (5.6 + DX_UP, 1.4), "Alcantarillado"))
    e.append(circle(5.6 + DX_UP, 1.4, 0.12, "Símbolos")); e.append(text(5.8 + DX_UP, 1.3, "BLL", 0.15))
    e.append(line((5.6, 1.4), (5.6, -0.8), "Alcantarillado"))
    for c in (C1, C2): e.append(pline(rect(c[0] - 0.3, c[1] - 0.3, c[0] + 0.3, c[1] + 0.3), "Símbolos"));
    e.append(line(C1, C2, "Alcantarillado")); e.append(line(C2, UD, "Alcantarillado"))
    e.append(pline(rect(UD[0] - 0.3, UD[1] - 0.3, UD[0] + 0.3, UD[1] + 0.3), "Símbolos"))
    e.append(text(UD[0] + 0.45, UD[1] - 0.1, T("UD a colector público", "To public sewer"), 0.16))
    # agua fría y caliente
    M = (3.2, -2.0)
    e.append(pline(rect(M[0] - 0.25, M[1] - 0.15, M[0] + 0.25, M[1] + 0.15), "Agua potable")); e.append(text(M[0] - 0.4, M[1] - 0.5, T("Medidor", "Meter"), 0.15))
    prev = M
    for k, x, y in [("", 3.2, 1.7)] + WET:
        e.append(line(prev, (prev[0], y), "Agua potable")); e.append(line((prev[0], y), (x, y), "Agua potable")); prev = (x, y)
    e.append(pline(rect(10.9, 4.2, 11.5, 4.8), "Agua caliente")); e.append(text(9.6, 4.35, T("Calentador", "Water heater"), 0.15))
    for k, x, y in WET[3:]: e.append(line((11.2, 4.2), (x, y), "Agua caliente"))
    e.append(text(DX_UP + 9, 7.5, T("Leyenda", "Legend"), 0.25))
    for i, (l, lab) in enumerate([("Agua potable", T("Agua fría (PPR 20–25 mm)", "Cold water (PPR 20–25 mm)")), ("Agua caliente", T("Agua caliente (PPR 20 mm)", "Hot water (PPR 20 mm)")),
                                   ("Alcantarillado", T("Desagüe PVC 40–110 mm", "PVC drain 40–110 mm"))]):
        y = 6.8 - i * 0.7
        e.append(line((DX_UP + 9.0, y), (DX_UP + 9.8, y), l)); e.append(text(DX_UP + 10.0, y - 0.08, lab, 0.18))
    e.append(text(DX_UP + 9, 4.4, T("C: cámara de inspección 60 × 60", "C: 60 × 60 inspection chamber"), 0.16))
    e.append(text(DX_UP + 9, 4.1, T("BLL: bajante de aguas servidas", "BLL: soil stack"), 0.16))
    return plan([layer("Base", 9), layer("Agua potable", 5), layer("Agua caliente", 1), layer("Alcantarillado", 30), layer("Símbolos", 30), layer("Textos", 7)], e,
                T("Agua potable y alcantarillado", "Water supply and drainage"))

# ------------------------------------------------------------------ el modelo 3D (para la vista 3D y el render)
def plan_model():
    e = []
    e.append(wall(G, EXT, H0, G_OPS, closed=True, mat="plaster", g=T("Fachada planta baja", "Ground floor facade")))
    e += partitions(G_PART, mat="plaster")
    e.append(wall(U, EXT, H1, U_OPS, z=Z1, closed=True, mat="plaster", g=T("Fachada planta alta", "Upper floor facade")))
    e += [wall(pts, INT, H1, [door(pts, 0, o, w, 2.03) for o, w in holes], z=Z1, layer_="Tabiques", mat="plaster") for pts, holes in U_PART]
    e.append(pline(G, "Losas", hz=0.15, z=-0.15, mat="tile", g=T("Solera", "Ground slab")))
    e.append(pline(PORCH, "Losas", hz=0.15, z=-0.15, mat="tile", g=T("Porche", "Porch")))
    e.append(pline(U, "Losas", hz=SLAB, z=H0, mat="concrete", g=T("Forjado", "Floor slab")))
    e.append(pline(TERRACE, "Losas", hz=SLAB, z=H0, mat="tile", g=T("Terraza", "Terrace")))
    e.append(wall([(3.45, 7.9), (3.45, 10.2), (7.2, 10.2), (7.2, 7.9)], 0.05, 1.0, [], z=Z1, layer_="Barandilla", mat="glass", g=T("Barandilla", "Railing")))
    for r in ROOFS:   # tejados a cuatro aguas: el canto del alero y los faldones con su pendiente
        x0, y0, x1, y1 = r["box"]
        e.append(pline(rect(x0, y0, x1, y1), "Cubierta", hz=0.15, z=r["z"] - 0.15, mat="roof", g=T("Cubierta de teja", "Tile roof"), pt=PITCH_DEG))
    e.append(wall(YARD, 0.15, 1.8, [], layer_="Exterior", mat="plaster", g=T("Muro de la galería", "Yard wall")))
    e.append(pline(rect(-4, -6, 16, 15), "Terreno", hz=0.02, z=-0.01, mat="grass", g=T("Jardín", "Garden")))   # asoma de la cota 0: se ve en el render
    e.append(pline(rect(3.2, -6, 5.5, 0), "Terreno", hz=0.03, z=0, mat="stone", g=T("Camino de acceso", "Path")))
    return plan([layer("Muros", 7), layer("Tabiques", 8), layer("Losas", 8), layer("Cubierta", 1), layer("Barandilla", 4),
                 layer("Exterior", 8), layer("Terreno", 3)], e, T("Modelo 3D", "3D model"))

PLANS = [
    (T("01 Planta baja", "01 Ground floor"), plan_ground),
    (T("02 Planta alta", "02 Upper floor"), plan_upper),
    (T("03 Planta de cubierta", "03 Roof plan"), plan_roof),
    (T("04 Alzado principal", "04 Front elevation"), plan_elev_front),
    (T("05 Alzado posterior", "05 Rear elevation"), plan_elev_rear),
    (T("06 Alzados laterales", "06 Side elevations"), plan_elev_sides),
    (T("07 Corte A-A", "07 Section A-A"), plan_section),
    (T("08 Planta de cimentación", "08 Foundation plan"), plan_foundations),
    (T("09 Instalación eléctrica", "09 Electrical installation"), plan_electrical),
    (T("10 Agua potable y alcantarillado", "10 Water supply and drainage"), plan_plumbing),
    (T("Modelo 3D", "3D model"), plan_model),
]

# ------------------------------------------------------------------ el presupuesto
R = {}   # recursos: código → (tipo, nombre, unidad, precio)
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MO.OF1", "labor", "Oficial 1ª de construcción", "Skilled builder", "h", 24.50)
res("MO.AYU", "labor", "Ayudante de construcción", "Builder's helper", "h", 21.00)
res("MO.PEO", "labor", "Peón ordinario", "Laborer", "h", 19.80)
res("MO.ELE", "labor", "Oficial electricista", "Electrician", "h", 25.50)
res("MO.FON", "labor", "Oficial fontanero", "Plumber", "h", 25.50)
res("MO.CAR", "labor", "Oficial carpintero", "Carpenter", "h", 25.00)
res("MO.PIN", "labor", "Oficial pintor", "Painter", "h", 23.50)
res("MO.SOL", "labor", "Oficial solador y alicatador", "Tiler", "h", 24.50)
res("MO.TEJ", "labor", "Oficial tejador", "Roofer", "h", 25.00)
res("EQ.RET", "equipment", "Retroexcavadora mixta", "Backhoe loader", "h", 48.00)
res("EQ.CAM", "equipment", "Camión basculante 14 t", "14 t dump truck", "h", 42.00)
res("EQ.VIB", "equipment", "Vibrador de aguja", "Poker vibrator", "h", 4.50)
res("EQ.AND", "equipment", "Andamio tubular (alquiler)", "Scaffolding (rental)", "m2", 3.20)
res("MT.HA25", "material", "Hormigón HA-25/B/20/IIa", "C25 ready-mix concrete", "m3", 92.00)
res("MT.HL15", "material", "Hormigón de limpieza HL-150", "Blinding concrete", "m3", 78.00)
res("MT.ACE", "material", "Acero corrugado B500S", "B500S rebar", "kg", 1.05)
res("MT.BLQ", "material", "Bloque cerámico 30×19×19", "Clay block 30×19×19", "ud", 0.86)
res("MT.LHD", "material", "Ladrillo hueco doble 24×11,5×7", "Hollow brick 24×11.5×7", "ud", 0.15)
res("MT.MOR", "material", "Mortero de cemento M-7,5", "M-7.5 cement mortar", "m3", 86.00)
res("MT.FOR", "material", "Viguetas, bovedillas y mallazo", "Joists, blocks and mesh", "m2", 27.50)
res("MT.TEJ", "material", "Teja cerámica mixta", "Clay roof tile", "ud", 0.62)
res("MT.ONT", "material", "Placa bajo teja", "Under-tile sheet", "m2", 9.40)
res("MT.MAD", "material", "Estructura de madera de cubierta", "Timber roof structure", "m2", 26.00)
res("MT.CAN", "material", "Canalón de zinc 33 cm", "33 cm zinc gutter", "m", 14.20)
res("MT.MON", "material", "Mortero monocapa", "One-coat render", "kg", 0.31)
res("MT.YES", "material", "Yeso de construcción", "Gypsum plaster", "kg", 0.12)
res("MT.VIN", "material", "Pavimento vinílico flotante", "Floating vinyl floor", "m2", 21.00)
res("MT.POR", "material", "Porcelánico 60×60", "60×60 porcelain tile", "m2", 24.00)
res("MT.AZU", "material", "Azulejo cerámico 30×60", "30×60 wall tile", "m2", 16.00)
res("MT.ADH", "material", "Adhesivo cementoso C2", "C2 tile adhesive", "kg", 0.45)
res("MT.PIN", "material", "Pintura plástica interior", "Interior emulsion", "l", 6.50)
res("MT.PEX", "material", "Pintura de fachada", "Exterior masonry paint", "l", 9.50)
res("MT.PTI", "material", "Puerta interior lacada", "Lacquered interior door", "ud", 168.00)
res("MT.PTE", "material", "Puerta de entrada de seguridad", "Security front door", "ud", 690.00)
res("MT.PTS", "material", "Puerta de servicio", "Service door", "ud", 340.00)
res("MT.VEN", "material", "Ventana PVC folio madera, termopanel", "PVC wood-effect window, double glazed", "m2", 245.00)
res("MT.COR", "material", "Puertaventana corredera PVC, termopanel", "PVC sliding patio door, double glazed", "m2", 260.00)
res("MT.BAR", "material", "Barandilla de vidrio laminado", "Laminated glass railing", "m", 155.00)
res("MT.ELE", "material", "Materiales de la instalación eléctrica", "Electrical materials", "ud", 1450.00)
res("MT.FON", "material", "Tuberías y accesorios de fontanería", "Plumbing pipes and fittings", "ud", 980.00)
res("MT.SAN", "material", "Tubo de PVC y accesorios de saneamiento", "PVC drain pipe and fittings", "m", 9.80)
res("MT.APA", "material", "Aparatos sanitarios de un baño", "Bathroom fixtures (one bathroom)", "ud", 640.00)
res("MT.CAL", "material", "Calentador de gas estanco 14 l", "14 l room-sealed gas water heater", "ud", 480.00)
res("MT.COC", "material", "Cocina: muebles, cubierta de cuarzo, encimera, campana y horno", "Kitchen: cabinets, quartz top, hob, hood and oven", "ud", 3900.00)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [  # capítulos: código, nombre
    ("01", T("Actuaciones previas y movimiento de tierras", "Site preparation and earthworks")),
    ("02", T("Cimentación", "Foundations")),
    ("03", T("Estructura", "Structure")),
    ("04", T("Albañilería", "Masonry")),
    ("05", T("Cubierta", "Roof")),
    ("06", T("Revestimientos y pavimentos", "Finishes and flooring")),
    ("07", T("Carpintería", "Doors and windows")),
    ("08", T("Instalaciones", "Building services")),
    ("09", T("Equipamiento", "Fittings")),
    ("10", T("Pintura", "Painting")),
    ("11", T("Gestión de residuos y seguridad", "Waste and site safety")),
]
# partidas: código, capítulo, nombre es/en, unidad, [(recurso, rendimiento)], mediciones, predecesoras
ITEMS = []
def item(code, ch, es, en, unit, bd, meas, preds=(), text=""):
    ITEMS.append(dict(code=code, ch=ch, name=T(es, en), unit=unit, bd=bd, meas=meas, preds=list(preds), text=text))
def mp(plan, layer, measure, comment=None, factor=None):     # medida del plano
    d = {"plan": plan, "layer": layer, "measure": measure}
    if comment: d["comment"] = comment
    if factor: d["factor"] = factor
    return d
def mn(comment, n=None, length=None, width=None, height=None):  # medida a mano
    d = {"comment": comment}
    for k, v in (("n", n), ("length", length), ("width", width), ("height", height)):
        if v is not None: d[k] = v
    return d

lot = area(G) * 1.35
item("01.001", "01", "Desbroce y limpieza del terreno", "Site clearing", "m2", [("MO.PEO", 0.02), ("EQ.RET", 0.015)],
     [mn(T("Huella de la casa y un margen de trabajo", "Building footprint plus a working margin"), 1, round(lot, 2))])
item("01.002", "01", "Excavación de zanjas de cimentación", "Excavation of footing trenches", "m3", [("MO.PEO", 0.25), ("EQ.RET", 0.12), ("EQ.CAM", 0.05)],
     [mp(7, "Fundaciones", "volume", T("Zanjas de las zapatas F1 y F2 (plano 08)", "F1 and F2 trenches (plan 08)"))], ["01.001"])
item("02.001", "02", "Hormigón de limpieza HL-150, 10 cm", "Blinding concrete, 10 cm", "m2", [("MO.OF1", 0.05), ("MO.PEO", 0.05), ("MT.HL15", 0.105)],
     [mp(7, "Fundaciones", "area", T("Fondo de las zanjas (plano 08)", "Trench bottoms (plan 08)"))], ["01.002"])
item("02.002", "02", "Zapata corrida de hormigón armado HA-25", "C25 reinforced strip footing", "m3",
     [("MO.OF1", 0.6), ("MO.PEO", 0.6), ("MT.HA25", 1.05), ("MT.ACE", 45), ("EQ.VIB", 0.3), ("%MA", 2)],
     [mp(7, "Fundaciones", "volume", T("Zapatas F1 y F2 (plano 08)", "Footings F1 and F2 (plan 08)"))], ["02.001"])
item("02.003", "02", "Solera de hormigón HA-25 de 15 cm con mallazo", "15 cm C25 ground slab with mesh", "m2",
     [("MO.OF1", 0.15), ("MO.PEO", 0.15), ("MT.HA25", 0.158), ("MT.ACE", 2.2), ("%MA", 2)],
     [mp(0, "Recintos", "area", T("Recintos secos de la planta baja (plano 01)", "Dry rooms, ground floor (plan 01)")),
      mp(0, "Recintos baños", "area", T("Baños de la planta baja (plano 01)", "Ground floor bathrooms (plan 01)"))], ["02.002"])
item("03.001", "03", "Pilares y cadenas de hormigón armado (albañilería confinada)", "Reinforced concrete tie columns and bond beams", "m3",
     [("MO.OF1", 6.0), ("MO.AYU", 6.0), ("MT.HA25", 1.05), ("MT.ACE", 110), ("EQ.VIB", 0.5), ("%MA", 2)],
     [mn(T("Pilares: 16 de 20×20 × 5,05 m", "Columns: 16 of 20×20 × 5.05 m"), 16, 5.05, 0.2, 0.2), mn(T("Cadenas: 2 niveles", "Bond beams: 2 levels"), 2, 46.0, 0.2, 0.2)], ["02.003"])
item("03.002", "03", "Forjado unidireccional de viguetas y bovedillas, canto 25+5", "One-way joist and block floor, 25+5", "m2",
     [("MO.OF1", 0.45), ("MO.AYU", 0.45), ("MT.FOR", 1.0), ("MT.HA25", 0.09), ("MT.ACE", 4.5), ("%MA", 2)],
     [mp(1, "Recintos", "area", T("Planta alta, recintos secos (plano 02)", "Upper floor, dry rooms (plan 02)")),
      mp(1, "Recintos baños", "area", T("Planta alta, baño (plano 02)", "Upper floor, bathroom (plan 02)")),
      mp(1, "Exterior", "area", T("Terraza sobre el estar (plano 02)", "Terrace over the living room (plan 02)"))], ["04.001"])
item("03.003", "03", "Escalera de hormigón armado en U, con peldaños", "Reinforced concrete U-shaped staircase", "ud",
     [("MO.OF1", 22), ("MO.AYU", 22), ("MT.HA25", 1.6), ("MT.ACE", 120), ("%MA", 2)], [mn(T("Escalera de planta baja a planta alta", "Ground to upper floor stair"), 1)], ["03.002"])
item("04.001", "04", "Fábrica de bloque cerámico de 20 cm con mortero M-7,5", "20 cm clay block masonry, M-7.5 mortar", "m2",
     [("MO.OF1", 0.55), ("MO.AYU", 0.55), ("MT.BLQ", 17), ("MT.MOR", 0.02), ("EQ.AND", 1.0), ("%MA", 2)],
     [mp(0, "Muros", "side", T("Fachada de la planta baja, sin huecos (plano 01)", "Ground floor facade, less openings (plan 01)")),
      mp(1, "Muros", "side", T("Fachada de la planta alta, sin huecos (plano 02)", "Upper floor facade, less openings (plan 02)"))], ["03.001"])
item("04.002", "04", "Tabique de ladrillo hueco doble", "Hollow brick partition", "m2",
     [("MO.OF1", 0.38), ("MO.AYU", 0.38), ("MT.LHD", 33), ("MT.MOR", 0.012), ("%MA", 2)],
     [mp(0, "Tabiques", "side", T("Tabiques de la planta baja (plano 01)", "Ground floor partitions (plan 01)")),
      mp(1, "Tabiques", "side", T("Tabiques de la planta alta (plano 02)", "Upper floor partitions (plan 02)"))], ["03.002"])
item("05.001", "05", "Cubierta inclinada de teja cerámica sobre estructura de madera", "Pitched clay tile roof on timber structure", "m2",
     [("MO.TEJ", 0.55), ("MO.AYU", 0.45), ("MT.MAD", 1.0), ("MT.ONT", 1.05), ("MT.TEJ", 12.5), ("%MA", 2)],
     [mp(2, "Cubierta", "area", T("Faldones en verdadera magnitud (plano 03)", "Roof planes, true area (plan 03)"))], ["04.002"])
item("05.002", "05", "Canalón de zinc con bajantes", "Zinc gutter with downpipes", "m", [("MO.TEJ", 0.3), ("MT.CAN", 1.05)],
     [mp(2, "Canalones", "length", T("Perímetro de los aleros (plano 03)", "Eaves perimeter (plan 03)"))], ["05.001"])
item("06.001", "06", "Revestimiento exterior de mortero monocapa", "One-coat exterior render", "m2", [("MO.OF1", 0.32), ("MO.AYU", 0.32), ("MT.MON", 18), ("EQ.AND", 1.0)],
     [mp(0, "Muros", "side", T("Fachada de la planta baja (plano 01)", "Ground floor facade (plan 01)")), mp(1, "Muros", "side", T("Fachada de la planta alta (plano 02)", "Upper floor facade (plan 02)"))], ["05.001"])
item("06.002", "06", "Guarnecido y enlucido de yeso en paredes", "Gypsum plaster on walls", "m2", [("MO.OF1", 0.25), ("MO.PEO", 0.12), ("MT.YES", 12)],
     [mp(0, "Muros", "side", T("Cara interior de la fachada, planta baja", "Inner face of the facade, ground floor")), mp(1, "Muros", "side", T("Cara interior de la fachada, planta alta", "Inner face of the facade, upper floor")),
      mp(0, "Tabiques", "side", T("Tabiques de la planta baja, dos caras", "Ground floor partitions, both faces"), 2), mp(1, "Tabiques", "side", T("Tabiques de la planta alta, dos caras", "Upper floor partitions, both faces"), 2)], ["04.002"])
item("06.003", "06", "Pavimento vinílico flotante", "Floating vinyl flooring", "m2", [("MO.SOL", 0.18), ("MT.VIN", 1.05)],
     [mp(0, "Recintos", "area", T("Planta baja, sin baños (plano 01)", "Ground floor, less bathrooms (plan 01)")), mp(1, "Recintos", "area", T("Planta alta, sin baño (plano 02)", "Upper floor, less bathroom (plan 02)"))], ["06.002"])
item("06.004", "06", "Pavimento de porcelánico en baños y porche", "Porcelain tile in bathrooms and porch", "m2", [("MO.SOL", 0.4), ("MO.AYU", 0.2), ("MT.POR", 1.05), ("MT.ADH", 4)],
     [mp(0, "Recintos baños", "area", T("Baños de la planta baja", "Ground floor bathrooms")), mp(1, "Recintos baños", "area", T("Baño de la planta alta", "Upper floor bathroom")),
      mp(0, "Exterior", "area", T("Porche (plano 01)", "Porch (plan 01)"))], ["06.002"])
bath_walls = [(T("Baño principal", "Main bathroom"), 2 * (2.8 + 1.9)), (T("Aseo", "Powder room"), 2 * (2.4 + 0.9)), (T("Baño de arriba", "Upstairs bathroom"), 2 * (2.9 + 1.7))]
item("06.005", "06", "Alicatado de baños con azulejo hasta 2,20 m", "Bathroom wall tiling up to 2.20 m", "m2", [("MO.SOL", 0.55), ("MT.AZU", 1.05), ("MT.ADH", 4)],
     [mn(n, 1, round(L, 2), None, 2.2) for n, L in bath_walls], ["06.002"])
item("07.001", "07", "Puerta interior de paso lacada", "Lacquered interior door", "ud", [("MO.CAR", 1.6), ("MT.PTI", 1)],
     [mp(0, "Tabiques", "doors", T("Puertas de la planta baja (plano 01)", "Ground floor doors (plan 01)")), mp(1, "Tabiques", "doors", T("Puertas de la planta alta (plano 02)", "Upper floor doors (plan 02)"))], ["06.003"])
item("07.002", "07", "Puerta de entrada de seguridad", "Security front door", "ud", [("MO.CAR", 4), ("MT.PTE", 1)], [mn(T("Entrada principal", "Main entrance"), 1)], ["06.001"])
item("07.003", "07", "Puerta de servicio a la galería", "Service door to the yard", "ud", [("MO.CAR", 2.5), ("MT.PTS", 1)], [mn(T("Cocina a galería", "Kitchen to yard"), 1)], ["06.001"])
win_m2 = sum(o["w"] * o["h"] for o in G_OPS + U_OPS if o["k"] == "window")
item("07.004", "07", "Ventana de PVC folio madera con termopanel", "PVC wood-effect double-glazed window", "m2", [("MO.CAR", 1.2), ("MT.VEN", 1)],
     [mn(T("Ventanas de las dos plantas (planos 01 y 02)", "Windows on both floors (plans 01 and 02)"), 1, round(win_m2, 2))], ["06.001"])
item("07.005", "07", "Puertaventana corredera de PVC con termopanel", "PVC double-glazed sliding patio door", "m2", [("MO.CAR", 1.4), ("MT.COR", 1)],
     [mn(T("Estar al jardín", "Living room to garden"), 1, 2.4, 2.1), mn(T("Sala de estar a la terraza", "Family room to terrace"), 1, 1.6, 2.1)], ["06.001"])
item("07.006", "07", "Barandilla de vidrio laminado en terraza", "Laminated glass terrace railing", "m", [("MO.CAR", 0.8), ("MT.BAR", 1)],
     [mp(1, "Barandilla", "length", T("Borde de la terraza (plano 02)", "Terrace edge (plan 02)"))], ["07.005"])
item("08.001", "08", "Instalación eléctrica completa de la vivienda", "Complete electrical installation", "ud", [("MO.ELE", 64), ("MT.ELE", 1)],
     [mn(T("Según el plano 09: 5 circuitos", "As per plan 09: 5 circuits"), 1)], ["04.002"])
item("08.002", "08", "Instalación de agua fría y caliente", "Hot and cold water installation", "ud", [("MO.FON", 40), ("MT.FON", 1)],
     [mn(T("Según el plano 10", "As per plan 10"), 1)], ["04.002"])
item("08.003", "08", "Red de saneamiento enterrada de PVC", "Buried PVC drainage network", "m", [("MO.FON", 0.35), ("MO.PEO", 0.35), ("MT.SAN", 1.05)],
     [mp(9, "Alcantarillado", "length", T("Desagües y colectores (plano 10)", "Drains and collectors (plan 10)"))], ["02.002"])
item("08.004", "08", "Aparatos sanitarios de baño (inodoro, lavabo y ducha)", "Bathroom fixtures (WC, basin and shower)", "ud", [("MO.FON", 6), ("MT.APA", 1)],
     [mn(T("Baño principal, aseo y baño de arriba", "Main bathroom, powder room and upstairs bathroom"), 3)], ["06.005"])
item("08.005", "08", "Calentador de agua a gas", "Gas water heater", "ud", [("MO.FON", 3), ("MT.CAL", 1)], [mn(T("En la cocina", "In the kitchen"), 1)], ["08.002"])
item("09.001", "09", "Cocina equipada con cubierta de cuarzo, encimera, campana y horno eléctrico", "Fitted kitchen with quartz top, hob, hood and electric oven", "ud",
     [("MO.CAR", 16), ("MT.COC", 1)], [mn(T("Cocina con isla", "Kitchen with island"), 1)], ["06.003"])
item("10.001", "10", "Pintura plástica lisa en paredes y techos interiores", "Interior emulsion on walls and ceilings", "m2", [("MO.PIN", 0.12), ("MT.PIN", 0.3)],
     [mp(0, "Muros", "side", T("Cara interior de la fachada, planta baja", "Inner face of the facade, ground floor")), mp(1, "Muros", "side", T("Cara interior de la fachada, planta alta", "Inner face of the facade, upper floor")),
      mp(0, "Tabiques", "side", T("Tabiques de la planta baja, dos caras", "Ground floor partitions, both faces"), 2), mp(1, "Tabiques", "side", T("Tabiques de la planta alta, dos caras", "Upper floor partitions, both faces"), 2),
      mp(0, "Recintos", "area", T("Techos de la planta baja", "Ground floor ceilings")), mp(1, "Recintos", "area", T("Techos de la planta alta", "Upper floor ceilings"))], ["07.001"])
item("10.002", "10", "Pintura de fachada sobre monocapa", "Exterior paint on render", "m2", [("MO.PIN", 0.15), ("MT.PEX", 0.35), ("EQ.AND", 1.0)],
     [mp(0, "Muros", "side", T("Fachada de la planta baja", "Ground floor facade")), mp(1, "Muros", "side", T("Fachada de la planta alta", "Upper floor facade"))], ["06.001"])
item("11.001", "11", "Gestión de residuos de construcción", "Construction waste management", "ud", [("MO.PEO", 24), ("EQ.CAM", 8)], [mn(T("Toda la obra", "Whole works"), 1)], ["01.001"])
item("11.002", "11", "Seguridad y salud en la obra", "Site health and safety", "ud", [("MO.OF1", 30), ("MO.PEO", 30)], [mn(T("Toda la obra", "Whole works"), 1)], ["01.001"])

# ------------------------------------------------------------------ el guion
def call(method, path, body=None, save=None, allow_fail=False):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    if save: c["save"] = save
    if allow_fail: c["allow_fail"] = True
    return c

D = {k: os.path.join(OUT, v) for k, v in {"planos": T("01-planos", "01-plans"), "render": "02-render", "pres": T("03-presupuesto", "03-budget"),
                                         "prog": T("04-programacion", "04-schedule"), "docs": T("05-documentos", "05-documents"), "data": T("datos", "data")}.items()}
for d in D.values(): os.makedirs(d, exist_ok=True)
B30 = os.path.join(OUT, T("Casa mediterránea.b30", "Mediterranean house.b30"))

calls = [call("POST", "/api/v1/projects", {"new": NAME})]
for i, (name, fn) in enumerate(PLANS):
    calls.append(call("POST", f"/api/v1/plans/{i}/draw", {"name": name, "json": fn()}))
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
# la programación: comienzo, semana de lunes a viernes y los vínculos
calls.append(call("PATCH", "/api/v1/schedule", {"start": "2027-03-01", "week": "1111100", "hours_per_day": 8, "crew": 2}))
# plazos de una obra real (días laborables) y esperas de fraguado: la duración por horas de cuadrilla sale muy corta
# para una casa, porque no cuenta los oficios que se esperan unos a otros ni el hormigón que fragua
SCHED = {
    "01.001": (2, []), "01.002": (4, [("01.001", "FS", 0)]),
    "02.001": (1, [("01.002", "FS", 0)]), "02.002": (5, [("02.001", "FS", 1)]), "02.003": (3, [("08.003", "FS", 0)]),
    "08.003": (4, [("02.002", "FS", 3)]),
    "03.001": (8, [("02.003", "FS", 3)]), "04.001": (15, [("03.001", "SS", 2)]),
    "03.002": (8, [("04.001", "FS", 0)]), "03.003": (4, [("03.002", "FS", 0)]),
    "04.002": (10, [("03.002", "FS", 10)]),
    "05.001": (12, [("03.002", "FS", 14)]), "05.002": (3, [("05.001", "FS", 0)]),
    "08.001": (10, [("04.002", "SS", 4)]), "08.002": (8, [("04.002", "SS", 4)]), "08.005": (1, [("08.002", "FS", 0)]),
    "06.002": (15, [("08.001", "FS", 0)]), "06.001": (12, [("05.001", "FS", 0)]),
    "06.005": (8, [("06.002", "FS", 0)]), "06.004": (5, [("06.005", "FS", 0)]), "06.003": (6, [("06.004", "FS", 0)]),
    "07.004": (4, [("06.001", "SS", 3)]), "07.005": (2, [("07.004", "FS", 0)]), "07.002": (1, [("07.004", "FS", 0)]),
    "07.003": (1, [("07.002", "FS", 0)]), "07.006": (2, [("07.005", "FS", 0)]),
    "09.001": (4, [("06.003", "FS", 0)]), "08.004": (3, [("06.005", "FS", 0)]),
    "10.002": (6, [("06.001", "FS", 2)]), "07.001": (3, [("06.003", "FS", 0)]),
    "10.001": (10, [("07.001", "FS", 0)]),
    "11.001": (122, [("01.001", "SS", 0)]), "11.002": (122, [("01.001", "SS", 0)]),
}
for it in ITEMS:
    d, ps = SCHED.get(it["code"], (None, [(p, "FS", 0) for p in it["preds"]]))
    body = {"predecessors": [{"code": p, "type": t, "lag": l} for p, t, l in ps]}
    if d: body.update({"duration": d, "auto": False})
    calls.append(call("PATCH", f"/api/v1/schedule/{it['code']}", body))
calls.append(call("POST", "/api/v1/save", {"path": B30}))
# láminas, PNG y DXF de cada plano
calls.append(call("POST", "/api/v1/export", {"format": "plans-pdf", "plans": list(range(10)), "path": os.path.join(D["planos"], T("Planos", "Plans") + ".pdf")}))
for i, (name, _) in enumerate(PLANS[:10]):
    calls.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": i, "dpi": 120, "number": f"{i + 1:02d}/10", "path": os.path.join(D["planos"], "png", f"{i + 1:02d}.png")}))
    calls.append(call("POST", "/api/v1/export", {"format": "dxf", "plan": i, "path": os.path.join(D["planos"], "dxf", name + ".dxf")}))
pres = T("Presupuesto", "Budget")
for fmt_, ext in [("pdf", "pdf"), ("report-xlsx", "xlsx"), ("bc3", "bc3"), ("docx", "docx"), ("pptx", "pptx"), ("apu-pdf", "pdf")]:
    nm = pres + (T(" (análisis de precios)", " (unit price analysis)") if fmt_ == "apu-pdf" else T(" (informe)", " (report)") if fmt_ == "report-xlsx" else "")
    calls.append(call("POST", "/api/v1/export", {"format": fmt_, "path": os.path.join(D["pres"], nm + "." + ext)}))
calls.append(call("POST", "/api/v1/export", {"format": "xlsx", "path": os.path.join(D["pres"], pres + " (BIM30 Excel).xlsx")}))
calls.append(call("POST", "/api/v1/export", {"format": "schedule-xml", "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xml")}))
# el presupuesto enlazado con el CAD: cada partida medida en los planos, con sus líneas
# y su lámina con los objetos que la miden resaltados
for it in ITEMS:
    linked = sorted({m["plan"] for m in it["meas"] if "plan" in m})
    if not linked: continue
    calls.append(call("GET", f"/api/v1/items/{it['code']}", save=os.path.join(D["data"], "items", it["code"] + ".json")))
    for p in linked:
        calls.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": p, "item": it["code"], "dpi": 80, "number": f"{p + 1:02d}/10",
                                                     "path": os.path.join(D["data"], "items", f"{it['code']}-{p + 1:02d}.png")}))
calls.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule.json")))
calls.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree.json")))
calls.append(call("POST", "/api/v1/render", {"plan": 10, "yaw": -118, "pitch": 14, "zoom": 2.1,
                                              "snapshot": os.path.join(D["render"], T("Vista 3D del modelo", "3D model view") + ".png")}))
calls.append(call("GET", "/api/v1/project", save=os.path.join(D["data"], "project.json")))
calls.append(call("GET", "/api/v1/plans", save=os.path.join(D["data"], "plans.json")))
json.dump({"calls": calls}, open(os.path.join(OUT, "build.json"), "w"), ensure_ascii=False, indent=1)

# El render (aparte: usa la clave del usuario y cuesta)
render = [call("POST", "/api/v1/projects", {"path": B30}),
          call("POST", "/api/v1/render", {"plan": 10, "provider": "openai", "mood": "sunny", "garden": True, "car": False, "people": False, "yaw": -118, "pitch": 14, "zoom": 2.1,
                                          "extra": "Mediterranean-style family house: smooth rendered walls in a warm light beige, hipped roofs with orange-red terracotta clay tiles and "
                                                   "dark brown fascia boards under the eaves, dark brown wood-effect window frames, a glass railing on the upper terrace, "
                                                   "a small front porch with porcelain tiles, stepping-stone path across the lawn, flowering shrubs and lavender along the facade, "
                                                   "a few mature trees, Chilean suburban condominium setting with soft hills in the background, blue sky."})]
json.dump({"calls": render}, open(os.path.join(OUT, "render.json"), "w"), ensure_ascii=False, indent=1)

meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D, "plans": [p[0] for p in PLANS],
        "rooms": {"ground": [(n, round(area(p), 2), w) for n, p, w in G_ROOMS], "upper": [(n, round(area(p), 2), w) for n, p, w in U_ROOMS],
                  "porch": round(area(PORCH), 2), "terrace": round(area(TERRACE), 2)},
        "built": {"ground": round(area(G), 2), "upper": round(area(U), 2)}}
json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
print("ok", len(calls), "llamadas;", OUT)


# ------------------------------------------------------------------ segunda pasada: la memoria y los cuadros
# python3 casa_mediterranea.py <carpeta> <idioma> docs   (después de build.json: lee datos/)
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def num(v, d=2):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"

if len(sys.argv) > 3 and sys.argv[3] == "docs":
    dd = D["data"]
    sch = json.load(open(os.path.join(dd, "schedule.json")))
    tree = json.load(open(os.path.join(dd, "tree.json")))
    prj = json.load(open(os.path.join(dd, "project.json")))
    g_tot = sum(area(p) for _, p, _ in G_ROOMS); u_tot = sum(area(p) for _, p, _ in U_ROOMS)
    built = area(G) + area(U)
    pem = tree["amount"]
    chs = [(c["code"], c["name"], c["amount"]) for c in tree["children"]]
    tasks = sch["tasks"]
    weeks = round(sch["working_days"] / 5)
    md = [f"# {T('Memoria descriptiva', 'Project description')}", "",
          f"## {NAME}", "",
          T("Obra de ejemplo de BIM30. La casa se ha redibujado a partir de la planta comercial de un modelo de casa publicado en internet: "
            "la distribución es la misma, las medidas son aproximadas y los planos, el presupuesto y la programación son propios.",
            "BIM30 sample project. The house was redrawn from the published sales plan of a house model: the layout is the same, the "
            "measurements are approximate, and the drawings, budget and schedule are our own."), "",
          f"## 1. {T('Objeto', 'Purpose')}", "",
          T("Esta memoria describe una vivienda unifamiliar aislada de dos plantas, de estilo mediterráneo, con tres dormitorios y tres baños, "
            "y resume su presupuesto de ejecución material y su plazo de obra. Todo el proyecto se ha hecho con la propia app, por su API.",
            "This report describes a detached two-storey Mediterranean-style family house with three bedrooms and three bathrooms, and "
            "summarises its construction budget and its schedule. The whole project was made with the app itself, through its API."), "",
          f"## 2. {T('Descripción general', 'General description')}", "",
          f"- {T('Planta baja', 'Ground floor')}: " + T("dormitorio principal con vestidor y baño, estar, comedor, cocina, vestíbulo, aseo y escalera; porche de entrada y galería de servicio.",
                                                    "main bedroom with walk-in closet and bathroom, living room, dining room, kitchen, hall, powder room and stairs; entrance porch and service yard."),
          f"- {T('Planta alta', 'Upper floor')}: " + T("dos dormitorios, baño, pasillo, sala de estar y terraza con barandilla de vidrio.",
                                                    "two bedrooms, bathroom, landing, family room and a terrace with a glass railing."),
          f"- {T('Alturas libres', 'Clear heights')}: {num(H0)} m {T('en planta baja y', 'on the ground floor and')} {num(H1)} m {T('en planta alta; forjado de', 'upstairs; floor slab')} {num(SLAB)} m.",
          f"- {T('Superficie construida', 'Built area')}: {num(built)} m² ({T('planta baja', 'ground floor')} {num(area(G))} m², {T('planta alta', 'upper floor')} {num(area(U))} m²).", "",
          f"## 3. {T('Cuadro de superficies', 'Room areas')}", "",
          T("Medidas a ejes de muro, sacadas de los recintos de los planos 01 y 02.", "Measured to wall centre lines, from the rooms in plans 01 and 02."), "",
          f"| {T('Planta', 'Floor')} | {T('Recinto', 'Room')} | {T('Superficie (m²)', 'Area (m²)')} |", "|---|---|---|"]
    for fl, rooms in ((T("Baja", "Ground"), G_ROOMS), (T("Alta", "Upper"), U_ROOMS)):
        for n, p, _ in rooms: md.append(f"| {fl} | {n} | {num(area(p))} |")
    md += [f"| {T('Exterior', 'Outdoor')} | {T('Porche', 'Porch')} | {num(area(PORCH))} |",
           f"| {T('Exterior', 'Outdoor')} | {T('Terraza', 'Terrace')} | {num(area(TERRACE))} |",
           f"| | **{T('Total interior', 'Total indoor')}** | {num(g_tot + u_tot)} |", "",
           f"## 4. {T('Sistema constructivo', 'Construction')}", ""]
    for c in tree["children"]:
        md.append(f"- **{c['name']}**: " + "; ".join(i["name"][0].lower() + i["name"][1:] for i in c.get("children", [])) + ".")
    md += ["", f"## 5. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for code, n, a_ in chs: md.append(f"| {code} | {n} | {money(a_)} | {num(100 * a_ / pem, 1)} |")
    md += [f"| | **{T('Presupuesto de ejecución material', 'Construction cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Presupuesto de contrata (con gastos generales y beneficio)', 'Contract price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T(f"Repercusión: {money(pem / built)} por m² construido. Precios orientativos de la base del ejemplo.",
             f"Cost per built m²: {money(pem / built)}. Indicative prices from the sample price database."), "",
           f"## 6. {T('Plazo de ejecución', 'Construction schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables (unas {weeks} semanas), de lunes a viernes. "
             "Las fases se encadenan con vínculos fin-comienzo y comienzo-comienzo, con esperas para el fraguado del hormigón.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days (about {weeks} weeks), Monday to Friday. "
             "The phases are linked finish-to-start and start-to-start, with waits for the concrete to cure."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in tasks:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 7. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D['planos'])}: {T('diez láminas A3 en PDF, PNG y DXF', 'ten A3 sheets as PDF, PNG and DXF')}.",
           f"- {os.path.basename(D['render'])}: {T('la vista 3D del modelo (y el render con IA, si se hace)', 'the 3D model view (and the AI render, when made)')}.",
           f"- {os.path.basename(D['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D['docs'])}: {T('esta memoria y el cuadro de superficies', 'this report and the room areas table')}.",
           f"- {os.path.basename(B30)}: {T('la obra entera, que se abre con BIM30', 'the whole project, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md),
                                               "path": os.path.join(D["docs"], T("Memoria descriptiva", "Project description") + ".docx")})]
    rows = [[T("Baja", "Ground"), n, round(area(p), 2)] for n, p, _ in G_ROOMS] + [[T("Alta", "Upper"), n, round(area(p), 2)] for n, p, _ in U_ROOMS]
    rows += [[T("Exterior", "Outdoor"), T("Porche", "Porch"), round(area(PORCH), 2)], [T("Exterior", "Outdoor"), T("Terraza", "Terrace"), round(area(TERRACE), 2)],
             ["", T("Total interior", "Total indoor"), round(g_tot + u_tot, 2)], ["", T("Superficie construida", "Built area"), round(built, 2)]]
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME, "subtitle": T("Cuadro de superficies (a ejes de muro)", "Room areas (to wall centre lines)"),
                                                   "sheet": T("Superficies", "Areas"), "columns": [T("Planta", "Floor"), T("Recinto", "Room"), T("Superficie (m²)", "Area (m²)")], "rows": rows,
                                                   "path": os.path.join(D["docs"], T("Cuadro de superficies", "Room areas") + ".xlsx")}))
    srows = [[t["code"], ("" if t["level"] == 0 else "   ") + t["name"], t["duration"], fdate(t["start"]), fdate(t["finish"]),
              ", ".join(f"{p['code']} {p['type']}" + (f"+{p['lag']}" if p["lag"] else "") for p in (t.get("predecessors") or [])),
              T("Sí", "Yes") if t.get("critical") else ""] for t in tasks]
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T(f"Programación: del {fdate(sch['start'])} al {fdate(sch['finish'])}, {sch['working_days']} días laborables",
                                                                 f"Schedule: {fdate(sch['start'])} to {fdate(sch['finish'])}, {sch['working_days']} working days"),
                                                   "sheet": T("Programación", "Schedule"),
                                                   "columns": [T("Código", "Code"), T("Actividad", "Activity"), T("Días", "Days"), T("Inicio", "Start"), T("Fin", "Finish"),
                                                               T("Predecesoras", "Predecessors"), T("Crítica", "Critical")], "rows": srows,
                                                   "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xlsx")}))
    json.dump({"calls": docs}, open(os.path.join(OUT, "docs.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
