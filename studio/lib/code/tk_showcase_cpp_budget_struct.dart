part of 'tk_examples.dart';

// El cálculo de estructuras del plano (Presupuestos de obra, C++), como el de ERPSqlite
// (lib/cad/frame2d.dart y structure.dart): pórticos planos por el método de rigidez, con
// apoyos, rótulas, cargas puntuales y repartidas, y sus diagramas de axiles, cortantes y
// flectores, la deformada y las reacciones. Va entre el modelo del plano y su vista.

const _budgetStruct = r'''
namespace pb {
// ---- cálculo de pórticos planos por el método de rigidez (de erp-sqlite: lib/cad/frame2d.dart)
// Barras con nudos rígidos o con rótula; isostáticas e hiperestáticas; las inestables se detectan.
// Unidades: m, kN, kN·m y kN/m² (el módulo elástico).
struct FrNode {
  double x = 0, y = 0;
  bool fixX = false, fixY = false, fixR = false, hinge = false;
  double px = 0, py = 0, pm = 0;   // cargas en el nudo (kN, kN, kN·m antihorario)
  double ux = 0, uy = 0, rz = 0;   // movimientos
  double rx = 0, ry = 0, rm = 0;   // reacciones
  bool supported() const { return fixX || fixY || fixR; }
};
// Carga repartida lineal de a a b metros desde el nudo inicial (componentes globales, kN/m).
struct FrLoad { double a, b, qxa, qya, qxb, qyb; };
struct FrSample { double x, n, v, m, dx, dy; };
struct FrMember {
  int i = 0, j = 0;
  double e = 0, area = 0, inertia = 0;
  int tag = 0;   // el objeto del plano
  std::vector<FrLoad> loads;
  bool relI = false, relJ = false;
  double length = 0, c = 1, s = 0;
  double end[6] = {0, 0, 0, 0, 0, 0};    // fuerzas de los nudos sobre la barra (N1 V1 M1 N2 V2 M2, locales)
  double disp[6] = {0, 0, 0, 0, 0, 0};   // movimientos locales de sus extremos
  std::vector<FrSample> samples;
  struct LL { double a, b, qxa, qxb, qya, qyb; };
  std::vector<LL> local() const {
    std::vector<LL> o;
    for (auto& l : loads) o.push_back({l.a, l.b, c * l.qxa + s * l.qya, c * l.qxb + s * l.qyb, -s * l.qxa + c * l.qya, -s * l.qxb + c * l.qyb});
    return o;
  }
  // N > 0 tracción; M > 0 tracciona la cara de −y.
  void forces_at(double x, double& n, double& v, double& m) const {
    double qx = 0, qy = 0, mq = 0;
    for (auto& L : local()) {
      if (x <= L.a || L.b <= L.a) continue;
      double u = std::min(x, L.b) - L.a, big = x - L.a, len = L.b - L.a;
      double kx = (L.qxb - L.qxa) / len, ky = (L.qyb - L.qya) / len;
      qx += L.qxa * u + kx * u * u / 2;
      qy += L.qya * u + ky * u * u / 2;
      mq += L.qya * (big * u - u * u / 2) + ky * (big * u * u / 2 - u * u * u / 3);
    }
    n = -(end[0] + qx);
    v = end[1] + qy;
    m = -end[2] + x * end[1] + mq;
  }
  double maxof(int k) const {   // 0 N, 1 V, 2 M: el de mayor valor absoluto, con su signo
    double best = 0;
    for (auto& q : samples) {
      double f = k == 0 ? q.n : k == 1 ? q.v : q.m;
      if (std::fabs(f) > std::fabs(best)) best = f;
    }
    return best;
  }
  double minN() const { double r = 0; for (auto& q : samples) r = std::min(r, q.n); return r; }
  double maxN() const { double r = 0; for (auto& q : samples) r = std::max(r, q.n); return r; }
};
struct Frame2d {
  std::vector<FrNode> nodes;
  std::vector<FrMember> members;
  int degree = 0;
  std::string error;   // vacío: calculada
  using M6 = std::array<std::array<double, 6>, 6>;
  using V6 = std::array<double, 6>;
  static M6 k_local(const FrMember& m) {
    double l = m.length, ea = m.e * m.area / l, ei = m.e * m.inertia;
    double a = 12 * ei / (l * l * l), b = 6 * ei / (l * l), c4 = 4 * ei / l, c2 = 2 * ei / l;
    return M6{{{ea, 0, 0, -ea, 0, 0}, {0, a, b, 0, -a, b}, {0, b, c4, 0, -b, c2}, {-ea, 0, 0, ea, 0, 0}, {0, -a, -b, 0, a, -b}, {0, b, c2, 0, -b, c4}}};
  }
  static V6 f_local(const FrMember& m) {
    static const double g[5][2] = {{-0.9061798459386640, 0.2369268850561891}, {-0.5384693101056831, 0.4786286704993665}, {0.0, 0.5688888888888889},
                                   {0.5384693101056831, 0.4786286704993665}, {0.9061798459386640, 0.2369268850561891}};
    V6 f{};
    double l = m.length;
    for (auto& L : m.local()) {
      if (L.b <= L.a) continue;
      double half = (L.b - L.a) / 2, mid = (L.a + L.b) / 2;
      for (auto& gw : g) {
        double t = mid + gw[0] * half, k = (t - L.a) / (L.b - L.a), x = t / l;
        double qx = L.qxa + (L.qxb - L.qxa) * k, qy = L.qya + (L.qyb - L.qya) * k, ww = gw[1] * half;
        f[0] += ww * qx * (1 - x);
        f[3] += ww * qx * x;
        f[1] += ww * qy * (1 - 3 * x * x + 2 * x * x * x);
        f[2] += ww * qy * l * (x - 2 * x * x + x * x * x);
        f[4] += ww * qy * (3 * x * x - 2 * x * x * x);
        f[5] += ww * qy * l * (-x * x + x * x * x);
      }
    }
    return f;
  }
  static std::vector<int> released(const FrMember& m) {
    std::vector<int> r;
    if (m.relI) r.push_back(2);
    if (m.relJ) r.push_back(5);
    return r;
  }
  static void condense(M6& k, V6& f, const std::vector<int>& rel) {
    for (int r : rel) {
      double krr = k[r][r];
      if (std::fabs(krr) < 1e-18) continue;
      for (int p = 0; p < 6; p++) {
        if (p == r) continue;
        double kpr = k[p][r];
        if (kpr == 0) continue;
        for (int q = 0; q < 6; q++)
          if (q != r) k[p][q] -= kpr * k[r][q] / krr;
        f[p] -= kpr * f[r] / krr;
      }
      for (int q = 0; q < 6; q++) k[r][q] = k[q][r] = 0;
      f[r] = 0;
    }
  }
  static V6 to_local(const FrMember& m, const V6& g) {
    double c = m.c, s = m.s;
    return V6{c * g[0] + s * g[1], -s * g[0] + c * g[1], g[2], c * g[3] + s * g[4], -s * g[3] + c * g[4], g[5]};
  }
  static V6 to_global(const FrMember& m, const V6& l) {
    double c = m.c, s = m.s;
    return V6{c * l[0] - s * l[1], s * l[0] + c * l[1], l[2], c * l[3] - s * l[4], s * l[3] + c * l[4], l[5]};
  }
  // Gauss con pivote parcial; sin pivote suficiente, la estructura es un mecanismo.
  static bool gauss(std::vector<std::vector<double>>& a, std::vector<double>& b, std::vector<double>& x) {
    size_t n = b.size();
    double scale = 0;
    for (size_t i = 0; i < n; i++) scale = std::max(scale, std::fabs(a[i][i]));
    double tol = std::max(scale, 1e-30) * 1e-11;
    for (size_t c = 0; c < n; c++) {
      size_t p = c;
      for (size_t r = c + 1; r < n; r++)
        if (std::fabs(a[r][c]) > std::fabs(a[p][c])) p = r;
      if (std::fabs(a[p][c]) < tol) return false;
      if (p != c) { std::swap(a[p], a[c]); std::swap(b[p], b[c]); }
      for (size_t r = c + 1; r < n; r++) {
        double f = a[r][c] / a[c][c];
        if (f == 0) continue;
        for (size_t k = c; k < n; k++) a[r][k] -= f * a[c][k];
        b[r] -= f * b[c];
      }
    }
    x.assign(n, 0);
    for (size_t r = n; r-- > 0;) {
      double s = b[r];
      for (size_t k = r + 1; k < n; k++) s -= a[r][k] * x[k];
      x[r] = s / a[r][r];
    }
    return true;
  }
  // Movimientos, reacciones, esfuerzos y diagramas (steps tramos por barra). false: no se sostiene (error dice por qué).
  bool solve(int steps = 24);
};

inline bool Frame2d::solve(int steps) {
  error.clear();
  if (members.empty()) { error = tx::ST_E_NOBARS; return false; }
  size_t n = nodes.size(), dofs = 3 * n;
  std::vector<std::vector<double>> kg(dofs, std::vector<double>(dofs, 0));
  std::vector<double> fg(dofs, 0);
  for (size_t i = 0; i < n; i++) { fg[3 * i] = nodes[i].px; fg[3 * i + 1] = nodes[i].py; fg[3 * i + 2] = nodes[i].pm; }
  for (auto& m : members) { m.relI = nodes[m.i].hinge; m.relJ = nodes[m.j].hinge; }
  std::vector<std::pair<M6, V6>> mats;
  for (auto& m : members) {
    const FrNode &a = nodes[m.i], &b = nodes[m.j];
    double dx = b.x - a.x, dy = b.y - a.y;
    m.length = std::sqrt(dx * dx + dy * dy);
    if (m.length < 1e-9) { error = tx::ST_E_ZERO; return false; }
    m.c = dx / m.length;
    m.s = dy / m.length;
    M6 k = k_local(m);
    V6 f = f_local(m);
    condense(k, f, released(m));
    mats.push_back({k, f});
    int idx[6] = {3 * m.i, 3 * m.i + 1, 3 * m.i + 2, 3 * m.j, 3 * m.j + 1, 3 * m.j + 2};
    M6 kt{};
    for (int q = 0; q < 6; q++) {   // Kg = Tᵀ k T, columna a columna
      V6 e{};
      e[q] = 1;
      V6 col = to_local(m, e), kl{};
      for (int p = 0; p < 6; p++)
        for (int r = 0; r < 6; r++) kl[p] += k[p][r] * col[r];
      V6 g = to_global(m, kl);
      for (int p = 0; p < 6; p++) kt[p][q] = g[p];
    }
    V6 fgl = to_global(m, f);
    for (int p = 0; p < 6; p++) {
      fg[idx[p]] += fgl[p];
      for (int q = 0; q < 6; q++) kg[idx[p]][idx[q]] += kt[p][q];
    }
  }
  // los grados de libertad impedidos por los apoyos y los giros de nudos con todas las barras en rótula
  std::vector<bool> fixed(dofs, false);
  std::vector<int> attached(n, 0);
  for (auto& m : members) { attached[m.i]++; attached[m.j]++; }
  int trivial = 0, restraints = 0, releases = 0, used = 0;
  for (size_t i = 0; i < n; i++) {
    const FrNode& nd = nodes[i];
    if (!attached[i]) { fixed[3 * i] = fixed[3 * i + 1] = fixed[3 * i + 2] = true; continue; }
    used++;
    fixed[3 * i] = nd.fixX;
    fixed[3 * i + 1] = nd.fixY;
    fixed[3 * i + 2] = nd.fixR;
    restraints += (nd.fixX ? 1 : 0) + (nd.fixY ? 1 : 0) + (nd.fixR ? 1 : 0);
    if (nd.hinge) {
      releases += attached[i];
      if (!nd.fixR) { fixed[3 * i + 2] = true; trivial++; }
    }
  }
  degree = 3 * (int)members.size() - releases + restraints - (3 * used - trivial);
  std::vector<size_t> fr;
  for (size_t d = 0; d < dofs; d++)
    if (!fixed[d]) fr.push_back(d);
  std::vector<double> u(dofs, 0);
  if (!fr.empty()) {
    std::vector<std::vector<double>> a(fr.size(), std::vector<double>(fr.size()));
    std::vector<double> rhs(fr.size()), x;
    for (size_t p = 0; p < fr.size(); p++) {
      rhs[p] = fg[fr[p]];
      for (size_t q = 0; q < fr.size(); q++) a[p][q] = kg[fr[p]][fr[q]];
    }
    if (!gauss(a, rhs, x)) { error = tx::ST_E_UNSTABLE; return false; }
    for (size_t k = 0; k < fr.size(); k++) u[fr[k]] = x[k];
  }
  for (size_t i = 0; i < n; i++) {
    FrNode& nd = nodes[i];
    nd.ux = u[3 * i]; nd.uy = u[3 * i + 1]; nd.rz = u[3 * i + 2];
    nd.rx = nd.ry = nd.rm = 0;
    if (!nd.supported() || !attached[i]) continue;
    auto r = [&](size_t d) { double s = -fg[d]; for (size_t q = 0; q < dofs; q++) s += kg[d][q] * u[q]; return s; };
    if (nd.fixX) nd.rx = r(3 * i);
    if (nd.fixY) nd.ry = r(3 * i + 1);
    if (nd.fixR && !nd.hinge) nd.rm = r(3 * i + 2);
  }
  for (size_t mi = 0; mi < members.size(); mi++) {
    FrMember& m = members[mi];
    const M6& k = mats[mi].first;
    const V6& f = mats[mi].second;
    V6 ug{u[3 * m.i], u[3 * m.i + 1], u[3 * m.i + 2], u[3 * m.j], u[3 * m.j + 1], u[3 * m.j + 2]};
    V6 d = to_local(m, ug);
    for (int p = 0; p < 6; p++) {
      double s = 0;
      for (int q = 0; q < 6; q++) s += k[p][q] * d[q];
      m.end[p] = s - f[p];
    }
    std::vector<int> rel = released(m);
    if (!rel.empty()) {   // los giros propios en los extremos con rótula
      M6 kf = k_local(m);
      V6 ff = f_local(m);
      std::vector<std::vector<double>> a(rel.size(), std::vector<double>(rel.size()));
      std::vector<double> rhs(rel.size()), th;
      for (size_t p = 0; p < rel.size(); p++) {
        double s = ff[rel[p]];
        for (int q = 0; q < 6; q++)
          if (std::find(rel.begin(), rel.end(), q) == rel.end()) s -= kf[rel[p]][q] * d[q];
        rhs[p] = s;
        for (size_t q = 0; q < rel.size(); q++) a[p][q] = kf[rel[p]][rel[q]];
      }
      if (gauss(a, rhs, th))
        for (size_t p = 0; p < rel.size(); p++) d[rel[p]] = th[p];
    }
    for (int p = 0; p < 6; p++) m.disp[p] = d[p];
    // esfuerzos y deformada a lo largo de la barra
    double l = m.length, ei = m.e * m.inertia;
    std::vector<double> xs;
    for (int s2 = 0; s2 <= steps; s2++) xs.push_back(l * s2 / steps);
    for (auto& L : m.loads) { if (L.a > 0 && L.a < l) xs.push_back(L.a); if (L.b > 0 && L.b < l) xs.push_back(L.b); }
    std::sort(xs.begin(), xs.end());
    xs.erase(std::unique(xs.begin(), xs.end(), [](double a2, double b2) { return std::fabs(a2 - b2) < 1e-12; }), xs.end());
    std::vector<double> N(xs.size()), V(xs.size()), Mm(xs.size()), th(xs.size(), d[2]), v(xs.size(), d[1]);
    for (size_t q = 0; q < xs.size(); q++) m.forces_at(xs[q], N[q], V[q], Mm[q]);
    for (size_t q = 1; q < xs.size(); q++) {   // v'' = M/EI desde el extremo inicial; el error se reparte para cerrar en el final
      double h = xs[q] - xs[q - 1];
      th[q] = th[q - 1] + h * (Mm[q - 1] + Mm[q]) / (2 * ei);
      v[q] = v[q - 1] + h * (th[q - 1] + th[q]) / 2;
    }
    double err = v.back() - d[4];
    m.samples.clear();
    for (size_t q = 0; q < xs.size(); q++) {
      double t = l == 0 ? 0 : xs[q] / l, ul = d[0] + (d[3] - d[0]) * t, vl = v[q] - err * t;
      m.samples.push_back({xs[q], N[q], V[q], Mm[q], m.c * ul - m.s * vl, m.s * ul + m.c * vl});
    }
  }
  return true;
}

// ---- las secciones: «EST 30x30» (b × h en cm; también mm, m o in) con el módulo de la obra, o un perfil de
// acero S275 (E = 210 GPa): IPE, HEB, UPN (tabla), SHS b×t, RHS h×b×t, CHS d×t, L b×t y 2L b×t (en mm). Un número delante
// (2…9) pone esos perfiles juntos, separados y unidos con presillas, como los cordones de un puente de paneles:
// «EST 4UPN100», «EST 2IPE80».
struct StSection {
  bool ok = false, steel = false;
  std::string name;
  double A = 0, I = 0, W = 0, i = 0;   // m², m⁴, m³ y el radio de giro menor (m, para el pandeo)
  double E = 0, fy = 0;                // kN/m²
};
inline StSection st_section(const std::string& layer, double e_gpa) {
  StSection s;
  std::string t = layer;
  size_t k = 0;
  while (k < t.size() && t[k] == ' ') k++;
  if (t.size() < k + 3 || std::toupper((unsigned char)t[k]) != 'E' || std::toupper((unsigned char)t[k + 1]) != 'S' || std::toupper((unsigned char)t[k + 2]) != 'T') return s;
  t = t.substr(k + 3);
  if (!t.empty() && std::isalpha((unsigned char)t[0])) return s;   // «ESTE», «ESTRUCTURA»…: no es una capa de sección
  std::string u;
  for (char c : t)
    if (c != ' ' && c != '-') u += (char)std::toupper((unsigned char)c);
  if (u.empty()) return s;
  for (auto& c : u) if (c == ',') c = '.';
  // los números de «100X5», «300X500MM»…
  std::vector<double> v;
  std::string unit, pre;
  int mult = 1;   // los perfiles iguales que van juntos (4UPN100: cuatro UPN 100)
  {
    size_t i = 0;
    static const char* const multi[] = {"IPE", "HEB", "UPN", "SHS", "RHS", "CHS"};
    if (u.compare(0, 2, "2L") == 0) { pre = "2L"; i = 2; }   // dos angulares
    else if (u.size() > 4 && u[0] >= '2' && u[0] <= '9')
      for (auto m : multi)
        if (u.compare(1, 3, m) == 0) { mult = u[0] - '0'; i = 1; break; }
    while (i < u.size() && std::isalpha((unsigned char)u[i])) pre += u[i++];
    while (i < u.size()) {
      size_t j = i;
      while (j < u.size() && (std::isdigit((unsigned char)u[j]) || u[j] == '.')) j++;
      if (j == i) break;
      double x = 0;
      num(u.substr(i, j - i), x);
      v.push_back(x);
      i = j;
      if (i < u.size() && (u[i] == 'X' || u[i] == '*' || (unsigned char)u[i] == 0xC3)) {   // x, * o ×
        if ((unsigned char)u[i] == 0xC3) i += 2; else i++;
        continue;
      }
      unit = u.substr(i);
      break;
    }
  }
  const double fy = 275e3, Es = 210e6;
  auto steel = [&](double A_cm2, double I_cm4, double W_cm3, double i_cm) {
    s.ok = A_cm2 > 0 && I_cm4 > 0;
    s.steel = true;
    s.A = A_cm2 * 1e-4; s.I = I_cm4 * 1e-8; s.W = W_cm3 * 1e-6; s.i = i_cm * 1e-2;
    s.E = Es; s.fy = fy;
  };
  struct Row { int h; double A, I, W, iz; };
  static const Row ipe[] = {{80, 7.64, 80.1, 20.0, 1.05}, {100, 10.3, 171, 34.2, 1.24}, {120, 13.2, 318, 53.0, 1.45}, {140, 16.4, 541, 77.3, 1.65},
                            {160, 20.1, 869, 109, 1.84}, {180, 23.9, 1317, 146, 2.05}, {200, 28.5, 1943, 194, 2.24}, {220, 33.4, 2772, 252, 2.48},
                            {240, 39.1, 3892, 324, 2.69}, {270, 45.9, 5790, 429, 3.02}, {300, 53.8, 8356, 557, 3.35}, {330, 62.6, 11770, 713, 3.55},
                            {360, 72.7, 16270, 904, 3.79}, {400, 84.5, 23130, 1160, 3.95}, {450, 98.8, 33740, 1500, 4.12}, {500, 116, 48200, 1930, 4.31}};
  static const Row heb[] = {{100, 26.0, 450, 89.9, 2.53}, {120, 34.0, 864, 144, 3.06}, {140, 43.0, 1509, 216, 3.58}, {160, 54.3, 2492, 311, 4.05},
                            {180, 65.3, 3831, 426, 4.57}, {200, 78.1, 5696, 570, 5.07}, {220, 91.0, 8091, 736, 5.59}, {240, 106, 11260, 938, 6.08},
                            {260, 118, 14920, 1150, 6.58}, {280, 131, 19270, 1380, 7.09}, {300, 149, 25170, 1680, 7.58}};
  static const Row upn[] = {{80, 11.0, 106, 26.5, 1.33}, {100, 13.5, 206, 41.2, 1.47}, {120, 17.0, 364, 60.7, 1.59}, {140, 20.4, 605, 86.4, 1.75},
                            {160, 24.0, 925, 116, 1.89}, {180, 28.0, 1350, 150, 2.02}, {200, 32.2, 1910, 191, 2.14}};
  auto table = [&](const Row* r, size_t n) {
    if (v.size() != 1) return;
    for (size_t q = 0; q < n; q++)
      if (r[q].h == (int)std::lround(v[0])) { steel(r[q].A, r[q].I, r[q].W, r[q].iz); return; }
  };
  auto cm = [](double mm) { return mm / 10; };
  if (pre == "IPE") table(ipe, sizeof ipe / sizeof *ipe);
  else if (pre == "HEB" || pre == "HE" ) { if (pre == "HEB" || unit == "B") table(heb, sizeof heb / sizeof *heb); }
  else if (pre == "UPN") table(upn, sizeof upn / sizeof *upn);
  else if ((pre == "SHS" && v.size() == 2) || (pre == "RHS" && v.size() == 3)) {   // tubo cuadrado o rectangular
    double h = cm(v[0]), b = cm(pre == "SHS" ? v[0] : v[1]), e = cm(v.back());
    if (e * 2 < std::min(h, b)) {
      double A = h * b - (h - 2 * e) * (b - 2 * e);
      double Iy = (b * h * h * h - (b - 2 * e) * std::pow(h - 2 * e, 3)) / 12, Iz = (h * b * b * b - (h - 2 * e) * std::pow(b - 2 * e, 3)) / 12;
      steel(A, Iy, 2 * Iy / h, std::sqrt(std::min(Iy, Iz) / A));
    }
  } else if (pre == "CHS" && v.size() == 2) {   // tubo redondo
    double d = cm(v[0]), e = cm(v[1]);
    if (e * 2 < d) {
      double A = CAD_PI * (d * d - std::pow(d - 2 * e, 2)) / 4, I = CAD_PI * (std::pow(d, 4) - std::pow(d - 2 * e, 4)) / 64;
      steel(A, I, 2 * I / d, std::sqrt(I / A));
    }
  } else if ((pre == "L" || pre == "2L") && v.size() == 2) {   // angular de lados iguales (2L: dos, espalda con espalda)
    double b = cm(v[0]), e = cm(v[1]);
    if (e < b) {
      double A = e * (2 * b - e), yb = (b * b + b * e - e * e) / (2 * (2 * b - e));
      double I = (e * b * b * b + (b - e) * e * e * e) / 3 - A * yb * yb;
      double iv = std::sqrt(I / A) * 0.64;   // el eje débil de un angular: ~0,64 del radio respecto a sus lados
      if (pre == "2L") steel(2 * A, 2 * I, 2 * I / (b - yb), std::sqrt(I / A));
      else steel(A, I, I / (b - yb), iv);
    }
  } else if (pre.empty() && v.size() == 2) {   // hormigón (o madera): b × h
    double f = unit == "MM" ? 0.1 : unit == "M" ? 100 : unit == "IN" ? 2.54 : 1;
    double b = v[0] * f, h = v[1] * f;
    if (b > 0 && h > 0) {
      s.ok = true;
      s.A = b * h * 1e-4;
      s.I = b * h * h * h / 12 * 1e-8;
      s.W = b * h * h / 6 * 1e-6;
      s.i = std::sqrt(std::min(b * b, h * h) / 12) * 1e-2;
      s.E = e_gpa * 1e6;
    }
  }
  // varios perfiles juntos van separados y unidos con presillas (como los cordones de un puente de paneles): pandean
  // con el radio de giro del eje fuerte de cada perfil, no con el del eje débil
  if (s.ok && mult > 1 && s.steel) { s.A *= mult; s.I *= mult; s.W *= mult; s.i = std::sqrt(s.I / s.A); }
  if (s.ok) s.name = (pre.empty() ? "" : pre) + t.substr(t.find_first_not_of(' ') == std::string::npos ? 0 : t.find_first_not_of(' ') + pre.size());
  if (s.ok) {   // el nombre tal y como se escribió, sin «EST »
    size_t a = layer.find_first_not_of(' ');
    std::string n = layer.substr(a + 3);
    size_t b = n.find_first_not_of(' ');
    s.name = b == std::string::npos ? n : n.substr(b);
  }
  return s;
}

// ---- el cálculo de la estructura del plano
struct StBar { int id = 0; std::string layer; StSection sec; };
struct StResult {
  Frame2d f;
  std::vector<StBar> bars;   // una por barra del cálculo (tag)
  double u = 1;              // metros por unidad del plano
  int drawn = 0;             // las barras dibujadas (antes de partirlas por los nudos)
  std::vector<std::string> warnings;
  bool ok() const { return f.error.empty(); }
  std::string classification() const {
    if (!ok() || f.degree < 0) return tx::ST_UNSTABLE;
    if (f.degree == 0) return tx::ST_ISO;
    return fmt(tx::ST_HYPER, {std::to_string(f.degree)});
  }
  // La comprobación de una barra de acero (S275, γM = 1,05): tracción o pandeo (curva b) más flexión. 0: sin comprobar.
  double ratio(size_t k, double* chi_out = nullptr) const {
    const FrMember& m = f.members[k];
    const StSection& s = bars[m.tag].sec;
    if (!s.steel || s.A <= 0) return 0;
    double npl = s.A * s.fy / 1.05, chi = 1;
    if (s.i > 0) {
      double lam = m.length / s.i / (CAD_PI * std::sqrt(s.E / s.fy));
      double phi = 0.5 * (1 + 0.34 * (lam - 0.2) + lam * lam);
      chi = std::min(1.0, 1 / (phi + std::sqrt(std::max(0.0, phi * phi - lam * lam))));
    }
    if (chi_out) *chi_out = chi;
    double mpl = s.W * s.fy / 1.05, r = 0;
    for (auto& q : m.samples) {
      double rn = q.n >= 0 ? q.n / npl : -q.n / (chi * npl);
      r = std::max(r, rn + (mpl > 0 ? std::fabs(q.m) / mpl : 0));
    }
    return r;
  }
};
inline std::string st_at(CPt p, double u) { return plain(p.x * u, 2) + ", " + plain(p.y * u, 2); }
// Cruce propio de dos segmentos (no en sus extremos).
inline bool st_cross(CPt a, CPt b, CPt c, CPt d, CPt& o) {
  CPt r = b - a, s = d - c;
  double den = ccross(r, s);
  if (std::fabs(den) < 1e-12) return false;
  double t = ccross(c - a, s) / den, w = ccross(c - a, r) / den;
  if (t <= 1e-9 || t >= 1 - 1e-9 || w <= 1e-9 || w >= 1 - 1e-9) return false;
  o = a + r * t;
  return true;
}
inline CPt st_dir(const std::string& d) {
  if (d == "up") return {0, 1};
  if (d == "left") return {-1, 0};
  if (d == "right") return {1, 0};
  return {0, -1};
}
inline std::shared_ptr<StResult> cad_struct_run(const CadPlan& pl) {
  auto r = std::make_shared<StResult>();
  double u = pl.unit_m(), tol = 0.005;
  r->u = u;
  const CadStruct& st = pl.st;
  struct Seg { CPt a, b; int tag; };
  std::vector<Seg> segs;
  for (auto& x : pl.e) {
    if (x.type != CE_LINE && x.type != CE_PLINE) continue;
    StSection sec = st_section(x.layer, st.e);
    if (!sec.ok || x.p.size() < 2) continue;
    r->bars.push_back({x.id, x.layer, sec});
    int tag = (int)r->bars.size() - 1;
    for (size_t k = 0; k + 1 < x.p.size(); k++) segs.push_back({x.p[k] * u, x.p[k + 1] * u, tag});
    if (x.type == CE_PLINE && x.closed && x.p.size() > 2) segs.push_back({x.p.back() * u, x.p[0] * u, tag});
  }
  segs.erase(std::remove_if(segs.begin(), segs.end(), [&](const Seg& g) { return cdist(g.a, g.b) < tol; }), segs.end());
  r->drawn = (int)segs.size();
  if (segs.empty()) { r->f.error = tx::ST_E_NOBARS; return r; }
  std::vector<CPt> marks;
  for (auto& g : segs) { marks.push_back(g.a); marks.push_back(g.b); }
  for (auto& q : st.sup) marks.push_back(q.p * u);
  for (auto& q : st.hin) marks.push_back(q * u);
  for (auto& q : st.pl) marks.push_back(q.p * u);
  for (size_t a = 0; a < segs.size(); a++)
    for (size_t b = a + 1; b < segs.size(); b++) {
      CPt o;
      if (st_cross(segs[a].a, segs[a].b, segs[b].a, segs[b].b, o)) marks.push_back(o);
    }
  auto& nodes = r->f.nodes;
  auto find = [&](CPt p) { for (size_t i = 0; i < nodes.size(); i++) if (std::hypot(nodes[i].x - p.x, nodes[i].y - p.y) < tol) return (int)i; return -1; };
  auto at = [&](CPt p) { int i = find(p); if (i >= 0) return i; FrNode n; n.x = p.x; n.y = p.y; nodes.push_back(n); return (int)nodes.size() - 1; };
  std::set<std::pair<int, int>> pairs;
  for (auto& g : segs) {
    CPt d = g.b - g.a;
    double len = std::hypot(d.x, d.y);
    std::vector<double> ts{0, 1};
    for (auto& c : marks) {
      double t = cdot(c - g.a, d) / (len * len);
      if (t * len <= tol || (1 - t) * len <= tol) continue;
      if (cdist(g.a + d * t, c) < tol) ts.push_back(t);
    }
    std::sort(ts.begin(), ts.end());
    for (size_t k = 0; k + 1 < ts.size(); k++) {
      if ((ts[k + 1] - ts[k]) * len < tol) continue;
      int a = at(g.a + d * ts[k]), b = at(g.a + d * ts[k + 1]);
      if (a == b || pairs.count({a, b}) || pairs.count({b, a})) continue;
      pairs.insert({a, b});
      FrMember m;
      m.i = a; m.j = b;
      const StSection& s = r->bars[g.tag].sec;
      m.e = s.E; m.area = s.A; m.inertia = s.I; m.tag = g.tag;
      r->f.members.push_back(m);
    }
  }
  for (auto& q : st.sup) {
    int i = find(q.p * u);
    if (i < 0) { r->warnings.push_back(fmt(tx::ST_W_SUP, {st_at(q.p, u)})); continue; }
    FrNode& n = nodes[i];
    if (q.t == "fixed") n.fixX = n.fixY = n.fixR = true;
    else if (q.t == "rollx") n.fixY = true;
    else if (q.t == "rolly") n.fixX = true;
    else n.fixX = n.fixY = true;
  }
  for (auto& q : st.hin) {
    int i = find(q * u);
    if (i < 0) r->warnings.push_back(fmt(tx::ST_W_HIN, {st_at(q, u)}));
    else nodes[i].hinge = true;
  }
  for (auto& q : st.pl) {
    int i = find(q.p * u);
    if (i < 0) { r->warnings.push_back(fmt(tx::ST_W_PL, {st_at(q.p, u)})); continue; }
    FrNode& n = nodes[i];
    if (q.d == "ccw") n.pm += q.v;
    else if (q.d == "cw") n.pm -= q.v;
    else { CPt v = st_dir(q.d); n.px += v.x * q.v; n.py += v.y * q.v; }
  }
  for (auto& L : st.dl) {
    CPt a = L.a * u, b = L.b * u, ld = b - a;
    double len2 = cdot(ld, ld);
    if (len2 < tol * tol) continue;
    double len = std::sqrt(len2);
    CPt dir = st_dir(L.d);
    bool used = false;
    for (auto& m : r->f.members) {
      CPt pi{nodes[m.i].x, nodes[m.i].y}, pj{nodes[m.j].x, nodes[m.j].y};
      auto off = [&](CPt p) { return std::fabs(ccross(p - a, ld)) / len; };
      if (off(pi) > tol || off(pj) > tol) continue;
      double ti = cdot(pi - a, ld) / len2, tj = cdot(pj - a, ld) / len2;
      double lo = std::max(0.0, std::min(ti, tj)), hi = std::min(1.0, std::max(ti, tj));
      if ((hi - lo) * len < tol) continue;
      used = true;
      auto q = [&](double t) { return L.q1 + (L.q2 - L.q1) * t; };
      double xa = cdist(a + ld * lo, pi), xb = cdist(a + ld * hi, pi), qa = q(lo), qb = q(hi);
      if (xa > xb) { std::swap(xa, xb); std::swap(qa, qb); }
      m.loads.push_back({xa, xb, dir.x * qa, dir.y * qa, dir.x * qb, dir.y * qb});
    }
    if (!used) r->warnings.push_back(fmt(tx::ST_W_DL, {st_at(L.a, u)}));
  }
  r->f.solve();
  return r;
}

// ---- lo que se dibuja del cálculo (en unidades del plano): los apoyos, las cargas y los resultados.
// Lo usan la vista del plano y la API (que lo escribe en capas para las láminas).
struct StPrim {
  std::vector<CPt> p;
  int color = 7;
  bool closed = false;
  std::string text;   // si lleva texto, p[0] es su sitio
  double th = 0;
  double pri = 0;     // un rótulo con prioridad (> 0, el valor): si pisa a otro, se queda el mayor; con 0, siempre se pone
  double rot = 0;     // el giro del texto (grados)
};
// El sitio que ocupa un rótulo (aproximado: el ancho por el número de letras).
struct StBox { double x0, y0, x1, y1; };
inline StBox st_text_box(CPt p, const std::string& t, double th) {
  size_t n = 0;
  for (unsigned char c : t) if ((c & 0xC0) != 0x80) n++;
  return {p.x, p.y, p.x + n * th * 0.62, p.y + th * 1.25};
}
inline bool st_hits(const std::vector<StBox>& v, const StBox& b) {
  for (auto& q : v)
    if (b.x0 < q.x1 && b.x1 > q.x0 && b.y0 < q.y1 && b.y1 > q.y0) return true;
  return false;
}
// Quita los rótulos que se pisan: primero los fijos (pri 0) y los de [placed]; luego, de mayor a menor valor,
// cada uno solo si cabe. Las barras siguen con su color: los valores que faltan están en el cálculo.
inline void st_declutter(std::vector<StPrim>& o, std::vector<StBox>& placed) {
  std::vector<size_t> idx;
  for (size_t i = 0; i < o.size(); i++) {
    if (o[i].text.empty() || o[i].p.empty()) continue;
    if (o[i].pri > 0) idx.push_back(i);
    else placed.push_back(st_text_box(o[i].p[0], o[i].text, o[i].th));
  }
  std::stable_sort(idx.begin(), idx.end(), [&](size_t a, size_t b) { return o[a].pri > o[b].pri; });
  std::vector<char> drop(o.size(), 0);
  for (size_t i : idx) {
    StBox b = st_text_box(o[i].p[0], o[i].text, o[i].th);
    if (st_hits(placed, b)) drop[i] = 1;
    else placed.push_back(b);
  }
  size_t k = 0;
  for (size_t i = 0; i < o.size(); i++)
    if (!drop[i]) {
      if (k != i) o[k] = std::move(o[i]);   // (mover un vector sobre sí mismo lo vacía)
      k++;
    }
  o.resize(k);
}
enum StShow { SD_NONE, SD_N, SD_V, SD_M, SD_DEF, SD_REAC };
inline double st_size(const CadPlan& pl) {
  CBox b = cad_extents(pl);
  double d = b.ok() ? std::max(b.x1 - b.x0, b.y1 - b.y0) : 10 / pl.unit_m();
  return std::max(d, 1e-6) * 0.025;   // el tamaño de los símbolos
}
inline void st_arrow(std::vector<StPrim>& o, CPt from, CPt to, int color) {
  o.push_back({{from, to}, color});
  CPt d = to - from;
  double l = std::hypot(d.x, d.y);
  if (l < 1e-12) return;
  CPt e = d * (1 / l), n{-e.y, e.x};
  double h = std::min(l * 0.35, l);
  o.push_back({{to - e * h + n * (h * 0.4), to, to - e * h - n * (h * 0.4)}, color});
}
inline std::string st_num(double v) { return number(std::fabs(v) < 5e-4 ? 0 : v, std::fabs(v) >= 100 ? 0 : std::fabs(v) >= 10 ? 1 : 2, false); }
// Los apoyos, las rótulas y las cargas.
inline std::vector<StPrim> st_model_prims(const CadPlan& pl) {
  std::vector<StPrim> o;
  double s = st_size(pl), u = pl.unit_m();
  const int cs = 8, cl = 30;
  // Los rótulos de las cargas no se pisan: si uno cae sobre otro ya puesto, sube (lejos de su flecha) una fila.
  std::vector<StBox> boxes;
  auto label = [&](CPt p, CPt away, const std::string& txt, double th) {
    CPt q = p;
    for (int k = 0; k < 8; k++) {
      q = p + away * (k * th * 1.25);
      if (!st_hits(boxes, st_text_box(q, txt, th))) break;
    }
    boxes.push_back(st_text_box(q, txt, th));
    o.push_back({{q}, cl, false, txt, th});
  };
  for (auto& q : pl.st.sup) {
    CPt p = q.p;
    if (q.t == "fixed") {
      o.push_back({{{p.x - s, p.y}, {p.x + s, p.y}}, cs});
      for (int k = -2; k <= 2; k++) o.push_back({{{p.x + k * s * 0.45, p.y}, {p.x + k * s * 0.45 - s * 0.35, p.y - s * 0.4}}, cs});
    } else {
      CPt a{p.x - s * 0.6, p.y - s}, b{p.x + s * 0.6, p.y - s};
      if (q.t == "rolly") { a = {p.x - s, p.y - s * 0.6}; b = {p.x - s, p.y + s * 0.6}; }
      o.push_back({{p, a, b}, cs, true});
      if (q.t == "rollx") o.push_back({{{p.x - s * 0.8, p.y - s * 1.25}, {p.x + s * 0.8, p.y - s * 1.25}}, cs});
      else if (q.t == "rolly") o.push_back({{{p.x - s * 1.25, p.y - s * 0.8}, {p.x - s * 1.25, p.y + s * 0.8}}, cs});
      else for (int k = -1; k <= 1; k++) o.push_back({{{p.x + k * s * 0.5, p.y - s}, {p.x + k * s * 0.5 - s * 0.3, p.y - s * 1.35}}, cs});
    }
  }
  for (auto& q : pl.st.hin) {   // un círculo pequeño
    std::vector<CPt> c;
    for (int k = 0; k < 16; k++) c.push_back(polar(q, s * 0.3, k * 22.5));
    o.push_back({c, cs, true});
  }
  for (auto& q : pl.st.pl) {
    if (q.d == "ccw" || q.d == "cw") {   // un momento: un arco con su flecha
      std::vector<CPt> c;
      for (int k = 0; k <= 12; k++) c.push_back(polar(q.p, s * 1.2, 30 + k * 20));
      if (q.d == "cw") std::reverse(c.begin(), c.end());
      o.push_back({c, cl});
      st_arrow(o, c[c.size() - 2], c.back(), cl);
      o.push_back({{{q.p.x + s * 1.4, q.p.y + s * 1.2}}, cl, false, st_num(q.v) + " kN·m", s * 0.7});
      continue;
    }
    CPt d = st_dir(q.d);
    st_arrow(o, q.p - d * (s * 3), q.p, cl);
    CPt t = q.p - d * (s * 3.4);
    label({t.x + s * 0.3, t.y}, d * -1, st_num(q.v) + " kN", s * 0.7);
  }
  for (auto& L : pl.st.dl) {
    CPt d = st_dir(L.d), ld = L.b - L.a;
    double len = std::hypot(ld.x, ld.y);
    if (len < 1e-12) continue;
    double qm = std::max(std::fabs(L.q1), std::fabs(L.q2));
    if (qm <= 0) qm = 1;
    auto h = [&](double t) { return s * (1 + 1.5 * std::fabs(L.q1 + (L.q2 - L.q1) * t) / qm); };
    int n = std::max(2, std::min(16, (int)std::lround(len / (s * 2.5)) + 1));
    std::vector<CPt> top;
    for (int k = 0; k < n; k++) {
      double t = (double)k / (n - 1);
      CPt p = L.a + ld * t, from = p - d * h(t);
      st_arrow(o, from, p, cl);
      top.push_back(from);
    }
    o.push_back({top, cl});
    std::string v = L.q1 == L.q2 ? st_num(L.q1) : st_num(L.q1) + "–" + st_num(L.q2);
    CPt t = top[top.size() / 2] - d * (s * 0.6);
    label(t, d * -1, v + " kN/m", s * 0.7);
  }
  (void)u;
  return o;
}
// Un diagrama (N, V, M), la deformada o las reacciones, con la escala que cabe (o la pedida: unidades del plano por kN).
inline std::vector<StPrim> st_result_prims(const CadPlan& pl, const StResult& r, int what, double scale = 0) {
  std::vector<StPrim> o;
  if (!r.ok()) return o;
  double s = st_size(pl), u = r.u;
  const auto& F = r.f;
  if (what == SD_N || what == SD_V || what == SD_M) {
    double mx = 0;
    for (auto& m : F.members)
      for (auto& q : m.samples) mx = std::max(mx, std::fabs(what == SD_N ? q.n : what == SD_V ? q.v : q.m));
    if (mx < 1e-9) return o;
    double k = scale > 0 ? scale : s * 1.6 / mx;   // unidades del plano por kN (o kN·m)
    for (auto& m : F.members) {
      double lo = 1e300, hi = -1e300;
      for (auto& q : m.samples) { lo = std::min(lo, q.n); hi = std::max(hi, q.n); }
      if (what == SD_N && hi - lo <= mx * 0.02) {   // axil constante (cerchas): la barra en una banda de su color y el valor
        CPt a{F.nodes[m.i].x / u, F.nodes[m.i].y / u}, e{m.c, m.s}, n{-m.s, m.c};
        double nv = m.samples.empty() ? 0 : m.samples[m.samples.size() / 2].n, w = s * 0.22, l = m.length / u;
        if (std::fabs(nv) < mx * 1e-3) continue;
        int col = nv >= 0 ? 1 : 5;
        CPt b = a + e * l;
        o.push_back({{a + n * w, b + n * w, b - n * w, a - n * w}, col, true});
        CPt mid = a + e * (l / 2) + n * (s * 0.5);
        o.push_back({{mid}, col, false, (nv > 0 ? "+" : "") + st_num(nv), s * 0.5, std::fabs(nv)});
        continue;
      }
      CPt a{F.nodes[m.i].x / u, F.nodes[m.i].y / u}, e{m.c, m.s}, n{-m.s, m.c};
      auto val = [&](const FrSample& q) { return what == SD_N ? q.n : what == SD_V ? q.v : q.m; };
      double own = 0;
      for (auto& q : m.samples) own = std::max(own, std::fabs(val(q)));
      if (own < mx * 0.005) continue;   // sin esfuerzo (las barras de una cercha en los flectores): no se pinta
      // el flector, del lado de la cara traccionada (−y local si M > 0)
      double sign = what == SD_M ? -1 : 1;
      std::vector<CPt> line;
      double vmax = 0;
      CPt vat = a;
      int col = what == SD_V ? 3 : what == SD_M ? 6 : 1;
      if (what == SD_N) {
        double nmean = 0;
        for (auto& q : m.samples) nmean += q.n;
        col = nmean >= 0 ? 1 : 5;   // tracción en rojo, compresión en azul
      }
      line.push_back(a);
      for (auto& q : m.samples) {
        CPt base = a + e * (q.x / u);
        CPt p = base + n * (sign * val(q) * k);
        line.push_back(p);
        if (std::fabs(val(q)) > std::fabs(vmax)) { vmax = val(q); vat = p; }
      }
      line.push_back(a + e * (m.length / u));
      o.push_back({line, col});
      // las ordenadas, cada pocas muestras (el rayado del diagrama)
      size_t step = std::max<size_t>(1, m.samples.size() / 6);
      for (size_t q = step; q + 1 < m.samples.size(); q += step) {
        CPt base = a + e * (m.samples[q].x / u);
        o.push_back({{base, line[q + 1]}, col});
      }
      if (std::fabs(vmax) > mx * 0.1) o.push_back({{vat + n * (sign * (vmax >= 0 ? 1 : -1) * s * 0.4)}, col, false, st_num(vmax), s * 0.5, std::fabs(vmax)});
    }
  } else if (what == SD_DEF) {
    double dm = 0;
    for (auto& m : F.members)
      for (auto& q : m.samples) dm = std::max(dm, std::hypot(q.dx, q.dy));
    if (dm < 1e-15) return o;
    double k = scale > 0 ? scale : s * 3 * u / dm;   // la deformada, exagerada
    for (auto& m : F.members) {
      CPt a{F.nodes[m.i].x / u, F.nodes[m.i].y / u}, e{m.c, m.s};
      std::vector<CPt> line;
      for (auto& q : m.samples) line.push_back(a + e * (q.x / u) + CPt{q.dx, q.dy} * (k / u));
      o.push_back({line, 30});
    }
    CBox b = cad_extents(pl);
    if (b.ok()) o.push_back({{{b.x0, b.y1 + s * 2}}, 30, false, fmt(tx::ST_DEF_LABEL, {st_num(k), number(dm * 1000, 1, false)}), s * 0.7});
  } else if (what == SD_REAC) {
    for (auto& n : F.nodes) {
      if (!n.supported()) continue;
      CPt p{n.x / u, n.y / u};
      if (std::fabs(n.ry) > 1e-6) {
        CPt d{0, n.ry > 0 ? 1.0 : -1.0};
        st_arrow(o, p - d * (s * 3) - CPt{0, s * 1.6}, p - CPt{0, s * 1.6} * (n.ry > 0 ? 1 : 0), 4);
        o.push_back({{p + CPt{s * 0.4, -s * 4.2}}, 4, false, "Ry " + st_num(n.ry) + " kN", s * 0.6});
      }
      if (std::fabs(n.rx) > 1e-6) {
        CPt d{n.rx > 0 ? 1.0 : -1.0, 0};
        st_arrow(o, p - d * (s * 3), p, 4);
        o.push_back({{p - d * (s * 3) + CPt{0, s * 0.5}}, 4, false, "Rx " + st_num(n.rx) + " kN", s * 0.6});
      }
      if (std::fabs(n.rm) > 1e-6) o.push_back({{p + CPt{s * 0.4, s * 0.8}}, 4, false, "M " + st_num(n.rm) + " kN·m", s * 0.6});
    }
  }
  return o;
}
// Escribe lo dibujado en una capa de un plano (para las láminas), en vez de lo que tuviera esa capa.
inline int st_prims_to_layer(CadPlan& pl, const std::vector<StPrim>& prims, const std::string& layer, int color, CPt shift = {0, 0}) {
  pl.e.erase(std::remove_if(pl.e.begin(), pl.e.end(), [&](const CadEnt& x) { return x.layer == layer; }), pl.e.end());
  pl.ensure(layer, color);
  int n = 0;
  for (auto& q : prims) {
    CadEnt x;
    x.layer = layer;
    x.color = q.color;
    if (!q.text.empty()) {
      x.type = CE_TEXT;
      x.p = {q.p[0] + shift};
      x.th = q.th;
      x.rot = q.rot;
      x.text = q.text;
    } else {
      if (q.p.size() < 2) continue;
      x.type = q.p.size() == 2 && !q.closed ? CE_LINE : CE_PLINE;
      x.closed = q.closed;
      for (auto& p : q.p) x.p.push_back(p + shift);
    }
    x.id = pl.next++;
    pl.e.push_back(x);
    n++;
  }
  return n;
}
}  // namespace pb
''';
