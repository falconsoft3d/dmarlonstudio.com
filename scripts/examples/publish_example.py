#!/usr/bin/env python3
"""Lleva una obra de ejemplo ya construida (con casa_mediterranea.py y la app) a la web.

    python3 scripts/examples/publish_example.py <carpeta es> <carpeta en>

Copia a landing/public/ejemplos/<slug>/<idioma>/ las carpetas 01…05, la obra .b30 y un .zip con
todo (y el guion que la construye), y escribe landing/content/examples/<slug>.json con lo que
enseña la página: los planos, el presupuesto por capítulos, la programación y los archivos.
Los JSON de la construcción (con las rutas del equipo donde se hizo) no se publican.
Si está bim30.com al lado (o en BIM30_DIR), copia lo mismo allí: lib/examples/<slug>.json y
public/ejemplos/<slug>/ (cada ejemplo se añade además a EXAMPLES en lib/example-data.ts).
"""
import json, os, shutil, sys, zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
HERE = os.path.dirname(os.path.abspath(__file__))

GENERIC = {
    "es": """{name}

Obra de ejemplo de BIM30 (Presupuestos de obra, hecha con DMarlon Studio).
{about}

{b30}  la obra entera: ábrala con BIM30 (planos, presupuesto, programación)
{d1}/   {plans_text}
02-render/   la vista 3D del modelo
{d3}/   el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios
{d4}/   la programación en Excel y en XML
{d5}/   {docs_text}
api/   el guion que construye toda la obra con la API de la app

Toda la obra se ha hecho con la API de la app (REST en http://127.0.0.1:7130/api/v1),
la misma que puede usar cualquier IA: api/{script} escribe las llamadas.
""",
    "en": """{name}

BIM30 sample project (Construction Budgets, made with DMarlon Studio).
{about}

{b30}  the whole project: open it in BIM30 (plans, budget, schedule)
{d1}/   {plans_text}
02-render/   the 3D model view
{d3}/   the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis
{d4}/   the schedule as Excel and XML
{d5}/   {docs_text}
api/   the script that builds the whole project with the app's API

The whole project was made with the app's API (REST at http://127.0.0.1:7130/api/v1),
the same one any AI can use: api/{script} writes the calls.
""",
}

README = {
    "es": """{name}

Obra de ejemplo de BIM30 (Presupuestos de obra, hecha con DMarlon Studio).
La casa se ha redibujado a partir de la planta comercial de un modelo de casa
publicado en internet: la distribución es la misma, las medidas son aproximadas
y los planos, el presupuesto y la programación son propios.

{b30}  la obra entera: ábrala con BIM30 (planos, presupuesto, programación)
{d1}/   diez láminas A3: PDF de todas, cada una en PNG y en DXF
02-render/   la vista 3D del modelo
{d3}/   el presupuesto en PDF, Word, Excel, BC3 y PowerPoint, y el análisis de precios
{d4}/   la programación en Excel y en XML
{d5}/   la memoria descriptiva (Word) y el cuadro de superficies (Excel)
api/   el guion que construye toda la obra con la API de la app

Toda la obra se ha hecho con la API de la app (REST en http://127.0.0.1:7130/api/v1),
la misma que puede usar cualquier IA: api/casa_mediterranea.py escribe las llamadas.
""",
    "en": """{name}

BIM30 sample project (Construction Budgets, made with DMarlon Studio).
The house was redrawn from the published sales plan of a house model: the
layout is the same, the measurements are approximate, and the drawings,
budget and schedule are our own.

{b30}  the whole project: open it in BIM30 (plans, budget, schedule)
{d1}/   ten A3 sheets: a PDF of them all, and each one as PNG and DXF
02-render/   the 3D model view
{d3}/   the budget as PDF, Word, Excel, BC3 and PowerPoint, and the price analysis
{d4}/   the schedule as Excel and XML
{d5}/   the project description (Word) and the room areas (Excel)
api/   the script that builds the whole project with the app's API

The whole project was made with the app's API (REST at http://127.0.0.1:7130/api/v1),
the same one any AI can use: api/casa_mediterranea.py writes the calls.
""",
}


def publish(src, lang, slug):
    meta = json.load(open(os.path.join(src, "meta.json")))
    d = {k: os.path.basename(v) for k, v in meta["dirs"].items()}
    data_dir = os.path.join(src, d["data"])
    sch = json.load(open(os.path.join(data_dir, "schedule.json")))
    tree = json.load(open(os.path.join(data_dir, "tree.json")))
    prj = json.load(open(os.path.join(data_dir, "project.json")))
    b30 = os.path.basename(meta["b30"])

    out = os.path.join(ROOT, "landing", "public", "ejemplos", slug, lang)
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    keep = [d["planos"], d["render"], d["pres"], d["prog"], d["docs"]]
    for k in keep: shutil.copytree(os.path.join(src, k), os.path.join(out, k))
    shutil.copy(os.path.join(src, b30), os.path.join(out, b30))

    files = []
    for base, _, names in os.walk(out):
        for n in sorted(names):
            p = os.path.join(base, n)
            files.append({"path": os.path.relpath(p, out), "size": os.path.getsize(p)})
    files.sort(key=lambda f: f["path"])

    # el .zip: una carpeta con el nombre de la obra
    top = meta["name"]
    zname = f"{slug}-{lang}.zip"
    with zipfile.ZipFile(os.path.join(out, zname), "w", zipfile.ZIP_DEFLATED) as z:
        for f in files: z.write(os.path.join(out, f["path"]), os.path.join(top, f["path"]))
        script = meta.get("script", "casa_mediterranea.py")
        z.write(os.path.join(HERE, script), os.path.join(top, "api", script))
        for extra in meta.get("script_data", []):   # los datos que lee el guion (data/...)
            z.write(os.path.join(HERE, extra), os.path.join(top, "api", extra))
        if "about" in meta:
            readme = GENERIC[lang].format(name=meta["name"], about=meta["about"], b30=b30, d1=d["planos"], d3=d["pres"], d4=d["prog"], d5=d["docs"],
                                          plans_text=meta["plans_text"], docs_text=meta["docs_text"], script=script)
        else:
            readme = README[lang].format(name=meta["name"], b30=b30, d1=d["planos"], d3=d["pres"], d4=d["prog"], d5=d["docs"])
        z.writestr(os.path.join(top, "LEEME.txt" if lang == "es" else "README.txt"), readme)
    zsize = os.path.getsize(os.path.join(out, zname))

    # el presupuesto enlazado con el CAD: las partidas medidas en los planos, con su lámina resaltada
    # (solo para la página: no entran en el .zip ni en la lista de archivos)
    items_dir = os.path.join(data_dir, "items")
    links = []
    if os.path.isdir(items_dir):
        os.makedirs(os.path.join(out, "cad"))
        plan_no = {n: i + 1 for i, n in enumerate(meta["plans"][:10])}
        for fn in sorted(os.listdir(items_dir)):
            if not fn.endswith(".json"): continue
            it = json.load(open(os.path.join(items_dir, fn)))
            u = it["used_in"][0]
            lines, pngs = [], []
            for m in u["measurements"]:
                ln = {"comment": m.get("comment", ""), "partial": m.get("partial", 0)}
                if m.get("plan"):
                    ln.update({"plan": m["plan"], "measure": m.get("measure", ""), "objects": m.get("objects", 0)})
                    no = plan_no.get(m["plan"])
                    png = f"{it['code']}-{no:02d}.png" if no else None
                    if png and os.path.exists(os.path.join(items_dir, png)) and f"cad/{png}" not in [x["png"] for x in pngs]:
                        shutil.copy(os.path.join(items_dir, png), os.path.join(out, "cad", png))
                        pngs.append({"plan": m["plan"], "png": f"cad/{png}"})
                lines.append(ln)
            links.append({"code": it["code"], "name": it["name"], "unit": it["unit"], "price": it["price"],
                          "chapter": u["chapter_name"], "quantity": u["quantity"], "amount": u["amount"],
                          "lines": lines, "sheets": pngs})

    return {
        "name": meta["name"],
        "b30": b30,
        "zip": {"path": zname, "size": zsize},
        "dirs": d,
        "plans": [{"name": n, "png": f"{d['planos']}/png/{i + 1:02d}.png"} for i, n in enumerate(meta["plans"][:meta.get("show_plans", 10)])],
        "view3d": next(f["path"] for f in files if f["path"].startswith(d["render"] + "/")),
        "rooms": meta.get("rooms"),
        "areas": meta.get("areas"),
        "analysis": meta.get("analysis"),
        "electrical": meta.get("electrical"),
        "earthworks": meta.get("earthworks"),
        "road": meta.get("road"),
        "robot": meta.get("robot"),
        "gis": meta.get("gis"),
        "built": meta["built"],
        "budget": {"currency": prj["currency"], "cost": tree["amount"], "sale": prj["sale"],
                   "items": prj["items"], "resources": prj["resources"],
                   "chapters": [{"code": c["code"], "name": c["name"], "amount": c["amount"], "items": len(c.get("children", []))} for c in tree["children"]]},
        "schedule": {"start": sch["start"], "finish": sch["finish"], "days": sch["working_days"],
                     "tasks": [{"code": t["code"], "name": t["name"], "level": t["level"], "start": t["start"], "finish": t["finish"],
                                "duration": t["duration"], "critical": bool(t.get("critical"))} for t in sch["tasks"]]},
        "links": links,
        "files": files,
    }


if __name__ == "__main__":
    es, en = sys.argv[1], sys.argv[2]
    slug = json.load(open(os.path.join(es, "meta.json")))["slug"]
    data = {"slug": slug, "es": publish(es, "es", slug), "en": publish(en, "en", slug)}
    dst = os.path.join(ROOT, "landing", "content", "examples", f"{slug}.json")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    json.dump(data, open(dst, "w"), ensure_ascii=False, indent=1)
    print("ok", dst)
    # y en bim30.com, donde está la página entera de cada ejemplo (lib/examples/ y public/ejemplos/)
    bim30 = os.environ.get("BIM30_DIR", os.path.expanduser("~/Documents/Projects/bim30.com"))
    if os.path.isdir(bim30):
        os.makedirs(os.path.join(bim30, "lib", "examples"), exist_ok=True)
        shutil.copy(dst, os.path.join(bim30, "lib", "examples", f"{slug}.json"))
        pub = os.path.join(bim30, "public", "ejemplos", slug)
        shutil.rmtree(pub, ignore_errors=True)
        shutil.copytree(os.path.join(ROOT, "landing", "public", "ejemplos", slug), pub)
        print("ok", pub)
