part of 'tk_examples.dart';

// El SIG del plano (Presupuestos de obra, C++), como el de ERPSqlite (lib/cad/gis.dart): el plano
// georreferenciado (su origen 0,0 en una latitud y longitud, con el norte girado), un mapa de fondo de
// teselas (calles, satélite o topográfico) y los objetos con datos (clave y valor) coloreados por uno
// de ellos (5 intervalos iguales si son números, un color por categoría si no). Mejoras: las teselas se
// guardan en disco (se ven sin red), el mapa va también en las láminas (PDF y PNG) con su leyenda, el
// norte y la atribución, y se importa y exporta GeoJSON y CSV con latitud y longitud.
// _budgetGisModel va con el resto del plano (después del JSON y de run_wait) y _budgetGisView, dentro
// de la vista del plano (CadView).

const _budgetGisModel = r'''
// ---- el SIG: la proyección (Mercator, en metros reales en la zona del plano)
const double GIS_R = 6378137.0;
inline void gis_merc(double lat, double lon, double& mx, double& my) {
  double la = std::max(-85.05112878, std::min(85.05112878, lat)) * CAD_PI / 180;
  mx = GIS_R * lon * CAD_PI / 180;
  my = GIS_R * std::log(std::tan(CAD_PI / 4 + la / 2));
}
inline void gis_unmerc(double mx, double my, double& lat, double& lon) {
  lat = (2 * std::atan(std::exp(my / GIS_R)) - CAD_PI / 2) * 180 / CAD_PI;
  lon = mx / GIS_R * 180 / CAD_PI;
}
// Del plano a Mercator y al revés: Mercator escalado en el origen (metros reales en la zona) y girado
// según el norte, como GisGeo de ERPSqlite.
struct GisGeo {
  bool ok = false;
  double k = 1, c = 1, s = 0, ox = 0, oy = 0, perM = 1;
  explicit GisGeo(const CadPlan& pl) {
    if (!pl.gis.located()) return;
    ok = true;
    k = std::cos(pl.gis.lat * CAD_PI / 180);
    c = std::cos(pl.gis.rot * CAD_PI / 180);
    s = std::sin(pl.gis.rot * CAD_PI / 180);
    gis_merc(pl.gis.lat, pl.gis.lon, ox, oy);
    perM = 1 / pl.unit_m();
  }
  CPt from_merc(double x, double y) const {
    double e = (x - ox) * k, n = (y - oy) * k;
    return {(e * c - n * s) * perM, (e * s + n * c) * perM};
  }
  void to_merc(CPt p, double& x, double& y) const {
    double a = p.x / perM, b = p.y / perM;
    double e = a * c + b * s, n = -a * s + b * c;
    x = e / k + ox;
    y = n / k + oy;
  }
  CPt from_ll(double lat, double lon) const {
    double x, y;
    gis_merc(lat, lon, x, y);
    return from_merc(x, y);
  }
  void to_ll(CPt p, double& lat, double& lon) const {
    double x, y;
    to_merc(p, x, y);
    gis_unmerc(x, y, lat, lon);
  }
};
// ---- los mapas de fondo: su dirección de teselas, su atribución y su zoom más cercano
inline std::string gis_template(const std::string& base) {
  if (base == "osm") return "https://tile.openstreetmap.org/{z}/{x}/{y}.png";
  if (base == "sat") return "https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}";
  if (base == "topo") return "https://a.tile.opentopomap.org/{z}/{x}/{y}.png";
  if (base.find("{z}") != std::string::npos) return base;
  return "";
}
inline std::string gis_attrib(const std::string& base) {
  if (base == "osm") return "\xc2\xa9 OpenStreetMap";
  if (base == "sat") return "Esri, Maxar, Earthstar Geographics";
  if (base == "topo") return "\xc2\xa9 OpenStreetMap, \xc2\xa9 OpenTopoMap (CC-BY-SA)";
  return "";
}
inline int gis_zmax(const std::string& base) { return base == "topo" ? 17 : 19; }
inline std::string gis_base_name(const std::string& base) {
  if (base == "none") return tx::GIS_B_NONE;
  if (base == "osm") return tx::GIS_B_OSM;
  if (base == "sat") return tx::GIS_B_SAT;
  if (base == "topo") return tx::GIS_B_TOPO;
  return tx::GIS_B_CUSTOM;
}
// Lo que escribe el usuario (calles, satélite, topo, ninguno…) → none, osm, sat, topo o la plantilla.
inline std::string gis_base_key(const std::string& t0) {
  std::string t = fold(trim(t0));
  if (t.find("{z}") != std::string::npos) return trim(t0);
  if (t.empty() || t == "none" || t == "no" || t == "ninguno" || t == "sin mapa" || t == "no map" || t == fold(tx::GIS_B_NONE)) return "none";
  if (t == "osm" || t == "calles" || t == "streets" || t == "street" || t == "mapa" || t == fold(tx::GIS_B_OSM)) return "osm";
  if (t.rfind("sat", 0) == 0 || t == "foto" || t == "photo" || t == "aerial" || t == fold(tx::GIS_B_SAT)) return "sat";
  if (t.rfind("topo", 0) == 0 || t == fold(tx::GIS_B_TOPO)) return "topo";
  return "";
}
// ---- las teselas en disco: una carpeta (DMS_GIS_CACHE, o la de la aplicación) que sirve sin red
inline std::string gis_cache_dir() {
  if (const char* d = fl_getenv("DMS_GIS_CACHE")) return d;
#ifdef _WIN32
  const char* a = fl_getenv("LOCALAPPDATA");
  if (!a) a = fl_getenv("APPDATA");
  return std::string(a ? a : ".") + "\\DMarlon Studio Demos\\tiles";
#elif defined(__APPLE__)
  const char* h = fl_getenv("HOME");
  return std::string(h ? h : ".") + "/Library/Caches/DMarlon Studio Demos/tiles";
#else
  const char* h = fl_getenv("HOME");
  return std::string(h ? h : ".") + "/.cache/DMarlon Studio Demos/tiles";
#endif
}
inline std::string gis_base_tag(const std::string& base) {
  if (base == "osm" || base == "sat" || base == "topo") return base;
  uint32_t h = 2166136261u;   // otra dirección: su huella
  for (unsigned char ch : base) h = (h ^ ch) * 16777619u;
  char b[16];
  std::snprintf(b, sizeof b, "t%08x", (unsigned)h);
  return b;
}
inline std::string gis_tile_file(const std::string& base, int z, int x, int y) {
  return gis_cache_dir() + "/" + gis_base_tag(base) + "-" + std::to_string(z) + "-" + std::to_string(x) + "-" + std::to_string(y) + ".tile";
}
inline std::string gis_tile_url(const std::string& base, int z, int x, int y) {
  std::string u = gis_template(base);
  auto rep = [&](const char* k, int v) {
    size_t at;
    while ((at = u.find(k)) != std::string::npos) u.replace(at, std::strlen(k), std::to_string(v));
  };
  rep("{z}", z);
  rep("{x}", x);
  rep("{y}", y);
  return u;
}
struct GisTile {
  int z = 0, x = 0, y = 0;
  bool operator<(const GisTile& o) const { return z != o.z ? z < o.z : x != o.x ? x < o.x : y < o.y; }
};
// Las que ya fallaron (no se piden otra vez en esta sesión).
inline std::set<std::string>& gis_failed() {
  static std::set<std::string> f;
  return f;
}
inline std::mutex& gis_mutex() {
  static std::mutex m;
  return m;
}
// curl con su archivo de órdenes, sin ventana; espera a que termine.
inline int gis_curl(const std::string& cfg) {
#ifdef _WIN32
  std::string line = "curl.exe -K \"" + cfg + "\"";
  unsigned n = fl_utf8towc(line.c_str(), (unsigned)line.size(), nullptr, 0);
  std::wstring cmd(n, L'\0');
  fl_utf8towc(line.c_str(), (unsigned)line.size(), &cmd[0], n + 1);
  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  if (!CreateProcessW(nullptr, &cmd[0], nullptr, nullptr, FALSE, CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi)) return -1;
  WaitForSingleObject(pi.hProcess, 120000);
  DWORD code = 1;
  GetExitCodeProcess(pi.hProcess, &code);
  CloseHandle(pi.hProcess);
  CloseHandle(pi.hThread);
  return (int)code;
#else
  const char* bin = access("/usr/bin/curl", X_OK) == 0 ? "/usr/bin/curl" : "curl";
  pid_t pid = fork();
  if (pid < 0) return -1;
  if (pid == 0) {
    int dn = ::open("/dev/null", O_WRONLY);
    if (dn >= 0) { dup2(dn, 1); dup2(dn, 2); }
    execlp(bin, "curl", "-K", cfg.c_str(), (char*)nullptr);
    _exit(127);
  }
  int st = 0;
  waitpid(pid, &st, 0);
  return WIFEXITED(st) ? WEXITSTATUS(st) : 1;
#endif
}
inline std::string gis_cfg_str(const std::string& s) {
  std::string o = "\"";
  for (char ch : s) {
    if (ch == '"' || ch == '\\') o += '\\';
    o += ch;
  }
  return o + "\"";
}
// Trae las teselas que faltan en el disco (sin red con DMS_GIS_OFFLINE); «file://» las copia de una
// carpeta. Devuelve cuántas hay ahora. Puede ir en otro hilo: solo toca archivos y la lista de fallos.
inline int gis_fetch(const std::string& base, const std::vector<GisTile>& v) {
  std::string tpl = gis_template(base);
  if (tpl.empty() || v.empty()) return 0;
  fl_make_path(gis_cache_dir().c_str());
  std::vector<std::pair<std::string, std::string>> want;   // dirección y archivo
  int have = 0;
  for (auto& t : v) {
    std::string f = gis_tile_file(base, t.z, t.x, t.y), u = gis_tile_url(base, t.z, t.x, t.y);
    if (file_exists(f)) { have++; continue; }
    {
      std::lock_guard<std::mutex> lk(gis_mutex());
      if (gis_failed().count(u)) continue;
    }
    if (u.rfind("file://", 0) == 0) {
      std::string raw;
      if (read_file(u.substr(7), raw) && write_file(f, raw)) have++;
      else { std::lock_guard<std::mutex> lk(gis_mutex()); gis_failed().insert(u); }
      continue;
    }
    want.push_back({u, f});
  }
  if (want.empty() || fl_getenv("DMS_GIS_OFFLINE")) return have;
  // de 32 en 32, con el nombre de la aplicación (como piden los servidores de teselas)
  static std::atomic<int> seq{0};
  for (size_t at = 0; at < want.size(); at += 32) {
    std::string cfg = cad_tmp() + "/dms-gis-" + std::to_string(seq++) + ".cfg";
    std::string o = "user-agent = \"BIM30/1.0 (construction budgets app)\"\nfail\nsilent\nlocation\nconnect-timeout = 8\nmax-time = 60\n";
    for (size_t k = at; k < std::min(want.size(), at + 32); k++) o += "url = " + gis_cfg_str(want[k].first) + "\noutput = " + gis_cfg_str(want[k].second + ".part") + "\n";
    if (!write_file(cfg, o)) break;
    gis_curl(cfg);
    std::remove(cfg.c_str());
    for (size_t k = at; k < std::min(want.size(), at + 32); k++) {
      std::string part = want[k].second + ".part", raw;
      bool ok = read_file(part, raw) && raw.size() > 8 &&
                (raw.compare(0, 4, "\x89PNG") == 0 || ((unsigned char)raw[0] == 0xFF && (unsigned char)raw[1] == 0xD8));
      std::remove(part.c_str());
      if (ok && write_file(want[k].second, raw)) have++;
      else { std::lock_guard<std::mutex> lk(gis_mutex()); gis_failed().insert(want[k].first); }
    }
  }
  return have;
}
// ---- una tesela en memoria: 256 × 256 en RGB (PNG o JPEG; lo transparente, sobre blanco)
struct GisImg {
  int w = 0, h = 0;
  std::vector<unsigned char> rgb;
};
inline std::shared_ptr<GisImg> gis_decode(const std::string& file) {
  std::string raw;
  if (!read_file(file, raw) || raw.size() < 8) return nullptr;
  Fl_RGB_Image* im = nullptr;
  if (raw.compare(0, 4, "\x89PNG") == 0) im = new Fl_PNG_Image(nullptr, (const unsigned char*)raw.data(), (int)raw.size());
  else if ((unsigned char)raw[0] == 0xFF && (unsigned char)raw[1] == 0xD8) im = new Fl_JPEG_Image(nullptr, (const unsigned char*)raw.data());
  if (!im) return nullptr;
  std::shared_ptr<GisImg> o;
  if (!im->fail() && im->data_w() > 0 && im->data_h() > 0 && im->data() && im->data()[0]) {
    o = std::make_shared<GisImg>();
    int W = im->data_w(), H = im->data_h(), d = im->d(), ld = im->ld() ? im->ld() : W * d;
    o->w = W;
    o->h = H;
    o->rgb.resize((size_t)W * H * 3);
    const unsigned char* src = (const unsigned char*)im->data()[0];
    for (int y = 0; y < H; y++)
      for (int x = 0; x < W; x++) {
        const unsigned char* p = src + (size_t)y * ld + (size_t)x * d;
        unsigned r, g, b, a = 255;
        if (d >= 3) { r = p[0]; g = p[1]; b = p[2]; if (d == 4) a = p[3]; }
        else { r = g = b = p[0]; if (d == 2) a = p[1]; }
        unsigned char* q = &o->rgb[((size_t)y * W + x) * 3];
        q[0] = (unsigned char)((r * a + 255 * (255 - a)) / 255);
        q[1] = (unsigned char)((g * a + 255 * (255 - a)) / 255);
        q[2] = (unsigned char)((b * a + 255 * (255 - a)) / 255);
      }
  }
  delete im;
  return o;
}
// La tesela (del disco a la memoria, que guarda las últimas); nullptr si aún no está.
inline std::shared_ptr<GisImg> gis_tile(const std::string& base, int z, int x, int y) {
  static std::map<std::string, std::shared_ptr<GisImg>> mem;
  std::string f = gis_tile_file(base, z, x, y);
  auto it = mem.find(f);
  if (it != mem.end()) return it->second;
  if (!file_exists(f)) return nullptr;
  auto im = gis_decode(f);
  if (!im) return nullptr;
  if (mem.size() > 600) mem.clear();
  mem[f] = im;
  return im;
}
// ---- el mapa de una zona: cada píxel (px, py) de la imagen es el punto del plano
// X = a0 + a1·px + a2·py, Y = b0 + b1·px + b2·py (el centro del píxel)
struct GisAff {
  double a0 = 0, a1 = 1, a2 = 0, b0 = 0, b1 = 0, b2 = -1;
};
// El zoom de las teselas para que un píxel de la tesela mida lo que uno de la imagen.
// no_down: el zoom que no reduce las teselas (en las láminas, con el píxel más cercano, no se emborronan)
inline int gis_zoom(const CadPlan& pl, const GisAff& A, bool no_down = false) {
  GisGeo g(pl);
  double upp = std::hypot(A.a1, A.b1);   // unidades del plano por píxel
  double mpp = std::max(1e-6, upp / g.perM / g.k);   // metros de Mercator por píxel
  double zf = std::log2(2 * CAD_PI * GIS_R / 256 / mpp);
  int z = (int)(no_down ? std::floor(zf + 0.05) : std::lround(zf));
  return std::max(1, std::min(gis_zmax(pl.gis.base), z));
}
// Del píxel de la imagen al píxel global de las teselas al zoom z: también lineal.
inline GisAff gis_pixel_map(const CadPlan& pl, const GisAff& A, int z) {
  GisGeo g(pl);
  double world = 256.0 * std::pow(2.0, z), span = 2 * CAD_PI * GIS_R;
  auto G = [&](double px, double py, double& gx, double& gy) {
    double mx, my;
    g.to_merc({A.a0 + A.a1 * px + A.a2 * py, A.b0 + A.b1 * px + A.b2 * py}, mx, my);
    gx = (mx + CAD_PI * GIS_R) / span * world;
    gy = (CAD_PI * GIS_R - my) / span * world;
  };
  double x0, y0, x1, y1, x2, y2;
  G(0, 0, x0, y0);
  G(1, 0, x1, y1);
  G(0, 1, x2, y2);
  return {x0, x1 - x0, x2 - x0, y0, y1 - y0, y2 - y0};
}
// Las teselas que cubren una imagen de W × H (como mucho [cap]; si son más, ninguna).
inline std::vector<GisTile> gis_needed(const CadPlan& pl, int W, int H, const GisAff& A, int z, size_t cap = 400) {
  std::vector<GisTile> o;
  if (!pl.gis.located() || gis_template(pl.gis.base).empty() || W <= 0 || H <= 0) return o;
  GisAff P = gis_pixel_map(pl, A, z);
  double gx0 = 1e300, gy0 = 1e300, gx1 = -1e300, gy1 = -1e300;
  for (double px : {0.0, (double)W})
    for (double py : {0.0, (double)H}) {
      double gx = P.a0 + P.a1 * px + P.a2 * py, gy = P.b0 + P.b1 * px + P.b2 * py;
      gx0 = std::min(gx0, gx); gx1 = std::max(gx1, gx); gy0 = std::min(gy0, gy); gy1 = std::max(gy1, gy);
    }
  long n = 1L << z;
  long tx0 = (long)std::floor(gx0 / 256), tx1 = (long)std::floor(gx1 / 256), ty0 = std::max(0L, (long)std::floor(gy0 / 256)), ty1 = std::min(n - 1, (long)std::floor(gy1 / 256));
  if ((tx1 - tx0 + 1) * (ty1 - ty0 + 1) > (long)cap) return o;
  for (long ty = ty0; ty <= ty1; ty++)
    for (long tx = tx0; tx <= tx1; tx++) o.push_back({z, (int)(((tx % n) + n) % n), (int)ty});
  return o;
}
// El mapa de la zona en RGB, sobre el color [bg] con la opacidad del plano (bilineal). [missing]: las
// teselas que aún no estaban.
// nearest: el píxel más cercano, sin mezclar (en las láminas: pocos colores, y el PDF comprime mucho más)
inline void gis_compose(const CadPlan& pl, int W, int H, const GisAff& A, int z, unsigned bg, std::vector<unsigned char>& rgb, int* missing = nullptr, bool nearest = false) {
  rgb.assign((size_t)std::max(0, W) * std::max(0, H) * 3, 0);
  unsigned char B[3] = {(unsigned char)(bg >> 16), (unsigned char)(bg >> 8), (unsigned char)bg};
  for (size_t i = 0; i < rgb.size(); i += 3) { rgb[i] = B[0]; rgb[i + 1] = B[1]; rgb[i + 2] = B[2]; }
  if (missing) *missing = 0;
  if (!pl.gis.located() || gis_template(pl.gis.base).empty() || W <= 0 || H <= 0) return;
  auto tiles = gis_needed(pl, W, H, A, z);
  if (tiles.empty()) return;
  std::map<std::pair<int, int>, std::shared_ptr<GisImg>> got;
  for (auto& t : tiles) {
    auto im = gis_tile(pl.gis.base, t.z, t.x, t.y);
    if (!im || im->w != 256 || im->h != 256) { if (missing) (*missing)++; continue; }
    got[{t.x, t.y}] = im;
  }
  GisAff P = gis_pixel_map(pl, A, z);
  long n = 1L << z;
  double op = std::max(0.0, std::min(1.0, pl.gis.op));
  int last_x = INT_MIN, last_y = INT_MIN;
  const GisImg* last = nullptr;
  auto px_at = [&](long gx, long gy, unsigned char* out) {   // un píxel global; false si no hay tesela
    if (gy < 0 || gy >= n * 256) return false;
    int tx = (int)((((gx >> 8) % n) + n) % n), ty = (int)(gy >> 8);
    if (tx != last_x || ty != last_y) {
      last_x = tx;
      last_y = ty;
      auto it = got.find({tx, ty});
      last = it == got.end() ? nullptr : it->second.get();
    }
    if (!last) return false;
    std::memcpy(out, &last->rgb[(((size_t)(gy & 255)) * 256 + (size_t)(gx & 255)) * 3], 3);
    return true;
  };
  for (int y = 0; y < H; y++)
    for (int x = 0; x < W; x++) {
      double gx = P.a0 + P.a1 * (x + 0.5) + P.a2 * (y + 0.5) - 0.5, gy = P.b0 + P.b1 * (x + 0.5) + P.b2 * (y + 0.5) - 0.5;
      if (nearest) {
        unsigned char c[3];
        if (!px_at((long)std::floor(gx + 0.5), (long)std::floor(gy + 0.5), c)) continue;
        unsigned char* o = &rgb[((size_t)y * W + x) * 3];
        for (int ch = 0; ch < 3; ch++) o[ch] = (unsigned char)std::lround(B[ch] + (c[ch] - B[ch]) * op);
        continue;
      }
      long ix = (long)std::floor(gx), iy = (long)std::floor(gy);
      double fx = gx - ix, fy = gy - iy;
      unsigned char c[4][3];
      bool h0 = px_at(ix, iy, c[0]), h1 = px_at(ix + 1, iy, c[1]), h2 = px_at(ix, iy + 1, c[2]), h3 = px_at(ix + 1, iy + 1, c[3]);
      if (!(h0 || h1 || h2 || h3)) continue;
      double w[4] = {(1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy};
      bool has[4] = {h0, h1, h2, h3};
      double sw = 0, acc[3] = {0, 0, 0};
      for (int k2 = 0; k2 < 4; k2++)
        if (has[k2]) { sw += w[k2]; for (int ch = 0; ch < 3; ch++) acc[ch] += w[k2] * c[k2][ch]; }
      if (sw <= 0) continue;
      unsigned char* o = &rgb[((size_t)y * W + x) * 3];
      for (int ch = 0; ch < 3; ch++) o[ch] = (unsigned char)std::lround(B[ch] + (acc[ch] / sw - B[ch]) * op);
    }
}
// ---- el mapa de colores por un dato: 5 intervalos iguales (de claro a oscuro) si son números,
// un color por categoría (las 9 más frecuentes) si no; las demás, en gris
struct GisClasses {
  bool numeric = false;
  double br[6] = {0, 0, 0, 0, 0, 0};
  std::vector<std::string> cats;
  static unsigned seq(int i) { static const unsigned v[5] = {0xFFE08A, 0xFDB863, 0xF57C3E, 0xD9432B, 0x99171C}; return v[std::max(0, std::min(4, i))]; }
  static unsigned cat(int i) { static const unsigned v[9] = {0x2E7DD7, 0xE8590C, 0x2F9E44, 0xAE3EC9, 0xF59F00, 0x0CA678, 0xE64980, 0x5C7CFA, 0x8D6E63}; return v[i % 9]; }
  static unsigned other() { return 0x9E9E9E; }
  // El color de un valor; false si no tiene (vacío, o no es un número en un dato de números).
  bool color(const std::string& v, unsigned& rgb) const {
    if (trim(v).empty()) return false;
    if (numeric) {
      double d;
      if (!num(v, d)) return false;
      for (int i = 0; i < 5; i++)
        if (d <= br[i + 1] + 1e-12) { rgb = seq(i); return true; }
      rgb = seq(4);
      return true;
    }
    for (size_t i = 0; i < cats.size(); i++)
      if (cats[i] == v) { rgb = cat((int)i); return true; }
    rgb = other();
    return true;
  }
  std::vector<std::pair<unsigned, std::string>> legend(bool with_other) const {
    std::vector<std::pair<unsigned, std::string>> o;
    if (numeric) {
      double span = br[5] - br[0];
      int dec = span == 0 ? 2 : span >= 50 ? 0 : span >= 5 ? 1 : 2;
      for (int i = 0; i < 5; i++) {
        if (span == 0 && i > 0) break;
        o.push_back({seq(i), span == 0 ? number(br[0], dec) : number(br[i], dec) + " \xe2\x80\x93 " + number(br[i + 1], dec)});
      }
    } else {
      for (size_t i = 0; i < cats.size(); i++) o.push_back({cat((int)i), cats[i]});
      if (with_other) o.push_back({other(), tx::GIS_OTHER});
    }
    return o;
  }
};
inline GisClasses gis_classes(const std::vector<std::string>& values, bool* has_other = nullptr) {
  GisClasses g;
  std::vector<double> nums;
  size_t filled = 0;
  for (auto& v : values) {
    if (trim(v).empty()) continue;
    filled++;
    double d;
    char* e = nullptr;
    std::string t = trim(v);
    for (auto& ch : t)
      if (ch == ',') ch = '.';
    d = std::strtod(t.c_str(), &e);
    if (e && *e == 0 && e != t.c_str()) nums.push_back(d);
  }
  if (!nums.empty() && nums.size() == filled) {
    g.numeric = true;
    double lo = *std::min_element(nums.begin(), nums.end()), hi = *std::max_element(nums.begin(), nums.end());
    for (int i = 0; i <= 5; i++) g.br[i] = lo + (hi - lo) * i / 5;
    return g;
  }
  std::map<std::string, int> count;
  for (auto& v : values)
    if (!trim(v).empty()) count[v]++;
  std::vector<std::pair<std::string, int>> v(count.begin(), count.end());
  std::stable_sort(v.begin(), v.end(), [](const std::pair<std::string, int>& a, const std::pair<std::string, int>& b) { return a.second > b.second; });
  for (size_t i = 0; i < v.size() && i < 9; i++) g.cats.push_back(v[i].first);
  if (has_other) *has_other = v.size() > 9;
  return g;
}
// Los objetos del plano que llevan el dato y sus clases.
inline GisClasses gis_plan_classes(const CadPlan& pl, const std::string& field, bool* has_other = nullptr) {
  std::vector<std::string> vals;
  for (auto& x : pl.e)
    if (pl.shown(x)) vals.push_back(x.get(field));
  return gis_classes(vals, has_other);
}
// Las claves de los datos del plano, en el orden en que aparecen.
inline std::vector<std::string> gis_keys(const CadPlan& pl) {
  std::vector<std::string> o;
  for (auto& x : pl.e)
    for (auto& d : x.data)
      if (std::find(o.begin(), o.end(), d.first) == o.end()) o.push_back(d.first);
  return o;
}
// «tipo = farola; altura = 4» → los datos de un objeto (un valor vacío quita la clave).
inline void gis_parse_data(const std::string& t, CadEnt& x) {
  for (auto& part : split(t, ';')) {
    size_t eq = part.find('=');
    if (eq == std::string::npos) eq = part.find(':');
    if (eq == std::string::npos) continue;
    std::string k = trim(part.substr(0, eq));
    if (!k.empty()) x.set(k, trim(part.substr(eq + 1)));
  }
}
inline std::string gis_data_text(const CadEnt& x) {
  std::string o;
  for (auto& d : x.data) o += (o.empty() ? "" : "; ") + d.first + " = " + d.second;
  return o;
}
// ---- GeoJSON: los objetos con sus datos, en latitud y longitud (WGS84)
inline std::string gis_geojson(const CadPlan& pl, const std::vector<int>& ids, int* count = nullptr) {
  GisGeo g(pl);
  Json root = Json::object(), feats = Json::array();
  root.set("type", Json::text("FeatureCollection"));
  int n = 0;
  auto ll = [&](CPt p) {
    double la, lo;
    g.to_ll(p, la, lo);
    Json a = Json::array();
    a.push(Json::number(std::round(lo * 1e7) / 1e7));
    a.push(Json::number(std::round(la * 1e7) / 1e7));
    return a;
  };
  std::set<int> want(ids.begin(), ids.end());
  for (auto& x : pl.e) {
    if (!want.empty() && !want.count(x.id)) continue;
    if (want.empty() && !pl.shown(x)) continue;
    Json geom = Json::object();
    if (x.type == CE_POINT || x.type == CE_TEXT) {
      if (x.p.empty()) continue;
      geom.set("type", Json::text("Point"));
      geom.set("coordinates", ll(x.p[0]));
    } else if (x.type == CE_LINE || x.type == CE_PLINE || x.type == CE_CIRCLE || x.type == CE_ARC || x.type == CE_WALL) {
      bool loop = false;
      auto p = cad_path(x, loop, 48);
      if (p.size() < 2) continue;
      Json c = Json::array();
      for (auto& q : p) c.push(ll(q));
      if (loop && p.size() >= 3) {
        c.push(ll(p[0]));
        Json rings = Json::array();
        rings.push(c);
        geom.set("type", Json::text("Polygon"));
        geom.set("coordinates", rings);
      } else {
        geom.set("type", Json::text("LineString"));
        geom.set("coordinates", c);
      }
    } else continue;
    Json props = Json::object();
    for (auto& d : x.data) {
      double v;
      char* e = nullptr;
      std::string t = trim(d.second);
      v = std::strtod(t.c_str(), &e);
      bool isnum = !t.empty() && e && *e == 0 && t.find(',') == std::string::npos && !(t.size() > 1 && t[0] == '0' && t[1] != '.');
      props.set(d.first, isnum ? Json::number(v) : Json::text(d.second));
    }
    if (!x.bim.empty() && props["tag"].t == Json::NUL) props.set("tag", Json::text(x.bim));
    if (x.type == CE_TEXT && props["text"].t == Json::NUL) props.set("text", Json::text(x.text));
    props.set("layer", Json::text(x.layer));
    Json f = Json::object();
    f.set("type", Json::text("Feature"));
    f.set("id", Json::number(x.id));
    f.set("geometry", geom);
    f.set("properties", props);
    feats.push(f);
    n++;
  }
  root.set("features", feats);
  if (count) *count = n;
  return json_text(root);
}
// Un GeoJSON (FeatureCollection, Feature o una geometría) al plano: puntos, líneas y polígonos (su
// contorno exterior) con sus propiedades como datos, en [layer]. Si el plano no está ubicado, su origen
// pasa a la esquina suroeste de lo importado. Devuelve los objetos nuevos (-1: no es un GeoJSON).
inline int gis_import_geojson(CadPlan& pl, const Json& root, const std::string& layer, int color, std::vector<int>* made = nullptr) {
  std::vector<const Json*> feats;
  std::vector<Json> wrapped;
  std::string t = root["type"].str();
  if (t == "FeatureCollection") {
    for (auto& f : root["features"].a) feats.push_back(&f);
  } else if (t == "Feature") feats.push_back(&root);
  else if (!t.empty()) {
    Json f = Json::object();
    f.set("type", Json::text("Feature"));
    f.set("geometry", root);
    wrapped.push_back(f);
    feats.push_back(&wrapped.back());
  } else return -1;
  // dónde: el plano sin ubicar se ubica en la esquina suroeste de todo
  auto each_pos = [&](const Json& g, const std::function<void(double, double)>& f) {
    std::function<void(const Json&)> walk = [&](const Json& c) {
      if (c.t != Json::ARR) return;
      if (c.a.size() >= 2 && c.a[0].t == Json::NUM && c.a[1].t == Json::NUM) { f(c.a[1].n, c.a[0].n); return; }
      for (auto& k : c.a) walk(k);
    };
    walk(g["coordinates"]);
  };
  if (!pl.gis.located()) {
    double la0 = 1e9, lo0 = 1e9;
    for (auto* f : feats)
      each_pos((*f)["geometry"], [&](double la, double lo) { la0 = std::min(la0, la); lo0 = std::min(lo0, lo); });
    if (la0 > 1e8 || la0 < -85 || la0 > 85) return feats.empty() ? 0 : -1;
    pl.gis.lat = la0;
    pl.gis.lon = lo0;
  }
  GisGeo g(pl);
  pl.ensure(layer, color);
  int n = 0;
  auto ring = [&](const Json& c) {
    std::vector<CPt> v;
    for (auto& q : c.a)
      if (q.t == Json::ARR && q.a.size() >= 2 && q.a[0].t == Json::NUM && q.a[1].t == Json::NUM) v.push_back(g.from_ll(q.a[1].n, q.a[0].n));
    return v;
  };
  for (auto* fp : feats) {
    const Json& f = *fp;
    const Json& geom = f["geometry"];
    std::string gt = geom["type"].str();
    const Json& co = geom["coordinates"];
    CadEnt proto;
    proto.layer = layer;
    for (auto& kv : f["properties"].o) {
      std::string k = trim(kv.first), v = trim(gis_jval(kv.second));
      if (k.empty() || v.empty()) continue;
      if (k == "layer") continue;
      proto.data.push_back({k, v});
    }
    std::vector<CadEnt> out;
    auto add_pt = [&](const Json& q) {
      if (q.t != Json::ARR || q.a.size() < 2 || q.a[0].t != Json::NUM || q.a[1].t != Json::NUM) return;
      CadEnt x = proto;
      x.type = CE_POINT;
      x.p = {g.from_ll(q.a[1].n, q.a[0].n)};
      out.push_back(x);
    };
    auto add_line = [&](const Json& c, bool closed) {
      auto v = ring(c);
      if (closed && v.size() >= 2 && std::hypot(v.front().x - v.back().x, v.front().y - v.back().y) < 1e-9) v.pop_back();
      if (v.size() < (closed ? 3u : 2u)) return;
      CadEnt x = proto;
      x.type = CE_PLINE;
      x.closed = closed;
      x.p = v;
      out.push_back(x);
    };
    if (gt == "Point") add_pt(co);
    else if (gt == "MultiPoint") for (auto& q : co.a) add_pt(q);
    else if (gt == "LineString") add_line(co, false);
    else if (gt == "MultiLineString") for (auto& c : co.a) add_line(c, false);
    else if (gt == "Polygon") { if (!co.a.empty()) add_line(co.a[0], true); }
    else if (gt == "MultiPolygon") { for (auto& pg : co.a) if (!pg.a.empty()) add_line(pg.a[0], true); }
    for (auto& x : out) {
      int id = pl.add(x);
      if (made) made->push_back(id);
      n++;
    }
  }
  return n;
}
// Un CSV con columnas de latitud y longitud (lat, latitude, latitud, y; lon, lng, long, longitude,
// longitud, x): un punto por fila, con las demás columnas como datos. Separador «,», «;» o tabulador.
inline int gis_import_csv(CadPlan& pl, const std::string& text, const std::string& layer, int color, std::vector<int>* made = nullptr) {
  auto lines = split(text, '\n');
  while (!lines.empty() && trim(lines.back()).empty()) lines.pop_back();
  if (lines.size() < 2) return -1;
  std::string h = lines[0];
  if (h.size() >= 3 && (unsigned char)h[0] == 0xEF && (unsigned char)h[1] == 0xBB && (unsigned char)h[2] == 0xBF) h = h.substr(3);
  char sep = std::count(h.begin(), h.end(), '\t') > 0 ? '\t' : std::count(h.begin(), h.end(), ';') > 0 ? ';' : ',';
  auto cells = [&](const std::string& l0) {   // con comillas
    std::vector<std::string> o;
    std::string cur, l = l0;
    if (!l.empty() && l.back() == '\r') l.pop_back();
    bool q = false;
    for (size_t i = 0; i < l.size(); i++) {
      char c = l[i];
      if (q) {
        if (c == '"' && i + 1 < l.size() && l[i + 1] == '"') { cur += '"'; i++; }
        else if (c == '"') q = false;
        else cur += c;
      } else if (c == '"') q = true;
      else if (c == sep) { o.push_back(trim(cur)); cur.clear(); }
      else cur += c;
    }
    o.push_back(trim(cur));
    return o;
  };
  auto head = cells(h);
  int ila = -1, ilo = -1;
  for (size_t i = 0; i < head.size(); i++) {
    std::string k = fold(head[i]);
    if (ila < 0 && (k == "lat" || k == "latitude" || k == "latitud" || k == "y")) ila = (int)i;
    if (ilo < 0 && (k == "lon" || k == "lng" || k == "long" || k == "longitude" || k == "longitud" || k == "x")) ilo = (int)i;
  }
  if (ila < 0 || ilo < 0) return -1;
  // al GeoJSON: el mismo camino (y la misma ubicación del plano sin ubicar)
  Json fc = Json::object(), feats = Json::array();
  fc.set("type", Json::text("FeatureCollection"));
  for (size_t r = 1; r < lines.size(); r++) {
    if (trim(lines[r]).empty()) continue;
    auto c = cells(lines[r]);
    double la, lo;
    if ((size_t)std::max(ila, ilo) >= c.size()) continue;
    std::string a = c[(size_t)ila], b = c[(size_t)ilo];
    if (sep != ',') { std::replace(a.begin(), a.end(), ',', '.'); std::replace(b.begin(), b.end(), ',', '.'); }
    if (!num(a, la) || !num(b, lo) || la < -85 || la > 85 || lo < -180 || lo > 180) continue;
    Json f = Json::object(), geom = Json::object(), co = Json::array(), props = Json::object();
    f.set("type", Json::text("Feature"));
    geom.set("type", Json::text("Point"));
    co.push(Json::number(lo));
    co.push(Json::number(la));
    geom.set("coordinates", co);
    for (size_t i = 0; i < c.size() && i < head.size(); i++)
      if ((int)i != ila && (int)i != ilo && !head[i].empty() && !c[i].empty()) props.set(head[i], Json::text(c[i]));
    f.set("geometry", geom);
    f.set("properties", props);
    feats.push(f);
  }
  fc.set("features", feats);
  if (feats.a.empty()) return -1;
  return gis_import_geojson(pl, fc, layer, color, made);
}
// Un archivo: GeoJSON (empieza por «{») o CSV.
inline int gis_import_text(CadPlan& pl, const std::string& text, const std::string& layer, int color, std::vector<int>* made = nullptr) {
  size_t a = text.find_first_not_of(" \t\r\n\xEF\xBB\xBF");
  if (a != std::string::npos && text[a] == '{') {
    bool ok = false;
    Json j = parse_json(text.substr(a), &ok);
    if (!ok) return -1;
    return gis_import_geojson(pl, j, layer, color, made);
  }
  return gis_import_csv(pl, text, layer, color, made);
}
// La rosa del norte: hacia dónde apunta el norte en el plano (grados desde +X, antihorario).
inline double gis_north_deg(const CadPlan& pl) { return 90 + pl.gis.rot; }
// ---- el SIG en las láminas: el mapa en la zona de dibujo, los colores, los rótulos, la leyenda,
// el norte y la atribución
inline void sheet_gis(const CadPlan& pl, Sheet& s, int phase, double ax, double ay, double aw, double ah, double ox, double oy, double k, const std::set<int>& hl) {
  bool loc = pl.gis.located();
  auto T = [&](CPt p) { return CPt{ox + p.x * k, oy + p.y * k}; };
  auto add = [&](int kind, std::vector<CPt> p, unsigned rgb, double lw) {
    SheetPrim q;
    q.kind = kind;
    q.p = std::move(p);
    q.rgb = rgb;
    q.lw = lw;
    s.v.push_back(q);
  };
  auto text = [&](const std::string& t, double x, double y, double size, bool bold, unsigned rgb = 0) {
    SheetPrim q;
    q.kind = 2;
    q.p = {CPt{x, y}};
    q.text = t;
    q.size = size;
    q.bold = bold;
    q.rgb = rgb;
    s.v.push_back(q);
  };
  const std::string& field = pl.gis.field;
  bool other = false;
  GisClasses cls = field.empty() ? GisClasses() : gis_plan_classes(pl, field, &other);
  if (phase == 0) {
    if (loc && !gis_template(pl.gis.base).empty()) {
      // el mapa: a 1,25 píxeles por punto (90 ppp), con su zoom de teselas
      double ppp = 1.25;
      int W = (int)std::lround(aw * ppp), H = (int)std::lround(ah * ppp);
      GisAff A;   // del píxel de la imagen (de arriba abajo) al plano
      A.a0 = (ax - ox) / k;
      A.a1 = 1 / (ppp * k);
      A.a2 = 0;
      A.b0 = (ay + ah - oy) / k;
      A.b1 = 0;
      A.b2 = -1 / (ppp * k);
      int z = gis_zoom(pl, A, true);
      gis_fetch(pl.gis.base, gis_needed(pl, W, H, A, z));
      auto px = std::make_shared<std::vector<unsigned char>>();
      gis_compose(pl, W, H, A, z, 0xFFFFFF, *px, nullptr, true);
      SheetPrim q;
      q.kind = 6;
      q.p = {CPt{ax, ay}, CPt{ax + aw, ay + ah}};
      q.iw = W;
      q.ih = H;
      q.px = px;
      s.v.push_back(q);
    }
    return;
  }
  if (phase == 3) {
    if (!field.empty())   // las áreas con el dato: rellenas con su color, debajo del dibujo
      for (auto& x : pl.e) {
        unsigned c;
        if (!pl.shown(x) || !cls.color(x.get(field), c)) continue;
        bool loop = false;
        auto p = cad_path(x, loop, 64);
        if (!loop || p.size() < 3) continue;
        std::vector<CPt> v;
        for (auto& q : p) v.push_back(T(q));
        unsigned r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;   // más claro: como si fuera transparente
        add(1, v, (r + (255 - r) * 45 / 100) << 16 | (g + (255 - g) * 45 / 100) << 8 | (b + (255 - b) * 45 / 100), 0);
      }
    return;
  }
  if (phase == 1) {
    // los puntos con el dato: un círculo de su color con borde (los resaltados, en naranja y encima; los demás, apagados)
    for (int pass = 0; pass < (hl.empty() ? 1 : 2); pass++)
      for (auto& x : pl.e) {
        if (!pl.shown(x) || x.type != CE_POINT || x.p.empty()) continue;
        bool hi = hl.count(x.id) > 0;
        if (hi != (pass == 1)) continue;
        unsigned c = 0x1F2937;
        bool has = !field.empty() && cls.color(x.get(field), c);
        if (!has && x.data.empty() && !hi) continue;
        if (!has) c = 0xFFFFFF;
        unsigned edge = 0x1F2937;
        if (hi) { c = 0xE8590C; edge = 0x7A2E06; }
        else if (!hl.empty()) {   // lo que no mide la partida: más claro
          unsigned r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
          c = (r + (255 - r) * 6 / 10) << 16 | (g + (255 - g) * 6 / 10) << 8 | (b + (255 - b) * 6 / 10);
          edge = 0x9CA3AF;
        }
        double rad = hi ? 4.2 : 3.2;
        CPt q = T(x.p[0]);
        std::vector<CPt> circ;
        for (int i = 0; i < 20; i++) circ.push_back({q.x + rad * std::cos(i * CAD_PI / 10), q.y + rad * std::sin(i * CAD_PI / 10)});
        add(1, circ, c, 0);
        add(3, circ, edge, hi ? 0.8 : 0.5);
      }
    if (!pl.gis.label.empty())
      for (auto& x : pl.e) {
        if (!pl.shown(x)) continue;
        std::string v = x.get(pl.gis.label);
        if (v.empty()) continue;
        bool loop = false;
        auto p = cad_path(x, loop, 32);
        CPt at;
        if (x.type == CE_POINT && !x.p.empty()) at = T(x.p[0]) + CPt{4.5, -2};
        else if (!p.empty()) {
          CPt m{0, 0};
          for (auto& q : p) m = m + q;
          at = T(m * (1.0 / p.size())) + CPt{-pdf_width(to_ansi(v), false, 6) / 2, -2};
        } else continue;
        text(v, at.x, at.y, 6, false, 0x111827);
      }
    return;
  }
  // phase 2: la leyenda (arriba a la izquierda de la zona de dibujo), el norte y la atribución
  double lx = ax + 8, ly = ay + ah - 10;
  if (!field.empty()) {
    auto leg = cls.legend(other);
    if (!leg.empty()) {
      double w = std::max(90.0, pdf_width(to_ansi(field), true, 8) + 16);
      for (auto& l : leg) w = std::max(w, pdf_width(to_ansi(l.second), false, 6.5) + 30);
      double h = 18 + 11 * (double)leg.size();
      add(1, {{lx, ly - h}, {lx + w, ly - h}, {lx + w, ly}, {lx, ly}}, 0xFFFFFF, 0);
      add(3, {{lx, ly - h}, {lx + w, ly - h}, {lx + w, ly}, {lx, ly}}, 0x6B7280, 0.4);
      text(field, lx + 6, ly - 12, 8, true, 0x111827);
      for (size_t i = 0; i < leg.size(); i++) {
        double yy = ly - 24 - 11 * (double)i;
        add(1, {{lx + 6, yy}, {lx + 18, yy}, {lx + 18, yy + 7}, {lx + 6, yy + 7}}, leg[i].first, 0);
        add(3, {{lx + 6, yy}, {lx + 18, yy}, {lx + 18, yy + 7}, {lx + 6, yy + 7}}, 0x374151, 0.3);
        text(leg[i].second, lx + 23, yy + 1, 6.5, false, 0x1F2937);
      }
    }
  }
  if (!loc) return;
  // el norte, arriba a la derecha de la zona de dibujo
  double nx = ax + aw - 26, ny = ay + ah - 30, a = gis_north_deg(pl) * CAD_PI / 180;
  CPt u{std::cos(a), std::sin(a)}, nn{-u.y, u.x};
  CPt tip{nx + u.x * 16, ny + u.y * 16}, tail{nx - u.x * 12, ny - u.y * 12};
  add(1, {tip, CPt{tail.x + nn.x * 7, tail.y + nn.y * 7}, CPt{nx - u.x * 5, ny - u.y * 5}}, 0x111827, 0);
  add(3, {tip, CPt{tail.x + nn.x * 7, tail.y + nn.y * 7}, CPt{nx - u.x * 5, ny - u.y * 5}, CPt{tail.x - nn.x * 7, tail.y - nn.y * 7}}, 0x111827, 0.6);
  text("N", tip.x + u.x * 5 - 3, tip.y + u.y * 5 - 3, 9, true, 0x111827);
  // la atribución del mapa, abajo a la derecha (obligatoria)
  std::string at = gis_attrib(pl.gis.base);
  if (!at.empty()) {
    double tw = pdf_width(to_ansi(at), false, 6);
    add(1, {{ax + aw - tw - 8, ay}, {ax + aw, ay}, {ax + aw, ay + 10}, {ax + aw - tw - 8, ay + 10}}, 0xFFFFFF, 0);
    text(at, ax + aw - tw - 4, ay + 3, 6, false, 0x374151);
  }
}
''';

// Dentro de la vista del plano (CadView): el mapa de fondo (con las teselas en otro hilo), los colores
// por un dato, los rótulos, la leyenda y la atribución, y las órdenes del SIG.
const _budgetGisView = r'''
  // ---- el SIG
  std::vector<unsigned char> gis_px;   // el mapa ya compuesto para la vista
  std::string gis_sig;                 // de qué vista es (centro, escala, tamaño, mapa…)
  int gis_missing = 0;
  std::atomic<bool> gis_busy{false}, gis_done{false};
  bool gis_point_next = false;                       // GISPUNTO: el punto que se pone lleva datos
  std::function<void(int)> on_gis_point;             // la ventana pide sus datos
  static void gis_poll(void* v) {
    CadView* me = (CadView*)v;
    if (me->gis_done.exchange(false)) { me->gis_sig.clear(); me->redraw(); }
    if (me->gis_busy) Fl::repeat_timeout(0.25, gis_poll, v);
  }
  void draw_gis_map() {
    if (!pl || !pl->gis.located() || gis_template(pl->gis.base).empty() || sc <= 0) return;
    int W = w(), H = h();
    GisAff A;
    A.a0 = cx - W / 2.0 / sc;
    A.a1 = 1 / sc;
    A.b0 = cy + H / 2.0 / sc;
    A.b2 = -1 / sc;
    int z = gis_zoom(*pl, A);
    bool dark = T().dark;
    uchar r, g, b;
    Fl::get_color(bg(), r, g, b);
    unsigned bgc = (unsigned)r << 16 | (unsigned)g << 8 | b;
    char sig[256];
    std::snprintf(sig, sizeof sig, "%.9g %.9g %.9g %d %d %.9g %.9g %.6g %.4g %d %u %d", cx, cy, sc, W, H, pl->gis.lat, pl->gis.lon, pl->gis.rot, pl->gis.op, z, bgc, (int)dark);
    std::string key = std::string(sig) + pl->gis.base;
    if (key != gis_sig) {
      gis_compose(*pl, W, H, A, z, bgc, gis_px, &gis_missing);
      gis_sig = key;
      if (gis_missing > 0) {
        auto need = gis_needed(*pl, W, H, A, z);
        bool offscreen = !window() || !window()->shown() || fl_getenv("DMS_GIS_SYNC");
        if (offscreen) {   // una captura o una lámina: se esperan
          gis_fetch(pl->gis.base, need);
          gis_compose(*pl, W, H, A, z, bgc, gis_px, &gis_missing);
        } else if (!gis_busy.exchange(true)) {   // en pantalla: en otro hilo, y se vuelve a dibujar al llegar
          std::string base = pl->gis.base;
          std::thread([this, base, need] {
            gis_fetch(base, need);
            gis_done = true;
            gis_busy = false;
          }).detach();
          Fl::add_timeout(0.25, gis_poll, this);
        }
      }
    }
    if (gis_px.size() == (size_t)W * H * 3) fl_draw_image(gis_px.data(), x(), y(), W, H, 3);
  }
  Fl_Color gis_col(unsigned c) const { return fl_rgb_color((uchar)(c >> 16), (uchar)(c >> 8), (uchar)c); }
  // Las áreas con el dato, rellenas de su color (debajo del dibujo).
  void draw_gis_fills() {
    if (!pl || pl->gis.field.empty()) return;
    GisClasses cls = gis_plan_classes(*pl, pl->gis.field);
    for (auto& x : pl->e) {
      unsigned c;
      if (!pl->shown(x) || !cls.color(x.get(pl->gis.field), c)) continue;
      bool loop = false;
      auto p = cad_path(x, loop, 64);
      if (!loop || p.size() < 3) continue;
      fl_color(mix(gis_col(c), bg(), 0.45f));
      fl_begin_complex_polygon();
      for (auto& q : p) fl_vertex(SX(q.x), SY(q.y));
      fl_end_complex_polygon();
    }
  }
  // Los puntos con datos (con su color), los rótulos, la leyenda, el norte y la atribución.
  void draw_gis_marks() {
    if (!pl) return;
    const std::string& field = pl->gis.field;
    bool other = false;
    GisClasses cls = field.empty() ? GisClasses() : gis_plan_classes(*pl, field, &other);
    int X0 = x(), Y0 = y(), X1 = x() + w(), Y1 = y() + h();
    bool any = false;
    for (auto& e : pl->e) {
      if (!pl->shown(e) || e.type != CE_POINT || e.p.empty()) continue;
      unsigned c = 0;
      bool has = !field.empty() && cls.color(e.get(field), c);
      if (!has && e.data.empty()) continue;
      int X = SX(e.p[0].x), Y = SY(e.p[0].y);
      if (X < X0 - 8 || X > X1 + 8 || Y < Y0 - 8 || Y > Y1 + 8) continue;
      any = true;
      int r = sel.count(e.id) ? 7 : 5;
      fl_color(has ? gis_col(c) : (T().dark ? FL_WHITE : fl_rgb_color(255, 255, 255)));
      fl_pie(X - r, Y - r, 2 * r, 2 * r, 0, 360);
      fl_color(sel.count(e.id) ? T().accent : fl_rgb_color(31, 41, 55));
      fl_line_style(FL_SOLID, sel.count(e.id) ? 2 : 1);
      fl_arc(X - r, Y - r, 2 * r, 2 * r, 0, 360);
      fl_line_style(0);
    }
    if (!pl->gis.label.empty()) {
      fl_font(FL_HELVETICA, 11);
      fl_color(T().dark ? fl_rgb_color(229, 231, 235) : fl_rgb_color(17, 24, 39));
      for (auto& e : pl->e) {
        if (!pl->shown(e)) continue;
        std::string v = e.get(pl->gis.label);
        if (v.empty()) continue;
        bool loop = false;
        auto p = cad_path(e, loop, 32);
        if (p.empty()) continue;
        int X, Y;
        if (e.type == CE_POINT) { X = SX(e.p[0].x) + 8; Y = SY(e.p[0].y) + 4; }
        else {
          CPt m{0, 0};
          for (auto& q : p) m = m + q;
          m = m * (1.0 / p.size());
          X = SX(m.x) - (int)fl_width(v.c_str()) / 2;
          Y = SY(m.y) + 4;
        }
        if (X > X1 || Y < Y0 || Y > Y1 + 12 || X + 200 < X0) continue;
        fl_draw(v.c_str(), X, Y);
      }
    }
    (void)any;
    // la leyenda, arriba a la izquierda
    if (!field.empty() && !ro) {
      auto leg = cls.legend(other);
      if (!leg.empty()) {
        fl_font(FL_HELVETICA_BOLD, 12);
        int lw = (int)fl_width(field.c_str()) + 20;
        fl_font(FL_HELVETICA, 11);
        for (auto& l : leg) lw = std::max(lw, (int)fl_width(l.second.c_str()) + 36);
        int lh = 26 + 17 * (int)leg.size(), lx = X0 + 10, ly = Y0 + 10;
        fl_color(mix(bg(), T().dark ? FL_BLACK : FL_WHITE, 0.6f));
        fl_rectf(lx, ly, lw, lh);
        fl_color(mix(bg(), T().dark ? FL_WHITE : FL_BLACK, 0.3f));
        fl_rect(lx, ly, lw, lh);
        fl_color(T().dark ? FL_WHITE : FL_BLACK);
        fl_font(FL_HELVETICA_BOLD, 12);
        fl_draw(field.c_str(), lx + 8, ly + 17);
        fl_font(FL_HELVETICA, 11);
        for (size_t i = 0; i < leg.size(); i++) {
          int yy = ly + 26 + 17 * (int)i;
          fl_color(gis_col(leg[i].first));
          fl_rectf(lx + 8, yy + 2, 16, 11);
          fl_color(fl_rgb_color(55, 65, 81));
          fl_rect(lx + 8, yy + 2, 16, 11);
          fl_color(T().dark ? fl_rgb_color(229, 231, 235) : fl_rgb_color(31, 41, 55));
          fl_draw(leg[i].second.c_str(), lx + 30, yy + 12);
        }
      }
    }
    if (!pl->gis.located()) return;
    // el norte, arriba a la derecha
    {
      double a = gis_north_deg(*pl) * CAD_PI / 180;
      double ux = std::cos(a), uy = -std::sin(a);   // en pantalla, Y hacia abajo
      int nx = X1 - 30, ny = Y0 + 38;
      fl_color(T().dark ? FL_WHITE : fl_rgb_color(17, 24, 39));
      fl_begin_polygon();
      fl_vertex(nx + ux * 17, ny + uy * 17);
      fl_vertex(nx - ux * 11 - uy * 7, ny - uy * 11 + ux * 7);
      fl_vertex(nx - ux * 5, ny - uy * 5);
      fl_end_polygon();
      fl_line_style(FL_SOLID, 1);
      fl_begin_loop();
      fl_vertex(nx + ux * 17, ny + uy * 17);
      fl_vertex(nx - ux * 11 - uy * 7, ny - uy * 11 + ux * 7);
      fl_vertex(nx - ux * 5, ny - uy * 5);
      fl_vertex(nx - ux * 11 + uy * 7, ny - uy * 11 - ux * 7);
      fl_end_loop();
      fl_font(FL_HELVETICA_BOLD, 12);
      fl_draw("N", (int)(nx + ux * 25) - 4, (int)(ny + uy * 25) + 5);
    }
    // la atribución del mapa, abajo a la derecha
    std::string at = gis_attrib(pl->gis.base);
    if (!at.empty() && !gis_template(pl->gis.base).empty()) {
      fl_font(FL_HELVETICA, 10);
      int tw = (int)fl_width(at.c_str()) + 10;
      fl_color(mix(bg(), T().dark ? FL_BLACK : FL_WHITE, 0.4f));
      fl_rectf(X1 - tw, Y1 - 16, tw, 16);
      fl_color(T().dark ? fl_rgb_color(209, 213, 219) : fl_rgb_color(55, 65, 81));
      fl_draw(at.c_str(), X1 - tw + 5, Y1 - 4);
    }
  }
  // La latitud y la longitud de un punto del plano («40,416800, -3,703800»), o vacío.
  std::string gis_ll_text(CPt p) const {
    if (!pl || !pl->gis.located()) return "";
    double la, lo;
    GisGeo(*pl).to_ll(p, la, lo);
    return number(la, 6, false) + ", " + number(lo, 6, false);
  }
  // Las órdenes del SIG. Devuelve si era una de ellas.
  bool gis_command(const std::string& u) {
    auto words = split(u, ' ');
    words.erase(std::remove(words.begin(), words.end(), std::string()), words.end());
    if (words.empty()) return false;
    const std::string& c = words[0];
    std::string rest = trim(u.substr(std::min(u.size(), u.find(c) + c.size())));
    if (c == "GISPUNTO" || c == "GISPOINT") {
      if (pl) { edit(); pl->ensure(tx::GIS_L_POINTS, 1); pl->cur = tx::GIS_L_POINTS; changed(); }
      start(CT_POINT);
      gis_point_next = true;
      prompt = tx::CAD_P_GISPOINT;
      if (on_prompt) on_prompt();
      return true;
    }
    if (c == "SIG" || c == "GIS" || c == "UBICAR" || c == "LOCATE") {   // SIG lat lon [giro]
      std::vector<double> v;
      std::string t = rest;
      for (auto& ch : t)
        if (ch == ';' || ch == '\t') ch = ' ';
      // «40,4168 -3,7038» (comas decimales) o «40.4168, -3.7038, 15» (comas que separan)
      bool comma_sep = t.find('.') != std::string::npos;
      for (auto& w2 : split(t, comma_sep ? ',' : ' '))
        for (auto& w3 : split(trim(w2), ' ')) {
          double d;
          if (!trim(w3).empty() && num(w3, d)) v.push_back(d);
        }
      if (words.size() >= 2 && (words[1] == "-" || fold(words[1]) == "no")) {
        if (pl) { edit(); pl->gis.lat = pl->gis.lon = std::numeric_limits<double>::quiet_NaN(); changed(); }
        say(tx::GIS_M_UNLOCATED);
        return true;
      }
      if (v.size() < 2 || v[0] < -85 || v[0] > 85 || v[1] < -180 || v[1] > 180) { say(tx::GIS_ASK_LOCATE); return true; }
      if (pl) {
        edit();
        pl->gis.lat = v[0];
        pl->gis.lon = v[1];
        if (v.size() > 2) pl->gis.rot = v[2];
        if (pl->gis.base == "none") pl->gis.base = "osm";
        gis_sig.clear();
        changed();
        say(fmt(tx::GIS_M_LOCATED, {number(v[0], 6, false), number(v[1], 6, false), gis_base_name(pl->gis.base)}));
      }
      return true;
    }
    if (c == "MAPA" || c == "BASEMAP") {
      std::string k = gis_base_key(rest);
      if (k.empty()) { say(tx::GIS_ASK_BASE); return true; }
      if (pl) { edit(); pl->gis.base = k; gis_sig.clear(); changed(); }
      say(fmt(tx::GIS_M_BASE, {gis_base_name(k)}) + (pl && !pl->gis.located() && k != "none" ? std::string("  \xc2\xb7  ") + tx::GIS_M_UNLOCATED : std::string()));
      return true;
    }
    if (c == "OPACIDAD" || c == "OPACITY") {
      double v;
      if (!user_num(rest, v)) { say(tx::GIS_ASK_OPACITY); return true; }
      if (v > 1) v /= 100;   // «75» es un 75 %
      v = std::max(0.0, std::min(1.0, v));
      if (pl) { edit(); pl->gis.op = v; gis_sig.clear(); changed(); }
      say(fmt(tx::GIS_M_OPACITY, {number(v * 100, 0)}));
      return true;
    }
    if (c == "SIGCOLOR" || c == "GISCOLOR") {
      if (pl) { edit(); pl->gis.field = rest; changed(); }
      say(rest.empty() ? std::string(tx::GIS_M_NOCOLOR) : fmt(tx::GIS_M_COLOR, {rest}));
      return true;
    }
    if (c == "SIGROTULO" || c == "GISLABEL") {
      if (pl) { edit(); pl->gis.label = rest; changed(); }
      say(rest.empty() ? std::string(tx::GIS_M_NOLABEL) : fmt(tx::GIS_M_LABEL, {rest}));
      return true;
    }
    if (c == "SIGDATO" || c == "GISDATA") {   // SIGDATO clave = valor; …  (a lo elegido)
      if (!pl || sel.empty()) { say(tx::GIS_M_NOSEL); return true; }
      edit();
      int n = 0;
      for (int id : sel)
        if (CadEnt* x = pl->find(id)) { gis_parse_data(rest, *x); n++; }
      changed();
      say(fmt(tx::GIS_M_DATA, {std::to_string(n)}));
      return true;
    }
    return false;
  }
''';
