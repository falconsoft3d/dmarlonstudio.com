#!/usr/bin/env python3
"""Obra de ejemplo 8: un brazo robótico de escritorio impreso en 3D (4 ejes y pinza).

Escribe las piezas en STL (la base, el plato giratorio con sus orejas, el brazo, el antebrazo, la
muñeca, la base de la pinza y sus dos dedos, y los servos) y los guiones de la API de BIM30
(DMS_BUDGET_SCRIPT) que hacen el proyecto entero con la propia app: importar los STL (la pieza en
3D y sus vistas con las aristas ocultas quitadas), las láminas (conjunto, despiece, cada pieza,
bandejas de impresión, esquema eléctrico, alcance y lista de piezas), el presupuesto con el
filamento medido desde el volumen de cada pieza, la programación, la memoria y los cuadros, y el
conjunto exportado otra vez a STL por la app.

    python3 scripts/examples/brazo_robotico.py <carpeta de salida> <idioma es|en>            (build)
    python3 scripts/examples/brazo_robotico.py <carpeta de salida> <idioma es|en> build2     (programación y exportar)
    python3 scripts/examples/brazo_robotico.py <carpeta de salida> <idioma es|en> docs
"""
import json, math, os, struct, sys

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "ejemplo")
LANG = sys.argv[2] if len(sys.argv) > 2 else "es"
PASS = sys.argv[3] if len(sys.argv) > 3 else "build"
ES = LANG == "es"
def T(es, en): return es if ES else en

os.makedirs(OUT, exist_ok=True)
SLUG = "brazo-robotico"
NAME = T("Brazo robótico de escritorio impreso en 3D", "3D-printed desktop robot arm")

# ------------------------------------------------------------------ geometría: triángulos (mm)
def ccw_area(p):
    return sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))) / 2

def circle(cx, cy, r, n=48, a0=0.0, a1=360.0, ccw=True):
    k = n if a1 - a0 >= 360 else max(2, int(math.ceil(n * (a1 - a0) / 360)))
    full = a1 - a0 >= 360
    pts = [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / k)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / k))) for i in range(k if full else k + 1)]
    return pts if ccw else pts[::-1]

def bridge(outer, holes):
    """Un polígono con agujeros, en uno solo: cada agujero se une al contorno por un puente."""
    poly = list(outer)
    if ccw_area(poly) < 0: poly.reverse()
    hs = []
    for h in holes:
        h = list(h)
        if ccw_area(h) > 0: h.reverse()            # los agujeros, en sentido horario
        hs.append(h)
    hs.sort(key=lambda h: -max(q[0] for q in h))
    for h in hs:
        mi = max(range(len(h)), key=lambda i: h[i][0])
        m = h[mi]
        # el vértice del contorno más cercano que se ve desde m sin cortar ninguna arista
        best, bd = None, 1e300
        def cross_any(a, b):
            for i in range(len(poly)):
                c, d = poly[i], poly[(i + 1) % len(poly)]
                if c == b or d == b: continue
                if seg_x(a, b, c, d): return True
            for i in range(len(h)):
                c, d = h[i], h[(i + 1) % len(h)]
                if c == a or d == a: continue
                if seg_x(a, b, c, d): return True
            return False
        def inside_h(x, y):
            c = False
            for i in range(len(h)):
                (x1, y1), (x2, y2) = h[i], h[(i + 1) % len(h)]
                if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1): c = not c
            return c
        for right in (True, False):                 # primero los vértices a la derecha de m
            for j, q in enumerate(poly):
                if right and q[0] < m[0] - 1e-9: continue
                dd = (q[0] - m[0]) ** 2 + (q[1] - m[1]) ** 2
                if dd < bd and not cross_any(m, q) and not inside_h((m[0] + q[0]) / 2, (m[1] + q[1]) / 2): best, bd = j, dd
            if best is not None: break
        loop = h[mi:] + h[:mi] + [m]
        poly = poly[:best + 1] + loop + [poly[best]] + poly[best + 1:]
    return poly

def seg_x(a, b, c, d):
    def cr(o, p, q): return (p[0] - o[0]) * (q[1] - o[1]) - (p[1] - o[1]) * (q[0] - o[0])
    d1, d2, d3, d4 = cr(c, d, a), cr(c, d, b), cr(a, b, c), cr(a, b, d)
    return ((d1 > 1e-9 and d2 < -1e-9) or (d1 < -1e-9 and d2 > 1e-9)) and ((d3 > 1e-9 and d4 < -1e-9) or (d3 < -1e-9 and d4 > 1e-9))

def earcut(p):
    """Triángulos de un polígono en sentido antihorario (puede ser cóncavo y tener puentes)."""
    idx = list(range(len(p)))
    out = []
    def cr(a, b, c): return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    guard = 0
    while len(idx) > 3 and guard < 20000:
        guard += 1
        cut = False
        for k in range(len(idx)):
            i0, i1, i2 = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            a, b, c = p[i0], p[i1], p[i2]
            if cr(a, b, c) <= 1e-12: continue
            inside = False
            for j in idx:
                if j in (i0, i1, i2): continue
                q = p[j]
                if q == a or q == b or q == c: continue
                if cr(a, b, q) > 1e-9 and cr(b, c, q) > 1e-9 and cr(c, a, q) > 1e-9: inside = True; break
            if inside: continue
            out.append((i0, i1, i2))
            idx.pop(k)
            cut = True
            break
        if not cut: break
    if len(idx) == 3: out.append(tuple(idx))
    return out

def prism(outer, holes, z0, z1):
    """Un prisma de un contorno (con agujeros pasantes) de z0 a z1, con las normales hacia fuera."""
    tris = []
    o = list(outer)
    if ccw_area(o) < 0: o.reverse()
    cap = bridge(o, holes)
    for a, b, c in earcut(cap):
        tris.append(((cap[a][0], cap[a][1], z1), (cap[b][0], cap[b][1], z1), (cap[c][0], cap[c][1], z1)))
        tris.append(((cap[a][0], cap[a][1], z0), (cap[c][0], cap[c][1], z0), (cap[b][0], cap[b][1], z0)))
    loops = [o] + [list(reversed(h)) if ccw_area(h) > 0 else list(h) for h in holes]
    for lp in loops:
        for i in range(len(lp)):
            a, b = lp[i], lp[(i + 1) % len(lp)]
            tris.append(((a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1)))
            tris.append(((a[0], a[1], z0), (b[0], b[1], z1), (a[0], a[1], z1)))
    return tris

def box(x0, x1, y0, y1, z0, z1): return prism([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], [], z0, z1)

def stadium(L, r, n=40):
    """Un eslabón: dos semicírculos de radio r con los centros a L, el primero en (0, 0)."""
    return circle(L, 0, r, n, -90, 90) + circle(0, 0, r, n, 90, 270)

def mapf(tris, ex, ey, ez, o=(0, 0, 0)):
    """Lleva unos triángulos a otros ejes (ex, ey, ez: a dónde van x, y y z) y los mueve a o."""
    det = ex[0] * (ey[1] * ez[2] - ey[2] * ez[1]) - ex[1] * (ey[0] * ez[2] - ey[2] * ez[0]) + ex[2] * (ey[0] * ez[1] - ey[1] * ez[0])
    def f(p): return tuple(o[k] + p[0] * ex[k] + p[1] * ey[k] + p[2] * ez[k] for k in range(3))
    out = []
    for a, b, c in tris:
        out.append((f(a), f(b), f(c)) if det > 0 else (f(a), f(c), f(b)))
    return out

def move(tris, dx, dy, dz): return [tuple((p[0] + dx, p[1] + dy, p[2] + dz) for p in t) for t in tris]

def volume(tris):
    v = 0
    for a, b, c in tris:
        v += (a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0]) + a[2] * (b[0] * c[1] - b[1] * c[0])) / 6
    return v

def bounds(tris):
    xs = [p[0] for t in tris for p in t]; ys = [p[1] for t in tris for p in t]; zs = [p[2] for t in tris for p in t]
    return (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))

def write_stl(path, name, tris):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(("BIM30 " + name).encode("ascii", "replace")[:80].ljust(80, b"\0"))
        f.write(struct.pack("<I", len(tris)))
        for a, b, c in tris:
            u = (b[0] - a[0], b[1] - a[1], b[2] - a[2]); w = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
            n = (u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0])
            l = math.sqrt(sum(k * k for k in n)) or 1
            f.write(struct.pack("<12fH", n[0] / l, n[1] / l, n[2] / l, *a, *b, *c, 0))

# ------------------------------------------------------------------ las piezas, como se imprimen (mm)
SH_Z = 115.0                    # el eje del hombro
A_ARM, A_FORE = 55.0, -15.0     # la postura: el brazo sube 55° y el antebrazo baja 15°
L_ARM, L_FORE = 150.0, 130.0    # entre ejes
def part_base():
    return prism(circle(0, 0, 75, 72), [circle(0, 0, 11, 24)], 0, 35) + prism(circle(0, 0, 30, 48), [circle(0, 0, 11, 24)], 35, 45)
def cheek():   # una oreja del hombro: en el plano x-z, 8 mm de grueso
    prof = [(-35, 10), (35, 10)] + circle(0, 70, 35, 40, 0, 180)[:]
    return prof, [circle(0, 70, 5, 20)]
def part_turntable():
    t = prism(circle(0, 0, 65, 72), [circle(0, 0, 4, 16)], 0, 10)
    prof, holes = cheek()
    c = prism(prof, holes, 0, 8)
    t += mapf(c, (1, 0, 0), (0, 0, 1), (0, 1, 0), (0, 21, 0))      # y de 21 a 29
    t += mapf(c, (1, 0, 0), (0, 0, 1), (0, 1, 0), (0, -29, 0))     # y de −29 a −21
    return t
def part_link(L, r, hole, th):
    return prism(stadium(L, r), [circle(0, 0, hole, 20), circle(L, 0, hole, 20)], 0, th)
def part_arm(): return part_link(L_ARM, 20, 5, 30)
def part_forearm(): return part_link(L_FORE, 16, 4, 24)
def part_wrist(): return prism([(-20, -18), (20, -18), (20, 18), (-20, 18)], [circle(0, 0, 4, 20)], 0, 24)
def part_gripper(): return prism([(-32, -17), (32, -17), (32, 17), (-32, 17)], [circle(-20, 0, 2, 12), circle(20, 0, 2, 12)], 0, 8)
def part_finger(): return prism([(0, 0), (14, 0), (14, 12), (8, 14), (8, 50), (3, 56), (0, 50)], [], 0, 8)
def servo(w=40.0, d=20.0, h=38.0):   # el cuerpo de un servo, con sus orejas de sujeción
    return box(-w / 2, w / 2, -d / 2, d / 2, 0, h * 0.72) + box(-w / 2 - 7, w / 2 + 7, -d / 2, d / 2, h * 0.72, h * 0.8) + box(-w / 2, w / 2, -d / 2, d / 2, h * 0.8, h)

PARTS = [   # código, nombre, la pieza tal como se imprime, cuántas, color ACI
    ("P1", T("Base", "Base"), part_base, 1, 150),
    ("P2", T("Plato giratorio", "Turntable"), part_turntable, 1, 30),
    ("P3", T("Brazo", "Upper arm"), part_arm, 1, 30),
    ("P4", T("Antebrazo", "Forearm"), part_forearm, 1, 30),
    ("P5", T("Muñeca", "Wrist"), part_wrist, 1, 150),
    ("P6", T("Base de la pinza", "Gripper base"), part_gripper, 1, 150),
    ("P7", T("Dedo de la pinza", "Gripper finger"), part_finger, 2, 30),
]
PART = {c: (n, f(), q, col) for c, n, f, q, col in PARTS}

# ------------------------------------------------------------------ el conjunto montado
def d_(a): return (math.cos(math.radians(a)), 0.0, math.sin(math.radians(a)))
def n_(a): return (-math.sin(math.radians(a)), 0.0, math.cos(math.radians(a)))
def add3(a, b, k=1.0): return tuple(a[i] + b[i] * k for i in range(3))
SHOULDER = (0.0, 0.0, SH_Z)
ELBOW = add3(SHOULDER, d_(A_ARM), L_ARM)
WRIST = add3(ELBOW, d_(A_FORE), L_FORE)
def assembled(explode=0.0):
    """Las piezas en su sitio (explode: separadas a lo largo de la cadena, para el despiece)."""
    e = explode
    out = {}
    out["P1"] = PART["P1"][1]
    out["P2"] = move(PART["P2"][1], 0, 0, 45 + e)
    da, na = d_(A_ARM), n_(A_ARM)
    out["P3"] = mapf(PART["P3"][1], da, na, (0, -1, 0), add3(add3(SHOULDER, (0, 15, 2 * e), 1), da, e * 0.3))
    df, nf = d_(A_FORE), n_(A_FORE)
    el = add3(add3(ELBOW, (0, 39 + e * 0.6, 3 * e), 1), df, e * 0.3)
    out["P4"] = mapf(PART["P4"][1], df, nf, (0, -1, 0), el)
    wr = add3(add3(WRIST, (0, 39 + e * 0.6, 3 * e), 1), df, e * 1.0)
    out["P5"] = mapf(PART["P5"][1], df, nf, (0, -1, 0), add3(wr, (0, -24, 0)))
    gp = add3(add3(wr, df, 20 + e * 0.8), (0, -24 + 12 - 24, 0))
    out["P6"] = mapf(PART["P6"][1], (0, 1, 0), nf, df, add3(gp, (0, 0, 0)))
    tip = add3(gp, df, 8 + e * 0.6)
    f1 = mapf(PART["P7"][1], (0, 1, 0), df, (-nf[0], 0, -nf[2]), add3(add3(tip, (0, -31, 0)), nf, 4))
    f2 = mapf(PART["P7"][1], (0, -1, 0), df, nf, add3(add3(tip, (0, 31, 0)), nf, -4))
    out["P7"] = f1 + f2
    return out
SERVOS = []   # (bim, triángulos)
def servos():
    s = []
    big = servo()
    s.append(("MG996R", move(big, 0, 0, 6)))                                         # el de la base, dentro
    s.append(("MG996R", mapf(big, (1, 0, 0), (0, 0, 1), (0, -1, 0), (0, -29, SH_Z))))  # el del hombro, por fuera de una oreja
    da = d_(A_ARM)
    s.append(("MG996R", mapf(big, da, n_(A_ARM), (0, -1, 0), add3(ELBOW, (0, -15, 0)))))
    df = d_(A_FORE)
    s.append(("MG996R", mapf(big, df, n_(A_FORE), (0, 1, 0), add3(WRIST, (0, 39, 0)))))
    small = servo(23, 12, 29)
    gp = add3(add3(WRIST, (0, 39, 0)), df, 20)
    s.append(("SG90", mapf(small, (0, 1, 0), (-n_(A_FORE)[0], 0, -n_(A_FORE)[2]), (-df[0], 0, -df[2]), add3(add3(gp, (0, -36, 0)), n_(A_FORE), 17))))
    return s
SERVOS = servos()

DENS = 1.27e-3      # PETG: g/mm³
FILL = 0.45         # paredes, tapas y relleno del 25 %: lo que pesa de verdad cada pieza
PRINT_H_PER_G = 1 / 11.0   # unos 11 g por hora con una boquilla de 0,4 mm
def grams(code): return volume(PART[code][1]) * DENS * FILL * PART[code][2]
def hours(code): return grams(code) * PRINT_H_PER_G

# ------------------------------------------------------------------ las carpetas y los STL
D = {k: os.path.join(OUT, v) for k, v in {"planos": T("01-planos", "01-plans"), "render": "02-render", "pres": T("03-presupuesto", "03-budget"),
                                         "prog": T("04-programacion", "04-schedule"), "docs": T("05-documentos", "05-documents"), "data": T("datos", "data")}.items()}
for d in D.values(): os.makedirs(d, exist_ok=True)
STL = os.path.join(D["docs"], "STL")
B30 = os.path.join(OUT, T("Brazo robótico impreso en 3D.b30", "3D-printed robot arm.b30"))
def stl_name(code): return f"{code} {PART[code][0]}.stl"
def stl_path(code): return os.path.join(STL, stl_name(code))
ASM_STL = os.path.join(D["data"], "conjunto.stl")
EXP_STL = os.path.join(D["data"], "despiece.stl")
ASM3D = {}   # cada pieza montada, por separado (el modelo 3D)
def write_all():
    for c, (n, tris, q, col) in PART.items(): write_stl(stl_path(c), n, tris)
    asm = assembled()
    allt = []
    for c, tris in asm.items():
        write_stl(os.path.join(D["data"], "asm", c + ".stl"), PART[c][0], tris)
        allt += tris
    for i, (bim, tris) in enumerate(SERVOS):
        write_stl(os.path.join(D["data"], "asm", f"S{i + 1}.stl"), bim, tris)
        allt += tris
    write_stl(ASM_STL, NAME, allt)
    ex = assembled(60.0)
    write_stl(EXP_STL, NAME, [t for c in ex for t in ex[c]])
    return allt, ex

# ------------------------------------------------------------------ vistas: dónde cae cada una (como la app)
def proj(view, p):
    if view == "front": return p[0], p[2]
    if view == "side": return p[1], p[2]
    if view == "iso":
        r = (1 / math.sqrt(2), 1 / math.sqrt(2), 0)
        e = (1 / math.sqrt(3), -1 / math.sqrt(3), 1 / math.sqrt(3))
        up = (e[1] * r[2] - e[2] * r[1], e[2] * r[0] - e[0] * r[2], e[0] * r[1] - e[1] * r[0])
        l = math.sqrt(sum(k * k for k in up)); up = tuple(k / l for k in up)
        return p[0] * r[0] + p[1] * r[1], p[0] * up[0] + p[1] * up[1] + p[2] * up[2]
    return p[0], p[1]
def view_box(tris, view):
    us = [proj(view, p) for t in tris for p in t]
    return min(u for u, _ in us), min(w for _, w in us), max(u for u, _ in us), max(w for _, w in us)
def layout(tris, views, at, gap):
    """Las cajas de las vistas que pone la app, una a la derecha de otra (sin keep: desde 0)."""
    (lx, ly, lz), _ = bounds(tris)
    loc = move(tris, -lx, -ly, -lz)
    x = at[0]
    out = []
    for v in views:
        u0, w0, u1, w1 = view_box(loc, v)
        out.append((x, at[1], x + (u1 - u0), at[1] + (w1 - w0)))
        x += (u1 - u0) + gap
    return out, loc

# ------------------------------------------------------------------ JSON del CAD
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def layer(name, color, on=True): return {"op": "layer", "name": name, "color": color, "on": on}
def pline(pts, l, closed=True, c=None):
    e = {"t": "polyline", "p": P(pts), "l": l}
    if closed: e["cl"] = True
    if c: e["c"] = c
    return e
def line(a, b, l, c=None):
    e = {"t": "line", "p": P([a, b]), "l": l}
    if c: e["c"] = c
    return e
def text(x, y, s, h, l=None, rot=0):
    e = {"t": "text", "p": P([(x, y)]), "x": s, "h": h, "l": l or L_TXT}
    if rot: e["rot"] = rot
    return e
def circ(x, y, r, l): return {"t": "circle", "p": P([(x, y)]), "r": r, "l": l}
def arc(x, y, r, a0, a1, l): return {"t": "arc", "p": P([(x, y)]), "r": r, "a0": a0, "a1": a1, "l": l}
def dim(a, b, through, s, l=None): return {"t": "dim", "p": P([a, b, through]), "x": s, "l": l or L_DIM}
def plan(ents, layers, message=""): return {"units": "mm", "message": message, "ops": layers + [{"op": "add", "entities": ents}]}
def num(v, d=1):
    t = f"{v:,.{d}f}"
    return t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t
L_VIEW, L_TXT, L_DIM, L_AUX = T("VISTAS", "VIEWS"), T("Textos", "Text"), T("Cotas", "Dimensions"), T("Auxiliares", "Construction")
L_PART, L_SERVO, L_BED, L_WIRE = T("PIEZAS", "PARTS"), "SERVOS", T("BANDEJAS", "BEDS"), T("CABLEADO", "WIRING")
BASE_LAYERS = [layer(L_TXT, 7), layer(L_DIM, 140), layer(L_AUX, 8)]
VIEW_NAMES = {"top": T("Planta", "Top view"), "front": T("Alzado", "Front view"), "side": T("Lateral", "Side view"), "iso": T("Isométrica", "Isometric")}

PAPER_W, PAPER_H = 361.0, 218.0   # la zona de dibujo de un A3 que usa la app para elegir la escala (mm, con aire)
def fit_scale(w, h):
    """La escala que pondrá la app a un dibujo de w × h mm (la primera de la lista que cabe)."""
    for s in (1, 2, 5, 10, 20, 25, 50, 75, 100):
        if w / s <= PAPER_W and h / s <= PAPER_H: return s
    return 200
def th_paper(w, h, mm=2.6):
    """La altura de texto (mm del modelo) que sale a mm milímetros en el papel."""
    return mm * fit_scale(w, h)

def labels(boxes, views, th, extra=""):
    e = []
    for (x0, y0, x1, y1), v in zip(boxes, views):
        e.append(text(x0, y0 - th * 2.2, VIEW_NAMES[v] + extra, th))
    return e
def overall_dims(boxes, views, th, size):
    """Cotas de lo que ocupa cada vista (largo × alto), en mm."""
    e = []
    sx, sy, sz = size
    W = {"top": (sx, sy), "front": (sx, sz), "side": (sy, sz)}
    for (x0, y0, x1, y1), v in zip(boxes, views):
        if v not in W: continue
        w, h = W[v]
        e.append(dim((x0, y1), (x1, y1), (x0, y1 + th * 2.4), num(w, 0)))
        e.append(dim((x1, y0), (x1, y1), (x1 + th * 2.4, y0), num(h, 0)))
    return e

# ------------------------------------------------------------------ las láminas
SHEETS = [
    T("01 Conjunto: vistas y cotas generales", "01 Assembly: views and overall dimensions"),
    T("02 Despiece (vista explosionada)", "02 Exploded view"),
    T("03 Base y plato giratorio", "03 Base and turntable"),
    T("04 Brazo y antebrazo", "04 Upper arm and forearm"),
    T("05 Muñeca y pinza", "05 Wrist and gripper"),
    T("06 Bandejas de impresión", "06 Print beds"),
    T("07 Esquema eléctrico", "07 Wiring diagram"),
    T("08 Alcance y espacio de trabajo", "08 Reach and work envelope"),
    T("09 Lista de piezas y materiales", "09 Parts and materials list"),
]
P_ASM, P_EXP, P_BASE, P_ARMS, P_GRIP, P_BED, P_WIRE, P_REACH, P_BOM, P_MODEL = range(10)
MODEL_NAME = T("Modelo 3D (piezas montadas)", "3D model (assembled parts)")

def stl_call(index, path, views, at, gap, layer_, name, plan_name=None, keep=False, color=None):
    b = {"path": path, "units": "mm", "views": views, "at": [round(at[0], 3), round(at[1], 3)], "gap": gap, "layer": layer_, "name": name}
    if plan_name: b["plan_name"] = plan_name; b["plan_units"] = "mm"
    if keep: b["keep_position"] = True
    if color: b["color"] = color
    return b

def sheet_parts(index, codes, title, gap=25.0):
    """Una lámina de piezas: una fila por pieza con su planta, alzado, lateral e isométrica."""
    calls, ents = [], []
    y = 0.0
    first = True
    rows = []
    for c in codes:
        name, tris, q, col = PART[c]
        views = ["top", "front", "side", "iso"]
        boxes, loc = layout(tris, views, (0, 0), gap)
        h = max(b[3] - b[1] for b in boxes)
        rows.append((c, boxes, h, loc))
    # la altura del texto sale de la escala, y la de las filas, del texto: dos vueltas bastan
    th = 5.0
    for _ in range(3):
        row_gap = th * 13
        total = sum(r[2] for r in rows) + row_gap * (len(rows) - 1)
        wide = max(r[1][-1][2] for r in rows) + th * 4
        th = th_paper(wide, total + th * 14)
    row_gap = th * 13
    total = sum(r[2] for r in rows) + row_gap * (len(rows) - 1)
    y = total
    for c, boxes, h, loc in rows:
        y -= h
        at = (0.0, y)
        boxes = [(b[0], b[1] + y, b[2], b[3] + y) for b in boxes]
        calls.append(("POST", f"/api/v1/plans/{index}/stl", stl_call(index, stl_path(c), ["top", "front", "side", "iso"], at, gap, L_VIEW, PART[c][0],
                                                                      plan_name=title if first else None, color=PART[c][3])))
        first = False
        (lx, ly, lz), (hx, hy, hz) = bounds(loc)
        ents += labels(boxes, ["top", "front", "side", "iso"], th)
        ents += overall_dims(boxes, ["top", "front", "side", "iso"], th, (hx - lx, hy - ly, hz - lz))
        g = grams(c) / PART[c][2]
        ents.append(text(boxes[0][0], boxes[0][3] + th * 5.2, f"{c} · {PART[c][0]}" + (f"  (× {PART[c][2]})" if PART[c][2] > 1 else ""), th * 1.5))
        ents.append(text(boxes[0][0], boxes[0][1] - th * 4.6,
                         T(f"PETG, relleno 25 %: {num(volume(PART[c][1]) / 1000, 1)} cm³ de pieza, {num(g, 0)} g, {num(g * PRINT_H_PER_G, 1)} h de impresión",
                           f"PETG, 25 % infill: {num(volume(PART[c][1]) / 1000, 1)} cm³ solid, {num(g, 0)} g, {num(g * PRINT_H_PER_G, 1)} h of printing"), th * 0.9))
        y -= row_gap
    return calls, ents, th

def sheet_asm(allt):
    views = ["top", "front", "side", "iso"]
    gap = 90.0
    boxes, loc = layout(allt, views, (0, 0), gap)
    (lx, ly, lz), (hx, hy, hz) = bounds(allt)
    th = th_paper(boxes[-1][2] + 40, max(b[3] for b in boxes) + 120)
    e = labels(boxes, views, th) + overall_dims(boxes, views, th, (hx - lx, hy - ly, hz - lz))
    # los ejes en el alzado: hombro, codo y muñeca
    fx, fy = boxes[1][0] - lx, boxes[1][1] - lz
    for nm, p in ((T("Hombro", "Shoulder"), SHOULDER), (T("Codo", "Elbow"), ELBOW), (T("Muñeca", "Wrist"), WRIST)):
        x, y = fx + p[0], fy + p[2]
        e.append(circ(x, y, th * 0.3, L_AUX))
        e.append(line((x - th, y), (x + th, y), L_AUX))
        e.append(line((x, y - th), (x, y + th), L_AUX))
        e.append(text(x + th * 0.9, y + th * 0.6, nm, th * 0.9))
    e.append(text(boxes[0][0], max(b[3] for b in boxes) + th * 7.5, NAME, th * 1.8))
    e.append(text(boxes[0][0], max(b[3] for b in boxes) + th * 4.2,
                  T(f"4 ejes y pinza · alcance {num(L_ARM + L_FORE + 60, 0)} mm · carga 250 g · PETG impreso en 3D · 5 servos",
                    f"4 axes and gripper · {num(L_ARM + L_FORE + 60, 0)} mm reach · 250 g payload · 3D-printed PETG · 5 servos"), th))
    c = [("POST", f"/api/v1/plans/{P_ASM}/stl", stl_call(P_ASM, ASM_STL, views, (0, 0), gap, L_VIEW, T("Conjunto", "Assembly"), plan_name=SHEETS[0]))]
    c.append(("POST", f"/api/v1/plans/{P_ASM}/draw", {"json": plan(e, BASE_LAYERS)}))
    return c

def sheet_exploded(ex):
    allt = [t for k in ex for t in ex[k]]
    (lx, ly, lz), _ = bounds(allt)
    boxes, loc = layout(allt, ["iso"], (0, 0), 0)
    u0, w0, _, _ = view_box(loc, "iso")
    th = th_paper(boxes[0][2] + 420, boxes[0][3] + 90)
    e = [text(0, boxes[0][3] + th * 6, T("Vista explosionada del brazo: las piezas impresas en orden de montaje", "Exploded view of the arm: the printed parts in assembly order"), th * 1.4)]
    # globos: cada pieza, en el centro de su caja proyectada
    for c, tris in ex.items():
        loc_t = move(tris, -lx, -ly, -lz)
        us = [proj("iso", p) for t in loc_t for p in t]
        cu = sum(u for u, _ in us) / len(us) - u0
        cw = max(w for _, w in us) - w0
        rb = th * 1.25
        bx, by = cu, cw + rb * 2.4
        e.append(circ(bx, by, rb, L_TXT))
        e.append(text(bx - th * 0.7, by - th * 0.45, c, th * 0.9))
        e.append(line((bx, by - rb), (cu, cw - 4), L_TXT))
    lx0 = boxes[0][2] + th * 8
    e.append(text(lx0, boxes[0][3] - th, T("Piezas", "Parts"), th * 1.2))
    for i, (c, n, f, q, col) in enumerate(PARTS):
        e.append(text(lx0, boxes[0][3] - th * 3.4 - i * th * 2, f"{c}  {n}" + (f" (× {q})" if q > 1 else ""), th))
    e.append(text(lx0, boxes[0][3] - th * 4.4 - len(PARTS) * th * 2, T("Servos: 4 × MG996R y 1 × SG90 (gris)", "Servos: 4 × MG996R and 1 × SG90 (grey)"), th))
    return [("POST", f"/api/v1/plans/{P_EXP}/stl", stl_call(P_EXP, EXP_STL, ["iso"], (0, 0), 0, L_VIEW, T("Despiece", "Exploded"), plan_name=SHEETS[1])),
            ("POST", f"/api/v1/plans/{P_EXP}/draw", {"json": plan(e, BASE_LAYERS)})]

BED = 220.0
BEDS = [   # bandeja: (pieza, x, y de su esquina)
    [("P1", 10, 10), ("P7", 172, 12), ("P7", 172, 102)],
    [("P2", 10, 10), ("P5", 150, 20), ("P6", 140, 150)],
    [("P3", 25, 20), ("P4", 30, 110)],
]
def bed_hours(b): return sum(hours(c) / PART[c][2] for c, _, _ in b)
def bed_grams(b): return sum(grams(c) / PART[c][2] for c, _, _ in b)
def sheet_beds():
    calls, e = [], []
    BG = 80.0
    th = th_paper(3 * BED + 2 * BG, BED + 130, 2.4)
    for i, b in enumerate(BEDS):
        ox = i * (BED + BG)
        e.append(pline([(ox, 0), (ox + BED, 0), (ox + BED, BED), (ox, BED)], L_BED))
        for k in range(1, 11):
            e.append(line((ox + k * 20, 0), (ox + k * 20, BED), L_AUX, 254))
            e.append(line((ox, k * 20), (ox + BED, k * 20), L_AUX, 254))
        e.append(text(ox, BED + th * 1.2, T(f"Bandeja {i + 1}", f"Bed {i + 1}"), th * 1.4))
        e.append(text(ox, -th * 2.2, T(f"{num(bed_grams(b), 0)} g de PETG · {num(bed_hours(b), 1)} h", f"{num(bed_grams(b), 0)} g of PETG · {num(bed_hours(b), 1)} h"), th))
        seen = []
        for c, _, _ in b:
            if c not in seen: seen.append(c)
        for k, c in enumerate(seen):
            n = sum(1 for cc, _, _ in b if cc == c)
            e.append(text(ox, -th * (4.0 + 1.6 * k), f"{c} {PART[c][0]}" + (f" (× {n})" if n > 1 else ""), th * 0.9))
    e.append(text(0, BED + th * 4.2, T(f"Tres bandejas de {num(BED, 0)} × {num(BED, 0)} mm, capa de 0,2 mm, boquilla de 0,4 mm, PETG a 240 °C, cama a 80 °C",
                                     f"Three {num(BED, 0)} × {num(BED, 0)} mm beds, 0.2 mm layers, 0.4 mm nozzle, PETG at 240 °C, bed at 80 °C"), th * 1.2))
    calls.append(("POST", f"/api/v1/plans/{P_BED}/draw", {"name": SHEETS[5], "json": plan(e, BASE_LAYERS + [layer(L_BED, 5)])}))
    for i, b in enumerate(BEDS):
        ox = i * (BED + BG)
        for c, x, y in b:
            calls.append(("POST", f"/api/v1/plans/{P_BED}/stl", stl_call(P_BED, stl_path(c), ["top"], (ox + x, y), 0, L_VIEW, PART[c][0], color=PART[c][3])))
    return calls

def sheet_wiring():
    th = 5.0
    e = []
    def blk(x, y, w, h, title, lines_):
        e.append(pline([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], L_WIRE))
        e.append(text(x + 4, y + h - th * 1.8, title, th * 1.1))
        for k, s in enumerate(lines_): e.append(text(x + 4, y + h - th * 3.8 - k * th * 1.7, s, th * 0.8))
    blk(0, 120, 90, 60, T("Fuente 6 V · 10 A", "6 V · 10 A power supply"), [T("230 V CA → 6 V CC", "230 V AC → 6 V DC"), T("con interruptor y fusible", "with switch and fuse")])
    blk(150, 110, 110, 80, "Arduino Nano", [T("USB al ordenador", "USB to the computer"), "I2C: A4 (SDA), A5 (SCL)", T("5 V desde el PCA9685", "5 V from the PCA9685")])
    blk(320, 90, 120, 120, T("Controlador PCA9685", "PCA9685 driver"), [T("16 canales PWM, 50 Hz", "16 PWM channels, 50 Hz"), T("V+ 6 V para los servos", "V+ 6 V for the servos"),
                                                                       T("canales 0 a 4", "channels 0 to 4")])
    names = [T("S1 Base (MG996R)", "S1 Base (MG996R)"), T("S2 Hombro (MG996R)", "S2 Shoulder (MG996R)"), T("S3 Codo (MG996R)", "S3 Elbow (MG996R)"),
             T("S4 Muñeca (MG996R)", "S4 Wrist (MG996R)"), T("S5 Pinza (SG90)", "S5 Gripper (SG90)")]
    for k, n in enumerate(names):
        y = 250 - k * 52
        blk(520, y - 20, 120, 36, n, [T(f"canal {k} · señal, 6 V y GND", f"channel {k} · signal, 6 V and GND")])
        for j, (dy, col) in enumerate(((10, 30), (0, 1), (-10, 250))):   # señal (naranja), +6 V (rojo) y GND (negro)
            e.append(pline([(440, 150 + (k - 2) * 12 + dy * 0.35), (480 + j * 8, 150 + (k - 2) * 12 + dy * 0.35), (480 + j * 8, y + dy * 0.6), (520, y + dy * 0.6)], L_WIRE, False, col))
    e.append(pline([(90, 160), (120, 160), (120, 225), (420, 225), (420, 210)], L_WIRE, False, 1))   # +6 V al PCA9685, por arriba
    e.append(pline([(90, 140), (110, 140), (110, 80), (380, 80), (380, 90)], L_WIRE, False, 250))    # GND común
    e.append(pline([(260, 160), (320, 160)], L_WIRE, False, 5))                                      # I2C
    e.append(pline([(260, 140), (320, 140)], L_WIRE, False, 3))
    e.append(text(270, 166, "SDA", th * 0.8)); e.append(text(270, 128, "SCL", th * 0.8))
    e.append(text(0, 300, T("Esquema eléctrico: alimentación, control por I2C y los cinco servos", "Wiring diagram: power, I2C control and the five servos"), th * 1.6))
    e.append(text(0, 40, T("Rojo: +6 V · negro: GND · naranja: señal PWM · azul y verde: I2C. Sección de los cables de potencia: 0,75 mm².",
                           "Red: +6 V · black: GND · orange: PWM signal · blue and green: I2C. Power wire section: 0.75 mm²."), th * 0.9))
    e.append(text(0, 26, T("Consumo de pico: 5 servos × 1,8 A ≈ 9 A, por eso la fuente de 10 A; el Arduino no alimenta los servos.",
                           "Peak draw: 5 servos × 1.8 A ≈ 9 A, hence the 10 A supply; the Arduino does not power the servos."), th * 0.9))
    return [("POST", f"/api/v1/plans/{P_WIRE}/draw", {"name": SHEETS[6], "json": plan(e, BASE_LAYERS + [layer(L_WIRE, 5)])})]

def sheet_reach(allt):
    boxes, loc = layout(allt, ["front"], (0, 0), 0)
    (lx, ly, lz), _ = bounds(allt)
    ox, oy = -lx, -lz
    sx, sy = ox + SHOULDER[0], oy + SHOULDER[2]
    R = L_ARM + L_FORE + 60
    th = th_paper(2 * R + 60, 1.6 * R + 60)
    e = [arc(sx, sy, R, -30, 210, L_AUX), arc(sx, sy, L_ARM - L_FORE + 30, -30, 210, L_AUX),
         line((sx - R - 30, oy), (sx + R + 30, oy), L_AUX), circ(sx, sy, 4, L_AUX),
         dim((sx, sy), (sx + R * math.cos(math.radians(30)), sy + R * math.sin(math.radians(30))), (sx + 20, sy + 60), num(R, 0)),
         text(sx + R * 0.62, sy + R * 0.86, T("Alcance máximo", "Maximum reach"), th),
         text(sx - (L_ARM - L_FORE + 30) - th * 5, sy + (L_ARM - L_FORE + 30) + th * 0.5, T("Mínimo", "Minimum"), th * 0.9),
         text(sx - R, sy + R + th * 4.2, T("Espacio de trabajo en el plano del brazo", "Work envelope in the arm's plane"), th * 1.4),
         text(sx - R, sy + R + th * 2.0, T(f"De {num(L_ARM - L_FORE + 30, 0)} a {num(R, 0)} mm del hombro; el giro de la base da 270°",
                                           f"{num(L_ARM - L_FORE + 30, 0)} to {num(R, 0)} mm from the shoulder; the base turns 270°"), th)]
    return [("POST", f"/api/v1/plans/{P_REACH}/stl", stl_call(P_REACH, ASM_STL, ["front"], (0, 0), 0, L_VIEW, T("Conjunto", "Assembly"), plan_name=SHEETS[7])),
            ("POST", f"/api/v1/plans/{P_REACH}/draw", {"json": plan(e, BASE_LAYERS)})]

BOM = [   # código, cantidad, descripción
    ("MG996R", 4, T("Servo MG996R, 11 kg·cm, piñones metálicos", "MG996R servo, 11 kg·cm, metal gears")),
    ("SG90", 1, T("Microservo SG90 (pinza)", "SG90 micro servo (gripper)")),
    ("6008", 1, T("Rodamiento 6008-2RS bajo el plato giratorio", "6008-2RS bearing under the turntable")),
    ("NANO", 1, "Arduino Nano (ATmega328P)"),
    ("PCA", 1, T("Controlador de servos PCA9685 (I2C)", "PCA9685 servo driver (I2C)")),
    ("PSU", 1, T("Fuente 6 V · 10 A", "6 V · 10 A power supply")),
    ("M3", 40, T("Tornillos M3 × 12 con tuerca", "M3 × 12 screws with nuts")),
    ("M4", 6, T("Ejes M4 × 40 con tuerca autoblocante", "M4 × 40 pins with lock nuts")),
]
def sheet_bom():
    th = 6.0
    e = [text(0, 300, T("Lista de piezas impresas y de compra", "Printed and bought parts list"), th * 1.8)]
    cols = [0, 40, 230, 280, 350, 420]
    y = 270
    hdr = [T("Código", "Code"), T("Pieza", "Part"), T("Cant.", "Qty"), "cm³", "g", "h"]
    for x, s in zip(cols, hdr): e.append(text(x, y, s, th * 1.05))
    e.append(line((0, y - 5), (470, y - 5), L_TXT))
    y -= 20
    for c, n, f, q, col in PARTS:
        row = [c, n, str(q), num(volume(PART[c][1]) * q / 1000, 1), num(grams(c), 0), num(hours(c), 1)]
        for x, s in zip(cols, row): e.append(text(x, y, s, th))
        y -= 16
    tot_g = sum(grams(c) for c in PART); tot_h = sum(hours(c) for c in PART)
    e.append(line((0, y + 10), (470, y + 10), L_TXT))
    for x, s in zip(cols, ["", T("Total impreso (PETG, relleno 25 %)", "Total printed (PETG, 25 % infill)"), str(sum(p[3] for p in PARTS)), "", num(tot_g, 0), num(tot_h, 1)]):
        e.append(text(x, y, s, th))
    y -= 40
    e.append(text(0, y, T("Componentes de compra", "Bought components"), th * 1.2))
    y -= 20
    for c, q, n in BOM:
        e.append(text(0, y, c, th)); e.append(text(40, y, n, th)); e.append(text(420, y, str(q), th))
        y -= 16
    return [("POST", f"/api/v1/plans/{P_BOM}/draw", {"name": SHEETS[8], "json": plan(e, BASE_LAYERS)})]

def model_calls():
    """El modelo 3D: cada pieza montada en su sitio (y los servos), en planta: lo que se ve en 3D y lo que se mide."""
    c = []
    first = True
    for code in PART:
        c.append(("POST", f"/api/v1/plans/{P_MODEL}/stl", stl_call(P_MODEL, os.path.join(D["data"], "asm", code + ".stl"), ["top"], (0, 0), 0, L_PART, PART[code][0],
                                                                       plan_name=MODEL_NAME if first else None, keep=True, color=PART[code][3])))
        first = False
    for i, (bim, _) in enumerate(SERVOS):
        c.append(("POST", f"/api/v1/plans/{P_MODEL}/stl", stl_call(P_MODEL, os.path.join(D["data"], "asm", f"S{i + 1}.stl"), ["top"], (0, 0), 0, L_SERVO, bim, keep=True, color=8)))
    return c

# ------------------------------------------------------------------ el presupuesto
R = {}
def res(code, kind, es, en, unit, price): R[code] = (kind, T(es, en), unit, price)
res("MT.PETG", "material", "Filamento PETG 1,75 mm (bobina de 1 kg)", "1.75 mm PETG filament (1 kg spool)", "kg", 24.00)
res("EQ.IMP", "equipment", "Impresora 3D FDM de 220 × 220 mm: amortización, mantenimiento y electricidad", "220 × 220 mm FDM 3D printer: depreciation, upkeep and power", "h", 0.65)
res("MO.TIM", "labor", "Técnico de impresión 3D (preparación y posprocesado)", "3D printing technician (setup and post-processing)", "h", 22.00)
res("MO.MEC", "labor", "Técnico de montaje mecánico y electrónico", "Mechanical and electronics assembly technician", "h", 24.00)
res("MO.PRG", "labor", "Ingeniero de programación y calibración", "Programming and calibration engineer", "h", 35.00)
res("MT.MG996", "material", "Servo MG996R 11 kg·cm con piñones metálicos", "MG996R 11 kg·cm metal-gear servo", "ud", 7.90)
res("MT.SG90", "material", "Microservo SG90 9 g", "SG90 9 g micro servo", "ud", 2.50)
res("MT.6008", "material", "Rodamiento 6008-2RS", "6008-2RS bearing", "ud", 8.50)
res("MT.NANO", "material", "Placa Arduino Nano con cable USB", "Arduino Nano board with USB cable", "ud", 12.50)
res("MT.PCA", "material", "Controlador de servos PCA9685 de 16 canales", "16-channel PCA9685 servo driver", "ud", 6.90)
res("MT.PSU", "material", "Fuente de alimentación 6 V · 10 A con interruptor", "6 V · 10 A power supply with switch", "ud", 18.90)
res("MT.CAB", "material", "Cables, conectores Dupont, extensiones de servo y bridas", "Wires, Dupont connectors, servo extensions and ties", "ud", 9.40)
res("MT.TOR", "material", "Tornillería M3 y M4, tuercas autoblocantes e insertos térmicos", "M3 and M4 screws, lock nuts and heat-set inserts", "ud", 7.80)
res("MT.PIE", "material", "Pies de goma antideslizantes", "Non-slip rubber feet", "ud", 0.60)
res("%MA", "percent", "Medios auxiliares", "Ancillary means", "%", 0)

CH = [
    ("01", T("Piezas impresas en 3D", "3D-printed parts")),
    ("02", T("Motores y transmisión", "Motors and drive")),
    ("03", T("Electrónica y cableado", "Electronics and wiring")),
    ("04", T("Tornillería y accesorios", "Fasteners and accessories")),
    ("05", T("Montaje, programación y pruebas", "Assembly, programming and testing")),
]
ITEMS = []
def item(code, ch, es, en, unit, bd, meas):
    ITEMS.append(dict(code=code, ch=ch, name=T(es, en), unit=unit, bd=bd, meas=meas))
KG_M3 = DENS * FILL * 1e9 / 1000   # kg por m³ de pieza (densidad × relleno)
def me_part(code):
    n, _, q, _ = PART[code]
    return {"plan": P_MODEL, "layer": L_PART, "bim": n, "measure": "volume", "factor": round(KG_M3, 4),
            "comment": T(f"{code} {n}: volumen de la malla × {num(DENS * 1000, 2)} g/cm³ × {num(FILL * 100, 0)} %",
                         f"{code} {n}: mesh volume × {num(DENS * 1000, 2)} g/cm³ × {num(FILL * 100, 0)} %")}
def me_count(bim, comment):
    return {"plan": P_MODEL, "layer": L_SERVO, "bim": bim, "measure": "count", "comment": comment}
def mn(comment, n=None, length=None):
    d = {"comment": comment}
    if n is not None: d["n"] = n
    if length is not None: d["length"] = length
    return d
item("01.001", "01", "Impresión 3D en PETG de las piezas estructurales (relleno 25 %, capa 0,2 mm), con soportes, purga y posprocesado",
     "3D printing of the structural parts in PETG (25 % infill, 0.2 mm layers), with supports, purge and post-processing", "kg",
     [("MT.PETG", 1.08), ("EQ.IMP", 1000 * PRINT_H_PER_G), ("MO.TIM", 1.5)],
     [me_part(c) for c in ("P1", "P2", "P3", "P4", "P5", "P6", "P7")])
item("01.002", "01", "Insertos roscados M3 colocados en caliente en las piezas impresas", "M3 heat-set inserts fitted into the printed parts", "ud",
     [("MO.TIM", 0.05)], [mn(T("Base (6), plato (6), muñeca (4), pinza (4)", "Base (6), turntable (6), wrist (4), gripper (4)"), 20)])
item("02.001", "02", "Servo MG996R montado en su alojamiento, con su brazo y tornillos", "MG996R servo fitted in its housing, with horn and screws", "ud",
     [("MT.MG996", 1), ("MO.MEC", 0.25)], [me_count("MG996R", T("Base, hombro, codo y muñeca (modelo 3D)", "Base, shoulder, elbow and wrist (3D model)"))])
item("02.002", "02", "Microservo SG90 de la pinza", "SG90 gripper micro servo", "ud", [("MT.SG90", 1), ("MO.MEC", 0.2)],
     [me_count("SG90", T("Pinza (modelo 3D)", "Gripper (3D model)"))])
item("02.003", "02", "Rodamiento del giro de la base, encajado a presión", "Base turning bearing, press-fitted", "ud", [("MT.6008", 1), ("MO.MEC", 0.3)],
     [mn(T("Bajo el plato giratorio", "Under the turntable"), 1)])
item("03.001", "03", "Placa Arduino Nano con su programa", "Arduino Nano board with its firmware", "ud", [("MT.NANO", 1), ("MO.MEC", 0.2)], [mn(T("Control", "Control"), 1)])
item("03.002", "03", "Controlador PCA9685 conectado por I2C", "PCA9685 driver connected over I2C", "ud", [("MT.PCA", 1), ("MO.MEC", 0.3)], [mn(T("Cinco canales de servo", "Five servo channels"), 1)])
item("03.003", "03", "Fuente de alimentación 6 V · 10 A con interruptor y fusible", "6 V · 10 A power supply with switch and fuse", "ud", [("MT.PSU", 1), ("MO.MEC", 0.3)], [mn(T("Lámina 07", "Sheet 07"), 1)])
item("03.004", "03", "Cableado de servos, alimentación e I2C, con extensiones y bridas", "Servo, power and I2C wiring, with extensions and ties", "ud",
     [("MT.CAB", 1), ("MO.MEC", 1.2), ("%MA", 3)], [mn(T("Según el esquema (lámina 07)", "As per the diagram (sheet 07)"), 1)])
item("04.001", "04", "Tornillería, ejes M4 y tuercas autoblocantes", "Screws, M4 pins and lock nuts", "ud", [("MT.TOR", 1)], [mn(T("Juego completo", "Full set"), 1)])
item("04.002", "04", "Pies de goma antideslizantes bajo la base", "Non-slip rubber feet under the base", "ud", [("MT.PIE", 1), ("MO.MEC", 0.02)], [mn(T("Base", "Base"), 4)])
item("05.001", "05", "Montaje mecánico del brazo: ejes, servos, rodamiento y pinza", "Mechanical assembly of the arm: pins, servos, bearing and gripper", "h",
     [("MO.MEC", 1)], [mn(T("Montaje en orden (lámina 02)", "Assembly in order (sheet 02)"), 3.5)])
item("05.002", "05", "Programación: cinemática inversa, posiciones de reposo y límites de cada eje", "Programming: inverse kinematics, rest positions and joint limits", "h",
     [("MO.PRG", 1)], [mn(T("Programa del Arduino y aplicación de control", "Arduino firmware and control app"), 6)])
item("05.003", "05", "Calibración de los servos y pruebas de carga (250 g) y de repetibilidad", "Servo calibration and payload (250 g) and repeatability tests", "h",
     [("MO.PRG", 1)], [mn(T("Pruebas con ficha", "Tests with checklist"), 2.5)])

# ------------------------------------------------------------------ el guion
def call(method, path, body=None, save=None):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    if save: c["save"] = save
    return c

def build():
    allt, ex = write_all()
    calls = [call("POST", "/api/v1/projects", {"new": NAME})]
    for m, p, b in sheet_asm(allt): calls.append(call(m, p, b))
    for m, p, b in sheet_exploded(ex): calls.append(call(m, p, b))
    for idx, codes, title in ((P_BASE, ["P1", "P2"], SHEETS[2]), (P_ARMS, ["P3", "P4"], SHEETS[3]), (P_GRIP, ["P5", "P6", "P7"], SHEETS[4])):
        cs, ents, th = sheet_parts(idx, codes, title)
        for m, p, b in cs: calls.append(call(m, p, b))
        calls.append(call("POST", f"/api/v1/plans/{idx}/draw", {"json": plan(ents, BASE_LAYERS)}))
    for m, p, b in sheet_beds(): calls.append(call(m, p, b))
    for m, p, b in sheet_wiring(): calls.append(call(m, p, b))
    for m, p, b in sheet_reach(allt): calls.append(call(m, p, b))
    for m, p, b in sheet_bom(): calls.append(call(m, p, b))
    for m, p, b in model_calls(): calls.append(call(m, p, b))
    calls.append(call("GET", f"/api/v1/plans/{P_MODEL}/stl", save=os.path.join(D["data"], "meshes.json")))
    for p in (P_BASE, P_ARMS, P_GRIP):   # las piezas como se imprimen: su tamaño
        calls.append(call("GET", f"/api/v1/plans/{p}/stl", save=os.path.join(D["data"], f"meshes-{p}.json")))
    for code, name in CH:
        calls.append(call("POST", "/api/v1/chapters", {"name": name, "code": code}))
    made = set()
    for it in ITEMS:
        calls.append(call("POST", "/api/v1/items", {"chapter": it["ch"], "code": it["code"], "name": it["name"], "unit": it["unit"], "quantity": 0}))
        for rc, q in it["bd"]:
            kind, rname, unit, price = R[rc]
            body = {"code": rc, "quantity": round(q, 4)}
            if rc not in made: body.update({"kind": kind, "name": rname, "unit": unit, "price": price}); made.add(rc)
            calls.append(call("POST", f"/api/v1/items/{it['code']}/resources", body))
        for m in it["meas"]:
            calls.append(call("POST", f"/api/v1/items/{it['code']}/measurements", dict(m, chapter=it["ch"])))
    calls.append(call("POST", "/api/v1/save", {"path": B30}))
    calls.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree-pre.json")))
    return calls

def walk(n, out):
    if n.get("children"):
        for c in n["children"]: walk(c, out)
    else: out[n["code"]] = n

def build2():
    tree = json.load(open(os.path.join(D["data"], "tree-pre.json")))
    q = {}
    walk(tree, q)
    kg = q["01.001"]["quantity"]
    c2 = [call("POST", "/api/v1/projects", {"path": B30})]
    c2.append(call("PATCH", "/api/v1/schedule", {"start": "2027-01-11", "week": "1111100", "hours_per_day": 8, "crew": 1}))
    print_days = max(2, math.ceil(sum(bed_hours(b) for b in BEDS) / 16))   # la impresora trabaja unas 16 h al día
    S = {
        "01.001": (print_days, []), "01.002": (1, [("01.001", "FS", 0)]),
        "02.001": (5, []), "02.002": (5, []), "02.003": (5, []),            # el pedido de los componentes: 5 días
        "03.001": (5, []), "03.002": (5, []), "03.003": (5, []), "03.004": (1, [("05.001", "FS", 0)]),
        "04.001": (3, []), "04.002": (1, [("05.001", "SS", 0)]),
        "05.001": (1, [("01.002", "FS", 0), ("02.001", "FS", 0), ("02.003", "FS", 0), ("04.001", "FS", 0)]),
        "05.002": (2, [("03.004", "FS", 0)]), "05.003": (1, [("05.002", "FS", 0)]),
    }
    for it in ITEMS:
        if it["code"] not in S: continue
        d, ps = S[it["code"]]
        c2.append(call("PATCH", f"/api/v1/schedule/{it['code']}", {"duration": d, "predecessors": [{"code": p, "type": t, "lag": l} for p, t, l in ps]}))
    c2.append(call("POST", "/api/v1/save", {"path": B30}))
    n = len(SHEETS)
    c2.append(call("POST", "/api/v1/export", {"format": "plans-pdf", "plans": list(range(n)), "path": os.path.join(D["planos"], T("Planos", "Plans") + ".pdf")}))
    for i, name in enumerate(SHEETS):
        c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": i, "dpi": 120, "number": f"{i + 1:02d}/{n:02d}", "path": os.path.join(D["planos"], "png", f"{i + 1:02d}.png")}))
        c2.append(call("POST", "/api/v1/export", {"format": "dxf", "plan": i, "path": os.path.join(D["planos"], "dxf", name + ".dxf")}))
    # el conjunto, otra vez a STL desde la app (las piezas montadas y los servos)
    c2.append(call("POST", f"/api/v1/plans/{P_MODEL}/stl/export", {"path": os.path.join(STL, T("Conjunto montado (exportado por BIM30).stl", "Assembled arm (exported by BIM30).stl"))},
                   save=os.path.join(D["data"], "export.json")))
    pres = T("Presupuesto", "Budget")
    for fmt_, ext in [("pdf", "pdf"), ("report-xlsx", "xlsx"), ("bc3", "bc3"), ("docx", "docx"), ("pptx", "pptx"), ("apu-pdf", "pdf")]:
        nm = pres + (T(" (análisis de precios)", " (unit price analysis)") if fmt_ == "apu-pdf" else T(" (informe)", " (report)") if fmt_ == "report-xlsx" else "")
        c2.append(call("POST", "/api/v1/export", {"format": fmt_, "path": os.path.join(D["pres"], nm + "." + ext)}))
    c2.append(call("POST", "/api/v1/export", {"format": "xlsx", "path": os.path.join(D["pres"], pres + " (BIM30 Excel).xlsx")}))
    c2.append(call("POST", "/api/v1/export", {"format": "schedule-xml", "path": os.path.join(D["prog"], T("Programación", "Schedule") + ".xml")}))
    for it in ITEMS:   # el presupuesto enlazado con el modelo: la lámina del conjunto con las piezas de la partida resaltadas
        if not any("plan" in m for m in it["meas"]): continue
        c2.append(call("GET", f"/api/v1/items/{it['code']}", save=os.path.join(D["data"], "items", it["code"] + ".json")))
        c2.append(call("POST", "/api/v1/export", {"format": "plan-png", "plan": P_MODEL, "item": it["code"], "dpi": 100,
                                                  "path": os.path.join(D["data"], "items", f"{it['code']}-{P_MODEL + 1:02d}.png")}))
    c2.append(call("GET", "/api/v1/schedule", save=os.path.join(D["data"], "schedule.json")))
    c2.append(call("GET", "/api/v1/tree?depth=3", save=os.path.join(D["data"], "tree.json")))
    c2.append(call("POST", "/api/v1/render", {"plan": P_MODEL, "yaw": -35, "pitch": 22, "zoom": 1.25,
                                              "snapshot": os.path.join(D["render"], T("Vista 3D del brazo", "3D view of the arm") + ".png")}))
    c2.append(call("GET", "/api/v1/project", save=os.path.join(D["data"], "project.json")))
    c2.append(call("GET", "/api/v1/plans", save=os.path.join(D["data"], "plans.json")))
    return c2

meta = {"slug": SLUG, "name": NAME, "lang": LANG, "b30": B30, "dirs": D, "plans": SHEETS + [MODEL_NAME], "script": "brazo_robotico.py", "show_plans": len(SHEETS),
        "about": T("Un brazo robótico de escritorio de 4 ejes y pinza, con sus piezas impresas en 3D en PETG, diseñado para este ejemplo:\nlas piezas (en STL), los planos, el presupuesto y la programación son propios.",
                   "A 4-axis desktop robot arm with a gripper, its parts 3D-printed in PETG, designed for this example:\nthe parts (as STL), the drawings, the budget and the schedule are our own."),
        "plans_text": T("nueve láminas A3 (conjunto, despiece, cada pieza en cuatro vistas, bandejas de impresión, esquema eléctrico, alcance y lista de piezas): PDF de todas, cada una en PNG y en DXF",
                        "nine A3 sheets (assembly, exploded view, every part in four views, print beds, wiring, reach and parts list): a PDF of them all, and each one as PNG and DXF"),
        "docs_text": T("la memoria (Word), la lista de piezas (Excel) y las piezas en STL para imprimirlas", "the report (Word), the parts list (Excel) and the parts as STL to print them"),
        "built": {"parts": sum(p[3] for p in PARTS)},
        "headline": {"value": f"{num(sum(grams(c) for c in PART) / 1000, 2)} kg", "label": T("de PETG en 8 piezas impresas", "of PETG in 8 printed parts")}}

if PASS == "build":
    calls = build()
    json.dump({"calls": calls}, open(os.path.join(OUT, "build.json"), "w"), ensure_ascii=False, indent=1)
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    vols = {c: round(volume(PART[c][1]) / 1000, 2) for c in PART}
    print("ok", len(calls), "llamadas;", OUT, "cm³:", vols, "g:", round(sum(grams(c) for c in PART)), "h:", round(sum(hours(c) for c in PART), 1))
elif PASS == "build2":
    json.dump({"calls": build2()}, open(os.path.join(OUT, "build2.json"), "w"), ensure_ascii=False, indent=1)
    print("ok build2")

# ------------------------------------------------------------------ última pasada: la memoria y los cuadros
def money(v):
    t = f"{v:,.2f}"
    return (t.replace(",", "X").replace(".", ",").replace("X", ".") if ES else t) + " €"
def fdate(iso):
    y, m, d = iso.split("-")
    return f"{d}/{m}/{y}" if ES else f"{y}-{m}-{d}"

if PASS == "docs":
    dd = D["data"]
    sch = json.load(open(os.path.join(dd, "schedule.json")))
    tree = json.load(open(os.path.join(dd, "tree.json")))
    prj = json.load(open(os.path.join(dd, "project.json")))
    meshes = json.load(open(os.path.join(dd, "meshes.json")))["meshes"]
    exp = json.load(open(os.path.join(dd, "export.json")))
    pem = tree["amount"]
    q = {}
    walk(tree, q)
    kg = q["01.001"]["quantity"]
    by = {m["name"]: m for m in meshes}
    for p in (P_BASE, P_ARMS, P_GRIP):   # el tamaño, de la planta de cada pieza tal como se imprime
        for m in json.load(open(os.path.join(dd, f"meshes-{p}.json")))["meshes"]:
            if m["view"] == "top" and m["name"] in by: by[m["name"]] = {**by[m["name"]], "size_m": m["size_m"]}
    md = [f"# {T('Memoria del brazo robótico', 'Robot arm report')}", "", f"## {NAME}", "",
          T("Proyecto de ejemplo de BIM30. Todo (las piezas en STL, las láminas, el presupuesto, la programación y estos documentos) se ha hecho con la propia app, por su API: "
            "las piezas se importan desde STL y la app las dibuja en cada vista quitando las aristas ocultas, mide su volumen y lo lleva al presupuesto.",
            "BIM30 sample project. Everything (the parts as STL, the sheets, the budget, the schedule and these documents) was made with the app itself, through its API: "
            "the parts are imported from STL, the app draws them in each view with the hidden edges removed, measures their volume and takes it to the budget."), "",
          f"## 1. {T('Objeto', 'Purpose')}", "",
          T(f"Un brazo robótico de escritorio de cuatro ejes (giro de la base, hombro, codo y muñeca) y pinza, para docencia y pequeñas tareas de manipulación: alcance de {num(L_ARM + L_FORE + 60, 0)} mm, "
            "carga de 250 g y repetibilidad de unos ±2 mm. Las piezas estructurales se imprimen en PETG en una impresora FDM de 220 × 220 mm; los ejes son tornillos M4 y el giro de la base va sobre un rodamiento 6008.",
            f"A four-axis desktop robot arm (base rotation, shoulder, elbow and wrist) with a gripper, for teaching and light handling: {num(L_ARM + L_FORE + 60, 0)} mm reach, "
            "250 g payload and about ±2 mm repeatability. The structural parts are printed in PETG on a 220 × 220 mm FDM printer; the pins are M4 bolts and the base turns on a 6008 bearing."), "",
          f"## 2. {T('Piezas impresas', 'Printed parts')}", "",
          f"| {T('Pieza', 'Part')} | {T('Cant.', 'Qty')} | {T('Tamaño (mm)', 'Size (mm)')} | {T('Superficie', 'Surface')} | {T('Volumen', 'Volume')} | {T('Peso', 'Weight')} | {T('Impresión', 'Printing')} |",
          "|---|---:|---|---:|---:|---:|---:|"]
    for c, n, f, qn, col in PARTS:
        m = by.get(n, {})
        sz = " × ".join(num(v * 1000, 0) for v in m.get("size_m", [0, 0, 0]))
        md.append(f"| {c} {n} | {qn} | {sz} | {num(m.get('area_m2', 0) * 1e4, 0)} cm² | {num(m.get('volume_m3', 0) * 1e6, 1)} cm³ | {num(grams(c), 0)} g | {num(hours(c), 1)} h |")
    md += [f"| **{T('Total', 'Total')}** | **{sum(p[3] for p in PARTS)}** | | | | **{num(sum(grams(c) for c in PART), 0)} g** | **{num(sum(hours(c) for c in PART), 1)} h** |", "",
           T(f"El tamaño, la superficie y el volumen los mide la app sobre las mallas de los STL. El peso es el volumen × {num(DENS * 1000, 2)} g/cm³ (PETG) × {num(FILL * 100, 0)} % "
             "(paredes de 3 perímetros, 4 capas arriba y abajo y relleno del 25 %), y el tiempo, unos 11 g por hora. La partida 01.001 mide ese peso desde el modelo 3D: "
             f"{num(kg, 3)} kg; si se cambia una pieza, se pone al día sola.",
             f"The size, surface and volume are measured by the app on the STL meshes. The weight is the volume × {num(DENS * 1000, 2)} g/cm³ (PETG) × {num(FILL * 100, 0)} % "
             "(3 perimeters, 4 top and bottom layers and 25 % infill), and the time, about 11 g per hour. Item 01.001 measures that weight from the 3D model: "
             f"{num(kg, 3)} kg; if a part changes, it updates by itself."), "",
           f"## 3. {T('Bandejas de impresión', 'Print beds')}", "",
           f"| {T('Bandeja', 'Bed')} | {T('Piezas', 'Parts')} | {T('Peso', 'Weight')} | {T('Tiempo', 'Time')} |", "|---|---|---:|---:|"]
    for i, b in enumerate(BEDS):
        md.append(f"| {i + 1} | {', '.join(f'{c} {PART[c][0]}' for c, _, _ in b)} | {num(bed_grams(b), 0)} g | {num(bed_hours(b), 1)} h |")
    md += ["", T("Capa de 0,2 mm, boquilla de 0,4 mm, PETG a 240 °C y cama a 80 °C; el plato giratorio se imprime con las orejas hacia arriba y los dedos, de canto.",
                 "0.2 mm layers, 0.4 mm nozzle, PETG at 240 °C and bed at 80 °C; the turntable is printed with its cheeks up and the fingers on their side."), "",
           f"## 4. {T('Motores y electrónica', 'Motors and electronics')}", "",
           T("Cuatro servos MG996R (11 kg·cm) mueven la base, el hombro, el codo y la muñeca, y un microservo SG90 abre y cierra la pinza. Un Arduino Nano manda las posiciones por I2C a un "
             "controlador PCA9685, que da la señal PWM a cada servo; los servos se alimentan aparte con una fuente de 6 V y 10 A (cinco servos de hasta 1,8 A cada uno). El esquema está en la lámina 07.",
             "Four MG996R servos (11 kg·cm) drive the base, shoulder, elbow and wrist, and an SG90 micro servo opens and closes the gripper. An Arduino Nano sends the positions over I2C to a "
             "PCA9685 driver, which gives each servo its PWM signal; the servos are powered separately by a 6 V, 10 A supply (five servos of up to 1.8 A each). The diagram is on sheet 07."), "",
           f"## 5. {T('Resumen del presupuesto', 'Budget summary')}", "",
           f"| {T('Capítulo', 'Chapter')} | {T('Nombre', 'Name')} | {T('Importe', 'Amount')} | % |", "|---|---|---|---|"]
    for c in tree["children"]: md.append(f"| {c['code']} | {c['name']} | {money(c['amount'])} | {num(100 * c['amount'] / pem, 1)} |")
    md += [f"| | **{T('Coste del prototipo', 'Prototype cost')}** | {money(pem)} | 100 |",
           f"| | **{T('Precio de venta (con gastos generales y beneficio)', 'Sale price (with overheads and profit)')}** | {money(prj['sale'])} | |", "",
           T("Precios orientativos de componentes de venta habitual. Las piezas impresas se miden desde el modelo 3D y los servos se cuentan en él.",
             "Indicative prices of common components. The printed parts are measured from the 3D model and the servos are counted in it."), "",
           f"## 6. {T('Plazo', 'Schedule')}", "",
           T(f"Comienzo el {fdate(sch['start'])} y final el {fdate(sch['finish'])}: {sch['working_days']} días laborables. Mientras se imprimen las piezas (las tres bandejas, unas "
             f"{num(sum(bed_hours(b) for b in BEDS), 0)} h de impresora) llegan los componentes; luego se montan, se cablean, se programan y se prueban.",
             f"Start on {fdate(sch['start'])} and finish on {fdate(sch['finish'])}: {sch['working_days']} working days. While the parts are printed (the three beds, about "
             f"{num(sum(bed_hours(b) for b in BEDS), 0)} printer hours) the components arrive; then they are assembled, wired, programmed and tested."), "",
           f"| {T('Capítulo', 'Chapter')} | {T('Inicio', 'Start')} | {T('Fin', 'Finish')} | {T('Días', 'Days')} |", "|---|---|---|---|"]
    for t in sch["tasks"]:
        if t["level"] == 0: md.append(f"| {t['code']} {t['name']} | {fdate(t['start'])} | {fdate(t['finish'])} | {t['duration']} |")
    md += ["", f"## 7. {T('Documentación', 'Documents')}", "",
           f"- {os.path.basename(D['planos'])}: {T('nueve láminas A3 en PDF, PNG y DXF', 'nine A3 sheets as PDF, PNG and DXF')}.",
           f"- {os.path.basename(D['render'])}: {T('el brazo en 3D', 'the arm in 3D')}.",
           f"- {os.path.basename(D['pres'])}: {T('el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios', 'the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis')}.",
           f"- {os.path.basename(D['prog'])}: {T('la programación en Excel y en XML', 'the schedule as Excel and XML')}.",
           f"- {os.path.basename(D['docs'])}: {T('esta memoria, la lista de piezas y, en STL, cada pieza para imprimirla y el conjunto montado, exportado por la app', 'this report, the parts list and, as STL, every part to print it and the assembled arm, exported by the app')} ({num(exp.get('triangles', 0), 0)} {T('triángulos', 'triangles')}).",
           f"- {os.path.basename(B30)}: {T('el proyecto entero, que se abre con BIM30', 'the whole project, which opens in BIM30')}."]
    docs = [call("POST", "/api/v1/projects", {"path": B30}),
            call("POST", "/api/v1/documents", {"format": "docx", "open": False, "markdown": "\n".join(md),
                                               "path": os.path.join(D["docs"], T("Memoria del brazo robótico", "Robot arm report") + ".docx")})]
    rows = []
    for c, n, f, qn, col in PARTS:
        m = by.get(n, {})
        rows.append([c, n, qn] + [round(v * 1000, 1) for v in m.get("size_m", [0, 0, 0])] + [round(m.get("volume_m3", 0) * 1e6, 2), round(grams(c), 1), round(hours(c), 2), "PETG"])
    for c, qn, n in BOM: rows.append([c, n, qn, "", "", "", "", "", "", T("Compra", "Bought")])
    docs.append(call("POST", "/api/v1/documents", {"format": "xlsx", "open": False, "title": NAME,
                                                   "subtitle": T("Lista de piezas: las impresas (medidas por la app sobre sus STL) y las de compra", "Parts list: the printed ones (measured by the app on their STL) and the bought ones"),
                                                   "sheet": T("Piezas", "Parts"),
                                                   "columns": [T("Código", "Code"), T("Pieza", "Part"), T("Cant.", "Qty"), "X (mm)", "Y (mm)", "Z (mm)", T("Volumen (cm³)", "Volume (cm³)"),
                                                               T("Peso (g)", "Weight (g)"), T("Impresión (h)", "Printing (h)"), T("Material", "Material")],
                                                   "rows": rows, "path": os.path.join(D["docs"], T("Lista de piezas", "Parts list") + ".xlsx")}))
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
    meta["robot"] = {"parts": [{"code": c, "name": n, "qty": qn, "grams": round(grams(c), 1), "hours": round(hours(c), 2),
                                "volume_cm3": round(by.get(n, {}).get("volume_m3", 0) * 1e6, 2), "size_mm": [round(v * 1000, 1) for v in by.get(n, {}).get("size_m", [0, 0, 0])]}
                               for c, n, f, qn, col in PARTS],
                     "beds": [{"parts": [c for c, _, _ in b], "grams": round(bed_grams(b), 1), "hours": round(bed_hours(b), 2)} for b in BEDS],
                     "bought": [{"code": c, "qty": qn, "name": n} for c, qn, n in BOM],
                     "kg": kg, "reach_mm": L_ARM + L_FORE + 60, "export_triangles": exp.get("triangles", 0), "sheets": [0, 1, 2, 3, 4, 5]}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"), ensure_ascii=False, indent=1)
    print("ok docs", len(docs), "llamadas")
