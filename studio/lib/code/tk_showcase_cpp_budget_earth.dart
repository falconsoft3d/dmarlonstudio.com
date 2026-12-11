part of 'tk_examples.dart';

// El movimiento de tierras del plano (Presupuestos de obra, C++), como el de ERPSqlite
// (lib/cad/earthwork.dart): puntos del terreno con su cota, la rasante y el esponjamiento, la
// triangulación de Delaunay y el desmonte y el terraplén. Mejoras: plataformas a su cota con sus
// taludes hasta el terreno, volúmenes por plataforma o por zona (que miden las partidas), mapa de
// desmonte y terraplén por profundidades, curvas de nivel, el terreno en 3D y perfiles del terreno.
// _budgetEarthModel va dentro del modelo del plano (antes de la escena 3D) y _budgetEarthDraw,
// tras el cálculo de estructuras (usa sus StPrim).

const _budgetEarthModel = r'''
// ---- movimiento de tierras: el terreno, el proyecto y los volúmenes
// Una plataforma: una polilínea cerrada en una capa que empieza por «PLAT» (PLATAFORMAS, Platform 2…),
// a la cota de su elevación; sus taludes bajan (terraplén) o suben (desmonte) hasta el terreno.
inline bool ew_is_pad(const CadEnt& x) {
  return x.type == CE_PLINE && x.closed && x.p.size() >= 3 && fold(x.layer).rfind("plat", 0) == 0;
}
inline bool ew_inside(const std::vector<CPt>& poly, CPt q) {
  bool in = false;
  for (size_t i = 0, j = poly.size() - 1; i < poly.size(); j = i++) {
    const CPt &a = poly[i], &b = poly[j];
    if ((a.y > q.y) != (b.y > q.y) && q.x < (b.x - a.x) * (q.y - a.y) / (b.y - a.y) + a.x) in = !in;
  }
  return in;
}
inline double ew_poly_dist(const std::vector<CPt>& poly, CPt q) {
  double d = 1e300;
  for (size_t i = 0; i < poly.size(); i++) d = std::min(d, seg_dist(q, poly[i], poly[(i + 1) % poly.size()]));
  return d;
}
// La triangulación de Delaunay (Bowyer-Watson, como ERPSqlite) de los puntos: los índices de cada
// triángulo. Los puntos van de izquierda a derecha: un triángulo cuyo círculo ya quedó atrás no se
// vuelve a mirar (así va rápido con miles de puntos). Luego se quitan los triángulos largos del borde
// (los que cierran la envolvente convexa por donde no hay puntos).
inline std::vector<std::array<int, 3>> ew_delaunay(const std::vector<CPt>& pts0) {
  std::vector<std::array<int, 3>> out;
  int n = (int)pts0.size();
  if (n < 3) return out;
  CBox bb;
  for (auto& p : pts0) bb.add(p);
  double mx = (bb.x0 + bb.x1) / 2, my = (bb.y0 + bb.y1) / 2;   // cerca del origen: coordenadas UTM sin perder precisión
  std::vector<CPt> all;
  all.reserve((size_t)n + 3);
  for (auto& p : pts0) all.push_back({p.x - mx, p.y - my});
  double span = std::max(bb.x1 - bb.x0, bb.y1 - bb.y0) * 20 + 1;
  all.push_back({-span, -span});
  all.push_back({span, -span});
  all.push_back({0, span});
  struct T { int a, b, c; double ox, oy, r2; };
  auto make = [&](int a, int b, int c) {
    T t{a, b, c, 0, 0, -1};
    CPt A = all[(size_t)a], B = all[(size_t)b] - A, C = all[(size_t)c] - A;
    double d = 2 * (B.x * C.y - B.y * C.x);
    if (std::fabs(d) < 1e-18) return t;   // sin área: no estorba
    double b2 = B.x * B.x + B.y * B.y, c2 = C.x * C.x + C.y * C.y;
    double ux = (C.y * b2 - B.y * c2) / d, uy = (B.x * c2 - C.x * b2) / d;
    t.ox = A.x + ux;
    t.oy = A.y + uy;
    t.r2 = ux * ux + uy * uy;
    return t;
  };
  std::vector<int> order((size_t)n);
  for (int i = 0; i < n; i++) order[(size_t)i] = i;
  std::sort(order.begin(), order.end(), [&](int a, int b) { return all[(size_t)a].x < all[(size_t)b].x; });
  std::vector<T> open{make(n, n + 1, n + 2)}, done;
  std::vector<std::pair<int, int>> edges;
  for (int i : order) {
    CPt p = all[(size_t)i];
    edges.clear();
    for (size_t k = 0; k < open.size();) {
      const T& t = open[k];
      double dx = p.x - t.ox, dy = p.y - t.oy;
      if (t.r2 >= 0 && dx > 0 && dx * dx > t.r2) { done.push_back(t); open[k] = open.back(); open.pop_back(); continue; }
      if (t.r2 >= 0 && dx * dx + dy * dy < t.r2 * (1 - 1e-12)) {
        for (auto e : {std::make_pair(t.a, t.b), std::make_pair(t.b, t.c), std::make_pair(t.c, t.a)})
          edges.push_back(e.first < e.second ? e : std::make_pair(e.second, e.first));
        open[k] = open.back();
        open.pop_back();
        continue;
      }
      k++;
    }
    std::sort(edges.begin(), edges.end());
    for (size_t k = 0; k < edges.size();) {   // el borde del hueco: las aristas de un solo triángulo
      size_t m = k + 1;
      while (m < edges.size() && edges[m] == edges[k]) m++;
      if (m - k == 1) open.push_back(make(edges[k].first, edges[k].second, i));
      k = m;
    }
  }
  for (auto* v : {&open, &done})
    for (auto& t : *v)
      if (t.a < n && t.b < n && t.c < n) out.push_back({t.a, t.b, t.c});
  // los triángulos del borde con una arista exterior muy larga (más de 5 veces la mediana), fuera
  std::vector<double> lens;
  auto L = [&](int a, int b) { return cdist(pts0[(size_t)a], pts0[(size_t)b]); };
  for (auto& t : out) lens.push_back(std::max({L(t[0], t[1]), L(t[1], t[2]), L(t[2], t[0])}));
  if (lens.size() < 8) return out;
  std::vector<double> sorted = lens;
  std::nth_element(sorted.begin(), sorted.begin() + (long)sorted.size() / 2, sorted.end());
  double lim = sorted[sorted.size() / 2] * 5;
  for (int pass = 0; pass < 200; pass++) {
    std::map<std::pair<int, int>, int> use;
    for (auto& t : out)
      for (int k = 0; k < 3; k++) {
        int a = t[(size_t)k], b = t[(size_t)(k + 1) % 3];
        use[{std::min(a, b), std::max(a, b)}]++;
      }
    size_t before = out.size();
    out.erase(std::remove_if(out.begin(), out.end(), [&](const std::array<int, 3>& t) {
                for (int k = 0; k < 3; k++) {
                  int a = t[(size_t)k], b = t[(size_t)(k + 1) % 3];
                  if (use[{std::min(a, b), std::max(a, b)}] == 1 && L(a, b) > lim) return true;
                }
                return false;
              }),
              out.end());
    if (out.size() == before) break;
  }
  return out;
}
// El terreno triangulado: la cota del terreno y la del proyecto en cualquier punto (interpoladas).
struct EarthTin {
  std::vector<CPt> p;
  std::vector<double> z, zd;
  std::vector<std::array<int, 3>> t;
  CBox box;
  int nx = 0, ny = 0;
  double cw = 1, ch = 1;
  std::vector<std::vector<int>> bk;   // los triángulos de cada casilla (para encontrarlos rápido)
  void index() {
    box = CBox();
    for (auto& q : p) box.add(q);
    if (!box.ok() || t.empty()) return;
    int m = std::max(1, (int)std::sqrt((double)t.size() / 2));
    double w = std::max(1e-9, box.x1 - box.x0), h = std::max(1e-9, box.y1 - box.y0);
    nx = std::max(1, (int)std::lround(m * std::sqrt(w / h)));
    ny = std::max(1, (int)std::lround(m * std::sqrt(h / w)));
    cw = w / nx;
    ch = h / ny;
    bk.assign((size_t)nx * ny, {});
    for (size_t k = 0; k < t.size(); k++) {
      CBox b;
      for (int v : t[k]) b.add(p[(size_t)v]);
      int i0 = std::max(0, (int)((b.x0 - box.x0) / cw)), i1 = std::min(nx - 1, (int)((b.x1 - box.x0) / cw));
      int j0 = std::max(0, (int)((b.y0 - box.y0) / ch)), j1 = std::min(ny - 1, (int)((b.y1 - box.y0) / ch));
      for (int j = j0; j <= j1; j++)
        for (int i = i0; i <= i1; i++) bk[(size_t)j * nx + i].push_back((int)k);
    }
  }
  bool at(CPt q, double& Z, double& ZD) const {
    if (bk.empty() || q.x < box.x0 || q.x > box.x1 || q.y < box.y0 || q.y > box.y1) return false;
    int i = std::min(nx - 1, (int)((q.x - box.x0) / cw)), j = std::min(ny - 1, (int)((q.y - box.y0) / ch));
    for (int k : bk[(size_t)j * nx + i]) {
      const auto& tr = t[(size_t)k];
      CPt a = p[(size_t)tr[0]], b = p[(size_t)tr[1]], c = p[(size_t)tr[2]];
      double d = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
      if (std::fabs(d) < 1e-18) continue;
      double l1 = ((b.y - c.y) * (q.x - c.x) + (c.x - b.x) * (q.y - c.y)) / d;
      double l2 = ((c.y - a.y) * (q.x - c.x) + (a.x - c.x) * (q.y - c.y)) / d;
      double l3 = 1 - l1 - l2;
      const double e = -1e-9;
      if (l1 < e || l2 < e || l3 < e) continue;
      Z = l1 * z[(size_t)tr[0]] + l2 * z[(size_t)tr[1]] + l3 * z[(size_t)tr[2]];
      ZD = l1 * zd[(size_t)tr[0]] + l2 * zd[(size_t)tr[1]] + l3 * zd[(size_t)tr[2]];
      return true;
    }
    return false;
  }
};
// El desmonte y el terraplén de un triángulo con las diferencias proyecto − terreno de sus vértices
// (de ERPSqlite: se corta por la línea de diferencia cero). Áreas en m², volúmenes en m³.
inline void ew_tri(double area, double d0, double d1, double d2, double& cut, double& fill, double& ca, double& fa) {
  double d[3] = {d0, d1, d2};
  double total = area * (d0 + d1 + d2) / 3;
  int pos = 0, neg = 0;
  for (double v : d) { if (v > 0) pos++; else if (v < 0) neg++; }
  if (neg == 0) { fill += total; if (pos) fa += area; return; }
  if (pos == 0) { cut -= total; ca += area; return; }
  int lone = 0;   // el vértice de signo distinto y el triangulito que corta la línea de diferencia cero
  for (int k = 0; k < 3; k++)
    if (pos == 1 ? d[k] > 0 : d[k] < 0) lone = k;
  double di = d[lone], dj = d[(lone + 1) % 3], dk = d[(lone + 2) % 3];
  double tj = di / (di - dj), tk = di / (di - dk);
  double sa = area * tj * tk, sv = sa * di / 3, rest = total - sv;
  if (di > 0) { fill += sv; fa += sa; cut -= rest; ca += area - sa; }
  else { cut -= sv; ca += sa; fill += rest; fa += area - sa; }
}
struct EwPad {
  int id = 0;
  std::string name;
  std::vector<CPt> p;
  double lvl = 0;   // m
  CBox box;
  double cut = 0, fill = 0, ca = 0, fa = 0;   // lo suyo (con sus taludes)
};
// ---- carreteras: la rasante, los perfiles transversales y sus volúmenes
// La cota de la rasante en el PK [pk] (m): rectas entre los vértices y, en cada vértice con acuerdo de
// longitud L, la parábola que va de L/2 antes a L/2 después (tangente a las dos rectas).
inline double ew_grade(const EwRoad& r, double pk) {
  const auto& v = r.v;
  if (v.empty()) return std::numeric_limits<double>::quiet_NaN();
  if (v.size() == 1) return v[0][1];
  auto g = [&](size_t i) { return (v[i + 1][1] - v[i][1]) / std::max(1e-9, v[i + 1][0] - v[i][0]); };
  for (size_t k = 1; k + 1 < v.size(); k++) {
    double L = v[k][2];
    if (L <= 0 || pk < v[k][0] - L / 2 || pk > v[k][0] + L / 2) continue;
    double g1 = g(k - 1), g2 = g(k), x = pk - (v[k][0] - L / 2);
    return v[k][1] - g1 * L / 2 + g1 * x + (g2 - g1) / (2 * L) * x * x;
  }
  size_t i = 0;
  while (i + 2 < v.size() && pk > v[i + 1][0]) i++;
  return v[i][1] + g(i) * (pk - v[i][0]);
}
// Un perfil transversal: en el eje, la cota del terreno y la de la rasante; a cada lado, dónde corta
// el talud al terreno (desde el eje, m) y si es desmonte (-1) o terraplén (1); sus áreas y anchos.
struct EwSt {
  double s = 0;                // del origen del eje (m)
  CPt p, n;                    // el punto del eje y la normal a la izquierda (unitaria)
  double zg = 0, zr = 0;       // terreno y rasante en el eje (m)
  double ol = 0, orr = 0;      // el pie o la cabeza del talud, a la izquierda y a la derecha (m)
  int sl = 0, sr = 0;          // -1 desmonte, 1 terraplén
  double ca = 0, fa = 0;       // áreas de desmonte y de terraplén (m²)
  double wc = 0, wf = 0;       // anchos ocupados en desmonte y en terraplén (m)
  double vc = 0, vf = 0, mass = 0;   // volúmenes desde el origen y la ordenada de la curva de masas (m³)
  bool ok = false;
};
struct EwRoadCalc {
  int axis = 0;
  std::string name;
  double len = 0, s0 = 0, w = 7, cf = 2;   // longitud (m), PK del origen (m), ancho (m) y bombeo (%)
  std::vector<CPt> path;
  std::vector<double> cum;                 // la distancia de cada vértice al origen (m)
  std::vector<EwSt> st;
  double cut = 0, fill = 0, ca = 0, fa = 0;
  // El punto del eje a [s] m del origen y la normal a la izquierda.
  bool at(double s, double u, CPt& p, CPt& n) const {
    if (path.size() < 2) return false;
    s = std::max(0.0, std::min(len, s));
    size_t k = (size_t)(std::upper_bound(cum.begin(), cum.end(), s) - cum.begin());
    k = std::max<size_t>(1, std::min(path.size() - 1, k));
    CPt a = path[k - 1], b = path[k], d = b - a;
    double l = std::hypot(d.x, d.y);
    if (l < 1e-12) return false;
    double t = (s - cum[k - 1]) / std::max(1e-12, cum[k] - cum[k - 1]);
    p = a + d * t;
    n = CPt{-d.y / l, d.x / l};
    (void)u;
    return true;
  }
};
// El cálculo: la malla de nudos con la cota del terreno y la del proyecto (NaN fuera del terreno).
struct EarthCalc {
  std::vector<EwRoadCalc> roads;
  bool ok = false;
  double u = 1, tc = 1, tf = 1.5, sw = 1;
  EarthTin tin;
  std::vector<EwPad> pads;
  double reach = 0;    // hasta dónde llega un talud (unidades del plano)
  int nx = 0, ny = 0;
  double x0 = 0, y0 = 0, cs = 1;
  std::vector<double> z, d;
  std::vector<int> own;
  double cut = 0, fill = 0, ca = 0, fa = 0, zmin = 0, zmax = 0;
  size_t at(int i, int j) const { return (size_t)j * (nx + 1) + i; }
  CPt node(int i, int j) const { return {x0 + i * cs, y0 + j * cs}; }
  double haul() const { return std::max(0.0, cut - fill) * sw; }
  double borrow() const { return std::max(0.0, fill - cut); }
  // La cota del terreno (Z) y la del proyecto (D) en q, y la plataforma que manda en él.
  bool eval(CPt q, double& Z, double& D, int& o) const {
    double base;
    o = -1;
    if (!tin.at(q, Z, base)) return false;
    D = base;
    for (size_t k = 0; k < pads.size(); k++)
      if (q.x >= pads[k].box.x0 && q.x <= pads[k].box.x1 && q.y >= pads[k].box.y0 && q.y <= pads[k].box.y1 && ew_inside(pads[k].p, q)) { D = pads[k].lvl; o = (int)k; }
    if (o >= 0) return true;
    double best = 1e300;
    for (size_t k = 0; k < pads.size(); k++) {
      const CBox& b = pads[k].box;
      if (q.x < b.x0 - reach || q.x > b.x1 + reach || q.y < b.y0 - reach || q.y > b.y1 + reach) continue;
      double dist = ew_poly_dist(pads[k].p, q) * u;
      double lo = pads[k].lvl - dist / tf, hi = pads[k].lvl + dist / tc;
      double c = std::max(lo, std::min(hi, base));
      if (c != base && dist < best) { best = dist; D = c; o = (int)k; }
    }
    return true;
  }
};
// La cota del proyecto de la carretera a [o] m del eje (a la izquierda, positivo) en el perfil [t]; NaN
// fuera de los taludes (allí manda el terreno).
inline double ew_road_z(const EarthCalc& C, const EwRoadCalc& R, const EwSt& t, double o) {
  double a = std::fabs(o), b = R.w / 2, ze = t.zr - R.cf / 100 * b;
  if (a <= b) return t.zr - R.cf / 100 * a;
  int side = o >= 0 ? t.sl : t.sr;
  double c = o >= 0 ? t.ol : t.orr;
  if (a > c + 1e-9) return std::numeric_limits<double>::quiet_NaN();
  return side < 0 ? ze + (a - b) / C.tc : ze - (a - b) / C.tf;
}
// El perfil transversal en [s] m del origen: los taludes hasta el terreno, cada 0,5 m, y las áreas.
inline EwSt ew_station(const EarthCalc& C, const EwRoadCalc& R, const EwRoad& r, double s) {
  EwSt t;
  t.s = s;
  if (!R.at(s, C.u, t.p, t.n)) return t;
  double zb;
  if (!C.tin.at(t.p, t.zg, zb)) return t;
  t.zr = ew_grade(r, R.s0 + s);
  if (std::isnan(t.zr)) return t;
  double b = R.w / 2, ze = t.zr - R.cf / 100 * b, u = C.u;
  double rmax = std::min(600.0, b + (std::max(C.zmax, t.zr) - std::min(C.zmin, t.zr) + 2) * std::max(C.tc, C.tf) + 2);
  auto ground = [&](double o, double& z) { double zz; return C.tin.at(t.p + t.n * (o / u), z, zz); };
  for (int side = 0; side < 2; side++) {
    double sg = side == 0 ? 1 : -1, g;
    if (!ground(sg * b, g)) return t;
    int st = g >= ze ? -1 : 1;
    double c = b, prev = g - ze;   // ground − slope
    for (double a = b + 0.5; a <= rmax + 1e-9; a += 0.5) {
      double ga;
      if (!ground(sg * a, ga)) { c = a - 0.5; break; }
      double sl = st < 0 ? ze + (a - b) / C.tc : ze - (a - b) / C.tf, f = ga - sl;
      if ((st < 0 && f <= 0) || (st > 0 && f >= 0)) { c = a - 0.5 + (std::fabs(prev - f) > 1e-12 ? 0.5 * prev / (prev - f) : 0.5); break; }
      prev = f;
      c = a;
    }
    if (side == 0) { t.ol = c; t.sl = st; }
    else { t.orr = c; t.sr = st; }
  }
  // las áreas: la diferencia proyecto − terreno, cada 0,25 m, cortada en el cero
  double prev_d = 0;
  bool have = false;
  const double da = 0.25;
  for (double o = -t.orr; o <= t.ol + 1e-9; o += da) {
    double oo = std::min(o, t.ol), g;
    if (!ground(oo, g)) { have = false; continue; }
    double dz = ew_road_z(C, R, t, oo);
    double d = std::isnan(dz) ? 0 : dz - g;
    if (have) {
      if ((prev_d >= 0) == (d >= 0)) {
        double a = std::fabs(prev_d + d) / 2 * da;
        if (prev_d + d >= 0) { t.fa += a; if (prev_d > 0 || d > 0) t.wf += da; }
        else { t.ca += a; t.wc += da; }
      } else {
        double k = prev_d / (prev_d - d);
        (prev_d >= 0 ? t.fa : t.ca) += std::fabs(prev_d) / 2 * da * k;
        (d >= 0 ? t.fa : t.ca) += std::fabs(d) / 2 * da * (1 - k);
        (prev_d >= 0 ? t.wf : t.wc) += da * k;
        (d >= 0 ? t.wf : t.wc) += da * (1 - k);
      }
    }
    prev_d = d;
    have = true;
  }
  t.ok = true;
  return t;
}
inline const EwRoadCalc* ew_road(const EarthCalc& C, int axis) {
  for (auto& R : C.roads)
    if (R.axis == axis) return &R;
  return nullptr;
}
// La huella del modelo (para no calcularlo otra vez si no cambió).
inline uint64_t ew_hash(const CadPlan& pl) {
  uint64_t h = 1469598103934665603ull;
  auto mix = [&](const void* p, size_t n) {
    const unsigned char* c = (const unsigned char*)p;
    for (size_t i = 0; i < n; i++) { h ^= c[i]; h *= 1099511628211ull; }
  };
  auto D = [&](double v) { mix(&v, sizeof v); };
  const CadEarth& e = pl.ea;
  D(pl.unit_m()); D(e.lvl); D(e.sw); D(e.tc); D(e.tf);
  for (auto& q : e.pts) { D(q.x); D(q.y); D(q.z); D(q.zd); }
  for (auto& r : e.roads) {
    D(r.axis); D(r.w); D(r.cf); D(r.step); D(r.s0);
    for (auto& v : r.v) { D(v[0]); D(v[1]); D(v[2]); }
    if (const CadEnt* x = pl.find(r.axis)) {
      D(x->type); D(x->r); D(x->a0); D(x->a1); D(x->closed ? 1.0 : 0.0);
      for (auto& q : x->p) { D(q.x); D(q.y); }
    }
  }
  for (auto& x : pl.e)
    if (ew_is_pad(x)) {
      D(x.id); D(x.elev);
      mix(x.layer.data(), x.layer.size());
      for (auto& q : x.p) { D(q.x); D(q.y); }
    }
  return h;
}
inline std::shared_ptr<const EarthCalc> earth_calc(const CadPlan& pl) {
  static std::vector<std::pair<uint64_t, std::shared_ptr<const EarthCalc>>> cache;
  if (pl.ea.pts.size() < 3) return nullptr;
  uint64_t h = ew_hash(pl);
  for (auto& c : cache)
    if (c.first == h) return c.second;
  auto r = std::make_shared<EarthCalc>();
  EarthCalc& C = *r;
  const CadEarth& e = pl.ea;
  C.u = pl.unit_m();
  C.tc = e.tc > 0 ? e.tc : 1;
  C.tf = e.tf > 0 ? e.tf : 1.5;
  C.sw = e.sw > 0 ? e.sw : 1;
  std::vector<CPt> pts;
  for (auto& q : e.pts) {
    pts.push_back({q.x, q.y});
    C.tin.p.push_back({q.x, q.y});
    C.tin.z.push_back(q.z);
    C.tin.zd.push_back(q.has_zd() ? q.zd : e.has_lvl() ? e.lvl : q.z);
  }
  C.tin.t = ew_delaunay(pts);
  C.tin.index();
  if (C.tin.t.empty()) return nullptr;
  double zlo = 1e300, zhi = -1e300;
  for (double v : C.tin.z) { zlo = std::min(zlo, v); zhi = std::max(zhi, v); }
  for (auto& x : pl.e)
    if (ew_is_pad(x)) {
      EwPad p;
      p.id = x.id;
      p.name = !x.bim.empty() ? x.bim : x.layer;
      p.p = x.p;
      p.lvl = x.elev * C.u;
      for (auto& q : x.p) p.box.add(q);
      zlo = std::min(zlo, p.lvl);
      zhi = std::max(zhi, p.lvl);
      C.pads.push_back(p);
    }
  C.reach = (zhi - zlo) * std::max(C.tc, C.tf) / C.u + 1e-9;
  // la malla: unas 120.000 celdas sobre el terreno
  const CBox& b = C.tin.box;
  double W = std::max(1e-9, b.x1 - b.x0), H = std::max(1e-9, b.y1 - b.y0);
  C.cs = std::max(std::sqrt(W * H / 120000), std::max(W, H) / 1500);
  C.nx = std::max(1, (int)std::ceil(W / C.cs - 1e-9));
  C.ny = std::max(1, (int)std::ceil(H / C.cs - 1e-9));
  C.x0 = b.x0;
  C.y0 = b.y0;
  size_t nn = (size_t)(C.nx + 1) * (C.ny + 1);
  const double NaN = std::numeric_limits<double>::quiet_NaN();
  C.z.assign(nn, NaN);
  C.d.assign(nn, NaN);
  C.own.assign(nn, -1);
  C.zmin = 1e300;
  C.zmax = -1e300;
  for (int j = 0; j <= C.ny; j++)
    for (int i = 0; i <= C.nx; i++) {
      size_t k = C.at(i, j);
      double Z, Dd;
      int o;
      if (!C.eval(C.node(i, j), Z, Dd, o)) continue;
      C.z[k] = Z;
      C.d[k] = Dd;
      C.own[k] = o;
      C.zmin = std::min({C.zmin, Z, Dd});
      C.zmax = std::max({C.zmax, Z, Dd});
    }
  double a2 = C.cs * C.cs * C.u * C.u / 2;   // el área de medio cuadro (m²)
  for (int j = 0; j < C.ny; j++)
    for (int i = 0; i < C.nx; i++) {
      size_t q[4] = {C.at(i, j), C.at(i + 1, j), C.at(i + 1, j + 1), C.at(i, j + 1)};
      for (int t = 0; t < 2; t++) {
        size_t a = q[0], bb = q[t + 1], c = q[t + 2];
        if (std::isnan(C.z[a]) || std::isnan(C.z[bb]) || std::isnan(C.z[c])) continue;
        double cut = 0, fill = 0, ca = 0, fa = 0;
        ew_tri(a2, C.d[a] - C.z[a], C.d[bb] - C.z[bb], C.d[c] - C.z[c], cut, fill, ca, fa);
        C.cut += cut; C.fill += fill; C.ca += ca; C.fa += fa;
        int o = C.own[a] == C.own[bb] || C.own[a] == C.own[c] ? C.own[a] : C.own[bb] == C.own[c] ? C.own[bb] : std::max({C.own[a], C.own[bb], C.own[c]});
        if (o >= 0) { EwPad& p = C.pads[(size_t)o]; p.cut += cut; p.fill += fill; p.ca += ca; p.fa += fa; }
      }
    }
  // las carreteras: un perfil transversal cada «step» m (y en el final); volúmenes por áreas medias
  for (auto& r : e.roads) {
    const CadEnt* x = pl.find(r.axis);
    if (!x || r.v.empty() || !(x->type == CE_LINE || x->type == CE_PLINE || x->type == CE_ARC)) continue;
    EwRoadCalc R;
    R.axis = r.axis;
    R.name = r.name;
    R.s0 = r.s0;
    R.w = r.w > 0 ? r.w : 7;
    R.cf = r.cf;
    bool loop = false;
    R.path = cad_path(*x, loop, 720);
    if (loop && !R.path.empty()) R.path.push_back(R.path[0]);
    if (R.path.size() < 2) continue;
    R.cum.push_back(0);
    for (size_t k = 1; k < R.path.size(); k++) R.cum.push_back(R.cum.back() + cdist(R.path[k - 1], R.path[k]) * C.u);
    R.len = R.cum.back();
    double stp = r.step > 0 ? r.step : 20;
    int n = std::max(1, (int)std::ceil(R.len / stp - 1e-9));
    for (int k = 0; k <= n; k++) R.st.push_back(ew_station(C, R, r, std::min(R.len, k * stp)));
    for (size_t k = 0; k < R.st.size(); k++) {
      EwSt& t = R.st[k];
      if (k > 0) {
        const EwSt& a = R.st[k - 1];
        double ds = t.s - a.s;
        t.vc = a.vc;
        t.vf = a.vf;
        if (a.ok && t.ok) {
          t.vc += (a.ca + t.ca) / 2 * ds;
          t.vf += (a.fa + t.fa) / 2 * ds;
          R.ca += (a.wc + t.wc) / 2 * ds;
          R.fa += (a.wf + t.wf) / 2 * ds;
        }
      }
      t.mass = t.vc - t.vf;
      if (t.ok) { C.zmin = std::min(C.zmin, t.zr); C.zmax = std::max(C.zmax, t.zr); }
    }
    R.cut = R.st.back().vc;
    R.fill = R.st.back().vf;
    C.cut += R.cut; C.fill += R.fill; C.ca += R.ca; C.fa += R.fa;
    C.roads.push_back(std::move(R));
  }
  C.ok = true;
  cache.insert(cache.begin(), {h, r});
  if (cache.size() > 6) cache.pop_back();
  return r;
}
// Lo que mide el movimiento de tierras para una partida: 0 desmonte, 1 terraplén, 2 transporte (lo que
// sobra, esponjado), 3 préstamo (lo que falta) y 4 superficie afectada (m²). [ids]: las plataformas (con
// sus taludes) o las zonas (polilíneas cerradas) que se miden; sin ninguna, todo el terreno.
inline double earth_measure(const CadPlan& pl, const std::vector<int>& ids, int what) {
  auto C = earth_calc(pl);
  if (!C) return 0;
  double cut = 0, fill = 0, ca = 0, fa = 0;
  if (ids.empty()) { cut = C->cut; fill = C->fill; ca = C->ca; fa = C->fa; }
  else {
    std::set<int> pads;
    std::vector<std::vector<CPt>> zones;
    double rc = 0, rf = 0, rca = 0, rfa = 0;   // las carreteras (por su eje)
    for (int id : ids)
      if (const EwRoadCalc* R = ew_road(*C, id)) { rc += R->cut; rf += R->fill; rca += R->ca; rfa += R->fa; }
    for (int id : ids) {
      if (ew_road(*C, id)) continue;
      bool pad = false;
      for (size_t k = 0; k < C->pads.size(); k++)
        if (C->pads[k].id == id) { pads.insert((int)k); pad = true; }
      if (pad) continue;
      if (const CadEnt* x = pl.find(id)) {
        bool loop = false;
        auto p = cad_path(*x, loop, 72);
        if (loop && p.size() >= 3) zones.push_back(p);
      }
    }
    if (zones.empty())
      for (int k : pads) { cut += C->pads[(size_t)k].cut; fill += C->pads[(size_t)k].fill; ca += C->pads[(size_t)k].ca; fa += C->pads[(size_t)k].fa; }
    else {   // triángulo a triángulo: los de las plataformas y los que caen dentro de una zona
      double a2 = C->cs * C->cs * C->u * C->u / 2;
      for (int j = 0; j < C->ny; j++)
        for (int i = 0; i < C->nx; i++) {
          size_t q[4] = {C->at(i, j), C->at(i + 1, j), C->at(i + 1, j + 1), C->at(i, j + 1)};
          CPt cq[4] = {C->node(i, j), C->node(i + 1, j), C->node(i + 1, j + 1), C->node(i, j + 1)};
          for (int t = 0; t < 2; t++) {
            size_t a = q[0], b = q[t + 1], c = q[t + 2];
            if (std::isnan(C->z[a]) || std::isnan(C->z[b]) || std::isnan(C->z[c])) continue;
            int o = C->own[a] == C->own[b] || C->own[a] == C->own[c] ? C->own[a] : C->own[b] == C->own[c] ? C->own[b] : std::max({C->own[a], C->own[b], C->own[c]});
            bool in = o >= 0 && pads.count(o);
            CPt m = (cq[0] + cq[t + 1] + cq[t + 2]) * (1.0 / 3);
            for (size_t zi = 0; !in && zi < zones.size(); zi++) in = ew_inside(zones[zi], m);
            if (in) ew_tri(a2, C->d[a] - C->z[a], C->d[b] - C->z[b], C->d[c] - C->z[c], cut, fill, ca, fa);
          }
        }
    }
    cut += rc; fill += rf; ca += rca; fa += rfa;
  }
  double v = what == 0 ? cut : what == 1 ? fill : what == 2 ? std::max(0.0, cut - fill) * C->sw : what == 3 ? std::max(0.0, fill - cut) : ca + fa;
  return std::round(v * 10000) / 10000;
}
// Los colores del mapa: desmonte en naranjas y terraplén en verdes, más oscuros cuanto más hondo.
inline int ew_class(double diff) {   // -4…-1 desmonte, 0 nada, 1…4 terraplén
  double a = std::fabs(diff);
  if (a < 0.02) return 0;
  int k = a < 0.5 ? 1 : a < 1.5 ? 2 : a < 3 ? 3 : 4;
  return diff < 0 ? -k : k;
}
inline unsigned ew_class_rgb(int k) {
  static const unsigned cut[4] = {0xFDDCBC, 0xFBB27A, 0xF5893F, 0xD9480F}, fill[4] = {0xD8F0CE, 0xA9DC97, 0x6CC35A, 0x2B8A3E};
  if (k == 0) return 0x9DBF7A;
  return k < 0 ? cut[std::min(4, -k) - 1] : fill[std::min(4, k) - 1];
}
// La equidistancia de las curvas de nivel (unas 40 como mucho).
inline double ew_contour_step(double range, double want = 0) {
  if (want > 0) return want;
  for (double s : {0.1, 0.2, 0.25, 0.5, 1.0, 2.0, 2.5, 5.0, 10.0, 20.0, 25.0, 50.0, 100.0})
    if (range / s <= 40) return s;
  return 200;
}
// Las curvas de nivel de la malla (de sus valores [v]): polilíneas con su cota.
struct EwLine { double z = 0; std::vector<CPt> p; };
inline std::vector<EwLine> ew_contours(const EarthCalc& C, const std::vector<double>& v, double step) {
  std::vector<EwLine> out;
  double lo = 1e300, hi = -1e300;
  for (double x : v)
    if (!std::isnan(x)) { lo = std::min(lo, x); hi = std::max(hi, x); }
  if (lo > hi || step <= 0) return out;
  for (double lev = std::ceil(lo / step) * step; lev <= hi + 1e-9; lev += step) {
    std::vector<std::pair<CPt, CPt>> seg;
    for (int j = 0; j < C.ny; j++)
      for (int i = 0; i < C.nx; i++) {
        size_t q[4] = {C.at(i, j), C.at(i + 1, j), C.at(i + 1, j + 1), C.at(i, j + 1)};
        double f[4];
        bool ok = true;
        for (int k = 0; k < 4; k++) { f[k] = v[q[k]]; if (std::isnan(f[k])) ok = false; else if (std::fabs(f[k] - lev) < 1e-9) f[k] += 1e-7; }
        if (!ok) continue;
        CPt c[4] = {C.node(i, j), C.node(i + 1, j), C.node(i + 1, j + 1), C.node(i, j + 1)};
        std::vector<CPt> cr;
        for (int k = 0; k < 4; k++) {
          double a = f[k] - lev, b = f[(k + 1) % 4] - lev;
          if ((a < 0) != (b < 0)) cr.push_back(c[k] + (c[(k + 1) % 4] - c[k]) * (a / (a - b)));
        }
        if (cr.size() == 2) seg.push_back({cr[0], cr[1]});
        else if (cr.size() == 4) { seg.push_back({cr[0], cr[1]}); seg.push_back({cr[2], cr[3]}); }
      }
    // unir los tramos en polilíneas (por sus extremos, redondeados a la malla)
    auto key = [&](CPt p) { return std::make_pair((long long)std::llround(p.x / C.cs * 64), (long long)std::llround(p.y / C.cs * 64)); };
    std::map<std::pair<long long, long long>, std::vector<size_t>> ends;
    for (size_t s = 0; s < seg.size(); s++) { ends[key(seg[s].first)].push_back(s); ends[key(seg[s].second)].push_back(s); }
    std::vector<char> used(seg.size(), 0);
    for (size_t s = 0; s < seg.size(); s++) {
      if (used[s]) continue;
      used[s] = 1;
      std::deque<CPt> line{seg[s].first, seg[s].second};
      for (int side = 0; side < 2; side++)
        for (;;) {
          CPt tip = side == 0 ? line.back() : line.front();
          size_t nxt = SIZE_MAX;
          for (size_t c : ends[key(tip)])
            if (!used[c]) { nxt = c; break; }
          if (nxt == SIZE_MAX) break;
          used[nxt] = 1;
          CPt o = key(seg[nxt].first) == key(tip) ? seg[nxt].second : seg[nxt].first;
          if (side == 0) line.push_back(o);
          else line.push_front(o);
        }
      out.push_back({lev, std::vector<CPt>(line.begin(), line.end())});
    }
  }
  return out;
}
// Lo que se dibuja del movimiento de tierras (en el plano, en la pantalla y en las láminas): 0 línea,
// 1 relleno, 2 texto (en p[0]; th 0: del tamaño de la pantalla), con su color y su grosor (en puntos).
struct EwPrim {
  int kind = 0;
  std::vector<CPt> p;
  unsigned rgb = 0;
  double lw = 0.25;
  std::string text;
  double th = 0;
  double rot = 0;   // el giro del texto (grados; en las láminas)
};
inline std::string ew_num(double v, int dec = 2) { return number(std::fabs(v) < 0.5 * std::pow(10.0, -dec) ? 0 : v, dec, true); }
inline std::string ew_short(double v) {   // 1,5 o 1.5, y 1 (sin los ceros de sobra)
  std::string t = ew_num(v, 2);
  if (t.size() > 3 && (t[t.size() - 3] == ',' || t[t.size() - 3] == '.')) {
    while (t.back() == '0') t.pop_back();
    if (t.back() == ',' || t.back() == '.') t.pop_back();
  }
  return t;
}
inline std::vector<EwPrim> earth_prims(const CadPlan& pl, int show, double th) {
  std::vector<EwPrim> o;
  auto C = earth_calc(pl);
  const CadEarth& e = pl.ea;
  if (C && (show & 1)) {   // el desmonte y el terraplén: tiras de celdas del mismo color
    for (int j = 0; j < C->ny; j++) {
      int run = 0, i0 = 0;
      auto flush = [&](int i1) {
        if (run == 0) return;
        double xa = C->x0 + i0 * C->cs, xb = C->x0 + i1 * C->cs, ya = C->y0 + j * C->cs, yb = ya + C->cs;
        o.push_back({1, {{xa, ya}, {xb, ya}, {xb, yb}, {xa, yb}}, ew_class_rgb(run), 0});
      };
      for (int i = 0; i <= C->nx; i++) {
        int k = 0;
        if (i < C->nx) {
          double s = 0;
          bool ok = true;
          for (size_t q : {C->at(i, j), C->at(i + 1, j), C->at(i + 1, j + 1), C->at(i, j + 1)}) {
            if (std::isnan(C->z[q])) ok = false;
            else s += C->d[q] - C->z[q];
          }
          k = ok ? ew_class(s / 4) : 0;
        }
        if (k != run) { flush(i); run = k; i0 = i; }
      }
    }
  }
  if (C)   // las carreteras: la plataforma y los taludes por profundidades, sus bordes y los PK
    for (auto& R : C->roads) {
      double b = R.w / 2;
      auto P = [&](const EwSt& t, double o) { return t.p + t.n * (o / C->u); };
      if (show & 1)
        for (size_t k = 1; k < R.st.size(); k++) {
          const EwSt &a = R.st[k - 1], &t = R.st[k];
          if (!a.ok || !t.ok) continue;
          // la plataforma, gris; cada talud, del color de su altura (la del desmonte o la del terraplén)
          auto slope = [&](const EwSt& q, int side) {
            double c = side > 0 ? q.ol : q.orr;
            int st = side > 0 ? q.sl : q.sr;
            return (c - b) / (st < 0 ? C->tc : C->tf) * (st < 0 ? -1 : 1);
          };
          int kl = ew_class((slope(a, 1) + slope(t, 1)) / 2), kr = ew_class((slope(a, -1) + slope(t, -1)) / 2);
          o.push_back({1, {P(a, b), P(a, -b), P(t, -b), P(t, b)}, 0xADB5BD, 0});
          o.push_back({1, {P(a, b), P(a, a.ol), P(t, t.ol), P(t, b)}, kl == 0 ? 0xDEE2E6 : ew_class_rgb(kl), 0});
          o.push_back({1, {P(a, -b), P(a, -a.orr), P(t, -t.orr), P(t, -b)}, kr == 0 ? 0xDEE2E6 : ew_class_rgb(kr), 0});
        }
      for (int which = 0; which < 4; which++) {   // los bordes de la plataforma y las líneas de los taludes
        std::vector<CPt> run;
        auto flush = [&] { if (run.size() >= 2) o.push_back({0, run, which < 2 ? 0x343A40u : 0x8D6E63u, which < 2 ? 0.35 : 0.2}); run.clear(); };
        for (auto& t : R.st) {
          if (!t.ok) { flush(); continue; }
          run.push_back(P(t, which == 0 ? b : which == 1 ? -b : which == 2 ? t.ol : -t.orr));
        }
        flush();
      }
      if (show & 64) {   // los PK: una raya cada 100 m (500 m si es muy larga) y el rótulo cada 5
        double tk = R.len > 20000 ? 500 : 100;
        int first = (int)std::ceil((R.s0 - 1e-9) / tk);
        for (int m = first; m * tk <= R.s0 + R.len + 1e-9; m++) {
          double s = m * tk - R.s0;
          CPt p, n;
          if (!R.at(s, C->u, p, n)) continue;
          bool big = m % 5 == 0;
          double e = b + (big ? 4 : 2);
          o.push_back({0, {p + n * (e / C->u), p - n * (e / C->u)}, 0x212529, big ? 0.35 : 0.2});
          if (!big) continue;
          int km = (int)std::floor(m * tk / 1000 + 1e-9);
          char buf[32];
          std::snprintf(buf, sizeof buf, "%d+%03d", km, (int)std::lround(m * tk - km * 1000.0));
          EwPrim t;
          t.kind = 2;
          t.rgb = 0x212529;
          t.text = buf;
          t.th = th * 0.9;
          double a = deg(std::atan2(n.y, n.x));
          bool flip = a > 90.01 || a < -89.99;
          t.rot = flip ? a + 180 : a;
          double tl = th > 0 ? t.th * 0.62 * (double)t.text.size() : 0;
          t.p = {flip ? p + n * ((e + 1 + tl) / C->u) : p + n * ((e + 1) / C->u)};
          o.push_back(t);
        }
      }
    }
  if (C && (show & 8))   // la triangulación
    for (auto& t : C->tin.t) o.push_back({0, {C->tin.p[(size_t)t[0]], C->tin.p[(size_t)t[1]], C->tin.p[(size_t)t[2]], C->tin.p[(size_t)t[0]]}, 0xADB5BD, 0.15});
  if (C && (show & (2 | 16))) {
    double st = ew_contour_step(C->zmax - C->zmin, e.step);
    for (int which = 0; which < 2; which++) {
      if (!(show & (which == 0 ? 2 : 16))) continue;
      auto lines = ew_contours(*C, which == 0 ? C->z : C->d, st);
      for (auto& L : lines) {
        bool major = std::fabs(std::remainder(L.z, st * 5)) < st * 0.01;
        unsigned c = which == 0 ? (major ? 0x7A5230 : 0xB08A60) : (major ? 0xC92A2A : 0xE88080);
        o.push_back({0, L.p, c, major ? 0.45 : 0.2});
        if (major && L.p.size() > 6) {   // la cota, en el medio de las maestras
          EwPrim t;
          t.kind = 2;
          t.p = {L.p[L.p.size() / 2]};
          t.rgb = c;
          t.text = ew_num(L.z, st < 1 ? 2 : 0);
          t.th = th * 0.8;
          o.push_back(t);
        }
      }
    }
  }
  if (show & 4) {   // los puntos: una cruz (y su nombre y cota)
    double s = th > 0 ? th * 0.45 : 0;
    for (auto& q : e.pts) {
      CPt c{q.x, q.y};
      if (s > 0) {
        o.push_back({0, {c - CPt{s, 0}, c + CPt{s, 0}}, 0x5F3DC4, 0.25});
        o.push_back({0, {c - CPt{0, s}, c + CPt{0, s}}, 0x5F3DC4, 0.25});
      } else o.push_back({0, {c, c}, 0x5F3DC4, 0});   // en pantalla: una cruz de unos píxeles
      if (show & 32) {
        EwPrim t;
        t.kind = 2;
        t.p = {c + CPt{s * 1.2, s * 0.6}};
        t.rgb = 0x5F3DC4;
        t.text = q.n + " " + ew_num(q.z);
        t.th = th * 0.7;
        o.push_back(t);
      }
    }
  }
  return o;
}
// El terreno en 3D: la superficie acabada (el proyecto) en naranja donde se excava, en verde donde se
// rellena y del color del campo donde no se toca. Con unas 90 celdas por lado.
inline void earth_faces3(const CadPlan& pl, Scene3& s) {
  if (pl.ea.pts.size() < 3) return;
  auto C = earth_calc(pl);
  if (!C) return;
  int k = std::max(1, std::max(C->nx, C->ny) / 90);
  // lo que ocupan las carreteras (de pie a pie de talud): el terreno deja ese hueco, que llenan ellas
  std::vector<char> taken;
  if (!C->roads.empty()) {
    taken.assign((size_t)C->nx * C->ny, 0);
    for (auto& R : C->roads)
      for (size_t m = 1; m < R.st.size(); m++) {
        const EwSt &a = R.st[m - 1], &t = R.st[m];
        if (!a.ok || !t.ok) continue;
        std::vector<CPt> poly = {a.p + a.n * (a.ol / C->u), t.p + t.n * (t.ol / C->u), t.p - t.n * (t.orr / C->u), a.p - a.n * (a.orr / C->u)};
        CBox bb;
        for (auto& q : poly) bb.add(q);
        int i0 = std::max(0, (int)((bb.x0 - C->x0) / C->cs)), i1 = std::min(C->nx - 1, (int)((bb.x1 - C->x0) / C->cs));
        int j0 = std::max(0, (int)((bb.y0 - C->y0) / C->cs)), j1 = std::min(C->ny - 1, (int)((bb.y1 - C->y0) / C->cs));
        for (int jj = j0; jj <= j1; jj++)
          for (int ii = i0; ii <= i1; ii++)
            if (ew_inside(poly, {C->x0 + (ii + 0.5) * C->cs, C->y0 + (jj + 0.5) * C->cs})) taken[(size_t)jj * C->nx + ii] = 1;
      }
  }
  for (int j = 0; j < C->ny; j += k)
    for (int i = 0; i < C->nx; i += k) {
      int i1 = std::min(C->nx, i + k), j1 = std::min(C->ny, j + k);
      if (!taken.empty()) {   // un trozo grande de terreno bajo la carretera: se baja a la malla fina
        bool any = false;
        for (int jj = j; jj < j1 && !any; jj++)
          for (int ii = i; ii < i1 && !any; ii++) any = taken[(size_t)jj * C->nx + ii];
        if (any) {
          for (int jj = j; jj < j1; jj++)
            for (int ii = i; ii < i1; ii++) {
              if (taken[(size_t)jj * C->nx + ii]) continue;
              size_t q[4] = {C->at(ii, jj), C->at(ii + 1, jj), C->at(ii + 1, jj + 1), C->at(ii, jj + 1)};
              CPt c[4] = {C->node(ii, jj), C->node(ii + 1, jj), C->node(ii + 1, jj + 1), C->node(ii, jj + 1)};
              bool ok = true;
              for (size_t n : q) ok = ok && !std::isnan(C->z[n]);
              if (!ok) continue;
              V3 v[4];
              for (int m = 0; m < 4; m++) v[m] = {c[m].x, c[m].y, C->d[q[m]] / C->u};
              for (int t = 0; t < 2; t++) {
                Face3 f;
                f.p = {v[0], v[t + 1], v[t + 2]};
                f.n = vunit(vcross(f.p[1] - f.p[0], f.p[2] - f.p[0]));
                if (f.n.z < 0) { std::swap(f.p[1], f.p[2]); f.n = f.n * -1; }
                f.two = true;
                f.edges = 0;
                f.rgb = 0x9DBF7A;
                s.add(std::move(f));
              }
            }
          continue;
        }
      }
      size_t q[4] = {C->at(i, j), C->at(i1, j), C->at(i1, j1), C->at(i, j1)};
      CPt c[4] = {C->node(i, j), C->node(i1, j), C->node(i1, j1), C->node(i, j1)};
      bool ok = true;
      double diff = 0;
      for (size_t n : q) {
        if (std::isnan(C->z[n])) ok = false;
        else diff += C->d[n] - C->z[n];
      }
      if (!ok) continue;
      unsigned rgb = ew_class_rgb(ew_class(diff / 4));
      if (!C->roads.empty()) rgb = 0x9DBF7A;   // con carreteras, el campo; ellas van encima con lo suyo
      V3 v[4];
      for (int m = 0; m < 4; m++) v[m] = {c[m].x, c[m].y, C->d[q[m]] / C->u};
      for (int t = 0; t < 2; t++) {
        Face3 f;
        f.p = {v[0], v[t + 1], v[t + 2]};
        f.n = vunit(vcross(f.p[1] - f.p[0], f.p[2] - f.p[0]));
        if (f.n.z < 0) { std::swap(f.p[1], f.p[2]); f.n = f.n * -1; }
        f.two = true;
        f.edges = 0;
        f.rgb = rgb;
        s.add(std::move(f));
      }
    }
  // las carreteras: la plataforma (gris, con su bombeo) y los taludes, un poco por encima del terreno
  for (auto& R : C->roads) {
    double b = R.w / 2, lift = 0.15;
    auto V = [&](const EwSt& t, double o, double z) { CPt q = t.p + t.n * (o / C->u); return V3{q.x, q.y, (z + lift) / C->u}; };
    auto quad = [&](V3 a, V3 bq, V3 c, V3 d, unsigned rgb) {
      for (int t = 0; t < 2; t++) {
        Face3 f;
        f.p = t == 0 ? std::vector<V3>{a, bq, c} : std::vector<V3>{a, c, d};
        f.n = vunit(vcross(f.p[1] - f.p[0], f.p[2] - f.p[0]));
        if (f.n.z < 0) { std::swap(f.p[1], f.p[2]); f.n = f.n * -1; }
        f.two = true;
        f.edges = 0;
        f.rgb = rgb;
        s.add(std::move(f));
      }
    };
    for (size_t k = 1; k < R.st.size(); k++) {
      const EwSt &a = R.st[k - 1], &t = R.st[k];
      if (!a.ok || !t.ok) continue;
      double ea = a.zr - R.cf / 100 * b, et = t.zr - R.cf / 100 * b;
      quad(V(a, b, ea), V(a, 0, a.zr), V(t, 0, t.zr), V(t, b, et), 0x5C636A);
      quad(V(a, 0, a.zr), V(a, -b, ea), V(t, -b, et), V(t, 0, t.zr), 0x5C636A);
      auto foot = [&](const EwSt& q, int side) {   // la cota del pie o la cabeza del talud
        double c = side > 0 ? q.ol : q.orr, e = q.zr - R.cf / 100 * b;
        int st = side > 0 ? q.sl : q.sr;
        return st < 0 ? e + (c - b) / C->tc : e - (c - b) / C->tf;
      };
      quad(V(a, b, ea), V(a, a.ol, foot(a, 1)), V(t, t.ol, foot(t, 1)), V(t, b, et), ew_class_rgb(t.sl < 0 ? -2 : 2));
      quad(V(a, -b, ea), V(a, -a.orr, foot(a, -1)), V(t, -t.orr, foot(t, -1)), V(t, -b, et), ew_class_rgb(t.sr < 0 ? -2 : 2));
    }
  }
}
// El ejemplo (el de ERPSqlite): una ladera de 40 × 30 m (cada 5 m) con una loma, y la rasante a la
// cota 101,5 (desmonte arriba, terraplén abajo).
inline CadEarth earth_sample(CPt origin, double u) {
  CadEarth e;
  int k = 1;
  for (int j = 0; j <= 6; j++)
    for (int i = 0; i <= 8; i++) {
      double x = i * 5.0, y = j * 5.0;
      double z = 100 + x * 0.06 + 1.6 * std::exp(-((x - 22) * (x - 22) + (y - 16) * (y - 16)) / 90);
      EPt p;
      p.n = "P" + std::to_string(k++);
      p.x = origin.x + x / u;
      p.y = origin.y + y / u;
      p.z = std::round(z * 100) / 100;
      e.pts.push_back(p);
    }
  e.lvl = 101.5;
  e.sw = 1.2;
  return e;
}
// Puntos de un texto: «nombre; x; y; z; z proyecto» o «x y z» (tabulador, punto y coma, coma o
// espacios); se saltan las cabeceras (como la tabla de ERPSqlite).
inline std::vector<EPt> earth_parse_points(const std::string& text, size_t first = 1) {
  std::vector<EPt> out;
  for (auto& raw : split(text, '\n')) {
    std::string l = trim(raw);
    if (l.empty()) continue;
    std::vector<std::string> cells;
    char sep = l.find('\t') != std::string::npos ? '\t' : l.find(';') != std::string::npos ? ';' : 0;
    if (sep) for (auto& c : split(l, sep)) cells.push_back(trim(c));
    else {
      std::string cur;
      for (char ch : l) {
        if (ch == ' ' || ch == ',') { if (!cur.empty()) cells.push_back(cur); cur.clear(); }
        else cur += ch;
      }
      if (!cur.empty()) cells.push_back(cur);
    }
    std::string name;
    std::vector<double> v;
    for (size_t i = 0; i < cells.size(); i++) {
      double x;
      if (user_num(cells[i], x) || num(cells[i], x)) v.push_back(x);
      else if (i == 0) name = cells[i];
      else { v.clear(); break; }
    }
    if (v.size() < 3) continue;
    EPt p;
    p.n = name.empty() ? "P" + std::to_string(first + out.size()) : name;
    p.x = v[0]; p.y = v[1]; p.z = v[2];
    if (v.size() > 3) p.zd = v[3];
    out.push_back(p);
  }
  return out;
}
''';

const _budgetEarthDraw = r'''
namespace pb {
// ---- perfiles del terreno: a lo largo de una polilínea, la cota del terreno y la del proyecto
struct EwSection {
  bool ok = false;
  double len = 0, ca = 0, fa = 0, zmin = 0, zmax = 0;   // longitud (m), áreas de desmonte y terraplén (m²)
  std::vector<double> s, z, d;                          // distancia al origen (m) y cotas (m; NaN fuera)
  double s0 = 0;                                        // lo que se suma a la distancia en los rótulos (PK del origen, o −ancho)
  bool km = false;                                      // los rótulos como PK (1+250)
  std::vector<std::array<double, 3>> pv;                // los vértices de la rasante (distancia, cota, acuerdo), en un longitudinal
};
inline EwSection earth_section(const CadPlan& pl, const std::vector<CPt>& path, double step_m) {
  EwSection S;
  auto C = earth_calc(pl);
  if (!C || path.size() < 2) return S;
  double u = pl.unit_m(), acc = 0;
  if (step_m <= 0) step_m = std::max(0.5, C->cs * u);
  auto sample = [&](CPt q, double at) {
    double Z, D;
    int o;
    const double NaN = std::numeric_limits<double>::quiet_NaN();
    bool in = C->eval(q, Z, D, o);
    S.s.push_back(at);
    S.z.push_back(in ? Z : NaN);
    S.d.push_back(in ? D : NaN);
  };
  for (size_t i = 1; i < path.size(); i++) {
    double l = cdist(path[i - 1], path[i]) * u;
    int n = std::max(1, (int)std::ceil(l / step_m));
    for (int k = i == 1 ? 0 : 1; k <= n; k++) sample(path[i - 1] + (path[i] - path[i - 1]) * ((double)k / n), acc + l * k / n);
    acc += l;
  }
  S.len = acc;
  S.zmin = 1e300;
  S.zmax = -1e300;
  for (size_t k = 0; k < S.s.size(); k++) {
    if (std::isnan(S.z[k])) continue;
    S.zmin = std::min({S.zmin, S.z[k], S.d[k]});
    S.zmax = std::max({S.zmax, S.z[k], S.d[k]});
    if (k == 0 || std::isnan(S.z[k - 1])) continue;
    double a = S.d[k - 1] - S.z[k - 1], b = S.d[k] - S.z[k], ds = S.s[k] - S.s[k - 1];   // trapecios, cortados en el cero
    if ((a >= 0) == (b >= 0)) (a >= 0 ? S.fa : S.ca) += std::fabs(a + b) / 2 * ds;
    else {
      double t = a / (a - b);
      (a >= 0 ? S.fa : S.ca) += std::fabs(a) / 2 * ds * t;
      (b >= 0 ? S.fa : S.ca) += std::fabs(b) / 2 * ds * (1 - t);
    }
  }
  S.ok = S.zmin <= S.zmax;
  return S;
}
// Las áreas de desmonte y terraplén y el alto y bajo de un perfil ya muestreado.
inline void ew_section_close(EwSection& S) {
  S.zmin = 1e300;
  S.zmax = -1e300;
  S.ca = S.fa = 0;
  for (size_t k = 0; k < S.s.size(); k++) {
    if (std::isnan(S.z[k])) continue;
    S.zmin = std::min({S.zmin, S.z[k], S.d[k]});
    S.zmax = std::max({S.zmax, S.z[k], S.d[k]});
    if (k == 0 || std::isnan(S.z[k - 1])) continue;
    double a = S.d[k - 1] - S.z[k - 1], b = S.d[k] - S.z[k], ds = S.s[k] - S.s[k - 1];
    if ((a >= 0) == (b >= 0)) (a >= 0 ? S.fa : S.ca) += std::fabs(a + b) / 2 * ds;
    else {
      double t = a / (a - b);
      (a >= 0 ? S.fa : S.ca) += std::fabs(a) / 2 * ds * t;
      (b >= 0 ? S.fa : S.ca) += std::fabs(b) / 2 * ds * (1 - t);
    }
  }
  S.ok = S.zmin <= S.zmax;
}
inline const EwRoad* ew_road_def(const CadPlan& pl, int axis) {
  for (auto& r : pl.ea.roads)
    if (r.axis == axis) return &r;
  return nullptr;
}
// El perfil transversal de la carretera del eje [axis] en el PK [pk] (m), de −[half] a +[half] m del eje
// (0: hasta los taludes y 5 m más). Mirando hacia donde crecen los PK: la izquierda, a la izquierda.
inline EwSection road_cross(const CadPlan& pl, int axis, double pk, double half) {
  EwSection S;
  auto C = earth_calc(pl);
  const EwRoad* r = ew_road_def(pl, axis);
  if (!C || !r) return S;
  const EwRoadCalc* R = ew_road(*C, axis);
  if (!R) return S;
  EwSt t = ew_station(*C, *R, *r, pk - R->s0);
  if (!t.ok) return S;
  if (half <= 0) half = std::ceil((std::max(t.ol, t.orr) + 5) / 5) * 5;
  const double NaN = std::numeric_limits<double>::quiet_NaN();
  for (double o = -half; o <= half + 1e-9; o += 0.25) {
    double g, zz;
    bool in = C->tin.at(t.p + t.n * (-o / C->u), g, zz);   // de izquierda a derecha en el dibujo: de la izquierda del eje a la derecha
    double dz = in ? ew_road_z(*C, *R, t, -o) : NaN;
    S.s.push_back(o + half);
    S.z.push_back(in ? g : NaN);
    S.d.push_back(in ? (std::isnan(dz) ? g : dz) : NaN);
  }
  S.len = 2 * half;
  S.s0 = -half;
  ew_section_close(S);
  return S;
}
// El perfil longitudinal de la carretera, del PK [from] al [to] (m; to ≤ from: hasta el final), con la
// cota del terreno en el eje y la rasante, cada [step] m (0: 5 m).
inline EwSection road_profile(const CadPlan& pl, int axis, double from, double to, double step) {
  EwSection S;
  auto C = earth_calc(pl);
  const EwRoad* r = ew_road_def(pl, axis);
  if (!C || !r) return S;
  const EwRoadCalc* R = ew_road(*C, axis);
  if (!R) return S;
  double a = std::max(R->s0, from), b = to > from ? std::min(R->s0 + R->len, to) : R->s0 + R->len;
  if (b <= a) return S;
  if (step <= 0) step = std::max(1.0, std::min(5.0, (b - a) / 2000));
  const double NaN = std::numeric_limits<double>::quiet_NaN();
  int n = std::max(1, (int)std::ceil((b - a) / step - 1e-9));
  for (int k = 0; k <= n; k++) {
    double pk = std::min(b, a + k * step);
    CPt p, nn;
    double g, zz;
    bool in = R->at(pk - R->s0, C->u, p, nn) && C->tin.at(p, g, zz);
    S.s.push_back(pk - a);
    S.z.push_back(in ? g : NaN);
    S.d.push_back(in ? ew_grade(*r, pk) : NaN);
  }
  S.len = b - a;
  S.s0 = a;
  S.km = true;
  for (auto& v : r->v) S.pv.push_back({v[0] - a, v[1], v[2]});
  ew_section_close(S);
  return S;
}
// El perfil dibujado (en unidades del plano de destino, desde [org]): el terreno, el proyecto, el
// desmonte y el terraplén rayados y la guitarra con las distancias y las cotas. [hs] es la escala
// horizontal (1: la del plano) y [vs], la vertical (10: diez veces exagerada); [th], la altura del texto.
struct EwDrawn { std::vector<StPrim> prims; double w = 0, h = 0; };
inline EwDrawn earth_section_prims(const EwSection& S, CPt org, double u, double hs, double vs, double th, double tick, const std::string& title,
                                   const std::vector<std::string>& rows) {
  EwDrawn R;
  if (!S.ok) return R;
  auto& o = R.prims;
  if (tick <= 0)
    for (double t : {1.0, 2.0, 5.0, 10.0, 20.0, 25.0, 50.0, 100.0, 200.0, 250.0, 500.0, 1000.0, 2000.0})
      if (S.len / t <= 40) { tick = t; break; }
  if (tick <= 0) tick = 5000;
  double datum = std::floor((S.zmin - (S.zmax - S.zmin) * 0.15 - 1) / 1.0) * 1.0;   // el plano de comparación
  double W = S.len * hs / u;
  if (th <= 0) th = std::max(W, 1e-6) * 0.012;
  auto X = [&](double s) { return org.x + s * hs / u; };
  auto Y = [&](double z) { return org.y + (z - datum) * vs / u; };
  // las rayas del desmonte (naranja) y del terraplén (verde), cada poco
  double hatch = std::max(S.len / 300, (th * 0.35) * u / hs);
  double next = 0;
  for (size_t k = 0; k < S.s.size(); k++) {
    if (std::isnan(S.z[k]) || S.s[k] + 1e-9 < next) continue;
    next = S.s[k] + hatch;
    if (std::fabs(S.d[k] - S.z[k]) < 0.01) continue;
    o.push_back({{{X(S.s[k]), Y(S.z[k])}, {X(S.s[k]), Y(S.d[k])}}, S.d[k] < S.z[k] ? 30 : 3});
  }
  // el terreno y el proyecto
  for (int which = 0; which < 2; which++) {
    std::vector<CPt> run;
    auto flush = [&] { if (run.size() >= 2) o.push_back({run, which == 0 ? 34 : 1}); run.clear(); };
    for (size_t k = 0; k < S.s.size(); k++) {
      if (std::isnan(S.z[k])) { flush(); continue; }
      run.push_back({X(S.s[k]), Y(which == 0 ? S.z[k] : S.d[k])});
    }
    flush();
  }
  double top = Y(S.zmax) + th * 1.5;
  // el plano de comparación y la guitarra (debajo): una fila por dato, con los valores de pie
  std::vector<std::string> rn = rows;
  while (rn.size() < 5) rn.push_back("");
  double rh = th * 6.2, g0 = org.y - th * 0.6, lab = th * 12;
  double gb = g0 - rh * 4;
  o.push_back({{{org.x - lab, org.y}, {X(S.len), org.y}}, 8});
  o.push_back({{{org.x - lab + th * 0.3, org.y + th * 0.4}}, 8, false, fmt(rn[0].empty() ? "PC {0}" : rn[0].c_str(), {ew_num(datum)}), th * 0.8});
  for (int r = 0; r <= 4; r++) o.push_back({{{org.x - lab, g0 - rh * r}, {X(S.len), g0 - rh * r}}, 8});
  o.push_back({{{org.x - lab, g0}, {org.x - lab, gb}}, 8});
  o.push_back({{{org.x, g0}, {org.x, gb}}, 8});
  o.push_back({{{X(S.len), g0}, {X(S.len), gb}}, 8});
  for (int r = 0; r < 4; r++) o.push_back({{{org.x - lab + th * 0.4, g0 - rh * r - rh * 0.6}}, 7, false, rn[(size_t)r + 1], th * 0.8});
  // en cada marca: la distancia, la cota del terreno, la del proyecto y la diferencia (+ terraplén, − desmonte)
  auto at = [&](double s, double& z, double& d) {
    for (size_t k = 1; k < S.s.size(); k++)
      if (S.s[k] >= s - 1e-9) {
        if (std::isnan(S.z[k]) || std::isnan(S.z[k - 1])) return false;
        double t = S.s[k] - S.s[k - 1] < 1e-12 ? 1 : (s - S.s[k - 1]) / (S.s[k] - S.s[k - 1]);
        z = S.z[k - 1] + (S.z[k] - S.z[k - 1]) * t;
        d = S.d[k - 1] + (S.d[k] - S.d[k - 1]) * t;
        return true;
      }
    return false;
  };
  bool km = S.km || (S.s0 == 0 && S.len >= 1000);
  auto station = [&](double s) {
    if (!km) return ew_num(s, std::fabs(s - std::round(s)) < 1e-6 ? 0 : 2);
    s = std::round(s);
    int k = (int)std::floor(s / 1000 + 1e-9);
    double m = s - k * 1000.0;
    char b[32];
    std::snprintf(b, sizeof b, "%d+%03d", k, (int)std::lround(m));
    return std::string(b);
  };
  std::vector<double> marks;   // en las múltiplos de la marca (de lo rotulado), y los extremos si quedan lejos
  for (double v = std::ceil((S.s0 - 1e-9) / tick) * tick; v <= S.s0 + S.len + 1e-9; v += tick) marks.push_back(v - S.s0);
  if (marks.empty() || marks.front() > tick * 0.35) marks.insert(marks.begin(), 0);
  if (S.len - marks.back() > tick * 0.35) marks.push_back(S.len);
  for (double s : marks) {
    double z, d;
    double x = X(s);
    o.push_back({{{x, org.y}, {x, org.y - th * 0.4}}, 8});
    auto put = [&](int r, const std::string& v, int col) {
      StPrim q;
      q.color = col;
      q.text = v;
      q.th = th * 0.75;
      q.rot = 90;
      q.p = {{x + th * 0.3, g0 - rh * (r + 1) + th * 0.4}};
      o.push_back(q);
    };
    put(0, station(s + S.s0), 7);
    if (!at(s, z, d)) continue;
    o.push_back({{{x, Y(std::min(z, d))}, {x, org.y}}, 9});   // la vertical de la marca, tenue
    put(1, ew_num(z), 34);
    put(2, ew_num(d), 1);
    put(3, (d - z >= 0 ? "+" : "") + ew_num(d - z), d < z - 0.005 ? 30 : 3);
  }
  // en un longitudinal: los vértices de la rasante (PK, cota y acuerdo) y la pendiente de cada recta
  for (size_t k = 0; k < S.pv.size(); k++) {
    const auto& v = S.pv[k];
    if (k + 1 < S.pv.size()) {
      const auto& w = S.pv[k + 1];
      double a = std::max(0.0, v[0]), b = std::min(S.len, w[0]);
      if (b - a > S.len * 0.05) {
        double g = (w[1] - v[1]) / std::max(1e-9, w[0] - v[0]), m = (a + b) / 2, zm = v[1] + g * (m - v[0]);
        std::string t = (g >= 0 ? "+" : "") + ew_num(g * 100, 2) + " %";
        double rot = deg(std::atan(g * vs / hs)), tw = th * 0.8 * 0.55 * (double)t.size();
        CPt at{X(m) - tw / 2 * std::cos(rot * CAD_PI / 180), Y(zm) - tw / 2 * std::sin(rot * CAD_PI / 180) + th * 0.5};
        StPrim q;
        q.p = {at};
        q.color = 1;
        q.text = t;
        q.th = th * 0.8;
        q.rot = rot;
        o.push_back(q);
      }
    }
    if (v[0] < -1e-9 || v[0] > S.len + 1e-9) continue;
    double x = X(v[0]), y = Y(v[1]);
    o.push_back({{{x - th * 0.45, y + th * 0.9}, {x + th * 0.45, y + th * 0.9}, {x, y}}, 1, true});
    std::string t = "V " + station(v[0] + S.s0) + "  z " + ew_num(v[1]) + (v[2] > 0 ? "  L " + ew_num(v[2], 0) : std::string());
    double y0 = y + th * 1.3, tl = th * 0.75 * 0.55 * (double)t.size();
    o.push_back({{{x, y + th * 0.9}, {x, y0 + tl}}, 9});
    StPrim q;
    q.p = {{x - th * 0.35, y0}};
    q.color = 1;
    q.text = t;
    q.th = th * 0.75;
    q.rot = 90;
    o.push_back(q);
    top = std::max(top, y0 + tl + th * 0.6);
    if (v[2] > 0) {   // los extremos del acuerdo
      for (double e : {v[0] - v[2] / 2, v[0] + v[2] / 2})
        if (e >= 0 && e <= S.len) o.push_back({{{X(e), y - th * 0.6}, {X(e), y + th * 0.6}}, 1});
    }
  }
  if (!title.empty()) o.push_back({{{org.x - lab, top + th * 0.6}}, 7, false, title, th * 1.3});
  R.w = W + lab;
  R.h = top + th * 2.2 - gb;
  return R;
}
// El resumen del movimiento de tierras de un plano (para la barra de estado y los mensajes).
inline std::string earth_summary(const CadPlan& pl) {
  auto C = earth_calc(pl);
  if (!C) return fmt(tx::EW_M_FEW, {std::to_string(pl.ea.pts.size())});
  double bal = C->fill - C->cut;
  return fmt(tx::EW_M_CALC, {std::to_string(pl.ea.pts.size()), std::to_string(C->tin.t.size()), ew_num(C->cut), ew_num(C->fill), ew_num(std::fabs(bal)),
                             bal > 0 ? tx::EW_M_SHORT : tx::EW_M_LEFT, ew_num(C->ca + C->fa), std::to_string(C->pads.size())});
}
}  // namespace pb
''';

// Dentro de la vista del plano (CadView): el mapa del terreno, los puntos con un clic y las órdenes
// del movimiento de tierras (TPUNTO, RASANTE, ESPONJ, TALUD, PLATAFORMA, CURVAS, TIERRAS, PERFIL…).
const _budgetEarthView = r'''
  // ---- el movimiento de tierras
  double ew_pad_next = std::numeric_limits<double>::quiet_NaN();   // la cota de la plataforma que se dibuja
  uint64_t ew_seen = 0;
  int ew_show_seen = -1;
  std::vector<EwPrim> ew_cache;
  std::function<void(const std::vector<CPt>&)> on_profile;   // PERFIL: el perfil del terreno a lo largo de lo elegido
  static bool ew_pad_layer(const std::string& l) { return fold(l).rfind("plat", 0) == 0; }
  void draw_earth() {
    if (!pl || (pl->ea.empty() && !ew_has_pads())) return;
    uint64_t sig = ew_hash(*pl);
    int show = pl->ea.show;
    if (sig != ew_seen || show != ew_show_seen) {
      ew_seen = sig;
      ew_show_seen = show;
      ew_cache = earth_prims(*pl, show & ~32, 0);
    }
    bool dark = T().dark;
    auto col = [&](unsigned c, bool fill) {
      Fl_Color f = fl_rgb_color((uchar)(c >> 16), (uchar)(c >> 8), (uchar)c);
      if (dark) f = mix(f, bg(), fill ? 0.45f : 0.2f);
      return f;
    };
    int X0 = x(), Y0 = y(), X1 = x() + w(), Y1 = y() + h();
    for (auto& q : ew_cache) {
      if (q.kind == 1 && q.p.size() == 4 && q.p[0].y == q.p[1].y && q.p[1].x == q.p[2].x) {   // una tira de la malla
        int a = SX(q.p[0].x), b = SX(q.p[2].x), c = SY(q.p[2].y), d = SY(q.p[0].y);
        if (b < X0 || a > X1 || d < Y0 || c > Y1) continue;
        fl_color(col(q.rgb, true));
        fl_rectf(a, c, std::max(1, b - a), std::max(1, d - c));
      } else if (q.kind == 1 && q.p.size() >= 3) {   // un trozo de carretera
        int bx0 = 1 << 30, bx1 = -(1 << 30), by0 = 1 << 30, by1 = -(1 << 30);
        for (auto& v : q.p) { int X = SX(v.x), Y = SY(v.y); bx0 = std::min(bx0, X); bx1 = std::max(bx1, X); by0 = std::min(by0, Y); by1 = std::max(by1, Y); }
        if (bx1 < X0 || bx0 > X1 || by1 < Y0 || by0 > Y1) continue;
        fl_color(col(q.rgb, true));
        fl_begin_complex_polygon();
        for (auto& v : q.p) fl_vertex(SX(v.x), SY(v.y));
        fl_end_complex_polygon();
      }
    }
    for (auto& q : ew_cache) {
      if (q.kind == 1) continue;
      if (q.kind == 2) {
        if (q.p.empty()) continue;
        fl_color(col(q.rgb, false));
        fl_font(FL_HELVETICA, 10);
        fl_draw(q.text.c_str(), SX(q.p[0].x) + 2, SY(q.p[0].y) - 2);
        continue;
      }
      if (q.p.size() == 2 && q.p[0].x == q.p[1].x && q.p[0].y == q.p[1].y) {   // un punto: una cruz
        int X = SX(q.p[0].x), Y = SY(q.p[0].y);
        if (X < X0 || X > X1 || Y < Y0 || Y > Y1) continue;
        fl_color(col(q.rgb, false));
        fl_line_style(FL_SOLID, 1);
        fl_line(X - 3, Y, X + 3, Y);
        fl_line(X, Y - 3, X, Y + 3);
        continue;
      }
      fl_color(col(q.rgb, false));
      fl_line_style(FL_SOLID, q.lw >= 0.4 ? 2 : 1);
      draw_poly(q.p, false);
    }
    // los nombres y las cotas de los puntos, si hay sitio
    if ((pl->ea.show & 4) && (pl->ea.show & 32) && pl->ea.pts.size() > 1) {
      CBox b;
      for (auto& q : pl->ea.pts) b.add(CPt{q.x, q.y});
      double spacing = std::sqrt(std::max(1e-12, (b.x1 - b.x0) * (b.y1 - b.y0)) / (double)pl->ea.pts.size()) * sc;
      if (spacing > 46 || pl->ea.pts.size() < 40) {
        fl_font(FL_HELVETICA, 10);
        fl_color(col(0x5F3DC4, false));
        for (auto& q : pl->ea.pts) {
          int X = SX(q.x), Y = SY(q.y);
          if (X < X0 || X > X1 || Y < Y0 || Y > Y1) continue;
          fl_draw((q.n + " " + ew_num(q.z)).c_str(), X + 4, Y - 4);
        }
      }
    }
    fl_line_style(0);
  }
  bool ew_has_pads() const {
    if (!pl) return false;
    for (auto& x : pl->e)
      if (ew_is_pad(x)) return true;
    return false;
  }
  // El resumen del movimiento de tierras (para la barra de estado).
  std::string ew_summary() const { return pl ? earth_summary(*pl) : std::string(); }
  void ew_add_point(double z) {
    if (!pl || pts.empty()) return;
    edit();
    std::set<std::string> names;
    for (auto& q : pl->ea.pts) names.insert(q.n);
    size_t n = pl->ea.pts.size() + 1;
    while (names.count("P" + std::to_string(n))) n++;
    EPt q;
    q.n = "P" + std::to_string(n);
    q.x = pts[0].x;
    q.y = pts[0].y;
    q.z = z;
    pl->ea.pts.push_back(q);
    pts.clear();
    step = 0;
    changed();
    set_prompt();
    say(fmt(tx::EW_M_POINT, {q.n, ew_num(z)}));
  }
  double ew_last_z() const {
    if (!pl || pl->ea.pts.empty()) return pl && pl->ea.has_lvl() ? pl->ea.lvl : 100;
    return pl->ea.pts.back().z;
  }
  // Las órdenes del movimiento de tierras. Devuelve si era una de ellas.
  bool ew_command(const std::string& u) {
    auto words = split(u, ' ');
    words.erase(std::remove(words.begin(), words.end(), std::string()), words.end());
    if (words.empty()) return false;
    const std::string& c = words[0];
    auto val = [&](size_t i, double& v) { return i < words.size() && user_num(words[i], v); };
    if (c == "TPUNTO" || c == "EPOINT") { start(CT_EPOINT); return true; }
    if (c == "TIERRAS" || c == "EARTH") { say(ew_summary()); return true; }
    if (c == "TEJEMPLO" || c == "EARTHSAMPLE") {
      if (!pl) return true;
      CBox b = cad_extents(*pl);
      edit();
      pl->ea = earth_sample(b.ok() ? CPt{b.x1 + 5 / pl->unit_m(), b.y0} : CPt{0, 0}, pl->unit_m());
      changed();
      fit();
      say(ew_summary());
      return true;
    }
    if (c == "RASANTE" || c == "GRADE") {
      double v = 0;
      if (words.size() >= 2 && words[1] == "-") { if (pl) { edit(); pl->ea.lvl = std::numeric_limits<double>::quiet_NaN(); changed(); } say(tx::EW_M_NOLEVEL); return true; }
      if (!val(1, v)) { say(tx::EW_M_LEVEL_ASK); return true; }
      if (pl) { edit(); pl->ea.lvl = v; changed(); }
      say(fmt(tx::EW_M_LEVEL, {ew_num(v)}) + " " + ew_summary());
      return true;
    }
    if (c == "ESPONJ" || c == "SWELL") {
      double v = 0;
      if (!val(1, v) || v <= 0) { say(tx::EW_M_SWELL_ASK); return true; }
      if (pl) { edit(); pl->ea.sw = v; changed(); }
      say(fmt(tx::EW_M_SWELL, {ew_short(v)}));
      return true;
    }
    if (c == "TALUD" || c == "SLOPES") {
      double a = 0, b = 0;
      if (!val(1, a) || a <= 0) { say(tx::EW_M_SLOPE_ASK); return true; }
      if (!val(2, b) || b <= 0) b = a;
      if (pl) { edit(); pl->ea.tc = a; pl->ea.tf = b; changed(); }
      say(fmt(tx::EW_M_SLOPE, {ew_short(a), ew_short(b)}) + " " + ew_summary());
      return true;
    }
    if (c == "CURVAS" || c == "CONTOURS") {
      double v = 0;
      if (!val(1, v) || v < 0) { say(tx::EW_M_STEP_ASK); return true; }
      if (pl) { edit(); pl->ea.step = v; pl->ea.show |= 2; changed(); }
      return true;
    }
    if (c == "PLATAFORMA" || c == "PAD") {   // con objetos elegidos, los vuelve plataformas; sin ellos, se dibuja una
      double v = 0;
      if (!val(1, v)) { say(tx::EW_M_PAD_ASK); return true; }
      if (!pl) return true;
      std::string layer = tx::EW_L_PAD;
      int n = 0;
      for (int id : sel)
        if (CadEnt* x = pl->find(id); x && x->type == CE_PLINE && x->p.size() >= 3) {
          if (!n) edit();
          pl->ensure(layer, 6);
          x->layer = layer;
          x->closed = true;
          x->elev = v / pl->unit_m();
          n++;
        }
      if (n) { changed(); say(fmt(tx::EW_M_PADS, {std::to_string(n), ew_num(v)}) + " " + ew_summary()); return true; }
      edit();
      pl->ensure(layer, 6);
      pl->cur = layer;
      changed();
      ew_pad_next = v;
      start(CT_PLINE);
      say(fmt(tx::EW_M_PAD_DRAW, {ew_num(v)}));
      return true;
    }
    if (c == "PERFIL" || c == "PROFILE") {   // el perfil del terreno a lo largo de la línea o polilínea elegida
      std::vector<CPt> path;
      if (pl)
        for (int id : sel)
          if (const CadEnt* x = pl->find(id); x && (x->type == CE_LINE || x->type == CE_PLINE) && x->p.size() >= 2) {
            path = x->p;
            if (x->closed) path.push_back(x->p[0]);
            break;
          }
      if (path.empty()) { say(tx::EW_M_PROFILE_ASK); return true; }
      if (!pl || !earth_calc(*pl)) { say(fmt(tx::EW_M_FEW, {std::to_string(pl ? pl->ea.pts.size() : 0)})); return true; }
      if (on_profile) on_profile(path);
      return true;
    }
    return false;
  }
''';
