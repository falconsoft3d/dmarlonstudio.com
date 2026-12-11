part of 'tk_examples.dart';

// El CAD de Presupuestos de obra (C++), basado en el módulo CAD de ERPSqlite:
// el modelo (capas, objetos, medir, DXF) va antes de «struct Budget» y el
// visor/editor antes de la ventana (ver tkCppBudget, que los inserta).

const _budgetCadModel = r'''
// ---- el plano (CAD): capas y objetos 2D con altura; se miden y se enlazan con las partidas
struct CPt {
  double x = 0, y = 0;
};
inline CPt operator+(CPt a, CPt b) { return {a.x + b.x, a.y + b.y}; }
inline CPt operator-(CPt a, CPt b) { return {a.x - b.x, a.y - b.y}; }
inline CPt operator*(CPt a, double k) { return {a.x * k, a.y * k}; }
inline double cdist(CPt a, CPt b) { return std::hypot(a.x - b.x, a.y - b.y); }
inline double ccross(CPt a, CPt b) { return a.x * b.y - a.y * b.x; }
inline double cdot(CPt a, CPt b) { return a.x * b.x + a.y * b.y; }
const double CAD_PI = 3.14159265358979323846;
inline double rad(double d) { return d * CAD_PI / 180; }
inline double deg(double r) { return r * 180 / CAD_PI; }
inline double norm_deg(double a) {
  a = std::fmod(a, 360);
  return a < 0 ? a + 360 : a;
}
// Lo que barre un arco de a0 a a1 (grados, antihorario): de (0, 360].
inline double sweep(double a0, double a1) {
  double s = norm_deg(a1 - a0);
  return s < 1e-9 ? 360 : s;
}
inline CPt polar(CPt c, double r, double a_deg) { return {c.x + r * std::cos(rad(a_deg)), c.y + r * std::sin(rad(a_deg))}; }
inline CPt rot_pt(CPt p, CPt c, double a_deg) {
  double s = std::sin(rad(a_deg)), k = std::cos(rad(a_deg));
  CPt d = p - c;
  return {c.x + d.x * k - d.y * s, c.y + d.x * s + d.y * k};
}
// El reflejo de p en la recta a-b.
inline CPt mirror_pt(CPt p, CPt a, CPt b) {
  CPt d = b - a;
  double l2 = cdot(d, d);
  if (l2 < 1e-18) return p;
  double t = cdot(p - a, d) / l2;
  CPt f = a + d * t;
  return f * 2 - p;
}
inline double seg_dist(CPt p, CPt a, CPt b) {
  CPt d = b - a;
  double l2 = cdot(d, d);
  double t = l2 < 1e-18 ? 0 : std::max(0.0, std::min(1.0, cdot(p - a, d) / l2));
  return cdist(p, a + d * t);
}
// El cruce de los tramos a-b y c-d (con su punto).
inline bool seg_cross(CPt a, CPt b, CPt c, CPt d, CPt& out) {
  CPt r = b - a, s = d - c;
  double den = ccross(r, s);
  if (std::fabs(den) < 1e-12) return false;
  double t = ccross(c - a, s) / den, u = ccross(c - a, r) / den;
  if (t < -1e-9 || t > 1 + 1e-9 || u < -1e-9 || u > 1 + 1e-9) return false;
  out = a + r * t;
  return true;
}
// El cruce de las rectas (no los tramos) a-b y c-d.
inline bool line_cross(CPt a, CPt b, CPt c, CPt d, CPt& out) {
  CPt r = b - a, s = d - c;
  double den = ccross(r, s);
  if (std::fabs(den) < 1e-12) return false;
  out = a + r * (ccross(c - a, s) / den);
  return true;
}

enum CadType { CE_LINE, CE_PLINE, CE_CIRCLE, CE_ARC, CE_TEXT, CE_DIM, CE_POINT, CE_WALL, CE_MESH, CE_COUNT };
// Un vértice de una malla (en unidades del plano; en planta, z sobre la cota del objeto).
struct CP3 {
  double x = 0, y = 0, z = 0;
};
// Un hueco de un muro: a [at] del inicio del eje, ancho, alto y antepecho; la hoja gira por el
// inicio (o el final, hinge_end) y abre a la izquierda del eje (side 1) o a la derecha (-1).
struct CadOpening {
  bool door = true;
  std::string op = "simple";   // puertas: simple, double, sliding, garage; ventanas: single, double, sliding, fixed, tilt
  double at = 0, w = 0.825, h = 2.03, sill = 0;
  bool hinge_end = false;
  int side = 1;
};
// Un objeto del plano. Según el tipo, p lleva: línea, sus dos extremos; polilínea, los
// vértices; círculo y arco, el centro; texto y punto, dónde va; cota, de dónde a dónde
// mide y por dónde pasa la línea de cota.
struct CadEnt {
  int id = 0, type = CE_LINE;
  int color = 256;                 // índice de color ACI (256: el de su capa)
  std::vector<CPt> p;
  bool closed = false;
  double r = 0, a0 = 0, a1 = 0;    // arco: de a0 a a1 en grados, en sentido antihorario
  double th = 0, rot = 0;          // texto: altura y giro (grados)
  double height = 0, elev = 0;     // 3D: la altura de la extrusión y la cota de la base
  std::string text, layer = "0";
  std::string bim;                 // el identificador del elemento (IFC) o su nombre
  double wt = 0;                   // muro: su espesor
  std::vector<CadOpening> ops;     // muro: sus puertas y ventanas
  std::string mat;                 // el material (brick, block, concrete…; vacío: el color de su capa)
  double pitch = 0;                // tejado: la pendiente en grados; una polilínea cerrada con pendiente es un tejado a cuatro aguas (negativa: a dos aguas)
  std::vector<CP3> m;              // malla: sus triángulos, de tres en tres vértices (de un STL)
  std::vector<CPt> ml;             // malla: las aristas que se ven en su dibujo, de dos en dos (p es su envolvente)
  std::vector<unsigned char> me;   // malla: las aristas que se marcan en 3D (un bit por arista de cada triángulo)
  int view = 0;                    // malla: 0 en planta (y en la vista 3D), 1 alzado, 2 de lado, 3 isométrica
  std::vector<std::pair<std::string, std::string>> data;   // SIG: los datos del objeto (tipo, estado, altura…), en orden
  std::string get(const std::string& k) const {
    for (auto& d : data)
      if (d.first == k) return d.second;
    return "";
  }
  void set(const std::string& k, const std::string& v) {   // vacío: lo quita
    for (size_t i = 0; i < data.size(); i++)
      if (data[i].first == k) {
        if (v.empty()) data.erase(data.begin() + (long)i);
        else data[i].second = v;
        return;
      }
    if (!v.empty()) data.push_back({k, v});
  }
};
struct CadLayer {
  std::string name;
  int color = 7;
  bool on = true, locked = false;
};
// ---- el cálculo de estructuras del plano (como el de ERPSqlite): las barras son las líneas y
// polilíneas de las capas «EST <sección>»; aquí, los apoyos, las rótulas y las cargas (en unidades
// del plano; kN, kN/m y kN·m). Pórtico plano: X horizontal, Y vertical.
struct StSupport { CPt p; std::string t = "pin"; };            // fixed, pin, rollx (impide Y), rolly (impide X)
struct StPoint { CPt p; double v = 0; std::string d = "down"; };   // down, up, left, right; ccw y cw: momento
struct StLine { CPt a, b; double q1 = 0, q2 = 0; std::string d = "down"; };
struct CadStruct {
  double e = 21;   // el módulo elástico de las secciones b×h (GPa); los perfiles de acero llevan el suyo (210)
  std::vector<StSupport> sup;
  std::vector<CPt> hin;
  std::vector<StPoint> pl;
  std::vector<StLine> dl;
  bool empty() const { return sup.empty() && hin.empty() && pl.empty() && dl.empty(); }
};
// ---- el movimiento de tierras del plano (como el de ERPSqlite: lib/cad/earthwork.dart): los puntos del
// terreno (x, y en unidades del plano; cotas en m), la rasante, el esponjamiento y los taludes. Las
// plataformas son polilíneas cerradas en capas que empiezan por «PLAT», a la cota de su elevación.
struct EPt {
  std::string n;
  double x = 0, y = 0, z = 0;
  double zd = std::numeric_limits<double>::quiet_NaN();   // la cota de proyecto del punto (NaN: la rasante)
  bool has_zd() const { return !std::isnan(zd); }
};
// Una carretera: su eje (una línea, polilínea o arco del plano), la rasante por sus vértices con su
// acuerdo parabólico y la sección (ancho de la plataforma y bombeo); se calcula perfil a perfil.
struct EwRoad {
  int axis = 0;                              // el objeto del eje
  std::string name;
  double w = 7, cf = 2, step = 20, s0 = 0;   // ancho de la plataforma (m), bombeo (%), un perfil cada (m) y PK del origen (m)
  std::vector<std::array<double, 3>> v;      // la rasante: PK (m), cota (m) y longitud del acuerdo (m)
};
struct CadEarth {
  std::vector<EwRoad> roads;
  std::vector<EPt> pts;
  double lvl = std::numeric_limits<double>::quiet_NaN();   // la rasante (m) de los puntos sin cota propia; NaN: el terreno se queda
  double sw = 1;                 // esponjamiento de lo excavado (1,25: un 25 % más al cargarlo)
  double tc = 1, tf = 1.5;       // taludes de desmonte y de terraplén (horizontal por 1 de vertical)
  int show = 1 | 2 | 4 | 64;     // 1 desmonte y terraplén, 2 curvas de nivel, 4 puntos, 8 triángulos, 16 curvas del proyecto, 32 nombres y cotas, 64 PK de las carreteras
  double step = 0;               // la equidistancia de las curvas (m; 0: automática)
  bool empty() const { return pts.empty(); }
  bool has_lvl() const { return !std::isnan(lvl); }
};
// ---- el SIG del plano (como el de ERPSqlite: lib/cad/gis.dart): dónde está en la Tierra (la latitud y la
// longitud de su origen 0,0 y cuánto está girado el norte), el mapa de fondo, su opacidad y el dato que
// colorea y el que rotula los objetos (sus datos, en CadEnt::data).
struct CadGis {
  double lat = std::numeric_limits<double>::quiet_NaN(), lon = std::numeric_limits<double>::quiet_NaN();
  double rot = 0;            // grados que el norte está girado respecto al eje +Y (antihorario)
  std::string base = "osm";  // none, osm (calles), sat (satélite), topo (topográfico) o una plantilla con {z}, {x} e {y}
  double op = 0.75;          // la opacidad del mapa
  std::string field, label;  // el dato que da el color (mapa de colores) y el que se escribe al lado
  bool located() const { return std::isfinite(lat) && std::isfinite(lon); }
};
struct CadPlan {
  std::string name;
  int units = 0;   // 0 metros, 1 centímetros, 2 milímetros
  std::vector<CadLayer> layers{{"0", 7, true, false}};
  std::vector<CadEnt> e;
  std::string cur = "0";   // la capa en la que se dibuja
  int next = 1;
  CadStruct st;            // apoyos, rótulas y cargas del cálculo de estructuras
  CadEarth ea;             // el movimiento de tierras: puntos del terreno, rasante y taludes
  CadGis gis;              // el SIG: dónde está en la Tierra, el mapa de fondo y los colores por un dato
  double wx0 = 0, wy0 = 0, wx1 = 0, wy1 = 0;   // la ventana de las láminas (un tramo del plano); sin ella, todo
  bool has_win() const { return wx1 > wx0 && wy1 > wy0; }
  double unit_m() const { return units == 2 ? 0.001 : units == 1 ? 0.01 : 1; }
  CadEnt* find(int id) {
    for (auto& x : e)
      if (x.id == id) return &x;
    return nullptr;
  }
  const CadEnt* find(int id) const {
    for (auto& x : e)
      if (x.id == id) return &x;
    return nullptr;
  }
  CadLayer* layer(const std::string& n) {
    for (auto& l : layers)
      if (l.name == n) return &l;
    return nullptr;
  }
  const CadLayer* layer(const std::string& n) const {
    for (auto& l : layers)
      if (l.name == n) return &l;
    return nullptr;
  }
  CadLayer& ensure(const std::string& n, int color = 7) {
    if (CadLayer* l = layer(n)) return *l;
    layers.push_back({n, color, true, false});
    return layers.back();
  }
  int add(CadEnt x) {
    x.id = next++;
    if (x.layer.empty()) x.layer = cur;
    ensure(x.layer);
    e.push_back(x);
    return x.id;
  }
  bool erase(int id) {
    for (size_t i = 0; i < e.size(); i++)
      if (e[i].id == id) { e.erase(e.begin() + (long)i); return true; }
    return false;
  }
  int color_of(const CadEnt& x) const {
    if (x.color >= 1 && x.color <= 255) return x.color;
    const CadLayer* l = layer(x.layer);
    return l ? std::abs(l->color) : 7;
  }
  bool shown(const CadEnt& x) const {
    const CadLayer* l = layer(x.layer);
    return !l || l->on;
  }
  bool editable(const CadEnt& x) const {
    const CadLayer* l = layer(x.layer);
    return !l || (l->on && !l->locked);
  }
};

// El color de un índice ACI (1-255), con la tabla estándar de DXF: 1-9 fijos, 24 tonos
// de 10 a 249 con cinco brillos y saturación plena o media, y grises de 250 a 255.
inline unsigned aci_rgb(int i) {
  static const unsigned fixed[10] = {0x000000, 0xFF0000, 0xFFFF00, 0x00FF00, 0x00FFFF, 0x0000FF, 0xFF00FF, 0xFFFFFF, 0x808080, 0xC0C0C0};
  if (i >= 0 && i <= 9) return fixed[i];
  if (i >= 250 && i <= 255) {
    static const unsigned g[6] = {0x33, 0x50, 0x69, 0x82, 0xBE, 0xFF};
    unsigned v = g[i - 250];
    return v << 16 | v << 8 | v;
  }
  if (i < 10 || i > 249) return 0xFFFFFF;
  double hue = ((i - 10) / 10) * 15.0;
  int sub = (i - 10) % 10;
  static const double value[5] = {1.0, 0.8, 0.6, 0.5, 0.3};
  double v = value[sub / 2], s = sub % 2 ? 0.5 : 1.0, c = v * s;
  double x = c * (1 - std::fabs(std::fmod(hue / 60, 2) - 1)), m = v - c, r = 0, g = 0, b = 0;
  switch ((int)(hue / 60)) {
    case 0: r = c; g = x; break;
    case 1: r = x; g = c; break;
    case 2: g = c; b = x; break;
    case 3: g = x; b = c; break;
    case 4: r = x; b = c; break;
    default: r = c; b = x; break;
  }
  auto ch = [&](double q) { return (unsigned)std::max(0.0, std::min(255.0, std::round((q + m) * 255))); };
  return ch(r) << 16 | ch(g) << 8 | ch(b);
}

// ---- los materiales (los del CAD de ERPSqlite): su color, el de las juntas y el tamaño de las piezas
struct CadMatDef {
  const char* key;
  unsigned rgb, joint;
  double row_mm, piece_mm;   // alto de la hilada y largo de la pieza (0: sin juntas)
  bool stagger;
};
inline const std::vector<CadMatDef>& cad_mats() {
  static const std::vector<CadMatDef> m = {
      {"brick", 0xB5573A, 0xE8DCCB, 75, 250, true},    {"block", 0xA7A7A2, 0x6E6E69, 200, 400, true},
      {"concrete", 0xBDBAB2, 0x8E8B84, 600, 1200, false}, {"stone", 0xB9A98E, 0x6F6553, 260, 420, true},
      {"tile", 0xE8E2D6, 0x9C958A, 300, 300, false},   {"wood", 0xB07A45, 0x6B4423, 140, 1800, true},
      {"grass", 0x6FA34A, 0x4E7F31, 60, 60, false},    {"glass", 0x9FD3F0, 0xFFFFFF, 0, 0, false},
      {"plaster", 0xEFEBE3, 0xD9D3C7, 0, 0, false},    {"roof", 0x8E4B3A, 0x5E2E22, 330, 220, true},
      {"metal", 0xC4CAD1, 0x8F969F, 1000, 12000, false}};   // panel sándwich o chapa: bandas de 1 m
  return m;
}
inline int cad_mat_index(const std::string& k) {
  for (size_t i = 0; i < cad_mats().size(); i++)
    if (k == cad_mats()[i].key) return (int)i;
  return -1;
}

// ---- arquitectura: muros con espesor y altura, con sus puertas y ventanas (como en el CAD
// de ERPSqlite: el muro guarda sus huecos, que se mueven, copian y deshacen con él)
struct WSeg {
  CPt a, b, u, n;   // inicio, fin, dirección y normal a la izquierda
  double len = 0, start = 0;
};
inline std::vector<WSeg> wall_segs(const CadEnt& x) {
  std::vector<WSeg> o;
  const auto& p = x.p;
  double start = 0;
  size_t count = x.closed && p.size() > 2 ? p.size() : (p.empty() ? 0 : p.size() - 1);
  for (size_t i = 0; i < count; i++) {
    CPt a = p[i], b = p[(i + 1) % p.size()], d = b - a;
    double len = std::hypot(d.x, d.y);
    if (len < 1e-9) continue;
    CPt u = d * (1 / len);
    o.push_back({a, b, u, {-u.y, u.x}, len, start});
    start += len;
  }
  return o;
}
inline double wall_len(const CadEnt& x) {
  double l = 0;
  for (auto& g : wall_segs(x)) l += g.len;
  return l;
}
// Las esquinas de una cara (side 1 la izquierda, -1 la derecha) de cada tramo, con inglete.
inline std::vector<std::pair<CPt, CPt>> wall_face(const CadEnt& x, const std::vector<WSeg>& segs, int side) {
  double h = x.wt / 2 * side;
  bool closed = x.closed && segs.size() > 2;
  auto corner = [&](const WSeg& prev, const WSeg& next) {
    CPt p = prev.b + prev.n * h, q = next.a + next.n * h, c;
    if (!line_cross(p, p + prev.u, q, q + next.u, c) || cdist(c, next.a) > x.wt * 4) return q;
    return c;
  };
  std::vector<std::pair<CPt, CPt>> o;
  for (size_t i = 0; i < segs.size(); i++) {
    CPt s = i > 0 ? corner(segs[i - 1], segs[i]) : closed ? corner(segs.back(), segs[i]) : segs[i].a + segs[i].n * h;
    CPt e = i + 1 < segs.size() ? corner(segs[i], segs[i + 1]) : closed ? corner(segs[i], segs.front()) : segs[i].b + segs[i].n * h;
    o.push_back({s, e});
  }
  return o;
}
// Los huecos de cada tramo, con su inicio y su fin en el tramo.
struct WOpen {
  int i;   // el hueco en x.ops
  double s0, s1;
};
inline std::vector<std::vector<WOpen>> wall_open_by_seg(const CadEnt& x, const std::vector<WSeg>& segs) {
  std::vector<std::vector<WOpen>> o(segs.size());
  for (size_t k = 0; k < segs.size(); k++)
    for (size_t i = 0; i < x.ops.size(); i++) {
      const CadOpening& h = x.ops[i];
      if (h.at >= segs[k].start && h.at < segs[k].start + segs[k].len + 1e-9)
        o[k].push_back({(int)i, std::max(0.0, std::min(segs[k].len, h.at - segs[k].start - h.w / 2)),
                        std::max(0.0, std::min(segs[k].len, h.at - segs[k].start + h.w / 2))});
    }
  for (auto& v : o) std::sort(v.begin(), v.end(), [](const WOpen& a, const WOpen& b) { return a.s0 < b.s0; });
  return o;
}
// Los tramos sin muro en planta: los huecos de un tramo juntos (los que van uno encima de otro, una vez).
inline std::vector<std::pair<double, double>> wall_gaps(const std::vector<WOpen>& v) {
  std::vector<std::pair<double, double>> o;
  for (auto& w : v) {
    if (!o.empty() && w.s0 <= o.back().second + 1e-9) o.back().second = std::max(o.back().second, w.s1);
    else o.push_back({w.s0, w.s1});
  }
  return o;
}
// El contorno del muro (para elegirlo, la caja, el forzado y la ventana de selección).
inline std::vector<CPt> wall_outline(const CadEnt& x) {
  auto segs = wall_segs(x);
  std::vector<CPt> o;
  if (segs.empty()) return o;
  auto L = wall_face(x, segs, 1), R = wall_face(x, segs, -1);
  for (auto& f : L) { o.push_back(f.first); o.push_back(f.second); }
  for (size_t i = R.size(); i-- > 0;) { o.push_back(R[i].second); o.push_back(R[i].first); }
  return o;
}
// El arco de 90° del giro de una hoja: de [d1] a [d2], en tramos.
inline void wall_swing(std::vector<std::vector<CPt>>& out, CPt c, double r, CPt d1, CPt d2) {
  double a1 = deg(std::atan2(d1.y, d1.x)), a2 = deg(std::atan2(d2.y, d2.x));
  if (ccross(d1, d2) < 0) std::swap(a1, a2);
  double s = sweep(a1, a2);
  std::vector<CPt> v;
  for (int k = 0; k <= 16; k++) v.push_back(polar(c, r, a1 + s * k / 16));
  out.push_back(v);
}
// El símbolo en planta de un hueco: la hoja y su giro, o el marco y el vidrio.
inline void wall_symbol(std::vector<std::vector<CPt>>& out, const CadOpening& o, const WSeg& g, double s0, double s1, double h) {
  auto at = [&](double s, double off) { return g.a + g.u * s + g.n * off; };
  double w = s1 - s0, side = o.side;
  auto seg = [&](CPt a, CPt b) { out.push_back({a, b}); };
  if (o.door) {
    if (o.op == "double") {
      for (int k = 0; k < 2; k++) {
        double s = k ? s1 : s0, along = k ? -1 : 1;
        CPt hinge = at(s, h * side), leaf = g.n * side;
        seg(hinge, hinge + leaf * (w / 2));
        wall_swing(out, hinge, w / 2, leaf, g.u * along);
      }
    } else if (o.op == "sliding") {
      double t = h * .3;
      seg(at(s0, t), at(s0 + w * .55, t));
      seg(at(s0, t * .4), at(s0 + w * .55, t * .4));
      seg(at(s1 - w * .55, -t), at(s1, -t));
      seg(at(s1 - w * .55, -t * .4), at(s1, -t * .4));
    } else if (o.op == "garage") {
      seg(at(s0, 0), at(s1, 0));
      seg(at(s0, h * side), at(s1, -h * side));
      seg(at(s0, -h * side), at(s1, h * side));
    } else {
      bool from_start = !o.hinge_end;
      CPt hinge = at(from_start ? s0 : s1, h * side), leaf = g.n * side;
      seg(hinge, hinge + leaf * w);
      wall_swing(out, hinge, w, leaf, g.u * (from_start ? 1.0 : -1.0));
    }
  } else {
    seg(at(s0, h), at(s1, h));
    seg(at(s0, -h), at(s1, -h));
    if (o.op == "sliding") {
      double t = h * .25;
      seg(at(s0, t), at(s0 + w * .55, t));
      seg(at(s1 - w * .55, -t), at(s1, -t));
    } else if (o.op == "double") {
      seg(at(s0, 0), at(s1, 0));
      seg(at((s0 + s1) / 2, h * .5), at((s0 + s1) / 2, -h * .5));
    } else {
      seg(at(s0, 0), at(s1, 0));
    }
  }
}
// Lo que se dibuja del muro en planta: las dos caras (cortadas en los huecos), las jambas,
// los extremos y los símbolos de las puertas y ventanas.
inline std::vector<std::vector<CPt>> wall_prims(const CadEnt& x) {
  std::vector<std::vector<CPt>> out;
  auto segs = wall_segs(x);
  if (segs.empty()) return out;
  double h = x.wt / 2;
  auto L = wall_face(x, segs, 1), R = wall_face(x, segs, -1);
  auto ops = wall_open_by_seg(x, segs);
  for (size_t i = 0; i < segs.size(); i++) {
    const WSeg& g = segs[i];
    auto at = [&](double s, double off) { return g.a + g.u * s + g.n * off; };
    for (int f = 0; f < 2; f++) {
      const auto& face = f == 0 ? L[i] : R[i];
      double off = f == 0 ? h : -h;
      CPt from = face.first;
      for (auto& [s0, s1] : wall_gaps(ops[i])) {
        out.push_back({from, at(s0, off)});
        from = at(s1, off);
      }
      out.push_back({from, face.second});
    }
    for (auto& w : ops[i]) {
      out.push_back({at(w.s0, h), at(w.s0, -h)});
      out.push_back({at(w.s1, h), at(w.s1, -h)});
      wall_symbol(out, x.ops[(size_t)w.i], g, w.s0, w.s1, h);
    }
  }
  if (!(x.closed && segs.size() > 2)) {
    out.push_back({L.front().first, R.front().first});
    out.push_back({L.back().second, R.back().second});
  }
  return out;
}
// Lo macizo del muro en planta (para rellenarlo): un cuadrilátero por trozo entre huecos.
inline std::vector<std::vector<CPt>> wall_solid(const CadEnt& x) {
  std::vector<std::vector<CPt>> out;
  auto segs = wall_segs(x);
  if (segs.empty()) return out;
  double h = x.wt / 2;
  auto L = wall_face(x, segs, 1), R = wall_face(x, segs, -1);
  auto ops = wall_open_by_seg(x, segs);
  for (size_t i = 0; i < segs.size(); i++) {
    const WSeg& g = segs[i];
    auto at = [&](double s, double off) { return g.a + g.u * s + g.n * off; };
    CPt l0 = L[i].first, r0 = R[i].first;
    for (auto& [s0, s1] : wall_gaps(ops[i])) {
      out.push_back({l0, at(s0, h), at(s0, -h), r0});
      l0 = at(s1, h);
      r0 = at(s1, -h);
    }
    out.push_back({l0, L[i].second, R[i].second, r0});
  }
  return out;
}
// El tramo y la distancia sobre el eje del punto del muro más cercano a q (y el lado: 1 izquierda).
inline bool wall_project(const CadEnt& x, CPt q, double& along, int& side, double& dist) {
  dist = 1e300;
  bool ok = false;
  for (auto& g : wall_segs(x)) {
    double t = std::max(0.0, std::min(g.len, cdot(q - g.a, g.u)));
    CPt f = g.a + g.u * t;
    double d = cdist(q, f);
    if (d < dist) {
      dist = d;
      along = g.start + t;
      side = cdot(q - f, g.n) >= 0 ? 1 : -1;
      ok = true;
    }
  }
  return ok;
}
// Pone un hueco centrado en [at] del muro (dentro de su tramo y sin pisar los otros); -1 si no cabe.
inline int wall_insert(CadEnt& x, CadOpening o) {
  auto segs = wall_segs(x);
  for (auto& g : segs) {
    if (o.at < g.start - 1e-9 || o.at > g.start + g.len + 1e-9) continue;
    if (o.w > g.len - 1e-9) return -1;
    double c = std::max(g.start + o.w / 2, std::min(g.start + g.len - o.w / 2, o.at));
    for (auto& h : x.ops)
      if (std::fabs(h.at - c) < (h.w + o.w) / 2 - 1e-9) return -1;
    o.at = c;
    x.ops.push_back(o);
    std::sort(x.ops.begin(), x.ops.end(), [](const CadOpening& a, const CadOpening& b) { return a.at < b.at; });
    for (size_t i = 0; i < x.ops.size(); i++)
      if (std::fabs(x.ops[i].at - c) < 1e-12) return (int)i;
    return 0;
  }
  return -1;
}
// El hueco del muro bajo el punto (dentro de su ancho), o -1.
inline int wall_opening_at(const CadEnt& x, CPt q) {
  double along, dist;
  int side;
  if (!wall_project(x, q, along, side, dist) || dist > x.wt / 2 + 1e-9) return -1;
  for (size_t i = 0; i < x.ops.size(); i++)
    if (std::fabs(x.ops[i].at - along) <= x.ops[i].w / 2) return (int)i;
  return -1;
}
// Lo que se quita del muro por sus huecos (área de una cara, hasta la altura del muro).
inline double wall_holes(const CadEnt& x) {
  double a = 0, H = std::fabs(x.height);
  for (auto& o : x.ops) {
    double top = std::min(H > 0 ? H : o.sill + o.h, o.sill + o.h);
    a += o.w * std::max(0.0, top - o.sill);
  }
  return a;
}

// ---- la geometría de un objeto
// Su contorno como una línea quebrada (los círculos y arcos, en tramos cortos).
inline std::vector<CPt> cad_path(const CadEnt& x, bool& loop, int segs = 72) {
  loop = false;
  std::vector<CPt> o;
  switch (x.type) {
    case CE_LINE: return x.p;
    case CE_PLINE: loop = x.closed && x.p.size() > 2; return x.p;
    case CE_WALL: loop = true; return wall_outline(x);
    case CE_MESH: loop = x.p.size() > 2; return x.p;
    case CE_CIRCLE:
      if (x.p.empty()) return o;
      loop = true;
      for (int i = 0; i < segs; i++) o.push_back(polar(x.p[0], x.r, 360.0 * i / segs));
      return o;
    case CE_ARC: {
      if (x.p.empty()) return o;
      double s = sweep(x.a0, x.a1);
      int n = std::max(2, (int)std::ceil(segs * s / 360));
      for (int i = 0; i <= n; i++) o.push_back(polar(x.p[0], x.r, x.a0 + s * i / n));
      return o;
    }
    case CE_DIM:
      if (x.p.size() < 3) return x.p;
      {
        // la línea de cota, paralela a lo medido, por el tercer punto
        CPt d = x.p[1] - x.p[0];
        double l = std::hypot(d.x, d.y);
        if (l < 1e-12) return {x.p[0], x.p[1]};
        CPt n{-d.y / l, d.x / l};
        double off = cdot(x.p[2] - x.p[0], n);
        return {x.p[0], x.p[0] + n * off, x.p[1] + n * off, x.p[1]};
      }
    default: return x.p;
  }
}
inline double cad_len(const CadEnt& x) {
  switch (x.type) {
    case CE_LINE: return x.p.size() >= 2 ? cdist(x.p[0], x.p[1]) : 0;
    case CE_PLINE: {
      double l = 0;
      for (size_t i = 1; i < x.p.size(); i++) l += cdist(x.p[i - 1], x.p[i]);
      if (x.closed && x.p.size() > 2) l += cdist(x.p.back(), x.p[0]);
      return l;
    }
    case CE_CIRCLE: return 2 * CAD_PI * x.r;
    case CE_ARC: return x.r * rad(sweep(x.a0, x.a1));
    case CE_WALL: return wall_len(x);
    default: return 0;
  }
}
inline double cad_area(const CadEnt& x) {
  if (x.type == CE_CIRCLE) return CAD_PI * x.r * x.r;
  if (x.type == CE_WALL) return wall_len(x) * x.wt;   // lo que ocupa en planta
  if (x.type != CE_PLINE || !x.closed || x.p.size() < 3) return 0;
  double a = 0;
  for (size_t i = 0; i < x.p.size(); i++) a += ccross(x.p[i], x.p[(i + 1) % x.p.size()]);
  return std::fabs(a) / 2;
}
// Lo que mide una cota (en unidades del plano).
inline double dim_value(const CadEnt& x) { return x.p.size() >= 2 ? cdist(x.p[0], x.p[1]) : 0; }
struct CBox {
  double x0 = 1e300, y0 = 1e300, x1 = -1e300, y1 = -1e300;
  bool ok() const { return x0 <= x1 && y0 <= y1; }
  void add(CPt p) {
    x0 = std::min(x0, p.x); y0 = std::min(y0, p.y);
    x1 = std::max(x1, p.x); y1 = std::max(y1, p.y);
  }
  void add(const CBox& b) {
    if (b.ok()) { add(CPt{b.x0, b.y0}); add(CPt{b.x1, b.y1}); }
  }
};
inline CBox cad_box(const CadEnt& x) {
  CBox b;
  if (x.type == CE_TEXT && !x.p.empty()) {
    double w = std::max(1.0, (double)x.text.size()) * x.th * 0.62;
    CPt c[4] = {x.p[0], x.p[0] + CPt{w, 0}, x.p[0] + CPt{w, x.th}, x.p[0] + CPt{0, x.th}};
    for (auto& q : c) b.add(rot_pt(q, x.p[0], x.rot));
    return b;
  }
  bool loop;
  for (auto& q : cad_path(x, loop, 36)) b.add(q);
  return b;
}
inline CBox cad_extents(const CadPlan& pl, bool only_shown = true) {
  CBox b;
  for (auto& x : pl.e)
    if (!only_shown || pl.shown(x)) b.add(cad_box(x));
  for (auto& q : pl.ea.pts) b.add(CPt{q.x, q.y});   // el terreno
  return b;
}
// Lo cerca que pasa el objeto del punto (para elegirlo con un clic).
inline double cad_hit(const CadEnt& x, CPt q) {
  if (x.type == CE_TEXT) {
    CBox b = cad_box(x);
    if (q.x >= b.x0 && q.x <= b.x1 && q.y >= b.y0 && q.y <= b.y1) return 0;
    return 1e300;
  }
  if (x.type == CE_POINT) return x.p.empty() ? 1e300 : cdist(q, x.p[0]);
  if (x.type == CE_MESH && x.p.size() > 2) {   // una malla: dentro de su envolvente también vale
    bool in = false;
    for (size_t i = 0, j = x.p.size() - 1; i < x.p.size(); j = i++)
      if ((x.p[i].y > q.y) != (x.p[j].y > q.y) && q.x < (x.p[j].x - x.p[i].x) * (q.y - x.p[i].y) / (x.p[j].y - x.p[i].y) + x.p[i].x) in = !in;
    if (in) return 0;
  }
  if (x.type == CE_WALL) {   // dentro del espesor también vale
    double along, dist;
    int side;
    if (wall_project(x, q, along, side, dist) && dist <= x.wt / 2) return 0;
  }
  bool loop;
  auto pts = cad_path(x, loop);
  double d = 1e300;
  for (size_t i = 1; i < pts.size(); i++) d = std::min(d, seg_dist(q, pts[i - 1], pts[i]));
  if (loop && pts.size() > 2) d = std::min(d, seg_dist(q, pts.back(), pts[0]));
  if (pts.size() == 1) d = cdist(q, pts[0]);
  return d;
}
// ¿Está el objeto entero dentro del rectángulo (o lo toca, con cross)?
inline bool cad_in_box(const CadEnt& x, const CBox& r, bool cross) {
  bool loop;
  auto pts = x.type == CE_TEXT ? std::vector<CPt>{} : cad_path(x, loop, 36);
  if (x.type == CE_TEXT) {
    CBox b = cad_box(x);
    pts = {{b.x0, b.y0}, {b.x1, b.y1}};
  }
  auto in = [&](CPt p) { return p.x >= r.x0 && p.x <= r.x1 && p.y >= r.y0 && p.y <= r.y1; };
  if (pts.empty()) return false;
  if (!cross) {
    for (auto& p : pts)
      if (!in(p)) return false;
    return true;
  }
  for (auto& p : pts)
    if (in(p)) return true;
  CPt c[4] = {{r.x0, r.y0}, {r.x1, r.y0}, {r.x1, r.y1}, {r.x0, r.y1}}, o;
  for (size_t i = 1; i < pts.size(); i++)
    for (int k = 0; k < 4; k++)
      if (seg_cross(pts[i - 1], pts[i], c[k], c[(k + 1) % 4], o)) return true;
  return false;
}

// ---- cambiar objetos: mover, girar, escalar, simetría y desfase
inline void mesh_move(CadEnt& x, CPt d);
inline void mesh_rotate(CadEnt& x, CPt c, double a);
inline void mesh_scale(CadEnt& x, CPt c, double k);
inline void mesh_mirror(CadEnt& x, CPt a, CPt b);
inline void cad_move(CadEnt& x, CPt d) {
  for (auto& q : x.p) q = q + d;
  if (x.type == CE_MESH) mesh_move(x, d);
}
inline void cad_rotate(CadEnt& x, CPt c, double a) {
  for (auto& q : x.p) q = rot_pt(q, c, a);
  if (x.type == CE_MESH) mesh_rotate(x, c, a);
  if (x.type == CE_ARC) { x.a0 = norm_deg(x.a0 + a); x.a1 = norm_deg(x.a1 + a); }
  if (x.type == CE_TEXT) x.rot = norm_deg(x.rot + a);
}
inline void cad_scale(CadEnt& x, CPt c, double k) {
  for (auto& q : x.p) q = c + (q - c) * k;
  x.r *= k;
  x.th *= k;
  x.wt *= k;   // el muro: su espesor y dónde van sus huecos y su ancho (no sus alturas)
  for (auto& o : x.ops) { o.at *= k; o.w *= k; }
  if (x.type == CE_MESH) mesh_scale(x, c, k);
}
inline void cad_mirror(CadEnt& x, CPt a, CPt b) {
  for (auto& q : x.p) q = mirror_pt(q, a, b);
  if (x.type == CE_ARC) {
    double t = deg(std::atan2(b.y - a.y, b.x - a.x));
    double n0 = norm_deg(2 * t - x.a1), n1 = norm_deg(2 * t - x.a0);
    x.a0 = n0;
    x.a1 = n1;
  }
  // el texto se sigue leyendo al derecho: solo cambia de sitio
  for (auto& o : x.ops) o.side = -o.side;   // los huecos abren al otro lado
  if (x.type == CE_MESH) mesh_mirror(x, a, b);
}
// Una copia desplazada [d] hacia el lado de [side] (líneas, polilíneas, círculos y arcos).
inline bool cad_offset(const CadEnt& x, double d, CPt side, CadEnt& out) {
  out = x;
  out.id = 0;
  if (x.type == CE_CIRCLE || x.type == CE_ARC) {
    if (x.p.empty()) return false;
    double r = cdist(side, x.p[0]) > x.r ? x.r + d : x.r - d;
    if (r <= 1e-9) return false;
    out.r = r;
    return true;
  }
  if ((x.type != CE_LINE && x.type != CE_PLINE && x.type != CE_WALL) || x.p.size() < 2) return false;
  out.ops.clear();   // un muro paralelo, sin los huecos
  // el lado: el del tramo más cercano al punto
  size_t best = 1;
  double bd = 1e300;
  size_t n = x.p.size();
  bool loop = x.type != CE_LINE && x.closed && n > 2;
  for (size_t i = 1; i < n + (loop ? 1 : 0); i++) {
    double dd = seg_dist(side, x.p[i - 1], x.p[i % n]);
    if (dd < bd) { bd = dd; best = i; }
  }
  CPt a = x.p[best - 1], b = x.p[best % n];
  double s = ccross(b - a, side - a) > 0 ? 1 : -1;   // a la izquierda: +
  auto shift = [&](CPt p0, CPt p1, CPt& q0, CPt& q1) {
    CPt dv = p1 - p0;
    double l = std::hypot(dv.x, dv.y);
    if (l < 1e-12) { q0 = p0; q1 = p1; return; }
    CPt nn{-dv.y / l * d * s, dv.x / l * d * s};
    q0 = p0 + nn;
    q1 = p1 + nn;
  };
  size_t segs = loop ? n : n - 1;
  std::vector<std::pair<CPt, CPt>> sh(segs);
  for (size_t i = 0; i < segs; i++) shift(x.p[i], x.p[(i + 1) % n], sh[i].first, sh[i].second);
  out.p.clear();
  for (size_t i = 0; i < n; i++) {
    bool has_prev = loop || i > 0, has_next = loop || i < n - 1;
    if (!has_prev) { out.p.push_back(sh[0].first); continue; }
    if (!has_next) { out.p.push_back(sh[segs - 1].second); continue; }
    const auto& pa = sh[(i + segs - 1) % segs];
    const auto& pb2 = sh[i % segs];
    CPt c;
    if (line_cross(pa.first, pa.second, pb2.first, pb2.second, c)) out.p.push_back(c);
    else out.p.push_back(pb2.first);
  }
  return true;
}

// ---- puntos de forzado: extremos, puntos medios, centros, cuadrantes e intersecciones
enum SnapKind { SN_END, SN_MID, SN_CEN, SN_QUA, SN_INT, SN_COUNT };
inline void cad_snaps(const CadEnt& x, std::vector<std::pair<CPt, int>>& out) {
  switch (x.type) {
    case CE_LINE:
    case CE_PLINE: {
      bool loop = x.type == CE_PLINE && x.closed && x.p.size() > 2;
      for (auto& q : x.p) out.push_back({q, SN_END});
      size_t n = x.p.size();
      for (size_t i = 1; i < n + (loop ? 1 : 0); i++) out.push_back({(x.p[i - 1] + x.p[i % n]) * 0.5, SN_MID});
      break;
    }
    case CE_CIRCLE:
      if (x.p.empty()) break;
      out.push_back({x.p[0], SN_CEN});
      for (int k = 0; k < 4; k++) out.push_back({polar(x.p[0], x.r, k * 90.0), SN_QUA});
      break;
    case CE_ARC:
      if (x.p.empty()) break;
      out.push_back({x.p[0], SN_CEN});
      out.push_back({polar(x.p[0], x.r, x.a0), SN_END});
      out.push_back({polar(x.p[0], x.r, x.a1), SN_END});
      out.push_back({polar(x.p[0], x.r, x.a0 + sweep(x.a0, x.a1) / 2), SN_MID});
      break;
    case CE_TEXT: case CE_POINT:
      if (!x.p.empty()) out.push_back({x.p[0], SN_END});
      break;
    case CE_MESH:
      for (auto& q : x.p) out.push_back({q, SN_END});
      break;
    case CE_DIM:
      for (size_t i = 0; i < x.p.size() && i < 2; i++) out.push_back({x.p[i], SN_END});
      break;
    case CE_WALL: {
      for (auto& q : x.p) out.push_back({q, SN_END});   // el eje
      auto segs = wall_segs(x);
      for (auto& g : segs) out.push_back({(g.a + g.b) * 0.5, SN_MID});
      for (int s : {1, -1})
        for (auto& f : wall_face(x, segs, s)) { out.push_back({f.first, SN_END}); out.push_back({f.second, SN_END}); }
      break;
    }
    default: break;
  }
}
inline void cad_segments(const CadEnt& x, std::vector<std::pair<CPt, CPt>>& out) {
  if (x.type == CE_TEXT || x.type == CE_POINT || x.type == CE_DIM || x.type == CE_MESH) return;
  bool loop;
  auto pts = cad_path(x, loop, 48);
  for (size_t i = 1; i < pts.size(); i++) out.push_back({pts[i - 1], pts[i]});
  if (loop && pts.size() > 2) out.push_back({pts.back(), pts[0]});
}

// ---- el modelo en 3D (como la vista 3D del CAD de ERPSqlite): caras planas con su normal,
// sacadas de los objetos con altura; los muros, con sus huecos, mochetas, dinteles y alféizares
struct V3 {
  double x = 0, y = 0, z = 0;
};
inline V3 operator+(V3 a, V3 b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
inline V3 operator-(V3 a, V3 b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
inline V3 operator*(V3 a, double k) { return {a.x * k, a.y * k, a.z * k}; }
inline double vdot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
inline V3 vcross(V3 a, V3 b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
inline double vlen(V3 a) { return std::sqrt(vdot(a, a)); }
inline V3 vunit(V3 a) {
  double l = vlen(a);
  return l < 1e-12 ? a : a * (1 / l);
}
// Los materiales: el del objeto (el color de su capa), el muro, lo cortado, madera, metal y vidrio.
enum CadMat { MAT_OBJ, MAT_WALL, MAT_CUT, MAT_WOOD, MAT_METAL, MAT_GLASS };
struct Face3 {
  std::vector<V3> p;
  V3 n;
  int owner = 0, mat = MAT_OBJ;
  bool two = false;    // se ve por las dos caras (superficies sueltas, hojas y vidrios)
  bool soft = false;   // de un círculo o un arco (solo se marcan sus aristas de arriba y abajo)
  bool cap = false;    // tapa horizontal (puede ser cóncava)
  unsigned edges = ~0u;   // el bit i: la arista i (de p[i] a p[i+1]) se marca
  int mk = -1;            // el material (en cad_mats), si lo tiene
  unsigned rgb = 0;       // un color propio (el terreno), si no es 0
};
struct Line3 {
  V3 a, b;
  int owner = 0;
};
struct Scene3 {
  std::vector<Face3> f;
  std::vector<Line3> l;
  V3 lo{1e300, 1e300, 1e300}, hi{-1e300, -1e300, -1e300};
  bool ok() const { return lo.x <= hi.x; }
  void grow(V3 q) {
    lo = {std::min(lo.x, q.x), std::min(lo.y, q.y), std::min(lo.z, q.z)};
    hi = {std::max(hi.x, q.x), std::max(hi.y, q.y), std::max(hi.z, q.z)};
  }
  void add(Face3 x) {
    for (auto& q : x.p) grow(q);
    f.push_back(std::move(x));
  }
  void line(V3 a, V3 b, int owner) {
    grow(a);
    grow(b);
    l.push_back({a, b, owner});
  }
};
inline V3 v3(CPt p, double z) { return {p.x, p.y, z}; }
// Las caras de un muro hasta [cut] (0: entero). Los huecos de un tramo se cortan en franjas:
// en cada franja, lo macizo es lo que no tapa ningún hueco (también si van uno encima de otro).
inline void wall_faces3(const CadEnt& x, double cut, Scene3& s) {
  auto segs = wall_segs(x);
  if (segs.empty() || x.height == 0) return;
  double z0 = std::min(x.elev, x.elev + x.height), top = std::max(x.elev, x.elev + x.height);
  double z1 = cut > 0 ? std::min(top, cut) : top;
  if (z1 <= z0 + 1e-9) return;
  int top_mat = z1 < top - 1e-9 ? MAT_CUT : MAT_WALL;
  int mk = cad_mat_index(x.mat);
  double h = x.wt / 2;
  auto L = wall_face(x, segs, 1), R = wall_face(x, segs, -1);
  auto by = wall_open_by_seg(x, segs);
  auto add = [&](std::vector<V3> p, V3 n, int mat = MAT_WALL, bool two = false, unsigned edges = ~0u) {
    Face3 f;
    f.p = std::move(p);
    f.n = n;
    f.owner = x.id;
    f.mat = mat;
    f.two = two;
    f.edges = edges;
    if (mat == MAT_WALL) f.mk = mk;
    s.add(std::move(f));
  };
  auto clampz = [&](double z) { return std::max(z0, std::min(z1, z)); };
  for (size_t i = 0; i < segs.size(); i++) {
    const WSeg& g = segs[i];
    auto at = [&](double t, double off) { return g.a + g.u * t + g.n * off; };
    struct Hole {
      double s0, s1, zb, zt;
      int i;
    };
    std::vector<Hole> hs;
    for (auto& w : by[i]) {
      const CadOpening& o = x.ops[(size_t)w.i];
      double zb = clampz(x.elev + o.sill), zt = clampz(x.elev + o.sill + o.h);
      if (w.s1 - w.s0 > 1e-9 && zt > zb + 1e-9) hs.push_back({w.s0, w.s1, zb, zt, w.i});
    }
    std::vector<double> cuts{0, g.len};
    for (auto& o : hs) { cuts.push_back(o.s0); cuts.push_back(o.s1); }
    std::sort(cuts.begin(), cuts.end());
    cuts.erase(std::unique(cuts.begin(), cuts.end(), [](double a, double b) { return std::fabs(a - b) < 1e-9; }), cuts.end());
    V3 nl{g.n.x, g.n.y, 0}, nr{-g.n.x, -g.n.y, 0};
    for (size_t k = 0; k + 1 < cuts.size(); k++) {
      double a = cuts[k], b = cuts[k + 1];
      if (b - a < 1e-9) continue;
      bool first = k == 0, last = k + 2 == cuts.size();
      CPt la = first ? L[i].first : at(a, h), lb = last ? L[i].second : at(b, h);
      CPt ra = first ? R[i].first : at(a, -h), rb = last ? R[i].second : at(b, -h);
      // lo que tapan los huecos en esta franja, de abajo arriba
      std::vector<std::pair<double, double>> iv;
      for (auto& o : hs)
        if (o.s0 <= a + 1e-9 && o.s1 >= b - 1e-9) iv.push_back({o.zb, o.zt});
      std::sort(iv.begin(), iv.end());
      double z = z0;
      // las aristas de lado solo en los extremos del tramo: entre franjas, la cara sigue
      unsigned ea = first ? 8u : 0u, eb = last ? 2u : 0u, ra2 = first ? 2u : 0u, rb2 = last ? 8u : 0u;
      auto solid = [&](double za, double zb2) {
        add({v3(la, za), v3(lb, za), v3(lb, zb2), v3(la, zb2)}, nl, MAT_WALL, false, 1u | 4u | ea | eb);
        add({v3(rb, za), v3(ra, za), v3(ra, zb2), v3(rb, zb2)}, nr, MAT_WALL, false, 1u | 4u | ra2 | rb2);
      };
      for (auto& [lo, hi2] : iv) {
        if (lo > z + 1e-9) solid(z, lo);
        z = std::max(z, hi2);
      }
      if (z1 > z + 1e-9) solid(z, z1);
      unsigned ends = (first ? 8u : 0u) | (last ? 2u : 0u);
      if (z < z1 - 1e-9) add({v3(la, z1), v3(lb, z1), v3(rb, z1), v3(ra, z1)}, {0, 0, 1}, top_mat, false, 1u | 4u | ends);   // arriba
      if (z0 > 1e-9 && (iv.empty() || iv.front().first > z0 + 1e-9))
        add({v3(ra, z0), v3(rb, z0), v3(lb, z0), v3(la, z0)}, {0, 0, -1}, MAT_WALL, false, 1u | 4u | ends);   // abajo, si está en alto
    }
    // cada hueco: sus mochetas, el dintel, el alféizar y lo que lo cierra (hoja o vidrio)
    V3 un{g.u.x, g.u.y, 0};
    for (auto& o : hs) {
      const CadOpening& op = x.ops[(size_t)o.i];
      add({v3(at(o.s0, h), o.zb), v3(at(o.s0, -h), o.zb), v3(at(o.s0, -h), o.zt), v3(at(o.s0, h), o.zt)}, un);
      add({v3(at(o.s1, -h), o.zb), v3(at(o.s1, h), o.zb), v3(at(o.s1, h), o.zt), v3(at(o.s1, -h), o.zt)}, un * -1);
      if (o.zt < z1 - 1e-9) add({v3(at(o.s0, h), o.zt), v3(at(o.s1, h), o.zt), v3(at(o.s1, -h), o.zt), v3(at(o.s0, -h), o.zt)}, {0, 0, -1});
      if (o.zb > z0 + 1e-9) add({v3(at(o.s0, -h), o.zb), v3(at(o.s1, -h), o.zb), v3(at(o.s1, h), o.zb), v3(at(o.s0, h), o.zb)}, {0, 0, 1});
      int mat = op.door ? (op.op == "garage" ? MAT_METAL : MAT_WOOD) : MAT_GLASS;
      add({v3(at(o.s0, 0), o.zb), v3(at(o.s1, 0), o.zb), v3(at(o.s1, 0), o.zt), v3(at(o.s0, 0), o.zt)}, nl, mat, true);
    }
  }
  // los extremos de un muro abierto
  if (!(x.closed && segs.size() > 2)) {
    V3 u0{segs.front().u.x, segs.front().u.y, 0}, u1{segs.back().u.x, segs.back().u.y, 0};
    add({v3(R.front().first, z0), v3(L.front().first, z0), v3(L.front().first, z1), v3(R.front().first, z1)}, u0 * -1);
    add({v3(L.back().second, z0), v3(R.back().second, z0), v3(R.back().second, z1), v3(L.back().second, z1)}, u1);
  }
}
// Una tapa (que puede ser cóncava) en triángulos, por orejas: los índices de sus vértices.
inline std::vector<int> cad_triangulate(const std::vector<V3>& p) {
  std::vector<int> out, idx;
  int n = (int)p.size();
  if (n < 3) return out;
  double a2 = 0;
  for (int i = 0; i < n; i++) a2 += p[i].x * p[(i + 1) % n].y - p[(i + 1) % n].x * p[i].y;
  for (int i = 0; i < n; i++) idx.push_back(a2 >= 0 ? i : n - 1 - i);   // en sentido antihorario
  auto cr = [&](int a, int b, int c) { return (p[b].x - p[a].x) * (p[c].y - p[a].y) - (p[b].y - p[a].y) * (p[c].x - p[a].x); };
  int guard = 0;
  while (idx.size() > 3 && guard++ < 10000) {
    bool cut = false;
    for (size_t i = 0; i < idx.size(); i++) {
      int a = idx[(i + idx.size() - 1) % idx.size()], b = idx[i], c = idx[(i + 1) % idx.size()];
      if (cr(a, b, c) <= 1e-12) continue;   // no es una oreja (vértice entrante)
      bool inside = false;
      for (int q : idx) {
        if (q == a || q == b || q == c) continue;
        if (cr(a, b, q) >= 0 && cr(b, c, q) >= 0 && cr(c, a, q) >= 0) { inside = true; break; }
      }
      if (inside) continue;
      out.insert(out.end(), {a, b, c});
      idx.erase(idx.begin() + (long)i);
      cut = true;
      break;
    }
    if (!cut) break;   // un polígono raro: el resto, en abanico
  }
  for (size_t i = 1; i + 1 < idx.size(); i++) out.insert(out.end(), {idx[0], idx[i], idx[i + 1]});
  return out;
}
// Las juntas o vetas de un material sobre una cara (como en ERPSqlite): piezas alineadas con el
// mundo para que casen entre caras; [unit_m], metros por unidad del plano.
inline double cad_rand(double a, double b) {
  double x = std::sin(a * 12.9898 + b * 78.233) * 43758.5453;
  return x - std::floor(x);
}
// [min_row]: el alto mínimo de la hilada (en unidades del plano), para que de lejos no sea un borrón.
inline std::vector<std::pair<V3, V3>> cad_mat_lines(int mk, const std::vector<V3>& pts, V3 normal, double unit_m, double min_row = 0) {
  std::vector<std::pair<V3, V3>> out;
  if (mk < 0 || pts.size() < 3) return out;
  const CadMatDef& m = cad_mats()[(size_t)mk];
  if (m.row_mm <= 0) return out;
  V3 n = vunit(normal);
  bool vertical = std::fabs(n.z) < 0.999;   // muros y faldones: las hiladas, paralelas al suelo (en un tejado, al alero)
  V3 u = vertical ? vunit(vcross({0, 0, 1}, n)) : V3{1, 0, 0};
  V3 v = vertical ? vunit(vcross(n, u)) : V3{0, 1, 0};
  double d = vdot(pts[0], n), s0 = 1e300, s1 = -1e300, t0 = 1e300, t1 = -1e300;
  for (auto& p : pts) {
    s0 = std::min(s0, vdot(p, u)); s1 = std::max(s1, vdot(p, u));
    t0 = std::min(t0, vdot(p, v)); t1 = std::max(t1, vdot(p, v));
  }
  auto at = [&](double a, double b) { return u * a + v * b + n * d; };
  // las juntas, solo dentro de la cara (un triángulo, un trapecio o una tapa cóncava): cada tramo se corta con su contorno
  std::vector<CPt> poly;
  for (auto& p : pts) poly.push_back({vdot(p, u), vdot(p, v)});
  auto inside = [&](CPt q) {
    bool in = false;
    for (size_t i = 0, j = poly.size() - 1; i < poly.size(); j = i++)
      if ((poly[i].y > q.y) != (poly[j].y > q.y) && q.x < (poly[j].x - poly[i].x) * (q.y - poly[i].y) / (poly[j].y - poly[i].y) + poly[i].x) in = !in;
    return in;
  };
  std::vector<std::pair<V3, V3>> raw;
  auto clip_all = [&] {
    for (auto& [A, B] : raw) {
      CPt a2 = {vdot(A, u), vdot(A, v)}, b2 = {vdot(B, u), vdot(B, v)}, dd = b2 - a2;
      std::vector<double> ts = {0, 1};
      for (size_t i = 0, j = poly.size() - 1; i < poly.size(); j = i++) {
        CPt e0 = poly[j], e1 = poly[i], ed = e1 - e0;
        double den = dd.x * ed.y - dd.y * ed.x;
        if (std::fabs(den) < 1e-15) continue;
        double t = ((e0.x - a2.x) * ed.y - (e0.y - a2.y) * ed.x) / den, w = ((e0.x - a2.x) * dd.y - (e0.y - a2.y) * dd.x) / den;
        if (t > 0 && t < 1 && w >= 0 && w <= 1) ts.push_back(t);
      }
      std::sort(ts.begin(), ts.end());
      for (size_t k = 1; k < ts.size(); k++) {
        if (ts[k] - ts[k - 1] < 1e-9) continue;
        double tm = (ts[k] + ts[k - 1]) / 2;
        if (!inside({a2.x + dd.x * tm, a2.y + dd.y * tm})) continue;
        out.push_back({A + (B - A) * ts[k - 1], A + (B - A) * ts[k]});
      }
    }
  };
  double mm = 0.001 / unit_m, rowH = m.row_mm * mm, pieceL = m.piece_mm * mm;
  while (rowH < min_row || (t1 - t0) / rowH * std::max(1.0, (s1 - s0) / pieceL) > 3000) { rowH *= 2; pieceL *= 2; }   // sin miles de líneas
  std::string key = m.key;
  if (key == "grass") {   // briznas cortas repartidas (pseudoaleatorias pero fijas)
    for (double t = std::floor(t0 / rowH) * rowH; t < t1; t += rowH)
      for (double a = std::floor(s0 / pieceL) * pieceL; a < s1; a += pieceL) {
        double ss = a + cad_rand(a, t) * pieceL, tt = t + cad_rand(t, a) * rowH;
        raw.push_back({at(ss, tt), at(ss + pieceL * 0.2, tt + rowH * 0.5)});
      }
    clip_all();
    return out;
  }
  bool grid_only = key == "tile" || key == "concrete";
  long row = (long)std::floor(t0 / rowH);
  for (double t = row * rowH; t < t1; t += rowH, row++) {
    if (t > t0 + 1e-9) raw.push_back({at(s0, t), at(s1, t)});
    if (grid_only) continue;
    double shift = m.stagger && (row & 1) ? pieceL / 2 : 0;
    for (double a = std::floor(s0 / pieceL) * pieceL + shift; a < s1; a += pieceL) {
      double ss = key == "stone" ? a + (cad_rand(a, t) - 0.5) * pieceL * 0.5 : a;
      if (ss <= s0 || ss >= s1) continue;
      raw.push_back({at(ss, std::max(t, t0)), at(ss, std::min(t + rowH, t1))});
    }
  }
  if (grid_only)
    for (double a = std::floor(s0 / pieceL) * pieceL; a < s1; a += pieceL)
      if (a > s0 + 1e-9) raw.push_back({at(a, t0), at(a, t1)});
  clip_all();
  return out;
}
// La escena de un plano: lo que se ve (capas encendidas), hasta la altura [cut] si se corta.
// Lo que no tiene altura queda como líneas en su cota.
// Un tejado a cuatro aguas sobre el polígono [p] (antihorario), en la cota [z], con la pendiente [deg]:
// en un rectángulo, dos faldones de trapecio y dos de triángulo con la cumbrera a lo largo del lado largo;
// en otro polígono, una pirámide hacia su centro.
// deg < 0: a dos aguas (en un rectángulo, la cumbrera de punta a punta del lado largo y dos piñones)
inline std::vector<std::vector<V3>> hip_roof(const std::vector<CPt>& p, double z, double deg) {
  std::vector<std::vector<V3>> out;
  bool gable = deg < 0;
  double tg = std::tan(std::max(0.0, std::min(75.0, std::fabs(deg))) * CAD_PI / 180);
  if (p.size() < 3 || tg <= 0) return out;
  bool rect = p.size() == 4;
  for (size_t i = 0; rect && i < 4; i++) {
    CPt a = p[(i + 1) % 4] - p[i], b = p[(i + 2) % 4] - p[(i + 1) % 4];
    double la = std::hypot(a.x, a.y), lb = std::hypot(b.x, b.y);
    rect = la > 1e-9 && lb > 1e-9 && std::fabs((a.x * b.x + a.y * b.y) / (la * lb)) < 1e-3;
  }
  if (rect) {
    size_t s0 = cdist(p[0], p[1]) >= cdist(p[1], p[2]) ? 0 : 1;   // el lado largo, de q0 a q1
    CPt q0 = p[s0], q1 = p[(s0 + 1) % 4], q2 = p[(s0 + 2) % 4], q3 = p[(s0 + 3) % 4];
    double L = cdist(q0, q1), W = cdist(q1, q2), h = gable ? L / 2 : (L - W) / 2;
    CPt c = {(q0.x + q2.x) / 2, (q0.y + q2.y) / 2}, u = {(q1.x - q0.x) / L, (q1.y - q0.y) / L};
    double zt = z + W / 2 * tg;
    V3 r1 = {c.x - u.x * h, c.y - u.y * h, zt}, r2 = {c.x + u.x * h, c.y + u.y * h, zt};
    if (h > 1e-9) {
      out.push_back({v3(q0, z), v3(q1, z), r2, r1});
      out.push_back({v3(q2, z), v3(q3, z), r1, r2});
    } else {
      out.push_back({v3(q0, z), v3(q1, z), r1});
      out.push_back({v3(q2, z), v3(q3, z), r1});
    }
    out.push_back({v3(q1, z), v3(q2, z), r2});
    out.push_back({v3(q3, z), v3(q0, z), r1});
    return out;
  }
  CPt c = {0, 0};
  for (auto& q : p) c = {c.x + q.x / p.size(), c.y + q.y / p.size()};
  double r = 1e300;
  for (size_t i = 0; i < p.size(); i++) r = std::min(r, seg_dist(c, p[i], p[(i + 1) % p.size()]));
  V3 apex = {c.x, c.y, z + r * tg};
  for (size_t i = 0; i < p.size(); i++) out.push_back({v3(p[i], z), v3(p[(i + 1) % p.size()], z), apex});
  return out;
}
// ---- mesh-model-hook
// ---- earth-model-hook
inline Scene3 cad_scene(const CadPlan& pl, double cut = 0) {
  Scene3 s;
  earth_faces3(pl, s);   // el terreno con su desmonte y su terraplén
  for (auto& x : pl.e) {
    if (!pl.shown(x) || x.type == CE_TEXT || x.type == CE_DIM || x.type == CE_POINT) continue;
    if (x.type == CE_WALL && x.height != 0) { wall_faces3(x, cut, s); continue; }
    if (x.type == CE_MESH) { mesh_faces3(x, cut, s); continue; }
    bool loop;
    auto p = x.type == CE_WALL ? x.p : cad_path(x, loop, 48);
    if (x.type == CE_WALL) loop = x.closed && p.size() > 2;
    if (p.size() < 2) continue;
    double z0 = std::min(x.elev, x.elev + x.height), top = std::max(x.elev, x.elev + x.height);
    double z1 = cut > 0 ? std::min(top, cut) : top;
    if (x.height == 0 || x.type == CE_WALL || z1 <= z0 + 1e-9) {
      if (cut > 0 && z0 > cut) continue;
      for (size_t i = 1; i < p.size(); i++) s.line(v3(p[i - 1], z0), v3(p[i], z0), x.id);
      if (loop) s.line(v3(p.back(), z0), v3(p[0], z0), x.id);
      continue;
    }
    bool soft = x.type == CE_CIRCLE || x.type == CE_ARC;
    auto face = [&](std::vector<V3> q, V3 n, bool two, bool cap, int mat = MAT_OBJ, unsigned edges = ~0u) {
      Face3 f;
      f.p = std::move(q);
      f.n = n;
      f.owner = x.id;
      f.two = two;
      f.soft = soft && !cap;
      f.cap = cap;
      f.mat = mat;
      f.edges = edges;
      if (f.soft) f.edges = 1u | 4u;
      if (mat == MAT_OBJ) f.mk = cad_mat_index(x.mat);
      s.add(std::move(f));
    };
    if (loop) {
      double a2 = 0;
      for (size_t i = 0; i < p.size(); i++) a2 += ccross(p[i], p[(i + 1) % p.size()]);
      if (a2 < 0) std::reverse(p.begin(), p.end());   // en sentido antihorario: las normales, hacia fuera
      // un contorno curvo (muchos tramos que apenas giran, como un casco): sin la arista vertical en esos vértices
      size_t np = p.size();
      std::vector<char> smooth(np, 0);
      if (np >= 8)
        for (size_t i = 0; i < np; i++) {
          CPt u = p[i] - p[(i + np - 1) % np], w = p[(i + 1) % np] - p[i];
          double lu = std::hypot(u.x, u.y), lw = std::hypot(w.x, w.y);
          smooth[i] = lu > 1e-12 && lw > 1e-12 && cdot(u, w) / (lu * lw) > std::cos(20 * CAD_PI / 180);
        }
      for (size_t i = 0; i < np; i++) {
        CPt a = p[i], b = p[(i + 1) % np], d = b - a;
        if (std::hypot(d.x, d.y) < 1e-12) continue;
        unsigned ed = 1u | 4u | (smooth[(i + 1) % np] ? 0u : 2u) | (smooth[i] ? 0u : 8u);
        face({v3(a, z0), v3(b, z0), v3(b, z1), v3(a, z1)}, vunit({d.y, -d.x, 0}), false, false, MAT_OBJ, ed);
      }
      std::vector<V3> t, b;
      for (auto& q : p) t.push_back(v3(q, z1));
      for (size_t i = p.size(); i-- > 0;) b.push_back(v3(p[i], z0));
      std::vector<std::vector<V3>> roof = x.pitch != 0 && z1 >= top - 1e-9 ? hip_roof(p, top, x.pitch) : std::vector<std::vector<V3>>{};
      if (cut > 0 && !roof.empty() && cut < top + 1e-9) roof.clear();
      if (roof.empty()) face(t, {0, 0, 1}, false, true, z1 < top - 1e-9 ? MAT_CUT : MAT_OBJ);
      for (auto& q : roof) {   // los faldones, hacia fuera y hacia arriba
        V3 nn = vunit(vcross(q[1] - q[0], q[2] - q[0]));
        if (nn.z < 0) { std::reverse(q.begin(), q.end()); nn = {-nn.x, -nn.y, -nn.z}; }
        face(q, nn, false, false);
      }
      face(b, {0, 0, -1}, false, true);
    } else {
      for (size_t i = 1; i < p.size(); i++) {
        CPt a = p[i - 1], b = p[i], d = b - a;
        if (std::hypot(d.x, d.y) < 1e-12) continue;
        face({v3(a, z0), v3(b, z0), v3(b, z1), v3(a, z1)}, vunit({d.y, -d.x, 0}), true, false);
      }
    }
  }
  return s;
}

// ---- medir para el presupuesto: qué se mide según la unidad de la partida
enum CadQty { CQ_COUNT, CQ_LEN, CQ_AREA, CQ_SIDE, CQ_VOL, CQ_DOORS, CQ_WINDOWS, CQ_CUT, CQ_FILL, CQ_HAUL, CQ_BORROW, CQ_EAREA, CQ_N };   // del movimiento de tierras: desmonte, terraplén, transporte, préstamo y superficie
inline int cad_qty_for(const std::string& unit) {
  std::string u;
  for (char c : fold(unit))
    if (c != ' ' && c != '.') u += c;
  if (u == "m" || u == "ml" || u == "mts" || u == "metro" || u == "metros" || u == "lm") return CQ_LEN;
  if (u == "m2" || u == "m\xc2\xb2" || u == "metro2" || u == "sqm") return CQ_AREA;
  if (u == "m3" || u == "m\xc2\xb3" || u == "metro3") return CQ_VOL;
  return CQ_COUNT;
}
inline const char* cad_qty_key(int k) {
  static const char* const n[CQ_N] = {"count", "length", "area", "side", "volume", "doors", "windows", "cut", "fill", "haul", "borrow", "earth-area"};
  return n[std::max(0, std::min(CQ_N - 1, k))];
}
inline int cad_qty_from_key(const std::string& s) {
  for (int k = 0; k < CQ_N; k++)
    if (s == cad_qty_key(k)) return k;
  return CQ_COUNT;
}
// La medida de unos objetos (en m, m² y m³ según las unidades del plano).
inline double cad_measure(const CadPlan& pl, const std::vector<int>& ids, int kind) {
  if (kind >= CQ_CUT && kind <= CQ_EAREA) return earth_measure(pl, ids, kind - CQ_CUT);   // el movimiento de tierras (sin objetos: todo el terreno)
  double u = pl.unit_m(), q = 0;
  bool fine = false;   // las piezas (mallas) son pequeñas: su volumen en m³, con más decimales
  for (int id : ids) {
    const CadEnt* x = pl.find(id);
    if (!x) continue;
    if (kind == CQ_COUNT) { q += 1; continue; }
    if (kind == CQ_DOORS || kind == CQ_WINDOWS) {   // las puertas o las ventanas de los muros
      for (auto& o : x->ops)
        if (o.door == (kind == CQ_DOORS)) q += 1;
      continue;
    }
    if (x->type == CE_TEXT || x->type == CE_DIM || x->type == CE_POINT) continue;
    if (x->type == CE_MESH) {   // una malla: su superficie (área y caras) y su volumen
      fine = true;
      if (kind == CQ_AREA || kind == CQ_SIDE) q += mesh_area_u(*x) * u * u;
      else if (kind == CQ_VOL) q += mesh_volume_u(*x) * u * u * u;
      continue;
    }
    // un muro: una de sus caras sin los huecos, y su volumen sin ellos
    double holes = x->type == CE_WALL ? wall_holes(*x) : 0;
    switch (kind) {
      case CQ_LEN: q += cad_len(*x) * u; break;
      case CQ_AREA: q += cad_area(*x) * u * u / (x->pitch != 0 && x->closed ? std::cos(x->pitch * CAD_PI / 180) : 1.0); break;   // un tejado, en verdadera magnitud
      case CQ_SIDE: q += (cad_len(*x) * std::fabs(x->height) - holes) * u * u; break;
      default: q += (cad_area(*x) * std::fabs(x->height) - holes * x->wt) * u * u * u; break;
    }
  }
  return fine ? std::round(q * 1e9) / 1e9 : std::round(q * 10000) / 10000;
}
inline std::string cad_ids_text(const std::vector<int>& ids) {
  std::string o;
  for (int i : ids) o += (o.empty() ? "" : ",") + std::to_string(i);
  return o;
}
inline std::vector<int> cad_ids_parse(const std::string& s) {
  std::vector<int> o;
  for (auto& p : split(s, ',')) {
    std::string t = trim(p);
    if (!t.empty()) o.push_back(std::atoi(t.c_str()));
  }
  return o;
}

// ---- el plano en texto: así va dentro del .b30 (una línea por capa y por objeto)
inline std::string cad_esc(const std::string& s) {
  std::string o;
  for (char c : s) {
    if (c == '\\') o += "\\\\";
    else if (c == '\t') o += "\\t";
    else if (c == '\n') o += "\\n";
    else if (c == '\r') continue;
    else o += c;
  }
  return o;
}
inline std::string cad_unesc(const std::string& s) {
  std::string o;
  for (size_t i = 0; i < s.size(); i++) {
    if (s[i] != '\\' || i + 1 >= s.size()) { o += s[i]; continue; }
    char c = s[++i];
    o += c == 't' ? '\t' : c == 'n' ? '\n' : c;
  }
  return o;
}
inline std::string cad_to_text(const CadPlan& pl) {
  std::string o = "B30CAD\t1\t" + cad_esc(pl.name) + "\t" + std::to_string(pl.units) + "\t" + cad_esc(pl.cur) + "\t" + std::to_string(pl.next) + "\n";
  for (auto& l : pl.layers)
    o += "L\t" + cad_esc(l.name) + "\t" + std::to_string(l.color) + "\t" + (l.on ? "1" : "0") + "\t" + (l.locked ? "1" : "0") + "\n";
  for (auto& x : pl.e) {
    o += "E\t" + std::to_string(x.id) + "\t" + std::to_string(x.type) + "\t" + cad_esc(x.layer) + "\t" + std::to_string(x.color) + "\t" + (x.closed ? "1" : "0");
    for (double v : {x.r, x.a0, x.a1, x.th, x.rot, x.height, x.elev}) o += "\t" + plain(v, 9);
    o += "\t" + cad_esc(x.text) + "\t" + cad_esc(x.bim) + "\t";
    for (size_t i = 0; i < x.p.size(); i++) o += (i ? " " : "") + plain(x.p[i].x, 9) + "," + plain(x.p[i].y, 9);
    if (x.type == CE_WALL || !x.mat.empty() || x.pitch != 0) {   // el espesor y los huecos (tipo, forma, sitio, ancho, alto, antepecho, bisagra y lado)
      o += "\t" + plain(x.wt, 9) + "\t";
      for (size_t i = 0; i < x.ops.size(); i++) {
        const CadOpening& h = x.ops[i];
        o += (i ? " " : "") + std::string(h.door ? "d" : "w") + "," + h.op + "," + plain(h.at, 9) + "," + plain(h.w, 9) + "," + plain(h.h, 9) + "," +
             plain(h.sill, 9) + "," + (h.hinge_end ? "e" : "s") + "," + std::to_string(h.side);
      }
    }
    if (!x.mat.empty() || x.pitch != 0) o += "\t" + cad_esc(x.mat);   // el material
    if (x.pitch != 0) o += "\t" + plain(x.pitch, 6);                   // la pendiente del tejado
    o += "\n";
    if (x.type == CE_MESH) {   // la malla: su vista y sus vértices; y las aristas de su dibujo
      o += "MV\t" + std::to_string(x.id) + "\t" + std::to_string(x.view) + "\t";
      for (size_t i = 0; i < x.m.size(); i++) o += (i ? " " : "") + plain(x.m[i].x, 7) + "," + plain(x.m[i].y, 7) + "," + plain(x.m[i].z, 7);
      o += "\nML\t" + std::to_string(x.id) + "\t";
      for (size_t i = 0; i < x.ml.size(); i++) o += (i ? " " : "") + plain(x.ml[i].x, 7) + "," + plain(x.ml[i].y, 7);
      o += "\n";
    }
    if (!x.data.empty()) {   // los datos del SIG: clave y valor
      o += "XD\t" + std::to_string(x.id);
      for (auto& d : x.data) o += "\t" + cad_esc(d.first) + "\t" + cad_esc(d.second);
      o += "\n";
    }
  }
  // el SIG: dónde está, el mapa, su opacidad y los datos del color y del rótulo
  const CadGis& gi = pl.gis;
  if (gi.located() || gi.base != "osm" || !gi.field.empty() || !gi.label.empty())
    o += "GI\t" + (gi.located() ? plain(gi.lat, 9) : std::string()) + "\t" + (gi.located() ? plain(gi.lon, 9) : std::string()) + "\t" + plain(gi.rot, 9) + "\t" +
         cad_esc(gi.base) + "\t" + plain(gi.op, 4) + "\t" + cad_esc(gi.field) + "\t" + cad_esc(gi.label) + "\n";
  // el cálculo de estructuras (las versiones de antes se saltan estas líneas)
  auto P = [](CPt q) { return plain(q.x, 9) + "," + plain(q.y, 9); };
  const CadStruct& st = pl.st;
  if (!st.empty() || st.e != 21) o += "SE\t" + plain(st.e, 9) + "\n";
  for (auto& q : st.sup) o += "SS\t" + P(q.p) + "\t" + cad_esc(q.t) + "\n";
  for (auto& q : st.hin) o += "SH\t" + P(q) + "\n";
  for (auto& q : st.pl) o += "SP\t" + P(q.p) + "\t" + plain(q.v, 9) + "\t" + cad_esc(q.d) + "\n";
  for (auto& q : st.dl) o += "SL\t" + P(q.a) + "\t" + P(q.b) + "\t" + plain(q.q1, 9) + "\t" + plain(q.q2, 9) + "\t" + cad_esc(q.d) + "\n";
  // el movimiento de tierras: sus datos y sus puntos (nombre, x, y, cota y cota de proyecto)
  const CadEarth& ea = pl.ea;
  if (!ea.empty() || ea.has_lvl() || ea.sw != 1)
    o += "TE\t" + (ea.has_lvl() ? plain(ea.lvl, 9) : std::string()) + "\t" + plain(ea.sw, 9) + "\t" + plain(ea.tc, 9) + "\t" + plain(ea.tf, 9) + "\t" +
         std::to_string(ea.show) + "\t" + plain(ea.step, 9) + "\n";
  for (auto& r : ea.roads) {   // las carreteras: el eje y su sección, y los vértices de su rasante
    o += "TR\t" + std::to_string(r.axis) + "\t" + plain(r.w, 9) + "\t" + plain(r.cf, 9) + "\t" + plain(r.step, 9) + "\t" + plain(r.s0, 9) + "\t" + cad_esc(r.name) + "\n";
    for (auto& v : r.v) o += "TV\t" + plain(v[0], 9) + "\t" + plain(v[1], 9) + "\t" + plain(v[2], 9) + "\n";
  }
  if (pl.has_win()) o += "W\t" + plain(pl.wx0, 9) + "\t" + plain(pl.wy0, 9) + "\t" + plain(pl.wx1, 9) + "\t" + plain(pl.wy1, 9) + "\n";
  for (auto& q : ea.pts)
    o += "TP\t" + cad_esc(q.n) + "\t" + plain(q.x, 9) + "\t" + plain(q.y, 9) + "\t" + plain(q.z, 9) + "\t" + (q.has_zd() ? plain(q.zd, 9) : std::string()) + "\n";
  return o;
}
inline bool cad_from_text(const std::string& s, CadPlan& pl) {
  pl = CadPlan();
  pl.layers.clear();
  bool head = false;
  for (auto& line : split(s, '\n')) {
    auto f = split(line, '\t');
    if (f.empty()) continue;
    auto d = [&](size_t i) { double v = 0; if (i < f.size()) num(f[i], v); return v; };
    if (f[0] == "B30CAD" && f.size() >= 6) {
      head = true;
      pl.name = cad_unesc(f[2]);
      pl.units = (int)d(3);
      pl.cur = cad_unesc(f[4]);
      pl.next = std::max(1, (int)d(5));
    } else if (f[0] == "L" && f.size() >= 5) {
      pl.layers.push_back({cad_unesc(f[1]), (int)d(2), f[3] == "1", f[4] == "1"});
    } else if (f[0].size() == 2 && f[0][0] == 'S') {   // el cálculo de estructuras
      auto P = [&](size_t i) {
        CPt q;
        if (i < f.size()) {
          size_t c = f[i].find(',');
          if (c != std::string::npos) { num(f[i].substr(0, c), q.x); num(f[i].substr(c + 1), q.y); }
        }
        return q;
      };
      auto S = [&](size_t i) { return i < f.size() ? cad_unesc(f[i]) : std::string(); };
      if (f[0] == "SE") pl.st.e = d(1) > 0 ? d(1) : 21;
      else if (f[0] == "SS") pl.st.sup.push_back({P(1), S(2)});
      else if (f[0] == "SH") pl.st.hin.push_back(P(1));
      else if (f[0] == "SP") pl.st.pl.push_back({P(1), d(2), S(3)});
      else if (f[0] == "SL") pl.st.dl.push_back({P(1), P(2), d(3), d(4), S(5)});
    } else if (f[0] == "TE" && f.size() >= 5) {   // el movimiento de tierras
      double v;
      if (num(f[1], v)) pl.ea.lvl = v;
      pl.ea.sw = d(2) > 0 ? d(2) : 1;
      pl.ea.tc = d(3) > 0 ? d(3) : 1;
      pl.ea.tf = d(4) > 0 ? d(4) : 1.5;
      if (f.size() > 5) pl.ea.show = (int)d(5);
      if (f.size() > 6) pl.ea.step = std::max(0.0, d(6));
    } else if (f[0] == "TR" && f.size() >= 6) {
      EwRoad r;
      r.axis = (int)d(1);
      r.w = d(2) > 0 ? d(2) : 7;
      r.cf = d(3);
      r.step = d(4) > 0 ? d(4) : 20;
      r.s0 = d(5);
      if (f.size() > 6) r.name = cad_unesc(f[6]);
      pl.ea.roads.push_back(r);
    } else if (f[0] == "TV" && f.size() >= 4) {
      if (!pl.ea.roads.empty()) pl.ea.roads.back().v.push_back({d(1), d(2), std::max(0.0, d(3))});
    } else if (f[0] == "W" && f.size() >= 5) {
      pl.wx0 = d(1); pl.wy0 = d(2); pl.wx1 = d(3); pl.wy1 = d(4);
    } else if ((f[0] == "MV" || f[0] == "ML") && f.size() >= 3) {   // una malla
      CadEnt* x = nullptr;
      int id = (int)d(1);
      for (auto it = pl.e.rbegin(); it != pl.e.rend() && !x; ++it)
        if (it->id == id) x = &*it;
      if (!x) continue;
      const std::string& data = f.back();
      for (auto& pt : split(data, ' ')) {
        auto v = split(pt, ',');
        if (f[0] == "MV" && v.size() >= 3) {
          CP3 q;
          num(v[0], q.x); num(v[1], q.y); num(v[2], q.z);
          x->m.push_back(q);
        } else if (f[0] == "ML" && v.size() >= 2) {
          CPt q;
          num(v[0], q.x); num(v[1], q.y);
          x->ml.push_back(q);
        }
      }
      if (f[0] == "MV") {
        x->view = f.size() > 3 ? std::max(0, std::min(3, (int)d(2))) : 0;
        x->m.resize(x->m.size() / 3 * 3);
        x->me = mesh_feature_bits(x->m);
      }
    } else if (f[0] == "XD" && f.size() >= 2) {   // los datos del SIG de un objeto
      int id = (int)d(1);
      for (auto it = pl.e.rbegin(); it != pl.e.rend(); ++it)
        if (it->id == id) {
          for (size_t k = 2; k + 1 < f.size(); k += 2) it->data.push_back({cad_unesc(f[k]), cad_unesc(f[k + 1])});
          break;
        }
    } else if (f[0] == "GI" && f.size() >= 6) {   // el SIG
      double v;
      if (num(f[1], v)) pl.gis.lat = v;
      if (num(f[2], v)) pl.gis.lon = v;
      pl.gis.rot = d(3);
      pl.gis.base = cad_unesc(f[4]);
      pl.gis.op = std::max(0.0, std::min(1.0, d(5)));
      if (f.size() > 6) pl.gis.field = cad_unesc(f[6]);
      if (f.size() > 7) pl.gis.label = cad_unesc(f[7]);
    } else if (f[0] == "TP" && f.size() >= 5) {
      EPt q;
      q.n = cad_unesc(f[1]);
      q.x = d(2); q.y = d(3); q.z = d(4);
      double v;
      if (f.size() > 5 && num(f[5], v)) q.zd = v;
      pl.ea.pts.push_back(q);
    } else if (f[0] == "E" && f.size() >= 16) {
      CadEnt x;
      x.id = (int)d(1);
      x.type = std::max(0, std::min(CE_COUNT - 1, (int)d(2)));
      x.layer = cad_unesc(f[3]);
      x.color = (int)d(4);
      x.closed = f[5] == "1";
      x.r = d(6); x.a0 = d(7); x.a1 = d(8); x.th = d(9); x.rot = d(10); x.height = d(11); x.elev = d(12);
      x.text = cad_unesc(f[13]);
      x.bim = cad_unesc(f[14]);
      for (auto& pt : split(f[15], ' ')) {
        size_t c = pt.find(',');
        if (c == std::string::npos) continue;
        CPt q;
        num(pt.substr(0, c), q.x);
        num(pt.substr(c + 1), q.y);
        x.p.push_back(q);
      }
      x.wt = d(16);
      if (f.size() > 18) x.mat = cad_unesc(f[18]);
      if (f.size() > 19) x.pitch = std::max(-75.0, std::min(75.0, d(19)));
      if (f.size() > 17)
        for (auto& op : split(f[17], ' ')) {
          auto v = split(op, ',');
          if (v.size() < 8) continue;
          CadOpening h;
          h.door = v[0] != "w";
          h.op = v[1];
          num(v[2], h.at); num(v[3], h.w); num(v[4], h.h); num(v[5], h.sill);
          h.hinge_end = v[6] == "e";
          h.side = v[7] == "-1" ? -1 : 1;
          x.ops.push_back(h);
        }
      if (x.type == CE_WALL && x.wt <= 0) x.wt = 0.2 / pl.unit_m();
      pl.e.push_back(x);
      pl.next = std::max(pl.next, x.id + 1);
    }
  }
  if (pl.layers.empty()) pl.layers.push_back({"0", 7, true, false});
  if (!pl.layer(pl.cur)) pl.cur = pl.layers[0].name;
  return head;
}

// ---- DXF: leer (LINE, LWPOLYLINE, POLYLINE, CIRCLE, ARC, ELLIPSE, SPLINE, TEXT, MTEXT,
// POINT, SOLID, 3DFACE, DIMENSION e INSERT con sus bloques) y escribir (R12, que lee todo el mundo)
struct DxfPair {
  int code;
  std::string v;
};
struct DxfEnt {
  std::string type;
  std::vector<DxfPair> g;
  std::vector<DxfEnt> verts;   // POLYLINE: sus VERTEX
  std::string str(int c, const std::string& def = "") const {
    for (auto& p : g)
      if (p.code == c) return p.v;
    return def;
  }
  double d(int c, double def = 0) const {
    for (auto& p : g)
      if (p.code == c) { double v = def; num(p.v, v); return v; }
    return def;
  }
  std::vector<double> all(int c) const {
    std::vector<double> o;
    for (auto& p : g)
      if (p.code == c) { double v = 0; num(p.v, v); o.push_back(v); }
    return o;
  }
};
// Los textos de DXF: \U+00E9 y %%c, %%d, %%p; el MTEXT, sin sus códigos de formato.
inline std::string dxf_text(const std::string& s, bool mtext) {
  std::string o;
  for (size_t i = 0; i < s.size(); i++) {
    if (s.compare(i, 3, "\\U+") == 0 && i + 7 <= s.size()) {
      unsigned c = (unsigned)std::strtoul(s.substr(i + 3, 4).c_str(), nullptr, 16);
      if (c < 0x80) o += (char)c;
      else if (c < 0x800) { o += (char)(0xC0 | (c >> 6)); o += (char)(0x80 | (c & 0x3F)); }
      else { o += (char)(0xE0 | (c >> 12)); o += (char)(0x80 | ((c >> 6) & 0x3F)); o += (char)(0x80 | (c & 0x3F)); }
      i += 6;
      continue;
    }
    if (s.compare(i, 2, "%%") == 0 && i + 2 < s.size()) {
      char c = (char)std::tolower((unsigned char)s[i + 2]);
      if (c == 'c') { o += "\xc3\x98"; i += 2; continue; }
      if (c == 'd') { o += "\xc2\xb0"; i += 2; continue; }
      if (c == 'p') { o += "\xc2\xb1"; i += 2; continue; }
      if (c == 'u' || c == 'o') { i += 2; continue; }
    }
    if (mtext && s[i] == '\\' && i + 1 < s.size()) {
      char c = s[i + 1];
      if (c == 'P' || c == 'p') { o += '\n'; i++; continue; }
      if (c == '\\' || c == '{' || c == '}') { o += c; i++; continue; }
      if (c == '~') { o += ' '; i++; continue; }
      // \f…; \H…; \C…; \A…; \S…; y los demás con argumento hasta «;»
      if (std::strchr("fFHCcAaQqWwTtSsp", c)) {
        size_t e = s.find(';', i);
        if (e != std::string::npos) { i = e; continue; }
      }
      if (std::strchr("LlOoKk", c)) { i++; continue; }
    }
    if (mtext && (s[i] == '{' || s[i] == '}')) continue;
    o += s[i];
  }
  return o;
}
// Un texto para DXF: lo que no es ASCII, como \U+XXXX (lo entienden todos los programas).
inline std::string dxf_out_text(const std::string& s) {
  std::string o;
  for (size_t i = 0; i < s.size();) {
    unsigned char c = (unsigned char)s[i];
    if (c == '\n' || c == '\r') { o += ' '; i++; continue; }
    if (c < 0x80) { o += (char)c; i++; continue; }
    unsigned cp = 0;
    size_t n = (c >> 5) == 6 ? 2 : (c >> 4) == 14 ? 3 : (c >> 3) == 30 ? 4 : 1;
    cp = n == 2 ? (c & 0x1F) : n == 3 ? (c & 0x0F) : n == 4 ? (c & 0x07) : '?';
    for (size_t k = 1; k < n && i + k < s.size(); k++) cp = (cp << 6) | ((unsigned char)s[i + k] & 0x3F);
    i += n;
    if (cp > 0xFFFF) { o += '?'; continue; }
    char b[12];
    std::snprintf(b, sizeof b, "\\U+%04X", cp);
    o += b;
  }
  return o;
}
struct DxfBlock {
  CPt base;
  std::vector<DxfEnt> ents;
};
inline std::vector<DxfPair> dxf_pairs(const std::string& raw0) {
  std::vector<DxfPair> o;
  bool any = false;
  std::string raw = valid_utf8(raw0, any) ? raw0 : decode(raw0, "ANSI");
  size_t i = 0;
  auto next_line = [&](std::string& out) {
    if (i >= raw.size()) return false;
    size_t e = raw.find('\n', i);
    if (e == std::string::npos) e = raw.size();
    out = raw.substr(i, e - i);
    if (!out.empty() && out.back() == '\r') out.pop_back();
    i = e + 1;
    return true;
  };
  std::string a, b;
  while (next_line(a) && next_line(b)) {
    std::string t = trim(a);
    if (t.empty()) continue;
    o.push_back({std::atoi(t.c_str()), t == "1" || t == "3" ? b : trim(b)});
  }
  return o;
}
// Un objeto de DXF al plano (con la transformación del bloque en el que está).
struct DxfXf {
  CPt at, base;
  double sx = 1, sy = 1, rot = 0;
  std::string layer;   // la capa del INSERT: la que toman los objetos de la capa 0 del bloque
  int color = 256;
  CPt apply(CPt p) const {
    CPt q{(p.x - base.x) * sx, (p.y - base.y) * sy};
    return rot_pt(q, {0, 0}, rot) + at;
  }
};
inline void dxf_add(const DxfEnt& de, const std::vector<DxfXf>& xf, CadPlan& pl, const std::map<std::string, DxfBlock>& blocks, int depth) {
  auto P = [&](CPt p) {
    for (auto it = xf.rbegin(); it != xf.rend(); ++it) p = it->apply(p);
    return p;
  };
  double sc = 1, ang = 0;
  bool flip = false;
  for (auto& t : xf) {
    sc *= std::sqrt(std::fabs(t.sx * t.sy));
    ang += t.rot;
    if (t.sx * t.sy < 0) flip = !flip;
  }
  CadEnt x;
  x.layer = de.str(8, "0");
  x.color = (int)de.d(62, 256);
  if (x.color == 0 && !xf.empty()) x.color = xf.back().color;   // por bloque
  if (x.layer == "0" && !xf.empty() && !xf.back().layer.empty()) x.layer = xf.back().layer;
  x.height = de.d(39, 0) * sc;
  std::string t = de.type;
  auto pt = [&](int c) { return CPt{de.d(c), de.d(c + 10)}; };
  if (t == "LINE") {
    x.type = CE_LINE;
    x.p = {P(pt(10)), P(pt(11))};
    x.elev = de.d(30);
  } else if (t == "LWPOLYLINE") {
    x.type = CE_PLINE;
    x.closed = ((int)de.d(70) & 1) != 0;
    x.elev = de.d(38);
    // los vértices con su comba (42): un arco entre este y el siguiente
    std::vector<CPt> v;
    std::vector<double> bulge;
    for (auto& p : de.g) {
      if (p.code == 10) { double q = 0; num(p.v, q); v.push_back({q, 0}); bulge.push_back(0); }
      else if (p.code == 20 && !v.empty()) num(p.v, v.back().y);
      else if (p.code == 42 && !bulge.empty()) num(p.v, bulge.back());
    }
    size_t n = v.size();
    for (size_t i = 0; i < n; i++) {
      x.p.push_back(P(v[i]));
      bool last = i + 1 == n;
      if (std::fabs(bulge[i]) < 1e-9 || (last && !x.closed)) continue;
      CPt a = v[i], b = v[(i + 1) % n];
      double th4 = 4 * std::atan(bulge[i]), c = cdist(a, b);
      if (c < 1e-12) continue;
      double r = c / (2 * std::sin(th4 / 2));
      CPt m = (a + b) * 0.5, dv = (b - a) * (1 / c);
      double hh = r * std::cos(th4 / 2);
      CPt cen = m + CPt{-dv.y, dv.x} * hh;
      double s0 = std::atan2(a.y - cen.y, a.x - cen.x);
      int segs = std::max(2, (int)std::ceil(std::fabs(th4) / (CAD_PI / 18)));
      for (int k = 1; k < segs; k++) {
        double aa = s0 + th4 * k / segs;
        x.p.push_back(P(cen + CPt{std::fabs(r) * std::cos(aa), std::fabs(r) * std::sin(aa)}));
      }
    }
  } else if (t == "POLYLINE") {
    int fl = (int)de.d(70);
    if (fl & (16 | 64)) return;   // mallas
    x.type = CE_PLINE;
    x.closed = (fl & 1) != 0;
    x.elev = de.d(30);
    for (auto& v : de.verts) x.p.push_back(P({v.d(10), v.d(20)}));
  } else if (t == "CIRCLE" || t == "ARC") {
    x.type = t == "ARC" ? CE_ARC : CE_CIRCLE;
    x.p = {P(pt(10))};
    x.r = de.d(40) * sc;
    x.elev = de.d(30);
    if (t == "ARC") {
      x.a0 = norm_deg(de.d(50) + ang);
      x.a1 = norm_deg(de.d(51) + ang);
      if (flip) { double a0 = 180 - x.a1, a1 = 180 - x.a0; x.a0 = norm_deg(a0 + 2 * ang); x.a1 = norm_deg(a1 + 2 * ang); }
    }
  } else if (t == "ELLIPSE") {
    x.type = CE_PLINE;
    CPt c = pt(10), maj{de.d(11), de.d(21)};
    double ratio = de.d(40, 1), s0 = de.d(41, 0), s1 = de.d(42, 2 * CAD_PI);
    if (s1 <= s0) s1 += 2 * CAD_PI;
    bool full = std::fabs(s1 - s0 - 2 * CAD_PI) < 1e-6;
    CPt mn{-maj.y * ratio, maj.x * ratio};
    int segs = std::max(8, (int)std::ceil((s1 - s0) / (CAD_PI / 36)));
    for (int k = 0; k <= segs - (full ? 1 : 0); k++) {
      double a = s0 + (s1 - s0) * k / segs;
      x.p.push_back(P(c + maj * std::cos(a) + mn * std::sin(a)));
    }
    x.closed = full;
  } else if (t == "SPLINE") {
    x.type = CE_PLINE;
    auto fx = de.all(11), fy = de.all(21);
    auto cx = de.all(10), cy = de.all(20);
    const auto& xs = fx.size() >= 2 ? fx : cx;
    const auto& ys = fx.size() >= 2 ? fy : cy;
    for (size_t i = 0; i < xs.size() && i < ys.size(); i++) x.p.push_back(P({xs[i], ys[i]}));
    x.closed = ((int)de.d(70) & 1) != 0;
  } else if (t == "SOLID" || t == "3DFACE" || t == "TRACE") {
    x.type = CE_PLINE;
    x.closed = true;
    CPt q[4] = {pt(10), pt(11), pt(12), pt(13)};
    if (t != "3DFACE") std::swap(q[2], q[3]);   // SOLID: el orden es 1, 2, 4, 3
    for (auto& p : q) x.p.push_back(P(p));
    if (cdist(x.p[3], x.p[2]) < 1e-12) x.p.pop_back();
  } else if (t == "TEXT" || t == "MTEXT" || t == "ATTRIB") {
    x.type = CE_TEXT;
    x.text = de.str(1);
    if (t == "MTEXT") {
      std::string all;
      for (auto& p : de.g)
        if (p.code == 3) all += p.v;
      x.text = dxf_text(all + de.str(1), true);
    } else x.text = dxf_text(x.text, false);
    CPt at = pt(10);
    int ha = (int)de.d(72), va = (int)de.d(73);
    if (t == "TEXT" && (ha || va) && de.str(11) != "") at = pt(11);
    x.p = {P(at)};
    x.th = de.d(40, 1) * sc;
    x.rot = norm_deg(de.d(50) + ang);
    if (t == "MTEXT") {
      x.p[0] = x.p[0] - CPt{0, x.th};   // MTEXT se apoya arriba
      if (de.str(11) != "") x.rot = norm_deg(deg(std::atan2(de.d(21), de.d(11))) + ang);
    }
    if (trim(x.text).empty()) return;
  } else if (t == "POINT") {
    x.type = CE_POINT;
    x.p = {P(pt(10))};
  } else if (t == "DIMENSION") {
    int dt = (int)de.d(70) & 7;
    if ((dt == 0 || dt == 1) && de.str(13) != "") {
      x.type = CE_DIM;
      x.p = {P(pt(13)), P(pt(14)), P(pt(10))};
      std::string over = de.str(1);
      if (!over.empty() && over != "<>") x.text = dxf_text(over, true);
    } else {
      // las demás cotas: lo que dibuja su bloque
      auto it = blocks.find(de.str(2));
      if (it == blocks.end() || depth > 6) return;
      for (auto& be : it->second.ents) dxf_add(be, xf, pl, blocks, depth + 1);
      return;
    }
  } else if (t == "INSERT") {
    auto it = blocks.find(de.str(2));
    if (it == blocks.end() || depth > 6) return;
    int cols = std::max(1, (int)de.d(70, 1)), rows = std::max(1, (int)de.d(71, 1));
    double dc = de.d(44), dr = de.d(45);
    for (int r = 0; r < rows; r++)
      for (int c = 0; c < cols; c++) {
        DxfXf f;
        f.at = pt(10) + rot_pt({c * dc, r * dr}, {0, 0}, de.d(50));
        f.base = it->second.base;
        f.sx = de.d(41, 1);
        f.sy = de.d(42, 1);
        f.rot = de.d(50);
        f.layer = x.layer;
        f.color = x.color;
        auto inner = xf;
        inner.push_back(f);
        for (auto& be : it->second.ents) dxf_add(be, inner, pl, blocks, depth + 1);
      }
    return;
  } else return;
  // el identificador BIM, en los datos extendidos de BIM30 (1001 BIM30 / 1000 …)
  for (size_t i = 0; i < de.g.size(); i++)
    if (de.g[i].code == 1001 && de.g[i].v == "BIM30" && i + 1 < de.g.size() && de.g[i + 1].code == 1000) x.bim = dxf_text(de.g[i + 1].v, false);
  if (x.p.empty()) return;
  pl.ensure(x.layer);
  pl.add(x);
}
// Lee un DXF (ASCII) en un plano. Devuelve false si no lo parece.
inline bool read_dxf(const std::string& raw, CadPlan& pl, std::string& err) {
  auto ps = dxf_pairs(raw);
  if (ps.size() < 4) { err = tx::ERR_DXF; return false; }
  pl = CadPlan();
  pl.layers.clear();
  std::map<std::string, DxfBlock> blocks;
  std::vector<DxfEnt> ents;
  std::string section;
  int insunits = -1;
  size_t i = 0;
  // lee un objeto (desde su «0 TIPO» hasta el siguiente «0»)
  auto read_ent = [&](DxfEnt& e) {
    e.type = ps[i].v;
    i++;
    while (i < ps.size() && ps[i].code != 0) e.g.push_back(ps[i++]);
  };
  bool any = false;
  while (i < ps.size()) {
    if (ps[i].code != 0) { i++; continue; }
    const std::string& v = ps[i].v;
    if (v == "SECTION") {
      section = i + 1 < ps.size() ? ps[i + 1].v : "";
      any = true;
      i += 2;
      continue;
    }
    if (v == "ENDSEC") { section.clear(); i++; continue; }
    if (v == "EOF") break;
    if (section == "HEADER") { i++; continue; }
    if (section == "TABLES" && v == "LAYER") {
      DxfEnt e;
      read_ent(e);
      std::string n = e.str(2);
      if (n.empty()) continue;
      int c = (int)e.d(62, 7);
      CadLayer& l = pl.ensure(n, std::abs(c) ? std::abs(c) : 7);
      l.color = std::abs(c) ? std::abs(c) : 7;
      l.on = c >= 0 && ((int)e.d(70) & 1) == 0;
      l.locked = ((int)e.d(70) & 4) != 0;
      continue;
    }
    if (section == "BLOCKS" && v == "BLOCK") {
      DxfEnt b;
      read_ent(b);
      DxfBlock& blk = blocks[b.str(2)];
      blk.base = {b.d(10), b.d(20)};
      while (i < ps.size() && !(ps[i].code == 0 && ps[i].v == "ENDBLK")) {
        if (ps[i].code != 0) { i++; continue; }
        DxfEnt e;
        read_ent(e);
        if (e.type == "POLYLINE") {
          while (i < ps.size() && ps[i].code == 0 && ps[i].v == "VERTEX") { DxfEnt vx; read_ent(vx); e.verts.push_back(vx); }
          if (i < ps.size() && ps[i].code == 0 && ps[i].v == "SEQEND") { DxfEnt s; read_ent(s); }
        }
        blk.ents.push_back(e);
      }
      continue;
    }
    if (section == "ENTITIES") {
      DxfEnt e;
      read_ent(e);
      if (e.type == "POLYLINE") {
        while (i < ps.size() && ps[i].code == 0 && ps[i].v == "VERTEX") { DxfEnt vx; read_ent(vx); e.verts.push_back(vx); }
        if (i < ps.size() && ps[i].code == 0 && ps[i].v == "SEQEND") { DxfEnt s; read_ent(s); }
      }
      ents.push_back(e);
      continue;
    }
    i++;
  }
  // las unidades: $INSUNITS (4 mm, 5 cm, 6 m)
  for (size_t k = 0; k + 1 < ps.size(); k++)
    if (ps[k].code == 9 && ps[k].v == "$INSUNITS") { insunits = std::atoi(ps[k + 1].v.c_str()); break; }
  if (!any) { err = tx::ERR_DXF; return false; }
  for (auto& e : ents) dxf_add(e, {}, pl, blocks, 0);
  if (pl.layers.empty()) pl.layers.push_back({"0", 7, true, false});
  if (!pl.layer("0")) pl.layers.insert(pl.layers.begin(), {"0", 7, true, false});
  pl.cur = "0";
  if (insunits == 4) pl.units = 2;
  else if (insunits == 5) pl.units = 1;
  else if (insunits == 6) pl.units = 0;
  else {   // sin unidades: por el tamaño (un edificio de más de 1000 unidades va en milímetros)
    CBox b = cad_extents(pl, false);
    pl.units = b.ok() && std::max(b.x1 - b.x0, b.y1 - b.y0) > 1500 ? 2 : 0;
  }
  return true;
}
inline std::string write_dxf(const CadPlan& pl) {
  std::string o;
  auto g = [&](int c, const std::string& v) { o += std::to_string(c) + "\n" + v + "\n"; };
  auto gd = [&](int c, double v) { g(c, plain(v, 9)); };
  CBox b = cad_extents(pl, false);
  if (!b.ok()) b = {0, 0, 10, 10};
  g(0, "SECTION"); g(2, "HEADER");
  g(9, "$ACADVER"); g(1, "AC1009");
  g(9, "$INSUNITS"); g(70, pl.units == 2 ? "4" : pl.units == 1 ? "5" : "6");
  g(9, "$EXTMIN"); gd(10, b.x0); gd(20, b.y0); gd(30, 0);
  g(9, "$EXTMAX"); gd(10, b.x1); gd(20, b.y1); gd(30, 0);
  g(0, "ENDSEC");
  g(0, "SECTION"); g(2, "TABLES");
  g(0, "TABLE"); g(2, "LTYPE"); g(70, "1");
  g(0, "LTYPE"); g(2, "CONTINUOUS"); g(70, "0"); g(3, "Solid line"); g(72, "65"); g(73, "0"); gd(40, 0);
  g(0, "ENDTAB");
  g(0, "TABLE"); g(2, "LAYER"); g(70, std::to_string(pl.layers.size()));
  for (auto& l : pl.layers) {
    g(0, "LAYER"); g(2, dxf_out_text(l.name)); g(70, l.locked ? "4" : "0");
    g(62, std::to_string(l.on ? std::abs(l.color) : -std::abs(l.color))); g(6, "CONTINUOUS");
  }
  g(0, "ENDTAB");
  g(0, "TABLE"); g(2, "APPID"); g(70, "1");
  g(0, "APPID"); g(2, "BIM30"); g(70, "0");
  g(0, "ENDTAB");
  g(0, "ENDSEC");
  g(0, "SECTION"); g(2, "ENTITIES");
  auto common = [&](const CadEnt& x, const std::string& layer) {
    g(8, dxf_out_text(layer));
    if (x.color >= 1 && x.color <= 255) g(62, std::to_string(x.color));
    if (x.height != 0) gd(39, x.height);
  };
  auto xdata = [&](const CadEnt& x) {
    if (x.bim.empty()) return;
    g(1001, "BIM30");
    g(1000, dxf_out_text(x.bim));
  };
  auto line = [&](const CadEnt& x, CPt a, CPt c) {
    g(0, "LINE"); common(x, x.layer);
    gd(10, a.x); gd(20, a.y); gd(30, x.elev); gd(11, c.x); gd(21, c.y); gd(31, x.elev);
  };
  auto text = [&](const CadEnt& x, CPt at, double h, double rot, const std::string& s) {
    g(0, "TEXT"); common(x, x.layer);
    gd(10, at.x); gd(20, at.y); gd(30, x.elev); gd(40, h); g(1, dxf_out_text(s));
    if (rot != 0) gd(50, rot);
  };
  for (auto& x : pl.e) {
    switch (x.type) {
      case CE_LINE:
        if (x.p.size() < 2) break;
        line(x, x.p[0], x.p[1]);
        xdata(x);
        break;
      case CE_PLINE:
        g(0, "POLYLINE"); common(x, x.layer); g(66, "1"); gd(10, 0); gd(20, 0); gd(30, x.elev); g(70, x.closed ? "1" : "0");
        xdata(x);
        for (auto& q : x.p) { g(0, "VERTEX"); g(8, dxf_out_text(x.layer)); gd(10, q.x); gd(20, q.y); gd(30, x.elev); }
        g(0, "SEQEND"); g(8, dxf_out_text(x.layer));
        break;
      case CE_CIRCLE: case CE_ARC:
        if (x.p.empty()) break;
        g(0, x.type == CE_ARC ? "ARC" : "CIRCLE"); common(x, x.layer);
        gd(10, x.p[0].x); gd(20, x.p[0].y); gd(30, x.elev); gd(40, x.r);
        if (x.type == CE_ARC) { gd(50, x.a0); gd(51, x.a1); }
        xdata(x);
        break;
      case CE_TEXT:
        if (x.p.empty()) break;
        {
          auto lines = split(x.text, '\n');
          for (size_t k = 0; k < lines.size(); k++) {
            CPt at = rot_pt(x.p[0] - CPt{0, x.th * 1.5 * (double)k}, x.p[0], x.rot);
            text(x, at, x.th, x.rot, lines[k]);
            if (k == 0) xdata(x);
          }
        }
        break;
      case CE_WALL: {
        // el muro dibujado: sus caras, jambas y los símbolos de sus huecos (con su altura)
        bool first = true;
        for (auto& pr : wall_prims(x))
          for (size_t i = 1; i < pr.size(); i++) {
            line(x, pr[i - 1], pr[i]);
            if (first) { xdata(x); first = false; }
          }
        break;
      }
      case CE_MESH:
        if (x.view == MV_TOP) {   // en planta: sus triángulos (3DFACE), a su cota
          for (size_t t = 0; t + 2 < x.m.size(); t += 3) {
            g(0, "3DFACE"); g(8, dxf_out_text(x.layer));
            if (x.color >= 1 && x.color <= 255) g(62, std::to_string(x.color));
            for (int k = 0; k < 4; k++) {
              const CP3& q = x.m[t + (size_t)std::min(k, 2)];
              gd(10 + k, q.x); gd(20 + k, q.y); gd(30 + k, q.z + x.elev);
            }
            if (t == 0) xdata(x);
          }
        } else
          for (size_t i = 0; i + 1 < x.ml.size(); i += 2) line(x, x.ml[i], x.ml[i + 1]);   // otra vista: su dibujo
        break;
      case CE_POINT:
        if (x.p.empty()) break;
        g(0, "POINT"); common(x, x.layer); gd(10, x.p[0].x); gd(20, x.p[0].y); gd(30, x.elev);
        xdata(x);
        break;
      case CE_DIM: {
        // en R12, la cota va dibujada: sus líneas y su texto
        bool loop;
        auto pts = cad_path(x, loop);
        if (pts.size() < 4) break;
        line(x, pts[0], pts[1]);
        line(x, pts[1], pts[2]);
        line(x, pts[2], pts[3]);
        double a = deg(std::atan2(pts[2].y - pts[1].y, pts[2].x - pts[1].x));
        if (a > 90.01 || a < -89.99) a += 180;
        double h = std::max(0.05, x.th > 0 ? x.th : dim_value(x) * 0.04);
        std::string v = x.text.empty() ? plain(std::round(dim_value(x) * 100) / 100, 2) : x.text;
        CPt mid = (pts[1] + pts[2]) * 0.5;
        CPt at = rot_pt(mid - CPt{v.size() * h * 0.31, -h * 0.4}, mid, a);
        text(x, at, h, norm_deg(a), v);
        break;
      }
      default: break;
    }
  }
  g(0, "ENDSEC");
  g(0, "EOF");
  return o;
}

// ---- el plano de ejemplo: la planta tipo del edificio de 12 viviendas (26 × 20 m), con
// sus objetos marcados con los identificadores IFC de las mediciones del presupuesto
inline CadPlan cad_sample() {
  CadPlan pl;
  pl.name = tx::CAD_SAMPLE_NAME;
  pl.units = 0;
  pl.layers = {{"0", 7, true, false}, {tx::CAD_L_FACADE, 1, true, false}, {tx::CAD_L_WALLS, 8, true, false}, {tx::CAD_L_STRUCT, 5, true, false},
               {tx::CAD_L_FOUND, 30, true, false}, {tx::CAD_L_MEP, 3, true, false}, {tx::CAD_L_DIMS, 140, true, false}, {tx::CAD_L_TEXT, 7, true, false}};
  auto add = [&](int type, const std::string& layer, std::vector<CPt> p, double height = 0, const std::string& bim = "", bool closed = false) {
    CadEnt x;
    x.type = type;
    x.layer = layer;
    x.p = std::move(p);
    x.height = height;
    x.bim = bim;
    x.closed = closed;
    return pl.add(x);
  };
  auto rect = [&](const std::string& layer, double x0, double y0, double w, double h, double height, const std::string& bim, double elev = 0) {
    int id = add(CE_PLINE, layer, {{x0, y0}, {x0 + w, y0}, {x0 + w, y0 + h}, {x0, y0 + h}}, height, bim, true);
    pl.find(id)->elev = elev;
    return id;
  };
  // El sótano (vaciado, bajo el forjado) y el forjado de la planta (su cara de arriba, en la cota 0)
  rect(tx::CAD_L_FOUND, -3.2, 0.7, 32.4, 18.6, 3.2, "IFC_10021", -3.5);
  rect(tx::CAD_L_STRUCT, 0, 0, 26, 20, 0.3, "IFC_10201", -0.3);
  // Muros (con espesor) y sus huecos: a [at] metros del inicio del eje
  auto wall = [&](const std::string& layer, std::vector<CPt> p, double th, double height, const std::string& bim, bool closed,
                  std::vector<CadOpening> ops) {
    CadEnt x;
    x.type = CE_WALL;
    x.layer = layer;
    x.p = std::move(p);
    x.wt = th;
    x.height = height;
    x.bim = bim;
    x.closed = closed;
    x.ops = std::move(ops);
    return pl.add(x);
  };
  auto win = [](double at, int floor = 0) {
    CadOpening o; o.door = false; o.op = "double"; o.at = at; o.w = 1.2; o.h = 1.2; o.sill = 0.9 + 3.1 * floor; return o;
  };
  // Las ventanas de una fachada en sus cuatro plantas (de 3,10 m), una encima de otra
  auto floors = [&](std::vector<double> ats) {
    std::vector<CadOpening> o;
    for (double a : ats)
      for (int f = 0; f < 4; f++) o.push_back(win(a, f));
    std::stable_sort(o.begin(), o.end(), [](const CadOpening& a, const CadOpening& b) { return a.at < b.at; });
    return o;
  };
  auto door = [](double at, double w, int side, bool hinge_end = false) {
    CadOpening o;
    o.at = at; o.w = w; o.h = w >= 0.9 ? 2.10 : 2.03; o.side = side; o.hinge_end = hinge_end;
    return o;
  };
  // Fachadas de 30 cm: principal (sur), posterior (norte) y laterales, con las ventanas de la planta
  wall(tx::CAD_L_FACADE, {{0, 0}, {26, 0}}, 0.3, 12.5, "IFC_10601", false, floors({3, 9, 17, 23}));
  wall(tx::CAD_L_FACADE, {{26, 20}, {0, 20}}, 0.3, 12.5, "IFC_10602", false, floors({3, 9, 17, 23}));
  wall(tx::CAD_L_FACADE, {{26, 0}, {26, 20}}, 0.3, 12.5, "IFC_10603", false, floors({4, 16}));
  wall(tx::CAD_L_FACADE, {{0, 20}, {0, 0}}, 0.3, 12.5, "IFC_10603", false, floors({4, 16}));
  // Zapatas: 12 de 2,20 (Z1) en el perímetro y 8 de 1,80 (Z2) dentro
  for (int i = 0; i < 4; i++)
    for (int j : {0, 1, 2}) {
      double cx = 1.5 + i * 7.66, cy = j == 0 ? 1.5 : j == 1 ? 10 : 18.5;
      rect(tx::CAD_L_FOUND, cx - 1.1, cy - 1.1, 2.2, 2.2, 0.8, "IFC_10110", -4.3);   // bajo el sótano
    }
  for (int i = 0; i < 4; i++)
    for (int j : {0, 1}) {
      double cx = 5.3 + i * 5.1, cy = j == 0 ? 6 : 14;
      rect(tx::CAD_L_FOUND, cx - 0.9, cy - 0.9, 1.8, 1.8, 0.7, "IFC_10111", -4.2);
    }
  // Tabiques de 10 cm entre viviendas y el pasillo, con la puerta de entrada de cada vivienda
  wall(tx::CAD_L_WALLS, {{0.15, 8.5}, {11, 8.5}}, 0.1, 2.7, "", false, {door(9.2, 0.925, -1)});
  wall(tx::CAD_L_WALLS, {{15, 8.5}, {25.85, 8.5}}, 0.1, 2.7, "", false, {door(1.6, 0.925, -1, true)});
  wall(tx::CAD_L_WALLS, {{0.15, 11.5}, {11, 11.5}}, 0.1, 2.7, "", false, {door(9.2, 0.925, 1)});
  wall(tx::CAD_L_WALLS, {{15, 11.5}, {25.85, 11.5}}, 0.1, 2.7, "", false, {door(1.6, 0.925, 1, true)});
  wall(tx::CAD_L_WALLS, {{13, 0.15}, {13, 8.5}}, 0.1, 2.7, "", false, {});
  wall(tx::CAD_L_WALLS, {{13, 11.5}, {13, 19.85}}, 0.1, 2.7, "", false, {});
  // El núcleo: escalera y ascensor, con su puerta al pasillo
  wall(tx::CAD_L_WALLS, {{11, 8.5}, {15, 8.5}, {15, 11.5}, {11, 11.5}}, 0.2, 2.7, "", true, {door(12.5, 0.825, 1)});
  rect(tx::CAD_L_MEP, 11.4, 8.9, 1.6, 1.6, 0, "IFC_10701");
  add(CE_LINE, tx::CAD_L_MEP, {{11.4, 8.9}, {13, 10.5}}, 0, "IFC_10701");
  add(CE_LINE, tx::CAD_L_MEP, {{13, 8.9}, {11.4, 10.5}}, 0, "IFC_10701");
  // Cuadros eléctricos: el principal en el portal y uno por vivienda (en planta tipo: 4)
  {
    CadEnt c;
    c.type = CE_CIRCLE;
    c.layer = tx::CAD_L_MEP;
    c.p = {{14.3, 1.0}};
    c.r = 0.35;
    c.bim = "IFC_10382";
    pl.add(c);
    for (CPt q : {CPt{2, 7.6}, CPt{24, 7.6}, CPt{2, 12.4}, CPt{24, 12.4}}) {
      c.p = {q};
      c.r = 0.25;
      c.bim = "IFC_10383";
      pl.add(c);
    }
  }
  // Rótulos de las viviendas y del núcleo
  auto label = [&](CPt at, const std::string& s, double h) {
    CadEnt t;
    t.type = CE_TEXT;
    t.layer = tx::CAD_L_TEXT;
    t.p = {at};
    t.th = h;
    t.text = s;
    pl.add(t);
  };
  label({3.2, 4}, pb::fmt(tx::CAD_SAMPLE_FLAT, {"A"}), 0.55);
  label({16.4, 4}, pb::fmt(tx::CAD_SAMPLE_FLAT, {"B"}), 0.55);
  label({3.2, 15.5}, pb::fmt(tx::CAD_SAMPLE_FLAT, {"C"}), 0.55);
  label({16.4, 15.5}, pb::fmt(tx::CAD_SAMPLE_FLAT, {"D"}), 0.55);
  label({11.3, 11.9}, tx::CAD_SAMPLE_CORE, 0.35);
  // Cotas generales
  CadEnt d;
  d.type = CE_DIM;
  d.layer = tx::CAD_L_DIMS;
  d.th = 0.45;
  d.p = {{0, 0}, {26, 0}, {0, -2.2}};
  pl.add(d);
  d.p = {{26, 0}, {26, 20}, {28.4, 0}};
  pl.add(d);
  // Los materiales (para la vista 3D y el render): fachadas de ladrillo, núcleo de bloque,
  // tabiques enlucidos y la estructura y las zapatas de hormigón
  for (auto& x : pl.e) {
    if (x.layer == tx::CAD_L_FACADE) x.mat = "brick";
    else if (x.type == CE_WALL && x.closed) x.mat = "block";
    else if (x.type == CE_WALL) x.mat = "plaster";
    else if (x.layer == tx::CAD_L_STRUCT || x.bim == "IFC_10110" || x.bim == "IFC_10111") x.mat = "concrete";
  }
  pl.cur = tx::CAD_L_WALLS;
  return pl;
}
''';

const _budgetCadView = r'''
// ============================================================ el CAD: operaciones JSON, el visor y el editor
namespace pb {

// Una medida de puerta o ventana: con dos decimales, o tres si hace falta (0,825).
inline std::string cad_size(double m) {
  return number(m, std::fabs(m * 100 - std::round(m * 100)) > 1e-6 ? 3 : 2);
}

// ---- dibujar con JSON: las operaciones del CAD de ERPSqlite ({"ops": [...]}, ángulos en
// grados) y el dibujo entero ({"entities": [...]}). Lo mismo que usará la IA para dibujar.
inline bool jnum(const Json& j, double& v) {
  if (j.t == Json::NUM) { v = j.n; return true; }
  if (j.t == Json::STR) return num(j.s, v);
  return false;
}
inline double jd(const Json& j, const char* a, const char* b, double def) {
  double v;
  if (jnum(j[a], v)) return v;
  if (b && jnum(j[b], v)) return v;
  return def;
}
inline std::string js(const Json& j, const char* a, const char* b = nullptr) {
  const Json& x = j[a].t != Json::NUL ? j[a] : b ? j[b] : j[a];
  if (x.t == Json::STR) return x.s;
  if (x.t == Json::NUM) return plain(x.n, 6);
  return "";
}
inline bool jpt(const Json& j, CPt& p) {
  if (j.t == Json::ARR && j.a.size() >= 2) return jnum(j.a[0], p.x) && jnum(j.a[1], p.y);
  if (j.t == Json::OBJ) return jnum(j["x"], p.x) && jnum(j["y"], p.y);
  return false;
}
inline const char* cad_type_key(int t) {
  static const char* const k[CE_COUNT] = {"line", "pline", "circle", "arc", "text", "dim", "point", "wall", "mesh"};
  return k[std::max(0, std::min(CE_COUNT - 1, t))];
}
// Un objeto del formato JSON (radians: los ángulos del archivo de ERPSqlite).
// Un dato del SIG desde JSON: el texto, o el número o el sí/no escritos como texto.
inline std::string gis_jval(const Json& v) {
  if (v.t == Json::STR) return v.s;
  if (v.t == Json::NUM) return plain(v.n, 9);
  if (v.t == Json::BOOL) return v.b ? "true" : "false";
  return "";
}
// Los datos del SIG de un objeto («d»: {"tipo": "farola", "altura": 4}); vacío o null quita la clave.
inline void gis_read_data(const Json& d, CadEnt& x) {
  if (d.t != Json::OBJ) return;
  for (auto& kv : d.o) {
    std::string k = trim(kv.first);
    if (!k.empty()) x.set(k, trim(gis_jval(kv.second)));
  }
}
inline bool cad_from_json(const Json& j, CadPlan& pl, CadEnt& x, bool radians) {
  std::string t = js(j, "t", "type");
  int type = -1;
  for (int k = 0; k < CE_COUNT; k++)
    if (t == cad_type_key(k)) type = k;
  if (t == "polyline" || t == "lwpolyline") type = CE_PLINE;
  if (type < 0) return false;
  x = CadEnt();
  x.type = type;
  const Json& pts = j["p"].t == Json::ARR ? j["p"] : j["pts"].t == Json::ARR ? j["pts"] : j["points"];
  for (auto& q : pts.a) {
    CPt p;
    if (jpt(q, p)) x.p.push_back(p);
  }
  size_t need = type == CE_LINE || type == CE_PLINE || type == CE_WALL ? 2 : type == CE_DIM ? 3 : type == CE_MESH ? 0 : 1;
  if (x.p.size() < need) return false;
  if (type == CE_LINE) x.p.resize(2);
  x.layer = js(j, "l", "layer");
  if (x.layer.empty()) x.layer = pl.cur;
  double c;
  if (jnum(j["c"], c) || jnum(j["color"], c)) x.color = (int)c;
  x.r = jd(j, "r", "radius", 0);
  x.text = js(j, "x", "text");
  x.th = jd(j, "h", nullptr, 0);
  x.bim = js(j, "g", "tag");
  x.closed = j["cl"].t == Json::BOOL ? j["cl"].b : j["closed"].b;
  x.height = jd(j, "hz", "height3d", 0);
  x.elev = jd(j, "z", "elev", 0);
  x.mat = js(j, "mt", "material");
  if (cad_mat_index(x.mat) < 0) x.mat.clear();
  x.pitch = std::max(-75.0, std::min(75.0, jd(j, "pt", "pitch", 0)));
  double k = radians ? 180 / CAD_PI : 1;
  x.a0 = norm_deg(jd(j, "a0", nullptr, 0) * k);
  x.a1 = norm_deg(jd(j, "a1", nullptr, 0) * k);
  x.rot = jd(j, "rot", nullptr, 0) * k;
  if ((type == CE_CIRCLE || type == CE_ARC) && x.r <= 0) return false;
  if (type == CE_MESH) {   // una malla: "m" con sus vértices ([x, y, z, x, y, z…] o [[x, y, z]…]), "v" su vista y "ml" su dibujo
    std::vector<double> v;
    for (auto& q : j["m"].a) {
      double d;
      if (q.t == Json::ARR) for (auto& c : q.a) { if (jnum(c, d)) v.push_back(d); }
      else if (jnum(q, d)) v.push_back(d);
    }
    for (size_t i = 0; i + 2 < v.size(); i += 3) x.m.push_back({v[i], v[i + 1], v[i + 2]});
    x.m.resize(x.m.size() / 3 * 3);
    if (x.m.size() < 3) return false;
    x.view = mesh_view_from(js(j, "v", "view"));
    std::vector<double> l;
    for (auto& q : j["ml"].a) { double d; if (jnum(q, d)) l.push_back(d); }
    CPt at = x.p.empty() ? CPt{0, 0} : x.p[0];
    if (l.size() >= 4 && x.p.size() >= 3) {
      for (size_t i = 0; i + 1 < l.size(); i += 2) x.ml.push_back({l[i], l[i + 1]});
      x.ml.resize(x.ml.size() / 2 * 2);
      bool closed = false;
      x.me = mesh_feature_bits(x.m, &closed);
      x.closed = closed;
    } else mesh_build(x, at);
  }
  if (type == CE_WALL) {   // el muro de ERPSqlite: "xd": {"th": espesor, "ops": [huecos]}
    const Json& xd = j["xd"].t == Json::OBJ ? j["xd"] : j;
    x.wt = jd(xd, "th", "thickness", 0);
    if (x.wt <= 0) x.wt = 0.2 / pl.unit_m();
    if (x.height == 0) x.height = 2.7 / pl.unit_m();
    for (auto& o : xd["ops"].a) {
      CadOpening h;
      h.door = o["k"].str() != "window" && o["kind"].str() != "window";
      static const std::set<std::string> door_ops = {"simple", "double", "sliding", "garage"}, win_ops = {"single", "double", "sliding", "fixed", "tilt"};
      std::string op = o["op"].str();
      h.op = (h.door ? door_ops : win_ops).count(op) ? op : h.door ? "simple" : "single";
      h.at = jd(o, "at", nullptr, 0);
      h.w = jd(o, "w", "width", h.door ? 0.825 : 1.2) ;
      h.h = jd(o, "h", "height", h.door ? 2.03 : 1.2);
      h.sill = jd(o, "sill", nullptr, h.door ? 0 : 0.9);
      h.hinge_end = o["hg"].str() == "e";
      double sd;
      h.side = jnum(o["sd"], sd) && sd < 0 ? -1 : 1;
      if (h.w > 0 && h.h > 0) x.ops.push_back(h);
    }
    std::sort(x.ops.begin(), x.ops.end(), [](const CadOpening& a, const CadOpening& b) { return a.at < b.at; });
  }
  if (type == CE_TEXT && x.th <= 0) x.th = 0.3 / pl.unit_m();
  if (type == CE_DIM && x.th <= 0) x.th = 0.25 / pl.unit_m();
  gis_read_data(j["d"].t == Json::OBJ ? j["d"] : j["data"], x);
  return true;
}
inline Json cad_to_json_ent(const CadEnt& x, bool mesh_full = true) {
  Json o = Json::object();
  auto n = [](double v) { Json j; j.t = Json::NUM; j.n = std::round(v * 1e6) / 1e6; return j; };
  o.set("t", Json::text(cad_type_key(x.type)));
  Json p = Json::array();
  for (auto& q : x.p) {
    Json a = Json::array();
    a.a.push_back(n(q.x));
    a.a.push_back(n(q.y));
    p.a.push_back(a);
  }
  o.set("p", p);
  o.set("l", Json::text(x.layer));
  if (x.color >= 1 && x.color <= 255) o.set("c", n(x.color));
  if (!x.bim.empty()) o.set("g", Json::text(x.bim));
  if (x.closed) o.set("cl", Json::boolean(true));
  if (x.type == CE_CIRCLE || x.type == CE_ARC) o.set("r", n(x.r));
  if (x.type == CE_ARC) { o.set("a0", n(x.a0)); o.set("a1", n(x.a1)); }
  if (x.type == CE_TEXT) { o.set("x", Json::text(x.text)); o.set("h", n(x.th)); if (x.rot != 0) o.set("rot", n(x.rot)); }
  if (x.type == CE_DIM && !x.text.empty()) o.set("x", Json::text(x.text));
  if (x.height != 0) o.set("hz", n(x.height));
  if (x.elev != 0) o.set("z", n(x.elev));
  if (!x.mat.empty()) o.set("mt", Json::text(x.mat));
  if (x.pitch != 0) o.set("pt", n(x.pitch));
  if (x.type == CE_MESH) {
    o.set("v", Json::text(mesh_view_key(x.view)));
    if (mesh_full) {
      Json m = Json::array(), l = Json::array();
      for (auto& q : x.m) { m.a.push_back(n(q.x)); m.a.push_back(n(q.y)); m.a.push_back(n(q.z)); }
      for (auto& q : x.ml) { l.a.push_back(n(q.x)); l.a.push_back(n(q.y)); }
      o.set("m", m);
      o.set("ml", l);
    } else {   // para leerlo (la API): cuánto es, no sus vértices
      o.set("triangles", n((double)mesh_tris(x)));
      o.set("closed", Json::boolean(x.closed));
    }
  }
  if (x.type == CE_WALL) {
    Json xd = Json::object(), ops = Json::array();
    xd.set("th", n(x.wt));
    for (auto& h : x.ops) {
      Json k = Json::object();
      k.set("k", Json::text(h.door ? "door" : "window"));
      k.set("op", Json::text(h.op));
      k.set("at", n(h.at));
      k.set("w", n(h.w));
      k.set("h", n(h.h));
      if (h.sill != 0) k.set("sill", n(h.sill));
      if (h.hinge_end) k.set("hg", Json::text("e"));
      if (h.side != 1) k.set("sd", n(-1));
      ops.a.push_back(k);
    }
    if (!ops.a.empty()) xd.set("ops", ops);
    o.set("xd", xd);
  }
  if (!x.data.empty()) {
    Json d = Json::object();
    for (auto& kv : x.data) d.set(kv.first, Json::text(kv.second));
    o.set("d", d);
  }
  return o;
}
// El SIG del plano en JSON (para la API y el formato del plano).
inline Json gis_to_json(const CadGis& g) {
  Json o = Json::object();
  if (g.located()) {
    o.set("lat", Json::number(std::round(g.lat * 1e9) / 1e9));
    o.set("lon", Json::number(std::round(g.lon * 1e9) / 1e9));
  }
  if (g.rot != 0) o.set("rot", Json::number(g.rot));
  o.set("base", Json::text(g.base));
  o.set("opacity", Json::number(std::round(g.op * 1000) / 1000));
  if (!g.field.empty()) o.set("color_by", Json::text(g.field));
  if (!g.label.empty()) o.set("label_by", Json::text(g.label));
  return o;
}
// Cambia lo que lleva el JSON: lat, lon (null las quita: sin ubicar), rot, base, opacity, color_by, label_by.
// Devuelve false (y por qué) si algo no vale.
inline bool gis_from_json(const Json& j, CadGis& g, std::string& err) {
  auto has = [&](const char* k) {
    for (auto& kv : j.o)
      if (kv.first == k) return true;
    return false;
  };
  if (has("lat") || has("lon")) {
    if (j["lat"].t == Json::NUL && j["lon"].t == Json::NUL) g.lat = g.lon = std::numeric_limits<double>::quiet_NaN();
    else {
      double la, lo;
      if (!jnum(j["lat"], la) || !jnum(j["lon"], lo) || la < -85 || la > 85 || lo < -180 || lo > 180) { err = "\"lat\" (-85 to 85) and \"lon\" (-180 to 180) go together, in degrees."; return false; }
      g.lat = la;
      g.lon = lo;
    }
  }
  double v;
  if (jnum(j["rot"], v)) g.rot = std::remainder(v, 360.0);
  if (has("base")) {
    std::string b = trim(j["base"].str());
    if (b.empty() || b == "no") b = "none";
    if (b != "none" && b != "osm" && b != "sat" && b != "topo" && !(b.find("{z}") != std::string::npos && b.find("{x}") != std::string::npos && b.find("{y}") != std::string::npos)) {
      err = "\"base\" is none, osm (streets), sat (satellite), topo (topographic) or a tile URL template with {z}, {x} and {y}.";
      return false;
    }
    g.base = b;
  }
  if (jnum(j["opacity"], v) || jnum(j["op"], v)) g.op = std::max(0.0, std::min(1.0, v));
  if (has("color_by")) g.field = trim(j["color_by"].str());
  if (has("label_by")) g.label = trim(j["label_by"].str());
  return true;
}
// El plano entero en JSON: sus capas y una operación «add» con los objetos (se vuelve a
// leer con cad_json_apply, aquí o en el CAD de ERPSqlite).
inline std::string cad_to_json(const CadPlan& pl, bool mesh_full = true) {
  Json root = Json::object(), ops = Json::array();
  root.set("format", Json::text("bim30-cad"));
  root.set("name", Json::text(pl.name));
  root.set("units", Json::text(pl.units == 2 ? "mm" : pl.units == 1 ? "cm" : "m"));
  for (auto& l : pl.layers) {
    Json op = Json::object();
    op.set("op", Json::text("layer"));
    op.set("name", Json::text(l.name));
    Json c;
    c.t = Json::NUM;
    c.n = l.color;
    op.set("color", c);
    ops.a.push_back(op);
  }
  Json add = Json::object(), ents = Json::array();
  add.set("op", Json::text("add"));
  for (auto& x : pl.e) ents.a.push_back(cad_to_json_ent(x, mesh_full));
  add.set("entities", ents);
  ops.a.push_back(add);
  if (pl.gis.located() || pl.gis.base != "osm" || !pl.gis.field.empty() || !pl.gis.label.empty()) {   // el SIG
    Json g = gis_to_json(pl.gis);
    g.set("op", Json::text("gis"));
    ops.a.push_back(g);
  }
  root.set("ops", ops);
  return json_text(root);
}
// Los objetos que elige un «sel»: ids, tags (el identificador BIM o el nombre), layer o selected.
inline std::vector<int> cad_select(const CadPlan& pl, const Json& sel, const std::set<int>& selected) {
  std::vector<int> o;
  auto add = [&](int id) { if (std::find(o.begin(), o.end(), id) == o.end()) o.push_back(id); };
  if (sel.t != Json::OBJ) return o;
  if (sel["selected"].b)
    for (int id : selected) add(id);
  for (auto& i : sel["ids"].a) {
    double v;
    if (jnum(i, v) && pl.find((int)v)) add((int)v);
  }
  std::vector<std::string> tags;
  for (auto& t : sel["tags"].a) tags.push_back(fold(t.str()));
  if (!sel["tag"].str().empty()) tags.push_back(fold(sel["tag"].str()));
  for (auto& x : pl.e) {
    if (x.bim.empty()) continue;
    std::string g = fold(x.bim);
    for (auto& t : tags)
      if (g == t || (g.size() > t.size() && g.compare(0, t.size(), t) == 0 && (g[t.size()] == ' ' || std::isdigit((unsigned char)g[t.size()])))) { add(x.id); break; }
  }
  std::string layer = fold(sel["layer"].str());
  if (!layer.empty())
    for (auto& x : pl.e)
      if (fold(x.layer) == layer) add(x.id);
  return o;
}
// Aplica un JSON al plano. Devuelve los objetos añadidos o cambiados (-1: no es válido).
inline int cad_json_apply(CadPlan& pl, const std::string& text, std::set<int>& selected, std::string& message) {
  // la IA a veces lo envuelve en ```json … ```: se toma del primer { al último }
  size_t a = text.find('{'), b = text.rfind('}');
  if (a == std::string::npos || b == std::string::npos || b < a) return -1;
  bool ok = false;
  Json root = parse_json(text.substr(a, b - a + 1), &ok);
  if (!ok || root.t != Json::OBJ) return -1;
  message = root["message"].str();
  bool radians = root["format"].str() == "erpsqlite-cad";
  std::string units = root["units"].str();
  if (units == "mm") pl.units = 2;
  else if (units == "cm") pl.units = 1;
  else if (units == "m") pl.units = 0;
  Json ops = root["ops"];
  if (ops.t != Json::ARR && root["entities"].t == Json::ARR) {   // el dibujo entero: sus capas y sus objetos
    ops = Json::array();
    for (auto& l : root["layers"].a) {
      Json op = l;
      op.set("op", Json::text("layer"));
      ops.a.push_back(op);
    }
    Json add = Json::object();
    add.set("op", Json::text("add"));
    add.set("entities", root["entities"]);
    ops.a.push_back(add);
  }
  if (ops.t != Json::ARR) return -1;
  int changes = 0;
  std::set<int> made;
  for (auto& op : ops.a) {
    std::string k = op["op"].str();
    auto targets = cad_select(pl, op["sel"], selected);
    if (k == "layer") {
      std::string n = trim(op["name"].str());
      if (n.empty()) continue;
      CadLayer& l = pl.ensure(n);
      double c;
      if (jnum(op["color"], c) && c >= 1 && c <= 255) l.color = (int)c;
      if (op["on"].t == Json::BOOL) l.on = op["on"].b;
      if (op["locked"].t == Json::BOOL) l.locked = op["locked"].b;
    } else if (k == "window") {   // la ventana de las láminas: [x0, y0, x1, y1]; null o [] la quita
      const Json& bx = op["box"];
      double v[4];
      bool ok = bx.t == Json::ARR && bx.a.size() == 4;
      for (int i = 0; ok && i < 4; i++) ok = jnum(bx.a[(size_t)i], v[i]);
      if (ok && v[2] > v[0] && v[3] > v[1]) { pl.wx0 = v[0]; pl.wy0 = v[1]; pl.wx1 = v[2]; pl.wy1 = v[3]; }
      else pl.wx0 = pl.wy0 = pl.wx1 = pl.wy1 = 0;
      changes++;
    } else if (k == "gis") {   // el SIG: dónde está el plano, el mapa y los colores
      std::string err;
      if (gis_from_json(op, pl.gis, err)) changes++;
    } else if (k == "current_layer") {
      std::string n = trim(op["name"].str());
      if (!n.empty()) { pl.ensure(n); pl.cur = n; }
    } else if (k == "add") {
      for (auto& e : op["entities"].a) {
        CadEnt x;
        if (!cad_from_json(e, pl, x, radians)) continue;
        made.insert(pl.add(x));
        changes++;
      }
    } else if (k == "delete") {
      for (int id : targets)
        if (pl.erase(id)) changes++;
    } else if (k == "move" || k == "copy") {
      CPt d{jd(op, "dx", nullptr, 0), jd(op, "dy", nullptr, 0)};
      for (int id : targets) {
        CadEnt* x = pl.find(id);
        if (!x) continue;
        if (k == "copy") { CadEnt c = *x; cad_move(c, d); made.insert(pl.add(c)); }
        else cad_move(*x, d);
        changes++;
      }
    } else if (k == "rotate" || k == "scale" || k == "mirror") {
      CPt base, p1, p2;
      jpt(op["base"], base);
      jpt(op["p1"], p1);
      jpt(op["p2"], p2);
      bool keep = op["keep"].t == Json::BOOL ? op["keep"].b : false;
      for (int id : targets) {
        CadEnt* x = pl.find(id);
        if (!x) continue;
        if (k == "rotate") cad_rotate(*x, base, jd(op, "angle", nullptr, 0));
        else if (k == "scale") { double f = jd(op, "factor", nullptr, 1); if (f > 0) cad_scale(*x, base, f); }
        else if (keep) { CadEnt c = *x; cad_mirror(c, p1, p2); made.insert(pl.add(c)); }
        else cad_mirror(*x, p1, p2);
        changes++;
      }
    } else if (k == "set") {
      for (int id : targets) {
        CadEnt* x = pl.find(id);
        if (!x) continue;
        std::string l = op["layer"].str();
        if (!l.empty()) { pl.ensure(l); x->layer = l; }
        double v;
        if (op["color"].t == Json::NUL && op.o.size() && std::any_of(op.o.begin(), op.o.end(), [](const std::pair<std::string, Json>& p) { return p.first == "color"; })) x->color = 256;
        else if (jnum(op["color"], v)) x->color = (int)v;
        if (op["tag"].t == Json::STR) x->bim = op["tag"].s;
        if (op["text"].t == Json::STR) x->text = op["text"].s;
        if (jnum(op["hz"], v)) x->height = v;
        if (x->type == CE_WALL && jnum(op["th"], v) && v > 0) x->wt = v;
        if (jnum(op["z"], v)) x->elev = v;
        if (op["mt"].t == Json::STR) x->mat = cad_mat_index(op["mt"].s) >= 0 ? op["mt"].s : "";
        if (jnum(op["pt"], v)) x->pitch = std::max(-75.0, std::min(75.0, v));
        gis_read_data(op["d"].t == Json::OBJ ? op["d"] : op["data"], *x);
        changes++;
      }
    }
  }
  if (!made.empty()) selected = made;
  return changes;
}

// ---- DWG: es un formato cerrado; se pasa a DXF con un conversor gratuito si está
// instalado (ODA File Converter o LibreDWG), como en el CAD de ERPSqlite
inline std::string cad_tmp() {
  if (const char* t = fl_getenv("DMS_BUDGET_TMP")) return t;
#ifdef _WIN32
  const char* t = fl_getenv("TEMP");
  return t ? t : ".";
#else
  const char* t = fl_getenv("TMPDIR");
  return t && *t ? std::string(t) : std::string("/tmp");
#endif
}
inline std::string dwg_tool() {
  if (const char* t = fl_getenv("DMS_BUDGET_DWG")) return t;   // pruebas
  std::vector<std::string> paths;
#ifdef _WIN32
  // ODA File Converter se instala en una carpeta con su versión
  for (const char* base : {"C:\\Program Files\\ODA", "C:\\Program Files (x86)\\ODA"}) {
    dirent** list = nullptr;
    int n = fl_filename_list(base, &list);
    for (int i = 0; i < n; i++) {
      std::string d = list[i]->d_name;
      while (!d.empty() && (d.back() == '/' || d.back() == '\\')) d.pop_back();
      if (d.find("ODAFileConverter") != std::string::npos) paths.push_back(std::string(base) + "\\" + d + "\\ODAFileConverter.exe");
    }
    if (n > 0) fl_filename_free_list(&list, n);
  }
  paths.push_back("C:\\Program Files\\LibreDWG\\dwg2dxf.exe");
#else
  paths = {"/Applications/ODAFileConverter.app/Contents/MacOS/ODAFileConverter", "/usr/bin/ODAFileConverter", "/usr/local/bin/ODAFileConverter",
           "/opt/homebrew/bin/dwg2dxf", "/usr/local/bin/dwg2dxf", "/usr/bin/dwg2dxf"};
#endif
  for (auto& p : paths)
    if (file_exists(p)) return p;
  return "";
}
// Corre un programa y espera a que termine (sin ventana). Devuelve su código de salida.
inline int run_wait(const std::string& exe, const std::vector<std::string>& args) {
#ifdef _WIN32
  std::wstring cmd = L"\"" + ai_wide(exe) + L"\"";
  for (auto& a : args) cmd += L" \"" + ai_wide(a) + L"\"";
  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  if (!CreateProcessW(nullptr, &cmd[0], nullptr, nullptr, FALSE, CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi)) return -1;
  WaitForSingleObject(pi.hProcess, 180000);
  DWORD code = 1;
  GetExitCodeProcess(pi.hProcess, &code);
  CloseHandle(pi.hProcess);
  CloseHandle(pi.hThread);
  return (int)code;
#else
  pid_t pid = fork();
  if (pid < 0) return -1;
  if (pid == 0) {
    int dn = ::open("/dev/null", O_WRONLY);
    if (dn >= 0) { dup2(dn, 1); dup2(dn, 2); }
    std::vector<char*> av;
    av.push_back((char*)exe.c_str());
    for (auto& a : args) av.push_back((char*)a.c_str());
    av.push_back(nullptr);
    execv(exe.c_str(), av.data());
    _exit(127);
  }
  int st = 0;
  waitpid(pid, &st, 0);
  return WIFEXITED(st) ? WEXITSTATUS(st) : 1;
#endif
}
inline bool dwg_to_dxf(const std::string& path, std::string& out, std::string& err) {
  std::string tool = dwg_tool();
  if (tool.empty()) { err = tx::ERR_DWG_TOOL; return false; }
  std::string raw;
  if (!read_file(path, raw)) { err = fmt(tx::ERR_READ, {path}); return false; }
  static int count = 0;
  std::string dir = cad_tmp() + "/bim30-dwg-" + std::to_string((long long)std::time(nullptr)) + "-" + std::to_string(++count);
  std::string in = dir + "/in", outd = dir + "/out";
  fl_make_path(in.c_str());
  fl_make_path(outd.c_str());
  write_file(in + "/plano.dwg", raw);
  std::string low = tool;
  for (auto& c : low) c = (char)std::tolower((unsigned char)c);
  int rc = low.find("odafileconverter") != std::string::npos ? run_wait(tool, {in, outd, "ACAD2018", "DXF", "0", "1", "*.DWG"})
                                                            : run_wait(tool, {"-y", "-o", outd + "/plano.dxf", in + "/plano.dwg"});
  bool ok = read_file(outd + "/plano.dxf", out) && !out.empty();
  fl_unlink((in + "/plano.dwg").c_str());
  fl_unlink((outd + "/plano.dxf").c_str());
  fl_rmdir(in.c_str());
  fl_rmdir(outd.c_str());
  fl_rmdir(dir.c_str());
  if (!ok) err = fmt(tx::ERR_DWG_CONV, {std::to_string(rc)});
  return ok;
}

// Las instrucciones para que una IA dibuje en JSON (se copian desde «Dibujar con JSON»).
const char* const CAD_AI_SPEC = R"SPEC(You draw building plans for the BIM30 CAD. Answer ONLY with one JSON object, no other text:
{"message": "what you drew, in one sentence", "ops": [ ... ]}

Operations, run in order:
- {"op":"layer","name":"Walls","color":8}  create or change a layer (color: AutoCAD index 1-255)
- {"op":"current_layer","name":"Walls"}  the layer of the next objects
- {"op":"window","box":[x0,y0,x1,y1]}  the part of the plan its sheets show (a stretch of a road); "box":null shows all
- {"op":"add","entities":[ENTITY, ...]}  draw objects
- {"op":"delete","sel":SEL}
- {"op":"move","sel":SEL,"dx":2,"dy":0}  and "copy" with the same fields
- {"op":"rotate","sel":SEL,"base":[0,0],"angle":90}
- {"op":"scale","sel":SEL,"base":[0,0],"factor":2}
- {"op":"mirror","sel":SEL,"p1":[0,0],"p2":[0,10],"keep":true}
- {"op":"set","sel":SEL,"layer":"Doors","color":1,"tag":"IFC_10601","text":"...","hz":2.7,"z":0,"mt":"brick","pt":30}

SEL = {"ids":[3,4]} or {"tags":["IFC_10601"]} or {"layer":"Walls"} or {"selected":true}
ENTITY = {"t":"line"|"pline"|"wall"|"circle"|"arc"|"text"|"point"|"dim", "p":[[x,y], ...], "l":"layer", "c":color,
  "g":"tag (the BIM id or the element name)", "cl":true (a closed polyline), "r":radius,
  "a0"/"a1":arc start and end angles in degrees, counterclockwise, "x":"text", "h":text height, "rot":text angle,
  "hz":height of the 3D extrusion (walls), "z":base elevation,
  "mt":material for the 3D view and the render: "brick"|"block"|"concrete"|"stone"|"tile"|"wood"|"grass"|"glass"|"plaster"|"roof",
  "pt":roof pitch in degrees: a closed polyline with "pt" is a hipped roof in 3D (on its "z"+"hz"; a rectangle gets a ridge along its long side); a negative "pt" makes a gable roof (two slopes, ridge along the long side, gable ends)}
A line needs 2 points; a dim needs 3 (start, end and a point on the dimension line); a circle or an arc, its center and "r".
A wall: {"t":"wall","p":[axis points],"cl":true if it closes,"hz":height,"xd":{"th":thickness,"ops":[OPENING, ...]}}
OPENING = {"k":"door"|"window","op":"simple"|"double"|"sliding"|"garage" (doors) or "single"|"double"|"sliding"|"fixed"|"tilt"
  (windows),"at":distance of its centre from the first axis point, along the axis,"w":width,"h":height,"sill":height above
  the floor (windows, usually 0.9),"hg":"e" (hinges at the end side),"sd":-1 (opens to the right of the axis)}
Typical sizes: interior door 0.825 x 2.03, entrance door 0.925 x 2.10, window 1.20 x 1.20 with a 0.90 sill; exterior walls
0.30 thick, partitions 0.10, height 2.70.
Units are metres; X points right and Y up. Lines and closed polylines with "hz" also work as walls: the budget measures
length, area (closed shapes), the area of one side (length by height, without the openings of a wall), volume, and counts
the doors and windows of the walls.)SPEC";

// ---- el render con IA (como el del CAD de ERPSqlite): la imagen de la vista 3D y una descripción
// hecha con los materiales del plano van a un modelo de imagen (Gemini u OpenAI), que devuelve la
// foto con la misma geometría y el mismo encuadre
inline std::string b64_enc(const std::string& in) {
  static const char* A = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
  std::string o;
  o.reserve((in.size() + 2) / 3 * 4);
  size_t i = 0;
  for (; i + 2 < in.size(); i += 3) {
    unsigned v = (unsigned char)in[i] << 16 | (unsigned char)in[i + 1] << 8 | (unsigned char)in[i + 2];
    o += A[v >> 18 & 63]; o += A[v >> 12 & 63]; o += A[v >> 6 & 63]; o += A[v & 63];
  }
  if (i + 1 == in.size()) {
    unsigned v = (unsigned char)in[i] << 16;
    o += A[v >> 18 & 63]; o += A[v >> 12 & 63]; o += "==";
  } else if (i + 2 == in.size()) {
    unsigned v = (unsigned char)in[i] << 16 | (unsigned char)in[i + 1] << 8;
    o += A[v >> 18 & 63]; o += A[v >> 12 & 63]; o += A[v >> 6 & 63]; o += '=';
  }
  return o;
}
inline bool b64_dec(const std::string& in, std::string& out) {
  out.clear();
  int val = 0, bits = 0;
  for (char ch : in) {
    int v;
    if (ch >= 'A' && ch <= 'Z') v = ch - 'A';
    else if (ch >= 'a' && ch <= 'z') v = ch - 'a' + 26;
    else if (ch >= '0' && ch <= '9') v = ch - '0' + 52;
    else if (ch == '+' || ch == '-') v = 62;
    else if (ch == '/' || ch == '_') v = 63;
    else if (ch == '=') break;
    else if (ch == '\n' || ch == '\r' || ch == ' ') continue;
    else return false;
    val = (val << 6) | v;
    bits += 6;
    if (bits >= 8) { bits -= 8; out += (char)((val >> bits) & 0xff); }
  }
  return !out.empty();
}
struct CadRenderOpts {
  std::string provider = "gemini", model, mood = "sunny", extra;
  bool garden = true, car = false, people = false;
};
inline const char* cad_render_default_model(const std::string& provider) { return provider == "openai" ? "gpt-image-2" : "gemini-2.5-flash-image"; }
// La descripción para el modelo de imagen (en inglés: los modelos la siguen mejor).
inline std::string cad_render_prompt(const CadPlan& pl, const CadRenderOpts& o) {
  static const std::map<std::string, std::string> mat_en = {{"brick", "red clay brick"}, {"block", "grey concrete block"}, {"concrete", "exposed concrete"},
                                                            {"stone", "natural stone"}, {"tile", "ceramic tile"}, {"wood", "warm timber"},
                                                            {"grass", "lawn"}, {"glass", "glass"}, {"plaster", "white rendered plaster"},
                                                            {"roof", "terracotta roof tiles"}, {"metal", "light grey steel sandwich panels"}};
  std::set<std::string> mats;
  std::vector<std::string> named;
  double roofs = 0;
  bool gables = false;
  for (auto& x : pl.e) {
    if (!pl.shown(x) || x.mat.empty()) continue;
    if (x.pitch != 0) { roofs = std::max(roofs, std::fabs(x.pitch)); gables = gables || x.pitch < 0; }
    auto it = mat_en.find(x.mat);
    std::string m = it != mat_en.end() ? it->second : x.mat;
    mats.insert(m);
    std::string who = !x.bim.empty() ? x.bim : x.layer;
    std::string n = who + " -> " + m;
    if (named.size() < 16 && std::find(named.begin(), named.end(), n) == named.end()) named.push_back(n);
  }
  std::string light = o.mood == "golden" ? "warm golden-hour sunset light, long soft shadows"
                      : o.mood == "overcast" ? "soft overcast daylight, diffuse shadows"
                      : o.mood == "night" ? "dusk / night scene, warm interior lights glowing through the windows, exterior lighting"
                                          : "bright sunny day, clear blue sky with a few clouds, crisp shadows";
  std::string p = "Transform this 3D CAD massing view into a photorealistic architectural render. "
                  "Keep EXACTLY the same building geometry, volumes, proportions, number and position of doors and windows, and the same camera angle and framing. "
                  "Do not add or remove floors, openings or volumes. Colors in the input are material placeholders: translate them into realistic materials.";
  if (!mats.empty()) {
    p += " Materials used in the model: ";
    size_t i = 0;
    for (auto& m : mats) p += (i++ ? ", " : "") + m;
    p += ".";
  }
  if (!named.empty()) {
    p += " Named elements (name -> material): ";
    for (size_t i = 0; i < named.size(); i++) p += (i ? "; " : "") + named[i];
    p += ".";
  }
  if (roofs > 0 && gables)
    p += " The roofs are gabled (two sloping sides and vertical gable ends) with a pitch of about " + std::to_string((int)std::lround(roofs)) +
         " degrees: keep the same ridge and gable ends as in the input.";
  else if (roofs > 0)
    p += " The roofs are hipped (four sloping sides) with a pitch of about " + std::to_string((int)std::lround(roofs)) +
         " degrees and overhanging eaves: keep every roof hipped, with the same ridges and hips as in the input.";
  p += " Glass in windows and doors must look like real glazing with reflections; frames thin and dark. Doors are wooden. Lighting: " + light + ".";
  p += o.garden ? " Surroundings: well-kept lawn, low shrubs and ornamental grasses, a few trees, a paved path, neighbouring buildings softly blurred in the background."
                : " Surroundings: simple neutral ground, no extra landscaping.";
  if (o.car) p += " Add a modern dark car parked nearby.";
  if (o.people) p += " Add one or two people walking, at natural scale.";
  if (!trim(o.extra).empty()) p += " " + trim(o.extra);
  p += " High-end architectural visualization, natural colors, sharp details, no text, no watermark.";
  return p;
}
// El cuerpo (Gemini, JSON) o el formulario (OpenAI) y el archivo de órdenes de curl: la respuesta
// va a [out] y curl escribe el código HTTP.
inline std::string cad_render_body(const std::string& png, const std::string& prompt) {
  return "{\"contents\":[{\"parts\":[{\"text\":" + jstr(prompt) + "},{\"inline_data\":{\"mime_type\":\"image/png\",\"data\":\"" + b64_enc(png) +
         "\"}}]}],\"generationConfig\":{\"responseModalities\":[\"IMAGE\",\"TEXT\"]}}";
}
inline std::string cad_render_curl(const CadRenderOpts& o, const std::string& model, const std::string& key, const std::string& png_path,
                                   const std::string& body_path, const std::string& prompt, const std::string& out) {
  std::string c;
  if (o.provider == "openai") {
    c += "url = " + curl_q("https://api.openai.com/v1/images/edits") + "\n";
    c += "header = " + curl_q("Authorization: Bearer " + key) + "\n";
    c += "form-string = " + curl_q("model=" + model) + "\n";
    c += "form-string = " + curl_q("prompt=" + prompt) + "\n";
    c += "form-string = " + curl_q("size=1536x1024") + "\n";
    c += "form-string = " + curl_q("quality=high") + "\n";
    c += "form = " + curl_q("image=@" + png_path + ";type=image/png") + "\n";
  } else {
    c += "url = " + curl_q("https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent") + "\n";
    c += "header = " + curl_q("Content-Type: application/json") + "\n";
    c += "header = " + curl_q("x-goog-api-key: " + key) + "\n";
    c += "data-binary = " + curl_q("@" + body_path) + "\n";
  }
  c += "silent\nmax-time = 300\nconnect-timeout = 20\n";
  c += "output = " + curl_q(out) + "\n";
  c += "write-out = \"%{http_code}\"\n";
  return c;
}
// La imagen de la respuesta (PNG o JPEG), o el error en palabras; [model_gone]: el modelo ya no
// existe o no hay acceso (se prueba otro).
inline bool cad_render_parse(const std::string& provider, const std::string& body, std::string& img, std::string& err, bool* model_gone = nullptr) {
  img.clear();
  err.clear();
  if (model_gone) *model_gone = false;
  bool ok = false;
  Json j = parse_json(body, &ok);
  if (!ok) { err = tx::RND_ERR_BAD; return false; }
  if (j["error"].t == Json::OBJ || j["error"].t == Json::STR) {
    const Json& e = j["error"];
    std::string m = e.t == Json::OBJ ? e["message"].str() : e.str();
    if (model_gone && e.t == Json::OBJ && e["param"].str() == "model") *model_gone = true;
    err = fmt(tx::RND_ERR_SAID, {m.empty() ? std::string("?") : m});
    return false;
  }
  std::string text;
  if (provider == "openai") {
    if (j["data"].t == Json::ARR && !j["data"].a.empty() && b64_dec(j["data"].a[0]["b64_json"].str(), img)) return true;
  } else {
    for (auto& c : j["candidates"].a)
      for (auto& part : c["content"]["parts"].a) {
        const Json& d = part["inlineData"].t == Json::OBJ ? part["inlineData"] : part["inline_data"];
        if (d.t == Json::OBJ && b64_dec(d["data"].str(), img)) return true;
        if (part["text"].t == Json::STR) text += (text.empty() ? "" : " ") + part["text"].str();
      }
  }
  err = text.empty() ? std::string(tx::RND_ERR_NOIMG) : fmt(tx::RND_ERR_NOIMG_T, {text});
  return false;
}

// ---- gis-model-hook
// ---- el plano en pantalla: ver, dibujar y editar (o solo ver, en el panel BIM)
enum CadTool { CT_SELECT, CT_LINE, CT_PLINE, CT_RECT, CT_CIRCLE, CT_ARC, CT_TEXT, CT_DIM, CT_POINT, CT_MOVE, CT_COPY, CT_ROTATE,
               CT_SCALE, CT_MIRROR, CT_OFFSET, CT_DIST, CT_AREA, CT_WALL, CT_DOOR, CT_WINDOW, CT_ROOM,
               CT_SUPPORT, CT_HINGE, CT_PLOAD, CT_DLOAD, CT_STDEL,   // el cálculo de estructuras
               CT_EPOINT, CT_COUNT };                                 // un punto del terreno
inline bool cad_needs_sel(int t) { return t == CT_MOVE || t == CT_COPY || t == CT_ROTATE || t == CT_SCALE || t == CT_MIRROR; }
class CadView : public Fl_Widget {
public:
  CadPlan* pl = nullptr;
  bool ro = false;                        // el panel BIM: solo mirar (doble clic abre el plano)
  double cx = 0, cy = 0, sc = 0;          // el centro (en el plano) y los píxeles por unidad; sc 0: encajar
  std::set<int> sel, hi;                  // elegidos y resaltados (los de la partida)
  int tool = CT_SELECT, step = 0;
  std::vector<CPt> pts;                   // los puntos de la orden en curso
  CPt mouse;
  bool inside = false, ortho = false, osnap = true, grid = true;
  bool snapped = false;
  CPt snap_pt;
  int snap_kind = 0;
  bool boxing = false;
  int bx0 = 0, by0 = 0, bx1 = 0, by1 = 0;
  int panning = 0, mx0 = 0, my0 = 0;
  double pcx = 0, pcy = 0;
  double off_dist = 1;
  int off_id = 0;
  // Arquitectura (en metros): el espesor y la altura de los muros y el ancho de puertas y ventanas.
  double wall_th = 0.2, wall_hz = 2.7, door_w = 0.825, win_w = 1.2;
  int op_wall = 0, op_idx = -1;           // el hueco elegido (con un clic sobre él): Supr lo quita
  bool height_next = false;               // «H»: el número que sigue es la altura de los muros
  bool v3d = false, cut3d = false;        // la vista 3D y el corte (a cut_h metros)
  double cut_h = 1.5;
  bool plain3d = false;                   // sin resaltar lo elegido ni la rejilla (la imagen para el render)
  std::string prompt, pending_text;
  // El panel BIM: el título de la partida y sus identificadores (abajo, en una tarjeta).
  std::string card_title;
  std::vector<std::string> card_ids;
  std::function<void()> before_edit, on_change, on_select, on_prompt, on_open, on_undo, on_move;
  std::function<void(const std::string&)> on_message, on_type;
  std::function<bool(std::string&)> ask_text;
  CadView(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}

  // ---- coordenadas: el plano (y hacia arriba) y la pantalla
  int SX(double wx) const { return (int)std::lround(x() + w() / 2.0 + (wx - cx) * sc); }
  int SY(double wy) const { return (int)std::lround(y() + h() / 2.0 - (wy - cy) * sc); }
  CPt W(int sx, int sy) const { return {cx + (sx - x() - w() / 2.0) / sc, cy - (sy - y() - h() / 2.0) / sc}; }
  void fit() {
    if (v3d && !ro) { fit3(); redraw(); return; }
    if (!pl) { sc = 20; cx = cy = 0; return; }
    CBox b = cad_extents(*pl);
    if (!b.ok()) { sc = 20; cx = cy = 0; redraw(); return; }
    double dw = std::max(1e-6, b.x1 - b.x0), dh = std::max(1e-6, b.y1 - b.y0);
    int bottom = ro ? 64 : 0, topm = ro ? 44 : 0;
    sc = std::min((w() - 40.0) / dw, (h() - 40.0 - bottom - topm) / dh);
    if (!(sc > 0) || !std::isfinite(sc)) sc = 20;
    cx = (b.x0 + b.x1) / 2;
    cy = (b.y0 + b.y1) / 2 - (bottom - topm) / 2.0 / sc;
    redraw();
  }
  void zoom_at(double f, int ax, int ay) {
    if (sc <= 0) fit();
    CPt before = W(ax, ay);
    sc = std::max(1e-6, std::min(1e6, sc * f));
    CPt after = W(ax, ay);
    cx += before.x - after.x;
    cy += before.y - after.y;
    redraw();
  }
  void resize(int X, int Y, int Wd, int H) override {
    bool same = X == x() && Y == y() && Wd == w() && H == h();
    Fl_Widget::resize(X, Y, Wd, H);
    if (!same && ro) sc = 0;
  }

  // ---- la orden en curso y lo que pide
  void set_prompt() {
    if (v3d) {
      prompt = tx::CAD_P_3D;
      if (on_prompt) on_prompt();
      return;
    }
    static const char* const first[CT_COUNT] = {tx::CAD_P_SELECT, tx::CAD_P_LINE1, tx::CAD_P_PLINE1, tx::CAD_P_RECT1, tx::CAD_P_CIRC1, tx::CAD_P_ARC1,
                                                tx::CAD_P_TEXT1, tx::CAD_P_DIM1, tx::CAD_P_POINT, tx::CAD_P_BASE, tx::CAD_P_BASE, tx::CAD_P_BASE,
                                                tx::CAD_P_BASE, tx::CAD_P_MIR1, tx::CAD_P_OFF1, tx::CAD_P_DIST1, tx::CAD_P_AREA,
                                                tx::CAD_P_WALL1, tx::CAD_P_DOOR, tx::CAD_P_WINDOW, tx::CAD_P_ROOM1,
                                                tx::CAD_P_SUPPORT, tx::CAD_P_HINGE, tx::CAD_P_PLOAD, tx::CAD_P_DLOAD1, tx::CAD_P_STDEL, tx::CAD_P_EPOINT};
    if (step < 0) prompt = tx::CAD_P_PICK;
    else if (step == 0 && tool == CT_OFFSET) prompt = fmt(tx::CAD_P_OFF1, {plain(off_dist, 4)});
    else if (step == 0 && (tool == CT_WALL || tool == CT_ROOM)) prompt = fmt(first[tool], {plain(wall_th, 3), plain(wall_hz, 3)});
    else if (step == 0 && tool == CT_DOOR) prompt = fmt(tx::CAD_P_DOOR, {plain(door_w, 3)});
    else if (step == 0 && tool == CT_WINDOW) prompt = fmt(tx::CAD_P_WINDOW, {plain(win_w, 3)});
    else if (step == 0 && tool == CT_SUPPORT) prompt = fmt(tx::CAD_P_SUPPORT, {st_sup_name(st_sup)});
    else if (step == 0 && tool == CT_PLOAD) prompt = fmt(tx::CAD_P_PLOAD, {st_load_text(st_v, st_v, st_dir, false)});
    else if (step == 0 && tool == CT_DLOAD) prompt = fmt(tx::CAD_P_DLOAD1, {st_load_text(st_q1, st_q2, st_dir, true)});
    else if (step == 0 && tool == CT_POINT && gis_point_next) prompt = tx::CAD_P_GISPOINT;
    else if (step == 0) prompt = first[tool];
    else switch (tool) {
      case CT_LINE: prompt = tx::CAD_P_LINE2; break;
      case CT_PLINE: prompt = tx::CAD_P_PLINE2; break;
      case CT_RECT: prompt = tx::CAD_P_RECT2; break;
      case CT_CIRCLE: prompt = tx::CAD_P_CIRC2; break;
      case CT_ARC: prompt = step == 1 ? tx::CAD_P_ARC2 : tx::CAD_P_ARC3; break;
      case CT_TEXT: prompt = tx::CAD_P_TEXT2; break;
      case CT_DIM: prompt = step == 1 ? tx::CAD_P_DIM2 : tx::CAD_P_DIM3; break;
      case CT_MOVE: prompt = tx::CAD_P_DEST; break;
      case CT_COPY: prompt = tx::CAD_P_COPY2; break;
      case CT_ROTATE: prompt = tx::CAD_P_ANGLE; break;
      case CT_SCALE: prompt = tx::CAD_P_FACTOR; break;
      case CT_MIRROR: prompt = tx::CAD_P_MIR2; break;
      case CT_OFFSET: prompt = step == 1 ? tx::CAD_P_OFF2 : tx::CAD_P_OFF3; break;
      case CT_DIST: prompt = tx::CAD_P_DIST2; break;
      case CT_AREA: prompt = tx::CAD_P_AREA; break;
      case CT_WALL: prompt = tx::CAD_P_WALL2; break;
      case CT_ROOM: prompt = tx::CAD_P_ROOM2; break;
      case CT_DLOAD: prompt = tx::CAD_P_DLOAD2; break;
      case CT_EPOINT: prompt = fmt(tx::CAD_P_EPOINT2, {ew_num(ew_last_z())}); break;
      default: prompt = first[tool];
    }
    if (on_prompt) on_prompt();
  }
  void start(int t) {
    if (v3d && t != CT_SELECT) {   // se dibuja en planta
      v3d = false;
      if (window() && inside) window()->cursor(FL_CURSOR_NONE);
    }
    finish_area_if_any();
    tool = t;
    pts.clear();
    height_next = false;
    gis_point_next = false;
    if (t != CT_SELECT) op_idx = -1;
    step = cad_needs_sel(t) && sel.empty() ? -1 : 0;
    set_prompt();
    redraw();
  }
  void cancel() {
    pts.clear();
    boxing = false;
    op_idx = -1;
    if (tool == CT_SELECT && step == 0) { if (!sel.empty()) { sel.clear(); selected(); } }
    tool = CT_SELECT;
    step = 0;
    gis_point_next = false;
    set_prompt();
    redraw();
  }
  void selected() {
    if (on_select) on_select();
    redraw();
  }
  void say(const std::string& m) {
    if (on_message) on_message(m);
  }
  void edit() {
    if (before_edit) before_edit();
  }
  void changed() {
    if (on_change) on_change();
    redraw();
  }
  double text_h() const { return pl ? 0.3 / pl->unit_m() : 0.3; }
  int add(CadEnt x) {
    if (!pl) return 0;
    x.layer = pl->cur;
    pl->ensure(x.layer);
    edit();
    int id = pl->add(x);
    changed();
    return id;
  }
  // Intro (o el botón derecho): termina la orden, o pasa de elegir objetos a la orden.
  void enter() {
    if (step < 0) {
      if (sel.empty()) { say(tx::CAD_M_NOSEL); return; }
      step = 0;
      set_prompt();
      return;
    }
    if (tool == CT_PLINE && pts.size() >= 2) { finish_pline(false); return; }
    if (tool == CT_WALL && pts.size() >= 2) { finish_wall(false); return; }
    if (tool == CT_AREA && pts.size() >= 3) { finish_area_if_any(); return; }
    if (tool == CT_OFFSET && step == 0) { step = 1; set_prompt(); return; }
    if (tool == CT_EPOINT && step == 1) { ew_add_point(ew_last_z()); return; }   // la cota del punto anterior
    if (tool != CT_SELECT) { cancel(); return; }
  }
  void finish_pline(bool close) {
    CadEnt x;
    x.type = CE_PLINE;
    x.p = pts;
    x.closed = close && pts.size() > 2;
    if (!std::isnan(ew_pad_next) && pl && ew_pad_layer(pl->cur) && pts.size() > 2) {   // una plataforma: cerrada, a su cota
      x.closed = true;
      x.elev = ew_pad_next / pl->unit_m();
    }
    pts.clear();
    step = 0;
    add(x);
    set_prompt();
  }
  // ---- arquitectura: muros, habitaciones, puertas y ventanas
  CadEnt new_wall(std::vector<CPt> p, bool close) const {
    double u = pl ? pl->unit_m() : 1;
    CadEnt x;
    x.type = CE_WALL;
    x.p = std::move(p);
    x.closed = close && x.p.size() > 2;
    x.wt = wall_th / u;
    x.height = wall_hz / u;
    return x;
  }
  void finish_wall(bool close) {
    CadEnt x = new_wall(pts, close);
    pts.clear();
    step = 0;
    if (wall_len(x) > 1e-12) add(x);
    set_prompt();
  }
  // El muro bajo el punto (el más cercano, en una capa que se pueda cambiar), o nullptr.
  CadEnt* wall_at(CPt q, double& along, int& side) {
    if (!pl) return nullptr;
    CadEnt* best = nullptr;
    double bd = 1e300, tol = 6 / std::max(1e-9, sc);
    for (auto& x : pl->e) {
      if (x.type != CE_WALL || !pl->shown(x) || !pl->editable(x)) continue;
      double a, d;
      int sd;
      if (wall_project(x, q, a, sd, d) && d <= x.wt / 2 + tol && d < bd) { bd = d; best = &x; along = a; side = sd; }
    }
    return best;
  }
  void place_opening(CPt q, bool door) {
    double along = 0;
    int side = 1;
    CadEnt* x = wall_at(q, along, side);
    if (!x) { say(tx::CAD_M_NOWALL); return; }
    double u = pl->unit_m();
    CadOpening o;
    o.door = door;
    o.at = along;
    o.side = side;
    if (door) {
      o.w = door_w / u;
      o.op = door_w >= 1.3 ? "double" : "simple";
      o.h = (door_w >= 0.9 ? 2.10 : 2.03) / u;
      o.sill = 0;
    } else {
      o.w = win_w / u;
      o.op = win_w >= 1.0 ? "double" : "single";
      o.h = 1.2 / u;
      o.sill = 0.9 / u;
    }
    CadEnt test = *x;
    int i = wall_insert(test, o);
    if (i < 0) { say(tx::CAD_M_NOFIT); return; }
    edit();
    x->ops = test.ops;
    op_wall = x->id;
    op_idx = i;
    sel = {x->id};
    changed();
    selected();
    say(fmt(door ? tx::CAD_M_DOOR : tx::CAD_M_WINDOW, {cad_size(o.w * u), cad_size(o.h * u)}));
  }
  // El material de lo elegido (vacío: sin material); devuelve cuántos objetos cambian.
  int set_mat(const std::string& key) {
    if (!pl || (!key.empty() && cad_mat_index(key) < 0)) return 0;
    std::vector<CadEnt*> xs;
    for (int id : sel)
      if (CadEnt* x = pl->find(id))
        if (pl->editable(*x) && x->mat != key) xs.push_back(x);
    if (xs.empty()) return 0;
    edit();
    for (CadEnt* x : xs) x->mat = key;
    changed();
    return (int)xs.size();
  }
  // La pendiente de tejado de lo elegido (solo las polilíneas cerradas): cuántos cambian.
  int set_pitch(double deg) {
    if (!pl) return 0;
    std::vector<CadEnt*> xs;
    for (int id : sel)
      if (CadEnt* x = pl->find(id))
        if (pl->editable(*x) && x->type == CE_PLINE && x->closed && x->pitch != deg) xs.push_back(x);
    if (xs.empty()) return 0;
    edit();
    for (CadEnt* x : xs) x->pitch = deg;
    changed();
    return (int)xs.size();
  }
  // Quita el hueco elegido (true si había uno).
  bool erase_opening() {
    if (!pl || op_idx < 0 || sel.size() != 1 || !sel.count(op_wall)) return false;
    CadEnt* x = pl->find(op_wall);
    if (!x || op_idx >= (int)x->ops.size()) return false;
    if (!pl->editable(*x)) { say(tx::CAD_M_LOCKED); return true; }
    edit();
    x->ops.erase(x->ops.begin() + op_idx);
    op_idx = -1;
    changed();
    say(tx::CAD_M_OPEN_DEL);
    return true;
  }
  // Da la vuelta al hueco elegido: primero el lado al que abre, luego la bisagra.
  bool flip_opening() {
    if (!pl || op_idx < 0 || !sel.count(op_wall)) return false;
    CadEnt* x = pl->find(op_wall);
    if (!x || op_idx >= (int)x->ops.size() || !pl->editable(*x)) return false;
    edit();
    CadOpening& o = x->ops[(size_t)op_idx];
    if (o.side == 1) o.side = -1;
    else { o.side = 1; o.hinge_end = !o.hinge_end; }
    changed();
    return true;
  }
  void finish_area_if_any() {
    if (tool != CT_AREA || pts.size() < 3) return;
    CadEnt x;
    x.type = CE_PLINE;
    x.p = pts;
    x.closed = true;
    double u = pl ? pl->unit_m() : 1;
    say(fmt(tx::CAD_M_AREA, {number(cad_area(x) * u * u, 2), number(cad_len(x) * u, 2)}));
    pts.clear();
    step = 0;
    set_prompt();
    redraw();
  }
  // Los objetos elegidos que se pueden cambiar (los de capas bloqueadas no).
  std::vector<int> editable_sel() const {
    std::vector<int> o;
    if (!pl) return o;
    for (int id : sel)
      if (const CadEnt* x = pl->find(id); x && pl->editable(*x)) o.push_back(id);
    return o;
  }
  void erase_sel() {
    if (erase_opening()) return;
    auto ids = editable_sel();
    if (ids.empty()) { say(sel.empty() ? tx::CAD_M_NOSEL : tx::CAD_M_LOCKED); return; }
    edit();
    for (int id : ids) pl->erase(id);
    sel.clear();
    changed();
    selected();
    say(fmt(tx::CAD_M_ERASED, {std::to_string(ids.size())}));
  }
  void transform(const std::function<void(CadEnt&)>& f, bool copy) {
    auto ids = editable_sel();
    if (ids.empty()) { say(tx::CAD_M_LOCKED); return; }
    edit();
    std::set<int> made;
    for (int id : ids) {
      CadEnt* x = pl->find(id);
      if (!x) continue;
      if (copy) {
        CadEnt c = *x;
        f(c);
        made.insert(pl->add(c));
      } else f(*x);
    }
    if (copy && tool != CT_COPY) sel = made;
    changed();
    selected();
  }

  // ---- el cálculo de estructuras (como el de ERPSqlite): los apoyos, las rótulas y las cargas se
  // ponen con un clic en los nudos; Calcular enseña el diagrama elegido y se pone al día al cambiar el plano
// ---- earth-view-hook
// ---- gis-view-hook
  std::string st_sup = "pin", st_dir = "down";
  double st_v = 10, st_q1 = 5, st_q2 = 5;
  bool st_on = false;                     // calculado: los resultados se ven
  int st_show = SD_N;
  std::shared_ptr<StResult> st_res;
  std::string st_sig;                     // el plano del último cálculo (para rehacerlo solo si cambia)
  static std::string st_sup_name(const std::string& t) {
    auto n = split(tx::ST_SUP_NAMES, '|');   // empotramiento|articulado|deslizante horizontal|deslizante vertical
    int i = t == "fixed" ? 0 : t == "rollx" ? 2 : t == "rolly" ? 3 : 1;
    return i < (int)n.size() ? n[i] : t;
  }
  static std::string st_dir_name(const std::string& d) {
    auto n = split(tx::ST_DIR_NAMES, '|');   // abajo|arriba|izquierda|derecha|antihorario|horario
    static const char* k[] = {"down", "up", "left", "right", "ccw", "cw"};
    for (int i = 0; i < 6; i++)
      if (d == k[i] && i < (int)n.size()) return n[i];
    return d;
  }
  static std::string st_load_text(double a, double b, const std::string& d, bool line) {
    bool mom = d == "ccw" || d == "cw";
    std::string v = line && a != b ? st_num(a) + "–" + st_num(b) : st_num(a);
    return v + (line ? " kN/m" : mom ? " kN·m" : " kN") + " " + st_dir_name(d);
  }
  // «abajo», «down», «cw»… → la clave; vacío si no es un sentido
  static std::string st_dir_key(const std::string& w) {
    std::string u = upper(fold(w));
    if (u == "ABAJO" || u == "DOWN" || u == "AB") return "down";
    if (u == "ARRIBA" || u == "UP" || u == "AR") return "up";
    if (u == "IZQUIERDA" || u == "IZQ" || u == "LEFT") return "left";
    if (u == "DERECHA" || u == "DER" || u == "RIGHT") return "right";
    if (u == "ANTIHORARIO" || u == "CCW") return "ccw";
    if (u == "HORARIO" || u == "CW") return "cw";
    return "";
  }
  void st_click(CPt p) {
    if (!pl) return;
    double tol = 8 / sc;
    edit();
    auto& st = pl->st;
    if (tool == CT_SUPPORT) {   // un apoyo por nudo: el nuevo cambia el que hubiera
      st.sup.erase(std::remove_if(st.sup.begin(), st.sup.end(), [&](const StSupport& q) { return cdist(q.p, p) < tol; }), st.sup.end());
      st.sup.push_back({p, st_sup});
    } else if (tool == CT_HINGE) {
      st.hin.erase(std::remove_if(st.hin.begin(), st.hin.end(), [&](CPt q) { return cdist(q, p) < tol; }), st.hin.end());
      st.hin.push_back(p);
    } else if (tool == CT_PLOAD) {
      st.pl.push_back({p, st_v, st_dir});
    } else if (tool == CT_STDEL) {   // lo más cerca: un apoyo, una rótula, una carga puntual o una repartida
      double best = tol;
      int kind = -1;
      size_t at = 0;
      for (size_t i = 0; i < st.sup.size(); i++) if (cdist(st.sup[i].p, p) < best) { best = cdist(st.sup[i].p, p); kind = 0; at = i; }
      for (size_t i = 0; i < st.hin.size(); i++) if (cdist(st.hin[i], p) < best) { best = cdist(st.hin[i], p); kind = 1; at = i; }
      for (size_t i = 0; i < st.pl.size(); i++) if (cdist(st.pl[i].p, p) < best) { best = cdist(st.pl[i].p, p); kind = 2; at = i; }
      for (size_t i = 0; i < st.dl.size(); i++) {
        CPt a = st.dl[i].a, b = st.dl[i].b, d = b - a;
        double l2 = cdot(d, d), t = l2 > 0 ? std::max(0.0, std::min(1.0, cdot(p - a, d) / l2)) : 0;
        double dd = cdist(a + d * t, p);
        if (dd < best) { best = dd; kind = 3; at = i; }
      }
      if (kind == 0) st.sup.erase(st.sup.begin() + at);
      else if (kind == 1) st.hin.erase(st.hin.begin() + at);
      else if (kind == 2) st.pl.erase(st.pl.begin() + at);
      else if (kind == 3) st.dl.erase(st.dl.begin() + at);
      else { say(tx::ST_M_NOTHING); return; }
    }
    changed();
  }
  // Calcula (si el plano cambió) y deja el resultado en st_res.
  void st_recalc(bool force = false) {
    if (!pl) return;
    std::string sig = cad_to_text(*pl);
    if (!force && st_res && sig == st_sig) return;
    st_sig = sig;
    st_res = cad_struct_run(*pl);
  }
  // El resumen del cálculo, para la barra de estado.
  std::string st_summary() {
    st_recalc();
    const StResult& r = *st_res;
    if (!r.ok()) return r.f.error;
    double n = 0, v = 0, m = 0, ratio = 0;
    for (size_t k = 0; k < r.f.members.size(); k++) {
      const FrMember& b = r.f.members[k];
      if (std::fabs(b.maxof(0)) > std::fabs(n)) n = b.maxof(0);
      v = std::max(v, std::fabs(b.maxof(1)));
      m = std::max(m, std::fabs(b.maxof(2)));
      ratio = std::max(ratio, r.ratio(k));
    }
    std::string o = fmt(tx::ST_M_CALC, {r.classification(), std::to_string(r.f.members.size()), std::to_string(r.f.nodes.size()), st_num(n), st_num(v), st_num(m)});
    if (ratio > 0) o += " " + fmt(tx::ST_M_STEEL, {number(ratio * 100, 0, false)});
    if (!r.warnings.empty()) o += " " + r.warnings[0];
    return o;
  }
  void st_calc() {
    st_on = true;
    if (st_show == SD_NONE) st_show = SD_N;
    st_recalc(true);
    say(st_summary());
    redraw();
  }
  void st_diagram(int what) {
    st_show = what;
    if (!st_on) st_calc();
    redraw();
  }
  void draw_prims(const std::vector<StPrim>& v) {
    for (auto& q : v) {
      fl_color(ent_color(q.color));
      if (!q.text.empty()) {
        fl_font(FL_HELVETICA, std::max(9, std::min(14, (int)std::lround(q.th * sc))));
        fl_draw(q.text.c_str(), SX(q.p[0].x), SY(q.p[0].y));
        continue;
      }
      fl_line_style(FL_SOLID, 1);
      draw_poly(q.p, q.closed);
    }
    fl_line_style(0);
  }
  void draw_struct() {
    if (!pl || ro) return;
    std::vector<StBox> placed;   // los rótulos del diagrama no pisan a los de las cargas ni entre sí
    if (!pl->st.empty()) {
      auto m = st_model_prims(*pl);
      st_declutter(m, placed);
      draw_prims(m);
    }
    if (!st_on || st_show == SD_NONE) return;
    st_recalc();
    if (st_res && st_res->ok()) {
      auto r = st_result_prims(*pl, *st_res, st_show);
      st_declutter(r, placed);
      draw_prims(r);
    }
  }

  // ---- un punto de la orden en curso (con un clic o escrito)
  void point(CPt p) {
    if (!pl) return;
    if (step < 0) return;
    switch (tool) {
      case CT_LINE:
        if (pts.empty()) { pts = {p}; step = 1; }
        else {
          CadEnt x;
          x.type = CE_LINE;
          x.p = {pts.back(), p};
          pts.push_back(p);
          add(x);
        }
        break;
      case CT_PLINE:
        if (pts.size() > 2 && cdist(p, pts[0]) * sc < 6) { finish_pline(true); return; }
        pts.push_back(p);
        step = 1;
        break;
      case CT_RECT:
        if (pts.empty()) { pts = {p}; step = 1; }
        else {
          CadEnt x;
          x.type = CE_PLINE;
          x.closed = true;
          CPt a = pts[0];
          x.p = {a, {p.x, a.y}, p, {a.x, p.y}};
          pts.clear();
          step = 0;
          if (std::fabs(p.x - a.x) > 1e-12 && std::fabs(p.y - a.y) > 1e-12) add(x);
        }
        break;
      case CT_CIRCLE:
        if (pts.empty()) { pts = {p}; step = 1; }
        else radius(cdist(pts[0], p));
        break;
      case CT_ARC:
        pts.push_back(p);
        step = (int)pts.size();
        if (pts.size() == 3) {
          CadEnt x;
          if (arc3(pts[0], pts[1], pts[2], x)) add(x);
          pts.clear();
          step = 0;
        }
        break;
      case CT_TEXT: {
        pts = {p};
        step = 1;
        std::string s = pending_text;
        pending_text.clear();
        if (s.empty() && ask_text) { set_prompt(); if (!ask_text(s)) { cancel(); return; } }
        if (!s.empty()) place_text(s);
        else { set_prompt(); return; }
        break;
      }
      case CT_DIM:
        pts.push_back(p);
        step = (int)pts.size();
        if (pts.size() == 3) {
          CadEnt x;
          x.type = CE_DIM;
          x.p = pts;
          x.th = text_h() * 0.8;
          pts.clear();
          step = 0;
          if (cdist(x.p[0], x.p[1]) > 1e-12) add(x);
        }
        break;
      case CT_POINT: {
        CadEnt x;
        x.type = CE_POINT;
        x.p = {p};
        int id = add(x);
        if (gis_point_next && id) {   // un punto del SIG: dónde está y sus datos
          say(fmt(tx::GIS_M_POINT, {gis_ll_text(p).empty() ? plain(p.x, 3) + ", " + plain(p.y, 3) : gis_ll_text(p)}));
          if (on_gis_point) on_gis_point(id);
        }
        break;
      }
      case CT_MOVE: case CT_COPY:
        if (pts.empty()) { pts = {p}; step = 1; }
        else {
          CPt d = p - pts[0];
          transform([&](CadEnt& x) { cad_move(x, d); }, tool == CT_COPY);
          if (tool == CT_MOVE) { cancel(); return; }
        }
        break;
      case CT_ROTATE:
        if (pts.empty()) { pts = {p}; step = 1; }
        else angle(deg(std::atan2(p.y - pts[0].y, p.x - pts[0].x)));
        return;
      case CT_SCALE:
        if (pts.empty()) { pts = {p}; step = 1; }
        else factor(cdist(pts[0], p));
        return;
      case CT_MIRROR:
        if (pts.empty()) { pts = {p}; step = 1; }
        else {
          CPt a = pts[0];
          if (cdist(a, p) > 1e-12) transform([&](CadEnt& x) { cad_mirror(x, a, p); }, true);
          cancel();
          return;
        }
        break;
      case CT_OFFSET:
        if (step == 0) step = 1;
        else if (step == 1) {
          int id = pick(SX(p.x), SY(p.y));
          if (!id) return;
          off_id = id;
          sel = {id};
          selected();
          step = 2;
        } else {
          const CadEnt* x = pl->find(off_id);
          CadEnt o;
          if (x && cad_offset(*x, off_dist, p, o)) { o.layer = x->layer; edit(); pl->e.push_back(o); pl->e.back().id = pl->next++; changed(); }
          step = 1;
        }
        break;
      case CT_DIST:
        if (pts.empty()) { pts = {p}; step = 1; }
        else {
          CPt a = pts[0];
          double u = pl->unit_m();
          say(fmt(tx::CAD_M_DIST, {number(cdist(a, p) * u, 3), number((p.x - a.x) * u, 3), number((p.y - a.y) * u, 3), number(norm_deg(deg(std::atan2(p.y - a.y, p.x - a.x))), 1)}));
          pts.clear();
          step = 0;
        }
        break;
      case CT_AREA:
        pts.push_back(p);
        step = 1;
        break;
      case CT_EPOINT:   // el sitio; luego se escribe su cota
        pts = {p};
        step = 1;
        break;
      case CT_WALL:
        if (pts.size() > 2 && cdist(p, pts[0]) * sc < 6) { finish_wall(true); return; }
        pts.push_back(p);
        step = 1;
        break;
      case CT_ROOM:
        if (pts.empty()) { pts = {p}; step = 1; }
        else {
          CPt a = pts[0];
          pts.clear();
          step = 0;
          if (std::fabs(p.x - a.x) > 1e-12 && std::fabs(p.y - a.y) > 1e-12) add(new_wall({a, {p.x, a.y}, p, {a.x, p.y}}, true));
        }
        break;
      case CT_DOOR: case CT_WINDOW:
        place_opening(p, tool == CT_DOOR);
        break;
      case CT_SUPPORT: case CT_HINGE: case CT_PLOAD: case CT_STDEL:
        st_click(p);
        break;
      case CT_DLOAD:
        if (pts.empty()) { pts = {p}; step = 1; }
        else {
          CPt a = pts[0];
          pts.clear();
          step = 0;
          if (cdist(a, p) > 1e-12) { edit(); pl->st.dl.push_back({a, p, st_q1, st_q2, st_dir}); changed(); }
        }
        break;
      default: break;
    }
    set_prompt();
    redraw();
  }
  void place_text(const std::string& s) {
    if (pts.empty()) return;
    CadEnt x;
    x.type = CE_TEXT;
    x.p = {pts[0]};
    x.th = text_h();
    x.text = s;
    pts.clear();
    step = 0;
    add(x);
    set_prompt();
  }
  void radius(double r) {
    if (r <= 1e-12 || pts.empty()) return;
    CadEnt x;
    x.type = CE_CIRCLE;
    x.p = {pts[0]};
    x.r = r;
    pts.clear();
    step = 0;
    add(x);
    set_prompt();
  }
  void angle(double a) {
    if (pts.empty()) return;
    CPt c = pts[0];
    transform([&](CadEnt& x) { cad_rotate(x, c, a); }, false);
    cancel();
  }
  void factor(double f) {
    if (pts.empty() || f <= 1e-12) return;
    CPt c = pts[0];
    transform([&](CadEnt& x) { cad_scale(x, c, f); }, false);
    cancel();
  }
  // El arco que pasa por tres puntos (de a a c pasando por b).
  static bool arc3(CPt a, CPt b, CPt c, CadEnt& x) {
    double d = 2 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y));
    if (std::fabs(d) < 1e-12) return false;
    double a2 = cdot(a, a), b2 = cdot(b, b), c2 = cdot(c, c);
    CPt o{(a2 * (b.y - c.y) + b2 * (c.y - a.y) + c2 * (a.y - b.y)) / d, (a2 * (c.x - b.x) + b2 * (a.x - c.x) + c2 * (b.x - a.x)) / d};
    x = CadEnt();
    x.type = CE_ARC;
    x.p = {o};
    x.r = cdist(o, a);
    double t0 = norm_deg(deg(std::atan2(a.y - o.y, a.x - o.x))), t1 = norm_deg(deg(std::atan2(b.y - o.y, b.x - o.x))), t2 = norm_deg(deg(std::atan2(c.y - o.y, c.x - o.x)));
    // antihorario de a a c: si b no queda en medio, al revés
    if (norm_deg(t1 - t0) <= norm_deg(t2 - t0)) { x.a0 = t0; x.a1 = t2; }
    else { x.a0 = t2; x.a1 = t0; }
    return true;
  }

  // ---- lo que se escribe en la línea de órdenes
  bool coords(const std::string& s0, CPt& out) const {
    std::string s = trim(s0);
    bool rel = !s.empty() && s[0] == '@';
    if (rel) s = s.substr(1);
    CPt base = pts.empty() ? CPt{0, 0} : pts.back();
    if (!rel) base = {0, 0};
    size_t lt = s.find('<');
    if (lt != std::string::npos) {
      double d, a;
      if (!user_num(s.substr(0, lt), d) || !user_num(s.substr(lt + 1), a)) return false;
      out = polar(rel ? base : CPt{0, 0}, d, a);
      return true;
    }
    // «x,y» (o «x;y» con la coma decimal)
    char sep = s.find(';') != std::string::npos ? ';' : ',';
    size_t c = s.find(sep);
    if (c == std::string::npos) return false;
    double vx, vy;
    if (!user_num(s.substr(0, c), vx) || !user_num(s.substr(c + 1), vy)) return false;
    out = base + CPt{vx, vy};
    return true;
  }
  // Una orden escrita: un nombre (con sus alias en español e inglés), un punto o un número.
  // Las órdenes del cálculo de estructuras: BARRA IPE200, EMP, ART, DESX, DESY, ROTULA, CARGA 10 abajo,
  // CREP 5 8 abajo, EBORRAR, CALC, DIAG N|V|M|D|R|0 y EMOD 30 (GPa). Devuelve si era una de ellas.
  bool st_command(const std::string& u) {
    auto words = split(u, ' ');
    words.erase(std::remove(words.begin(), words.end(), std::string()), words.end());
    if (words.empty()) return false;
    const std::string& c = words[0];
    auto rest = [&]() { std::string r; for (size_t i = 1; i < words.size(); i++) r += (i > 1 ? " " : "") + words[i]; return r; };
    if (c == "BARRA" || c == "BAR") {   // dibujar barras en la capa de su sección
      std::string sec = trim(rest());
      if (sec.empty()) { say(tx::ST_M_BAR_ASK); return true; }
      StSection sx = st_section("EST " + sec, pl ? pl->st.e : 21);
      if (!sx.ok) { say(fmt(tx::ST_M_BAR_BAD, {sec})); return true; }
      if (pl) { edit(); pl->ensure("EST " + sec, sx.steel ? 5 : 4); pl->cur = "EST " + sec; changed(); }
      start(CT_LINE);
      say(fmt(tx::ST_M_BAR, {sec}));
      return true;
    }
    static const std::map<std::string, std::string> sups = {{"EMP", "fixed"}, {"EMPOTRAMIENTO", "fixed"}, {"FIXED", "fixed"}, {"ART", "pin"}, {"ARTICULADO", "pin"},
                                                            {"PIN", "pin"}, {"DESX", "rollx"}, {"ROLLX", "rollx"}, {"DESY", "rolly"}, {"ROLLY", "rolly"}};
    if (auto it = sups.find(c); it != sups.end()) { st_sup = it->second; start(CT_SUPPORT); return true; }
    if (c == "ROTULA" || c == "HINGE") { start(CT_HINGE); return true; }
    if (c == "EBORRAR" || c == "STDEL") { start(CT_STDEL); return true; }
    if (c == "CARGA" || c == "LOAD" || c == "CREP" || c == "DLOAD") {   // CARGA 10 [abajo]; CREP 5 [8] [abajo]
      bool line = c == "CREP" || c == "DLOAD";
      std::vector<double> v;
      std::string dir;
      for (size_t i = 1; i < words.size(); i++) {
        double x = 0;
        if (user_num(words[i], x)) v.push_back(x);
        else if (!st_dir_key(words[i]).empty()) dir = st_dir_key(words[i]);
        else { say(line ? tx::ST_M_DLOAD_ASK : tx::ST_M_LOAD_ASK); return true; }
      }
      if (v.empty() || (line && (dir == "ccw" || dir == "cw"))) { say(line ? tx::ST_M_DLOAD_ASK : tx::ST_M_LOAD_ASK); return true; }
      if (!dir.empty()) st_dir = dir;
      else if (line && (st_dir == "ccw" || st_dir == "cw")) st_dir = "down";
      if (line) { st_q1 = v[0]; st_q2 = v.size() > 1 ? v[1] : v[0]; start(CT_DLOAD); }
      else { st_v = v[0]; start(CT_PLOAD); }
      return true;
    }
    if (c == "CALC" || c == "CALCULAR" || c == "CALCULATE") { st_calc(); return true; }
    if (c == "DIAG" || c == "DIAGRAMA" || c == "DIAGRAM") {
      std::string w = rest();
      int what = w == "N" ? SD_N : w == "V" ? SD_V : w == "M" ? SD_M : w == "D" ? SD_DEF : w == "R" ? SD_REAC : w == "0" ? SD_NONE : -1;
      if (what < 0) { say(tx::ST_M_DIAG_ASK); return true; }
      st_diagram(what);
      return true;
    }
    if (c == "EMOD") {
      double v = 0;
      if (words.size() < 2 || !user_num(words[1], v) || v <= 0) { say(tx::ST_M_E_ASK); return true; }
      if (pl) { edit(); pl->st.e = v; changed(); }
      say(fmt(tx::ST_M_E, {st_num(v)}));
      return true;
    }
    return false;
  }
  bool command(const std::string& s0) {
    std::string s = trim(s0);
    if (tool == CT_TEXT && step == 1) {
      if (!s.empty()) place_text(s);
      return true;
    }
    if (s.empty()) { enter(); return true; }
    std::string u = upper(fold(s));
    static const std::map<std::string, int> tools = {
        {"L", CT_LINE}, {"LINE", CT_LINE}, {"LINEA", CT_LINE}, {"PL", CT_PLINE}, {"PLINE", CT_PLINE}, {"POLILINEA", CT_PLINE},
        {"REC", CT_RECT}, {"RECTANG", CT_RECT}, {"RECTANGULO", CT_RECT}, {"C", CT_CIRCLE}, {"CIRCLE", CT_CIRCLE}, {"CIRCULO", CT_CIRCLE},
        {"A", CT_ARC}, {"ARC", CT_ARC}, {"ARCO", CT_ARC}, {"T", CT_TEXT}, {"TEXT", CT_TEXT}, {"TEXTO", CT_TEXT}, {"DT", CT_TEXT},
        {"COTA", CT_DIM}, {"DIM", CT_DIM}, {"DAL", CT_DIM}, {"DIMALIGNED", CT_DIM}, {"ACOTAR", CT_DIM}, {"PO", CT_POINT}, {"POINT", CT_POINT}, {"PUNTO", CT_POINT},
        {"M", CT_MOVE}, {"D", CT_MOVE}, {"MOVE", CT_MOVE}, {"DESPLAZA", CT_MOVE}, {"MOVER", CT_MOVE}, {"CO", CT_COPY}, {"CP", CT_COPY}, {"COPY", CT_COPY}, {"COPIA", CT_COPY},
        {"RO", CT_ROTATE}, {"GI", CT_ROTATE}, {"ROTATE", CT_ROTATE}, {"GIRA", CT_ROTATE}, {"GIRAR", CT_ROTATE}, {"SC", CT_SCALE}, {"ES", CT_SCALE}, {"SCALE", CT_SCALE}, {"ESCALA", CT_SCALE},
        {"MI", CT_MIRROR}, {"SI", CT_MIRROR}, {"MIRROR", CT_MIRROR}, {"SIMETRIA", CT_MIRROR}, {"O", CT_OFFSET}, {"EQ", CT_OFFSET}, {"OFFSET", CT_OFFSET}, {"DESFASE", CT_OFFSET}, {"EQDIST", CT_OFFSET},
        {"DI", CT_DIST}, {"DIST", CT_DIST}, {"DISTANCIA", CT_DIST}, {"AA", CT_AREA}, {"AREA", CT_AREA},
        {"MU", CT_WALL}, {"W", CT_WALL}, {"MURO", CT_WALL}, {"WALL", CT_WALL}, {"PU", CT_DOOR}, {"DO", CT_DOOR}, {"PUERTA", CT_DOOR}, {"DOOR", CT_DOOR},
        {"VE", CT_WINDOW}, {"WI", CT_WINDOW}, {"VENTANA", CT_WINDOW}, {"WINDOW", CT_WINDOW}, {"HAB", CT_ROOM}, {"ROOM", CT_ROOM}, {"HABITACION", CT_ROOM}};
    if (u == "C" && (tool == CT_LINE || tool == CT_PLINE || tool == CT_WALL) && pts.size() > 2) {   // cerrar
      if (tool == CT_PLINE) finish_pline(true);
      else if (tool == CT_WALL) finish_wall(true);
      else { point(pts[0]); cancel(); }
      return true;
    }
    auto it = tools.find(u);
    if (it != tools.end()) { start(it->second); return true; }
    if (u == "3D" || u == "VISTA3D" || u == "ORBITA" || u == "3DORBIT") { set_3d(true); return true; }
    if (u == "2D" || u == "PLANTA" || u == "PLAN") { set_3d(false); return true; }
    if (u == "CORTE" || u == "CUT" || u == "SECCION" || u == "SECTION") { set_cut(!cut3d); return true; }
    if (u.rfind("MAT ", 0) == 0 || u == "MAT" || u == "MATERIAL" || u.rfind("MATERIAL ", 0) == 0) {   // MAT ladrillo / MAT brick / MAT -
      std::string w = trim(u.substr(u.find(' ') == std::string::npos ? u.size() : u.find(' ') + 1));
      if (sel.empty()) { say(tx::CAD_M_NOSEL); return true; }
      std::string key;
      if (w != "-" && !w.empty()) {
        auto names = split(tx::CAD_MAT_NAMES, '|');
        for (size_t i = 0; i < cad_mats().size(); i++)
          if (w == upper(cad_mats()[i].key) || (i < names.size() && w == upper(fold(names[i])))) key = cad_mats()[i].key;
        if (key.empty()) { say(fmt(tx::CAD_M_MAT_BAD, {w})); return true; }
      } else if (w.empty()) { say(tx::CAD_M_MAT_ASK); return true; }
      int n = set_mat(key);
      say(fmt(tx::CAD_M_MAT, {std::to_string(n)}));
      return true;
    }
    if (u == "PEND" || u == "PITCH" || u.rfind("PEND ", 0) == 0 || u.rfind("PITCH ", 0) == 0) {   // PEND 30: un tejado a cuatro aguas; PEND 0 lo quita
      std::string w = trim(u.substr(u.find(' ') == std::string::npos ? u.size() : u.find(' ') + 1));
      double v = 0;
      if (w.empty() || !user_num(w, v) || v < -75 || v > 75) { say(tx::CAD_M_PITCH_ASK); return true; }
      if (sel.empty()) { say(tx::CAD_M_NOSEL); return true; }
      say(fmt(tx::CAD_M_PITCH, {std::to_string(set_pitch(v))}));
      return true;
    }
    if (st_command(u)) return true;
    if (ew_command(u)) return true;
    if (gis_command(u)) return true;
    if (u == "F" || u == "FLIP" || u == "VOLTEAR") { if (!flip_opening()) say(tx::CAD_M_NOOPEN); return true; }
    if ((u == "H" || u == "ALTURA" || u == "HEIGHT") && (tool == CT_WALL || tool == CT_ROOM)) { height_next = true; say(tx::CAD_M_ASK_H); return true; }
    if (u == "E" || u == "B" || u == "ERASE" || u == "BORRA" || u == "BORRAR" || u == "SUPR") { erase_sel(); return true; }
    if (u == "Z" || u == "ZE" || u == "Z E" || u == "ZOOM" || u == "ZOOM E" || u == "EXT") { fit(); return true; }
    if (u == "U" || u == "UNDO" || u == "DESHACER") { if (on_undo) on_undo(); return true; }
    if (u == "ORTO" || u == "ORTHO" || u == "F8") { ortho = !ortho; redraw(); if (on_move) on_move(); return true; }
    if (u == "REFENT" || u == "OSNAP" || u == "F3") { osnap = !osnap; redraw(); if (on_move) on_move(); return true; }
    if (u == "REJILLA" || u == "GRID" || u == "F7") { grid = !grid; redraw(); if (on_move) on_move(); return true; }
    if (u == "TODO" || u == "ALL") {
      sel.clear();
      if (pl)
        for (auto& x : pl->e)
          if (pl->shown(x)) sel.insert(x.id);
      selected();
      return true;
    }
    CPt p;
    if (coords(s, p)) {
      if (tool == CT_SELECT) { say(tx::CAD_M_BADVAL); return false; }
      point(p);
      return true;
    }
    double v;
    if (user_num(s, v)) {
      if (tool == CT_CIRCLE && step == 1) radius(v);
      else if (tool == CT_ROTATE && step == 1) angle(v);
      else if (tool == CT_SCALE && step == 1) factor(v);
      else if (tool == CT_EPOINT && step == 1) ew_add_point(v);
      else if (tool == CT_OFFSET && step == 0) { if (v > 0) { off_dist = v; step = 1; set_prompt(); } }
      else if ((tool == CT_WALL || tool == CT_ROOM) && step == 0) {   // el espesor (o la altura, tras «H»), en metros
        double m = v * (pl ? pl->unit_m() : 1);
        if (m > 0) { if (height_next) wall_hz = m; else wall_th = m; }
        height_next = false;
        set_prompt();
      } else if ((tool == CT_DOOR || tool == CT_WINDOW) && step == 0) {   // el ancho del hueco
        double m = v * (pl ? pl->unit_m() : 1);
        if (m > 0) (tool == CT_DOOR ? door_w : win_w) = m;
        set_prompt();
      }
      else if (!pts.empty() && tool != CT_SELECT) {   // la distancia hacia el ratón desde el último punto
        CPt last = pts.back(), dir = cursor() - last;
        double l = std::hypot(dir.x, dir.y);
        if (l < 1e-12) dir = {1, 0}, l = 1;
        point(last + dir * (v / l));
      } else { say(tx::CAD_M_BADVAL); return false; }
      return true;
    }
    say(fmt(tx::CAD_M_UNKNOWN, {s}));
    return false;
  }

  // ---- elegir y forzar
  int pick(int sx, int sy) const {
    if (!pl) return 0;
    CPt q = W(sx, sy);
    double tol = 6 / std::max(1e-9, sc), best = tol;
    int id = 0;
    for (auto it = pl->e.rbegin(); it != pl->e.rend(); ++it) {
      if (!pl->shown(*it)) continue;
      double d = cad_hit(*it, q);
      if (d <= best) { best = d; id = it->id; }
    }
    return id;
  }
  void find_snap() {
    snapped = false;
    if (!pl || ro || !osnap || (tool == CT_SELECT && step == 0)) return;
    CPt q = mouse;
    double tol = 10 / std::max(1e-9, sc), best = tol;
    std::vector<std::pair<CPt, int>> cand;
    std::vector<std::pair<CPt, CPt>> segs;
    for (auto& x : pl->e) {
      if (!pl->shown(x)) continue;
      CBox b = cad_box(x);
      if (q.x < b.x0 - tol || q.x > b.x1 + tol || q.y < b.y0 - tol || q.y > b.y1 + tol) continue;
      cad_snaps(x, cand);
      if (segs.size() < 4000) cad_segments(x, segs);
    }
    for (size_t i = 0; i < segs.size(); i++)
      for (size_t j = i + 1; j < segs.size(); j++) {
        CPt o;
        if (seg_cross(segs[i].first, segs[i].second, segs[j].first, segs[j].second, o) && cdist(o, q) < tol) cand.push_back({o, SN_INT});
      }
    for (auto& [p, k] : cand) {
      double d = cdist(p, q) * (k == SN_END || k == SN_INT ? 0.8 : 1);
      if (d < best) { best = d; snap_pt = p; snap_kind = k; snapped = true; }
    }
  }
  // El punto que vale ahora: el forzado o el del ratón (con orto, en horizontal o vertical).
  CPt cursor() const {
    if (snapped) return snap_pt;
    CPt p = mouse;
    if (ortho && !pts.empty()) {
      CPt a = pts.back();
      if (std::fabs(p.x - a.x) >= std::fabs(p.y - a.y)) p.y = a.y;
      else p.x = a.x;
    }
    return p;
  }

  // ---- dibujar
  Fl_Color bg() const { return T().dark ? 0x181c2200 : 0xffffff00; }
  Fl_Color ent_color(int aci) const {
    if (aci == 7) return T().dark ? 0xe5e7eb00 : 0x11182700;
    unsigned c = aci_rgb(aci);
    Fl_Color f = fl_rgb_color((uchar)(c >> 16), (uchar)(c >> 8), (uchar)c);
    double lum = (0.299 * (c >> 16 & 255) + 0.587 * (c >> 8 & 255) + 0.114 * (c & 255)) / 255;
    if (!T().dark && lum > 0.62) f = mix(f, FL_BLACK, 0.38f);   // el amarillo y el cian, legibles sobre blanco
    if (T().dark && lum < 0.25) f = mix(f, FL_WHITE, 0.35f);
    return f;
  }
  void draw_grid() {
    if (!grid || sc <= 0) return;
    // un paso que deje al menos 14 píxeles entre líneas: 1, 2 o 5 por una potencia de 10
    double step_w = 1;
    double want = 14 / sc;
    double p10 = std::pow(10, std::floor(std::log10(want)));
    for (double k : {1.0, 2.0, 5.0, 10.0})
      if (p10 * k >= want) { step_w = p10 * k; break; }
    CPt a = W(x(), y() + h()), b = W(x() + w(), y());
    Fl_Color minor = mix(bg(), T().dark ? FL_WHITE : FL_BLACK, 0.05f), major = mix(bg(), T().dark ? FL_WHITE : FL_BLACK, 0.11f);
    long i0 = (long)std::floor(a.x / step_w), i1 = (long)std::ceil(b.x / step_w);
    long j0 = (long)std::floor(a.y / step_w), j1 = (long)std::ceil(b.y / step_w);
    if (i1 - i0 > 400 || j1 - j0 > 400) return;
    for (long i = i0; i <= i1; i++) {
      fl_color(i % 5 == 0 ? major : minor);
      fl_yxline(SX(i * step_w), y(), y() + h());
    }
    for (long j = j0; j <= j1; j++) {
      fl_color(j % 5 == 0 ? major : minor);
      fl_xyline(x(), SY(j * step_w), x() + w());
    }
  }
  void draw_poly(const std::vector<CPt>& p, bool loop) {
    if (p.size() < 2) return;
    fl_begin_line();
    for (auto& q : p) fl_vertex(SX(q.x), SY(q.y));
    if (loop) fl_vertex(SX(p[0].x), SY(p[0].y));
    fl_end_line();
  }
  void draw_text(const CadEnt& x) {
    if (x.p.empty()) return;
    int px = (int)std::lround(x.th * sc);
    if (px < 3) {   // muy pequeño: una raya donde va
      CBox b = cad_box(x);
      fl_line(SX(b.x0), SY(x.p[0].y), SX(b.x1), SY(x.p[0].y));
      return;
    }
    fl_font(FL_HELVETICA, std::min(px, 400));
    auto lines = split(x.text, '\n');
    for (size_t k = 0; k < lines.size(); k++) {
      CPt at = rot_pt(x.p[0] - CPt{0, x.th * 1.5 * (double)k}, x.p[0], x.rot);
      fl_draw((int)std::lround(x.rot), lines[k].c_str(), SX(at.x), SY(at.y));
    }
  }
  void draw_dim(const CadEnt& x) {
    bool loop;
    auto p = cad_path(x, loop);
    if (p.size() < 4) return;
    fl_line(SX(p[0].x), SY(p[0].y), SX(p[1].x), SY(p[1].y));
    fl_line(SX(p[3].x), SY(p[3].y), SX(p[2].x), SY(p[2].y));
    fl_line(SX(p[1].x), SY(p[1].y), SX(p[2].x), SY(p[2].y));
    // las marcas de arquitectura (rayitas a 45°)
    for (CPt q : {p[1], p[2]}) {
      int X = SX(q.x), Y = SY(q.y);
      fl_line(X - 4, Y + 4, X + 4, Y - 4);
    }
    double a = deg(std::atan2(p[2].y - p[1].y, p[2].x - p[1].x));
    if (a > 90.01 || a < -89.99) a += 180;
    double u = pl ? pl->unit_m() : 1;
    std::string v = x.text.empty() ? number(dim_value(x) * u, 2) : x.text;
    int px = std::max(9, std::min(28, (int)std::lround((x.th > 0 ? x.th : 0.25) * sc)));
    fl_font(FL_HELVETICA, px);
    double tw = fl_width(v.c_str()) / sc;
    CPt mid = (p[1] + p[2]) * 0.5;
    CPt at = rot_pt(mid + CPt{-tw / 2, 6 / sc}, mid, a);
    fl_draw((int)std::lround(a), v.c_str(), SX(at.x), SY(at.y));
  }
  void draw_wall(const CadEnt& x, bool fill) {
    if (fill) {   // lo macizo, con un tono suave del color de la línea
      Fl_Color c = fl_color();
      fl_color(mix(c, bg(), 0.8f));
      for (auto& q : wall_solid(x)) {
        fl_begin_polygon();
        for (auto& v : q) fl_vertex(SX(v.x), SY(v.y));
        fl_end_polygon();
      }
      fl_color(c);
    }
    for (auto& pr : wall_prims(x)) draw_poly(pr, false);
  }
  void draw_ent(const CadEnt& x, bool fill = true) {
    bool loop;
    switch (x.type) {
      case CE_WALL: draw_wall(x, fill); break;
      case CE_MESH:   // una malla: las aristas que se ven
        for (size_t i = 0; i + 1 < x.ml.size(); i += 2) fl_line(SX(x.ml[i].x), SY(x.ml[i].y), SX(x.ml[i + 1].x), SY(x.ml[i + 1].y));
        break;
      case CE_TEXT: draw_text(x); break;
      case CE_DIM: draw_dim(x); break;
      case CE_POINT:
        if (!x.p.empty()) {
          int X = SX(x.p[0].x), Y = SY(x.p[0].y);
          fl_line(X - 3, Y, X + 3, Y);
          fl_line(X, Y - 3, X, Y + 3);
        }
        break;
      default: {
        int segs = std::max(16, std::min(256, (int)(x.r * sc / 2)));
        draw_poly(cad_path(x, loop, segs), loop);
      }
    }
  }
  void draw_snap() {
    if (!snapped || !inside) return;
    int X = SX(snap_pt.x), Y = SY(snap_pt.y);
    fl_color(0x22c55e00);
    fl_line_style(FL_SOLID, 2);
    switch (snap_kind) {
      case SN_END: fl_rect(X - 5, Y - 5, 11, 11); break;
      case SN_MID: fl_line(X - 6, Y + 5, X, Y - 6); fl_line(X, Y - 6, X + 6, Y + 5); fl_line(X + 6, Y + 5, X - 6, Y + 5); break;
      case SN_CEN: fl_arc(X - 6, Y - 6, 13, 13, 0, 360); break;
      case SN_QUA: fl_line(X, Y - 6, X + 6, Y); fl_line(X + 6, Y, X, Y + 6); fl_line(X, Y + 6, X - 6, Y); fl_line(X - 6, Y, X, Y - 6); break;
      default: fl_line(X - 5, Y - 5, X + 5, Y + 5); fl_line(X - 5, Y + 5, X + 5, Y - 5); break;
    }
    fl_line_style(0);
  }
  // Lo que se va a dibujar mientras se elige el siguiente punto.
  void draw_rubber() {
    if (!inside || pts.empty()) return;
    CPt c = cursor();
    fl_color(T().accent);
    fl_line_style(FL_DASH, 1);
    auto L = [&](CPt a, CPt b) { fl_line(SX(a.x), SY(a.y), SX(b.x), SY(b.y)); };
    switch (tool) {
      case CT_LINE: case CT_DIST: case CT_MOVE: case CT_COPY: case CT_ROTATE: case CT_SCALE: case CT_MIRROR: L(pts.back(), c); break;
      case CT_PLINE: case CT_AREA: {
        auto p = pts;
        p.push_back(c);
        fl_line_style(FL_SOLID, 1);
        draw_poly(p, tool == CT_AREA);
        break;
      }
      case CT_WALL: case CT_ROOM: {   // el muro que se va a dibujar, con su espesor
        std::vector<CPt> p = pts;
        if (tool == CT_ROOM) { CPt a = pts[0]; p = {a, {c.x, a.y}, c, {a.x, c.y}}; }
        else p.push_back(c);
        fl_line_style(FL_SOLID, 1);
        CadEnt w = new_wall(p, tool == CT_ROOM);
        draw_wall(w, true);
        break;
      }
      case CT_RECT: {
        CPt a = pts[0];
        fl_line_style(FL_SOLID, 1);
        draw_poly({a, {c.x, a.y}, c, {a.x, c.y}}, true);
        break;
      }
      case CT_CIRCLE: {
        int r = (int)std::lround(cdist(pts[0], c) * sc);
        fl_line_style(FL_SOLID, 1);
        fl_arc(SX(pts[0].x) - r, SY(pts[0].y) - r, 2 * r, 2 * r, 0, 360);
        L(pts[0], c);
        break;
      }
      case CT_ARC: {
        if (pts.size() == 2) {
          CadEnt a;
          fl_line_style(FL_SOLID, 1);
          if (arc3(pts[0], pts[1], c, a)) { bool lp; draw_poly(cad_path(a, lp), false); }
        } else L(pts[0], c);
        break;
      }
      case CT_DIM: {
        CadEnt d;
        d.type = CE_DIM;
        d.p = pts;
        d.p.push_back(c);
        if (d.p.size() == 2) d.p.push_back(c);
        d.th = text_h() * 0.8;
        fl_line_style(FL_SOLID, 1);
        draw_dim(d);
        break;
      }
      default: break;
    }
    // lo elegido, moviéndose con el ratón
    if ((tool == CT_MOVE || tool == CT_COPY) && pl) {
      CPt d = c - pts[0];
      fl_line_style(FL_SOLID, 1);
      fl_color(mix(T().accent, bg(), 0.35f));
      for (int id : sel)
        if (const CadEnt* x = pl->find(id)) { CadEnt m = *x; cad_move(m, d); draw_ent(m); }
    }
    fl_line_style(0);
  }
  void draw() override {
    if (v3d && !ro) { draw3d(); return; }
    const Theme& t = T();
    if (sc <= 0) fit();
    fl_push_clip(x(), y(), w(), h());
    fl_color(bg());
    fl_rectf(x(), y(), w(), h());
    draw_gis_map();   // el mapa de fondo del SIG, debajo de todo
    draw_grid();
    draw_earth();   // el terreno: desmonte y terraplén, curvas de nivel y puntos (debajo de todo)
    draw_gis_fills();   // las áreas coloreadas por un dato
    if (pl) {
      const Fl_Color glow = 0x06b6d400;
      bool any_hi = !hi.empty();
      // primero el halo de lo resaltado, debajo de todo
      if (any_hi) {
        fl_color(mix(bg(), glow, 0.45f));
        fl_line_style(FL_SOLID | FL_CAP_ROUND | FL_JOIN_ROUND, 7);
        for (auto& x : pl->e)
          if (hi.count(x.id) && pl->shown(x) && x.type != CE_TEXT) draw_ent(x, false);
        // las formas cerradas resaltadas, con un relleno suave
        for (auto& x : pl->e) {
          if (!hi.count(x.id) || !pl->shown(x) || !((x.type == CE_PLINE && x.closed) || x.type == CE_CIRCLE)) continue;
          bool lp;
          auto p = cad_path(x, lp, 64);
          if (p.size() < 3) continue;
          fl_color(mix(bg(), glow, 0.16f));
          fl_begin_complex_polygon();
          for (auto& q : p) fl_vertex(SX(q.x), SY(q.y));
          fl_end_complex_polygon();
        }
      }
      for (auto& x : pl->e) {
        if (!pl->shown(x)) continue;
        bool h2 = hi.count(x.id) > 0, s2 = sel.count(x.id) > 0;
        Fl_Color c = ent_color(pl->color_of(x));
        if (any_hi && !h2) c = mix(c, bg(), 0.55f);   // lo demás, más apagado
        if (h2) c = glow;
        fl_color(c);
        fl_line_style(s2 ? FL_DASH : FL_SOLID, s2 || h2 ? 2 : 1);
        draw_ent(x);
      }
      fl_line_style(0);
      draw_gis_marks();   // los puntos del SIG con su color, los rótulos, la leyenda, el norte y la atribución
      draw_struct();   // los apoyos, las cargas y los diagramas del cálculo de estructuras
      // el hueco elegido: un recuadro sobre el muro
      if (!ro && op_idx >= 0 && sel.count(op_wall))
        if (const CadEnt* x = pl->find(op_wall); x && op_idx < (int)x->ops.size()) {
          auto segs = wall_segs(*x);
          auto by = wall_open_by_seg(*x, segs);
          for (size_t k = 0; k < segs.size(); k++)
            for (auto& w : by[k])
              if (w.i == op_idx) {
                const WSeg& g = segs[k];
                double hh = x->wt / 2 + 3 / sc;
                auto at = [&](double s, double off) { return g.a + g.u * s + g.n * off; };
                fl_color(t.accent);
                fl_line_style(FL_SOLID, 2);
                draw_poly({at(w.s0, hh), at(w.s1, hh), at(w.s1, -hh), at(w.s0, -hh)}, true);
                fl_line_style(0);
              }
        }
      // los pinzamientos de lo elegido
      if (!ro) {
        std::vector<std::pair<CPt, int>> g;
        for (int id : sel)
          if (const CadEnt* x = pl->find(id)) cad_snaps(*x, g);
        fl_color(t.accent);
        for (auto& [p, k] : g) {
          if (k == SN_MID || k == SN_QUA) continue;
          fl_rectf(SX(p.x) - 3, SY(p.y) - 3, 7, 7);
        }
      }
      draw_rubber();
      draw_snap();
      if (boxing) {   // la ventana de selección: azul de izquierda a derecha, verde al revés (toca)
        bool cross = bx1 < bx0;
        Fl_Color c = cross ? 0x16a34a00 : t.accent;
        fl_color(mix(bg(), c, 0.12f));
        fl_rectf(std::min(bx0, bx1), std::min(by0, by1), std::abs(bx1 - bx0), std::abs(by1 - by0));
        fl_color(c);
        fl_line_style(cross ? FL_DASH : FL_SOLID, 1);
        fl_rect(std::min(bx0, bx1), std::min(by0, by1), std::abs(bx1 - bx0), std::abs(by1 - by0));
        fl_line_style(0);
      }
      // la cruz del cursor
      if (!ro && inside) {
        CPt c = cursor();
        int X = SX(c.x), Y = SY(c.y);
        fl_color(mix(t.ink, bg(), 0.35f));
        fl_xyline(X - 18, Y, X + 18);
        fl_yxline(X, Y - 18, Y + 18);
        if (tool == CT_SELECT) fl_rect(X - 4, Y - 4, 9, 9);
      }
    }
    // el visor del panel BIM: arriba el plano y lo que resalta; abajo, la partida
    if (ro) {
      std::string chip = !pl ? std::string(tx::CAD_NOPLAN) : fmt(tx::CAD_RO_CHIP, {pl->name, std::to_string(hi.size())});
      fl_font(FL_HELVETICA, 11);
      int cw = std::min(w() - 24, (int)fl_width(chip.c_str()) + 34);
      fl_color(t.card);
      fl_rounded_rectf(x() + 12, y() + 10, cw, 24, 5);
      fl_color(t.border);
      fl_rounded_rect(x() + 12, y() + 10, cw, 24, 5);
      fl_color(hi.empty() ? t.muted : 0x06b6d400);
      fl_pie(x() + 20, y() + 16, 12, 12, 0, 360);
      fl_color(t.ink2);
      fl_draw(pb::fit(chip, cw - 34).c_str(), x() + 38, y() + 10, cw - 30, 24, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      int ly = y() + h() - 50;
      fl_color(t.card);
      fl_rounded_rectf(x() + 12, ly, w() - 24, 38, 5);
      fl_color(t.border);
      fl_rounded_rect(x() + 12, ly, w() - 24, 38, 5);
      icon(I_CAD, x() + 20, ly + 10, 18, t.muted, 0x06b6d400);
      fl_font(FL_HELVETICA, 12);
      fl_color(t.ink2);
      std::string ids;
      for (auto& i : card_ids) ids += (ids.empty() ? "" : "  ·  ") + i;
      fl_draw(pb::fit(card_title.empty() ? tx::BIM_PICK : card_title, w() - 70).c_str(), x() + 46, ly + 2, w() - 70, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      fl_color(t.link);
      fl_draw(pb::fit(ids.empty() ? std::string(pl ? tx::CAD_RO_HINT : tx::BIM_NOIDS) : ids, w() - 70).c_str(), x() + 46, ly + 18, w() - 70, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    }
    fl_pop_clip();
  }

  // ---- la vista 3D: una cámara que gira alrededor de un punto (como la del CAD de ERPSqlite) y
  // las caras pintadas de la más lejana a la más cercana, en trozos para que se tapen bien
  bool fitted3 = false;
  const CadPlan* pl3 = nullptr;            // el plano para el que se encajó la cámara
  V3 tg3;
  double dist3 = 50, yaw3 = -2.356, pitch3 = 0.5;
  const double fov3 = 45 * CAD_PI / 180;
  int drag3 = 0;                          // 1 girar, 2 desplazar
  bool moved3 = false;
  double yaw0 = 0, pitch0 = 0;
  V3 tg0;
  std::vector<int> ids3;                  // el objeto de cada píxel de la última imagen, para elegir con un clic
  int w3 = 0, h3 = 0;
  double cut_z() const { return pl ? cut_h / pl->unit_m() : cut_h; }
  V3 eye3() const {
    return tg3 + V3{std::cos(pitch3) * std::cos(yaw3), std::cos(pitch3) * std::sin(yaw3), std::sin(pitch3)} * dist3;
  }
  void axes3(V3& f, V3& r, V3& u) const {
    f = vunit(tg3 - eye3());
    r = vcross(f, {0, 0, 1});
    if (vlen(r) < 1e-9) r = {1, 0, 0};
    r = vunit(r);
    u = vcross(r, f);
  }
  double focal3() const { return h() / 2.0 / std::tan(fov3 / 2); }
  void fit3() {
    fitted3 = true;
    pl3 = pl;
    if (!pl) return;
    Scene3 s = cad_scene(*pl, cut3d ? cut_z() : 0);
    if (!s.ok()) { tg3 = {0, 0, 0}; dist3 = 50 / pl->unit_m(); return; }
    tg3 = (s.lo + s.hi) * 0.5;
    double r = std::max(vlen(s.hi - s.lo) / 2, 0.02 / pl->unit_m());   // una pieza pequeña también llena la vista
    double fh = fov3 * std::min(1.0, w() / std::max(1.0, (double)h()));   // si es más alta que ancha, el ancho manda
    dist3 = r / std::sin(fh / 2) * 1.02;
  }
  void set_3d(bool on) {
    if (on == v3d) return;
    if (on) { pts.clear(); boxing = false; tool = CT_SELECT; step = 0; }
    v3d = on;
    if (on && (!fitted3 || pl3 != pl)) fit3();
    if (window() && inside) window()->cursor(on ? FL_CURSOR_DEFAULT : FL_CURSOR_NONE);
    set_prompt();
    redraw();
  }
  void set_cut(bool on) {
    cut3d = on;
    if (!v3d) set_3d(true);
    set_prompt();
    redraw();
  }
  // Las coordenadas de cámara (derecha, arriba, profundidad) de los puntos, recortadas por el plano cercano.
  std::vector<V3> cam_clip(const std::vector<V3>& pts3, V3 e, V3 f, V3 r, V3 u, double nearz) const {
    std::vector<V3> c, out;
    for (auto& p : pts3) { V3 v = p - e; c.push_back({vdot(v, r), vdot(v, u), vdot(v, f)}); }
    for (size_t i = 0; i < c.size(); i++) {
      V3 a = c[i], b = c[(i + 1) % c.size()];
      bool ain = a.z >= nearz, bin = b.z >= nearz;
      if (ain) out.push_back(a);
      if (ain != bin) out.push_back(a + (b - a) * ((nearz - a.z) / (b.z - a.z)));
    }
    return out;
  }
  // La imagen 3D con un z-buffer (cada píxel guarda su profundidad, como una tarjeta gráfica):
  // al doble de tamaño y reducida, para que los bordes salgan suaves (al girar, a tamaño normal).
  static unsigned mix_rgb(unsigned a, unsigned b, double k) {
    auto ch = [&](int s) { return (unsigned)std::lround(((a >> s) & 255) * (1 - k) + ((b >> s) & 255) * k) << s; };
    return ch(16) | ch(8) | ch(0);
  }
  // La imagen 3D de Wv × Hv píxeles (RGB) con la cámara de la vista; [ss] muestras por lado y
  // [fine]: con las juntas de los materiales. [ids]: el objeto de cada píxel.
  void raster3d(int Wv, int Hv, int ss, bool fine, std::vector<unsigned char>& out, std::vector<int>* ids) {
    const Theme& t = T();
    int W = Wv * ss, H = Hv * ss;
    out.assign((size_t)std::max(0, Wv) * std::max(0, Hv) * 3, 255);
    if (ids) ids->assign((size_t)std::max(0, Wv) * std::max(0, Hv), 0);
    if (W <= 0 || H <= 0) return;
    unsigned sky0 = t.dark ? 0x1d2430u : 0xe6eef8u, sky1 = t.dark ? 0x12161cu : 0xfcfdfeu;
    std::vector<unsigned> px((size_t)W * H);
    std::vector<float> zb((size_t)W * H, 0.f);   // 1/profundidad (0: nada)
    std::vector<int> id((size_t)W * H, 0);
    for (int j = 0; j < H; j++) {   // el cielo: un degradado hacia el horizonte
      unsigned c = mix_rgb(sky0, sky1, (double)j / H);
      std::fill(px.begin() + (long)j * W, px.begin() + (long)(j + 1) * W, c);
    }
    Scene3 s;
    V3 e, f, r, u;
    double fo = 1, nearz = 1e-4;
    if (pl) {
      if (!fitted3 || pl3 != pl) fit3();
      s = cad_scene(*pl, cut3d ? cut_z() : 0);
      e = eye3();
      axes3(f, r, u);
      fo = Hv / 2.0 / std::tan(fov3 / 2) * ss;
      nearz = std::max(1e-4, dist3 * 0.002);
    }
    auto cam = [&](V3 p) { V3 v = p - e; return V3{vdot(v, r), vdot(v, u), vdot(v, f)}; };
    struct SP { double x, y, iz; };
    auto proj = [&](V3 c) { return SP{W / 2.0 + c.x * fo / c.z, H / 2.0 - c.y * fo / c.z, 1.0 / c.z}; };
    // un triángulo: opaco (escribe la profundidad) o vidrio (mezcla, sin escribirla)
    auto tri = [&](SP a, SP b, SP c, unsigned col, int owner, bool glass) {
      double area = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
      if (std::fabs(area) < 1e-12) return;
      int x0 = std::max(0, (int)std::floor(std::min({a.x, b.x, c.x}))), x1 = std::min(W - 1, (int)std::ceil(std::max({a.x, b.x, c.x})));
      int y0 = std::max(0, (int)std::floor(std::min({a.y, b.y, c.y}))), y1 = std::min(H - 1, (int)std::ceil(std::max({a.y, b.y, c.y})));
      for (int y = y0; y <= y1; y++) {
        double py = y + 0.5;
        for (int x = x0; x <= x1; x++) {
          double qx = x + 0.5;
          double w0 = ((b.x - qx) * (c.y - py) - (b.y - py) * (c.x - qx)) / area;
          double w1 = ((c.x - qx) * (a.y - py) - (c.y - py) * (a.x - qx)) / area;
          double w2 = 1 - w0 - w1;
          if (w0 < -1e-7 || w1 < -1e-7 || w2 < -1e-7) continue;
          float iz = (float)(w0 * a.iz + w1 * b.iz + w2 * c.iz);
          size_t k = (size_t)y * W + x;
          if (iz <= zb[k]) continue;
          if (glass) { px[k] = mix_rgb(px[k], col, 0.5); id[k] = owner; continue; }
          px[k] = col;
          zb[k] = iz;
          id[k] = owner;
        }
      }
    };
    // un polígono convexo: recortado por el plano cercano y en abanico
    auto poly = [&](const std::vector<V3>& q, unsigned col, int owner, bool glass) {
      auto cc = cam_clip(q, e, f, r, u, nearz);
      if (cc.size() < 3) return;
      SP a = proj(cc[0]);
      for (size_t i = 1; i + 1 < cc.size(); i++) tri(a, proj(cc[i]), proj(cc[i + 1]), col, owner, glass);
    };
    // una línea en 3D: con [depth], solo lo que no tapa nada (con un poco de margen); [thick] al doble
    auto line = [&](V3 a0, V3 b0, unsigned col, bool depth, int thick = 0) {
      if (thick <= 0) thick = ss;
      V3 a = cam(a0), b = cam(b0);
      if (a.z < nearz && b.z < nearz) return;
      if (a.z < nearz) a = a + (b - a) * ((nearz - a.z) / (b.z - a.z));
      if (b.z < nearz) b = b + (a - b) * ((nearz - b.z) / (a.z - b.z));
      SP p = proj(a), q = proj(b);
      if (std::fabs(p.x) > 1e6 || std::fabs(p.y) > 1e6 || std::fabs(q.x) > 1e6 || std::fabs(q.y) > 1e6) return;
      int n = std::max(1, (int)std::ceil(std::max(std::fabs(q.x - p.x), std::fabs(q.y - p.y))));
      for (int i = 0; i <= n; i++) {
        double k = (double)i / n;
        double X = p.x + (q.x - p.x) * k, Y = p.y + (q.y - p.y) * k;
        float iz = (float)(p.iz + (q.iz - p.iz) * k);
        for (int dy = 0; dy < thick; dy++)
          for (int dx = 0; dx < thick; dx++) {
            int xi = (int)X + dx, yi = (int)Y + dy;
            if (xi < 0 || yi < 0 || xi >= W || yi >= H) continue;
            size_t m = (size_t)yi * W + xi;
            if (depth && iz * 1.0015f < zb[m]) continue;
            px[m] = col;
          }
      }
    };
    const unsigned glow = 0x06b6d4, acc = (unsigned)(t.accent >> 8);
    auto tint = [&](unsigned c, int owner, bool soft = false) {
      if (plain3d) return c;
      if (sel.count(owner)) return mix_rgb(c, acc, soft ? 0.35 : 0.5);
      if (hi.count(owner)) return mix_rgb(c, glow, soft ? 0.22 : 0.45);
      return c;
    };
    auto rgb_of = [&](Fl_Color c) { return (unsigned)(c >> 8); };
    if (pl && grid && !plain3d && s.ok()) {   // el suelo: una rejilla en la cota 0 (debajo de todo)
      double span = std::max(s.hi.x - s.lo.x, s.hi.y - s.lo.y), want = span / 16, step_g = 1;
      double p10 = std::pow(10, std::floor(std::log10(std::max(1e-9, want))));
      for (double k : {1.0, 2.0, 5.0, 10.0})
        if (k * p10 >= want) { step_g = k * p10; break; }
      double m = span * 0.15;
      double gx0 = std::floor((s.lo.x - m) / step_g) * step_g, gx1 = std::ceil((s.hi.x + m) / step_g) * step_g;
      double gy0 = std::floor((s.lo.y - m) / step_g) * step_g, gy1 = std::ceil((s.hi.y + m) / step_g) * step_g;
      unsigned gc = mix_rgb(sky1, rgb_of(t.ink), t.dark ? 0.16 : 0.1);
      double gz = pl->ea.empty() ? 0 : s.lo.z;   // con terreno, a su cota más baja
      for (double gx = gx0; gx <= gx1 + 1e-9; gx += step_g) line({gx, gy0, gz}, {gx, gy1, gz}, gc, false);
      for (double gy = gy0; gy <= gy1 + 1e-9; gy += step_g) line({gx0, gy, gz}, {gx1, gy, gz}, gc, false);
    }
    V3 sun = vunit({std::cos(rad(38)) * std::cos(rad(125)), std::cos(rad(38)) * std::sin(rad(125)), std::sin(rad(38))});
    struct Edge { V3 a, b; unsigned c; };
    std::vector<Edge> edges, joints;
    for (int pass = 0; pass < 2 && pl; pass++)   // primero lo opaco y después los vidrios
      for (auto& fc : s.f) {
        bool glass = fc.mat == MAT_GLASS || (fc.mk >= 0 && std::string(cad_mats()[(size_t)fc.mk].key) == "glass");
        if (fc.p.size() < 3 || glass != (pass == 1)) continue;
        if (plain3d && pl->ea.empty()) {   // para el render: lo enterrado (excavación, zapatas) no se ve; con terreno lo tapa él (y se ven un cauce o una poza bajo la cota 0)
          double top = -1e300;
          for (auto& q : fc.p) top = std::max(top, q.z);
          if (top <= 1e-6) continue;
        }
        V3 n = fc.n;
        bool front = vdot(n, e - fc.p[0]) > 0;
        if (!front && !fc.two) continue;   // de espaldas: no se ve
        if (!front) n = n * -1;
        unsigned base;
        switch (fc.mat) {
          case MAT_WALL: base = 0xebe6dc; break;
          case MAT_CUT: base = 0x5b6270; break;
          case MAT_WOOD: base = 0xa8703f; break;
          case MAT_METAL: base = 0x9aa4ae; break;
          case MAT_GLASS: base = 0x7fc4ea; break;
          default: {
            const CadEnt* x0 = pl->find(fc.owner);
            int aci = x0 ? pl->color_of(*x0) : 7;
            base = aci == 7 ? 0xb8bcc4 : mix_rgb(aci_rgb(aci), 0xffffff, 0.45);
          }
        }
        bool has_mat = fc.mk >= 0 && fc.mat != MAT_CUT;   // con material: se resalta menos, para que se vea
        if (has_mat) base = cad_mats()[(size_t)fc.mk].rgb;
        if (fc.rgb) base = fc.rgb;   // el terreno: su color
        base = tint(base, fc.owner, has_mat);
        double lam = std::max(0.0, vdot(n, sun)), k = 0.62 + 0.38 * lam;
        if (n.z > 0.9) k = std::max(k, 0.93);   // lo de arriba, con luz
        unsigned col = mix_rgb(0, base, k);
        if (fc.cap) {   // una tapa: en triángulos (puede ser cóncava)
          auto tr = cad_triangulate(fc.p);
          for (size_t i = 0; i + 2 < tr.size(); i += 3) poly({fc.p[(size_t)tr[i]], fc.p[(size_t)tr[i + 1]], fc.p[(size_t)tr[i + 2]]}, col, fc.owner, glass);
        } else poly(fc.p, col, fc.owner, glass);
        unsigned ec = mix_rgb(col, 0, 0.45);
        if (fine && fc.mk >= 0 && !glass) {   // las juntas del material, finas
          unsigned jc = mix_rgb(0, tint(cad_mats()[(size_t)fc.mk].joint, fc.owner, true), k);
          jc = mix_rgb(col, jc, 0.7);
          V3 mid{0, 0, 0};
          for (auto& q : fc.p) mid = mid + q;
          double dz = std::max(nearz, vdot(mid * (1.0 / fc.p.size()) - e, f));
          for (auto& [a, b] : cad_mat_lines(fc.mk, fc.p, fc.n, pl->unit_m(), 5 * dz / fo)) joints.push_back({a, b, jc});
        }
        for (size_t i = 0; i < fc.p.size(); i++)
          if (i >= 32 || (fc.edges >> i & 1u)) edges.push_back({fc.p[i], fc.p[(i + 1) % fc.p.size()], ec});
      }
    for (auto& jn : joints) line(jn.a, jn.b, jn.c, true, 1);
    for (auto& ed : edges) line(ed.a, ed.b, ed.c, true);
    if (pl)
      for (auto& ln : s.l) {   // lo que no tiene altura, en su cota
        if (plain3d && std::max(ln.a.z, ln.b.z) <= 1e-6) continue;
        const CadEnt* x0 = pl->find(ln.owner);
        line(ln.a, ln.b, tint(rgb_of(x0 ? ent_color(pl->color_of(*x0)) : t.ink), ln.owner), true);
      }
    // reducir a su tamaño
    for (int y = 0; y < Hv; y++)
      for (int x = 0; x < Wv; x++) {
        unsigned R = 0, G = 0, B = 0;
        for (int dy = 0; dy < ss; dy++)
          for (int dx = 0; dx < ss; dx++) {
            unsigned c = px[(size_t)(y * ss + dy) * W + (x * ss + dx)];
            R += c >> 16 & 255; G += c >> 8 & 255; B += c & 255;
          }
        size_t o = ((size_t)y * Wv + x) * 3;
        int n = ss * ss;
        out[o] = (unsigned char)(R / n); out[o + 1] = (unsigned char)(G / n); out[o + 2] = (unsigned char)(B / n);
        if (ids) (*ids)[(size_t)y * Wv + x] = id[(size_t)(y * ss + ss / 2) * W + (x * ss + ss / 2)];
      }
  }
  void draw3d() {
    const Theme& t = T();
    bool fast = drag3 && moved3;
    if (pl && (!fitted3 || pl3 != pl)) fit3();
    V3 f, r, u;
    axes3(f, r, u);
    std::vector<unsigned char> out;
    raster3d(w(), h(), fast ? 1 : 2, !fast, out, &ids3);
    w3 = w();
    h3 = h();
    if (out.empty()) return;
    fl_push_clip(x(), y(), w(), h());
    fl_draw_image(out.data(), x(), y(), w3, h3, 3);
    // la brújula de los ejes, abajo a la izquierda
    if (pl) {
      int ox = x() + 34, oy = y() + h() - 34;
      struct Ax { V3 d; Fl_Color c; const char* n; } ax[3] = {{{1, 0, 0}, 0xef444400, "X"}, {{0, 1, 0}, 0x22c55e00, "Y"}, {{0, 0, 1}, 0x3b82f600, "Z"}};
      fl_font(FL_HELVETICA_BOLD, 10);
      for (auto& a : ax) {
        double qx = vdot(a.d, r) * 20, qy = -vdot(a.d, u) * 20;
        fl_color(a.c);
        fl_line_style(FL_SOLID | FL_CAP_ROUND, 2);
        fl_line(ox, oy, ox + (int)qx, oy + (int)qy);
        fl_line_style(0);
        fl_draw(a.n, ox + (int)(qx * 1.35) - 3, oy + (int)(qy * 1.35) + 4);
      }
    }
    // arriba: qué se ve
    {
      std::string chip = cut3d ? tx::CAD_3D_CHIP_CUT : tx::CAD_3D_CHIP;
      fl_font(FL_HELVETICA, 11);
      int cw = (int)fl_width(chip.c_str()) + 22;
      fl_color(t.card);
      fl_rounded_rectf(x() + 12, y() + 10, cw, 24, 5);
      fl_color(t.border);
      fl_rounded_rect(x() + 12, y() + 10, cw, 24, 5);
      fl_color(t.ink2);
      fl_draw(chip.c_str(), x() + 23, y() + 10, cw - 14, 24, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    }
    fl_pop_clip();
  }
  // El objeto bajo el ratón en la vista 3D (el del píxel de la última imagen).
  int pick3(int sx, int sy) const {
    int X = sx - x(), Y = sy - y();
    if (X < 0 || Y < 0 || X >= w3 || Y >= h3 || ids3.size() != (size_t)w3 * h3) return 0;
    return ids3[(size_t)Y * w3 + X];
  }
  int handle3d(int e) {
    switch (e) {
      case FL_ENTER: inside = true; if (window()) window()->cursor(FL_CURSOR_DEFAULT); return 1;
      case FL_MOVE: inside = true; return 1;
      case FL_MOUSEWHEEL:
        dist3 = std::max(1e-3, std::min(1e9, dist3 * std::pow(1.15, Fl::event_dy())));
        redraw();
        return 1;
      case FL_PUSH: {
        if (Fl::visible_focus()) take_focus();
        int b = Fl::event_button();
        mx0 = Fl::event_x();
        my0 = Fl::event_y();
        moved3 = false;
        if (b == FL_RIGHT_MOUSE) return 1;
        drag3 = b == FL_MIDDLE_MOUSE || Fl::event_shift() || Fl::event_key(' ') ? 2 : 1;
        yaw0 = yaw3;
        pitch0 = pitch3;
        tg0 = tg3;
        return 1;
      }
      case FL_DRAG: {
        int dx = Fl::event_x() - mx0, dy = Fl::event_y() - my0;
        if (!moved3 && std::abs(dx) + std::abs(dy) < 4) return 1;
        moved3 = true;
        if (drag3 == 1) {
          yaw3 = yaw0 - dx * 0.008;
          pitch3 = std::max(0.02, std::min(CAD_PI / 2 - 0.001, pitch0 + dy * 0.008));
        } else if (drag3 == 2) {
          V3 f, r, u;
          axes3(f, r, u);
          double k = dist3 / focal3();
          tg3 = tg0 - r * (dx * k) + u * (dy * k);
        }
        redraw();
        return 1;
      }
      case FL_RELEASE:
        if (!moved3 && drag3 == 1) {   // un clic: elegir (con ⇧, añadir o quitar)
          int id = pick3(Fl::event_x(), Fl::event_y());
          op_idx = -1;
          if (Fl::event_shift()) { if (id && !sel.erase(id)) sel.insert(id); }
          else if (id) sel = {id};
          else sel.clear();
          selected();
        }
        drag3 = 0;
        if (moved3) redraw();   // al soltar, la imagen fina
        return 1;
      default: return -1;
    }
  }

  // ---- el ratón y el teclado
  int handle(int e) override {
    if (v3d && !ro && pl) {
      int r = handle3d(e);
      if (r >= 0) return r;
    }
    switch (e) {
      case FL_ENTER:
        inside = true;
        if (window() && !ro) window()->cursor(FL_CURSOR_NONE);
        redraw();
        return 1;
      case FL_LEAVE:
        inside = false;
        if (window()) window()->cursor(FL_CURSOR_DEFAULT);
        redraw();
        return 1;
      case FL_FOCUS: case FL_UNFOCUS: return 1;
      case FL_MOVE:
        mouse = W(Fl::event_x(), Fl::event_y());
        inside = true;
        find_snap();
        redraw();
        if (on_move && !ro) on_move();   // la barra de abajo lleva las coordenadas
        return 1;
      case FL_MOUSEWHEEL:
        if (sc <= 0) fit();
        zoom_at(std::pow(1.15, -Fl::event_dy()), Fl::event_x(), Fl::event_y());
        return 1;
      case FL_PUSH: {
        if (Fl::visible_focus() && !ro) take_focus();
        int b = Fl::event_button();
        mx0 = Fl::event_x();
        my0 = Fl::event_y();
        if (ro && b == FL_LEFT_MOUSE && Fl::event_clicks() > 0) { Fl::event_clicks(0); if (on_open) on_open(); return 1; }
        if (b == FL_MIDDLE_MOUSE || ro || (b == FL_LEFT_MOUSE && Fl::event_key(' '))) {
          panning = 1;
          pcx = cx;
          pcy = cy;
          return 1;
        }
        if (b == FL_RIGHT_MOUSE) { enter(); return 1; }
        mouse = W(mx0, my0);
        find_snap();
        if (tool == CT_SELECT || step < 0) {
          int id = pick(mx0, my0);
          op_idx = -1;
          if (id && tool == CT_SELECT && !Fl::event_shift())
            if (const CadEnt* x = pl->find(id); x && x->type == CE_WALL) { op_wall = id; op_idx = wall_opening_at(*x, W(mx0, my0)); }
          if (id) {
            if (Fl::event_shift()) { if (!sel.erase(id)) sel.insert(id); }
            else if (!sel.count(id) || op_idx >= 0) sel = {id};
            selected();
            return 1;
          }
          boxing = true;
          bx0 = bx1 = mx0;
          by0 = by1 = my0;
          return 1;
        }
        point(cursor());
        return 1;
      }
      case FL_DRAG:
        if (panning) {
          cx = pcx - (Fl::event_x() - mx0) / sc;
          cy = pcy + (Fl::event_y() - my0) / sc;
          redraw();
          return 1;
        }
        if (boxing) {
          bx1 = Fl::event_x();
          by1 = Fl::event_y();
          redraw();
        }
        mouse = W(Fl::event_x(), Fl::event_y());
        return 1;
      case FL_RELEASE:
        if (panning) { panning = 0; return 1; }
        if (boxing) {
          boxing = false;
          if (std::abs(bx1 - bx0) < 3 && std::abs(by1 - by0) < 3) {   // un clic en vacío: nada elegido
            if (!Fl::event_shift() && !sel.empty()) { sel.clear(); selected(); }
            redraw();
            return 1;
          }
          select_box(bx0, by0, bx1, by1, Fl::event_shift());
        }
        return 1;
      case FL_KEYBOARD: {
        if (ro) return 0;
        int k = Fl::event_key();
        if (k == FL_Escape) { cancel(); return 1; }
        if (k == FL_Enter || k == FL_KP_Enter) { enter(); return 1; }
        if (k == FL_Delete || k == FL_BackSpace) { if (tool == CT_SELECT) erase_sel(); return 1; }
        if (k == FL_F + 8) { ortho = !ortho; redraw(); if (on_move) on_move(); return 1; }
        if (k == FL_F + 3) { osnap = !osnap; redraw(); if (on_move) on_move(); return 1; }
        if (k == FL_F + 7) { grid = !grid; redraw(); if (on_move) on_move(); return 1; }
        if (Fl::event_state() & (FL_COMMAND | FL_CTRL | FL_ALT)) return 0;
        const char* t = Fl::event_text();
        if (t && *t && (unsigned char)t[0] >= 32 && on_type) { on_type(t); return 1; }
        return 0;
      }
      default: return Fl_Widget::handle(e);
    }
  }
  void select_box(int ax, int ay, int bx, int by, bool add_to) {
    if (!pl) return;
    CPt p0 = W(std::min(ax, bx), std::max(ay, by)), p1 = W(std::max(ax, bx), std::min(ay, by));
    CBox r{p0.x, p0.y, p1.x, p1.y};
    bool cross = bx < ax;
    if (!add_to) sel.clear();
    op_idx = -1;
    for (auto& x : pl->e)
      if (pl->shown(x) && cad_in_box(x, r, cross)) sel.insert(x.id);
    selected();
  }
};

// ---- a la derecha del plano: los planos de la obra, las capas y lo elegido
class CadSide : public Fl_Widget {
public:
  CadPlan* pl = nullptr;
  std::vector<std::string> plans;
  int cur_plan = 0;
  std::vector<std::pair<std::string, std::string>> info;   // etiqueta vacía: un título
  std::function<void(int)> on_plan;
  std::function<void(int, int)> on_layer;   // capa, parte: 0 el nombre (la actual), 1 el ojo, 2 el candado
  struct Hit {
    int x, y, w, h, kind, i, part;
  };
  std::vector<Hit> hits;
  CadSide(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void head(int& Y, const char* s) {
    const Theme& t = T();
    fl_font(FL_HELVETICA_BOLD, 11);
    fl_color(t.muted);
    fl_draw(s, x() + 12, Y, w() - 24, 20, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    Y += 22;
  }
  void draw() override {
    const Theme& t = T();
    hits.clear();
    fl_push_clip(x(), y(), w(), h());
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    fl_color(t.border);
    fl_yxline(x(), y(), y() + h());
    int Y = y() + 8;
    head(Y, tx::CAD_S_PLANS);
    for (size_t i = 0; i < plans.size(); i++) {
      bool on = (int)i == cur_plan;
      if (on) { fl_color(t.sel); fl_rectf(x() + 6, Y, w() - 12, 24); }
      icon(I_CAD, x() + 12, Y + 3, 18, on ? t.accent : t.muted);
      fl_font(on ? FL_HELVETICA_BOLD : FL_HELVETICA, 12);
      fl_color(t.ink);
      fl_draw(fit(plans[i], w() - 50).c_str(), x() + 36, Y, w() - 44, 24, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      hits.push_back({x() + 6, Y, w() - 12, 24, 0, (int)i, 0});
      Y += 25;
    }
    if (plans.empty()) {
      fl_font(FL_HELVETICA, 12);
      fl_color(t.muted);
      fl_draw(tx::CAD_S_NOPLANS, x() + 12, Y, w() - 24, 40, FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP | FL_ALIGN_INSIDE);
      Y += 44;
    }
    Y += 8;
    if (pl) {
      head(Y, tx::CAD_S_LAYERS);
      for (size_t i = 0; i < pl->layers.size() && Y < y() + h() - 60; i++) {
        const CadLayer& l = pl->layers[i];
        bool cur = l.name == pl->cur;
        if (cur) { fl_color(t.sel); fl_rectf(x() + 6, Y, w() - 12, 22); }
        // el ojo, el candado y el color
        int ex = x() + 12;
        fl_color(l.on ? t.ink2 : t.border);
        fl_arc(ex, Y + 6, 14, 10, 0, 360);
        if (l.on) fl_pie(ex + 4, Y + 8, 6, 6, 0, 360);
        else fl_line(ex, Y + 16, ex + 14, Y + 4);
        hits.push_back({ex - 2, Y, 18, 22, 1, (int)i, 1});
        int lx = ex + 22;
        fl_color(l.locked ? 0xd9770600 : t.border);
        fl_rect(lx, Y + 10, 10, 8);
        fl_arc(lx + 1, Y + 4, 8, 10, 0, 180);
        hits.push_back({lx - 2, Y, 16, 22, 1, (int)i, 2});
        int cxx = lx + 18;
        unsigned c = aci_rgb(std::abs(l.color));
        fl_color(fl_rgb_color((uchar)(c >> 16), (uchar)(c >> 8), (uchar)c));
        fl_rectf(cxx, Y + 6, 12, 12);
        fl_color(t.border);
        fl_rect(cxx, Y + 6, 12, 12);
        fl_font(cur ? FL_HELVETICA_BOLD : FL_HELVETICA, 12);
        fl_color(l.on ? t.ink : t.muted);
        fl_draw(fit(l.name, w() - (cxx - x()) - 30).c_str(), cxx + 18, Y, w() - (cxx - x()) - 24, 22, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
        hits.push_back({cxx, Y, w() - (cxx - x()) - 6, 22, 1, (int)i, 0});
        Y += 23;
      }
      Y += 8;
    }
    for (auto& [k, v] : info) {
      if (Y > y() + h() - 20) break;
      if (k.empty()) { head(Y, v.c_str()); continue; }
      fl_font(FL_HELVETICA, 12);
      fl_color(t.muted);
      int kw = std::min(w() / 2, 110);
      fl_draw(fit(k, kw - 6).c_str(), x() + 12, Y, kw, 20, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      fl_font(FL_HELVETICA_BOLD, 12);
      fl_color(t.ink);
      fl_draw(fit(v, w() - kw - 24).c_str(), x() + 12 + kw, Y, w() - kw - 24, 20, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      Y += 20;
    }
    fl_pop_clip();
  }
  int handle(int e) override {
    if (e == FL_PUSH) {
      for (auto& h : hits)
        if (Fl::event_x() >= h.x && Fl::event_x() < h.x + h.w && Fl::event_y() >= h.y && Fl::event_y() < h.y + h.h) {
          if (h.kind == 0 && on_plan) on_plan(h.i);
          if (h.kind == 1 && on_layer) on_layer(h.i, h.part);
          return 1;
        }
      return 1;
    }
    return Fl_Widget::handle(e);
  }
};

// ---- la línea de órdenes: Intro la manda, Esc cancela, ↑ y ↓ recorren las de antes
class CadCmd : public Fl_Input {
public:
  std::function<void(const std::string&)> on_enter;
  std::function<void()> on_escape;
  std::vector<std::string> hist;
  int hpos = -1;
  CadCmd(int x, int y, int w, int h) : Fl_Input(x, y, w, h) {}
  int handle(int e) override {
    if (e == FL_KEYBOARD) {
      int k = Fl::event_key();
      if (k == FL_Enter || k == FL_KP_Enter || (k == ' ' && std::string(value()).find_first_not_of(' ') != std::string::npos && !std::strchr(value(), ' ') && !std::strchr(value(), ','))) {
        std::string v = value();
        // el espacio también manda la orden (como en los programas de CAD), salvo en un texto
        if (!v.empty() && (hist.empty() || hist.back() != v)) hist.push_back(v);
        hpos = -1;
        value("");
        if (on_enter) on_enter(v);
        return 1;
      }
      if (k == FL_Escape) { value(""); if (on_escape) on_escape(); return 1; }
      if ((k == FL_Up || k == FL_Down) && !hist.empty()) {
        if (hpos < 0) hpos = (int)hist.size();
        hpos = std::max(0, std::min((int)hist.size(), hpos + (k == FL_Up ? -1 : 1)));
        value(hpos < (int)hist.size() ? hist[(size_t)hpos].c_str() : "");
        insert_position(size());
        return 1;
      }
    }
    return Fl_Input::handle(e);
  }
};

// ---- debajo del plano: lo que pide la orden, la línea donde se escribe (va encima) y
// los botones de orto, forzado y rejilla con las coordenadas del ratón
class CadBar : public Fl_Widget {
public:
  CadView* v = nullptr;
  std::string coords;
  int in_x = 0, in_w = 0;
  struct Hit {
    int x, w, which;
  };
  std::vector<Hit> hits;
  std::function<void()> on_toggle;
  CadBar(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  // Dónde va la línea de órdenes (entre lo que pide y los botones).
  void place_input() {
    fl_font(FL_HELVETICA_BOLD, 12);
    int pw = v ? std::min(w() * 45 / 100, (int)fl_width(v->prompt.c_str()) + 26) : 120;
    in_x = x() + 10 + pw;
    in_w = std::max(80, w() - pw - 10 - 340);
  }
  void draw() override {
    const Theme& t = T();
    place_input();
    hits.clear();
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    fl_color(t.border);
    fl_xyline(x(), y(), x() + w());
    if (v) {
      fl_font(FL_HELVETICA_BOLD, 12);
      fl_color(t.accent);
      fl_draw(pb::fit(v->prompt, in_x - x() - 20).c_str(), x() + 12, y(), in_x - x() - 16, h(), FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    }
    // el marco de la línea de órdenes (la entrada va dentro)
    fl_color(t.input);
    fl_rounded_rectf(in_x, y() + 5, in_w, h() - 10, 4);
    fl_color(t.border);
    fl_rounded_rect(in_x, y() + 5, in_w, h() - 10, 4);
    int bx = in_x + in_w + 10;
    fl_font(FL_HELVETICA, 11);
    fl_color(t.muted);
    fl_draw(coords.c_str(), bx, y(), 130, h(), FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    bx += 134;
    const char* names[3] = {tx::CAD_ORTHO, tx::CAD_SNAP, tx::CAD_GRID};
    bool on[3] = {v && v->ortho, v && v->osnap, v && v->grid};
    for (int i = 0; i < 3; i++) {
      fl_font(FL_HELVETICA_BOLD, 11);
      int bw = (int)fl_width(names[i]) + 16;
      fl_color(on[i] ? mix(t.card, t.accent, 0.18f) : t.card);
      fl_rounded_rectf(bx, y() + 6, bw, h() - 12, 4);
      fl_color(on[i] ? t.accent : t.border);
      fl_rounded_rect(bx, y() + 6, bw, h() - 12, 4);
      fl_color(on[i] ? t.accent : t.muted);
      fl_draw(names[i], bx, y(), bw, h(), FL_ALIGN_CENTER);
      hits.push_back({bx, bw, i});
      bx += bw + 4;
    }
  }
  int handle(int e) override {
    if (e == FL_PUSH && v) {
      for (auto& h : hits)
        if (Fl::event_x() >= h.x && Fl::event_x() < h.x + h.w) {
          if (h.which == 0) v->ortho = !v->ortho;
          else if (h.which == 1) v->osnap = !v->osnap;
          else v->grid = !v->grid;
          v->redraw();
          redraw();
          if (on_toggle) on_toggle();
          return 1;
        }
      return 1;
    }
    return Fl_Widget::handle(e);
  }
};

}  // namespace pb
''';
