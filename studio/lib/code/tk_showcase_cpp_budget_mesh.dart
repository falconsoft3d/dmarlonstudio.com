part of 'tk_examples.dart';

// Las mallas del plano (Presupuestos de obra, C++): objetos de triángulos que llegan de un STL
// (una pieza para imprimir en 3D, un equipo, un mueble…) y salen a STL. Una malla se ve en planta
// (y entonces también en la vista 3D, a su cota) o dibujada en alzado, de lado o en isométrica,
// con sus aristas vistas (las ocultas se quitan con un z-buffer); mide su superficie y su volumen.
// _budgetMeshModel va dentro del modelo del plano, después de la escena 3D (V3, Face3, Scene3).

const _budgetMeshModel = r'''
// ---- las mallas: vistas, proyección con aristas ocultas, medidas, caras 3D y STL
enum MeshView { MV_TOP, MV_FRONT, MV_SIDE, MV_ISO, MV_N };
inline const char* mesh_view_key(int v) {
  static const char* const k[MV_N] = {"top", "front", "side", "iso"};
  return k[std::max(0, std::min(MV_N - 1, v))];
}
inline int mesh_view_from(const std::string& s0) {
  std::string s = fold(s0);
  if (s == "front" || s == "alzado" || s == "frontal" || s == "elevation") return MV_FRONT;
  if (s == "side" || s == "right" || s == "lateral" || s == "perfil") return MV_SIDE;
  if (s == "iso" || s == "isometric" || s == "isometrica" || s == "isométrica") return MV_ISO;
  return MV_TOP;
}
// Hacia dónde mira quien ve cada vista (hacia el ojo), y los ejes del dibujo (derecha y arriba).
inline void mesh_axes(int view, V3& eye, V3& r, V3& up) {
  switch (view) {
    case MV_FRONT: eye = {0, -1, 0}; r = {1, 0, 0}; up = {0, 0, 1}; break;
    case MV_SIDE: eye = {1, 0, 0}; r = {0, 1, 0}; up = {0, 0, 1}; break;
    case MV_ISO:
      eye = vunit({1, -1, 1});
      r = vunit({1, 1, 0});
      up = vunit(vcross(eye, r));
      break;
    default: eye = {0, 0, 1}; r = {1, 0, 0}; up = {0, 1, 0}; break;
  }
}
inline V3 mesh_v(const CP3& q, double dz = 0) { return {q.x, q.y, q.z + dz}; }
inline size_t mesh_tris(const CadEnt& x) { return x.m.size() / 3; }
// La superficie (en unidades del plano al cuadrado) y el volumen (al cubo; si la malla está cerrada).
inline double mesh_area_u(const CadEnt& x) {
  double a = 0;
  for (size_t i = 0; i + 2 < x.m.size(); i += 3) a += vlen(vcross(mesh_v(x.m[i + 1]) - mesh_v(x.m[i]), mesh_v(x.m[i + 2]) - mesh_v(x.m[i]))) / 2;
  return a;
}
inline double mesh_volume_u(const CadEnt& x) {
  double v = 0;
  for (size_t i = 0; i + 2 < x.m.size(); i += 3) v += vdot(mesh_v(x.m[i]), vcross(mesh_v(x.m[i + 1]), mesh_v(x.m[i + 2]))) / 6;
  return std::fabs(v);
}
// Lo que ocupa (en unidades del plano): de lo más bajo a lo más alto en x, y y z.
inline void mesh_bounds(const CadEnt& x, V3& lo, V3& hi) {
  lo = {1e300, 1e300, 1e300};
  hi = {-1e300, -1e300, -1e300};
  for (auto& q : x.m) {
    lo = {std::min(lo.x, q.x), std::min(lo.y, q.y), std::min(lo.z, q.z)};
    hi = {std::max(hi.x, q.x), std::max(hi.y, q.y), std::max(hi.z, q.z)};
  }
  if (x.m.empty()) lo = hi = {0, 0, 0};
}
// Los vértices iguales, uno solo (para saber qué triángulos comparten arista).
inline std::vector<int> mesh_weld(const std::vector<CP3>& m) {
  V3 lo{1e300, 1e300, 1e300}, hi{-1e300, -1e300, -1e300};
  for (auto& q : m) {
    lo = {std::min(lo.x, q.x), std::min(lo.y, q.y), std::min(lo.z, q.z)};
    hi = {std::max(hi.x, q.x), std::max(hi.y, q.y), std::max(hi.z, q.z)};
  }
  double tol = std::max(1e-9, vlen(hi - lo) * 1e-7);
  std::map<std::array<long long, 3>, int> idx;
  std::vector<int> o(m.size());
  for (size_t i = 0; i < m.size(); i++) {
    std::array<long long, 3> k{(long long)std::llround((m[i].x - lo.x) / tol), (long long)std::llround((m[i].y - lo.y) / tol), (long long)std::llround((m[i].z - lo.z) / tol)};
    auto it = idx.find(k);
    if (it == idx.end()) it = idx.emplace(k, (int)idx.size()).first;
    o[i] = it->second;
  }
  return o;
}
struct MeshEdge {
  int a = 0, b = 0;      // los vértices (soldados) y dónde está cada uno en m
  size_t ia = 0, ib = 0;
  int f[2] = {-1, -1};   // los dos primeros triángulos que la comparten
  int nf = 0;
};
inline std::vector<MeshEdge> mesh_edges(const std::vector<CP3>& m, const std::vector<int>& w) {
  std::map<std::pair<int, int>, size_t> at;
  std::vector<MeshEdge> o;
  for (size_t t = 0; t + 2 < m.size(); t += 3)
    for (int k = 0; k < 3; k++) {
      size_t i = t + (size_t)k, j = t + (size_t)((k + 1) % 3);
      int a = w[i], b = w[j];
      if (a == b) continue;
      auto key = std::make_pair(std::min(a, b), std::max(a, b));
      auto it = at.find(key);
      if (it == at.end()) {
        MeshEdge e;
        e.a = a; e.b = b; e.ia = i; e.ib = j;
        it = at.emplace(key, o.size()).first;
        o.push_back(e);
      }
      MeshEdge& e = o[it->second];
      if (e.nf < 2) e.f[e.nf] = (int)(t / 3);
      e.nf++;
    }
  return o;
}
inline V3 mesh_normal(const std::vector<CP3>& m, size_t t, double* area2 = nullptr) {
  V3 n = vcross(mesh_v(m[t * 3 + 1]) - mesh_v(m[t * 3]), mesh_v(m[t * 3 + 2]) - mesh_v(m[t * 3]));
  if (area2) *area2 = vlen(n);
  return vunit(n);
}
// Las aristas que se marcan (en 3D y en el dibujo): las del borde y las de un pliegue de más de 25°.
// Devuelve, por triángulo, un bit por arista (la i: de su vértice i al siguiente).
inline std::vector<unsigned char> mesh_feature_bits(const std::vector<CP3>& m, bool* closed = nullptr) {
  size_t nt = m.size() / 3;
  std::vector<unsigned char> o(nt, 0);
  if (closed) *closed = nt > 0;
  if (!nt) return o;
  auto w = mesh_weld(m);
  auto es = mesh_edges(m, w);
  double ck = std::cos(25 * CAD_PI / 180);
  for (auto& e : es) {
    bool mark = e.nf != 2;
    if (e.nf == 1 && closed) *closed = false;
    if (e.nf == 2 && vdot(mesh_normal(m, (size_t)e.f[0]), mesh_normal(m, (size_t)e.f[1])) < ck) mark = true;
    if (!mark) continue;
    for (int s = 0; s < std::min(2, e.nf); s++) {
      size_t t = (size_t)e.f[s];
      for (int k = 0; k < 3; k++) {
        int a = w[t * 3 + (size_t)k], b = w[t * 3 + (size_t)((k + 1) % 3)];
        if ((a == e.a && b == e.b) || (a == e.b && b == e.a)) o[t] |= (unsigned char)(1u << k);
      }
    }
  }
  return o;
}
// La envolvente convexa (para elegir la malla con un clic y encuadrarla).
inline std::vector<CPt> mesh_hull(std::vector<CPt> p) {
  std::sort(p.begin(), p.end(), [](CPt a, CPt b) { return a.x < b.x || (a.x == b.x && a.y < b.y); });
  p.erase(std::unique(p.begin(), p.end(), [](CPt a, CPt b) { return std::fabs(a.x - b.x) < 1e-12 && std::fabs(a.y - b.y) < 1e-12; }), p.end());
  if (p.size() < 3) return p;
  std::vector<CPt> h(2 * p.size());
  size_t k = 0;
  for (size_t i = 0; i < p.size(); i++) {
    while (k >= 2 && ccross(h[k - 1] - h[k - 2], p[i] - h[k - 2]) <= 0) k--;
    h[k++] = p[i];
  }
  for (size_t i = p.size() - 1, t = k + 1; i-- > 0;) {
    while (k >= t && ccross(h[k - 1] - h[k - 2], p[i] - h[k - 2]) <= 0) k--;
    h[k++] = p[i];
  }
  h.resize(k - 1);
  return h;
}
// El dibujo de una malla en su vista: las aristas del borde, las de los pliegues y el contorno,
// sin lo que tapan otras caras (un z-buffer de hasta 1600 puntos de lado). En planta, en su sitio;
// en las otras vistas, con la esquina de abajo a la izquierda en [at]. Rehace x.ml y x.p.
inline void mesh_build(CadEnt& x, CPt at) {
  x.ml.clear();
  x.p.clear();
  size_t nt = mesh_tris(x);
  bool closed = false;
  x.me = mesh_feature_bits(x.m, &closed);
  x.closed = closed;
  if (!nt) return;
  V3 eye, R, U;
  mesh_axes(x.view, eye, R, U);
  size_t nv = x.m.size();
  std::vector<double> pu(nv), pw(nv), pd(nv);
  double u0 = 1e300, w0 = 1e300, u1 = -1e300, w1 = -1e300, d0 = 1e300, d1 = -1e300;
  for (size_t i = 0; i < nv; i++) {
    V3 q = mesh_v(x.m[i]);
    pu[i] = vdot(q, R);
    pw[i] = vdot(q, U);
    pd[i] = -vdot(q, eye);   // más lejos del ojo: mayor
    u0 = std::min(u0, pu[i]); u1 = std::max(u1, pu[i]);
    w0 = std::min(w0, pw[i]); w1 = std::max(w1, pw[i]);
    d0 = std::min(d0, pd[i]); d1 = std::max(d1, pd[i]);
  }
  // dónde va el dibujo
  double ox = 0, oy = 0;
  if (x.view != MV_TOP) { ox = at.x - u0; oy = at.y - w0; }
  auto P = [&](double u, double w) { return CPt{u + ox, w + oy}; };
  // el z-buffer
  double span = std::max(1e-12, std::max(u1 - u0, w1 - w0));
  const int RES = 1600;
  double px = span / RES;
  int W = std::max(1, (int)std::ceil((u1 - u0) / px) + 3), H = std::max(1, (int)std::ceil((w1 - w0) / px) + 3);
  std::vector<float> zb((size_t)W * (size_t)H, std::numeric_limits<float>::infinity());
  auto gx = [&](double u) { return (u - u0) / px + 1; };
  auto gy = [&](double w) { return (w - w0) / px + 1; };
  for (size_t t = 0; t < nt; t++) {
    size_t a = t * 3, b = a + 1, c = a + 2;
    double ax = gx(pu[a]), ay = gy(pw[a]), bx = gx(pu[b]), by = gy(pw[b]), cx = gx(pu[c]), cy = gy(pw[c]);
    double den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
    if (std::fabs(den) < 1e-12) continue;
    int i0 = std::max(0, (int)std::floor(std::min({ax, bx, cx}))), i1 = std::min(W - 1, (int)std::ceil(std::max({ax, bx, cx})));
    int j0 = std::max(0, (int)std::floor(std::min({ay, by, cy}))), j1 = std::min(H - 1, (int)std::ceil(std::max({ay, by, cy})));
    for (int j = j0; j <= j1; j++)
      for (int i = i0; i <= i1; i++) {
        double sx = i + 0.5, sy = j + 0.5;
        double l0 = ((by - cy) * (sx - cx) + (cx - bx) * (sy - cy)) / den;
        double l1 = ((cy - ay) * (sx - cx) + (ax - cx) * (sy - cy)) / den;
        double l2 = 1 - l0 - l1;
        if (l0 < -1e-9 || l1 < -1e-9 || l2 < -1e-9) continue;
        float d = (float)(l0 * pd[a] + l1 * pd[b] + l2 * pd[c]);
        float& z = zb[(size_t)j * (size_t)W + (size_t)i];
        if (d < z) z = d;
      }
  }
  // las aristas que pueden verse: borde, contorno (una cara hacia el ojo y otra de espaldas) y pliegues
  auto w = mesh_weld(x.m);
  auto es = mesh_edges(x.m, w);
  std::vector<V3> fn(nt);
  std::vector<char> ok(nt, 0);
  for (size_t t = 0; t < nt; t++) {
    double a2 = 0;
    fn[t] = mesh_normal(x.m, t, &a2);
    ok[t] = a2 > 1e-18;
  }
  double ck = std::cos(25 * CAD_PI / 180);
  double tol = std::max((d1 - d0) * 0.004, px * 2.5);
  auto vis = [&](double u, double ww, double d) {
    int i = (int)std::floor(gx(u)), j = (int)std::floor(gy(ww));
    float deep = -std::numeric_limits<float>::infinity();
    for (int dj = -1; dj <= 1; dj++)
      for (int di = -1; di <= 1; di++) {
        if (std::abs(di) + std::abs(dj) > 1) continue;
        int ii = i + di, jj = j + dj;
        if (ii < 0 || jj < 0 || ii >= W || jj >= H) { deep = std::numeric_limits<float>::infinity(); continue; }
        deep = std::max(deep, zb[(size_t)jj * (size_t)W + (size_t)ii]);
      }
    return d <= deep + tol;
  };
  for (auto& e : es) {
    bool draw = false;
    if (e.nf == 1) draw = ok[(size_t)e.f[0]];
    else if (e.nf > 2) draw = true;
    else if (e.nf == 2) {
      size_t f0 = (size_t)e.f[0], f1 = (size_t)e.f[1];
      if (!ok[f0] || !ok[f1]) draw = ok[f0] || ok[f1];
      else {
        bool a0 = vdot(fn[f0], eye) > 1e-9, a1 = vdot(fn[f1], eye) > 1e-9;
        if (a0 != a1) draw = true;                                    // el contorno
        else if (a0 && vdot(fn[f0], fn[f1]) < ck) draw = true;        // un pliegue a la vista
      }
    }
    if (!draw) continue;
    double ua = pu[e.ia], wa = pw[e.ia], da = pd[e.ia], ub = pu[e.ib], wb = pw[e.ib], db = pd[e.ib];
    double len = std::hypot(ub - ua, wb - wa) / px;
    if (len < 0.25) continue;
    int n = std::max(2, (int)std::ceil(len * 2));
    int run = -1;
    for (int k = 0; k <= n + 1; k++) {
      bool v = false;
      if (k <= n) {
        double t = (double)k / n;
        v = vis(ua + (ub - ua) * t, wa + (wb - wa) * t, da + (db - da) * t);
      }
      if (v && run < 0) run = k;
      if (!v && run >= 0) {
        int last = k - 1;
        if (last - run >= 3 || (run == 0 && last == n)) {   // de más de un punto y medio (o la arista entera)
          double t0 = (double)run / n, t1 = (double)last / n;
          if (last == n) t1 = 1;
          if (run == 0) t0 = 0;
          x.ml.push_back(P(ua + (ub - ua) * t0, wa + (wb - wa) * t0));
          x.ml.push_back(P(ua + (ub - ua) * t1, wa + (wb - wa) * t1));
        }
        run = -1;
      }
    }
  }
  std::vector<CPt> all;
  all.reserve(nv);
  for (size_t i = 0; i < nv; i++) all.push_back(P(pu[i], pw[i]));
  x.p = mesh_hull(all);
  if (x.p.empty()) x.p.push_back(P(u0, w0));
}
// Las caras 3D de una malla en planta (las otras vistas son dibujos): a su cota, hasta [cut].
inline void mesh_faces3(const CadEnt& x, double cut, Scene3& s) {
  if (x.view != MV_TOP) return;
  size_t nt = mesh_tris(x);
  int mk = cad_mat_index(x.mat);
  for (size_t t = 0; t < nt; t++) {
    V3 a = mesh_v(x.m[t * 3], x.elev), b = mesh_v(x.m[t * 3 + 1], x.elev), c = mesh_v(x.m[t * 3 + 2], x.elev);
    if (cut > 0 && std::min({a.z, b.z, c.z}) > cut) continue;
    V3 n = vcross(b - a, c - a);
    if (vlen(n) < 1e-18) continue;
    Face3 f;
    f.p = {a, b, c};
    f.n = vunit(n);
    f.owner = x.id;
    f.two = !x.closed;
    f.edges = t < x.me.size() ? x.me[t] : 7u;
    f.mk = mk;
    s.add(std::move(f));
  }
}
// Mover, girar, escalar y reflejar una malla: su dibujo (2D) y, en planta, también sus triángulos.
inline void mesh_move(CadEnt& x, CPt d) {
  for (auto& q : x.ml) q = q + d;
  if (x.view == MV_TOP)
    for (auto& q : x.m) { q.x += d.x; q.y += d.y; }
}
inline void mesh_rotate(CadEnt& x, CPt c, double a) {
  for (auto& q : x.ml) q = rot_pt(q, c, a);
  if (x.view == MV_TOP)
    for (auto& q : x.m) { CPt r = rot_pt({q.x, q.y}, c, a); q.x = r.x; q.y = r.y; }
}
inline void mesh_scale(CadEnt& x, CPt c, double k) {
  for (auto& q : x.ml) q = c + (q - c) * k;
  for (auto& q : x.m) {
    if (x.view == MV_TOP) { CPt r = c + (CPt{q.x, q.y} - c) * k; q.x = r.x; q.y = r.y; }
    else { q.x *= k; q.y *= k; }
    q.z *= k;
  }
}
inline void mesh_mirror(CadEnt& x, CPt a, CPt b) {
  for (auto& q : x.ml) q = mirror_pt(q, a, b);
  if (x.view != MV_TOP) return;
  for (auto& q : x.m) { CPt r = mirror_pt({q.x, q.y}, a, b); q.x = r.x; q.y = r.y; }
  for (size_t t = 0; t + 2 < x.m.size(); t += 3) std::swap(x.m[t + 1], x.m[t + 2]);   // las normales, otra vez hacia fuera
  x.me = mesh_feature_bits(x.m);
}

// ---- STL: leer (binario o texto, con uno o varios sólidos) y escribir (binario o texto)
struct StlSolid {
  std::string name;
  std::vector<CP3> m;
};
inline bool stl_parse(const std::string& raw, std::vector<StlSolid>& out, std::string& err) {
  out.clear();
  auto u32 = [&](size_t at) { uint32_t v = 0; std::memcpy(&v, raw.data() + at, 4); return v; };
  auto f32 = [&](size_t at) { float v = 0; std::memcpy(&v, raw.data() + at, 4); return (double)v; };
  bool binary = false;
  if (raw.size() >= 84) {
    uint64_t n = u32(80);
    if (84 + n * 50 == raw.size()) binary = true;
    else {
      size_t k = 0;
      while (k < raw.size() && std::isspace((unsigned char)raw[k])) k++;
      bool text = raw.compare(k, 5, "solid") == 0 && raw.find("facet", k) != std::string::npos;
      if (!text && 84 + n * 50 <= raw.size() && n > 0) binary = true;
    }
  }
  if (binary) {
    uint64_t n = u32(80);
    StlSolid s;
    std::string head = raw.substr(0, 80);
    size_t z = head.find('\0');
    if (z != std::string::npos) head.resize(z);
    s.name = trim(head.compare(0, 5, "solid") == 0 ? head.substr(5) : head);
    s.m.reserve((size_t)n * 3);
    for (uint64_t t = 0; t < n; t++) {
      size_t at = 84 + (size_t)t * 50 + 12;
      for (int k = 0; k < 3; k++) {
        CP3 q{f32(at + (size_t)k * 12), f32(at + (size_t)k * 12 + 4), f32(at + (size_t)k * 12 + 8)};
        if (!std::isfinite(q.x) || !std::isfinite(q.y) || !std::isfinite(q.z)) { err = "STL: bad number"; return false; }
        s.m.push_back(q);
      }
    }
    if (s.m.empty()) { err = "STL: no triangles"; return false; }
    out.push_back(std::move(s));
    return true;
  }
  // en texto: solid nombre / facet normal / outer loop / vertex x y z ×3 / endloop / endfacet / endsolid
  std::istringstream in(raw);
  std::string line;
  StlSolid cur;
  bool open = false;
  std::vector<CP3> poly;
  auto flush_poly = [&]() {   // un «loop» de más de tres vértices: en abanico
    for (size_t k = 1; k + 1 < poly.size(); k++) { cur.m.push_back(poly[0]); cur.m.push_back(poly[k]); cur.m.push_back(poly[k + 1]); }
    poly.clear();
  };
  while (std::getline(in, line)) {
    std::string t = trim(line);
    if (t.compare(0, 5, "solid") == 0) {
      if (open && !cur.m.empty()) out.push_back(cur);
      cur = StlSolid();
      cur.name = trim(t.substr(5));
      open = true;
    } else if (t.compare(0, 6, "vertex") == 0) {
      std::istringstream v(t.substr(6));
      v.imbue(std::locale::classic());
      CP3 q;
      if (!(v >> q.x >> q.y >> q.z)) { err = "STL: bad vertex"; return false; }
      poly.push_back(q);
    } else if (t.compare(0, 7, "endloop") == 0) flush_poly();
    else if (t.compare(0, 8, "endsolid") == 0) {
      flush_poly();
      if (!cur.m.empty()) out.push_back(cur);
      cur = StlSolid();
      open = false;
    }
  }
  flush_poly();
  if (!cur.m.empty()) out.push_back(cur);
  if (out.empty()) { err = "STL: no triangles"; return false; }
  return true;
}
inline std::string stl_write(const std::vector<CP3>& m, bool ascii, const std::string& name) {
  size_t nt = m.size() / 3;
  auto nrm = [&](size_t t) {
    V3 n = vunit(vcross(mesh_v(m[t * 3 + 1]) - mesh_v(m[t * 3]), mesh_v(m[t * 3 + 2]) - mesh_v(m[t * 3])));
    return n;
  };
  if (ascii) {
    std::string nm = name.empty() ? "bim30" : name;
    for (auto& c : nm)
      if (c == '\n' || c == '\r') c = ' ';
    std::string o = "solid " + nm + "\n";
    auto f = [](double v) {
      char b[40];
      std::snprintf(b, sizeof b, "%.6e", v);
      return std::string(b);
    };
    for (size_t t = 0; t < nt; t++) {
      V3 n = nrm(t);
      o += "  facet normal " + f(n.x) + " " + f(n.y) + " " + f(n.z) + "\n    outer loop\n";
      for (int k = 0; k < 3; k++) {
        const CP3& q = m[t * 3 + (size_t)k];
        o += "      vertex " + f(q.x) + " " + f(q.y) + " " + f(q.z) + "\n";
      }
      o += "    endloop\n  endfacet\n";
    }
    return o + "endsolid " + nm + "\n";
  }
  std::string o(84 + nt * 50, '\0');
  std::string head = "BIM30 STL " + name;
  std::memcpy(&o[0], head.data(), std::min<size_t>(80, head.size()));
  uint32_t n32 = (uint32_t)nt;
  std::memcpy(&o[80], &n32, 4);
  for (size_t t = 0; t < nt; t++) {
    size_t at = 84 + t * 50;
    V3 n = nrm(t);
    float v[12] = {(float)n.x, (float)n.y, (float)n.z};
    for (int k = 0; k < 3; k++) {
      const CP3& q = m[t * 3 + (size_t)k];
      v[3 + k * 3] = (float)q.x;
      v[4 + k * 3] = (float)q.y;
      v[5 + k * 3] = (float)q.z;
    }
    std::memcpy(&o[at], v, 48);
  }
  return o;
}
// Un polígono plano (una cara de la escena 3D) en triángulos, hacia su normal: en abanico si es
// convexo y, si no (las tapas), recortando orejas.
inline void tri_face(const Face3& f, std::vector<CP3>& out) {
  size_t n = f.p.size();
  if (n < 3) return;
  auto push = [&](const V3& a, const V3& b, const V3& c) {
    V3 nn = vcross(b - a, c - a);
    if (vlen(nn) < 1e-18) return;
    if (vdot(nn, f.n) < 0) { out.push_back({a.x, a.y, a.z}); out.push_back({c.x, c.y, c.z}); out.push_back({b.x, b.y, b.z}); }
    else { out.push_back({a.x, a.y, a.z}); out.push_back({b.x, b.y, b.z}); out.push_back({c.x, c.y, c.z}); }
  };
  if (n == 3) { push(f.p[0], f.p[1], f.p[2]); return; }
  // en 2D, quitando el eje de la normal
  int ax = std::fabs(f.n.x) > std::fabs(f.n.y) ? (std::fabs(f.n.x) > std::fabs(f.n.z) ? 0 : 2) : (std::fabs(f.n.y) > std::fabs(f.n.z) ? 1 : 2);
  std::vector<CPt> q(n);
  for (size_t i = 0; i < n; i++) q[i] = ax == 0 ? CPt{f.p[i].y, f.p[i].z} : ax == 1 ? CPt{f.p[i].z, f.p[i].x} : CPt{f.p[i].x, f.p[i].y};
  double a2 = 0;
  for (size_t i = 0; i < n; i++) a2 += ccross(q[i], q[(i + 1) % n]);
  bool convex = true;
  for (size_t i = 0; i < n && convex; i++) {
    double c = ccross(q[(i + 1) % n] - q[i], q[(i + 2) % n] - q[(i + 1) % n]);
    if (c * a2 < -1e-12) convex = false;
  }
  if (convex) {
    for (size_t i = 1; i + 1 < n; i++) push(f.p[0], f.p[i], f.p[i + 1]);
    return;
  }
  std::vector<size_t> idx(n);
  for (size_t i = 0; i < n; i++) idx[i] = i;
  double sg = a2 > 0 ? 1 : -1;
  size_t guard = 0;
  while (idx.size() > 3 && guard++ < n * n) {
    bool cut = false;
    for (size_t k = 0; k < idx.size(); k++) {
      size_t i0 = idx[(k + idx.size() - 1) % idx.size()], i1 = idx[k], i2 = idx[(k + 1) % idx.size()];
      if (ccross(q[i1] - q[i0], q[i2] - q[i1]) * sg <= 1e-14) continue;   // un vértice hacia dentro
      bool inside = false;
      for (size_t j : idx) {
        if (j == i0 || j == i1 || j == i2) continue;
        double c0 = ccross(q[i1] - q[i0], q[j] - q[i0]) * sg, c1 = ccross(q[i2] - q[i1], q[j] - q[i1]) * sg, c2 = ccross(q[i0] - q[i2], q[j] - q[i2]) * sg;
        if (c0 >= 0 && c1 >= 0 && c2 >= 0) { inside = true; break; }
      }
      if (inside) continue;
      push(f.p[i0], f.p[i1], f.p[i2]);
      idx.erase(idx.begin() + (long)k);
      cut = true;
      break;
    }
    if (!cut) break;
  }
  if (idx.size() == 3) push(f.p[idx[0]], f.p[idx[1]], f.p[idx[2]]);
}
// Las unidades de un STL (no las dice: casi siempre milímetros, las de las impresoras 3D).
inline double stl_unit_m(const std::string& u0) {
  std::string u = fold(trim(u0));
  if (u == "m" || u == "metros" || u == "meters") return 1;
  if (u == "cm") return 0.01;
  if (u == "in" || u == "inch" || u == "inches" || u == "pulgadas") return 0.0254;
  if (u == "ft" || u == "feet" || u == "pies") return 0.3048;
  return 0.001;
}
// Cómo se mete un STL en un plano: sus unidades, en qué vistas (una malla por vista, una al lado de
// otra), dónde (la esquina de abajo a la izquierda; keep: donde dice el archivo), a qué cota, en qué
// capa, con qué nombre BIM, material y color, y si sus sólidos van juntos en una malla (merge).
struct StlImport {
  std::string units = "mm";
  std::vector<int> views{MV_TOP};
  CPt at{0, 0};
  double z = 0, gap = -1;
  bool keep = false, merge = true;
  std::string layer = "STL", name, mat;
  int color = 256;
};
inline bool cad_add_stl(CadPlan& pl, const std::vector<StlSolid>& in, const StlImport& o, std::vector<int>& ids, std::string& err) {
  std::vector<StlSolid> ss;
  if (o.merge && in.size() > 1) {
    StlSolid all;
    all.name = in[0].name;
    for (auto& s : in) all.m.insert(all.m.end(), s.m.begin(), s.m.end());
    ss.push_back(std::move(all));
  } else ss = in;
  size_t total = 0;
  for (auto& s : ss) total += s.m.size() / 3 * o.views.size();
  if (total > 2000000) { err = "STL: too many triangles (" + std::to_string(total) + ")"; return false; }
  if (!total) { err = "STL: no triangles"; return false; }
  double k = stl_unit_m(o.units) / pl.unit_m();
  CPt cur = o.at;
  int color = o.color;
  if (!o.layer.empty()) pl.ensure(o.layer, 30);
  for (auto& s : ss) {
    std::vector<CP3> m;
    m.reserve(s.m.size() / 3 * 3);
    for (size_t i = 0; i + 2 < s.m.size(); i += 3)
      for (int j = 0; j < 3; j++) m.push_back({s.m[i + (size_t)j].x * k, s.m[i + (size_t)j].y * k, s.m[i + (size_t)j].z * k});
    V3 lo{1e300, 1e300, 1e300}, hi{-1e300, -1e300, -1e300};
    for (auto& q : m) {
      lo = {std::min(lo.x, q.x), std::min(lo.y, q.y), std::min(lo.z, q.z)};
      hi = {std::max(hi.x, q.x), std::max(hi.y, q.y), std::max(hi.z, q.z)};
    }
    if (!o.keep)   // desde su esquina: x, y y z desde 0
      for (auto& q : m) { q.x -= lo.x; q.y -= lo.y; q.z -= lo.z; }
    double gap = o.gap >= 0 ? o.gap : std::max({hi.x - lo.x, hi.y - lo.y, hi.z - lo.z}) * 0.25;
    for (int v : o.views) {
      CadEnt x;
      x.type = CE_MESH;
      x.layer = o.layer.empty() ? pl.cur : o.layer;
      x.color = color;
      x.view = std::max(0, std::min(MV_N - 1, v));
      x.bim = o.name.empty() ? s.name : o.name;
      x.text = s.name;
      if (cad_mat_index(o.mat) >= 0) x.mat = o.mat;
      x.m = m;
      if (x.view == MV_TOP) {
        x.elev = o.z;
        if (!o.keep)
          for (auto& q : x.m) { q.x += cur.x; q.y += cur.y; }
      }
      mesh_build(x, cur);
      CBox b;
      for (auto& q : x.p) b.add(q);
      ids.push_back(pl.add(x));
      if (b.ok()) cur.x = b.x1 + gap;
    }
    if (o.keep) cur.x = o.at.x;
  }
  return true;
}
''';
