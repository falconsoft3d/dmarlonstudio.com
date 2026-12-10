"""Las capturas de los artículos del blog de bim30.com, hechas por la API de la app (POST /api/v1/screenshot).

uso: python3 scripts/blog/blog_shots.py <ejemplos> <salida> <es|en>

<ejemplos> es la carpeta public/ejemplos de bim30.com (las obras de ejemplo, en .b30). Escribe
<salida>/calls-<artículo>.json (uno por artículo, para que cada uno empiece con la app recién abierta);
la app los hace sin ventana (DMS_BUDGET_SCRIPT=<salida>/calls-<artículo>.json) y deja cada captura en
<salida>/<artículo>/<nombre>.png. El artículo de la API construye una obra pequeña, llamada a
llamada, y la captura después de cada paso.
"""
import json
import os
import sys

EX, OUT, LANG = sys.argv[1], sys.argv[2], sys.argv[3]
ES = LANG == "es"
def T(es, en): return es if ES else en

FILES = {
    "casa": T("casa-mediterranea/es/Casa mediterránea.b30", "casa-mediterranea/en/Mediterranean house.b30"),
    "elec": T("casa-electrica/es/Casa proyecto eléctrico.b30", "casa-electrica/en/House electrical design.b30"),
    "nave": T("nave-industrial/es/Nave industrial.b30", "nave-industrial/en/Industrial shed.b30"),
    "puente": T("puente-bailey/es/Puente Bailey.b30", "puente-bailey/en/Bailey bridge.b30"),
    "lancha": T("lancha-flybridge/es/Lancha con flybridge.b30", "lancha-flybridge/en/Flybridge motor yacht.b30"),
}
# la cámara de la vista 3D de cada obra (la de su página) y el índice de su modelo
CAM = {"casa": (-118, 14, 1.6), "elec": (-132, 22, 1.8), "nave": (-128, 16, 1.8), "puente": (-38, 18, 1.7), "lancha": (-40, 15, 1.6)}
MODEL = {"casa": 10, "elec": 7, "nave": 10, "puente": 10, "lancha": 10}

calls = {}
names = {}
A = ""
def call(method, path, body=None):
    c = {"method": method, "path": path}
    if body is not None: c["body"] = body
    calls.setdefault(A, []).append(c)
def open_(k): call("POST", "/api/v1/projects", {"path": os.path.join(EX, FILES[k])})
def shot(art, name, **view):
    view["file"] = os.path.join(OUT, art, name + ".png")
    names.setdefault(art, []).append(name)
    call("POST", "/api/v1/screenshot", view)
def model3d(art, name, k, **more):
    y, p, z = CAM[k]
    shot(art, name, view="3d", plan=MODEL[k], yaw=y, pitch=p, zoom=z, **more)

# ------------------------------------------------------------------ 1. Cómo integrar la IA
A = "ia"
open_("lancha")
shot(A, "lancha-presupuesto", view="budget", item="01", bottom=0, right=0)
shot(A, "lancha-perfil", view="plan", plan=0)
model3d(A, "lancha-3d", "lancha")
shot(A, "lancha-motores", view="plan", plan=7, item="03.001")
shot(A, "lancha-resumen", view="summary")
open_("nave")
shot(A, "nave-flectores", view="structure", plan=3, diagram="m")
model3d(A, "nave-3d", "nave")
open_("puente")
shot(A, "puente-axiles", view="structure", plan=3, diagram="n")
model3d(A, "puente-3d", "puente")
open_("elec")
shot(A, "electrica-alumbrado", view="plan", item="05.001")
shot(A, "electrica-partida", view="item", item="04.003")
open_("casa")
model3d(A, "casa-3d", "casa")
shot(A, "casa-gantt", view="gantt", item="04.001")

# ------------------------------------------------------------------ 2. Cómo usar la API: una caseta de jardín, paso a paso
A = "api"
W, D_, H = 4.0, 3.0, 2.4
def P(pts): return [[round(x, 3), round(y, 3)] for x, y in pts]
def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
WALL = [(0, 0), (W, 0), (W, D_), (0, D_)]
plan_json = {
    "message": T("Caseta de jardín: muros con su puerta y sus ventanas, solera y cubierta", "Garden shed: walls with their door and windows, slab and roof"),
    "ops": [
        {"op": "layer", "name": T("Muros", "Walls"), "color": 7}, {"op": "layer", "name": T("Solera", "Slab"), "color": 8},
        {"op": "layer", "name": T("Cubierta", "Roof"), "color": 1}, {"op": "layer", "name": T("Cotas", "Dimensions"), "color": 5},
        {"op": "layer", "name": T("Textos", "Texts"), "color": 7},
        {"op": "add", "entities": [
            {"t": "polyline", "p": P(rect(-0.1, -0.1, W + 0.1, D_ + 0.1)), "cl": True, "hz": 0.15, "l": T("Solera", "Slab"), "mt": "concrete",
             "g": T("Solera de hormigón", "Concrete slab")},
            {"t": "wall", "p": P(WALL), "cl": True, "hz": H, "z": 0.15, "l": T("Muros", "Walls"), "mt": "block", "g": T("Muro de bloque", "Block wall"),
             "xd": {"th": 0.15, "ops": [{"k": "door", "op": "simple", "at": 1.0, "w": 0.9, "h": 2.0},
                                        {"k": "window", "op": "double", "at": 5.5, "w": 1.0, "h": 0.8, "sill": 1.1},
                                        {"k": "window", "op": "double", "at": 9.0, "w": 1.2, "h": 0.8, "sill": 1.1}]}},
            {"t": "polyline", "p": P(rect(-0.35, -0.35, W + 0.35, D_ + 0.35)), "cl": True, "hz": 0.1, "z": H + 0.15, "pt": -18, "l": T("Cubierta", "Roof"),
             "mt": "roof", "g": T("Cubierta de teja", "Tile roof")},
            {"t": "dim", "p": P([(0, -0.6), (W, -0.6), (0, -0.9)]), "l": T("Cotas", "Dimensions")},
            {"t": "dim", "p": P([(W + 0.6, 0), (W + 0.6, D_), (W + 0.9, 0)]), "l": T("Cotas", "Dimensions")},
            {"t": "text", "p": P([(0, D_ + 0.9)]), "x": T("CASETA DE JARDÍN 4 × 3 m", "GARDEN SHED 4 × 3 m"), "h": 0.25, "l": T("Textos", "Texts")},
        ]},
    ],
}
call("POST", "/api/v1/projects", {"new": T("Caseta de jardín", "Garden shed")})
shot(A, "01-obra-nueva", view="budget")
call("POST", "/api/v1/plans/0/draw", {"name": T("01 Planta", "01 Plan"), "json": plan_json})
shot(A, "02-plano", view="plan", plan=0)
shot(A, "03-vista-3d", view="3d", plan=0, yaw=-130, pitch=22, zoom=1.2)
for code, es, en in (("01", "Cimentación y solera", "Foundation and slab"), ("02", "Albañilería", "Masonry"), ("03", "Cubierta", "Roof"), ("04", "Carpintería", "Doors and windows")):
    call("POST", "/api/v1/chapters", {"code": code, "name": T(es, en)})
shot(A, "04-capitulos", view="budget", item="01")
RES = {"MO.OF1": ("labor", T("Oficial 1ª de construcción", "Skilled builder"), "h", 24.5), "MO.PEO": ("labor", T("Peón ordinario", "Laborer"), "h", 19.8),
       "MT.HOR": ("material", T("Hormigón HA-25 en obra", "HA-25 ready-mix concrete"), "m3", 92.0), "MT.MAL": ("material", T("Mallazo de acero B500T", "B500T steel mesh"), "m2", 3.1),
       "MT.BLQ": ("material", T("Bloque de hormigón de 15 cm", "15 cm concrete block"), "ud", 0.95), "MT.MOR": ("material", T("Mortero de cemento", "Cement mortar"), "m3", 88.0),
       "MT.TEJ": ("material", T("Teja cerámica mixta", "Clay roof tile"), "m2", 14.5), "MT.MAD": ("material", T("Estructura de madera laminada", "Glulam roof structure"), "m2", 28.0),
       "MT.PUE": ("material", T("Puerta exterior de madera", "Timber exterior door"), "ud", 310.0), "MT.VEN": ("material", T("Ventana de aluminio con vidrio doble", "Aluminium double-glazed window"), "ud", 245.0),
       "EQ.HOR": ("equipment", T("Hormigonera", "Concrete mixer"), "h", 4.2)}
made = set()
def item(ch, code, es, en, unit, bd, meas):
    call("POST", "/api/v1/items", {"chapter": ch, "code": code, "name": T(es, en), "unit": unit, "quantity": 0})
    for rc, q in bd:
        body = {"code": rc, "quantity": q}
        if rc not in made:
            k, n, u, p = RES[rc]
            body.update({"kind": k, "name": n, "unit": u, "price": p})
            made.add(rc)
        call("POST", f"/api/v1/items/{code}/resources", body)
    for m in meas: call("POST", f"/api/v1/items/{code}/measurements", dict(m, chapter=ch))
item("01", "01.001", "Solera de hormigón HA-25 de 15 cm con mallazo", "15 cm HA-25 concrete slab with mesh", "m2",
     [("MO.OF1", 0.25), ("MO.PEO", 0.25), ("MT.HOR", 0.16), ("MT.MAL", 1.1), ("EQ.HOR", 0.05)], [])
shot(A, "05-partida", view="budget", item="01.001", bottom=1, right=1)
shot(A, "06-descompuesto", view="item", item="01.001", bottom=1)
call("POST", "/api/v1/items/01.001/measurements", {"chapter": "01", "plan": 0, "layer": T("Solera", "Slab"), "measure": "area",
                                                   "comment": T("Superficie de la solera (plano 01)", "Slab area (plan 01)")})
shot(A, "07-medicion", view="budget", item="01.001", bottom=0, right=0)
shot(A, "08-medicion-en-el-plano", view="plan", item="01.001")
item("02", "02.001", "Fábrica de bloque de hormigón de 15 cm", "15 cm concrete block wall", "m2",
     [("MO.OF1", 0.6), ("MO.PEO", 0.3), ("MT.BLQ", 12.5), ("MT.MOR", 0.012)],
     [{"plan": 0, "layer": T("Muros", "Walls"), "measure": "side", "comment": T("Cara exterior de los muros, sin huecos", "Outer face of the walls, less openings")}])
item("03", "03.001", "Cubierta de teja sobre estructura de madera", "Tile roof on a timber structure", "m2",
     [("MO.OF1", 0.8), ("MO.PEO", 0.4), ("MT.TEJ", 1.05), ("MT.MAD", 1.0)],
     [{"plan": 0, "layer": T("Cubierta", "Roof"), "measure": "area", "comment": T("En verdadera magnitud (pendiente de 18°)", "True area (18° pitch)")}])
item("04", "04.001", "Puerta exterior de madera de 90 × 200 cm", "90 × 200 cm timber exterior door", "ud",
     [("MO.OF1", 2.0), ("MT.PUE", 1)], [{"plan": 0, "layer": T("Muros", "Walls"), "measure": "doors", "comment": T("Puertas de los muros", "Doors in the walls")}])
item("04", "04.002", "Ventana de aluminio con vidrio doble", "Aluminium double-glazed window", "ud",
     [("MO.OF1", 1.5), ("MT.VEN", 1)], [{"plan": 0, "layer": T("Muros", "Walls"), "measure": "windows", "comment": T("Ventanas de los muros", "Windows in the walls")}])
shot(A, "09-presupuesto", view="budget", item="02.001", bottom=0, right=0)
shot(A, "10-muros-en-el-plano", view="plan", item="02.001")
shot(A, "11-cubierta-en-3d", view="3d", plan=0, item="03.001", yaw=-130, pitch=22, zoom=1.2)
call("PATCH", "/api/v1/schedule", {"start": "2027-04-05", "week": "1111100", "hours_per_day": 8, "crew": 2})
for code, d, preds in (("01.001", 2, []), ("02.001", 4, [("01.001", "FS", 2)]), ("03.001", 3, [("02.001", "FS", 0)]),
                       ("04.001", 1, [("02.001", "FS", 0)]), ("04.002", 1, [("04.001", "SS", 0)])):
    call("PATCH", f"/api/v1/schedule/{code}", {"duration": d, "auto": False, "predecessors": [{"code": c, "type": t, "lag": l} for c, t, l in preds]})
shot(A, "12-gantt", view="gantt", item="02.001")
shot(A, "13-recursos", view="resources")
shot(A, "14-curva-s", view="scurve")
shot(A, "15-resumen", view="summary")
shot(A, "16-banco", view="bank")

# ------------------------------------------------------------------ 3. Cómo vincular el presupuesto con los planos
A = "vincular"
open_("casa")
for code in ("01.002", "02.003", "04.001", "07.001", "05.002"):
    shot(A, f"casa-{code}-partida", view="budget", item=code, bottom=0, right=0)
    shot(A, f"casa-{code}-plano", view="plan", item=code)
shot(A, "casa-3d-fachada", view="3d", plan=0, item="04.001", yaw=-118, pitch=24, zoom=1.3)
open_("elec")
for code in ("05.001", "03.001", "04.003"):
    shot(A, f"electrica-{code}-partida", view="budget", item=code, bottom=0, right=0)
    shot(A, f"electrica-{code}-plano", view="plan", item=code)

# ------------------------------------------------------------------ 4. Del presupuesto a la programación
A = "programacion"
for k, code in (("casa", "04.001"), ("elec", "03.001"), ("nave", "03.001"), ("puente", "03.001"), ("lancha", "03.001")):
    open_(k)
    shot(A, f"{k}-gantt", view="gantt", item=code)
    if k in ("casa", "nave", "lancha"):
        shot(A, f"{k}-recursos", view="resources")
        shot(A, f"{k}-curva-s", view="scurve")
    if k in ("casa", "lancha"):
        shot(A, f"{k}-partida", view="item", item=code)

os.makedirs(OUT, exist_ok=True)
for a, cs in calls.items():
    json.dump({"calls": cs}, open(os.path.join(OUT, f"calls-{a}.json"), "w"), ensure_ascii=False, indent=1)
json.dump(names, open(os.path.join(OUT, "shots.json"), "w"), ensure_ascii=False, indent=1)
print(f"ok {sum(len(c) for c in calls.values())} llamadas, " + ", ".join(f"{a}: {len(n)}" for a, n in names.items()))
