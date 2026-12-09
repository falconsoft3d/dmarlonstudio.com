part of 'tk_examples.dart';

// El código en C++ de Presupuestos de obra (tk_showcase_cpp_budget.dart): va
// tal cual en Form1.cpp, después de los textos (namespace tx).
const _budgetIncludes = r'''#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cctype>
#include <cstring>
#include <ctime>
#include <fstream>
#include <functional>
#include <map>
#include <memory>
#include <set>
#include <sstream>
#include <string>
#include <thread>
#include <vector>
#include <FL/Fl_Box.H>
#include <FL/Fl_Button.H>
#include <FL/Fl_Check_Button.H>
#include <FL/Fl_Choice.H>
#include <FL/Fl_Double_Window.H>
#include <FL/Fl_Image_Surface.H>
#include <FL/Fl_BMP_Image.H>
#include <FL/Fl_GIF_Image.H>
#include <FL/Fl_Input.H>
#include <FL/Fl_JPEG_Image.H>
#include <FL/Fl_Multiline_Input.H>
#include <FL/Fl_Output.H>
#include <FL/Fl_PNG_Image.H>
#include <FL/Fl_RGB_Image.H>
#include <FL/Fl_Scrollbar.H>
#include <FL/Fl_Table_Row.H>
#include <FL/Fl_Text_Buffer.H>
#include <FL/Fl_Text_Editor.H>
#include <FL/Fl_Tree.H>
#include <FL/Fl_Tree_Item.H>
#include <FL/filename.H>
#include <FL/fl_ask.H>
#include <FL/fl_draw.H>
#include <FL/fl_utf8.h>
#include <FL/platform.H>
#ifdef _WIN32
#include <windows.h>
#else
#include <dlfcn.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#endif
#ifdef __APPLE__
#include <CoreGraphics/CoreGraphics.h>
#endif
''';

const _budgetCode = r'''
// Presupuestos de obra (BIM30). Required Notice: Copyright (c) 2026 Marlon Falcón Hernández (https://bim30.com)
// Licencia: PolyForm Noncommercial 1.0.0 <https://polyformproject.org/licenses/noncommercial/1.0.0>.
// Libre para aprender y para cualquier fin no comercial; el uso profesional o comercial
// necesita una licencia profesional de BIM30 (https://bim30.com/licencia).

// ============================================================ el modelo
namespace pb {

// ---- textos y números
inline std::string fmt(const char* pat, std::initializer_list<std::string> a) {
  std::vector<std::string> v(a);
  std::string s = pat, out;
  for (size_t i = 0; i < s.size(); i++) {
    if (s[i] == '{' && i + 2 < s.size() && s[i + 2] == '}' && s[i + 1] >= '0' && s[i + 1] <= '9') {
      size_t k = (size_t)(s[i + 1] - '0');
      if (k < v.size()) out += v[k];
      i += 2;
    } else {
      out += s[i];
    }
  }
  return out;
}
inline std::string trim(const std::string& s) {
  size_t a = s.find_first_not_of(" \t\r\n");
  if (a == std::string::npos) return "";
  size_t b = s.find_last_not_of(" \t\r\n");
  return s.substr(a, b - a + 1);
}
inline std::vector<std::string> split(const std::string& s, char c) {
  std::vector<std::string> v;
  std::string cur;
  for (char ch : s) {
    if (ch == c) {
      v.push_back(cur);
      cur.clear();
    } else {
      cur += ch;
    }
  }
  v.push_back(cur);
  return v;
}
inline bool ends_with(const std::string& s, const char* e) {
  size_t n = std::strlen(e);
  return s.size() >= n && s.compare(s.size() - n, n, e) == 0;
}
inline bool starts_with(const std::string& s, const std::string& p) { return s.compare(0, p.size(), p) == 0; }
// «12.5» o «12,5» (como en los BC3); vacío: no hay número.
inline bool num(const std::string& s0, double& out) {
  std::string s = trim(s0);
  if (s.empty()) return false;
  for (auto& ch : s)
    if (ch == ',') ch = '.';
  char* e = nullptr;
  double v = std::strtod(s.c_str(), &e);
  if (e == s.c_str()) return false;
  out = v;
  return true;
}
// Lo que escribe el usuario: «1.234,50 €», «15 %», «1,234.5» o «-2».
inline bool user_num(const std::string& s0, double& out) {
  std::string t;
  for (size_t i = 0; i < s0.size(); i++) {
    unsigned char c = (unsigned char)s0[i];
    if ((c >= '0' && c <= '9') || c == '.' || c == ',' || c == '-' || c == '+') t += (char)c;
  }
  if (t.empty()) return false;
  size_t lc = t.rfind(','), ld = t.rfind('.');
  if (lc != std::string::npos && ld != std::string::npos) {
    char dec = lc > ld ? ',' : '.', th = dec == ',' ? '.' : ',';
    std::string u;
    for (char c : t)
      if (c != th) u += c == dec ? '.' : c;
    t = u;
  } else {
    for (auto& c : t)
      if (c == ',') c = '.';
    // «1.234.567»: varios puntos son de miles.
    if (std::count(t.begin(), t.end(), '.') > 1) t.erase(std::remove(t.begin(), t.end(), '.'), t.end());
  }
  char* e = nullptr;
  double v = std::strtod(t.c_str(), &e);
  if (e == t.c_str() || *e) return false;
  out = v;
  return true;
}
inline double round2(double v) { return (v >= 0 ? std::floor(v * 100 + 0.5 + 1e-9) : -std::floor(-v * 100 + 0.5 + 1e-9)) / 100; }
// Con los separadores de miles y decimales del idioma.
inline std::string number(double v, int dec = 2, bool thousands = true) {
  char buf[64];
  std::snprintf(buf, sizeof buf, "%.*f", dec, std::fabs(v));
  std::string s = buf, ip = s, fp;
  size_t dot = s.find('.');
  if (dot != std::string::npos) {
    ip = s.substr(0, dot);
    fp = s.substr(dot + 1);
  }
  std::string o;
  int n = 0;
  for (int i = (int)ip.size() - 1; i >= 0; i--) {
    o.insert(o.begin(), ip[(size_t)i]);
    if (thousands && ++n % 3 == 0 && i > 0) o.insert(0, tx::THOUSANDS);
  }
  if (!fp.empty()) o += std::string(tx::DECIMAL) + fp;
  bool zero = std::fabs(v) * std::pow(10.0, dec) < 0.5;
  return (v < 0 && !zero ? "-" : "") + o;
}
// Cantidades: hasta 4 decimales, sin ceros de sobra (pero al menos 2).
inline std::string qty(double v) {
  std::string s = number(v, 4);
  size_t d = s.find(tx::DECIMAL);
  if (d == std::string::npos) return s;
  while (s.size() > d + std::strlen(tx::DECIMAL) + 2 && s.back() == '0') s.pop_back();
  return s;
}
// Un número para el BC3 y SQLite: punto decimal, sin ceros de sobra.
inline std::string plain(double v, int dec = 6) {
  char buf[64];
  std::snprintf(buf, sizeof buf, "%.*f", dec, v);
  std::string s = buf;
  if (s.find('.') != std::string::npos) {
    while (!s.empty() && s.back() == '0') s.pop_back();
    if (!s.empty() && s.back() == '.') s.pop_back();
  }
  if (s == "-0") s = "0";
  return s;
}
inline std::string pct(double v) { return number(v, 2) + " %"; }
// Minúsculas y sin acentos, para buscar.
inline std::string fold(const std::string& s) {
  static const char* m = "aaaaaaaceeeeiiiidnooooo/ouuuuyty";
  std::string o;
  for (size_t i = 0; i < s.size(); i++) {
    unsigned char c = (unsigned char)s[i];
    if (c < 128) {
      o += (char)std::tolower(c);
    } else if (c == 0xC3 && i + 1 < s.size()) {
      unsigned char d = (unsigned char)s[++i];
      o += d >= 0x80 && d <= 0xBF ? m[d & 0x1F] : '?';
    } else {
      o += (char)c;
    }
  }
  return o;
}
inline std::string upper(std::string s) {
  for (auto& c : s) c = (char)std::toupper((unsigned char)c);
  return s;
}
inline std::string base_name(const std::string& path) {
  size_t p = path.find_last_of("/\\");
  return p == std::string::npos ? path : path.substr(p + 1);
}
// Un nombre que sirve para un archivo: sin barras ni caracteres que Windows no admite.
inline std::string safe_name(const std::string& n) {
  std::string o;
  for (char c : n) o += std::strchr("/\\:*?\"<>|", c) && c ? '-' : c;
  while (!o.empty() && (o.back() == ' ' || o.back() == '.')) o.pop_back();
  return o.empty() ? "obra" : o;
}
inline std::string strip_ext(const std::string& f) {
  size_t d = f.rfind('.');
  return d == std::string::npos || d == 0 ? f : f.substr(0, d);
}
inline std::string ext_of(const std::string& f) {
  size_t d = f.rfind('.'), s = f.find_last_of("/\\");
  if (d == std::string::npos || (s != std::string::npos && d < s)) return "";
  std::string e = f.substr(d + 1);
  for (auto& c : e) c = (char)std::tolower((unsigned char)c);
  return e;
}
inline std::string today_ddmmyyyy() {
  std::time_t t = std::time(nullptr);
  std::tm tm = *std::localtime(&t);
  char b[16];
  std::snprintf(b, sizeof b, "%02d%02d%04d", tm.tm_mday, tm.tm_mon + 1, tm.tm_year + 1900);
  return b;
}
inline bool read_file(const std::string& path, std::string& out) {
  std::ifstream in(path, std::ios::binary);
  if (!in) return false;
  std::ostringstream ss;
  ss << in.rdbuf();
  out = ss.str();
  return true;
}
inline bool write_file(const std::string& path, const std::string& data) {
  std::ofstream out(path, std::ios::binary);
  if (!out) return false;
  out << data;
  return (bool)out;
}

// Fórmulas de las mediciones: + - * / ^, paréntesis y las variables a, b, c y d
// (unidades, largo, ancho y alto), como en FIEBDC-3.
struct Expr {
  const char* p;
  const double* v;
  bool ok = true;
  int depth = 0;
  void sp() { while (*p == ' ') p++; }
  double atom() {
    sp();
    if (++depth > 200) { ok = false; return 0; }
    if (*p == '(') {
      p++;
      double r = sum();
      sp();
      if (*p == ')') p++;
      else ok = false;
      return r;
    }
    if (*p == '-') { p++; return -atom(); }
    if (*p == '+') { p++; return atom(); }
    char c = (char)std::tolower((unsigned char)*p);
    if (c >= 'a' && c <= 'd') { p++; return v[c - 'a']; }
    if ((*p >= '0' && *p <= '9') || *p == '.' || *p == ',') {
      std::string n;
      while ((*p >= '0' && *p <= '9') || *p == '.' || *p == ',') n += *p++;
      double r = 0;
      if (!num(n, r)) ok = false;
      return r;
    }
    ok = false;
    return 0;
  }
  double power() {
    double b = atom();
    sp();
    if (*p == '^') { p++; return std::pow(b, power()); }
    return b;
  }
  double prod() {
    double r = power();
    for (;;) {
      sp();
      if (*p == '*' || *p == 'x' || *p == 'X') { p++; r *= power(); }
      else if (*p == '/') { p++; double d = power(); if (d == 0) ok = false; else r /= d; }
      else return r;
    }
  }
  double sum() {
    double r = prod();
    for (;;) {
      sp();
      if (*p == '+') { p++; r += prod(); }
      else if (*p == '-') { p++; r -= prod(); }
      else return r;
    }
  }
};
inline bool eval(const std::string& e, const double v[4], double& out) {
  if (trim(e).empty()) return false;
  Expr x{e.c_str(), v};
  out = x.sum();
  x.sp();
  return x.ok && *x.p == 0 && std::isfinite(out);
}


// ---- SHA-256 y PBKDF2-HMAC-SHA256 (para guardar el PIN: un resumen con sal, nunca el PIN)
struct Sha256 {
  uint32_t h[8] = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19};
  unsigned char buf[64];
  size_t n = 0;
  uint64_t len = 0;
  static uint32_t rotr(uint32_t x, int r) { return (x >> r) | (x << (32 - r)); }
  void block(const unsigned char* p) {
    static const uint32_t k[64] = {
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
        0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
        0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
        0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2};
    uint32_t w[64];
    for (int i = 0; i < 16; i++) w[i] = (uint32_t)p[4 * i] << 24 | (uint32_t)p[4 * i + 1] << 16 | (uint32_t)p[4 * i + 2] << 8 | p[4 * i + 3];
    for (int i = 16; i < 64; i++) {
      uint32_t s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3), s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint32_t a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7];
    for (int i = 0; i < 64; i++) {
      uint32_t t1 = hh + (rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)) + ((e & f) ^ (~e & g)) + k[i] + w[i];
      uint32_t t2 = (rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)) + ((a & b) ^ (a & c) ^ (b & c));
      hh = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
    }
    h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
  }
  void add(const std::string& s) {
    for (unsigned char ch : s) {
      buf[n++] = ch;
      if (n == 64) { block(buf); n = 0; }
    }
    len += s.size();
  }
  std::string digest() {
    uint64_t bits = len * 8;
    add(std::string(1, '\x80'));
    while (n != 56) add(std::string(1, '\0'));
    std::string l(8, '\0');
    for (int i = 0; i < 8; i++) l[(size_t)i] = (char)(bits >> (56 - 8 * i));
    add(l);
    std::string out(32, '\0');
    for (int i = 0; i < 8; i++)
      for (int j = 0; j < 4; j++) out[(size_t)(4 * i + j)] = (char)(h[i] >> (24 - 8 * j));
    return out;
  }
};
inline std::string sha256(const std::string& s) {
  Sha256 x;
  x.add(s);
  return x.digest();
}
inline std::string hex(const std::string& raw) {
  static const char* d = "0123456789abcdef";
  std::string o;
  for (unsigned char c : raw) { o += d[c >> 4]; o += d[c & 15]; }
  return o;
}
inline std::string unhex(const std::string& h) {
  std::string o;
  for (size_t i = 0; i + 1 < h.size(); i += 2) o += (char)std::strtol(h.substr(i, 2).c_str(), nullptr, 16);
  return o;
}
inline std::string hmac_sha256(std::string key, const std::string& msg) {
  if (key.size() > 64) key = sha256(key);
  key.resize(64, '\0');
  std::string ip(64, '\0'), op(64, '\0');
  for (int i = 0; i < 64; i++) { ip[(size_t)i] = (char)(key[(size_t)i] ^ 0x36); op[(size_t)i] = (char)(key[(size_t)i] ^ 0x5c); }
  return sha256(op + sha256(ip + msg));
}
// PBKDF2-HMAC-SHA256 con una salida de 32 bytes.
inline std::string pbkdf2_sha256(const std::string& pass, const std::string& salt, int iterations) {
  std::string u = hmac_sha256(pass, salt + std::string("\0\0\0\1", 4)), t = u;
  for (int i = 1; i < iterations; i++) {
    u = hmac_sha256(pass, u);
    for (size_t k = 0; k < t.size(); k++) t[k] = (char)(t[k] ^ u[k]);
  }
  return t;
}
// 16 bytes para la sal: del sistema si puede, si no del reloj y la memoria (la sal no es secreta, solo distinta).
inline std::string random_salt() {
  std::string r;
#ifndef _WIN32
  if (FILE* f = std::fopen("/dev/urandom", "rb")) {
    char b[16];
    if (std::fread(b, 1, 16, f) == 16) r.assign(b, 16);
    std::fclose(f);
  }
#endif
  if (r.empty()) {
    static unsigned counter = 0;
    auto t = std::chrono::high_resolution_clock::now().time_since_epoch().count();
    r = sha256(std::to_string(t) + ":" + std::to_string((uintptr_t)&r) + ":" + std::to_string(++counter) + ":" + std::to_string(std::clock())).substr(0, 16);
  }
  return r;
}

// ---- la licencia: uso educativo libre, uso profesional con una clave firmada
// La clave lleva los datos del titular firmados con Ed25519; la app solo tiene
// la clave pública, así que comprueba la firma sin conexión y nadie puede
// fabricar una clave nueva sin la clave privada de quien vende las licencias.
namespace lic {

// SHA-512 (FIPS 180-4)
static const uint64_t SHA_K[80] = {
    0x428a2f98d728ae22ULL, 0x7137449123ef65cdULL, 0xb5c0fbcfec4d3b2fULL, 0xe9b5dba58189dbbcULL, 0x3956c25bf348b538ULL, 0x59f111f1b605d019ULL,
    0x923f82a4af194f9bULL, 0xab1c5ed5da6d8118ULL, 0xd807aa98a3030242ULL, 0x12835b0145706fbeULL, 0x243185be4ee4b28cULL, 0x550c7dc3d5ffb4e2ULL,
    0x72be5d74f27b896fULL, 0x80deb1fe3b1696b1ULL, 0x9bdc06a725c71235ULL, 0xc19bf174cf692694ULL, 0xe49b69c19ef14ad2ULL, 0xefbe4786384f25e3ULL,
    0x0fc19dc68b8cd5b5ULL, 0x240ca1cc77ac9c65ULL, 0x2de92c6f592b0275ULL, 0x4a7484aa6ea6e483ULL, 0x5cb0a9dcbd41fbd4ULL, 0x76f988da831153b5ULL,
    0x983e5152ee66dfabULL, 0xa831c66d2db43210ULL, 0xb00327c898fb213fULL, 0xbf597fc7beef0ee4ULL, 0xc6e00bf33da88fc2ULL, 0xd5a79147930aa725ULL,
    0x06ca6351e003826fULL, 0x142929670a0e6e70ULL, 0x27b70a8546d22ffcULL, 0x2e1b21385c26c926ULL, 0x4d2c6dfc5ac42aedULL, 0x53380d139d95b3dfULL,
    0x650a73548baf63deULL, 0x766a0abb3c77b2a8ULL, 0x81c2c92e47edaee6ULL, 0x92722c851482353bULL, 0xa2bfe8a14cf10364ULL, 0xa81a664bbc423001ULL,
    0xc24b8b70d0f89791ULL, 0xc76c51a30654be30ULL, 0xd192e819d6ef5218ULL, 0xd69906245565a910ULL, 0xf40e35855771202aULL, 0x106aa07032bbd1b8ULL,
    0x19a4c116b8d2d0c8ULL, 0x1e376c085141ab53ULL, 0x2748774cdf8eeb99ULL, 0x34b0bcb5e19b48a8ULL, 0x391c0cb3c5c95a63ULL, 0x4ed8aa4ae3418acbULL,
    0x5b9cca4f7763e373ULL, 0x682e6ff3d6b2b8a3ULL, 0x748f82ee5defb2fcULL, 0x78a5636f43172f60ULL, 0x84c87814a1f0ab72ULL, 0x8cc702081a6439ecULL,
    0x90befffa23631e28ULL, 0xa4506cebde82bde9ULL, 0xbef9a3f7b2c67915ULL, 0xc67178f2e372532bULL, 0xca273eceea26619cULL, 0xd186b8c721c0c207ULL,
    0xeada7dd6cde0eb1eULL, 0xf57d4f7fee6ed178ULL, 0x06f067aa72176fbaULL, 0x0a637dc5a2c898a6ULL, 0x113f9804bef90daeULL, 0x1b710b35131c471bULL,
    0x28db77f523047d84ULL, 0x32caab7b40c72493ULL, 0x3c9ebe0a15c9bebcULL, 0x431d67c49c100d4cULL, 0x4cc5d4becb3e42b6ULL, 0x597f299cfc657e2aULL,
    0x5fcb6fab3ad6faecULL, 0x6c44198c4a475817ULL};

inline uint64_t ror64(uint64_t x, int n) { return (x >> n) | (x << (64 - n)); }

inline std::string sha512(const std::string& msg) {
  uint64_t h[8] = {0x6a09e667f3bcc908ULL, 0xbb67ae8584caa73bULL, 0x3c6ef372fe94f82bULL, 0xa54ff53a5f1d36f1ULL,
                   0x510e527fade682d1ULL, 0x9b05688c2b3e6c1fULL, 0x1f83d9abfb41bd6bULL, 0x5be0cd19137e2179ULL};
  std::string m = msg;
  uint64_t bits = (uint64_t)msg.size() * 8;
  m += (char)0x80;
  while (m.size() % 128 != 112) m += (char)0;
  for (int i = 0; i < 8; i++) m += (char)0;   // los 64 bits altos de la longitud
  for (int i = 7; i >= 0; i--) m += (char)((bits >> (8 * i)) & 0xff);
  for (size_t off = 0; off < m.size(); off += 128) {
    uint64_t w[80];
    for (int i = 0; i < 16; i++) {
      w[i] = 0;
      for (int j = 0; j < 8; j++) w[i] = (w[i] << 8) | (unsigned char)m[off + i * 8 + j];
    }
    for (int i = 16; i < 80; i++) {
      uint64_t s0 = ror64(w[i - 15], 1) ^ ror64(w[i - 15], 8) ^ (w[i - 15] >> 7);
      uint64_t s1 = ror64(w[i - 2], 19) ^ ror64(w[i - 2], 61) ^ (w[i - 2] >> 6);
      w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint64_t a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7];
    for (int i = 0; i < 80; i++) {
      uint64_t S1 = ror64(e, 14) ^ ror64(e, 18) ^ ror64(e, 41);
      uint64_t ch = (e & f) ^ (~e & g);
      uint64_t t1 = hh + S1 + ch + SHA_K[i] + w[i];
      uint64_t S0 = ror64(a, 28) ^ ror64(a, 34) ^ ror64(a, 39);
      uint64_t mj = (a & b) ^ (a & c) ^ (b & c);
      uint64_t t2 = S0 + mj;
      hh = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
    }
    h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
  }
  std::string out;
  for (int i = 0; i < 8; i++)
    for (int j = 7; j >= 0; j--) out += (char)((h[i] >> (8 * j)) & 0xff);
  return out;
}

// Ed25519: solo la comprobación de la firma (RFC 8032), con la aritmética de
// TweetNaCl: un número del cuerpo son 16 trozos de 16 bits.
typedef int64_t gf[16];
static const gf GF0 = {0}, GF1 = {1};
static const gf ED_D = {0x78a3, 0x1359, 0x4dca, 0x75eb, 0xd8ab, 0x4141, 0x0a4d, 0x0070, 0xe898, 0x7779, 0x4079, 0x8cc7, 0xfe73, 0x2b6f, 0x6cee, 0x5203};
static const gf ED_D2 = {0xf159, 0x26b2, 0x9b94, 0xebd6, 0xb156, 0x8283, 0x149a, 0x00e0, 0xd130, 0xeef3, 0x80f2, 0x198e, 0xfce7, 0x56df, 0xd9dc, 0x2406};
static const gf ED_X = {0xd51a, 0x8f25, 0x2d60, 0xc956, 0xa7b2, 0x9525, 0xc760, 0x692c, 0xdc5c, 0xfdd6, 0xe231, 0xc0a4, 0x53fe, 0xcd6e, 0x36d3, 0x2169};
static const gf ED_Y = {0x6658, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666};
static const gf ED_I = {0xa0b0, 0x4a0e, 0x1b27, 0xc4ee, 0xe478, 0xad2f, 0x1806, 0x2f43, 0xd7a7, 0x3dfb, 0x0099, 0x2b4d, 0xdf0b, 0x4fc1, 0x2480, 0x2b83};
static const int64_t ED_L[32] = {0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14,
                                 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x10};

inline void fset(gf r, const gf a) { for (int i = 0; i < 16; i++) r[i] = a[i]; }
inline void car(gf o) {
  for (int i = 0; i < 16; i++) {
    o[i] += 65536;
    int64_t c = o[i] >> 16;
    o[(i + 1) * (i < 15)] += c - 1 + 37 * (c - 1) * (i == 15);
    o[i] -= c * 65536;
  }
}
inline void sel(gf p, gf q, int b) {
  int64_t c = ~((int64_t)b - 1);
  for (int i = 0; i < 16; i++) {
    int64_t t = c & (p[i] ^ q[i]);
    p[i] ^= t;
    q[i] ^= t;
  }
}
inline void pack25519(unsigned char* o, const gf n) {
  gf m, t;
  fset(t, n);
  car(t); car(t); car(t);
  for (int j = 0; j < 2; j++) {
    m[0] = t[0] - 0xffed;
    for (int i = 1; i < 15; i++) {
      m[i] = t[i] - 0xffff - ((m[i - 1] >> 16) & 1);
      m[i - 1] &= 0xffff;
    }
    m[15] = t[15] - 0x7fff - ((m[14] >> 16) & 1);
    int b = (int)((m[15] >> 16) & 1);
    m[14] &= 0xffff;
    sel(t, m, 1 - b);
  }
  for (int i = 0; i < 16; i++) {
    o[2 * i] = (unsigned char)(t[i] & 0xff);
    o[2 * i + 1] = (unsigned char)((t[i] >> 8) & 0xff);
  }
}
inline bool neq(const gf a, const gf b) {
  unsigned char c[32], d[32];
  pack25519(c, a);
  pack25519(d, b);
  return std::memcmp(c, d, 32) != 0;
}
inline int par(const gf a) {
  unsigned char d[32];
  pack25519(d, a);
  return d[0] & 1;
}
inline void unpack25519(gf o, const unsigned char* n) {
  for (int i = 0; i < 16; i++) o[i] = n[2 * i] + ((int64_t)n[2 * i + 1] << 8);
  o[15] &= 0x7fff;
}
inline void fA(gf o, const gf a, const gf b) { for (int i = 0; i < 16; i++) o[i] = a[i] + b[i]; }
inline void fZ(gf o, const gf a, const gf b) { for (int i = 0; i < 16; i++) o[i] = a[i] - b[i]; }
inline void fM(gf o, const gf a, const gf b) {
  int64_t t[31] = {0};
  for (int i = 0; i < 16; i++)
    for (int j = 0; j < 16; j++) t[i + j] += a[i] * b[j];
  for (int i = 0; i < 15; i++) t[i] += 38 * t[i + 16];
  for (int i = 0; i < 16; i++) o[i] = t[i];
  car(o);
  car(o);
}
inline void fS(gf o, const gf a) { fM(o, a, a); }
inline void inv25519(gf o, const gf in) {
  gf c;
  fset(c, in);
  for (int a = 253; a >= 0; a--) {
    fS(c, c);
    if (a != 2 && a != 4) fM(c, c, in);
  }
  fset(o, c);
}
inline void pow2523(gf o, const gf in) {
  gf c;
  fset(c, in);
  for (int a = 250; a >= 0; a--) {
    fS(c, c);
    if (a != 1) fM(c, c, in);
  }
  fset(o, c);
}
inline void padd(gf p[4], gf q[4]) {
  gf a, b, c, d, t, e, f, g, h;
  fZ(a, p[1], p[0]);
  fZ(t, q[1], q[0]);
  fM(a, a, t);
  fA(b, p[0], p[1]);
  fA(t, q[0], q[1]);
  fM(b, b, t);
  fM(c, p[3], q[3]);
  fM(c, c, ED_D2);
  fM(d, p[2], q[2]);
  fA(d, d, d);
  fZ(e, b, a);
  fZ(f, d, c);
  fA(g, d, c);
  fA(h, b, a);
  fM(p[0], e, f);
  fM(p[1], h, g);
  fM(p[2], g, f);
  fM(p[3], e, h);
}
inline void cswap(gf p[4], gf q[4], int b) {
  for (int i = 0; i < 4; i++) sel(p[i], q[i], b);
}
inline void ppack(unsigned char* r, gf p[4]) {
  gf tx, ty, zi;
  inv25519(zi, p[2]);
  fM(tx, p[0], zi);
  fM(ty, p[1], zi);
  pack25519(r, ty);
  r[31] ^= (unsigned char)(par(tx) << 7);
}
inline void scalarmult(gf p[4], gf q[4], const unsigned char* s) {
  fset(p[0], GF0);
  fset(p[1], GF1);
  fset(p[2], GF1);
  fset(p[3], GF0);
  for (int i = 255; i >= 0; --i) {
    int b = (s[i / 8] >> (i & 7)) & 1;
    cswap(p, q, b);
    padd(q, p);
    padd(p, p);
    cswap(p, q, b);
  }
}
inline void scalarbase(gf p[4], const unsigned char* s) {
  gf q[4];
  fset(q[0], ED_X);
  fset(q[1], ED_Y);
  fset(q[2], GF1);
  fM(q[3], ED_X, ED_Y);
  scalarmult(p, q, s);
}
inline void modL(unsigned char* r, int64_t x[64]) {
  int64_t carry;
  for (int i = 63; i >= 32; --i) {
    carry = 0;
    int j;
    for (j = i - 32; j < i - 12; ++j) {
      x[j] += carry - 16 * x[i] * ED_L[j - (i - 32)];
      carry = (x[j] + 128) >> 8;
      x[j] -= carry * 256;
    }
    x[j] += carry;
    x[i] = 0;
  }
  carry = 0;
  for (int j = 0; j < 32; j++) {
    x[j] += carry - (x[31] >> 4) * ED_L[j];
    carry = x[j] >> 8;
    x[j] &= 255;
  }
  for (int j = 0; j < 32; j++) x[j] -= carry * ED_L[j];
  for (int i = 0; i < 32; i++) {
    x[i + 1] += x[i] >> 8;
    r[i] = (unsigned char)(x[i] & 255);
  }
}
inline bool unpackneg(gf r[4], const unsigned char p[32]) {
  gf t, chk, num, den, den2, den4, den6;
  fset(r[2], GF1);
  unpack25519(r[1], p);
  fS(num, r[1]);
  fM(den, num, ED_D);
  fZ(num, num, r[2]);
  fA(den, r[2], den);
  fS(den2, den);
  fS(den4, den2);
  fM(den6, den4, den2);
  fM(t, den6, num);
  fM(t, t, den);
  pow2523(t, t);
  fM(t, t, num);
  fM(t, t, den);
  fM(t, t, den);
  fM(r[0], t, den);
  fS(chk, r[0]);
  fM(chk, chk, den);
  if (neq(chk, num)) fM(r[0], r[0], ED_I);
  fS(chk, r[0]);
  fM(chk, chk, den);
  if (neq(chk, num)) return false;
  if (par(r[0]) == (p[31] >> 7)) fZ(r[0], GF0, r[0]);
  fM(r[3], r[0], r[1]);
  return true;
}
// true si sig (64 bytes) es la firma de msg con la clave pública pk (32 bytes).
inline bool ed25519_verify(const std::string& sig, const std::string& msg, const std::string& pk) {
  if (sig.size() != 64 || pk.size() != 32) return false;
  const unsigned char* s = (const unsigned char*)sig.data();
  // S tiene que ser menor que L (si no, la misma firma tendría otras formas)
  for (int i = 31; i >= 0; i--) {
    if (s[32 + i] < ED_L[i]) break;
    if (s[32 + i] > ED_L[i] || i == 0) return false;
  }
  gf p[4], q[4];
  if (!unpackneg(q, (const unsigned char*)pk.data())) return false;
  std::string h = sha512(sig.substr(0, 32) + pk + msg);
  int64_t x[64];
  for (int i = 0; i < 64; i++) x[i] = (unsigned char)h[i];
  unsigned char hr[32];
  modL(hr, x);
  scalarmult(p, q, hr);
  scalarbase(q, s + 32);
  padd(p, q);
  unsigned char t[32];
  ppack(t, p);
  return std::memcmp(t, s, 32) == 0;
}

inline std::string from_hex(const std::string& h) {
  std::string out;
  for (size_t i = 0; i + 1 < h.size(); i += 2) out += (char)std::stoi(h.substr(i, 2), nullptr, 16);
  return out;
}
// base64url sin relleno (también acepta + / y =); false si hay algo raro
inline bool b64url(const std::string& in, std::string& out) {
  out.clear();
  int val = 0, bits = 0;
  for (char ch : in) {
    int v;
    if (ch >= 'A' && ch <= 'Z') v = ch - 'A';
    else if (ch >= 'a' && ch <= 'z') v = ch - 'a' + 26;
    else if (ch >= '0' && ch <= '9') v = ch - '0' + 52;
    else if (ch == '-' || ch == '+') v = 62;
    else if (ch == '_' || ch == '/') v = 63;
    else if (ch == '=') break;
    else return false;
    val = (val << 6) | v;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      out += (char)((val >> bits) & 0xff);
    }
  }
  return true;
}

// La clave pública de las licencias de BIM30 (la privada no está en el código).
const char* const PUBLIC_KEY = "7528dfd4d15b458b6b60b60b353c509d929e5e4f60a903401b053ad402d0e011";

enum State { L_EDU, L_PRO, L_EXPIRED, L_BAD };
struct License {
  State state = L_EDU;
  std::string id, holder, company, expires, issued;   // expires vacío: sin caducidad
  int seats = 1;
};
inline std::string today_iso() {
  std::time_t t = std::time(nullptr);
  std::tm tm{};
#ifdef _WIN32
  localtime_s(&tm, &t);
#else
  localtime_r(&t, &tm);
#endif
  char b[16];
  std::strftime(b, sizeof b, "%Y-%m-%d", &tm);
  return b;
}
// Lee una clave «BIM30-<datos>.<firma>»: los datos son
// «BIM30-1|id|titular|empresa|puestos|caduca|emitida» en UTF-8.
inline License parse(std::string key, const std::string& pk_hex = PUBLIC_KEY, const std::string& today = today_iso()) {
  License l;
  std::string k;
  for (char c : key)
    if (!std::isspace((unsigned char)c)) k += c;
  if (k.empty()) return l;
  l.state = L_BAD;
  if (k.compare(0, 6, "BIM30-") != 0) return l;
  size_t dot = k.find('.', 6);
  if (dot == std::string::npos) return l;
  std::string data, sig;
  if (!b64url(k.substr(6, dot - 6), data) || !b64url(k.substr(dot + 1), sig)) return l;
  if (pk_hex.size() != 64 || !ed25519_verify(sig, data, from_hex(pk_hex))) return l;
  std::vector<std::string> f;
  size_t a = 0;
  for (;;) {
    size_t b = data.find('|', a);
    f.push_back(data.substr(a, b == std::string::npos ? std::string::npos : b - a));
    if (b == std::string::npos) break;
    a = b + 1;
  }
  if (f.size() < 7 || f[0] != "BIM30-1") return l;
  l.id = f[1];
  l.holder = f[2];
  l.company = f[3];
  l.seats = std::max(1, std::atoi(f[4].c_str()));
  l.expires = f[5];
  l.issued = f[6];
  l.state = (!l.expires.empty() && l.expires < today) ? L_EXPIRED : L_PRO;
  return l;
}

// Lo que va al pie de los informes con la licencia educativa (vacío con la profesional).
inline std::string& report_mark() {
  static std::string s;
  return s;
}

}  // namespace lic
// ---- juegos de caracteres: FIEBDC-3 usa 850 (por defecto), 437 o ANSI (Windows-1252)
const char* const CP850[128] = {
    "\xc3\x87", "\xc3\xbc", "\xc3\xa9", "\xc3\xa2", "\xc3\xa4", "\xc3\xa0", "\xc3\xa5", "\xc3\xa7",
    "\xc3\xaa", "\xc3\xab", "\xc3\xa8", "\xc3\xaf", "\xc3\xae", "\xc3\xac", "\xc3\x84", "\xc3\x85",
    "\xc3\x89", "\xc3\xa6", "\xc3\x86", "\xc3\xb4", "\xc3\xb6", "\xc3\xb2", "\xc3\xbb", "\xc3\xb9",
    "\xc3\xbf", "\xc3\x96", "\xc3\x9c", "\xc3\xb8", "\xc2\xa3", "\xc3\x98", "\xc3\x97", "\xc6\x92",
    "\xc3\xa1", "\xc3\xad", "\xc3\xb3", "\xc3\xba", "\xc3\xb1", "\xc3\x91", "\xc2\xaa", "\xc2\xba",
    "\xc2\xbf", "\xc2\xae", "\xc2\xac", "\xc2\xbd", "\xc2\xbc", "\xc2\xa1", "\xc2\xab", "\xc2\xbb",
    "\xe2\x96\x91", "\xe2\x96\x92", "\xe2\x96\x93", "\xe2\x94\x82", "\xe2\x94\xa4", "\xc3\x81", "\xc3\x82", "\xc3\x80",
    "\xc2\xa9", "\xe2\x95\xa3", "\xe2\x95\x91", "\xe2\x95\x97", "\xe2\x95\x9d", "\xc2\xa2", "\xc2\xa5", "\xe2\x94\x90",
    "\xe2\x94\x94", "\xe2\x94\xb4", "\xe2\x94\xac", "\xe2\x94\x9c", "\xe2\x94\x80", "\xe2\x94\xbc", "\xc3\xa3", "\xc3\x83",
    "\xe2\x95\x9a", "\xe2\x95\x94", "\xe2\x95\xa9", "\xe2\x95\xa6", "\xe2\x95\xa0", "\xe2\x95\x90", "\xe2\x95\xac", "\xc2\xa4",
    "\xc3\xb0", "\xc3\x90", "\xc3\x8a", "\xc3\x8b", "\xc3\x88", "\xc4\xb1", "\xc3\x8d", "\xc3\x8e",
    "\xc3\x8f", "\xe2\x94\x98", "\xe2\x94\x8c", "\xe2\x96\x88", "\xe2\x96\x84", "\xc2\xa6", "\xc3\x8c", "\xe2\x96\x80",
    "\xc3\x93", "\xc3\x9f", "\xc3\x94", "\xc3\x92", "\xc3\xb5", "\xc3\x95", "\xc2\xb5", "\xc3\xbe",
    "\xc3\x9e", "\xc3\x9a", "\xc3\x9b", "\xc3\x99", "\xc3\xbd", "\xc3\x9d", "\xc2\xaf", "\xc2\xb4",
    "\xc2\xad", "\xc2\xb1", "\xe2\x80\x97", "\xc2\xbe", "\xc2\xb6", "\xc2\xa7", "\xc3\xb7", "\xc2\xb8",
    "\xc2\xb0", "\xc2\xa8", "\xc2\xb7", "\xc2\xb9", "\xc2\xb3", "\xc2\xb2", "\xe2\x96\xa0", "\xc2\xa0"};
const char* const CP437[128] = {
    "\xc3\x87", "\xc3\xbc", "\xc3\xa9", "\xc3\xa2", "\xc3\xa4", "\xc3\xa0", "\xc3\xa5", "\xc3\xa7",
    "\xc3\xaa", "\xc3\xab", "\xc3\xa8", "\xc3\xaf", "\xc3\xae", "\xc3\xac", "\xc3\x84", "\xc3\x85",
    "\xc3\x89", "\xc3\xa6", "\xc3\x86", "\xc3\xb4", "\xc3\xb6", "\xc3\xb2", "\xc3\xbb", "\xc3\xb9",
    "\xc3\xbf", "\xc3\x96", "\xc3\x9c", "\xc2\xa2", "\xc2\xa3", "\xc2\xa5", "\xe2\x82\xa7", "\xc6\x92",
    "\xc3\xa1", "\xc3\xad", "\xc3\xb3", "\xc3\xba", "\xc3\xb1", "\xc3\x91", "\xc2\xaa", "\xc2\xba",
    "\xc2\xbf", "\xe2\x8c\x90", "\xc2\xac", "\xc2\xbd", "\xc2\xbc", "\xc2\xa1", "\xc2\xab", "\xc2\xbb",
    "\xe2\x96\x91", "\xe2\x96\x92", "\xe2\x96\x93", "\xe2\x94\x82", "\xe2\x94\xa4", "\xe2\x95\xa1", "\xe2\x95\xa2", "\xe2\x95\x96",
    "\xe2\x95\x95", "\xe2\x95\xa3", "\xe2\x95\x91", "\xe2\x95\x97", "\xe2\x95\x9d", "\xe2\x95\x9c", "\xe2\x95\x9b", "\xe2\x94\x90",
    "\xe2\x94\x94", "\xe2\x94\xb4", "\xe2\x94\xac", "\xe2\x94\x9c", "\xe2\x94\x80", "\xe2\x94\xbc", "\xe2\x95\x9e", "\xe2\x95\x9f",
    "\xe2\x95\x9a", "\xe2\x95\x94", "\xe2\x95\xa9", "\xe2\x95\xa6", "\xe2\x95\xa0", "\xe2\x95\x90", "\xe2\x95\xac", "\xe2\x95\xa7",
    "\xe2\x95\xa8", "\xe2\x95\xa4", "\xe2\x95\xa5", "\xe2\x95\x99", "\xe2\x95\x98", "\xe2\x95\x92", "\xe2\x95\x93", "\xe2\x95\xab",
    "\xe2\x95\xaa", "\xe2\x94\x98", "\xe2\x94\x8c", "\xe2\x96\x88", "\xe2\x96\x84", "\xe2\x96\x8c", "\xe2\x96\x90", "\xe2\x96\x80",
    "\xce\xb1", "\xc3\x9f", "\xce\x93", "\xcf\x80", "\xce\xa3", "\xcf\x83", "\xc2\xb5", "\xcf\x84",
    "\xce\xa6", "\xce\x98", "\xce\xa9", "\xce\xb4", "\xe2\x88\x9e", "\xcf\x86", "\xce\xb5", "\xe2\x88\xa9",
    "\xe2\x89\xa1", "\xc2\xb1", "\xe2\x89\xa5", "\xe2\x89\xa4", "\xe2\x8c\xa0", "\xe2\x8c\xa1", "\xc3\xb7", "\xe2\x89\x88",
    "\xc2\xb0", "\xe2\x88\x99", "\xc2\xb7", "\xe2\x88\x9a", "\xe2\x81\xbf", "\xc2\xb2", "\xe2\x96\xa0", "\xc2\xa0"};
const char* const CP1252[128] = {
    "\xe2\x82\xac", "\xc2\x81", "\xe2\x80\x9a", "\xc6\x92", "\xe2\x80\x9e", "\xe2\x80\xa6", "\xe2\x80\xa0", "\xe2\x80\xa1",
    "\xcb\x86", "\xe2\x80\xb0", "\xc5\xa0", "\xe2\x80\xb9", "\xc5\x92", "\xc2\x8d", "\xc5\xbd", "\xc2\x8f",
    "\xc2\x90", "\xe2\x80\x98", "\xe2\x80\x99", "\xe2\x80\x9c", "\xe2\x80\x9d", "\xe2\x80\xa2", "\xe2\x80\x93", "\xe2\x80\x94",
    "\xcb\x9c", "\xe2\x84\xa2", "\xc5\xa1", "\xe2\x80\xba", "\xc5\x93", "\xc2\x9d", "\xc5\xbe", "\xc5\xb8",
    "\xc2\xa0", "\xc2\xa1", "\xc2\xa2", "\xc2\xa3", "\xc2\xa4", "\xc2\xa5", "\xc2\xa6", "\xc2\xa7",
    "\xc2\xa8", "\xc2\xa9", "\xc2\xaa", "\xc2\xab", "\xc2\xac", "\xc2\xad", "\xc2\xae", "\xc2\xaf",
    "\xc2\xb0", "\xc2\xb1", "\xc2\xb2", "\xc2\xb3", "\xc2\xb4", "\xc2\xb5", "\xc2\xb6", "\xc2\xb7",
    "\xc2\xb8", "\xc2\xb9", "\xc2\xba", "\xc2\xbb", "\xc2\xbc", "\xc2\xbd", "\xc2\xbe", "\xc2\xbf",
    "\xc3\x80", "\xc3\x81", "\xc3\x82", "\xc3\x83", "\xc3\x84", "\xc3\x85", "\xc3\x86", "\xc3\x87",
    "\xc3\x88", "\xc3\x89", "\xc3\x8a", "\xc3\x8b", "\xc3\x8c", "\xc3\x8d", "\xc3\x8e", "\xc3\x8f",
    "\xc3\x90", "\xc3\x91", "\xc3\x92", "\xc3\x93", "\xc3\x94", "\xc3\x95", "\xc3\x96", "\xc3\x97",
    "\xc3\x98", "\xc3\x99", "\xc3\x9a", "\xc3\x9b", "\xc3\x9c", "\xc3\x9d", "\xc3\x9e", "\xc3\x9f",
    "\xc3\xa0", "\xc3\xa1", "\xc3\xa2", "\xc3\xa3", "\xc3\xa4", "\xc3\xa5", "\xc3\xa6", "\xc3\xa7",
    "\xc3\xa8", "\xc3\xa9", "\xc3\xaa", "\xc3\xab", "\xc3\xac", "\xc3\xad", "\xc3\xae", "\xc3\xaf",
    "\xc3\xb0", "\xc3\xb1", "\xc3\xb2", "\xc3\xb3", "\xc3\xb4", "\xc3\xb5", "\xc3\xb6", "\xc3\xb7",
    "\xc3\xb8", "\xc3\xb9", "\xc3\xba", "\xc3\xbb", "\xc3\xbc", "\xc3\xbd", "\xc3\xbe", "\xc3\xbf"};
inline bool valid_utf8(const std::string& s, bool& any) {
  any = false;
  for (size_t i = 0; i < s.size();) {
    unsigned char c = (unsigned char)s[i];
    int n = c < 0x80 ? 0 : (c >> 5) == 6 ? 1 : (c >> 4) == 14 ? 2 : (c >> 3) == 30 ? 3 : -1;
    if (n < 0) return false;
    for (int k = 1; k <= n; k++)
      if (i + (size_t)k >= s.size() || ((unsigned char)s[i + (size_t)k] >> 6) != 2) return false;
    if (n) any = true;
    i += (size_t)n + 1;
  }
  return true;
}
inline std::string decode(const std::string& raw, const std::string& charset) {
  std::string cs = upper(trim(charset));
  bool any = false;
  if (cs == "UTF-8" || cs == "UTF8") return raw;
  // Si ya viene en UTF-8 (con acentos), se respeta.
  if (valid_utf8(raw, any) && any) return raw;
  const char* const* t = CP850;
  if (cs == "ANSI" || cs == "1252" || cs == "CP1252" || cs == "WINDOWS-1252") t = CP1252;
  else if (cs == "437") t = CP437;
  std::string o;
  o.reserve(raw.size() + raw.size() / 8);
  for (unsigned char c : raw) {
    if (c < 128) o += (char)c;
    else o += t[c - 128];
  }
  return o;
}
// De UTF-8 a ANSI (Windows-1252), el juego de caracteres con el que se exporta:
// lo que no cabe se cambia por «?».
inline std::string to_ansi(const std::string& s) {
  static std::map<std::string, char> rev;
  if (rev.empty())
    for (int i = 0; i < 128; i++) rev[CP1252[i]] = (char)(128 + i);
  std::string o;
  o.reserve(s.size());
  for (size_t i = 0; i < s.size();) {
    unsigned char c = (unsigned char)s[i];
    size_t n = c < 0x80 ? 1 : (c >> 5) == 6 ? 2 : (c >> 4) == 14 ? 3 : (c >> 3) == 30 ? 4 : 1;
    if (n == 1) {
      o += c < 0x80 ? (char)c : '?';
      i++;
      continue;
    }
    auto it = rev.find(s.substr(i, n));
    o += it == rev.end() ? '?' : it->second;
    i += n;
  }
  return o;
}

// ---- la obra: capítulos, partidas y recursos (material, mano de obra, equipo y subcontrato)
enum Kind { K_ROOT, K_CHAPTER, K_ITEM, K_MATERIAL, K_LABOR, K_EQUIP, K_SUB, K_PCT, K_OTHER, K_COUNT };
// En qué se va el dinero.
enum Nat { N_MATERIAL, N_LABOR, N_EQUIP, N_SUB, N_PCT, N_OTHER, N_UNDEC, N_CI, N_COUNT };

inline bool is_group(Kind k) { return k == K_ROOT || k == K_CHAPTER; }
inline bool is_resource(Kind k) { return k >= K_MATERIAL && k != K_PCT; }
// Cómo se llama cada naturaleza en SQLite (no se traduce: la base se comparte).
inline const char* kind_key(Kind k) {
  static const char* const n[K_COUNT] = {"root", "chapter", "item", "material", "labor", "equipment", "subcontract", "percent", "other"};
  return n[k];
}
inline Kind kind_from_key(const std::string& s) {
  for (int i = 0; i < K_COUNT; i++)
    if (s == kind_key((Kind)i)) return (Kind)i;
  return K_OTHER;
}
inline Nat nat_of(Kind k) {
  switch (k) {
    case K_MATERIAL: return N_MATERIAL;
    case K_LABOR: return N_LABOR;
    case K_EQUIP: return N_EQUIP;
    case K_SUB: return N_SUB;
    case K_PCT: return N_PCT;
    default: return N_OTHER;
  }
}

struct Child {
  std::string code;
  double qty = 1;
  double crew = 0;   // APU: la cuadrilla (personas o máquinas); 0: la cantidad se escribe a mano
};
// Una línea de medición: tipo 0 normal, 1 subtotal parcial, 2 subtotal acumulado.
// Con fórmula (a, b, c, d = unidades, largo, ancho, alto), el parcial sale de ella.
struct MLine {
  int type = 0;
  std::string comment, bim, formula, f[4];
  double partial = 0;
  bool has = false;
  // Vinculada a un Excel: las unidades (N) son la suma de ese rango (archivo, hoja, A1:B8).
  std::string xfile, xsheet, xrange;
};
struct Measure {
  std::vector<MLine> lines;
  double total = 0;
  bool any = false;
};
inline void compute(Measure& m) {
  double total = 0, since = 0;
  m.any = false;
  for (auto& l : m.lines) {
    double v[4] = {0, 0, 0, 0};
    bool present[4];
    for (int k = 0; k < 4; k++) present[k] = num(l.f[k], v[k]);
    l.has = false;
    l.partial = 0;
    if (l.type == 1) { l.partial = since; l.has = true; since = 0; continue; }
    if (l.type == 2) { l.partial = total; l.has = true; continue; }
    if (!trim(l.formula).empty()) {
      double r;
      // En la fórmula, lo que falta vale 0 (salvo las unidades, que valen 1).
      double w[4] = {present[0] ? v[0] : 1, v[1], v[2], v[3]};
      if (eval(l.formula, w, r)) { l.partial = r; l.has = true; }
    } else {
      double r = 1;
      for (int k = 0; k < 4; k++)
        if (present[k]) { r *= v[k]; l.has = true; }
      l.partial = l.has ? r : 0;
    }
    if (l.has) { total += l.partial; since += l.partial; m.any = true; }
  }
  m.total = total;
}

struct Concept {
  std::string code, unit, name, text, bim;
  Kind kind = K_OTHER;
  double price = 0;          // recursos y partidas sin descomponer: su precio (coste)
  double margin = -1;        // < 0: el margen del presupuesto
  double rend = 0;           // APU: rendimiento de la partida (unidades por jornada); 0: sin él
  int pbase = 0;             // un %: 0 sobre las líneas anteriores (máscara), 1 sobre la mano de obra (herramienta menor)
  std::vector<Child> kids;
  std::vector<std::string> pics;   // las fotos y planos del concepto (rutas de archivo; ~G en BC3)
};
// Los grupos de un APU (análisis de precios unitarios).
enum ApuGroup { G_MATERIAL, G_LABOR, G_EQUIP, G_SUB, G_OTHER, G_COUNT };
// Una fila de los totales: el presupuesto estándar (PEM, GG, BI, IVA) o el APU (costo directo y AIU).
struct TRow {
  std::string label;
  double v = 0;
  bool strong = false;
};
inline bool hourly(const std::string& unit) {
  std::string u = fold(trim(unit));
  return u == "h" || u == "hr" || u == "hh" || u == "hora" || u == "horas" || u == "h-h" || u == "hm" || u == "h-m";
}
// Una línea de la descomposición de un concepto, con todo calculado.
struct Line {
  std::string code;
  Kind kind = K_OTHER;
  double qty = 0, price = 0, amount = 0, margin = 0, sprice = 0, sale = 0;
  bool measured = false;
};
struct Use {
  double qty = 0, amount = 0;
  std::set<std::string> items;
};

// ---- la programación de obra: cada partida es una actividad
// Vínculos: FC fin-comienzo, CC comienzo-comienzo, FF fin-fin, CF comienzo-fin.
enum LinkType { L_FC, L_CC, L_FF, L_CF };
// Desfase en días laborables, días transcurridos (dt) o % de la predecesora.
enum LagUnit { U_D, U_DT, U_PCT };
struct Link {
  std::string code;   // la predecesora
  int type = L_FC, unit = U_D;
  double lag = 0;
};
// Las ocho restricciones de la programación de BIM30, con su número.
enum Cons { C_ASAP, C_ALAP, C_MSO, C_MFO, C_SNET, C_SNLT, C_FNET, C_FNLT, C_COUNT };
struct Task {
  double dur = -1;          // días laborables; < 0: por rendimiento (de la mano de obra)
  double crew = 0;          // cuadrilla; 0: la de la obra
  double done = 0;          // avance físico (%)
  double ac = 0;            // coste real
  int cons = C_ASAP;
  int cdate = 0, deadline = 0, astart = 0;   // fechas (días desde 1970); 0: sin fecha
  int lvl = 0;              // días de retraso por la redistribución de recursos
  int bstart = 0, bend = 0; // la línea base
  double bcost = 0;
  std::vector<Link> preds;
};
struct EvPoint {
  int day = 0;
  double pv = 0, ev = 0, ac = 0;
};
struct Plan {
  int start = 0;            // comienzo de la obra (días desde 1970); 0: sin programar
  std::string week = "1111100";   // de lunes a domingo
  std::set<int> holidays;
  int status = 0;           // fecha de estado
  bool resched = false;     // «Reprogramar lo pendiente»: nada sin hacer antes de la fecha de estado
  double hours = 8, crew = 2;
  int base = 0;             // cuándo se guardó la línea base
  std::map<std::string, Task> t;          // por partida
  std::map<std::string, double> maxu;     // máximo de unidades de cada recurso
  std::vector<EvPoint> ev;                // el valor ganado en cada fecha de estado
};

// Una certificación: su fecha, su nombre y la cantidad certificada en el periodo («PADRE\\PARTIDA»).
struct Cert {
  int day = 0;
  std::string name;
  std::map<std::string, double> q;
};

struct Budget {
  std::string owner, program, version = "FIEBDC-3/2020", charset = "ANSI", currency = "EUR", source;
  double ci = 0, gg = 13, bi = 6, iva = 21, margin = 15;
  bool ci_mode = false;
  // El tipo de cálculo: 0 estándar (PEM, GG, BI e IVA), 1 APU (costo directo y AIU:
  // administración, imprevistos y utilidad; el IVA sobre la utilidad o sobre todo).
  int calc = 0;
  double adm = 10, imp = 5, uti = 5;
  bool iva_u = true;
  std::vector<Cert> certs;      // las certificaciones, en orden
  double retention = 5;         // retención de garantía (%) sobre lo certificado sin IVA   // el CI se suma al precio de cada partida (como en el BC3 del que vino)
  std::map<std::string, Concept> c;
  std::vector<std::string> order;
  std::map<std::string, Measure> m;   // «PADRE\HIJO»
  std::string root;
  Plan plan;
  mutable std::map<std::string, double> memo_unit, memo_total, memo_sale;
  mutable std::set<std::string> busy;

  void touch() const {
    memo_unit.clear();
    memo_total.clear();
    memo_sale.clear();
  }
  const Concept* get(const std::string& code) const {
    auto it = c.find(code);
    return it == c.end() ? nullptr : &it->second;
  }
  Concept* ptr(const std::string& code) {
    auto it = c.find(code);
    return it == c.end() ? nullptr : &it->second;
  }
  Concept& add(const std::string& code) {
    auto it = c.find(code);
    if (it != c.end()) return it->second;
    order.push_back(code);
    Concept& x = c[code];
    x.code = code;
    return x;
  }
  Kind kind(const std::string& code) const {
    const Concept* x = get(code);
    return x ? x->kind : K_OTHER;
  }
  static std::string mkey(const std::string& parent, const std::string& code) { return parent + "\\" + code; }
  const Measure* measure(const std::string& parent, const std::string& code) const {
    auto it = m.find(mkey(parent, code));
    return it == m.end() || it->second.lines.empty() ? nullptr : &it->second;
  }
  double margin_of(const std::string& code) const {
    const Concept* x = get(code);
    return x && x->margin >= 0 ? x->margin : margin;
  }

  // Las líneas de la descomposición, con sus importes redondeados al céntimo.
  std::vector<Line> lines(const std::string& code) const {
    std::vector<Line> out;
    const Concept* x = get(code);
    if (!x || x->kids.empty()) return out;
    if (busy.count(code) || busy.size() > 64) return out;
    busy.insert(code);
    bool group = is_group(x->kind);
    for (auto& k : x->kids) {
      Line l;
      l.code = k.code;
      l.kind = kind(k.code);
      l.qty = k.qty;
      l.measured = group && measure(code, k.code);
      if (l.kind == K_PCT) {
        // El código antes del % es la máscara: se aplica a las líneas anteriores
        // que empiezan así, porcentajes incluidos (como BIM30: un descuento
        // general cuenta el incremento de antes).
        std::string mask = k.code.substr(0, k.code.find('%'));
        const Concept* pc = get(k.code);
        double base = 0;
        // La herramienta menor va sobre la mano de obra de las líneas anteriores.
        if (pc && pc->pbase == 1) {
          for (auto& p : out)
            if (p.kind == K_LABOR) base += p.amount;
        } else
          for (auto& p : out)
            if (p.code.compare(0, mask.size(), mask) == 0) base += p.amount;
        l.price = base;
        l.amount = round2(base * l.qty);
        l.sprice = l.price;
        l.sale = l.amount;
      } else if (is_group(l.kind)) {
        l.price = total(k.code);
        l.amount = round2(l.price * l.qty);
        l.sprice = sale_total(k.code);
        l.sale = round2(l.sprice * l.qty);
        l.margin = l.amount > 0 ? (l.sale / l.amount - 1) * 100 : 0;
      } else {
        double p = unit(k.code);
        if (group && ci_mode && ci > 0) p = round2(p * (1 + ci / 100));
        l.price = p;
        l.amount = round2(p * l.qty);
        if (group) {
          l.margin = margin_of(k.code);
          l.sprice = round2(p * (1 + l.margin / 100));
          l.sale = round2(l.sprice * l.qty);
        } else {
          l.sprice = l.price;
          l.sale = l.amount;
        }
      }
      out.push_back(l);
    }
    busy.erase(code);
    return out;
  }
  double sum(const std::string& code) const {
    double s = 0;
    for (auto& l : lines(code)) s += l.amount;
    return round2(s);
  }
  // Coste unitario: el de su descomposición o, sin ella, su precio.
  double unit(const std::string& code) const {
    auto it = memo_unit.find(code);
    if (it != memo_unit.end()) return it->second;
    const Concept* x = get(code);
    double v = 0;
    if (x) v = is_group(x->kind) ? total(code) : !x->kids.empty() ? sum(code) : x->price;
    memo_unit[code] = v;
    return v;
  }
  // Coste de un capítulo (o de la obra).
  double total(const std::string& code) const {
    auto it = memo_total.find(code);
    if (it != memo_total.end()) return it->second;
    double v = sum(code);
    memo_total[code] = v;
    return v;
  }
  // Venta de un capítulo: la de sus partidas, cada una con su margen.
  double sale_total(const std::string& code) const {
    auto it = memo_sale.find(code);
    if (it != memo_sale.end()) return it->second;
    double s = 0;
    for (auto& l : lines(code)) s += l.sale;
    s = round2(s);
    memo_sale[code] = s;
    return s;
  }
  // La línea de «code» dentro de «parent» (coste, venta y margen en su sitio).
  bool line_in(const std::string& parent, const std::string& code, Line& out) const {
    for (auto& l : lines(parent))
      if (l.code == code) { out = l; return true; }
    return false;
  }

  // ---- APU: rendimiento, cuadrilla y AIU
  // La cantidad de una línea con cuadrilla: cuadrilla × jornada / rendimiento
  // (en horas si el recurso se mide en horas; si no, en jornadas).
  double apu_qty(const std::string& item, const Child& k) const {
    const Concept* x = get(item);
    const Concept* y = get(k.code);
    if (!x || !y || x->rend <= 0 || k.crew <= 0) return k.qty;
    double j = hourly(y->unit) ? plan.hours : 1;
    return k.crew * j / x->rend;
  }
  // El rendimiento o la cuadrilla cambiaron: las cantidades que salen de ellos.
  void apu_apply(const std::string& item) {
    Concept* x = ptr(item);
    if (!x || x->rend <= 0) return;
    for (auto& k : x->kids)
      if (k.crew > 0) k.qty = apu_qty(item, k);
    touch();
  }
  ApuGroup apu_group(const Line& l) const {
    switch (l.kind) {
      case K_MATERIAL: return G_MATERIAL;
      case K_LABOR: return G_LABOR;
      case K_EQUIP: return G_EQUIP;
      case K_SUB: return G_SUB;
      case K_PCT: {
        const Concept* x = get(l.code);
        return x && x->pbase == 1 ? G_EQUIP : G_OTHER;
      }
      default: return G_OTHER;
    }
  }
  // Las filas de los totales a partir del coste («base»): estándar o APU.
  std::vector<TRow> closing(double base) const {
    std::vector<TRow> r;
    auto pc = [](double v) { return number(v, std::fabs(v - std::round(v)) < 1e-9 ? 0 : 2); };
    if (calc == 1) {
      double a = round2(base * adm / 100), i = round2(base * imp / 100), u = round2(base * uti / 100), sub = round2(base + a + i + u);
      double tax = round2((iva_u ? u : sub) * iva / 100);
      r = {{tx::S_CD, base, true}, {fmt(tx::S_ADM, {pc(adm)}), a}, {fmt(tx::S_IMP, {pc(imp)}), i}, {fmt(tx::S_UTI, {pc(uti)}), u},
           {tx::S_SUBTOTAL, sub, true}, {fmt(iva_u ? tx::S_IVA_U : tx::S_IVA, {pc(iva)}), tax}, {tx::S_TOTAL, round2(sub + tax), true}};
    } else {
      double g = round2(base * gg / 100), bb = round2(base * bi / 100), pec = round2(base + g + bb), tax = round2(pec * iva / 100);
      r = {{tx::S_PEM, base, true}, {fmt(tx::S_GG, {pc(gg)}), g}, {fmt(tx::S_BI, {pc(bi)}), bb},
           {tx::S_PEC, pec, true}, {fmt(tx::S_IVA, {pc(iva)}), tax}, {tx::S_TOTAL, round2(pec + tax), true}};
    }
    return r;
  }
  // El factor de los indirectos sobre el costo directo de una partida (sin IVA).
  double indirect() const { return calc == 1 ? (adm + imp + uti) / 100 : (gg + bi) / 100; }

  // ¿En qué se va el dinero? Y las horas de mano de obra y de equipos.
  void explode(const std::string& code, double mult, double* acc, double* hours, int depth = 0) const {
    auto ls = lines(code);
    if (ls.empty() || depth > 30) { acc[N_UNDEC] += mult * unit(code); return; }
    for (auto& l : ls) {
      if (l.kind == K_PCT) acc[N_PCT] += mult * l.amount;
      else if (l.kind == K_ITEM || is_group(l.kind)) explode(l.code, mult * l.qty, acc, hours, depth + 1);
      else {
        acc[nat_of(l.kind)] += mult * l.amount;
        const Concept* x = get(l.code);
        bool h = x && (fold(x->unit) == "h" || fold(x->unit) == "hr" || fold(x->unit) == "hora");
        if (h && hours && l.kind == K_LABOR) hours[0] += mult * l.qty;
        if (h && hours && l.kind == K_EQUIP) hours[1] += mult * l.qty;
      }
    }
  }
  void breakdown(const std::string& code, double mult, double* acc, double* hours, int depth = 0) const {
    if (depth > 30) return;
    if (!is_group(kind(code))) { explode(code, mult, acc, hours); return; }
    for (auto& l : lines(code)) {
      if (is_group(l.kind)) { breakdown(l.code, mult * l.qty, acc, hours, depth + 1); continue; }
      if (l.kind == K_PCT) { acc[N_PCT] += mult * l.amount; continue; }
      double q = mult * l.qty;
      explode(l.code, q, acc, hours);
      acc[N_CI] += q * (l.price - unit(l.code));
    }
  }
  // Cuánto se usa cada recurso en la obra (cantidad, importe y en qué partidas).
  void uses(const std::string& code, double mult, std::map<std::string, Use>& u, const std::string& item, int depth = 0) const {
    if (depth > 30) return;
    for (auto& l : lines(code)) {
      if (is_group(l.kind)) uses(l.code, mult * l.qty, u, "", depth + 1);
      else if (l.kind == K_ITEM) uses(l.code, mult * l.qty, u, item.empty() ? l.code : item, depth + 1);
      else if (l.kind != K_PCT) {
        Use& x = u[l.code];
        x.qty += mult * l.qty;
        x.amount += mult * l.amount;
        if (!item.empty()) x.items.insert(item);
      }
    }
  }
  // Capítulos y partidas que cuelgan de la obra.
  void count(const std::string& code, int& ch, int& it, int depth = 0) const {
    const Concept* x = get(code);
    if (!x || depth > 30) return;
    for (auto& k : x->kids) {
      Kind kk = kind(k.code);
      if (kk == K_CHAPTER) { ch++; count(k.code, ch, it, depth + 1); }
      else if (kk == K_ITEM) it++;
    }
  }
  // Los padres de un concepto.
  std::vector<std::string> parents(const std::string& code) const {
    std::vector<std::string> p;
    for (auto& name : order) {
      const Concept* x = get(name);
      if (!x) continue;
      for (auto& k : x->kids)
        if (k.code == code) { p.push_back(name); break; }
    }
    return p;
  }

  // ---- editar
  std::string next_code(const std::string& prefix, int width, const std::string& suffix = "") const {
    for (int n = 1; n < 100000; n++) {
      char b[16];
      std::snprintf(b, sizeof b, "%0*d", width, n);
      std::string code = prefix + b + suffix;
      if (!c.count(code)) return code;
    }
    return prefix + "X" + suffix;
  }
  static std::string bare(std::string k) {
    while (!k.empty() && k.back() == '#') k.pop_back();
    return k;
  }
  std::string chapter_code(const std::string& parent) const { return next_code(parent == root ? "" : bare(parent) + ".", 2, "#"); }
  std::string item_code(const std::string& parent) const { return next_code(parent == root ? "P" : bare(parent) + ".", 3); }
  std::string resource_code(Kind k) const {
    switch (k) {
      case K_MATERIAL: return next_code("MT", 3);
      case K_LABOR: return next_code("MO", 3);
      case K_EQUIP: return next_code("EQ", 3);
      case K_SUB: return next_code("SC", 3);
      case K_PCT: return next_code("%MA", 1);
      default: return next_code("OT", 3);
    }
  }
  Concept& create(Kind k, const std::string& code, const std::string& name, const std::string& unit, double price = 0) {
    Concept& x = add(code);
    x.kind = k;
    x.name = name;
    x.unit = unit;
    x.price = price;
    touch();
    return x;
  }
  void insert_child(const std::string& parent, const Child& ch, int at = -1) {
    Concept* p = ptr(parent);
    if (!p) return;
    if (at < 0 || at > (int)p->kids.size()) at = (int)p->kids.size();
    p->kids.insert(p->kids.begin() + at, ch);
    touch();
  }
  void remove_child(const std::string& parent, int idx) {
    Concept* p = ptr(parent);
    if (!p || idx < 0 || idx >= (int)p->kids.size()) return;
    std::string code = p->kids[(size_t)idx].code;
    p->kids.erase(p->kids.begin() + idx);
    bool again = false;
    for (auto& k : p->kids) again = again || k.code == code;
    if (!again) m.erase(mkey(parent, code));
    touch();
  }
  bool move_child(const std::string& parent, int idx, int dir) {
    Concept* p = ptr(parent);
    int to = idx + dir;
    if (!p || idx < 0 || to < 0 || idx >= (int)p->kids.size() || to >= (int)p->kids.size()) return false;
    std::swap(p->kids[(size_t)idx], p->kids[(size_t)to]);
    touch();
    return true;
  }
  // Cambia un código en todas partes. Un capítulo sigue acabando en #.
  bool rename(const std::string& from, std::string to, std::string& err) {
    to = trim(to);
    for (auto& ch : to)
      if (ch == '|' || ch == '\\' || ch == '~') ch = '-';
    const Concept* x = get(from);
    if (!x) return false;
    if (x->kind == K_CHAPTER && !ends_with(to, "#")) to = bare(to) + "#";
    if (x->kind == K_ROOT && !ends_with(to, "##")) to = bare(to) + "##";
    if (x->kind != K_CHAPTER && x->kind != K_ROOT) to = bare(to);
    if (to == from) return true;
    if (bare(to).empty()) { err = tx::ERR_CODE_EMPTY; return false; }
    if (c.count(to)) { err = fmt(tx::ERR_CODE_USED, {to}); return false; }
    Concept moved = *x;
    moved.code = to;
    c.erase(from);
    c[to] = moved;
    for (auto& o : order)
      if (o == from) o = to;
    for (auto& [k, cc] : c)
      for (auto& ch : cc.kids)
        if (ch.code == from) ch.code = to;
    std::map<std::string, Measure> nm;
    for (auto& [k, me] : m) {
      size_t sl = k.find('\\');
      std::string a = k.substr(0, sl), b = k.substr(sl + 1);
      nm[mkey(a == from ? to : a, b == from ? to : b)] = me;
    }
    m = nm;
    for (auto& ce : certs) {
      std::map<std::string, double> nq;
      for (auto& [k, v] : ce.q) {
        size_t sl = k.find('\\');
        std::string a = k.substr(0, sl), b = k.substr(sl + 1);
        nq[mkey(a == from ? to : a, b == from ? to : b)] = v;
      }
      ce.q = nq;
    }
    if (root == from) root = to;
    touch();
    return true;
  }
  // Una copia de una partida (o capítulo) con otro código, justo debajo.
  std::string duplicate(const std::string& parent, int idx) {
    Concept* p = ptr(parent);
    if (!p || idx < 0 || idx >= (int)p->kids.size()) return "";
    Child ch = p->kids[(size_t)idx];
    const Concept* x = get(ch.code);
    if (!x) return "";
    std::string code = x->kind == K_CHAPTER ? chapter_code(parent) : x->kind == K_ITEM ? item_code(parent) : resource_code(x->kind);
    Concept copy = *x;
    copy.code = code;
    add(code) = copy;
    if (const Measure* me = measure(parent, ch.code)) m[mkey(parent, code)] = *me;
    // Las mediciones de dentro de un capítulo copiado (sus hijos son los mismos).
    for (auto& k : copy.kids)
      if (const Measure* me = measure(ch.code, k.code)) m[mkey(code, k.code)] = *me;
    ch.code = code;
    insert_child(parent, ch, idx + 1);
    return code;
  }
  // Las mediciones cambiaron: la cantidad de la línea es su total.
  void measured(const std::string& parent, const std::string& code) {
    auto it = m.find(mkey(parent, code));
    if (it == m.end()) return;
    compute(it->second);
    if (it->second.lines.empty()) { m.erase(it); touch(); return; }
    if (Concept* p = ptr(parent))
      for (auto& k : p->kids)
        if (k.code == code && it->second.any) k.qty = it->second.total;
    touch();
  }
  // Sube o baja los precios de un tipo de recurso (K_COUNT: todos).
  int adjust(Kind k, double percent) {
    int n = 0;
    for (auto& [code, x] : c) {
      if (!is_resource(x.kind) || !x.kids.empty() || (k != K_COUNT && x.kind != k)) continue;
      x.price = round2(x.price * (1 + percent / 100));
      n++;
    }
    touch();
    return n;
  }
  // Una obra nueva y vacía.
  static Budget blank(const std::string& name) {
    Budget b;
    b.root = "OBRA##";
    b.create(K_ROOT, b.root, name, "");
    return b;
  }
};

// ---- copiar y pegar partidas, capítulos o recursos (también entre presupuestos)
struct Clip {
  std::map<std::string, Concept> c;
  std::map<std::string, Measure> m;   // «\HIJO» para las de arriba; «PADRE\HIJO» dentro
  std::vector<std::string> order;
  std::vector<Child> top;
  bool empty() const { return top.empty(); }
};
inline void clip_collect(const Budget& b, const std::string& code, Clip& out, int depth = 0) {
  if (out.c.count(code) || depth > 40) return;
  const Concept* x = b.get(code);
  if (!x) return;
  out.c[code] = *x;
  out.order.push_back(code);
  for (auto& k : x->kids) {
    if (const Measure* me = b.measure(code, k.code)) out.m[Budget::mkey(code, k.code)] = *me;
    clip_collect(b, k.code, out, depth + 1);
  }
}
inline Clip copy(const Budget& b, const std::string& parent, const std::vector<int>& idx) {
  Clip out;
  const Concept* p = b.get(parent);
  if (!p) return out;
  for (int i : idx) {
    if (i < 0 || i >= (int)p->kids.size()) continue;
    const Child& ch = p->kids[(size_t)i];
    out.top.push_back(ch);
    if (const Measure* me = b.measure(parent, ch.code)) out.m["\\" + ch.code] = *me;
    clip_collect(b, ch.code, out);
  }
  return out;
}
inline bool same(const Concept& a, const Concept& b) {
  if (a.kind != b.kind || a.unit != b.unit || a.name != b.name || std::fabs(a.price - b.price) > 1e-9 || a.kids.size() != b.kids.size()) return false;
  if (std::fabs(a.rend - b.rend) > 1e-9 || a.pbase != b.pbase) return false;
  for (size_t i = 0; i < a.kids.size(); i++)
    if (a.kids[i].code != b.kids[i].code || std::fabs(a.kids[i].qty - b.kids[i].qty) > 1e-9) return false;
  return true;
}
// Pega en «parent» desde la posición «at». Un código que ya existe con otro
// contenido se pega con otro código («_2»…). Devuelve cuántas líneas pegó.
// El portapapeles del sistema lleva lo copiado como un BC3 pequeño (así se pega en otra ventana).
const char* const CLIP_MARK = "DMS-PRESUPUESTO\n";
inline int paste(Budget& b, const Clip& clip, const std::string& parent, int at, std::string& err) {
  const Concept* p = b.get(parent);
  if (!p || clip.empty()) return 0;
  bool into_group = is_group(p->kind);
  for (auto& t : clip.top) {
    auto it = clip.c.find(t.code);
    Kind k = it == clip.c.end() ? K_OTHER : it->second.kind;
    if (into_group && !is_group(k) && k != K_ITEM) { err = tx::ERR_PASTE_RES; return 0; }
    if (!into_group && (is_group(k))) { err = tx::ERR_PASTE_CHAP; return 0; }
  }
  std::map<std::string, std::string> ren;
  for (auto& code : clip.order) {
    const Concept& x = clip.c.at(code);
    std::string to = code;
    const Concept* have = b.get(code);
    if (have && !same(*have, x)) {
      std::string base = Budget::bare(code), tail = code.substr(base.size());
      for (int n = 2; b.c.count(to) || ren.count(to); n++) to = base + "_" + std::to_string(n) + tail;
    }
    ren[code] = to;
  }
  auto R = [&](const std::string& s) { auto it = ren.find(s); return it == ren.end() ? s : it->second; };
  for (auto& code : clip.order) {
    if (b.get(R(code))) continue;   // ya estaba igual
    Concept x = clip.c.at(code);
    x.code = R(code);
    for (auto& k : x.kids) k.code = R(k.code);
    b.add(x.code) = x;
  }
  for (auto& [k, me] : clip.m) {
    size_t sl = k.find('\\');
    std::string a = k.substr(0, sl), c2 = k.substr(sl + 1);
    if (!a.empty() && !b.m.count(Budget::mkey(R(a), R(c2)))) b.m[Budget::mkey(R(a), R(c2))] = me;
  }
  int n = 0;
  for (auto& t : clip.top) {
    Child ch = t;
    ch.code = R(t.code);
    // Ya está en ese capítulo (pegar en el mismo sitio): una copia con otro código.
    bool twice = false;
    for (auto& k : b.get(parent)->kids) twice = twice || k.code == ch.code;
    if (twice) {
      std::string base = Budget::bare(ch.code), tail = ch.code.substr(base.size()), to = ch.code;
      for (int n2 = 2; b.c.count(to); n2++) to = base + "_" + std::to_string(n2) + tail;
      Concept x = *b.get(ch.code);
      x.code = to;
      b.add(to) = x;
      for (auto& k : x.kids)
        if (const Measure* me = b.measure(ch.code, k.code)) b.m[Budget::mkey(to, k.code)] = *me;
      ch.code = to;
    }
    auto mt = clip.m.find("\\" + t.code);
    if (mt != clip.m.end()) b.m[Budget::mkey(parent, ch.code)] = mt->second;
    b.insert_child(parent, ch, at < 0 ? -1 : at + n);
    n++;
  }
  b.touch();
  return n;
}

// ---- fechas: días desde el 1-1-1970 (sin horas ni zonas)
inline int days_from_civil(int y, int m, int d) {
  y -= m <= 2;
  int era = (y >= 0 ? y : y - 399) / 400;
  int yoe = y - era * 400;
  int doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1;
  int doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
  return era * 146097 + doe - 719468;
}
inline void civil(int z, int& y, int& m, int& d) {
  z += 719468;
  int era = (z >= 0 ? z : z - 146096) / 146097;
  int doe = z - era * 146097;
  int yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
  y = yoe + era * 400;
  int doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
  int mp = (5 * doy + 2) / 153;
  d = doy - (153 * mp + 2) / 5 + 1;
  m = mp + (mp < 10 ? 3 : -9);
  y += m <= 2;
}
inline int weekday(int day) { return ((day % 7) + 7 + 3) % 7; }   // 0 lunes … 6 domingo
inline int today_day() {
  std::time_t t = std::time(nullptr);
  std::tm tm = *std::localtime(&t);
  return days_from_civil(tm.tm_year + 1900, tm.tm_mon + 1, tm.tm_mday);
}
inline std::string iso_date(int day) {
  if (!day) return "";
  int y, m, d;
  civil(day, y, m, d);
  char b[16];
  std::snprintf(b, sizeof b, "%04d-%02d-%02d", y, m, d);
  return b;
}
inline std::string show_date(int day) {
  if (!day) return "";
  int y, m, d;
  civil(day, y, m, d);
  char b[16];
  std::snprintf(b, sizeof b, "%02d/%02d/%04d", d, m, y);
  return b;
}
inline bool valid_ymd(int y, int m, int d) {
  if (y < 1900 || y > 2200 || m < 1 || m > 12 || d < 1) return false;
  static const int dm[12] = {31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31};
  if (d > dm[m - 1]) return false;
  return m != 2 || d < 29 || (y % 4 == 0 && (y % 100 != 0 || y % 400 == 0));
}
// dd/mm/aaaa, dd-mm-aa, dd.mm.aaaa o aaaa-mm-dd. 0 si no es una fecha.
inline int parse_date(const std::string& s0) {
  std::string s = trim(s0);
  int a = 0, b = 0, c = 0;
  char s1 = 0, s2 = 0, rest = 0;
  if (std::sscanf(s.c_str(), "%d%c%d%c%d%c", &a, &s1, &b, &s2, &c, &rest) != 5) return 0;
  if (s1 != s2 || (s1 != '/' && s1 != '-' && s1 != '.')) return 0;
  int y, m, d;
  if (a > 31) { y = a; m = b; d = c; }
  else { d = a; m = b; y = c < 100 ? 2000 + c : c; }
  return valid_ymd(y, m, d) ? days_from_civil(y, m, d) : 0;
}
inline std::string month_name(int m) {
  static const char* const n[12] = {tx::MON_1, tx::MON_2, tx::MON_3, tx::MON_4, tx::MON_5, tx::MON_6, tx::MON_7, tx::MON_8, tx::MON_9, tx::MON_10, tx::MON_11, tx::MON_12};
  return n[(m + 11) % 12];
}

// ---- el calendario de la obra: qué días se trabaja (los días se cuentan desde 0)
struct Cal {
  int start = 0;
  std::string week = "1111100";
  std::set<int> hol;
  mutable std::vector<int> d;   // la fecha de cada día laborable
  explicit Cal(const Plan& p) : start(p.start ? p.start : today_day()), week(p.week), hol(p.holidays) {
    if (week.size() != 7 || week.find('1') == std::string::npos) week = "1111111";
  }
  bool works(int day) const { return week[(size_t)weekday(day)] == '1' && !hol.count(day); }
  void grow(size_t n) const {
    while (d.size() <= n) {
      int x = d.empty() ? start - 1 : d.back();
      do x++; while (!works(x) && x - start < 3000000);
      d.push_back(x);
    }
  }
  int date(int i) const {
    if (i < 0) i = 0;
    grow((size_t)i);
    return d[(size_t)i];
  }
  // El fin (el último día de trabajo) de lo que acaba en el límite ef.
  int finish(int ef) const { return date(std::max(0, ef - 1)); }
  // El primer día laborable en esa fecha o después.
  int index(int day) const {
    grow(0);
    if (day <= d[0]) return 0;
    while (d.back() < day) grow(d.size() + 64);
    return (int)(std::lower_bound(d.begin(), d.end(), day) - d.begin());
  }
};

// ---- las actividades: capítulos (resumen) y partidas, en el orden del árbol
struct Act {
  std::string code, parent;
  int level = 0;
  bool summary = false;
  double qty = 0, cost = 0, hours = 0, dur = 0, len = 0;
  bool autodur = true;
  int es = 0, ef = 0, ls = 0, lf = 0, tf = 0, ff = 0;
  bool crit = false, late = false;   // late: termina después de su fecha límite
  int first = -1, last = -1;         // un capítulo: sus filas
};
struct Sched {
  std::vector<Act> rows;
  std::map<std::string, int> at;     // partida → fila
  int end = 0;                       // el fin de la obra (en días laborables)
  bool cycle = false;
  double bac = 0;
};

inline const Task* task_of(const Plan& p, const std::string& code) {
  auto it = p.t.find(code);
  return it == p.t.end() ? nullptr : &it->second;
}
// Horas de mano de obra (o, sin ella, de equipos) de cada recurso de la partida.
inline std::map<std::string, double> work_hours(const Budget& b, const std::string& item, double qty) {
  std::map<std::string, double> labor, equip;
  const Concept* x = b.get(item);
  if (!x) return labor;
  for (auto& k : x->kids) {
    Kind kk = b.kind(k.code);
    if (kk == K_LABOR) labor[k.code] += k.qty * qty;
    else if (kk == K_EQUIP) equip[k.code] += k.qty * qty;
  }
  return labor.empty() ? equip : labor;
}
// La duración por rendimiento: el recurso que más tarda marca la partida.
inline double yield_days(const Budget& b, const std::string& item, double qty, double crew, double& hours) {
  hours = 0;
  double days = 0, h = b.plan.hours > 0 ? b.plan.hours : 8;
  if (crew <= 0) crew = b.plan.crew > 0 ? b.plan.crew : 1;
  for (auto& [code, hr] : work_hours(b, item, qty)) {
    hours = std::max(hours, hr);
    days = std::max(days, std::ceil(hr / (h * crew) - 1e-9));
  }
  return std::max(1.0, days);
}
inline void collect(const Budget& b, const std::string& code, int level, Sched& s, int depth) {
  if (depth > 40) return;
  const Concept* x = b.get(code);
  if (!x) return;
  std::vector<Line> ls = b.lines(code);
  for (size_t i = 0; i < x->kids.size() && i < ls.size(); i++) {
    const std::string& k = x->kids[i].code;
    Kind kk = b.kind(k);
    if (is_group(kk)) {
      Act a;
      a.code = k;
      a.parent = code;
      a.level = level;
      a.summary = true;
      a.first = (int)s.rows.size() + 1;
      size_t me = s.rows.size();
      s.rows.push_back(a);
      collect(b, k, level + 1, s, depth + 1);
      s.rows[me].last = (int)s.rows.size() - 1;
    } else if (kk == K_ITEM) {
      auto f = s.at.find(k);
      if (f != s.at.end()) {   // la misma partida en otro capítulo: una sola actividad
        s.rows[(size_t)f->second].qty += ls[i].qty;
        s.rows[(size_t)f->second].cost += ls[i].amount;
        continue;
      }
      Act a;
      a.code = k;
      a.parent = code;
      a.level = level;
      a.qty = ls[i].qty;
      a.cost = ls[i].amount;
      s.at[k] = (int)s.rows.size();
      s.rows.push_back(a);
    }
  }
}

// Las predecesoras escritas como en el manual: «02.02FC+7dt, 01.02CC+2; 03.01CC+50%».
inline const char* link_name(int t) {
  static const char* const n[4] = {tx::LK_FC, tx::LK_CC, tx::LK_FF, tx::LK_CF};
  return n[t & 3];
}
inline std::string lag_text(const Link& l) {
  if (std::fabs(l.lag) < 1e-9 && l.unit != U_DT) return "";
  std::string v = plain(std::fabs(l.lag), 2);
  return std::string(l.lag < 0 ? "-" : "+") + v + (l.unit == U_DT ? "dt" : l.unit == U_PCT ? "%" : "");
}
inline std::string preds_text(const std::vector<Link>& ps) {
  std::string out;
  for (auto& l : ps) {
    if (!out.empty()) out += ", ";
    out += Budget::bare(l.code);
    std::string lag = lag_text(l);
    if (l.type != L_FC || !lag.empty()) out += link_name(l.type);
    out += lag;
  }
  return out;
}
// Lee una predecesora; la busca entre las actividades de la obra (partida o capítulo).
inline bool parse_link(const Budget& b, std::string tok, Link& out) {
  tok = trim(tok);
  if (tok.empty()) return false;
  auto known = [&](const std::string& c, std::string& code) {
    for (const std::string& k : {c, c + "#", c + "##"}) {
      const Concept* x = b.get(k);
      if (x && (x->kind == K_ITEM || x->kind == K_CHAPTER)) { code = k; return true; }
    }
    return false;
  };
  if (known(tok, out.code)) { out.type = L_FC; out.lag = 0; out.unit = U_D; return true; }
  // El desfase: la unidad, el número y el signo, desde el final.
  std::string s = tok;
  int unit = U_D;
  std::string low = fold(s);
  if (ends_with(low, "dt") || ends_with(low, "ed")) { unit = U_DT; s.resize(s.size() - 2); }
  else if (ends_with(low, "%")) { unit = U_PCT; s.pop_back(); }
  else if (ends_with(low, "d") && s.size() > 1 && std::isdigit((unsigned char)s[s.size() - 2])) s.pop_back();
  double lag = 0;
  size_t sign = s.find_last_of("+-");
  bool has_lag = false;
  if (sign != std::string::npos && sign > 0) {
    double v;
    std::string n = trim(s.substr(sign + 1));
    if (!n.empty() && user_num(n, v)) {
      lag = s[sign] == '-' ? -v : v;
      s = trim(s.substr(0, sign));
      has_lag = true;
    }
  }
  if (!has_lag && unit != U_D) return false;
  // El tipo (en español o en inglés).
  static const std::pair<const char*, int> types[] = {{"FC", L_FC}, {"CC", L_CC}, {"FF", L_FF}, {"CF", L_CF}, {"FS", L_FC}, {"SS", L_CC}, {"SF", L_CF},
                                                      {"FI", L_FC}, {"II", L_CC}, {"IF", L_CF}};
  int type = L_FC;
  std::string up = upper(s);
  for (auto& [n, t] : types)
    if (up.size() > 2 && ends_with(up, n)) {
      std::string c = trim(s.substr(0, s.size() - 2)), code;
      if (known(c, code)) {
        out.code = code;
        out.type = t;
        out.lag = lag;
        out.unit = unit;
        return true;
      }
    }
  if (known(trim(s), out.code)) { out.type = type; out.lag = lag; out.unit = unit; return true; }
  return false;
}
// Toda la lista; bad recoge lo que no se entiende.
inline std::vector<Link> parse_preds(const Budget& b, const std::string& text, std::string& bad) {
  std::vector<Link> out;
  std::string t = text;
  for (char& ch : t)
    if (ch == ';') ch = ',';
  for (auto& tok : split(t, ',')) {
    if (trim(tok).empty()) continue;
    Link l;
    if (parse_link(b, tok, l)) out.push_back(l);
    else bad += (bad.empty() ? "" : ", ") + trim(tok);
  }
  return out;
}

// ---- el método del camino crítico (CPM): pasada hacia delante y hacia atrás
inline Sched schedule(const Budget& b) {
  Sched s;
  collect(b, b.root, 0, s, 0);
  const Plan& p = b.plan;
  Cal cal(p);
  size_t n = s.rows.size();
  for (auto& a : s.rows) {
    if (a.summary) continue;
    const Task* t = task_of(p, a.code);
    double h = 0;
    double auto_d = yield_days(b, a.code, a.qty, t ? t->crew : 0, h);
    a.hours = h;
    a.autodur = !t || t->dur < 0;
    a.dur = a.autodur ? auto_d : t->dur;
    a.len = std::ceil(a.dur - 1e-9);
    s.bac += a.cost;
  }
  // Los vínculos: un capítulo como predecesora vale por sus partidas.
  struct Edge {
    int from, to, type, unit;
    double lag;
    int eff = 0;   // el desfase en días laborables, tal como salió hacia delante
  };
  std::vector<Edge> edges;
  for (size_t j = 0; j < n; j++) {
    if (s.rows[j].summary) continue;
    const Task* t = task_of(p, s.rows[j].code);
    if (!t) continue;
    for (auto& l : t->preds) {
      auto it = s.at.find(l.code);
      if (it != s.at.end()) {
        if (it->second != (int)j) edges.push_back({it->second, (int)j, l.type, l.unit, l.lag});
        continue;
      }
      for (size_t c = 0; c < n; c++)
        if (s.rows[c].summary && s.rows[c].code == l.code) {
          for (int r = s.rows[c].first; r <= s.rows[c].last; r++) {
            if (s.rows[(size_t)r].summary || r == (int)j) continue;
            edges.push_back({r, (int)j, l.type, l.unit, l.lag});
            if (l.type == L_CC || l.type == L_CF) break;   // el comienzo del capítulo: su primera partida
          }
          break;
        }
    }
  }
  std::vector<std::vector<int>> in(n), out(n);
  for (size_t e = 0; e < edges.size(); e++) {
    in[(size_t)edges[e].to].push_back((int)e);
    out[(size_t)edges[e].from].push_back((int)e);
  }
  // Orden topológico; en un ciclo, se rompe por la primera que quede.
  std::vector<int> deg(n, 0), order;
  std::vector<bool> dead(edges.size(), false), done(n, false);
  for (auto& e : edges) deg[(size_t)e.to]++;
  for (;;) {
    std::vector<int> ready;
    for (size_t i = 0; i < n; i++)
      if (!done[i] && !s.rows[i].summary && deg[i] == 0) ready.push_back((int)i);
    if (ready.empty()) {
      int pick = -1;
      for (size_t i = 0; i < n && pick < 0; i++)
        if (!done[i] && !s.rows[i].summary) pick = (int)i;
      if (pick < 0) break;
      s.cycle = true;
      for (int e : in[(size_t)pick])
        if (!dead[(size_t)e] && !done[(size_t)edges[(size_t)e].from]) { dead[(size_t)e] = true; deg[(size_t)pick]--; }
      continue;
    }
    for (int i : ready) {
      done[(size_t)i] = true;
      order.push_back(i);
      for (int e : out[(size_t)i])
        if (!dead[(size_t)e]) deg[(size_t)edges[(size_t)e].to]--;
    }
  }
  int st = p.status && p.resched ? cal.index(p.status) : -1;
  auto start_idx = [&](int day) { return cal.index(day); };
  auto finish_idx = [&](int day) { return cal.index(day + 1); };   // acaba ese día: el límite, el siguiente
  // Hacia delante.
  for (int j : order) {
    Act& a = s.rows[(size_t)j];
    const Task* t = task_of(p, a.code);
    int es = 0;
    for (int e : in[(size_t)j]) {
      if (dead[(size_t)e]) continue;
      Edge& g = edges[(size_t)e];
      const Act& i = s.rows[(size_t)g.from];
      int base = (g.type == L_FC || g.type == L_FF) ? i.ef : i.es;
      int target;
      if (g.unit == U_PCT) target = base + (int)std::lround(g.lag / 100.0 * i.len);
      else if (g.unit == U_DT) target = cal.index(cal.date(base) + (int)std::lround(g.lag));
      else target = base + (int)std::lround(g.lag);
      g.eff = target - base;
      int need = (g.type == L_FC || g.type == L_CC) ? target : target - (int)a.len;
      es = std::max(es, need);
    }
    if (t) {
      es += t->lvl;
      if (t->cdate) {
        int c = start_idx(t->cdate), cf = finish_idx(t->cdate);
        switch (t->cons) {
          case C_SNET: es = std::max(es, c); break;
          case C_FNET: es = std::max(es, cf - (int)a.len); break;
          case C_MSO: es = c; break;
          case C_MFO: es = cf - (int)a.len; break;
          default: break;
        }
      }
    }
    es = std::max(0, es);
    int len = (int)a.len;
    // Lo empezado va desde su comienzo real; lo terminado no se mueve.
    if (t && t->done > 1e-9 && t->astart) es = start_idx(t->astart);
    // Reprogramar lo pendiente: nada sin hacer antes de la fecha de estado.
    if (st >= 0 && t) {
      if (t->done >= 100 - 1e-9) {
        if (t->astart) es = start_idx(t->astart);
      } else if (t->done > 1e-9) {
        if (t->astart) es = start_idx(t->astart);
        int rem = (int)std::ceil(a.dur * (1 - t->done / 100) - 1e-9);
        len = std::max(len, st + rem - es);
      } else {
        es = std::max(es, st);
      }
    } else if (st >= 0) {
      es = std::max(es, st);
    }
    a.es = es;
    a.ef = es + len;
    a.len = len;
    s.end = std::max(s.end, a.ef);
  }
  // Hacia atrás, desde el fin de la obra.
  for (auto it = order.rbegin(); it != order.rend(); ++it) {
    int i = *it;
    Act& a = s.rows[(size_t)i];
    const Task* t = task_of(p, a.code);
    int lf = s.end, len = (int)a.len;
    for (int e : out[(size_t)i]) {
      if (dead[(size_t)e]) continue;
      const Edge& g = edges[(size_t)e];
      const Act& j = s.rows[(size_t)g.to];
      int v;
      switch (g.type) {
        case L_FC: v = j.ls - g.eff; break;
        case L_CC: v = j.ls - g.eff + len; break;
        case L_FF: v = j.lf - g.eff; break;
        default: v = j.lf - g.eff + len; break;
      }
      lf = std::min(lf, v);
    }
    if (t) {
      if (t->cdate) {
        int c = start_idx(t->cdate), cf = finish_idx(t->cdate);
        switch (t->cons) {
          case C_SNLT: case C_MSO: lf = std::min(lf, c + len); break;
          case C_FNLT: case C_MFO: lf = std::min(lf, cf); break;
          default: break;
        }
      }
      if (t->deadline) {
        lf = std::min(lf, finish_idx(t->deadline));
        a.late = a.ef > finish_idx(t->deadline);
      }
    }
    a.lf = lf;
    a.ls = lf - len;
    a.tf = a.ls - a.es;
  }
  // Holgura libre y «lo más tarde posible».
  for (auto it = order.rbegin(); it != order.rend(); ++it) {
    int i = *it;
    Act& a = s.rows[(size_t)i];
    int ff = s.end - a.ef;
    for (int e : out[(size_t)i]) {
      if (dead[(size_t)e]) continue;
      const Edge& g = edges[(size_t)e];
      const Act& j = s.rows[(size_t)g.to];
      int v;
      switch (g.type) {
        case L_FC: v = j.es - (a.ef + g.eff); break;
        case L_CC: v = j.es - (a.es + g.eff); break;
        case L_FF: v = j.ef - (a.ef + g.eff); break;
        default: v = j.ef - (a.es + g.eff); break;
      }
      ff = std::min(ff, v);
    }
    a.ff = std::max(0, std::min(ff, std::max(0, a.tf)));
    const Task* t = task_of(p, a.code);
    if (t && t->cons == C_ALAP && a.ff > 0 && t->done <= 1e-9) {
      a.es += a.ff;
      a.ef += a.ff;
      a.tf -= a.ff;
      a.ff = 0;
    }
    a.crit = a.tf <= 0;
  }
  // Los capítulos: de su primera partida a la última.
  for (size_t c = n; c-- > 0;) {
    Act& a = s.rows[c];
    if (!a.summary) continue;
    bool any = false;
    a.cost = 0;
    for (int r = a.first; r <= a.last && r >= 0; r++) {
      const Act& x = s.rows[(size_t)r];
      if (x.summary) continue;
      a.cost += x.cost;
      if (!any) { a.es = x.es; a.ef = x.ef; a.tf = x.tf; any = true; }
      a.es = std::min(a.es, x.es);
      a.ef = std::max(a.ef, x.ef);
      a.tf = std::min(a.tf, x.tf);
      a.crit = a.crit || x.crit;
    }
    a.len = a.ef - a.es;
    a.dur = a.len;
  }
  return s;
}

// ---- seguimiento
// La parte de una actividad hecha en el límite k (de 0 a 1), según su programa.
inline double planned_frac(int es, int ef, int k) {
  if (ef <= es) return k >= es ? 1 : 0;
  return std::max(0.0, std::min(1.0, double(k - es) / double(ef - es)));
}
struct Earned {
  double bac = 0, pv = 0, ev = 0, ac = 0, spi = 0, cpi = 0, eac = 0;
  bool base = false;
};
// El valor ganado en la fecha de estado (o hoy): PV con la línea base si la hay.
inline Earned earned(const Budget& b, const Sched& s) {
  Earned r;
  const Plan& p = b.plan;
  Cal cal(p);
  int day = p.status ? p.status : today_day();
  int k = cal.index(day + 1);
  r.base = p.base != 0;
  for (auto& a : s.rows) {
    if (a.summary) continue;
    const Task* t = task_of(p, a.code);
    r.bac += a.cost;
    if (r.base && t && t->bstart)
      r.pv += t->bcost * planned_frac(cal.index(t->bstart), cal.index(t->bend + 1), k);
    else
      r.pv += a.cost * planned_frac(a.es, a.ef, k);
    if (t) {
      r.ev += a.cost * std::min(100.0, t->done) / 100;
      r.ac += t->ac;
    }
  }
  r.spi = r.pv > 0 ? r.ev / r.pv : 0;
  r.cpi = r.ac > 0 ? r.ev / r.ac : 0;
  r.eac = r.cpi > 0 ? r.bac / r.cpi : r.bac;
  return r;
}
// «Actualizar según lo programado»: lo que debía estar hecho en la fecha de estado, se da por hecho.
inline int update_as_scheduled(Budget& b) {
  if (!b.plan.status) return 0;
  bool rs = b.plan.resched;
  b.plan.resched = false;   // lo programado, no lo reprogramado
  Sched s = schedule(b);
  b.plan.resched = rs;
  Cal cal(b.plan);
  int k = cal.index(b.plan.status + 1), n = 0;
  for (auto& a : s.rows) {
    if (a.summary || a.es >= k) continue;
    Task& t = b.plan.t[a.code];
    if (t.done >= 100) continue;
    double f = planned_frac(a.es, a.ef, k) * 100;
    if (f <= t.done) continue;
    if (!t.astart) t.astart = cal.date(a.es);
    t.done = std::floor(f + 0.5);
    n++;
  }
  return n;
}
// Guardar la línea base: las fechas y el coste de hoy.
inline void save_baseline(Budget& b) {
  Sched s = schedule(b);
  Cal cal(b.plan);
  for (auto& a : s.rows) {
    if (a.summary) continue;
    Task& t = b.plan.t[a.code];
    t.bstart = cal.date(a.es);
    t.bend = cal.finish(a.ef);
    t.bcost = a.cost;
  }
  b.plan.base = today_day();
}
inline void clear_baseline(Budget& b) {
  for (auto& [k, t] : b.plan.t) { t.bstart = t.bend = 0; t.bcost = 0; }
  b.plan.base = 0;
}
// Encadenar en FC, por orden, las partidas sin predecesoras de cada capítulo.
inline int chain(Budget& b) {
  Sched s = schedule(b);
  std::string prev, prev_parent;
  int n = 0;
  for (auto& a : s.rows) {
    if (a.summary) continue;
    Task& t = b.plan.t[a.code];
    if (t.preds.empty() && !prev.empty()) {
      t.preds.push_back({prev, L_FC, U_D, 0});
      n++;
    }
    prev = a.code;
    prev_parent = a.parent;
  }
  return n;
}

// ---- recursos: horas por día de cada recurso (mano de obra y equipos)
struct Usage {
  std::string code;
  double total = 0, peak = 0;
  std::vector<double> day;   // horas en cada día laborable
};
inline std::vector<Usage> usage(const Budget& b, const Sched& s) {
  std::map<std::string, Usage> m;
  for (auto& a : s.rows) {
    if (a.summary || a.len <= 0) continue;
    const Concept* x = b.get(a.code);
    if (!x) continue;
    for (auto& k : x->kids) {
      Kind kk = b.kind(k.code);
      if (kk != K_LABOR && kk != K_EQUIP) continue;
      double h = k.qty * a.qty;
      if (h <= 0) continue;
      Usage& u = m[k.code];
      u.code = k.code;
      u.total += h;
      if ((int)u.day.size() < s.end) u.day.resize((size_t)s.end, 0);
      for (int d = a.es; d < a.ef; d++) u.day[(size_t)d] += h / a.len;
    }
  }
  std::vector<Usage> out;
  for (auto& [k, u] : m) {
    u.day.resize((size_t)std::max(0, s.end), 0);
    for (double v : u.day) u.peak = std::max(u.peak, v);
    out.push_back(u);
  }
  std::sort(out.begin(), out.end(), [](const Usage& a, const Usage& b) { return a.total > b.total; });
  return out;
}
inline double capacity(const Budget& b, const std::string& res) {
  auto it = b.plan.maxu.find(res);
  double u = it == b.plan.maxu.end() ? 0 : it->second;
  return u > 0 ? u * (b.plan.hours > 0 ? b.plan.hours : 8) : 0;
}
// Redistribuir: retrasa partidas (por orden de comienzo, las de más holgura antes)
// hasta que el recurso no pase de su máximo. Devuelve cuántas se movieron.
inline int level(Budget& b, const std::string& res) {
  double cap = capacity(b, res);
  if (cap <= 0) return 0;
  for (auto& [k, t] : b.plan.t) t.lvl = 0;
  Sched s = schedule(b);
  std::vector<int> ids;
  for (size_t i = 0; i < s.rows.size(); i++)
    if (!s.rows[i].summary) ids.push_back((int)i);
  std::sort(ids.begin(), ids.end(), [&](int x, int y) {
    const Act &a = s.rows[(size_t)x], &c = s.rows[(size_t)y];
    return a.es != c.es ? a.es < c.es : a.tf < c.tf;
  });
  std::vector<std::string> codes;
  for (int i : ids) codes.push_back(s.rows[(size_t)i].code);
  std::vector<double> used;
  int moved = 0;
  for (auto& code : codes) {
    Sched cur = schedule(b);
    const Act& a = cur.rows[(size_t)cur.at[code]];
    double h = 0;
    for (auto& [r, v] : work_hours(b, code, a.qty))
      if (r == res) h = v;
    const Concept* x = b.get(code);
    if (x)
      for (auto& k : x->kids)
        if (k.code == res) h = k.qty * a.qty;
    if (h <= 0 || a.len <= 0) continue;
    double per = h / a.len;
    if (per > cap + 1e-9) continue;   // sola ya no cabe: no se mueve
    int shift = 0;
    for (; shift < 3000; shift++) {
      bool fits = true;
      for (int d = a.es + shift; d < a.ef + shift && fits; d++)
        if ((size_t)d < used.size() && used[(size_t)d] + per > cap + 1e-9) fits = false;
      if (fits) break;
    }
    if (shift) { b.plan.t[code].lvl = shift; moved++; }
    Sched again = schedule(b);
    const Act& z = again.rows[(size_t)again.at[code]];
    if ((int)used.size() < z.ef) used.resize((size_t)z.ef, 0);
    for (int d = z.es; d < z.ef; d++) used[(size_t)d] += per;
  }
  return moved;
}
inline int unlevel(Budget& b) {
  int n = 0;
  for (auto& [k, t] : b.plan.t)
    if (t.lvl) { t.lvl = 0; n++; }
  return n;
}
// El punto de la curva S en la fecha de estado (se guarda al cambiarla o actualizar).
inline void record_ev(Budget& b) {
  if (!b.plan.status) return;
  Sched s = schedule(b);
  Earned e = earned(b, s);
  auto& v = b.plan.ev;
  v.erase(std::remove_if(v.begin(), v.end(), [&](const EvPoint& p) { return p.day == b.plan.status; }), v.end());
  v.push_back({b.plan.status, e.pv, e.ev, e.ac});
  std::sort(v.begin(), v.end(), [](const EvPoint& a, const EvPoint& c) { return a.day < c.day; });
}
inline const char* cons_name(int c) {
  static const char* const n[C_COUNT] = {tx::CN_ASAP, tx::CN_ALAP, tx::CN_MSO, tx::CN_MFO, tx::CN_SNET, tx::CN_SNLT, tx::CN_FNET, tx::CN_FNLT};
  return n[(c >= 0 && c < C_COUNT) ? c : 0];
}
// ---- la programación del ejemplo: vínculos, festivos, línea base y dos fechas de estado
inline void sample_plan(Budget& b) {
  Plan& p = b.plan;
  p.start = days_from_civil(2026, 3, 2);
  p.week = "1111100";
  p.hours = 8;
  p.crew = 2;
  const int hol[][3] = {{2026, 4, 2}, {2026, 4, 3}, {2026, 5, 1}, {2026, 8, 15}, {2026, 10, 12}, {2026, 12, 8}, {2026, 12, 25},
                        {2027, 1, 1}, {2027, 1, 6}, {2027, 3, 26}, {2027, 10, 12}, {2027, 11, 1}, {2027, 12, 6}, {2027, 12, 8}};
  for (auto& h : hol) p.holidays.insert(days_from_civil(h[0], h[1], h[2]));
  const char* links[][2] = {{"01.002", "01.001CC+2"}, {"02.001", "01.001"}, {"02.002", "02.001FC+7dt"}, {"03.01.001", "02.002"},
                            {"03.01.002", "03.01.001CC+50%"}, {"03.01.003", "03.01.002"}, {"03.01.004", "03.01.001"},
                            {"03.02.001", "03.01.001CC+3"}, {"04.001", "02.002"}, {"04.002", "04.001, 03.02.001"}, {"05.001", "02.002"}};
  for (auto& l : links) {
    std::string bad;
    if (b.get(l[0])) p.t[l[0]].preds = parse_preds(b, l[1], bad);
  }
  p.maxu["MO001"] = 4;
  save_baseline(b);
  Cal cal(p);
  // Primera visita: lo programado, con la estructura algo retrasada.
  Sched s = schedule(b);
  int k1 = std::max(5, s.end / 4), k2 = std::max(10, s.end * 2 / 5);
  p.status = cal.date(k1);
  update_as_scheduled(b);
  for (auto& [code, t] : p.t)
    if (t.done > 0 && t.done < 100) t.done = std::floor(t.done * 0.85);
  for (auto& a : schedule(b).rows)
    if (!a.summary && p.t.count(a.code)) p.t[a.code].ac = a.cost * p.t[a.code].done / 100 * 1.03;
  record_ev(b);
  // Segunda visita.
  p.status = cal.date(k2);
  update_as_scheduled(b);
  for (auto& [code, t] : p.t)
    if (t.done > 0 && t.done < 100) t.done = std::floor(t.done * 0.8);
  for (auto& a : schedule(b).rows)
    if (!a.summary && p.t.count(a.code)) p.t[a.code].ac = a.cost * p.t[a.code].done / 100 * 1.06;
  record_ev(b);
  p.t["05.001"].deadline = cal.date(s.end - 5);
}
// ---- la certificación de obra: lo ejecutado en cada periodo, a origen, anterior y actual
// Cada certificación guarda la cantidad certificada en ese periodo de cada partida
// («PADRE\PARTIDA», la misma partida puede ir en dos capítulos). Se valora al precio
// del presupuesto y se cierra como él (estándar o APU), con la retención de garantía.
struct CertRow {
  std::string parent, code;
  int depth = 0;
  bool group = false;
  double qty = 0, price = 0;                  // del presupuesto (la cantidad, por las veces que entra su capítulo)
  double prev = 0, now = 0, origin = 0;       // cantidades: anterior, actual y a origen
  double a_budget = 0, a_prev = 0, a_now = 0, a_origin = 0;   // importes
};
inline double cert_qty(const Budget& b, size_t k, const std::string& key) {
  if (k >= b.certs.size()) return 0;
  auto it = b.certs[k].q.find(key);
  return it == b.certs[k].q.end() ? 0 : it->second;
}
inline double cert_prev(const Budget& b, size_t k, const std::string& key) {
  double s = 0;
  for (size_t i = 0; i < k && i < b.certs.size(); i++) s += cert_qty(b, i, key);
  return s;
}
// Las filas de la certificación «k»: capítulos con su suma y partidas con sus cantidades.
inline std::vector<CertRow> cert_rows(const Budget& b, size_t k) {
  std::vector<CertRow> out;
  std::function<void(const std::string&, double, int, CertRow*)> walk = [&](const std::string& code, double mult, int depth, CertRow* sum) {
    if (depth > 40) return;
    for (auto& l : b.lines(code)) {
      if (is_group(l.kind)) {
        size_t at = out.size();
        CertRow g;
        g.parent = code;
        g.code = l.code;
        g.depth = depth;
        g.group = true;
        out.push_back(g);
        CertRow tot;
        walk(l.code, mult * l.qty, depth + 1, &tot);
        CertRow& gg = out[at];
        gg.a_budget = round2(tot.a_budget);
        gg.a_prev = round2(tot.a_prev);
        gg.a_now = round2(tot.a_now);
        gg.a_origin = round2(tot.a_origin);
        if (sum) { sum->a_budget += gg.a_budget; sum->a_prev += gg.a_prev; sum->a_now += gg.a_now; sum->a_origin += gg.a_origin; }
        continue;
      }
      if (l.kind == K_PCT) continue;   // un % suelto en un capítulo no se certifica
      CertRow r;
      r.parent = code;
      r.code = l.code;
      r.depth = depth;
      r.qty = l.qty * mult;
      r.price = l.price;
      std::string key = Budget::mkey(code, l.code);
      r.prev = cert_prev(b, k, key);
      r.now = cert_qty(b, k, key);
      r.origin = r.prev + r.now;
      r.a_budget = round2(r.qty * r.price);
      r.a_prev = round2(r.prev * r.price);
      r.a_now = round2(r.now * r.price);
      r.a_origin = round2(r.a_prev + r.a_now);
      if (sum) { sum->a_budget += r.a_budget; sum->a_prev += r.a_prev; sum->a_now += r.a_now; sum->a_origin += r.a_origin; }
      out.push_back(r);
    }
  };
  walk(b.root, 1, 0, nullptr);
  return out;
}
struct CertTotals {
  double budget = 0, prev = 0, now = 0, origin = 0;
};
inline CertTotals cert_totals(const std::vector<CertRow>& rows) {
  CertTotals t;
  for (auto& r : rows)
    if (r.depth == 0) { t.budget += r.a_budget; t.prev += r.a_prev; t.now += r.a_now; t.origin += r.a_origin; }
  t.budget = round2(t.budget);
  t.prev = round2(t.prev);
  t.now = round2(t.now);
  t.origin = round2(t.origin);
  return t;
}
// El cierre de una certificación: el del presupuesto (estándar o APU) sobre lo certificado,
// la retención de garantía sobre el importe sin IVA y lo que queda a percibir.
inline std::vector<TRow> cert_closing(const Budget& b, double base) {
  auto r = b.closing(base);
  double sub = r.size() >= 3 ? r[r.size() - 3].v : base, total = r.empty() ? base : r.back().v;
  double ret = round2(sub * b.retention / 100);
  auto pc = [](double v) { return number(v, std::fabs(v - std::round(v)) < 1e-9 ? 0 : 2); };
  r.push_back({fmt(tx::CT_RETENTION, {pc(b.retention)}), -ret});
  r.push_back({tx::CT_NET, round2(total - ret), true});
  return r;
}
// Certificar según el avance de la programación: a origen, la cantidad × el % hecho.
inline int cert_from_progress(Budget& b, size_t k) {
  if (k >= b.certs.size()) return 0;
  int n = 0;
  for (auto& r : cert_rows(b, k)) {
    if (r.group || b.kind(r.code) != K_ITEM) continue;
    auto it = b.plan.t.find(r.code);
    double done = it == b.plan.t.end() ? 0 : it->second.done;
    double want = r.qty * done / 100 - r.prev;
    std::string key = Budget::mkey(r.parent, r.code);
    if (std::fabs(want) < 1e-9) { b.certs[k].q.erase(key); continue; }
    b.certs[k].q[key] = round2(want * 1000) / 1000;
    n++;
  }
  return n;
}
// Certificar todo lo que falta (la última certificación cierra la obra).
inline int cert_rest(Budget& b, size_t k) {
  if (k >= b.certs.size()) return 0;
  int n = 0;
  for (auto& r : cert_rows(b, k)) {
    if (r.group) continue;
    double want = r.qty - r.prev;
    std::string key = Budget::mkey(r.parent, r.code);
    if (std::fabs(want) < 1e-9) { b.certs[k].q.erase(key); continue; }
    b.certs[k].q[key] = want;
    n++;
  }
  return n;
}

// ---- BC3 (FIEBDC-3): leer
inline std::string first_sub(const std::string& f) {
  size_t p = f.find('\\');
  return trim(p == std::string::npos ? f : f.substr(0, p));
}
// Lee un archivo FIEBDC-3 (.bc3) ya cargado en memoria (850, 437, ANSI o UTF-8).
inline bool parse_bc3(const std::string& raw, Budget& b, std::string& err) {
  std::string cs;
  size_t v = raw.find("~V|");
  if (v != std::string::npos) {
    size_t e = raw.find('~', v + 1);
    auto f = split(raw.substr(v, e == std::string::npos ? std::string::npos : e - v), '|');
    if (f.size() > 5) cs = trim(f[5]);
  }
  std::string s = decode(raw, cs);
  b = Budget();
  b.gg = b.bi = b.iva = 0;
  b.charset = cs.empty() ? "850" : cs;
  std::map<std::string, int> type;            // el TIPO del ~C
  std::map<std::string, std::string> nature;  // la NATURALEZA del ~X
  std::map<std::string, Measure> ms;
  std::set<std::string> with_rend;            // «PADRE\HIJO» con rendimiento en el ~D
  bool has_k = false, root_margin = false;
  size_t i = s.find('~');
  while (i != std::string::npos) {
    size_t j = s.find('~', i + 1);
    std::string rec = s.substr(i + 1, j == std::string::npos ? std::string::npos : j - i - 1);
    i = j;
    size_t bar = rec.find('|');
    if (bar == std::string::npos) continue;
    std::string tp = upper(trim(rec.substr(0, bar)));
    bool text = tp == "T";
    std::string clean;
    for (char ch : rec)
      if (ch != '\r' && ch != '\x1a' && (text || ch != '\n')) clean += ch;
    auto f = split(clean, '|');
    for (auto& x : f) x = text ? x : trim(x);
    auto at = [&](size_t k) { return k < f.size() ? f[k] : std::string(); };
    if (tp == "V") {
      b.owner = trim(at(1));
      b.version = trim(split(at(2), '\\')[0]);
      b.program = trim(at(3));
      if (!trim(at(5)).empty()) b.charset = trim(at(5));
    } else if (tp == "K") {
      has_k = true;
      auto p = split(at(2), '\\');
      double* dst[5] = {&b.ci, &b.gg, &b.bi, nullptr, &b.iva};
      for (size_t k = 0; k < p.size() && k < 5; k++)
        if (dst[k]) num(p[k], *dst[k]);
      for (size_t fi : {1, 3})
        for (auto& tok : split(at(fi), '\\')) {
          std::string t2 = trim(tok);
          if (t2.size() == 3 && std::isalpha((unsigned char)t2[0])) b.currency = upper(t2);
        }
    } else if (tp == "C") {
      std::string code = first_sub(at(1));
      if (code.empty()) continue;
      Concept& x = b.add(code);
      x.unit = at(2);
      x.name = at(3);
      num(first_sub(at(4)), x.price);
      double t = 0;
      type[code] = num(at(6), t) ? (int)t : 0;
      if (b.root.empty() && ends_with(code, "##")) b.root = code;
    } else if (tp == "D" || tp == "Y") {
      std::string parent = first_sub(at(1));
      if (parent.empty()) continue;
      Concept& x = b.add(parent);
      if (tp == "D") x.kids.clear();
      std::string list = at(2);
      size_t step = 3;
      if (list.empty() && !at(3).empty()) { list = at(3); step = 4; }
      auto p = split(list, '\\');
      for (size_t k = 0; k < p.size(); k += step) {
        Child ch;
        ch.code = trim(p[k]);
        if (ch.code.empty()) continue;
        double fac = 1, rend = 1, val;
        if (k + 1 < p.size() && num(p[k + 1], val)) fac = val;
        if (k + 2 < p.size() && num(p[k + 2], val)) { rend = val; with_rend.insert(Budget::mkey(parent, ch.code)); }
        ch.qty = fac * rend;
        x.kids.push_back(ch);
      }
    } else if (tp == "G") {   // ~G|concepto|archivo1\archivo2\|url|
      std::string code = first_sub(trim(at(1)));
      if (!code.empty())
        for (auto& g : split(at(2), '\\'))
          if (!trim(g).empty()) b.add(code).pics.push_back(trim(g));
    } else if (tp == "F") {   // ~F|concepto|tipo\archivo1;archivo2\descripción\…|: los documentos (los PDF)
      std::string code = first_sub(trim(at(1)));
      std::vector<std::string> f = split(at(2), '\\');
      if (!code.empty())
        for (size_t k = 1; k < f.size(); k += 3)
          for (auto& g : split(f[k], ';'))
            if (!trim(g).empty()) {
              auto& pics = b.add(code).pics;
              if (std::find(pics.begin(), pics.end(), trim(g)) == pics.end()) pics.push_back(trim(g));
            }
    } else if (tp == "T") {
      std::string code = first_sub(trim(at(1)));
      if (!code.empty()) {
        std::string t = at(2);
        while (!t.empty() && (t.back() == '\n' || t.back() == ' ')) t.pop_back();
        size_t a = t.find_first_not_of("\n ");
        b.add(code).text = a == std::string::npos ? "" : t.substr(a);
      }
    } else if (tp == "M") {
      auto key = split(at(1), '\\');
      std::string parent = key.size() > 1 ? trim(key[0]) : "", code = trim(key.size() > 1 ? key[1] : key[0]);
      if (code.empty()) continue;
      Measure me;
      double total = 0;
      bool has_total = num(at(3), total);
      auto p = split(at(4), '\\');
      for (size_t k = 0; k + 5 < p.size(); k += 6) {
        MLine l;
        double t;
        l.type = num(p[k], t) ? (int)t : 0;
        std::string com = trim(p[k + 1]);
        size_t hash = com.find('#');
        if (hash != std::string::npos) {
          l.bim = trim(com.substr(hash + 1));
          com = trim(com.substr(0, hash));
        }
        if (l.type == 3) {
          l.type = 0;
          l.formula = com;
        } else {
          l.comment = com;
        }
        for (int q = 0; q < 4; q++) l.f[q] = trim(p[k + 2 + (size_t)q]);
        me.lines.push_back(l);
      }
      compute(me);
      if (me.lines.empty() && has_total) me.total = total;
      ms[Budget::mkey(parent, code)] = me;
    } else if (tp == "X") {
      std::string code = first_sub(at(1));
      if (code.empty()) continue;   // la definición de los tipos de información
      auto p = split(at(2), '\\');
      for (size_t k = 0; k + 1 < p.size(); k += 2) {
        std::string it = upper(trim(p[k])), val = trim(p[k + 1]);
        if (it == "MARGEN" || it == "MARGIN") {
          double mv;
          if (num(val, mv)) {
            b.add(code).margin = mv;
            if (ends_with(code, "##")) root_margin = true;
          }
        } else if (it == "NATURALEZA" || it == "NATURE") {
          nature[code] = upper(val);
        } else if (it == "IFC" || it == "BIM") {
          b.add(code).bim = val;
        }
      }
    }
  }
  if (b.c.empty()) { err = tx::ERR_EMPTY; return false; }
  if (!has_k) { b.gg = 13; b.bi = 6; b.iva = 21; }
  // En las referencias se puede omitir el # de los capítulos: «C01» es «C01#».
  std::map<std::string, std::string> alias;
  for (auto& code : b.order)
    if (ends_with(code, "#") || !alias.count(Budget::bare(code))) alias[Budget::bare(code)] = code;
  auto resolve = [&](const std::string& k) {
    if (k.empty()) return k;
    auto it = alias.find(Budget::bare(k));
    return it != alias.end() && (!type.count(k) || ends_with(it->second, "#")) ? it->second : k;
  };
  for (auto& code : std::vector<std::string>(b.order)) {
    std::string to = resolve(code);
    if (to == code || !b.c.count(to)) continue;
    Concept from = b.c[code];
    Concept& t = b.c[to];
    if (t.kids.empty()) t.kids = from.kids;
    if (t.text.empty()) t.text = from.text;
    if (t.name.empty()) t.name = from.name;
    if (t.margin < 0) t.margin = from.margin;
    if (t.bim.empty()) t.bim = from.bim;
    b.c.erase(code);
    b.order.erase(std::find(b.order.begin(), b.order.end(), code));
  }
  for (auto& [k, x] : b.c)
    for (auto& ch : x.kids) ch.code = resolve(ch.code);
  std::set<std::string> rends;
  for (auto& k : with_rend) {
    size_t sl = k.find('\\');
    rends.insert(Budget::mkey(resolve(k.substr(0, sl)), resolve(k.substr(sl + 1))));
  }
  if (!b.root.empty()) b.root = resolve(b.root);
  // Sin raíz ##: el concepto con hijos del que nadie cuelga.
  if (b.root.empty()) {
    std::set<std::string> kids;
    for (auto& [k, x] : b.c)
      for (auto& ch : x.kids) kids.insert(ch.code);
    for (auto& code : b.order)
      if (!b.c[code].kids.empty() && !kids.count(code)) { b.root = code; break; }
    if (b.root.empty()) b.root = b.order.front();
  }
  // Las mediciones: la que no tiene rendimiento en el ~D da la cantidad.
  for (auto& [k, me] : ms) {
    size_t sl = k.find('\\');
    std::string parent = resolve(k.substr(0, sl)), code = resolve(k.substr(sl + 1));
    if (parent.empty()) {
      for (auto& p : b.parents(code))
        if (!b.m.count(Budget::mkey(p, code))) { parent = p; break; }
      if (parent.empty()) continue;
    }
    std::string key = Budget::mkey(parent, code);
    if (!me.lines.empty()) b.m[key] = me;
    if (!rends.count(key))
      if (Concept* p = b.ptr(parent))
        for (auto& ch : p->kids)
          if (ch.code == code) ch.qty *= me.total;
  }
  // La naturaleza de cada concepto, por su sitio en el árbol y su tipo.
  std::function<Kind(const std::string&, Kind)> natural = [&](const std::string& code, Kind parent) {
    const Concept* x = b.get(code);
    if (ends_with(code, "##")) return K_ROOT;
    if (ends_with(code, "#")) return K_CHAPTER;
    auto nt = nature.find(code);
    if (nt != nature.end()) {
      const std::string& n = nt->second;
      if (n == "SUB" || n == "SUBCONTRATO" || n == "SUBCONTRACT") return K_SUB;
      if (n == "MAT" || n == "MATERIAL") return K_MATERIAL;
      if (n == "MO" || n == "LABOR") return K_LABOR;
      if (n == "EQ" || n == "EQUIPO" || n == "EQUIPMENT") return K_EQUIP;
      if (n == "PAR" || n == "PARTIDA" || n == "ITEM") return K_ITEM;
    }
    if (code.find('%') != std::string::npos || (x && trim(x->unit) == "%")) return K_PCT;
    if (x && !x->kids.empty()) return K_ITEM;
    // Sin descompuesto y con tipo 1, 2 o 3 es un recurso aunque cuelgue de un
    // capítulo (así vienen las bases de precios: «Precios unitarios › Mano de obra»).
    int ty = type.count(code) ? type[code] : 0;
    if (parent == K_ROOT || parent == K_CHAPTER) {
      if (ty < 1 || ty > 3) return K_ITEM;
    }
    switch (ty) {
      case 1: return K_LABOR;
      case 2: return K_EQUIP;
      case 3: return K_MATERIAL;
      default: return K_OTHER;
    }
  };
  std::set<std::string> seen;
  std::function<void(const std::string&, Kind, int)> walk = [&](const std::string& code, Kind parent, int depth) {
    if (seen.count(code) || depth > 40) return;
    seen.insert(code);
    Concept* x = b.ptr(code);
    if (!x) {
      // Un hijo sin su ~C: se crea vacío para no perderlo.
      b.add(code);
      x = b.ptr(code);
    }
    x->kind = code == b.root ? K_ROOT : natural(code, parent);
    for (auto ch : std::vector<Child>(x->kids)) walk(ch.code, x->kind, depth + 1);
  };
  walk(b.root, K_COUNT, 0);
  b.c[b.root].kind = K_ROOT;
  for (auto& code : b.order)
    if (!seen.count(code)) b.c[code].kind = natural(code, K_COUNT);
  // El margen por defecto es el de la raíz.
  if (root_margin) {
    b.margin = b.c[b.root].margin;
    b.c[b.root].margin = -1;
  } else {
    b.margin = 0;
  }
  // Un % con rendimiento 0 lleva el porcentaje en su precio (-60 = -60 %): así lo aplica BIM30.
  for (auto& [k, x] : b.c)
    for (auto& ch : x.kids)
      if (ch.qty == 0) {
        const Concept* p = b.get(ch.code);
        if (p && p->kind == K_PCT && p->price != 0 && p->kids.empty()) ch.qty = p->price / 100;
      }
  for (auto& [k, x] : b.c)
    if (!x.kids.empty() && !is_group(x.kind)) x.price = 0;
  // El CI del ~K: ¿va dentro de los precios de las partidas? Se elige lo que cuadra con el archivo.
  b.touch();
  const Concept* r = b.get(b.root);
  double file = r ? r->price : 0;
  if (b.ci > 0 && file > 0) {
    b.ci_mode = false;
    b.touch();
    double without = b.total(b.root);
    b.ci_mode = true;
    b.touch();
    double with = b.total(b.root);
    b.ci_mode = std::fabs(with - file) < std::fabs(without - file);
  }
  for (auto& [k, x] : b.c)
    if (is_group(x.kind)) x.price = 0;
  b.touch();
  return true;
}

// ---- BC3: escribir (ANSI, con el margen, la naturaleza y el IFC en registros ~X)
inline std::string field(const std::string& s, bool text = false) {
  std::string o;
  for (char ch : s) {
    if (ch == '|' || ch == '\\') o += '/';
    else if (ch == '~') o += '-';
    else if (ch == '\r') continue;
    else if (ch == '\n') o += text ? "\r\n" : " ";
    else o += ch;
  }
  return o;
}
inline const char* kind_name(Kind k) {
  static const char* const n[K_COUNT] = {tx::KN_ROOT, tx::KN_CHAPTER, tx::KN_ITEM, tx::KN_MATERIAL, tx::KN_LABOR, tx::KN_EQUIP, tx::KN_SUB, tx::KN_PCT, tx::KN_OTHER};
  return n[k];
}
inline int bc3_type(Kind k) {
  switch (k) {
    case K_LABOR: return 1;
    case K_EQUIP: return 2;
    case K_MATERIAL: return 3;
    default: return 0;
  }
}
inline std::string to_bc3(const Budget& b) {
  std::string o;
  const Concept* r = b.get(b.root);
  std::string name = r ? r->name : "";
  o += "~V|" + field(b.owner) + "|FIEBDC-3/2020\\" + today_ddmmyyyy() + "|DMarlon Studio|" + field(name) + "\\|ANSI||2||||\r\n";
  o += "~K|\\2\\2\\3\\2\\2\\2\\2\\" + field(b.currency) + "\\|" + plain(b.ci) + "\\" + plain(b.gg) + "\\" + plain(b.bi) + "\\0\\" + plain(b.iva) + "\\|\r\n";
  o += "~X||MARGEN\\Margen comercial\\%\\NATURALEZA\\Naturaleza del recurso\\\\IFC\\Identificador BIM (IFC)\\\\|\r\n";
  std::string date = today_ddmmyyyy();
  for (auto& code : b.order) {
    const Concept* x = b.get(code);
    if (!x) continue;
    double price = is_group(x->kind) ? b.total(code) : b.unit(code);
    o += "~C|" + field(code) + "|" + field(x->unit) + "|" + field(x->name) + "|" + plain(price, 4) + "|" + date + "|" + std::to_string(bc3_type(x->kind)) + "|\r\n";
    if (!x->kids.empty()) {
      o += "~D|" + field(code) + "|";
      for (auto& k : x->kids) o += field(k.code) + "\\1\\" + plain(k.qty) + "\\";
      o += "|\r\n";
    }
    if (!trim(x->text).empty()) o += "~T|" + field(code) + "|" + field(x->text, true) + "|\r\n";
    // las imágenes en ~G; los demás archivos (los PDF), en ~F con el tipo 0 («otros»)
    std::string gs, fs;
    for (auto& g : x->pics) {
      std::string e = upper(ext_of(g));
      bool img = e == "PNG" || e == "JPG" || e == "JPEG" || e == "BMP" || e == "GIF";
      (img ? gs : fs) += field(g) + (img ? "\\" : ";");
    }
    if (!gs.empty()) o += "~G|" + field(code) + "|" + gs + "|\r\n";
    if (!fs.empty()) o += "~F|" + field(code) + "|0\\" + fs.substr(0, fs.size() - 1) + "\\\\|\r\n";
    std::string xs;
    double mg = code == b.root ? b.margin : x->margin;
    if (mg >= 0) xs += "MARGEN\\" + plain(mg, 4) + "\\";
    if (x->kind == K_SUB) xs += "NATURALEZA\\SUB\\";
    else if (x->kind == K_ITEM && x->kids.empty()) xs += "NATURALEZA\\PARTIDA\\";
    if (!x->bim.empty()) xs += "IFC\\" + field(x->bim) + "\\";
    if (!xs.empty()) o += "~X|" + field(code) + "|" + xs + "|\r\n";
  }
  for (auto& [k, me] : b.m) {
    if (me.lines.empty()) continue;
    double total = me.total;
    size_t sl = k.find('\\');
    if (const Concept* p = b.get(k.substr(0, sl)))
      for (auto& ch : p->kids)
        if (ch.code == k.substr(sl + 1)) total = ch.qty;
    o += "~M|" + field(k.substr(0, sl)) + "\\" + field(k.substr(sl + 1)) + "||" + plain(total) + "|";
    for (auto& l : me.lines) {
      std::string com = trim(l.formula).empty() ? l.comment : l.formula;
      int t = !trim(l.formula).empty() && l.type == 0 ? 3 : l.type;
      if (!l.bim.empty()) com += " #" + l.bim;
      o += (t ? std::to_string(t) : std::string()) + "\\" + field(com) + "\\";
      for (int q = 0; q < 4; q++) o += field(l.f[q]) + "\\";
    }
    o += "|\r\n";
  }
  return to_ansi(o);
}

// ---- exportar a CSV (separado por ;): capítulos y partidas con coste, margen y venta


// ---- copiar entre ventanas: lo copiado, como un BC3 pequeño con su raíz «CLIP##»
inline std::string clip_text(const Clip& clip) {
  Budget b;
  b.root = "CLIP##";
  Concept& r = b.add(b.root);
  r.kind = K_ROOT;
  r.name = "CLIP";
  for (auto& code : clip.order) b.add(code) = clip.c.at(code);
  b.c[b.root].kids = clip.top;
  for (auto& [k, me] : clip.m) {
    std::string key = k.rfind("\\", 0) == 0 ? Budget::mkey(b.root, k.substr(1)) : k;
    b.m[key] = me;
  }
  return std::string(CLIP_MARK) + to_bc3(b);
}
// Un BC3 sin raíz (una partida con su descompuesto, como la copian las bases
// de precios de la web con «Copiar BC3»): una raíz CLIP## con lo de arriba,
// lo que no es hijo de nada.
inline std::string bc3_with_root(const std::string& s) {
  std::vector<std::string> codes;
  std::set<std::string> kids;
  bool root = false;
  size_t i = s.find('~');
  while (i != std::string::npos) {
    size_t j = s.find('~', i + 1);
    auto f = split(s.substr(i + 1, j == std::string::npos ? std::string::npos : j - i - 1), '|');
    i = j;
    if (f.size() < 2) continue;
    std::string tp = upper(trim(f[0]));
    std::string code = trim(split(f[1], '\\')[0]);
    if (code.empty()) continue;
    if (tp == "C") {
      if (ends_with(code, "##")) root = true;
      codes.push_back(code);
    } else if (tp == "D" && f.size() > 2) {
      auto p = split(f[2], '\\');
      for (size_t k = 0; k < p.size(); k += 3)
        if (!trim(p[k]).empty()) kids.insert(trim(p[k]));
    }
  }
  if (root || codes.empty()) return s;
  auto bare = [](const std::string& c) { return c.substr(0, c.find_last_not_of('#') + 1); };
  std::set<std::string> bare_kids;
  for (auto& k : kids) bare_kids.insert(bare(k));
  std::string d;
  for (auto& c : codes)
    if (!bare_kids.count(bare(c))) d += c + "\\1\\1\\";
  if (d.empty()) return s;
  return s + "\r\n~C|CLIP##||CLIP|0||0|\r\n~D|CLIP##|" + d + "|\r\n";
}
inline bool clip_from_text(const std::string& text, Clip& out) {
  std::string bc3;
  if (text.rfind(CLIP_MARK, 0) == 0) bc3 = text.substr(std::strlen(CLIP_MARK));
  else if (text.find("~C|") != std::string::npos) bc3 = bc3_with_root(text);   // un BC3 copiado de otro sitio
  else return false;
  Budget b;
  std::string err;
  if (!parse_bc3(bc3, b, err) || !b.get(b.root)) return false;
  std::vector<int> all;
  for (size_t i = 0; i < b.get(b.root)->kids.size(); i++) all.push_back((int)i);
  out = copy(b, b.root, all);
  return !out.empty();
}
// ---- Excel (.xlsx): un ZIP con XML dentro. Sin bibliotecas: el inflado
// (deflate) y el ZIP de escritura van aquí, para que compile igual en todas partes.
struct Inflate {
  struct Huff {
    short count[16];
    short symbol[288];
  };
  const unsigned char* in;
  size_t len, pos = 0;
  long buf = 0;
  int cnt = 0;
  std::string out;
  Inflate(const unsigned char* p, size_t n) : in(p), len(n) {}
  int bits(int need) {
    long v = buf;
    while (cnt < need) {
      if (pos >= len) throw 1;
      v |= (long)in[pos++] << cnt;
      cnt += 8;
    }
    buf = v >> need;
    cnt -= need;
    return (int)(v & ((1L << need) - 1));
  }
  int decode(const Huff& h) {
    int code = 0, first = 0, index = 0;
    for (int l = 1; l <= 15; l++) {
      code |= bits(1);
      int count = h.count[l];
      if (code - count < first) return h.symbol[index + (code - first)];
      index += count;
      first += count;
      first <<= 1;
      code <<= 1;
    }
    throw 2;
  }
  static int build(Huff& h, const short* length, int n) {
    for (int l = 0; l <= 15; l++) h.count[l] = 0;
    for (int s = 0; s < n; s++) h.count[length[s]]++;
    if (h.count[0] == n) return 0;
    int left = 1;
    for (int l = 1; l <= 15; l++) {
      left <<= 1;
      left -= h.count[l];
      if (left < 0) return left;
    }
    short offs[16];
    offs[1] = 0;
    for (int l = 1; l < 15; l++) offs[l + 1] = (short)(offs[l] + h.count[l]);
    for (int s = 0; s < n; s++)
      if (length[s] != 0) h.symbol[offs[length[s]]++] = (short)s;
    return left;
  }
  void stored() {
    buf = 0;
    cnt = 0;
    if (pos + 4 > len) throw 3;
    size_t n = in[pos] | (in[pos + 1] << 8);
    pos += 4;
    if (pos + n > len) throw 3;
    out.append((const char*)in + pos, n);
    pos += n;
  }
  void codes(const Huff& lc, const Huff& dc) {
    static const short lbase[29] = {3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258};
    static const short lext[29] = {0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0};
    static const short dbase[30] = {1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577};
    static const short dext[30] = {0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13};
    for (;;) {
      int s = decode(lc);
      if (s < 256) out.push_back((char)s);
      else if (s == 256) return;
      else {
        s -= 257;
        if (s >= 29) throw 4;
        int n = lbase[s] + bits(lext[s]);
        int d = decode(dc);
        if (d >= 30) throw 4;
        size_t dist = (size_t)(dbase[d] + bits(dext[d]));
        if (dist > out.size()) throw 5;
        size_t from = out.size() - dist;
        for (int i = 0; i < n; i++) out.push_back(out[from + (size_t)i]);
      }
    }
  }
  void fixed() {
    static Huff lc, dc;
    static bool ready = false;
    if (!ready) {
      short l[288];
      for (int s = 0; s < 288; s++) l[s] = s < 144 ? 8 : s < 256 ? 9 : s < 280 ? 7 : 8;
      build(lc, l, 288);
      for (int s = 0; s < 30; s++) l[s] = 5;
      build(dc, l, 30);
      ready = true;
    }
    codes(lc, dc);
  }
  void dynamic() {
    static const short order[19] = {16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15};
    short lengths[320];
    int nlen = bits(5) + 257, ndist = bits(5) + 1, ncode = bits(4) + 4;
    if (nlen > 286 || ndist > 30) throw 6;
    int i = 0;
    for (; i < ncode; i++) lengths[order[i]] = (short)bits(3);
    for (; i < 19; i++) lengths[order[i]] = 0;
    Huff lc, dc;
    if (build(lc, lengths, 19) != 0) throw 7;
    i = 0;
    while (i < nlen + ndist) {
      int s = decode(lc);
      if (s < 16) lengths[i++] = (short)s;
      else {
        short l = 0;
        int rep;
        if (s == 16) {
          if (i == 0) throw 8;
          l = lengths[i - 1];
          rep = 3 + bits(2);
        } else if (s == 17) rep = 3 + bits(3);
        else rep = 11 + bits(7);
        if (i + rep > nlen + ndist) throw 9;
        while (rep--) lengths[i++] = l;
      }
    }
    if (lengths[256] == 0) throw 10;
    int e = build(lc, lengths, nlen);
    if (e < 0 || (e > 0 && nlen - lc.count[0] != 1)) throw 11;
    e = build(dc, lengths + nlen, ndist);
    if (e < 0 || (e > 0 && ndist - dc.count[0] != 1)) throw 12;
    codes(lc, dc);
  }
  bool run() {
    try {
      int last;
      do {
        last = bits(1);
        int type = bits(2);
        if (type == 0) stored();
        else if (type == 1) fixed();
        else if (type == 2) dynamic();
        else return false;
      } while (!last);
      return true;
    } catch (int) {
      return false;
    }
  }
};

inline uint32_t crc32(const std::string& s) {
  static uint32_t table[256];
  static bool ready = false;
  if (!ready) {
    for (uint32_t i = 0; i < 256; i++) {
      uint32_t c = i;
      for (int k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1;
      table[i] = c;
    }
    ready = true;
  }
  uint32_t c = 0xFFFFFFFFu;
  for (unsigned char ch : s) c = table[(c ^ ch) & 0xFF] ^ (c >> 8);
  return c ^ 0xFFFFFFFFu;
}
inline uint32_t le(const std::string& z, size_t at, int n) {
  uint32_t v = 0;
  for (int i = n - 1; i >= 0; i--) v = (v << 8) | (unsigned char)z[at + (size_t)i];
  return v;
}
// Los archivos de un ZIP (guardados o comprimidos con deflate).
inline bool unzip(const std::string& z, std::map<std::string, std::string>& files) {
  if (z.size() < 22) return false;
  size_t end = std::string::npos;
  for (size_t i = z.size() - 22;; i--) {
    if (le(z, i, 4) == 0x06054b50) { end = i; break; }
    if (i == 0 || z.size() - i > 70000) break;
  }
  if (end == std::string::npos) return false;
  size_t n = le(z, end + 10, 2), at = le(z, end + 16, 4);
  for (size_t k = 0; k < n; k++) {
    if (at + 46 > z.size() || le(z, at, 4) != 0x02014b50) return false;
    int method = (int)le(z, at + 10, 2);
    size_t csize = le(z, at + 20, 4), nlen = le(z, at + 28, 2), elen = le(z, at + 30, 2), clen = le(z, at + 32, 2), local = le(z, at + 42, 4);
    std::string name = z.substr(at + 46, nlen);
    at += 46 + nlen + elen + clen;
    if (local + 30 > z.size() || le(z, local, 4) != 0x04034b50) return false;
    size_t data = local + 30 + le(z, local + 26, 2) + le(z, local + 28, 2);
    if (data + csize > z.size()) return false;
    if (method == 0) files[name] = z.substr(data, csize);
    else if (method == 8) {
      Inflate f((const unsigned char*)z.data() + data, csize);
      if (!f.run()) return false;
      files[name] = std::move(f.out);
    }
  }
  return true;
}
// Un ZIP sin comprimir (Excel y LibreOffice lo abren igual).
inline std::string zip(const std::vector<std::pair<std::string, std::string>>& files) {
  std::string out, dir;
  auto put = [](std::string& s, uint32_t v, int n) {
    for (int i = 0; i < n; i++) s.push_back((char)((v >> (8 * i)) & 0xFF));
  };
  for (auto& [name, data] : files) {
    uint32_t crc = crc32(data), off = (uint32_t)out.size(), sz = (uint32_t)data.size();
    put(out, 0x04034b50, 4); put(out, 20, 2); put(out, 0x0800, 2); put(out, 0, 2);
    put(out, 0, 2); put(out, 0x21, 2); put(out, crc, 4); put(out, sz, 4); put(out, sz, 4);
    put(out, (uint32_t)name.size(), 2); put(out, 0, 2);
    out += name;
    out += data;
    put(dir, 0x02014b50, 4); put(dir, 20, 2); put(dir, 20, 2); put(dir, 0x0800, 2); put(dir, 0, 2);
    put(dir, 0, 2); put(dir, 0x21, 2); put(dir, crc, 4); put(dir, sz, 4); put(dir, sz, 4);
    put(dir, (uint32_t)name.size(), 2); put(dir, 0, 2); put(dir, 0, 2); put(dir, 0, 2); put(dir, 0, 2);
    put(dir, 0, 4); put(dir, off, 4);
    dir += name;
  }
  uint32_t at = (uint32_t)out.size();
  out += dir;
  put(out, 0x06054b50, 4); put(out, 0, 2); put(out, 0, 2);
  put(out, (uint32_t)files.size(), 2); put(out, (uint32_t)files.size(), 2);
  put(out, (uint32_t)dir.size(), 4); put(out, at, 4); put(out, 0, 2);
  return out;
}

// ---- XML: lo justo para leer una hoja de Excel
inline std::string xml_text(const std::string& s) {
  std::string o;
  o.reserve(s.size());
  for (size_t i = 0; i < s.size(); i++) {
    if (s[i] == '&') {
      size_t e = s.find(';', i);
      if (e != std::string::npos && e - i < 12) {
        std::string ent = s.substr(i + 1, e - i - 1);
        long cp = -1;
        if (ent == "amp") cp = '&';
        else if (ent == "lt") cp = '<';
        else if (ent == "gt") cp = '>';
        else if (ent == "quot") cp = '"';
        else if (ent == "apos") cp = '\'';
        else if (ent.size() > 1 && ent[0] == '#') cp = ent[1] == 'x' ? std::strtol(ent.c_str() + 2, nullptr, 16) : std::strtol(ent.c_str() + 1, nullptr, 10);
        if (cp >= 0) {
          char buf[8];
          int n = fl_utf8encode((unsigned)cp, buf);
          o.append(buf, (size_t)n);
          i = e;
          continue;
        }
      }
    }
    o.push_back(s[i]);
  }
  // Excel guarda los retornos de carro como _x000D_.
  for (size_t p; (p = o.find("_x000D_")) != std::string::npos;) o.erase(p, 7);
  return o;
}
inline std::string xml_esc(const std::string& s) {
  std::string o;
  for (char ch : s) {
    if (ch == '&') o += "&amp;";
    else if (ch == '<') o += "&lt;";
    else if (ch == '>') o += "&gt;";
    else if (ch == '"') o += "&quot;";
    else if ((unsigned char)ch < 32 && ch != '\n' && ch != '\t') continue;
    else o.push_back(ch);
  }
  return o;
}
inline std::string attr(const std::string& tag, const char* name) {
  std::string key = std::string(" ") + name + "=\"";
  size_t a = tag.find(key);
  if (a == std::string::npos) return "";
  a += key.size();
  size_t b = tag.find('"', a);
  return b == std::string::npos ? "" : tag.substr(a, b - a);
}
// El texto de los <t> de un trozo de XML (sin la fonética <rPh>).
inline std::string texts_of(const std::string& x) {
  std::string o;
  size_t i = 0;
  while ((i = x.find("<t", i)) != std::string::npos) {
    if (x.compare(i, 3, "<t>") != 0 && x.compare(i, 3, "<t ") != 0) { i += 2; continue; }
    size_t ph = x.rfind("<rPh", i), phe = x.rfind("</rPh>", i);
    size_t gt = x.find('>', i);
    if (gt == std::string::npos) break;
    size_t end = x.find("</t>", gt);
    if (end == std::string::npos) break;
    if (!(ph != std::string::npos && (phe == std::string::npos || phe < ph)) && x[gt - 1] != '/')
      o += xml_text(x.substr(gt + 1, end - gt - 1));
    i = end + 4;
  }
  return o;
}
inline int col_index(const std::string& ref) {
  int c = 0;
  for (char ch : ref) {
    if (ch >= 'A' && ch <= 'Z') c = c * 26 + (ch - 'A' + 1);
    else break;
  }
  return c - 1;
}
inline std::string col_name(int c) {
  std::string s;
  for (c++; c > 0; c = (c - 1) / 26) s.insert(s.begin(), (char)('A' + (c - 1) % 26));
  return s;
}
// Las filas de la primera hoja: cada celda con su texto (o su número tal cual).
inline bool read_sheet(const std::string& raw, std::vector<std::vector<std::string>>& rows, std::string& err) {
  std::map<std::string, std::string> f;
  if (!unzip(raw, f)) { err = tx::ERR_XLSX; return false; }
  std::vector<std::string> shared;
  const std::string& ss = f["xl/sharedStrings.xml"];
  for (size_t i = 0; (i = ss.find("<si", i)) != std::string::npos;) {
    size_t e = ss.find("</si>", i);
    if (e == std::string::npos) break;
    shared.push_back(texts_of(ss.substr(i, e - i)));
    i = e + 5;
  }
  // La primera hoja del libro (por su relación) o, si no, sheet1.xml.
  std::string sheet = "xl/worksheets/sheet1.xml";
  const std::string& wb = f["xl/workbook.xml"];
  size_t sh = wb.find("<sheet ");
  if (sh != std::string::npos) {
    std::string rid = attr(wb.substr(sh, wb.find('>', sh) - sh), "r:id");
    const std::string& rels = f["xl/_rels/workbook.xml.rels"];
    for (size_t i = 0; (i = rels.find("<Relationship ", i)) != std::string::npos; i++) {
      std::string tag = rels.substr(i, rels.find('>', i) - i);
      if (attr(tag, "Id") == rid) {
        std::string t = attr(tag, "Target");
        if (!t.empty() && t[0] == '/') sheet = t.substr(1);
        else if (!t.empty()) sheet = "xl/" + t;
      }
    }
  }
  auto it = f.find(sheet);
  if (it == f.end()) { err = tx::ERR_XLSX; return false; }
  const std::string& x = it->second;
  size_t i = 0;
  while ((i = x.find("<row", i)) != std::string::npos) {
    size_t gt = x.find('>', i);
    if (gt == std::string::npos) break;
    std::string rtag = x.substr(i, gt - i);
    int rn = std::atoi(attr(rtag, "r").c_str());
    if (rn <= 0) rn = (int)rows.size() + 1;
    if ((int)rows.size() < rn) rows.resize((size_t)rn);
    std::vector<std::string>& row = rows[(size_t)rn - 1];
    if (x[gt - 1] == '/') { i = gt; continue; }
    size_t end = x.find("</row>", gt);
    if (end == std::string::npos) break;
    size_t c = gt;
    while ((c = x.find("<c", c)) != std::string::npos && c < end) {
      if (x[c + 2] != ' ' && x[c + 2] != '>') { c += 2; continue; }
      size_t cg = x.find('>', c);
      std::string tag = x.substr(c, cg - c);
      int col = col_index(attr(tag, "r"));
      if (col < 0) col = (int)row.size();
      std::string v;
      size_t ce = cg;
      if (x[cg - 1] != '/') {
        ce = x.find("</c>", cg);
        if (ce == std::string::npos) break;
        std::string body = x.substr(cg + 1, ce - cg - 1);
        std::string t = attr(tag, "t");
        if (t == "inlineStr") v = texts_of(body);
        else {
          size_t a = body.find("<v>"), b = body.find("</v>");
          if (a != std::string::npos && b != std::string::npos) v = xml_text(body.substr(a + 3, b - a - 3));
          if (t == "s") {
            size_t k = (size_t)std::atol(v.c_str());
            v = k < shared.size() ? shared[k] : "";
          }
        }
      }
      if ((int)row.size() <= col) row.resize((size_t)col + 1);
      row[(size_t)col] = v;
      c = ce + 1;
    }
    i = end;
  }
  return true;
}

// ---- BIM30 («Presupuesto» completo exportado a Excel): una fila por
// concepto con su naturaleza, debajo su texto, sus hijos y sus mediciones, y
// una fila «Total CÓDIGO» que lo cierra. La misma forma que escribe to_xlsx.
inline Kind kind_from_nat(const std::string& nat, const std::string& code) {
  std::string n = fold(trim(nat));
  if (code.find('%') != std::string::npos) return K_PCT;
  if (n.rfind("capitulo", 0) == 0 || n.rfind("chapter", 0) == 0) return K_CHAPTER;
  if (n.rfind("partida", 0) == 0 || n == "item" || n == "unit" || n == "work item") return K_ITEM;
  if (n.rfind("material", 0) == 0) return K_MATERIAL;
  if (n.rfind("mano de obra", 0) == 0 || n.rfind("labo", 0) == 0) return K_LABOR;
  if (n.rfind("maquinaria", 0) == 0 || n.rfind("equipo", 0) == 0 || n.rfind("machine", 0) == 0 || n.rfind("equipment", 0) == 0) return K_EQUIP;
  if (n.rfind("subcontrat", 0) == 0) return K_SUB;
  return K_OTHER;
}
enum XCol { X_CODE, X_NAT, X_UNIT, X_NAME, X_COMMENT, X_N, X_L, X_W, X_H, X_PARTIAL, X_QTY, X_PRICE, X_AMOUNT, X_MARGIN, X_BIM, X_COUNT };
inline int xcol_of(const std::string& title) {
  std::string t = fold(trim(title));
  static const std::vector<std::pair<const char*, int>> names = {
      {"codigo", X_CODE}, {"code", X_CODE}, {"nat", X_NAT}, {"naturaleza", X_NAT}, {"nature", X_NAT},
      {"ud", X_UNIT}, {"unidad", X_UNIT}, {"unit", X_UNIT}, {"resumen", X_NAME}, {"summary", X_NAME},
      {"comentario", X_COMMENT}, {"comment", X_COMMENT}, {"n", X_N}, {"uds", X_N}, {"longitud", X_L},
      {"length", X_L}, {"anchura", X_W}, {"width", X_W}, {"altura", X_H}, {"height", X_H},
      {"cantidad", X_PARTIAL}, {"quantity", X_PARTIAL}, {"canpres", X_QTY}, {"budgetqty", X_QTY},
      {"pres", X_PRICE}, {"price", X_PRICE}, {"imppres", X_AMOUNT}, {"amount", X_AMOUNT},
      {"margen", X_MARGIN}, {"margin", X_MARGIN}, {"bim", X_BIM}, {"ifc", X_BIM}};
  for (auto& [n, c] : names)
    if (t == n) return c;
  return -1;
}
inline bool parse_xlsx(const std::string& raw, Budget& b, std::string& err) {
  std::vector<std::vector<std::string>> rows;
  if (!read_sheet(raw, rows, err)) return false;
  int col[X_COUNT];
  for (int& c : col) c = -1;
  size_t head = rows.size();
  for (size_t r = 0; r < rows.size() && r < 40 && head == rows.size(); r++) {
    int found[X_COUNT];
    for (int& c : found) c = -1;
    for (size_t c = 0; c < rows[r].size(); c++) {
      int k = xcol_of(rows[r][c]);
      if (k >= 0 && found[k] < 0) found[k] = (int)c;
    }
    if (found[X_CODE] >= 0 && found[X_NAT] >= 0 && found[X_QTY] >= 0 && found[X_PRICE] >= 0) {
      head = r;
      std::copy(found, found + X_COUNT, col);
    }
  }
  if (head == rows.size()) { err = tx::ERR_XLSX_LAYOUT; return false; }
  auto cell = [&](const std::vector<std::string>& row, int k) -> std::string {
    return col[k] >= 0 && (size_t)col[k] < row.size() ? row[(size_t)col[k]] : std::string();
  };
  auto number = [](const std::string& s) {
    double v = 0;
    num(s, v);
    return v;
  };
  // Las filas «Total CÓDIGO» de cada código: un concepto se abre (tiene hijos
  // o mediciones debajo) si su «Total» llega antes que el de su padre.
  std::map<std::string, std::vector<size_t>> totals;
  for (size_t r = head + 1; r < rows.size(); r++) {
    std::string t = trim(cell(rows[r], X_PARTIAL));
    if (t.rfind("Total ", 0) == 0) totals[trim(t.substr(6))].push_back(r);
  }
  auto next_total = [&](const std::string& code, size_t r) -> size_t {
    auto it = totals.find(code);
    if (it == totals.end()) return rows.size();
    auto p = std::upper_bound(it->second.begin(), it->second.end(), r);
    return p == it->second.end() ? rows.size() : *p;
  };
  b = Budget();
  b.margin = 0;   // un presupuesto de otro programa: sin margen, salvo el que traiga
  b.program = "Excel";
  b.charset = "UTF-8";
  std::string title;
  for (size_t r = 0; r < head && title.empty(); r++)
    for (auto& v : rows[r])
      if (!trim(v).empty()) { title = trim(v); break; }
  // La pila de lo que está abierto: código (sin #), código en el modelo, si
  // se está definiendo (la primera vez que sale) y la fila de su padre.
  struct Open {
    std::string bare, code;
    bool define;
  };
  std::vector<Open> stack;
  std::map<std::string, std::string> codes;   // código de la hoja → código del modelo
  std::set<std::string> expanded;
  std::string last;                           // el último concepto (para su texto)
  bool last_text = false;
  std::string root_bare;
  b.root = "";
  auto parent_code = [&]() { return stack.empty() ? std::string("\x01root") : stack.back().code; };
  auto defining = [&]() { return stack.empty() || stack.back().define; };
  std::vector<std::pair<std::string, Child>> top;   // los hijos de la raíz, hasta saber su código
  for (size_t r = head + 1; r < rows.size(); r++) {
    const auto& row = rows[r];
    std::string code = trim(cell(row, X_CODE)), nat = trim(cell(row, X_NAT));
    std::string partial = trim(cell(row, X_PARTIAL));
    if (!code.empty() && !nat.empty()) {
      Kind k = kind_from_nat(nat, code);
      std::string mc = code;
      if (k == K_CHAPTER && mc.back() != '#') mc += "#";
      codes[code] = mc;
      bool fresh = !b.get(mc);
      Concept& x = b.add(mc);
      if (fresh) {
        x.kind = k;
        x.unit = trim(cell(row, X_UNIT));
        x.name = trim(cell(row, X_NAME));
        x.bim = trim(cell(row, X_BIM));
        double price = number(cell(row, X_PRICE));
        x.price = is_group(k) ? 0 : price;
        std::string mg = trim(cell(row, X_MARGIN));
        if (!mg.empty() && k == K_ITEM) x.margin = number(mg);
      }
      double qty = number(cell(row, X_QTY));
      // Un porcentaje: la cantidad de la hoja es la base / 100 y el precio, el %.
      if (k == K_PCT) qty = number(cell(row, X_PRICE)) / 100;
      if (defining()) {
        Child ch{mc, qty};
        if (stack.empty()) top.push_back({mc, ch});
        else b.ptr(stack.back().code)->kids.push_back(ch);
      }
      last = fresh ? mc : "";
      last_text = false;
      size_t mine = next_total(code, r), parent_end = stack.empty() ? rows.size() : next_total(stack.back().bare, r);
      if (mine < parent_end) {
        bool def = defining() && !expanded.count(mc);
        expanded.insert(mc);
        stack.push_back({code, mc, def});
      }
      continue;
    }
    if (partial.rfind("Total ", 0) == 0) {
      std::string what = trim(partial.substr(6));
      bool found = false;
      for (auto& o : stack) found = found || o.bare == what;
      if (found) {
        while (!stack.empty()) {
          bool done = stack.back().bare == what;
          stack.pop_back();
          if (done) break;
        }
      } else if (stack.empty()) root_bare = what;
      last = "";
      continue;
    }
    std::string name = cell(row, X_NAME), comment = cell(row, X_COMMENT);
    std::string f[4] = {trim(cell(row, X_N)), trim(cell(row, X_L)), trim(cell(row, X_W)), trim(cell(row, X_H))};
    bool dims = false;
    for (auto& v : f) {
      if (number(v) == 0) v.clear();   // BIM30 escribe 0 en lo que va vacío
      dims = dims || !v.empty();
    }
    if (!trim(name).empty() && code.empty() && comment.empty() && !dims) {
      // El texto del último concepto (la primera vez que sale).
      if (!last.empty()) {
        Concept* x = b.ptr(last);
        if (x) x->text += (last_text ? "\n" : "") + name;
        last_text = true;
      }
      continue;
    }
    if ((dims || !trim(comment).empty()) && !stack.empty()) {
      // Una línea de medición del concepto abierto, dentro de su padre.
      std::string child = stack.back().code;
      std::string parent = stack.size() >= 2 ? stack[stack.size() - 2].code : std::string("\x01root");
      MLine l;
      l.comment = trim(comment);
      for (int k = 0; k < 4; k++) l.f[k] = f[k];
      std::string bim = trim(cell(row, X_BIM));
      if (!bim.empty()) l.bim = bim;
      b.m[Budget::mkey(parent, child)].lines.push_back(l);
    }
  }
  if (b.c.empty()) { err = tx::ERR_XLSX_LAYOUT; return false; }
  std::string rc = (root_bare.empty() ? std::string("OBRA") : root_bare) + "##";
  Concept& root = b.add(rc);
  root.kind = K_ROOT;
  root.name = title.empty() ? rc : title;
  root.unit = "";
  b.root = rc;
  for (auto& t : top) root.kids.push_back(t.second);
  // Las mediciones de los hijos de la raíz llevaban un padre provisional.
  std::map<std::string, Measure> fixed;
  for (auto& [k, me] : b.m) {
    std::string key = k.rfind("\x01root\\", 0) == 0 ? Budget::mkey(rc, k.substr(6)) : k;
    fixed[key] = me;
  }
  b.m = std::move(fixed);
  for (auto& [k, me] : b.m) compute(me);
  // La raíz va primero, como en un BC3.
  b.order.erase(std::remove(b.order.begin(), b.order.end(), rc), b.order.end());
  b.order.insert(b.order.begin(), rc);
  (void)parent_code;
  b.touch();
  return true;
}

// La naturaleza como la escribe BIM30 en la columna «Nat».
inline const char* kind_nat(Kind k) {
  switch (k) {
    case K_CHAPTER: return tx::XN_CHAPTER;
    case K_ITEM: return tx::XN_ITEM;
    case K_MATERIAL: return tx::XN_MATERIAL;
    case K_LABOR: return tx::XN_LABOR;
    case K_EQUIP: return tx::XN_EQUIP;
    case K_SUB: return tx::XN_SUB;
    default: return tx::XN_OTHER;
  }
}
// ---- Exportar a Excel con la misma forma (se vuelve a abrir aquí, en BIM30 o en Excel).
inline std::string to_xlsx(const Budget& b) {
  std::string sheet, rowsx;
  int rn = 0;
  auto bare = [](std::string c) {
    while (!c.empty() && c.back() == '#') c.pop_back();
    return c;
  };
  // s: 0 normal, 1 negrita, 2 número, 3 número en negrita, 4 cabecera, 5 título
  auto row = [&](const std::vector<std::pair<int, std::string>>& texts, const std::vector<std::pair<int, double>>& nums, int ts, int ns) {
    rn++;
    std::string r = "<row r=\"" + std::to_string(rn) + "\">";
    std::map<int, std::string> cells;
    for (auto& [c, t] : texts)
      if (!t.empty())
        cells[c] = "<c r=\"" + col_name(c) + std::to_string(rn) + "\" t=\"inlineStr\" s=\"" + std::to_string(ts) + "\"><is><t xml:space=\"preserve\">" + xml_esc(t) + "</t></is></c>";
    for (auto& [c, v] : nums)
      cells[c] = "<c r=\"" + col_name(c) + std::to_string(rn) + "\" s=\"" + std::to_string(ns) + "\"><v>" + plain(v, 6) + "</v></c>";
    for (auto& [c, x] : cells) r += x;
    rowsx += r + "</row>";
  };
  const Concept* root = b.get(b.root);
  row({{0, root ? root->name : b.root}}, {}, 5, 5);
  row({{0, tx::XL_BUDGET}}, {}, 1, 1);
  const char* heads[] = {tx::XH_CODE, tx::XH_NAT, tx::XH_UNIT, tx::XH_NAME, tx::XH_COMMENT, tx::XH_N, tx::XH_L, tx::XH_W, tx::XH_H, tx::XH_PARTIAL, tx::XH_QTY, tx::XH_PRICE, tx::XH_AMOUNT, tx::XH_MARGIN, tx::XH_SPRICE, tx::XH_SALE, tx::XH_BIM};
  std::vector<std::pair<int, std::string>> hs;
  for (int c = 0; c < 17; c++) hs.push_back({c, heads[c]});
  row(hs, {}, 4, 4);
  std::function<void(const std::string&, const Line&, int)> walk = [&](const std::string& parent, const Line& l, int depth) {
    const Concept* x = b.get(l.code);
    if (!x || depth > 40) return;
    bool group = is_group(b.kind(parent));
    bool pct = l.kind == K_PCT;
    double k = pct ? (l.qty != 0 ? l.amount / l.qty / 100 : l.price / 100) : l.qty;
    double p = pct ? l.qty * 100 : l.price;
    std::vector<std::pair<int, double>> nums = {{10, k}, {11, p}, {12, l.amount}};
    if (group && !is_group(l.kind)) {
      nums.push_back({13, l.margin});
      nums.push_back({14, l.sprice});
      nums.push_back({15, l.sale});
    }
    std::string ifc = x->bim;
    row({{0, bare(l.code)}, {1, kind_nat(l.kind)}, {2, x->unit}, {3, x->name}, {16, ifc}}, nums, is_group(l.kind) ? 1 : 0, is_group(l.kind) ? 3 : 2);
    if (!x->text.empty()) row({{3, x->text}}, {}, 0, 0);
    auto ls = b.lines(l.code);
    for (auto& c : ls) walk(l.code, c, depth + 1);
    const Measure* me = b.measure(parent, l.code);
    if (me) {
      for (auto& ml : me->lines) {
        std::vector<std::pair<int, double>> mn;
        for (int q = 0; q < 4; q++) {
          double v;
          if (num(ml.f[q], v)) mn.push_back({5 + q, v});
        }
        if (ml.has) mn.push_back({9, ml.partial});
        row({{4, ml.comment}, {16, ml.bim}}, mn, 0, 2);
      }
    }
    if (!ls.empty() || me) {
      double price = b.unit(l.code);
      row({{9, std::string("Total ") + bare(l.code)}}, {{10, l.qty}, {11, price}, {12, l.amount}}, 1, 3);
      rn++;   // una fila en blanco, como BIM30
    }
  };
  for (auto& l : b.lines(b.root)) walk(b.root, l, 0);
  double t = b.total(b.root);
  row({{9, std::string("Total ") + bare(b.root)}}, {{10, 1}, {11, t}, {12, t}}, 1, 3);
  std::string cols = "<cols><col min=\"1\" max=\"1\" width=\"18\" customWidth=\"1\"/><col min=\"2\" max=\"2\" width=\"13\" customWidth=\"1\"/>"
                     "<col min=\"3\" max=\"3\" width=\"6\" customWidth=\"1\"/><col min=\"4\" max=\"4\" width=\"50\" customWidth=\"1\"/>"
                     "<col min=\"5\" max=\"5\" width=\"28\" customWidth=\"1\"/><col min=\"6\" max=\"16\" width=\"12\" customWidth=\"1\"/>"
                     "<col min=\"17\" max=\"17\" width=\"16\" customWidth=\"1\"/></cols>";
  sheet = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
          "<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
          "<sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"3\" topLeftCell=\"A4\" activePane=\"bottomLeft\" state=\"frozen\"/></sheetView></sheetViews>" +
          cols + "<sheetData>" + rowsx + "</sheetData></worksheet>";
  std::string styles =
      "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
      "<styleSheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
      "<numFmts count=\"1\"><numFmt numFmtId=\"164\" formatCode=\"#,##0.00##\"/></numFmts>"
      "<fonts count=\"3\"><font><sz val=\"10\"/><name val=\"Calibri\"/></font><font><b/><sz val=\"10\"/><name val=\"Calibri\"/></font>"
      "<font><b/><sz val=\"14\"/><name val=\"Calibri\"/></font></fonts>"
      "<fills count=\"3\"><fill><patternFill patternType=\"none\"/></fill><fill><patternFill patternType=\"gray125\"/></fill>"
      "<fill><patternFill patternType=\"solid\"><fgColor rgb=\"FFE5E7EB\"/></patternFill></fill></fills>"
      "<borders count=\"1\"><border/></borders><cellStyleXfs count=\"1\"><xf/></cellStyleXfs>"
      "<cellXfs count=\"6\"><xf/><xf fontId=\"1\" applyFont=\"1\"/><xf numFmtId=\"164\" applyNumberFormat=\"1\"/>"
      "<xf numFmtId=\"164\" fontId=\"1\" applyNumberFormat=\"1\" applyFont=\"1\"/><xf fontId=\"1\" fillId=\"2\" applyFont=\"1\" applyFill=\"1\"/>"
      "<xf fontId=\"2\" applyFont=\"1\"/></cellXfs></styleSheet>";
  std::string name = xml_esc(tx::XL_SHEET);
  return zip({
      {"[Content_Types].xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">"
       "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/>"
       "<Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>"
       "<Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>"
       "<Override PartName=\"/xl/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/></Types>"},
      {"_rels/.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
       "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/></Relationships>"},
      {"xl/workbook.xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" "
       "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"><sheets><sheet name=\"" + name + "\" sheetId=\"1\" r:id=\"rId1\"/></sheets></workbook>"},
      {"xl/_rels/workbook.xml.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
       "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet1.xml\"/>"
       "<Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/></Relationships>"},
      {"xl/styles.xml", styles},
      {"xl/worksheets/sheet1.xml", sheet},
  });
}
inline bool is_zip(const std::string& raw) { return raw.size() > 4 && raw.compare(0, 4, "PK\x03\x04") == 0; }
// ---- Excel «Plantilla 2000»: una tabla PARTIDA | NAT | UNIDAD | DESCRIPCION DE PARTIDA |
// MEDICION | PRECIO | IMPORTE. Los capítulos acaban en «#» (01#, 01.01#); la partida va sin
// NAT y su PRECIO es la suma de los descompuestos que la siguen (MO, MAT, EQUIPO, %…).
// En el %, MEDICION es la base / 100 y PRECIO el porcentaje.
enum PCol { P_CODE, P_NAT, P_UNIT, P_NAME, P_QTY, P_PRICE, P_AMOUNT, P_COUNT };
inline const char* const* p2000_heads() {
  static const char* const h[P_COUNT] = {"PARTIDA", "NAT", "UNIDAD", "DESCRIPCION DE PARTIDA", "MEDICION", "PRECIO", "IMPORTE"};
  return h;
}
// La columna NIVEL (fuera de la tabla): la profundidad de cada capítulo, si se exportó aquí.
inline int& level_col() {
  static int c = -1;
  return c;
}
// Dónde está la cabecera (y cada columna); false si no es una Plantilla 2000.
inline bool p2000_head(const std::vector<std::vector<std::string>>& rows, size_t& head, int col[P_COUNT]) {
  for (size_t r = 0; r < rows.size() && r < 20; r++) {
    int found[P_COUNT];
    for (int& c : found) c = -1;
    for (size_t c = 0; c < rows[r].size(); c++) {
      std::string t = fold(trim(rows[r][c]));
      for (int k = 0; k < P_COUNT; k++)
        if (found[k] < 0 && (t == fold(p2000_heads()[k]) || (k == P_NAME && (t == "descripcion" || t == "descripción")))) found[k] = (int)c;
    }
    if (found[P_CODE] >= 0 && found[P_NAT] >= 0 && found[P_QTY] >= 0 && found[P_PRICE] >= 0) {
      head = r;
      std::copy(found, found + P_COUNT, col);
      level_col() = -1;
      for (size_t c = 0; c < rows[r].size(); c++)
        if (fold(trim(rows[r][c])) == "nivel") level_col() = (int)c;
      return true;
    }
  }
  return false;
}
inline Kind p2000_kind(const std::string& nat, const std::string& code) {
  std::string n = fold(trim(nat));
  if (n == "%" || code.find('%') != std::string::npos) return K_PCT;
  if (n == "mo" || n == "m.o." || n == "m.o" || n.rfind("mano", 0) == 0) return K_LABOR;
  if (n == "mat" || n.rfind("material", 0) == 0) return K_MATERIAL;
  if (n == "eq" || n == "equ" || n.rfind("equipo", 0) == 0 || n.rfind("maq", 0) == 0) return K_EQUIP;
  if (n.rfind("sub", 0) == 0) return K_SUB;
  if (n.rfind("partida", 0) == 0) return K_ITEM;
  Kind k = kind_from_nat(nat, code);
  return k == K_CHAPTER ? K_OTHER : k;
}
inline const char* p2000_nat(Kind k) {
  switch (k) {
    case K_LABOR: return "MO";
    case K_MATERIAL: return "MAT";
    case K_EQUIP: return "EQUIPO";
    case K_SUB: return "SUB";
    case K_PCT: return "%";
    case K_ITEM: return "PARTIDA";
    default: return "OTROS";
  }
}
inline bool parse_p2000(const std::vector<std::vector<std::string>>& rows, size_t head, const int col[P_COUNT], const std::string& title,
                        Budget& b, std::string& err) {
  auto cell = [&](const std::vector<std::string>& row, int k) -> std::string {
    return col[k] >= 0 && (size_t)col[k] < row.size() ? trim(row[(size_t)col[k]]) : std::string();
  };
  auto number = [](const std::string& s) {
    double v = 0;
    num(s, v);
    return v;
  };
  b = Budget();
  b.margin = 0;
  b.source = "Plantilla 2000";
  // La raíz: el nombre del archivo.
  std::string rc;
  for (char ch : fold(title))
    if (std::isalnum((unsigned char)ch) || ch == '.' || ch == '_' || ch == '-') rc += (char)std::toupper((unsigned char)ch);
  if (rc.empty()) rc = "OBRA";
  if (rc.size() > 20) rc.resize(20);
  rc += "##";
  Concept& root = b.add(rc);
  root.kind = K_ROOT;
  root.name = title.empty() ? rc : title;
  b.root = rc;
  std::vector<std::string> stack;   // los capítulos abiertos
  std::string item;                 // la partida abierta
  bool skip = false;                // la partida ya estaba: sus descompuestos ya están
  bool last_chapter = false;        // la fila de antes era un capítulo (aún vacío)
  for (size_t r = head + 1; r < rows.size(); r++) {
    const auto& row = rows[r];
    std::string code = cell(row, P_CODE), nat = cell(row, P_NAT), name = cell(row, P_NAME), unit = cell(row, P_UNIT);
    if (code.empty()) {
      if (!name.empty() && !item.empty() && !skip) {   // una línea de texto de la partida
        Concept* x = b.ptr(item);
        if (x) x->text += (x->text.empty() ? "" : "\n") + name;
      }
      continue;
    }
    double med = number(cell(row, P_QTY)), price = number(cell(row, P_PRICE));
    if (code.back() != '#') last_chapter = false;
    if (code.back() == '#') {
      std::string bare = Budget::bare(code);
      // Dentro del capítulo cuyo código lo empieza (01# › 01.01#); si no, un capítulo
      // que sigue a otro aún vacío va dentro de él (09.03# › IBF#).
      bool dotted = false;
      for (auto& s : stack) dotted = dotted || starts_with(bare, Budget::bare(s) + ".");
      double lv = 0;
      if (level_col() >= 0 && (size_t)level_col() < row.size() && num(row[(size_t)level_col()], lv) && lv >= 1) {
        if (stack.size() > (size_t)lv - 1) stack.resize((size_t)lv - 1);
      } else if (dotted) {
        while (!stack.empty() && !starts_with(bare, Budget::bare(stack.back()) + ".")) stack.pop_back();
      } else if (!(last_chapter && !stack.empty())) {
        stack.clear();
      }
      std::string parent = stack.empty() ? rc : stack.back();
      bool known = b.get(code) != nullptr;
      Concept& x = b.add(code);
      x.kind = K_CHAPTER;
      if (!known || x.name.empty()) x.name = name;
      b.c[parent].kids.push_back({code, cell(row, P_QTY).empty() ? 1.0 : med});
      stack.push_back(code);
      item.clear();
      last_chapter = true;
      continue;
    }
    bool is_item = nat.empty() || (fold(nat).rfind("partida", 0) == 0 && item.empty());
    if (is_item) {
      std::string parent = stack.empty() ? rc : stack.back();
      skip = b.get(code) != nullptr;
      Concept& x = b.add(code);
      if (!skip) {
        x.kind = K_ITEM;
        x.unit = unit;
        x.name = name;
        x.price = price;
      }
      b.c[parent].kids.push_back({code, med});
      item = code;
      // Las filas con NAT que siguen son su descompuesto solo si sus importes suman
      // su precio; si no, son recursos del capítulo (una base de precios con una
      // partida sin descomponer y, detrás, materiales sueltos).
      double sum = 0;
      int n = 0;
      for (size_t s = r + 1; s < rows.size(); s++) {
        std::string c2 = cell(rows[s], P_CODE), n2 = cell(rows[s], P_NAT);
        if (c2.empty()) continue;
        if (c2.back() == '#' || n2.empty()) break;
        std::string a = cell(rows[s], P_AMOUNT);
        sum += a.empty() ? number(cell(rows[s], P_QTY)) * number(cell(rows[s], P_PRICE)) : number(a);
        n++;
      }
      if (n && std::fabs(sum - price) > 0.005) item.clear();
      continue;
    }
    Kind k = p2000_kind(nat, code);
    double q = k == K_PCT ? price / 100 : med;
    if (!b.get(code)) {
      Concept& x = b.add(code);
      x.kind = k;
      x.unit = unit;
      x.name = name;
      x.price = k == K_PCT ? 0 : price;
    }
    if (!item.empty()) {
      if (!skip) b.c[item].kids.push_back({code, q});
    } else {
      b.c[stack.empty() ? rc : stack.back()].kids.push_back({code, q});
    }
  }
  if (b.c.size() <= 1) { err = tx::ERR_XLSX_LAYOUT; return false; }
  b.touch();
  return true;
}
// ---- Exportar en Plantilla 2000 (una tabla de Excel con sus fórmulas).
inline std::string to_p2000(const Budget& b) {
  std::string rowsx;
  int rn = 0;
  auto ref = [](int c, int r) { return col_name(c) + std::to_string(r); };
  // s: 0 normal, 1 cabecera, 2 número, 3 capítulo, 4 número de partida (negrita)
  auto text = [&](int c, const std::string& t, int s) {
    return t.empty() ? std::string() : "<c r=\"" + ref(c, rn) + "\" t=\"inlineStr\" s=\"" + std::to_string(s) + "\"><is><t xml:space=\"preserve\">" + xml_esc(t) + "</t></is></c>";
  };
  auto numc = [&](int c, double v, int s, const std::string& f = "") {
    return "<c r=\"" + ref(c, rn) + "\" s=\"" + std::to_string(s) + "\">" + (f.empty() ? "" : "<f>" + f + "</f>") + "<v>" + plain(v, 10) + "</v></c>";
  };
  rn = 1;
  {
    std::string r = "<row r=\"1\">";
    for (int c = 0; c < P_COUNT; c++) r += text(c, p2000_heads()[c], 1);
    r += text(P_COUNT, "NIVEL", 1);
    rowsx += r + "</row>";
  }
  std::function<void(const std::string&, int)> walk = [&](const std::string& code, int depth) {
    if (depth > 40) return;
    for (auto& l : b.lines(code)) {
      const Concept* x = b.get(l.code);
      if (!x) continue;
      if (is_group(l.kind)) {
        rn++;
        // La medición del capítulo solo si no es 1 (las bases de precios traen 0).
        rowsx += "<row r=\"" + std::to_string(rn) + "\">" + text(P_CODE, l.code, 3) + text(P_NAME, x->name, 3) +
                 (std::fabs(l.qty - 1) > 1e-9 ? numc(P_QTY, l.qty, 2) : std::string()) + numc(P_COUNT, depth + 1, 0) + "</row>";
        walk(l.code, depth + 1);
        continue;
      }
      if (l.kind != K_ITEM && is_group(b.kind(code))) {
        // Un recurso o un % directamente en el capítulo (así vienen las bases de
        // precios): con su NAT, como una línea de descompuesto del capítulo.
        rn++;
        bool pct = l.kind == K_PCT;
        double e = pct ? l.price / 100 : l.qty, f = pct ? l.qty * 100 : l.price;
        rowsx += "<row r=\"" + std::to_string(rn) + "\">" + text(P_CODE, l.code, 0) + text(P_NAT, p2000_nat(l.kind), 0) + text(P_UNIT, x->unit, 0) +
                 text(P_NAME, x->name, 0) + numc(P_QTY, e, 2) + numc(P_PRICE, f, 2) + numc(P_AMOUNT, l.amount, 2, ref(P_QTY, rn) + "*" + ref(P_PRICE, rn)) + "</row>";
        continue;
      }
      // La partida y, debajo, sus descompuestos.
      auto ls = b.lines(l.code);
      int me = ++rn;
      std::string price_f = ls.empty() ? "" : "SUM(" + ref(P_AMOUNT, me + 1) + ":" + ref(P_AMOUNT, me + (int)ls.size()) + ")";
      std::string row = "<row r=\"" + std::to_string(me) + "\">" + text(P_CODE, l.code, 4) + text(P_UNIT, x->unit, 4) + text(P_NAME, x->name, 4) +
                        numc(P_QTY, l.qty, 5) + numc(P_PRICE, l.price, 5, price_f) + numc(P_AMOUNT, l.amount, 5, ref(P_QTY, me) + "*" + ref(P_PRICE, me)) + "</row>";
      rowsx += row;
      for (auto& d : ls) {
        const Concept* y = b.get(d.code);
        rn++;
        bool pct = d.kind == K_PCT;
        double e = pct ? (d.qty != 0 ? d.amount / d.qty / 100 : 0) : d.qty;
        double f = pct ? d.qty * 100 : d.price;
        std::string dc = is_group(d.kind) ? Budget::bare(d.code) : d.code;
        Kind dk = is_group(d.kind) ? K_ITEM : d.kind;
        rowsx += "<row r=\"" + std::to_string(rn) + "\">" + text(P_CODE, dc, 0) + text(P_NAT, p2000_nat(dk), 0) + text(P_UNIT, y ? y->unit : "", 0) +
                 text(P_NAME, y ? y->name : "", 0) + numc(P_QTY, e, 2) + numc(P_PRICE, f, 2) + numc(P_AMOUNT, d.amount, 2, ref(P_QTY, rn) + "*" + ref(P_PRICE, rn)) + "</row>";
      }
    }
  };
  walk(b.root, 0);
  std::string last = ref(P_AMOUNT, std::max(2, rn));
  std::string sheet =
      "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
      "<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">"
      "<sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"1\" topLeftCell=\"A2\" activePane=\"bottomLeft\" state=\"frozen\"/></sheetView></sheetViews>"
      "<cols><col min=\"1\" max=\"1\" width=\"16\" customWidth=\"1\"/><col min=\"2\" max=\"2\" width=\"9\" customWidth=\"1\"/><col min=\"3\" max=\"3\" width=\"9\" customWidth=\"1\"/>"
      "<col min=\"4\" max=\"4\" width=\"60\" customWidth=\"1\"/><col min=\"5\" max=\"7\" width=\"14\" customWidth=\"1\"/></cols>"
      "<sheetData>" + rowsx + "</sheetData><tableParts count=\"1\"><tablePart r:id=\"rId1\"/></tableParts></worksheet>";
  std::string cols;
  for (int c = 0; c < P_COUNT; c++) cols += "<tableColumn id=\"" + std::to_string(c + 1) + "\" name=\"" + p2000_heads()[c] + "\"/>";
  std::string table = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
                      "<table xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" id=\"1\" name=\"Table1\" displayName=\"Table1\" ref=\"A1:" + last +
                      "\" totalsRowShown=\"0\"><autoFilter ref=\"A1:" + last + "\"/><tableColumns count=\"7\">" + cols +
                      "</tableColumns><tableStyleInfo name=\"TableStyleLight9\" showFirstColumn=\"0\" showLastColumn=\"0\" showRowStripes=\"1\" showColumnStripes=\"0\"/></table>";
  std::string styles =
      "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
      "<styleSheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
      "<numFmts count=\"1\"><numFmt numFmtId=\"164\" formatCode=\"#,##0.00##\"/></numFmts>"
      "<fonts count=\"2\"><font><sz val=\"11\"/><name val=\"Calibri\"/></font><font><b/><sz val=\"11\"/><name val=\"Calibri\"/></font></fonts>"
      "<fills count=\"2\"><fill><patternFill patternType=\"none\"/></fill><fill><patternFill patternType=\"gray125\"/></fill></fills>"
      "<borders count=\"1\"><border/></borders><cellStyleXfs count=\"1\"><xf/></cellStyleXfs>"
      "<cellXfs count=\"6\"><xf/><xf fontId=\"1\" applyFont=\"1\"/><xf numFmtId=\"164\" applyNumberFormat=\"1\"/><xf fontId=\"1\" applyFont=\"1\"/>"
      "<xf fontId=\"1\" applyFont=\"1\"/><xf numFmtId=\"164\" fontId=\"1\" applyNumberFormat=\"1\" applyFont=\"1\"/></cellXfs></styleSheet>";
  return zip({
      {"[Content_Types].xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">"
       "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/>"
       "<Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>"
       "<Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>"
       "<Override PartName=\"/xl/tables/table1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.table+xml\"/>"
       "<Override PartName=\"/xl/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/></Types>"},
      {"_rels/.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
       "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/></Relationships>"},
      {"xl/workbook.xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" "
       "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"><sheets><sheet name=\"Hoja1\" sheetId=\"1\" r:id=\"rId1\"/></sheets>"
       "<calcPr calcId=\"191029\" fullCalcOnLoad=\"1\"/></workbook>"},
      {"xl/_rels/workbook.xml.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
       "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet1.xml\"/>"
       "<Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/></Relationships>"},
      {"xl/worksheets/_rels/sheet1.xml.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
       "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/table\" Target=\"../tables/table1.xml\"/></Relationships>"},
      {"xl/styles.xml", styles},
      {"xl/worksheets/sheet1.xml", sheet},
      {"xl/tables/table1.xml", table},
  });
}
// Un Excel: Plantilla 2000 o el de BIM30.
inline bool parse_excel(const std::string& path, const std::string& raw, Budget& b, std::string& err) {
  std::vector<std::vector<std::string>> rows;
  if (!read_sheet(raw, rows, err)) return false;
  size_t head = 0;
  int col[P_COUNT];
  if (p2000_head(rows, head, col)) return parse_p2000(rows, head, col, strip_ext(base_name(path)), b, err);
  return parse_xlsx(raw, b, err);
}
// Abre lo que sea: un Excel (ZIP) o un BC3.
inline bool parse_any(const std::string& path, const std::string& raw, Budget& b, std::string& err) {
  if (is_zip(raw)) return parse_excel(path, raw, b, err);
  return parse_bc3(raw, b, err);
}
// ---- la programación en XML (el intercambio de programación de BIM30): calendario, actividades
// con su resumen por capítulos, vínculos con desfase, restricciones, avance y línea base.
inline std::string xml_date(int day, bool end = false) { return day ? iso_date(day) + (end ? "T17:00:00" : "T08:00:00") : ""; }
inline int xml_day(const std::string& s) {
  int y = 0, m = 0, d = 0;
  return std::sscanf(s.c_str(), "%d-%d-%d", &y, &m, &d) == 3 && valid_ymd(y, m, d) ? days_from_civil(y, m, d) : 0;
}
// El primer <tag>…</tag> del bloque (sin entrar en los bloques que se quitan antes).
inline std::string xml_tag(const std::string& x, const char* tag) {
  std::string a = std::string("<") + tag + ">", b = std::string("</") + tag + ">";
  size_t i = x.find(a);
  if (i == std::string::npos) return "";
  size_t j = x.find(b, i + a.size());
  return j == std::string::npos ? "" : xml_text(x.substr(i + a.size(), j - i - a.size()));
}
inline std::vector<std::string> xml_blocks(const std::string& x, const char* tag) {
  std::vector<std::string> out;
  std::string a = std::string("<") + tag + ">", b = std::string("</") + tag + ">";
  for (size_t i = x.find(a); i != std::string::npos; i = x.find(a, i)) {
    size_t j = x.find(b, i);
    if (j == std::string::npos) break;
    out.push_back(x.substr(i + a.size(), j - i - a.size()));
    i = j + b.size();
  }
  return out;
}
inline std::string xml_strip(std::string x, const char* tag) {
  std::string a = std::string("<") + tag + ">", b = std::string("</") + tag + ">";
  for (size_t i = x.find(a); i != std::string::npos; i = x.find(a, i)) {
    size_t j = x.find(b, i);
    if (j == std::string::npos) break;
    x.erase(i, j + b.size() - i);
  }
  return x;
}
inline std::string pt_hours(double days, double hours) {
  double h = days * hours;
  int H = (int)std::floor(h + 1e-9), M = (int)std::lround((h - H) * 60);
  return "PT" + std::to_string(H) + "H" + std::to_string(M) + "M0S";
}
inline double pt_days(const std::string& s, double hours) {
  int H = 0, M = 0;
  double S = 0;
  if (std::sscanf(s.c_str(), "PT%dH%dM%lfS", &H, &M, &S) < 1) return -1;
  return (H + M / 60.0 + S / 3600) / (hours > 0 ? hours : 8);
}
inline std::string to_plan_xml(const Budget& b) {
  const Plan& p = b.plan;
  Sched s = schedule(b);
  Cal cal(p);
  double hours = p.hours > 0 ? p.hours : 8;
  std::string o = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Project xmlns=\"http://schemas.microsoft.com/project\">\n";
  const Concept* root = b.get(b.root);
  std::string title = root ? root->name : b.root;
  o += " <Name>" + xml_esc(title) + ".xml</Name>\n <Title>" + xml_esc(title) + "</Title>\n";
  o += " <ScheduleFromStart>1</ScheduleFromStart>\n <StartDate>" + xml_date(cal.date(0)) + "</StartDate>\n";
  o += " <FinishDate>" + xml_date(cal.finish(std::max(1, s.end)), true) + "</FinishDate>\n";
  if (p.status) o += " <StatusDate>" + xml_date(p.status, true) + "</StatusDate>\n";
  o += " <CurrencyCode>" + xml_esc(b.currency) + "</CurrencyCode>\n";
  int mpd = (int)std::lround(hours * 60), days = (int)std::count(p.week.begin(), p.week.end(), '1');
  o += " <MinutesPerDay>" + std::to_string(mpd) + "</MinutesPerDay>\n <MinutesPerWeek>" + std::to_string(mpd * days) + "</MinutesPerWeek>\n <DaysPerMonth>20</DaysPerMonth>\n";
  o += " <CalendarUID>1</CalendarUID>\n <Calendars>\n  <Calendar>\n   <UID>1</UID>\n   <Name>" + xml_esc(title) + "</Name>\n   <IsBaseCalendar>1</IsBaseCalendar>\n   <WeekDays>\n";
  // Las horas del día: por la mañana hasta 4 h y el resto por la tarde.
  int am = std::min(240, mpd), pm = mpd - am;
  auto hm = [](int m) {
    char t[16];
    std::snprintf(t, sizeof t, "%02d:%02d:00", m / 60, m % 60);
    return std::string(t);
  };
  for (int dt = 1; dt <= 7; dt++) {   // 1 domingo … 7 sábado
    int wd = (dt + 5) % 7;            // 0 lunes … 6 domingo
    bool on = p.week.size() == 7 && p.week[(size_t)wd] == '1';
    o += "    <WeekDay>\n     <DayType>" + std::to_string(dt) + "</DayType>\n     <DayWorking>" + (on ? "1" : "0") + "</DayWorking>\n";
    if (on) {
      o += "     <WorkingTimes>\n      <WorkingTime><FromTime>08:00:00</FromTime><ToTime>" + hm(480 + am) + "</ToTime></WorkingTime>\n";
      if (pm > 0) o += "      <WorkingTime><FromTime>" + hm(480 + am + 60) + "</FromTime><ToTime>" + hm(480 + am + 60 + pm) + "</ToTime></WorkingTime>\n";
      o += "     </WorkingTimes>\n";
    }
    o += "    </WeekDay>\n";
  }
  for (int h : p.holidays)
    o += "    <WeekDay>\n     <DayType>0</DayType>\n     <DayWorking>0</DayWorking>\n     <TimePeriod><FromDate>" + iso_date(h) + "T00:00:00</FromDate><ToDate>" +
         iso_date(h) + "T23:59:00</ToDate></TimePeriod>\n    </WeekDay>\n";
  o += "   </WeekDays>\n  </Calendar>\n </Calendars>\n <Tasks>\n";
  // La obra (fila 0) y cada capítulo o partida.
  o += "  <Task>\n   <UID>0</UID>\n   <ID>0</ID>\n   <Name>" + xml_esc(title) + "</Name>\n   <OutlineLevel>0</OutlineLevel>\n   <Summary>1</Summary>\n   <Start>" +
       xml_date(cal.date(0)) + "</Start>\n   <Finish>" + xml_date(cal.finish(std::max(1, s.end)), true) + "</Finish>\n  </Task>\n";
  std::map<std::string, int> uid;
  for (size_t i = 0; i < s.rows.size(); i++) uid[s.rows[i].code] = (int)i + 1;
  std::vector<int> count(64, 0);
  for (size_t i = 0; i < s.rows.size(); i++) {
    const Act& a = s.rows[i];
    const Concept* x = b.get(a.code);
    const Task* t = task_of(p, a.code);
    int lv = std::min(62, a.level + 1);
    count[(size_t)lv]++;
    for (size_t k = (size_t)lv + 1; k < count.size(); k++) count[k] = 0;
    std::string outline;
    for (int k = 1; k <= lv; k++) outline += (k > 1 ? "." : "") + std::to_string(count[(size_t)k]);
    int st = cal.date(a.es), fi = a.ef > a.es ? cal.finish(a.ef) : st;
    o += "  <Task>\n   <UID>" + std::to_string(i + 1) + "</UID>\n   <ID>" + std::to_string(i + 1) + "</ID>\n   <Name>" + xml_esc(x ? x->name : a.code) + "</Name>\n";
    o += "   <WBS>" + xml_esc(Budget::bare(a.code)) + "</WBS>\n   <OutlineNumber>" + outline + "</OutlineNumber>\n   <OutlineLevel>" + std::to_string(lv) + "</OutlineLevel>\n";
    o += "   <Text1>" + xml_esc(a.code) + "</Text1>\n   <Summary>" + (a.summary ? "1" : "0") + "</Summary>\n   <Milestone>" + (!a.summary && a.len <= 0 ? "1" : "0") + "</Milestone>\n";
    o += "   <Start>" + xml_date(st) + "</Start>\n   <Finish>" + xml_date(fi, true) + "</Finish>\n   <Duration>" + pt_hours(a.summary ? a.len : a.dur, hours) +
         "</Duration>\n   <DurationFormat>7</DurationFormat>\n";
    o += "   <Critical>" + std::string(a.crit ? "1" : "0") + "</Critical>\n   <TotalSlack>" + std::to_string((long long)a.tf * mpd * 10) + "</TotalSlack>\n";
    o += "   <Cost>" + plain(round2(a.cost), 2) + "</Cost>\n";
    if (t && !a.summary) {
      if (t->dur < 0) o += "   <Notes>" + xml_esc(std::string("auto:") + plain(a.dur, 2)) + "</Notes>\n";
      o += "   <ConstraintType>" + std::to_string(t->cons) + "</ConstraintType>\n";
      if (t->cdate) o += "   <ConstraintDate>" + xml_date(t->cdate) + "</ConstraintDate>\n";
      if (t->deadline) o += "   <Deadline>" + xml_date(t->deadline, true) + "</Deadline>\n";
      o += "   <PercentComplete>" + std::to_string((int)std::lround(t->done)) + "</PercentComplete>\n   <PhysicalPercentComplete>" +
           std::to_string((int)std::lround(t->done)) + "</PhysicalPercentComplete>\n";
      if (t->astart) o += "   <ActualStart>" + xml_date(t->astart) + "</ActualStart>\n";
      if (t->ac > 0) o += "   <ActualCost>" + plain(round2(t->ac), 2) + "</ActualCost>\n";
      for (auto& l : t->preds) {
        auto u = uid.find(l.code);
        if (u == uid.end()) continue;
        static const int type[4] = {1, 3, 0, 2};   // FC, CC, FF, CF
        long long lag = l.unit == U_PCT ? std::llround(l.lag * 10) : l.unit == U_DT ? std::llround(l.lag * 1440 * 10) : std::llround(l.lag * mpd * 10);
        o += "   <PredecessorLink>\n    <PredecessorUID>" + std::to_string(u->second) + "</PredecessorUID>\n    <Type>" + std::to_string(type[l.type & 3]) +
             "</Type>\n    <LinkLag>" + std::to_string(lag) + "</LinkLag>\n    <LagFormat>" + (l.unit == U_PCT ? "19" : l.unit == U_DT ? "8" : "7") +
             "</LagFormat>\n   </PredecessorLink>\n";
      }
      if (t->bstart)
        o += "   <Baseline>\n    <Number>0</Number>\n    <Start>" + xml_date(t->bstart) + "</Start>\n    <Finish>" + xml_date(t->bend, true) + "</Finish>\n    <Cost>" +
             plain(round2(t->bcost), 2) + "</Cost>\n   </Baseline>\n";
    }
    o += "  </Task>\n";
  }
  o += " </Tasks>\n</Project>\n";
  return o;
}
// Lee un XML de programación sobre la obra: las actividades se buscan por su código.
inline int read_plan_xml(Budget& b, const std::string& xml, std::string& err) {
  if (xml.find("<Tasks>") == std::string::npos) { err = "xml"; return -1; }
  Plan& p = b.plan;
  std::string head = xml.substr(0, xml.find("<Tasks>"));
  head = xml_strip(head, "Calendars");
  double mpd = 0;
  num(xml_tag(head, "MinutesPerDay"), mpd);
  if (mpd > 0) p.hours = mpd / 60;
  if (int d = xml_day(xml_tag(head, "StartDate"))) p.start = d;
  p.status = xml_day(xml_tag(head, "StatusDate"));
  // El calendario: días laborables y festivos.
  auto cals = xml_blocks(xml, "Calendar");
  if (!cals.empty()) {
    std::string w = "0000000";
    bool any = false;
    std::set<int> hol;
    for (auto& wd : xml_blocks(cals[0], "WeekDay")) {
      std::string type = xml_tag(wd, "DayType"), on = xml_tag(wd, "DayWorking");
      if (type == "0") {
        int a = xml_day(xml_tag(wd, "FromDate")), z = xml_day(xml_tag(wd, "ToDate"));
        if (on == "0" && a && z >= a && z - a < 400)
          for (int d = a; d <= z; d++) hol.insert(d);
      } else if (type.size() == 1 && type[0] >= '1' && type[0] <= '7') {
        int wdi = (type[0] - '1' + 6) % 7;
        w[(size_t)wdi] = on == "1" ? '1' : '0';
        any = true;
      }
    }
    if (any && w.find('1') != std::string::npos) p.week = w;
    p.holidays = hol;
  }
  // Las actividades.
  std::map<std::string, std::string> code_of;   // UID → código
  auto find_code = [&](const std::string& text1, const std::string& wbs) -> std::string {
    for (const std::string& c : {text1, wbs, wbs + "#", wbs + "##"})
      if (!c.empty() && b.get(c) && (b.kind(c) == K_ITEM || b.kind(c) == K_CHAPTER)) return c;
    return "";
  };
  auto tasks = xml_blocks(xml, "Task");
  for (auto& tk : tasks) {
    std::string top = xml_strip(xml_strip(xml_strip(tk, "PredecessorLink"), "Baseline"), "ExtendedAttribute");
    std::string c = find_code(xml_tag(top, "Text1"), xml_tag(top, "WBS"));
    if (!c.empty()) code_of[xml_tag(top, "UID")] = c;
  }
  int n = 0;
  double hours = p.hours > 0 ? p.hours : 8;
  for (auto& tk : tasks) {
    std::string top = xml_strip(xml_strip(xml_strip(tk, "PredecessorLink"), "Baseline"), "ExtendedAttribute");
    auto it = code_of.find(xml_tag(top, "UID"));
    if (it == code_of.end() || b.kind(it->second) != K_ITEM) continue;
    Task& t = p.t[it->second];
    std::string notes = xml_tag(top, "Notes");
    double dur = pt_days(xml_tag(top, "Duration"), hours);
    if (notes.rfind("auto:", 0) == 0) t.dur = -1;   // venía por rendimiento: sigue así
    else if (dur >= 0) t.dur = std::round(dur * 100) / 100;
    double v = 0;
    if (num(xml_tag(top, "ConstraintType"), v)) t.cons = std::max(0, std::min((int)C_COUNT - 1, (int)v));
    t.cdate = xml_day(xml_tag(top, "ConstraintDate"));
    t.deadline = xml_day(xml_tag(top, "Deadline"));
    double pc = 0, ppc = 0;
    num(xml_tag(top, "PercentComplete"), pc);
    num(xml_tag(top, "PhysicalPercentComplete"), ppc);
    t.done = std::max(0.0, std::min(100.0, ppc > 0 ? ppc : pc));
    t.astart = xml_day(xml_tag(top, "ActualStart"));
    t.ac = 0;
    num(xml_tag(top, "ActualCost"), t.ac);
    t.preds.clear();
    for (auto& pl : xml_blocks(tk, "PredecessorLink")) {
      auto f = code_of.find(xml_tag(pl, "PredecessorUID"));
      if (f == code_of.end()) continue;
      double type = 1, lag = 0, fmt_ = 7;
      num(xml_tag(pl, "Type"), type);
      num(xml_tag(pl, "LinkLag"), lag);
      num(xml_tag(pl, "LagFormat"), fmt_);
      static const int from_type[4] = {L_FF, L_FC, L_CF, L_CC};
      Link l;
      l.code = f->second;
      l.type = from_type[std::max(0, std::min(3, (int)type))];
      int lf = (int)fmt_;
      if (lf == 19 || lf == 20) { l.unit = U_PCT; l.lag = lag / 10; }
      else if (lf % 2 == 0 && lf >= 4 && lf <= 12) { l.unit = U_DT; l.lag = std::round(lag / 10 / 1440 * 100) / 100; }
      else { l.unit = U_D; l.lag = std::round(lag / 10 / (hours * 60) * 100) / 100; }
      t.preds.push_back(l);
    }
    t.bstart = t.bend = 0;
    t.bcost = 0;
    for (auto& bl : xml_blocks(tk, "Baseline")) {
      if (xml_tag(bl, "Number") != "0" && !xml_tag(bl, "Number").empty()) continue;
      t.bstart = xml_day(xml_tag(bl, "Start"));
      t.bend = xml_day(xml_tag(bl, "Finish"));
      num(xml_tag(bl, "Cost"), t.bcost);
    }
    if (t.bstart && !p.base) p.base = today_day();
    n++;
  }
  return n;
}
// ---- informes: «APU formato estándar» y «Presupuesto formato estándar», en Excel y en PDF
// Una celda: texto, o un número con sus decimales (dec >= 0).
struct RCell {
  std::string s;
  double v = 0;
  int dec = -1;
};
// Estilos de fila: 0 normal, 1 cabecera de grupo, 2 subtotal, 3 título a todo el ancho,
// 4 texto a todo el ancho, 5 en blanco, 6 total final.
enum { RS_NORMAL, RS_GROUP, RS_SUB, RS_TITLE, RS_TEXT, RS_BLANK, RS_TOTAL };
struct RRow {
  int st = RS_NORMAL;
  std::vector<RCell> c;
};
struct Report {
  std::string title, sub, sheet;
  std::vector<std::string> heads;
  std::vector<double> w;      // anchos (en caracteres de Excel; en el PDF, proporcionales)
  std::vector<bool> right;    // columnas alineadas a la derecha
  std::vector<RRow> rows;
};
inline RCell rt(const std::string& s) { return RCell{s, 0, -1}; }
inline RCell rn(double v, int dec = 2) { return RCell{"", v, dec}; }
inline std::string bare_code(std::string c) {
  while (!c.empty() && c.back() == '#') c.pop_back();
  return c;
}
// La fecha de hoy con barras (dd/mm/aaaa).
inline std::string report_date() {
  std::string d = today_ddmmyyyy();
  return d.size() == 8 ? d.substr(0, 2) + "/" + d.substr(2, 2) + "/" + d.substr(4) : d;
}
inline std::string cell_text(const RCell& c) { return c.dec < 0 ? c.s : number(c.v, c.dec); }

// Las partidas de la obra, en el orden del árbol (cada una una vez).
inline void items_in_order(const Budget& b, const std::string& code, std::vector<std::string>& out, std::set<std::string>& seen, int depth = 0) {
  const Concept* x = b.get(code);
  if (!x || depth > 40) return;
  for (auto& k : x->kids) {
    Kind kk = b.kind(k.code);
    if (is_group(kk)) items_in_order(b, k.code, out, seen, depth + 1);
    else if (kk == K_ITEM && seen.insert(k.code).second) out.push_back(k.code);
  }
}
inline const char* group_name(int g) {
  static const char* const n[G_COUNT] = {tx::RP_G_MATERIAL, tx::RP_G_LABOR, tx::RP_G_EQUIP, tx::RP_G_SUB, tx::RP_G_OTHER};
  return n[g];
}

// APU formato estándar: cada partida con sus recursos por grupos, subtotales,
// costo directo, indirectos y precio unitario. «only»: una partida (vacío: todas).
inline Report report_apu(const Budget& b, const std::string& only = "") {
  Report r;
  const Concept* root = b.get(b.root);
  r.title = tx::RP_APU_TITLE;
  r.sub = (root ? root->name : b.root) + "  ·  " + (b.calc == 1 ? tx::CALC_APU : tx::CALC_STD) + "  ·  " + report_date();
  r.sheet = tx::RP_APU_SHEET;
  r.heads = {tx::RH_CODE, tx::RH_NAME, tx::RH_UNIT, tx::RH_CREW, tx::RH_QTY, tx::RH_PRICE, tx::RH_PARTIAL};
  r.w = {12, 43, 8, 9, 11, 11, 12};
  r.right = {false, false, false, true, true, true, true};
  std::vector<std::string> items;
  std::set<std::string> seen;
  if (!only.empty()) items.push_back(only);
  else items_in_order(b, b.root, items, seen);
  for (auto& code : items) {
    const Concept* x = b.get(code);
    if (!x) continue;
    r.rows.push_back({RS_TITLE, {rt(bare_code(code) + "   " + x->name + (x->unit.empty() ? "" : "   (" + x->unit + ")"))}});
    if (x->rend > 0) r.rows.push_back({RS_TEXT, {rt(fmt(tx::RP_YIELD, {number(x->rend, 2), x->unit, number(b.plan.hours, 0)}))}});
    auto ls = b.lines(code);
    double cd = b.unit(code);
    if (ls.empty()) r.rows.push_back({RS_TEXT, {rt(tx::RP_UNDEC)}});
    for (int g = 0; g < G_COUNT; g++) {
      double sub = 0;
      bool any = false;
      for (size_t i = 0; i < ls.size(); i++) {
        const Line& l = ls[i];
        if (b.apu_group(l) != g) continue;
        if (!any) r.rows.push_back({RS_GROUP, {rt(""), rt(group_name(g))}});
        any = true;
        const Concept* y = b.get(l.code);
        double crew = i < x->kids.size() ? x->kids[i].crew : 0;
        RRow row;
        row.c = {rt(bare_code(l.code)), rt(y ? y->name : ""), rt(y ? y->unit : ""), crew > 0 ? rn(crew, 2) : rt(""),
                 l.kind == K_PCT ? rt(number(l.qty * 100, 2) + " %") : rn(l.qty, 4), rn(l.price, 2), rn(l.amount, 2)};
        r.rows.push_back(row);
        sub += l.amount;
      }
      if (any) r.rows.push_back({RS_SUB, {rt(""), rt(fmt(tx::RP_SUBTOTAL, {group_name(g)})), rt(""), rt(""), rt(""), rt(""), rn(round2(sub))}});
    }
    double ind = round2(cd * b.indirect());
    r.rows.push_back({RS_SUB, {rt(""), rt(tx::RP_DIRECT), rt(x->unit), rt(""), rt(""), rt(""), rn(cd)}});
    r.rows.push_back({RS_NORMAL, {rt(""), rt(fmt(b.calc == 1 ? tx::RP_IND_APU : tx::RP_IND_STD, {number(b.indirect() * 100, 2)})), rt(""), rt(""), rt(""), rt(""), rn(ind)}});
    r.rows.push_back({RS_TOTAL, {rt(""), rt(tx::RP_UNIT_PRICE), rt(x->unit), rt(""), rt(""), rt(""), rn(round2(cd + ind))}});
    r.rows.push_back({RS_BLANK, {}});
  }
  return r;
}

// Presupuesto formato estándar: capítulos y partidas con cantidad, precio e importe,
// los totales de cada capítulo y el cierre (estándar o APU con su AIU).
inline Report report_budget(const Budget& b) {
  Report r;
  const Concept* root = b.get(b.root);
  r.title = tx::RP_BUDGET_TITLE;
  r.sub = (root ? root->name : b.root) + "  ·  " + (b.owner.empty() ? "" : b.owner + "  ·  ") + (b.calc == 1 ? tx::CALC_APU : tx::CALC_STD) + "  ·  " + report_date();
  r.sheet = tx::RP_BUDGET_SHEET;
  r.heads = {tx::RH_ITEM, tx::RH_NAME, tx::RH_UNIT, tx::RH_QTY, tx::RH_UPRICE, tx::RH_TOTAL};
  r.w = {12, 51, 8, 12, 13, 15};
  r.right = {false, false, false, true, true, true};
  std::function<void(const std::string&, int)> walk = [&](const std::string& code, int depth) {
    if (depth > 40) return;
    for (auto& l : b.lines(code)) {
      const Concept* y = b.get(l.code);
      std::string name = y ? y->name : "";
      if (is_group(l.kind)) {
        r.rows.push_back({RS_GROUP, {rt(bare_code(l.code)), rt(name)}});
        walk(l.code, depth + 1);
        r.rows.push_back({RS_SUB, {rt(""), rt(fmt(tx::RP_CH_TOTAL, {bare_code(l.code)})), rt(""), std::fabs(l.qty - 1) > 1e-9 ? rn(l.qty, 2) : rt(""), rt(""), rn(l.amount)}});
      } else if (l.kind == K_PCT) {
        r.rows.push_back({RS_NORMAL, {rt(bare_code(l.code)), rt(name), rt("%"), rt(number(l.qty * 100, 2) + " %"), rn(l.price), rn(l.amount)}});
      } else {
        r.rows.push_back({RS_NORMAL, {rt(bare_code(l.code)), rt(name), rt(y ? y->unit : ""), rn(l.qty, 2), rn(l.price), rn(l.amount)}});
      }
    }
  };
  walk(b.root, 0);
  r.rows.push_back({RS_BLANK, {}});
  auto cl = b.closing(b.total(b.root));
  for (size_t i = 0; i < cl.size(); i++)
    r.rows.push_back({i + 1 == cl.size() ? RS_TOTAL : cl[i].strong ? RS_SUB : RS_NORMAL, {rt(""), rt(cl[i].label), rt(""), rt(""), rt(""), rn(cl[i].v)}});
  return r;
}

// La certificación «k»: lo anterior, lo actual y lo de origen de cada partida, por capítulos,
// con el cierre de lo actual y de lo de origen (retención de garantía y líquido a percibir).
inline Report report_cert(const Budget& b, size_t k) {
  Report r;
  const Concept* root = b.get(b.root);
  const Cert* c = k < b.certs.size() ? &b.certs[k] : nullptr;
  r.title = fmt(tx::CT_TITLE_N, {std::to_string(k + 1)}) + (c && !c->name.empty() ? "  ·  " + c->name : "");
  r.sub = (root ? root->name : b.root) + "  ·  " + (b.owner.empty() ? "" : b.owner + "  ·  ") + (c && c->day ? show_date(c->day) : report_date());
  r.sheet = tx::CT_SHEET;
  r.heads = {tx::RH_CODE, tx::RH_NAME, tx::CT_R_UNIT, tx::CT_H_PREV, tx::CT_H_NOW, tx::CT_H_ORIGIN, tx::RH_PRICE, tx::CT_R_A_NOW, tx::CT_R_A_ORIGIN};
  r.w = {10, 33, 5, 9, 9, 9, 9, 12, 12};
  r.right = {false, false, false, true, true, true, true, true, true};
  auto rows = cert_rows(b, k);
  std::vector<size_t> open;   // los capítulos abiertos, para cerrar su total
  auto close_to = [&](int depth) {
    while (!open.empty() && rows[open.back()].depth >= depth) {
      const CertRow& g = rows[open.back()];
      r.rows.push_back({RS_SUB, {rt(""), rt(fmt(tx::RP_CH_TOTAL, {bare_code(g.code)})), rt(""), rt(""), rt(""), rt(""), rt(""), rn(g.a_now), rn(g.a_origin)}});
      open.pop_back();
    }
  };
  for (size_t i = 0; i < rows.size(); i++) {
    const CertRow& x = rows[i];
    close_to(x.depth);
    const Concept* y = b.get(x.code);
    if (x.group) {
      r.rows.push_back({RS_GROUP, {rt(bare_code(x.code)), rt(y ? y->name : "")}});
      open.push_back(i);
      continue;
    }
    if (std::fabs(x.origin) < 1e-9) continue;   // solo lo que ya tiene algo certificado
    r.rows.push_back({RS_NORMAL, {rt(bare_code(x.code)), rt(y ? y->name : ""), rt(y ? y->unit : ""), rn(x.prev, 2), rn(x.now, 2), rn(x.origin, 2), rn(x.price),
                                  rn(x.a_now), rn(x.a_origin)}});
  }
  close_to(0);
  // Los capítulos sin nada certificado no se quedan con su cabecera sola.
  std::vector<RRow> kept;
  for (size_t i = 0; i < r.rows.size(); i++) {
    if (r.rows[i].st == RS_GROUP) {
      // Un capítulo vacío: su cabecera va seguida de su total en 0 (y de otros vacíos).
      size_t j = i + 1;
      int depth = 1;
      bool any = false;
      while (j < r.rows.size() && depth > 0) {
        if (r.rows[j].st == RS_GROUP) depth++;
        else if (r.rows[j].st == RS_SUB) depth--;
        else any = true;
        j++;
      }
      if (!any) { i = j - 1; continue; }
    }
    kept.push_back(r.rows[i]);
  }
  r.rows = kept;
  CertTotals t = cert_totals(rows);
  r.rows.push_back({RS_BLANK, {}});
  r.rows.push_back({RS_GROUP, {rt(""), rt(tx::CT_CLOSING), rt(""), rt(""), rt(""), rt(""), rt(""), rt(tx::CT_R_A_NOW), rt(tx::CT_R_A_ORIGIN)}});
  auto cn = cert_closing(b, t.now), co = cert_closing(b, t.origin);
  for (size_t i = 0; i < cn.size(); i++)
    r.rows.push_back({i + 1 == cn.size() ? RS_TOTAL : cn[i].strong ? RS_SUB : RS_NORMAL,
                      {rt(""), rt(cn[i].label), rt(""), rt(""), rt(""), rt(""), rt(""), rn(cn[i].v), rn(co[i].v)}});
  r.rows.push_back({RS_BLANK, {}});
  r.rows.push_back({RS_TEXT, {rt(fmt(tx::CT_PROGRESS, {number(t.budget > 0 ? t.origin * 100 / t.budget : 0, 2), number(t.budget) + (b.currency == "EUR" ? " €" : " " + b.currency)}))}});
  return r;
}

// ---- en Excel
inline std::string xlsx_book(const std::string& sheet_name, const std::string& sheet, const std::string& styles) {
  std::string name = xml_esc(sheet_name);
  return zip({
      {"[Content_Types].xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">"
       "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/>"
       "<Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>"
       "<Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>"
       "<Override PartName=\"/xl/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/></Types>"},
      {"_rels/.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
       "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/></Relationships>"},
      {"xl/workbook.xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" "
       "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"><sheets><sheet name=\"" + name + "\" sheetId=\"1\" r:id=\"rId1\"/></sheets></workbook>"},
      {"xl/_rels/workbook.xml.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
       "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet1.xml\"/>"
       "<Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/></Relationships>"},
      {"xl/styles.xml", styles},
      {"xl/worksheets/sheet1.xml", sheet},
  });
}
inline std::string report_xlsx(const Report& r) {
  // Estilos: 0 normal, 1 negrita, 2 número, 3 número en negrita, 4 cabecera, 5 título,
  // 6 grupo (negrita con fondo), 7 cantidad (hasta 4 decimales), 8 número en negrita grande, 9 texto en negrita grande, 10 gris
  std::string styles =
      "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
      "<styleSheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
      "<numFmts count=\"2\"><numFmt numFmtId=\"164\" formatCode=\"#,##0.00\"/><numFmt numFmtId=\"165\" formatCode=\"#,##0.00##\"/></numFmts>"
      "<fonts count=\"5\"><font><sz val=\"10\"/><name val=\"Calibri\"/></font><font><b/><sz val=\"10\"/><name val=\"Calibri\"/></font>"
      "<font><b/><sz val=\"14\"/><name val=\"Calibri\"/></font><font><b/><sz val=\"11\"/><name val=\"Calibri\"/></font>"
      "<font><sz val=\"9\"/><color rgb=\"FF64748B\"/><name val=\"Calibri\"/></font></fonts>"
      "<fills count=\"4\"><fill><patternFill patternType=\"none\"/></fill><fill><patternFill patternType=\"gray125\"/></fill>"
      "<fill><patternFill patternType=\"solid\"><fgColor rgb=\"FFE5E7EB\"/></patternFill></fill>"
      "<fill><patternFill patternType=\"solid\"><fgColor rgb=\"FFF1F5F9\"/></patternFill></fill></fills>"
      "<borders count=\"2\"><border/><border><top style=\"thin\"><color rgb=\"FF94A3B8\"/></top></border></borders><cellStyleXfs count=\"1\"><xf/></cellStyleXfs>"
      "<cellXfs count=\"11\"><xf/><xf fontId=\"1\" applyFont=\"1\"/><xf numFmtId=\"164\" applyNumberFormat=\"1\"/>"
      "<xf numFmtId=\"164\" fontId=\"1\" borderId=\"1\" applyNumberFormat=\"1\" applyFont=\"1\" applyBorder=\"1\"/>"
      "<xf fontId=\"1\" fillId=\"2\" applyFont=\"1\" applyFill=\"1\"/><xf fontId=\"2\" applyFont=\"1\"/>"
      "<xf fontId=\"1\" fillId=\"3\" applyFont=\"1\" applyFill=\"1\"/><xf numFmtId=\"165\" applyNumberFormat=\"1\"/>"
      "<xf numFmtId=\"164\" fontId=\"3\" applyNumberFormat=\"1\" applyFont=\"1\"/><xf fontId=\"3\" applyFont=\"1\"/><xf fontId=\"4\" applyFont=\"1\"/></cellXfs></styleSheet>";
  std::string rowsx;
  int rn_ = 0, ncol = (int)r.heads.size();
  auto put = [&](const std::vector<RCell>& cells, int ts, int ns, int qs, bool fill_all = false) {
    rn_++;
    std::string x = "<row r=\"" + std::to_string(rn_) + "\">";
    for (int c = 0; c < (fill_all ? ncol : (int)cells.size()); c++) {
      std::string ref = col_name(c) + std::to_string(rn_);
      if (c >= (int)cells.size() || (cells[(size_t)c].dec < 0 && cells[(size_t)c].s.empty())) {
        if (fill_all || ts == 4) x += "<c r=\"" + ref + "\" s=\"" + std::to_string(ts) + "\"/>";
        continue;
      }
      const RCell& k = cells[(size_t)c];
      if (k.dec < 0)
        x += "<c r=\"" + ref + "\" t=\"inlineStr\" s=\"" + std::to_string(ts) + "\"><is><t xml:space=\"preserve\">" + xml_esc(k.s) + "</t></is></c>";
      else
        x += "<c r=\"" + ref + "\" s=\"" + std::to_string(k.dec > 2 ? qs : ns) + "\"><v>" + plain(k.v, 6) + "</v></c>";
    }
    rowsx += x + "</row>";
  };
  put({rt(r.title)}, 5, 5, 5);
  put({rt(r.sub)}, 10, 10, 10);
  std::vector<RCell> hs;
  for (auto& h : r.heads) hs.push_back(rt(h));
  put(hs, 4, 4, 4, true);
  for (auto& row : r.rows) {
    switch (row.st) {
      case RS_GROUP: put(row.c, 6, 6, 6, true); break;
      case RS_SUB: put(row.c, 1, 3, 3); break;
      case RS_TITLE: put(row.c, 9, 9, 9); break;
      case RS_TEXT: put({rt(""), row.c.empty() ? rt("") : row.c[0]}, 0, 2, 7); break;
      case RS_BLANK: rn_++; break;
      case RS_TOTAL: put(row.c, 9, 8, 8); break;
      default: put(row.c, 0, 2, 7); break;
    }
  }
  std::string cols = "<cols>";
  for (int c = 0; c < ncol; c++)
    cols += "<col min=\"" + std::to_string(c + 1) + "\" max=\"" + std::to_string(c + 1) + "\" width=\"" + plain(r.w[(size_t)c], 1) + "\" customWidth=\"1\"/>";
  cols += "</cols>";
  std::string sheet = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
                      "<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
                      "<sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"3\" topLeftCell=\"A4\" activePane=\"bottomLeft\" state=\"frozen\"/></sheetView></sheetViews>" +
                      cols + "<sheetData>" + rowsx + "</sheetData><pageSetup orientation=\"portrait\" paperSize=\"9\" fitToWidth=\"1\" fitToHeight=\"0\"/></worksheet>";
  return xlsx_book(r.sheet, sheet, styles);
}

// ---- en PDF (A4, Helvetica de las 14 fuentes base, sin nada que instalar)
inline double pdf_width(const std::string& ansi, bool bold, double size) {
  static const short reg[95] = {278, 278, 355, 556, 556, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278, 278, 556, 556, 556, 556, 556, 556, 556, 556,
                                556, 556, 278, 278, 584, 584, 584, 556, 1015, 667, 667, 722, 722, 667, 611, 778, 722, 278, 500, 667, 556, 833, 722, 778,
                                667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 278, 278, 278, 469, 556, 333, 556, 556, 500, 556, 556, 278, 556,
                                556, 222, 222, 500, 222, 833, 556, 556, 556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500, 334, 260, 334, 584};
  static const short bld[95] = {278, 333, 474, 556, 556, 889, 722, 238, 333, 333, 389, 584, 278, 333, 278, 278, 556, 556, 556, 556, 556, 556, 556, 556,
                                556, 556, 333, 333, 584, 584, 584, 611, 975, 722, 722, 722, 722, 667, 611, 778, 722, 278, 556, 722, 611, 833, 722, 778,
                                667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 333, 278, 333, 584, 556, 333, 556, 611, 556, 611, 556, 333, 611,
                                611, 278, 278, 556, 278, 889, 611, 611, 611, 611, 389, 556, 333, 611, 556, 778, 556, 556, 500, 389, 280, 389, 584};
  double w = 0;
  for (unsigned char c : ansi) {
    if (c >= 32 && c <= 126) w += (bold ? bld : reg)[c - 32];
    else if (c == 0x85) w += 1000;
    else if (c == 0xED || c == 0xEC || c == 0xEE || c == 0xEF) w += bold ? 278 : 222;   // í ì î ï
    else w += bold ? 611 : 556;
  }
  return w * size / 1000;
}
// Recorta el texto para que quepa (con «…»).
inline std::string pdf_fit(std::string a, bool bold, double size, double width) {
  if (pdf_width(a, bold, size) <= width) return a;
  while (!a.empty() && pdf_width(a + "\x85", bold, size) > width) a.pop_back();
  return a + "\x85";
}
inline std::vector<std::string> pdf_wrap(const std::string& a, bool bold, double size, double width) {
  std::vector<std::string> out;
  std::string line;
  for (auto& w : split(a, ' ')) {
    std::string t = line.empty() ? w : line + " " + w;
    if (!line.empty() && pdf_width(t, bold, size) > width) { out.push_back(line); line = w; }
    else line = t;
  }
  if (!line.empty()) out.push_back(line);
  for (auto& l : out) l = pdf_fit(l, bold, size, width);
  return out;
}
inline std::string pdf_str(const std::string& ansi) {
  std::string o = "(";
  for (char c : ansi) {
    if (c == '(' || c == ')' || c == '\\') o += '\\';
    o += c;
  }
  return o + ")";
}
inline std::string report_pdf(const Report& r) {
  const double PW = 595.28, PH = 841.89, M = 36, TW = PW - 2 * M, RH = 12.5, FS = 8;
  double wsum = 0;
  for (double v : r.w) wsum += v;
  std::vector<double> cx, cw;
  double acc = M;
  for (double v : r.w) { cx.push_back(acc); cw.push_back(TW * v / wsum); acc += TW * v / wsum; }
  std::vector<std::string> pages;
  std::string ops;
  double y = 0;
  auto f = [](double v) { return plain(v, 2); };
  auto text = [&](const std::string& ansi, double x, double yy, bool bold, double size, const char* color = "0 0 0") {
    ops += std::string(color) + " rg BT /" + (bold ? "F2 " : "F1 ") + f(size) + " Tf " + f(x) + " " + f(yy) + " Td " + pdf_str(ansi) + " Tj ET\n";
  };
  auto rect = [&](double x, double yy, double w, double h, const char* color) { ops += std::string(color) + " rg " + f(x) + " " + f(yy) + " " + f(w) + " " + f(h) + " re f\n"; };
  auto hline = [&](double x0, double x1, double yy, const char* color, double lw = 0.5) {
    ops += std::string(color) + " RG " + f(lw) + " w " + f(x0) + " " + f(yy) + " m " + f(x1) + " " + f(yy) + " l S\n";
  };
  auto cell = [&](const std::string& s, size_t c, double yy, bool bold) {
    if (c >= cw.size() || s.empty()) return;
    std::string a = pdf_fit(to_ansi(s), bold, FS, cw[c] - 6);
    double x = r.right[c] ? cx[c] + cw[c] - 3 - pdf_width(a, bold, FS) : cx[c] + 3;
    text(a, x, yy, bold, FS);
  };
  auto head = [&]() {
    y = PH - M;
    text(pdf_fit(to_ansi(r.title), true, 14, TW), M, y - 14, true, 14);
    text(pdf_fit(to_ansi(r.sub), false, 8.5, TW), M, y - 28, false, 8.5, "0.39 0.45 0.55");
    y -= 40;
    rect(M, y - RH, TW, RH, "0.9 0.91 0.92");
    for (size_t c = 0; c < r.heads.size(); c++) cell(r.heads[c], c, y - RH + 3.6, true);
    y -= RH + 2;
  };
  auto flush = [&]() { pages.push_back(ops); ops.clear(); };
  auto need = [&](double h) {
    if (y - h < M + 18) { flush(); head(); }
  };
  head();
  for (size_t i = 0; i < r.rows.size(); i++) {
    const RRow& row = r.rows[i];
    if (row.st == RS_BLANK) { y -= RH * 0.6; continue; }
    if (row.st == RS_TITLE || row.st == RS_TEXT) {
      bool bold = row.st == RS_TITLE;
      auto ls = pdf_wrap(to_ansi(row.c.empty() ? "" : row.c[0].s), bold, bold ? 8.5 : FS, TW - 6);
      // Un título no se queda solo al pie de la página.
      need(RH * (double)ls.size() + (bold ? RH * 3 : 0));
      if (bold) { rect(M, y - RH * (double)ls.size() - 1, TW, RH * (double)ls.size() + 1, "0.94 0.96 0.98"); }
      for (auto& l : ls) {
        text(l, M + 3, y - RH + 3.6, bold, bold ? 8.5 : FS, bold ? "0 0 0" : "0.28 0.33 0.41");
        y -= RH;
      }
      continue;
    }
    need(RH);
    bool bold = row.st != RS_NORMAL;
    if (row.st == RS_GROUP) hline(M, M + TW, y - RH + 0.5, "0.8 0.84 0.88");
    if (row.st == RS_SUB || row.st == RS_TOTAL) hline(cx.back(), M + TW, y, "0.58 0.64 0.72");
    if (row.st == RS_TOTAL) rect(M, y - RH, TW, RH, "0.86 0.93 0.88");
    for (size_t c = 0; c < row.c.size(); c++) cell(cell_text(row.c[c]), c, y - RH + 3.6, bold);
    y -= RH;
  }
  flush();
  // Los objetos: catálogo, páginas, fuentes y, por cada página, la página y su contenido.
  std::vector<std::string> obj;
  int n = (int)pages.size();
  std::string kids;
  for (int p = 0; p < n; p++) kids += std::to_string(5 + 2 * p) + " 0 R ";
  obj.push_back("<< /Type /Catalog /Pages 2 0 R >>");
  obj.push_back("<< /Type /Pages /Kids [" + kids + "] /Count " + std::to_string(n) + " >>");
  obj.push_back("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>");
  obj.push_back("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>");
  for (int p = 0; p < n; p++) {
    std::string foot;
    {
      std::string s = to_ansi(fmt(tx::RP_PAGE, {std::to_string(p + 1), std::to_string(n)}));
      std::string left = pdf_fit(to_ansi(r.title + "  ·  " + tx::APP + (lic::report_mark().empty() ? "" : "  ·  " + lic::report_mark())), false, 7.5, TW * 0.7);
      foot = "0.58 0.64 0.72 RG 0.5 w " + f(M) + " " + f(M + 10) + " m " + f(M + TW) + " " + f(M + 10) + " l S\n" + "0.39 0.45 0.55 rg BT /F1 7.5 Tf " + f(M) + " " +
             f(M) + " Td " + pdf_str(left) + " Tj ET\n" + "0.39 0.45 0.55 rg BT /F1 7.5 Tf " + f(M + TW - pdf_width(s, false, 7.5)) + " " + f(M) + " Td " +
             pdf_str(s) + " Tj ET\n";
    }
    std::string content = pages[(size_t)p] + foot;
    obj.push_back("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 " + f(PW) + " " + f(PH) + "] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents " +
                  std::to_string(6 + 2 * p) + " 0 R >>");
    obj.push_back("<< /Length " + std::to_string(content.size()) + " >>\nstream\n" + content + "endstream");
  }
  std::string out = "%PDF-1.4\n%\xE2\xE3\xCF\xD3\n";
  std::vector<size_t> at;
  for (size_t i = 0; i < obj.size(); i++) {
    at.push_back(out.size());
    out += std::to_string(i + 1) + " 0 obj\n" + obj[i] + "\nendobj\n";
  }
  size_t xref = out.size();
  out += "xref\n0 " + std::to_string(obj.size() + 1) + "\n0000000000 65535 f \n";
  for (size_t a : at) {
    char b[24];
    std::snprintf(b, sizeof b, "%010zu 00000 n \n", a);
    out += b;
  }
  out += "trailer\n<< /Size " + std::to_string(obj.size() + 1) + " /Root 1 0 R >>\nstartxref\n" + std::to_string(xref) + "\n%%EOF\n";
  return out;
}

// ============================================================ libros de Excel en pestañas
// Un libro con sus hojas y sus celdas, las fórmulas (las de Excel más usadas, también
// en español: SUMA, PROMEDIO…), y leer y guardar xlsx, leer xls (BIFF8) y CSV.

// Una celda: lo que tiene escrito (in) y, si vino de un archivo, el valor guardado.
//   in: «12.5» (número, siempre con punto), «hola» (texto), «'0123» (texto que parece número),
//   «TRUE»/«FALSE» y «=SUM(A1:A3)» (fórmula, con los nombres de Excel en inglés y comas).
struct XCell {
  std::string in, cached;
  // El formato del número: decimales (-1: «General») y si es un porcentaje.
  signed char dp = -1;
  bool pct = false;
};
struct XSheet {
  std::string name;
  std::map<std::pair<int, int>, XCell> cells;   // (fila, columna), desde 0
  std::map<int, int> widths;                     // el ancho de las columnas (px) que no tienen el de siempre
  int rows() const {
    int n = 0;
    for (auto& [k, c] : cells) n = std::max(n, k.first + 1);
    return n;
  }
  int cols() const {
    int n = 0;
    for (auto& [k, c] : cells) n = std::max(n, k.second + 1);
    return n;
  }
  const XCell* at(int r, int c) const {
    auto it = cells.find({r, c});
    return it == cells.end() ? nullptr : &it->second;
  }
};
// Un valor: vacío, número, texto, error («#DIV/0!») o verdadero/falso.
enum XType { XV_EMPTY, XV_NUM, XV_TEXT, XV_ERR, XV_BOOL };
struct XVal {
  XType t = XV_EMPTY;
  double n = 0;
  std::string s;
  static XVal num(double v) { XVal x; x.t = std::isfinite(v) ? XV_NUM : XV_ERR; x.n = v; if (x.t == XV_ERR) x.s = "#NUM!"; return x; }
  static XVal text(const std::string& v) { XVal x; x.t = XV_TEXT; x.s = v; return x; }
  static XVal err(const char* e) { XVal x; x.t = XV_ERR; x.s = e; return x; }
  static XVal boolean(bool b) { XVal x; x.t = XV_BOOL; x.n = b ? 1 : 0; return x; }
};
struct XRange {
  int s = 0, r0 = 0, c0 = 0, r1 = 0, c1 = 0;
};
// «A1» → (fila 0, columna 0); acepta $.
inline bool parse_cell(const std::string& t, size_t& i, int& r, int& c) {
  size_t k = i;
  if (k < t.size() && t[k] == '$') k++;
  int col = 0, nl = 0;
  while (k < t.size() && std::isalpha((unsigned char)t[k]) && nl < 4) { col = col * 26 + (std::toupper((unsigned char)t[k]) - 'A' + 1); k++; nl++; }
  if (nl == 0 || nl > 3) return false;
  if (k < t.size() && t[k] == '$') k++;
  int row = 0, nd = 0;
  while (k < t.size() && std::isdigit((unsigned char)t[k]) && nd < 8) { row = row * 10 + (t[k] - '0'); k++; nd++; }
  if (nd == 0 || row == 0) return false;
  if (k < t.size() && (std::isalnum((unsigned char)t[k]) || t[k] == '_' || t[k] == '(')) return false;
  r = row - 1;
  c = col - 1;
  i = k;
  return true;
}
inline std::string cell_name(int r, int c) { return col_name(c) + std::to_string(r + 1); }
inline std::string range_name(const XRange& x) {
  std::string a = cell_name(x.r0, x.c0);
  return x.r0 == x.r1 && x.c0 == x.c1 ? a : a + ":" + cell_name(x.r1, x.c1);
}
// El nombre de una hoja para una fórmula: entre comillas si hace falta.
inline std::string sheet_ref(const std::string& name) {
  bool plain = !name.empty() && !std::isdigit((unsigned char)name[0]);
  for (unsigned char ch : name)
    if (!(std::isalnum(ch) || ch == '_' || ch >= 0x80)) plain = false;
  if (plain) return name;
  std::string o = "'";
  for (char ch : name) o += ch == '\'' ? std::string("''") : std::string(1, ch);
  return o + "'";
}

// Los nombres en español que se aceptan al escribir, y su nombre de Excel.
inline const std::map<std::string, std::string>& fn_alias() {
  static const std::map<std::string, std::string> m = {
      {"SUMA", "SUM"}, {"PROMEDIO", "AVERAGE"}, {"CONTAR", "COUNT"}, {"CONTARA", "COUNTA"}, {"REDONDEAR", "ROUND"}, {"SI", "IF"},
      {"PRODUCTO", "PRODUCT"}, {"RAIZ", "SQRT"}, {"ENTERO", "INT"}, {"POTENCIA", "POWER"}, {"SUMAPRODUCTO", "SUMPRODUCT"}, {"Y", "AND"},
      {"O", "OR"}, {"NO", "NOT"}, {"CONCATENAR", "CONCATENATE"}, {"VERDADERO", "TRUE"}, {"FALSO", "FALSE"}, {"MAX", "MAX"}, {"MIN", "MIN"},
      {"ABS", "ABS"}, {"REDONDEAR.MAS", "ROUNDUP"}, {"REDONDEAR.MENOS", "ROUNDDOWN"}, {"SUMAR.SI", "SUMIF"}, {"CONTAR.SI", "COUNTIF"}};
  return m;
}
// Una fórmula como la guarda Excel: nombres en inglés, comas entre argumentos y punto
// decimal. Con «;» entre argumentos (como en Excel en español), o con la app en un
// idioma de coma decimal, la coma entre cifras es el decimal.
inline std::string canon_formula(const std::string& f) {
  bool semi = std::string(tx::DECIMAL) == ",";
  {
    bool q = false;
    for (char ch : f) {
      if (ch == '"') q = !q;
      else if (ch == ';' && !q) semi = true;
    }
  }
  std::string o;
  size_t i = 0;
  while (i < f.size()) {
    char ch = f[i];
    if (ch == '"') {
      size_t e = i + 1;
      while (e < f.size()) {
        if (f[e] == '"' && e + 1 < f.size() && f[e + 1] == '"') { e += 2; continue; }
        if (f[e] == '"') break;
        e++;
      }
      o += f.substr(i, e - i + 1);
      i = e + 1;
      continue;
    }
    if (ch == '\'') {   // un nombre de hoja entre comillas
      size_t e = i + 1;
      while (e < f.size()) {
        if (f[e] == '\'' && e + 1 < f.size() && f[e + 1] == '\'') { e += 2; continue; }
        if (f[e] == '\'') break;
        e++;
      }
      o += f.substr(i, e - i + 1);
      i = e + 1;
      continue;
    }
    if (std::isalpha((unsigned char)ch) || ch == '_') {
      size_t e = i;
      while (e < f.size() && (std::isalnum((unsigned char)f[e]) || f[e] == '_' || f[e] == '.' || (unsigned char)f[e] >= 0x80)) e++;
      std::string w = f.substr(i, e - i);
      size_t k = e;
      while (k < f.size() && f[k] == ' ') k++;
      if (k < f.size() && f[k] == '(') {
        std::string u = upper(w);
        auto it = fn_alias().find(u);
        o += it != fn_alias().end() ? it->second : u;
      } else {
        o += w;
      }
      i = e;
      continue;
    }
    if (std::isdigit((unsigned char)ch) || (ch == '.' && i + 1 < f.size() && std::isdigit((unsigned char)f[i + 1]))) {
      size_t e = i;
      while (e < f.size() && (std::isdigit((unsigned char)f[e]) || f[e] == '.' || (semi && f[e] == ',' && e + 1 < f.size() && std::isdigit((unsigned char)f[e + 1])))) e++;
      std::string n = f.substr(i, e - i);
      for (auto& c : n)
        if (c == ',') c = '.';
      o += n;
      i = e;
      continue;
    }
    o += ch == ';' ? ',' : ch;
    i++;
  }
  return o;
}
// Mueve las referencias relativas de una fórmula (sin $) dr filas y dc columnas: para las
// fórmulas compartidas de los xlsx y para copiar y pegar fórmulas.
inline std::string shift_refs(const std::string& f, int dr, int dc) {
  std::string o;
  size_t i = 0;
  while (i < f.size()) {
    char ch = f[i];
    if (ch == '"' || ch == '\'') {
      size_t e = i + 1;
      while (e < f.size() && f[e] != ch) e++;
      o += f.substr(i, e - i + 1);
      i = e + 1;
      continue;
    }
    bool start = i == 0 || !(std::isalnum((unsigned char)f[i - 1]) || f[i - 1] == '_' || f[i - 1] == '.');
    if (start && (ch == '$' || std::isalpha((unsigned char)ch))) {
      size_t k = i;
      bool acol = false, arow = false;
      if (f[k] == '$') { acol = true; k++; }
      size_t ls = k;
      while (k < f.size() && std::isalpha((unsigned char)f[k])) k++;
      size_t le_ = k;
      if (k < f.size() && f[k] == '$') { arow = true; k++; }
      size_t ds = k;
      while (k < f.size() && std::isdigit((unsigned char)f[k])) k++;
      bool ok = le_ > ls && le_ - ls <= 3 && k > ds && !(k < f.size() && (std::isalnum((unsigned char)f[k]) || f[k] == '_' || f[k] == '('));
      if (ok) {
        int col = 0;
        for (size_t q = ls; q < le_; q++) col = col * 26 + (std::toupper((unsigned char)f[q]) - 'A' + 1);
        int row = std::atoi(f.substr(ds, k - ds).c_str());
        if (!acol) col += dc;
        if (!arow) row += dr;
        if (col < 1 || row < 1) o += "#REF!";
        else o += (acol ? "$" : "") + col_name(col - 1) + (arow ? "$" : "") + std::to_string(row);
        i = k;
        continue;
      }
      // una palabra que no es una referencia: entera
      size_t e = i + (ch == '$' ? 1 : 0);
      while (e < f.size() && (std::isalnum((unsigned char)f[e]) || f[e] == '_' || f[e] == '.')) e++;
      o += f.substr(i, e - i);
      i = e;
      continue;
    }
    o += ch;
    i++;
  }
  return o;
}

// Un número como lo enseña Excel en «General»: sin ceros de sobra, con el decimal del idioma.
inline std::string gen_num(double v) {
  if (v == 0) return "0";
  char b[64];
  if (std::fabs(v) < 1e15 && std::fabs(v - std::round(v)) < 1e-9) std::snprintf(b, sizeof b, "%.0f", std::round(v));
  else if (std::fabs(v) >= 1e11 || std::fabs(v) < 1e-9) std::snprintf(b, sizeof b, "%.6g", v);
  else {
    // 10 cifras significativas en total
    int ip = std::fabs(v) >= 1 ? (int)std::floor(std::log10(std::fabs(v))) + 1 : 0;
    std::snprintf(b, sizeof b, "%.*f", std::max(0, 10 - ip), v);
    std::string s = b;
    if (s.find('.') != std::string::npos && s.find('e') == std::string::npos) {
      while (s.back() == '0') s.pop_back();
      if (s.back() == '.') s.pop_back();
    }
    std::snprintf(b, sizeof b, "%s", s.c_str());
  }
  std::string s = b;
  if (s == "-0") s = "0";
  size_t d = s.find('.');
  if (d != std::string::npos) s.replace(d, 1, tx::DECIMAL);
  return s;
}
inline std::string show(const XVal& v) {
  switch (v.t) {
    case XV_NUM: return gen_num(v.n);
    case XV_TEXT: case XV_ERR: return v.s;
    case XV_BOOL: return v.n != 0 ? "TRUE" : "FALSE";
    default: return "";
  }
}
// Lo que enseña una celda, con su formato de número.
inline std::string show_cell(const XVal& v, const XCell* c) {
  if (v.t != XV_NUM || !c || c->dp < 0) return show(v);
  return number(c->pct ? v.n * 100 : v.n, c->dp) + (c->pct ? "%" : "");
}
// Un número escrito tal cual en una celda (con punto: así se guarda).
inline bool plain_num(const std::string& s, double& v) {
  if (s.empty()) return false;
  char* e = nullptr;
  v = std::strtod(s.c_str(), &e);
  return e && *e == 0 && e != s.c_str() && std::isfinite(v);
}

struct Book {
  std::vector<XSheet> sheets;
  // «Establecer precisión de pantalla» de Excel: las fórmulas valen lo que enseñan.
  bool shown_precision = false;
  // Los valores ya calculados (se borran con cada cambio) y las celdas que se están calculando.
  mutable std::map<std::tuple<int, int, int>, XVal> memo;
  mutable std::set<std::tuple<int, int, int>> busy;
  mutable bool fresh = false;
  void changed() const {
    memo.clear();
    fresh = false;
  }
  // Calcula todas las fórmulas por orden (hoja, fila, columna): las que dependen de las
  // filas de arriba (los acumulados) ya las encuentran hechas y no se anidan.
  void ensure() const {
    if (fresh) return;
    fresh = true;
    for (size_t s = 0; s < sheets.size(); s++)
      for (auto& [k, cell] : sheets[s].cells)
        if (!cell.in.empty() && cell.in[0] == '=') value((int)s, k.first, k.second);
  }
  int sheet_index(const std::string& name) const {
    std::string u = fold(name);
    for (size_t i = 0; i < sheets.size(); i++)
      if (fold(sheets[i].name) == u) return (int)i;
    return -1;
  }
  XVal value(int s, int r, int c) const;
  XVal eval_formula(int s, const std::string& f) const;
  // Suma de los números de un rango (los textos y vacíos no cuentan).
  double range_sum(const XRange& x, int* count = nullptr) const {
    double t = 0;
    int n = 0;
    if (x.s < 0 || x.s >= (int)sheets.size()) return 0;
    const XSheet& sh = sheets[(size_t)x.s];
    for (auto& [k, cell] : sh.cells) {
      if (k.first < x.r0 || k.first > x.r1 || k.second < x.c0 || k.second > x.c1) continue;
      XVal v = value(x.s, k.first, k.second);
      if (v.t == XV_NUM) { t += v.n; n++; }
    }
    if (count) *count = n;
    return t;
  }
  std::string unique_sheet_name(const std::string& base) const {
    for (int i = 1;; i++) {
      std::string n = base + std::to_string(i);
      if (sheet_index(n) < 0) return n;
    }
  }
};

// ---- el cálculo de las fórmulas
class XEval {
public:
  const Book& b;
  int sheet;
  const std::string& f;
  size_t i = 0;
  bool semi = false;   // «;» entre argumentos: la coma es el decimal
  XEval(const Book& bk, int s, const std::string& formula) : b(bk), sheet(s), f(formula) {
    bool q = false;
    for (char ch : f) {
      if (ch == '"') q = !q;
      else if (ch == ';' && !q) semi = true;
    }
  }
  void ws() {
    while (i < f.size() && (f[i] == ' ' || f[i] == '\n' || f[i] == '\r' || f[i] == '\t')) i++;
  }
  bool eat(char c) {
    ws();
    if (i < f.size() && f[i] == c) { i++; return true; }
    return false;
  }
  bool at_sep() {
    ws();
    return i < f.size() && (f[i] == ',' || f[i] == ';');
  }
  static double num_of(const XVal& v, bool& bad) {
    if (v.t == XV_NUM || v.t == XV_BOOL) return v.n;
    if (v.t == XV_EMPTY) return 0;
    if (v.t == XV_TEXT) {
      double d;
      if (plain_num(v.s, d) || user_num(v.s, d)) return d;
    }
    bad = true;
    return 0;
  }
  // [hoja!]A1[:B2], A:A o 1:1. false (sin mover i) si no hay una referencia.
  bool ref(XRange& out) {
    size_t keep = i;
    ws();
    int s = sheet;
    size_t k = i;
    if (k < f.size() && f[k] == '\'') {
      std::string name;
      k++;
      while (k < f.size()) {
        if (f[k] == '\'' && k + 1 < f.size() && f[k + 1] == '\'') { name += '\''; k += 2; continue; }
        if (f[k] == '\'') break;
        name += f[k++];
      }
      if (k + 1 >= f.size() || f[k + 1] != '!') { i = keep; return false; }
      s = b.sheet_index(name);
      k += 2;
      if (s < 0) { i = keep; out.s = -1; return false; }
    } else {
      size_t e = k;
      while (e < f.size() && (std::isalnum((unsigned char)f[e]) || f[e] == '_' || f[e] == '.' || (unsigned char)f[e] >= 0x80)) e++;
      if (e < f.size() && f[e] == '!' && e > k) {
        s = b.sheet_index(f.substr(k, e - k));
        if (s < 0) { i = keep; return false; }
        k = e + 1;
      }
    }
    int r0, c0, r1, c1;
    size_t p = k;
    if (parse_cell(f, p, r0, c0)) {
      r1 = r0;
      c1 = c0;
      if (p < f.size() && f[p] == ':') {
        size_t q = p + 1;
        if (!parse_cell(f, q, r1, c1)) { i = keep; return false; }
        p = q;
      }
    } else {
      // columnas enteras (A:B) o filas enteras (1:3)
      auto letters = [&](size_t& q, int& c) {
        if (q < f.size() && f[q] == '$') q++;
        int v = 0, n = 0;
        while (q < f.size() && std::isalpha((unsigned char)f[q]) && n < 4) { v = v * 26 + (std::toupper((unsigned char)f[q]) - 'A' + 1); q++; n++; }
        c = v - 1;
        return n > 0 && n <= 3;
      };
      auto digits = [&](size_t& q, int& r) {
        if (q < f.size() && f[q] == '$') q++;
        int v = 0, n = 0;
        while (q < f.size() && std::isdigit((unsigned char)f[q])) { v = v * 10 + (f[q] - '0'); q++; n++; }
        r = v - 1;
        return n > 0 && v > 0;
      };
      size_t q = p;
      if (letters(q, c0) && q < f.size() && f[q] == ':') {
        q++;
        if (!letters(q, c1) || (q < f.size() && (std::isalnum((unsigned char)f[q]) || f[q] == '('))) { i = keep; return false; }
        r0 = 0;
        r1 = 1048575;
        p = q;
      } else {
        q = p;
        if (digits(q, r0) && q < f.size() && f[q] == ':') {
          q++;
          if (!digits(q, r1) || (q < f.size() && std::isalnum((unsigned char)f[q]))) { i = keep; return false; }
          c0 = 0;
          c1 = 16383;
          p = q;
        } else {
          i = keep;
          return false;
        }
      }
    }
    out.s = s;
    out.r0 = std::min(r0, r1);
    out.r1 = std::max(r0, r1);
    out.c0 = std::min(c0, c1);
    out.c1 = std::max(c0, c1);
    i = p;
    return true;
  }
  // Los valores de un rango (solo las celdas que tienen algo).
  void each(const XRange& x, const std::function<void(const XVal&)>& fn) {
    if (x.s < 0 || x.s >= (int)b.sheets.size()) return;
    for (auto& [k, cell] : b.sheets[(size_t)x.s].cells)
      if (k.first >= x.r0 && k.first <= x.r1 && k.second >= x.c0 && k.second <= x.c1) fn(b.value(x.s, k.first, k.second));
  }
  // Un argumento: un rango (si lo es entero) o una expresión.
  struct Arg {
    bool range = false;
    XRange r;
    XVal v;
  };
  Arg arg() {
    Arg a;
    size_t keep = i;
    XRange r;
    if (ref(r)) {
      ws();
      if (i >= f.size() || f[i] == ',' || f[i] == ';' || f[i] == ')') {
        a.range = !(r.r0 == r.r1 && r.c0 == r.c1);
        if (a.range) a.r = r;
        else { a.r = r; a.v = b.value(r.s, r.r0, r.c0); }
        return a;
      }
      i = keep;
    }
    a.v = expr();
    return a;
  }
  XVal call(const std::string& name0) {
    std::string name = upper(name0);
    auto al = fn_alias().find(name);
    if (al != fn_alias().end()) name = al->second;
    std::vector<Arg> args;
    if (!eat(')')) {
      for (;;) {
        args.push_back(arg());
        if (eat(')')) break;
        if (!at_sep()) return XVal::err("#VALUE!");
        i++;
      }
    }
    // los números de todos los argumentos (como SUMA: los textos de un rango no cuentan)
    auto nums = [&](std::vector<double>& out, int* counta = nullptr) -> const char* {
      for (auto& a : args) {
        if (a.range) {
          const char* e = nullptr;
          each(a.r, [&](const XVal& v) {
            if (v.t == XV_ERR && !e) e = "#ERR";
            if (v.t == XV_NUM) out.push_back(v.n);
            if (counta && v.t != XV_EMPTY) (*counta)++;
          });
          if (e) return e;
        } else {
          if (a.v.t == XV_ERR) return "#ERR";
          if (counta && a.v.t != XV_EMPTY) (*counta)++;
          bool bad = false;
          double d = num_of(a.v, bad);
          if (!bad && a.v.t != XV_EMPTY) out.push_back(d);
        }
      }
      return nullptr;
    };
    auto first_err = [&]() -> XVal {
      for (auto& a : args) {
        if (!a.range && a.v.t == XV_ERR) return a.v;
        if (a.range) {
          XVal found;
          each(a.r, [&](const XVal& v) { if (v.t == XV_ERR && found.t != XV_ERR) found = v; });
          if (found.t == XV_ERR) return found;
        }
      }
      return XVal::err("#VALUE!");
    };
    auto scalar = [&](size_t k, bool& bad) -> double {
      if (k >= args.size()) { bad = true; return 0; }
      if (args[k].range) { bad = true; return 0; }
      return num_of(args[k].v, bad);
    };
    std::vector<double> v;
    if (name == "SUM" || name == "AVERAGE" || name == "MIN" || name == "MAX" || name == "COUNT" || name == "PRODUCT" || name == "COUNTA") {
      int counta = 0;
      if (nums(v, &counta)) return first_err();
      if (name == "SUM") { double t = 0; for (double d : v) t += d; return XVal::num(t); }
      if (name == "COUNT") return XVal::num((double)v.size());
      if (name == "COUNTA") return XVal::num(counta);
      if (name == "PRODUCT") { double t = 1; for (double d : v) t *= d; return XVal::num(v.empty() ? 0 : t); }
      if (v.empty()) return name == "AVERAGE" ? XVal::err("#DIV/0!") : XVal::num(0);
      if (name == "AVERAGE") { double t = 0; for (double d : v) t += d; return XVal::num(t / (double)v.size()); }
      return XVal::num(name == "MIN" ? *std::min_element(v.begin(), v.end()) : *std::max_element(v.begin(), v.end()));
    }
    if (name == "SUMPRODUCT") {
      if (args.empty()) return XVal::err("#VALUE!");
      for (auto& a : args)
        if (!a.range || a.r.r1 - a.r.r0 != args[0].r.r1 - args[0].r.r0 || a.r.c1 - a.r.c0 != args[0].r.c1 - args[0].r.c0) return XVal::err("#VALUE!");
      double t = 0;
      for (int r = 0; r <= args[0].r.r1 - args[0].r.r0 && r < 100000; r++)
        for (int c = 0; c <= args[0].r.c1 - args[0].r.c0; c++) {
          double p = 1;
          for (auto& a : args) {
            XVal x = b.value(a.r.s, a.r.r0 + r, a.r.c0 + c);
            if (x.t == XV_ERR) return x;
            p *= x.t == XV_NUM ? x.n : 0;
          }
          t += p;
        }
      return XVal::num(t);
    }
    if (name == "SUMIF" || name == "COUNTIF") {
      // SUMAR.SI(rango; criterio; [rango_suma]): criterio «>5», «=texto» o un valor.
      if (args.size() < 2 || !args[0].range) return XVal::err("#VALUE!");
      XRange cr = args[0].r;
      std::string crit = args[1].range ? "" : show(args[1].v);
      if (!args[1].range && args[1].v.t == XV_NUM) crit = plain(args[1].v.n, 10);
      std::string op = "=";
      for (const char* o : {">=", "<=", "<>", ">", "<", "="})
        if (starts_with(crit, o)) { op = o; crit = crit.substr(std::strlen(o)); break; }
      double cv = 0;
      bool cnum = plain_num(crit, cv) || user_num(crit, cv);
      auto match = [&](const XVal& x) {
        if (cnum && (x.t == XV_NUM || x.t == XV_BOOL)) {
          double d = x.n;
          if (op == "=") return std::fabs(d - cv) < 1e-12;
          if (op == "<>") return std::fabs(d - cv) >= 1e-12;
          if (op == ">") return d > cv;
          if (op == "<") return d < cv;
          if (op == ">=") return d >= cv;
          return d <= cv;
        }
        std::string s = fold(show(x));
        if (op == "=") return s == fold(crit);
        if (op == "<>") return s != fold(crit);
        return false;
      };
      XRange sr = args.size() > 2 && args[2].range ? args[2].r : cr;
      double t = 0;
      int n = 0;
      for (int r = cr.r0; r <= std::min(cr.r1, cr.r0 + 200000); r++) {
        if (cr.s < 0 || cr.s >= (int)b.sheets.size()) break;
        if (r >= b.sheets[(size_t)cr.s].rows()) break;
        for (int c = cr.c0; c <= std::min(cr.c1, cr.c0 + 500); c++) {
          if (!match(b.value(cr.s, r, c))) continue;
          n++;
          XVal y = b.value(sr.s, sr.r0 + (r - cr.r0), sr.c0 + (c - cr.c0));
          if (y.t == XV_NUM) t += y.n;
        }
      }
      return XVal::num(name == "SUMIF" ? t : n);
    }
    bool bad = false;
    if (name == "ROUND" || name == "ROUNDUP" || name == "ROUNDDOWN") {
      double x = scalar(0, bad), d = args.size() > 1 ? scalar(1, bad) : 0;
      if (bad) return first_err();
      double p = std::pow(10.0, std::floor(d));
      double y = x * p;
      if (name == "ROUND") y = (y >= 0 ? std::floor(y + 0.5 + 1e-9) : -std::floor(-y + 0.5 + 1e-9));
      else if (name == "ROUNDUP") y = y >= 0 ? std::ceil(y - 1e-9) : -std::ceil(-y - 1e-9);
      else y = y >= 0 ? std::floor(y + 1e-9) : -std::floor(-y + 1e-9);
      return XVal::num(y / p);
    }
    if (name == "ABS" || name == "SQRT" || name == "INT") {
      double x = scalar(0, bad);
      if (bad || args.size() != 1) return first_err();
      if (name == "ABS") return XVal::num(std::fabs(x));
      if (name == "INT") return XVal::num(std::floor(x));
      return x < 0 ? XVal::err("#NUM!") : XVal::num(std::sqrt(x));
    }
    if (name == "POWER") {
      double x = scalar(0, bad), y = scalar(1, bad);
      if (bad) return first_err();
      return XVal::num(std::pow(x, y));
    }
    if (name == "IF") {
      if (args.empty() || args[0].range) return XVal::err("#VALUE!");
      if (args[0].v.t == XV_ERR) return args[0].v;
      double c = num_of(args[0].v, bad);
      if (bad) return XVal::err("#VALUE!");
      size_t k = c != 0 ? 1 : 2;
      if (k >= args.size()) return c != 0 ? XVal::boolean(true) : XVal::boolean(false);
      return args[k].range ? XVal::err("#VALUE!") : args[k].v;
    }
    if (name == "AND" || name == "OR") {
      if (nums(v)) return first_err();
      bool r = name == "AND";
      for (double d : v) r = name == "AND" ? (r && d != 0) : (r || d != 0);
      return XVal::boolean(r);
    }
    if (name == "NOT") {
      double x = scalar(0, bad);
      if (bad) return first_err();
      return XVal::boolean(x == 0);
    }
    if (name == "TRUE" || name == "FALSE") return XVal::boolean(name == "TRUE");
    if (name == "CONCATENATE") {
      std::string s;
      for (auto& a : args) {
        if (a.range) return XVal::err("#VALUE!");
        if (a.v.t == XV_ERR) return a.v;
        s += show(a.v);
      }
      return XVal::text(s);
    }
    return XVal::err("#NAME?");
  }
  XVal primary() {
    ws();
    if (i >= f.size()) return XVal::err("#VALUE!");
    char ch = f[i];
    if (ch == '(') {
      i++;
      XVal v = expr();
      if (!eat(')')) return XVal::err("#VALUE!");
      return v;
    }
    if (ch == '"') {
      std::string s;
      i++;
      while (i < f.size()) {
        if (f[i] == '"' && i + 1 < f.size() && f[i + 1] == '"') { s += '"'; i += 2; continue; }
        if (f[i] == '"') break;
        s += f[i++];
      }
      i++;
      return XVal::text(s);
    }
    if (std::isdigit((unsigned char)ch) || (ch == '.' && i + 1 < f.size() && std::isdigit((unsigned char)f[i + 1]))) {
      std::string n;
      while (i < f.size() && (std::isdigit((unsigned char)f[i]) || f[i] == '.' || (semi && f[i] == ',' && i + 1 < f.size() && std::isdigit((unsigned char)f[i + 1])))) {
        n += f[i] == ',' ? '.' : f[i];
        i++;
      }
      if (i < f.size() && (f[i] == 'e' || f[i] == 'E') && i + 1 < f.size() && (std::isdigit((unsigned char)f[i + 1]) || f[i + 1] == '-' || f[i + 1] == '+')) {
        n += f[i++];
        n += f[i++];
        while (i < f.size() && std::isdigit((unsigned char)f[i])) n += f[i++];
      }
      if (i < f.size() && f[i] == '%') { i++; return XVal::num(std::strtod(n.c_str(), nullptr) / 100); }
      return XVal::num(std::strtod(n.c_str(), nullptr));
    }
    if (ch == '#') {   // un error escrito (#REF!)
      size_t e = i;
      while (e < f.size() && (std::isalnum((unsigned char)f[e]) || f[e] == '#' || f[e] == '/' || f[e] == '!' || f[e] == '?')) e++;
      std::string s = f.substr(i, e - i);
      i = e;
      XVal x = XVal::err("#REF!");
      x.s = s;
      return x;
    }
    XRange r;
    if (ref(r)) {
      if (r.r0 != r.r1 || r.c0 != r.c1) return XVal::err("#VALUE!");
      return b.value(r.s, r.r0, r.c0);
    }
    if (std::isalpha((unsigned char)ch) || ch == '_' || (unsigned char)ch >= 0x80) {
      size_t e = i;
      while (e < f.size() && (std::isalnum((unsigned char)f[e]) || f[e] == '_' || f[e] == '.' || (unsigned char)f[e] >= 0x80)) e++;
      std::string w = f.substr(i, e - i);
      i = e;
      if (eat('(')) return call(w);
      std::string u = upper(w);
      if (u == "TRUE" || u == "VERDADERO") return XVal::boolean(true);
      if (u == "FALSE" || u == "FALSO") return XVal::boolean(false);
      return XVal::err("#NAME?");
    }
    return XVal::err("#VALUE!");
  }
  XVal unary() {
    ws();
    if (i < f.size() && (f[i] == '-' || f[i] == '+')) {
      char op = f[i++];
      XVal v = unary();
      if (v.t == XV_ERR) return v;
      bool bad = false;
      double d = num_of(v, bad);
      if (bad) return XVal::err("#VALUE!");
      return XVal::num(op == '-' ? -d : d);
    }
    XVal v = primary();
    ws();
    if (i < f.size() && f[i] == '%') {
      i++;
      bool bad = false;
      double d = num_of(v, bad);
      if (v.t == XV_ERR) return v;
      if (bad) return XVal::err("#VALUE!");
      return XVal::num(d / 100);
    }
    return v;
  }
  XVal arith(const XVal& a, char op, const XVal& b2) {
    if (a.t == XV_ERR) return a;
    if (b2.t == XV_ERR) return b2;
    bool bad = false;
    double x = num_of(a, bad), y = num_of(b2, bad);
    if (bad) return XVal::err("#VALUE!");
    switch (op) {
      case '+': return XVal::num(x + y);
      case '-': return XVal::num(x - y);
      case '*': return XVal::num(x * y);
      case '/': return y == 0 ? XVal::err("#DIV/0!") : XVal::num(x / y);
      default: return XVal::num(std::pow(x, y));
    }
  }
  XVal power() {
    XVal v = unary();
    while (eat('^')) v = arith(v, '^', unary());
    return v;
  }
  XVal term() {
    XVal v = power();
    for (;;) {
      ws();
      if (i < f.size() && (f[i] == '*' || f[i] == '/')) {
        char op = f[i++];
        v = arith(v, op, power());
      } else
        return v;
    }
  }
  XVal sum() {
    XVal v = term();
    for (;;) {
      ws();
      if (i < f.size() && (f[i] == '+' || f[i] == '-')) {
        char op = f[i++];
        v = arith(v, op, term());
      } else
        return v;
    }
  }
  XVal concat() {
    XVal v = sum();
    while (eat('&')) {
      XVal w = sum();
      if (v.t == XV_ERR) continue;
      if (w.t == XV_ERR) { v = w; continue; }
      v = XVal::text(show(v) + show(w));
    }
    return v;
  }
  XVal expr() {
    XVal v = concat();
    for (;;) {
      ws();
      std::string op;
      for (const char* o : {"<=", ">=", "<>", "=", "<", ">"})
        if (f.compare(i, std::strlen(o), o) == 0) { op = o; break; }
      if (op.empty()) return v;
      i += op.size();
      XVal w = concat();
      if (v.t == XV_ERR) continue;
      if (w.t == XV_ERR) { v = w; continue; }
      int c;
      bool bad = false;
      if ((v.t == XV_TEXT) != (w.t == XV_TEXT) && v.t != XV_EMPTY && w.t != XV_EMPTY) c = v.t == XV_TEXT ? 1 : -1;
      else if (v.t == XV_TEXT || w.t == XV_TEXT) {
        std::string a = fold(show(v)), bb = fold(show(w));
        c = a < bb ? -1 : a > bb ? 1 : 0;
      } else {
        double x = num_of(v, bad), y = num_of(w, bad);
        c = std::fabs(x - y) < 1e-12 ? 0 : x < y ? -1 : 1;
      }
      bool r = op == "=" ? c == 0 : op == "<>" ? c != 0 : op == "<" ? c < 0 : op == ">" ? c > 0 : op == "<=" ? c <= 0 : c >= 0;
      v = XVal::boolean(r);
    }
  }
  XVal run() {
    XVal v = expr();
    ws();
    if (i < f.size()) return XVal::err("#VALUE!");
    return v;
  }
};
inline XVal Book::eval_formula(int s, const std::string& f) const {
  XEval e(*this, s, f);
  return e.run();
}
inline XVal Book::value(int s, int r, int c) const {
  if (s < 0 || s >= (int)sheets.size()) return XVal::err("#REF!");
  const XCell* cell = sheets[(size_t)s].at(r, c);
  if (!cell || cell->in.empty()) return XVal();
  if (!fresh && busy.empty()) ensure();
  const std::string& in = cell->in;
  if (in[0] == '\'') return XVal::text(in.substr(1));
  if (in[0] != '=' || in.size() == 1) {
    double v;
    if (plain_num(in, v)) return XVal::num(v);
    if (in == "TRUE" || in == "FALSE") return XVal::boolean(in == "TRUE");
    return XVal::text(in);
  }
  auto key = std::make_tuple(s, r, c);
  auto m = memo.find(key);
  if (m != memo.end()) return m->second;
  if (busy.count(key) || busy.size() > 150) return XVal::err("#CIRC!");   // referencia circular (o demasiado honda)
  busy.insert(key);
  XVal v = eval_formula(s, in.substr(1));
  busy.erase(key);
  // Una función que no conocemos: vale el resultado que guardó Excel.
  if (v.t == XV_ERR && v.s == "#NAME?" && !cell->cached.empty()) {
    double d;
    v = plain_num(cell->cached, d) ? XVal::num(d) : XVal::text(cell->cached);
  }
  if (shown_precision && v.t == XV_NUM && cell->dp >= 0) {
    double p = std::pow(10.0, cell->dp + (cell->pct ? 2 : 0));
    v.n = std::round(v.n * p) / p;
  }
  memo[key] = v;
  return v;
}
// Lo que se escribe en una celda (en el idioma de la app) → lo que se guarda en «in».
inline std::string cell_input(const std::string& typed) {
  std::string t = typed;
  while (!t.empty() && (t.back() == '\n' || t.back() == '\r')) t.pop_back();
  if (t.empty()) return "";
  if (t[0] == '=' && t.size() > 1) return "=" + canon_formula(t.substr(1));
  if (t[0] == '\'') return t;
  std::string u = upper(trim(t));
  if (u == "TRUE" || u == "VERDADERO") return "TRUE";
  if (u == "FALSE" || u == "FALSO") return "FALSE";
  double v;
  std::string tt = trim(t);
  bool looks = !tt.empty() && (std::isdigit((unsigned char)tt[0]) || ((tt[0] == '-' || tt[0] == '+' || tt[0] == ',' || tt[0] == '.') && tt.size() > 1));
  for (unsigned char ch : tt)
    if (!(std::isdigit(ch) || ch == '.' || ch == ',' || ch == '-' || ch == '+' || ch == ' ' || ch == '%' || ch == 'e' || ch == 'E')) looks = false;
  if (looks && user_num(tt, v)) {
    if (tt.back() == '%') v /= 100;
    return plain(v, 12);
  }
  return t;
}
// Una fórmula como se escribe en el idioma de la app: en español, «;» entre argumentos
// y coma decimal (los nombres de las funciones quedan como en Excel en inglés).
inline std::string local_formula(const std::string& f) {
  if (std::string(tx::DECIMAL) != ",") return f;
  std::string o;
  char q = 0;
  for (size_t i = 0; i < f.size(); i++) {
    char ch = f[i];
    if (q) {
      if (ch == q) q = 0;
      o += ch;
      continue;
    }
    if (ch == '"' || ch == '\'') { q = ch; o += ch; continue; }
    if (ch == ',') { o += ';'; continue; }
    bool in_num = ch == '.' && i + 1 < f.size() && std::isdigit((unsigned char)f[i + 1]);
    if (in_num) {
      // Solo el punto de un número, no el de un nombre.
      size_t k = i;
      while (k > 0 && std::isdigit((unsigned char)f[k - 1])) k--;
      bool word = k > 0 && (std::isalpha((unsigned char)f[k - 1]) || f[k - 1] == '_' || f[k - 1] == '$');
      if (!word) { o += ','; continue; }
    }
    o += ch;
  }
  return o;
}
// Lo que se edita de una celda (el número con el decimal del idioma).
inline std::string cell_edit_text(const XCell* c) {
  if (!c) return "";
  if (!c->in.empty() && c->in[0] == '=') return local_formula(c->in);
  double v;
  if (plain_num(c->in, v)) {
    std::string s = plain(v, 12);
    size_t d = s.find('.');
    if (d != std::string::npos) s.replace(d, 1, tx::DECIMAL);
    return s;
  }
  return c->in;
}

// ---- xlsx: leer y escribir el libro entero
// Los decimales de un formato de número de Excel («#,##0.00» → 2; «0%» → 0 y porcentaje);
// -1 si no es un número con decimales fijos (General, fechas, texto).
inline int fmt_decimals(const std::string& code0, bool& pct) {
  std::string code;
  bool q = false;
  for (size_t i = 0; i < code0.size(); i++) {
    char ch = code0[i];
    if (ch == ';' && !q) break;
    if (ch == '"') { q = !q; continue; }
    if (q) continue;
    if (ch == '\\' || ch == '_' || ch == '*') { i++; continue; }
    if (ch == '[') { size_t e = code0.find(']', i); if (e == std::string::npos) break; i = e; continue; }
    code += ch;
  }
  std::string u = upper(code);
  if (u.find("GENERAL") != std::string::npos || u.find('@') != std::string::npos) return -1;
  for (char ch : u)
    if (ch == 'Y' || ch == 'D' || ch == 'H' || ch == 'S' || ch == 'M' || ch == 'E') return -1;
  if (u.find_first_of("0#?") == std::string::npos) return -1;
  pct = u.find('%') != std::string::npos;
  size_t d = u.find('.');
  int n = 0;
  if (d != std::string::npos)
    for (size_t i = d + 1; i < u.size() && (u[i] == '0' || u[i] == '#' || u[i] == '?'); i++) n++;
  return std::min(n, 15);
}
inline int builtin_decimals(int id, bool& pct) {
  pct = id == 9 || id == 10;
  switch (id) {
    case 1: case 3: case 9: case 37: case 38: return 0;
    case 2: case 4: case 10: case 39: case 40: return 2;
    default: return -1;
  }
}
// Las tablas de Excel (Insertar → Tabla): su nombre, dónde está y sus columnas, para
// pasar las referencias estructuradas («Tabla1[[#Esta fila],[PRECIO]]») a celdas.
struct XTable {
  std::string name;
  int sheet = 0, r0 = 0, c0 = 0, r1 = 0, c1 = 0;
  bool header = true, totals = false;
  std::vector<std::string> cols;
};
inline std::string table_refs(const std::string& f, int sheet, int row, const std::vector<XTable>& tables, const std::vector<std::string>& names) {
  if (f.find('[') == std::string::npos || tables.empty()) return f;
  auto col_of = [&](const XTable& t, std::string n) {
    std::string m;
    for (size_t i = 0; i < n.size(); i++) {
      if (n[i] == '\'' && i + 1 < n.size()) i++;
      m += n[i];
    }
    m = upper(trim(m));
    for (size_t i = 0; i < t.cols.size(); i++)
      if (upper(t.cols[i]) == m) return t.c0 + (int)i;
    return -1;
  };
  std::string o;
  size_t i = 0;
  bool q = false;
  while (i < f.size()) {
    char ch = f[i];
    if (ch == '"') { q = !q; o += ch; i++; continue; }
    if (q) { o += ch; i++; continue; }
    // Un nombre de tabla seguido de «[», o «[@…]» sin nombre (la tabla de la celda).
    const XTable* t = nullptr;
    size_t e = i;
    if (std::isalpha((unsigned char)ch) || ch == '_' || ch == '\\') {
      while (e < f.size() && (std::isalnum((unsigned char)f[e]) || f[e] == '_' || f[e] == '.' || f[e] == '\\')) e++;
      std::string w = upper(f.substr(i, e - i));
      bool prev_ok = o.empty() || !(std::isalnum((unsigned char)o.back()) || o.back() == '_' || o.back() == '!' || o.back() == '$');
      for (auto& x : tables)
        if (prev_ok && upper(x.name) == w) t = &x;
      if (!t) { o += f.substr(i, e - i); i = e; continue; }
    } else if (ch == '[') {
      for (auto& x : tables)
        if (x.sheet == sheet && row >= x.r0 && row <= x.r1) t = &x;
      if (!t) { o += ch; i++; continue; }
    } else {
      o += ch;
      i++;
      continue;
    }
    // la parte entre corchetes (con corchetes dentro)
    std::string spec;
    if (e < f.size() && f[e] == '[') {
      int depth = 0;
      size_t k = e;
      for (; k < f.size(); k++) {
        if (f[k] == '\'' && k + 1 < f.size()) { k++; continue; }
        if (f[k] == '[') depth++;
        else if (f[k] == ']' && --depth == 0) break;
      }
      if (k >= f.size()) { o += f.substr(i); break; }
      spec = f.substr(e + 1, k - e - 1);
      e = k + 1;
    }
    // las piezas: «#This Row», «@», «#Data», «#All», «#Headers», «#Totals» y columnas
    std::vector<std::string> parts;
    bool this_row = false, all = false, headers = false, totals = false;
    std::string s2 = spec;
    if (!s2.empty() && s2[0] == '@') { this_row = true; s2 = s2.substr(1); }
    if (s2.find('[') == std::string::npos) {
      if (!s2.empty()) parts.push_back(s2);
    } else {
      for (size_t a = 0; (a = s2.find('[', a)) != std::string::npos;) {
        size_t b = a + 1;
        for (; b < s2.size() && s2[b] != ']'; b++)
          if (s2[b] == '\'' && b + 1 < s2.size()) b++;
        std::string p = s2.substr(a + 1, b - a - 1);
        // «[ColA]:[ColB]»
        if (b + 1 < s2.size() && s2[b + 1] == ':') p += ":";
        parts.push_back(p);
        a = b;
      }
    }
    std::vector<std::string> cols;
    for (auto& p : parts) {
      std::string u = upper(trim(p));
      if (u == "#THIS ROW" || u == "#ESTA FILA" || u == "@") this_row = true;
      else if (u == "#ALL" || u == "#TODO") all = true;
      else if (u == "#HEADERS" || u == "#ENCABEZADOS") headers = true;
      else if (u == "#TOTALS" || u == "#TOTALES") totals = true;
      else if (u == "#DATA" || u == "#DATOS") {}
      else cols.push_back(p);
    }
    int ca = t->c0, cb = t->c1;
    if (!cols.empty()) {
      std::string first = cols.front(), last = cols.back();
      if (!first.empty() && first.back() == ':') first.pop_back();
      if (!last.empty() && last.back() == ':') last.pop_back();
      ca = col_of(*t, first);
      cb = col_of(*t, last);
      if (ca < 0 || cb < 0) { o += f.substr(i, e - i); i = e; continue; }
      if (cb < ca) std::swap(ca, cb);
    }
    int ra = t->r0 + (t->header ? 1 : 0), rb = t->r1 - (t->totals ? 1 : 0);
    if (all) { ra = t->r0; rb = t->r1; }
    if (headers) { ra = rb = t->r0; }
    if (totals) { ra = rb = t->r1; }
    if (this_row) ra = rb = row;
    std::string pre = t->sheet != sheet && t->sheet < (int)names.size() ? sheet_ref(names[(size_t)t->sheet]) + "!" : "";
    std::string ref = cell_name(ra, ca);
    if (ra != rb || ca != cb) ref += ":" + cell_name(rb, cb);
    o += pre + ref;
    i = e;
  }
  return o;
}
inline bool read_book_xlsx(const std::string& raw, Book& bk, std::string& err) {
  std::map<std::string, std::string> f;
  if (!unzip(raw, f)) { err = tx::ERR_XLSX; return false; }
  // los formatos de número de cada estilo (cellXfs)
  std::vector<std::pair<int, bool>> xf_dec;
  {
    const std::string& st = f["xl/styles.xml"];
    std::map<int, std::string> codes;
    for (size_t i = 0; (i = st.find("<numFmt ", i)) != std::string::npos; i++) {
      std::string tag = st.substr(i, st.find('>', i) - i);
      codes[std::atoi(attr(tag, "numFmtId").c_str())] = xml_text(attr(tag, "formatCode"));
    }
    size_t a = st.find("<cellXfs"), b = st.find("</cellXfs>");
    if (a != std::string::npos && b != std::string::npos)
      for (size_t i = a; (i = st.find("<xf", i)) != std::string::npos && i < b; i++) {
        if (st[i + 3] != ' ' && st[i + 3] != '/' && st[i + 3] != '>') continue;
        std::string tag = st.substr(i, st.find('>', i) - i);
        int id = std::atoi(attr(tag, "numFmtId").c_str());
        bool pct = false;
        int d = codes.count(id) ? fmt_decimals(codes[id], pct) : builtin_decimals(id, pct);
        xf_dec.push_back({d, pct});
      }
  }
  std::vector<std::string> shared;
  const std::string& ss = f["xl/sharedStrings.xml"];
  for (size_t i = 0; (i = ss.find("<si", i)) != std::string::npos;) {
    size_t e = ss.find("</si>", i);
    if (e == std::string::npos) break;
    shared.push_back(texts_of(ss.substr(i, e - i)));
    i = e + 5;
  }
  std::map<std::string, std::string> rels;
  {
    const std::string& r = f["xl/_rels/workbook.xml.rels"];
    for (size_t i = 0; (i = r.find("<Relationship ", i)) != std::string::npos; i++) {
      std::string tag = r.substr(i, r.find('>', i) - i);
      std::string t = attr(tag, "Target");
      rels[attr(tag, "Id")] = !t.empty() && t[0] == '/' ? t.substr(1) : "xl/" + t;
    }
  }
  const std::string& wb = f["xl/workbook.xml"];
  std::vector<std::pair<std::string, std::string>> list;   // nombre, archivo
  for (size_t i = 0; (i = wb.find("<sheet ", i)) != std::string::npos; i++) {
    std::string tag = wb.substr(i, wb.find('>', i) - i);
    std::string rid = attr(tag, "r:id");
    if (rid.empty()) {   // otro prefijo para el espacio de nombres
      size_t a = tag.find(":id=\"");
      if (a != std::string::npos) rid = tag.substr(a + 5, tag.find('"', a + 5) - a - 5);
    }
    list.push_back({xml_text(attr(tag, "name")), rels.count(rid) ? rels[rid] : ""});
  }
  if (list.empty()) list.push_back({"Sheet1", "xl/worksheets/sheet1.xml"});
  bk.sheets.clear();
  bk.shown_precision = false;
  {
    size_t a = wb.find("<calcPr");
    if (a != std::string::npos) bk.shown_precision = attr(wb.substr(a, wb.find('>', a) - a), "fullPrecision") == "0";
  }
  std::vector<XTable> tables;
  for (auto& [name, file] : list) {
    auto it = f.find(file);
    if (it == f.end()) continue;   // hojas de gráficos
    XSheet sh;
    sh.name = name;
    const std::string& x = it->second;
    // sus tablas: xl/worksheets/_rels/sheetN.xml.rels → ../tables/tableN.xml
    {
      size_t sl = file.rfind('/');
      std::string dir = file.substr(0, sl + 1), rf = dir + "_rels/" + file.substr(sl + 1) + ".rels";
      const std::string& r = f[rf];
      for (size_t i = 0; (i = r.find("<Relationship ", i)) != std::string::npos; i++) {
        std::string tag = r.substr(i, r.find('>', i) - i);
        if (attr(tag, "Type").find("/table") == std::string::npos) continue;
        std::string t = attr(tag, "Target"), path = dir;
        if (!t.empty() && t[0] == '/') { path = ""; t = t.substr(1); }
        while (t.compare(0, 3, "../") == 0) {
          t = t.substr(3);
          if (!path.empty()) path.pop_back();
          path = path.substr(0, path.rfind('/') + 1);
        }
        const std::string& tx_ = f[path + t];
        size_t ta = tx_.find("<table ");
        if (ta == std::string::npos) continue;
        std::string ttag = tx_.substr(ta, tx_.find('>', ta) - ta);
        XTable tb;
        tb.name = xml_text(attr(ttag, "displayName"));
        if (tb.name.empty()) tb.name = xml_text(attr(ttag, "name"));
        tb.sheet = (int)bk.sheets.size();
        std::string ref = attr(ttag, "ref");
        size_t p = 0;
        if (!parse_cell(ref, p, tb.r0, tb.c0)) continue;
        tb.r1 = tb.r0;
        tb.c1 = tb.c0;
        if (p < ref.size() && ref[p] == ':') { p++; parse_cell(ref, p, tb.r1, tb.c1); }
        tb.header = attr(ttag, "headerRowCount") != "0";
        tb.totals = !attr(ttag, "totalsRowCount").empty() && attr(ttag, "totalsRowCount") != "0";
        for (size_t k = 0; (k = tx_.find("<tableColumn ", k)) != std::string::npos; k++)
          tb.cols.push_back(xml_text(attr(tx_.substr(k, tx_.find('>', k) - k), "name")));
        tables.push_back(tb);
      }
    }
    // los anchos de columna
    for (size_t i = 0; (i = x.find("<col ", i)) != std::string::npos; i++) {
      std::string tag = x.substr(i, x.find('>', i) - i);
      int a = std::atoi(attr(tag, "min").c_str()), b = std::atoi(attr(tag, "max").c_str());
      double w = std::atof(attr(tag, "width").c_str());
      if (a >= 1 && b >= a && b - a < 200 && w > 0) {
        int px = std::max(24, std::min(600, (int)(w * 7 + 5)));
        for (int c = a; c <= b; c++) sh.widths[c - 1] = px;
      }
    }
    std::map<std::string, std::pair<std::string, std::pair<int, int>>> shared_f;   // si → (fórmula, celda de origen)
    size_t i = 0;
    int last_row = -1;
    while ((i = x.find("<row", i)) != std::string::npos) {
      size_t gt = x.find('>', i);
      if (gt == std::string::npos) break;
      std::string rtag = x.substr(i, gt - i);
      int rn = std::atoi(attr(rtag, "r").c_str()) - 1;
      if (rn < 0) rn = last_row + 1;
      last_row = rn;
      if (x[gt - 1] == '/') { i = gt; continue; }
      size_t end = x.find("</row>", gt);
      if (end == std::string::npos) break;
      size_t c = gt;
      int last_col = -1;
      while ((c = x.find("<c", c)) != std::string::npos && c < end) {
        if (x[c + 2] != ' ' && x[c + 2] != '>' && x[c + 2] != '/') { c += 2; continue; }
        size_t cg = x.find('>', c);
        std::string tag = x.substr(c, cg - c);
        int col = last_col + 1;
        std::string r = attr(tag, "r");
        if (!r.empty()) col = col_index(r);
        last_col = col;
        size_t ce = cg;
        std::string t = attr(tag, "t"), v, fx, body;
        bool fshared_dep = false;
        if (x[cg - 1] != '/') {
          ce = x.find("</c>", cg);
          if (ce == std::string::npos) break;
          body = x.substr(cg + 1, ce - cg - 1);
          size_t a = body.find("<v>"), b = body.find("</v>");
          if (a != std::string::npos && b != std::string::npos) v = xml_text(body.substr(a + 3, b - a - 3));
          size_t fa = body.find("<f");
          if (fa != std::string::npos) {
            size_t fg = body.find('>', fa);
            std::string ftag = body.substr(fa, fg - fa);
            if (body[fg - 1] != '/') {
              size_t fe = body.find("</f>", fg);
              if (fe != std::string::npos) fx = xml_text(body.substr(fg + 1, fe - fg - 1));
            }
            if (attr(ftag, "t") == "shared") {
              std::string si = attr(ftag, "si");
              if (!fx.empty()) shared_f[si] = {fx, {rn, col}};
              else if (shared_f.count(si)) {
                auto& [base, at] = shared_f[si];
                fx = shift_refs(base, rn - at.first, col - at.second);
              } else
                fshared_dep = true;
            }
          }
        }
        XCell cell;
        std::string val;
        if (t == "s") {
          size_t k = (size_t)std::atol(v.c_str());
          val = k < shared.size() ? shared[k] : "";
        } else if (t == "inlineStr")
          val = texts_of(body);
        else if (t == "b")
          val = v == "1" ? "TRUE" : "FALSE";
        else
          val = v;
        bool text = t == "s" || t == "inlineStr" || t == "str" || t == "e";
        if (!fx.empty()) {
          cell.in = "=" + fx;
          cell.cached = val;
        } else if (!val.empty()) {
          double d;
          if (text && (plain_num(val, d) || val == "TRUE" || val == "FALSE" || val[0] == '=' || val[0] == '\'')) cell.in = "'" + val;
          else cell.in = val;
          (void)fshared_dep;
        }
        if (!cell.in.empty()) {
          std::string s = attr(tag, "s");
          size_t si = s.empty() ? 0 : (size_t)std::atoi(s.c_str());
          if (si < xf_dec.size()) {
            cell.dp = (signed char)xf_dec[si].first;
            cell.pct = xf_dec[si].second;
          }
          sh.cells[{rn, col}] = cell;
        }
        c = ce + 1;
      }
      i = end;
    }
    bk.sheets.push_back(std::move(sh));
  }
  if (bk.sheets.empty()) { err = tx::ERR_XLSX; return false; }
  if (!tables.empty()) {
    std::vector<std::string> names;
    for (auto& s : bk.sheets) names.push_back(s.name);
    for (size_t s = 0; s < bk.sheets.size(); s++)
      for (auto& [k, c] : bk.sheets[s].cells)
        if (!c.in.empty() && c.in[0] == '=' && c.in.find('[') != std::string::npos) c.in = table_refs(c.in, (int)s, k.first, tables, names);
  }
  bk.changed();
  return true;
}
inline std::string write_book_xlsx(const Book& bk) {
  std::vector<std::pair<std::string, std::string>> files;
  std::string sheets, rels, types;
  // un estilo por cada formato de número que se usa (decimales, porcentaje)
  std::map<std::pair<int, bool>, int> fmts;
  for (auto& sh : bk.sheets)
    for (auto& [k, c] : sh.cells)
      if (c.dp >= 0 && !fmts.count({c.dp, c.pct})) {
        int n = (int)fmts.size() + 1;
        fmts[{c.dp, c.pct}] = n;
      }
  auto style = [&](const XCell& c) -> std::string {
    if (c.dp < 0) return "";
    return "\" s=\"" + std::to_string(fmts[{c.dp, c.pct}]);
  };
  for (size_t s = 0; s < bk.sheets.size(); s++) {
    const XSheet& sh = bk.sheets[s];
    std::string id = std::to_string(s + 1);
    sheets += "<sheet name=\"" + xml_esc(sh.name) + "\" sheetId=\"" + id + "\" r:id=\"rId" + id + "\"/>";
    rels += "<Relationship Id=\"rId" + id + "\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet" + id + ".xml\"/>";
    types += "<Override PartName=\"/xl/worksheets/sheet" + id + ".xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>";
    std::string cols;
    for (auto& [c, px] : sh.widths)
      cols += "<col min=\"" + std::to_string(c + 1) + "\" max=\"" + std::to_string(c + 1) + "\" width=\"" + plain(std::max(1.0, (px - 5) / 7.0), 2) + "\" customWidth=\"1\"/>";
    std::string data;
    int row = -1;
    for (auto& [k, cell] : sh.cells) {
      if (cell.in.empty()) continue;
      if (k.first != row) {
        if (row >= 0) data += "</row>";
        row = k.first;
        data += "<row r=\"" + std::to_string(row + 1) + "\">";
      }
      // r va entre comillas en <c r="…">: el estilo se añade como otro atributo
      std::string r = cell_name(k.first, k.second) + style(cell);
      const std::string& in = cell.in;
      double d;
      if (in[0] == '=' && in.size() > 1) {
        XVal v = bk.value((int)s, k.first, k.second);
        std::string f = "<f>" + xml_esc(in.substr(1)) + "</f>";
        if (v.t == XV_NUM) data += "<c r=\"" + r + "\">" + f + "<v>" + plain(v.n, 12) + "</v></c>";
        else if (v.t == XV_BOOL) data += "<c r=\"" + r + "\" t=\"b\">" + f + "<v>" + (v.n != 0 ? "1" : "0") + "</v></c>";
        else if (v.t == XV_ERR) data += "<c r=\"" + r + "\" t=\"e\">" + f + "<v>" + xml_esc(v.s) + "</v></c>";
        else data += "<c r=\"" + r + "\" t=\"str\">" + f + "<v>" + xml_esc(v.s) + "</v></c>";
      } else if (in[0] != '\'' && plain_num(in, d)) {
        data += "<c r=\"" + r + "\"><v>" + plain(d, 12) + "</v></c>";
      } else if (in == "TRUE" || in == "FALSE") {
        data += "<c r=\"" + r + "\" t=\"b\"><v>" + (in == "TRUE" ? "1" : "0") + "</v></c>";
      } else {
        std::string t = in[0] == '\'' ? in.substr(1) : in;
        data += "<c r=\"" + r + "\" t=\"inlineStr\"><is><t xml:space=\"preserve\">" + xml_esc(t) + "</t></is></c>";
      }
    }
    if (row >= 0) data += "</row>";
    files.push_back({"xl/worksheets/sheet" + id + ".xml",
                     "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">" +
                         (cols.empty() ? "" : "<cols>" + cols + "</cols>") + "<sheetData>" + data + "</sheetData></worksheet>"});
  }
  std::string numfmts, xfs;
  {
    std::vector<std::pair<int, std::pair<int, bool>>> order;
    for (auto& [k, n] : fmts) order.push_back({n, k});
    std::sort(order.begin(), order.end());
    for (auto& [n, k] : order) {
      std::string code = k.first == 0 ? (k.second ? "0" : "#,##0") : (k.second ? "0." : "#,##0.") + std::string((size_t)k.first, '0');
      if (k.second) code += "%";
      numfmts += "<numFmt numFmtId=\"" + std::to_string(163 + n) + "\" formatCode=\"" + xml_esc(code) + "\"/>";
      xfs += "<xf numFmtId=\"" + std::to_string(163 + n) + "\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyNumberFormat=\"1\"/>";
    }
    if (!numfmts.empty()) numfmts = "<numFmts count=\"" + std::to_string(fmts.size()) + "\">" + numfmts + "</numFmts>";
  }
  std::string n = std::to_string(bk.sheets.size() + 1);
  rels += "<Relationship Id=\"rId" + n + "\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/>";
  std::vector<std::pair<std::string, std::string>> out = {
      {"[Content_Types].xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">"
       "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/>"
       "<Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>" +
           types + "<Override PartName=\"/xl/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/></Types>"},
      {"_rels/.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
       "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/></Relationships>"},
      {"xl/workbook.xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" "
       "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"><sheets>" +
           sheets + "</sheets><calcPr calcId=\"191029\" fullCalcOnLoad=\"1\"" + (bk.shown_precision ? " fullPrecision=\"0\"" : "") + "/></workbook>"},
      {"xl/_rels/workbook.xml.rels",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">" + rels +
           "</Relationships>"},
      {"xl/styles.xml",
       "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<styleSheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">" + numfmts +
       "<fonts count=\"1\"><font><sz val=\"11\"/><name val=\"Calibri\"/></font></fonts><fills count=\"2\"><fill><patternFill patternType=\"none\"/></fill>"
       "<fill><patternFill patternType=\"gray125\"/></fill></fills><borders count=\"1\"><border/></borders><cellStyleXfs count=\"1\"><xf/></cellStyleXfs>"
       "<cellXfs count=\"" + std::to_string(fmts.size() + 1) + "\"><xf/>" + xfs + "</cellXfs></styleSheet>"},
  };
  for (auto& x : files) out.push_back(x);
  return zip(out);
}

// ---- xls (Excel 97–2003): el contenedor OLE (CFB) y los registros BIFF8. Se leen los
// valores; de las fórmulas, su resultado.
inline bool cfb_stream(const std::string& d, const std::string& want, std::string& out) {
  if (d.size() < 512 || d.compare(0, 8, "\xD0\xCF\x11\xE0\xA1\xB1\x1A\xE1") != 0) return false;
  auto u32 = [&](size_t at) -> uint32_t { return at + 4 <= d.size() ? le(d, at, 4) : 0xFFFFFFFFu; };
  int shift = (int)le(d, 0x1E, 2), mshift = (int)le(d, 0x20, 2);
  if (shift < 7 || shift > 16 || mshift < 4 || mshift > shift) return false;
  size_t ssz = (size_t)1 << shift, msz = (size_t)1 << mshift;
  uint32_t nfat = u32(0x2C), dir0 = u32(0x30), cutoff = u32(0x38), mfat0 = u32(0x3C), difat0 = u32(0x44), ndifat = u32(0x48);
  auto sector = [&](uint32_t n) -> size_t { return ((size_t)n + 1) << shift; };
  std::vector<uint32_t> fat_secs;
  for (int k = 0; k < 109 && fat_secs.size() < nfat; k++) {
    uint32_t s = u32(0x4C + 4 * (size_t)k);
    if (s >= 0xFFFFFFFA) break;
    fat_secs.push_back(s);
  }
  for (uint32_t s = difat0, guard = 0; s < 0xFFFFFFFA && fat_secs.size() < nfat && guard < ndifat + 1 && guard < 100000; guard++) {
    size_t at = sector(s);
    for (size_t k = 0; k + 1 < ssz / 4 && fat_secs.size() < nfat; k++) {
      uint32_t x = u32(at + 4 * k);
      if (x < 0xFFFFFFFA) fat_secs.push_back(x);
    }
    s = u32(at + ssz - 4);
  }
  std::vector<uint32_t> fat;
  for (uint32_t s : fat_secs) {
    size_t at = sector(s);
    if (at + ssz > d.size()) return false;
    for (size_t k = 0; k < ssz / 4; k++) fat.push_back(u32(at + 4 * k));
  }
  auto chain = [&](uint32_t s, std::string& o) {
    o.clear();
    for (size_t guard = 0; s < 0xFFFFFFFA && guard <= fat.size(); guard++) {
      size_t at = sector(s);
      if (at + ssz > d.size()) return false;
      o.append(d, at, ssz);
      if (s >= fat.size()) return false;
      s = fat[s];
    }
    return true;
  };
  std::string dir;
  if (!chain(dir0, dir)) return false;
  uint32_t root_start = 0xFFFFFFFE, start = 0xFFFFFFFE;
  uint64_t root_size = 0, size = 0;
  bool found = false;
  for (size_t e = 0; e + 128 <= dir.size(); e += 128) {
    int nlen = (int)le(dir, e + 0x40, 2);
    int type = (unsigned char)dir[e + 0x42];
    std::string name;
    for (int k = 0; k + 2 < nlen && k < 64; k += 2) {
      unsigned v = (unsigned)le(dir, e + (size_t)k, 2);
      name += v < 128 ? (char)v : '?';
    }
    if (type == 5) { root_start = (uint32_t)le(dir, e + 0x74, 4); root_size = le(dir, e + 0x78, 4); }
    if (type == 2 && fold(name) == fold(want)) { start = (uint32_t)le(dir, e + 0x74, 4); size = le(dir, e + 0x78, 4); found = true; }
  }
  if (!found) return false;
  if (size < cutoff) {
    std::string ministream, mfat_raw;
    if (!chain(root_start, ministream) || !chain(mfat0, mfat_raw)) return false;
    std::vector<uint32_t> mfat;
    for (size_t k = 0; k + 4 <= mfat_raw.size(); k += 4) mfat.push_back((uint32_t)le(mfat_raw, k, 4));
    out.clear();
    for (uint32_t s = start, guard = 0; s < 0xFFFFFFFA && guard <= mfat.size(); guard++) {
      size_t at = (size_t)s * msz;
      if (at + msz > ministream.size()) return false;
      out.append(ministream, at, msz);
      if (s >= mfat.size()) return false;
      s = mfat[s];
    }
    (void)root_size;
  } else if (!chain(start, out)) {
    return false;
  }
  if (out.size() < size) return false;
  out.resize((size_t)size);
  return true;
}
// Lee bytes de un registro y sus CONTINUE: las cadenas pueden partirse entre ellos.
struct BiffReader {
  std::vector<std::string> segs;
  size_t seg = 0, pos = 0;
  bool ok = true;
  bool more() const { return seg < segs.size() && (pos < segs[seg].size() || seg + 1 < segs.size()); }
  int u8() {
    while (seg < segs.size() && pos >= segs[seg].size()) { seg++; pos = 0; }
    if (seg >= segs.size()) { ok = false; return 0; }
    return (unsigned char)segs[seg][pos++];
  }
  uint32_t un(int n) {
    uint32_t v = 0;
    for (int k = 0; k < n; k++) v |= (uint32_t)u8() << (8 * k);
    return v;
  }
  void skip(size_t n) {
    for (size_t k = 0; k < n && ok; k++) u8();
  }
  // cch caracteres; si el trozo se acaba a medias, el siguiente empieza con su propio byte de opciones.
  std::string chars(size_t cch, bool high) {
    std::string o;
    for (size_t k = 0; k < cch && ok; k++) {
      if (seg < segs.size() && pos >= segs[seg].size()) {
        seg++;
        pos = 0;
        if (seg >= segs.size()) { ok = false; break; }
        high = (u8() & 1) != 0;
      }
      unsigned v = high ? un(2) : (unsigned)u8();
      if (v < 0x80) o += (char)v;
      else if (v < 0x800) { o += (char)(0xC0 | (v >> 6)); o += (char)(0x80 | (v & 0x3F)); }
      else { o += (char)(0xE0 | (v >> 12)); o += (char)(0x80 | ((v >> 6) & 0x3F)); o += (char)(0x80 | (v & 0x3F)); }
    }
    return o;
  }
  // XLUnicodeRichExtendedString (la del SST)
  std::string rich() {
    size_t cch = un(2);
    int flags = u8();
    size_t runs = (flags & 8) ? un(2) : 0, ext = (flags & 4) ? un(4) : 0;
    std::string s = chars(cch, flags & 1);
    skip(runs * 4 + ext);
    return s;
  }
};
inline double rk_value(uint32_t rk) {
  double v;
  if (rk & 2) v = (double)((int32_t)rk >> 2);
  else {
    uint64_t bits = (uint64_t)(rk & 0xFFFFFFFCu) << 32;
    std::memcpy(&v, &bits, 8);
  }
  return (rk & 1) ? v / 100 : v;
}
inline bool read_book_xls(const std::string& raw, Book& bk, std::string& err) {
  std::string w;
  if (!cfb_stream(raw, "Workbook", w)) {
    std::string old;
    err = cfb_stream(raw, "Book", old) ? tx::ERR_XLS_OLD : tx::ERR_XLS;
    return false;
  }
  struct Rec {
    int type;
    std::string data;
    size_t at;
  };
  auto rec_at = [&](size_t at, Rec& r) {
    if (at + 4 > w.size()) return false;
    r.type = (int)le(w, at, 2);
    size_t len = le(w, at + 2, 2);
    if (at + 4 + len > w.size()) return false;
    r.data = w.substr(at + 4, len);
    r.at = at;
    return true;
  };
  auto u16 = [](const std::string& s, size_t at) -> int { return at + 2 <= s.size() ? (int)le(s, at, 2) : 0; };
  auto dbl = [](const std::string& s, size_t at) {
    double v = 0;
    if (at + 8 <= s.size()) std::memcpy(&v, s.data() + at, 8);
    return v;
  };
  // Los datos globales: las hojas y las cadenas compartidas.
  std::vector<std::pair<std::string, uint32_t>> sheets;
  std::vector<std::string> sst;
  size_t at = 0;
  Rec r;
  if (!rec_at(0, r) || r.type != 0x0809 || u16(r.data, 0) != 0x0600) { err = tx::ERR_XLS_OLD; return false; }
  while (rec_at(at, r)) {
    size_t next = at + 4 + r.data.size();
    if (r.type == 0x000A) break;   // EOF de los globales
    if (r.type == 0x0085 && r.data.size() >= 8) {
      uint32_t pos = (uint32_t)le(r.data, 0, 4);
      int dt = (unsigned char)r.data[5];
      size_t cch = (unsigned char)r.data[6];
      bool high = r.data[7] & 1;
      BiffReader br;
      br.segs = {r.data.substr(8)};
      std::string name = br.chars(cch, high);
      if (dt == 0) sheets.push_back({name, pos});
    } else if (r.type == 0x00FC) {
      BiffReader br;
      br.segs.push_back(r.data);
      Rec c;
      while (rec_at(next, c) && c.type == 0x003C) {
        br.segs.push_back(c.data);
        next += 4 + c.data.size();
      }
      br.un(4);
      uint32_t unique = br.un(4);
      for (uint32_t k = 0; k < unique && br.ok && br.more(); k++) sst.push_back(br.rich());
    }
    at = next;
  }
  if (sheets.empty()) { err = tx::ERR_XLS; return false; }
  bk.sheets.clear();
  for (auto& [name, pos] : sheets) {
    XSheet sh;
    sh.name = name;
    size_t p = pos;
    if (!rec_at(p, r) || r.type != 0x0809) continue;
    p += 4 + r.data.size();
    auto put_num = [&](int row, int col, double v) { sh.cells[{row, col}].in = plain(v, 12); };
    auto put_text = [&](int row, int col, const std::string& s) {
      if (s.empty()) return;
      double d;
      sh.cells[{row, col}].in = (plain_num(s, d) || s == "TRUE" || s == "FALSE" || s[0] == '=' || s[0] == '\'') ? "'" + s : s;
    };
    int pending_row = -1, pending_col = -1;
    while (rec_at(p, r)) {
      p += 4 + r.data.size();
      const std::string& x = r.data;
      if (r.type == 0x000A) break;
      int row = u16(x, 0), col = u16(x, 2);
      switch (r.type) {
        case 0x0203: put_num(row, col, dbl(x, 6)); break;                                     // NUMBER
        case 0x027E: if (x.size() >= 10) put_num(row, col, rk_value((uint32_t)le(x, 6, 4))); break;   // RK
        case 0x00BD: {                                                                         // MULRK
          size_t n = (x.size() - 6) / 6;
          for (size_t k = 0; k < n; k++) put_num(row, col + (int)k, rk_value((uint32_t)le(x, 4 + 6 * k + 2, 4)));
          break;
        }
        case 0x00FD: {   // LABELSST
          size_t k = x.size() >= 10 ? le(x, 6, 4) : 0;
          if (k < sst.size()) put_text(row, col, sst[k]);
          break;
        }
        case 0x0204: case 0x00D6: {   // LABEL, RSTRING
          if (x.size() < 9) break;
          BiffReader br;
          br.segs = {x.substr(6)};
          size_t cch = br.un(2);
          int flags = br.u8();
          put_text(row, col, br.chars(cch, flags & 1));
          break;
        }
        case 0x0205: {   // BOOLERR
          if (x.size() < 8) break;
          if (x[7] == 0) sh.cells[{row, col}].in = x[6] ? "TRUE" : "FALSE";
          else put_text(row, col, "#ERR");
          break;
        }
        case 0x0006: {   // FORMULA: su resultado
          if (x.size() < 14) break;
          if ((unsigned char)x[12] == 0xFF && (unsigned char)x[13] == 0xFF) {
            int t = (unsigned char)x[6];
            if (t == 0) { pending_row = row; pending_col = col; }   // el texto viene en el STRING siguiente
            else if (t == 1) sh.cells[{row, col}].in = x[8] ? "TRUE" : "FALSE";
            else if (t == 2) put_text(row, col, "#ERR");
          } else
            put_num(row, col, dbl(x, 6));
          break;
        }
        case 0x0207: {   // STRING (el resultado de texto de la fórmula anterior)
          if (pending_row < 0) break;
          BiffReader br;
          br.segs = {x};
          size_t cch = br.un(2);
          int flags = br.u8();
          put_text(pending_row, pending_col, br.chars(cch, flags & 1));
          pending_row = -1;
          break;
        }
        case 0x007D: {   // COLINFO: anchos
          if (x.size() < 6) break;
          int c0 = u16(x, 0), c1 = u16(x, 2), wd = u16(x, 4);
          for (int c = c0; c <= c1 && c - c0 < 200; c++) sh.widths[c] = std::max(24, std::min(600, wd * 7 / 256 + 5));
          break;
        }
        default: break;
      }
    }
    bk.sheets.push_back(std::move(sh));
  }
  if (bk.sheets.empty()) { err = tx::ERR_XLS; return false; }
  bk.changed();
  return true;
}

// ---- CSV: separado por «;», «,» o tabuladores (el que más haya en la primera línea)
inline char csv_sep(const std::string& raw) {
  std::string first = raw.substr(0, raw.find('\n'));
  int sc = (int)std::count(first.begin(), first.end(), ';'), cc = (int)std::count(first.begin(), first.end(), ','), tc = (int)std::count(first.begin(), first.end(), '\t');
  return tc > sc && tc > cc ? '\t' : sc >= cc && sc > 0 ? ';' : cc > 0 ? ',' : ';';
}
inline bool read_book_csv(const std::string& raw0, Book& bk, const std::string& name, char& sep) {
  std::string raw = raw0;
  if (raw.compare(0, 3, "\xEF\xBB\xBF") == 0) raw = raw.substr(3);
  // Sin BOM y sin ser UTF-8: el CSV de Excel en Windows (Windows-1252).
  bool any = false;
  if (!valid_utf8(raw, any)) raw = decode(raw, "1252");
  sep = csv_sep(raw);
  XSheet sh;
  sh.name = name.empty() ? "Sheet1" : name;
  int row = 0, col = 0;
  std::string cur;
  bool q = false;
  auto put = [&]() {
    if (!cur.empty()) {
      std::string in;
      // «09» o «007»: un código, no un número (como los de capítulos y partidas)
      bool code = cur.size() > 1 && cur[0] == '0' && std::isdigit((unsigned char)cur[1]);
      in = code ? "'" + cur : cell_input(cur);
      if (!in.empty()) sh.cells[{row, col}].in = in;
    }
    cur.clear();
  };
  for (size_t i = 0; i < raw.size(); i++) {
    char ch = raw[i];
    if (q) {
      if (ch == '"' && i + 1 < raw.size() && raw[i + 1] == '"') { cur += '"'; i++; }
      else if (ch == '"') q = false;
      else cur += ch;
    } else if (ch == '"' && cur.empty()) {
      q = true;
    } else if (ch == sep) {
      put();
      col++;
    } else if (ch == '\n') {
      put();
      row++;
      col = 0;
    } else if (ch != '\r') {
      cur += ch;
    }
  }
  put();
  bk.sheets = {sh};
  bk.changed();
  return true;
}
inline std::string write_book_csv(const Book& bk, int s, char sep) {
  std::string o;
  if (s < 0 || s >= (int)bk.sheets.size()) return o;
  const XSheet& sh = bk.sheets[(size_t)s];
  int R = sh.rows(), C = sh.cols();
  for (int r = 0; r < R; r++) {
    for (int c = 0; c < C; c++) {
      if (c) o += sep;
      XVal v = bk.value(s, r, c);
      std::string t = v.t == XV_NUM ? (sep == ';' ? gen_num(v.n) : plain(v.n, 12)) : show(v);
      if (t.find(sep) != std::string::npos || t.find('"') != std::string::npos || t.find('\n') != std::string::npos) {
        std::string e = "\"";
        for (char ch : t) e += ch == '"' ? std::string("\"\"") : std::string(1, ch);
        t = e + "\"";
      }
      o += t;
    }
    o += "\r\n";
  }
  return o;
}
// La suma de «Hoja!B2:B8» en un libro: lo que vale una línea de medición vinculada.
inline bool link_sum(const Book& bk, const std::string& sheet, const std::string& range, double& out) {
  int s = bk.sheet_index(sheet);
  if (s < 0) return false;
  XVal v = bk.eval_formula(s, "SUM(" + range + ")");
  if (v.t != XV_NUM) return false;
  out = v.n;
  return true;
}
// ---- imágenes en pestañas: leer PNG, JPEG, BMP y GIF (con la orientación de las fotos),
// girar, voltear, recortar y cambiar el tamaño, guardar en PNG y JPEG, y el visor con zoom.
inline bool file_exists(const std::string& p) { return !p.empty() && fl_access(p.c_str(), 0) == 0; }
// Los píxeles de una imagen: d = 3 (RGB) o 4 (RGBA), fila a fila.
struct Pic {
  int w = 0, h = 0, d = 3;
  std::vector<unsigned char> px;
  bool empty() const { return w <= 0 || h <= 0; }
  unsigned char* at(int x, int y) { return &px[((size_t)y * (size_t)w + (size_t)x) * (size_t)d]; }
  const unsigned char* at(int x, int y) const { return &px[((size_t)y * (size_t)w + (size_t)x) * (size_t)d]; }
};
inline bool is_image_data(const std::string& raw) {
  return raw.compare(0, 8, "\x89PNG\r\n\x1a\n") == 0 || raw.compare(0, 3, "\xFF\xD8\xFF") == 0 || raw.compare(0, 2, "BM") == 0 || raw.compare(0, 4, "GIF8") == 0;
}
inline bool is_image_ext(const std::string& ext) {
  std::string e = upper(ext);
  return e == "PNG" || e == "JPG" || e == "JPEG" || e == "BMP" || e == "GIF";
}
// De una imagen de FLTK (de 1 a 4 canales) a la nuestra.
inline bool from_fl(Fl_RGB_Image* im, Pic& p) {
  if (!im || im->w() <= 0 || im->h() <= 0 || !im->data() || !im->data()[0]) return false;
  int d = im->d(), ld = im->ld() ? im->ld() : im->w() * d;
  const unsigned char* src = (const unsigned char*)im->data()[0];
  bool alpha = d == 2 || d == 4;
  p.w = im->w();
  p.h = im->h();
  p.d = alpha ? 4 : 3;
  p.px.assign((size_t)p.w * (size_t)p.h * (size_t)p.d, 0);
  for (int y = 0; y < p.h; y++)
    for (int x = 0; x < p.w; x++) {
      const unsigned char* s = src + (size_t)y * (size_t)ld + (size_t)x * (size_t)d;
      unsigned char* o = p.at(x, y);
      if (d <= 2) { o[0] = o[1] = o[2] = s[0]; if (alpha) o[3] = s[1]; }
      else { o[0] = s[0]; o[1] = s[1]; o[2] = s[2]; if (alpha) o[3] = s[3]; }
    }
  return true;
}
// ---- girar y voltear
inline Pic rot_cw(const Pic& a) {
  Pic b;
  b.w = a.h; b.h = a.w; b.d = a.d;
  b.px.resize(a.px.size());
  for (int y = 0; y < a.h; y++)
    for (int x = 0; x < a.w; x++) std::memcpy(b.at(a.h - 1 - y, x), a.at(x, y), (size_t)a.d);
  return b;
}
inline Pic rot_ccw(const Pic& a) {
  Pic b;
  b.w = a.h; b.h = a.w; b.d = a.d;
  b.px.resize(a.px.size());
  for (int y = 0; y < a.h; y++)
    for (int x = 0; x < a.w; x++) std::memcpy(b.at(y, a.w - 1 - x), a.at(x, y), (size_t)a.d);
  return b;
}
inline Pic flip_h(const Pic& a) {
  Pic b = a;
  for (int y = 0; y < a.h; y++)
    for (int x = 0; x < a.w; x++) std::memcpy(b.at(a.w - 1 - x, y), a.at(x, y), (size_t)a.d);
  return b;
}
inline Pic flip_v(const Pic& a) {
  Pic b = a;
  size_t row = (size_t)a.w * (size_t)a.d;
  for (int y = 0; y < a.h; y++) std::memcpy(&b.px[(size_t)(a.h - 1 - y) * row], &a.px[(size_t)y * row], row);
  return b;
}
inline Pic crop(const Pic& a, int x0, int y0, int w, int h) {
  x0 = std::max(0, std::min(x0, a.w - 1));
  y0 = std::max(0, std::min(y0, a.h - 1));
  w = std::max(1, std::min(w, a.w - x0));
  h = std::max(1, std::min(h, a.h - y0));
  Pic b;
  b.w = w; b.h = h; b.d = a.d;
  b.px.resize((size_t)w * (size_t)h * (size_t)a.d);
  for (int y = 0; y < h; y++) std::memcpy(b.at(0, y), a.at(x0, y0 + y), (size_t)w * (size_t)a.d);
  return b;
}
// Cambiar el tamaño: al reducir, la media de los píxeles que caen en cada uno (sin
// dientes de sierra); al ampliar, bilineal.
inline Pic resize(const Pic& a, int w, int h) {
  Pic b;
  b.w = std::max(1, w); b.h = std::max(1, h); b.d = a.d;
  b.px.assign((size_t)b.w * (size_t)b.h * (size_t)b.d, 0);
  double sx = (double)a.w / b.w, sy = (double)a.h / b.h;
  for (int y = 0; y < b.h; y++)
    for (int x = 0; x < b.w; x++) {
      unsigned char* o = b.at(x, y);
      if (sx >= 1 && sy >= 1) {
        int xa = (int)(x * sx), xb = std::max(xa + 1, std::min(a.w, (int)((x + 1) * sx)));
        int ya = (int)(y * sy), yb = std::max(ya + 1, std::min(a.h, (int)((y + 1) * sy)));
        double acc[4] = {0, 0, 0, 0};
        int n = 0;
        for (int yy = ya; yy < yb; yy++)
          for (int xx = xa; xx < xb; xx++, n++)
            for (int k = 0; k < a.d; k++) acc[k] += a.at(xx, yy)[k];
        for (int k = 0; k < a.d; k++) o[k] = (unsigned char)std::lround(acc[k] / n);
      } else {
        double fx = std::max(0.0, (x + 0.5) * sx - 0.5), fy = std::max(0.0, (y + 0.5) * sy - 0.5);
        int x0 = std::min((int)fx, a.w - 1), y0 = std::min((int)fy, a.h - 1), x1 = std::min(x0 + 1, a.w - 1), y1 = std::min(y0 + 1, a.h - 1);
        double tx_ = fx - x0, ty = fy - y0;
        for (int k = 0; k < a.d; k++) {
          double v = a.at(x0, y0)[k] * (1 - tx_) * (1 - ty) + a.at(x1, y0)[k] * tx_ * (1 - ty) + a.at(x0, y1)[k] * (1 - tx_) * ty + a.at(x1, y1)[k] * tx_ * ty;
          o[k] = (unsigned char)std::lround(std::max(0.0, std::min(255.0, v)));
        }
      }
    }
  return b;
}
// La orientación que guarda la cámara en el EXIF de un JPEG (1 = normal … 8).
inline int jpeg_orientation(const std::string& d) {
  size_t i = 2;
  while (i + 4 <= d.size() && (unsigned char)d[i] == 0xFF) {
    int m = (unsigned char)d[i + 1];
    size_t len = ((size_t)(unsigned char)d[i + 2] << 8) | (unsigned char)d[i + 3];
    if (m == 0xDA || len < 2) break;
    if (m == 0xE1 && len > 16 && d.compare(i + 4, 6, std::string("Exif\0\0", 6)) == 0) {
      size_t t = i + 10;
      if (t + 8 > d.size()) break;
      bool le_ = d[t] == 'I';
      auto u16 = [&](size_t at) -> unsigned { return at + 2 > d.size() ? 0 : le_ ? ((unsigned char)d[at] | ((unsigned char)d[at + 1] << 8)) : (((unsigned char)d[at] << 8) | (unsigned char)d[at + 1]); };
      auto u32 = [&](size_t at) -> size_t { return ((size_t)u16(le_ ? at + 2 : at) << 16) | u16(le_ ? at : at + 2); };
      size_t ifd = t + u32(t + 4);
      unsigned n = u16(ifd);
      for (unsigned k = 0; k < n && k < 200; k++) {
        size_t e = ifd + 2 + (size_t)k * 12;
        if (e + 12 > d.size()) break;
        if (u16(e) == 0x0112) {
          unsigned v = u16(e + 8);
          return v >= 1 && v <= 8 ? (int)v : 1;
        }
      }
      break;
    }
    i += 2 + len;
  }
  return 1;
}
inline Pic orient(const Pic& p, int o) {
  switch (o) {
    case 2: return flip_h(p);
    case 3: return flip_v(flip_h(p));
    case 4: return flip_v(p);
    case 5: return flip_h(rot_cw(p));
    case 6: return rot_cw(p);
    case 7: return flip_v(rot_cw(p));
    case 8: return rot_ccw(p);
    default: return p;
  }
}
// Leer una imagen de su contenido (PNG, JPEG, BMP o GIF).
inline bool load_pic(const std::string& raw, Pic& p, std::string& err) {
  const unsigned char* d = (const unsigned char*)raw.data();
  std::unique_ptr<Fl_RGB_Image> im;
  int o = 1;
  if (raw.compare(0, 8, "\x89PNG\r\n\x1a\n") == 0) im.reset(new Fl_PNG_Image("png", d, (int)raw.size()));
  else if (raw.compare(0, 3, "\xFF\xD8\xFF") == 0) { im.reset(new Fl_JPEG_Image("jpeg", d, (int)raw.size())); o = jpeg_orientation(raw); }
  else if (raw.compare(0, 2, "BM") == 0) im.reset(new Fl_BMP_Image("bmp", d, (long)raw.size()));
  else if (raw.compare(0, 4, "GIF8") == 0) {
    Fl_GIF_Image gif("gif", d, raw.size());
    if (gif.fail() || gif.w() <= 0) { err = tx::ERR_IMAGE; return false; }
    im.reset(new Fl_RGB_Image(&gif, FL_WHITE));
  }
  if (!im || im->fail() || !from_fl(im.get(), p)) { err = tx::ERR_IMAGE; return false; }
  if (o != 1) p = orient(p, o);
  return true;
}

// ---- JPEG (línea base, 4:4:4, las tablas de Huffman del estándar), sin librerías
struct JpegWriter {
  std::string out;
  uint32_t acc = 0;
  int nbits = 0;
  void bits(uint32_t v, int n) {
    for (int i = n - 1; i >= 0; i--) {
      acc = (acc << 1) | ((v >> i) & 1);
      if (++nbits == 8) {
        out += (char)acc;
        if ((acc & 0xFF) == 0xFF) out += (char)0;
        acc = 0;
        nbits = 0;
      }
    }
  }
  void flush() {
    while (nbits) bits(1, 1);
  }
};
inline std::string encode_jpeg(const Pic& p, int quality = 90) {
  static const unsigned char ZZ[64] = {0,  1,  8,  16, 9,  2,  3,  10, 17, 24, 32, 25, 18, 11, 4,  5,  12, 19, 26, 33, 40, 48,
                                       41, 34, 27, 20, 13, 6,  7,  14, 21, 28, 35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23,
                                       30, 37, 44, 51, 58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54, 47, 55, 62, 63};
  static const unsigned char QY[64] = {16, 11, 10, 16, 24,  40,  51,  61,  12, 12, 14, 19, 26,  58,  60,  55,  14, 13, 16, 24, 40, 57,
                                       69, 56, 14, 17, 22,  29,  51,  87,  80, 62, 18, 22, 37,  56,  68,  109, 103, 77, 24, 35, 55, 64,
                                       81, 104, 113, 92, 49, 64, 78, 87, 103, 121, 120, 101, 72, 92, 95, 98, 112, 100, 103, 99};
  static const unsigned char QC[64] = {17, 18, 24, 47, 99, 99, 99, 99, 18, 21, 26, 66, 99, 99, 99, 99, 24, 26, 56, 99, 99, 99,
                                       99, 99, 47, 66, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
                                       99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99};
  static const unsigned char DCY_B[16] = {0, 1, 5, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0};
  static const unsigned char DCC_B[16] = {0, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0};
  static const unsigned char DC_V[12] = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11};
  static const unsigned char ACY_B[16] = {0, 2, 1, 3, 3, 2, 4, 3, 5, 5, 4, 4, 0, 0, 1, 0x7d};
  static const unsigned char ACY_V[162] = {
      0x01, 0x02, 0x03, 0x00, 0x04, 0x11, 0x05, 0x12, 0x21, 0x31, 0x41, 0x06, 0x13, 0x51, 0x61, 0x07, 0x22, 0x71, 0x14, 0x32, 0x81, 0x91, 0xa1, 0x08,
      0x23, 0x42, 0xb1, 0xc1, 0x15, 0x52, 0xd1, 0xf0, 0x24, 0x33, 0x62, 0x72, 0x82, 0x09, 0x0a, 0x16, 0x17, 0x18, 0x19, 0x1a, 0x25, 0x26, 0x27, 0x28,
      0x29, 0x2a, 0x34, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3a, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49, 0x4a, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58, 0x59,
      0x5a, 0x63, 0x64, 0x65, 0x66, 0x67, 0x68, 0x69, 0x6a, 0x73, 0x74, 0x75, 0x76, 0x77, 0x78, 0x79, 0x7a, 0x83, 0x84, 0x85, 0x86, 0x87, 0x88, 0x89,
      0x8a, 0x92, 0x93, 0x94, 0x95, 0x96, 0x97, 0x98, 0x99, 0x9a, 0xa2, 0xa3, 0xa4, 0xa5, 0xa6, 0xa7, 0xa8, 0xa9, 0xaa, 0xb2, 0xb3, 0xb4, 0xb5, 0xb6,
      0xb7, 0xb8, 0xb9, 0xba, 0xc2, 0xc3, 0xc4, 0xc5, 0xc6, 0xc7, 0xc8, 0xc9, 0xca, 0xd2, 0xd3, 0xd4, 0xd5, 0xd6, 0xd7, 0xd8, 0xd9, 0xda, 0xe1, 0xe2,
      0xe3, 0xe4, 0xe5, 0xe6, 0xe7, 0xe8, 0xe9, 0xea, 0xf1, 0xf2, 0xf3, 0xf4, 0xf5, 0xf6, 0xf7, 0xf8, 0xf9, 0xfa};
  static const unsigned char ACC_B[16] = {0, 2, 1, 2, 4, 4, 3, 4, 7, 5, 4, 4, 0, 1, 2, 0x77};
  static const unsigned char ACC_V[162] = {
      0x00, 0x01, 0x02, 0x03, 0x11, 0x04, 0x05, 0x21, 0x31, 0x06, 0x12, 0x41, 0x51, 0x07, 0x61, 0x71, 0x13, 0x22, 0x32, 0x81, 0x08, 0x14, 0x42, 0x91,
      0xa1, 0xb1, 0xc1, 0x09, 0x23, 0x33, 0x52, 0xf0, 0x15, 0x62, 0x72, 0xd1, 0x0a, 0x16, 0x24, 0x34, 0xe1, 0x25, 0xf1, 0x17, 0x18, 0x19, 0x1a, 0x26,
      0x27, 0x28, 0x29, 0x2a, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3a, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49, 0x4a, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58,
      0x59, 0x5a, 0x63, 0x64, 0x65, 0x66, 0x67, 0x68, 0x69, 0x6a, 0x73, 0x74, 0x75, 0x76, 0x77, 0x78, 0x79, 0x7a, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87,
      0x88, 0x89, 0x8a, 0x92, 0x93, 0x94, 0x95, 0x96, 0x97, 0x98, 0x99, 0x9a, 0xa2, 0xa3, 0xa4, 0xa5, 0xa6, 0xa7, 0xa8, 0xa9, 0xaa, 0xb2, 0xb3, 0xb4,
      0xb5, 0xb6, 0xb7, 0xb8, 0xb9, 0xba, 0xc2, 0xc3, 0xc4, 0xc5, 0xc6, 0xc7, 0xc8, 0xc9, 0xca, 0xd2, 0xd3, 0xd4, 0xd5, 0xd6, 0xd7, 0xd8, 0xd9, 0xda,
      0xe2, 0xe3, 0xe4, 0xe5, 0xe6, 0xe7, 0xe8, 0xe9, 0xea, 0xf2, 0xf3, 0xf4, 0xf5, 0xf6, 0xf7, 0xf8, 0xf9, 0xfa};
  struct Huff {
    uint16_t code[256] = {};
    uint8_t len[256] = {};
    void build(const unsigned char* b, const unsigned char* v) {
      int c = 0, k = 0;
      for (int l = 1; l <= 16; l++) {
        for (int i = 0; i < b[l - 1]; i++, k++) {
          code[v[k]] = (uint16_t)c++;
          len[v[k]] = (uint8_t)l;
        }
        c <<= 1;
      }
    }
  };
  Huff dcy, dcc, acy, acc;
  dcy.build(DCY_B, DC_V);
  dcc.build(DCC_B, DC_V);
  acy.build(ACY_B, ACY_V);
  acc.build(ACC_B, ACC_V);
  quality = std::max(1, std::min(100, quality));
  int scale = quality < 50 ? 5000 / quality : 200 - quality * 2;
  unsigned char qy[64], qc[64];   // en orden natural
  for (int i = 0; i < 64; i++) {
    qy[i] = (unsigned char)std::max(1, std::min(255, (QY[i] * scale + 50) / 100));
    qc[i] = (unsigned char)std::max(1, std::min(255, (QC[i] * scale + 50) / 100));
  }
  std::string o;
  auto u8 = [&](int v) { o += (char)(v & 0xFF); };
  auto u16 = [&](int v) { u8(v >> 8); u8(v); };
  u16(0xFFD8);
  u16(0xFFE0); u16(16); o += std::string("JFIF\0", 5); u8(1); u8(1); u8(0); u16(1); u16(1); u8(0); u8(0);
  u16(0xFFDB); u16(2 + 2 * 65);
  u8(0); for (int i = 0; i < 64; i++) u8(qy[ZZ[i]]);
  u8(1); for (int i = 0; i < 64; i++) u8(qc[ZZ[i]]);
  u16(0xFFC0); u16(17); u8(8); u16(p.h); u16(p.w); u8(3);
  u8(1); u8(0x11); u8(0); u8(2); u8(0x11); u8(1); u8(3); u8(0x11); u8(1);
  auto dht = [&](int cls, const unsigned char* b, const unsigned char* v, int n) {
    u16(0xFFC4); u16(2 + 1 + 16 + n); u8(cls);
    for (int i = 0; i < 16; i++) u8(b[i]);
    for (int i = 0; i < n; i++) u8(v[i]);
  };
  dht(0x00, DCY_B, DC_V, 12); dht(0x10, ACY_B, ACY_V, 162); dht(0x01, DCC_B, DC_V, 12); dht(0x11, ACC_B, ACC_V, 162);
  u16(0xFFDA); u16(12); u8(3); u8(1); u8(0x00); u8(2); u8(0x11); u8(3); u8(0x11); u8(0); u8(63); u8(0);
  // la DCT con su tabla de cosenos
  static double C[8][8];
  static bool ready = false;
  if (!ready) {
    for (int u = 0; u < 8; u++)
      for (int x = 0; x < 8; x++) C[u][x] = (u == 0 ? std::sqrt(0.125) : 0.5) * std::cos((2 * x + 1) * u * 3.14159265358979323846 / 16);
    ready = true;
  }
  JpegWriter wr;
  int prev[3] = {0, 0, 0};
  auto cat = [](int v) { int a = v < 0 ? -v : v, n = 0; while (a) { n++; a >>= 1; } return n; };
  auto block = [&](const double* f, const unsigned char* q, const Huff& dc, const Huff& ac, int& pdc) {
    double t[64], F[64];
    for (int y = 0; y < 8; y++)
      for (int u = 0; u < 8; u++) {
        double s = 0;
        for (int x = 0; x < 8; x++) s += C[u][x] * f[y * 8 + x];
        t[y * 8 + u] = s;
      }
    for (int v = 0; v < 8; v++)
      for (int u = 0; u < 8; u++) {
        double s = 0;
        for (int y = 0; y < 8; y++) s += C[v][y] * t[y * 8 + u];
        F[v * 8 + u] = s;
      }
    int z[64];
    for (int i = 0; i < 64; i++) z[i] = (int)std::lround(F[ZZ[i]] / q[ZZ[i]]);
    int diff = z[0] - pdc;
    pdc = z[0];
    int n = cat(diff);
    wr.bits(dc.code[n], dc.len[n]);
    if (n) wr.bits((uint32_t)(diff < 0 ? diff - 1 : diff) & ((1u << n) - 1), n);
    int run = 0, last = 63;
    while (last > 0 && z[last] == 0) last--;
    for (int i = 1; i <= last; i++) {
      if (z[i] == 0) { run++; continue; }
      while (run > 15) { wr.bits(ac.code[0xF0], ac.len[0xF0]); run -= 16; }
      int c = cat(z[i]);
      int sym = (run << 4) | c;
      wr.bits(ac.code[sym], ac.len[sym]);
      wr.bits((uint32_t)(z[i] < 0 ? z[i] - 1 : z[i]) & ((1u << c) - 1), c);
      run = 0;
    }
    if (last < 63) wr.bits(ac.code[0x00], ac.len[0x00]);
  };
  for (int by = 0; by < p.h; by += 8)
    for (int bx = 0; bx < p.w; bx += 8) {
      double Y[64], Cb[64], Cr[64];
      for (int y = 0; y < 8; y++)
        for (int x = 0; x < 8; x++) {
          const unsigned char* s = p.at(std::min(bx + x, p.w - 1), std::min(by + y, p.h - 1));
          double r = s[0], g = s[1], b = s[2];
          if (p.d == 4) {   // la transparencia, sobre blanco
            double a = s[3] / 255.0;
            r = r * a + 255 * (1 - a); g = g * a + 255 * (1 - a); b = b * a + 255 * (1 - a);
          }
          Y[y * 8 + x] = 0.299 * r + 0.587 * g + 0.114 * b - 128;
          Cb[y * 8 + x] = -0.168736 * r - 0.331264 * g + 0.5 * b;
          Cr[y * 8 + x] = 0.5 * r - 0.418688 * g - 0.081312 * b;
        }
      block(Y, qy, dcy, acy, prev[0]);
      block(Cb, qc, dcc, acc, prev[1]);
      block(Cr, qc, dcc, acc, prev[2]);
    }
  wr.flush();
  o += wr.out;
  u16(0xFFD9);
  return o;
}
// Guardar: JPEG por la extensión (.jpg, .jpeg); todo lo demás, PNG.
inline bool save_pic(const Pic& p, const std::string& path) {
  std::string e = upper(ext_of(path));
  if (e == "JPG" || e == "JPEG") return write_file(path, encode_jpeg(p, 90));
  return fl_write_png(path.c_str(), p.px.data(), p.w, p.h, p.d) == 0;
}
// DMS_BUDGET_IMGCONV=entrada|salida: leer una imagen y guardarla (para probar con fotos de verdad).
inline int img_convert(const std::string& spec) {
  size_t bar = spec.find('|');
  std::string in = spec.substr(0, bar), out = bar == std::string::npos ? "" : spec.substr(bar + 1), raw, err;
  Pic p;
  if (!read_file(in, raw) || !load_pic(raw, p, err)) { std::printf("error: %s\n", err.c_str()); return 1; }
  bool ok = save_pic(p, out);
  std::printf("%s %d x %d d%d -> %s %s\n", in.c_str(), p.w, p.h, p.d, out.c_str(), ok ? "ok" : "error");
  return ok ? 0 : 1;
}
// ---- PDF: leer el archivo (objetos, también los de los flujos de objetos de PDF 1.5),
// sus páginas, las fuentes (ToUnicode, anchos) y el contenido de cada página, para
// sacar su texto y dibujarla. Sin librerías.

// Un valor de PDF: número, nombre, cadena, lista, diccionario, referencia u operador.
struct PV {
  enum T { NUL, NUM, BOOL, NAME, STR, ARR, DICT, REF, OP } t = NUL;
  double n = 0;
  std::string s;   // nombre (sin «/»), cadena (sus bytes) u operador
  std::vector<PV> a;
  std::map<std::string, PV> d;
  int ref = 0;
  const PV* get(const std::string& k) const {
    auto it = d.find(k);
    return it == d.end() ? nullptr : &it->second;
  }
  bool is(T x) const { return t == x; }
};
struct PdfLex {
  const std::string& s;
  size_t i;
  PdfLex(const std::string& src, size_t at = 0) : s(src), i(at) {}
  static bool white(char c) { return c == ' ' || c == '\n' || c == '\r' || c == '\t' || c == '\f' || c == 0; }
  static bool delim(char c) { return c == '(' || c == ')' || c == '<' || c == '>' || c == '[' || c == ']' || c == '{' || c == '}' || c == '/' || c == '%'; }
  void ws() {
    while (i < s.size()) {
      if (white(s[i])) i++;
      else if (s[i] == '%') { while (i < s.size() && s[i] != '\n' && s[i] != '\r') i++; }
      else break;
    }
  }
  bool eof() { ws(); return i >= s.size(); }
  std::string word() {
    size_t a = i;
    while (i < s.size() && !white(s[i]) && !delim(s[i])) i++;
    return s.substr(a, i - a);
  }
  // Un valor; con refs, «12 0 R» es una referencia (en el contenido de las páginas no hay).
  PV value(bool refs = true) {
    ws();
    PV v;
    if (i >= s.size()) return v;
    char c = s[i];
    if (c == '/') {
      i++;
      std::string w = word(), o;
      for (size_t k = 0; k < w.size(); k++) {
        if (w[k] == '#' && k + 2 < w.size()) { o += (char)std::strtol(w.substr(k + 1, 2).c_str(), nullptr, 16); k += 2; }
        else o += w[k];
      }
      v.t = PV::NAME;
      v.s = o;
      return v;
    }
    if (c == '(') {
      i++;
      int depth = 1;
      std::string o;
      while (i < s.size()) {
        char ch = s[i++];
        if (ch == '\\' && i < s.size()) {
          char e = s[i++];
          switch (e) {
            case 'n': o += '\n'; break;
            case 'r': o += '\r'; break;
            case 't': o += '\t'; break;
            case 'b': o += '\b'; break;
            case 'f': o += '\f'; break;
            case '\r': if (i < s.size() && s[i] == '\n') i++; break;
            case '\n': break;
            default:
              if (e >= '0' && e <= '7') {
                int val = e - '0';
                for (int k = 0; k < 2 && i < s.size() && s[i] >= '0' && s[i] <= '7'; k++) val = val * 8 + (s[i++] - '0');
                o += (char)val;
              } else o += e;
          }
          continue;
        }
        if (ch == '(') depth++;
        if (ch == ')' && --depth == 0) break;
        o += ch;
      }
      v.t = PV::STR;
      v.s = o;
      return v;
    }
    if (c == '<' && i + 1 < s.size() && s[i + 1] == '<') {
      i += 2;
      v.t = PV::DICT;
      while (true) {
        ws();
        if (i >= s.size()) break;
        if (s[i] == '>' && i + 1 < s.size() && s[i + 1] == '>') { i += 2; break; }
        PV k = value(refs);
        if (k.t != PV::NAME) { if (k.t == PV::NUL) break; continue; }
        v.d[k.s] = value(refs);
      }
      return v;
    }
    if (c == '<') {
      i++;
      std::string h;
      while (i < s.size() && s[i] != '>') {
        if (std::isxdigit((unsigned char)s[i])) h += s[i];
        i++;
      }
      i++;
      if (h.size() % 2) h += '0';
      v.t = PV::STR;
      for (size_t k = 0; k < h.size(); k += 2) v.s += (char)std::strtol(h.substr(k, 2).c_str(), nullptr, 16);
      return v;
    }
    if (c == '[') {
      i++;
      v.t = PV::ARR;
      while (true) {
        ws();
        if (i >= s.size()) break;
        if (s[i] == ']') { i++; break; }
        size_t before = i;
        v.a.push_back(value(refs));
        if (i == before) i++;
      }
      return v;
    }
    if (c == ']' || c == '>' || c == ')' || c == '{' || c == '}') {
      i++;
      v.t = PV::OP;
      v.s = std::string(1, c);
      return v;
    }
    std::string w = word();
    if (w.empty()) { i++; return v; }
    char* e = nullptr;
    double num = std::strtod(w.c_str(), &e);
    if (e && *e == 0 && (std::isdigit((unsigned char)w[0]) || w[0] == '-' || w[0] == '+' || w[0] == '.')) {
      v.t = PV::NUM;
      v.n = num;
      if (refs) {   // «n g R»
        size_t keep = i;
        ws();
        std::string g = word();
        ws();
        if (!g.empty() && std::isdigit((unsigned char)g[0]) && i < s.size() && s[i] == 'R' && (i + 1 >= s.size() || white(s[i + 1]) || delim(s[i + 1]))) {
          i++;
          v.t = PV::REF;
          v.ref = (int)num;
          return v;
        }
        i = keep;
      }
      return v;
    }
    if (w == "true" || w == "false") { v.t = PV::BOOL; v.n = w == "true"; return v; }
    if (w == "null") return v;
    v.t = PV::OP;
    v.s = w;
    return v;
  }
};
// zlib (FlateDecode): 2 bytes de cabecera y deflate; si se corta, lo que haya salido.
inline std::string pdf_inflate(const std::string& z) {
  if (z.size() < 3) return "";
  size_t at = ((unsigned char)z[0] & 0x0F) == 8 ? 2 : 0;
  Inflate f((const unsigned char*)z.data() + at, z.size() - at);
  f.run();
  return f.out;
}
// ASCII85Decode: 5 caracteres por 4 bytes, «z» por cuatro ceros, hasta «~>».
inline std::string a85_decode(const std::string& in) {
  std::string out;
  unsigned long long v = 0;
  int n = 0;
  for (size_t k = 0; k < in.size(); k++) {
    char c = in[k];
    if (c == '~') break;
    if (c == 'z' && n == 0) { out.append(4, '\0'); continue; }
    if (c < '!' || c > 'u') continue;
    v = v * 85 + (unsigned)(c - '!');
    if (++n == 5) {
      for (int b = 3; b >= 0; b--) out += (char)((v >> (8 * b)) & 0xFF);
      v = 0;
      n = 0;
    }
  }
  if (n > 1) {
    for (int k = n; k < 5; k++) v = v * 85 + 84;
    for (int b = 3; b >= 5 - n; b--) out += (char)((v >> (8 * b)) & 0xFF);
  }
  return out;
}
// LZWDecode (los PDF antiguos): códigos de 9 a 12 bits, con EarlyChange.
inline std::string lzw_decode(const std::string& in, int early = 1) {
  std::string out, prev;
  std::vector<std::string> dict;
  auto reset = [&]() {
    dict.clear();
    for (int k = 0; k < 256; k++) dict.push_back(std::string(1, (char)k));
    dict.push_back("");
    dict.push_back("");
  };
  reset();
  int bits = 9;
  unsigned long buf = 0;
  int nb = 0;
  for (size_t k = 0; k < in.size(); k++) {
    buf = (buf << 8) | (unsigned char)in[k];
    nb += 8;
    while (nb >= bits) {
      unsigned code = (unsigned)((buf >> (nb - bits)) & ((1u << bits) - 1));
      nb -= bits;
      if (code == 256) { reset(); bits = 9; prev.clear(); continue; }
      if (code == 257) return out;
      std::string e;
      if (code < dict.size()) e = dict[code];
      else if (code == dict.size() && !prev.empty()) e = prev + prev[0];
      else return out;
      out += e;
      if (!prev.empty() && dict.size() < 4096) dict.push_back(prev + e[0]);
      prev = e;
      if (dict.size() + (size_t)early >= (1u << bits) && bits < 12) bits++;
    }
  }
  return out;
}
// Los predictores PNG de FlateDecode (/DecodeParms << /Predictor 12 /Columns n >>).
inline std::string png_unpredict(const std::string& d, int columns, int colors, int bpc) {
  int bpp = std::max(1, colors * bpc / 8);
  size_t row = (size_t)((columns * colors * bpc + 7) / 8);
  std::string out, prev(row, '\0');
  for (size_t at = 0; at + 1 + row <= d.size() + 0 && at < d.size(); at += row + 1) {
    int ft = (unsigned char)d[at];
    std::string cur = d.substr(at + 1, row);
    cur.resize(row, '\0');
    for (size_t x = 0; x < row; x++) {
      int a = x >= (size_t)bpp ? (unsigned char)cur[x - (size_t)bpp] : 0, b = (unsigned char)prev[x], c = x >= (size_t)bpp ? (unsigned char)prev[x - (size_t)bpp] : 0;
      int v = (unsigned char)cur[x];
      if (ft == 1) v += a;
      else if (ft == 2) v += b;
      else if (ft == 3) v += (a + b) / 2;
      else if (ft == 4) {
        int p = a + b - c, pa = std::abs(p - a), pb = std::abs(p - b), pc = std::abs(p - c);
        v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
      }
      cur[x] = (char)v;
    }
    out += cur;
    prev = cur;
  }
  return out;
}

// Un texto de la página con su sitio (en puntos, origen abajo a la izquierda).
struct PdfRun {
  double x = 0, y = 0, w = 0, size = 0;
  std::string text;
};
struct PdfFont {
  bool two = false;                          // códigos de 2 bytes (Type0)
  std::map<unsigned, std::string> uni;       // ToUnicode o Differences
  std::map<unsigned, double> widths;         // en milésimas
  double dw = 1000, missing = 0;
  bool has_widths = false, bold = false, italic = false, serif = false, mono = false;
};

class Pdf {
public:
  std::string raw;
  std::map<int, size_t> at;                  // objeto → dónde empieza su valor
  std::map<int, std::pair<int, int>> in_stm; // objeto → (flujo de objetos, índice)
  std::map<int, PV> cache;
  std::map<int, std::string> stm_text;       // los flujos de objetos ya descomprimidos
  std::vector<int> pages;
  bool encrypted = false;
  std::map<int, PdfFont> fonts;

  bool load(const std::string& data, std::string& err) {
    raw = data;
    if (raw.compare(0, 5, "%PDF-") != 0 && raw.find("%PDF-") > 1024) { err = tx::ERR_PDF; return false; }
    // Todos los «n g obj» del archivo (los de después mandan: son las actualizaciones).
    for (size_t p = 0; (p = raw.find("obj", p)) != std::string::npos; p += 3) {
      if (p + 3 < raw.size() && !PdfLex::white(raw[p + 3]) && !PdfLex::delim(raw[p + 3])) continue;
      size_t k = p;
      while (k > 0 && PdfLex::white(raw[k - 1])) k--;
      size_t g1 = k;
      while (k > 0 && std::isdigit((unsigned char)raw[k - 1])) k--;
      if (k == g1) continue;
      while (k > 0 && PdfLex::white(raw[k - 1])) k--;
      size_t n1 = k;
      while (k > 0 && std::isdigit((unsigned char)raw[k - 1])) k--;
      if (k == n1 || n1 - k > 9) continue;
      if (k > 0 && !PdfLex::white(raw[k - 1]) && !PdfLex::delim(raw[k - 1])) continue;
      at[std::atoi(raw.substr(k, n1 - k).c_str())] = p + 3;
    }
    // Los objetos dentro de los flujos de objetos (PDF 1.5).
    std::vector<int> nums;
    for (auto& kv : at) nums.push_back(kv.first);
    for (int n : nums) {
      PV o = obj(n);
      const PV* ty = o.get("Type");
      if (ty && ty->s == "ObjStm") {
        std::string d = stream(n);
        int cnt = (int)num(o.get("N")), first = (int)num(o.get("First"));
        PdfLex lx(d);
        for (int k = 0; k < cnt; k++) {
          PV a = lx.value(false), b = lx.value(false);
          int on = (int)a.n;
          if (!at.count(on) && !in_stm.count(on)) in_stm[on] = {n, k};
          (void)b;
        }
        stm_text[n] = d;
        (void)first;
      }
      if (ty && ty->s == "XRef" && o.get("Encrypt")) encrypted = true;
    }
    if (raw.find("/Encrypt") != std::string::npos) {
      size_t t = raw.rfind("trailer");
      if (t != std::string::npos && raw.find("/Encrypt", t) != std::string::npos) encrypted = true;
    }
    // Las páginas, por el árbol desde el catálogo; si no, todas las /Page en orden.
    int root = 0;
    for (auto& kv : at) {
      PV o = obj(kv.first);
      const PV* ty = o.get("Type");
      if (ty && ty->s == "Catalog") root = kv.first;
    }
    if (!root)
      for (auto& kv : in_stm) {
        PV o = obj(kv.first);
        const PV* ty = o.get("Type");
        if (ty && ty->s == "Catalog") root = kv.first;
      }
    std::set<int> seen;
    if (root) {
      PV c = obj(root);
      if (const PV* p = c.get("Pages")) walk(*p, seen, 0);
    }
    if (pages.empty()) {
      std::vector<std::pair<size_t, int>> found;
      for (auto& kv : at) {
        PV o = obj(kv.first);
        const PV* ty = o.get("Type");
        if (ty && ty->s == "Page") found.push_back({kv.second, kv.first});
      }
      std::sort(found.begin(), found.end());
      for (auto& f : found) pages.push_back(f.second);
    }
    if (pages.empty()) { err = encrypted ? tx::ERR_PDF_LOCKED : tx::ERR_PDF; return false; }
    return true;
  }
  void walk(const PV& node, std::set<int>& seen, int depth) {
    if (depth > 40 || node.t != PV::REF || seen.count(node.ref)) return;
    seen.insert(node.ref);
    PV o = obj(node.ref);
    const PV* ty = o.get("Type");
    if (const PV* kids = o.get("Kids")) {
      for (auto& k : kids->a) walk(k, seen, depth + 1);
    } else if (!ty || ty->s == "Page") {
      pages.push_back(node.ref);
    }
  }
  static double num(const PV* v, double def = 0) { return v && (v->t == PV::NUM) ? v->n : def; }
  // Un objeto por su número (sin su flujo).
  PV obj(int n) {
    auto c = cache.find(n);
    if (c != cache.end()) return c->second;
    PV v;
    auto it = at.find(n);
    if (it != at.end()) {
      PdfLex lx(raw, it->second);
      v = lx.value();
    } else {
      auto s = in_stm.find(n);
      if (s != in_stm.end()) {
        auto t = stm_text.find(s->second.first);
        if (t != stm_text.end()) {
          PV so = obj(s->second.first);
          int cnt = (int)num(so.get("N")), first = (int)num(so.get("First"));
          PdfLex lx(t->second);
          for (int k = 0; k < cnt; k++) {
            PV a = lx.value(false), b = lx.value(false);
            if (k == s->second.second) {
              PdfLex vx(t->second, (size_t)first + (size_t)b.n);
              v = vx.value();
              break;
            }
            (void)a;
          }
        }
      }
    }
    if (cache.size() < 20000) cache[n] = v;
    return v;
  }
  PV deref(const PV& v, int depth = 0) {
    if (v.t != PV::REF || depth > 20) return v;
    return deref(obj(v.ref), depth + 1);
  }
  PV get(const PV& d, const std::string& k) {
    const PV* v = d.get(k);
    return v ? deref(*v) : PV();
  }
  // Los bytes de un flujo, sin decodificar.
  std::string stream_raw(int n) {
    auto it = at.find(n);
    if (it == at.end()) return "";
    PdfLex lx(raw, it->second);
    PV d = lx.value();
    lx.ws();
    if (raw.compare(lx.i, 6, "stream") != 0) return "";
    size_t p = lx.i + 6;
    if (p < raw.size() && raw[p] == '\r') p++;
    if (p < raw.size() && raw[p] == '\n') p++;
    PV len = get(d, "Length");
    size_t L = len.t == PV::NUM ? (size_t)len.n : std::string::npos;
    if (L == std::string::npos || p + L > raw.size() || raw.compare(p + L, 20, "") == 0) {
      size_t e = raw.find("endstream", p);
      L = e == std::string::npos ? raw.size() - p : e - p;
    } else {
      // si la longitud no cuadra con «endstream», mejor buscarlo
      size_t e = p + L;
      while (e < raw.size() && PdfLex::white(raw[e])) e++;
      if (raw.compare(e, 9, "endstream") != 0) {
        size_t f = raw.find("endstream", p);
        if (f != std::string::npos) L = f - p;
      }
    }
    return raw.substr(p, L);
  }
  // Decodificado (FlateDecode con su predictor y ASCIIHex); el JPEG (DCTDecode) se queda como está.
  std::string stream(int n, PV* dict = nullptr) {
    PV d = obj(n);
    if (dict) *dict = d;
    std::string s = stream_raw(n);
    PV f = get(d, "Filter"), parms = get(d, "DecodeParms");
    std::vector<PV> fl = f.t == PV::ARR ? f.a : std::vector<PV>{f};
    for (size_t k = 0; k < fl.size(); k++) {
      PV fk = deref(fl[k]);
      if (fk.t != PV::NAME) continue;
      PV pk = parms.t == PV::ARR ? (k < parms.a.size() ? deref(parms.a[k]) : PV()) : parms;
      if (fk.s == "ASCII85Decode" || fk.s == "A85") { s = a85_decode(s); continue; }
      if (fk.s == "FlateDecode" || fk.s == "Fl" || fk.s == "LZWDecode" || fk.s == "LZW") {
        s = fk.s[0] == 'F' ? pdf_inflate(s) : lzw_decode(s, (int)num(pk.get("EarlyChange"), 1));
        int pred = (int)num(pk.get("Predictor"), 1);
        if (pred >= 10) s = png_unpredict(s, (int)num(pk.get("Columns"), 1), (int)num(pk.get("Colors"), 1), (int)num(pk.get("BitsPerComponent"), 8));
      } else if (fk.s == "ASCIIHexDecode" || fk.s == "AHx") {
        PdfLex lx(s);
        std::string h = "<" + s + ">";
        PdfLex hx(h);
        s = hx.value().s;
      } else break;   // DCTDecode y otros: tal cual
    }
    return s;
  }
  int page_count() const { return (int)pages.size(); }
  // Un atributo de la página, también heredado de sus padres (MediaBox, Resources, Rotate).
  PV inherited(int page, const std::string& k) {
    PV o = obj(pages[(size_t)page]);
    for (int depth = 0; depth < 30; depth++) {
      if (const PV* v = o.get(k)) return deref(*v);
      const PV* p = o.get("Parent");
      if (!p || p->t != PV::REF) break;
      o = obj(p->ref);
    }
    return PV();
  }
  // El tamaño de la página en puntos (CropBox o MediaBox) y su giro.
  void page_box(int page, double& x0, double& y0, double& w, double& h, int& rot) {
    PV b = inherited(page, "CropBox");
    if (b.t != PV::ARR || b.a.size() < 4) b = inherited(page, "MediaBox");
    x0 = 0; y0 = 0; w = 595; h = 842;
    if (b.t == PV::ARR && b.a.size() >= 4) {
      double a[4];
      for (int k = 0; k < 4; k++) a[k] = deref(b.a[(size_t)k]).n;
      x0 = std::min(a[0], a[2]); y0 = std::min(a[1], a[3]);
      w = std::fabs(a[2] - a[0]); h = std::fabs(a[3] - a[1]);
      if (w < 1) w = 595;
      if (h < 1) h = 842;
    }
    PV r = inherited(page, "Rotate");
    rot = ((int)r.n % 360 + 360) % 360;
  }
  // El contenido de la página (uno o varios flujos, seguidos).
  std::string contents(int page) {
    PV o = obj(pages[(size_t)page]);
    const PV* c = o.get("Contents");
    if (!c) return "";
    std::string s;
    if (c->t == PV::REF) {
      PV cv = obj(c->ref);
      if (cv.t == PV::ARR) {
        for (auto& x : cv.a)
          if (x.t == PV::REF) s += stream(x.ref) + "\n";
      } else s = stream(c->ref);
    } else if (c->t == PV::ARR) {
      for (auto& x : c->a)
        if (x.t == PV::REF) s += stream(x.ref) + "\n";
    }
    return s;
  }
  // Una fuente: cómo pasar sus códigos a texto y sus anchos.
  PdfFont& font(const PV& ref) {
    int key = ref.t == PV::REF ? ref.ref : -1 - (int)fonts.size();
    auto it = fonts.find(key);
    if (it != fonts.end()) return it->second;
    PdfFont& f = fonts[key];
    PV d = deref(ref);
    std::string sub = get(d, "Subtype").s, base = get(d, "BaseFont").s;
    std::string ub = upper(base);
    f.bold = ub.find("BOLD") != std::string::npos || ub.find("BLACK") != std::string::npos || ub.find("HEAVY") != std::string::npos;
    f.italic = ub.find("ITALIC") != std::string::npos || ub.find("OBLIQUE") != std::string::npos;
    f.serif = ub.find("TIMES") != std::string::npos || ub.find("SERIF") != std::string::npos || ub.find("GEORGIA") != std::string::npos || ub.find("GARAMOND") != std::string::npos ||
              ub.find("CAMBRIA") != std::string::npos;
    if (ub.find("SANS") != std::string::npos) f.serif = false;
    f.mono = ub.find("COURIER") != std::string::npos || ub.find("MONO") != std::string::npos || ub.find("CONSOL") != std::string::npos;
    if (sub == "Type0") {
      f.two = true;
      PV desc = get(d, "DescendantFonts");
      PV df = desc.t == PV::ARR && !desc.a.empty() ? deref(desc.a[0]) : PV();
      f.dw = num(df.get("DW"), 1000);
      PV w = get(df, "W");
      for (size_t k = 0; k + 1 < w.a.size();) {
        unsigned c0 = (unsigned)deref(w.a[k]).n;
        PV nx = deref(w.a[k + 1]);
        if (nx.t == PV::ARR) {
          for (size_t j = 0; j < nx.a.size(); j++) f.widths[c0 + (unsigned)j] = deref(nx.a[j]).n;
          k += 2;
        } else if (k + 2 < w.a.size()) {
          unsigned c1 = (unsigned)nx.n;
          double wv = deref(w.a[k + 2]).n;
          for (unsigned c = c0; c <= c1 && c - c0 < 70000; c++) f.widths[c] = wv;
          k += 3;
        } else break;
      }
      f.has_widths = true;
      font_desc(get(df, "FontDescriptor"), f);
    } else {
      int fc = (int)num(get(d, "FirstChar").t == PV::NUM ? d.get("FirstChar") : nullptr, 0);
      PV w = get(d, "Widths");
      for (size_t k = 0; k < w.a.size(); k++) f.widths[(unsigned)(fc + (int)k)] = deref(w.a[k]).n;
      f.has_widths = !w.a.empty();
      PV fd = get(d, "FontDescriptor");
      f.missing = num(fd.get("MissingWidth"), 0);
      font_desc(fd, f);
      // las Differences del /Encoding: nombres de glifos
      PV enc = get(d, "Encoding");
      if (enc.t == PV::DICT) {
        PV diff = get(enc, "Differences");
        unsigned code = 0;
        for (auto& x0 : diff.a) {
          PV x = deref(x0);
          if (x.t == PV::NUM) code = (unsigned)x.n;
          else if (x.t == PV::NAME) {
            std::string u = glyph_unicode(x.s);
            if (!u.empty()) f.uni[code] = u;
            code++;
          }
        }
      }
    }
    // ToUnicode: lo que manda para sacar el texto
    if (const PV* tu = d.get("ToUnicode"))
      if (tu->t == PV::REF) parse_cmap(stream(tu->ref), f);
    return f;
  }
  // Lo que dice el descriptor de la fuente: su nombre, su peso y sus marcas.
  void font_desc(const PV& fd, PdfFont& f) {
    std::string un = upper(get(fd, "FontName").s);
    if (un.find("BOLD") != std::string::npos || un.find("BLACK") != std::string::npos) f.bold = true;
    if (un.find("ITALIC") != std::string::npos || un.find("OBLIQUE") != std::string::npos) f.italic = true;
    if (num(fd.get("FontWeight")) >= 600) f.bold = true;
    if (const PV* fl = fd.get("Flags")) {
      int flags = (int)fl->n;
      if (flags & 1) f.mono = true;
      if ((flags & 2) && un.find("SANS") == std::string::npos) f.serif = true;
      if (flags & 64) f.italic = true;
      if (flags & (1 << 18)) f.bold = true;
    }
  }
  static std::string utf8_of(unsigned cp) {
    std::string o;
    if (cp < 0x80) o += (char)cp;
    else if (cp < 0x800) { o += (char)(0xC0 | (cp >> 6)); o += (char)(0x80 | (cp & 0x3F)); }
    else if (cp < 0x10000) { o += (char)(0xE0 | (cp >> 12)); o += (char)(0x80 | ((cp >> 6) & 0x3F)); o += (char)(0x80 | (cp & 0x3F)); }
    else { o += (char)(0xF0 | (cp >> 18)); o += (char)(0x80 | ((cp >> 12) & 0x3F)); o += (char)(0x80 | ((cp >> 6) & 0x3F)); o += (char)(0x80 | (cp & 0x3F)); }
    return o;
  }
  // UTF-16BE (lo que trae un ToUnicode) a UTF-8.
  static std::string utf16be(const std::string& b) {
    std::string o;
    for (size_t k = 0; k + 1 < b.size(); k += 2) {
      unsigned u = ((unsigned char)b[k] << 8) | (unsigned char)b[k + 1];
      if (u >= 0xD800 && u < 0xDC00 && k + 3 < b.size()) {
        unsigned l = ((unsigned char)b[k + 2] << 8) | (unsigned char)b[k + 3];
        u = 0x10000 + ((u - 0xD800) << 10) + (l - 0xDC00);
        k += 2;
      }
      o += utf8_of(u);
    }
    return o;
  }
  static unsigned code_of(const std::string& b) {
    unsigned v = 0;
    for (unsigned char ch : b) v = (v << 8) | ch;
    return v;
  }
  static void parse_cmap(const std::string& s, PdfFont& f) {
    PdfLex lx(s);
    std::vector<PV> st;
    while (!lx.eof()) {
      size_t before = lx.i;
      PV v = lx.value(false);
      if (lx.i == before) lx.i++;
      if (v.t == PV::OP && v.s == "endbfchar") {
        for (size_t k = 0; k + 1 < st.size(); k += 2)
          if (st[k].t == PV::STR && st[k + 1].t == PV::STR) {
            f.uni[code_of(st[k].s)] = utf16be(st[k + 1].s);
            if (st[k].s.size() == 2) f.two = true;
          }
        st.clear();
      } else if (v.t == PV::OP && v.s == "endbfrange") {
        for (size_t k = 0; k + 2 < st.size(); k += 3) {
          if (st[k].t != PV::STR || st[k + 1].t != PV::STR) continue;
          unsigned a = code_of(st[k].s), b = code_of(st[k + 1].s);
          if (st[k].s.size() == 2) f.two = true;
          if (b < a || b - a > 65535) continue;
          if (st[k + 2].t == PV::ARR) {
            for (unsigned c = a; c <= b && c - a < st[k + 2].a.size(); c++) f.uni[c] = utf16be(st[k + 2].a[c - a].s);
          } else if (st[k + 2].t == PV::STR) {
            std::string dst = st[k + 2].s;
            for (unsigned c = a; c <= b; c++) {
              f.uni[c] = utf16be(dst);
              if (!dst.empty()) dst.back() = (char)((unsigned char)dst.back() + 1);
            }
          }
        }
        st.clear();
      } else if (v.t == PV::OP && (v.s == "beginbfchar" || v.s == "beginbfrange")) {
        st.clear();
      } else if (v.t == PV::STR || v.t == PV::ARR) {
        st.push_back(v);
      }
    }
  }
  // Los nombres de glifos más comunes (Differences) a su carácter.
  static std::string glyph_unicode(const std::string& n) {
    if (n.size() == 1 && std::isalpha((unsigned char)n[0])) return n;
    static const std::map<std::string, unsigned> m = {
        {"space", 32}, {"exclam", 33}, {"quotedbl", 34}, {"numbersign", 35}, {"dollar", 36}, {"percent", 37}, {"ampersand", 38}, {"quotesingle", 39},
        {"parenleft", 40}, {"parenright", 41}, {"asterisk", 42}, {"plus", 43}, {"comma", 44}, {"hyphen", 45}, {"period", 46}, {"slash", 47},
        {"zero", 48}, {"one", 49}, {"two", 50}, {"three", 51}, {"four", 52}, {"five", 53}, {"six", 54}, {"seven", 55}, {"eight", 56}, {"nine", 57},
        {"colon", 58}, {"semicolon", 59}, {"less", 60}, {"equal", 61}, {"greater", 62}, {"question", 63}, {"at", 64}, {"bracketleft", 91},
        {"backslash", 92}, {"bracketright", 93}, {"underscore", 95}, {"quoteleft", 0x2018}, {"quoteright", 0x2019}, {"quotedblleft", 0x201C},
        {"quotedblright", 0x201D}, {"endash", 0x2013}, {"emdash", 0x2014}, {"bullet", 0x2022}, {"ellipsis", 0x2026}, {"Euro", 0x20AC},
        {"aacute", 0xE1}, {"eacute", 0xE9}, {"iacute", 0xED}, {"oacute", 0xF3}, {"uacute", 0xFA}, {"ntilde", 0xF1}, {"Aacute", 0xC1},
        {"Eacute", 0xC9}, {"Iacute", 0xCD}, {"Oacute", 0xD3}, {"Uacute", 0xDA}, {"Ntilde", 0xD1}, {"udieresis", 0xFC}, {"Udieresis", 0xDC},
        {"ordfeminine", 0xAA}, {"ordmasculine", 0xBA}, {"degree", 0xB0}, {"questiondown", 0xBF}, {"exclamdown", 0xA1}, {"ccedilla", 0xE7},
        {"Ccedilla", 0xC7}, {"agrave", 0xE0}, {"egrave", 0xE8}, {"ograve", 0xF2}, {"multiply", 0xD7}, {"periodcentered", 0xB7},
        {"guillemotleft", 0xAB}, {"guillemotright", 0xBB}, {"copyright", 0xA9}, {"registered", 0xAE}, {"twosuperior", 0xB2}, {"threesuperior", 0xB3},
        {"fi", 0xFB01}, {"fl", 0xFB02}};
    auto it = m.find(n);
    if (it != m.end()) return utf8_of(it->second);
    if (n.size() == 7 && n.compare(0, 3, "uni") == 0) return utf8_of((unsigned)std::strtoul(n.substr(3).c_str(), nullptr, 16));
    return "";
  }
  // Los caracteres de una cadena: su texto y su ancho (en milésimas del tamaño).
  void decode(PdfFont& f, const std::string& s, std::vector<std::pair<std::string, double>>& out, std::vector<unsigned>* codes = nullptr) {
    for (size_t k = 0; k < s.size();) {
      unsigned c;
      if (f.two && k + 1 < s.size()) { c = ((unsigned char)s[k] << 8) | (unsigned char)s[k + 1]; k += 2; }
      else { c = (unsigned char)s[k]; k++; }
      std::string t;
      auto u = f.uni.find(c);
      if (u != f.uni.end()) t = u->second;
      else if (!f.two) {
        // WinAnsi (lo que usan casi todas las fuentes simples)
        std::string one(1, (char)c);
        t = c < 0x80 ? one : decode_1252(one);
      }
      double w = -1;
      auto wi = f.widths.find(c);
      if (wi != f.widths.end()) w = wi->second;
      else if (f.two) w = f.dw;
      else if (f.has_widths) w = f.missing > 0 ? f.missing : 500;
      else w = f.mono ? 600 : pdf_width(std::string(1, (char)c), f.bold, 1000) * (f.serif ? 0.92 : 1);   // las 14 fuentes base, sin /Widths
      out.push_back({t, w});
      if (codes) codes->push_back(c);
    }
  }
  static std::string decode_1252(const std::string& b) { return pb::decode(b, "1252"); }
};

// ---- el intérprete del contenido de una página: el estado gráfico y el texto
struct PdfM {
  double a = 1, b = 0, c = 0, d = 1, e = 0, f = 0;
  PdfM mul(const PdfM& m) const {   // this × m
    return {a * m.a + b * m.c, a * m.b + b * m.d, c * m.a + d * m.c, c * m.b + d * m.d, e * m.a + f * m.c + m.e, e * m.b + f * m.d + m.f};
  }
  void apply(double x, double y, double& X, double& Y) const {
    X = a * x + c * y + e;
    Y = b * x + d * y + f;
  }
};
// Lo que se dibuja: un camino, un texto o una imagen (lo hace la pantalla o lo recoge el texto).
struct PdfSink {
  virtual ~PdfSink() {}
  virtual void path(const std::vector<std::vector<std::pair<double, double>>>&, bool, bool, bool, double, Fl_Color, Fl_Color) {}
  virtual void text(const PdfM&, const std::string&, const PdfFont&, double, Fl_Color, double) {}
  virtual void image(const PdfM&, const Pic&) {}
};
inline Fl_Color pdf_color(const std::vector<double>& v) {
  auto c8 = [](double x) { return (unsigned)std::lround(std::max(0.0, std::min(1.0, x)) * 255); };
  if (v.size() == 1) return fl_rgb_color((uchar)c8(v[0]), (uchar)c8(v[0]), (uchar)c8(v[0]));
  if (v.size() == 3) return fl_rgb_color((uchar)c8(v[0]), (uchar)c8(v[1]), (uchar)c8(v[2]));
  if (v.size() == 4) return fl_rgb_color((uchar)c8((1 - v[0]) * (1 - v[3])), (uchar)c8((1 - v[1]) * (1 - v[3])), (uchar)c8((1 - v[2]) * (1 - v[3])));
  return FL_BLACK;
}
// Una imagen de un XObject: JPEG o los píxeles (gris, RGB, CMYK o con paleta), 8 o 1 bits.
inline bool pdf_image(Pdf& pdf, int ref, Pic& p) {
  PV d;
  std::string s = pdf.stream(ref, &d);
  PV f = pdf.get(d, "Filter");
  std::string last = f.t == PV::ARR && !f.a.empty() ? pdf.deref(f.a.back()).s : f.s;
  std::string e;
  if (last == "DCTDecode" || last == "DCT") return load_pic(s, p, e);
  if (last == "JPXDecode" || last == "JBIG2Decode" || last == "CCITTFaxDecode") return false;
  int w = (int)Pdf::num(d.get("Width")), h = (int)Pdf::num(d.get("Height")), bpc = (int)Pdf::num(d.get("BitsPerComponent"), 8);
  if (w <= 0 || h <= 0 || w > 20000 || h > 20000) return false;
  PV cs = pdf.get(d, "ColorSpace");
  int comps = 1;
  std::string pal;
  int hival = 0, base = 3;
  bool mask = d.get("ImageMask") && d.get("ImageMask")->n != 0;
  if (cs.t == PV::NAME) comps = cs.s == "DeviceRGB" || cs.s == "RGB" ? 3 : cs.s == "DeviceCMYK" || cs.s == "CMYK" ? 4 : 1;
  else if (cs.t == PV::ARR && !cs.a.empty()) {
    std::string kind = pdf.deref(cs.a[0]).s;
    if (kind == "ICCBased" && cs.a.size() > 1) comps = (int)Pdf::num(pdf.deref(cs.a[1]).get("N"), 3);
    else if (kind == "Indexed" && cs.a.size() > 3) {
      comps = 1;
      PV b = pdf.deref(cs.a[1]);
      base = b.t == PV::NAME && (b.s == "DeviceGray" || b.s == "G") ? 1 : b.t == PV::NAME && (b.s == "DeviceCMYK") ? 4 : 3;
      if (b.t == PV::ARR && !b.a.empty() && pdf.deref(b.a[0]).s == "ICCBased" && b.a.size() > 1) base = (int)Pdf::num(pdf.deref(b.a[1]).get("N"), 3);
      hival = (int)pdf.deref(cs.a[2]).n;
      PV lk = cs.a[3];
      pal = lk.t == PV::REF ? pdf.stream(lk.ref) : pdf.deref(lk).s;
    } else if (kind == "DeviceRGB" || kind == "CalRGB") comps = 3;
    else if (kind == "DeviceCMYK") comps = 4;
  }
  if (mask) comps = 1;
  if (bpc != 8 && bpc != 1 && !(pal.size() && (bpc == 4 || bpc == 2))) return false;
  size_t row = (size_t)((w * comps * bpc + 7) / 8);
  if (s.size() < row * (size_t)h) return false;
  p.w = w; p.h = h; p.d = 3;
  p.px.assign((size_t)w * (size_t)h * 3, 255);
  for (int y = 0; y < h; y++) {
    const unsigned char* r = (const unsigned char*)s.data() + row * (size_t)y;
    for (int x = 0; x < w; x++) {
      unsigned char* o = p.at(x, y);
      unsigned v[4] = {0, 0, 0, 0};
      for (int k = 0; k < comps; k++) {
        size_t bit = (size_t)(x * comps + k) * (size_t)bpc;
        unsigned byte = r[bit / 8];
        v[k] = bpc == 8 ? byte : (byte >> (8 - bpc - bit % 8)) & ((1u << bpc) - 1);
      }
      if (!pal.empty()) {
        unsigned ix = std::min(v[0], (unsigned)hival);
        const unsigned char* q = (const unsigned char*)pal.data() + (size_t)ix * (size_t)base;
        if ((size_t)ix * (size_t)base + (size_t)base > pal.size()) continue;
        if (base == 1) o[0] = o[1] = o[2] = q[0];
        else if (base == 4) { for (int k = 0; k < 3; k++) o[k] = (unsigned char)((255 - q[k]) * (255 - q[3]) / 255); }
        else { o[0] = q[0]; o[1] = q[1]; o[2] = q[2]; }
      } else if (comps == 1) {
        unsigned g = bpc == 1 ? (v[0] ? 255 : 0) : v[0];
        if (mask) g = v[0] ? 255 : 0;
        o[0] = o[1] = o[2] = (unsigned char)g;
      } else if (comps == 3) { o[0] = (unsigned char)v[0]; o[1] = (unsigned char)v[1]; o[2] = (unsigned char)v[2]; }
      else if (comps == 4) { for (int k = 0; k < 3; k++) o[k] = (unsigned char)((255 - v[k]) * (255 - v[3]) / 255); }
    }
  }
  return true;
}
class PdfRunner {
public:
  Pdf& pdf;
  PdfSink& out;
  struct GS {
    PdfM ctm;
    Fl_Color fill = FL_BLACK, stroke = FL_BLACK;
    double lw = 1, ca = 1, CA = 1;
    bool fpat = false, spat = false;   // relleno con un patrón o un degradado: no se pinta
    // texto
    double tc = 0, tw = 0, tz = 100, tl = 0, ts = 0, size = 12;
    int mode = 0;
    PV font;
  };
  std::vector<GS> stack;
  GS g;
  PdfM tm, tlm;
  int depth = 0, ops = 0;
  std::vector<std::vector<std::pair<double, double>>> sub;
  PdfRunner(Pdf& p, PdfSink& s) : pdf(p), out(s) {}
  void run(const std::string& content, const PV& res, const PdfM& base) {
    g.ctm = base;
    exec(content, res);
  }
  void flush_path(bool fill, bool stroke, bool eo) {
    if (!sub.empty() && (fill || stroke)) {
      // al dispositivo
      std::vector<std::vector<std::pair<double, double>>> dev;
      for (auto& sp : sub) {
        std::vector<std::pair<double, double>> d;
        for (auto& pt : sp) {
          double X, Y;
          g.ctm.apply(pt.first, pt.second, X, Y);
          d.push_back({X, Y});
        }
        dev.push_back(d);
      }
      double sc = std::sqrt(std::fabs(g.ctm.a * g.ctm.d - g.ctm.b * g.ctm.c));
      if (g.fpat || g.ca < 0.02) fill = false;
      if (g.spat || g.CA < 0.02) stroke = false;
      if (fill || stroke)
        out.path(dev, fill, stroke, eo, std::max(0.0, g.lw * sc), fl_color_average(g.fill, FL_WHITE, (float)g.ca), fl_color_average(g.stroke, FL_WHITE, (float)g.CA));
    }
    sub.clear();
  }
  void show(const std::string& s) {
    if (g.font.t == PV::NUL) return;
    PdfFont& f = pdf.font(g.font);
    std::vector<std::pair<std::string, double>> chars;
    pdf.decode(f, s, chars);
    double hs = g.tz / 100;
    for (auto& ch : chars) {
      PdfM trm = PdfM{g.size * hs, 0, 0, g.size, 0, g.ts}.mul(tm).mul(g.ctm);
      double w0 = ch.second >= 0 ? ch.second / 1000 : -1;
      if (g.mode != 3 && g.mode != 7 && !ch.first.empty()) out.text(trm, ch.first, f, w0, g.fill, g.size);
      double adv = (w0 >= 0 ? w0 : 0.5) * g.size + g.tc + (ch.first == " " ? g.tw : 0);
      tm = PdfM{1, 0, 0, 1, adv * hs, 0}.mul(tm);
    }
  }
  void exec(const std::string& content, const PV& res) {
    if (depth > 8) return;
    depth++;
    PdfLex lx(content);
    std::vector<PV> st;
    auto n = [&](size_t k) { return k < st.size() && st[k].t == PV::NUM ? st[k].n : 0.0; };
    while (!lx.eof() && ops < 400000) {
      size_t before = lx.i;
      PV v = lx.value(false);
      if (lx.i == before) { lx.i++; continue; }
      if (v.t != PV::OP) { st.push_back(v); continue; }
      ops++;
      const std::string& op = v.s;
      size_t m = st.size();
      if (op == "q") { stack.push_back(g); }
      else if (op == "Q") { if (!stack.empty()) { g = stack.back(); stack.pop_back(); } }
      else if (op == "cm" && m >= 6) g.ctm = PdfM{n(m - 6), n(m - 5), n(m - 4), n(m - 3), n(m - 2), n(m - 1)}.mul(g.ctm);
      else if (op == "w" && m >= 1) g.lw = n(m - 1);
      else if (op == "m" && m >= 2) sub.push_back({{n(m - 2), n(m - 1)}});
      else if (op == "l" && m >= 2) { if (sub.empty()) sub.push_back({}); sub.back().push_back({n(m - 2), n(m - 1)}); }
      else if ((op == "c" && m >= 6) || ((op == "v" || op == "y") && m >= 4)) {
        if (sub.empty()) sub.push_back({{0, 0}});
        auto p0 = sub.back().back();
        double x1, y1, x2, y2, x3, y3;
        if (op == "c") { x1 = n(m - 6); y1 = n(m - 5); x2 = n(m - 4); y2 = n(m - 3); x3 = n(m - 2); y3 = n(m - 1); }
        else if (op == "v") { x1 = p0.first; y1 = p0.second; x2 = n(m - 4); y2 = n(m - 3); x3 = n(m - 2); y3 = n(m - 1); }
        else { x1 = n(m - 4); y1 = n(m - 3); x2 = x3 = n(m - 2); y2 = y3 = n(m - 1); }
        for (int k = 1; k <= 10; k++) {
          double t = k / 10.0, u = 1 - t;
          sub.back().push_back({u * u * u * p0.first + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t * x3, u * u * u * p0.second + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t * y3});
        }
      } else if (op == "h") { if (!sub.empty() && !sub.back().empty()) sub.back().push_back(sub.back().front()); }
      else if (op == "re" && m >= 4) {
        double x = n(m - 4), y = n(m - 3), w = n(m - 2), h = n(m - 1);
        sub.push_back({{x, y}, {x + w, y}, {x + w, y + h}, {x, y + h}, {x, y}});
      } else if (op == "S" || op == "s") flush_path(false, true, false);
      else if (op == "f" || op == "F") flush_path(true, false, false);
      else if (op == "f*") flush_path(true, false, true);
      else if (op == "B" || op == "b") flush_path(true, true, false);
      else if (op == "B*" || op == "b*") flush_path(true, true, true);
      else if (op == "n") sub.clear();
      else if (op == "g" && m >= 1) g.fpat = false, g.fill = pdf_color({n(m - 1)});
      else if (op == "G" && m >= 1) g.spat = false, g.stroke = pdf_color({n(m - 1)});
      else if (op == "rg" && m >= 3) g.fpat = false, g.fill = pdf_color({n(m - 3), n(m - 2), n(m - 1)});
      else if (op == "RG" && m >= 3) g.spat = false, g.stroke = pdf_color({n(m - 3), n(m - 2), n(m - 1)});
      else if (op == "k" && m >= 4) g.fpat = false, g.fill = pdf_color({n(m - 4), n(m - 3), n(m - 2), n(m - 1)});
      else if (op == "K" && m >= 4) g.spat = false, g.stroke = pdf_color({n(m - 4), n(m - 3), n(m - 2), n(m - 1)});
      else if (op == "sc" || op == "scn" || op == "SC" || op == "SCN") {
        std::vector<double> c;
        for (auto& x : st)
          if (x.t == PV::NUM) c.push_back(x.n);
        if ((c.size() == 1 || c.size() == 3 || c.size() == 4) && !(op[0] == 's' ? g.fpat : g.spat)) (op[0] == 's' ? g.fill : g.stroke) = pdf_color(c);
      } else if (op == "cs" || op == "CS") {
        bool pat = m >= 1 && st[m - 1].t == PV::NAME && st[m - 1].s == "Pattern";
        if (op == "cs") { g.fill = FL_BLACK; g.fpat = pat; }
        else { g.stroke = FL_BLACK; g.spat = pat; }
      } else if (op == "gs" && m >= 1 && st[m - 1].t == PV::NAME) {
        PV eg = pdf.get(pdf.get(res, "ExtGState"), st[m - 1].s);
        if (const PV* a = eg.get("ca")) g.ca = a->n;
        if (const PV* a = eg.get("CA")) g.CA = a->n;
      } else if (op == "BT") { tm = PdfM(); tlm = PdfM(); }
      else if (op == "Tf" && m >= 2) {
        g.size = n(m - 1);
        PV fonts = pdf.get(res, "Font");
        if (st[m - 2].t == PV::NAME)
          if (const PV* fr = fonts.get(st[m - 2].s)) g.font = *fr;
      } else if (op == "Tc" && m >= 1) g.tc = n(m - 1);
      else if (op == "Tw" && m >= 1) g.tw = n(m - 1);
      else if (op == "Tz" && m >= 1) g.tz = n(m - 1);
      else if (op == "TL" && m >= 1) g.tl = n(m - 1);
      else if (op == "Ts" && m >= 1) g.ts = n(m - 1);
      else if (op == "Tr" && m >= 1) g.mode = (int)n(m - 1);
      else if ((op == "Td" || op == "TD") && m >= 2) {
        if (op == "TD") g.tl = -n(m - 1);
        tlm = PdfM{1, 0, 0, 1, n(m - 2), n(m - 1)}.mul(tlm);
        tm = tlm;
      } else if (op == "Tm" && m >= 6) { tlm = PdfM{n(m - 6), n(m - 5), n(m - 4), n(m - 3), n(m - 2), n(m - 1)}; tm = tlm; }
      else if (op == "T*") { tlm = PdfM{1, 0, 0, 1, 0, -g.tl}.mul(tlm); tm = tlm; }
      else if (op == "Tj" && m >= 1) show(st[m - 1].s);
      else if ((op == "'" || op == "\"") && m >= 1) {
        if (op == "\"" && m >= 3) { g.tw = n(m - 3); g.tc = n(m - 2); }
        tlm = PdfM{1, 0, 0, 1, 0, -g.tl}.mul(tlm);
        tm = tlm;
        show(st[m - 1].s);
      } else if (op == "TJ" && m >= 1) {
        for (auto& x : st[m - 1].a) {
          if (x.t == PV::STR) show(x.s);
          else if (x.t == PV::NUM) tm = PdfM{1, 0, 0, 1, -x.n / 1000 * g.size * g.tz / 100, 0}.mul(tm);
        }
      } else if (op == "Do" && m >= 1 && st[m - 1].t == PV::NAME) {
        PV xo = pdf.get(res, "XObject");
        const PV* r = xo.get(st[m - 1].s);
        if (r && r->t == PV::REF) {
          PV d = pdf.obj(r->ref);
          std::string sub_t = pdf.get(d, "Subtype").s;
          if (sub_t == "Image") {
            Pic p;
            if (pdf_image(pdf, r->ref, p)) out.image(g.ctm, p);
          } else if (sub_t == "Form") {
            GS keep = g;
            auto keep_stack = stack;
            PV mx = pdf.get(d, "Matrix");
            if (mx.t == PV::ARR && mx.a.size() >= 6) g.ctm = PdfM{mx.a[0].n, mx.a[1].n, mx.a[2].n, mx.a[3].n, mx.a[4].n, mx.a[5].n}.mul(g.ctm);
            PV r2 = pdf.get(d, "Resources");
            PdfM ktm = tm, ktlm = tlm;
            exec(pdf.stream(r->ref), r2.t == PV::DICT ? r2 : res);
            tm = ktm;
            tlm = ktlm;
            g = keep;
            stack = keep_stack;
          }
        }
      } else if (op == "BI") {   // una imagen dentro del contenido: se salta
        size_t idp = content.find("ID", lx.i);
        size_t e = idp == std::string::npos ? std::string::npos : content.find("EI", idp + 3);
        while (e != std::string::npos && e + 2 < content.size() && !PdfLex::white(content[e + 2])) e = content.find("EI", e + 2);
        lx.i = e == std::string::npos ? content.size() : e + 2;
      }
      st.clear();
    }
    depth--;
  }
};
// El texto de una página: los trozos con su sitio, y en líneas (de arriba abajo).
struct PdfTextSink : PdfSink {
  std::vector<PdfRun> runs;
  void text(const PdfM& m, const std::string& s, const PdfFont&, double w0, Fl_Color, double) override {
    double sz = std::sqrt(m.b * m.b + m.d * m.d);
    double adv = (w0 >= 0 ? w0 : 0.5) * std::sqrt(m.a * m.a + m.b * m.b);
    // se juntan los caracteres seguidos de la misma línea
    if (!runs.empty()) {
      PdfRun& r = runs.back();
      double gap = m.e - (r.x + r.w);
      if (std::fabs(m.f - r.y) < sz * 0.3 && gap > -sz * 0.5 && gap < sz * 0.35) {
        if (gap > sz * 0.15 && s != " " && !r.text.empty() && r.text.back() != ' ') r.text += ' ';
        r.text += s;
        r.w = m.e + adv - r.x;
        return;
      }
    }
    runs.push_back({m.e, m.f, adv, sz, s});
  }
};
inline std::vector<PdfRun> pdf_runs(Pdf& pdf, int page) {
  PdfTextSink sink;
  PdfRunner r(pdf, sink);
  PV res = pdf.inherited(page, "Resources");
  r.run(pdf.contents(page), res, PdfM());
  return sink.runs;
}
inline std::string pdf_text(Pdf& pdf, int page) {
  std::vector<PdfRun> runs = pdf_runs(pdf, page);
  std::stable_sort(runs.begin(), runs.end(), [](const PdfRun& a, const PdfRun& b) {
    if (std::fabs(a.y - b.y) > std::max(1.0, std::min(a.size, b.size) * 0.4)) return a.y > b.y;
    return a.x < b.x;
  });
  std::string o;
  double ly = 1e9;
  for (auto& r : runs) {
    std::string t = trim(r.text);
    if (t.empty()) continue;
    if (!o.empty()) o += std::fabs(r.y - ly) > std::max(1.0, r.size * 0.4) ? "\n" : "  ";
    o += t;
    ly = r.y;
  }
  return o;
}

// ---- dibujar una página: en macOS con el motor de PDF del sistema; en los demás (o con
// DMS_BUDGET_PDF_OWN=1) con el nuestro, que pinta caminos, textos e imágenes con FLTK.
struct PdfDrawSink : PdfSink {
  double s = 1, x0 = 0, y0 = 0, H = 0;   // de puntos a píxeles: X = (x - x0)·s, Y = (H - (y - y0))·s
  void dev(double x, double y, double& X, double& Y) const {
    X = (x - x0) * s;
    Y = (H - (y - y0)) * s;
  }
  void path(const std::vector<std::vector<std::pair<double, double>>>& sp, bool fill, bool stroke, bool, double lw, Fl_Color fc, Fl_Color sc) override {
    if (fill) {
      fl_color(fc);
      // un rectángulo (lo más corriente: fondos de celdas y filetes) va mejor con fl_rectf
      if (sp.size() == 1 && sp[0].size() == 5) {
        auto& q = sp[0];
        bool rect = (q[0].second == q[1].second && q[1].first == q[2].first && q[2].second == q[3].second && q[3].first == q[0].first) ||
                    (q[0].first == q[1].first && q[1].second == q[2].second && q[2].first == q[3].first && q[3].second == q[0].second);
        if (rect) {
          double ax, ay, bx, by;
          dev(std::min(q[0].first, q[2].first), std::max(q[0].second, q[2].second), ax, ay);
          dev(std::max(q[0].first, q[2].first), std::min(q[0].second, q[2].second), bx, by);
          int X = (int)std::floor(ax), Y = (int)std::floor(ay);
          fl_rectf(X, Y, std::max(1, (int)std::ceil(bx) - X), std::max(1, (int)std::ceil(by) - Y));
          if (!stroke) return;
        }
      }
      fl_begin_complex_polygon();
      for (size_t k = 0; k < sp.size(); k++) {
        if (k) fl_gap();
        for (auto& p : sp[k]) {
          double X, Y;
          dev(p.first, p.second, X, Y);
          fl_vertex(X, Y);
        }
      }
      fl_end_complex_polygon();
    }
    if (stroke) {
      fl_color(sc);
      fl_line_style(FL_SOLID, std::max(1, (int)std::lround(lw * s)));
      for (auto& q : sp) {
        fl_begin_line();
        for (auto& p : q) {
          double X, Y;
          dev(p.first, p.second, X, Y);
          fl_vertex(X, Y);
        }
        fl_end_line();
      }
      fl_line_style(0);
    }
  }
  void text(const PdfM& m, const std::string& t, const PdfFont& f, double w0, Fl_Color c, double) override {
    double sz = std::sqrt(m.c * m.c + m.d * m.d) * s;
    if (sz < 1 || t == " ") return;
    Fl_Font face = f.mono ? FL_COURIER : f.serif ? FL_TIMES : FL_HELVETICA;
    if (f.bold) face += FL_BOLD;
    if (f.italic) face += FL_ITALIC;
    int px = std::max(1, (int)std::lround(sz));
    fl_font(face, px);
    fl_color(c);
    double X, Y;
    dev(m.e, m.f, X, Y);
    // el carácter ocupa su ancho del PDF: si la fuente de FLTK es más ancha, se estrecha
    double want = (w0 >= 0 ? w0 : 0.5) * std::sqrt(m.a * m.a + m.b * m.b) * s, got = fl_width(t.c_str());
    if (want > 0 && got > want * 1.6 && px > 2) {
      fl_font(face, std::max(1, (int)std::lround(px * want / got)));
    }
    double ang = std::atan2(m.b, m.a) * 57.29577951308232;
    if (std::fabs(ang) > 1) fl_draw((int)std::lround(ang), t.c_str(), (int)std::lround(X), (int)std::lround(Y));
    else fl_draw(t.c_str(), (int)std::lround(X), (int)std::lround(Y));
  }
  void image(const PdfM& m, const Pic& p) override {
    // la imagen ocupa el cuadrado unidad de su matriz
    double xs[4], ys[4];
    double px[4] = {0, 1, 1, 0}, py[4] = {0, 0, 1, 1};
    for (int k = 0; k < 4; k++) {
      double x, y;
      m.apply(px[k], py[k], x, y);
      dev(x, y, xs[k], ys[k]);
    }
    double l = *std::min_element(xs, xs + 4), r = *std::max_element(xs, xs + 4), t = *std::min_element(ys, ys + 4), b = *std::max_element(ys, ys + 4);
    int W = (int)std::lround(r - l), Hh = (int)std::lround(b - t);
    if (W < 1 || Hh < 1 || W > 20000 || Hh > 20000) return;
    Pic q = p;
    if (m.d < 0) q = flip_v(q);   // en PDF la imagen va de arriba abajo con d > 0
    if (m.a < 0) q = flip_h(q);
    q = resize(q, W, Hh);
    Fl_RGB_Image im(q.px.data(), q.w, q.h, q.d);
    im.draw((int)std::lround(l), (int)std::lround(t));
  }
};
// La página como imagen, a «scale» píxeles por punto (1 = 72 ppp).
inline bool pdf_render_own(Pdf& pdf, int page, double scale, Pic& out) {
  double x0, y0, w, h;
  int rot;
  pdf.page_box(page, x0, y0, w, h, rot);
  int W = std::max(1, (int)std::lround(w * scale)), Hh = std::max(1, (int)std::lround(h * scale));
  Fl_Image_Surface surf(W, Hh, 0);
  Fl_Surface_Device::push_current(&surf);
  fl_color(FL_WHITE);
  fl_rectf(0, 0, W, Hh);
  PdfDrawSink sink;
  sink.s = scale;
  sink.x0 = x0;
  sink.y0 = y0;
  sink.H = h;
  fl_push_clip(0, 0, W, Hh);
  PdfRunner r(pdf, sink);
  r.run(pdf.contents(page), pdf.inherited(page, "Resources"), PdfM());
  fl_pop_clip();
  Fl_RGB_Image* img = surf.image();
  Fl_Surface_Device::pop_current();
  bool ok = from_fl(img, out);
  delete img;
  if (ok && rot == 90) out = rot_cw(out);
  else if (ok && rot == 180) out = rot_cw(rot_cw(out));
  else if (ok && rot == 270) out = rot_ccw(out);
  return ok;
}
#ifdef __APPLE__
inline bool pdf_render_cg(const std::string& raw, int page, double scale, Pic& out) {
  CGDataProviderRef prov = CGDataProviderCreateWithData(nullptr, raw.data(), raw.size(), nullptr);
  if (!prov) return false;
  CGPDFDocumentRef doc = CGPDFDocumentCreateWithProvider(prov);
  CGDataProviderRelease(prov);
  if (!doc) return false;
  bool ok = false;
  CGPDFPageRef pg = CGPDFDocumentGetPage(doc, (size_t)page + 1);
  if (pg) {
    CGRect r = CGPDFPageGetBoxRect(pg, kCGPDFCropBox);
    int rot = ((CGPDFPageGetRotationAngle(pg) % 360) + 360) % 360;
    double w = r.size.width, h = r.size.height;
    if (rot == 90 || rot == 270) std::swap(w, h);
    int W = std::max(1, (int)std::lround(w * scale)), Hh = std::max(1, (int)std::lround(h * scale));
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    std::vector<unsigned char> px((size_t)W * (size_t)Hh * 4, 255);
    CGContextRef c = CGBitmapContextCreate(px.data(), (size_t)W, (size_t)Hh, 8, (size_t)W * 4, cs, kCGImageAlphaNoneSkipLast);
    CGColorSpaceRelease(cs);
    if (c) {
      CGContextSetInterpolationQuality(c, kCGInterpolationHigh);
      CGContextScaleCTM(c, scale, scale);
      CGRect box = CGRectMake(0, 0, w, h);
      CGContextConcatCTM(c, CGPDFPageGetDrawingTransform(pg, kCGPDFCropBox, box, 0, true));
      CGContextDrawPDFPage(c, pg);
      CGContextRelease(c);
      out.w = W;
      out.h = Hh;
      out.d = 3;
      out.px.resize((size_t)W * (size_t)Hh * 3);
      for (size_t k = 0, n = (size_t)W * (size_t)Hh; k < n; k++) {
        out.px[k * 3] = px[k * 4];
        out.px[k * 3 + 1] = px[k * 4 + 1];
        out.px[k * 3 + 2] = px[k * 4 + 2];
      }
      ok = true;
    }
  }
  CGPDFDocumentRelease(doc);
  return ok;
}
#endif
inline bool pdf_own_only() {
  const char* e = std::getenv("DMS_BUDGET_PDF_OWN");
  return e && *e == '1';
}
inline bool pdf_render(Pdf& pdf, int page, double scale, Pic& out) {
  if (page < 0 || page >= pdf.page_count()) return false;
#ifdef __APPLE__
  if (!pdf_own_only() && !pdf.encrypted && pdf_render_cg(pdf.raw, page, scale, out)) return true;
#endif
  return pdf_render_own(pdf, page, scale, out);
}
// El tamaño de cada página en puntos (ya girada).
inline void pdf_page_size(Pdf& pdf, int page, double& w, double& h) {
  double x0, y0;
  int rot;
  pdf.page_box(page, x0, y0, w, h, rot);
  if (rot == 90 || rot == 270) std::swap(w, h);
}
inline bool is_pdf_data(const std::string& raw) { return raw.compare(0, 5, "%PDF-") == 0; }
// DMS_BUDGET_PDFPROBE="archivo|carpeta": cuenta las páginas, saca el texto y dibuja la
// primera página con los dos motores (pdf-own.png y, en macOS, pdf-sys.png) en la carpeta.
inline int pdf_probe(const std::string& spec) {
  size_t bar = spec.find('|');
  std::string path = spec.substr(0, bar), dir = bar == std::string::npos ? "" : spec.substr(bar + 1);
  int pg = 0;
  size_t bar2 = dir.find('|');
  if (bar2 != std::string::npos) { pg = std::atoi(dir.substr(bar2 + 1).c_str()) - 1; dir = dir.substr(0, bar2); }
  std::ifstream f(path, std::ios::binary);
  std::stringstream ss;
  ss << f.rdbuf();
  Pdf pdf;
  std::string err;
  if (!pdf.load(ss.str(), err)) { std::printf("error %s\n", err.c_str()); return 1; }
  std::printf("pages %d encrypted %d\n", pdf.page_count(), pdf.encrypted ? 1 : 0);
  size_t chars = 0;
  for (int p = 0; p < pdf.page_count(); p++) {
    std::string t = pdf_text(pdf, p);
    chars += t.size();
    if (p < 2) std::printf("--- page %d\n%s\n", p + 1, t.substr(0, 600).c_str());
  }
  std::printf("text chars %zu\n", chars);
  if (!dir.empty()) {
    Pic a;
    std::printf("own %d\n", pdf_render_own(pdf, pg, 1.5, a) && save_pic(a, dir + "/pdf-own.png") ? 1 : 0);
#ifdef __APPLE__
    Pic b;
    std::printf("sys %d\n", pdf_render_cg(pdf.raw, pg, 1.5, b) && save_pic(b, dir + "/pdf-sys.png") ? 1 : 0);
#endif
  }
  return 0;
}
// ---- Word en pestañas: leer y escribir .docx (y leer el .doc de Word 97-2003), con
// los párrafos, sus estilos, listas, tablas e imágenes; editar el texto y su formato y
// guardar sin perder lo demás (encabezados, estilos, campos, marcadores…).

// Un nodo de XML: un elemento (con sus atributos tal cual) o un trozo de texto.
struct XN {
  std::string tag;     // vacío: texto
  std::string at;      // los atributos, tal cual (« w:val="1"»)
  std::string text;    // el texto (sin desescapar)
  std::vector<XN> kids;
  bool self = false;
  bool is(const char* t) const { return tag == t; }
  const XN* child(const char* t) const {
    for (auto& k : kids)
      if (k.tag == t) return &k;
    return nullptr;
  }
  XN* child(const char* t) {
    for (auto& k : kids)
      if (k.tag == t) return &k;
    return nullptr;
  }
  std::string val(const char* a = "w:val") const { return xml_text(attr(at, a)); }
  static XN el(const std::string& t, const std::string& a = "") {
    XN n;
    n.tag = t;
    n.at = a;
    n.self = true;
    return n;
  }
};
inline void xn_parse(const std::string& s, size_t& i, XN& parent, int depth = 0) {
  while (i < s.size()) {
    if (s[i] != '<') {
      size_t e = s.find('<', i);
      if (e == std::string::npos) e = s.size();
      XN t;
      t.text = s.substr(i, e - i);
      parent.kids.push_back(std::move(t));
      i = e;
      continue;
    }
    if (s.compare(i, 4, "<!--") == 0) { size_t e = s.find("-->", i); i = e == std::string::npos ? s.size() : e + 3; continue; }
    if (s.compare(i, 2, "<?") == 0) { size_t e = s.find("?>", i); i = e == std::string::npos ? s.size() : e + 2; continue; }
    if (s.compare(i, 9, "<![CDATA[") == 0) {
      size_t e = s.find("]]>", i);
      XN t;
      t.text = xml_esc(s.substr(i + 9, (e == std::string::npos ? s.size() : e) - i - 9));
      parent.kids.push_back(std::move(t));
      i = e == std::string::npos ? s.size() : e + 3;
      continue;
    }
    if (s.compare(i, 2, "</") == 0) { size_t e = s.find('>', i); i = e == std::string::npos ? s.size() : e + 1; return; }
    size_t j = i + 1;
    while (j < s.size() && s[j] != ' ' && s[j] != '>' && s[j] != '/' && s[j] != '\n' && s[j] != '\r' && s[j] != '\t') j++;
    XN n;
    n.tag = s.substr(i + 1, j - i - 1);
    size_t k = j;
    char q = 0;
    while (k < s.size() && (q || s[k] != '>')) {
      if (q) { if (s[k] == q) q = 0; }
      else if (s[k] == '"' || s[k] == '\'') q = s[k];
      k++;
    }
    std::string a = s.substr(j, k - j);
    if (!a.empty() && a.back() == '/') { n.self = true; a.pop_back(); }
    while (!a.empty() && (a.back() == ' ' || a.back() == '\n' || a.back() == '\r' || a.back() == '\t')) a.pop_back();
    if (!a.empty() && a[0] != ' ') a = " " + a;
    for (auto& ch : a)
      if (ch == '\n' || ch == '\r' || ch == '\t') ch = ' ';
    n.at = a;
    i = k + 1;
    if (!n.self && depth < 200) xn_parse(s, i, n, depth + 1);
    parent.kids.push_back(std::move(n));
  }
}
inline XN xn_read(const std::string& s) {
  XN root;
  size_t i = 0;
  xn_parse(s, i, root);
  return root;
}
inline void xn_write(const XN& n, std::string& o) {
  if (n.tag.empty()) { o += n.text; return; }
  o += '<';
  o += n.tag;
  o += n.at;
  if (n.self && n.kids.empty()) { o += "/>"; return; }
  o += '>';
  for (auto& k : n.kids) xn_write(k, o);
  o += "</";
  o += n.tag;
  o += '>';
}
inline std::string xn_str(const XN& n) {
  std::string o;
  xn_write(n, o);
  return o;
}
// Poner (o quitar, con «with» vacío) un hijo en su sitio según el orden del esquema de Word.
inline void xn_set(XN& n, const char* tag, const XN* with, const std::vector<const char*>& order) {
  for (size_t k = 0; k < n.kids.size(); k++)
    if (n.kids[k].tag == tag) {
      if (with) n.kids[k] = *with;
      else n.kids.erase(n.kids.begin() + (long)k);
      return;
    }
  if (!with) return;
  int me = -1;
  for (size_t k = 0; k < order.size(); k++)
    if (!std::strcmp(order[k], tag)) me = (int)k;
  size_t at = n.kids.size();
  for (size_t k = 0; k < n.kids.size() && me >= 0; k++) {
    int ix = -1;
    for (size_t j = 0; j < order.size(); j++)
      if (n.kids[k].tag == order[j]) ix = (int)j;
    if (ix > me) { at = k; break; }
  }
  n.self = false;
  n.kids.insert(n.kids.begin() + (long)at, *with);
}
static const std::vector<const char*> PPR_ORDER = {"w:pStyle", "w:keepNext", "w:keepLines", "w:pageBreakBefore", "w:framePr", "w:widowControl", "w:numPr", "w:suppressLineNumbers",
                                                   "w:pBdr", "w:shd", "w:tabs", "w:suppressAutoHyphens", "w:kinsoku", "w:wordWrap", "w:overflowPunct", "w:topLinePunct",
                                                   "w:autoSpaceDE", "w:autoSpaceDN", "w:bidi", "w:adjustRightInd", "w:snapToGrid", "w:spacing", "w:ind", "w:contextualSpacing",
                                                   "w:mirrorIndents", "w:suppressOverlap", "w:jc", "w:textDirection", "w:textAlignment", "w:textboxTightWrap",
                                                   "w:outlineLvl", "w:divId", "w:cnfStyle", "w:rPr", "w:sectPr", "w:pPrChange"};
static const std::vector<const char*> RPR_ORDER = {"w:rStyle", "w:rFonts", "w:b", "w:bCs", "w:i", "w:iCs", "w:caps", "w:smallCaps", "w:strike", "w:dstrike", "w:outline",
                                                   "w:shadow", "w:emboss", "w:imprint", "w:noProof", "w:snapToGrid", "w:vanish", "w:webHidden", "w:color", "w:spacing",
                                                   "w:w", "w:kern", "w:position", "w:sz", "w:szCs", "w:highlight", "w:u", "w:effect", "w:bdr", "w:shd", "w:fitText",
                                                   "w:vertAlign", "w:rtl", "w:cs", "w:em", "w:lang", "w:eastAsianLayout", "w:specVanish", "w:oMath"};
// Un «sí/no» de Word: <w:b/> es sí; w:val="0" o "false" es no.
inline signed char xn_onoff(const XN* n) {
  if (!n) return -1;
  std::string v = n->val();
  return v.empty() || v == "1" || v == "true" || v == "on" ? 1 : 0;
}

// ---- el documento
struct DRun {
  int kind = 0;             // 0 texto, 1 imagen, 2 otra cosa (marcador, campo…), que se guarda tal cual
  std::string text;         // UTF-8: \t tabulador, \n salto de línea
  signed char b = -1, i = -1, u = -1;   // -1: lo que diga el estilo
  double sz = 0;            // puntos; 0: lo del estilo
  std::string color;        // «RRGGBB»; vacío: lo del estilo
  XN rpr;                   // las demás propiedades del texto
  std::string rat;          // los atributos del <w:r>
  XN raw;                   // kind 1 y 2: el <w:r> (o lo que sea) entero
  XN link;                  // el <w:hyperlink> que lo envuelve (sin hijos); tag vacío: ninguno
  int pic = -1;             // kind 1: la imagen
  double pw = 0, ph = 0;    // su tamaño en puntos
  bool same_fmt(const DRun& o) const {
    return kind == 0 && o.kind == 0 && b == o.b && i == o.i && u == o.u && sz == o.sz && color == o.color && xn_str(rpr) == xn_str(o.rpr) && link.at == o.link.at && link.tag == o.link.tag;
  }
};
struct DBlock;
struct DPara {
  std::vector<DRun> runs;
  std::string style;        // el id del estilo (vacío: el normal)
  int align = -1;           // -1 el del estilo, 0 izquierda, 1 centro, 2 derecha, 3 justificado
  int num_id = 0, ilvl = 0; // la lista (0: ninguna)
  XN ppr;                   // las demás propiedades del párrafo
  std::string pat;          // los atributos del <w:p>
};
struct DCell {
  XN tcpr;
  std::string at;
  std::vector<DBlock> blocks;
  int span = 1;
  bool vcont = false;       // continúa una celda combinada en vertical
  std::string fill;         // el color de fondo
};
struct DRow {
  XN trpr;
  std::string at;
  std::vector<DCell> cells;
};
struct DTable {
  XN tblpr, grid;
  std::string at;
  std::vector<double> cols;   // el ancho de cada columna, en puntos
  std::vector<DRow> rows;
  bool borders = true;
};
struct DBlock {
  int kind = 0;   // 0 párrafo, 1 tabla, 2 otra cosa (se guarda tal cual)
  DPara p;
  DTable t;
  XN raw;
};
struct DStyle {
  std::string id, name, based, next;
  bool para = true;
  signed char b = -1, i = -1, u = -1;
  double sz = 0, before = -1, after = -1, line = -1, ind_left = -1, ind_first = -999, ind_right = -1;
  std::string color;
  int align = -1;
};
struct DNumLvl {
  std::string fmt = "bullet", text = "•";
  int start = 1;
  double ind_left = -1, ind_first = -999;
};
struct Docx {
  std::map<std::string, std::string> parts;   // el paquete (lo que no se toca se guarda igual)
  XN dom;                                      // document.xml
  std::vector<DBlock> body;
  XN sect;                                     // el <w:sectPr> del final
  std::map<std::string, DStyle> styles;
  std::string def_para;                        // el id del estilo normal
  double def_sz = 11, def_after = 8, def_line = 1.15, def_before = 0;
  std::string def_color;
  std::map<std::string, std::string> rels;     // rId → archivo (word/…)
  std::vector<Pic> pics;
  std::map<int, std::map<int, DNumLvl>> nums;  // numId → nivel → formato
  double pw = 595.3, ph = 841.9, mt = 70.9, mb = 70.9, ml = 85, mr = 85;   // la página, en puntos
  int kind = 0;                                // 0 docx, 1 doc (se guarda como docx)
  int version = 0;                             // sube con cada cambio (el visor vuelve a medir)
};
inline double twips(const std::string& v, double def = 0) { return v.empty() ? def : std::atof(v.c_str()) / 20.0; }
inline const char* DOCX_REL_NS() { return "http://schemas.openxmlformats.org/officeDocument/2006/relationships"; }

// Las propiedades de un estilo o de un párrafo/texto a partir de su pPr y rPr.
inline void docx_rpr_into(const XN* r, signed char& b, signed char& i, signed char& u, double& sz, std::string& color) {
  if (!r) return;
  if (const XN* x = r->child("w:b")) b = xn_onoff(x);
  if (const XN* x = r->child("w:i")) i = xn_onoff(x);
  if (const XN* x = r->child("w:u")) u = x->val() != "none" && x->val() != "0" ? 1 : 0;
  if (const XN* x = r->child("w:sz")) sz = std::atof(x->val().c_str()) / 2;
  if (const XN* x = r->child("w:color")) {
    std::string c = x->val();
    if (c.size() == 6 && c != "auto") color = upper(c);
  }
}
inline int docx_jc(const std::string& v) {
  if (v == "center") return 1;
  if (v == "right" || v == "end") return 2;
  if (v == "both" || v == "distribute") return 3;
  if (v == "left" || v == "start") return 0;
  return -1;
}
inline void docx_ppr_into(const XN* p, DStyle& s) {
  if (!p) return;
  if (const XN* x = p->child("w:spacing")) {
    std::string bf = attr(x->at, "w:before"), af = attr(x->at, "w:after"), ln = attr(x->at, "w:line"), rule = attr(x->at, "w:lineRule");
    if (!bf.empty()) s.before = twips(bf);
    if (!af.empty()) s.after = twips(af);
    if (!ln.empty()) s.line = rule.empty() || rule == "auto" ? std::atof(ln.c_str()) / 240.0 : -twips(ln);   // negativo: puntos exactos
  }
  if (const XN* x = p->child("w:ind")) {
    std::string l = attr(x->at, "w:left"), st = attr(x->at, "w:start"), r = attr(x->at, "w:right"), f = attr(x->at, "w:firstLine"), h = attr(x->at, "w:hanging");
    if (!l.empty() || !st.empty()) s.ind_left = twips(l.empty() ? st : l);
    if (!r.empty()) s.ind_right = twips(r);
    if (!f.empty()) s.ind_first = twips(f);
    if (!h.empty()) s.ind_first = -twips(h);
  }
  if (const XN* x = p->child("w:jc")) s.align = docx_jc(x->val());
}
// Los estilos (styles.xml): con sus valores ya heredados de los estilos de los que parten.
inline void docx_styles(Docx& d) {
  auto it = d.parts.find("word/styles.xml");
  if (it == d.parts.end()) return;
  XN root = xn_read(it->second);
  const XN* ss = root.child("w:styles");
  if (!ss) return;
  if (const XN* dd = ss->child("w:docDefaults")) {
    if (const XN* rd = dd->child("w:rPrDefault"))
      if (const XN* r = rd->child("w:rPr")) {
        signed char b = -1, i = -1, u = -1;
        double sz = 0;
        docx_rpr_into(r, b, i, u, sz, d.def_color);
        if (sz > 0) d.def_sz = sz;
      }
    if (const XN* pd = dd->child("w:pPrDefault"))
      if (const XN* p = pd->child("w:pPr")) {
        DStyle s;
        docx_ppr_into(p, s);
        if (s.after >= 0) d.def_after = s.after;
        if (s.before >= 0) d.def_before = s.before;
        if (s.line > 0) d.def_line = s.line;
      }
  }
  // Sin docDefaults de espaciado, Word usa 0 y sencillo.
  if (!ss->child("w:docDefaults") || !ss->child("w:docDefaults")->child("w:pPrDefault")) { d.def_after = 0; d.def_line = 1; }
  for (auto& k : ss->kids) {
    if (k.tag != "w:style") continue;
    DStyle s;
    s.id = xml_text(attr(k.at, "w:styleId"));
    std::string ty = attr(k.at, "w:type");
    s.para = ty.empty() || ty == "paragraph";
    if (ty == "table" || ty == "numbering") continue;
    if (const XN* x = k.child("w:name")) s.name = x->val();
    if (const XN* x = k.child("w:basedOn")) s.based = x->val();
    if (const XN* x = k.child("w:next")) s.next = x->val();
    docx_rpr_into(k.child("w:rPr"), s.b, s.i, s.u, s.sz, s.color);
    docx_ppr_into(k.child("w:pPr"), s);
    if (s.para && attr(k.at, "w:default") == "1") d.def_para = s.id;
    d.styles[s.id] = s;
  }
  // heredar de basedOn (hasta 10 niveles)
  for (auto& [id, s] : d.styles) {
    std::string b = s.based;
    for (int n = 0; n < 10 && !b.empty(); n++) {
      auto p = d.styles.find(b);
      if (p == d.styles.end()) break;
      const DStyle& q = p->second;
      if (s.b < 0) s.b = q.b;
      if (s.i < 0) s.i = q.i;
      if (s.u < 0) s.u = q.u;
      if (s.sz <= 0) s.sz = q.sz;
      if (s.color.empty()) s.color = q.color;
      if (s.before < 0) s.before = q.before;
      if (s.after < 0) s.after = q.after;
      if (s.line == -1) s.line = q.line;
      if (s.ind_left < 0) s.ind_left = q.ind_left;
      if (s.ind_right < 0) s.ind_right = q.ind_right;
      if (s.ind_first == -999) s.ind_first = q.ind_first;
      if (s.align < 0) s.align = q.align;
      b = q.based;
    }
  }
}
// Las listas (numbering.xml): numId → niveles con su formato y su texto.
inline void docx_numbering(Docx& d) {
  auto it = d.parts.find("word/numbering.xml");
  if (it == d.parts.end()) return;
  XN root = xn_read(it->second);
  const XN* nb = root.child("w:numbering");
  if (!nb) return;
  std::map<std::string, std::map<int, DNumLvl>> abs;
  for (auto& a : nb->kids) {
    if (a.tag != "w:abstractNum") continue;
    auto& lv = abs[attr(a.at, "w:abstractNumId")];
    for (auto& l : a.kids) {
      if (l.tag != "w:lvl") continue;
      DNumLvl n;
      if (const XN* x = l.child("w:numFmt")) n.fmt = x->val();
      if (const XN* x = l.child("w:lvlText")) n.text = x->val();
      if (const XN* x = l.child("w:start")) n.start = std::atoi(x->val().c_str());
      DStyle s;
      docx_ppr_into(l.child("w:pPr"), s);
      n.ind_left = s.ind_left;
      n.ind_first = s.ind_first;
      lv[std::atoi(attr(l.at, "w:ilvl").c_str())] = n;
    }
  }
  for (auto& n : nb->kids) {
    if (n.tag != "w:num") continue;
    int id = std::atoi(attr(n.at, "w:numId").c_str());
    if (const XN* a = n.child("w:abstractNumId")) d.nums[id] = abs[a->val()];
  }
}
// El texto de una viñeta: los caracteres de la fuente Symbol/Wingdings a los de Unicode.
inline std::string docx_bullet(const std::string& t) {
  if (t == "\xEF\x82\xB7" || t == "\xC2\xB7" || t.empty()) return "\xE2\x80\xA2";   //
  if (t == "o") return "\xE2\x97\xA6";                                               // ◦
  if (t == "\xEF\x82\xA7" || t == "\xEF\x82\xA8") return "\xE2\x96\xAA";             // ▪
  if (t == "\xEF\x83\x98" || t == "\xEF\x83\xBC") return "\xE2\x9E\xA2";             // ➢ ✓
  if (t == "-" || t == "\xE2\x80\x93") return "\xE2\x80\x93";
  if ((unsigned char)t[0] == 0xEF) return "\xE2\x80\xA2";
  return t;
}
inline std::string roman(int n, bool up) {
  static const int v[] = {1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1};
  static const char* s[] = {"m", "cm", "d", "cd", "c", "xc", "l", "xl", "x", "ix", "v", "iv", "i"};
  std::string o;
  for (int k = 0; k < 13 && n > 0; k++)
    while (n >= v[k]) { o += s[k]; n -= v[k]; }
  return up ? upper(o) : o;
}
inline std::string docx_counter(const std::string& fmt, int n) {
  if (fmt == "lowerLetter" || fmt == "upperLetter") {
    std::string o(1, (char)('a' + (n - 1) % 26));
    return fmt == "upperLetter" ? upper(o) : o;
  }
  if (fmt == "lowerRoman") return roman(n, false);
  if (fmt == "upperRoman") return roman(n, true);
  return std::to_string(n);
}

// ---- leer document.xml: párrafos, tablas y lo demás
inline void docx_run_parts(Docx& d, const XN& r, const XN& link, DPara& p);
inline void docx_para_kids(Docx& d, const XN& parent, const XN& link, DPara& p) {
  for (auto& k : parent.kids) {
    if (k.tag.empty() || k.tag == "w:pPr") continue;
    if (k.tag == "w:r") docx_run_parts(d, k, link, p);
    else if (k.tag == "w:hyperlink") {
      XN l = k;
      l.kids.clear();
      docx_para_kids(d, k, l, p);
    } else if (k.tag == "w:ins" || k.tag == "w:smartTag" || k.tag == "w:customXml" || k.tag == "w:fldSimple" || k.tag == "w:dir" || k.tag == "w:bdo") docx_para_kids(d, k, link, p);
    else if (k.tag == "w:sdt") {
      if (const XN* c = k.child("w:sdtContent")) docx_para_kids(d, *c, link, p);
    } else if (k.tag == "w:del" || k.tag == "w:proofErr" || k.tag == "w:moveFrom") continue;   // lo borrado con control de cambios se acepta
    else {
      DRun r;
      r.kind = 2;
      r.raw = k;
      r.link = link;
      p.runs.push_back(std::move(r));
    }
  }
}
// El tamaño de un dibujo (wp:extent, en EMU) y su imagen (a:blip r:embed).
inline bool docx_drawing(Docx& d, const XN& n, DRun& r) {
  std::function<void(const XN&)> walk = [&](const XN& x) {
    if (x.tag == "wp:extent") {
      r.pw = std::atof(attr(x.at, "cx").c_str()) / 12700.0;
      r.ph = std::atof(attr(x.at, "cy").c_str()) / 12700.0;
    }
    if (x.tag == "a:blip" || x.tag == "v:imagedata") {
      std::string id = attr(x.at, "r:embed");
      if (id.empty()) id = attr(x.at, "r:id");
      auto t = d.rels.find(id);
      if (t != d.rels.end() && r.pic < 0) {
        auto f = d.parts.find(t->second);
        Pic p;
        std::string e;
        if (f != d.parts.end() && load_pic(f->second, p, e)) {
          d.pics.push_back(std::move(p));
          r.pic = (int)d.pics.size() - 1;
        }
      }
    }
    if (x.tag == "v:shape") {   // VML: style="width:120pt;height:80pt"
      std::string st = attr(x.at, "style");
      auto num = [&](const char* key) {
        size_t a = st.find(key);
        return a == std::string::npos ? 0.0 : std::atof(st.c_str() + a + std::strlen(key));
      };
      if (r.pw <= 0) r.pw = num("width:");
      if (r.ph <= 0) r.ph = num("height:");
    }
    for (auto& k : x.kids) walk(k);
  };
  walk(n);
  return r.pic >= 0 || (r.pw > 0 && r.ph > 0);
}
inline void docx_run_parts(Docx& d, const XN& r, const XN& link, DPara& p) {
  DRun base;
  base.rat = r.at;
  base.link = link;
  if (const XN* rp = r.child("w:rPr")) {
    base.rpr = *rp;
    docx_rpr_into(rp, base.b, base.i, base.u, base.sz, base.color);
    for (const char* t : {"w:b", "w:bCs", "w:i", "w:iCs", "w:u", "w:sz", "w:szCs", "w:color"}) xn_set(base.rpr, t, nullptr, RPR_ORDER);
  } else base.rpr = XN::el("w:rPr");
  auto text_run = [&]() -> DRun& {
    if (p.runs.empty() || p.runs.back().kind != 0 || !p.runs.back().same_fmt(base) || p.runs.back().rat != base.rat) {
      DRun t = base;
      p.runs.push_back(t);
    }
    return p.runs.back();
  };
  for (auto& k : r.kids) {
    if (k.tag.empty() || k.tag == "w:rPr" || k.tag == "w:lastRenderedPageBreak" || k.tag == "w:softHyphen") continue;
    if (k.tag == "w:t") {
      std::string t;
      for (auto& x : k.kids)
        if (x.tag.empty()) t += xml_text(x.text);
      text_run().text += t;
    } else if (k.tag == "w:tab" || k.tag == "w:ptab") text_run().text += "\t";
    else if (k.tag == "w:br" || k.tag == "w:cr") {
      std::string ty = attr(k.at, "w:type");
      if (ty == "page" || ty == "column") {
        DRun o = base;
        o.kind = 2;
        XN rr = XN::el("w:r", r.at);
        rr.self = false;
        rr.kids = {k};
        o.raw = rr;
        p.runs.push_back(o);
      } else text_run().text += "\n";
    } else if (k.tag == "w:noBreakHyphen") text_run().text += "-";
    else {
      // una imagen, un campo, una nota…: un trozo aparte que se guarda igual
      DRun o = base;
      XN rr = XN::el("w:r", r.at);
      rr.self = false;
      if (const XN* rp = r.child("w:rPr")) rr.kids.push_back(*rp);
      rr.kids.push_back(k);
      o.raw = rr;
      o.kind = (k.tag == "w:drawing" || k.tag == "w:pict" || k.tag == "w:object") && docx_drawing(d, k, o) ? 1 : 2;
      o.text.clear();
      p.runs.push_back(o);
    }
  }
}
inline DPara docx_para(Docx& d, const XN& n) {
  DPara p;
  p.pat = n.at;
  if (const XN* pp = n.child("w:pPr")) {
    p.ppr = *pp;
    if (const XN* x = pp->child("w:pStyle")) p.style = x->val();
    if (const XN* x = pp->child("w:jc")) p.align = docx_jc(x->val());
    if (const XN* np = pp->child("w:numPr")) {
      if (const XN* x = np->child("w:numId")) p.num_id = std::atoi(x->val().c_str());
      if (const XN* x = np->child("w:ilvl")) p.ilvl = std::atoi(x->val().c_str());
    }
    for (const char* t : {"w:pStyle", "w:jc", "w:numPr"}) xn_set(p.ppr, t, nullptr, PPR_ORDER);
  } else p.ppr = XN::el("w:pPr");
  docx_para_kids(d, n, XN(), p);
  return p;
}
inline void docx_blocks(Docx& d, const XN& parent, std::vector<DBlock>& out, int depth = 0);
inline DTable docx_table(Docx& d, const XN& n, int depth) {
  DTable t;
  t.at = n.at;
  if (const XN* x = n.child("w:tblPr")) {
    t.tblpr = *x;
    if (const XN* b = x->child("w:tblBorders")) {
      bool any = false;
      for (auto& e : b->kids)
        if (!e.tag.empty() && e.val() != "nil" && e.val() != "none") any = true;
      t.borders = any;
    } else if (!x->child("w:tblStyle")) t.borders = false;
  } else t.tblpr = XN::el("w:tblPr");
  if (const XN* g = n.child("w:tblGrid")) {
    t.grid = *g;
    for (auto& c : g->kids)
      if (c.tag == "w:gridCol") t.cols.push_back(twips(attr(c.at, "w:w"), 72));
  }
  for (auto& r : n.kids) {
    if (r.tag != "w:tr") continue;
    DRow row;
    row.at = r.at;
    if (const XN* x = r.child("w:trPr")) row.trpr = *x;
    for (auto& c : r.kids) {
      const XN* cn = &c;
      if (c.tag == "w:sdt") {
        const XN* sc = c.child("w:sdtContent");
        cn = sc ? sc->child("w:tc") : nullptr;
        if (!cn) continue;
      }
      if (cn->tag != "w:tc") continue;
      DCell cell;
      cell.at = cn->at;
      if (const XN* x = cn->child("w:tcPr")) {
        cell.tcpr = *x;
        if (const XN* s = x->child("w:gridSpan")) cell.span = std::max(1, std::atoi(s->val().c_str()));
        if (const XN* v = x->child("w:vMerge")) cell.vcont = v->val() != "restart";
        if (const XN* s = x->child("w:shd")) {
          std::string f = attr(s->at, "w:fill");
          if (f.size() == 6 && f != "auto" && upper(f) != "FFFFFF") cell.fill = upper(f);
        }
      }
      docx_blocks(d, *cn, cell.blocks, depth + 1);
      if (cell.blocks.empty()) cell.blocks.push_back(DBlock());
      row.cells.push_back(std::move(cell));
    }
    t.rows.push_back(std::move(row));
  }
  // sin rejilla: columnas iguales
  size_t nc = 0;
  for (auto& r : t.rows) {
    size_t c = 0;
    for (auto& x : r.cells) c += (size_t)x.span;
    nc = std::max(nc, c);
  }
  while (t.cols.size() < nc) t.cols.push_back(t.cols.empty() ? 100 : t.cols.back());
  return t;
}
inline void docx_blocks(Docx& d, const XN& parent, std::vector<DBlock>& out, int depth) {
  for (auto& k : parent.kids) {
    if (k.tag.empty() || k.tag == "w:tcPr") continue;
    if (k.tag == "w:p") {
      DBlock b;
      b.p = docx_para(d, k);
      out.push_back(std::move(b));
    } else if (k.tag == "w:tbl" && depth < 6) {
      DBlock b;
      b.kind = 1;
      b.t = docx_table(d, k, depth);
      out.push_back(std::move(b));
    } else if (k.tag == "w:sdt") {
      if (const XN* c = k.child("w:sdtContent")) docx_blocks(d, *c, out, depth);
    } else if (k.tag == "w:sectPr" && &out == &d.body) d.sect = k;
    else if (k.tag == "w:customXml" || k.tag == "w:ins") docx_blocks(d, k, out, depth);
    else if (k.tag == "w:del") continue;
    else {
      DBlock b;
      b.kind = 2;
      b.raw = k;
      out.push_back(std::move(b));
    }
  }
}
inline void docx_page(Docx& d) {
  if (const XN* s = d.sect.child("w:pgSz")) {
    d.pw = twips(attr(s->at, "w:w"), d.pw);
    d.ph = twips(attr(s->at, "w:h"), d.ph);
  }
  if (const XN* m = d.sect.child("w:pgMar")) {
    d.mt = std::fabs(twips(attr(m->at, "w:top"), d.mt));
    d.mb = std::fabs(twips(attr(m->at, "w:bottom"), d.mb));
    d.ml = twips(attr(m->at, "w:left"), d.ml);
    d.mr = twips(attr(m->at, "w:right"), d.mr);
  }
  d.pw = std::max(150.0, d.pw);
  d.ph = std::max(150.0, d.ph);
  if (d.ml + d.mr > d.pw - 72) d.ml = d.mr = 36;
}
inline XN* docx_body_node(XN& dom) {
  XN* doc = dom.child("w:document");
  return doc ? doc->child("w:body") : nullptr;
}
inline bool read_docx(const std::string& raw, Docx& d, std::string& err) {
  if (!unzip(raw, d.parts) || !d.parts.count("word/document.xml")) { err = tx::ERR_DOCX; return false; }
  // las relaciones del documento (las imágenes)
  auto rl = d.parts.find("word/_rels/document.xml.rels");
  if (rl != d.parts.end()) {
    XN r = xn_read(rl->second);
    if (const XN* rs = r.child("Relationships"))
      for (auto& x : rs->kids)
        if (x.tag == "Relationship") {
          std::string t = attr(x.at, "Target");
          if (attr(x.at, "TargetMode") == "External") continue;
          if (t.compare(0, 1, "/") == 0) t = t.substr(1);
          else t = "word/" + t;
          d.rels[attr(x.at, "Id")] = t;
        }
  }
  docx_styles(d);
  docx_numbering(d);
  d.dom = xn_read(d.parts["word/document.xml"]);
  XN* body = docx_body_node(d.dom);
  if (!body) { err = tx::ERR_DOCX; return false; }
  docx_blocks(d, *body, d.body);
  if (d.body.empty()) d.body.push_back(DBlock());
  docx_page(d);
  return true;
}

// ---- escribir document.xml
inline std::string docx_t(const std::string& s) { return "<w:t xml:space=\"preserve\">" + xml_esc(s) + "</w:t>"; }
inline XN docx_run_xml(const DRun& r) {
  XN n = XN::el("w:r", r.rat);
  n.self = false;
  XN rp = r.rpr;
  rp.tag = "w:rPr";
  auto onoff = [&](const char* t, signed char v) {
    if (v < 0) return;
    XN x = XN::el(t, v ? "" : " w:val=\"0\"");
    xn_set(rp, t, &x, RPR_ORDER);
  };
  onoff("w:b", r.b);
  onoff("w:i", r.i);
  if (r.u >= 0) {
    XN x = XN::el("w:u", r.u ? " w:val=\"single\"" : " w:val=\"none\"");
    xn_set(rp, "w:u", &x, RPR_ORDER);
  }
  if (r.sz > 0) {
    std::string v = " w:val=\"" + std::to_string((int)std::lround(r.sz * 2)) + "\"";
    XN a = XN::el("w:sz", v), b = XN::el("w:szCs", v);
    xn_set(rp, "w:sz", &a, RPR_ORDER);
    xn_set(rp, "w:szCs", &b, RPR_ORDER);
  }
  if (!r.color.empty()) {
    XN c = XN::el("w:color", " w:val=\"" + r.color + "\"");
    xn_set(rp, "w:color", &c, RPR_ORDER);
  }
  if (!rp.kids.empty()) n.kids.push_back(rp);
  std::string buf;
  auto flush = [&]() {
    if (buf.empty()) return;
    XN t;
    t.text = docx_t(buf);
    n.kids.push_back(t);
    buf.clear();
  };
  for (size_t k = 0; k < r.text.size(); k++) {
    char c = r.text[k];
    if (c == '\t' || c == '\n') {
      flush();
      n.kids.push_back(XN::el(c == '\t' ? "w:tab" : "w:br"));
    } else buf += c;
  }
  flush();
  return n;
}
inline XN docx_para_xml(const DPara& p) {
  XN n = XN::el("w:p", p.pat);
  n.self = false;
  XN pp = p.ppr;
  pp.tag = "w:pPr";
  if (!p.style.empty()) {
    XN s = XN::el("w:pStyle", " w:val=\"" + xml_esc(p.style) + "\"");
    xn_set(pp, "w:pStyle", &s, PPR_ORDER);
  }
  if (p.num_id > 0) {
    XN np = XN::el("w:numPr");
    np.self = false;
    np.kids = {XN::el("w:ilvl", " w:val=\"" + std::to_string(p.ilvl) + "\""), XN::el("w:numId", " w:val=\"" + std::to_string(p.num_id) + "\"")};
    xn_set(pp, "w:numPr", &np, PPR_ORDER);
  }
  if (p.align >= 0) {
    static const char* jc[] = {"left", "center", "right", "both"};
    XN j = XN::el("w:jc", std::string(" w:val=\"") + jc[p.align] + "\"");
    xn_set(pp, "w:jc", &j, PPR_ORDER);
  }
  if (!pp.kids.empty()) n.kids.push_back(pp);
  // los trozos, con su hipervínculo alrededor (si lo tenían)
  XN* wrap = nullptr;
  std::string wrap_at;
  for (auto& r : p.runs) {
    XN x = r.kind == 0 ? docx_run_xml(r) : r.raw;
    if (r.kind == 0 && r.text.empty()) continue;
    if (!r.link.tag.empty()) {
      if (!wrap || wrap_at != r.link.at) {
        XN l = r.link;
        l.self = false;
        l.kids.clear();
        n.kids.push_back(l);
        wrap = &n.kids.back();
        wrap_at = r.link.at;
      }
      wrap->kids.push_back(x);
    } else {
      wrap = nullptr;
      n.kids.push_back(x);
    }
  }
  return n;
}
inline void docx_blocks_xml(const std::vector<DBlock>& bs, XN& out);
inline XN docx_table_xml(const DTable& t) {
  XN n = XN::el("w:tbl", t.at);
  n.self = false;
  XN tp = t.tblpr;
  tp.tag = "w:tblPr";
  n.kids.push_back(tp);
  XN g = t.grid;
  if (g.tag.empty()) {
    g = XN::el("w:tblGrid");
    for (double c : t.cols) g.kids.push_back(XN::el("w:gridCol", " w:w=\"" + std::to_string((int)std::lround(c * 20)) + "\""));
    g.self = g.kids.empty();
  }
  n.kids.push_back(g);
  for (auto& r : t.rows) {
    XN tr = XN::el("w:tr", r.at);
    tr.self = false;
    if (!r.trpr.tag.empty()) tr.kids.push_back(r.trpr);
    for (auto& c : r.cells) {
      XN tc = XN::el("w:tc", c.at);
      tc.self = false;
      if (!c.tcpr.tag.empty()) tc.kids.push_back(c.tcpr);
      docx_blocks_xml(c.blocks, tc);
      // una celda termina siempre en un párrafo
      if (tc.kids.empty() || tc.kids.back().tag != "w:p") tc.kids.push_back(XN::el("w:p"));
      tr.kids.push_back(tc);
    }
    n.kids.push_back(tr);
  }
  return n;
}
inline void docx_blocks_xml(const std::vector<DBlock>& bs, XN& out) {
  for (auto& b : bs) {
    if (b.kind == 0) out.kids.push_back(docx_para_xml(b.p));
    else if (b.kind == 1) out.kids.push_back(docx_table_xml(b.t));
    else out.kids.push_back(b.raw);
  }
}
inline std::string docx_ensure_ct(std::string ct, const std::string& part, const std::string& type) {
  if (ct.find("PartName=\"/" + part + "\"") != std::string::npos) return ct;
  size_t e = ct.rfind("</Types>");
  if (e == std::string::npos) return ct;
  return ct.substr(0, e) + "<Override PartName=\"/" + part + "\" ContentType=\"" + type + "\"/>" + ct.substr(e);
}
inline std::string write_docx(Docx& d) {
  XN dom = d.dom;
  XN* body = docx_body_node(dom);
  if (body) {
    body->kids.clear();
    body->self = false;
    docx_blocks_xml(d.body, *body);
    if (!d.sect.tag.empty()) body->kids.push_back(d.sect);
  }
  std::string xml = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\r\n";
  for (auto& k : dom.kids)
    if (!k.tag.empty()) xn_write(k, xml);
  d.parts["word/document.xml"] = xml;
  // en orden: [Content_Types].xml primero (como Word)
  std::vector<std::pair<std::string, std::string>> files;
  auto ct = d.parts.find("[Content_Types].xml");
  if (ct != d.parts.end()) files.push_back(*ct);
  for (auto& kv : d.parts)
    if (kv.first != "[Content_Types].xml") files.push_back(kv);
  return zip(files);
}

// ---- un documento nuevo (estilos con Título, Título 1-3 y Párrafo de lista; viñetas y números)
inline std::string docx_styles_xml() {
  auto heading = [](const char* id, const char* name, int sz, const char* color, int before, int after, int outline) {
    return std::string("<w:style w:type=\"paragraph\" w:styleId=\"") + id + "\"><w:name w:val=\"" + name +
           "\"/><w:basedOn w:val=\"Normal\"/><w:next w:val=\"Normal\"/><w:uiPriority w:val=\"9\"/><w:qFormat/><w:pPr><w:keepNext/><w:keepLines/><w:spacing w:before=\"" +
           std::to_string(before) + "\" w:after=\"" + std::to_string(after) + "\"/><w:outlineLvl w:val=\"" + std::to_string(outline) +
           "\"/></w:pPr><w:rPr><w:b/><w:bCs/><w:color w:val=\"" + color + "\"/><w:sz w:val=\"" + std::to_string(sz) + "\"/><w:szCs w:val=\"" + std::to_string(sz) + "\"/></w:rPr></w:style>";
  };
  return std::string("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\r\n") +
         "<w:styles xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\">"
         "<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii=\"Calibri\" w:hAnsi=\"Calibri\" w:eastAsia=\"Calibri\" w:cs=\"Calibri\"/><w:sz w:val=\"22\"/><w:szCs w:val=\"22\"/>"
         "<w:lang w:val=\"es-ES\"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after=\"120\" w:line=\"276\" w:lineRule=\"auto\"/></w:pPr></w:pPrDefault></w:docDefaults>"
         "<w:style w:type=\"paragraph\" w:default=\"1\" w:styleId=\"Normal\"><w:name w:val=\"Normal\"/><w:qFormat/></w:style>"
         "<w:style w:type=\"character\" w:default=\"1\" w:styleId=\"DefaultParagraphFont\"><w:name w:val=\"Default Paragraph Font\"/><w:uiPriority w:val=\"1\"/><w:semiHidden/></w:style>"
         "<w:style w:type=\"paragraph\" w:styleId=\"Title\"><w:name w:val=\"Title\"/><w:basedOn w:val=\"Normal\"/><w:next w:val=\"Normal\"/><w:uiPriority w:val=\"10\"/><w:qFormat/>"
         "<w:pPr><w:spacing w:after=\"240\"/></w:pPr><w:rPr><w:b/><w:bCs/><w:color w:val=\"1F2937\"/><w:sz w:val=\"48\"/><w:szCs w:val=\"48\"/></w:rPr></w:style>" +
         heading("Heading1", "heading 1", 32, "1D4ED8", 360, 120, 0) + heading("Heading2", "heading 2", 26, "1D4ED8", 240, 80, 1) +
         heading("Heading3", "heading 3", 24, "374151", 200, 60, 2) +
         "<w:style w:type=\"paragraph\" w:styleId=\"ListParagraph\"><w:name w:val=\"List Paragraph\"/><w:basedOn w:val=\"Normal\"/><w:uiPriority w:val=\"34\"/><w:qFormat/>"
         "<w:pPr><w:ind w:left=\"720\"/><w:contextualSpacing/></w:pPr></w:style>"
         "<w:style w:type=\"table\" w:default=\"1\" w:styleId=\"TableNormal\"><w:name w:val=\"Normal Table\"/><w:uiPriority w:val=\"99\"/><w:semiHidden/><w:tblPr><w:tblInd w:w=\"0\" w:type=\"dxa\"/>"
         "<w:tblCellMar><w:top w:w=\"0\" w:type=\"dxa\"/><w:left w:w=\"108\" w:type=\"dxa\"/><w:bottom w:w=\"0\" w:type=\"dxa\"/><w:right w:w=\"108\" w:type=\"dxa\"/></w:tblCellMar></w:tblPr></w:style>"
         "</w:styles>";
}
inline std::string docx_numbering_xml() {
  auto lvls = [](bool bullet) {
    std::string o;
    for (int l = 0; l < 3; l++) {
      static const char* bul[] = {"\xE2\x80\xA2", "\xE2\x97\xA6", "\xE2\x96\xAA"};
      static const char* fmt[] = {"decimal", "lowerLetter", "lowerRoman"};
      o += "<w:lvl w:ilvl=\"" + std::to_string(l) + "\"><w:start w:val=\"1\"/><w:numFmt w:val=\"" + (bullet ? "bullet" : fmt[l]) + "\"/><w:lvlText w:val=\"" +
           (bullet ? bul[l] : "%" + std::to_string(l + 1) + ".") + "\"/><w:lvlJc w:val=\"left\"/><w:pPr><w:ind w:left=\"" + std::to_string(720 * (l + 1)) +
           "\" w:hanging=\"360\"/></w:pPr></w:lvl>";
    }
    return o;
  };
  return std::string("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\r\n") +
         "<w:numbering xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\">"
         "<w:abstractNum w:abstractNumId=\"9001\"><w:multiLevelType w:val=\"hybridMultilevel\"/>" + lvls(true) + "</w:abstractNum>"
         "<w:abstractNum w:abstractNumId=\"9002\"><w:multiLevelType w:val=\"hybridMultilevel\"/>" + lvls(false) + "</w:abstractNum>"
         "<w:num w:numId=\"9001\"><w:abstractNumId w:val=\"9001\"/></w:num><w:num w:numId=\"9002\"><w:abstractNumId w:val=\"9002\"/></w:num></w:numbering>";
}
inline const char* DOCX_NS() {
  return " xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\""
         " xmlns:wp=\"http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing\" xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\""
         " xmlns:pic=\"http://schemas.openxmlformats.org/drawingml/2006/picture\"";
}
inline void new_docx(Docx& d) {
  d = Docx();
  d.parts["[Content_Types].xml"] =
      "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\r\n<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">"
      "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/>"
      "<Default Extension=\"png\" ContentType=\"image/png\"/><Default Extension=\"jpeg\" ContentType=\"image/jpeg\"/>"
      "<Override PartName=\"/word/document.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml\"/>"
      "<Override PartName=\"/word/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml\"/>"
      "<Override PartName=\"/word/numbering.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml\"/></Types>";
  d.parts["_rels/.rels"] =
      "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\r\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
      "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"word/document.xml\"/></Relationships>";
  d.parts["word/_rels/document.xml.rels"] =
      "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\r\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
      "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/>"
      "<Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering\" Target=\"numbering.xml\"/></Relationships>";
  d.parts["word/styles.xml"] = docx_styles_xml();
  d.parts["word/numbering.xml"] = docx_numbering_xml();
  d.parts["word/document.xml"] = std::string("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\r\n<w:document") + DOCX_NS() +
                                 "><w:body><w:p/><w:sectPr><w:pgSz w:w=\"11906\" w:h=\"16838\"/><w:pgMar w:top=\"1417\" w:right=\"1701\" w:bottom=\"1417\" w:left=\"1701\" "
                                 "w:header=\"708\" w:footer=\"708\" w:gutter=\"0\"/></w:sectPr></w:body></w:document>";
  std::string e;
  read_docx(zip({{"[Content_Types].xml", d.parts["[Content_Types].xml"]}, {"_rels/.rels", d.parts["_rels/.rels"]}, {"word/_rels/document.xml.rels", d.parts["word/_rels/document.xml.rels"]},
                 {"word/styles.xml", d.parts["word/styles.xml"]}, {"word/numbering.xml", d.parts["word/numbering.xml"]}, {"word/document.xml", d.parts["word/document.xml"]}}),
            d, e);
}
// Un estilo por su nombre («heading 1», «Title»…): su id, o se añade a styles.xml si el documento no lo trae.
inline std::string docx_style_id(Docx& d, const std::string& name) {
  for (auto& [id, s] : d.styles)
    if (s.para && fold(s.name) == fold(name)) return id;
  // añadirlo desde nuestra plantilla
  XN ours = xn_read(docx_styles_xml());
  const XN* os = ours.child("w:styles");
  const XN* def = nullptr;
  for (auto& k : os->kids)
    if (k.tag == "w:style" && k.child("w:name") && fold(k.child("w:name")->val()) == fold(name)) def = &k;
  if (!def) return "";
  std::string id = xml_text(attr(def->at, "w:styleId"));
  XN st = *def;
  if (!d.def_para.empty() && d.def_para != "Normal")   // basado en el normal de este documento
    if (XN* b = st.child("w:basedOn")) b->at = " w:val=\"" + xml_esc(d.def_para) + "\"";
  if (XN* nx = st.child("w:next")) nx->at = " w:val=\"" + xml_esc(d.def_para.empty() ? std::string("Normal") : d.def_para) + "\"";
  auto it = d.parts.find("word/styles.xml");
  if (it == d.parts.end()) {
    d.parts["word/styles.xml"] = docx_styles_xml();
    d.parts["[Content_Types].xml"] = docx_ensure_ct(d.parts["[Content_Types].xml"], "word/styles.xml", "application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml");
    std::string& rels = d.parts["word/_rels/document.xml.rels"];
    size_t e = rels.rfind("</Relationships>");
    if (e != std::string::npos)
      rels.insert(e, "<Relationship Id=\"rIdDms1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/>");
  } else {
    std::string& s = it->second;
    size_t e = s.rfind("</w:styles>");
    if (e != std::string::npos) s.insert(e, xn_str(st));
  }
  d.styles.clear();
  docx_styles(d);
  return id;
}
// Las listas de viñetas y de números: las nuestras (9001 y 9002), añadidas si hace falta.
inline int docx_list_id(Docx& d, bool numbered) {
  int want = numbered ? 9002 : 9001;
  if (d.nums.count(want)) return want;
  auto it = d.parts.find("word/numbering.xml");
  XN ours = xn_read(docx_numbering_xml());
  const XN* on = ours.child("w:numbering");
  if (it == d.parts.end()) {
    d.parts["word/numbering.xml"] = docx_numbering_xml();
    d.parts["[Content_Types].xml"] = docx_ensure_ct(d.parts["[Content_Types].xml"], "word/numbering.xml", "application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml");
    std::string& rels = d.parts["word/_rels/document.xml.rels"];
    size_t e = rels.rfind("</Relationships>");
    if (e != std::string::npos)
      rels.insert(e, "<Relationship Id=\"rIdDms2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering\" Target=\"numbering.xml\"/>");
  } else {
    // abstractNum antes del primer <w:num>; los <w:num> al final
    XN root = xn_read(it->second);
    XN* nb = root.child("w:numbering");
    if (!nb) return 0;
    size_t first_num = nb->kids.size();
    for (size_t k = 0; k < nb->kids.size(); k++)
      if (nb->kids[k].tag == "w:num") { first_num = k; break; }
    std::vector<XN> absn, numn;
    for (auto& k : on->kids) (k.tag == "w:abstractNum" ? absn : numn).push_back(k);
    nb->kids.insert(nb->kids.begin() + (long)first_num, absn.begin(), absn.end());
    for (auto& n : numn)
      if (n.tag == "w:num") nb->kids.push_back(n);
    std::string o = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\r\n";
    for (auto& k : root.kids)
      if (!k.tag.empty()) xn_write(k, o);
    it->second = o;
  }
  d.nums.clear();
  docx_numbering(d);
  return want;
}

// ---- los párrafos en orden de lectura (también los de las celdas) y las posiciones
struct PRef {
  std::vector<DBlock>* c = nullptr;
  size_t i = 0;
  int depth = 0;   // 0 el cuerpo; 1+ dentro de una tabla
  DPara& p() const { return (*c)[i].p; }
};
inline void docx_walk(std::vector<DBlock>& bs, std::vector<PRef>& out, int depth) {
  for (size_t k = 0; k < bs.size(); k++) {
    if (bs[k].kind == 0) out.push_back({&bs, k, depth});
    else if (bs[k].kind == 1)
      for (auto& r : bs[k].t.rows)
        for (auto& c : r.cells) docx_walk(c.blocks, out, depth + 1);
  }
}
inline std::vector<PRef> docx_paras(Docx& d) {
  std::vector<PRef> v;
  docx_walk(d.body, v, 0);
  return v;
}
static const char* const DOCX_OBJ = "\xEF\xBF\xBC";   // una imagen ocupa un carácter (U+FFFC)
inline size_t run_len(const DRun& r) { return r.kind == 0 ? r.text.size() : r.kind == 1 ? 3 : 0; }
inline std::string para_text(const DPara& p, bool objs = true) {
  std::string o;
  for (auto& r : p.runs) {
    if (r.kind == 0) o += r.text;
    else if (r.kind == 1 && objs) o += DOCX_OBJ;
  }
  return o;
}
inline size_t para_len(const DPara& p) {
  size_t n = 0;
  for (auto& r : p.runs) n += run_len(r);
  return n;
}
// El texto de todo el documento (para buscar o para la IA): un párrafo por línea, celdas con tabulador.
inline void docx_text_of(const std::vector<DBlock>& bs, std::string& o) {
  for (auto& b : bs) {
    if (b.kind == 0) o += para_text(b.p, false) + "\n";
    else if (b.kind == 1)
      for (auto& r : b.t.rows) {
        std::string line;
        for (auto& c : r.cells) {
          std::string ct;
          docx_text_of(c.blocks, ct);
          while (!ct.empty() && ct.back() == '\n') ct.pop_back();
          for (auto& ch : ct)
            if (ch == '\n') ch = ' ';
          line += (line.empty() ? "" : "\t") + ct;
        }
        o += line + "\n";
      }
  }
}
inline std::string docx_text(const Docx& d) {
  std::string o;
  docx_text_of(d.body, o);
  return o;
}
// Partir el trozo que contiene «off» para que empiece uno nuevo justo ahí; devuelve su índice.
inline size_t para_cut(DPara& p, size_t off) {
  size_t at = 0;
  for (size_t k = 0; k < p.runs.size(); k++) {
    size_t n = run_len(p.runs[k]);
    if (off == at) return k;
    if (off < at + n) {
      if (p.runs[k].kind != 0) return k + 1;   // dentro de una imagen: después
      DRun tail = p.runs[k];
      tail.text = p.runs[k].text.substr(off - at);
      p.runs[k].text.resize(off - at);
      p.runs.insert(p.runs.begin() + (long)k + 1, tail);
      return k + 1;
    }
    at += n;
  }
  return p.runs.size();
}
inline void para_merge_runs(DPara& p) {
  for (size_t k = 1; k < p.runs.size();) {
    if (p.runs[k - 1].kind == 0 && p.runs[k].kind == 0 && p.runs[k - 1].same_fmt(p.runs[k]) && p.runs[k - 1].rat == p.runs[k].rat) {
      p.runs[k - 1].text += p.runs[k].text;
      p.runs.erase(p.runs.begin() + (long)k);
    } else if (p.runs[k].kind == 0 && p.runs[k].text.empty() && p.runs.size() > 1) p.runs.erase(p.runs.begin() + (long)k);
    else k++;
  }
}
// Escribir texto (sin saltos de párrafo) en «off», con el formato de lo que hay justo antes.
inline size_t para_insert(DPara& p, size_t off, const std::string& text, const DRun* fmt = nullptr) {
  if (text.empty()) return off;
  size_t k = para_cut(p, off);
  DRun* into = nullptr;
  if (fmt) {
    DRun r = *fmt;
    r.kind = 0;
    r.text = text;
    p.runs.insert(p.runs.begin() + (long)k, r);
    para_merge_runs(p);
    return off + text.size();
  }
  if (k > 0 && p.runs[k - 1].kind == 0) into = &p.runs[k - 1];
  else if (k < p.runs.size() && p.runs[k].kind == 0) {
    p.runs[k].text = text + p.runs[k].text;
    return off + text.size();
  }
  if (into) into->text += text;
  else {
    DRun r;
    // el formato del primer texto del párrafo, si lo hay
    for (auto& x : p.runs)
      if (x.kind == 0) { r = x; break; }
    r.kind = 0;
    r.text = text;
    if (r.rpr.tag.empty()) r.rpr = XN::el("w:rPr");
    r.link = XN();
    p.runs.insert(p.runs.begin() + (long)k, r);
  }
  return off + text.size();
}
// Borrar los bytes [a, b) de un párrafo (las imágenes que caen dentro, también).
inline void para_erase(DPara& p, size_t a, size_t b) {
  if (b <= a) return;
  size_t ka = para_cut(p, a), kb = para_cut(p, b);
  // el corte de b puede haber movido ka? no: b > a y se corta detrás
  std::vector<DRun> keep;
  for (size_t k = 0; k < p.runs.size(); k++)
    if (k < ka || k >= kb || p.runs[k].kind == 2) keep.push_back(p.runs[k]);   // los marcadores se quedan
  p.runs = keep;
  para_merge_runs(p);
}
// El formato del texto en «off» (el de su izquierda), para seguir escribiendo igual.
inline DRun para_fmt_at(const DPara& p, size_t off) {
  size_t at = 0;
  const DRun* last = nullptr;
  for (auto& r : p.runs) {
    size_t n = run_len(r);
    if (r.kind == 0) {
      if (at < off || (!last && at <= off)) last = &r;
      if (off > at && off <= at + n) return r;
    }
    at += n;
  }
  if (last) return *last;
  DRun r;
  r.rpr = XN::el("w:rPr");
  return r;
}
inline DPara para_tail(DPara& p, size_t off) {
  size_t k = para_cut(p, off);
  DPara t = p;
  t.runs.assign(p.runs.begin() + (long)k, p.runs.end());
  p.runs.resize(k);
  if (t.runs.empty() || std::none_of(t.runs.begin(), t.runs.end(), [](const DRun& r) { return r.kind == 0; })) {
    DRun f = para_fmt_at(p, off);
    f.text.clear();
    f.link = XN();
    t.runs.insert(t.runs.begin(), f);
  }
  // el párrafo nuevo no se lleva los atributos únicos (w14:paraId) del de arriba
  t.pat.clear();
  return t;
}

// ---- editar: posiciones (párrafo en orden de lectura, byte dentro de su texto)
struct DPos {
  int p = 0;
  size_t off = 0;
  bool operator<(const DPos& o) const { return p < o.p || (p == o.p && off < o.off); }
  bool operator==(const DPos& o) const { return p == o.p && off == o.off; }
  bool operator!=(const DPos& o) const { return !(*this == o); }
};
// Partir el párrafo en «at» (Intro): el nuevo va detrás, en el mismo sitio (cuerpo o celda).
inline DPos docx_split(Docx& d, DPos at) {
  auto ps = docx_paras(d);
  if (at.p < 0 || at.p >= (int)ps.size()) return at;
  PRef r = ps[(size_t)at.p];
  DPara& p = r.p();
  bool at_end = at.off >= para_len(p);
  DBlock nb;
  nb.p = para_tail(p, at.off);
  // tras un título, al final, sigue el estilo «siguiente» (el normal)
  if (at_end && !p.style.empty()) {
    auto s = d.styles.find(p.style);
    if (s != d.styles.end() && s->second.next != p.style) {
      nb.p.style = s->second.next == d.def_para ? "" : s->second.next;
      for (auto& x : nb.p.runs)
        if (x.kind == 0) { x.b = x.i = x.u = -1; x.sz = 0; x.color.clear(); }
    }
  }
  r.c->insert(r.c->begin() + (long)r.i + 1, nb);
  d.version++;
  return {at.p + 1, 0};
}
// Unir el párrafo «p» con el de antes (Retroceso al principio), si están en el mismo sitio.
inline DPos docx_join_prev(Docx& d, int pi) {
  auto ps = docx_paras(d);
  if (pi <= 0 || pi >= (int)ps.size()) return {pi, 0};
  PRef a = ps[(size_t)pi - 1], b = ps[(size_t)pi];
  if (a.c != b.c || a.i + 1 != b.i) return {pi, 0};
  DPara& pa = a.p();
  size_t off = para_len(pa);
  DPara pb_ = b.p();
  // si el de antes está vacío, se queda el formato del de después
  if (para_len(pa) == 0 && std::none_of(pa.runs.begin(), pa.runs.end(), [](const DRun& r) { return r.kind == 2; })) {
    pb_.pat = pa.pat;
    pa = pb_;
  } else {
    for (auto& r : pb_.runs) pa.runs.push_back(r);
    para_merge_runs(pa);
  }
  b.c->erase(b.c->begin() + (long)b.i);
  d.version++;
  return {pi - 1, off};
}
// Borrar de «a» a «b» (en orden). Entre párrafos del mismo sitio se unen; en sitios distintos
// (del cuerpo a una celda) se borra cada trozo sin unirlos.
inline DPos docx_erase(Docx& d, DPos a, DPos b) {
  if (b < a) std::swap(a, b);
  if (a == b) return a;
  auto ps = docx_paras(d);
  if (a.p < 0 || b.p >= (int)ps.size()) return a;
  if (a.p == b.p) {
    para_erase(ps[(size_t)a.p].p(), a.off, b.off);
    d.version++;
    return a;
  }
  PRef ra = ps[(size_t)a.p], rb = ps[(size_t)b.p];
  if (ra.c == rb.c) {
    DPara& pa = ra.p();
    para_erase(pa, a.off, para_len(pa));
    DPara tail = rb.p();
    para_erase(tail, 0, b.off);
    for (auto& r : tail.runs) pa.runs.push_back(r);
    para_merge_runs(pa);
    ra.c->erase(ra.c->begin() + (long)ra.i + 1, ra.c->begin() + (long)rb.i + 1);
  } else {
    // cada párrafo por su lado: el primero hasta el final, los de en medio vacíos, el último desde el principio
    for (int k = b.p; k >= a.p; k--) {
      DPara& p = ps[(size_t)k].p();
      size_t from = k == a.p ? a.off : 0, to = k == b.p ? b.off : para_len(p);
      para_erase(p, from, to);
    }
  }
  d.version++;
  return a;
}
// Pegar texto con saltos de línea: cada línea, un párrafo.
inline DPos docx_insert(Docx& d, DPos at, const std::string& text, const DRun* fmt = nullptr) {
  auto ps = docx_paras(d);
  if (at.p < 0 || at.p >= (int)ps.size()) return at;
  size_t a = 0;
  while (true) {
    size_t e = text.find('\n', a);
    std::string line = text.substr(a, e == std::string::npos ? std::string::npos : e - a);
    if (!line.empty() && line.back() == '\r') line.pop_back();
    ps = docx_paras(d);
    at.off = para_insert(ps[(size_t)at.p].p(), at.off, line, fmt);
    if (e == std::string::npos) break;
    at = docx_split(d, at);
    a = e + 1;
  }
  d.version++;
  return at;
}
// Lo que hay entre dos posiciones, como texto (para copiar).
inline std::string docx_range_text(Docx& d, DPos a, DPos b) {
  if (b < a) std::swap(a, b);
  auto ps = docx_paras(d);
  std::string o;
  for (int k = a.p; k <= b.p && k < (int)ps.size(); k++) {
    std::string t = para_text(ps[(size_t)k].p(), false);
    // con imágenes el texto sin ellas no casa con los bytes: se cuentan con ellas
    std::string full = para_text(ps[(size_t)k].p());
    size_t from = k == a.p ? a.off : 0, to = k == b.p ? b.off : full.size();
    std::string part = full.substr(std::min(from, full.size()), to > from ? to - from : 0);
    for (size_t q; (q = part.find(DOCX_OBJ)) != std::string::npos;) part.erase(q, 3);
    o += part;
    if (k < b.p) o += "\n";
  }
  return o;
}
// Aplicar un cambio de formato al texto entre dos posiciones.
inline void docx_format(Docx& d, DPos a, DPos b, const std::function<void(DRun&)>& fn) {
  if (b < a) std::swap(a, b);
  auto ps = docx_paras(d);
  for (int k = a.p; k <= b.p && k < (int)ps.size(); k++) {
    DPara& p = ps[(size_t)k].p();
    size_t from = k == a.p ? a.off : 0, to = k == b.p ? b.off : para_len(p);
    if (to <= from) continue;
    size_t ka = para_cut(p, from), kb = para_cut(p, to);
    for (size_t r = ka; r < kb && r < p.runs.size(); r++)
      if (p.runs[r].kind == 0) fn(p.runs[r]);
    para_merge_runs(p);
  }
  d.version++;
}
// ¿El texto de un trozo se ve en negrita (o cursiva, subrayado) con su estilo?
inline bool docx_eff(const Docx& d, const DPara& p, const DRun& r, int which) {
  signed char v = which == 0 ? r.b : which == 1 ? r.i : r.u;
  if (v >= 0) return v == 1;
  auto s = d.styles.find(p.style.empty() ? d.def_para : p.style);
  if (s == d.styles.end()) return false;
  signed char sv = which == 0 ? s->second.b : which == 1 ? s->second.i : s->second.u;
  return sv == 1;
}
// ¿Todo lo elegido está ya en negrita (etc.)? Entonces el botón la quita.
inline bool docx_all(Docx& d, DPos a, DPos b, int which) {
  if (b < a) std::swap(a, b);
  auto ps = docx_paras(d);
  bool any = false;
  for (int k = a.p; k <= b.p && k < (int)ps.size(); k++) {
    DPara& p = ps[(size_t)k].p();
    size_t at = 0, from = k == a.p ? a.off : 0, to = k == b.p ? b.off : para_len(p);
    for (auto& r : p.runs) {
      size_t n = run_len(r);
      if (r.kind == 0 && at + n > from && at < to && !r.text.empty()) {
        any = true;
        if (!docx_eff(d, p, r, which)) return false;
      }
      at += n;
    }
  }
  return any;
}
inline void docx_paras_do(Docx& d, int pa, int pb_, const std::function<void(DPara&)>& fn) {
  if (pb_ < pa) std::swap(pa, pb_);
  auto ps = docx_paras(d);
  for (int k = pa; k <= pb_ && k < (int)ps.size(); k++) fn(ps[(size_t)k].p());
  d.version++;
}
// Una tabla nueva con su rejilla y bordes finos; la primera fila, en negrita si «head».
inline DTable docx_make_table(const std::vector<std::vector<std::string>>& rows, const std::vector<double>& cols, bool head, const std::vector<int>& right = {}) {
  DTable t;
  t.cols = cols;
  t.tblpr = xn_read("<w:tblPr><w:tblW w:w=\"0\" w:type=\"auto\"/><w:tblBorders><w:top w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"BFBFBF\"/>"
                    "<w:left w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"BFBFBF\"/><w:bottom w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"BFBFBF\"/>"
                    "<w:right w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"BFBFBF\"/><w:insideH w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"BFBFBF\"/>"
                    "<w:insideV w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"BFBFBF\"/></w:tblBorders><w:tblLayout w:type=\"fixed\"/>"
                    "<w:tblCellMar><w:left w:w=\"85\" w:type=\"dxa\"/><w:right w:w=\"85\" w:type=\"dxa\"/></w:tblCellMar></w:tblPr>")
                .kids[0];
  for (size_t r = 0; r < rows.size(); r++) {
    DRow row;
    for (size_t c = 0; c < rows[r].size(); c++) {
      DCell cell;
      std::string w = std::to_string((int)std::lround((c < cols.size() ? cols[c] : 72) * 20));
      std::string shd = head && r == 0 ? "<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"E8EEF7\"/>" : "";
      cell.tcpr = xn_read("<w:tcPr><w:tcW w:w=\"" + w + "\" w:type=\"dxa\"/>" + shd + "</w:tcPr>").kids[0];
      if (head && r == 0) cell.fill = "E8EEF7";
      DBlock b;
      b.p.ppr = xn_read("<w:pPr><w:spacing w:before=\"20\" w:after=\"20\" w:line=\"240\" w:lineRule=\"auto\"/></w:pPr>").kids[0];
      if (std::find(right.begin(), right.end(), (int)c) != right.end()) b.p.align = 2;
      DRun t;
      t.rpr = XN::el("w:rPr");
      t.text = rows[r][c];
      t.sz = 10;
      if (head && r == 0) t.b = 1;
      b.p.runs.push_back(t);
      cell.blocks.push_back(b);
      row.cells.push_back(cell);
    }
    t.rows.push_back(row);
  }
  t.grid = XN::el("w:tblGrid");
  for (double c : cols) t.grid.kids.push_back(XN::el("w:gridCol", " w:w=\"" + std::to_string((int)std::lround(c * 20)) + "\""));
  t.grid.self = false;
  return t;
}
inline DBlock docx_text_para(const std::string& text, const std::string& style = "", signed char bold = -1, int align = -1) {
  DBlock b;
  b.p.style = style;
  b.p.align = align;
  b.p.ppr = XN::el("w:pPr");
  DRun r;
  r.rpr = XN::el("w:rPr");
  r.text = text;
  r.b = bold;
  b.p.runs.push_back(r);
  return b;
}

// ---- el .doc de Word 97-2003: el texto (con sus párrafos y tablas), por la tabla de piezas
inline bool read_doc(const std::string& raw, Docx& d, std::string& err) {
  std::string wd, tb;
  if (!cfb_stream(raw, "WordDocument", wd) || wd.size() < 0x1AA || le(wd, 0, 2) != 0xA5EC) { err = tx::ERR_DOC; return false; }
  bool which = (le(wd, 0x0A, 2) & 0x0200) != 0;
  if ((le(wd, 0x0A, 2) & 0x0100)) { err = tx::ERR_DOC_LOCKED; return false; }   // fEncrypted
  if (!cfb_stream(raw, which ? "1Table" : "0Table", tb)) { err = tx::ERR_DOC; return false; }
  uint32_t fc = le(wd, 0x1A2, 4), lcb = le(wd, 0x1A6, 4);
  if (fc + lcb > tb.size() || lcb < 5) { err = tx::ERR_DOC; return false; }
  std::string clx = tb.substr(fc, lcb), text;
  size_t i = 0;
  while (i < clx.size() && clx[i] == 0x01) i += 3 + le(clx, i + 1, 2);   // Prc: se saltan
  if (i + 5 > clx.size() || clx[i] != 0x02) { err = tx::ERR_DOC; return false; }
  uint32_t n = le(clx, i + 1, 4);
  std::string plc = clx.substr(i + 5, std::min<size_t>(n, clx.size() - i - 5));
  size_t pieces = plc.size() >= 4 ? (plc.size() - 4) / 12 : 0;
  for (size_t k = 0; k < pieces; k++) {
    uint32_t cp0 = le(plc, k * 4, 4), cp1 = le(plc, (k + 1) * 4, 4);
    uint32_t pfc = le(plc, (pieces + 1) * 4 + k * 8 + 2, 4);
    if (cp1 < cp0 || cp1 - cp0 > 50000000) continue;
    bool comp = (pfc & 0x40000000) != 0;
    size_t len = cp1 - cp0;
    if (comp) {
      size_t at = (pfc & 0x3FFFFFFF) / 2;
      if (at + len <= wd.size()) text += decode(wd.substr(at, len), "1252");
    } else {
      size_t at = pfc;
      for (size_t c = 0; c < len && at + c * 2 + 1 < wd.size(); c++) {
        unsigned u = (unsigned char)wd[at + c * 2] | ((unsigned char)wd[at + c * 2 + 1] << 8);
        char buf[8];
        int m = fl_utf8encode(u, buf);
        text.append(buf, (size_t)m);
      }
    }
  }
  // Los campos: se queda su resultado (entre 0x14 y 0x15), sin el código (entre 0x13 y 0x14).
  std::string clean;
  std::vector<bool> in_code;
  for (char ch : text) {
    if (ch == 0x13) { in_code.push_back(true); continue; }
    if (ch == 0x14) { if (!in_code.empty()) in_code.back() = false; continue; }
    if (ch == 0x15) { if (!in_code.empty()) in_code.pop_back(); continue; }
    if (!in_code.empty() && in_code.back()) continue;
    clean += ch;
  }
  new_docx(d);
  d.kind = 1;
  d.body.clear();
  DTable table;
  std::vector<std::string> row;
  std::string cur;
  bool last_cell = false;
  auto flush_table = [&]() {
    if (table.rows.empty()) return;
    size_t nc = 0;
    for (auto& r : table.rows) nc = std::max(nc, r.cells.size());
    std::vector<std::vector<std::string>> rows;
    for (auto& r : table.rows) {
      std::vector<std::string> cells;
      for (auto& c : r.cells) cells.push_back(para_text(c.blocks[0].p, false));
      cells.resize(nc);
      rows.push_back(cells);
    }
    DBlock b;
    b.kind = 1;
    b.t = docx_make_table(rows, std::vector<double>(nc, (d.pw - d.ml - d.mr) / std::max<size_t>(1, nc)), false);
    d.body.push_back(b);
    table = DTable();
  };
  for (size_t k = 0; k <= clean.size(); k++) {
    char ch = k < clean.size() ? clean[k] : '\r';
    if (ch == 0x07) {   // fin de celda; dos seguidos: fin de fila
      if (last_cell && cur.empty()) {
        DRow r;
        for (auto& c : row) {
          DCell cell;
          cell.blocks.push_back(docx_text_para(c));
          r.cells.push_back(cell);
        }
        table.rows.push_back(r);
        row.clear();
        last_cell = false;
      } else {
        row.push_back(cur);
        cur.clear();
        last_cell = true;
      }
      continue;
    }
    if (ch == '\r' || ch == 0x0C) {
      if (!row.empty() || last_cell) { cur += "\n"; continue; }   // un párrafo dentro de una celda
      flush_table();
      if (k < clean.size() || !cur.empty()) d.body.push_back(docx_text_para(cur));
      cur.clear();
      continue;
    }
    last_cell = false;
    if (ch == 0x0B) { cur += "\n"; continue; }
    if (ch == 0x1E) { cur += "-"; continue; }
    if ((unsigned char)ch < 0x20 && ch != '\t') continue;
    cur += ch;
  }
  flush_table();
  if (d.body.empty()) d.body.push_back(docx_text_para(""));
  return true;
}

// ---- el presupuesto en un documento de Word: datos, resumen por capítulos y totales
// Con un espacio que no se parte antes de la moneda y del %: «40,39 %» no se corta en dos líneas.
inline std::string docx_money(double v, const std::string& cur) { return number(v) + (cur.empty() ? "" : cur == "EUR" ? "\xC2\xA0\xE2\x82\xAC" : "\xC2\xA0" + cur); }
inline std::string docx_pct(double v) {
  std::string s = pct(v);
  size_t sp = s.rfind(" %");
  return sp == std::string::npos ? s : s.substr(0, sp) + "\xC2\xA0%";
}
inline void docx_from_budget(Docx& d, const Budget& b) {
  new_docx(d);
  d.body.clear();
  std::string title = docx_style_id(d, "Title"), h1 = docx_style_id(d, "heading 1"), h2 = docx_style_id(d, "heading 2");
  const Concept* root = b.get(b.root);
  std::string name = root ? root->name : "";
  d.body.push_back(docx_text_para(name, title));
  d.body.push_back(docx_text_para(fmt(tx::DOCX_BUDGET_SUB, {b.owner.empty() ? std::string("—") : b.owner, docx_money(b.total(b.root), b.currency)})));
  d.body.push_back(docx_text_para(tx::DOCX_BUDGET_H1, h1));
  d.body.push_back(docx_text_para(tx::DOCX_BUDGET_INTRO));
  double total = b.total(b.root);
  std::vector<std::vector<std::string>> rows = {{tx::DOCX_COL_CODE, tx::DOCX_COL_CHAPTER, tx::DOCX_COL_AMOUNT, "%"}};
  for (auto& l : b.lines(b.root)) {
    const Concept* c = b.get(l.code);
    rows.push_back({bare_code(l.code), c ? c->name : "", docx_money(l.amount, ""), docx_pct(total > 0 ? l.amount / total * 100 : 0)});
  }
  rows.push_back({"", tx::DOCX_PEM, docx_money(total, ""), docx_pct(100)});
  double cw = d.pw - d.ml - d.mr;
  auto bold_last = [](DTable& t) {
    for (auto& c : t.rows.back().cells)
      for (auto& bl : c.blocks)
        for (auto& r : bl.p.runs) r.b = 1;
  };
  DBlock tb;
  tb.kind = 1;
  tb.t = docx_make_table(rows, {cw * 0.13, cw * 0.54, cw * 0.19, cw * 0.14}, true, {2, 3});
  bold_last(tb.t);
  d.body.push_back(tb);
  d.body.push_back(docx_text_para(""));
  d.body.push_back(docx_text_para(tx::DOCX_BUDGET_H2, h2));
  // el cierre, como en el informe del presupuesto (estándar o APU)
  auto cl = b.closing(total);
  std::vector<std::vector<std::string>> sum = {{tx::DOCX_COL_CONCEPT, tx::DOCX_COL_AMOUNT}};
  for (auto& x : cl) sum.push_back({x.label, docx_money(x.v, b.currency)});
  DBlock sb;
  sb.kind = 1;
  sb.t = docx_make_table(sum, {cw * 0.6, cw * 0.4}, true, {1});
  for (size_t k = 0; k < cl.size(); k++)
    if (cl[k].strong || k + 1 == cl.size())
      for (auto& c : sb.t.rows[k + 1].cells)
        for (auto& bl : c.blocks)
          for (auto& r : bl.p.runs) r.b = 1;
  d.body.push_back(sb);
  d.body.push_back(docx_text_para(""));
  d.body.push_back(docx_text_para(fmt(tx::DOCX_BUDGET_SIGN, {docx_money(cl.empty() ? total : cl.back().v, b.currency)})));
  d.version++;
}
// DMS_BUDGET_DOCPROBE=archivo: abre un Word, cuenta lo que trae y lo guarda de vuelta (y lo vuelve a abrir).
inline int doc_probe(const std::string& path) {
  std::string raw, err;
  if (!read_file(path, raw)) { std::printf("error read\n"); return 1; }
  Docx d;
  bool ok = is_zip(raw) ? read_docx(raw, d, err) : read_doc(raw, d, err);
  if (!ok) { std::printf("error %s\n", err.c_str()); return 1; }
  auto ps = docx_paras(d);
  size_t tables = 0, pics = 0, raws = 0;
  std::function<void(const std::vector<DBlock>&)> count = [&](const std::vector<DBlock>& bs) {
    for (auto& b : bs) {
      if (b.kind == 1) {
        tables++;
        for (auto& r : b.t.rows)
          for (auto& c : r.cells) count(c.blocks);
      }
      if (b.kind == 0)
        for (auto& r : b.p.runs) { pics += r.kind == 1; raws += r.kind == 2; }
    }
  };
  count(d.body);
  std::string t = docx_text(d);
  std::printf("paras %zu tables %zu pics %zu raws %zu chars %zu styles %zu nums %zu page %.0fx%.0f\n", ps.size(), tables, pics, raws, t.size(), d.styles.size(), d.nums.size(), d.pw, d.ph);
  std::string out = write_docx(d);
  Docx back;
  bool rt = read_docx(out, back, err);
  std::printf("roundtrip %d same-text %d\n", rt ? 1 : 0, rt && docx_text(back) == t ? 1 : 0);
  if (const char* o = std::getenv("DMS_BUDGET_DOCOUT")) write_file(o, out);
  return 0;
}

// ---- SQLite: la obra en un archivo .sqlite para compartirla. SQLite viene con
// el sistema (libsqlite3 en macOS y Linux, winsqlite3.dll en Windows 10 y 11)
// y se carga al usarlo: no hace falta nada más.
struct Sqlite {
  bool tried = false, ok = false;
  int (*open_v2)(const char*, void**, int, const char*) = nullptr;
  int (*prepare_v2)(void*, const char*, int, void**, const char**) = nullptr;
  int (*step)(void*) = nullptr;
  int (*reset)(void*) = nullptr;
  const unsigned char* (*column_text)(void*, int) = nullptr;
  double (*column_double)(void*, int) = nullptr;
  int (*column_type)(void*, int) = nullptr;
  int (*bind_text_)(void*, int, const char*, int, void (*)(void*)) = nullptr;
  int (*bind_double)(void*, int, double) = nullptr;
  int (*bind_null)(void*, int) = nullptr;
  int (*finalize)(void*) = nullptr;
  int (*close)(void*) = nullptr;
  int (*exec)(void*, const char*, void*, void*, char**) = nullptr;
  const char* (*errmsg)(void*) = nullptr;
  template <class F>
  static void get(void* lib, F& f, const char* name) {
#ifdef _WIN32
    f = reinterpret_cast<F>(reinterpret_cast<void*>(GetProcAddress((HMODULE)lib, name)));
#else
    f = reinterpret_cast<F>(dlsym(lib, name));
#endif
  }
  bool load() {
    if (tried) return ok;
    tried = true;
    void* lib = nullptr;
#ifdef _WIN32
    for (const char* n : {"winsqlite3.dll", "sqlite3.dll"})
      if (!lib) lib = (void*)LoadLibraryA(n);
#else
    for (const char* n : {"/usr/lib/libsqlite3.dylib", "libsqlite3.dylib", "libsqlite3.so.0", "libsqlite3.so"})
      if (!lib) lib = dlopen(n, RTLD_NOW);
#endif
    if (!lib) return false;
    get(lib, open_v2, "sqlite3_open_v2");
    get(lib, prepare_v2, "sqlite3_prepare_v2");
    get(lib, step, "sqlite3_step");
    get(lib, reset, "sqlite3_reset");
    get(lib, column_text, "sqlite3_column_text");
    get(lib, column_double, "sqlite3_column_double");
    get(lib, column_type, "sqlite3_column_type");
    get(lib, bind_text_, "sqlite3_bind_text");
    get(lib, bind_double, "sqlite3_bind_double");
    get(lib, bind_null, "sqlite3_bind_null");
    get(lib, finalize, "sqlite3_finalize");
    get(lib, close, "sqlite3_close");
    get(lib, exec, "sqlite3_exec");
    get(lib, errmsg, "sqlite3_errmsg");
    ok = open_v2 && prepare_v2 && step && reset && column_text && column_double && column_type && bind_text_ && bind_double && bind_null &&
         finalize && close && exec && errmsg;
    return ok;
  }
  // SQLite se hace su copia del texto (SQLITE_TRANSIENT).
  int bind_text(void* st, int i, const std::string& v) { return bind_text_(st, i, v.c_str(), (int)v.size(), (void (*)(void*))(intptr_t)-1); }
};
inline Sqlite& sqlite() {
  static Sqlite s;
  return s;
}
const int SQ_ROW = 100, SQ_DONE = 101, SQ_NULL = 5;
const int SQ_READONLY = 0x1, SQ_READWRITE = 0x2, SQ_CREATE = 0x4;
inline std::string col(void* st, int i) {
  const unsigned char* p = sqlite().column_text(st, i);
  return p ? (const char*)p : "";
}
const char* const DB_APP = "DMarlon Studio · Presupuestos de obra";
const char* const DB_SCHEMA =
    "PRAGMA user_version=1;"
    "CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);"
    "CREATE TABLE concept(code TEXT PRIMARY KEY, seq INTEGER, kind TEXT NOT NULL, unit TEXT, name TEXT, description TEXT, price REAL, margin REAL, bim TEXT);"
    "CREATE TABLE decomposition(parent TEXT NOT NULL, seq INTEGER, child TEXT NOT NULL, qty REAL);"
    "CREATE TABLE measurement(parent TEXT NOT NULL, child TEXT NOT NULL, seq INTEGER, type INTEGER, comment TEXT, bim TEXT, n TEXT, length TEXT, width TEXT, height TEXT, formula TEXT);"
    "CREATE TABLE price(code TEXT PRIMARY KEY, unit_cost REAL, sale_price REAL);"
    "CREATE INDEX decomposition_parent ON decomposition(parent, seq);"
    "CREATE INDEX measurement_key ON measurement(parent, child, seq);"
    // La programación de obra (cada partida es una actividad).
    "CREATE TABLE schedule(code TEXT PRIMARY KEY, duration REAL, crew REAL, progress REAL, actual_cost REAL, constraint_type INTEGER, constraint_date TEXT,"
    " deadline TEXT, actual_start TEXT, leveling_delay INTEGER, baseline_start TEXT, baseline_finish TEXT, baseline_cost REAL);"
    "CREATE TABLE schedule_link(code TEXT NOT NULL, seq INTEGER, predecessor TEXT NOT NULL, type TEXT, lag REAL, lag_unit TEXT);"
    "CREATE TABLE resource_limit(code TEXT PRIMARY KEY, max_units REAL);"
    "CREATE TABLE earned_value(day TEXT PRIMARY KEY, pv REAL, ev REAL, ac REAL);"
    // El APU: el rendimiento de cada partida, la base de cada % y la cuadrilla de cada línea.
    "CREATE TABLE apu_item(code TEXT PRIMARY KEY, yield REAL, pct_base TEXT);"
    "CREATE TABLE apu_line(parent TEXT NOT NULL, seq INTEGER, child TEXT NOT NULL, crew REAL);"
    // Las certificaciones: cada una con su fecha y lo certificado de cada partida en el periodo.
    "CREATE TABLE certification(seq INTEGER PRIMARY KEY, day TEXT, name TEXT);"
    "CREATE TABLE certification_line(seq INTEGER NOT NULL, parent TEXT NOT NULL, child TEXT NOT NULL, qty REAL);"
    // Las líneas de medición vinculadas a un rango de un Excel (seq: la de la tabla measurement).
    "CREATE TABLE measurement_link(parent TEXT NOT NULL, child TEXT NOT NULL, seq INTEGER, file TEXT, sheet TEXT, cells TEXT);"
    "CREATE TABLE concept_picture(code TEXT NOT NULL, seq INTEGER, file TEXT NOT NULL);";
// En la base, los vínculos y desfases con nombres fijos (no se traducen).
inline const char* link_key(int t) {
  static const char* const k[4] = {"FS", "SS", "FF", "SF"};
  return k[t & 3];
}
inline int link_from_key(const std::string& s) {
  for (int i = 0; i < 4; i++)
    if (s == link_key(i)) return i;
  return L_FC;
}
inline const char* unit_key(int u) { return u == U_DT ? "ed" : u == U_PCT ? "%" : "d"; }
inline int unit_from_key(const std::string& s) { return s == "ed" ? U_DT : s == "%" ? U_PCT : U_D; }

inline bool save_db(const Budget& b, const std::string& path, std::string& err) {
  Sqlite& q = sqlite();
  if (!q.load()) { err = tx::ERR_SQLITE; return false; }
  std::string tmp = path + ".tmp";
  std::remove(tmp.c_str());
  void* db = nullptr;
  if (q.open_v2(tmp.c_str(), &db, SQ_READWRITE | SQ_CREATE, nullptr) != 0) {
    err = fmt(tx::ERR_WRITE, {path});
    if (db) q.close(db);
    return false;
  }
  bool good = q.exec(db, DB_SCHEMA, nullptr, nullptr, nullptr) == 0 && q.exec(db, "BEGIN", nullptr, nullptr, nullptr) == 0;
  auto run = [&](const char* sql, const std::function<void(void*)>& rows) {
    if (!good) return;
    void* st = nullptr;
    if (q.prepare_v2(db, sql, -1, &st, nullptr) != 0) { good = false; return; }
    rows(st);
    q.finalize(st);
  };
  auto put = [&](void* st) {
    if (q.step(st) != SQ_DONE) good = false;
    q.reset(st);
  };
  run("INSERT INTO meta VALUES(?,?)", [&](void* st) {
    std::vector<std::pair<std::string, std::string>> kv = {
        {"app", DB_APP}, {"format", "1"}, {"root", b.root}, {"owner", b.owner}, {"currency", b.currency},
        {"ci", plain(b.ci)}, {"gg", plain(b.gg)}, {"bi", plain(b.bi)}, {"iva", plain(b.iva)}, {"margin", plain(b.margin)},
        {"ci_mode", b.ci_mode ? "1" : "0"}, {"source", b.source}, {"saved", today_ddmmyyyy()},
        {"calc", b.calc == 1 ? "apu" : "standard"}, {"aiu_admin", plain(b.adm)}, {"aiu_contingency", plain(b.imp)}, {"aiu_profit", plain(b.uti)},
        {"vat_on_profit", b.iva_u ? "1" : "0"}, {"retention", plain(b.retention)}};
    const Plan& p = b.plan;
    std::string hol;
    for (int d : p.holidays) hol += (hol.empty() ? "" : ",") + iso_date(d);
    kv.insert(kv.end(), {{"plan_start", iso_date(p.start)}, {"plan_week", p.week}, {"plan_holidays", hol}, {"plan_status", iso_date(p.status)},
                         {"plan_resched", p.resched ? "1" : "0"}, {"plan_hours", plain(p.hours)}, {"plan_crew", plain(p.crew)}, {"plan_baseline", iso_date(p.base)}});
    for (auto& [k, v] : kv) {
      q.bind_text(st, 1, k);
      q.bind_text(st, 2, v);
      put(st);
    }
  });
  run("INSERT INTO concept VALUES(?,?,?,?,?,?,?,?,?)", [&](void* st) {
    int seq = 0;
    for (auto& code : b.order) {
      const Concept* x = b.get(code);
      if (!x) continue;
      q.bind_text(st, 1, code);
      q.bind_double(st, 2, ++seq);
      q.bind_text(st, 3, kind_key(x->kind));
      q.bind_text(st, 4, x->unit);
      q.bind_text(st, 5, x->name);
      q.bind_text(st, 6, x->text);
      q.bind_double(st, 7, x->price);
      if (x->margin >= 0) q.bind_double(st, 8, x->margin);
      else q.bind_null(st, 8);
      q.bind_text(st, 9, x->bim);
      put(st);
    }
  });
  run("INSERT INTO decomposition VALUES(?,?,?,?)", [&](void* st) {
    for (auto& code : b.order) {
      const Concept* x = b.get(code);
      if (!x) continue;
      int seq = 0;
      for (auto& k : x->kids) {
        q.bind_text(st, 1, code);
        q.bind_double(st, 2, ++seq);
        q.bind_text(st, 3, k.code);
        q.bind_double(st, 4, k.qty);
        put(st);
      }
    }
  });
  run("INSERT INTO measurement VALUES(?,?,?,?,?,?,?,?,?,?,?)", [&](void* st) {
    for (auto& [key, me] : b.m) {
      size_t sl = key.find('\\');
      int seq = 0;
      for (auto& l : me.lines) {
        q.bind_text(st, 1, key.substr(0, sl));
        q.bind_text(st, 2, key.substr(sl + 1));
        q.bind_double(st, 3, ++seq);
        q.bind_double(st, 4, l.type);
        q.bind_text(st, 5, l.comment);
        q.bind_text(st, 6, l.bim);
        for (int k = 0; k < 4; k++) q.bind_text(st, 7 + k, l.f[k]);
        q.bind_text(st, 11, l.formula);
        put(st);
      }
    }
  });
  run("INSERT INTO measurement_link VALUES(?,?,?,?,?,?)", [&](void* st) {
    for (auto& [key, me] : b.m) {
      size_t sl = key.find('\\');
      int seq = 0;
      for (auto& l : me.lines) {
        ++seq;
        if (l.xrange.empty()) continue;
        q.bind_text(st, 1, key.substr(0, sl));
        q.bind_text(st, 2, key.substr(sl + 1));
        q.bind_double(st, 3, seq);
        q.bind_text(st, 4, l.xfile);
        q.bind_text(st, 5, l.xsheet);
        q.bind_text(st, 6, l.xrange);
        put(st);
      }
    }
  });
  run("INSERT INTO concept_picture VALUES(?,?,?)", [&](void* st) {
    for (auto& [code, x] : b.c)
      for (size_t i = 0; i < x.pics.size(); i++) {
        q.bind_text(st, 1, code);
        q.bind_double(st, 2, (double)(i + 1));
        q.bind_text(st, 3, x.pics[i]);
        put(st);
      }
  });
  run("INSERT INTO certification VALUES(?,?,?)", [&](void* st) {
    for (size_t i = 0; i < b.certs.size(); i++) {
      q.bind_double(st, 1, (double)(i + 1));
      q.bind_text(st, 2, iso_date(b.certs[i].day));
      q.bind_text(st, 3, b.certs[i].name);
      put(st);
    }
  });
  run("INSERT INTO certification_line VALUES(?,?,?,?)", [&](void* st) {
    for (size_t i = 0; i < b.certs.size(); i++)
      for (auto& [k, v] : b.certs[i].q) {
        size_t sl = k.find('\\');
        q.bind_double(st, 1, (double)(i + 1));
        q.bind_text(st, 2, k.substr(0, sl));
        q.bind_text(st, 3, k.substr(sl + 1));
        q.bind_double(st, 4, v);
        put(st);
      }
  });
  run("INSERT INTO apu_item VALUES(?,?,?)", [&](void* st) {
    for (auto& code : b.order) {
      const Concept* x = b.get(code);
      if (!x || (x->rend <= 0 && x->pbase == 0)) continue;
      q.bind_text(st, 1, code);
      q.bind_double(st, 2, x->rend);
      q.bind_text(st, 3, x->pbase == 1 ? "labor" : "mask");
      put(st);
    }
  });
  run("INSERT INTO apu_line VALUES(?,?,?,?)", [&](void* st) {
    for (auto& code : b.order) {
      const Concept* x = b.get(code);
      if (!x) continue;
      int seq = 0;
      for (auto& k : x->kids) {
        ++seq;
        if (k.crew <= 0) continue;
        q.bind_text(st, 1, code);
        q.bind_double(st, 2, seq);
        q.bind_text(st, 3, k.code);
        q.bind_double(st, 4, k.crew);
        put(st);
      }
    }
  });
  // Los precios ya calculados, para quien lea el archivo con otra herramienta.
  run("INSERT INTO price VALUES(?,?,?)", [&](void* st) {
    for (auto& code : b.order) {
      const Concept* x = b.get(code);
      if (!x) continue;
      double u = b.unit(code);
      q.bind_text(st, 1, code);
      q.bind_double(st, 2, u);
      q.bind_double(st, 3, is_group(x->kind) ? b.sale_total(code) : x->kind == K_ITEM ? round2(u * (1 + b.margin_of(code) / 100)) : u);
      put(st);
    }
  });
  run("INSERT INTO schedule VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)", [&](void* st) {
    for (auto& [code, t] : b.plan.t) {
      if (!b.get(code)) continue;
      q.bind_text(st, 1, code);
      if (t.dur >= 0) q.bind_double(st, 2, t.dur);
      else q.bind_null(st, 2);
      q.bind_double(st, 3, t.crew);
      q.bind_double(st, 4, t.done);
      q.bind_double(st, 5, t.ac);
      q.bind_double(st, 6, t.cons);
      q.bind_text(st, 7, iso_date(t.cdate));
      q.bind_text(st, 8, iso_date(t.deadline));
      q.bind_text(st, 9, iso_date(t.astart));
      q.bind_double(st, 10, t.lvl);
      q.bind_text(st, 11, iso_date(t.bstart));
      q.bind_text(st, 12, iso_date(t.bend));
      q.bind_double(st, 13, t.bcost);
      put(st);
    }
  });
  run("INSERT INTO schedule_link VALUES(?,?,?,?,?,?)", [&](void* st) {
    for (auto& [code, t] : b.plan.t) {
      int seq = 0;
      for (auto& l : t.preds) {
        q.bind_text(st, 1, code);
        q.bind_double(st, 2, ++seq);
        q.bind_text(st, 3, l.code);
        q.bind_text(st, 4, link_key(l.type));
        q.bind_double(st, 5, l.lag);
        q.bind_text(st, 6, unit_key(l.unit));
        put(st);
      }
    }
  });
  run("INSERT INTO resource_limit VALUES(?,?)", [&](void* st) {
    for (auto& [code, v] : b.plan.maxu) {
      q.bind_text(st, 1, code);
      q.bind_double(st, 2, v);
      put(st);
    }
  });
  run("INSERT INTO earned_value VALUES(?,?,?,?)", [&](void* st) {
    for (auto& e : b.plan.ev) {
      q.bind_text(st, 1, iso_date(e.day));
      q.bind_double(st, 2, e.pv);
      q.bind_double(st, 3, e.ev);
      q.bind_double(st, 4, e.ac);
      put(st);
    }
  });
  if (good) good = q.exec(db, "COMMIT", nullptr, nullptr, nullptr) == 0;
  if (!good) err = fmt(tx::ERR_DB, {q.errmsg(db)});
  q.close(db);
  if (!good) { std::remove(tmp.c_str()); return false; }
  std::remove(path.c_str());
  if (std::rename(tmp.c_str(), path.c_str()) != 0) { err = fmt(tx::ERR_WRITE, {path}); return false; }
  return true;
}

inline bool is_sqlite(const std::string& path) {
  std::ifstream in(path, std::ios::binary);
  char h[16] = {0};
  in.read(h, 16);
  return in.gcount() == 16 && std::memcmp(h, "SQLite format 3", 15) == 0;
}
inline bool load_db(const std::string& path, Budget& out, std::string& err) {
  Sqlite& q = sqlite();
  if (!q.load()) { err = tx::ERR_SQLITE; return false; }
  void* db = nullptr;
  if (q.open_v2(path.c_str(), &db, SQ_READONLY, nullptr) != 0) {
    err = fmt(tx::ERR_READ, {path});
    if (db) q.close(db);
    return false;
  }
  Budget b;
  b.charset = "SQLite";
  bool good = true;
  auto query = [&](const char* sql, const std::function<void(void*)>& row) {
    void* st = nullptr;
    if (q.prepare_v2(db, sql, -1, &st, nullptr) != 0) { good = false; return; }
    while (q.step(st) == SQ_ROW) row(st);
    q.finalize(st);
  };
  std::map<std::string, std::string> meta;
  query("SELECT key, value FROM meta", [&](void* st) { meta[col(st, 0)] = col(st, 1); });
  if (!good || meta["app"] != DB_APP) {
    q.close(db);
    err = fmt(tx::ERR_NOT_OURS, {base_name(path)});
    return false;
  }
  b.root = meta["root"];
  b.owner = meta["owner"];
  b.currency = meta["currency"].empty() ? "EUR" : meta["currency"];
  b.source = meta["source"];
  num(meta["ci"], b.ci);
  num(meta["gg"], b.gg);
  num(meta["bi"], b.bi);
  num(meta["iva"], b.iva);
  num(meta["margin"], b.margin);
  b.ci_mode = meta["ci_mode"] == "1";
  b.calc = meta["calc"] == "apu" ? 1 : 0;
  num(meta["aiu_admin"], b.adm);
  num(meta["aiu_contingency"], b.imp);
  num(meta["aiu_profit"], b.uti);
  if (!meta["vat_on_profit"].empty()) b.iva_u = meta["vat_on_profit"] == "1";
  num(meta["retention"], b.retention);
  // La programación (las obras guardadas antes no la tienen: se lee si está).
  auto iso = [](const std::string& s) {
    int y = 0, m = 0, d = 0;
    return std::sscanf(s.c_str(), "%d-%d-%d", &y, &m, &d) == 3 && valid_ymd(y, m, d) ? days_from_civil(y, m, d) : 0;
  };
  Plan& p = b.plan;
  p.start = iso(meta["plan_start"]);
  if (meta["plan_week"].size() == 7) p.week = meta["plan_week"];
  for (auto& h : split(meta["plan_holidays"], ','))
    if (int d = iso(trim(h))) p.holidays.insert(d);
  p.status = iso(meta["plan_status"]);
  p.resched = meta["plan_resched"] == "1";
  num(meta["plan_hours"], p.hours);
  num(meta["plan_crew"], p.crew);
  p.base = iso(meta["plan_baseline"]);
  auto optional = [&](const char* sql, const std::function<void(void*)>& row) {
    void* st = nullptr;
    if (q.prepare_v2(db, sql, -1, &st, nullptr) != 0) return;
    while (q.step(st) == SQ_ROW) row(st);
    q.finalize(st);
  };
  optional("SELECT code, duration, crew, progress, actual_cost, constraint_type, constraint_date, deadline, actual_start, leveling_delay,"
           " baseline_start, baseline_finish, baseline_cost FROM schedule", [&](void* st) {
    Task& t = p.t[col(st, 0)];
    t.dur = q.column_type(st, 1) == SQ_NULL ? -1 : q.column_double(st, 1);
    t.crew = q.column_double(st, 2);
    t.done = q.column_double(st, 3);
    t.ac = q.column_double(st, 4);
    t.cons = std::max(0, std::min((int)C_COUNT - 1, (int)q.column_double(st, 5)));
    t.cdate = iso(col(st, 6));
    t.deadline = iso(col(st, 7));
    t.astart = iso(col(st, 8));
    t.lvl = (int)q.column_double(st, 9);
    t.bstart = iso(col(st, 10));
    t.bend = iso(col(st, 11));
    t.bcost = q.column_double(st, 12);
  });
  optional("SELECT code, predecessor, type, lag, lag_unit FROM schedule_link ORDER BY code, seq", [&](void* st) {
    p.t[col(st, 0)].preds.push_back({col(st, 1), link_from_key(col(st, 2)), unit_from_key(col(st, 4)), q.column_double(st, 3)});
  });
  optional("SELECT code, max_units FROM resource_limit", [&](void* st) { p.maxu[col(st, 0)] = q.column_double(st, 1); });
  optional("SELECT day, pv, ev, ac FROM earned_value ORDER BY day", [&](void* st) {
    p.ev.push_back({iso(col(st, 0)), q.column_double(st, 1), q.column_double(st, 2), q.column_double(st, 3)});
  });
  query("SELECT code, kind, unit, name, description, price, margin, bim FROM concept ORDER BY seq", [&](void* st) {
    Concept& x = b.add(col(st, 0));
    x.kind = kind_from_key(col(st, 1));
    x.unit = col(st, 2);
    x.name = col(st, 3);
    x.text = col(st, 4);
    x.price = q.column_double(st, 5);
    x.margin = q.column_type(st, 6) == SQ_NULL ? -1 : q.column_double(st, 6);
    x.bim = col(st, 7);
  });
  query("SELECT parent, child, qty FROM decomposition ORDER BY parent, seq", [&](void* st) {
    if (Concept* p = b.ptr(col(st, 0))) p->kids.push_back({col(st, 1), q.column_double(st, 2)});
  });
  query("SELECT parent, child, type, comment, bim, n, length, width, height, formula FROM measurement ORDER BY parent, child, seq", [&](void* st) {
    MLine l;
    l.type = (int)q.column_double(st, 2);
    l.comment = col(st, 3);
    l.bim = col(st, 4);
    for (int k = 0; k < 4; k++) l.f[k] = col(st, 5 + k);
    l.formula = col(st, 9);
    b.m[Budget::mkey(col(st, 0), col(st, 1))].lines.push_back(l);
  });
  // Las fotos de cada concepto (las obras guardadas antes no las tienen).
  optional("SELECT code, file FROM concept_picture ORDER BY code, seq", [&](void* st) {
    auto it = b.c.find(col(st, 0));
    if (it != b.c.end()) it->second.pics.push_back(col(st, 1));
  });
  // Los vínculos con Excel (las obras guardadas antes no los tienen).
  optional("SELECT parent, child, seq, file, sheet, cells FROM measurement_link", [&](void* st) {
    auto it = b.m.find(Budget::mkey(col(st, 0), col(st, 1)));
    size_t i = (size_t)q.column_double(st, 2);
    if (it == b.m.end() || i < 1 || i > it->second.lines.size()) return;
    MLine& l = it->second.lines[i - 1];
    l.xfile = col(st, 3);
    l.xsheet = col(st, 4);
    l.xrange = col(st, 5);
  });
  // Las certificaciones (las obras guardadas antes no las tienen).
  optional("SELECT seq, day, name FROM certification ORDER BY seq", [&](void* st) {
    Cert c;
    c.day = iso(col(st, 1));
    c.name = col(st, 2);
    b.certs.push_back(c);
  });
  optional("SELECT seq, parent, child, qty FROM certification_line", [&](void* st) {
    size_t i = (size_t)q.column_double(st, 0);
    if (i >= 1 && i <= b.certs.size()) b.certs[i - 1].q[Budget::mkey(col(st, 1), col(st, 2))] = q.column_double(st, 3);
  });
  // El APU (las obras guardadas antes no lo tienen).
  optional("SELECT code, yield, pct_base FROM apu_item", [&](void* st) {
    if (Concept* x = b.ptr(col(st, 0))) {
      x->rend = q.column_double(st, 1);
      x->pbase = col(st, 2) == "labor" ? 1 : 0;
    }
  });
  optional("SELECT parent, seq, child, crew FROM apu_line", [&](void* st) {
    Concept* x = b.ptr(col(st, 0));
    int i = (int)q.column_double(st, 1) - 1;
    if (x && i >= 0 && i < (int)x->kids.size() && x->kids[(size_t)i].code == col(st, 2)) x->kids[(size_t)i].crew = q.column_double(st, 3);
  });
  q.close(db);
  if (!good || !b.get(b.root)) { err = fmt(tx::ERR_NOT_OURS, {base_name(path)}); return false; }
  for (auto& [k, me] : b.m) compute(me);
  b.touch();
  out = std::move(b);
  return true;
}

// ---- el ejemplo: un edificio de 12 viviendas con capítulos, subcapítulos, partidas,
// materiales, mano de obra, equipos, subcontratas, medios auxiliares y mediciones con enlaces IFC
const char* const SAMPLE = R"BC3(~V|Constructora Ejemplo S.L.|FIEBDC-3/2020\09122026|DMarlon Studio|Edificio residencial\|UTF-8|Presupuesto de ejemplo de DMarlon Studio|2||||
~K|\2\2\3\2\2\2\2\EUR\|0\13\6\0\10\|
~X||MARGEN\Margen comercial\%\NATURALEZA\Naturaleza del recurso\\IFC\Identificador BIM (IFC)\\|
~C|ACACIAS##||Edificio residencial Las Acacias (12 viviendas)|0|091226|0|
~D|ACACIAS##|01#\1\1\02#\1\1\03#\1\1\04#\1\1\05#\1\1\|
~X|ACACIAS##|MARGEN\15\|
~T|ACACIAS##|Edificio de 12 viviendas en planta baja y cuatro alturas, con sótano, estructura de hormigón armado, fachada de ladrillo cara vista e instalación fotovoltaica de autoconsumo en la cubierta.|
~C|MO001|h|Oficial 1ª construcción|22.10|091226|1|
~C|MO002|h|Peón ordinario construcción|19.25|091226|1|
~C|MO003|h|Oficial 1ª electricista|23.40|091226|1|
~C|MO004|h|Ayudante electricista|20.10|091226|1|
~C|MO005|h|Oficial 1ª fontanero|23.40|091226|1|
~C|EQ001|h|Retroexcavadora hidráulica de 75 kW|46.80|091226|2|
~C|EQ002|h|Camión basculante de 15 t|38.50|091226|2|
~C|EQ003|h|Grúa torre de 40 m de flecha|29.00|091226|2|
~C|EQ004|h|Camión bomba de hormigón|120.00|091226|2|
~C|MT001|m3|Hormigón HA-25/B/20/IIa|92.40|091226|3|
~C|MT002|kg|Acero corrugado B 500 S|1.05|091226|3|
~C|MT003|ud|Cuadro de mando y protección|1850.00|091226|3|
~C|MT004|m|Cable RZ1-K 0,6/1 kV 5G16 mm²|14.20|091226|3|
~C|MT005|ud|Luminaria de emergencia LED de 300 lm|38.90|091226|3|
~C|MT006|ud|Módulo fotovoltaico monocristalino de 450 Wp|142.00|091226|3|
~C|MT007|ud|Inversor híbrido trifásico de 10 kW|2350.00|091226|3|
~C|MT008|ud|Estructura coplanar de aluminio para un módulo|48.00|091226|3|
~C|MT009|m3|Mortero de cemento M-7,5|68.00|091226|3|
~C|MT010|ud|Ladrillo perforado cara vista de 24×11,5×5 cm|0.42|091226|3|
~C|MT011|m|Tubo de polietileno reticulado PE-X de 20 mm|1.85|091226|3|
~C|MT012|m2|Baldosa de gres porcelánico de 60×60 cm|21.50|091226|3|
~C|MT013|kg|Adhesivo cementoso C2TE|0.38|091226|3|
~C|MT014|ud|Caja general de protección y medida|285.00|091226|3|
~C|SC001|ud|Ascensor eléctrico de 6 paradas (subcontrata)|24500.00|091226|0|
~X|SC001|NATURALEZA\SUB\|
~C|SC002|ud|Gestión de residuos: contenedor de 8 m³|280.00|091226|0|
~X|SC002|NATURALEZA\SUB\|
~C|SC003|ud|Legalización de la instalación eléctrica (subcontrata)|650.00|091226|0|
~X|SC003|NATURALEZA\SUB\|
~C|%MA|%|Medios auxiliares|0|091226|0|
~C|01#||Movimiento de tierras|0|091226|0|
~D|01#|01.001\1\\01.002\1\6\|
~C|01.001|m3|Excavación de vaciado del sótano con medios mecánicos|0|091226|0|
~D|01.001|EQ001\1\0.035\EQ002\1\0.04\MO002\1\0.05\%MA\1\0.02\|
~T|01.001|Excavación a cielo abierto para el sótano, en terreno compacto, con retroexcavadora y carga sobre camión.|
~M|01#\01.001|||\Sótano #IFC_10021\1\32.40\18.60\3.20\|
~C|01.002|ud|Gestión de residuos de la excavación|0|091226|0|
~D|01.002|SC002\1\1\|
~C|02#||Cimentación y estructura|0|091226|0|
~D|02#|02.001\1\\02.002\1\\|
~C|02.001|m3|Zapata de hormigón armado HA-25 con 40 kg/m³ de acero|0|091226|0|
~D|02.001|MT001\1\1.05\MT002\1\40\MO001\1\0.4\MO002\1\0.4\EQ004\1\0.08\%MA\1\0.02\|
~M|02#\02.001|||\Zapatas Z1 #IFC_10110\12\2.20\2.20\0.80\\Zapatas Z2 #IFC_10111\8\1.80\1.80\0.70\|
~C|02.002|m3|Forjado reticular de hormigón armado HA-25|0|091226|0|
~D|02.002|MT001\1\1\MT002\1\22\MO001\1\0.6\MO002\1\0.6\EQ003\1\0.15\%MA\1\0.02\|
~M|02#\02.002|||\Plantas 1-4 #IFC_10201\4\26.00\20.00\0.30\\Cubierta #IFC_10202\1\26.00\20.00\0.30\|
~C|03#||Instalaciones|0|091226|0|
~D|03#|03.01#\1\1\03.02#\1\1\|
~C|03.01#||Electricidad e iluminación|0|091226|0|
~D|03.01#|03.01.001\1\1\03.01.002\1\\03.01.003\1\\03.01.004\1\1\|
~C|03.01.001|ud|Instalación de enlace y acometida|0|091226|0|
~D|03.01.001|MT014\1\1\MT004\1\25\MO003\1\8\MO004\1\8\SC003\1\1\|
~X|03.01.001|IFC\IFC_10294\|
~C|03.01.002|ud|Cuadros de distribución|0|091226|0|
~D|03.01.002|MT003\1\1\MO003\1\6\MO004\1\6\%MA\1\0.02\|
~M|03.01#\03.01.002|||\Cuadro principal #IFC_10382\1\\\\\Cuadros de las viviendas #IFC_10383\12\\\\|
~C|03.01.003|ud|Iluminación de emergencia y señalización|0|091226|0|
~D|03.01.003|MT005\1\1\MO003\1\0.35\MO004\1\0.35\%MA\1\0.02\|
~M|03.01#\03.01.003|||\Planta baja #IFC_10450\6\\\\\Plantas 1-4 #IFC_10451\18\\\\|
~C|03.01.004|ud|Instalación fotovoltaica de autoconsumo de 14,4 kWp|0|091226|0|
~D|03.01.004|MT006\1\32\MT007\1\1\MT008\1\32\MO003\1\16\MO004\1\16\%MA\1\0.02\|
~X|03.01.004|MARGEN\12\IFC\IFC_10411\|
~T|03.01.004|32 módulos de 450 Wp sobre estructura coplanar en la cubierta, inversor híbrido trifásico de 10 kW, cableado y protecciones. Incluye la puesta en marcha.|
~C|03.02#||Fontanería|0|091226|0|
~D|03.02#|03.02.001\1\\|
~C|03.02.001|m|Tubería de PE-X de 20 mm para agua fría y caliente|0|091226|0|
~D|03.02.001|MT011\1\1.05\MO005\1\0.12\%MA\1\0.02\|
~M|03.02#\03.02.001|||\Viviendas #IFC_10520\12\38.50\\\|
~C|04#||Fachadas y acabados|0|091226|0|
~D|04#|04.001\1\\04.002\1\\|
~C|04.001|m2|Fábrica de ladrillo cara vista de medio pie|0|091226|0|
~D|04.001|MT010\1\52\MT009\1\0.025\MO001\1\0.55\MO002\1\0.28\%MA\1\0.02\|
~M|04#\04.001|||\Fachada principal #IFC_10601\1\26.00\\12.50\\Fachada posterior #IFC_10602\1\26.00\\12.50\3\a*b*d #IFC_10603\2\20.00\\12.50\\Huecos de ventanas\-40\1.20\\1.40\|
~C|04.002|m2|Solado de gres porcelánico de 60×60 cm|0|091226|0|
~D|04.002|MT012\1\1.05\MT013\1\4.5\MO001\1\0.30\MO002\1\0.15\|
~M|04#\04.002|||\Viviendas #IFC_10650\12\78.50\\\\Zonas comunes #IFC_10651\5\42.00\\\|
~C|05#||Equipamientos|0|091226|0|
~D|05#|05.001\1\2\|
~C|05.001|ud|Ascensor eléctrico de 6 paradas y 630 kg|0|091226|0|
~D|05.001|SC001\1\1\MO002\1\6\|
~X|05.001|MARGEN\8\IFC\IFC_10701\|
)BC3";

// ---- pruebas del modelo (DMS_BUDGET_SELFTEST=1), sin ventana
// DMS_BUDGET_PROBE=archivo: abre un presupuesto de verdad (BC3, SQLite o
// Excel), enseña sus totales y comprueba que exportarlo y volverlo a abrir
// no cambia nada.
inline int probe(const std::string& path, const std::string& tmp) {
  Budget b;
  std::string raw, err;
  if (!read_file(path, raw)) { std::printf("no se pudo leer %s\n", path.c_str()); return 1; }
  bool ok = is_sqlite(path) ? load_db(path, b, err) : parse_any(path, raw, b, err);
  if (!ok) { std::printf("error: %s\n", err.c_str()); return 1; }
  int kinds[K_COUNT] = {};
  for (auto& kv : b.c) kinds[kv.second.kind]++;
  std::printf("conceptos %d · raíz %s · charset %s · programa %s\n", (int)b.c.size(), b.root.c_str(), b.charset.c_str(), b.program.c_str());
  for (int k = 0; k < K_COUNT; k++) std::printf("  %s %d\n", kind_key((Kind)k), kinds[k]);
  double total = b.total(b.root);
  std::printf("total %.2f · venta %.2f\n", total, b.sale_total(b.root));
  if (auto* r = b.get(b.root))
    for (auto& k : r->kids) std::printf("  %-22s %14.2f  %s\n", k.code.c_str(), b.total(k.code) * k.qty, b.get(k.code) ? b.get(k.code)->name.c_str() : "");
  Budget again;
  if (!parse_bc3(to_bc3(b), again, err)) { std::printf("bc3: %s\n", err.c_str()); return 1; }
  std::printf("bc3 de vuelta %.2f\n", again.total(again.root));
  std::string db = tmp + "/probe.sqlite";
  Budget fromdb;
  if (!save_db(b, db, err) || !load_db(db, fromdb, err)) { std::printf("sqlite: %s\n", err.c_str()); return 1; }
  std::printf("sqlite de vuelta %.2f\n", fromdb.total(fromdb.root));
  Budget fromxl;
  std::string xl = to_xlsx(b);
  write_file(tmp + "/probe.xlsx", xl);
  if (!parse_xlsx(xl, fromxl, err)) { std::printf("xlsx: %s\n", err.c_str()); return 1; }
  std::printf("excel de vuelta %.2f (%d conceptos)\n", fromxl.total(fromxl.root), (int)fromxl.c.size());
  Budget fromp;
  std::string p2 = to_p2000(b);
  write_file(tmp + "/probe-p2000.xlsx", p2);
  if (!parse_excel(tmp + "/probe-p2000.xlsx", p2, fromp, err)) { std::printf("plantilla 2000: %s\n", err.c_str()); return 1; }
  std::printf("plantilla 2000 de vuelta %.2f (%d conceptos)\n", fromp.total(fromp.root), (int)fromp.c.size());
  if (const char* lc = std::getenv("DMS_BUDGET_PROBE_LINES"))
    for (auto& code : split(lc, ','))
      for (const Budget* bb : {&b, &fromp})
        for (auto& l : bb->lines(code))
          std::printf("  %s%s > %-14s %-10s qty %10.4f price %10.4f amount %10.4f\n", bb == &b ? "" : "p2000 ", code.c_str(), l.code.c_str(), kind_key(l.kind), l.qty,
                      l.price, l.amount);
  if (std::getenv("DMS_BUDGET_PROBE_DIFF"))
    for (auto& [code, x] : b.c)
      if ((x.kind == K_ITEM || x.kind == K_CHAPTER) && fromp.get(code) && std::fabs(b.unit(code) - fromp.unit(code)) > 0.005)
        std::printf("  difiere %-20s %s %12.4f %12.4f  hijos %d/%d\n", code.c_str(), kind_key(x.kind), b.unit(code), fromp.unit(code), (int)x.kids.size(),
                    (int)fromp.get(code)->kids.size());
  bool same = std::fabs(again.total(again.root) - total) < 0.005 && std::fabs(fromdb.total(fromdb.root) - total) < 0.005 &&
              std::fabs(fromxl.total(fromxl.root) - total) < 0.005 && std::fabs(fromp.total(fromp.root) - total) < 0.005;
  std::printf(same ? "probe ok\n" : "probe: los totales no cuadran\n");
  return same ? 0 : 1;
}

// DMS_BUDGET_BOOKPROBE=archivo: abre un libro (xlsx, xls o CSV) y compara lo que calculan
// sus fórmulas aquí con lo que guardó Excel.
inline int book_probe(const std::string& path) {
  std::string raw, err;
  if (!read_file(path, raw)) { std::printf("no se pudo leer %s\n", path.c_str()); return 1; }
  Book bk;
  std::string low = upper(path);
  char sep = 0;
  bool ok = ends_with(low, ".XLS") ? read_book_xls(raw, bk, err) : ends_with(low, ".CSV") ? read_book_csv(raw, bk, "csv", sep) : read_book_xlsx(raw, bk, err);
  if (!ok) { std::printf("error: %s\n", err.c_str()); return 1; }
  int forms = 0, same = 0, diff = 0, nocache = 0, shown = 0;
  for (size_t s = 0; s < bk.sheets.size(); s++) {
    auto& sh = bk.sheets[s];
    std::printf("hoja «%s»: %d filas × %d columnas, %d celdas\n", sh.name.c_str(), sh.rows(), sh.cols(), (int)sh.cells.size());
    for (auto& [k, c] : sh.cells) {
      if (c.in.empty() || c.in[0] != '=') continue;
      forms++;
      XVal v = bk.value((int)s, k.first, k.second);
      double cv;
      if (c.cached.empty()) { nocache++; continue; }
      bool match = plain_num(c.cached, cv) ? (v.t == XV_NUM && std::fabs(v.n - cv) <= 1e-6 * std::max(1.0, std::fabs(cv))) : show(v) == c.cached;
      if (match) same++;
      else {
        diff++;
        if (shown++ < 12) std::printf("  difiere %s!%s %s → %s (Excel %s)\n", sh.name.c_str(), cell_name(k.first, k.second).c_str(), c.in.c_str(), show(v).c_str(), c.cached.c_str());
      }
    }
  }
  std::printf("fórmulas %d · iguales %d · distintas %d · sin valor guardado %d\n", forms, same, diff, nocache);
  // DMS_BUDGET_BOOKCMP=otro: el mismo libro en otro formato vale lo mismo, celda a celda.
  if (const char* o = std::getenv("DMS_BUDGET_BOOKCMP")) {
    std::string raw2;
    Book b2;
    std::string up = upper(o);
    char sep2 = 0;
    bool ok2 = read_file(o, raw2) && (ends_with(up, ".XLS") ? read_book_xls(raw2, b2, err) : ends_with(up, ".CSV") ? read_book_csv(raw2, b2, "csv", sep2) : read_book_xlsx(raw2, b2, err));
    int cells = 0, bad = 0;
    for (size_t s = 0; ok2 && s < bk.sheets.size() && s < b2.sheets.size(); s++)
      for (auto& [k, c] : bk.sheets[s].cells) {
        XVal a = bk.value((int)s, k.first, k.second), b = b2.value((int)s, k.first, k.second);
        cells++;
        auto nocr = [](std::string s) { s.erase(std::remove(s.begin(), s.end(), '\r'), s.end()); return s; };
        bool eq = a.t == XV_NUM ? (b.t == XV_NUM && std::fabs(a.n - b.n) <= 1e-6 * std::max(1.0, std::fabs(a.n))) : nocr(show(a)) == nocr(show(b));
        if (!eq && bad++ < 10) {
          std::string sa = show(a), sb = show(b);
          size_t d = 0;
          while (d < sa.size() && d < sb.size() && sa[d] == sb[d]) d++;
          std::printf("  %s: %d ≠ %d bytes, desde %d: «%s» ≠ «%s»\n", cell_name(k.first, k.second).c_str(), (int)sa.size(), (int)sb.size(), (int)d,
                      sa.substr(d, 40).c_str(), sb.substr(d, 40).c_str());
        }
      }
    std::printf("comparado con %s: %s, %d celdas, %d distintas\n", o, ok2 ? "leído" : err.c_str(), cells, bad);
    if (!ok2 || bad) diff++;
  }
  std::string again = write_book_xlsx(bk);
  Book bk2;
  bool rt = read_book_xlsx(again, bk2, err) && bk2.sheets.size() == bk.sheets.size();
  for (size_t s = 0; rt && s < bk.sheets.size(); s++) rt = bk2.sheets[s].cells.size() == bk.sheets[s].cells.size();
  std::printf(rt ? "xlsx de vuelta igual\n" : "xlsx de vuelta: distinto\n");
  std::printf(diff == 0 && rt ? "bookprobe ok\n" : "bookprobe: revisar\n");
  return diff == 0 && rt ? 0 : 1;
}

inline int selftest(const std::string& tmp) {
  int f = 0;
  auto chk = [&](bool ok, const char* what) {
    if (!ok) { std::printf("FAIL %s\n", what); f++; }
  };
  auto close_to = [](double a, double b) { return std::fabs(a - b) < 0.006; };
  double v = 0;
  chk(user_num("1.234,50 €", v) && close_to(v, 1234.5), "número con miles y coma");
  chk(user_num("1,234.5", v) && close_to(v, 1234.5), "número en inglés");
  chk(user_num("15 %", v) && close_to(v, 15), "porcentaje");
  chk(user_num("-2,5", v) && close_to(v, -2.5), "negativo");
  chk(!user_num("abc", v), "no es un número");
  double vars[4] = {2, 20, 0, 12.5};
  chk(eval("a*b*d", vars, v) && close_to(v, 500), "fórmula");
  chk(!eval("a*(b", vars, v), "fórmula mal escrita");
  // SHA-256 y PBKDF2-HMAC-SHA256 con sus vectores de prueba (RFC 6234 y RFC 7914).
  chk(hex(sha256("abc")) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "SHA-256");
  chk(hex(sha256(std::string(1000, 'a'))) == "41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3", "SHA-256 de varios bloques");
  chk(hex(pbkdf2_sha256("password", "salt", 1)) == "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b", "PBKDF2 (1 vuelta)");
  // SHA-512 y Ed25519 (las claves de licencia), con los vectores de FIPS 180 y RFC 8032 y firmas hechas con Node.
  chk(hex(lic::sha512("abc")) == "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f", "SHA-512");
  chk(hex(lic::sha512(std::string(200, 'a'))) == "4b11459c33f52a22ee8236782714c150a3b2c60994e9acee17fe68947a3e6789f31e7668394592da7bef827cddca88c4e6f86e4df7ed1ae6cba71f3e98faee9f", "SHA-512 de varios bloques");
  chk(lic::ed25519_verify(lic::from_hex("e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"), "",
                          lic::from_hex("d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a")), "Ed25519 (RFC 8032, prueba 1)");
  {
    std::string pk = lic::from_hex("c59359ad370ab810c4554138b13837cf641df3ba0b1e71d778fc55c01f2cefd5");
    chk(lic::ed25519_verify(lic::from_hex("075d304d4e63b6bded253e7cc0af14a3d4571a2a16d3b855d8ef1bf68867544ee141731e9ab92a6e2e44531626ce96b20ea6d1e2fe620000548dad437d6b9d03"), lic::from_hex(""), pk), "Ed25519: firma de Node 0");
    chk(lic::ed25519_verify(lic::from_hex("1b2ff88bc6621b7f5a7e1a1d73a911229f9db19a8c278f59ff979e20694ef7bd31b3a0c02c47b9258057a2d64e84dad7f0c324c68f1b6368d9fe5fbda508c90d"), lic::from_hex("61"), pk), "Ed25519: firma de Node 1");
    chk(lic::ed25519_verify(lic::from_hex("f70c258a1ae41e57b8dacf8f39aa6ffb2c849bde89c63ebd58a8ca0cd94e075edfb3f3fa44b239389417ffd6036cb697000618ad4e3050efa30044778fffb607"), lic::from_hex("507265737570756573746f73206465206f62726120e2809420c3b1"), pk), "Ed25519: firma de Node 2");
    chk(lic::ed25519_verify(lic::from_hex("84256baf4ee1b8cb70c36a8a37ce077d0e61ef556acbc09065c7aefda675d17f28c1dcd5483662e8578fa3c4369cf7db012b4ee64c8ece80864b4ada8747820a"), lic::from_hex("787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878787878"), pk), "Ed25519: firma de Node 3");
    std::string s = lic::from_hex("f70c258a1ae41e57b8dacf8f39aa6ffb2c849bde89c63ebd58a8ca0cd94e075edfb3f3fa44b239389417ffd6036cb697000618ad4e3050efa30044778fffb607"), m = lic::from_hex("507265737570756573746f73206465206f62726120e2809420c3b1");
    std::string s2 = s, m2 = m, s3 = s;
    s2[5] ^= 1; m2[0] ^= 1; s3[40] ^= 4;
    chk(!lic::ed25519_verify(s2, m, pk) && !lic::ed25519_verify(s, m2, pk) && !lic::ed25519_verify(s3, m, pk), "Ed25519: firmas cambiadas");
    lic::License a = lic::parse("BIM30-QklNMzAtMXxULTF8QW5hIFDDqXJlenxPYnJhcyBQw6lyZXogUy5MLnwzfDIwOTktMTItMzF8MjAyNi0xMi0wOQ.y1BV5LEmPxZtxGS050k7Fz0iPfOYByYTd-kMdRXGZbcRWXpFT1W48KyB6qMnReTIizoJq-1jyhFn9r0wxfvqDQ", "c59359ad370ab810c4554138b13837cf641df3ba0b1e71d778fc55c01f2cefd5", "2026-12-09");
    chk(a.state == lic::L_PRO && a.holder == "Ana Pérez" && a.company == "Obras Pérez S.L." && a.seats == 3 && a.expires == "2099-12-31" && a.id == "T-1", "licencia: clave profesional");
    chk(lic::parse("BIM30-QklNMzAtMXxULTJ8THVpcyBHw7NtZXp8fDF8fDIwMjYtMTItMDk.Rsx_-vL4zmW5j-AAxtCM24N94w7BcPFXauh4dp-D8PXInBWJmH_X0NVIXStH2JxbBeX_bCVsFYEC2txBzTlrDg", "c59359ad370ab810c4554138b13837cf641df3ba0b1e71d778fc55c01f2cefd5", "2026-12-09").expires.empty(), "licencia: sin caducidad");
    chk(lic::parse("BIM30-QklNMzAtMXxULTN8Q2FkdWNhZGF8WHwxfDIwMjAtMDEtMDF8MjAxOS0wMS0wMQ.QbviYeMwGuKBauNnIeUlbYNH8js5nOMr8MzGByuNUNTOViwz_m5x0e41eTlTKHn4yLv1-eVuXdgJdAdi75ITBg", "c59359ad370ab810c4554138b13837cf641df3ba0b1e71d778fc55c01f2cefd5", "2026-12-09").state == lic::L_EXPIRED, "licencia: caducada");
    chk(lic::parse("BIM30-QklNMzAtMXxULTF8QW5hIFDDqXJlenxPYnJhcyBQw6lyZXogUy5MLnwzfDIwOTktMTItMzF8MjAyNi0xMi0wOQ.y1BV5LEmPxZtxGS050k7Fz0iPfOYByYTd-kMdRXGZbcRWXpFT1W48KyB6qMnReTIizoJq-1jyhFn9r0wxfvqDQ").state == lic::L_BAD, "licencia: firmada con otra clave");
    std::string k = "BIM30-QklNMzAtMXxULTF8QW5hIFDDqXJlenxPYnJhcyBQw6lyZXogUy5MLnwzfDIwOTktMTItMzF8MjAyNi0xMi0wOQ.y1BV5LEmPxZtxGS050k7Fz0iPfOYByYTd-kMdRXGZbcRWXpFT1W48KyB6qMnReTIizoJq-1jyhFn9r0wxfvqDQ";
    k[20] = k[20] == 'A' ? 'B' : 'A';
    chk(lic::parse(k, "c59359ad370ab810c4554138b13837cf641df3ba0b1e71d778fc55c01f2cefd5").state == lic::L_BAD && lic::parse("hola", "c59359ad370ab810c4554138b13837cf641df3ba0b1e71d778fc55c01f2cefd5").state == lic::L_BAD && lic::parse("  ").state == lic::L_EDU, "licencia: claves que no valen");
  }
  chk(hex(pbkdf2_sha256("password", "salt", 2)) == "ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43", "PBKDF2 (2 vueltas)");
  chk(hex(pbkdf2_sha256("password", "salt", 4096)) == "c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a", "PBKDF2 (4096 vueltas)");
  chk(random_salt().size() == 16 && random_salt() != random_salt(), "sal al azar");

  Budget b;
  std::string err;
  chk(parse_bc3(SAMPLE, b, err), "leer el ejemplo");
  chk(b.root == "ACACIAS##" && b.kind(b.root) == K_ROOT, "raíz");
  chk(b.kind("01#") == K_CHAPTER && b.kind("03.01#") == K_CHAPTER && b.kind("01.001") == K_ITEM, "capítulos y partidas");
  chk(b.kind("MO001") == K_LABOR && b.kind("EQ001") == K_EQUIP && b.kind("MT001") == K_MATERIAL && b.kind("SC001") == K_SUB && b.kind("%MA") == K_PCT,
      "naturalezas");
  chk(close_to(b.margin, 15) && close_to(b.margin_of("03.01.004"), 12) && close_to(b.margin_of("05.001"), 8) && close_to(b.margin_of("01.001"), 15), "márgenes");
  chk(close_to(b.gg, 13) && close_to(b.bi, 6) && close_to(b.iva, 10), "GG, BI e IVA del ~K");
  const Concept* e = b.get("01.001");
  chk(e && e->text.find("cielo abierto") != std::string::npos, "texto ~T");
  // 01.001: 46,80·0,035 + 38,50·0,04 + 19,25·0,05 = 1,64 + 1,54 + 0,96 = 4,14; + 2 % = 0,08 → 4,22
  chk(close_to(b.unit("01.001"), 4.22), "precio de la excavación");
  Line l;
  chk(b.line_in("01#", "01.001", l) && close_to(l.qty, 32.4 * 18.6 * 3.2) && l.measured, "cantidad medida");
  chk(close_to(l.amount, round2(4.22 * 32.4 * 18.6 * 3.2)) && close_to(l.sprice, round2(4.22 * 1.15)), "importe y precio de venta");
  chk(b.line_in("01#", "01.002", l) && close_to(l.qty, 6) && close_to(l.amount, 1680), "partida sin medición");
  const Measure* me = b.measure("04#", "04.001");
  chk(me && me->lines.size() == 4 && me->lines[2].formula == "a*b*d" && me->lines[2].bim == "IFC_10603", "línea con fórmula");
  chk(me && close_to(me->total, 325 + 325 + 500 - 67.2), "total con fórmula y huecos");
  chk(b.get("03.01.004") && b.get("03.01.004")->bim == "IFC_10411", "enlace IFC del ~X");
  double pem = b.total(b.root), sale = b.sale_total(b.root);
  chk(pem > 100000 && sale > pem * 1.1 && sale < pem * 1.16, "total y venta");
  double acc[N_COUNT] = {0}, hours[2] = {0, 0};
  b.breakdown(b.root, 1, acc, hours);
  double sum = 0;
  for (double a : acc) sum += a;
  chk(close_to(sum, pem) && acc[N_SUB] > 49000 && hours[0] > 100, "desglose por naturaleza");
  std::map<std::string, Use> u;
  b.uses(b.root, 1, u, "");
  chk(u.count("MT001") && u["MT001"].items.size() == 2 && close_to(u["SC001"].qty, 2), "explosión de recursos");

  // BC3 de ida y vuelta (en ANSI, con acentos).
  std::string bc3 = to_bc3(b);
  chk(bc3.find("Pe\xF3n") != std::string::npos && bc3.find("MARGEN\\12") != std::string::npos && bc3.find("~M|04#\\04.001") != std::string::npos, "BC3 escrito");
  Budget b2;
  chk(parse_bc3(bc3, b2, err), "leer el BC3 exportado");
  chk(close_to(b2.total(b2.root), pem) && close_to(b2.sale_total(b2.root), sale), "mismo total al volver a leer");
  chk(b2.get("MO002") && b2.get("MO002")->name == "Peón ordinario construcción" && b2.kind("SC002") == K_SUB, "acentos y subcontratas");
  const Measure* me2 = b2.measure("04#", "04.001");
  chk(me2 && me2->lines.size() == 4 && me2->lines[2].formula == "a*b*d" && me2->lines[0].bim == "IFC_10601", "mediciones al volver");
  chk(close_to(b2.margin_of("03.01.004"), 12) && close_to(b2.margin, 15), "márgenes al volver");

  // SQLite de ida y vuelta.
  std::string db = tmp + "/obra_test.sqlite";
  b.owner = "Prueba";
  if (sqlite().load()) {
    chk(save_db(b, db, err), "guardar en SQLite");
    chk(is_sqlite(db), "es una base SQLite");
    Budget b3;
    chk(load_db(db, b3, err), "abrir la base");
    chk(close_to(b3.total(b3.root), pem) && close_to(b3.sale_total(b3.root), sale) && b3.owner == "Prueba", "mismos totales en SQLite");
    chk(b3.order == b.order && b3.m.size() == b.m.size(), "mismo orden y mediciones");
    chk(b3.get("03.01.004") && close_to(b3.get("03.01.004")->margin, 12) && b3.get("01.001")->margin < 0, "márgenes en SQLite");
    Budget b4;
    write_file(tmp + "/no.sqlite", "esto no es una base");
    chk(!load_db(tmp + "/no.sqlite", b4, err) && !err.empty(), "archivo que no es nuestro");
  } else {
    std::printf("(sin SQLite en este sistema)\n");
  }

  // Editar: renombrar, duplicar, medir, ajustar precios, copiar y pegar en otra obra.
  chk(b.rename("MT001", "HA25", err) && b.get("HA25") && !b.get("MT001") && b.get("02.001")->kids[0].code == "HA25", "renombrar un recurso");
  chk(!b.rename("HA25", "MT002", err) && !err.empty(), "no se repite un código");
  chk(b.rename("05#", "EQUIP", err) && b.get("EQUIP#"), "un capítulo sigue con #");
  chk(close_to(b.total(b.root), pem), "renombrar no cambia el total");
  std::string d = b.duplicate("01#", 0);
  chk(!d.empty() && b.get("01#")->kids.size() == 3 && b.get("01#")->kids[1].code == d && b.measure("01#", d), "duplicar una partida");
  b.remove_child("01#", 1);
  chk(close_to(b.total(b.root), pem), "quitar la copia");
  b.m[Budget::mkey("01#", "01.002")].lines.push_back(MLine{0, "Contenedores", "", "", {"8", "", "", ""}});
  b.measured("01#", "01.002");
  chk(b.line_in("01#", "01.002", l) && close_to(l.qty, 8), "la medición manda en la cantidad");
  int n = b.adjust(K_LABOR, 10);
  chk(n == 5 && close_to(b.get("MO001")->price, 24.31), "subir la mano de obra un 10 %");
  Budget dst = Budget::blank("Destino");
  dst.create(K_CHAPTER, "01#", "Capítulo", "");
  dst.insert_child(dst.root, {"01#", 1});
  dst.create(K_MATERIAL, "HA25", "Otro hormigón", "m3", 80);   // mismo código, otro contenido
  Clip clip = copy(b, "02#", {0});
  chk(clip.top.size() == 1 && clip.c.count("02.001") && clip.m.count("\\02.001"), "copiar una partida");
  chk(paste(dst, clip, "01#", -1, err) == 1, "pegar en otro presupuesto");
  const Concept* pz = dst.get("02.001");
  chk(pz && pz->kids[0].code == "HA25_2" && dst.get("HA25")->price == 80 && dst.get("HA25_2")->price == 92.4, "código repetido: se renombra");
  chk(dst.measure("01#", "02.001") && close_to(dst.total(dst.root), b.total("02#") - b.lines("02#")[1].amount), "con su medición y su importe");
  chk(paste(dst, clip, "01#", -1, err) == 1 && dst.get("01#")->kids.size() == 2 && dst.get("01#")->kids[1].code != "02.001", "pegar dos veces");
  Clip res = copy(b, "02.001", {0});
  chk(paste(dst, res, "01#", -1, err) == 0 && !err.empty(), "un recurso no va en un capítulo");
  {
    // Un BC3 copiado de una base de precios de la web («Copiar BC3»): una partida
    // con su descompuesto, sin raíz, en UTF-8.
    const char* web =
        "~V|BIM 2.0|FIEBDC-3/2020\\26112026|bim20.com|Base de precios|ANSI||1|||\r\n"
        "~C|01-01-000001|m2|Demolición de tabique de ladrillo hueco|6.5|261126|0|\r\n"
        "~C|00-01-000005|h|Peón ordinario|20.2||1|\r\n"
        "~C|00-02-000009|h|Martillo eléctrico demoledor|3.1||2|\r\n"
        "~C|%MA2|%|Medios auxiliares|2||0|\r\n"
        "~D|01-01-000001|00-01-000005\\1\\0.3\\00-02-000009\\1\\0.1\\%MA2\\1\\0.02\\|\r\n"
        "~T|01-01-000001|Demolición de tabique con medios manuales.|\r\n";
    Clip wc;
    chk(clip_from_text(web, wc) && wc.top.size() == 1 && wc.top[0].code == "01-01-000001", "pegar un BC3 de la web: la partida arriba");
    Budget w = dst;
    chk(paste(w, wc, "01#", -1, err) == 1, "pegar un BC3 de la web en un capítulo");
    chk(w.kind("01-01-000001") == K_ITEM && w.kind("00-01-000005") == K_LABOR && w.kind("00-02-000009") == K_EQUIP && w.kind("%MA2") == K_PCT,
        "pegar un BC3 de la web: naturalezas");
    chk(close_to(w.unit("01-01-000001"), 6.50) && w.get("01-01-000001")->name == "Demolición de tabique de ladrillo hueco" &&
            w.get("01-01-000001")->text.find("medios manuales") != std::string::npos,
        "pegar un BC3 de la web: precio 6,50, acentos y texto");
    Clip none;
    chk(!clip_from_text("hola", none), "un texto cualquiera no se pega");
  }

  {
    // La programación: el ejemplo de nueve actividades del manual (53 días laborables).
    Budget p;
    p.root = "OBRA##";
    p.add(p.root).kind = K_ROOT;
    Concept& ch = p.add("01#");
    ch.kind = K_CHAPTER;
    p.c[p.root].kids.push_back({"01#", 1});
    const char* ids[9] = {"A", "B", "C", "D", "E", "F", "G", "H", "I"};
    double durs[9] = {3, 5, 8, 4, 15, 3, 10, 6, 12};
    const char* pre[9] = {"", "A", "B", "B", "C", "C, D", "E", "E", "F, G, H"};
    for (int i = 0; i < 9; i++) {
      Concept& x = p.add(ids[i]);
      x.kind = K_ITEM;
      x.price = 100;
      p.c["01#"].kids.push_back({ids[i], 1});
    }
    p.plan.start = days_from_civil(2026, 3, 2);   // un lunes
    for (int i = 0; i < 9; i++) {
      std::string bad;
      Task& t = p.plan.t[ids[i]];
      t.dur = durs[i];
      t.preds = parse_preds(p, pre[i], bad);
      chk(bad.empty(), "predecesoras del ejemplo");
    }
    p.touch();
    Sched s = schedule(p);
    auto A = [&](const char* c) -> const Act& { return s.rows[(size_t)s.at[c]]; };
    chk(s.end == 53, "CPM: la obra dura 53 días laborables");
    chk(A("D").es == 8 && A("D").ef == 12 && A("D").ls == 34 && A("D").lf == 38 && A("D").tf == 26 && A("D").ff == 4, "CPM: D (HT 26, HL 4)");
    chk(A("F").es == 16 && A("F").tf == 22 && A("F").ff == 22, "CPM: F (HT 22)");
    chk(A("H").es == 31 && A("H").ef == 37 && A("H").tf == 4 && A("H").ff == 4, "CPM: H (HT 4)");
    chk(A("I").es == 41 && A("I").ef == 53, "CPM: I de 41 a 53");
    std::string crit;
    for (auto& a : s.rows)
      if (!a.summary && a.crit) crit += a.code;
    chk(crit == "ABCEGI", "CPM: camino crítico A–B–C–E–G–I");
    chk(s.rows[0].summary && s.rows[0].es == 0 && s.rows[0].ef == 53, "CPM: el capítulo resume la obra");
    Cal cal(p.plan);
    chk(show_date(cal.date(0)) == "02/03/2026" && show_date(cal.finish(53)) == "13/05/2026", "calendario L-V: 53 días del 02/03 al 13/05/2026");
    p.plan.holidays.insert(days_from_civil(2026, 3, 19));
    chk(show_date(Cal(p.plan).finish(53)) == "14/05/2026", "un festivo retrasa el fin un día");
    p.plan.holidays.clear();
    // Vínculos con desfase: el texto del manual, ida y vuelta.
    std::string bad;
    auto ls = parse_preds(p, "BFC+7dt, ACC+2; GCC+50%", bad);
    chk(bad.empty() && ls.size() == 3 && ls[0].unit == U_DT && ls[0].lag == 7 && ls[1].type == L_CC && ls[1].lag == 2 && ls[2].unit == U_PCT,
        "predecesoras: FC+7dt, CC+2, CC+50%");
    chk(preds_text(ls) == std::string("B") + tx::LK_FC + "+7dt, A" + tx::LK_CC + "+2, G" + tx::LK_CC + "+50%", "predecesoras: se escriben igual");
    parse_preds(p, "ZZZ, A", bad);
    chk(bad == "ZZZ", "predecesora que no existe");
    // FC+7dt (días transcurridos): el fraguado cuenta el fin de semana.
    p.plan.t["D"].preds = parse_preds(p, "BFC+7dt", bad);
    s = schedule(p);
    chk(A("D").es == 8 + 5, "FC+7dt: siete días naturales son cinco laborables");
    p.plan.t["D"].preds = parse_preds(p, "B", bad);
    // CC+50%: a mitad de la predecesora.
    p.plan.t["F"].preds = parse_preds(p, "ECC+40%", bad);
    s = schedule(p);
    chk(A("F").es == 16 + 6, "CC+40%: empieza al 40 % de E");
    p.plan.t["F"].preds = parse_preds(p, "C, D", bad);
    // Restricción y fecha límite.
    p.plan.t["H"].cons = C_SNET;
    p.plan.t["H"].cdate = cal.date(40);
    s = schedule(p);
    chk(A("H").es == 40 && s.end == 58, "No comenzar antes del: H retrasa la obra");
    p.plan.t["H"].cons = C_ASAP;
    p.plan.t["H"].cdate = 0;
    p.plan.t["G"].deadline = cal.date(38);
    s = schedule(p);
    chk(A("G").tf == -2 && A("G").late && A("G").es == 31, "fecha límite: avisa (holgura negativa) sin mover");
    p.plan.t["G"].deadline = 0;
    // Fecha de estado y avance.
    p.plan.status = cal.date(10);
    p.plan.resched = true;
    p.plan.t["A"].done = 100;
    p.plan.t["A"].astart = cal.date(0);
    p.plan.t["B"].done = 40;
    p.plan.t["B"].astart = cal.date(3);
    s = schedule(p);
    chk(A("B").es == 3 && A("B").ef == 13 && A("C").es == 13 && A("D").es == 13, "reprogramar: lo pendiente de B va después de la fecha de estado");
    p.plan.resched = false;
    s = schedule(p);
    chk(A("B").es == 3 && A("B").ef == 8, "sin reprogramar: B sigue en su sitio");
    p.plan.t["B"].done = 0;
    p.plan.t["B"].astart = 0;
    p.plan.t["A"].done = 0;
    p.plan.status = cal.date(9);
    chk(update_as_scheduled(p) == 4 && p.plan.t["A"].done == 100 && p.plan.t["B"].done == 100 && p.plan.t["C"].done == 25 && p.plan.t["D"].done == 50,
        "actualizar según lo programado");
    save_baseline(p);
    s = schedule(p);
    Earned e = earned(p, s);
    chk(std::fabs(e.bac - 900) < 1e-6 && std::fabs(e.ev - 275) < 1e-6 && std::fabs(e.pv - 275) < 1e-6 && std::fabs(e.spi - 1) < 1e-9, "valor ganado: PV, EV y SPI");
    p.plan.t["C"].ac = 400;
    p.plan.t["A"].ac = 100;
    p.plan.t["B"].ac = 50;
    e = earned(p, s);
    chk(std::fabs(e.cpi - 0.5) < 1e-9 && std::fabs(e.eac - 1800) < 1e-6, "valor ganado: CPI y EAC");
    // El ejemplo con su programación: SQLite de ida y vuelta, igual.
    Budget sb, back;
    std::string err;
    chk(parse_bc3(SAMPLE, sb, err), "ejemplo");
    sample_plan(sb);
    Sched s1 = schedule(sb);
    std::string db = tmp + "/plan.sqlite";
    chk(save_db(sb, db, err) && load_db(db, back, err), "programación: guardar y abrir en SQLite");
    Sched s2 = schedule(back);
    bool same = s1.end == s2.end && s1.rows.size() == s2.rows.size() && back.plan.ev.size() == sb.plan.ev.size() && back.plan.status == sb.plan.status &&
                back.plan.holidays == sb.plan.holidays && back.plan.maxu == sb.plan.maxu && back.plan.base == sb.plan.base;
    for (size_t i = 0; same && i < s1.rows.size(); i++)
      same = s1.rows[i].es == s2.rows[i].es && s1.rows[i].ef == s2.rows[i].ef && s1.rows[i].tf == s2.rows[i].tf;
    for (auto& [code, t] : sb.plan.t)
      same = same && preds_text(t.preds) == preds_text(back.plan.t[code].preds) && t.done == back.plan.t[code].done && t.bstart == back.plan.t[code].bstart;
    chk(same, "programación: la misma en SQLite (vínculos, avance, línea base, valor ganado)");
    chk(s1.end > 50 && !s1.cycle, "programación del ejemplo");
    // El XML de programación: de ida y vuelta, el mismo programa.
    std::string xml = to_plan_xml(sb);
    Budget fromx;
    chk(parse_bc3(SAMPLE, fromx, err), "ejemplo (xml)");
    int nx = read_plan_xml(fromx, xml, err);
    Sched s3 = schedule(fromx);
    bool samex = nx > 10 && s3.end == s1.end && fromx.plan.holidays == sb.plan.holidays && fromx.plan.status == sb.plan.status;
    for (size_t i = 0; samex && i < s1.rows.size(); i++) samex = s1.rows[i].es == s3.rows[i].es && s1.rows[i].ef == s3.rows[i].ef;
    for (auto& [code, t] : sb.plan.t)
      samex = samex && preds_text(t.preds) == preds_text(fromx.plan.t[code].preds) && std::fabs(t.done - fromx.plan.t[code].done) < 0.6 &&
              t.bstart == fromx.plan.t[code].bstart && t.deadline == fromx.plan.t[code].deadline;
    chk(samex, "XML de programación: el mismo programa al volver a leerlo");
    write_file(tmp + "/plan.xml", xml);
  }
  {
    // El APU: rendimiento, cuadrilla, herramienta menor y AIU.
    Budget a = Budget::blank("Muros");
    a.calc = 1;
    a.adm = 10; a.imp = 5; a.uti = 5; a.iva = 19; a.iva_u = true;
    a.create(K_CHAPTER, "01#", "Mampostería", "");
    a.insert_child(a.root, {"01#", 1});
    a.create(K_ITEM, "01.001", "Muro de ladrillo macizo", "m2").rend = 10;
    a.insert_child("01#", {"01.001", 100});
    a.create(K_MATERIAL, "MT1", "Ladrillo macizo", "ud", 0.5);
    a.insert_child("01.001", {"MT1", 60});
    a.create(K_LABOR, "MO1", "Oficial", "h", 20);
    a.insert_child("01.001", {"MO1", 0, 1});
    a.create(K_LABOR, "MO2", "Ayudante", "h", 15);
    a.insert_child("01.001", {"MO2", 0, 1});
    a.create(K_EQUIP, "EQ1", "Mezcladora", "día", 40);
    a.insert_child("01.001", {"EQ1", 0, 0.5});
    a.create(K_PCT, "%HM", "Herramienta menor", "%").pbase = 1;
    a.insert_child("01.001", {"%HM", 0.05});
    a.apu_apply("01.001");
    const Concept* it = a.get("01.001");
    // 30 + 1·8/10·20 + 1·8/10·15 + 0,5/10·40 + 5 % de 28 = 30 + 16 + 12 + 2 + 1,40 = 61,40
    chk(it && close_to(it->kids[1].qty, 0.8) && close_to(it->kids[3].qty, 0.05), "APU: cantidad = cuadrilla × jornada / rendimiento");
    chk(close_to(a.unit("01.001"), 61.4), "APU: costo directo con herramienta menor sobre la mano de obra");
    auto ls = a.lines("01.001");
    chk(ls.size() == 5 && a.apu_group(ls[4]) == G_EQUIP && a.apu_group(ls[1]) == G_LABOR && a.apu_group(ls[0]) == G_MATERIAL, "APU: grupos");
    auto cl = a.closing(a.total(a.root));
    // 6140 + 614 + 307 + 307 = 7368; IVA 19 % de 307 = 58,33 → 7426,33
    chk(cl.size() == 7 && close_to(cl[0].v, 6140) && close_to(cl[4].v, 7368) && close_to(cl[5].v, 58.33) && close_to(cl.back().v, 7426.33), "APU: AIU e IVA sobre la utilidad");
    a.iva_u = false;
    chk(close_to(a.closing(6140).back().v, round2(7368 * 1.19)), "APU: IVA sobre todo");
    a.iva_u = true;
    Report ra = report_apu(a);
    bool unit_ok = false, groups = false;
    for (auto& r : ra.rows) {
      if (r.st == RS_TOTAL && r.c.size() == 7 && close_to(r.c[6].v, 73.68)) unit_ok = true;
      if (r.st == RS_GROUP && r.c.size() > 1 && r.c[1].s == tx::RP_G_EQUIP) groups = true;
    }
    chk(unit_ok && groups, "informe APU: grupos y precio unitario (61,40 + 20 % = 73,68)");
    Report rb = report_budget(a);
    chk(!rb.rows.empty() && rb.rows.back().st == RS_TOTAL && close_to(rb.rows.back().c.back().v, 7426.33), "informe de presupuesto: el total");
    std::string pdf = report_pdf(ra), xl = report_xlsx(rb);
    std::map<std::string, std::string> files;
    chk(pdf.compare(0, 8, "%PDF-1.4") == 0 && pdf.find("%%EOF") != std::string::npos && pdf.find("/Count 1") != std::string::npos, "informe APU en PDF");
    chk(unzip(xl, files) && files.count("xl/worksheets/sheet1.xml") && files["xl/worksheets/sheet1.xml"].find("7426.33") != std::string::npos, "informe de presupuesto en Excel");
    write_file(tmp + "/apu.pdf", pdf);
    write_file(tmp + "/apu-budget.pdf", report_pdf(rb));
    write_file(tmp + "/apu-budget.xlsx", xl);
    write_file(tmp + "/apu.xlsx", report_xlsx(ra));
    // En SQLite, igual.
    Budget back;
    std::string db = tmp + "/apu.sqlite";
    chk(save_db(a, db, err) && load_db(db, back, err), "APU: guardar y abrir en SQLite");
    const Concept* bi = back.get("01.001");
    chk(back.calc == 1 && close_to(back.adm, 10) && close_to(back.iva, 19) && back.iva_u && bi && close_to(bi->rend, 10) && back.get("%HM")->pbase == 1 &&
            close_to(bi->kids[1].crew, 1) && close_to(bi->kids[3].crew, 0.5) && close_to(back.unit("01.001"), 61.4),
        "APU: rendimiento, cuadrillas y AIU en SQLite");
    // Otro rendimiento: las cantidades con cuadrilla cambian, las escritas a mano no.
    a.ptr("01.001")->rend = 20;
    a.apu_apply("01.001");
    chk(close_to(a.get("01.001")->kids[1].qty, 0.4) && close_to(a.get("01.001")->kids[0].qty, 60) && close_to(a.unit("01.001"), 30 + 8 + 6 + 1 + 0.7), "APU: otro rendimiento");
    // El estándar sigue igual: PEM, GG, BI e IVA.
    a.calc = 0;
    a.gg = 13; a.bi = 6; a.iva = 21;
    chk(close_to(a.closing(1000).back().v, 1439.9) && a.closing(1000).size() == 6, "estándar: PEM, GG, BI e IVA");
  }
  {
    // La certificación de obra: anterior, actual y a origen, al precio del presupuesto.
    Budget c;
    chk(parse_bc3(SAMPLE, c, err), "certificación: el ejemplo");
    c.retention = 5;
    c.certs.push_back({days_from_civil(2026, 10, 31), "Octubre", {}});
    std::string k1 = Budget::mkey("01#", "01.001");
    Line l1;
    c.line_in("01#", "01.001", l1);
    c.certs[0].q[k1] = l1.qty / 2;
    c.certs.push_back({days_from_civil(2026, 11, 30), "Noviembre", {}});
    auto rows = cert_rows(c, 1);
    const CertRow* r1 = nullptr;
    for (auto& r : rows)
      if (r.code == "01.001") r1 = &r;
    chk(r1 && close_to(r1->prev, l1.qty / 2) && r1->now == 0 && close_to(r1->a_prev, round2(l1.qty / 2 * l1.price)), "certificación: lo anterior");
    CertTotals t0 = cert_totals(rows);
    chk(std::fabs(t0.budget - c.total(c.root)) < 0.05, "certificación: el presupuesto entero");
    int n = cert_rest(c, 1);
    CertTotals t1 = cert_totals(cert_rows(c, 1));
    chk(n > 5 && std::fabs(t1.origin - t1.budget) < 0.06 && std::fabs(t1.now + t1.prev - t1.origin) < 0.02, "certificación: todo lo pendiente cierra la obra");
    auto cl = cert_closing(c, 1000);
    // Estándar: 1000 + 13 % + 6 % = 1190; IVA 10 % (el del ejemplo) = 119 → 1309; retención 5 % de 1190 = 59,50 → 1249,50
    chk(cl.size() == 8 && close_to(cl[6].v, -59.5) && close_to(cl[7].v, 1249.5), "certificación: retención y líquido");
    // Según el avance de la programación.
    c.certs.push_back({0, "Diciembre", {}});
    c.certs[1].q.clear();
    c.plan.t["01.002"].done = 50;
    Line l2;
    c.line_in("01#", "01.002", l2);
    chk(cert_from_progress(c, 2) >= 1 && close_to(cert_qty(c, 2, Budget::mkey("01#", "01.002")), l2.qty / 2), "certificación: según el avance");
    // En SQLite, igual; y al cambiar un código, la certificación lo sigue.
    Budget back;
    std::string db = tmp + "/cert.sqlite";
    chk(save_db(c, db, err) && load_db(db, back, err), "certificación: guardar y abrir en SQLite");
    chk(back.certs.size() == 3 && back.certs[0].name == "Octubre" && back.certs[0].day == c.certs[0].day && close_to(back.retention, 5) &&
            close_to(cert_qty(back, 0, k1), l1.qty / 2) && back.certs[2].q == c.certs[2].q,
        "certificación: las tres, con sus cantidades");
    std::string e2;
    chk(back.rename("01.001", "01.001B", e2) && close_to(cert_qty(back, 0, Budget::mkey("01#", "01.001B")), l1.qty / 2), "certificación: sigue al código nuevo");
    Report rc = report_cert(c, 0);
    std::string pdf = report_pdf(rc);
    bool has = false;
    for (auto& r : rc.rows) has = has || (r.c.size() > 1 && r.c[0].s == "01.001");
    chk(has && rc.rows.back().st == RS_TEXT && pdf.compare(0, 8, "%PDF-1.4") == 0, "certificación: el informe");
    write_file(tmp + "/cert.pdf", pdf);
    write_file(tmp + "/cert.xlsx", report_xlsx(rc));
  }
  {
    // Libros de Excel: fórmulas, en español también, guardar y abrir, CSV y la suma vinculada.
    Book bk;
    bk.sheets.push_back({"Mediciones", {}, {}});
    auto put = [&](int r, int c, const std::string& t) { bk.sheets[0].cells[{r, c}].in = cell_input(t); bk.changed(); };
    put(0, 0, "Zona");
    put(0, 1, "Cuadros");
    put(1, 1, "2");
    put(2, 1, "3,5");
    put(3, 1, "4");
    put(1, 2, "10");
    put(2, 2, "20");
    put(3, 2, "30");
    put(4, 1, "=SUMA(B2:B4)");
    put(4, 2, "=SUMAPRODUCTO(B2:B4;C2:C4)");
    put(5, 1, "=SI(B5>9;\"mucho\";\"poco\")");
    put(5, 2, "=REDONDEAR(PROMEDIO(B2:B4);2)");
    put(6, 1, "=B5/0");
    put(6, 2, "=SUMAR.SI(B2:B4;\">3\";C2:C4)");
    put(7, 1, "=CONTAR.SI(B2:B4;\">=2\")");
    put(7, 2, "=SUMA(B2*1,5;2^3)");
    put(8, 1, "15%");
    put(8, 2, "'0123");
    chk(bk.sheets[0].cells[{4, 1}].in == "=SUM(B2:B4)" && bk.sheets[0].cells[{2, 1}].in == "3.5", "libro: fórmula en español → la de Excel");
    chk(close_to(bk.value(0, 4, 1).n, 9.5) && close_to(bk.value(0, 4, 2).n, 210), "libro: SUMA y SUMAPRODUCTO");
    chk(bk.value(0, 5, 1).s == "mucho" && close_to(bk.value(0, 5, 2).n, 3.17), "libro: SI y REDONDEAR(PROMEDIO)");
    chk(bk.value(0, 6, 1).t == XV_ERR && bk.value(0, 6, 1).s == "#DIV/0!", "libro: división por cero");
    chk(close_to(bk.value(0, 6, 2).n, 50) && close_to(bk.value(0, 7, 1).n, 3), "libro: SUMAR.SI y CONTAR.SI");
    chk(close_to(bk.value(0, 7, 2).n, 11), "libro: decimales con coma y potencia");
    chk(close_to(bk.value(0, 8, 1).n, 0.15) && bk.value(0, 8, 2).t == XV_TEXT && bk.value(0, 8, 2).s == "0123", "libro: porcentaje y texto que parece número");
    chk(local_formula("=ROUND(A1*1.5,2)") == (std::string(tx::DECIMAL) == "," ? "=ROUND(A1*1,5;2)" : "=ROUND(A1*1.5,2)") &&
            cell_input(local_formula("=ROUND(A1*1.5,2)")) == "=ROUND(A1*1.5,2)",
        "libro: la fórmula en el idioma de la app y de vuelta");
    chk(shift_refs("=SUM(B2:B4)+$A$1+Hoja2!C3", 2, 1) == "=SUM(C4:C6)+$A$1+Hoja2!D5", "libro: mover las referencias al pegar");
    // Una referencia circular no cuelga: da error.
    put(9, 0, "=A11+1");
    put(10, 0, "=A10+1");
    chk(bk.value(0, 9, 0).t == XV_ERR, "libro: referencia circular");
    bk.sheets[0].cells.erase({9, 0});
    bk.sheets[0].cells.erase({10, 0});
    // Una segunda hoja que suma la primera.
    bk.sheets.push_back({"Notas", {}, {}});
    bk.sheets[1].cells[{0, 0}].in = cell_input("=SUM(Mediciones!B2:B4)*2");
    bk.changed();
    chk(close_to(bk.value(1, 0, 0).n, 19), "libro: referencia a otra hoja");
    // Guardar en xlsx y abrirlo otra vez: lo mismo.
    std::string xl = write_book_xlsx(bk);
    write_file(tmp + "/libro.xlsx", xl);
    Book back;
    std::string e;
    chk(read_book_xlsx(xl, back, e) && back.sheets.size() == 2 && back.sheets[1].name == "Notas", "libro: xlsx de vuelta");
    chk(back.sheets.size() == 2 && back.sheets[0].cells[{4, 2}].in == "=SUMPRODUCT(B2:B4,C2:C4)" && close_to(back.value(0, 4, 2).n, 210) &&
            back.value(0, 0, 0).s == "Zona" && back.value(0, 8, 2).s == "0123" && close_to(back.value(1, 0, 0).n, 19),
        "libro: fórmulas y textos de vuelta");
    // Las sumas que se asocian a una medición.
    double sum = 0;
    chk(link_sum(back, "Mediciones", "B2:B4", sum) && close_to(sum, 9.5), "libro: la suma vinculada");
    chk(!link_sum(back, "No existe", "B2:B4", sum), "libro: la hoja que no está");
    // CSV con punto y coma y comas decimales.
    Book cv;
    char sep = 0;
    chk(read_book_csv("Zona;Cuadros\nP1;2,5\nP2;\"1.000,25\"\n", cv, "obra", sep) && sep == ';' && cv.sheets.size() == 1 &&
            close_to(cv.value(0, 2, 1).n, 1000.25) && cv.value(0, 1, 0).s == "P1",
        "libro: CSV con punto y coma");
    std::string out = write_book_csv(cv, 0, ';');
    chk(out.find("Zona;Cuadros") == 0, "libro: CSV de vuelta");
    // La medición vinculada se guarda con la obra.
    {
      MLine ml;
      ml.comment = "Excel Mediciones!B2:B4";
      ml.f[0] = "9.5";
      ml.xfile = tmp + "/libro.xlsx";
      ml.xsheet = "Mediciones";
      ml.xrange = "B2:B4";
      b.m[Budget::mkey("01#", "01.002")].lines.push_back(ml);
      b.measured("01#", "01.002");
      Budget lb;
      std::string db = tmp + "/vinculo.sqlite";
      chk(save_db(b, db, e) && load_db(db, lb, e), "vínculo: guardar y abrir la obra");
      const Measure* me = lb.measure("01#", "01.002");
      chk(me && !me->lines.empty() && me->lines.back().xfile == ml.xfile && me->lines.back().xsheet == "Mediciones" && me->lines.back().xrange == "B2:B4",
          "vínculo: el archivo, la hoja y las celdas");
      chk(me && me->lines.size() >= 2 && me->lines[0].xfile.empty(), "vínculo: las otras líneas siguen sin él");
    }
  }
  {
    // Imágenes: girar, voltear, recortar, cambiar el tamaño; JPEG y PNG de ida y vuelta; la orientación EXIF.
    Pic p;
    p.w = 40; p.h = 24; p.d = 3;
    p.px.resize(40 * 24 * 3);
    for (int y = 0; y < 24; y++)
      for (int x = 0; x < 40; x++) {
        unsigned char* o = p.at(x, y);
        o[0] = (unsigned char)(x * 6); o[1] = (unsigned char)(y * 10); o[2] = (unsigned char)(x < 20 ? 200 : 40);
      }
    Pic r = rot_cw(p);
    chk(r.w == 24 && r.h == 40 && std::memcmp(r.at(23, 0), p.at(0, 0), 3) == 0 && std::memcmp(r.at(0, 39), p.at(39, 23), 3) == 0, "imagen: girar a la derecha");
    chk(rot_ccw(rot_cw(p)).px == p.px && flip_h(flip_h(p)).px == p.px && flip_v(flip_v(p)).px == p.px, "imagen: girar y voltear de ida y vuelta");
    chk(std::memcmp(flip_h(p).at(0, 5), p.at(39, 5), 3) == 0 && std::memcmp(flip_v(p).at(3, 0), p.at(3, 23), 3) == 0, "imagen: voltear");
    Pic c = crop(p, 10, 4, 8, 6);
    chk(c.w == 8 && c.h == 6 && std::memcmp(c.at(0, 0), p.at(10, 4), 3) == 0 && std::memcmp(c.at(7, 5), p.at(17, 9), 3) == 0, "imagen: recortar");
    Pic s = resize(p, 20, 12), big = resize(p, 80, 48);
    chk(s.w == 20 && s.h == 12 && std::abs(s.at(0, 0)[0] - 3) <= 1 && big.w == 80 && big.h == 48 && std::abs(big.at(79, 47)[2] - 40) <= 1, "imagen: cambiar el tamaño");
    std::string jpg = encode_jpeg(p, 90), e;
    Pic back;
    chk(jpg.compare(0, 2, "\xFF\xD8") == 0 && load_pic(jpg, back, e) && back.w == 40 && back.h == 24, "imagen: JPEG de ida y vuelta");
    double err = 0;
    for (size_t i = 0; i < back.px.size() && i < p.px.size(); i++) err += std::abs((int)back.px[i] - (int)p.px[i]);
    chk(back.px.size() == p.px.size() && err / (double)p.px.size() < 4, "imagen: el JPEG se parece al original");
    // la misma foto con la orientación 6 (girada a la derecha) en su EXIF
    std::string exif;
    for (int v : {0xFF, 0xE1, 0x00, 0x22, 0x45, 0x78, 0x69, 0x66, 0, 0, 0x49, 0x49, 0x2A, 0, 8, 0, 0, 0, 1, 0, 0x12, 0x01, 3, 0, 1, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0}) exif += (char)v;
    Pic o6;
    chk(jpeg_orientation(jpg.substr(0, 2) + exif + jpg.substr(2)) == 6 && load_pic(jpg.substr(0, 2) + exif + jpg.substr(2), o6, e) && o6.w == 24 && o6.h == 40,
        "imagen: la orientación de la cámara");
    chk(save_pic(p, tmp + "/foto.png") && save_pic(p, tmp + "/foto.jpg"), "imagen: guardar en PNG y JPEG");
    std::string raw;
    Pic png;
    chk(read_file(tmp + "/foto.png", raw) && load_pic(raw, png, e) && png.px == p.px, "imagen: PNG sin pérdida");
    chk(!load_pic("no es una imagen", png, e) && e == tx::ERR_IMAGE, "imagen: un archivo que no lo es");
    // Las fotos de una partida: en BC3 (~G) y en SQLite.
    Budget pb2 = b;
    pb2.ptr("01.001")->pics = {tmp + "/foto.jpg", "planos/zanja.png"};
    std::string bc3 = to_bc3(pb2);
    Budget fb;
    chk(bc3.find("~G|01.001|") != std::string::npos && parse_bc3(bc3, fb, e) && fb.get("01.001") && fb.get("01.001")->pics.size() == 2 && fb.get("01.001")->pics[1] == "planos/zanja.png",
        "fotos: en BC3 (~G)");
    Budget fd;
    chk(save_db(pb2, tmp + "/fotos.sqlite", e) && load_db(tmp + "/fotos.sqlite", fd, e) && fd.get("01.001")->pics == pb2.get("01.001")->pics, "fotos: en SQLite");
    // Un PDF en la partida: en BC3 va en ~F (las imágenes, en ~G).
    pb2.ptr("01.001")->pics = {tmp + "/foto.jpg", "fichas/ficha-tecnica.pdf"};
    bc3 = to_bc3(pb2);
    Budget fp;
    chk(bc3.find("~F|01.001|0\\fichas/ficha-tecnica.pdf\\\\|") != std::string::npos && bc3.find("~G|01.001|" + tmp + "/foto.jpg\\|") != std::string::npos,
        "pdf: en BC3, ~G y ~F");

    chk(parse_bc3(bc3, fp, e) && fp.get("01.001") && fp.get("01.001")->pics == pb2.get("01.001")->pics, "pdf: BC3 de vuelta");
  }
  {
    // ---- PDF: los filtros, un PDF hecho a mano (dos páginas, una girada) y el informe de la app
    std::string e;
    chk(a85_decode("87cURD]i,\"Ebo7~>") == "Hello World" && a85_decode(":L\\?Qz+>E~>") == std::string("Obra\0\0\0\0 1", 10), "pdf: ASCII85");
    const unsigned char lz[] = {0x80, 0x0B, 0x60, 0x50, 0x22, 0x0C, 0x0C, 0x85, 0x01};
    chk(lzw_decode(std::string((const char*)lz, sizeof lz)) == "-----A---B", "pdf: LZW");
    std::string cmap = "/CIDInit /ProcSet findresource begin 12 dict begin begincmap 1 begincodespacerange <00> <FF> endcodespacerange\n"
                       "2 beginbfchar <01> <00E1> <02> <20AC> endbfchar 1 beginbfrange <41> <43> <0058> endbfrange endcmap end end";
    std::string c1 = "BT /F1 12 Tf 72 700 Td (Partida 03.01.002) Tj 0 -20 Td [(Cuadro) -250 (general)] TJ ET\n"
                     "BT /F2 10 Tf 72 640 Td <0141420220> Tj ET\n"
                     "0.9 0.1 0.1 rg 72 600 200 20 re f";
    std::string c2 = "BT /F1 14 Tf 1 0 0 1 100 100 Tm (Segunda p\\341gina) Tj ET";
    std::string doc = "%PDF-1.4\n";
    auto obj = [&](int n, const std::string& body) { doc += std::to_string(n) + " 0 obj\n" + body + "\nendobj\n"; };
    obj(1, "<< /Type /Catalog /Pages 2 0 R >>");
    obj(2, "<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 2 /MediaBox [0 0 595 842] /Resources << /Font << /F1 5 0 R /F2 6 0 R >> >> >>");
    obj(3, "<< /Type /Page /Parent 2 0 R /Contents 7 0 R >>");
    obj(4, "<< /Type /Page /Parent 2 0 R /Contents 8 0 R /Rotate 90 >>");
    obj(5, "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>");
    obj(6, "<< /Type /Font /Subtype /Type1 /BaseFont /ABCDEF+Arial-BoldMT /ToUnicode 9 0 R >>");
    obj(7, "<< /Length " + std::to_string(c1.size()) + " >>\nstream\n" + c1 + "\nendstream");
    obj(8, "<< /Length " + std::to_string(c2.size()) + " >>\nstream\n" + c2 + "\nendstream");
    obj(9, "<< /Length " + std::to_string(cmap.size()) + " >>\nstream\n" + cmap + "\nendstream");
    doc += "trailer\n<< /Root 1 0 R >>\n%%EOF\n";
    Pdf pdf;
    chk(pdf.load(doc, e) && pdf.page_count() == 2, "pdf: las páginas por el árbol");
    std::string t1 = pdf.page_count() ? pdf_text(pdf, 0) : "";
    chk(t1.find("Partida 03.01.002") != std::string::npos && t1.find("Cuadro general") != std::string::npos, "pdf: el texto con Tj y TJ");
    chk(t1.find("\xC3\xA1XY\xE2\x82\xAC") != std::string::npos, "pdf: ToUnicode (bfchar y bfrange)");
    chk(pdf.page_count() == 2 && pdf_text(pdf, 1) == "Segunda p\xC3\xA1gina", "pdf: WinAnsi");
    double w = 0, h = 0;
    if (pdf.page_count() == 2) pdf_page_size(pdf, 1, w, h);
    chk(close_to(w, 842) && close_to(h, 595), "pdf: la página girada");
    Pic pg;
    chk(pdf_render_own(pdf, 0, 1, pg) && pg.w == 595 && pg.h == 842, "pdf: dibujar la página");
    // el rectángulo rojo (y de 600 a 620 en PDF: de 222 a 242 en la imagen)
    const unsigned char* red = pg.empty() ? nullptr : pg.at(150, 232);
    chk(red && red[0] > 200 && red[1] < 60 && red[2] < 60, "pdf: los rellenos en su sitio");
    int ink = 0;
    for (int y = 130; y < 150 && !pg.empty(); y++)
      for (int x = 72; x < 200; x++) ink += pg.at(x, y)[0] < 128;
    chk(ink > 40, "pdf: el texto se dibuja");
    chk(!pdf.load("no es un PDF", e) && e == tx::ERR_PDF, "pdf: un archivo que no lo es");
    // el informe de certificación que hace la app
    std::string raw;
    Pdf rp;
    chk(read_file(tmp + "/cert.pdf", raw) && rp.load(raw, e) && rp.page_count() == 1 && pdf_text(rp, 0).find("01.001") != std::string::npos, "pdf: el informe de la app");
  }
  {
    // ---- Word: escribir, partir y unir párrafos, borrar, dar formato, guardar y volver a abrir
    std::string e;
    Docx d;
    new_docx(d);
    chk(docx_paras(d).size() == 1 && docx_text(d) == "\n", "word: un documento nuevo");
    DPos c = docx_insert(d, {0, 0}, "Hola mundo");
    chk(c.p == 0 && c.off == 10 && docx_text(d) == "Hola mundo\n", "word: escribir");
    c = docx_split(d, {0, 4});
    chk(c.p == 1 && c.off == 0 && docx_paras(d).size() == 2 && para_text(docx_paras(d)[1].p()) == " mundo", "word: Intro parte el párrafo");
    c = docx_join_prev(d, 1);
    chk(c.p == 0 && c.off == 4 && docx_paras(d).size() == 1 && docx_text(d) == "Hola mundo\n", "word: borrar al principio une los párrafos");
    docx_split(d, {0, 10});
    docx_insert(d, {1, 0}, "Zanja de cimentaci\xC3\xB3n");
    c = docx_erase(d, {0, 2}, {1, 4});
    chk(c.p == 0 && c.off == 2 && docx_text(d) == "Hoa de cimentaci\xC3\xB3n\n", "word: borrar entre párrafos");
    docx_format(d, {0, 0}, {0, 3}, [](DRun& r) { r.b = 1; });
    chk(docx_all(d, {0, 0}, {0, 3}, 0) && !docx_all(d, {0, 0}, {0, 6}, 0) && docx_paras(d)[0].p().runs.size() == 2, "word: negrita en lo elegido");
    std::string h1 = docx_style_id(d, "heading 1");
    docx_paras(d)[0].p().style = h1;
    docx_paras(d)[0].p().num_id = docx_list_id(d, true);
    DBlock tb;
    tb.kind = 1;
    tb.t = docx_make_table({{"A", "B"}, {"1", "2,50"}}, {200, 200}, true, {1});
    d.body.push_back(tb);
    d.body.push_back(docx_text_para("Fin", "", -1, 2));
    std::string raw = write_docx(d);
    Docx back;
    chk(is_zip(raw) && read_docx(raw, back, e), "word: guardar en .docx y abrirlo");
    auto bp = docx_paras(back);
    chk(bp.size() == 6 && docx_text(back) == docx_text(d), "word: el mismo texto de vuelta (con la tabla)");
    chk(!bp.empty() && bp[0].p().style == h1 && bp[0].p().num_id == docx_list_id(back, true) && bp[0].p().runs[0].b == 1 && bp.back().p().align == 2,
        "word: el estilo, la lista, la negrita y la alineación de vuelta");
    chk(raw.find("<w:tbl>") != std::string::npos && back.body.size() == 3 && back.body[1].kind == 1 && back.body[1].t.rows.size() == 2, "word: la tabla");
    // otra vuelta: lo que no se toca sigue igual
    chk(write_docx(back) == write_docx(back), "word: guardar dos veces da lo mismo");
    // el presupuesto de la obra en Word
    Docx pd;
    docx_from_budget(pd, b);
    std::string all = docx_text(pd);
    chk(all.find(b.get(b.root)->name) != std::string::npos && all.find(tx::DOCX_PEM) != std::string::npos && all.find(number(b.total(b.root))) != std::string::npos,
        "word: el presupuesto de la obra");
    Docx pb3;
    chk(read_docx(write_docx(pd), pb3, e) && docx_text(pb3) == all, "word: el presupuesto de vuelta");
    write_file(tmp + "/presupuesto.docx", write_docx(pd));
    chk(!read_docx("no es un Word", back, e) && e == tx::ERR_DOCX, "word: un archivo que no lo es");
    chk(!read_doc("no es un Word", back, e), "word 97: un archivo que no lo es");
  }
  if (!f) std::printf("selftest ok\n");
  return f ? 1 : 0;
}


}  // namespace pb

// ============================================================ el aspecto
namespace pb {

// ---- tema claro y oscuro
struct Theme {
  bool dark = false;
  Fl_Color win, card, border, ink, ink2, muted, hover, sel, accent, link, head, headink, alt, input, total;
};
inline Theme& T() {
  static Theme t;
  return t;
}
inline void set_theme(bool dark) {
  Theme& t = T();
  t.dark = dark;
  if (!dark) {
    t.win = 0xf3f4f600; t.card = 0xffffff00; t.border = 0xdfe3e800; t.ink = 0x1f232800; t.ink2 = 0x3b414900;
    t.muted = 0x6b728000; t.hover = 0xf1f3f600; t.sel = 0xe9f0fb00; t.accent = 0x1f6feb00; t.link = 0x1a66d200;
    t.head = 0x1c243100; t.headink = 0xf5f7fa00; t.alt = 0xfafbfc00; t.input = 0xffffff00; t.total = 0xf6f8fa00;
  } else {
    t.win = 0x14171c00; t.card = 0x1e232a00; t.border = 0x30363d00; t.ink = 0xe6edf300; t.ink2 = 0xc9d1d900;
    t.muted = 0x8b949e00; t.hover = 0x262c3400; t.sel = 0x1f304800; t.accent = 0x4493f800; t.link = 0x58a6ff00;
    t.head = 0x0b0f1400; t.headink = 0xf0f3f600; t.alt = 0x21272e00; t.input = 0x161b2200; t.total = 0x242a3200;
  }
}
inline void rgb(Fl_Color c, uchar& r, uchar& g, uchar& b) { Fl::get_color(c, r, g, b); }
inline Fl_Color mix(Fl_Color a, Fl_Color b, float t) { return fl_color_average(b, a, t); }

inline Fl_Color kind_color(Kind k) {
  static const Fl_Color c[K_COUNT] = {0x33415500, 0x2563eb00, 0x0f766e00, 0x16a34a00, 0xea580c00, 0xca8a0400, 0x7c3aed00, 0x64748b00, 0x94a3b800};
  return c[k];
}
inline const char* kind_badge(Kind k) {
  static const char* const b[K_COUNT] = {tx::KB_ROOT, tx::KB_CHAPTER, tx::KB_ITEM, tx::KB_MATERIAL, tx::KB_LABOR, tx::KB_EQUIP, tx::KB_SUB, tx::KB_PCT, tx::KB_OTHER};
  return b[k];
}
inline Fl_Color nat_color(int n) {
  static const Fl_Color c[N_COUNT] = {0x16a34a00, 0xea580c00, 0xca8a0400, 0x7c3aed00, 0x64748b00, 0x94a3b800, 0x0f766e00, 0x2563eb00};
  return c[n];
}
inline const char* nat_name(int n) {
  static const char* const v[N_COUNT] = {tx::CAT_MATERIAL, tx::CAT_LABOR, tx::CAT_EQUIP, tx::CAT_SUB, tx::CAT_PCT, tx::CAT_OTHER, tx::CAT_UNDEC, tx::CAT_CI};
  return v[n];
}
// Texto recortado con «…» si no cabe.
inline std::string fit(const std::string& s, int w) {
  if (w <= 8) return "";
  if ((int)fl_width(s.c_str()) <= w) return s;
  std::string o = s;
  // Se quita un carácter entero cada vez (sus bytes de UTF-8 juntos).
  while (!o.empty() && (int)fl_width((o + "…").c_str()) > w) {
    size_t i = o.size() - 1;
    while (i > 0 && ((unsigned char)o[i] & 0xC0) == 0x80) i--;
    o.erase(i);
  }
  return o + "…";
}
inline std::string money(double v, const std::string& cur) { return number(v) + (cur == "EUR" ? " €" : " " + cur); }
// La insignia de la naturaleza (CAP, PART, MAT, MO…).
inline void badge(int x, int y, int w, int h, Kind k) {
  fl_color(mix(T().card, kind_color(k), T().dark ? 0.35f : 0.16f));
  fl_rounded_rectf(x, y, w, h, 4);
  fl_color(T().dark ? mix(kind_color(k), FL_WHITE, 0.35f) : kind_color(k));
  fl_font(FL_HELVETICA_BOLD, 10);
  fl_draw(kind_badge(k), x, y, w, h, FL_ALIGN_CENTER);
}
// El icono de cada naturaleza en el árbol, como en Odoo: el capítulo, cuatro
// cuadros verdes; la partida, una lista amarilla; el material, una «m».
inline void kind_glyph(Kind k, int x, int y) {
  static const Fl_Color c[K_COUNT] = {0x2563eb00, 0x22a34a00, 0xe0a10000, 0xb4780500, 0xea580c00, 0x0e7c9000, 0x7c3aed00, 0x64748b00, 0x94a3b800};
  Fl_Color col = T().dark ? mix(c[k], FL_WHITE, 0.22f) : c[k];
  fl_color(col);
  switch (k) {
    case K_ROOT:   // un libro
      fl_rectf(x + 1, y + 1, 12, 12);
      fl_color(T().card); fl_rectf(x + 4, y + 4, 7, 2); fl_rectf(x + 4, y + 8, 5, 2);
      break;
    case K_CHAPTER:
      fl_rectf(x, y, 6, 6); fl_rectf(x + 8, y, 6, 6); fl_rectf(x, y + 8, 6, 6); fl_rectf(x + 8, y + 8, 6, 6);
      break;
    case K_ITEM:
      for (int r = 0; r < 3; r++) { fl_rectf(x, y + r * 5, 4, 4); fl_rectf(x + 5, y + r * 5, 9, 4); }
      break;
    case K_MATERIAL:
      fl_font(FL_TIMES_BOLD_ITALIC, 17);
      fl_draw("m", x - 1, y + 12);
      break;
    case K_LABOR:   // una persona
      fl_pie(x + 4, y, 6, 6, 0, 360);
      fl_pie(x + 1, y + 7, 12, 12, 0, 180);
      break;
    case K_EQUIP:   // una rueda dentada
      fl_rectf(x + 6, y, 2, 14); fl_rectf(x, y + 6, 14, 2);
      fl_pie(x + 2, y + 2, 10, 10, 0, 360);
      fl_color(T().card); fl_pie(x + 5, y + 5, 4, 4, 0, 360);
      break;
    case K_SUB:
      fl_rounded_rectf(x, y + 1, 14, 12, 2);
      fl_color(FL_WHITE); fl_font(FL_HELVETICA_BOLD, 10); fl_draw("S", x, y + 1, 14, 12, FL_ALIGN_CENTER);
      break;
    case K_PCT:
      fl_font(FL_HELVETICA_BOLD, 13); fl_draw("%", x, y, 14, 14, FL_ALIGN_CENTER);
      break;
    default:
      fl_pie(x + 3, y + 3, 8, 8, 0, 360);
      break;
  }
}
inline void checkbox(int x, int y, bool on, bool partial = false) {
  fl_color(on || partial ? T().accent : T().card);
  fl_rounded_rectf(x, y, 15, 15, 3);
  fl_color(on || partial ? T().accent : mix(T().border, T().muted, 0.3f));
  fl_rounded_rect(x, y, 15, 15, 3);
  if (on) {
    fl_color(FL_WHITE);
    fl_line_style(FL_SOLID | FL_CAP_ROUND | FL_JOIN_ROUND, 2);
    fl_line(x + 4, y + 8, x + 6, y + 11, x + 11, y + 4);
    fl_line_style(0);
  } else if (partial) {
    fl_color(FL_WHITE);
    fl_rectf(x + 4, y + 7, 7, 2);
  }
}
inline void chevron(int x, int y, bool open, Fl_Color c) {
  fl_color(c);
  fl_line_style(FL_SOLID | FL_CAP_ROUND | FL_JOIN_ROUND, 2);
  if (open) fl_line(x - 4, y - 2, x, y + 2, x + 4, y - 2);
  else fl_line(x - 2, y - 4, x + 2, y, x - 2, y + 4);
  fl_line_style(0);
}

// ---- iconos dibujados en código (en una rejilla de 24 × 24)
enum Icon {
  I_NEW, I_OPEN, I_SAVE, I_SAVEAS, I_IMPORT, I_EXPORT, I_XLSX, I_SAMPLE, I_UNDO, I_REDO, I_CHAPTER, I_SUBCHAPTER, I_ITEM,
  I_DUP, I_COPY, I_PASTE, I_DELETE, I_UP, I_DOWN, I_MARGIN, I_RECALC, I_MATERIAL, I_LABOR, I_EQUIP, I_SUB, I_PCT,
  I_BANK, I_ADJUST, I_MLINE, I_MSUB, I_MDEL, I_BUDGET, I_SUMMARY, I_EXPAND, I_COLLAPSE, I_PANEL, I_THEME, I_SETTINGS,
  I_COMPARE, I_COPYTO, I_SEARCH, I_LINK, I_CUBE, I_CLOSE, I_PLUS, I_FILTER, I_FOLD_L, I_FOLD_R, I_BACK, I_LOCK, I_KEY,
  I_GANTT, I_CALENDAR, I_CRIT, I_BASELINE, I_STATUS, I_PROGRESS, I_LEVEL, I_MINUS, I_PRINT, I_APU, I_TOOL, I_PREFS, I_CERT, I_AI, I_CHAT, I_IDEA, I_WRITE,
  I_IMAGE, I_ROT_L, I_ROT_R, I_FLIP_H, I_FLIP_V, I_CROP, I_RESIZE, I_ZOOM_IN, I_ZOOM_OUT, I_FIT, I_PDF, I_WORD, I_BOLD, I_ITALIC, I_UNDERLINE, I_PARA, I_H1, I_H2, I_AL_L, I_AL_C, I_AL_R, I_AL_J, I_BULLETS, I_NUMBERS, I_TABLE, I_COUNT
};
inline void icon(int id, int x0, int y0, int s, Fl_Color c, Fl_Color c2 = 0) {
  if (!c2) c2 = c;
  double k = s / 24.0;
  auto X = [&](double v) { return (int)std::lround(x0 + v * k); };
  auto Y = [&](double v) { return (int)std::lround(y0 + v * k); };
  auto S = [&](double v) { return std::max(1, (int)std::lround(v * k)); };
  auto pen = [&](Fl_Color col, double w = 1.7) {
    fl_color(col);
    fl_line_style(FL_SOLID | FL_CAP_ROUND | FL_JOIN_ROUND, std::max(1, (int)std::lround(w * k)));
  };
  auto L = [&](double a, double b, double cc, double d) { fl_line(X(a), Y(b), X(cc), Y(d)); };
  auto R = [&](double a, double b, double w, double h, double r = 2) { fl_rounded_rect(X(a), Y(b), S(w), S(h), S(r)); };
  auto RF = [&](double a, double b, double w, double h, double r = 2) { fl_rounded_rectf(X(a), Y(b), S(w), S(h), S(r)); };
  auto CIRC = [&](double cx, double cy, double r) { fl_arc(X(cx - r), Y(cy - r), S(2 * r), S(2 * r), 0, 360); };
  auto DISC = [&](double cx, double cy, double r) { fl_pie(X(cx - r), Y(cy - r), S(2 * r), S(2 * r), 0, 360); };
  auto arrow_down = [&](double cx, double top, double bot) { L(cx, top, cx, bot); L(cx - 4, bot - 4, cx, bot); L(cx + 4, bot - 4, cx, bot); };
  auto arrow_up = [&](double cx, double top, double bot) { L(cx, bot, cx, top); L(cx - 4, top + 4, cx, top); L(cx + 4, top + 4, cx, top); };
  auto doc = [&](double a, double b, double w, double h) {
    fl_begin_line();
    fl_vertex(X(a), Y(b));
    fl_vertex(X(a + w - 5), Y(b));
    fl_vertex(X(a + w), Y(b + 5));
    fl_vertex(X(a + w), Y(b + h));
    fl_vertex(X(a), Y(b + h));
    fl_vertex(X(a), Y(b));
    fl_end_line();
    L(a + w - 5, b, a + w - 5, b + 5);
    L(a + w - 5, b + 5, a + w, b + 5);
  };
  switch (id) {
    case I_NEW: pen(c); doc(5, 2.5, 14, 19); pen(c2); L(12, 10, 12, 17); L(8.5, 13.5, 15.5, 13.5); break;
    case I_OPEN:
      pen(c);
      fl_begin_line(); fl_vertex(X(3), Y(19)); fl_vertex(X(3), Y(5)); fl_vertex(X(9), Y(5)); fl_vertex(X(11), Y(7)); fl_vertex(X(19), Y(7)); fl_vertex(X(19), Y(10)); fl_end_line();
      pen(c2);
      fl_begin_line(); fl_vertex(X(3), Y(19)); fl_vertex(X(6), Y(11)); fl_vertex(X(22), Y(11)); fl_vertex(X(19), Y(19)); fl_vertex(X(3), Y(19)); fl_end_line();
      break;
    case I_SAVE: case I_SAVEAS:
      pen(c); R(3.5, 3.5, 17, 17, 2); pen(c2); R(7.5, 3.5, 9, 6, 1); R(7, 13, 10, 7.5, 1);
      if (id == I_SAVEAS) { pen(c2, 2); L(15, 21, 21, 15); }
      break;
    case I_IMPORT: pen(c); R(3.5, 12, 17, 9, 2); pen(c2, 2); arrow_down(12, 2.5, 15.5); break;
    case I_EXPORT: pen(c); R(3.5, 12, 17, 9, 2); pen(c2, 2); arrow_up(12, 2.5, 15.5); break;
    case I_XLSX:
      pen(c); R(3.5, 3.5, 17, 17, 2); L(3.5, 9, 20.5, 9); L(3.5, 14.5, 20.5, 14.5); L(10, 3.5, 10, 20.5);
      fl_color(c2); RF(10.6, 9.6, 9.3, 4.3, 0);
      break;
    case I_SAMPLE:
      pen(c); fl_begin_line(); fl_vertex(X(3), Y(20)); fl_vertex(X(3), Y(10)); fl_vertex(X(12), Y(3.5)); fl_vertex(X(21), Y(10)); fl_vertex(X(21), Y(20)); fl_vertex(X(3), Y(20)); fl_end_line();
      pen(c2); R(9.5, 13, 5, 7, 1);
      break;
    case I_UNDO: case I_REDO: {
      pen(c, 2);
      bool u = id == I_UNDO;
      fl_arc(X(5), Y(7), S(15), S(13), u ? 270.0 : -90.0, u ? 450.0 : 90.0);
      double ax = u ? 6 : 18;
      L(ax, 7.5, ax + (u ? 4.5 : -4.5), 3.5);
      L(ax, 7.5, ax + (u ? 4.5 : -4.5), 11.5);
      fl_begin_line(); fl_vertex(X(u ? 12.5 : 11.5), Y(7.5)); fl_vertex(X(ax), Y(7.5)); fl_end_line();
      break;
    }
    case I_CHAPTER:
      pen(c); fl_begin_line(); fl_vertex(X(3), Y(19)); fl_vertex(X(3), Y(5)); fl_vertex(X(9), Y(5)); fl_vertex(X(11), Y(7)); fl_vertex(X(21), Y(7)); fl_vertex(X(21), Y(19)); fl_vertex(X(3), Y(19)); fl_end_line();
      pen(c2, 2); L(12, 10, 12, 16.5); L(8.75, 13.25, 15.25, 13.25);
      break;
    case I_SUBCHAPTER:
      pen(c); R(3, 3.5, 10, 7, 1.5); R(9, 13.5, 12, 7, 1.5); L(6, 10.5, 6, 17); L(6, 17, 9, 17);
      pen(c2, 2); L(15, 15, 15, 19); L(13, 17, 17, 17);
      break;
    case I_ITEM:
      pen(c); R(3.5, 4, 17, 16, 2); L(7, 9, 17, 9); L(7, 12.5, 17, 12.5); L(7, 16, 13, 16);
      fl_color(c2); DISC(18, 17.5, 4); fl_color(FL_WHITE); fl_line_style(FL_SOLID | FL_CAP_ROUND, S(1.6)); L(18, 15.5, 18, 19.5); L(16, 17.5, 20, 17.5);
      break;
    case I_DUP: case I_COPY:
      pen(c); R(8, 8, 13, 13, 2); pen(c2); fl_begin_line(); fl_vertex(X(16), Y(4.5)); fl_vertex(X(16), Y(3.5)); fl_vertex(X(3.5), Y(3.5)); fl_vertex(X(3.5), Y(16)); fl_vertex(X(4.5), Y(16)); fl_end_line();
      if (id == I_DUP) { pen(c2, 1.8); L(14.5, 11.5, 14.5, 17.5); L(11.5, 14.5, 17.5, 14.5); }
      break;
    case I_PASTE:
      pen(c); R(4, 5, 16, 16.5, 2); pen(c2); RF(8.5, 2.5, 7, 4.5, 1.5); fl_color(c); L(8, 11.5, 16, 11.5); L(8, 15.5, 14, 15.5);
      break;
    case I_DELETE:
      pen(c); L(4, 6.5, 20, 6.5); fl_begin_line(); fl_vertex(X(6), Y(6.5)); fl_vertex(X(7.2), Y(20.5)); fl_vertex(X(16.8), Y(20.5)); fl_vertex(X(18), Y(6.5)); fl_end_line();
      L(9.5, 6.5, 9.5, 3.5); L(9.5, 3.5, 14.5, 3.5); L(14.5, 3.5, 14.5, 6.5); pen(c2); L(10, 10, 10, 17); L(14, 10, 14, 17);
      break;
    case I_UP: pen(c, 2.2); arrow_up(12, 4, 20); break;
    case I_DOWN: pen(c, 2.2); arrow_down(12, 4, 20); break;
    case I_MARGIN:
      pen(c); CIRC(12, 12, 9); pen(c2, 2); L(8.5, 15.5, 15.5, 8.5); fl_color(c2); DISC(9, 9, 1.6); DISC(15, 15, 1.6);
      break;
    case I_RECALC:
      pen(c); R(5, 3, 14, 18, 2); fl_color(c2); RF(7.5, 5.5, 9, 4, 1);
      fl_color(c); for (int r = 0; r < 3; r++) for (int q = 0; q < 3; q++) RF(7.5 + q * 3.3, 11.5 + r * 2.9, 2.2, 1.8, 0.5);
      break;
    case I_MATERIAL:
      fl_color(c); RF(3, 13, 8.5, 5, 1); RF(12.5, 13, 8.5, 5, 1); fl_color(c2); RF(7.5, 7, 8.5, 5, 1); fl_color(c); RF(5, 19, 14, 2.5, 1);
      break;
    case I_LABOR:
      pen(c); fl_arc(X(6), Y(4), S(12), S(11), 0, 180); L(4, 10, 20, 10); fl_color(c2); RF(10.5, 3.5, 3, 4, 1);
      pen(c); fl_arc(X(7.5), Y(10), S(9), S(8), 180, 360); L(5, 21, 19, 21); fl_arc(X(5), Y(16), S(14), S(10), 0, 180);
      break;
    case I_EQUIP:
      pen(c); R(3, 11, 11, 6, 1.5); fl_begin_line(); fl_vertex(X(14), Y(17)); fl_vertex(X(14), Y(8)); fl_vertex(X(18), Y(8)); fl_vertex(X(21), Y(12)); fl_vertex(X(21), Y(17)); fl_end_line();
      fl_color(c2); DISC(7, 18.5, 2.5); DISC(17.5, 18.5, 2.5);
      break;
    case I_SUB:
      pen(c); R(3, 7.5, 18, 12.5, 2); L(9, 7.5, 9, 4.5); L(9, 4.5, 15, 4.5); L(15, 4.5, 15, 7.5); pen(c2, 2); L(3, 12.5, 21, 12.5); fl_color(c2); RF(10.5, 11, 3, 3.5, 0.8);
      break;
    case I_PCT:
      pen(c, 2); L(6, 18, 18, 6); fl_color(c2); pen(c2, 1.8); CIRC(7, 7, 2.6); CIRC(17, 17, 2.6);
      break;
    case I_BANK:
      pen(c); fl_begin_line(); fl_vertex(X(3), Y(9)); fl_vertex(X(12), Y(3.5)); fl_vertex(X(21), Y(9)); fl_vertex(X(3), Y(9)); fl_end_line(); L(3, 20, 21, 20);
      pen(c2, 2); L(6.5, 11.5, 6.5, 17.5); L(12, 11.5, 12, 17.5); L(17.5, 11.5, 17.5, 17.5);
      break;
    case I_ADJUST:
      pen(c); L(4, 7, 20, 7); L(4, 12, 20, 12); L(4, 17, 20, 17); fl_color(c2); DISC(9, 7, 2.4); DISC(16, 12, 2.4); DISC(7, 17, 2.4);
      break;
    case I_MLINE: case I_MSUB: case I_MDEL:
      pen(c); R(3, 4, 18, 16, 1.5); L(3, 9, 21, 9); L(9, 9, 9, 20);
      pen(c2, 2);
      if (id == I_MLINE) { L(15, 12, 15, 18); L(12, 15, 18, 15); }
      else if (id == I_MSUB) { L(12, 13, 18, 13); L(12, 16.5, 18, 16.5); }
      else { L(12.5, 12.5, 17.5, 17.5); L(17.5, 12.5, 12.5, 17.5); }
      break;
    case I_BUDGET:
      pen(c); R(3.5, 3.5, 17, 17, 2); L(3.5, 8.5, 20.5, 8.5); pen(c2); L(7, 12, 17, 12); L(7, 15.5, 17, 15.5); L(7, 19, 12, 19);
      break;
    case I_SUMMARY:
      fl_color(c2); RF(4, 13, 4, 7, 1); fl_color(c); RF(10, 8, 4, 12, 1); fl_color(c2); RF(16, 4, 4, 16, 1);
      break;
    case I_EXPAND: case I_COLLAPSE:
      pen(c); L(4, 5, 20, 5); L(4, 19, 20, 19); pen(c2, 2);
      if (id == I_EXPAND) { L(8, 10, 12, 14); L(12, 14, 16, 10); } else { L(8, 14, 12, 10); L(12, 10, 16, 14); }
      break;
    case I_PANEL: pen(c); R(3, 4, 18, 16, 2); fl_color(c2); RF(14, 4.5, 6.5, 15, 1.5); break;
    case I_THEME:
      fl_color(c); fl_pie(X(4), Y(4), S(16), S(16), 90, 270); pen(c, 1.7); CIRC(12, 12, 8);
      break;
    case I_SETTINGS:
      pen(c, 1.8); CIRC(12, 12, 3);
      for (int a = 0; a < 8; a++) { double r = a * 3.14159265358979 / 4; L(12 + 6 * std::cos(r), 12 + 6 * std::sin(r), 12 + 9 * std::cos(r), 12 + 9 * std::sin(r)); }
      pen(c2, 1.5); CIRC(12, 12, 6);
      break;
    case I_COMPARE:
      pen(c); R(2.5, 4, 8.5, 16, 1.5); R(13, 4, 8.5, 16, 1.5); pen(c2, 1.8); L(9, 12, 15, 12); L(13, 10, 15, 12); L(13, 14, 15, 12);
      break;
    case I_COPYTO:
      pen(c); R(3, 5, 9, 14, 1.5); pen(c2, 2); L(10, 12, 21, 12); L(17, 8, 21, 12); L(17, 16, 21, 12);
      break;
    case I_SEARCH: pen(c, 1.8); CIRC(10.5, 10.5, 6); L(15, 15, 20, 20); break;
    case I_LINK:
      pen(c, 1.8); fl_arc(X(3), Y(8), S(10), S(8), 90, 270); fl_arc(X(11), Y(8), S(10), S(8), -90, 90); L(8, 8, 10, 8); L(8, 16, 10, 16); L(14, 8, 16, 8); L(14, 16, 16, 16); pen(c2, 1.8); L(9, 12, 15, 12);
      break;
    case I_CUBE:
      pen(c); fl_begin_line(); fl_vertex(X(12), Y(3)); fl_vertex(X(20), Y(7.5)); fl_vertex(X(20), Y(16.5)); fl_vertex(X(12), Y(21)); fl_vertex(X(4), Y(16.5)); fl_vertex(X(4), Y(7.5)); fl_vertex(X(12), Y(3)); fl_end_line();
      pen(c2); L(4, 7.5, 12, 12); L(20, 7.5, 12, 12); L(12, 12, 12, 21);
      break;
    case I_CLOSE: pen(c, 1.6); L(7, 7, 17, 17); L(17, 7, 7, 17); break;
    case I_PLUS: pen(c, 1.8); L(12, 5, 12, 19); L(5, 12, 19, 12); break;
    case I_MINUS: pen(c, 1.8); L(5, 12, 19, 12); break;
    // La programación: barras de Gantt, calendario, ruta crítica, línea base…
    case I_GANTT:
      pen(c, 1.4); L(3.5, 3.5, 3.5, 20.5); L(3.5, 20.5, 20.5, 20.5);
      fl_color(c); RF(6, 5, 8, 3.5, 1); RF(9, 10, 9, 3.5, 1); fl_color(c2); RF(13, 15, 7, 3.5, 1);
      break;
    case I_CALENDAR:
      pen(c); R(3.5, 5, 17, 15, 2); L(3.5, 9.5, 20.5, 9.5); L(8, 3, 8, 6.5); L(16, 3, 16, 6.5);
      fl_color(c2); for (int r = 0; r < 2; r++) for (int q = 0; q < 3; q++) RF(6.5 + q * 4, 11.5 + r * 4, 2.6, 2.4, 0.5);
      break;
    case I_CRIT:
      pen(c, 1.4); fl_color(c); RF(3, 4, 7, 3.5, 1); RF(10, 10, 6, 3.5, 1); RF(15, 16, 6, 3.5, 1);
      pen(c2, 1.6); L(10, 6, 12, 6); L(12, 6, 12, 10); L(16, 12, 17.5, 12); L(17.5, 12, 17.5, 16);
      break;
    case I_BASELINE:
      fl_color(c); RF(4, 6, 14, 4.5, 1); RF(7, 13, 13, 4.5, 1);
      fl_color(c2); RF(4, 11, 12, 1.6, 0.5); RF(7, 18, 11, 1.6, 0.5);
      break;
    case I_STATUS:
      pen(c, 1.4); fl_color(c); RF(3, 6, 10, 3.5, 1); RF(8, 13, 12, 3.5, 1);
      pen(c2, 2); for (double y = 3; y < 21; y += 4) L(14, y, 14, y + 2.2);
      break;
    case I_PROGRESS:
      pen(c); R(3, 8, 18, 8, 2); fl_color(c2); RF(4.5, 9.5, 9, 5, 1);
      pen(c, 1.6); L(17, 4, 17, 7); L(15.5, 5.5, 17, 7); L(18.5, 5.5, 17, 7);
      break;
    case I_LEVEL:
      fl_color(c); RF(4, 13, 3.5, 7, 0.5); RF(8.5, 9, 3.5, 11, 0.5); RF(13, 11, 3.5, 9, 0.5); RF(17.5, 14, 3.5, 6, 0.5);
      pen(c2, 1.8); for (double x = 3; x < 22; x += 4) L(x, 7, x + 2.2, 7);
      break;
    // Imprimir: la impresora con su hoja.
    case I_PRINT:
      pen(c); R(7, 3.5, 10, 5.5, 1); R(3.5, 9, 17, 8, 2);
      fl_color(c2); RF(7, 13.5, 10, 7, 0.5); pen(c); L(9, 16.5, 15, 16.5); L(9, 18.5, 13, 18.5);
      break;
    // El APU: una hoja con sus grupos y el precio unitario abajo.
    case I_APU:
      pen(c); R(4.5, 3, 15, 18, 2);
      fl_color(c2); RF(7, 5.8, 10, 2.6, 0.5);
      pen(c); L(7, 11, 17, 11); L(7, 13.5, 17, 13.5);
      pen(c2, 2); L(11, 17.5, 17, 17.5);
      break;
    // La IA: dos destellos (una estrella de cuatro puntas grande y otra pequeña).
    case I_AI: {
      auto star = [&](double cx, double cy, double r, double in, Fl_Color col) {
        fl_color(col);
        fl_begin_polygon();
        for (int i = 0; i < 8; i++) {
          double a = i * 0.7853981633974483 - 1.5707963267948966, rr = i % 2 ? in : r;
          fl_vertex(x0 + (cx + rr * std::cos(a)) * k, y0 + (cy + rr * std::sin(a)) * k);
        }
        fl_end_polygon();
      };
      star(10.5, 13, 8.5, 2.4, c);
      star(18.5, 5.5, 4, 1.2, c2);
      break;
    }
    // El chat: un globo de diálogo con sus líneas.
    case I_CHAT:
      pen(c); R(3.5, 4, 17, 12.5, 3); L(7.5, 16.5, 6.5, 20.5); L(6.5, 20.5, 11.5, 16.5);
      pen(c2); L(7.5, 8.5, 16.5, 8.5); L(7.5, 12, 13.5, 12);
      break;
    // Una idea: la bombilla.
    case I_IDEA:
      pen(c); CIRC(12, 10, 6); L(9.5, 16, 9.5, 18.5); L(14.5, 16, 14.5, 18.5);
      pen(c2); L(9.5, 18.5, 14.5, 18.5); L(10.5, 21, 13.5, 21); L(12, 7, 12, 11);
      break;
    // Redactar: una hoja y un lápiz.
    case I_WRITE:
      pen(c); doc(4, 2.5, 13, 18); L(7, 8, 13, 8); L(7, 11.5, 11, 11.5);
      pen(c2, 2); L(12, 19, 20.5, 10.5); L(20.5, 10.5, 22, 12); L(22, 12, 13.5, 20.5); L(13.5, 20.5, 11.5, 21); L(11.5, 21, 12, 19);
      break;
    // Las imágenes: una foto con su montaña y su sol; girar, voltear, recortar, tamaño y zoom.
    case I_IMAGE:
      pen(c); R(3, 4.5, 18, 15, 2);
      pen(c2); fl_begin_line(); fl_vertex(X(4), Y(17.5)); fl_vertex(X(9.5), Y(11.5)); fl_vertex(X(13), Y(15)); fl_vertex(X(15.5), Y(12.5)); fl_vertex(X(20), Y(17.5)); fl_end_line();
      fl_color(c2); DISC(15.5, 8.5, 1.8);
      break;
    // Un PDF: la hoja con su esquina doblada y una banda con «PDF».
    case I_PDF: {
      pen(c); doc(5, 2.5, 14, 19);
      fl_color(c2 == c ? (Fl_Color)0xdc262600 : c2); RF(2.5, 11, 15, 7.5, 1.2);
      fl_color(FL_WHITE);
      fl_font(FL_HELVETICA_BOLD, std::max(5, S(5.6)));
      fl_draw("PDF", X(2.5), Y(11), S(15), S(7.5), FL_ALIGN_CENTER);
      break;
    }
    // Word: la hoja con una banda azul y una «W».
    case I_WORD: {
      pen(c); doc(5, 2.5, 14, 19);
      fl_color(c2 == c ? (Fl_Color)0x2563eb00 : c2); RF(2.5, 11, 15, 7.5, 1.2);
      fl_color(FL_WHITE);
      fl_font(FL_HELVETICA_BOLD, std::max(5, S(6.5)));
      fl_draw("W", X(2.5), Y(11), S(15), S(7.5), FL_ALIGN_CENTER);
      break;
    }
    // El formato del texto: B, I, U, ¶ y los títulos, dibujados con letras.
    case I_BOLD: case I_ITALIC: case I_UNDERLINE: case I_PARA: case I_H1: case I_H2: {
      const char* t = id == I_BOLD ? "B" : id == I_ITALIC ? "I" : id == I_UNDERLINE ? "U" : id == I_PARA ? "\xC2\xB6" : id == I_H1 ? "T1" : "T2";
      Fl_Font f = id == I_BOLD || id == I_H1 || id == I_H2 ? FL_TIMES_BOLD : id == I_ITALIC ? FL_TIMES_BOLD_ITALIC : FL_TIMES;
      fl_color(c);
      fl_font(f, std::max(6, S(id == I_H1 || id == I_H2 ? 14 : 18)));
      fl_draw(t, X(1), Y(1), S(22), S(id == I_UNDERLINE ? 18 : 22), FL_ALIGN_CENTER);
      if (id == I_UNDERLINE) { pen(c2, 1.8); L(7, 20.5, 17, 20.5); }
      if (id == I_H1 || id == I_H2) { pen(c2, 1.6); L(4, 19.5, 20, 19.5); }
      break;
    }
    // Alinear: cuatro líneas de largos distintos.
    case I_AL_L: case I_AL_C: case I_AL_R: case I_AL_J: {
      pen(c, 1.8);
      double ws[4] = {16, 11, 16, 9};
      for (int k = 0; k < 4; k++) {
        double w = id == I_AL_J ? 16 : ws[k], x0 = id == I_AL_L || id == I_AL_J ? 4 : id == I_AL_R ? 20 - w : 12 - w / 2;
        if (k == 1) pen(c2, 1.8);
        else pen(c, 1.8);
        L(x0, 5 + k * 4.5, x0 + w, 5 + k * 4.5);
      }
      break;
    }
    // Listas: viñetas o números a la izquierda de tres líneas.
    case I_BULLETS: case I_NUMBERS:
      for (int k = 0; k < 3; k++) {
        double yy = 6 + k * 6;
        if (id == I_BULLETS) { fl_color(c2); DISC(5, yy, 1.6); }
        else { fl_color(c2); fl_font(FL_HELVETICA_BOLD, std::max(5, S(6))); fl_draw(std::to_string(k + 1).c_str(), X(2.5), Y(yy + 2.2)); }
        pen(c, 1.8); L(9, yy, 21, yy);
      }
      break;
    // Una tabla: el marco, su cabecera y sus líneas.
    case I_TABLE:
      fl_color(c2); RF(3, 4, 18, 5, 1);
      pen(c); R(3, 4, 18, 16, 1.5); L(3, 9, 21, 9); L(3, 14.5, 21, 14.5); L(9, 4, 9, 20); L(15, 4, 15, 20);
      break;
    case I_ROT_L: case I_ROT_R: {
      bool l = id == I_ROT_L;
      pen(c); R(l ? 9 : 3, 9, 12, 12, 1.5);
      pen(c2, 1.8);
      fl_arc(X(l ? 3.5 : 8.5), Y(3), S(12), S(12), l ? 90.0 : 0.0, l ? 180.0 : 90.0);
      double ax = l ? 9.5 : 14.5;
      L(ax, 3, ax + (l ? 3 : -3), 1.2); L(ax, 3, ax + (l ? 3 : -3), 5.2);
      break;
    }
    case I_FLIP_H:
      pen(c, 1.4); L(12, 3, 12, 21);
      fl_color(c); fl_begin_polygon(); fl_vertex(X(10), Y(6)); fl_vertex(X(10), Y(18)); fl_vertex(X(3), Y(18)); fl_end_polygon();
      pen(c2); fl_begin_loop(); fl_vertex(X(14), Y(6)); fl_vertex(X(14), Y(18)); fl_vertex(X(21), Y(18)); fl_end_loop();
      break;
    case I_FLIP_V:
      pen(c, 1.4); L(3, 12, 21, 12);
      fl_color(c); fl_begin_polygon(); fl_vertex(X(6), Y(10)); fl_vertex(X(18), Y(10)); fl_vertex(X(18), Y(3)); fl_end_polygon();
      pen(c2); fl_begin_loop(); fl_vertex(X(6), Y(14)); fl_vertex(X(18), Y(14)); fl_vertex(X(18), Y(21)); fl_end_loop();
      break;
    case I_CROP:
      pen(c, 1.8); L(7, 2.5, 7, 17); L(7, 17, 21.5, 17); L(2.5, 7, 17, 7); L(17, 7, 17, 21.5);
      pen(c2, 1.4); R(9.5, 9.5, 5, 5, 0.5);
      break;
    case I_RESIZE:
      pen(c); R(3, 9, 12, 12, 1.5);
      pen(c2, 1.8); L(11, 13, 20.5, 3.5); L(14, 3.5, 20.5, 3.5); L(20.5, 3.5, 20.5, 10);
      break;
    case I_ZOOM_IN: case I_ZOOM_OUT:
      pen(c, 1.8); CIRC(10.5, 10.5, 6.5); L(15.5, 15.5, 20.5, 20.5);
      pen(c2, 1.8); L(7.5, 10.5, 13.5, 10.5);
      if (id == I_ZOOM_IN) L(10.5, 7.5, 10.5, 13.5);
      break;
    case I_FIT:
      pen(c); R(5.5, 7, 13, 10, 1.5);
      pen(c2, 1.8); L(3, 3, 3, 7.5); L(3, 3, 7.5, 3); L(21, 3, 16.5, 3); L(21, 3, 21, 7.5); L(3, 21, 3, 16.5); L(3, 21, 7.5, 21); L(21, 21, 16.5, 21); L(21, 21, 21, 16.5);
      break;
    // La certificación: una hoja con su marca de visto bueno.
    case I_CERT:
      pen(c); R(4.5, 3, 15, 18, 2); L(7.5, 7.5, 16.5, 7.5); L(7.5, 10.5, 13, 10.5);
      pen(c2, 2.2); L(8.5, 15.5, 11, 18); L(11, 18, 16.5, 12.5);
      break;
    // Las preferencias: tres reguladores.
    case I_PREFS:
      pen(c, 1.8); L(4, 7, 20, 7); L(4, 12, 20, 12); L(4, 17, 20, 17);
      fl_color(c2); DISC(9, 7, 2.3); DISC(15.5, 12, 2.3); DISC(7, 17, 2.3);
      break;
    // La herramienta menor: un martillo.
    case I_TOOL:
      pen(c, 2.2); L(13.5, 9.5, 5.5, 19.5);
      fl_color(c2); fl_push_matrix(); fl_begin_polygon(); fl_vertex(X(10.5), Y(4)); fl_vertex(X(19.5), Y(8.5)); fl_vertex(X(17.5), Y(12.5)); fl_vertex(X(8.5), Y(8)); fl_end_polygon(); fl_pop_matrix();
      break;
    case I_FILTER:
      pen(c); fl_begin_line(); fl_vertex(X(4), Y(5)); fl_vertex(X(20), Y(5)); fl_vertex(X(14), Y(12)); fl_vertex(X(14), Y(19)); fl_vertex(X(10), Y(17)); fl_vertex(X(10), Y(12)); fl_vertex(X(4), Y(5)); fl_end_line();
      break;
    // Plegar un panel hacia el borde: un marco con su barra y una flecha.
    case I_FOLD_L: pen(c, 1.5); R(3, 4, 18, 16, 2); L(9, 4.5, 9, 19.5); pen(c, 1.8); L(16, 9, 13, 12); L(13, 12, 16, 15); break;
    case I_FOLD_R: pen(c, 1.5); R(3, 4, 18, 16, 2); L(15, 4.5, 15, 19.5); pen(c, 1.8); L(8, 9, 11, 12); L(11, 12, 8, 15); break;
    case I_LOCK:
      pen(c, 2); fl_begin_line(); fl_arc(X(12), Y(9.5), S(4.5), 0, 180); fl_end_line(); L(7.5, 9.5, 7.5, 11); L(16.5, 9.5, 16.5, 11);
      fl_color(c); RF(5, 11, 14, 10, 2); fl_color(c2 ? c2 : c); DISC(12, 15.5, 1.6);
      break;
    case I_KEY: pen(c, 2); CIRC(8, 12, 4); L(12, 12, 21, 12); L(18, 12, 18, 15.5); L(21, 12, 21, 15); break;
    // Subir un nivel: una flecha que vuelve hacia arriba.
    case I_BACK:
      pen(c, 2); L(9, 5, 4, 10); L(4, 10, 9, 15);
      fl_begin_line(); fl_vertex(X(4), Y(10)); fl_vertex(X(14), Y(10)); fl_vertex(X(17.5), Y(11)); fl_vertex(X(19.5), Y(14)); fl_vertex(X(19.5), Y(19)); fl_end_line();
      break;
    default: break;
  }
  fl_line_style(0);
}


// ---- la cinta al estilo de Office: pestañas arriba y botones con icono debajo
struct RButton {
  int icon, action;
  const char* label;
  Fl_Color color;
};
struct RTab {
  const char* label;
  std::vector<std::vector<RButton>> groups;
};
class Ribbon : public Fl_Widget {
public:
  std::vector<RTab> tabs;
  int cur = 1, hover_tab = -1, hover_btn = -1, pressed = -1;
  std::function<void(int)> on_action, on_tab;
  std::function<bool(int)> enabled, checked;
  struct Hit {
    int x, y, w, h, action;
  };
  std::vector<Hit> hits;
  std::vector<Hit> tab_hits;
  static const int TABS_H = 34;
  Ribbon(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  int bw(const RButton& b) {
    fl_font(FL_HELVETICA, 12);
    int w = 0;
    for (auto& part : split(b.label, '\n')) w = std::max(w, (int)fl_width(part.c_str()));
    return std::max(58, w + 18);
  }
  void layout() {
    hits.clear();
    tab_hits.clear();
    fl_font(FL_HELVETICA_BOLD, 13);
    int tx = x() + 14;
    for (size_t i = 0; i < tabs.size(); i++) {
      int w = (int)fl_width(tabs[i].label) + 26;
      tab_hits.push_back({tx, y(), w, TABS_H, (int)i});
      tx += w + 2;
    }
    if (cur < 0 || cur >= (int)tabs.size()) return;
    int bx = x() + 10, by = y() + TABS_H + 4, bh = h() - TABS_H - 8;
    for (auto& g : tabs[(size_t)cur].groups) {
      for (auto& b : g) {
        int w = bw(b);
        hits.push_back({bx, by, w, bh, b.action});
        bx += w + 2;
      }
      bx += 13;
    }
  }
  void draw() override {
    layout();
    const Theme& t = T();
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    // Las pestañas.
    for (auto& th : tab_hits) {
      bool on = th.action == cur, hov = th.action == hover_tab;
      if (hov && !on) {
        fl_color(t.hover);
        fl_rectf(th.x, th.y + 4, th.w, th.h - 6);
      }
      fl_font(on ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
      fl_color(on ? t.ink : t.ink2);
      fl_draw(tabs[(size_t)th.action].label, th.x, th.y, th.w, th.h, FL_ALIGN_CENTER);
      if (on) {
        fl_color(t.accent);
        fl_rectf(th.x + 10, th.y + th.h - 3, th.w - 20, 3);
      }
    }
    fl_color(t.border);
    fl_xyline(x(), y() + TABS_H, x() + w());
    fl_xyline(x(), y() + h() - 1, x() + w());
    // Los botones: el icono arriba y el texto debajo; una raya entre grupos.
    if (cur < 0 || cur >= (int)tabs.size()) return;
    size_t k = 0;
    int last_end = -1;
    for (auto& g : tabs[(size_t)cur].groups) {
      if (last_end > 0) {
        fl_color(t.border);
        fl_yxline(last_end + 7, y() + TABS_H + 12, y() + h() - 12);
      }
      for (auto& b : g) {
        const Hit& hb = hits[k++];
        bool en = !enabled || enabled(b.action), ck = checked && checked(b.action), hov = hb.action == hover_btn && en;
        if (ck || hov) {
          fl_color(ck ? t.sel : t.hover);
          fl_rounded_rectf(hb.x, hb.y, hb.w, hb.h, 5);
          if (ck) {
            fl_color(mix(t.sel, t.accent, 0.35f));
            fl_rounded_rect(hb.x, hb.y, hb.w, hb.h, 5);
          }
        }
        Fl_Color ic = en ? (t.dark ? mix(b.color, FL_WHITE, 0.25f) : b.color) : mix(t.card, t.muted, 0.45f);
        Fl_Color ink = en ? t.ink2 : mix(t.card, t.muted, 0.55f);
        icon(b.icon, hb.x + (hb.w - 26) / 2, hb.y + 4, 26, ink, ic);
        fl_font(FL_HELVETICA, 12);
        fl_color(ink);
        auto parts = split(b.label, '\n');
        int ly = hb.y + 34;
        for (auto& p : parts) {
          fl_draw(p.c_str(), hb.x, ly, hb.w, 15, FL_ALIGN_CENTER);
          ly += 14;
        }
        last_end = hb.x + hb.w;
      }
    }
  }
  int handle(int e) override {
    switch (e) {
      case FL_ENTER: case FL_MOVE: case FL_LEAVE: {
        int ht = -1, hb = -1;
        if (e != FL_LEAVE) {
          layout();
          for (auto& th : tab_hits)
            if (Fl::event_inside(th.x, th.y, th.w, th.h)) ht = th.action;
          for (auto& b : hits)
            if (Fl::event_inside(b.x, b.y, b.w, b.h)) hb = b.action;
        }
        if (ht != hover_tab || hb != hover_btn) {
          hover_tab = ht;
          hover_btn = hb;
          redraw();
        }
        return 1;
      }
      case FL_PUSH:
        layout();
        for (auto& th : tab_hits)
          if (Fl::event_inside(th.x, th.y, th.w, th.h)) {
            cur = th.action;
            redraw();
            if (on_tab) on_tab(cur);
            return 1;
          }
        for (auto& b : hits)
          if (Fl::event_inside(b.x, b.y, b.w, b.h)) {
            pressed = b.action;
            return 1;
          }
        return 1;
      case FL_RELEASE: {
        int a = pressed;
        pressed = -1;
        for (auto& b : hits)
          if (b.action == a && Fl::event_inside(b.x, b.y, b.w, b.h) && (!enabled || enabled(a)) && on_action) {
            on_action(a);
            break;
          }
        return 1;
      }
      default:
        return Fl_Widget::handle(e);
    }
  }
};

// ---- la barra de arriba (oscura): icono, título y el hueco del buscador
class Header : public Fl_Widget {
public:
  std::string title, user, lock_tip;
  std::function<void()> on_lock;   // el candado junto a las iniciales
  Header(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  bool over_lock() const {
    int lx = x() + w() - 78;
    return Fl::event_x() >= lx && Fl::event_x() < lx + 30 && Fl::event_y() >= y() && Fl::event_y() < y() + h();
  }
  int handle(int e) override {
    if (e == FL_PUSH && over_lock()) return 1;
    if (e == FL_RELEASE && over_lock() && on_lock) { on_lock(); return 1; }
    if (e == FL_ENTER || e == FL_MOVE) { tooltip(over_lock() ? lock_tip.c_str() : nullptr); return 1; }
    return Fl_Widget::handle(e);
  }
  void draw() override {
    fl_color(T().head);
    fl_rectf(x(), y(), w(), h());
    // El logo: un cubo azul.
    int cx = x() + 14, cy = y() + (h() - 22) / 2;
    fl_color(0x3b82f600);
    fl_polygon(cx + 11, cy, cx + 21, cy + 5, cx + 11, cy + 10, cx + 1, cy + 5);
    fl_color(0x1d4ed800);
    fl_polygon(cx + 1, cy + 5, cx + 11, cy + 10, cx + 11, cy + 22, cx + 1, cy + 16);
    fl_color(0x60a5fa00);
    fl_polygon(cx + 21, cy + 5, cx + 11, cy + 10, cx + 11, cy + 22, cx + 21, cy + 16);
    fl_font(FL_HELVETICA, 13);
    fl_color(T().headink);
    fl_draw(fit(title, w() / 2 - 300).c_str(), x() + 46, y(), w() / 2 - 290, h(), FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    // El candado (bloquear con PIN) y las iniciales del usuario, a la derecha.
    if (on_lock) icon(I_LOCK, x() + w() - 74, y() + (h() - 22) / 2, 22, 0xcbd5e100, T().head);
    if (!user.empty()) {
      int r = 13, ax = x() + w() - 40, ay = y() + h() / 2 - r;
      fl_color(0x2563eb00);
      fl_pie(ax, ay, 2 * r, 2 * r, 0, 360);
      fl_font(FL_HELVETICA_BOLD, 11);
      fl_color(FL_WHITE);
      fl_draw(user.c_str(), ax, ay, 2 * r, 2 * r, FL_ALIGN_CENTER);
    }
  }
};

// ---- las pestañas de los presupuestos abiertos (con × y +)
class DocTabs : public Fl_Widget {
public:
  std::vector<std::string> names;
  std::vector<bool> dirty;
  std::vector<int> icons;   // el icono de cada pestaña (presupuesto o libro de Excel)
  int cur = 0, hover = -1;
  std::function<void(int)> on_pick, on_close;
  std::function<void()> on_new;
  struct Hit {
    int x, w, close_x;
  };
  std::vector<Hit> hits;
  int plus_x = 0;
  DocTabs(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void layout() {
    hits.clear();
    fl_font(FL_HELVETICA, 12);
    int tx = x() + 10;
    for (auto& n : names) {
      int w = std::min(300, (int)fl_width(n.c_str()) + 70);
      hits.push_back({tx, w, tx + w - 24});
      tx += w + 4;
    }
    plus_x = tx + 4;
  }
  void draw() override {
    layout();
    const Theme& t = T();
    fl_color(t.win);
    fl_rectf(x(), y(), w(), h());
    fl_color(t.border);
    fl_xyline(x(), y() + h() - 1, x() + w());
    for (size_t i = 0; i < hits.size(); i++) {
      const Hit& hb = hits[i];
      bool on = (int)i == cur;
      if (on || (int)i == hover) {
        fl_color(on ? t.card : t.hover);
        fl_rectf(hb.x, y() + 4, hb.w, h() - 4);
        fl_color(t.border);
        if (on) {
          fl_yxline(hb.x, y() + 4, y() + h() - 1);
          fl_yxline(hb.x + hb.w, y() + 4, y() + h() - 1);
          fl_xyline(hb.x, y() + 4, hb.x + hb.w);
          fl_color(t.card);
          fl_xyline(hb.x + 1, y() + h() - 1, hb.x + hb.w - 1);
          fl_color(t.accent);
          fl_rectf(hb.x, y() + 4, hb.w + 1, 2);
        }
      }
      int ic = i < icons.size() ? icons[i] : (int)I_BUDGET;
      icon(ic, hb.x + 8, y() + (h() - 16) / 2 + 2, 16, ic == I_XLSX ? 0x16a34a00 : t.muted, t.accent);
      fl_font(on ? FL_HELVETICA_BOLD : FL_HELVETICA, 12);
      fl_color(on ? t.ink : t.ink2);
      std::string n = names[i] + (i < dirty.size() && dirty[i] ? "  •" : "");
      fl_draw(fit(n, hb.w - 58).c_str(), hb.x + 30, y() + 4, hb.w - 58, h() - 4, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      icon(I_CLOSE, hb.close_x, y() + (h() - 16) / 2 + 2, 16, t.muted);
    }
    icon(I_PLUS, plus_x, y() + (h() - 18) / 2 + 2, 18, t.ink2);
  }
  int handle(int e) override {
    if (e == FL_ENTER || e == FL_MOVE || e == FL_LEAVE) {
      layout();
      int hv = -1;
      for (size_t i = 0; i < hits.size(); i++)
        if (e != FL_LEAVE && Fl::event_x() >= hits[i].x && Fl::event_x() < hits[i].x + hits[i].w) hv = (int)i;
      if (hv != hover) { hover = hv; redraw(); }
      return 1;
    }
    if (e == FL_PUSH) {
      layout();
      int ex = Fl::event_x();
      for (size_t i = 0; i < hits.size(); i++) {
        if (ex < hits[i].x || ex >= hits[i].x + hits[i].w) continue;
        if (ex >= hits[i].close_x && on_close) on_close((int)i);
        else if (on_pick) on_pick((int)i);
        return 1;
      }
      if (ex >= plus_x && ex < plus_x + 22 && on_new) on_new();
      return 1;
    }
    return Fl_Widget::handle(e);
  }
};

// ---- un panel blanco con su título (y botones pequeños a la derecha)
class Panel : public Fl_Group {
public:
  std::string title, right;
  int head = 40;
  std::vector<int> icons;   // iconos de la cabecera (de derecha a izquierda)
  std::function<void(int)> on_icon;
  Panel(int x, int y, int w, int h) : Fl_Group(x, y, w, h) {
    box(FL_NO_BOX);
    end();
  }
  void draw() override {
    const Theme& t = T();
    if (damage() & ~FL_DAMAGE_CHILD) {
      fl_color(t.win);
      fl_rectf(x(), y(), w(), h());
      fl_color(t.card);
      fl_rounded_rectf(x(), y(), w(), h(), 6);
      fl_color(t.border);
      fl_rounded_rect(x(), y(), w(), h(), 6);
      if (head > 0) {
        fl_font(FL_HELVETICA_BOLD, 14);
        fl_color(t.ink);
        fl_draw(fit(title, w() - 40 - 30 * (int)icons.size()).c_str(), x() + 14, y(), w() - 28, head, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
        int ix = x() + w() - 30;
        for (int ic : icons) {
          icon(ic, ix, y() + (head - 18) / 2, 18, t.muted, t.ink2);
          ix -= 28;
        }
        if (!right.empty()) {
          fl_font(FL_HELVETICA, 12);
          fl_color(t.muted);
          fl_draw(right.c_str(), x(), y(), ix + 20 - x(), head, FL_ALIGN_RIGHT | FL_ALIGN_INSIDE);
        }
      }
    }
    draw_children();
  }
  int handle(int e) override {
    if (e == FL_PUSH && head > 0 && Fl::event_y() < y() + head) {
      int ix = x() + w() - 30;
      for (int ic : icons) {
        if (Fl::event_inside(ix - 4, y() + 6, 26, head - 12)) {
          if (on_icon) on_icon(ic);
          return 1;
        }
        ix -= 28;
      }
    }
    return Fl_Group::handle(e);
  }
};

// ---- pestañas planas (Mediciones · Descomposición · Propiedades BIM · Texto)
class FlatTabs : public Fl_Widget {
public:
  std::vector<std::string> labels;
  int cur = 0;
  std::function<void(int)> on_pick;
  FlatTabs(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void draw() override {
    const Theme& t = T();
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    fl_color(t.border);
    fl_xyline(x(), y() + h() - 1, x() + w());
    int tx = x();
    for (size_t i = 0; i < labels.size(); i++) {
      bool on = (int)i == cur;
      fl_font(on ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
      int w2 = (int)fl_width(labels[i].c_str()) + 24;
      fl_color(on ? t.ink : t.muted);
      fl_draw(labels[i].c_str(), tx, y(), w2, h() - 2, FL_ALIGN_CENTER);
      if (on) {
        fl_color(t.accent);
        fl_rectf(tx + 6, y() + h() - 3, w2 - 12, 3);
      }
      tx += w2;
    }
  }
  int handle(int e) override {
    if (e == FL_PUSH) {
      int tx = x();
      for (size_t i = 0; i < labels.size(); i++) {
        fl_font((int)i == cur ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
        int w2 = (int)fl_width(labels[i].c_str()) + 24;
        if (Fl::event_x() >= tx && Fl::event_x() < tx + w2) {
          cur = (int)i;
          redraw();
          if (on_pick) on_pick(cur);
          return 1;
        }
        tx += w2;
      }
      return 1;
    }
    return Fl_Widget::handle(e);
  }
};

// ---- la pantalla de bloqueo: tapa toda la ventana hasta que se escribe el PIN
class LockScreen : public Fl_Group {
public:
  std::string title, sub, error, button;
  Fl_Secret_Input* pin;
  Fl_Button* go;
  std::function<void(const std::string&)> on_try;
  LockScreen(int x, int y, int w, int h) : Fl_Group(x, y, w, h) {
    pin = new Fl_Secret_Input(0, 0, 10, 10);
    pin->box(FL_FLAT_BOX);
    pin->textsize(20);
    pin->when(FL_WHEN_ENTER_KEY_ALWAYS);
    pin->callback([](Fl_Widget* w, void*) { ((LockScreen*)w->parent())->attempt(); });
    go = new Fl_Button(0, 0, 10, 10);
    go->box(FL_FLAT_BOX);
    go->labelcolor(FL_WHITE);
    go->labelfont(FL_HELVETICA_BOLD);
    go->labelsize(14);
    go->callback([](Fl_Widget* w, void*) { ((LockScreen*)w->parent())->attempt(); });
    end();
    resizable(nullptr);
  }
  void attempt() {
    std::string v = pin->value();
    pin->value("");
    if (on_try) on_try(v);
  }
  void layout() {
    int cx = x() + w() / 2, cy = y() + h() / 2;
    pin->resize(cx - 120, cy + 10, 240, 42);
    go->resize(cx - 120, cy + 64, 240, 40);
    go->label(button.c_str());
  }
  void resize(int X, int Y, int W, int H) override {
    Fl_Widget::resize(X, Y, W, H);
    layout();
  }
  int handle(int e) override {
    // Nada pasa por debajo: ni clics, ni rueda, ni atajos.
    int r = Fl_Group::handle(e);
    if (e == FL_PUSH || e == FL_RELEASE || e == FL_DRAG || e == FL_MOUSEWHEEL || e == FL_MOVE || e == FL_SHORTCUT || e == FL_KEYBOARD) return 1;
    return r;
  }
  void draw() override {
    const Theme& t = T();
    layout();
    fl_color(t.head);
    fl_rectf(x(), y(), w(), h());
    int cx = x() + w() / 2, cy = y() + h() / 2;
    // La tarjeta.
    fl_color(t.dark ? 0x1a202a00 : 0x26303e00);
    fl_rectf(cx - 170, cy - 150, 340, 290);
    icon(I_LOCK, cx - 22, cy - 130, 44, 0x93c5fd00, t.head);
    fl_font(FL_HELVETICA_BOLD, 19);
    fl_color(FL_WHITE);
    fl_draw(title.c_str(), cx - 160, cy - 76, 320, 28, FL_ALIGN_CENTER);
    fl_font(FL_HELVETICA, 13);
    fl_color(0xcbd5e100);
    fl_draw(sub.c_str(), cx - 150, cy - 50, 300, 48, FL_ALIGN_CENTER | FL_ALIGN_WRAP);
    pin->color(t.dark ? 0x0f141b00 : 0x1c243100);
    pin->textcolor(FL_WHITE);
    pin->cursor_color(FL_WHITE);
    go->color(t.accent);
    draw_children();
    fl_color(0x3b82f600);
    fl_rect(pin->x() - 1, pin->y() - 1, pin->w() + 2, pin->h() + 2);
    if (!error.empty()) {
      fl_font(FL_HELVETICA, 13);
      fl_color(0xf8717100);
      fl_draw(error.c_str(), cx - 160, cy + 108, 320, 24, FL_ALIGN_CENTER);
    }
  }
};

// ---- un panel plegado: una franja en el borde con su nombre en vertical; un clic lo abre
class Edge : public Fl_Widget {
public:
  std::string text;
  bool right = false;
  std::function<void()> on_click;
  Edge(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void draw() override {
    const Theme& t = T();
    bool hot = Fl::belowmouse() == this;
    fl_color(t.win);
    fl_rectf(x(), y(), w(), h());
    fl_color(hot ? t.hover : t.card);
    fl_rectf(x(), y(), w(), h());
    fl_color(t.border);
    fl_rect(x(), y(), w(), h());
    icon(right ? I_FOLD_R : I_FOLD_L, x() + (w() - 18) / 2, y() + 10, 18, hot ? t.accent : t.muted);
    fl_font(FL_HELVETICA_BOLD, 12);
    fl_color(t.ink2);
    fl_push_clip(x(), y() + 36, w(), h() - 40);
    fl_draw(270, text.c_str(), x() + w() / 2 - 5, y() + 42);
    fl_pop_clip();
  }
  int handle(int e) override {
    switch (e) {
      case FL_ENTER: case FL_LEAVE: redraw(); return 1;
      case FL_PUSH: return 1;
      case FL_RELEASE: if (Fl::event_inside(this) && on_click) on_click(); return 1;
      default: return 0;
    }
  }
};

// ---- un campo de texto con su pista gris («Buscar…») mientras está vacío
template <class Base>
class Hinted : public Base {
public:
  std::string hint;
  Fl_Color hint_color = FL_GRAY, edge = 0;   // edge 0: sin borde
  Hinted(int x, int y, int w, int h) : Base(x, y, w, h) {}
  int handle(int e) override {
    int r = Base::handle(e);
    if (e == FL_FOCUS || e == FL_UNFOCUS) this->redraw();
    return r;
  }
  void draw() override {
    Base::draw();
    int X = this->x(), Y = this->y(), W = this->w(), H = this->h();
    if (edge) {
      fl_color(Fl::focus() == this ? T().accent : edge);
      fl_rect(X, Y, W, H);
    }
    fl_push_clip(X + 1, Y + 1, W - 2, H - 2);
    icon(I_SEARCH, X + W - 24, Y + (H - 16) / 2, 16, hint_color);
    if (this->Fl_Input_::size() == 0 && Fl::focus() != this && !hint.empty()) {
      fl_font(FL_HELVETICA, this->textsize());
      fl_color(hint_color);
      fl_draw(fit(hint, W - 40).c_str(), X + 8, Y, W - 40, H, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    }
    fl_pop_clip();
  }
};

// ---- una tabla editable: doble clic, Intro o escribir para cambiar una celda
enum Edit { E_NONE, E_TEXT, E_NUM };
struct Col {
  std::string title;
  int weight;
  bool right;
  Edit edit;
  bool link = false;   // se pinta como un enlace (azul)
  bool hidden = false; // no se ve (ancho 0): los índices de las demás no cambian
};
struct Row {
  std::vector<std::string> cells;
  Kind kind = K_OTHER;
  int badge = -1;        // la columna con la insignia de la naturaleza
  int indent = 0;        // sangría (vista comparativa)
  int expander = -1;     // -1 sin flecha, 0 cerrada, 1 abierta
  bool bold = false, total = false, muted = false, checked = false, lock = false;
  std::vector<int> ro;   // columnas que no se pueden cambiar en esta fila
  int tag = -1;          // a qué apunta la fila (índice en la lista de quien la llena)
  std::vector<int> red;  // columnas en rojo (holgura negativa, crítica)
  bool glyph = false;    // el icono de la naturaleza delante del texto (como en el árbol)
};
class Grid;
class CellInput : public Fl_Input {
public:
  Grid* g;
  CellInput(int x, int y, int w, int h, Grid* gg) : Fl_Input(x, y, w, h), g(gg) {}
  int handle(int e) override;
};
class Grid : public Fl_Table_Row {
public:
  using Fl_Table::find_cell;
  std::vector<Col> cols;
  std::vector<Row> data;
  std::string empty;
  bool checks = false, dragsrc = false;
  int cur_r = -1, cur_c = 1, er = -1, ec = -1, drop_r = -1;
  bool editing = false;
  CellInput* in = nullptr;
  std::function<void(int)> on_select, on_activate, on_check, on_expand;
  std::function<bool(int)> on_enter;   // doble clic: entrar en la fila (si tiene algo dentro)
  std::function<void(int, int, const std::string&)> on_edit;
  std::function<void(int, int)> on_link;
  std::function<void()> on_delete;
  std::function<void(int, int, int)> on_drag;   // fase (0 empieza, 1 mueve, 2 suelta), x, y
  int push_x = 0, push_y = 0;
  bool dragging = false, pushed_cell = false;

  Grid(int x, int y, int w, int h) : Fl_Table_Row(x, y, w, h) {
    type(SELECT_SINGLE);
    col_header(1);
    col_header_height(32);
    row_height_all(30);
    box(FL_FLAT_BOX);
    when(FL_WHEN_NEVER);
    in = new CellInput(0, 0, 0, 0, this);
    in->hide();
    in->box(FL_FLAT_BOX);
    in->textsize(13);
    in->when(FL_WHEN_ENTER_KEY_ALWAYS);
    in->callback([](Fl_Widget* w, void*) { ((CellInput*)w)->g->commit(false); });
    end();
    theme();
  }
  void theme() {
    color(T().card);
    selection_color(T().sel);
    in->color(T().input);
    in->textcolor(T().ink);
    in->cursor_color(T().ink);
    in->selection_color(mix(T().input, T().accent, 0.35f));
    if (hscrollbar) { hscrollbar->color(T().card); hscrollbar->selection_color(mix(T().card, T().muted, 0.5f)); hscrollbar->box(FL_FLAT_BOX); }
    if (vscrollbar) { vscrollbar->color(T().card); vscrollbar->selection_color(mix(T().card, T().muted, 0.5f)); vscrollbar->box(FL_FLAT_BOX); }
    redraw();
  }
  void set(std::vector<Col> c, std::vector<Row> d, const std::string& e) {
    if (editing) cancel();
    cols = std::move(c);
    data = std::move(d);
    empty = e;
    Fl_Table_Row::cols((int)cols.size() + (checks ? 1 : 0));
    rows((int)data.size());
    widths();
    if (cur_r >= (int)data.size()) cur_r = (int)data.size() - 1;
    select_all_rows(0);
    if (cur_r >= 0) select_row(cur_r, 1);
    redraw();
  }
  int col_of(int C) const { return checks ? C - 1 : C; }   // columna de datos (-1: la casilla)
  // Lo que pide cada columna para no cortar nada: el título entero (se pinta
  // en una línea) y la celda más ancha (con la insignia, la sangría y la flecha).
  int need(size_t c) const {
    fl_font(FL_HELVETICA_BOLD, 12);
    int w = (int)fl_width(cols[c].title.c_str()) + 18;
    for (auto& r : data) {
      int x = 16;
      if ((int)c == indent_col() && (r.indent || r.expander >= 0)) x += r.indent * 16 + 16;
      if ((int)c == indent_col() && r.glyph) x += 21;
      if ((int)c == r.badge) {
        fl_font(FL_HELVETICA_BOLD, 10);
        x += std::max(44, (int)fl_width(kind_badge(r.kind)) + 12) + 6;
      }
      const std::string& s = c < r.cells.size() ? r.cells[c] : std::string();
      fl_font(r.bold || r.total ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
      if (!s.empty()) x += (int)fl_width(s.c_str()) + 2;
      w = std::max(w, x);
    }
    return std::min(w, cols[c].right ? 200 : 420);
  }
  // Los números nunca se cortan: si no cabe todo, encogen primero las
  // columnas de texto (el nombre) hasta un mínimo; lo que sobra se reparte
  // según el peso de cada columna.
  void widths() {
    if (cols.empty()) return;
    int checkw = checks ? 36 : 0;
    if (checks) col_width(0, checkw);
    int avail = tiw - 2 - checkw;
    std::vector<int> w(cols.size());
    int sum = 0, weights = 0;
    for (size_t i = 0; i < cols.size(); i++)
      if (!cols[i].hidden) { w[i] = need(i); sum += w[i]; weights += cols[i].weight; }
    if (sum <= avail) {
      int extra = avail - sum, given = 0;
      for (size_t i = 0; i < cols.size(); i++) {
        int add = weights && !cols[i].hidden ? extra * cols[i].weight / weights : 0;
        w[i] += add;
        given += add;
      }
      for (size_t i = cols.size(); i-- > 0;)
        if (!cols[i].hidden) { w[i] += extra - given; break; }
    } else {
      // Encogen solo las columnas de texto largo (las de más peso: el nombre,
      // el enlace BIM); los códigos y los números se ven enteros.
      auto flex = [&](size_t i) { return !cols[i].right && cols[i].weight >= 11; };
      int deficit = sum - avail, room = 0;
      for (size_t i = 0; i < cols.size(); i++)
        if (flex(i)) room += std::max(0, w[i] - 90);
      if (room > 0) {
        int cut = std::min(deficit, room), done = 0;
        for (size_t i = 0; i < cols.size(); i++)
          if (flex(i) && w[i] > 90) {
            int d = (int)((long long)cut * (w[i] - 90) / room);
            w[i] -= d;
            done += d;
          }
        deficit -= done;
      }
      if (deficit > 0) {   // ni así cabe: se encoge todo un poco
        int total = 0;
        for (int x : w) total += x;
        for (auto& x : w)
          if (x) x = std::max(28, x - (int)((long long)deficit * x / std::max(1, total)));
      }
    }
    for (size_t i = 0; i < cols.size(); i++) col_width((int)i + (checks ? 1 : 0), cols[i].hidden ? 0 : std::max(28, w[i]));
  }
  void resize(int x, int y, int w, int h) override {
    if (editing) cancel();
    Fl_Table_Row::resize(x, y, w, h);
    widths();
  }
  bool editable(int r, int c) const {
    if (r < 0 || r >= (int)data.size() || c < 0 || c >= (int)cols.size()) return false;
    const Row& row = data[(size_t)r];
    if (row.total || row.lock || cols[(size_t)c].edit == E_NONE) return false;
    return std::find(row.ro.begin(), row.ro.end(), c) == row.ro.end();
  }
  void select(int r, bool notify = true) {
    if (r >= (int)data.size()) r = (int)data.size() - 1;
    cur_r = r;
    select_all_rows(0);
    if (r >= 0) {
      select_row(r, 1);
      if (r < toprow || r > botrow) row_position(r);
    }
    redraw();
    if (notify && on_select) on_select(r);
  }
  bool start(int r, int c, const char* typed = nullptr) {
    if (!editable(r, c)) return false;
    int X, Y, W, H;
    if (r < toprow || r > botrow) row_position(r);
    if (find_cell(CONTEXT_CELL, r, c + (checks ? 1 : 0), X, Y, W, H)) return false;
    er = r;
    ec = c;
    editing = true;
    in->resize(X + 1, Y + 1, W - 2, H - 2);
    std::string v = typed ? typed : data[(size_t)r].cells[(size_t)c];
    in->value(v.c_str());
    in->show();
    in->take_focus();
    if (typed) in->insert_position(in->size());
    else in->insert_position(0, in->size());
    redraw();
    return true;
  }
  void commit(bool next) {
    if (!editing) return;
    editing = false;
    std::string v = in->value();
    int r = er, c = ec;
    in->hide();
    take_focus();
    bool changed = r >= 0 && r < (int)data.size() && c < (int)data[(size_t)r].cells.size() && data[(size_t)r].cells[(size_t)c] != v;
    if (changed && on_edit) on_edit(r, c, v);
    redraw();
    if (next) {
      for (int k = c + 1; k < (int)cols.size(); k++)
        if (editable(r, k)) { cur_c = k; start(r, k); return; }
    }
  }
  void cancel() {
    editing = false;
    in->hide();
    redraw();
  }
  int handle(int e) override {
    if (editing && (e == FL_PUSH || e == FL_DRAG || e == FL_RELEASE) && Fl::event_inside(in)) return Fl_Table_Row::handle(e);
    switch (e) {
      case FL_FOCUS: case FL_UNFOCUS: redraw(); return 1;
      case FL_PUSH: {
        if (editing) commit(false);
        int R, C;
        ResizeFlag rf;
        TableContext ctx = cursor2rowcol(R, C, rf);
        pushed_cell = false;
        dragging = false;
        if (ctx == CONTEXT_COL_HEADER && checks && C == 0) {
          bool all = !data.empty();
          for (auto& r : data) all = all && (r.checked || r.total);
          for (auto& r : data)
            if (!r.total) r.checked = !all;
          if (on_check) on_check(-1);
          redraw();
          return 1;
        }
        if (ctx != CONTEXT_CELL) return Fl_Table_Row::handle(e);
        take_focus();
        int c = col_of(C);
        push_x = Fl::event_x();
        push_y = Fl::event_y();
        pushed_cell = true;
        if (c < 0) {
          if (R < (int)data.size() && !data[(size_t)R].total) {
            data[(size_t)R].checked = !data[(size_t)R].checked;
            if (on_check) on_check(R);
          }
          redraw();
          return 1;
        }
        if (R < (int)data.size() && data[(size_t)R].total) return 1;
        cur_c = c;
        if (R != cur_r) select(R);
        // La flecha de un capítulo (en la vista comparativa) lo abre o lo cierra.
        if (R < (int)data.size() && data[(size_t)R].expander >= 0 && c == indent_col()) {
          int X, Y, W, H;
          find_cell(CONTEXT_CELL, R, C, X, Y, W, H);
          if (Fl::event_x() < X + 12 + data[(size_t)R].indent * 16 + 14) {
            if (on_expand) on_expand(R);
            return 1;
          }
        }
        if (Fl::event_clicks()) {
          if (on_enter && on_enter(R)) { Fl::event_clicks(0); return 1; }
          if (!start(R, c) && on_activate) on_activate(R);
        } else if (c < (int)cols.size() && cols[(size_t)c].link && on_link && R < (int)data.size() && !data[(size_t)R].cells[(size_t)c].empty()) {
          on_link(R, c);
        }
        redraw();
        return 1;
      }
      case FL_DRAG:
        if (!pushed_cell) return Fl_Table_Row::handle(e);
        if (dragsrc && on_drag) {
          if (!dragging && (std::abs(Fl::event_x() - push_x) > 6 || std::abs(Fl::event_y() - push_y) > 6)) {
            dragging = true;
            on_drag(0, Fl::event_x(), Fl::event_y());
          } else if (dragging) {
            on_drag(1, Fl::event_x(), Fl::event_y());
          }
        }
        return 1;
      case FL_RELEASE:
        if (dragging && on_drag) on_drag(2, Fl::event_x(), Fl::event_y());
        dragging = false;
        if (!pushed_cell) return Fl_Table_Row::handle(e);
        pushed_cell = false;
        return 1;
      case FL_KEYBOARD: {
        if (editing) return 0;
        int k = Fl::event_key();
        if (Fl::event_state() & (FL_COMMAND | FL_CTRL | FL_META)) return 0;
        if (k == FL_Up && cur_r > 0) { select(cur_r - 1); return 1; }
        if (k == FL_Down && cur_r + 1 < (int)data.size() && !data[(size_t)cur_r + 1].total) { select(cur_r + 1); return 1; }
        if (k == FL_Left) { cur_c = std::max(0, cur_c - 1); redraw(); return 1; }
        if (k == FL_Right || k == FL_Tab) { cur_c = std::min((int)cols.size() - 1, cur_c + 1); redraw(); return 1; }
        if (k == FL_Enter || k == FL_KP_Enter || k == FL_F + 2) {
          if (!start(cur_r, cur_c) && on_activate && cur_r >= 0) on_activate(cur_r);
          return 1;
        }
        if (k == FL_Delete || k == FL_BackSpace) { if (on_delete) on_delete(); return 1; }
        if (k == ' ' && checks && cur_r >= 0 && cur_r < (int)data.size()) {
          data[(size_t)cur_r].checked = !data[(size_t)cur_r].checked;
          if (on_check) on_check(cur_r);
          redraw();
          return 1;
        }
        const char* t = Fl::event_text();
        if (t && (unsigned char)t[0] >= 32 && t[0] != 127 && cur_r >= 0) return start(cur_r, cur_c, t) ? 1 : 0;
        return 0;
      }
      default:
        return Fl_Table_Row::handle(e);
    }
  }
  // La fila bajo un punto de la pantalla (-1 si no hay).
  int row_at(int X, int Y) {
    if (!(X >= x() && X < x() + w() && Y >= y() && Y < y() + h())) return -1;
    for (int r = toprow; r <= botrow && r < (int)data.size(); r++) {
      int cx, cy, cw, ch;
      if (find_cell(CONTEXT_CELL, r, 0, cx, cy, cw, ch) == 0 && Y >= cy && Y < cy + ch) return r;
    }
    return -1;
  }
  int indent_col() const {
    for (size_t i = 0; i < cols.size(); i++)
      if (!cols[i].right && cols[i].edit != E_NUM && i > 0) return (int)i;
    return 0;
  }
  // Para el Gantt: dónde cae cada fila y avisar cuando se desplaza.
  std::function<void()> on_scroll;
  int seen_scroll = -1;
  int row_screen_y(int r) { return tiy + (int)row_scroll_position(r) - (int)vscrollbar->value(); }
  int body_top() const { return tiy; }
  int body_h() const { return tih; }
  void scroll_rows(int n) {
    int top = std::max(0, std::min((int)data.size() - 1, toprow + n));
    if (top >= 0) row_position(top);
    redraw();
  }
  void draw() override {
    Fl_Table_Row::draw();
    int sv = (int)vscrollbar->value();
    if (sv != seen_scroll) {
      seen_scroll = sv;
      if (on_scroll) on_scroll();
    }
    if (data.empty() && !empty.empty()) {
      fl_font(FL_HELVETICA, 13);
      fl_color(T().muted);
      fl_draw(empty.c_str(), x() + 20, y() + 50, w() - 40, 60, FL_ALIGN_CENTER | FL_ALIGN_WRAP);
    }
  }
  void draw_cell(TableContext ctx, int R, int C, int X, int Y, int W, int H) override {
    const Theme& t = T();
    if (ctx == CONTEXT_STARTPAGE) { fl_font(FL_HELVETICA, 13); return; }
    if (ctx == CONTEXT_RC_RESIZE) {
      if (editing) {
        int x2, y2, w2, h2;
        if (!find_cell(CONTEXT_CELL, er, ec + (checks ? 1 : 0), x2, y2, w2, h2)) in->resize(x2 + 1, y2 + 1, w2 - 2, h2 - 2);
      }
      return;
    }
    if (ctx == CONTEXT_COL_HEADER) {
      fl_push_clip(X, Y, W, H);
      fl_color(t.card);
      fl_rectf(X, Y, W, H);
      fl_color(t.border);
      fl_xyline(X, Y + H - 1, X + W);
      if (C > 0) fl_yxline(X, Y + 7, Y + H - 7);
      int c = col_of(C);
      if (c < 0) {
        bool all = !data.empty(), any = false;
        for (auto& r : data)
          if (!r.total) { all = all && r.checked; any = any || r.checked; }
        checkbox(X + (W - 15) / 2, Y + (H - 15) / 2, all, any && !all);
      } else if (c < (int)cols.size()) {
        fl_font(FL_HELVETICA_BOLD, 12);
        fl_color(t.ink2);
        fl_draw(fit(cols[(size_t)c].title, W - 16).c_str(), X + 8, Y, W - 16, H, (cols[(size_t)c].right ? FL_ALIGN_RIGHT : FL_ALIGN_LEFT) | FL_ALIGN_INSIDE | FL_ALIGN_WRAP);
      }
      fl_pop_clip();
      return;
    }
    if (ctx != CONTEXT_CELL || R >= (int)data.size()) return;
    const Row& r = data[(size_t)R];
    fl_push_clip(X, Y, W, H);
    bool sel = R == cur_r && !r.total;
    fl_color(R == drop_r ? mix(t.card, t.accent, 0.18f) : r.total ? t.total : sel ? t.sel : t.card);
    fl_rectf(X, Y, W, H);
    fl_color(t.border);
    fl_xyline(X, Y + H - 1, X + W);
    if (r.total) fl_xyline(X, Y, X + W);
    int c = col_of(C);
    if (C == 0 && sel) {
      fl_color(t.accent);
      fl_rectf(X, Y, 3, H);
    }
    if (c < 0) {
      if (!r.total) checkbox(X + (W - 15) / 2, Y + (H - 15) / 2, r.checked);
      fl_pop_clip();
      return;
    }
    std::string s = c < (int)r.cells.size() ? r.cells[(size_t)c] : "";
    int x = X + 8;
    if (c == indent_col() && (r.indent || r.expander >= 0)) {
      x += r.indent * 16;
      if (r.expander >= 0) chevron(x + 5, Y + H / 2, r.expander == 1, t.muted);
      x += 16;
    }
    if (c == indent_col() && r.glyph) {
      kind_glyph(r.kind, x, Y + (H - 14) / 2);
      x += 21;
    }
    if (c == r.badge) {
      fl_font(FL_HELVETICA_BOLD, 10);
      int bw = std::max(44, (int)fl_width(kind_badge(r.kind)) + 12);
      badge(x, Y + (H - 18) / 2, bw, 18, r.kind);
      x += bw + 6;
      if (s.empty()) { fl_pop_clip(); return; }
    }
    bool link = c < (int)cols.size() && cols[(size_t)c].link && !r.total;
    fl_font(r.bold || r.total ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
    fl_color(link ? t.link : r.muted ? t.muted : r.total || r.bold ? t.ink : t.ink2);
    if (std::find(r.red.begin(), r.red.end(), c) != r.red.end()) fl_color(t.dark ? 0xf8717100 : 0xdc262600);
    bool right = c < (int)cols.size() && cols[(size_t)c].right;
    fl_draw(fit(s, X + W - x - 8).c_str(), x, Y, X + W - x - 8, H, (right ? FL_ALIGN_RIGHT : FL_ALIGN_LEFT) | FL_ALIGN_INSIDE);
    // La celda activa, con un borde (si la tabla tiene el foco).
    if (sel && c == cur_c && Fl::focus() == this && editable(R, c)) {
      fl_color(t.accent);
      fl_rect(X + 1, Y + 1, W - 2, H - 3);
    }
    fl_pop_clip();
  }
};
inline int CellInput::handle(int e) {
  if (e == FL_KEYBOARD) {
    int k = Fl::event_key();
    if (k == FL_Escape) { g->cancel(); g->take_focus(); return 1; }
    if (k == FL_Tab) { g->commit(true); return 1; }
    if (k == FL_Up || k == FL_Down) {
      int r = g->er + (k == FL_Up ? -1 : 1), c = g->ec;
      g->commit(false);
      if (r >= 0 && r < (int)g->data.size() && !g->data[(size_t)r].total) { g->select(r); g->start(r, c); }
      return 1;
    }
  }
  if (e == FL_UNFOCUS && g->editing) {
    int rr = Fl_Input::handle(e);
    g->commit(false);
    return rr;
  }
  return Fl_Input::handle(e);
}

// ---- el árbol del presupuesto (WBS): capítulos con su código, nombre e importe
class Tree : public Fl_Tree {
public:
  std::function<void(const std::string&)> on_drop;
  Tree(int x, int y, int w, int h) : Fl_Tree(x, y, w, h) {}
  int inner_right() const { return _tix + _tiw; }   // sin barra horizontal: nada pasa de aquí
  int handle(int e) override {
    if (e == FL_DND_ENTER || e == FL_DND_DRAG || e == FL_DND_RELEASE) return 1;
    if (e == FL_PASTE) {
      std::string t = Fl::event_text() ? Fl::event_text() : "";
      std::string path = trim(t.substr(0, t.find('\n')));
      if (path.rfind("file://", 0) == 0) path = path.substr(7);
      if (!path.empty() && on_drop) on_drop(path);
      return 1;
    }
    return Fl_Tree::handle(e);
  }
};
class Item : public Fl_Tree_Item {
public:
  std::string code;
  std::vector<std::string> path;   // de la raíz a este capítulo
  Kind kind = K_CHAPTER;
  std::string name, amount;
  bool leaf = false;               // un recurso de una partida: se elige su línea
  Item(Fl_Tree* t, const std::string& c) : Fl_Tree_Item(t), code(c) {}
  int draw_item_content(int render) override {
    int X = label_x(), Y = label_y(), W = label_w() - 4, H = label_h();
    W = std::min(W, ((Tree*)tree())->inner_right() - 6 - X);
    // El ancho que se declara decide la barra horizontal: el dibujo ya se
    // recorta al ancho visible, así que nunca hace falta.
    if (!render) return X + 20;
    const Theme& t = T();
    bool sel = is_selected();
    fl_color(sel ? t.sel : t.card);
    fl_rectf(X - 2, Y, W + 2, H);
    if (sel) {
      fl_color(t.accent);
      fl_rectf(tree()->x() + 2, Y + 2, 3, H - 4);
    }
    std::string label = kind == K_ROOT ? name : "[" + Budget::bare(code) + "] " + name;
    fl_font(is_group(kind) && depth() <= 2 ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
    fl_color(sel ? t.ink : t.ink2);
    int aw = 0;
    if (!amount.empty()) {
      fl_font(FL_HELVETICA, 11);
      aw = (int)fl_width(amount.c_str()) + 10;
    }
    fl_font(is_group(kind) && depth() <= 2 ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
    kind_glyph(kind, X + 2, Y + (H - 14) / 2);
    fl_font(is_group(kind) && depth() <= 2 ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
    fl_color(sel ? t.ink : t.ink2);
    fl_draw(fit(label, W - aw - 26).c_str(), X + 22, Y, W - aw - 20, H, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    if (!amount.empty()) {
      fl_font(FL_HELVETICA, 11);
      fl_color(t.muted);
      fl_draw(amount.c_str(), X, Y, W - 6, H, FL_ALIGN_RIGHT | FL_ALIGN_INSIDE);
    }
    return X + 20;
  }
};


// ---- el visor BIM (esquemático): un edificio en isométrica que resalta lo
// que mide la partida elegida (plantas, cubierta, fachadas, cimentación,
// instalaciones), según sus líneas de medición y sus enlaces IFC.
struct BimFocus {
  bool any = false, found = false, roof = false, facade = false, risers = false, structure = false;
  bool floor[6] = {false, false, false, false, false, false};   // 0 planta baja … 4, 5 sótano/cimentación
  std::vector<std::string> ids;
  std::string title;
};
inline void bim_words(const std::string& s0, BimFocus& f) {
  std::string s = fold(s0);
  auto has = [&](const char* w) { return s.find(w) != std::string::npos; };
  if (has("sotano") || has("excava") || has("cimenta") || has("zapata") || has("vaciado") || has("basement") || has("footing")) { f.floor[5] = true; f.any = true; }
  if (has("planta baja") || has("ground")) { f.floor[0] = true; f.any = true; }
  for (int i = 1; i <= 4; i++) {
    std::string a = "planta " + std::to_string(i), b = "floor " + std::to_string(i);
    if (has(a.c_str()) || has(b.c_str())) { f.floor[i] = true; f.any = true; }
  }
  if (has("plantas 1-4") || has("planta 1-4") || has("floors 1-4")) { for (int i = 1; i <= 4; i++) f.floor[i] = true; f.any = true; }
  if (has("vivienda") || has("forjado") || has("dwelling") || has("slab")) { for (int i = 0; i <= 4; i++) f.floor[i] = true; f.any = true; }
  if (has("cubierta") || has("fotovolt") || has("roof") || has("solar")) { f.roof = true; f.any = true; }
  if (has("fachada") || has("ladrillo") || has("facade") || has("brick")) { f.facade = true; f.any = true; }
  if (has("electric") || has("fontaner") || has("instalac") || has("tuberia") || has("cuadro") || has("acometida") || has("plumbing") || has("wiring")) { f.risers = true; f.any = true; }
  if (has("estructura") || has("hormigon") || has("pilar") || has("structure") || has("concrete")) { f.structure = true; f.any = true; }
}
class BimView : public Fl_Widget {
public:
  BimFocus f;
  BimView(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void draw() override {
    const Theme& t = T();
    fl_push_clip(x(), y(), w(), h());
    // Fondo con un degradado suave (como un visor 3D).
    Fl_Color top = t.dark ? 0x1b212900 : 0xf7f8fa00, bot = t.dark ? 0x12161b00 : 0xe4e7ec00;
    for (int i = 0; i < h(); i += 2) {
      fl_color(mix(top, bot, (float)i / std::max(1, h())));
      fl_rectf(x(), y() + i, w(), 2);
    }
    // El chip de arriba: el modelo y si está vinculado.
    std::string chip = f.ids.empty() ? tx::BIM_NOLINK : fmt(tx::BIM_LINKED, {std::to_string(f.ids.size())});
    fl_font(FL_HELVETICA, 11);
    int cw = (int)fl_width(chip.c_str()) + 34;
    fl_color(t.card);
    fl_rounded_rectf(x() + 12, y() + 10, cw, 24, 5);
    fl_color(t.border);
    fl_rounded_rect(x() + 12, y() + 10, cw, 24, 5);
    fl_color(f.ids.empty() ? t.muted : 0x7c3aed00);
    fl_pie(x() + 20, y() + 16, 12, 12, 0, 360);
    fl_color(t.ink2);
    fl_draw(chip.c_str(), x() + 38, y() + 10, cw - 30, 24, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);

    // El edificio: 10 × 7 módulos, planta baja y cuatro plantas, en isométrica.
    const double W = 10, D = 7, FH = 2.4;
    double s = std::min((w() - 40) / (std::cos(0.5236) * (W + D)), (h() - 120) / ((W + D) * 0.5 + 5 * FH + 1.5));
    double cx = x() + w() / 2.0 + (D - W) * 0.5 * std::cos(0.5236) * s, cy = y() + 64 + 5 * FH * s + 0.4 * s;
    auto P = [&](double px, double py, double pz, int& X, int& Y) {
      X = (int)std::lround(cx + (px - py) * std::cos(0.5236) * s);
      Y = (int)std::lround(cy + (px + py) * 0.5 * s - pz * s);
    };
    auto quad = [&](double a[4][3], Fl_Color fill, Fl_Color line) {
      int X[4], Y[4];
      for (int i = 0; i < 4; i++) P(a[i][0], a[i][1], a[i][2], X[i], Y[i]);
      fl_color(fill);
      fl_polygon(X[0], Y[0], X[1], Y[1], X[2], Y[2], X[3], Y[3]);
      fl_color(line);
      fl_loop(X[0], Y[0], X[1], Y[1], X[2], Y[2], X[3], Y[3]);
    };
    const Fl_Color glow = 0x22d3ee00;
    Fl_Color wallL = t.dark ? 0x3a414b00 : 0xd9dde300, wallR = t.dark ? 0x2c323a00 : 0xc3c9d100, edge = t.dark ? 0x5b646f00 : 0x9aa3ae00;
    Fl_Color slab = t.dark ? 0x4a525d00 : 0xeef0f300;
    // Cimentación / sótano.
    {
      Fl_Color fl = f.floor[5] ? mix(wallL, glow, 0.55f) : (t.dark ? 0x2a2f3600 : 0xb6bcc400);
      double a[4][3] = {{-0.4, D + 0.4, -0.9}, {W + 0.4, D + 0.4, -0.9}, {W + 0.4, D + 0.4, 0}, {-0.4, D + 0.4, 0}};
      quad(a, fl, edge);
      double b[4][3] = {{W + 0.4, -0.4, -0.9}, {W + 0.4, D + 0.4, -0.9}, {W + 0.4, D + 0.4, 0}, {W + 0.4, -0.4, 0}};
      quad(b, f.floor[5] ? mix(wallR, glow, 0.55f) : mix(fl, FL_BLACK, 0.12f), edge);
    }
    for (int i = 0; i < 5; i++) {
      double z0 = i * FH, z1 = z0 + FH;
      bool hi = f.floor[i] || f.facade;
      Fl_Color l = hi ? mix(wallL, glow, f.floor[i] ? 0.45f : 0.25f) : wallL, r = hi ? mix(wallR, glow, f.floor[i] ? 0.45f : 0.25f) : wallR;
      double a[4][3] = {{0, D, z0}, {W, D, z0}, {W, D, z1}, {0, D, z1}};
      quad(a, l, edge);
      double b[4][3] = {{W, 0, z0}, {W, D, z0}, {W, D, z1}, {W, 0, z1}};
      quad(b, r, edge);
      // Ventanas en las dos fachadas.
      Fl_Color win = hi ? mix(0x0e749000, glow, 0.5f) : (t.dark ? 0x1f3a5200 : 0x7fa6c900);
      for (int k = 0; k < 5; k++) {
        double wx = 0.6 + k * 1.95;
        double q[4][3] = {{wx, D, z0 + 0.6}, {wx + 1.1, D, z0 + 0.6}, {wx + 1.1, D, z0 + 1.8}, {wx, D, z0 + 1.8}};
        quad(q, win, mix(win, FL_BLACK, 0.2f));
      }
      for (int k = 0; k < 3; k++) {
        double wy = 0.7 + k * 2.1;
        double q[4][3] = {{W, wy, z0 + 0.6}, {W, wy + 1.2, z0 + 0.6}, {W, wy + 1.2, z0 + 1.8}, {W, wy, z0 + 1.8}};
        quad(q, win, mix(win, FL_BLACK, 0.2f));
      }
      // El canto del forjado.
      double e1[4][3] = {{0, D, z1 - 0.18}, {W, D, z1 - 0.18}, {W, D, z1}, {0, D, z1}};
      quad(e1, f.structure ? mix(slab, glow, 0.6f) : slab, edge);
      double e2[4][3] = {{W, 0, z1 - 0.18}, {W, D, z1 - 0.18}, {W, D, z1}, {W, 0, z1}};
      quad(e2, f.structure ? mix(slab, glow, 0.6f) : mix(slab, FL_BLACK, 0.06f), edge);
    }
    // La cubierta con las placas solares.
    {
      double z = 5 * FH;
      double a[4][3] = {{0, 0, z}, {W, 0, z}, {W, D, z}, {0, D, z}};
      quad(a, f.roof ? mix(slab, glow, 0.35f) : slab, edge);
      for (int r = 0; r < 3; r++)
        for (int k = 0; k < 6; k++) {
          double px = 0.8 + k * 1.45, py = 0.8 + r * 1.9;
          double q[4][3] = {{px, py, z + 0.12}, {px + 1.2, py, z + 0.12}, {px + 1.2, py + 1.5, z + 0.12}, {px, py + 1.5, z + 0.12}};
          Fl_Color pan = f.roof ? mix(0x1e3a8a00, glow, 0.45f) : 0x1e40af00;
          quad(q, pan, mix(pan, FL_WHITE, 0.3f));
        }
    }
    // Instalaciones: montantes que suben por las plantas.
    if (f.risers) {
      fl_line_style(FL_SOLID | FL_CAP_ROUND, 3);
      for (double rx : {2.5, 5.5, 8.5}) {
        int X0, Y0, X1, Y1;
        P(rx, D, 0.2, X0, Y0);
        P(rx, D, 5 * FH - 0.2, X1, Y1);
        fl_color(glow);
        fl_line(X0, Y0, X1, Y1);
        for (int i = 0; i < 5; i++) {
          int a, b2, c2, d2;
          P(rx, D, i * FH + 1.2, a, b2);
          P(rx + 0.9, D, i * FH + 1.2, c2, d2);
          fl_line(a, b2, c2, d2);
        }
      }
      fl_line_style(0);
    }
    // Abajo: los elementos IFC vinculados.
    int ly = y() + h() - 50;
    fl_color(t.card);
    fl_rounded_rectf(x() + 12, ly, w() - 24, 38, 5);
    fl_color(t.border);
    fl_rounded_rect(x() + 12, ly, w() - 24, 38, 5);
    icon(I_CUBE, x() + 20, ly + 10, 18, t.muted, glow);
    fl_font(FL_HELVETICA, 12);
    fl_color(t.ink2);
    std::string ids;
    for (auto& i : f.ids) ids += (ids.empty() ? "" : "  ·  ") + i;
    fl_draw(fit(f.title.empty() ? tx::BIM_PICK : f.title, w() - 70).c_str(), x() + 46, ly + 2, w() - 70, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    fl_color(t.link);
    fl_draw(fit(ids.empty() ? std::string(tx::BIM_NOIDS) : ids, w() - 70).c_str(), x() + 46, ly + 18, w() - 70, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    fl_pop_clip();
  }
};

// ---- el panel de costes: coste, venta, margen, en qué se va el dinero y las horas
struct CostData {
  std::string title, code;
  double cost = 0, sale = 0, acc[N_COUNT] = {0}, hours[2] = {0, 0};
  std::string cur = "EUR";
  bool empty = true;
};
class CostView : public Fl_Widget {
public:
  CostData d;
  CostView(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void draw() override {
    const Theme& t = T();
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    if (d.empty) {
      fl_font(FL_HELVETICA, 13);
      fl_color(t.muted);
      fl_draw(tx::COST_PICK, x() + 20, y() + 20, w() - 40, 60, FL_ALIGN_CENTER | FL_ALIGN_WRAP);
      return;
    }
    fl_push_clip(x(), y(), w(), h());
    int X = x() + 16, Y = y() + 12, W = w() - 32;
    fl_font(FL_HELVETICA_BOLD, 12);
    fl_color(t.muted);
    fl_draw(fit(d.code + "  " + d.title, W).c_str(), X, Y, W, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    Y += 26;
    // Tres cifras.
    double mg = d.cost > 0 ? (d.sale / d.cost - 1) * 100 : 0;
    std::string v[3] = {money(d.cost, d.cur), money(d.sale, d.cur), pct(mg)};
    const char* k[3] = {tx::K_COST, tx::K_SALE, tx::K_MARGIN};
    int bw = W / 3;
    for (int i = 0; i < 3; i++) {
      fl_font(FL_HELVETICA, 11);
      fl_color(t.muted);
      fl_draw(k[i], X + i * bw, Y, bw - 6, 14, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      fl_font(FL_HELVETICA_BOLD, i == 1 ? 15 : 14);
      fl_color(i == 1 ? t.accent : i == 2 ? (mg >= 0 ? 0x16a34a00 : 0xdc262600) : t.ink);
      fl_draw(fit(v[i], bw - 6).c_str(), X + i * bw, Y + 15, bw - 6, 20, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    }
    Y += 48;
    // Un anillo con el desglose por naturaleza.
    double sum = 0;
    for (double a : d.acc) sum += std::max(0.0, a);
    int R = std::min(70, (h() - (Y - y()) - 60) / 2);
    if (R > 20) {
      int cx = X + R + 4, cy = Y + R + 6;
      double a0 = 90;
      for (int i = 0; i < N_COUNT; i++) {
        if (d.acc[i] <= 0.004 || sum <= 0) continue;
        double span = 360 * d.acc[i] / sum;
        fl_color(nat_color(i));
        fl_pie(cx - R, cy - R, 2 * R, 2 * R, a0 - span, a0);
        a0 -= span;
      }
      if (sum <= 0) {
        fl_color(t.border);
        fl_pie(cx - R, cy - R, 2 * R, 2 * R, 0, 360);
      }
      fl_color(t.card);
      fl_pie(cx - R + 16, cy - R + 16, 2 * R - 32, 2 * R - 32, 0, 360);
      fl_font(FL_HELVETICA, 10);
      fl_color(t.muted);
      fl_draw(tx::K_DIRECT, cx - R, cy - 16, 2 * R, 14, FL_ALIGN_CENTER);
      fl_font(FL_HELVETICA_BOLD, 12);
      fl_color(t.ink);
      fl_draw(number(sum, 0).c_str(), cx - R, cy - 2, 2 * R, 16, FL_ALIGN_CENTER);
      // La leyenda.
      int lx = cx + R + 18, lw = X + W - lx, ly = Y + 4;
      for (int i = 0; i < N_COUNT; i++) {
        if (d.acc[i] <= 0.004) continue;
        fl_color(nat_color(i));
        fl_rounded_rectf(lx, ly + 4, 9, 9, 2);
        fl_font(FL_HELVETICA, 12);
        fl_color(t.ink2);
        fl_draw(fit(nat_name(i), lw - 70).c_str(), lx + 15, ly, lw - 15, 17, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
        fl_font(FL_HELVETICA_BOLD, 12);
        fl_color(t.ink);
        fl_draw((number(sum > 0 ? d.acc[i] * 100 / sum : 0, 1) + " %").c_str(), lx, ly, lw, 17, FL_ALIGN_RIGHT | FL_ALIGN_INSIDE);
        ly += 21;
      }
      Y = std::max(Y + 2 * R + 20, ly + 6);
    }
    // Las horas.
    fl_color(t.border);
    fl_xyline(X, Y, X + W);
    Y += 10;
    fl_font(FL_HELVETICA, 12);
    fl_color(t.ink2);
    fl_draw(fmt(tx::K_HOURS, {number(d.hours[0], 1), number(d.hours[1], 1)}).c_str(), X, Y, W, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    fl_pop_clip();
  }
};

// ---- el resumen de la obra (Informes)
class Summary : public Fl_Widget {
public:
  const Budget* b = nullptr;
  double acc[N_COUNT] = {0}, hours[2] = {0, 0};
  int n_ch = 0, n_it = 0, n_res = 0;
  std::string file;
  Summary(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void refresh(const Budget* bb, const std::string& f) {
    b = bb;
    file = f;
    for (double& v : acc) v = 0;
    hours[0] = hours[1] = 0;
    n_ch = n_it = n_res = 0;
    if (b) {
      b->breakdown(b->root, 1, acc, hours);
      b->count(b->root, n_ch, n_it);
      for (auto& [k, x] : b->c) n_res += is_resource(x.kind) ? 1 : 0;
    }
    redraw();
  }
  void draw() override {
    const Theme& t = T();
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    if (!b) return;
    fl_push_clip(x(), y(), w(), h());
    int X = x() + 24, Y = y() + 18, colw = std::min(420, (w() - 72) / 2), kw = 170;
    auto head = [&](const char* s, int xx, int& yy, int ww) {
      fl_font(FL_HELVETICA_BOLD, 13);
      fl_color(t.ink);
      fl_draw(s, xx, yy, ww, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      yy += 22;
      fl_color(t.border);
      fl_xyline(xx, yy, xx + ww);
      yy += 8;
    };
    auto row = [&](const std::string& k, const std::string& v, int& yy, bool strong = false, Fl_Color vc = 0) {
      fl_font(FL_HELVETICA, 13);
      fl_color(t.muted);
      fl_draw(k.c_str(), X, yy, kw, 20, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      fl_font(strong ? FL_HELVETICA_BOLD : FL_HELVETICA, strong ? 15 : 13);
      fl_color(vc ? vc : strong ? t.ink : t.ink2);
      fl_draw(fit(v, colw - kw).c_str(), X + kw, yy, colw - kw, 20, FL_ALIGN_RIGHT | FL_ALIGN_INSIDE);
      yy += strong ? 26 : 22;
    };
    int yy = Y;
    const Concept* r = b->get(b->root);
    head(tx::S_WORK, X, yy, colw);
    row(tx::S_NAME, r ? r->name : "", yy);
    row(tx::S_OWNER, b->owner.empty() ? "—" : b->owner, yy);
    row(tx::S_FILE, file.empty() ? "—" : file, yy);
    row(tx::S_SOURCE, b->source.empty() ? "—" : b->source, yy);
    row(tx::S_CONTENT, fmt(tx::S_COUNTS, {std::to_string(n_ch), std::to_string(n_it), std::to_string(n_res)}), yy);
    yy += 10;
    head(tx::S_TOTALS, X, yy, colw);
    double pem = b->total(b->root);
    // Estándar (PEM, GG, BI, IVA) o APU (costo directo y AIU).
    auto rows = b->closing(pem);
    for (size_t i = 0; i < rows.size(); i++)
      row(rows[i].label, money(rows[i].v, b->currency), yy, rows[i].strong, i + 1 == rows.size() ? t.accent : 0);
    row(tx::S_CALC, b->calc == 1 ? tx::CALC_APU : tx::CALC_STD, yy);
    yy += 10;
    head(tx::S_SALES, X, yy, colw);
    double sale = b->sale_total(b->root);
    row(tx::S_SALE, money(sale, b->currency), yy, true, t.accent);
    row(tx::S_PROFIT, money(sale - pem, b->currency), yy, false, sale >= pem ? 0x16a34a00 : 0xdc262600);
    row(tx::S_MARGIN, pct(pem > 0 ? (sale / pem - 1) * 100 : 0), yy);
    row(tx::S_HOURS, fmt(tx::S_HOURS_V, {number(hours[0], 1), number(hours[1], 1)}), yy);
    // Lo certificado a origen (en la última certificación).
    if (!b->certs.empty()) {
      CertTotals ct = cert_totals(cert_rows(*b, b->certs.size() - 1));
      row(fmt(tx::S_CERT, {std::to_string(b->certs.size())}), money(ct.origin, b->currency) + "  (" + number(ct.budget > 0 ? ct.origin * 100 / ct.budget : 0, 1) + " %)", yy);
    }
    // A la derecha: en qué se va el dinero y los capítulos.
    int RX = X + colw + 48, RW = x() + w() - RX - 24, ry = Y;
    head(tx::S_NATURE, RX, ry, RW);
    double sum = 0;
    for (double v : acc) sum += std::max(0.0, v);
    for (int i = 0; i < N_COUNT; i++) {
      if (acc[i] < 0.005) continue;
      double pc = sum > 0 ? acc[i] / sum : 0;
      fl_font(FL_HELVETICA, 13);
      fl_color(t.ink2);
      fl_draw(nat_name(i), RX, ry, RW, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      fl_font(FL_HELVETICA_BOLD, 13);
      fl_color(t.ink);
      fl_draw((number(pc * 100, 1) + " %   " + money(acc[i], b->currency)).c_str(), RX, ry, RW, 18, FL_ALIGN_RIGHT | FL_ALIGN_INSIDE);
      fl_color(t.hover);
      fl_rounded_rectf(RX, ry + 21, RW, 8, 4);
      fl_color(nat_color(i));
      fl_rounded_rectf(RX, ry + 21, std::max(6, (int)(RW * pc)), 8, 4);
      ry += 38;
    }
    ry += 8;
    head(tx::S_CHAPTERS, RX, ry, RW);
    double mx = 0.01;
    auto ls = b->lines(b->root);
    for (auto& l : ls) mx = std::max(mx, l.sale);
    for (auto& l : ls) {
      if (ry + 24 > y() + h()) break;
      const Concept* c = b->get(l.code);
      fl_color(mix(t.card, t.accent, t.dark ? 0.25f : 0.10f));
      fl_rectf(RX, ry, (int)(RW * l.sale / mx), 22);
      fl_color(mix(t.card, t.accent, t.dark ? 0.5f : 0.3f));
      fl_rectf(RX, ry, (int)(RW * l.amount / mx), 22);
      fl_font(FL_HELVETICA_BOLD, 12);
      fl_color(t.ink);
      fl_draw(Budget::bare(l.code).c_str(), RX + 6, ry, 60, 22, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      std::string am = money(l.amount, b->currency) + "  →  " + money(l.sale, b->currency);
      int aw = (int)fl_width(am.c_str());
      fl_draw(am.c_str(), RX, ry, RW - 6, 22, FL_ALIGN_RIGHT | FL_ALIGN_INSIDE);
      fl_font(FL_HELVETICA, 12);
      fl_color(t.ink2);
      if (c) fl_draw(fit(c->name, RW - 90 - aw).c_str(), RX + 62, ry, RW - 80 - aw, 22, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
      ry += 26;
    }
    fl_pop_clip();
  }
};

// ---- los filtros del banco de precios (chips)
class Chips : public Fl_Widget {
public:
  std::vector<std::string> labels;
  std::vector<Kind> kinds;
  int cur = 0;
  std::function<void(int)> on_pick;
  Chips(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void draw() override {
    const Theme& t = T();
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    int cx = x() + 14;
    fl_font(FL_HELVETICA, 12);
    for (size_t i = 0; i < labels.size(); i++) {
      int cw = (int)fl_width(labels[i].c_str()) + 26;
      bool on = (int)i == cur;
      fl_color(on ? t.accent : t.hover);
      fl_rounded_rectf(cx, y() + 6, cw, h() - 12, (h() - 12) / 2);
      if (i > 0 && i - 1 < kinds.size() && !on) {
        fl_color(kind_color(kinds[i - 1]));
        fl_pie(cx + 9, y() + h() / 2 - 3, 6, 6, 0, 360);
      }
      fl_color(on ? FL_WHITE : t.ink2);
      fl_draw(labels[i].c_str(), cx + (i > 0 && !on ? 6 : 0), y(), cw, h(), FL_ALIGN_CENTER);
      cx += cw + 8;
    }
  }
  int handle(int e) override {
    if (e != FL_PUSH) return Fl_Widget::handle(e);
    int cx = x() + 14;
    fl_font(FL_HELVETICA, 12);
    for (size_t i = 0; i < labels.size(); i++) {
      int cw = (int)fl_width(labels[i].c_str()) + 26;
      if (Fl::event_x() >= cx && Fl::event_x() < cx + cw) {
        cur = (int)i;
        redraw();
        if (on_pick) on_pick(cur);
        return 1;
      }
      cx += cw + 8;
    }
    return 1;
  }
};

// ---- el rótulo que sigue al ratón al arrastrar partidas
class Ghost : public Fl_Widget {
public:
  std::string text;
  Ghost() : Fl_Widget(0, 0, 10, 10) {}
  void draw() override {
    const Theme& t = T();
    fl_color(t.card);
    fl_rounded_rectf(x(), y(), w(), h(), 5);
    fl_color(t.accent);
    fl_rounded_rect(x(), y(), w(), h(), 5);
    icon(I_ITEM, x() + 6, y() + (h() - 16) / 2, 16, t.muted, t.accent);
    fl_font(FL_HELVETICA, 12);
    fl_color(t.ink);
    fl_draw(text.c_str(), x() + 26, y(), w() - 30, h(), FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
  }
  void show_at(int px, int py) {
    fl_font(FL_HELVETICA, 12);
    int gw = (int)fl_width(text.c_str()) + 38, gx = px + 14;
    // Sin salirse de la ventana: si no cabe a la derecha del ratón, a su izquierda.
    if (parent() && gx + gw > parent()->w() - 4) gx = std::max(4, px - gw - 10);
    resize(gx, py + 10, gw, 26);
    show();
    if (window()) window()->redraw();
  }
};
// ---- el diagrama de Gantt: una barra por fila de la tabla de al lado
struct GRow {
  bool summary = false, task = false, crit = false, late = false, milestone = false;
  int s = 0, f = 0;          // primer y último día (fechas)
  double done = 0;
  int bs = 0, bf = 0, dl = 0;
};
struct GLink {
  int from, to, type;
  bool crit;
};
inline void dashed_v(int x, int y0, int y1, int on = 4, int off = 3) {
  for (int y = y0; y < y1; y += on + off) fl_line(x, y, x, std::min(y1, y + on));
}
inline void dashed_h(int x0, int x1, int y, int on = 5, int off = 4) {
  for (int x = x0; x < x1; x += on + off) fl_line(x, y, std::min(x1, x + on), y);
}
class Gantt : public Fl_Group {
public:
  Grid* grid = nullptr;
  std::vector<GRow> rows;
  std::vector<GLink> links;
  int d0 = 0, d1 = 0, status = 0;
  std::string week = "1111100";
  std::set<int> hol;
  double ppd = 10;
  int xoff = 0, cur = -1;
  bool crit_on = true, fitted = false;
  Fl_Scrollbar* hs = nullptr;
  std::function<void(int)> on_select;
  std::function<void(int, int, int)> on_drag;   // fila, mover días, alargar días
  int drag_r = -1, drag_mode = 0, drag_x0 = 0, drag_dx = 0;
  static const int HEAD = 32, SB = 14;

  Gantt(int X, int Y, int W, int H) : Fl_Group(X, Y, W, H) {
    box(FL_NO_BOX);
    hs = new Fl_Scrollbar(X, Y + H - SB, W, SB);
    hs->type(FL_HORIZONTAL);
    hs->box(FL_FLAT_BOX);
    hs->callback([](Fl_Widget* w, void*) {
      auto* g = (Gantt*)w->parent();
      g->xoff = (int)((Fl_Scrollbar*)w)->value();
      g->redraw();
    });
    end();
  }
  bool works(int day) const { return week.size() == 7 && week[(size_t)weekday(day)] == '1' && !hol.count(day); }
  int X(double day) const { return x() + (int)std::lround((day - d0) * ppd) - xoff; }
  int content_w() const { return (int)std::ceil((d1 - d0 + 1) * ppd) + 40; }
  void fit() {
    int n = std::max(1, d1 - d0 + 1);
    ppd = std::max(1.5, std::min(40.0, (w() - 60) / (double)n));
    xoff = 0;
    fitted = true;
    sync();
  }
  void zoom(double f, int at_x) {
    double day = d0 + (at_x - x() + xoff) / ppd;
    ppd = std::max(1.5, std::min(48.0, ppd * f));
    xoff = (int)std::lround((day - d0) * ppd) - (at_x - x());
    sync();
    redraw();
  }
  void sync() {
    int cw = content_w(), vw = w();
    xoff = std::max(0, std::min(xoff, std::max(0, cw - vw)));
    hs->value(xoff, vw, 0, std::max(cw, vw));
    hs->color(T().card);
    hs->selection_color(mix(T().card, T().muted, 0.5f));
  }
  void resize(int X0, int Y0, int W, int H) override {
    Fl_Widget::resize(X0, Y0, W, H);
    hs->resize(X0, Y0 + H - SB, W, SB);
    sync();
  }
  int row_y(int r) const { return grid ? grid->row_screen_y(r) : y() + HEAD + r * 30; }
  int row_at(int Y) const {
    if (!grid) return -1;
    for (size_t r = 0; r < rows.size(); r++) {
      int ry = row_y((int)r);
      if (Y >= ry && Y < ry + 30) return (int)r;
    }
    return -1;
  }
  // Las x de la barra de una fila (con el arrastre en curso).
  void bar_x(int r, int& x1, int& x2) const {
    const GRow& g = rows[(size_t)r];
    int mv = 0, rs = 0;
    if (r == drag_r && drag_mode) {
      int days = (int)std::lround(drag_dx / ppd);
      (drag_mode == 1 ? mv : rs) = days;
    }
    x1 = X(g.s + mv);
    x2 = std::max(x1 + 2, X(g.f + 1 + mv + rs));
  }
  void draw() override {
    const Theme& t = T();
    fl_push_clip(x(), y(), w(), h());
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    int top = y() + HEAD, bot = y() + h() - SB;
    int first = d0 + (int)std::floor(xoff / ppd), last = d0 + (int)std::ceil((xoff + w()) / ppd) + 1;
    // Los días sin trabajo y los meses.
    fl_push_clip(x(), top, w(), bot - top);
    for (int d = first; d <= last; d++) {
      int a = X(d), b = X(d + 1);
      if (!works(d) && ppd >= 2.5) {
        fl_color(mix(t.card, t.border, t.dark ? 0.55f : 0.45f));
        fl_rectf(a, top, std::max(1, b - a), bot - top);
      }
      int yy, mm, dd;
      civil(d, yy, mm, dd);
      if (dd == 1) {
        fl_color(t.border);
        fl_line(a, top, a, bot);
      }
    }
    // Filas: la elegida y las rayas.
    for (size_t r = 0; r < rows.size(); r++) {
      int ry = row_y((int)r);
      if (ry > bot || ry + 30 < top) continue;
      if ((int)r == cur) {
        fl_color(t.sel);
        fl_rectf(x(), ry, w(), 30);
      }
      fl_color(mix(t.card, t.border, 0.6f));
      fl_line(x(), ry + 29, x() + w(), ry + 29);
    }
    // Los vínculos, debajo de las barras.
    fl_line_style(FL_SOLID, 1);
    for (auto& l : links) {
      if (l.from < 0 || l.to < 0 || l.from >= (int)rows.size() || l.to >= (int)rows.size()) continue;
      int ya = row_y(l.from) + 15, yb = row_y(l.to) + 15;
      if ((ya < top - 400 && yb < top - 400) || (ya > bot + 400 && yb > bot + 400)) continue;
      int a1, a2, b1, b2;
      bar_x(l.from, a1, a2);
      bar_x(l.to, b1, b2);
      bool from_end = l.type == L_FC || l.type == L_FF, to_end = l.type == L_FF || l.type == L_CF;
      int sx = from_end ? a2 : a1, ex = to_end ? b2 : b1;
      fl_color(crit_on && l.crit ? mix(t.card, 0xdc262600, 0.75f) : mix(t.card, t.muted, 0.8f));
      int xm = from_end ? sx + 6 : sx - 6;
      if (!from_end && !to_end) xm = std::min(sx, ex) - 6;
      if (from_end && to_end) xm = std::max(sx, ex) + 6;
      int yv = yb + (yb > ya ? -7 : 7);
      fl_line(sx, ya, xm, ya);
      fl_line(xm, ya, xm, yv);
      if (!to_end && ex < xm) {   // la sucesora empieza antes: baja y entra por la izquierda
        fl_line(xm, yv, ex - 6, yv);
        fl_line(ex - 6, yv, ex - 6, yb);
        fl_line(ex - 6, yb, ex, yb);
      } else {
        fl_line(xm, yv, xm, yb);
        fl_line(xm, yb, ex, yb);
      }
      int dir = to_end ? -1 : 1;
      fl_polygon(ex, yb, ex - 5 * dir, yb - 4, ex - 5 * dir, yb + 4);
    }
    // Las barras.
    for (size_t r = 0; r < rows.size(); r++) {
      const GRow& g = rows[r];
      int ry = row_y((int)r);
      if (ry > bot || ry + 30 < top || (!g.task && !g.summary)) continue;
      int x1, x2;
      bar_x((int)r, x1, x2);
      if (g.bs) {   // la línea base, gris, debajo
        fl_color(mix(t.card, t.muted, 0.55f));
        fl_rectf(X(g.bs), ry + 23, std::max(2, X(g.bf + 1) - X(g.bs)), 4);
      }
      if (g.summary) {
        fl_color(t.dark ? 0xcbd5e100 : 0x33415500);
        fl_rectf(x1, ry + 9, x2 - x1, 6);
        fl_polygon(x1, ry + 15, x1 + 6, ry + 15, x1, ry + 21);
        fl_polygon(x2, ry + 15, x2 - 6, ry + 15, x2, ry + 21);
        continue;
      }
      Fl_Color c = crit_on && g.crit ? 0xdc262600 : t.dark ? 0x3b82f600 : 0x2563eb00;
      if (g.milestone) {
        fl_color(c);
        fl_polygon(x1, ry + 7, x1 + 8, ry + 15, x1, ry + 23, x1 - 8, ry + 15);
      } else {
        fl_color(mix(c, t.card, 0.25f));
        fl_rounded_rectf(x1, ry + 8, x2 - x1, 14, 3);
        if (g.done > 0) {
          fl_color(mix(c, FL_BLACK, 0.35f));
          int pw = (int)std::lround((x2 - x1) * std::min(100.0, g.done) / 100);
          fl_rounded_rectf(x1, ry + 12, std::max(2, pw), 6, 2);
        }
        if (r == (size_t)drag_r && drag_mode) {
          fl_color(t.ink);
          fl_rounded_rect(x1, ry + 8, x2 - x1, 14, 3);
        }
      }
      if (g.done > 0 && x2 + 40 < x() + w()) {
        fl_font(FL_HELVETICA, 11);
        fl_color(t.muted);
        fl_draw((number(g.done, 0) + " %").c_str(), x2 + 5, ry + 19);
      }
      if (g.dl) {   // la fecha límite: una flecha verde (roja si no llega)
        int dx = X(g.dl + 1);
        fl_color(g.late ? 0xdc262600 : 0x16a34a00);
        fl_polygon(dx - 5, ry + 2, dx + 5, ry + 2, dx, ry + 8);
        fl_line(dx, ry + 8, dx, ry + 26);
      }
    }
    // La fecha de estado: una línea azul discontinua.
    if (status) {
      int sx = X(status + 1);
      fl_color(0x0ea5e900);
      fl_line_style(FL_SOLID, 2);
      dashed_v(sx, top, bot, 6, 4);
      fl_line_style(0);
    }
    fl_pop_clip();
    // La cabecera: meses arriba, días o semanas abajo.
    fl_color(t.card);
    fl_rectf(x(), y(), w(), HEAD);
    fl_color(t.border);
    fl_line(x(), y() + HEAD - 1, x() + w(), y() + HEAD - 1);
    fl_line(x(), y() + 16, x() + w(), y() + 16);
    fl_font(FL_HELVETICA_BOLD, 11);
    int m0y, m0m, m0d;
    civil(first, m0y, m0m, m0d);
    for (int d = days_from_civil(m0y, m0m, 1); d <= last; d++) {   // desde el mes de la izquierda
      int yy, mm, dd;
      civil(d, yy, mm, dd);
      if (dd != 1) continue;
      int a = X(d), b = X(days_from_civil(mm == 12 ? yy + 1 : yy, mm == 12 ? 1 : mm + 1, 1));
      std::string lab = month_name(mm) + (ppd * 30 > 70 ? " " + std::to_string(yy) : "");
      fl_color(t.border);
      fl_line(a, y(), a, y() + 16);
      fl_color(t.ink2);
      int lx = std::max(a, x()) + 4;
      if (lx + (int)fl_width(lab.c_str()) < b) fl_draw(lab.c_str(), lx, y() + 12);
    }
    fl_font(FL_HELVETICA, 10);
    for (int d = first; d <= last; d++) {
      int yy, mm, dd;
      civil(d, yy, mm, dd);
      int a = X(d);
      bool label = ppd >= 15 || (ppd >= 4 && weekday(d) == 0);
      if (!label) continue;
      fl_color(mix(t.card, t.border, 0.8f));
      fl_line(a, y() + 17, a, y() + HEAD - 1);
      fl_color(works(d) ? t.muted : mix(t.muted, t.card, 0.4f));
      std::string s = std::to_string(dd);
      fl_draw(s.c_str(), a + 2, y() + 28);
    }
    if (status) {
      int sx = X(status + 1);
      fl_color(0x0ea5e900);
      fl_polygon(sx - 5, y() + HEAD - 7, sx + 5, y() + HEAD - 7, sx, y() + HEAD - 1);
    }
    fl_pop_clip();
    draw_child(*hs);
  }
  int handle(int e) override {
    switch (e) {
      case FL_PUSH: {
        if (Fl::event_y() >= y() + h() - SB) return Fl_Group::handle(e);
        int r = row_at(Fl::event_y());
        if (r < 0) return 1;
        if (on_select) on_select(r);
        const GRow& g = rows[(size_t)r];
        if (g.task && !g.milestone && Fl::event_button() == FL_LEFT_MOUSE) {
          int x1, x2;
          bar_x(r, x1, x2);
          int ex = Fl::event_x();
          if (ex >= x1 - 2 && ex <= x2 + 4) {
            drag_r = r;
            drag_mode = ex >= x2 - 5 ? 2 : 1;
            drag_x0 = ex;
            drag_dx = 0;
          }
        }
        return 1;
      }
      case FL_DRAG:
        if (drag_r >= 0) {
          drag_dx = Fl::event_x() - drag_x0;
          redraw();
        }
        return 1;
      case FL_RELEASE:
        if (drag_r >= 0) {
          int r = drag_r, mode = drag_mode, days = (int)std::lround(drag_dx / ppd);
          drag_r = -1;
          drag_mode = 0;
          drag_dx = 0;
          if (days && on_drag) on_drag(r, mode == 1 ? days : 0, mode == 2 ? days : 0);
          redraw();
        }
        return 1;
      case FL_MOVE: {
        int r = row_at(Fl::event_y());
        Fl_Cursor c = FL_CURSOR_DEFAULT;
        if (r >= 0 && rows[(size_t)r].task && !rows[(size_t)r].milestone) {
          int x1, x2;
          bar_x(r, x1, x2);
          int ex = Fl::event_x();
          if (ex >= x2 - 5 && ex <= x2 + 4) c = FL_CURSOR_WE;
          else if (ex >= x1 && ex < x2) c = FL_CURSOR_MOVE;
        }
        if (window()) window()->cursor(c);
        return 1;
      }
      case FL_LEAVE:
        if (window()) window()->cursor(FL_CURSOR_DEFAULT);
        return 1;
      case FL_MOUSEWHEEL:
        if (Fl::event_state() & (FL_CTRL | FL_COMMAND)) {
          zoom(Fl::event_dy() < 0 ? 1.25 : 0.8, Fl::event_x());
        } else if (Fl::event_dx()) {
          xoff += Fl::event_dx() * 30;
          sync();
          redraw();
        } else if (grid) {
          grid->scroll_rows(Fl::event_dy() * 3);
        }
        return 1;
      case FL_ENTER:
        return 1;
    }
    return Fl_Group::handle(e);
  }
};

// ---- el histograma de un recurso: horas por día y su máximo
class ResChart : public Fl_Widget {
public:
  std::vector<double> v;
  std::vector<int> dates;   // la fecha de cada día laborable
  double cap = 0;
  std::string title, note;
  int status = 0;
  ResChart(int X, int Y, int W, int H) : Fl_Widget(X, Y, W, H) {}
  void draw() override {
    const Theme& t = T();
    fl_push_clip(x(), y(), w(), h());
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    fl_font(FL_HELVETICA_BOLD, 13);
    fl_color(t.ink);
    fl_draw(fit(title, w() - 24).c_str(), x() + 12, y() + 20);
    fl_font(FL_HELVETICA, 11);
    fl_color(t.muted);
    fl_draw(fit(note, w() - 24).c_str(), x() + 12, y() + 36);
    int L = x() + 54, R = x() + w() - 14, T0 = y() + 48, B = y() + h() - 24;
    if (v.empty() || R - L < 40 || B - T0 < 30) { fl_pop_clip(); return; }
    double peak = 0;
    for (double d : v) peak = std::max(peak, d);
    double top = std::max(peak, cap) * 1.15;
    if (top <= 0) top = 1;
    // La escala.
    double step = std::pow(10, std::floor(std::log10(top / 4)));
    for (double m : {1.0, 2.0, 5.0, 10.0})
      if (top / (step * m) <= 5) { step *= m; break; }
    fl_font(FL_HELVETICA, 10);
    for (double q = 0; q <= top; q += step) {
      int yy = B - (int)std::lround(q / top * (B - T0));
      fl_color(mix(t.card, t.border, 0.7f));
      fl_line(L, yy, R, yy);
      fl_color(t.muted);
      std::string s = number(q, 0) + " h";
      fl_draw(s.c_str(), x() + 4, yy - 6, L - x() - 10, 12, FL_ALIGN_RIGHT);
    }
    // Las barras: un día cada una (o la semana, si no caben).
    size_t n = v.size();
    int per = 1;
    while ((double)(R - L) * per / n < 2.5 && per < 64) per *= 2;
    double bw = (double)(R - L) * per / n;
    for (size_t i = 0; i < n; i += (size_t)per) {
      double m = 0;
      for (size_t j = i; j < std::min(n, i + (size_t)per); j++) m = std::max(m, v[j]);
      if (m <= 0) continue;
      int bx = L + (int)std::lround((double)(R - L) * i / n), bh = (int)std::lround(m / top * (B - T0));
      fl_color(cap > 0 && m > cap + 1e-6 ? 0xdc262600 : 0x0d948800);
      fl_rectf(bx, B - bh, std::max(1, (int)bw - (bw > 4 ? 1 : 0)), bh);
    }
    // El máximo.
    if (cap > 0) {
      int cy = B - (int)std::lround(cap / top * (B - T0));
      fl_color(0xdc262600);
      fl_line_style(FL_SOLID, 2);
      dashed_h(L, R, cy, 8, 5);
      fl_line_style(0);
    }
    // Los meses abajo.
    fl_color(t.border);
    fl_line(L, B, R, B);
    fl_color(t.muted);
    int lastm = -1, lastx = -100;
    for (size_t i = 0; i < n && i < dates.size(); i++) {
      int yy, mm, dd;
      civil(dates[i], yy, mm, dd);
      if (mm == lastm) continue;
      lastm = mm;
      int bx = L + (int)std::lround((double)(R - L) * i / n);
      if (bx - lastx < 40) continue;
      lastx = bx;
      fl_line(bx, B, bx, B + 4);
      fl_draw(month_name(mm).c_str(), bx + 2, B + 15);
    }
    if (status && !dates.empty()) {
      size_t k = std::lower_bound(dates.begin(), dates.end(), status + 1) - dates.begin();
      int sx = L + (int)std::lround((double)(R - L) * k / n);
      fl_color(0x0ea5e900);
      fl_line_style(FL_SOLID, 2);
      dashed_v(sx, T0, B, 6, 4);
      fl_line_style(0);
    }
    fl_pop_clip();
  }
};

// ---- la curva S: lo previsto (línea base), lo programado, el valor ganado y el coste real
class SCurve : public Fl_Widget {
public:
  std::vector<int> dates;              // la fecha de cada día laborable
  std::vector<double> base, plan;      // acumulado al final de cada día
  std::vector<EvPoint> ev;
  Earned e;
  int status = 0;
  std::string cur = "EUR";
  const char* const* labels = nullptr;   // BAC, PV, EV, AC, SPI, CPI, EAC, previsto, programado, ganado, real
  SCurve(int X, int Y, int W, int H) : Fl_Widget(X, Y, W, H) {}
  void kpi(int X0, int Y0, int W0, const char* k, const std::string& v, Fl_Color c) {
    const Theme& t = T();
    fl_color(mix(t.card, t.border, 0.35f));
    fl_rounded_rectf(X0, Y0, W0, 44, 5);
    fl_font(FL_HELVETICA_BOLD, 10);
    fl_color(t.muted);
    fl_draw(k, X0 + 8, Y0 + 15);
    fl_font(FL_HELVETICA_BOLD, 14);
    fl_color(c ? c : t.ink);
    fl_draw(fit(v, W0 - 12).c_str(), X0 + 8, Y0 + 35);
  }
  void draw() override {
    const Theme& t = T();
    fl_push_clip(x(), y(), w(), h());
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    if (!labels) { fl_pop_clip(); return; }
    // Los indicadores.
    struct K { const char* k; std::string v; Fl_Color c; };
    auto idx = [&](double v) -> Fl_Color { return v <= 0 ? 0 : v < 0.98 ? 0xdc262600 : 0x16a34a00; };
    std::vector<K> ks = {{labels[0], money(e.bac, cur), 0}, {labels[1], money(e.pv, cur), 0}, {labels[2], money(e.ev, cur), 0x16a34a00},
                         {labels[3], money(e.ac, cur), 0xea580c00}, {labels[4], e.spi > 0 ? number(e.spi, 2) : "—", idx(e.spi)},
                         {labels[5], e.cpi > 0 ? number(e.cpi, 2) : "—", idx(e.cpi)}, {labels[6], money(e.eac, cur), 0}};
    int kw = std::max(80, (w() - 24 - 6 * 8) / 7);
    for (size_t i = 0; i < ks.size(); i++) kpi(x() + 12 + (int)i * (kw + 8), y() + 8, kw, ks[i].k, ks[i].v, ks[i].c);
    int L = x() + 70, R = x() + w() - 150, T0 = y() + 66, B = y() + h() - 22;
    if (dates.empty() || R - L < 60 || B - T0 < 30) { fl_pop_clip(); return; }
    int d0 = dates.front(), d1 = std::max(dates.back(), status ? status : 0);
    for (auto& p : ev) d1 = std::max(d1, p.day);
    double top = 0;
    for (double v : base) top = std::max(top, v);
    for (double v : plan) top = std::max(top, v);
    for (auto& p : ev) top = std::max(top, std::max(p.ev, p.ac));
    if (top <= 0) top = 1;
    top *= 1.08;
    auto PX = [&](int day) { return L + (int)std::lround((double)(R - L) * (day - d0) / std::max(1, d1 - d0 + 1)); };
    auto PY = [&](double v) { return B - (int)std::lround(v / top * (B - T0)); };
    fl_font(FL_HELVETICA, 10);
    for (int q = 0; q <= 4; q++) {
      double v = top / 1.08 * q / 4;
      int yy = PY(v);
      fl_color(mix(t.card, t.border, 0.7f));
      fl_line(L, yy, R, yy);
      fl_color(t.muted);
      std::string s = number(v / 1000, 0) + " k";
      fl_draw(s.c_str(), x() + 4, yy - 6, L - x() - 10, 12, FL_ALIGN_RIGHT);
    }
    int lastm = -1, lastx = -100;
    for (int d = d0; d <= d1; d++) {
      int yy, mm, dd;
      civil(d, yy, mm, dd);
      if (mm == lastm) continue;
      lastm = mm;
      int bx = PX(d);
      if (bx - lastx < 36) continue;
      lastx = bx;
      fl_color(t.border);
      fl_line(bx, B, bx, B + 4);
      fl_color(t.muted);
      fl_draw(month_name(mm).c_str(), bx + 2, B + 15);
    }
    fl_color(t.border);
    fl_line(L, B, R, B);
    auto curve = [&](const std::vector<double>& v, Fl_Color c, int wdt, bool dash) {
      if (v.empty()) return;
      fl_color(c);
      fl_line_style(FL_SOLID | (dash ? FL_DASH : 0), wdt);
      fl_begin_line();
      fl_vertex(PX(d0), PY(0));
      for (size_t i = 0; i < v.size() && i < dates.size(); i++) fl_vertex(PX(dates[i] + 1), PY(v[i]));
      fl_end_line();
      fl_line_style(0);
    };
    curve(base, mix(t.card, t.muted, 0.75f), 2, true);
    curve(plan, 0x2563eb00, 2, false);
    auto pts = [&](bool ac, Fl_Color c) {
      if (ev.empty()) return;
      fl_color(c);
      fl_line_style(FL_SOLID, 2);
      fl_begin_line();
      fl_vertex(PX(d0), PY(0));
      for (auto& p : ev) fl_vertex(PX(p.day + 1), PY(ac ? p.ac : p.ev));
      fl_end_line();
      fl_line_style(0);
      for (auto& p : ev) fl_pie(PX(p.day + 1) - 4, PY(ac ? p.ac : p.ev) - 4, 8, 8, 0, 360);
    };
    bool any_ac = false;
    for (auto& p : ev) any_ac = any_ac || p.ac > 0;
    if (any_ac) pts(true, 0xea580c00);
    pts(false, 0x16a34a00);
    if (status) {
      fl_color(0x0ea5e900);
      fl_line_style(FL_SOLID, 2);
      dashed_v(PX(status + 1), T0, B, 6, 4);
      fl_line_style(0);
    }
    // La leyenda.
    struct G { const char* k; Fl_Color c; bool dash; };
    std::vector<G> gs = {{labels[7], mix(t.card, t.muted, 0.75f), true}, {labels[8], 0x2563eb00, false}, {labels[9], 0x16a34a00, false}};
    if (any_ac) gs.push_back({labels[10], 0xea580c00, false});
    int ly = T0 + 6;
    fl_font(FL_HELVETICA, 11);
    for (auto& g : gs) {
      fl_color(g.c);
      fl_line_style(FL_SOLID | (g.dash ? FL_DASH : 0), 3);
      fl_line(R + 14, ly, R + 34, ly);
      fl_line_style(0);
      fl_color(t.ink2);
      fl_draw(g.k, R + 40, ly + 4);
      ly += 20;
    }
    fl_pop_clip();
  }
};
}  // namespace pb

// ============================================================ la IA: un chat con Claude sobre la obra
// La app habla con la API de mensajes de Anthropic por HTTP con curl (el de
// macOS y el de Windows 10 y posteriores), en otro hilo y en streaming (SSE):
// el texto aparece mientras llega. La clave va en un archivo de órdenes de
// curl que solo lee el usuario, nunca en la línea de órdenes.
namespace pb {

// ---- JSON: lo justo para leer los eventos de la API
struct Json {
  enum Type { NUL, BOOL, NUM, STR, ARR, OBJ } t = NUL;
  bool b = false;
  double n = 0;
  std::string s;
  std::vector<Json> a;
  std::vector<std::pair<std::string, Json>> o;
  const Json& operator[](const char* k) const {
    static const Json none;
    if (t == OBJ)
      for (auto& p : o)
        if (p.first == k) return p.second;
    return none;
  }
  const Json& operator[](size_t i) const {
    static const Json none;
    return t == ARR && i < a.size() ? a[i] : none;
  }
  std::string str() const { return t == STR ? s : ""; }
};
struct JsonIn {
  const std::string& s;
  size_t i = 0;
  bool ok = true;
  explicit JsonIn(const std::string& x) : s(x) {}
  void ws() {
    while (i < s.size() && (s[i] == ' ' || s[i] == '\n' || s[i] == '\r' || s[i] == '\t')) i++;
  }
  static void utf8(std::string& o, unsigned c) {
    if (c < 0x80) o += (char)c;
    else if (c < 0x800) { o += (char)(0xC0 | (c >> 6)); o += (char)(0x80 | (c & 0x3F)); }
    else if (c < 0x10000) { o += (char)(0xE0 | (c >> 12)); o += (char)(0x80 | ((c >> 6) & 0x3F)); o += (char)(0x80 | (c & 0x3F)); }
    else { o += (char)(0xF0 | (c >> 18)); o += (char)(0x80 | ((c >> 12) & 0x3F)); o += (char)(0x80 | ((c >> 6) & 0x3F)); o += (char)(0x80 | (c & 0x3F)); }
  }
  unsigned hex4() {
    if (i + 4 > s.size()) { ok = false; return 0; }
    unsigned v = (unsigned)std::strtoul(s.substr(i, 4).c_str(), nullptr, 16);
    i += 4;
    return v;
  }
  std::string string() {
    std::string o;
    i++;   // la comilla
    while (i < s.size() && s[i] != '"') {
      char c = s[i++];
      if (c != '\\') { o += c; continue; }
      if (i >= s.size()) break;
      char e = s[i++];
      switch (e) {
        case 'n': o += '\n'; break;
        case 't': o += '\t'; break;
        case 'r': o += '\r'; break;
        case 'b': o += '\b'; break;
        case 'f': o += '\f'; break;
        case 'u': {
          unsigned c1 = hex4();
          if (c1 >= 0xD800 && c1 < 0xDC00 && i + 6 <= s.size() && s[i] == '\\' && s[i + 1] == 'u') {
            i += 2;
            unsigned c2 = hex4();
            c1 = 0x10000 + ((c1 - 0xD800) << 10) + (c2 - 0xDC00);
          }
          utf8(o, c1);
          break;
        }
        default: o += e;
      }
    }
    if (i >= s.size()) ok = false;
    i++;
    return o;
  }
  Json value(int depth = 0) {
    Json j;
    ws();
    if (i >= s.size() || depth > 60) { ok = false; return j; }
    char c = s[i];
    if (c == '{') {
      j.t = Json::OBJ;
      i++;
      ws();
      if (i < s.size() && s[i] == '}') { i++; return j; }
      while (ok && i < s.size()) {
        ws();
        if (i >= s.size() || s[i] != '"') { ok = false; break; }
        std::string k = string();
        ws();
        if (i >= s.size() || s[i] != ':') { ok = false; break; }
        i++;
        j.o.push_back({k, value(depth + 1)});
        ws();
        if (i < s.size() && s[i] == ',') { i++; continue; }
        if (i < s.size() && s[i] == '}') { i++; break; }
        ok = false;
      }
    } else if (c == '[') {
      j.t = Json::ARR;
      i++;
      ws();
      if (i < s.size() && s[i] == ']') { i++; return j; }
      while (ok && i < s.size()) {
        j.a.push_back(value(depth + 1));
        ws();
        if (i < s.size() && s[i] == ',') { i++; continue; }
        if (i < s.size() && s[i] == ']') { i++; break; }
        ok = false;
      }
    } else if (c == '"') {
      j.t = Json::STR;
      j.s = string();
    } else if (s.compare(i, 4, "true") == 0) { j.t = Json::BOOL; j.b = true; i += 4; }
    else if (s.compare(i, 5, "false") == 0) { j.t = Json::BOOL; i += 5; }
    else if (s.compare(i, 4, "null") == 0) { i += 4; }
    else {
      char* end = nullptr;
      j.n = std::strtod(s.c_str() + i, &end);
      if (end == s.c_str() + i) { ok = false; return j; }
      j.t = Json::NUM;
      i = (size_t)(end - s.c_str());
    }
    return j;
  }
};
inline Json parse_json(const std::string& s, bool* ok = nullptr) {
  JsonIn in(s);
  Json j = in.value();
  in.ws();
  if (ok) *ok = in.ok && in.i >= s.size();
  return j;
}
// Un texto como cadena JSON.
inline std::string jstr(const std::string& s) {
  std::string o = "\"";
  for (unsigned char c : s) {
    switch (c) {
      case '"': o += "\\\""; break;
      case '\\': o += "\\\\"; break;
      case '\n': o += "\\n"; break;
      case '\r': o += "\\r"; break;
      case '\t': o += "\\t"; break;
      default:
        if (c < 0x20) {
          char b[8];
          std::snprintf(b, sizeof b, "\\u%04x", c);
          o += b;
        } else o += (char)c;
    }
  }
  return o + "\"";
}

// ---- la conversación
enum AiState { AI_OK, AI_ERROR, AI_STOPPED, AI_CUT };
struct ChatMsg {
  bool user = false;
  std::string text;   // lo que se ve
  std::string api;    // lo que se manda (con los datos de la obra, si cambiaron)
  int state = AI_OK;
};
const char* const AI_MODEL = "claude-opus-5-5";

// Las instrucciones, fijas durante toda la conversación (los datos de la obra
// van en los mensajes del usuario, así la caché del prompt se aprovecha).
inline std::string ai_system() { return tx::AI_SYSTEM; }

// El cuerpo de la petición: Opus 5.5 en streaming, esfuerzo medio, la
// respuesta de respaldo del servidor si el modelo declina («fallbacks») y la
// caché automática del prompt. Solo van los turnos que se completaron.
inline std::string ai_body(const std::string& model, const std::vector<ChatMsg>& chat) {
  std::string m;
  for (size_t i = 0; i < chat.size(); i++) {
    const ChatMsg& u = chat[i];
    if (!u.user) continue;
    bool last = i + 1 == chat.size();
    bool answered = i + 1 < chat.size() && !chat[i + 1].user && (chat[i + 1].state == AI_OK || chat[i + 1].state == AI_CUT) &&
                    !trim(chat[i + 1].text).empty();
    if (!last && !answered) continue;   // un turno que falló o se detuvo no se manda
    m += (m.empty() ? "" : ",") + std::string("{\"role\":\"user\",\"content\":") + jstr(u.api.empty() ? u.text : u.api) + "}";
    if (answered) m += ",{\"role\":\"assistant\",\"content\":" + jstr(chat[i + 1].text) + "}";
  }
  return "{\"model\":" + jstr(model.empty() ? AI_MODEL : model) +
         ",\"max_tokens\":64000,\"stream\":true,\"output_config\":{\"effort\":\"medium\"},\"fallbacks\":\"default\","
         "\"cache_control\":{\"type\":\"ephemeral\"},\"system\":" +
         jstr(ai_system()) + ",\"messages\":[" + m + "]}";
}

// ---- lo que la IA ve de la obra: datos, cierre, capítulos y partidas, la
// partida elegida con su descompuesto y las certificaciones.
inline const char* ai_kind(Kind k) {
  switch (k) {
    case K_MATERIAL: return tx::KN_MATERIAL;
    case K_LABOR: return tx::KN_LABOR;
    case K_EQUIP: return tx::KN_EQUIP;
    case K_SUB: return tx::KN_SUB;
    case K_PCT: return tx::KN_PCT;
    case K_ITEM: return tx::KN_ITEM;
    case K_CHAPTER: return tx::KN_CHAPTER;
    default: return tx::KN_OTHER;
  }
}
inline std::string ai_code(std::string c) {
  while (!c.empty() && c.back() == '#') c.pop_back();
  return c;
}
inline std::string ai_context(const Budget& b, const std::string& focus, size_t max_lines = 700) {
  std::string o;
  const Concept* r = b.get(b.root);
  o += fmt(tx::AI_C_HEAD, {r ? r->name : "", b.owner, b.currency, b.calc == 1 ? tx::CALC_APU : tx::CALC_STD}) + "\n";
  double pem = b.total(b.root);
  o += std::string(tx::AI_C_CLOSING) + "\n";
  for (auto& t : b.closing(pem)) o += "  " + t.label + ": " + number(t.v) + "\n";
  o += std::string(tx::AI_C_TREE) + "\n";
  size_t lines = 0, skipped = 0;
  std::function<void(const std::string&, double, int)> walk = [&](const std::string& code, double mult, int depth) {
    if (depth > 12) return;
    for (auto& l : b.lines(code)) {
      if (!is_group(l.kind) && l.kind != K_ITEM) continue;
      if (lines >= max_lines) { skipped++; continue; }
      const Concept* x = b.get(l.code);
      std::string pad((size_t)depth * 2 + 2, ' ');
      double amount = mult * l.amount;
      if (is_group(l.kind)) {
        o += pad + ai_code(l.code) + "  " + (x ? x->name : "") + "  = " + number(amount) +
             (pem > 0 ? "  (" + number(amount / pem * 100, 1) + " %)" : "") + "\n";
        lines++;
        walk(l.code, mult * l.qty, depth + 1);
      } else {
        o += pad + ai_code(l.code) + "  " + (x ? x->name : "") + ": " + qty(mult * l.qty) + " " + (x ? x->unit : "") + " × " +
             number(l.price) + " = " + number(amount) + (b.calc == 1 && x && x->rend > 0 ? "  [" + fmt(tx::AI_C_REND, {qty(x->rend)}) + "]" : "") + "\n";
        lines++;
      }
    }
  };
  walk(b.root, 1, 0);
  if (skipped) o += "  " + fmt(tx::AI_C_MORE, {std::to_string(skipped)}) + "\n";
  if (const Concept* f = focus.empty() ? nullptr : b.get(focus)) {
    o += fmt(tx::AI_C_FOCUS, {ai_code(focus), f->name, f->unit, number(b.unit(focus))}) + "\n";
    for (auto& l : b.lines(focus)) {
      const Concept* y = b.get(l.code);
      o += "  " + ai_code(l.code) + "  [" + ai_kind(l.kind) + "] " + (y ? y->name : "") + ": " +
           (l.kind == K_PCT ? qty(l.qty) + " %" : qty(l.qty) + " " + (y ? y->unit : "") + " × " + number(l.price)) + " = " + number(l.amount) + "\n";
    }
    if (!f->text.empty()) o += std::string(tx::AI_C_TEXT) + " " + f->text.substr(0, 1500) + "\n";
  }
  if (!b.certs.empty()) {
    auto rows = cert_rows(b, b.certs.size() - 1);
    CertTotals t = cert_totals(rows);
    o += fmt(tx::AI_C_CERT, {std::to_string(b.certs.size()), number(t.origin), number(t.budget > 0 ? t.origin / t.budget * 100 : 0, 1)}) + "\n";
  }
  return o;
}
// El mensaje que se manda: los datos de la obra (si cambiaron desde el último) y la pregunta.
inline std::string ai_user_text(const std::string& ctx, const std::string& last_ctx, const std::string& question) {
  if (ctx == last_ctx) return question;
  return "<obra>\n" + ctx + "</obra>\n\n" + question;
}

// ---- los eventos del streaming (SSE) y la respuesta entera
enum AiEv { EV_TEXT, EV_RESTART, EV_DONE, EV_ERROR, EV_CUT };
struct SseState {
  std::string buf, last, err, err_type, stop;
  int deltas = 0;
};
inline void sse_line(SseState& st, const std::string& line0, std::vector<std::pair<int, std::string>>& out) {
  std::string line = trim(line0);
  if (line.empty()) return;
  st.last = line;
  std::string payload;
  if (starts_with(line, "data:")) payload = trim(line.substr(5));
  else if (line[0] == '{') payload = line;   // un error HTTP: el cuerpo es un JSON sin «data:»
  else return;
  bool ok = false;
  Json j = parse_json(payload, &ok);
  if (!ok) return;
  std::string type = j["type"].str();
  if (type == "content_block_delta" && j["delta"]["type"].str() == "text_delta") {
    out.push_back({EV_TEXT, j["delta"]["text"].str()});
    st.deltas++;
  } else if (type == "content_block_start" && j["content_block"]["type"].str() == "fallback") {
    // El modelo declinó y sigue otro: lo escrito hasta aquí se descarta.
    out.push_back({EV_RESTART, ""});
  } else if (type == "message_delta") {
    std::string s = j["delta"]["stop_reason"].str();
    if (!s.empty()) st.stop = s;
  } else if (type == "error") {
    st.err = j["error"]["message"].str();
    st.err_type = j["error"]["type"].str();
    if (st.err.empty()) st.err = tx::ERR_AI_ANSWER;
  }
}
inline void sse_feed(SseState& st, const std::string& chunk, std::vector<std::pair<int, std::string>>& out) {
  st.buf += chunk;
  size_t p;
  while ((p = st.buf.find('\n')) != std::string::npos) {
    sse_line(st, st.buf.substr(0, p), out);
    st.buf.erase(0, p + 1);
  }
}
// Al terminar curl: el evento final (fin, cortada o el error en palabras).
inline std::pair<int, std::string> sse_finish(SseState& st, int exit_code) {
  std::vector<std::pair<int, std::string>> rest;
  if (!st.buf.empty()) { sse_line(st, st.buf, rest); st.buf.clear(); }
  int http = 0;
  if (!st.last.empty() && st.last.size() <= 3 && std::all_of(st.last.begin(), st.last.end(), [](char c) { return c >= '0' && c <= '9'; }))
    http = std::atoi(st.last.c_str());
  if (exit_code < 0) return {EV_ERROR, tx::ERR_NO_CURL_AI};
  if (http == 401 || st.err_type == "authentication_error") return {EV_ERROR, tx::ERR_AI_KEY};
  if (http == 429 || st.err_type == "rate_limit_error") return {EV_ERROR, tx::ERR_AI_LIMIT};
  if (http == 529 || st.err_type == "overloaded_error") return {EV_ERROR, tx::ERR_AI_BUSY};
  if (!st.err.empty()) return {EV_ERROR, st.err};
  if (st.stop == "refusal") return {EV_ERROR, tx::ERR_AI_REFUSAL};
  if (exit_code != 0 && st.deltas == 0) return {EV_ERROR, tx::ERR_AI_NETWORK};
  if (http >= 400) return {EV_ERROR, fmt(tx::ERR_AI_HTTP, {std::to_string(http)})};
  if (st.deltas == 0) return {EV_ERROR, tx::ERR_AI_ANSWER};
  if (st.stop == "max_tokens") return {EV_CUT, ""};
  return {EV_DONE, ""};
}
// Un texto como si llegara por streaming (las pruebas y las capturas, sin red).
inline std::string sse_of(const std::string& text) {
  std::string o = "event: message_start\ndata: {\"type\":\"message_start\",\"message\":{\"id\":\"msg_local\",\"type\":\"message\"}}\n\n";
  o += "event: content_block_start\ndata: {\"type\":\"content_block_start\",\"index\":0,\"content_block\":{\"type\":\"text\",\"text\":\"\"}}\n\n";
  for (size_t i = 0; i < text.size();) {
    size_t n = std::min<size_t>(text.size() - i, 24);
    while (i + n < text.size() && ((unsigned char)text[i + n] & 0xC0) == 0x80) n++;   // sin partir un carácter
    o += "event: content_block_delta\ndata: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":" +
         jstr(text.substr(i, n)) + "}}\n\n";
    i += n;
  }
  o += "event: message_delta\ndata: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"end_turn\"},\"usage\":{\"output_tokens\":12}}\n\n";
  o += "event: message_stop\ndata: {\"type\":\"message_stop\"}\n\n200\n";
  return o;
}

// ---- la clave: en el Llavero de macOS; en Windows y Linux, en un archivo
// de la carpeta de configuración que solo lee el usuario.
inline std::string sh_quote(const std::string& s) {
  std::string q = "'";
  for (char c : s) q += c == '\'' ? std::string("'\\''") : std::string(1, c);
  return q + "'";
}
inline bool write_private(const std::string& path, const std::string& data) {
#ifdef _WIN32
  return write_file(path, data);
#else
  int fd = ::open(path.c_str(), O_CREAT | O_WRONLY | O_TRUNC, 0600);
  if (fd < 0) return false;
  ::fchmod(fd, 0600);
  bool ok = ::write(fd, data.data(), data.size()) == (ssize_t)data.size();
  ::close(fd);
  return ok;
#endif
}
inline std::string ai_key_get(const std::string& dir, bool keychain) {
  std::string v;
#ifdef __APPLE__
  if (keychain) {
    FILE* p = popen("/usr/bin/security find-generic-password -a anthropic -s dmarlon-presupuestos -w 2>/dev/null", "r");
    if (p) {
      char buf[512];
      size_t n;
      while ((n = std::fread(buf, 1, sizeof buf, p)) > 0) v.append(buf, n);
      pclose(p);
    }
    return trim(v);
  }
#else
  (void)keychain;
#endif
  read_file(dir + "/anthropic.key", v);
  return trim(v);
}
inline bool ai_key_set(const std::string& dir, bool keychain, const std::string& value) {
  fl_make_path(dir.c_str());
#ifdef __APPLE__
  if (keychain) {
    std::string cmd = value.empty() ? std::string("/usr/bin/security delete-generic-password -a anthropic -s dmarlon-presupuestos >/dev/null 2>&1")
                                    : "/usr/bin/security add-generic-password -U -a anthropic -s dmarlon-presupuestos -w " + sh_quote(value) + " >/dev/null 2>&1";
    int r = std::system(cmd.c_str());
    return value.empty() || r == 0;
  }
#else
  (void)keychain;
#endif
  if (value.empty()) { std::remove((dir + "/anthropic.key").c_str()); return true; }
  return write_private(dir + "/anthropic.key", value);
}

// ---- curl en otro hilo: los trozos llegan a la ventana con Fl::awake
struct AiEvent {
  int job = 0, kind = EV_TEXT;
  std::string text;
};
inline std::function<void(const AiEvent&)>& ai_sink() {
  static std::function<void(const AiEvent&)> f;
  return f;
}
inline void ai_deliver(void* p) {
  AiEvent* e = (AiEvent*)p;
  if (ai_sink()) ai_sink()(*e);
  delete e;
}
struct AiJob {
  int id = 0;
  std::string cfg, data;
  std::atomic<bool> cancel{false};
};
inline std::atomic<int>& ai_counter() {
  static std::atomic<int> n{0};
  return n;
}
inline std::string ai_url() {
  const char* o = fl_getenv("DMS_BUDGET_AI_URL");
  return std::string(o ? o : "https://api.anthropic.com") + "/v1/messages";
}
inline std::string curl_q(const std::string& s) {
  std::string o = "\"";
  for (char c : s) {
    if (c == '"' || c == '\\') o += '\\';
    if (c == '\n' || c == '\r') continue;
    o += c;
  }
  return o + "\"";
}
#ifdef _WIN32
inline std::wstring ai_wide(const std::string& s) {
  unsigned n = fl_utf8towc(s.c_str(), (unsigned)s.size(), nullptr, 0);
  std::wstring w(n, L'\0');
  fl_utf8towc(s.c_str(), (unsigned)s.size(), &w[0], n + 1);
  return w;
}
#endif
// Corre curl con su archivo de órdenes; [chunk] recibe cada trozo de la salida
// según llega. Devuelve el código de salida de curl (-1: no se pudo lanzar).
inline int curl_stream(const std::string& cfg, const std::function<void(const std::string&)>& chunk, const std::atomic<bool>& cancel) {
#ifdef _WIN32
  SECURITY_ATTRIBUTES sa{sizeof(sa), nullptr, TRUE};
  HANDLE rd = nullptr, wr = nullptr;
  if (!CreatePipe(&rd, &wr, &sa, 0)) return -1;
  SetHandleInformation(rd, HANDLE_FLAG_INHERIT, 0);
  STARTUPINFOW si{};
  si.cb = sizeof(si);
  si.dwFlags = STARTF_USESTDHANDLES;
  si.hStdOutput = wr;
  si.hStdError = nullptr;
  si.hStdInput = nullptr;
  PROCESS_INFORMATION pi{};
  std::wstring cmd = L"curl.exe -K \"" + ai_wide(cfg) + L"\"";
  BOOL ok = CreateProcessW(nullptr, &cmd[0], nullptr, nullptr, TRUE, CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi);
  CloseHandle(wr);
  if (!ok) { CloseHandle(rd); return -1; }
  char buf[4096];
  DWORD n = 0;
  while (ReadFile(rd, buf, sizeof buf, &n, nullptr) && n > 0) {
    if (cancel) { TerminateProcess(pi.hProcess, 1); break; }
    chunk(std::string(buf, n));
  }
  CloseHandle(rd);
  WaitForSingleObject(pi.hProcess, INFINITE);
  DWORD code = 1;
  GetExitCodeProcess(pi.hProcess, &code);
  CloseHandle(pi.hProcess);
  CloseHandle(pi.hThread);
  return (int)code;
#else
  int fds[2];
  if (pipe(fds) != 0) return -1;
  const char* bin = access("/usr/bin/curl", X_OK) == 0 ? "/usr/bin/curl" : "curl";
  pid_t pid = fork();
  if (pid < 0) { ::close(fds[0]); ::close(fds[1]); return -1; }
  if (pid == 0) {
    dup2(fds[1], 1);
    int devnull = ::open("/dev/null", O_WRONLY);
    if (devnull >= 0) dup2(devnull, 2);
    ::close(fds[0]);
    ::close(fds[1]);
    execlp(bin, "curl", "-K", cfg.c_str(), (char*)nullptr);
    _exit(127);
  }
  ::close(fds[1]);
  char buf[4096];
  ssize_t n;
  while ((n = ::read(fds[0], buf, sizeof buf)) > 0) {
    if (cancel) { kill(pid, SIGTERM); break; }
    chunk(std::string(buf, (size_t)n));
  }
  ::close(fds[0]);
  int st = 0;
  waitpid(pid, &st, 0);
  if (WIFEXITED(st) && WEXITSTATUS(st) == 127) return -1;
  return WIFEXITED(st) ? WEXITSTATUS(st) : 1;
#endif
}
// Lanza la petición en otro hilo; devuelve el trabajo (para detenerlo).
inline std::shared_ptr<AiJob> ai_start(const std::string& dir, const std::string& key, const std::string& body) {
  auto job = std::make_shared<AiJob>();
  job->id = ++ai_counter();
  fl_make_path(dir.c_str());
  std::string stamp = std::to_string((long long)std::time(nullptr)) + "-" + std::to_string(job->id);
  job->cfg = dir + "/ai-" + stamp + ".cfg";
  job->data = dir + "/ai-" + stamp + ".json";
  std::string c = "url = " + curl_q(ai_url()) + "\n";
  for (const std::string& h : {std::string("Content-Type: application/json"), "x-api-key: " + key, std::string("anthropic-version: 2026-10-21"),
                               std::string("anthropic-beta: server-side-fallback-2026-07-01")})
    c += "header = " + curl_q(h) + "\n";
  c += "silent\nno-buffer\nmax-time = 900\nconnect-timeout = 20\nrequest = \"POST\"\n";
  c += "data-binary = " + curl_q("@" + job->data) + "\n";
  c += "write-out = \"\\n%{http_code}\\n\"\n";
  if (!write_private(job->data, body) || !write_private(job->cfg, c)) {
    std::remove(job->cfg.c_str());
    std::remove(job->data.c_str());
    Fl::awake(ai_deliver, new AiEvent{job->id, EV_ERROR, tx::ERR_AI_NETWORK});
    return job;
  }
  std::thread([job] {
    SseState st;
    int code = curl_stream(
        job->cfg,
        [&](const std::string& part) {
          std::vector<std::pair<int, std::string>> evs;
          sse_feed(st, part, evs);
          std::string text;
          for (auto& [k, t] : evs) {
            if (k == EV_RESTART) {
              if (!text.empty()) Fl::awake(ai_deliver, new AiEvent{job->id, EV_TEXT, text});
              text.clear();
              Fl::awake(ai_deliver, new AiEvent{job->id, EV_RESTART, ""});
            } else text += t;
          }
          if (!text.empty() && !job->cancel) Fl::awake(ai_deliver, new AiEvent{job->id, EV_TEXT, text});
        },
        job->cancel);
    std::remove(job->cfg.c_str());
    std::remove(job->data.c_str());
    if (job->cancel) return;
    auto fin = sse_finish(st, code);
    Fl::awake(ai_deliver, new AiEvent{job->id, fin.first, fin.second});
  }).detach();
  return job;
}

// ---- el texto de la IA, en limpio: sin Markdown, con viñetas
inline std::vector<std::pair<std::string, bool>> ai_lines(const std::string& text) {
  std::vector<std::pair<std::string, bool>> out;   // (línea, negrita)
  for (std::string l : split(text, '\n')) {
    if (!l.empty() && l.back() == '\r') l.pop_back();
    bool bold = false;
    size_t h = 0;
    while (h < l.size() && l[h] == '#') h++;
    if (h > 0 && h < l.size() && l[h] == ' ') { l = l.substr(h + 1); bold = true; }
    size_t ind = 0;
    while (ind < l.size() && l[ind] == ' ') ind++;
    if (ind + 1 < l.size() && (l[ind] == '-' || l[ind] == '*') && l[ind + 1] == ' ') l = l.substr(0, ind) + "• " + l.substr(ind + 2);
    std::string o;
    for (size_t i = 0; i < l.size(); i++) {
      if ((l[i] == '*' || l[i] == '_') && i + 1 < l.size() && l[i + 1] == l[i]) { i++; continue; }
      if (l[i] == '`') continue;
      o += l[i];
    }
    if (trim(o) == "---") o.clear();
    if (o.size() > 1 && o.front() == '*' && o.back() == '*') o = o.substr(1, o.size() - 2);
    out.push_back({o, bold});
  }
  return out;
}

// ---- la vista del chat: los mensajes en burbujas y la caja para escribir
class ChatInput : public Fl_Multiline_Input {
public:
  std::string hint;
  std::function<void()> on_enter;
  ChatInput(int x, int y, int w, int h) : Fl_Multiline_Input(x, y, w, h) {}
  int handle(int e) override {
    if (e == FL_KEYBOARD && (Fl::event_key() == FL_Enter || Fl::event_key() == FL_KP_Enter) && !Fl::event_state(FL_SHIFT)) {
      if (on_enter) on_enter();
      return 1;
    }
    int r = Fl_Multiline_Input::handle(e);
    if (e == FL_FOCUS || e == FL_UNFOCUS) parent()->redraw();
    return r;
  }
  void draw() override {
    Fl_Multiline_Input::draw();
    if (size() == 0 && Fl::focus() != this && !hint.empty()) {
      fl_font(FL_HELVETICA, textsize());
      fl_color(T().muted);
      fl_draw(fit(hint, w() - 12).c_str(), x() + 4, y() + 4 + textsize());
    }
  }
};
class ChatView : public Fl_Group {
public:
  const std::vector<ChatMsg>* msgs = nullptr;
  bool busy = false, has_key = true;
  std::string empty_title, empty_text, no_key, thinking, stopped, cut, you, ai, model;
  std::vector<std::pair<std::string, int>> chips;   // sugerencias (texto, acción)
  std::function<void(const std::string&)> on_send;
  std::function<void(int)> on_chip;
  std::function<void()> on_stop;
  ChatInput* input;
  int scroll = 0, content = 0, phase = 0;
  bool stick = true;
  std::vector<std::pair<int, int>> chip_hits;   // x, ancho (la fila de sugerencias)
  int chip_y = 0;
  ChatView(int x, int y, int w, int h) : Fl_Group(x, y, w, h) {
    input = new ChatInput(x, y, w, 40);
    input->box(FL_FLAT_BOX);
    input->textsize(14);
    input->wrap(1);
    input->on_enter = [this] { send(); };
    end();
    resizable(nullptr);
  }
  ~ChatView() override { Fl::remove_timeout(tick, this); }
  static void tick(void* p) {
    ChatView* v = (ChatView*)p;
    v->phase++;
    v->redraw();
    if (v->busy) Fl::repeat_timeout(0.4, tick, p);
  }
  void set_busy(bool b) {
    if (b && !busy) Fl::add_timeout(0.4, tick, this);
    if (!b) Fl::remove_timeout(tick, this);
    busy = b;
    redraw();
  }
  void send() {
    std::string q = trim(input->value());
    if (q.empty() || busy) return;
    input->value("");
    stick = true;
    if (on_send) on_send(q);
  }
  int composer_h() const { return 96; }
  int list_h() const { return h() - composer_h(); }
  void resize(int X, int Y, int W, int H) override {
    Fl_Widget::resize(X, Y, W, H);
    place();
  }
  void place() {
    int cw = std::min(w() - 48, 860), cx = x() + (w() - cw) / 2, cy = y() + h() - composer_h() + 14;
    input->resize(cx + 12, cy + 8, cw - 64, composer_h() - 40);
  }
  int bubble_w() const { return std::min(w() - 120, 760); }
  // Las líneas de un mensaje partidas al ancho [W].
  struct Wrapped {
    std::string s;
    bool bold;
  };
  std::vector<Wrapped> wrap(const std::string& text, bool user, int W) const {
    std::vector<Wrapped> out;
    auto src = user ? std::vector<std::pair<std::string, bool>>() : ai_lines(text);
    if (user)
      for (auto& l : split(text, '\n')) src.push_back({l, false});
    for (auto& [line, bold] : src) {
      fl_font(bold ? FL_HELVETICA_BOLD : FL_HELVETICA, 14);
      if (line.empty()) { out.push_back({"", false}); continue; }
      size_t ind = 0;
      while (ind < line.size() && line[ind] == ' ') ind++;
      std::string pad = starts_with(line.substr(ind), "• ") ? std::string(ind, ' ') + "   " : std::string(ind, ' ');
      std::string cur;
      std::istringstream ws(line);
      std::string word;
      std::string lead = line.substr(0, ind);
      cur = lead;
      while (ws >> word) {
        std::string tryl = cur.empty() || cur == lead ? cur + word : cur + " " + word;
        if ((int)fl_width(tryl.c_str()) > W && cur != lead && !cur.empty()) {
          out.push_back({cur, bold});
          cur = pad + word;
        } else cur = tryl;
      }
      out.push_back({cur, bold});
    }
    while (!out.empty() && out.back().s.empty()) out.pop_back();
    return out;
  }
  int layout_height() {
    int y0 = 18, W = bubble_w() - 28;
    if (!msgs) return 0;
    for (auto& m : *msgs) {
      int n = (int)wrap(m.text.empty() ? " " : m.text, m.user, W).size();
      y0 += 26 + n * 20 + 14 + 12;
    }
    return y0 + 30;
  }
  void draw_empty(int X, int Y, int W, int H) {
    const Theme& t = T();
    int cy = Y + std::max(40, H / 2 - 120);
    icon(I_AI, X + W / 2 - 24, cy, 48, t.accent, 0x7c3aed00);
    fl_font(FL_HELVETICA_BOLD, 20);
    fl_color(t.ink);
    fl_draw(empty_title.c_str(), X, cy + 60, W, 30, FL_ALIGN_CENTER);
    fl_font(FL_HELVETICA, 14);
    fl_color(t.muted);
    fl_draw(empty_text.c_str(), X + W / 2 - 300, cy + 94, 600, 44, FL_ALIGN_CENTER | FL_ALIGN_WRAP);
    int y = cy + 150;
    if (!has_key) {
      fl_color(0xd9770600);
      fl_draw(no_key.c_str(), X + W / 2 - 300, y, 600, 24, FL_ALIGN_CENTER | FL_ALIGN_WRAP);
      y += 34;
    }
    // Las sugerencias, como píldoras centradas.
    fl_font(FL_HELVETICA, 13);
    int total = 0;
    for (auto& c : chips) total += (int)fl_width(c.first.c_str()) + 28 + 10;
    int cx = X + (W - total + 10) / 2;
    chip_hits.clear();
    chip_y = y;
    for (auto& c : chips) {
      int cw = (int)fl_width(c.first.c_str()) + 28;
      bool hot = Fl::belowmouse() == this && Fl::event_inside(cx, y, cw, 32);
      fl_color(hot ? t.sel : mix(t.card, t.border, 0.25f));
      fl_rounded_rectf(cx, y, cw, 32, 16);
      fl_color(hot ? t.accent : t.border);
      fl_rounded_rect(cx, y, cw, 32, 16);
      fl_color(hot ? t.accent : t.ink2);
      fl_draw(c.first.c_str(), cx, y, cw, 32, FL_ALIGN_CENTER);
      chip_hits.push_back({cx, cw});
      cx += cw + 10;
    }
  }
  void draw() override {
    const Theme& t = T();
    place();
    int X = x(), Y = y(), W = w(), LH = list_h();
    fl_push_clip(X, Y, W, h());
    fl_color(t.card);
    fl_rectf(X, Y, W, h());
    fl_push_clip(X, Y, W, LH);
    if (!msgs || msgs->empty()) draw_empty(X, Y, W, LH);
    else {
      content = layout_height();
      int maxs = std::max(0, content - LH);
      if (stick) scroll = maxs;
      scroll = std::max(0, std::min(scroll, maxs));
      int bw = bubble_w(), y = Y + 18 - scroll;
      int left = X + (W - std::min(W - 48, 860)) / 2 + 8;
      int right = X + W - (W - std::min(W - 48, 860)) / 2 - 8;
      for (size_t i = 0; i < msgs->size(); i++) {
        const ChatMsg& m = (*msgs)[i];
        bool last = i + 1 == msgs->size();
        std::string body = m.text;
        if (!m.user && body.empty() && busy && last) body = thinking + std::string((size_t)(phase % 4), '.');
        auto ls = wrap(body.empty() ? " " : body, m.user, bw - 28);
        int tw = 0;
        for (auto& l : ls) {
          fl_font(l.bold ? FL_HELVETICA_BOLD : FL_HELVETICA, 14);
          tw = std::max(tw, (int)fl_width(l.s.c_str()));
        }
        int bh = (int)ls.size() * 20 + 14, bx, bwid = std::min(bw, std::max(tw + 28, 90));
        // Quién habla.
        fl_font(FL_HELVETICA_BOLD, 12);
        fl_color(t.muted);
        if (m.user) {
          bx = right - bwid;
          fl_draw(you.c_str(), right - 200, y, 200, 20, FL_ALIGN_RIGHT);
        } else {
          bx = left + 30;
          icon(I_AI, left, y + 1, 22, t.accent, 0x7c3aed00);
          std::string who = ai + (model.empty() ? "" : "  ·  " + model);
          fl_draw(who.c_str(), bx, y, 400, 20, FL_ALIGN_LEFT);
        }
        y += 24;
        Fl_Color bg = m.user ? t.accent : m.state == AI_ERROR ? (t.dark ? 0x3b1d1d00 : 0xfdecec00) : mix(t.card, t.border, t.dark ? 0.45f : 0.3f);
        fl_color(bg);
        fl_rounded_rectf(bx, y, bwid, bh, 10);
        int ly = y + 7 + 15;
        for (auto& l : ls) {
          fl_font(l.bold ? FL_HELVETICA_BOLD : FL_HELVETICA, 14);
          fl_color(m.user ? FL_WHITE : m.state == AI_ERROR ? 0xdc262600 : t.ink);
          fl_draw(l.s.c_str(), bx + 14, ly);
          ly += 20;
        }
        if (!m.user && busy && last && !m.text.empty() && phase % 2 == 0) {
          fl_color(t.accent);
          fl_rectf(bx + 14 + (int)fl_width(ls.back().s.c_str()) + 3, ly - 20 - 12, 7, 15);
        }
        y += bh + 4;
        std::string note = m.state == AI_STOPPED ? stopped : m.state == AI_CUT ? cut : "";
        if (!note.empty()) {
          fl_font(FL_HELVETICA, 12);
          fl_color(t.muted);
          fl_draw(note.c_str(), bx + 4, y + 12);
        }
        y += 22;
      }
      // La barra de desplazamiento, fina.
      if (content > LH) {
        int th = std::max(30, LH * LH / content), ty = Y + (LH - th) * scroll / std::max(1, content - LH);
        fl_color(mix(t.card, t.muted, 0.35f));
        fl_rounded_rectf(X + W - 8, ty, 5, th, 2);
      }
    }
    fl_pop_clip();
    // La caja para escribir.
    int cw = std::min(W - 48, 860), cx = X + (W - cw) / 2, cy = Y + h() - composer_h() + 14;
    fl_color(t.input);
    fl_rounded_rectf(cx, cy, cw, composer_h() - 26, 12);
    fl_color(Fl::focus() == input ? t.accent : t.border);
    fl_rounded_rect(cx, cy, cw, composer_h() - 26, 12);
    input->color(t.input);
    input->textcolor(t.ink);
    input->cursor_color(t.ink);
    input->selection_color(t.sel);
    draw_child(*input);
    // Enviar (una flecha) o detener (un cuadrado) mientras contesta.
    int bx = cx + cw - 46, by = cy + (composer_h() - 26 - 34) / 2;
    bool can_send = busy || input->size() > 0;
    fl_color(can_send ? t.accent : mix(t.card, t.border, 0.8f));
    fl_pie(bx, by, 34, 34, 0, 360);
    fl_color(FL_WHITE);
    if (busy) fl_rectf(bx + 12, by + 12, 10, 10);
    else {
      fl_line_style(FL_SOLID | FL_CAP_ROUND, 2);
      fl_line(bx + 17, by + 25, bx + 17, by + 10);
      fl_line(bx + 11, by + 16, bx + 17, by + 10, bx + 23, by + 16);
      fl_line_style(0);
    }
    fl_pop_clip();
  }
  int handle(int e) override {
    int cw = std::min(w() - 48, 860), cx = x() + (w() - cw) / 2, cy = y() + h() - composer_h() + 14;
    int bx = cx + cw - 46, by = cy + (composer_h() - 26 - 34) / 2;
    switch (e) {
      case FL_PUSH:
        if (Fl::event_inside(bx, by, 34, 34)) {
          if (busy) { if (on_stop) on_stop(); }
          else send();
          return 1;
        }
        if ((!msgs || msgs->empty()) && Fl::event_y() >= chip_y && Fl::event_y() < chip_y + 32)
          for (size_t i = 0; i < chip_hits.size() && i < chips.size(); i++)
            if (Fl::event_x() >= chip_hits[i].first && Fl::event_x() < chip_hits[i].first + chip_hits[i].second) {
              if (on_chip && !busy) on_chip(chips[i].second);
              return 1;
            }
        if (Fl::event_inside(cx, cy, cw, composer_h() - 26)) { input->take_focus(); return Fl_Group::handle(e); }
        break;
      case FL_MOUSEWHEEL:
        if (Fl::event_y() < y() + list_h() && content > list_h()) {
          scroll += Fl::event_dy() * 40;
          scroll = std::max(0, std::min(scroll, content - list_h()));
          stick = scroll >= content - list_h();
          redraw();
          return 1;
        }
        break;
      case FL_MOVE: case FL_ENTER: case FL_LEAVE:
        if (!msgs || msgs->empty()) redraw();
        Fl_Group::handle(e);
        return 1;
      case FL_KEYBOARD:
        if (Fl::event_key() == FL_Escape && busy && on_stop) { on_stop(); return 1; }
        break;
    }
    int r = Fl_Group::handle(e);
    if (e == FL_KEYBOARD || e == FL_KEYUP) redraw();
    return r;
  }
};

}  // namespace pb

// ---- la ventana de la licencia: qué licencia tiene, activar una clave, comprar
// Va encima de toda la ventana (como el bloqueo) para poder sacarla en las capturas.
namespace pb {
class LicenseSheet : public Fl_Group {
public:
  lic::License l;
  std::string msg;
  bool msg_ok = false;
  Fl_Input* key;
  Fl_Button *activate, *buy, *remove, *close;
  std::function<void(const std::string&)> on_activate;
  std::function<void()> on_buy, on_remove, on_close;
  static const int CW = 640, CH = 520;
  static Fl_Button* flat(const char* label) {
    auto* b = new Fl_Button(0, 0, 10, 10, label);
    b->box(FL_FLAT_BOX);
    b->labelsize(13);
    b->clear_visible_focus();
    return b;
  }
  LicenseSheet(int x, int y, int w, int h) : Fl_Group(x, y, w, h) {
    key = new Fl_Input(0, 0, 10, 10);
    key->box(FL_BORDER_BOX);
    key->textsize(13);
    key->when(FL_WHEN_ENTER_KEY_ALWAYS);
    key->callback([](Fl_Widget* w, void*) { ((LicenseSheet*)w->parent())->try_key(); });
    activate = flat(tx::LIC_ACTIVATE);
    activate->labelfont(FL_HELVETICA_BOLD);
    activate->callback([](Fl_Widget* w, void*) { ((LicenseSheet*)w->parent())->try_key(); });
    buy = flat(tx::LIC_BUY);
    buy->callback([](Fl_Widget* w, void*) { auto* s = (LicenseSheet*)w->parent(); if (s->on_buy) s->on_buy(); });
    remove = flat(tx::LIC_REMOVE);
    remove->callback([](Fl_Widget* w, void*) { auto* s = (LicenseSheet*)w->parent(); if (s->on_remove) s->on_remove(); });
    close = flat(tx::LIC_CLOSE);
    close->labelfont(FL_HELVETICA_BOLD);
    close->callback([](Fl_Widget* w, void*) { auto* s = (LicenseSheet*)w->parent(); if (s->on_close) s->on_close(); });
    end();
    resizable(nullptr);
  }
  void try_key() {
    std::string v = key->value();
    if (on_activate) on_activate(v);
  }
  int left() const { return x() + (w() - CW) / 2; }
  int top() const { return y() + std::max(10, (h() - CH) / 2); }
  void layout() {
    int L = left(), Y = top();
    key->resize(L + 32, Y + 318, CW - 64 - 132, 36);
    activate->resize(L + CW - 32 - 122, Y + 318, 122, 36);
    buy->resize(L + 32, Y + CH - 62, 250, 38);
    remove->resize(L + 292, Y + CH - 62, 170, 38);
    close->resize(L + CW - 32 - 130, Y + CH - 62, 130, 38);
    if (l.state == lic::L_PRO) remove->show();
    else remove->hide();
  }
  void resize(int X, int Y, int W, int H) override {
    Fl_Widget::resize(X, Y, W, H);
    layout();
  }
  int handle(int e) override {
    if (e == FL_KEYBOARD && Fl::event_key() == FL_Escape) {
      if (on_close) on_close();
      return 1;
    }
    // Nada pasa por debajo mientras está abierta.
    int r = Fl_Group::handle(e);
    if (e == FL_PUSH || e == FL_RELEASE || e == FL_DRAG || e == FL_MOUSEWHEEL || e == FL_MOVE || e == FL_SHORTCUT || e == FL_KEYBOARD) return 1;
    return r;
  }
  // Una fila «etiqueta  valor» de los datos de la licencia.
  void row(int X, int& Y, const char* label, const std::string& v) {
    const Theme& t = T();
    fl_font(FL_HELVETICA, 13);
    fl_color(t.muted);
    fl_draw(label, X, Y, 150, 22, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    fl_font(FL_HELVETICA_BOLD, 13);
    fl_color(t.ink);
    fl_draw(fit(v, CW - 64 - 160).c_str(), X + 160, Y, CW - 64 - 160, 22, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    Y += 24;
  }
  void draw() override {
    const Theme& t = T();
    layout();
    fl_color(mix(t.win, t.head, t.dark ? 0.35f : 0.62f));
    fl_rectf(x(), y(), w(), h());
    int L = left(), Y = top();
    fl_color(t.card);
    fl_rectf(L, Y, CW, CH);
    fl_color(t.border);
    fl_rect(L, Y, CW, CH);
    // La cabecera.
    icon(I_KEY, L + 30, Y + 26, 30, t.accent);
    fl_font(FL_HELVETICA_BOLD, 20);
    fl_color(t.ink);
    fl_draw(tx::LIC_TITLE, L + 74, Y + 22, CW - 100, 26, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    fl_font(FL_HELVETICA, 12);
    fl_color(t.muted);
    fl_draw(tx::LIC_PRODUCT, L + 74, Y + 48, CW - 100, 18, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    fl_color(t.border);
    fl_xyline(L + 1, Y + 84, L + CW - 2);
    // El estado: una píldora de color y lo que permite.
    Fl_Color pill = l.state == lic::L_PRO ? 0x16a34a00 : l.state == lic::L_EXPIRED ? 0xd9770600 : t.accent;
    const char* name = l.state == lic::L_PRO ? tx::LIC_PRO : l.state == lic::L_EXPIRED ? tx::LIC_EXPIRED : tx::LIC_EDU;
    fl_font(FL_HELVETICA_BOLD, 13);
    int pw = (int)fl_width(name) + 28;
    fl_color(pill);
    fl_rectf(L + 32, Y + 104, pw, 28);
    fl_color(FL_WHITE);
    fl_draw(name, L + 32, Y + 104, pw, 28, FL_ALIGN_CENTER);
    int ty = Y + 146;
    if (l.state == lic::L_PRO || l.state == lic::L_EXPIRED) {
      row(L + 32, ty, tx::LIC_HOLDER, l.holder);
      if (!l.company.empty()) row(L + 32, ty, tx::LIC_COMPANY, l.company);
      row(L + 32, ty, tx::LIC_SEATS, std::to_string(l.seats));
      row(L + 32, ty, tx::LIC_VALID, l.expires.empty() ? std::string(tx::LIC_PERPETUAL) : l.expires);
      row(L + 32, ty, tx::LIC_ID, l.id);
      if (l.state == lic::L_EXPIRED) {
        fl_font(FL_HELVETICA, 12);
        fl_color(0xd9770600);
        fl_draw(tx::LIC_EXPIRED_TEXT, L + 32, ty + 2, CW - 64, 34, FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP | FL_ALIGN_INSIDE);
      }
    } else {
      fl_font(FL_HELVETICA, 13);
      fl_color(t.ink2);
      fl_draw(tx::LIC_EDU_TEXT, L + 32, ty, CW - 64, 140, FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP | FL_ALIGN_INSIDE);
    }
    // La clave.
    fl_font(FL_HELVETICA_BOLD, 12);
    fl_color(t.ink2);
    fl_draw(l.state == lic::L_PRO ? tx::LIC_KEY_OTHER : tx::LIC_KEY, L + 32, Y + 294, CW - 64, 20, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    key->color(t.input);
    key->textcolor(t.ink);
    key->cursor_color(t.ink);
    activate->color(t.accent);
    activate->labelcolor(FL_WHITE);
    buy->color(l.state == lic::L_PRO ? t.hover : t.accent);
    buy->labelcolor(l.state == lic::L_PRO ? t.ink : FL_WHITE);
    buy->labelfont(l.state == lic::L_PRO ? FL_HELVETICA : FL_HELVETICA_BOLD);
    remove->color(t.hover);
    remove->labelcolor(t.ink);
    close->color(t.hover);
    close->labelcolor(t.ink);
    draw_children();
    if (!msg.empty()) {
      fl_font(FL_HELVETICA, 12);
      fl_color(msg_ok ? 0x16a34a00 : 0xdc262600);
      fl_draw(msg.c_str(), L + 32, Y + 358, CW - 64, 34, FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP | FL_ALIGN_INSIDE);
    }
    // Las condiciones, en pequeño.
    fl_font(FL_HELVETICA, 11);
    fl_color(t.muted);
    fl_draw(tx::LIC_TERMS, L + 32, Y + 396, CW - 64, 56, FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP | FL_ALIGN_INSIDE);
  }
};

}  // namespace pb

// ---- la hoja de cálculo en pantalla: la barra de fórmulas, la cuadrícula con su
// selección, la edición en la celda y las pestañas de las hojas.
namespace pb {

class SheetView : public Fl_Group {
public:
  // Lo que se ve de cada libro (se guarda al cambiar de pestaña).
  struct State {
    int sheet = 0, ar = 0, ac = 0, cr = 0, cc = 0, top = 0, left = 0;
  };
  Book* bk = nullptr;
  State st;
  Fl_Output* namebox;
  Fl_Input* fx;
  Fl_Input* ed;
  Fl_Scrollbar *vs, *hs;
  bool editing = false;
  std::string clip_text;                             // lo último copiado (para pegar las fórmulas tal cual)
  std::map<std::pair<int, int>, XCell> clip_cells;   // las celdas copiadas, desde su esquina
  int clip_r = 0, clip_c = 0;
  std::function<void()> before_edit, on_change, on_select, on_add_sheet;
  std::function<void(int)> on_rename;
  static const int RH = 22, HH = 22, RW = 50, CW = 96, FX = 34, TABS = 30, SB = 14;
  struct TabHit {
    int x, w;
  };
  std::vector<TabHit> tabs;
  int plus_x = 0;

  SheetView(int x, int y, int w, int h) : Fl_Group(x, y, w, h) {
    namebox = new Fl_Output(0, 0, 10, 10);
    namebox->box(FL_BORDER_BOX);
    namebox->textsize(13);
    namebox->clear_visible_focus();
    fx = new Fl_Input(0, 0, 10, 10);
    fx->box(FL_BORDER_BOX);
    fx->textsize(13);
    fx->when(FL_WHEN_ENTER_KEY_ALWAYS);
    fx->callback([](Fl_Widget* w, void*) {
      auto* s = (SheetView*)w->parent();
      s->set_cell(s->st.cr, s->st.cc, s->fx->value());
      s->move(1, 0, false);
      s->take_focus();
    });
    ed = new Fl_Input(0, 0, 10, 10);
    ed->box(FL_BORDER_BOX);
    ed->textsize(13);
    ed->when(FL_WHEN_CHANGED | FL_WHEN_ENTER_KEY_ALWAYS);
    ed->callback([](Fl_Widget* w, void*) {
      auto* s = (SheetView*)w->parent();
      if (Fl::event() == FL_KEYBOARD && (Fl::event_key() == FL_Enter || Fl::event_key() == FL_KP_Enter)) {
        s->commit();
        s->move(Fl::event_state() & FL_SHIFT ? -1 : 1, 0, false);
        s->take_focus();
      } else
        s->fx->value(s->ed->value());
    });
    ed->hide();
    vs = new Fl_Scrollbar(0, 0, 10, 10);
    vs->type(FL_VERTICAL);
    vs->callback([](Fl_Widget* w, void*) {
      auto* s = (SheetView*)w->parent();
      s->commit();
      s->st.top = ((Fl_Scrollbar*)w)->value();
      s->redraw();
    });
    hs = new Fl_Scrollbar(0, 0, 10, 10);
    hs->type(FL_HORIZONTAL);
    hs->callback([](Fl_Widget* w, void*) {
      auto* s = (SheetView*)w->parent();
      s->commit();
      s->st.left = ((Fl_Scrollbar*)w)->value();
      s->redraw();
    });
    end();
    resizable(nullptr);
  }
  XSheet* sheet() {
    if (!bk || bk->sheets.empty()) return nullptr;
    st.sheet = std::max(0, std::min(st.sheet, (int)bk->sheets.size() - 1));
    return &bk->sheets[(size_t)st.sheet];
  }
  int colw(int c) {
    XSheet* s = sheet();
    if (s) {
      auto it = s->widths.find(c);
      if (it != s->widths.end()) return it->second;
    }
    return CW;
  }
  XRange sel() const {
    XRange r;
    r.s = st.sheet;
    r.r0 = std::min(st.ar, st.cr);
    r.r1 = std::max(st.ar, st.cr);
    r.c0 = std::min(st.ac, st.cc);
    r.c1 = std::max(st.ac, st.cc);
    return r;
  }
  // La zona de la cuadrícula (sin cabeceras).
  int gx() const { return x() + RW; }
  int gy() const { return y() + FX + 8 + HH; }
  int gw() const { return w() - RW - SB; }
  int gh() const { return h() - FX - 8 - HH - TABS - SB; }
  int vis_rows() const { return std::max(1, gh() / RH); }
  int vis_cols() {
    int wsum = 0, n = 0;
    for (int c = st.left; wsum < gw() && n < 200; c++, n++) wsum += colw(c);
    return std::max(1, n);
  }
  void layout() {
    namebox->resize(x(), y(), 90, FX - 4);
    fx->resize(x() + 120, y(), w() - 120, FX - 4);
    int sy = y() + h() - TABS - SB;
    vs->resize(x() + w() - SB, gy() - HH, SB, gh() + HH);
    hs->resize(x() + RW, sy, w() - RW - SB, SB);
    XSheet* s = sheet();
    int rows = std::max(s ? s->rows() + 30 : 100, st.top + vis_rows() + 1), cols = std::max(s ? s->cols() + 8 : 26, st.left + vis_cols());
    vs->value(st.top, vis_rows(), 0, std::max(rows, 100));
    hs->value(st.left, vis_cols(), 0, std::max(cols, 26));
    if (editing) place_editor();
  }
  void resize(int X, int Y, int W, int H) override {
    Fl_Widget::resize(X, Y, W, H);
    layout();
  }
  // Dónde se ve una celda (false si no se ve).
  bool cell_box(int r, int c, int& X, int& Y, int& W, int& H) {
    if (r < st.top || c < st.left || r >= st.top + vis_rows() + 1) return false;
    int cx = gx();
    for (int k = st.left; k < c; k++) {
      cx += colw(k);
      if (cx > gx() + gw()) return false;
    }
    X = cx;
    Y = gy() + (r - st.top) * RH;
    W = colw(c);
    H = RH;
    return X < gx() + gw() && Y < gy() + gh();
  }
  // La celda bajo el ratón: -1 en la cabecera.
  void hit(int mx, int my, int& r, int& c) {
    r = my < gy() ? -1 : st.top + (my - gy()) / RH;
    c = -1;
    if (mx >= gx()) {
      int cx = gx();
      for (int k = st.left; k < st.left + 300; k++) {
        cx += colw(k);
        if (mx < cx) { c = k; break; }
      }
    }
  }
  void sync_bar() {
    namebox->value(range_name(sel()).c_str());
    XSheet* s = sheet();
    if (!editing) fx->value(cell_edit_text(s ? s->at(st.cr, st.cc) : nullptr).c_str());
  }
  void ensure_visible() {
    if (st.cr < st.top) st.top = st.cr;
    if (st.cr >= st.top + vis_rows()) st.top = st.cr - vis_rows() + 1;
    if (st.cc < st.left) st.left = st.cc;
    while (true) {
      int wsum = 0;
      for (int k = st.left; k <= st.cc; k++) wsum += colw(k);
      if (wsum <= gw() || st.left >= st.cc) break;
      st.left++;
    }
  }
  void select(int r, int c, bool extend) {
    commit();
    st.cr = std::max(0, std::min(r, 1048575));
    st.cc = std::max(0, std::min(c, 16383));
    if (!extend) { st.ar = st.cr; st.ac = st.cc; }
    ensure_visible();
    sync_bar();
    layout();
    redraw();
    if (on_select) on_select();
  }
  void move(int dr, int dc, bool extend) { select(st.cr + dr, st.cc + dc, extend); }
  // Escribir en una celda (con deshacer y el aviso de cambio).
  void set_cell(int r, int c, const std::string& typed) {
    XSheet* s = sheet();
    if (!s) return;
    std::string in = cell_input(typed);
    const XCell* old = s->at(r, c);
    if ((old ? old->in : std::string()) == in) return;
    if (before_edit) before_edit();
    if (in.empty()) s->cells.erase({r, c});
    else {
      XCell& x = s->cells[{r, c}];
      x.in = in;
      x.cached.clear();
    }
    bk->changed();
    sync_bar();
    redraw();
    if (on_change) on_change();
  }
  void clear_sel() {
    XSheet* s = sheet();
    if (!s) return;
    XRange x = sel();
    bool any = false;
    for (auto& [k, c] : s->cells)
      if (k.first >= x.r0 && k.first <= x.r1 && k.second >= x.c0 && k.second <= x.c1) any = true;
    if (!any) return;
    if (before_edit) before_edit();
    for (auto it = s->cells.begin(); it != s->cells.end();) {
      if (it->first.first >= x.r0 && it->first.first <= x.r1 && it->first.second >= x.c0 && it->first.second <= x.c1) it = s->cells.erase(it);
      else ++it;
    }
    bk->changed();
    sync_bar();
    redraw();
    if (on_change) on_change();
  }
  void place_editor() {
    int X, Y, W, H;
    if (!cell_box(st.cr, st.cc, X, Y, W, H)) { X = gx(); Y = gy(); W = colw(st.cc); H = RH; }
    ed->resize(X, Y, std::max(W, 120), H);
  }
  void start_edit(const std::string& with, bool keep) {
    XSheet* s = sheet();
    if (!s) return;
    editing = true;
    ensure_visible();
    place_editor();
    ed->value(keep ? cell_edit_text(s->at(st.cr, st.cc)).c_str() : with.c_str());
    ed->show();
    ed->take_focus();
    ed->insert_position(ed->size());
    fx->value(ed->value());
    redraw();
  }
  void commit() {
    if (!editing) return;
    editing = false;
    ed->hide();
    std::string v = ed->value();
    set_cell(st.cr, st.cc, v);
    redraw();
  }
  void cancel() {
    if (!editing) return;
    editing = false;
    ed->hide();
    sync_bar();
    take_focus();
    redraw();
  }
  // ---- copiar y pegar (como texto con tabuladores; las fórmulas copiadas aquí se mueven)
  std::string sel_tsv() {
    XRange x = sel();
    XSheet* s = sheet();
    std::string o;
    int R = s ? s->rows() : 0, C = s ? s->cols() : 0;
    for (int r = x.r0; r <= std::min(x.r1, std::max(x.r0, R - 1)); r++) {
      for (int c = x.c0; c <= std::min(x.c1, std::max(x.c0, C - 1)); c++) {
        if (c > x.c0) o += '\t';
        o += pb::show(bk->value(st.sheet, r, c));
      }
      o += '\n';
    }
    return o;
  }
  void copy() {
    XSheet* s = sheet();
    if (!s) return;
    XRange x = sel();
    clip_cells.clear();
    for (auto& [k, c] : s->cells)
      if (k.first >= x.r0 && k.first <= x.r1 && k.second >= x.c0 && k.second <= x.c1) clip_cells[{k.first - x.r0, k.second - x.c0}] = c;
    clip_r = x.r0;
    clip_c = x.c0;
    clip_text = sel_tsv();
    Fl::copy(clip_text.c_str(), (int)clip_text.size(), 1);
  }
  void paste_text(const std::string& t) {
    XSheet* s = sheet();
    if (!s || t.empty()) return;
    if (before_edit) before_edit();
    if (t == clip_text && !clip_cells.empty()) {
      for (auto& [k, c] : clip_cells) {
        XCell n = c;
        if (!n.in.empty() && n.in[0] == '=') n.in = "=" + shift_refs(n.in.substr(1), st.cr - clip_r, st.cc - clip_c);
        s->cells[{st.cr + k.first, st.cc + k.second}] = n;
      }
    } else {
      int r = 0, c = 0;
      std::string cur;
      auto put = [&]() {
        std::string in = cell_input(cur);
        if (in.empty()) s->cells.erase({st.cr + r, st.cc + c});
        else s->cells[{st.cr + r, st.cc + c}].in = in;
        cur.clear();
      };
      for (size_t i = 0; i < t.size(); i++) {
        if (t[i] == '\t') { put(); c++; }
        else if (t[i] == '\n') { put(); r++; c = 0; }
        else if (t[i] != '\r') cur += t[i];
      }
      if (!cur.empty()) put();
    }
    bk->changed();
    sync_bar();
    redraw();
    if (on_change) on_change();
  }
  int handle(int e) override {
    if (!bk) return Fl_Group::handle(e);
    int mx = Fl::event_x(), my = Fl::event_y();
    switch (e) {
      case FL_FOCUS: case FL_UNFOCUS: return 1;
      case FL_PASTE: {
        if (editing) break;
        paste_text(Fl::event_text() ? Fl::event_text() : "");
        return 1;
      }
      case FL_PUSH: {
        if (Fl::event_inside(fx) || Fl::event_inside(vs) || Fl::event_inside(hs) || (editing && Fl::event_inside(ed))) break;
        // las pestañas de las hojas
        if (my >= y() + h() - TABS) {
          for (size_t i = 0; i < tabs.size(); i++)
            if (mx >= tabs[i].x && mx < tabs[i].x + tabs[i].w) {
              commit();
              if (Fl::event_clicks() && on_rename && (int)i == st.sheet) { on_rename((int)i); return 1; }
              if ((int)i != st.sheet) {
                st = State();
                st.sheet = (int)i;
                layout();
                sync_bar();
                redraw();
                if (on_select) on_select();
              }
              return 1;
            }
          if (mx >= plus_x && mx < plus_x + 24 && on_add_sheet) { commit(); on_add_sheet(); }
          return 1;
        }
        take_focus();
        int r, c;
        hit(mx, my, r, c);
        if (my >= gy() - HH && my < gy() && c >= 0) {   // una columna entera
          commit();
          if (!(Fl::event_state() & FL_SHIFT)) st.ac = c;
          st.ar = 1048575;   // el ancla abajo del todo, el cursor arriba: la columna entera
          st.cr = 0;
          st.cc = c;
          sync_bar();
          redraw();
          if (on_select) on_select();
          return 1;
        }
        if (mx < gx() && r >= 0) {   // una fila entera
          commit();
          if (!(Fl::event_state() & FL_SHIFT)) st.ar = r;
          st.ac = 16383;   // la fila entera
          st.cr = r;
          st.cc = 0;
          sync_bar();
          redraw();
          if (on_select) on_select();
          return 1;
        }
        if (r < 0 || c < 0) return 1;
        if (Fl::event_clicks() && r == st.cr && c == st.cc) { start_edit("", true); return 1; }
        select(r, c, Fl::event_state() & FL_SHIFT);
        return 1;
      }
      case FL_DRAG: {
        int r, c;
        hit(std::max(gx(), std::min(mx, gx() + gw() - 1)), std::max(gy(), std::min(my, gy() + gh() - 1)), r, c);
        if (my > gy() + gh()) r++;
        if (my < gy() && st.top > 0) r--;
        if (r >= 0 && c >= 0 && (r != st.cr || c != st.cc)) select(r, c, true);
        return 1;
      }
      case FL_MOUSEWHEEL: {
        commit();
        st.top = std::max(0, st.top + Fl::event_dy() * 3);
        st.left = std::max(0, st.left + Fl::event_dx());
        layout();
        redraw();
        return 1;
      }
      case FL_KEYBOARD: {
        int k = Fl::event_key();
        bool shift = Fl::event_state() & FL_SHIFT, cmd = Fl::event_state() & FL_COMMAND;
        if (editing) {
          if (k == FL_Escape) { cancel(); return 1; }
          if (k == FL_Tab) { commit(); move(0, shift ? -1 : 1, false); take_focus(); return 1; }
          if (k == FL_Up || k == FL_Down) { commit(); move(k == FL_Up ? -1 : 1, 0, false); take_focus(); return 1; }
          return 0;
        }
        if (Fl::focus() == fx) return 0;
        if (cmd && k == 'c') { copy(); return 1; }
        if (cmd && k == 'x') { copy(); clear_sel(); return 1; }
        if (cmd && k == 'v') {
          Fl::paste(*this, 1);
          return 1;
        }
        if (cmd && k == 'a') { st.ar = 0; st.ac = 0; XSheet* s = sheet(); st.cr = s ? std::max(0, s->rows() - 1) : 0; st.cc = s ? std::max(0, s->cols() - 1) : 0; sync_bar(); redraw(); if (on_select) on_select(); return 1; }
        if (cmd) return 0;
        switch (k) {
          case FL_Up: move(-1, 0, shift); return 1;
          case FL_Down: move(1, 0, shift); return 1;
          case FL_Left: move(0, -1, shift); return 1;
          case FL_Right: move(0, 1, shift); return 1;
          case FL_Tab: move(0, shift ? -1 : 1, false); return 1;
          case FL_Enter: case FL_KP_Enter: move(shift ? -1 : 1, 0, false); return 1;
          case FL_Page_Down: move(vis_rows(), 0, shift); return 1;
          case FL_Page_Up: move(-vis_rows(), 0, shift); return 1;
          case FL_Home: select(st.cr, 0, shift); return 1;
          case FL_Delete: case FL_BackSpace: clear_sel(); return 1;
          case FL_F + 2: start_edit("", true); return 1;
          default: break;
        }
        const char* t = Fl::event_text();
        if (t && *t && (unsigned char)t[0] >= 32 && t[0] != 127) { start_edit(t, false); return 1; }
        return 0;
      }
      default: break;
    }
    return Fl_Group::handle(e);
  }
  void draw() override {
    const Theme& t = T();
    layout();
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    namebox->color(t.input);
    namebox->textcolor(t.ink);
    fx->color(t.input);
    fx->textcolor(t.ink);
    fx->cursor_color(t.ink);
    ed->color(t.input);
    ed->textcolor(t.ink);
    ed->cursor_color(t.ink);
    fl_font(FL_HELVETICA_BOLD_ITALIC, 14);
    fl_color(t.muted);
    fl_draw("fx", x() + 96, y(), 20, FX - 4, FL_ALIGN_CENTER);
    XSheet* s = sheet();
    if (!s) { draw_children(); return; }
    XRange sr = sel();
    int R = vis_rows() + 1, C = vis_cols() + 1;
    int x0 = gx(), y0 = gy(), xe = gx() + gw(), ye = gy() + gh();
    fl_push_clip(x(), y0 - HH, RW + gw(), gh() + HH);
    // celdas
    fl_color(t.card);
    fl_rectf(x0, y0, gw(), gh());
    Fl_Color selc = mix(t.card, t.accent, t.dark ? 0.28f : 0.14f);
    int cx = x0;
    std::vector<int> colx;
    for (int c = st.left; c < st.left + C; c++) {
      colx.push_back(cx);
      cx += colw(c);
    }
    colx.push_back(cx);
    for (int i = 0; i < C; i++) {
      int c = st.left + i;
      for (int j = 0; j < R; j++) {
        int r = st.top + j;
        int X = colx[(size_t)i], Y = y0 + j * RH, W = colx[(size_t)i + 1] - X;
        bool in = r >= sr.r0 && r <= sr.r1 && c >= sr.c0 && c <= sr.c1;
        if (in && !(r == st.cr && c == st.cc)) {
          fl_color(selc);
          fl_rectf(X, Y, W, RH);
        }
      }
    }
    fl_color(t.border);
    for (int i = 0; i <= C; i++) fl_yxline(colx[(size_t)i] - 1, y0, ye);
    for (int j = 0; j <= R; j++) fl_xyline(x0, y0 + j * RH - 1, xe);
    // los valores (el texto que no cabe pasa a las celdas vacías de la derecha)
    fl_font(FL_HELVETICA, 13);
    for (int j = 0; j < R; j++) {
      int r = st.top + j;
      for (int i = 0; i < C; i++) {
        int c = st.left + i;
        const XCell* cell = s->at(r, c);
        if (!cell || cell->in.empty()) continue;
        XVal v = bk->value(st.sheet, r, c);
        std::string txt = show_cell(v, cell);
        if (txt.empty()) continue;
        int X = colx[(size_t)i], Y = y0 + j * RH, W = colx[(size_t)i + 1] - X;
        Fl_Align al = FL_ALIGN_LEFT;
        Fl_Color col = t.ink;
        if (v.t == XV_NUM || v.t == XV_BOOL) al = FL_ALIGN_RIGHT;
        if (v.t == XV_BOOL) al = FL_ALIGN_CENTER;
        if (v.t == XV_ERR) { al = FL_ALIGN_CENTER; col = 0xdc262600; }
        if (v.t == XV_TEXT) {
          int k = i + 1;
          while (k < C && (int)fl_width(txt.c_str()) + 8 > W) {
            const XCell* nx = s->at(r, st.left + k);
            if (nx && !nx->in.empty()) break;
            W += colx[(size_t)k + 1] - colx[(size_t)k];
            k++;
          }
          // la parte de la línea de rejilla que tapa el texto
          if (W > colx[(size_t)i + 1] - X) {
            fl_color(r >= sr.r0 && r <= sr.r1 && c >= sr.c0 && c <= sr.c1 ? selc : t.card);
            fl_rectf(colx[(size_t)i + 1] - 1, Y, W - (colx[(size_t)i + 1] - X), RH - 1);
          }
        }
        if (v.t == XV_NUM && (int)fl_width(txt.c_str()) + 8 > W) txt = std::string((size_t)std::max(1, W / 9), '#');
        fl_color(col);
        fl_push_clip(X, Y, W - 1, RH - 1);
        fl_draw(txt.c_str(), X + 4, Y, W - 8, RH - 1, al | FL_ALIGN_INSIDE | FL_ALIGN_CLIP);
        fl_pop_clip();
      }
    }
    // el borde de la selección y la celda activa
    {
      int ax = -1, ay = -1, bx = -1, by = -1;
      int r0 = std::max(sr.r0, st.top), r1 = std::min(sr.r1, st.top + R - 1), c0 = std::max(sr.c0, st.left), c1 = std::min(sr.c1, st.left + C - 1);
      if (r0 <= r1 && c0 <= c1) {
        ax = colx[(size_t)(c0 - st.left)];
        bx = colx[(size_t)(c1 - st.left) + 1];
        ay = y0 + (r0 - st.top) * RH;
        by = y0 + (r1 - st.top + 1) * RH;
        fl_color(t.accent);
        fl_line_style(FL_SOLID, 2);
        fl_rect(ax - 1, ay - 1, bx - ax + 1, by - ay + 1);
        fl_line_style(0);
        fl_rectf(bx - 4, by - 4, 6, 6);   // la esquina
      }
      int X, Y, W, H;
      if (cell_box(st.cr, st.cc, X, Y, W, H)) {
        fl_color(t.accent);
        fl_rect(X - 1, Y - 1, W + 1, H + 1);
      }
    }
    // cabeceras
    fl_color(t.alt);
    fl_rectf(x(), y0 - HH, RW + gw(), HH);
    fl_rectf(x(), y0, RW, gh());
    fl_font(FL_HELVETICA, 12);
    for (int i = 0; i < C; i++) {
      int c = st.left + i;
      bool on = c >= sr.c0 && c <= sr.c1;
      int X = colx[(size_t)i], W = colx[(size_t)i + 1] - X;
      if (on) {
        fl_color(mix(t.alt, t.accent, 0.22f));
        fl_rectf(X, y0 - HH, W, HH);
      }
      fl_color(t.border);
      fl_yxline(X + W - 1, y0 - HH, y0);
      fl_color(on ? t.accent : t.muted);
      fl_draw(col_name(c).c_str(), X, y0 - HH, W, HH, FL_ALIGN_CENTER);
    }
    for (int j = 0; j < R; j++) {
      int r = st.top + j;
      bool on = r >= sr.r0 && r <= sr.r1;
      int Y = y0 + j * RH;
      if (on) {
        fl_color(mix(t.alt, t.accent, 0.22f));
        fl_rectf(x(), Y, RW, RH);
      }
      fl_color(t.border);
      fl_xyline(x(), Y + RH - 1, x() + RW);
      fl_color(on ? t.accent : t.muted);
      fl_draw(std::to_string(r + 1).c_str(), x(), Y, RW - 6, RH, FL_ALIGN_RIGHT | FL_ALIGN_INSIDE);
    }
    fl_color(t.border);
    fl_xyline(x(), y0 - 1, xe);
    fl_yxline(x0 - 1, y0 - HH, ye);
    fl_pop_clip();
    // las pestañas de las hojas
    int ty = y() + h() - TABS;
    fl_color(t.win);
    fl_rectf(x(), ty, w(), TABS);
    fl_color(t.border);
    fl_xyline(x(), ty, x() + w());
    tabs.clear();
    int tx0 = x() + 8;
    for (size_t i = 0; i < bk->sheets.size(); i++) {
      bool on = (int)i == st.sheet;
      fl_font(on ? FL_HELVETICA_BOLD : FL_HELVETICA, 12);
      int tw = std::min(220, (int)fl_width(bk->sheets[i].name.c_str()) + 28);
      tabs.push_back({tx0, tw});
      if (on) {
        fl_color(t.card);
        fl_rectf(tx0, ty, tw, TABS - 4);
        fl_color(t.accent);
        fl_rectf(tx0, ty + TABS - 6, tw, 2);
      }
      fl_color(on ? t.accent : t.ink2);
      fl_draw(fit(bk->sheets[i].name, tw - 12).c_str(), tx0, ty, tw, TABS - 4, FL_ALIGN_CENTER);
      tx0 += tw + 2;
    }
    plus_x = tx0 + 6;
    icon(I_PLUS, plus_x, ty + (TABS - 18) / 2 - 1, 18, t.ink2);
    draw_children();
  }
};

}  // namespace pb
// ---- imágenes en pestañas: el visor con zoom y selección, y las fotos de una partida.
namespace pb {

// ---- el visor: la imagen con zoom, desplazarse y elegir un rectángulo para recortar
class ImageView : public Fl_Widget {
public:
  struct State {
    double zoom = 1;
    bool fit = true;
    double cx = 0.5, cy = 0.5;   // el punto de la imagen que queda en el centro (0..1)
  };
  Pic* pic = nullptr;
  State st;
  bool sel = false;
  int sx0 = 0, sy0 = 0, sx1 = 0, sy1 = 0;   // la selección, en píxeles de la imagen
  std::function<void()> on_change;          // zoom o selección (la barra de estado)
  std::unique_ptr<Fl_RGB_Image> img;
  const Pic* img_of = nullptr;
  size_t img_size = 0;
  int drag = 0, mx0 = 0, my0 = 0;
  ImageView(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  // El cambio de los píxeles: la imagen de FLTK que los dibuja se hace de nuevo.
  void changed() {
    img.reset();
    img_of = nullptr;
    sel = false;
    redraw();
  }
  double fit_zoom() const {
    if (!pic || pic->empty()) return 1;
    return std::min(1.0, std::min((w() - 40.0) / pic->w, (h() - 40.0) / pic->h));
  }
  double zoom() const { return st.fit ? fit_zoom() : st.zoom; }
  void set_zoom(double z, int ax = -1, int ay = -1) {
    if (!pic || pic->empty()) return;
    z = std::max(0.02, std::min(16.0, z));
    // el punto bajo el ratón se queda donde está
    if (ax >= 0) {
      double ix, iy;
      to_image(ax, ay, ix, iy);
      // tras el zoom, ix queda en ax: centro = ix - (ax - mitad) / z
      st.cx = (ix - (ax - (x() + w() / 2.0)) / z) / pic->w;
      st.cy = (iy - (ay - (y() + h() / 2.0)) / z) / pic->h;
    }
    st.zoom = z;
    st.fit = false;
    clamp();
    redraw();
    if (on_change) on_change();
  }
  void fit() {
    st.fit = true;
    st.cx = st.cy = 0.5;
    redraw();
    if (on_change) on_change();
  }
  void clamp() {
    if (!pic || pic->empty()) return;
    double z = zoom(), hw = w() / 2.0 / z / pic->w, hh = h() / 2.0 / z / pic->h;
    st.cx = hw >= 0.5 ? 0.5 : std::max(hw, std::min(1 - hw, st.cx));
    st.cy = hh >= 0.5 ? 0.5 : std::max(hh, std::min(1 - hh, st.cy));
  }
  // Dónde se dibuja la imagen (esquina y tamaño en pantalla).
  void place(double& ox, double& oy, double& dw, double& dh) const {
    double z = zoom();
    dw = pic->w * z;
    dh = pic->h * z;
    double cx = st.fit ? 0.5 : st.cx, cy = st.fit ? 0.5 : st.cy;
    ox = x() + w() / 2.0 - cx * dw;
    oy = y() + h() / 2.0 - cy * dh;
  }
  void to_image(int mx, int my, double& ix, double& iy) const {
    double ox, oy, dw, dh;
    place(ox, oy, dw, dh);
    double z = zoom();
    ix = (mx - ox) / z;
    iy = (my - oy) / z;
  }
  // La selección, ordenada y dentro de la imagen.
  bool selection(int& X, int& Y, int& W, int& H) const {
    if (!sel || !pic) return false;
    X = std::max(0, std::min(sx0, sx1));
    Y = std::max(0, std::min(sy0, sy1));
    int X1 = std::min(pic->w, std::max(sx0, sx1)), Y1 = std::min(pic->h, std::max(sy0, sy1));
    W = X1 - X;
    H = Y1 - Y;
    return W > 0 && H > 0;
  }
  void select(int X, int Y, int W, int H) {
    sel = true;
    sx0 = X; sy0 = Y; sx1 = X + W; sy1 = Y + H;
    redraw();
    if (on_change) on_change();
  }
  int handle(int e) override {
    if (!pic || pic->empty()) return Fl_Widget::handle(e);
    switch (e) {
      case FL_ENTER: case FL_LEAVE: case FL_MOVE: return 1;
      case FL_FOCUS: case FL_UNFOCUS: return 1;
      case FL_PUSH: {
        take_focus();
        mx0 = Fl::event_x();
        my0 = Fl::event_y();
        // con el botón del medio o con Alt: mover; si no, elegir un rectángulo
        drag = Fl::event_button() == FL_MIDDLE_MOUSE || Fl::event_state(FL_ALT) ? 2 : 1;
        if (drag == 1) {
          double ix, iy;
          to_image(mx0, my0, ix, iy);
          sx0 = sx1 = (int)std::floor(ix);
          sy0 = sy1 = (int)std::floor(iy);
          sel = false;
          redraw();
        }
        return 1;
      }
      case FL_DRAG: {
        if (drag == 2) {
          double z = zoom();
          st.fit = false;
          st.zoom = z;
          st.cx -= (Fl::event_x() - mx0) / z / pic->w;
          st.cy -= (Fl::event_y() - my0) / z / pic->h;
          mx0 = Fl::event_x();
          my0 = Fl::event_y();
          clamp();
          redraw();
          return 1;
        }
        double ix, iy;
        to_image(Fl::event_x(), Fl::event_y(), ix, iy);
        sx1 = std::max(0, std::min(pic->w, (int)std::lround(ix)));
        sy1 = std::max(0, std::min(pic->h, (int)std::lround(iy)));
        sx0 = std::max(0, std::min(pic->w, sx0));
        sy0 = std::max(0, std::min(pic->h, sy0));
        sel = std::abs(Fl::event_x() - mx0) > 3 || std::abs(Fl::event_y() - my0) > 3;
        redraw();
        if (on_change) on_change();
        return 1;
      }
      case FL_RELEASE:
        if (drag == 1 && !sel && on_change) on_change();
        drag = 0;
        return 1;
      case FL_MOUSEWHEEL: {
        if (Fl::event_state(FL_COMMAND | FL_CTRL)) {
          set_zoom(zoom() * (Fl::event_dy() < 0 ? 1.25 : 0.8), Fl::event_x(), Fl::event_y());
          return 1;
        }
        double z = zoom();
        st.fit = false;
        st.zoom = z;
        st.cx += Fl::event_dx() * 40 / z / pic->w;
        st.cy += Fl::event_dy() * 40 / z / pic->h;
        clamp();
        redraw();
        return 1;
      }
      case FL_KEYBOARD: {
        int k = Fl::event_key();
        const char* t = Fl::event_text();
        if (t && (*t == '+' || *t == '=')) { set_zoom(zoom() * 1.25); return 1; }
        if (t && *t == '-') { set_zoom(zoom() * 0.8); return 1; }
        if (t && *t == '0') { fit(); return 1; }
        if (t && *t == '1') { set_zoom(1); return 1; }
        if (k == FL_Escape && sel) { sel = false; redraw(); if (on_change) on_change(); return 1; }
        return 0;
      }
    }
    return Fl_Widget::handle(e);
  }
  void draw() override {
    const Theme& t = T();
    fl_push_clip(x(), y(), w(), h());
    fl_color(t.dark ? 0x10131800 : 0xe5e7eb00);
    fl_rectf(x(), y(), w(), h());
    if (!pic || pic->empty()) { fl_pop_clip(); return; }
    if (!img || img_of != pic || img_size != pic->px.size()) {
      img.reset(new Fl_RGB_Image(pic->px.data(), pic->w, pic->h, pic->d));
      img_of = pic;
      img_size = pic->px.size();
    }
    double ox, oy, dw, dh;
    place(ox, oy, dw, dh);
    int X = (int)std::lround(ox), Y = (int)std::lround(oy), W = std::max(1, (int)std::lround(dw)), H = std::max(1, (int)std::lround(dh));
    // un tablero bajo la transparencia
    if (pic->d == 4) {
      int cs = 8;
      int ax = std::max(X, x()), ay = std::max(Y, y()), bx = std::min(X + W, x() + w()), by = std::min(Y + H, y() + h());
      for (int yy = ay; yy < by; yy += cs)
        for (int xx = ax; xx < bx; xx += cs) {
          fl_color((((xx - X) / cs + (yy - Y) / cs) & 1) ? 0xd1d5db00 : 0xffffff00);
          fl_rectf(xx, yy, std::min(cs, bx - xx), std::min(cs, by - yy));
        }
    }
    img->scale(W, H, 0, 1);
    img->draw(X, Y);
    fl_color(t.border);
    fl_rect(X - 1, Y - 1, W + 2, H + 2);
    int sx, sy, sw, sh;
    if (selection(sx, sy, sw, sh)) {
      double z = zoom();
      int rx = (int)std::lround(ox + sx * z), ry = (int)std::lround(oy + sy * z), rw = std::max(1, (int)std::lround(sw * z)), rh = std::max(1, (int)std::lround(sh * z));
      fl_color(FL_WHITE);
      fl_line_style(FL_SOLID, 1);
      fl_rect(rx, ry, rw, rh);
      fl_color(FL_BLACK);
      fl_line_style(FL_DASH, 1);
      fl_rect(rx, ry, rw, rh);
      fl_line_style(0);
      // el tamaño de lo elegido
      std::string lab = std::to_string(sw) + " × " + std::to_string(sh);
      fl_font(FL_HELVETICA, 12);
      int lw = (int)fl_width(lab.c_str()) + 12;
      int ly = ry - 22 < y() ? ry + 4 : ry - 22;
      fl_color(0x1f232800);
      fl_rectf(rx, ly, lw, 18);
      fl_color(FL_WHITE);
      fl_draw(lab.c_str(), rx + 6, ly + 13);
    }
    fl_pop_clip();
  }
};

}  // namespace pb

namespace pb {
// ---- las fotos de una partida, en miniatura (abajo, en la pestaña Imágenes)
class PicStrip : public Fl_Widget {
public:
  std::vector<std::string> files;   // las rutas ya resueltas
  std::vector<std::string> names;
  int cur = -1;
  std::function<void(int)> on_open;
  std::function<void(int)> on_delete;
  const char* empty_text = "";
  static const int CW = 176, CH = 150;
  PicStrip(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  // La miniatura de un archivo (se lee una vez; si cambia de tamaño o de fecha, otra vez).
  static Fl_RGB_Image* thumb(const std::string& path) {
    struct Th {
      std::unique_ptr<Fl_RGB_Image> img;
      std::vector<unsigned char> px;
      long long stamp = -1;
    };
    static std::map<std::string, Th> cache;
    long long stamp = -2;
    {
      std::FILE* f = fl_fopen(path.c_str(), "rb");
      if (f) {
        std::fseek(f, 0, SEEK_END);
        stamp = std::ftell(f);
        std::fclose(f);
      }
    }
    Th& t = cache[path];
    if (t.stamp == stamp) return t.img.get();
    t.stamp = stamp;
    t.img.reset();
    std::string raw, err;
    Pic p;
    if (stamp < 0 || !read_file(path, raw)) return nullptr;
    if (is_pdf_data(raw)) {   // un PDF: su primera página
      Pdf pdf;
      double pw = 595, ph = 842;
      if (!pdf.load(raw, err)) return nullptr;
      pdf_page_size(pdf, 0, pw, ph);
      if (!pdf_render(pdf, 0, std::min((CW - 16.0) / pw, (CH - 40.0) / ph) * 2, p)) return nullptr;
    } else if (!load_pic(raw, p, err)) return nullptr;
    double k = std::min(1.0, std::min((CW - 16.0) / p.w, (CH - 40.0) / p.h));
    Pic s = k < 1 ? pb::resize(p, std::max(1, (int)(p.w * k)), std::max(1, (int)(p.h * k))) : p;
    t.px = s.px;
    t.img.reset(new Fl_RGB_Image(t.px.data(), s.w, s.h, s.d));
    return t.img.get();
  }
  int per_row() const { return std::max(1, (w() - 8) / (CW + 10)); }
  int hit(int mx, int my) const {
    for (size_t i = 0; i < files.size(); i++) {
      int cx = x() + 8 + (int)(i % (size_t)per_row()) * (CW + 10), cy = y() + 8 + (int)(i / (size_t)per_row()) * (CH + 10);
      if (mx >= cx && mx < cx + CW && my >= cy && my < cy + CH) return (int)i;
    }
    return -1;
  }
  int handle(int e) override {
    switch (e) {
      case FL_PUSH: {
        take_focus();
        int i = hit(Fl::event_x(), Fl::event_y());
        cur = i;
        redraw();
        if (i >= 0 && Fl::event_clicks() && on_open) on_open(i);
        return 1;
      }
      case FL_FOCUS: case FL_UNFOCUS: redraw(); return 1;
      case FL_KEYBOARD:
        if ((Fl::event_key() == FL_Delete || Fl::event_key() == FL_BackSpace) && cur >= 0 && on_delete) { on_delete(cur); return 1; }
        if (Fl::event_key() == FL_Enter && cur >= 0 && on_open) { on_open(cur); return 1; }
        if (Fl::event_key() == FL_Right && cur + 1 < (int)files.size()) { cur++; redraw(); return 1; }
        if (Fl::event_key() == FL_Left && cur > 0) { cur--; redraw(); return 1; }
        return 0;
    }
    return Fl_Widget::handle(e);
  }
  void draw() override {
    const Theme& t = T();
    fl_push_clip(x(), y(), w(), h());
    fl_color(t.card);
    fl_rectf(x(), y(), w(), h());
    fl_font(FL_HELVETICA, 12);
    if (files.empty()) {
      fl_color(t.muted);
      fl_draw(empty_text, x() + 14, y() + 8, w() - 28, h() - 16, FL_ALIGN_TOP_LEFT | FL_ALIGN_WRAP);
    }
    for (size_t i = 0; i < files.size(); i++) {
      int cx = x() + 8 + (int)(i % (size_t)per_row()) * (CW + 10), cy = y() + 8 + (int)(i / (size_t)per_row()) * (CH + 10);
      bool on = (int)i == cur;
      fl_color(on ? t.sel : t.alt);
      fl_rectf(cx, cy, CW, CH);
      fl_color(on ? t.accent : t.border);
      fl_rect(cx, cy, CW, CH);
      if (Fl_RGB_Image* im = thumb(files[i])) im->draw(cx + (CW - im->w()) / 2, cy + 8 + (CH - 40 - im->h()) / 2);
      else {
        std::string e = ext_of(files[i]);
        bool word = e == "docx" || e == "doc" || e == "docm";
        icon(word ? I_WORD : e == "pdf" ? I_PDF : I_IMAGE, cx + CW / 2 - 20, cy + (CH - 40) / 2 - 12, 40, word ? Fl_Color(0x2B579A00) : t.muted);
      }
      fl_color(t.ink);
      std::string n = i < names.size() ? names[i] : base_name(files[i]);
      fl_draw(fit(n, CW - 12).c_str(), cx + 6, cy + CH - 12);
    }
    fl_pop_clip();
  }
};
}  // namespace pb
// ---- PDF en pestañas: el visor (las páginas una debajo de otra, con zoom, buscar y copiar).
namespace pb {

class PdfView : public Fl_Widget {
public:
  struct State {
    double zoom = 1;    // píxeles por punto
    bool fit = true;    // al ancho de la ventana
    double top = 0;     // lo que está arriba del todo, en puntos del documento
  };
  struct Hit {
    int page = 0;
    double x = 0, y = 0, w = 0, h = 0;   // en puntos de la página, origen arriba a la izquierda
  };
  Pdf* pdf = nullptr;
  State st;
  std::vector<Hit> hits;   // lo encontrado
  int hit_cur = -1;
  std::function<void()> on_change;   // zoom o página (la barra de estado)
  static const int GAP = 14, BAR = 12;
  std::vector<double> pw, ph, py;   // el tamaño de cada página y dónde empieza (en puntos)
  double total = 0;
  struct Cached {
    double scale = 0;
    std::vector<unsigned char> px;
    std::unique_ptr<Fl_RGB_Image> img;
    long tick = 0;
  };
  std::map<int, Cached> cache;
  long tick = 0;
  int drag = 0, my0 = 0;
  double top0 = 0;
  PdfView(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  // Otro documento (o el mismo, abierto de nuevo): se miden sus páginas.
  void changed() {
    cache.clear();
    pw.clear(); ph.clear(); py.clear();
    total = 0;
    hits.clear();
    hit_cur = -1;
    if (pdf)
      for (int p = 0; p < pdf->page_count(); p++) {
        double w = 595, h = 842;
        pdf_page_size(*pdf, p, w, h);
        pw.push_back(w);
        ph.push_back(h);
        py.push_back(total);
        total += h + GAP / 1.0;
      }
    redraw();
  }
  double widest() const {
    double m = 1;
    for (double v : pw) m = std::max(m, v);
    return m;
  }
  double fit_zoom() const { return std::max(0.1, (w() - 2 * GAP - BAR) / widest()); }
  double zoom() const { return st.fit ? fit_zoom() : st.zoom; }
  // Los puntos del documento que caben a lo alto (el hueco entre páginas no crece con el zoom).
  double view_h() const { return h() / zoom(); }
  double max_top() const { return std::max(0.0, total - view_h() + GAP / zoom()); }
  void clamp() { st.top = std::max(0.0, std::min(max_top(), st.top)); }
  void set_zoom(double z) {
    if (!pdf) return;
    double mid = st.top + view_h() / 2;
    st.zoom = std::max(0.2, std::min(8.0, z));
    st.fit = false;
    st.top = mid - view_h() / 2;
    clamp();
    redraw();
    if (on_change) on_change();
  }
  void fit() {
    double mid = st.top + view_h() / 2;
    st.fit = true;
    st.top = mid - view_h() / 2;
    clamp();
    redraw();
    if (on_change) on_change();
  }
  // La página que se ve (la que ocupa la mitad de arriba).
  int page() const {
    double y = st.top + view_h() * 0.3;
    for (size_t p = 0; p < py.size(); p++)
      if (y < py[p] + ph[p] + GAP) return (int)p;
    return py.empty() ? 0 : (int)py.size() - 1;
  }
  void go_page(int p) {
    if (py.empty()) return;
    p = std::max(0, std::min((int)py.size() - 1, p));
    st.top = py[(size_t)p];
    clamp();
    redraw();
    if (on_change) on_change();
  }
  void scroll(double dy) {
    st.top += dy;
    clamp();
    redraw();
    if (on_change) on_change();
  }
  // Buscar en todo el documento (sin distinguir mayúsculas ni tildes).
  static size_t chars(const std::string& s) {
    size_t n = 0;
    for (unsigned char c : s) n += (c & 0xC0) != 0x80;
    return n;
  }
  int find(const std::string& q) {
    hits.clear();
    hit_cur = -1;
    std::string f = pb::fold(trim(q));
    if (!pdf || f.empty()) { redraw(); return 0; }
    for (int p = 0; p < pdf->page_count(); p++) {
      double x0, y0, w, h;
      int rot;
      pdf->page_box(p, x0, y0, w, h, rot);
      for (const PdfRun& r : pdf_runs(*pdf, p)) {
        std::string t = pb::fold(r.text);
        size_t n = chars(t);
        for (size_t at = t.find(f); at != std::string::npos; at = t.find(f, at + 1)) {
          // dónde cae, en proporción a los caracteres
          double a = n ? (double)chars(t.substr(0, at)) / n : 0, b = n ? (double)chars(t.substr(0, at + f.size())) / n : 1;
          hits.push_back({p, r.x - x0 + r.w * a - 1, h - (r.y - y0) - r.size * 0.95, r.w * (b - a) + 2, r.size * 1.25});
        }
      }
    }
    if (!hits.empty()) next_hit(true);
    redraw();
    return (int)hits.size();
  }
  void next_hit(bool fwd) {
    if (hits.empty()) return;
    hit_cur = hit_cur < 0 ? 0 : (hit_cur + (fwd ? 1 : (int)hits.size() - 1)) % (int)hits.size();
    const Hit& h = hits[(size_t)hit_cur];
    double y = py[(size_t)h.page] + h.y;
    if (y < st.top || y + h.h > st.top + view_h()) st.top = y - view_h() / 3;
    clamp();
    redraw();
    if (on_change) on_change();
  }
  // La imagen de una página a la escala de la pantalla (las de Retina, al doble).
  Fl_RGB_Image* page_image(int p, double z) {
    double dpr = 1;
#ifdef __APPLE__
    if (Fl_Window* win = window()) dpr = std::max(1.0, (double)Fl::screen_scale(win->screen_num()) * 2);
    dpr = std::min(dpr, 2.0);
#endif
    double scale = std::min(z * dpr, 6.0);
    // que no pase de unos 24 millones de píxeles
    double area = pw[(size_t)p] * ph[(size_t)p] * scale * scale;
    if (area > 24e6) scale *= std::sqrt(24e6 / area);
    Cached& c = cache[p];
    c.tick = ++tick;
    if (c.img && std::fabs(c.scale - scale) < 1e-6) return c.img.get();
    Pic pic;
    if (!pdf_render(*pdf, p, scale, pic)) return nullptr;
    c.scale = scale;
    c.px = std::move(pic.px);
    c.img.reset(new Fl_RGB_Image(c.px.data(), pic.w, pic.h, pic.d));
    // se guardan como mucho 10 páginas: fuera las que hace más que no se ven
    while (cache.size() > 10) {
      auto old = cache.begin();
      for (auto it = cache.begin(); it != cache.end(); ++it)
        if (it->second.tick < old->second.tick) old = it;
      cache.erase(old);
    }
    return c.img.get();
  }
  // La barra de desplazamiento (dibujada): dónde está su asa.
  bool thumb(int& ty, int& th) const {
    if (total <= view_h()) return false;
    int track = h() - 8;
    th = std::max(30, (int)(track * view_h() / total));
    ty = y() + 4 + (int)((track - th) * (st.top / std::max(1.0, max_top())));
    return true;
  }
  int handle(int e) override {
    if (!pdf) return Fl_Widget::handle(e);
    switch (e) {
      case FL_ENTER: case FL_LEAVE: case FL_MOVE: return 1;
      case FL_FOCUS: case FL_UNFOCUS: return 1;
      case FL_PUSH: {
        take_focus();
        my0 = Fl::event_y();
        top0 = st.top;
        int ty, th;
        if (Fl::event_x() >= x() + w() - BAR - 2 && thumb(ty, th)) {
          drag = 2;
          if (my0 < ty || my0 > ty + th) {   // en el carril: salta allí
            st.top = (double)(my0 - y() - th / 2) / std::max(1, h() - 8 - th) * max_top();
            clamp();
            top0 = st.top;
            redraw();
            if (on_change) on_change();
          }
        } else drag = 1;
        return 1;
      }
      case FL_DRAG: {
        int dy = Fl::event_y() - my0;
        if (drag == 2) {
          int ty, th;
          if (thumb(ty, th)) st.top = top0 + dy * max_top() / std::max(1, h() - 8 - th);
        } else st.top = top0 - dy / zoom();   // arrastrar la página, como con la mano
        clamp();
        redraw();
        if (on_change) on_change();
        return 1;
      }
      case FL_RELEASE: drag = 0; return 1;
      case FL_MOUSEWHEEL:
        if (Fl::event_state(FL_COMMAND | FL_CTRL)) { set_zoom(zoom() * (Fl::event_dy() < 0 ? 1.15 : 1 / 1.15)); return 1; }
        scroll(Fl::event_dy() * 48 / zoom());
        return 1;
      case FL_KEYBOARD: {
        int k = Fl::event_key();
        const char* t = Fl::event_text();
        if (t && (*t == '+' || *t == '=')) { set_zoom(zoom() * 1.25); return 1; }
        if (t && *t == '-') { set_zoom(zoom() * 0.8); return 1; }
        if (t && *t == '0') { fit(); return 1; }
        if (k == FL_Page_Down || k == ' ') { scroll(view_h() * 0.9); return 1; }
        if (k == FL_Page_Up) { scroll(-view_h() * 0.9); return 1; }
        if (k == FL_Down) { scroll(40 / zoom()); return 1; }
        if (k == FL_Up) { scroll(-40 / zoom()); return 1; }
        if (k == FL_Home) { go_page(0); return 1; }
        if (k == FL_End) { go_page((int)py.size() - 1); return 1; }
        if (k == FL_Enter || k == FL_F + 3) { next_hit(!Fl::event_shift()); return 1; }
        return 0;
      }
    }
    return Fl_Widget::handle(e);
  }
  void draw() override {
    const Theme& t = T();
    fl_push_clip(x(), y(), w(), h());
    fl_color(t.dark ? 0x10131800 : 0xe5e7eb00);
    fl_rectf(x(), y(), w(), h());
    if (!pdf || py.empty()) { fl_pop_clip(); return; }
    double z = zoom();
    int cx = x() + (w() - BAR) / 2;
    for (size_t p = 0; p < py.size(); p++) {
      double top = (py[p] - st.top) * z + GAP;
      if (top > h()) break;
      int W = (int)std::lround(pw[p] * z), H = (int)std::lround(ph[p] * z);
      if (top + H < 0) continue;
      int X = cx - W / 2, Y = y() + (int)std::lround(top);
      fl_color(t.dark ? 0x00000000 : 0xcbd5e100);
      fl_rectf(X + 2, Y + 3, W, H);   // la sombra
      fl_color(FL_WHITE);
      fl_rectf(X, Y, W, H);
      if (Fl_RGB_Image* im = page_image((int)p, z)) {
        im->scale(W, H, 0, 1);
        im->draw(X, Y);
      }
      fl_color(t.border);
      fl_rect(X, Y, W, H);
      // lo encontrado, en amarillo (el actual, en naranja)
      for (size_t k = 0; k < hits.size(); k++) {
        const Hit& hh = hits[k];
        if (hh.page != (int)p) continue;
        int hx = X + (int)std::lround(hh.x * z), hy = Y + (int)std::lround(hh.y * z), hw = std::max(2, (int)std::lround(hh.w * z)), hgt = std::max(2, (int)std::lround(hh.h * z));
        fl_color((int)k == hit_cur ? 0xf9731600 : 0xfacc1500);
        fl_line_style(FL_SOLID, 2);
        fl_rect(hx, hy, hw, hgt);
        fl_line_style(0);
      }
    }
    int ty, th;
    if (thumb(ty, th)) {
      fl_color(t.dark ? 0x2a2f3800 : 0xd1d5db00);
      fl_rectf(x() + w() - BAR + 2, y() + 4, BAR - 5, h() - 8);
      fl_color(t.dark ? 0x6b728000 : 0x9ca3af00);
      fl_rectf(x() + w() - BAR + 2, ty, BAR - 5, th);
    }
    fl_pop_clip();
  }
};

}  // namespace pb
// ---- Word en pestañas: el editor (las páginas como en Word, con el cursor, la selección y el formato).
namespace pb {

class DocView : public Fl_Widget {
public:
  struct Seg {
    int run = -1;            // -1: la viñeta o el número de la lista
    size_t off0 = 0, off1 = 0;   // los bytes del párrafo que ocupa
    double x = 0, w = 0;
    Fl_Font font = FL_HELVETICA;
    int px = 12;
    Fl_Color color = FL_BLACK;
    bool u = false;
    int pic = -1;
    double ph = 0;
    std::string text;
  };
  struct Line {
    int para = 0, page = 0;
    double y = 0, h = 0, base = 0;   // en la página (px)
    size_t off0 = 0, off1 = 0;
    std::vector<Seg> segs;
    double x0 = 0;                   // dónde empieza el texto (para el cursor de una línea vacía)
  };
  struct Box {
    int page = 0;
    double x = 0, y = 0, w = 0, h = 0;
    Fl_Color fill = 0;
    bool border = true;
  };
  Docx* doc = nullptr;
  DPos caret, anchor;
  double zoom_ = 1.333;   // px por punto (1,333: el 100 % de Word)
  bool fit_ = true;
  double top = 0;         // el desplazamiento vertical (px)
  std::function<void(int)> before_edit;   // 1 escribir (se agrupa), 0 lo demás
  std::function<void()> on_change;        // el texto cambió
  std::function<void()> on_move;          // el cursor o la selección cambió
  std::unique_ptr<DRun> pending;          // el formato para lo próximo que se escriba
  std::vector<Line> lines;
  std::vector<Box> boxes;
  int pages = 1;
  int laid_version = -1;
  double laid_zoom = 0;
  static const int GAP = 16, BAR = 12;
  int drag = 0;
  double want_x = -1;    // la columna que se busca al subir y bajar
  std::map<int, std::unique_ptr<Fl_RGB_Image>> pic_img;
  std::map<int, std::vector<unsigned char>> pic_px;
  DocView(int x, int y, int w, int h) : Fl_Widget(x, y, w, h) {}
  void changed() {
    laid_version = -1;
    pic_img.clear();
    pic_px.clear();
    caret = anchor = DPos();
    pending.reset();
    top = 0;
    redraw();
  }
  double zoom() const { return fit_ && doc ? std::max(0.3, std::min(2.0, (w() - 2 * GAP - BAR) / doc->pw)) : zoom_; }
  void set_zoom(double z) {
    zoom_ = std::max(0.3, std::min(4.0, z));
    fit_ = false;
    redraw();
    if (on_move) on_move();
  }
  void fit() {
    fit_ = true;
    redraw();
    if (on_move) on_move();
  }
  double page_h() const { return doc ? doc->ph * zoom() : 1000; }
  double page_w() const { return doc ? doc->pw * zoom() : 800; }
  double page_top(int p) const { return GAP + p * (page_h() + GAP); }
  double page_x() const { return x() + std::max((double)GAP, (w() - BAR - page_w()) / 2); }
  double total_h() const { return page_top(pages) + GAP; }
  double max_top() const { return std::max(0.0, total_h() - h()); }

  // ---- medir: el documento en líneas y cajas (las celdas)
  struct Fmt {
    Fl_Font font;
    int px;
    Fl_Color color;
    bool u;
    double sz;
  };
  Fmt fmt_of(const DPara& p, const DRun& r) const {
    const DStyle* s = nullptr;
    auto it = doc->styles.find(p.style.empty() ? doc->def_para : p.style);
    if (it != doc->styles.end()) s = &it->second;
    bool b = docx_eff(*doc, p, r, 0), i = docx_eff(*doc, p, r, 1), u = docx_eff(*doc, p, r, 2);
    double sz = r.sz > 0 ? r.sz : s && s->sz > 0 ? s->sz : doc->def_sz;
    std::string c = !r.color.empty() ? r.color : s && !s->color.empty() ? s->color : doc->def_color;
    Fmt f;
    f.font = FL_HELVETICA + (b ? FL_BOLD : 0) + (i ? FL_ITALIC : 0);
    f.sz = sz;
    f.px = std::max(1, (int)std::lround(sz * zoom()));
    f.color = c.size() == 6 ? fl_rgb_color((uchar)std::strtol(c.substr(0, 2).c_str(), nullptr, 16), (uchar)std::strtol(c.substr(2, 2).c_str(), nullptr, 16),
                                           (uchar)std::strtol(c.substr(4, 2).c_str(), nullptr, 16))
                            : (Fl_Color)FL_BLACK;
    f.u = u;
    return f;
  }
  DStyle para_style(const DPara& p) const {
    DStyle r;
    auto it = doc->styles.find(p.style.empty() ? doc->def_para : p.style);
    if (it != doc->styles.end()) r = it->second;
    if (r.after < 0) r.after = doc->def_after;
    if (r.before < 0) r.before = doc->def_before;
    if (r.line == -1) r.line = doc->def_line;
    DStyle direct;
    docx_ppr_into(&p.ppr, direct);
    if (direct.before >= 0) r.before = direct.before;
    if (direct.after >= 0) r.after = direct.after;
    if (direct.line != -1) r.line = direct.line;
    // la sangría: la de la lista, luego la del párrafo
    if (p.num_id > 0) {
      auto n = doc->nums.find(p.num_id);
      if (n != doc->nums.end()) {
        auto l = n->second.find(p.ilvl);
        if (l != n->second.end()) {
          if (l->second.ind_left >= 0) r.ind_left = l->second.ind_left;
          if (l->second.ind_first != -999) r.ind_first = l->second.ind_first;
        }
      }
    }
    if (direct.ind_left >= 0) r.ind_left = direct.ind_left;
    if (direct.ind_right >= 0) r.ind_right = direct.ind_right;
    if (direct.ind_first != -999) r.ind_first = direct.ind_first;
    if (r.ind_left < 0) r.ind_left = 0;
    if (r.ind_right < 0) r.ind_right = 0;
    if (r.ind_first == -999) r.ind_first = 0;
    if (p.align >= 0) r.align = p.align;
    return r;
  }
  struct Ctx {
    int page = 0;
    double y = 0;
    bool paginate = true;
    std::map<int, std::vector<int>> counters;   // numId → contador por nivel
    int para = 0;                               // el índice del próximo párrafo (orden de lectura)
  };
  double content_top() const { return doc->mt * zoom(); }
  double content_bottom() const { return (doc->ph - doc->mb) * zoom(); }
  void new_page(Ctx& c) {
    c.page++;
    c.y = content_top();
    pages = std::max(pages, c.page + 1);
  }
  static bool is_page_break(const DRun& r) {
    if (r.kind != 2 || r.raw.tag != "w:r") return false;
    for (auto& k : r.raw.kids)
      if (k.tag == "w:br" && attr(k.at, "w:type") == "page") return true;
    return false;
  }
  void lay_para(DPara& p, double x0, double width, Ctx& c) {
    DStyle st = para_style(p);
    double z = zoom();
    int pi = c.para++;
    double before = st.before * z, after = st.after * z;
    if (c.y > content_top() + 0.5 || !c.paginate) c.y += before;
    double left = x0 + st.ind_left * z, right = x0 + width - st.ind_right * z;
    double first = left + st.ind_first * z;
    // la viñeta o el número
    Seg prefix;
    bool has_prefix = false;
    if (p.num_id > 0) {
      auto n = doc->nums.find(p.num_id);
      if (n != doc->nums.end()) {
        auto l = n->second.find(p.ilvl);
        DNumLvl lv = l != n->second.end() ? l->second : DNumLvl();
        auto& cnt = c.counters[p.num_id];
        if ((int)cnt.size() <= p.ilvl) cnt.resize((size_t)p.ilvl + 1, 0);
        cnt.resize((size_t)p.ilvl + 1);
        if (cnt[(size_t)p.ilvl] == 0) cnt[(size_t)p.ilvl] = lv.start - 1;
        cnt[(size_t)p.ilvl]++;
        std::string t;
        if (lv.fmt == "bullet") t = docx_bullet(lv.text);
        else if (lv.fmt != "none") {
          t = lv.text;
          for (int k = 0; k <= p.ilvl && k < 9; k++) {
            std::string key = "%" + std::to_string(k + 1);
            size_t at = t.find(key);
            if (at == std::string::npos) continue;
            DNumLvl lk = n->second.count(k) ? n->second[k] : DNumLvl();
            int v = k < (int)cnt.size() ? cnt[(size_t)k] : 1;
            t.replace(at, key.size(), docx_counter(lk.fmt, std::max(1, v)));
          }
        }
        if (!t.empty()) {
          DRun r0 = para_fmt_at(p, 0);
          Fmt f = fmt_of(p, r0);
          prefix.text = t;
          prefix.font = f.font & ~FL_ITALIC;
          prefix.px = f.px;
          prefix.color = f.color;
          prefix.x = first;
          fl_font(prefix.font, prefix.px);
          prefix.w = fl_width(t.c_str());
          has_prefix = true;
          // el texto empieza en la sangría (o detrás de la viñeta, si no cabe)
          first = std::max(left, first + prefix.w + 4 * z);
        }
      }
    }
    // las piezas: palabras (con sus espacios detrás), tabuladores, saltos e imágenes
    struct Tok {
      int run;
      size_t off0, off1;
      std::string text;
      double w;
      Fmt f;
      int kind;   // 0 palabra, 1 tab, 2 salto, 3 imagen, 4 salto de página
      double ph;
      int pic;
    };
    std::vector<Tok> toks;
    size_t at = 0;
    for (size_t ri = 0; ri < p.runs.size(); ri++) {
      DRun& r = p.runs[ri];
      size_t n = run_len(r);
      if (r.kind == 1) {
        double pw = r.pw * z, ph = r.ph * z;
        if (pw <= 0 || ph <= 0) { pw = 120 * z; ph = 90 * z; }
        double maxw = right - left;
        if (pw > maxw && maxw > 10) { ph *= maxw / pw; pw = maxw; }
        toks.push_back({(int)ri, at, at + 3, "", pw, Fmt(), 3, ph, r.pic});
      } else if (r.kind == 2 && is_page_break(r)) toks.push_back({(int)ri, at, at, "", 0, Fmt(), 4, 0, -1});
      else if (r.kind == 0 && !r.text.empty()) {
        Fmt f = fmt_of(p, r);
        fl_font(f.font, f.px);
        const std::string& t = r.text;
        size_t i = 0;
        while (i < t.size()) {
          if (t[i] == '\t' || t[i] == '\n') {
            toks.push_back({(int)ri, at + i, at + i + 1, std::string(1, t[i]), 0, f, t[i] == '\t' ? 1 : 2, 0, -1});
            i++;
            continue;
          }
          size_t j = i;
          while (j < t.size() && t[j] != ' ' && t[j] != '\t' && t[j] != '\n') j++;
          while (j < t.size() && t[j] == ' ') j++;
          std::string w = t.substr(i, j - i);
          toks.push_back({(int)ri, at + i, at + j, w, fl_width(w.c_str()), f, 0, 0, -1});
          i = j;
        }
      }
      at += n;
    }
    // el alto de una línea vacía: el del primer texto o el del estilo
    DRun r0 = para_fmt_at(p, 0);
    Fmt f0 = fmt_of(p, r0);
    auto line_h = [&](int px, double& asc) {
      fl_font(FL_HELVETICA, px);
      double hh = fl_height(), d = fl_descent();
      asc = hh - d;
      double mult = st.line > 0 ? st.line : 1;
      if (st.line < 0) return -st.line * z;   // exacto
      return hh * mult;
    };
    size_t k = 0;
    bool first_line = true;
    bool page_after = false;
    do {
      Line ln;
      ln.para = pi;
      double lx = first_line ? first : left, avail = right - lx;
      ln.x0 = lx;
      double cx = lx, asc = 0, hgt = 0;
      ln.off0 = k < toks.size() ? toks[k].off0 : para_len(p);
      bool broke = false;
      while (k < toks.size()) {
        Tok& t = toks[k];
        if (t.kind == 4) { k++; page_after = true; broke = true; break; }
        if (t.kind == 2) {
          Seg s;
          s.run = t.run; s.off0 = t.off0; s.off1 = t.off1; s.x = cx; s.w = 0; s.font = t.f.font; s.px = t.f.px; s.color = t.f.color;
          ln.segs.push_back(s);
          k++;
          broke = true;
          break;
        }
        double tw = t.w;
        if (t.kind == 1) {   // al próximo tope de 1,25 cm (36 pt)
          double step = 36 * z, rel = cx - left;
          tw = (std::floor(rel / step) + 1) * step - rel;
          if (tw < 4) tw += step;
        }
        // lo que no cabe pasa a la línea siguiente (los espacios del final sí caben)
        double vis = tw;
        if (t.kind == 0) {
          size_t e = t.text.find_last_not_of(' ');
          if (e != std::string::npos && e + 1 < t.text.size()) {
            fl_font(t.f.font, t.f.px);
            vis = fl_width(t.text.substr(0, e + 1).c_str());
          }
        }
        if (cx + vis > lx + avail + 0.5 && !ln.segs.empty()) break;
        if (cx + vis > lx + avail + 0.5 && ln.segs.empty() && t.kind == 0 && t.text.size() > 1) {
          // una palabra más larga que la línea: se parte por caracteres
          fl_font(t.f.font, t.f.px);
          size_t cut = 0, q = 0;
          while (q < t.text.size()) {
            size_t nq = q + (size_t)std::max(1, fl_utf8len1(t.text[q]));
            if (fl_width(t.text.substr(0, nq).c_str()) > avail) break;
            q = nq;
            cut = q;
          }
          if (cut == 0) cut = (size_t)std::max(1, fl_utf8len1(t.text[0]));
          Tok rest = t;
          rest.text = t.text.substr(cut);
          rest.off0 = t.off0 + cut;
          rest.w = fl_width(rest.text.c_str());
          t.text = t.text.substr(0, cut);
          t.off1 = t.off0 + cut;
          t.w = fl_width(t.text.c_str());
          tw = t.w;
          toks.insert(toks.begin() + (long)k + 1, rest);
        }
        Seg s;
        s.run = t.run; s.off0 = t.off0; s.off1 = t.off1; s.x = cx; s.w = tw;
        s.font = t.f.font; s.px = t.f.px; s.color = t.f.color; s.u = t.f.u;
        s.text = t.kind == 0 ? t.text : "";
        if (t.kind == 3) {
          s.pic = t.pic;
          s.ph = t.ph;
          hgt = std::max(hgt, t.ph + 2);
          asc = std::max(asc, t.ph);
        } else {
          double a2;
          hgt = std::max(hgt, line_h(t.f.px, a2));
          asc = std::max(asc, a2);
        }
        ln.segs.push_back(s);
        cx += tw;
        k++;
      }
      (void)broke;
      if (ln.segs.empty() || hgt <= 0) {
        double a2;
        hgt = std::max(hgt, line_h(f0.px, a2));
        asc = std::max(asc, a2);
      }
      ln.off1 = k < toks.size() ? toks[k].off0 : para_len(p);
      if (!ln.segs.empty()) ln.off1 = std::max(ln.off1, ln.segs.back().off1);
      // alinear
      double used = cx - lx;
      bool last = k >= toks.size();
      if (st.align == 1 || st.align == 2) {
        // sin los espacios del final
        double trail = 0;
        if (!ln.segs.empty() && !ln.segs.back().text.empty()) {
          const Seg& s = ln.segs.back();
          size_t e = s.text.find_last_not_of(' ');
          fl_font(s.font, s.px);
          trail = s.w - (e == std::string::npos ? 0 : fl_width(s.text.substr(0, e + 1).c_str()));
        }
        double shift = (avail - (used - trail)) / (st.align == 1 ? 2 : 1);
        if (shift > 0)
          for (auto& s : ln.segs) s.x += shift;
      } else if (st.align == 3 && !last && !broke && ln.segs.size() > 1) {
        double extra = avail - used;
        if (extra > 0 && extra < avail * 0.5) {
          double step = extra / (double)(ln.segs.size() - 1);
          for (size_t q = 1; q < ln.segs.size(); q++) ln.segs[q].x += step * (double)q;
        }
      }
      if (has_prefix && first_line) {
        Seg pr = prefix;
        pr.off0 = pr.off1 = 0;
        ln.segs.insert(ln.segs.begin(), pr);
      }
      // la página
      if (c.paginate && c.y + hgt > content_bottom() && c.y > content_top() + 0.5) new_page(c);
      ln.page = c.page;
      ln.y = c.y;
      ln.h = hgt;
      ln.base = hgt - (hgt - asc) * 0.5 - (hgt - asc > 0 ? 0 : 0);
      // la línea base: el texto pegado abajo, con el espacio extra del interlineado arriba
      {
        double a2;
        double nat = line_h(f0.px, a2);
        (void)nat;
        double desc = 0;
        fl_font(FL_HELVETICA, ln.segs.empty() ? f0.px : std::max(1, ln.segs.back().px));
        desc = fl_descent();
        ln.base = hgt - desc - (hgt - (asc + desc)) * 0.25;
        if (ln.base < asc) ln.base = asc;
      }
      lines.push_back(std::move(ln));
      c.y += hgt;
      first_line = false;
      if (page_after && c.paginate) {
        new_page(c);
        page_after = false;
      }
    } while (k < toks.size());
    c.y += after;
  }
  void lay_blocks(std::vector<DBlock>& bs, double x0, double width, Ctx& c, int depth) {
    for (auto& b : bs) {
      if (b.kind == 0) lay_para(b.p, x0, width, c);
      else if (b.kind == 1) lay_table(b.t, x0, width, c, depth);
    }
  }
  void lay_table(DTable& t, double x0, double width, Ctx& c, int depth) {
    double z = zoom();
    double tot = 0;
    for (double v : t.cols) tot += v;
    double k = tot * z > width && tot > 0 ? width / (tot * z) : 1;
    std::vector<double> cx = {x0};
    for (double v : t.cols) cx.push_back(cx.back() + v * z * k);
    // el margen de las celdas: el de la tabla (tblCellMar) o el de Word, 108 twips
    double mar = 5.4;
    if (const XN* cm = t.tblpr.child("w:tblCellMar")) {
      const XN* l = cm->child("w:left");
      if (!l) l = cm->child("w:start");
      if (l && !l->val("w:w").empty()) mar = std::atof(l->val("w:w").c_str()) / 20;
    }
    double pad = mar * z * k, vpad = 1.5 * z;
    for (auto& row : t.rows) {
      size_t first_line = lines.size(), first_box = boxes.size();
      int page0 = c.page;
      double y0 = c.y, hmax = 0;
      size_t col = 0;
      std::vector<std::pair<size_t, double>> cells;   // (caja, alto)
      for (auto& cell : row.cells) {
        size_t c1 = std::min(cx.size() - 1, col + (size_t)cell.span);
        double ax = cx[std::min(col, cx.size() - 1)], bx = cx[c1];
        Ctx cc = c;
        cc.paginate = false;
        cc.y = y0 + vpad;
        cc.page = page0;
        Box bx_;
        bx_.page = page0;
        bx_.x = ax;
        bx_.y = y0;
        bx_.w = bx - ax;
        bx_.fill = cell.fill.size() == 6 ? fl_rgb_color((uchar)std::strtol(cell.fill.substr(0, 2).c_str(), nullptr, 16), (uchar)std::strtol(cell.fill.substr(2, 2).c_str(), nullptr, 16),
                                                        (uchar)std::strtol(cell.fill.substr(4, 2).c_str(), nullptr, 16))
                                         : 0;
        bx_.border = t.borders;
        boxes.push_back(bx_);
        size_t bi = boxes.size() - 1;
        lay_blocks(cell.blocks, ax + pad, std::max(10.0, bx - ax - 2 * pad), cc, depth + 1);
        c.para = cc.para;
        c.counters = cc.counters;
        double hh = cc.y - y0 + vpad;
        cells.push_back({bi, hh});
        hmax = std::max(hmax, hh);
        col = c1;
      }
      hmax = std::max(hmax, 8.0 * z);
      for (auto& cl : cells) boxes[cl.first].h = hmax;
      // la fila no cabe: a la página siguiente, entera
      if (c.paginate && y0 + hmax > content_bottom() && y0 > content_top() + 0.5) {
        new_page(c);
        double dy = c.y - y0;
        for (size_t q = first_line; q < lines.size(); q++) { lines[q].page = c.page; lines[q].y += dy; }
        for (size_t q = first_box; q < boxes.size(); q++) { boxes[q].page = c.page; boxes[q].y += dy; }
        y0 = c.y;
      }
      c.y = y0 + hmax;
    }
    c.y += 4 * z;
  }
  void layout() {
    if (!doc) return;
    double z = zoom();
    if (laid_version == doc->version && std::fabs(laid_zoom - z) < 1e-9) return;
    lines.clear();
    boxes.clear();
    pages = 1;
    Ctx c;
    c.y = content_top();
    lay_blocks(doc->body, doc->ml * z, (doc->pw - doc->ml - doc->mr) * z, c, 0);
    laid_version = doc->version;
    laid_zoom = z;
  }

  // ---- del cursor a la pantalla y al revés
  double seg_x(const Seg& s, size_t off) const {
    if (off <= s.off0 || s.run < 0) return s.x;
    if (off >= s.off1) return s.x + s.w;
    if (s.pic >= 0) return s.x + s.w;
    fl_font(s.font, s.px);
    return s.x + fl_width(s.text.substr(0, off - s.off0).c_str());
  }
  // La línea de una posición (la última del párrafo que la contiene).
  int line_of(DPos p) const {
    int best = -1;
    for (size_t i = 0; i < lines.size(); i++) {
      const Line& l = lines[i];
      if (l.para != p.p) {
        if (best >= 0) break;
        continue;
      }
      if (best < 0 || p.off >= l.off0) best = (int)i;
      if (p.off < l.off1) break;
    }
    return best;
  }
  double x_of(DPos p, int li) const {
    if (li < 0) return 0;
    const Line& l = lines[(size_t)li];
    double x = l.x0;
    bool any = false;
    for (auto& s : l.segs) {
      if (s.run < 0) continue;
      if (!any) x = s.x;
      any = true;
      if (p.off >= s.off0 && p.off <= s.off1) return seg_x(s, p.off);
      if (p.off > s.off1) x = s.x + s.w;
    }
    return x;
  }
  DPos pos_in_line(int li, double mx) const {
    const Line& l = lines[(size_t)li];
    DPos r{l.para, l.off0};
    for (auto& s : l.segs) {
      if (s.run < 0) continue;
      if (mx < s.x) return {l.para, s.off0};
      if (mx <= s.x + s.w) {
        if (s.pic >= 0 || s.text.empty()) return {l.para, mx < s.x + s.w / 2 ? s.off0 : s.off1};
        fl_font(s.font, s.px);
        size_t q = 0;
        double px0 = s.x;
        while (q < s.text.size()) {
          size_t nq = q + (size_t)std::max(1, fl_utf8len1(s.text[q]));
          double px1 = s.x + fl_width(s.text.substr(0, nq).c_str());
          if (mx < (px0 + px1) / 2) return {l.para, s.off0 + q};
          px0 = px1;
          q = nq;
        }
        return {l.para, s.off1};
      }
      r = {l.para, s.off1};
    }
    // tras el final de la línea: antes del espacio o salto que la acaba
    if (!l.segs.empty() && li + 1 < (int)lines.size() && lines[(size_t)li + 1].para == l.para) {
      const Seg& s = l.segs.back();
      if (!s.text.empty() && s.text.back() == ' ' && r.off > s.off0) r.off--;
      if (s.text.empty() && s.run >= 0 && s.off1 == s.off0 + 1) r.off = s.off0;   // un salto de línea
    }
    return r;
  }
  // El punto de la pantalla (mx, my) a una posición del texto.
  DPos hit(int mx, int my) {
    layout();
    double dy = my - y() + top;
    int pg = std::max(0, std::min(pages - 1, (int)((dy - GAP) / (page_h() + GAP))));
    double py = dy - page_top(pg), px = mx - page_x();
    int best = -1;
    double bd = 1e18;
    for (size_t i = 0; i < lines.size(); i++) {
      const Line& l = lines[i];
      if (l.page != pg) continue;
      // en tablas: la línea de la celda bajo el ratón
      double lx0 = l.segs.empty() ? l.x0 : std::min(l.x0, l.segs.front().x), lx1 = l.segs.empty() ? l.x0 + 20 : l.segs.back().x + l.segs.back().w + 40;
      double ddy = py < l.y ? l.y - py : py > l.y + l.h ? py - l.y - l.h : 0;
      double ddx = px < lx0 - 30 ? lx0 - 30 - px : px > lx1 + 400 ? px - lx1 - 400 : 0;
      double dd = ddy * 4 + ddx;
      if (dd < bd) { bd = dd; best = (int)i; }
    }
    if (best < 0) return caret;
    return pos_in_line(best, px);
  }
  void show_caret() {
    layout();
    int li = line_of(caret);
    if (li < 0) return;
    const Line& l = lines[(size_t)li];
    double y0 = page_top(l.page) + l.y;
    if (y0 < top + 10) top = y0 - 30;
    else if (y0 + l.h > top + h() - 10) top = y0 + l.h - h() + 40;
    top = std::max(0.0, std::min(max_top(), top));
  }
  // ---- editar
  bool has_sel() const { return caret != anchor; }
  DPos sel_a() const { return anchor < caret ? anchor : caret; }
  DPos sel_b() const { return anchor < caret ? caret : anchor; }
  void edited(bool move = true) {
    pending.reset();
    if (move) anchor = caret;
    want_x = -1;
    show_caret();
    redraw();
    if (on_change) on_change();
  }
  void moved(bool extend) {
    if (!extend) anchor = caret;
    pending.reset();
    show_caret();
    redraw();
    if (on_move) on_move();
  }
  void type(const std::string& t) {
    if (!doc || t.empty()) return;
    if (before_edit) before_edit(has_sel() ? 0 : 1);
    std::unique_ptr<DRun> keep = std::move(pending);
    if (has_sel()) caret = docx_erase(*doc, sel_a(), sel_b());
    caret = docx_insert(*doc, caret, t, keep.get());
    edited();
  }
  void erase_sel() {
    if (!has_sel()) return;
    if (before_edit) before_edit(0);
    caret = docx_erase(*doc, sel_a(), sel_b());
    edited();
  }
  size_t prev_off(const DPara& p, size_t off) const {
    std::string t = para_text(p);
    if (off == 0) return 0;
    size_t q = off - 1;
    while (q > 0 && ((unsigned char)t[q] & 0xC0) == 0x80) q--;
    return q;
  }
  size_t next_off(const DPara& p, size_t off) const {
    std::string t = para_text(p);
    if (off >= t.size()) return t.size();
    return off + (size_t)std::max(1, fl_utf8len1(t[off]));
  }
  DPara& para(int i) {
    auto ps = docx_paras(*doc);
    return ps[(size_t)std::max(0, std::min((int)ps.size() - 1, i))].p();
  }
  int para_count() { return (int)docx_paras(*doc).size(); }
  void backspace() {
    if (has_sel()) { erase_sel(); return; }
    if (caret.off == 0) {
      DPara& p = para(caret.p);
      // un salto de página al principio del párrafo: se quita él solo
      if (!p.runs.empty() && is_page_break(p.runs[0])) {
        if (before_edit) before_edit(0);
        p.runs.erase(p.runs.begin());
        doc->version++;
        edited();
        return;
      }
      if (caret.p == 0) return;
      if (before_edit) before_edit(0);
      // al principio de una lista: primero se quita la viñeta
      if (p.num_id > 0) {
        p.num_id = 0;
        doc->version++;
      } else caret = docx_join_prev(*doc, caret.p);
      edited();
      return;
    }
    if (before_edit) before_edit(1);
    size_t q = prev_off(para(caret.p), caret.off);
    caret = docx_erase(*doc, {caret.p, q}, caret);
    edited();
  }
  void del() {
    if (has_sel()) { erase_sel(); return; }
    DPara& p = para(caret.p);
    if (caret.off >= para_len(p)) {
      if (caret.p + 1 >= para_count()) return;
      if (before_edit) before_edit(0);
      DPos keep = caret;
      docx_join_prev(*doc, caret.p + 1);
      caret = keep;
      edited();
      return;
    }
    if (before_edit) before_edit(1);
    docx_erase(*doc, caret, {caret.p, next_off(p, caret.off)});
    edited();
  }
  void enter(bool soft) {
    if (before_edit) before_edit(0);
    if (has_sel()) caret = docx_erase(*doc, sel_a(), sel_b());
    if (soft) caret = insert_break();
    else {
      // Intro en una línea de lista vacía: se acaba la lista
      DPara& p = para(caret.p);
      if (p.num_id > 0 && para_len(p) == 0) {
        p.num_id = 0;
        doc->version++;
      } else caret = docx_split(*doc, caret);
    }
    edited();
  }
  // ⌘/Ctrl + Intro: un salto de página (el párrafo se parte y el nuevo empieza en la página siguiente)
  void page_break() {
    if (before_edit) before_edit(0);
    if (has_sel()) caret = docx_erase(*doc, sel_a(), sel_b());
    caret = docx_split(*doc, caret);
    DRun br;
    br.kind = 2;
    br.raw = xn_read("<w:r><w:br w:type=\"page\"/></w:r>").kids[0];
    para(caret.p).runs.insert(para(caret.p).runs.begin(), br);
    doc->version++;
    edited();
  }
  DPos insert_break() {
    auto ps = docx_paras(*doc);
    DPara& p = ps[(size_t)caret.p].p();
    size_t off = para_insert(p, caret.off, "\n");
    doc->version++;
    return {caret.p, off};
  }
  // Mover el cursor: por carácter, palabra, línea, inicio/fin.
  void move_h(int dir, bool word) {
    DPara& p = para(caret.p);
    std::string t = para_text(p);
    if (dir < 0) {
      if (caret.off == 0) {
        if (caret.p > 0) caret = {caret.p - 1, para_len(para(caret.p - 1))};
        return;
      }
      caret.off = prev_off(p, caret.off);
      if (word) {
        while (caret.off > 0 && t[caret.off - 1] == ' ') caret.off--;
        while (caret.off > 0 && t[caret.off - 1] != ' ') caret.off = prev_off(p, caret.off);
      }
    } else {
      if (caret.off >= t.size()) {
        if (caret.p + 1 < para_count()) caret = {caret.p + 1, 0};
        return;
      }
      caret.off = next_off(p, caret.off);
      if (word) {
        while (caret.off < t.size() && t[caret.off] != ' ') caret.off = next_off(p, caret.off);
        while (caret.off < t.size() && t[caret.off] == ' ') caret.off++;
      }
    }
  }
  void move_v(int dir) {
    layout();
    int li = line_of(caret);
    if (li < 0) return;
    if (want_x < 0) want_x = x_of(caret, li);
    int nl = li + dir;
    if (nl < 0) { caret = {0, 0}; return; }
    if (nl >= (int)lines.size()) { caret = {lines.back().para, para_len(para(lines.back().para))}; return; }
    double wx = want_x;
    caret = pos_in_line(nl, wx);
    want_x = wx;
  }
  void select_word() {
    DPara& p = para(caret.p);
    std::string t = para_text(p);
    size_t a = caret.off, b = caret.off;
    auto word = [&](size_t i) { return i < t.size() && t[i] != ' ' && t[i] != '\t' && t[i] != '\n' && t[i] != ',' && t[i] != '.' && t[i] != ';' && t[i] != ':'; };
    while (a > 0 && word(a - 1)) a--;
    while (b < t.size() && word(b)) b++;
    anchor = {caret.p, a};
    caret = {caret.p, b};
  }
  // Buscar desde el cursor (sin mayúsculas ni tildes); lo encontrado queda elegido.
  bool find_next(const std::string& q) {
    if (!doc || q.empty()) return false;
    std::string f = fold(q);
    auto ps = docx_paras(*doc);
    int n = (int)ps.size();
    for (int step = 0; step <= n; step++) {
      int pi = (sel_b().p + step) % n;
      std::string t = para_text(ps[(size_t)pi].p());
      // fold cambia los bytes de los acentos: se busca carácter a carácter
      size_t from = step == 0 ? sel_b().off : 0;
      for (size_t i = from; i < t.size(); i += (size_t)std::max(1, fl_utf8len1(t[i]))) {
        size_t j = i;
        std::string acc;
        while (j < t.size() && acc.size() < f.size()) {
          size_t nj = j + (size_t)std::max(1, fl_utf8len1(t[j]));
          acc += fold(t.substr(j, nj - j));
          j = nj;
        }
        if (acc == f) {
          anchor = {pi, i};
          caret = {pi, j};
          moved(true);
          return true;
        }
      }
      if (step == n) break;
    }
    return false;
  }
  // ---- el formato
  void toggle(int which) {
    if (!doc) return;
    if (!has_sel()) {   // sin selección: para lo próximo que se escriba
      if (!pending) pending.reset(new DRun(para_fmt_at(para(caret.p), caret.off)));
      bool on = docx_eff(*doc, para(caret.p), *pending, which);
      (which == 0 ? pending->b : which == 1 ? pending->i : pending->u) = on ? 0 : 1;
      pending->link = XN();
      if (on_move) on_move();
      return;
    }
    if (before_edit) before_edit(0);
    bool all = docx_all(*doc, sel_a(), sel_b(), which);
    docx_format(*doc, sel_a(), sel_b(), [&](DRun& r) { (which == 0 ? r.b : which == 1 ? r.i : r.u) = all ? 0 : 1; });
    edited(false);
  }
  bool is_on(int which) {
    if (!doc) return false;
    if (pending) return docx_eff(*doc, para(caret.p), *pending, which);
    if (has_sel()) return docx_all(*doc, sel_a(), sel_b(), which);
    DPara& p = para(caret.p);
    return docx_eff(*doc, p, para_fmt_at(p, caret.off), which);
  }
  void para_do(const std::function<void(DPara&)>& fn) {
    if (!doc) return;
    if (before_edit) before_edit(0);
    docx_paras_do(*doc, sel_a().p, sel_b().p, fn);
    edited(false);
  }

  // ---- los eventos
  int handle(int e) override {
    if (!doc) return Fl_Widget::handle(e);
    switch (e) {
      case FL_ENTER: case FL_LEAVE: if (window()) window()->cursor(e == FL_ENTER ? FL_CURSOR_INSERT : FL_CURSOR_DEFAULT); return 1;
      case FL_MOVE: if (window()) window()->cursor(Fl::event_x() >= x() + w() - BAR - 2 ? FL_CURSOR_DEFAULT : FL_CURSOR_INSERT); return 1;
      case FL_FOCUS: case FL_UNFOCUS: redraw(); return 1;
      case FL_PUSH: {
        take_focus();
        if (Fl::event_x() >= x() + w() - BAR - 2) {   // la barra
          drag = 2;
          double th = std::max(30.0, h() * h() / std::max(1.0, total_h()));
          top = (Fl::event_y() - y() - th / 2) / std::max(1.0, h() - th) * max_top();
          top = std::max(0.0, std::min(max_top(), top));
          redraw();
          return 1;
        }
        drag = 1;
        DPos p = hit(Fl::event_x(), Fl::event_y());
        caret = p;
        if (!Fl::event_shift()) anchor = p;
        if (Fl::event_clicks() == 1) select_word();
        else if (Fl::event_clicks() >= 2) { anchor = {caret.p, 0}; caret = {caret.p, para_len(para(caret.p))}; }
        pending.reset();
        want_x = -1;
        redraw();
        if (on_move) on_move();
        return 1;
      }
      case FL_DRAG: {
        if (drag == 2) {
          double th = std::max(30.0, h() * h() / std::max(1.0, total_h()));
          top = (Fl::event_y() - y() - th / 2) / std::max(1.0, h() - th) * max_top();
          top = std::max(0.0, std::min(max_top(), top));
          redraw();
          return 1;
        }
        caret = hit(Fl::event_x(), Fl::event_y());
        if (Fl::event_y() > y() + h() - 10) top = std::min(max_top(), top + 20);
        if (Fl::event_y() < y() + 10) top = std::max(0.0, top - 20);
        redraw();
        if (on_move) on_move();
        return 1;
      }
      case FL_RELEASE: drag = 0; return 1;
      case FL_MOUSEWHEEL:
        if (Fl::event_state(FL_COMMAND | FL_CTRL)) { set_zoom(zoom() * (Fl::event_dy() < 0 ? 1.1 : 1 / 1.1)); return 1; }
        top = std::max(0.0, std::min(max_top(), top + Fl::event_dy() * 48));
        redraw();
        return 1;
      case FL_PASTE: {
        std::string t = Fl::event_text() ? Fl::event_text() : "";
        type(t);
        return 1;
      }
      case FL_KEYBOARD: {
        int k = Fl::event_key();
        bool cmd = Fl::event_state(FL_COMMAND), sh = Fl::event_shift(), alt = Fl::event_state(FL_ALT);
        if (cmd) {
          switch (k) {
            case 'a': anchor = {0, 0}; caret = {para_count() - 1, para_len(para(para_count() - 1))}; redraw(); if (on_move) on_move(); return 1;
            case 'c': case 'x': {
              if (!has_sel()) return 1;
              std::string t = docx_range_text(*doc, sel_a(), sel_b());
              Fl::copy(t.c_str(), (int)t.size(), 1);
              if (k == 'x') erase_sel();
              return 1;
            }
            case 'v': Fl::paste(*this, 1); return 1;
            case 'b': toggle(0); return 1;
            case 'i': toggle(1); return 1;
            case 'u': toggle(2); return 1;
            case '+': case '=': set_zoom(zoom() * 1.1); return 1;
            case '-': set_zoom(zoom() / 1.1); return 1;
            case '0': fit(); return 1;
            case FL_Enter: case FL_KP_Enter: page_break(); return 1;
            case FL_Home: caret = {0, 0}; moved(sh); return 1;
            case FL_End: caret = {para_count() - 1, para_len(para(para_count() - 1))}; moved(sh); return 1;
            case FL_Left: case FL_Right: break;
            case FL_Up: caret = {0, 0}; moved(sh); return 1;
            case FL_Down: caret = {para_count() - 1, para_len(para(para_count() - 1))}; moved(sh); return 1;
            default: return 0;   // deshacer, guardar…: los atajos del menú
          }
        }
        switch (k) {
          case FL_Left: case FL_Right:
            if (has_sel() && !sh) caret = k == FL_Left ? sel_a() : sel_b();
            else move_h(k == FL_Left ? -1 : 1, alt);
            if (cmd) {   // ⌘← y ⌘→: al principio y al final de la línea
              layout();
              int li = line_of(caret);
              if (li >= 0) caret = {lines[(size_t)li].para, k == FL_Left ? lines[(size_t)li].off0 : lines[(size_t)li].off1};
            }
            want_x = -1;
            moved(sh);
            return 1;
          case FL_Up: case FL_Down: {
            double keep = want_x;
            move_v(k == FL_Up ? -1 : 1);
            if (keep >= 0) want_x = keep;
            double w2 = want_x;
            moved(sh);
            want_x = w2;
            return 1;
          }
          case FL_Home: case FL_End: {
            layout();
            int li = line_of(caret);
            if (li >= 0) caret = {lines[(size_t)li].para, k == FL_Home ? lines[(size_t)li].off0 : std::min(lines[(size_t)li].off1, para_len(para(caret.p)))};
            moved(sh);
            return 1;
          }
          case FL_Page_Up: case FL_Page_Down: {
            for (int n = 0; n < 20; n++) move_v(k == FL_Page_Up ? -1 : 1);
            moved(sh);
            return 1;
          }
          case FL_BackSpace: backspace(); return 1;
          case FL_Delete: del(); return 1;
          case FL_Enter: case FL_KP_Enter: enter(sh); return 1;
          case FL_Tab: type("\t"); return 1;
          case FL_Escape: if (has_sel()) { anchor = caret; redraw(); if (on_move) on_move(); return 1; } return 0;
          default: break;
        }
        int del_n = 0;
        if (Fl::compose(del_n)) {
          std::string t = Fl::event_text() ? Fl::event_text() : "";
          if (del_n > 0 && caret.off >= (size_t)del_n && !has_sel()) {
            if (before_edit) before_edit(1);
            caret = docx_erase(*doc, {caret.p, caret.off - (size_t)del_n}, caret);
            anchor = caret;
          }
          if (!t.empty() && (unsigned char)t[0] >= 32 && t[0] != 127) type(t);
          else if (del_n > 0) edited();
          return 1;
        }
        return 0;
      }
    }
    return Fl_Widget::handle(e);
  }

  // ---- dibujar
  Fl_RGB_Image* pic_image(int i) {
    auto it = pic_img.find(i);
    if (it != pic_img.end()) return it->second.get();
    if (!doc || i < 0 || i >= (int)doc->pics.size()) return nullptr;
    const Pic& p = doc->pics[(size_t)i];
    pic_px[i] = p.px;
    pic_img[i].reset(new Fl_RGB_Image(pic_px[i].data(), p.w, p.h, p.d));
    return pic_img[i].get();
  }
  void draw() override {
    const Theme& t = T();
    fl_push_clip(x(), y(), w(), h());
    fl_color(t.dark ? 0x10131800 : 0xe5e7eb00);
    fl_rectf(x(), y(), w(), h());
    if (!doc) { fl_pop_clip(); return; }
    layout();
    top = std::max(0.0, std::min(max_top(), top));
    double px0 = page_x(), pw = page_w(), ph = page_h();
    int first = std::max(0, (int)((top - GAP) / (ph + GAP))), last = std::min(pages - 1, (int)((top + h()) / (ph + GAP)));
    for (int p = first; p <= last; p++) {
      int X = (int)std::lround(px0), Y = (int)std::lround(y() + page_top(p) - top);
      fl_color(t.dark ? 0x00000000 : 0xcbd5e100);
      fl_rectf(X + 2, Y + 3, (int)pw, (int)ph);
      fl_color(FL_WHITE);
      fl_rectf(X, Y, (int)pw, (int)ph);
      fl_color(t.border);
      fl_rect(X, Y, (int)pw, (int)ph);
    }
    auto sx = [&](double v) { return (int)std::lround(px0 + v); };
    auto sy = [&](int page, double v) { return (int)std::lround(y() + page_top(page) - top + v); };
    // las celdas
    for (auto& b : boxes) {
      if (b.page < first || b.page > last) continue;
      if (b.fill) {
        fl_color(b.fill);
        fl_rectf(sx(b.x), sy(b.page, b.y), (int)std::lround(b.w), (int)std::lround(b.h));
      }
      if (b.border) {
        fl_color(0xbfbfbf00);
        fl_rect(sx(b.x), sy(b.page, b.y), (int)std::lround(b.w) + 1, (int)std::lround(b.h) + 1);
      }
    }
    // la selección
    DPos a = sel_a(), bsel = sel_b();
    bool sel = has_sel();
    int cl = line_of(caret);
    for (size_t i = 0; i < lines.size(); i++) {
      const Line& l = lines[i];
      if (l.page < first || l.page > last) continue;
      int Y = sy(l.page, l.y);
      if (Y > y() + h() || Y + l.h < y()) continue;
      if (sel && l.para >= a.p && l.para <= bsel.p) {
        size_t from = l.para == a.p ? std::max(a.off, l.off0) : l.off0, to = l.para == bsel.p ? std::min(bsel.off, l.off1) : l.off1;
        bool whole_end = l.para < bsel.p && to >= l.off1;
        if (to > from || (whole_end && from <= l.off1)) {
          double x0 = x_of({l.para, from}, (int)i), x1 = x_of({l.para, to}, (int)i);
          if (whole_end) x1 += 6;
          fl_color(Fl::focus() == this ? 0xbfdbfe00 : 0xe5e7eb00);
          fl_rectf(sx(x0), Y, std::max(2, (int)std::lround(x1 - x0)), (int)std::ceil(l.h));
        }
      }
      for (auto& s : l.segs) {
        if (s.pic >= 0) {
          if (Fl_RGB_Image* im = pic_image(s.pic)) {
            im->scale((int)std::lround(s.w), (int)std::lround(s.ph), 0, 1);
            im->draw(sx(s.x), Y + (int)std::lround(l.base - s.ph));
          } else {
            fl_color(0xd1d5db00);
            fl_rect(sx(s.x), Y + (int)std::lround(l.base - s.ph), (int)s.w, (int)s.ph);
          }
          continue;
        }
        if (s.text.empty()) continue;
        fl_font(s.font, s.px);
        fl_color(s.color);
        std::string txt = s.text;
        fl_draw(txt.c_str(), sx(s.x), Y + (int)std::lround(l.base));
        if (s.u) {
          size_t e = txt.find_last_not_of(' ');
          double uw = e == std::string::npos ? 0 : fl_width(txt.substr(0, e + 1).c_str());
          fl_line(sx(s.x), Y + (int)std::lround(l.base) + 2, sx(s.x + uw), Y + (int)std::lround(l.base) + 2);
        }
      }
    }
    // el cursor
    if (cl >= 0 && !sel && Fl::focus() == this) {
      const Line& l = lines[(size_t)cl];
      int cx = sx(x_of(caret, cl)), Y = sy(l.page, l.y);
      fl_color(t.dark ? FL_WHITE : FL_BLACK);
      fl_rectf(cx, Y + 1, 2, (int)std::ceil(l.h) - 2);
    }
    // la barra
    if (total_h() > h()) {
      double th = std::max(30.0, h() * h() / total_h()), ty = y() + 4 + (h() - 8 - th) * (top / std::max(1.0, max_top()));
      fl_color(t.dark ? 0x2a2f3800 : 0xd1d5db00);
      fl_rectf(x() + w() - BAR + 2, y() + 4, BAR - 5, h() - 8);
      fl_color(t.dark ? 0x6b728000 : 0x9ca3af00);
      fl_rectf(x() + w() - BAR + 2, (int)ty, BAR - 5, (int)th);
    }
    fl_pop_clip();
  }
  // La página del cursor (para la barra de estado).
  int caret_page() {
    layout();
    int li = line_of(caret);
    return li < 0 ? 0 : lines[(size_t)li].page;
  }
};

}  // namespace pb

// ============================================================ la ventana
enum Action {
  A_NEW, A_OPEN, A_SAVE, A_SAVEAS, A_IMPORT, A_EXPORT_BC3, A_EXPORT_XLSX, A_SAMPLE, A_UNDO, A_REDO,
  A_CHAPTER, A_SUBCHAPTER, A_ITEM, A_DUP, A_COPY, A_PASTE, A_DELETE, A_UP, A_DOWN, A_MARGIN, A_RECALC,
  A_MATERIAL, A_LABOR, A_EQUIP, A_SUB, A_PCT, A_FROM_BANK, A_BANK, A_ADJUST, A_MLINE, A_MSUB, A_MDEL,
  A_VIEW_BUDGET, A_SUMMARY, A_COMPARE, A_COPYTO, A_EXPAND, A_COLLAPSE, A_PANEL, A_THEME, A_SETTINGS, A_SWAP,
  A_LOCK, A_PIN, A_PREFS, A_EXPORT_P2000, A_CALC, A_TOOLS, A_REP_APU, A_REP_APU_X, A_REP_BUD, A_REP_BUD_X,
  A_GANTT, A_SCHEDULE, A_CHAIN, A_CALENDAR, A_CRIT, A_ONLYCRIT, A_ZOOM_IN, A_ZOOM_OUT, A_BASELINE, A_CLEARBASE,
  A_STATUS, A_UPDATE, A_LEVEL, A_UNLEVEL, A_XML_EXPORT, A_XML_IMPORT,
  A_CERT, A_CERT_NEW, A_CERT_PREV, A_CERT_NEXT, A_CERT_EDIT, A_CERT_PROGRESS, A_CERT_REST, A_CERT_DEL, A_REP_CERT, A_REP_CERT_X,
  A_AI, A_AI_NEW, A_AI_SUMMARY, A_AI_REVIEW, A_AI_EXPLAIN, A_AI_SAVE, A_AI_MEMO, A_AI_COPY, A_AI_STOP, A_AI_KEY, A_LICENSE,
  A_BOOK_OPEN, A_BOOK_NEW, A_BOOK_SAVE, A_BOOK_SAVEAS, A_BOOK_SUM, A_SHEET_ADD, A_SHEET_DEL, A_BOOK_LINK, A_LINK_REFRESH, A_MLINK,
  A_IMG_ROTL, A_IMG_ROTR, A_IMG_FLIPH, A_IMG_FLIPV, A_IMG_CROP, A_IMG_RESIZE, A_IMG_ZOOMIN, A_IMG_ZOOMOUT, A_IMG_FIT, A_IMG_100, A_PIC_DEL, A_PDF_FIND, A_PDF_NEXT, A_PDF_COPY, A_DOC_NEW, A_DOC_BUDGET, A_DOC_B, A_DOC_I, A_DOC_U, A_DOC_NORMAL, A_DOC_H1, A_DOC_H2,
  A_DOC_AL_L, A_DOC_AL_C, A_DOC_AL_R, A_DOC_AL_J, A_DOC_BULLETS, A_DOC_NUMBERS, A_DOC_TABLE, A_DOC_FIND
};
enum Mode { M_BUDGET, M_BANK, M_SUMMARY, M_COMPARE, M_GANTT, M_CERT, M_AI };
// La pestaña de la cinta de los documentos y la de Vista.
const int RT_DOCS = 8, RT_VIEW = 9;

class Form1 : public FormDesign {
public:
  struct Doc {
    pb::Budget b;
    std::string path, name;
    bool dirty = false;
    std::vector<pb::Budget> undo, redo;
    std::vector<std::string> chap;   // el capítulo elegido: de la raíz a él
    int line = -1;                   // la línea elegida en ese capítulo
    std::set<std::string> closed;    // capítulos cerrados en el árbol
    std::set<std::string> opened;    // partidas abiertas en el árbol (cerradas al empezar)
    int cert = -1;                   // la certificación que se ve (-1: la última)
    // El chat con la IA (solo mientras la obra está abierta; no se guarda).
    std::vector<pb::ChatMsg> chat;
    std::string ai_ctx, ai_ctx_next;          // los datos de la obra que ya vio la IA, y los que van en camino
    std::shared_ptr<pb::AiJob> ai_job;        // la petición en curso
  };
  // Una fila de la vista comparativa.
  struct Node {
    std::vector<std::string> path;   // capítulos hasta el padre
    std::string parent, code;
    int idx = 0;
    pb::Kind kind = pb::K_ITEM;
  };
  std::vector<std::unique_ptr<Doc>> docs;
  // Los libros de Excel (y CSV) abiertos en pestañas, detrás de los presupuestos.
  struct BookDoc {
    int type = 0;   // 0 un libro de Excel, 1 una imagen, 2 un PDF, 3 un Word
    pb::Book b;
    std::unique_ptr<pb::Pdf> pdf;
    pb::PdfView::State pview;
    std::string pdf_query;
    std::unique_ptr<pb::Docx> docx;
    std::vector<std::pair<std::vector<pb::DBlock>, pb::DPos>> dundo, dredo;
    int last_edit = 0;
    pb::DPos dcaret, danchor;
    double dtop = 0;
    pb::Pic pic;
    std::vector<pb::Pic> pundo, predo;
    pb::ImageView::State iview;
    std::string path, name;
    int kind = 0;   // 0 xlsx, 1 xls (se guarda como xlsx), 2 csv
    char sep = ';';
    bool dirty = false;
    pb::SheetView::State view;
    std::vector<std::vector<pb::XSheet>> undo, redo;
  };
  std::vector<std::unique_ptr<BookDoc>> books;
  int cur_book = -1, untitled_book = 0;   // el libro que se ve (-1: el presupuesto «cur»)
  pb::SheetView* sheetv = nullptr;
  pb::ImageView* imgv = nullptr;
  pb::PdfView* pdfv = nullptr;
  pb::DocView* docv = nullptr;
  bool is_img() { return cur_book >= 0 && books[(size_t)cur_book]->type == 1; }
  bool is_pdf() { return cur_book >= 0 && books[(size_t)cur_book]->type == 2; }
  bool is_word() { return cur_book >= 0 && books[(size_t)cur_book]->type == 3; }
  // Lo último elegido en un libro: lo que «Asociar a la partida» suma.
  struct LinkSrc {
    bool ok = false;
    std::string file, book, sheet, range;
    double sum = 0;
    int count = 0;
  } link_src;
  int cur = -1, cmp_src = -1, bottom_tab = 0, right_tab = 0, bank_filter = 0, hit = -1, untitled = 0;
  pb::Clip clip;
  bool tree_folded = false, locked = false, asking_clip = false;
  std::string pin_hash;   // «pbkdf2$vueltas$sal$resumen» del PIN (nunca el PIN); antes «sal:resumen»
  std::string lang_pref = tx::LANG_CODE;   // el idioma elegido (el de la app al abrirse)
  int default_calc = 0;                    // el tipo de cálculo de las obras nuevas: 0 estándar, 1 APU
  int pin_fails = 0;
  pb::LockScreen* lockscr = nullptr;
  pb::LicenseSheet* licscr = nullptr;
  // La licencia: la clave guardada (presupuestos.cfg: license=), lo que dice y la clave pública que la comprueba.
  std::string license_key, lic_pk = pb::lic::PUBLIC_KEY;
  pb::lic::License license;
  pb::Edge* edgeL = nullptr;
  pb::Edge* edgeR = nullptr;
  bool live = true, dark = false, show_panel = true, text_snap = false, filling = false;
  Mode mode = M_BUDGET;
  std::string message, last_query, config_file;
  std::vector<pb::Line> clines;
  std::vector<std::string> bank_codes;
  std::vector<Node> nodesA, nodesB;
  std::set<std::string> cmp_closedA, cmp_closedB;
  std::vector<std::pair<std::vector<std::string>, int>> hits;

  pb::Header* header = nullptr;
  pb::Ribbon* ribbon = nullptr;
  pb::DocTabs* doctabs = nullptr;
  pb::Panel *pTree = nullptr, *pMain = nullptr, *pRight = nullptr, *pBottom = nullptr, *pBank = nullptr, *pSum = nullptr, *pCmpA = nullptr, *pCmpB = nullptr;
  pb::Hinted<Fl_Input>* treeSearch = nullptr;
  pb::Hinted<DmsEntry>* topSearch = nullptr;
  pb::Tree* tree = nullptr;
  pb::Grid *grid = nullptr, *meas = nullptr, *decomp = nullptr, *props = nullptr, *bank = nullptr, *cmpA = nullptr, *cmpB = nullptr;
  pb::FlatTabs *rtabs = nullptr, *btabs = nullptr;
  pb::BimView* bim = nullptr;
  pb::CostView* cost = nullptr;
  Fl_Text_Editor* text = nullptr;
  pb::PicStrip* pics = nullptr;
  std::string pics_code;   // de qué concepto son las fotos de abajo
  Fl_Text_Buffer* tbuf = nullptr;
  pb::Chips* chips = nullptr;
  pb::Summary* summary = nullptr;
  pb::Ghost* ghost = nullptr;
  // La programación.
  pb::Panel *pGantt = nullptr, *pPlan = nullptr, *pCert = nullptr, *pAi = nullptr;
  pb::ChatView* chatv = nullptr;
  std::string ai_model = pb::AI_MODEL;   // el modelo de Claude (presupuestos.cfg: ai_model=)
  std::string ai_mock;                   // pruebas y capturas: la respuesta, sin red
  std::string ai_key_cache;
  bool ai_key_read = false;
  pb::Grid* certgrid = nullptr;
  std::vector<pb::CertRow> crows;
  pb::Grid *ggrid = nullptr, *ficha = nullptr, *resgrid = nullptr;
  pb::Gantt* gantt = nullptr;
  pb::FlatTabs* ptabs = nullptr;
  pb::ResChart* reschart = nullptr;
  pb::SCurve* scurve = nullptr;
  pb::Sched sch;
  std::vector<pb::Usage> res_use;
  std::string res_sel;
  int plan_tab = 0;
  bool crit_on = true, only_crit = false;

  static Form1*& self() {
    static Form1* f = nullptr;
    return f;
  }
  Form1() {
    if (const char* t = fl_getenv("DMS_BUDGET_SELFTEST")) std::exit(pb::selftest(fl_getenv("DMS_BUDGET_TMP") ? fl_getenv("DMS_BUDGET_TMP") : (*t == '/' ? t : "/tmp")));
    if (const char* p = fl_getenv("DMS_BUDGET_PROBE")) std::exit(pb::probe(p, fl_getenv("DMS_BUDGET_TMP") ? fl_getenv("DMS_BUDGET_TMP") : "/tmp"));
    if (const char* p = fl_getenv("DMS_BUDGET_BOOKPROBE")) std::exit(pb::book_probe(p));
    if (const char* p = fl_getenv("DMS_BUDGET_IMGCONV")) std::exit(pb::img_convert(p));
    if (const char* p = fl_getenv("DMS_BUDGET_PDFPROBE")) std::exit(pb::pdf_probe(p));
    if (const char* p = fl_getenv("DMS_BUDGET_DOCPROBE")) std::exit(pb::doc_probe(p));
    if (fl_getenv("DMS_BUDGET_UITEST")) { set_fonts(); std::exit(ui_test()); }
    if (const char* d = fl_getenv("DMS_BUDGET_SHOT")) { set_fonts(); std::exit(shots(d)); }
  }
  static void set_fonts() {
#ifdef _WIN32
    Fl::set_font(FL_HELVETICA, " Segoe UI");
    Fl::set_font(FL_HELVETICA_BOLD, "BSegoe UI");
#elif defined(__APPLE__)
    Fl::set_font(FL_HELVETICA, "HelveticaNeue");
    Fl::set_font(FL_HELVETICA_BOLD, "HelveticaNeue-Medium");
#endif
  }
  Doc& D() { return *docs[(size_t)cur]; }
  pb::Budget& B() { return D().b; }
  bool has_doc() const { return cur >= 0 && cur < (int)docs.size(); }
  std::string chap() { return D().chap.empty() ? B().root : D().chap.back(); }
  std::string sel_code() { return D().line >= 0 && D().line < (int)clines.size() ? clines[(size_t)D().line].code : ""; }
  // Dentro de una partida (doble clic), los recursos van en ella.
  bool inside_item() { return !D().chap.empty() && !pb::is_group(B().kind(chap())); }
  // La cadena de capítulos del camino (sin la partida en la que se ha entrado).
  std::vector<std::string> group_path() {
    std::vector<std::string> p;
    for (auto& c : D().chap)
      if (pb::is_group(B().kind(c))) p.push_back(c);
      else break;
    return p;
  }
  bool can_enter(const std::string& code) {
    const pb::Concept* x = B().get(code);
    return x && (pb::is_group(x->kind) || !x->kids.empty());
  }
  std::string sel_item() {
    std::string c = sel_code();
    if (!c.empty() && B().kind(c) == pb::K_ITEM) return c;
    return inside_item() ? chap() : "";
  }

  // ---- ajustes (el tema y el panel), en la carpeta de las demos
  std::string config_path() {
    if (const char* c = fl_getenv("DMS_BUDGET_CONFIG")) return c;
#ifdef _WIN32
    const char* a = fl_getenv("APPDATA");
    return std::string(a ? a : ".") + "\\DMarlon Studio Demos\\presupuestos.cfg";
#elif defined(__APPLE__)
    const char* h = fl_getenv("HOME");
    return std::string(h ? h : ".") + "/Library/Application Support/DMarlon Studio Demos/presupuestos.cfg";
#else
    const char* h = fl_getenv("HOME");
    return std::string(h ? h : ".") + "/.config/DMarlon Studio Demos/presupuestos.cfg";
#endif
  }
  // El archivo de configuración: una clave por línea (clave=valor).
  //   lang=es|en, calc=standard|apu, dark=0|1, panel=0|1, tree=0|1, pin=pbkdf2$vueltas$sal$resumen
  //   ai_model= (si no es el de siempre) y license= (la clave de la licencia profesional, firmada).
  //   La clave de la IA no va aquí: va en el Llavero.
  std::string config_text() const {
    return std::string("lang=") + lang_pref + "\ncalc=" + (default_calc == 1 ? "apu" : "standard") + "\ndark=" + (dark ? "1" : "0") +
           "\npanel=" + (show_panel ? "1" : "0") + "\ntree=" + (tree_folded ? "0" : "1") + "\n" + (pin_hash.empty() ? "" : "pin=" + pin_hash + "\n") +
           (ai_model == pb::AI_MODEL ? "" : "ai_model=" + ai_model + "\n") + (license_key.empty() ? "" : "license=" + license_key + "\n");
  }
  void parse_config(const std::string& s) {
    std::map<std::string, std::string> kv;
    for (auto& line : pb::split(s, '\n')) {
      size_t eq = line.find('=');
      if (eq != std::string::npos) kv[pb::trim(line.substr(0, eq))] = pb::trim(line.substr(eq + 1));
    }
    dark = kv["dark"] == "1";
    show_panel = kv["panel"] != "0";
    tree_folded = kv["tree"] == "0";
    default_calc = kv["calc"] == "apu" ? 1 : 0;
    pin_hash = kv["pin"];
    if (!kv["ai_model"].empty()) ai_model = kv["ai_model"];
    license_key = kv["license"];
    // El idioma lo decide al abrir el menú Idioma / Language (el archivo «lang» de las demos):
    // aquí queda el de la app abierta.
    lang_pref = tx::LANG_CODE;
  }
  void load_config() {
    // En las pruebas (sin ventana) no se lee la configuración del usuario.
    if (!live && !fl_getenv("DMS_BUDGET_CONFIG")) return;
    std::string s;
    if (pb::read_file(config_path(), s)) parse_config(s);
  }
  std::string config_dir() {
    std::string p = config_path();
    return p.substr(0, p.find_last_of("/\\"));
  }
  void save_config() {
    if (!live && !fl_getenv("DMS_BUDGET_CONFIG")) return;
    fl_make_path(config_dir().c_str());
    pb::write_file(config_path(), config_text());
  }
  // Las preferencias: idioma, tipo de cálculo de las obras nuevas y modo oscuro.
  void apply_prefs(int lang, int calc, bool dk) {
    std::string want = lang == 1 ? "en" : "es";
    bool relang = want != lang_pref;
    lang_pref = want;
    default_calc = calc == 1 ? 1 : 0;
    if (dk != dark) { dark = dk; apply_theme(); refresh(true); }
    save_config();
    // El idioma se cambia como con el menú Idioma / Language: en el archivo «lang» de las demos.
    if (relang && (live || fl_getenv("DMS_BUDGET_CONFIG"))) {
      fl_make_path(config_dir().c_str());
      pb::write_file(config_dir() + "/lang", want);
    }
    message = relang ? tx::MSG_LANG_NEXT : tx::MSG_PREFS;
    status();
  }
  void prefs() {
    std::vector<Field> f = {{tx::PF_LANG, "Español|English", 2, lang_pref == "en" ? 1 : 0},
                            {tx::PF_CALC, std::string(tx::CALC_STD) + "|" + tx::CALC_APU, 2, default_calc},
                            {tx::PF_DARK, dark ? "1" : "0", 1}};
    if (form(tx::PF_TITLE, f)) apply_prefs(f[0].sel, f[1].sel, f[2].value == "1");
  }

  // ---- montar la ventana
  pb::Panel* panel(const char* title) {
    auto* p = new pb::Panel(0, 0, 100, 100);
    p->title = title;
    p->resizable(nullptr);
    return p;
  }
  void setup() {
    self() = this;
    BoardHint->hide();
    load_config();
    TopBar->box(FL_FLAT_BOX);
    TopBar->begin();
    header = new pb::Header(TopBar->x(), TopBar->y(), TopBar->w(), TopBar->h());
    TopBar->end();
    // El dibujo de la barra va detrás del buscador.
    TopBar->insert(*header, 0);
    TopBar->resizable(nullptr);
    {
      // El buscador del diseño, con su pista gris: el mismo sitio, la misma llamada.
      auto* hs = new pb::Hinted<DmsEntry>(Search->x(), Search->y(), Search->w(), Search->h());
      hs->callback(Search->callback(), Search->user_data());
      hs->textsize(Search->textsize());
      TopBar->insert(*hs, TopBar->find(Search));
      TopBar->remove(Search);
      delete Search;
      Search = hs;
      hs->hint = tx::SEARCH_PLACEHOLDER;
      topSearch = hs;
    }
    Search->box(FL_FLAT_BOX);
    Search->tooltip(tx::SEARCH_HINT);
    Search->when(FL_WHEN_ENTER_KEY_ALWAYS);
    header->user = "PB";
    header->lock_tip = tx::TIP_LOCK;
    header->on_lock = [] { if (self()) self()->act(A_LOCK); };

    RibbonHost->box(FL_NO_BOX);
    RibbonHost->begin();
    ribbon = new pb::Ribbon(RibbonHost->x(), RibbonHost->y(), RibbonHost->w(), RibbonHost->h());
    RibbonHost->end();
    RibbonHost->resizable(nullptr);
    build_ribbon();
    ribbon->on_action = [](int a) { if (self()) self()->act(a); };
    ribbon->on_tab = [](int t) {
      if (!self() || !self()->has_doc()) return;
      // Documentos: el último libro abierto; las pestañas del presupuesto vuelven a él.
      if (t == RT_DOCS) {
        if (self()->cur_book < 0 && !self()->books.empty()) self()->show_book((int)self()->books.size() - 1);
        return;
      }
      if (self()->cur_book >= 0) {
        if (t == 0 || t == RT_VIEW) return;
        self()->leave_to_budget();
      }
      if (t == 4 && self()->mode != M_GANTT) self()->set_mode(M_GANTT);   // Programación
      else if (t == 6 && self()->mode != M_CERT) self()->set_mode(M_CERT);   // Certificación
      else if (t == 7 && self()->mode != M_AI) self()->set_mode(M_AI);       // IA
      else if ((t == 1 || t == 2) && (self()->mode == M_GANTT || self()->mode == M_CERT || self()->mode == M_AI)) self()->set_mode(M_BUDGET);
    };
    ribbon->enabled = [](int a) { return self() ? self()->can(a) : false; };
    ribbon->checked = [](int a) { return self() ? self()->checked(a) : false; };

    WorkHost->box(FL_FLAT_BOX);
    WorkHost->begin();
    doctabs = new pb::DocTabs(0, 0, 100, 34);
    doctabs->on_pick = [](int i) { if (self()) self()->pick_tab(i); };
    doctabs->on_close = [](int i) {
      if (!self()) return;
      int nd = (int)self()->docs.size();
      if (i < nd) self()->close_doc(i);
      else self()->close_book(i - nd);
    };
    doctabs->on_new = [] { if (self()) self()->act(A_NEW); };

    pTree = panel(tx::P_TREE);
    pTree->icons = {pb::I_FOLD_L, pb::I_COLLAPSE, pb::I_EXPAND};
    pTree->on_icon = [](int ic) {
      if (!self()) return;
      if (ic == pb::I_FOLD_L) self()->fold_tree(true);
      else self()->act(ic == pb::I_EXPAND ? A_EXPAND : A_COLLAPSE);
    };
    pTree->begin();
    treeSearch = new pb::Hinted<Fl_Input>(0, 0, 10, 10);
    treeSearch->hint = tx::TREE_HINT;
    treeSearch->box(FL_FLAT_BOX);
    treeSearch->textsize(13);
    treeSearch->when(FL_WHEN_CHANGED);
    treeSearch->callback([](Fl_Widget*, void*) { if (self()) self()->fill_tree(); });
    tree = new pb::Tree(0, 0, 10, 10);
    tree->showroot(0);
    tree->item_labelsize(13);
    tree->linespacing(0);
    tree->usericonmarginleft(0);
    tree->connectorstyle(FL_TREE_CONNECTOR_NONE);
    tree->selectmode(FL_TREE_SELECT_SINGLE);
    tree->item_reselect_mode(FL_TREE_SELECTABLE_ALWAYS);
    tree->box(FL_FLAT_BOX);
    tree->callback([](Fl_Widget*, void*) { if (self()) self()->tree_event(); });
    tree->on_drop = [](const std::string& p) { if (self()) self()->open_path(p); };
    pTree->end();

    pMain = panel(tx::P_MAIN);
    pMain->begin();
    grid = new pb::Grid(0, 0, 10, 10);
    grid->checks = true;
    grid->on_select = [](int r) { if (self()) self()->pick_line(r); };
    grid->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_main(r, c, v); };
    grid->on_delete = [] { if (self()) self()->act(A_DELETE); };
    grid->on_activate = [](int r) { if (self()) self()->open_line(r); };
    grid->on_enter = [](int r) { return self() && self()->enter_line(r); };
    pMain->on_icon = [](int ic) { if (self() && ic == pb::I_BACK) self()->go_up(); };
    WorkHost->begin();
    edgeL = new pb::Edge(0, 0, 10, 10);
    edgeL->text = tx::P_TREE;
    edgeL->on_click = [] { if (self()) self()->fold_tree(false); };
    edgeR = new pb::Edge(0, 0, 10, 10);
    edgeR->right = true;
    edgeR->text = tx::P_BIM;
    edgeR->on_click = [] { if (self()) self()->act(A_PANEL); };
    WorkHost->end();
    grid->on_link = [](int r, int) { if (self()) { self()->pick_line(r); self()->right_tab = 0; self()->show_panel = true; self()->refresh(); } };
    grid->on_check = [](int) { if (self()) self()->ribbon->redraw(); };
    pMain->end();

    pRight = panel(tx::P_BIM);
    pRight->icons = {pb::I_FOLD_R};
    pRight->on_icon = [](int) { if (self()) self()->act(A_PANEL); };
    pRight->begin();
    rtabs = new pb::FlatTabs(0, 0, 10, 10);
    rtabs->labels = {tx::T_MODEL, tx::T_COSTS};
    rtabs->on_pick = [](int i) { if (self()) { self()->right_tab = i; self()->lay(); } };
    bim = new pb::BimView(0, 0, 10, 10);
    cost = new pb::CostView(0, 0, 10, 10);
    pRight->end();

    pBottom = panel(tx::P_BOTTOM);
    pBottom->begin();
    btabs = new pb::FlatTabs(0, 0, 10, 10);
    btabs->labels = {tx::T_MEAS, tx::T_DECOMP, tx::T_PROPS, tx::T_TEXT, tx::T_PICS};
    btabs->on_pick = [](int i) { if (self()) { self()->bottom_tab = i; self()->lay(); self()->ribbon->redraw(); } };
    meas = new pb::Grid(0, 0, 10, 10);
    meas->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_meas(r, c, v); };
    meas->on_delete = [] { if (self()) self()->act(A_MDEL); };
    decomp = new pb::Grid(0, 0, 10, 10);
    decomp->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_decomp(r, c, v); };
    decomp->on_delete = [] { if (self()) self()->delete_decomp(); };
    props = new pb::Grid(0, 0, 10, 10);
    props->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_props(r, c, v); };
    tbuf = new Fl_Text_Buffer();
    text = new Fl_Text_Editor(0, 0, 10, 10);
    text->buffer(tbuf);
    text->wrap_mode(Fl_Text_Display::WRAP_AT_BOUNDS, 0);
    text->textsize(14);
    text->box(FL_FLAT_BOX);
    tbuf->add_modify_callback([](int, int, int, int, const char*, void*) { if (self()) self()->text_changed(); }, nullptr);
    pics = new pb::PicStrip(0, 0, 10, 10);
    pics->empty_text = tx::PICS_EMPTY;
    pics->on_open = [](int i) { if (self() && i < (int)self()->pics->files.size()) self()->open_book(self()->pics->files[(size_t)i]); };
    pics->on_delete = [](int i) { if (self()) self()->del_pic(i); };
    pBottom->end();

    pBank = panel(tx::P_BANK);
    pBank->begin();
    chips = new pb::Chips(0, 0, 10, 10);
    chips->labels = {tx::F_ALL, tx::F_MATERIAL, tx::F_LABOR, tx::F_EQUIP, tx::F_SUB, tx::F_OTHER};
    chips->kinds = {pb::K_MATERIAL, pb::K_LABOR, pb::K_EQUIP, pb::K_SUB, pb::K_OTHER};
    chips->on_pick = [](int i) { if (self()) { self()->bank_filter = i; self()->fill_bank(); } };
    bank = new pb::Grid(0, 0, 10, 10);
    bank->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_bank(r, c, v); };
    bank->on_delete = [] { if (self()) self()->delete_resource(); };
    pBank->end();

    pSum = panel(tx::P_SUMMARY);
    pSum->begin();
    summary = new pb::Summary(0, 0, 10, 10);
    pSum->end();

    pCmpA = panel("");
    pCmpA->begin();
    cmpA = new pb::Grid(0, 0, 10, 10);
    cmpA->checks = true;
    cmpA->dragsrc = true;
    cmpA->on_expand = [](int r) { if (self()) self()->cmp_toggle(true, r); };
    cmpA->on_drag = [](int ph, int x, int y) { if (self()) self()->cmp_drag(ph, x, y); };
    cmpA->on_check = [](int) { if (self()) self()->ribbon->redraw(); };
    pCmpA->end();
    pCmpB = panel("");
    pCmpB->icons = {pb::I_COMPARE};
    pCmpB->on_icon = [](int) { if (self()) self()->act(A_SWAP); };
    pCmpB->begin();
    cmpB = new pb::Grid(0, 0, 10, 10);
    cmpB->on_expand = [](int r) { if (self()) self()->cmp_toggle(false, r); };
    pCmpB->end();

    pGantt = panel(tx::P_GANTT);
    pGantt->begin();
    ggrid = new pb::Grid(0, 0, 10, 10);
    ggrid->on_select = [](int r) { if (self()) self()->pick_gantt(r); };
    ggrid->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_gantt(r, c, v); };
    ggrid->on_scroll = [] { if (self() && self()->gantt) self()->gantt->redraw(); };
    gantt = new pb::Gantt(0, 0, 10, 10);
    gantt->grid = ggrid;
    gantt->on_select = [](int r) { if (self()) self()->pick_gantt(r); };
    gantt->on_drag = [](int r, int mv, int rs) { if (self()) self()->gantt_drag(r, mv, rs); };
    pGantt->end();
    pPlan = panel(tx::P_PLAN);
    pPlan->begin();
    ptabs = new pb::FlatTabs(0, 0, 10, 10);
    ptabs->labels = {tx::T_TASK, tx::T_RES, tx::T_SCURVE};
    ptabs->on_pick = [](int i) { if (self()) { self()->plan_tab = i; self()->fill_plan(); self()->lay(); } };
    ficha = new pb::Grid(0, 0, 10, 10);
    ficha->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_ficha(r, c, v); };
    ficha->on_activate = [](int r) { if (self() && r == FI_CONS_R) self()->pick_cons(); };
    resgrid = new pb::Grid(0, 0, 10, 10);
    resgrid->on_select = [](int r) {
      if (!self() || r < 0 || r >= (int)self()->res_use.size()) return;
      self()->res_sel = self()->res_use[(size_t)r].code;
      self()->fill_res();
    };
    resgrid->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_res(r, c, v); };
    reschart = new pb::ResChart(0, 0, 10, 10);
    scurve = new pb::SCurve(0, 0, 10, 10);
    pPlan->end();
    pCert = panel(tx::P_CERT);
    pCert->begin();
    certgrid = new pb::Grid(0, 0, 10, 10);
    certgrid->on_edit = [](int r, int c, const std::string& v) { if (self()) self()->edit_cert(r, c, v); };
    pCert->end();
    sheetv = new pb::SheetView(0, 0, 10, 10);
    sheetv->hide();
    sheetv->before_edit = [] { if (self()) self()->book_before(); };
    sheetv->on_change = [] { if (self()) self()->book_changed(); };
    sheetv->on_select = [] { if (self()) self()->book_selected(); };
    sheetv->on_add_sheet = [] { if (self()) self()->act(A_SHEET_ADD); };
    sheetv->on_rename = [](int i) { if (self()) self()->rename_sheet(i); };
    imgv = new pb::ImageView(0, 0, 10, 10);
    imgv->hide();
    imgv->on_change = [] { if (self()) { self()->status(); self()->ribbon->redraw(); } };
    pdfv = new pb::PdfView(0, 0, 10, 10);
    pdfv->hide();
    pdfv->on_change = [] { if (self()) self()->status(); };
    docv = new pb::DocView(0, 0, 10, 10);
    docv->hide();
    docv->before_edit = [](int kind) { if (self()) self()->word_before(kind); };
    docv->on_change = [] { if (self()) self()->word_changed(); };
    docv->on_move = [] { if (self()) { if (self()->is_word()) self()->K().last_edit = 0; self()->status(); self()->ribbon->redraw(); } };
    pAi = panel(tx::P_AI);
    pAi->begin();
    chatv = new pb::ChatView(0, 0, 10, 10);
    chatv->empty_title = tx::AI_EMPTY_TITLE;
    chatv->empty_text = tx::AI_EMPTY_TEXT;
    chatv->no_key = tx::AI_NO_KEY;
    chatv->thinking = tx::AI_THINKING;
    chatv->stopped = tx::AI_STOPPED;
    chatv->cut = tx::AI_CUT;
    chatv->you = tx::AI_YOU;
    chatv->ai = tx::AI_NAME;
    chatv->input->hint = tx::AI_HINT;
    chatv->chips = {{tx::CHIP_SUMMARY, A_AI_SUMMARY}, {tx::CHIP_REVIEW, A_AI_REVIEW}, {tx::CHIP_SAVE, A_AI_SAVE}, {tx::CHIP_MEMO, A_AI_MEMO}};
    chatv->on_send = [](const std::string& q) { if (self()) self()->ai_ask(q); };
    chatv->on_chip = [](int a) { if (self() && self()->can(a)) self()->act(a); };
    chatv->on_stop = [] { if (self()) self()->ai_stop(); };
    pAi->end();
    WorkHost->end();
    pb::ai_sink() = [](const pb::AiEvent& e) { if (self()) self()->ai_event(e); };
    if (live) Fl::lock();   // la IA contesta desde otro hilo (Fl::awake)
    WorkHost->resizable(nullptr);

    ghost = new pb::Ghost();
    add(ghost);
    ghost->hide();
    // La pantalla de bloqueo, encima de todo (la última hija de la ventana).
    lockscr = new pb::LockScreen(0, 0, w(), h());
    add(lockscr);
    lockscr->title = tx::LOCK_TITLE;
    lockscr->button = tx::LOCK_BUTTON;
    lockscr->on_try = [](const std::string& v) { if (self()) self()->unlock(v); };
    lockscr->hide();
    // La licencia, debajo del bloqueo.
    licscr = new pb::LicenseSheet(0, 0, w(), h());
    insert(*licscr, find(lockscr));
    licscr->on_activate = [](const std::string& k) { if (self()) self()->activate_license(k); };
    licscr->on_remove = [] { if (self()) self()->remove_license(); };
    licscr->on_buy = [] { if (self()) self()->buy_license(); };
    licscr->on_close = [] { if (self()) self()->hide_license(); };
    licscr->hide();
    apply_license();
    size_range(1100, 700);
    apply_theme();
  }
  void build_ribbon() {
    using pb::RButton;
    const Fl_Color blue = 0x2563eb00, green = 0x16a34a00, orange = 0xea580c00, gold = 0xca8a0400, violet = 0x7c3aed00, red = 0xdc262600, teal = 0x0f766e00, gray = 0x64748b00;
    ribbon->tabs = {
        {tx::R_HOME,
         {{{pb::I_NEW, A_NEW, tx::B_NEW, blue}, {pb::I_OPEN, A_OPEN, tx::B_OPEN, gold}, {pb::I_SAVE, A_SAVE, tx::B_SAVE, blue}, {pb::I_SAVEAS, A_SAVEAS, tx::B_SAVEAS, blue}},
          {{pb::I_IMPORT, A_IMPORT, tx::B_IMPORT, teal}, {pb::I_EXPORT, A_EXPORT_BC3, tx::B_EXPORT, teal}, {pb::I_XLSX, A_EXPORT_XLSX, tx::B_XLSX, green}},
          {{pb::I_UNDO, A_UNDO, tx::B_UNDO, gray}, {pb::I_REDO, A_REDO, tx::B_REDO, gray}},
          {{pb::I_SAMPLE, A_SAMPLE, tx::B_SAMPLE, orange}}}},
        {tx::R_BUDGET,
         {{{pb::I_CHAPTER, A_CHAPTER, tx::B_CHAPTER, gold}, {pb::I_SUBCHAPTER, A_SUBCHAPTER, tx::B_SUBCHAPTER, gold}, {pb::I_ITEM, A_ITEM, tx::B_ITEM, blue}},
          {{pb::I_DUP, A_DUP, tx::B_DUP, blue}, {pb::I_COPY, A_COPY, tx::B_COPY, blue}, {pb::I_PASTE, A_PASTE, tx::B_PASTE, blue}, {pb::I_DELETE, A_DELETE, tx::B_DELETE, red}},
          {{pb::I_UP, A_UP, tx::B_UP, gray}, {pb::I_DOWN, A_DOWN, tx::B_DOWN, gray}},
          {{pb::I_COMPARE, A_COMPARE, tx::B_COMPARE, violet}, {pb::I_RECALC, A_RECALC, tx::B_RECALC, teal}, {pb::I_MARGIN, A_MARGIN, tx::B_MARGIN, green}},
          {{pb::I_APU, A_CALC, tx::B_CALC, orange}, {pb::I_APU, A_REP_APU, tx::B_REP_APU, red}},
          {{pb::I_XLSX, A_EXPORT_XLSX, tx::B_XLSX, green}, {pb::I_EXPORT, A_EXPORT_BC3, tx::B_EXPORT, teal}}}},
        {tx::R_MEAS,
         {{{pb::I_MLINE, A_MLINE, tx::B_MLINE, green}, {pb::I_MSUB, A_MSUB, tx::B_MSUB, blue}, {pb::I_MDEL, A_MDEL, tx::B_MDEL, red}},
          {{pb::I_XLSX, A_MLINK, tx::B_MLINK, green}, {pb::I_RECALC, A_LINK_REFRESH, tx::B_LINK_REFRESH, teal}},
          {{pb::I_UP, A_UP, tx::B_UP, gray}, {pb::I_DOWN, A_DOWN, tx::B_DOWN, gray}}}},
        {tx::R_RES,
         {{{pb::I_MATERIAL, A_MATERIAL, tx::B_MATERIAL, green}, {pb::I_LABOR, A_LABOR, tx::B_LABOR, orange}, {pb::I_EQUIP, A_EQUIP, tx::B_EQUIP, gold},
           {pb::I_SUB, A_SUB, tx::B_SUB, violet}, {pb::I_PCT, A_PCT, tx::B_PCT, gray}, {pb::I_TOOL, A_TOOLS, tx::B_TOOLS, orange}},
          {{pb::I_BANK, A_FROM_BANK, tx::B_FROM_BANK, blue}},
          {{pb::I_BANK, A_BANK, tx::B_BANK, teal}, {pb::I_ADJUST, A_ADJUST, tx::B_ADJUST, orange}}}},
        {tx::R_PLAN,
         {{{pb::I_GANTT, A_GANTT, tx::B_GANTT, blue}, {pb::I_RECALC, A_SCHEDULE, tx::B_SCHEDULE, teal}, {pb::I_LINK, A_CHAIN, tx::B_CHAIN, gray},
           {pb::I_CALENDAR, A_CALENDAR, tx::B_CALENDAR, orange}},
          {{pb::I_CRIT, A_CRIT, tx::B_CRIT, red}, {pb::I_FILTER, A_ONLYCRIT, tx::B_ONLYCRIT, red}, {pb::I_PLUS, A_ZOOM_IN, tx::B_ZOOM_IN, gray},
           {pb::I_MINUS, A_ZOOM_OUT, tx::B_ZOOM_OUT, gray}},
          {{pb::I_BASELINE, A_BASELINE, tx::B_BASELINE, gray}, {pb::I_CLOSE, A_CLEARBASE, tx::B_CLEARBASE, red}},
          {{pb::I_STATUS, A_STATUS, tx::B_STATUS, blue}, {pb::I_PROGRESS, A_UPDATE, tx::B_UPDATE, green}},
          {{pb::I_LEVEL, A_LEVEL, tx::B_LEVEL, violet}, {pb::I_UNDO, A_UNLEVEL, tx::B_UNLEVEL, gray}},
          {{pb::I_EXPORT, A_XML_EXPORT, tx::B_XML_EXPORT, teal}, {pb::I_IMPORT, A_XML_IMPORT, tx::B_XML_IMPORT, teal}}}},
        {tx::R_REPORTS,
         {{{pb::I_SUMMARY, A_SUMMARY, tx::B_SUMMARY, blue}, {pb::I_COMPARE, A_COMPARE, tx::B_COMPARE, violet}},
          {{pb::I_APU, A_REP_APU, tx::B_REP_APU, red}, {pb::I_XLSX, A_REP_APU_X, tx::B_REP_APU_X, green}},
          {{pb::I_PRINT, A_REP_BUD, tx::B_REP_BUD, red}, {pb::I_XLSX, A_REP_BUD_X, tx::B_REP_BUD_X, green}, {pb::I_WORD, A_DOC_BUDGET, tx::B_DOC_BUDGET, blue}},
          {{pb::I_XLSX, A_EXPORT_XLSX, tx::B_XLSX, green}, {pb::I_XLSX, A_EXPORT_P2000, tx::B_P2000, green}, {pb::I_EXPORT, A_EXPORT_BC3, tx::B_EXPORT, teal}}}},
        {tx::R_CERT,
         {{{pb::I_CERT, A_CERT, tx::B_CERT, green}, {pb::I_PLUS, A_CERT_NEW, tx::B_CERT_NEW, blue}, {pb::I_CALENDAR, A_CERT_EDIT, tx::B_CERT_EDIT, orange}},
          {{pb::I_UP, A_CERT_PREV, tx::B_CERT_PREV, gray}, {pb::I_DOWN, A_CERT_NEXT, tx::B_CERT_NEXT, gray}},
          {{pb::I_PROGRESS, A_CERT_PROGRESS, tx::B_CERT_PROGRESS, teal}, {pb::I_ITEM, A_CERT_REST, tx::B_CERT_REST, violet}, {pb::I_DELETE, A_CERT_DEL, tx::B_CERT_DEL, red}},
          {{pb::I_PRINT, A_REP_CERT, tx::B_REP_CERT, red}, {pb::I_XLSX, A_REP_CERT_X, tx::B_REP_CERT_X, green}}}},
        {tx::R_AI,
         {{{pb::I_CHAT, A_AI, tx::B_AI_CHAT, violet}, {pb::I_PLUS, A_AI_NEW, tx::B_AI_NEW, blue}},
          {{pb::I_SUMMARY, A_AI_SUMMARY, tx::B_AI_SUMMARY, blue}, {pb::I_SEARCH, A_AI_REVIEW, tx::B_AI_REVIEW, teal}, {pb::I_ITEM, A_AI_EXPLAIN, tx::B_AI_EXPLAIN, gold},
           {pb::I_IDEA, A_AI_SAVE, tx::B_AI_SAVE, green}, {pb::I_WRITE, A_AI_MEMO, tx::B_AI_MEMO, violet}},
          {{pb::I_COPY, A_AI_COPY, tx::B_AI_COPY, blue}, {pb::I_CLOSE, A_AI_STOP, tx::B_AI_STOP, red}},
          {{pb::I_KEY, A_AI_KEY, tx::B_AI_KEY, gray}}}},
        {tx::R_DOCS,
         {{{pb::I_OPEN, A_BOOK_OPEN, tx::B_BOOK_OPEN, gold}, {pb::I_XLSX, A_BOOK_NEW, tx::B_BOOK_NEW, green}, {pb::I_SAVE, A_BOOK_SAVE, tx::B_BOOK_SAVE, blue},
           {pb::I_SAVEAS, A_BOOK_SAVEAS, tx::B_BOOK_SAVEAS, blue}},
          {{pb::I_SUMMARY, A_BOOK_SUM, tx::B_BOOK_SUM, green}, {pb::I_PLUS, A_SHEET_ADD, tx::B_SHEET_ADD, blue}, {pb::I_DELETE, A_SHEET_DEL, tx::B_SHEET_DEL, red}},
          {{pb::I_LINK, A_BOOK_LINK, tx::B_BOOK_LINK, violet}, {pb::I_RECALC, A_LINK_REFRESH, tx::B_LINK_REFRESH, teal}}}},
        {tx::R_VIEW,
         {{{pb::I_BUDGET, A_VIEW_BUDGET, tx::B_VIEW_BUDGET, blue}, {pb::I_BANK, A_BANK, tx::B_BANK, teal}, {pb::I_SUMMARY, A_SUMMARY, tx::B_SUMMARY, blue},
           {pb::I_GANTT, A_GANTT, tx::B_GANTT, blue},
           {pb::I_COMPARE, A_COMPARE, tx::B_COMPARE, violet}},
          {{pb::I_EXPAND, A_EXPAND, tx::B_EXPAND, gray}, {pb::I_COLLAPSE, A_COLLAPSE, tx::B_COLLAPSE, gray}},
          {{pb::I_PANEL, A_PANEL, tx::B_PANEL, blue}, {pb::I_THEME, A_THEME, tx::B_THEME, violet}, {pb::I_SETTINGS, A_SETTINGS, tx::B_SETTINGS, gray}},
          {{pb::I_LOCK, A_LOCK, tx::B_LOCK, gray}, {pb::I_KEY, A_PIN, tx::B_PIN, gray}, {pb::I_PREFS, A_PREFS, tx::B_PREFS, teal}}}},
    };
  }

  // ---- el tema claro u oscuro
  void apply_theme() {
    pb::set_theme(dark);
    const pb::Theme& t = pb::T();
    uchar r, g, b;
    Fl::get_color(t.win, r, g, b);
    Fl::background(r, g, b);
    Fl::get_color(t.input, r, g, b);
    Fl::background2(r, g, b);
    Fl::get_color(t.ink, r, g, b);
    Fl::foreground(r, g, b);
    Fl::set_color(FL_SELECTION_COLOR, t.accent);
    color(t.win);
    Menu1->box(FL_FLAT_BOX);
    Menu1->color(t.card);
    Menu1->textcolor(t.ink);
    Menu1->selection_color(t.accent);
    Menu1->textsize(13);
    TopBar->color(t.head);
    Search->color(t.dark ? 0x21283200 : 0x2b354500);
    Search->textcolor(0xf1f5f900);
    Search->cursor_color(0xf1f5f900);
    topSearch->hint_color = 0x94a3b800;
    WorkHost->color(t.win);
    RibbonHost->color(t.card);
    treeSearch->color(t.input);
    treeSearch->textcolor(t.ink);
    treeSearch->cursor_color(t.ink);
    treeSearch->box(FL_FLAT_BOX);
    treeSearch->edge = t.border;
    treeSearch->hint_color = t.muted;
    tree->color(t.card);
    tree->selection_color(t.sel);
    tree->item_labelfgcolor(t.ink);
    tree->item_labelbgcolor(t.card);
    for (pb::Grid* gr : {grid, meas, decomp, props, bank, cmpA, cmpB, ggrid, ficha, resgrid, certgrid}) gr->theme();
    gantt->sync();
    text->color(t.card);
    text->textcolor(t.ink);
    text->cursor_color(t.ink);
    text->selection_color(pb::mix(t.card, t.accent, 0.35f));
    Status->color(t.card);
    Status->labelcolor(t.muted);
    Status->box(FL_FLAT_BOX);
    Status->labelsize(12);
    redraw();
  }

  // ---- la disposición: paneles como en una suite de oficina
  void resize(int X, int Y, int W, int H) override {
    FormDesign::resize(X, Y, W, H);
    if (header) lay();
  }
  void place(Fl_Widget* w, int x, int y, int ww, int hh) {
    w->resize(x, y, std::max(1, ww), std::max(1, hh));
  }
  void lay() {
    int W = w(), H = h(), top = Menu1->h();
    place(Menu1, 0, 0, W, top);
    place(TopBar, 0, top, W, 46);
    place(header, 0, top, W, 46);
    int sw = std::min(520, W / 3);
    place(Search, (W - sw) / 2, top + 9, sw, 28);
    place(RibbonHost, 0, top + 46, W, 108);
    place(ribbon, 0, top + 46, W, 108);
    int wy = top + 154, sh = 26;
    place(Status, 0, H - sh, W, sh);
    place(WorkHost, 0, wy, W, H - sh - wy);
    place(doctabs, 0, wy, W, 36);
    int y0 = wy + 44, ch = H - sh - y0 - 8, x0 = 10, tw = tree_folded ? 30 : 290;
    edgeL->hide();
    edgeR->hide();
    for (Fl_Widget* p : {(Fl_Widget*)pTree, (Fl_Widget*)pMain, (Fl_Widget*)pRight, (Fl_Widget*)pBottom, (Fl_Widget*)pBank, (Fl_Widget*)pSum, (Fl_Widget*)pCmpA, (Fl_Widget*)pCmpB,
                          (Fl_Widget*)pGantt, (Fl_Widget*)pPlan, (Fl_Widget*)pCert, (Fl_Widget*)pAi}) p->hide();
    if (lockscr && locked) lockscr->resize(0, 0, W, H);
    if (licscr && licscr->visible()) licscr->resize(0, 0, W, H);
    if (cur_book >= 0) {   // un libro o una imagen: ocupa todo
      Fl_Widget* on = is_img() ? (Fl_Widget*)imgv : is_pdf() ? (Fl_Widget*)pdfv : is_word() ? (Fl_Widget*)docv : (Fl_Widget*)sheetv;
      for (Fl_Widget* v : {(Fl_Widget*)sheetv, (Fl_Widget*)imgv, (Fl_Widget*)pdfv, (Fl_Widget*)docv})
        if (v != on) v->hide();
      on->show();
      place(on, x0, y0, W - 20, ch);
      redraw();
      return;
    }
    sheetv->hide();
    imgv->hide();
    pdfv->hide();
    docv->hide();
    if (mode != M_COMPARE && tree_folded) {
      edgeL->show();
      place(edgeL, x0, y0, tw, ch);
    } else if (mode != M_COMPARE) {
      pTree->show();
      place(pTree, x0, y0, tw, ch);
      place(treeSearch, x0 + 12, y0 + 44, tw - 24, 30);
      place(tree, x0 + 3, y0 + 82, tw - 6, ch - 86);
    }
    int x1 = x0 + tw + 8, rest = W - 10 - x1;
    if (mode == M_BUDGET) {
      int bh = std::max(210, std::min(310, ch * 38 / 100)), th = ch - bh - 8;
      int rw = show_panel ? std::min(380, std::max(280, rest * 26 / 100)) : 30;
      int mw = rest - rw - 8;
      pMain->show();
      place(pMain, x1, y0, mw, th);
      place(grid, x1 + 1, y0 + 40, mw - 2, th - 46);
      if (!show_panel) {
        edgeR->show();
        place(edgeR, x1 + mw + 8, y0, rw, th);
      } else {
        pRight->show();
        int rx = x1 + mw + 8;
        place(pRight, rx, y0, rw, th);
        place(rtabs, rx + 1, y0 + 40, rw - 2, 32);
        place(bim, rx + 1, y0 + 72, rw - 2, th - 78);
        place(cost, rx + 1, y0 + 72, rw - 2, th - 78);
        if (right_tab == 0) { bim->show(); cost->hide(); } else { bim->hide(); cost->show(); }
        rtabs->cur = right_tab;
      }
      pBottom->show();
      int by = y0 + th + 8;
      place(pBottom, x1, by, rest, bh);
      place(btabs, x1 + 1, by + 40, rest - 2, 34);
      for (Fl_Widget* g : {(Fl_Widget*)meas, (Fl_Widget*)decomp, (Fl_Widget*)props, (Fl_Widget*)text, (Fl_Widget*)pics}) {
        place(g, x1 + 1, by + 76, rest - 2, bh - 82);
        g->hide();
      }
      if (text) place(text, x1 + 14, by + 84, rest - 28, bh - 96);
      Fl_Widget* show[5] = {meas, decomp, props, text, pics};
      show[std::max(0, std::min(4, bottom_tab))]->show();
      btabs->cur = bottom_tab;
    } else if (mode == M_BANK) {
      pBank->show();
      place(pBank, x1, y0, rest, ch);
      place(chips, x1 + 1, y0 + 40, rest - 2, 42);
      place(bank, x1 + 1, y0 + 84, rest - 2, ch - 90);
    } else if (mode == M_GANTT) {
      int bh = std::max(230, std::min(330, ch * 40 / 100)), th = ch - bh - 8;
      pGantt->show();
      place(pGantt, x1, y0, rest, th);
      int gw = std::max(460, std::min(820, rest * 56 / 100));
      place(ggrid, x1 + 1, y0 + 40, gw, th - 46);
      place(gantt, x1 + 2 + gw, y0 + 40, rest - gw - 3, th - 46);
      if (!gantt->fitted && has_doc()) { gantt->fit(); }
      gantt->sync();
      pPlan->show();
      int by = y0 + th + 8;
      place(pPlan, x1, by, rest, bh);
      place(ptabs, x1 + 1, by + 40, rest - 2, 34);
      for (Fl_Widget* g : {(Fl_Widget*)ficha, (Fl_Widget*)resgrid, (Fl_Widget*)reschart, (Fl_Widget*)scurve}) g->hide();
      int iy = by + 76, ih = bh - 82;
      if (plan_tab == 0) { ficha->show(); place(ficha, x1 + 1, iy, rest - 2, ih); }
      else if (plan_tab == 1) {
        int lw = std::max(380, rest * 44 / 100);
        resgrid->show();
        reschart->show();
        place(resgrid, x1 + 1, iy, lw, ih);
        place(reschart, x1 + 2 + lw, iy, rest - lw - 3, ih);
      } else { scurve->show(); place(scurve, x1 + 1, iy, rest - 2, ih); }
      ptabs->cur = plan_tab;
    } else if (mode == M_AI) {
      pAi->show();
      place(pAi, x1, y0, rest, ch);
      place(chatv, x1 + 1, y0 + 40, rest - 2, ch - 46);
    } else if (mode == M_CERT) {
      pCert->show();
      place(pCert, x1, y0, rest, ch);
      place(certgrid, x1 + 1, y0 + 40, rest - 2, ch - 46);
    } else if (mode == M_SUMMARY) {
      pSum->show();
      place(pSum, x1, y0, rest, ch);
      place(summary, x1 + 1, y0 + 40, rest - 2, ch - 46);
    } else {
      int half = (W - 28) / 2;
      pCmpA->show();
      pCmpB->show();
      place(pCmpA, 10, y0, half, ch);
      place(cmpA, 11, y0 + 40, half - 2, ch - 46);
      place(pCmpB, 18 + half, y0, half, ch);
      place(cmpB, 19 + half, y0 + 40, half - 2, ch - 46);
    }
    redraw();
  }

  // ---- los presupuestos abiertos
  void add_doc(pb::Budget b, const std::string& path, const std::string& name) {
    auto d = std::make_unique<Doc>();
    // Lo que no viene de una obra guardada (BC3, Excel, el ejemplo) toma el cálculo por defecto.
    if (path.empty()) b.calc = default_calc;
    d->b = std::move(b);
    d->path = path;
    d->name = name;
    // Si la única pestaña es una obra nueva sin tocar, se cambia por esta.
    if (docs.size() == 1 && !docs[0]->dirty && docs[0]->path.empty() && docs[0]->undo.empty() && docs[0]->b.get(docs[0]->b.root) &&
        docs[0]->b.get(docs[0]->b.root)->kids.empty()) {
      docs[0] = std::move(d);
      cur = 0;
    } else {
      docs.push_back(std::move(d));
      cur = (int)docs.size() - 1;
    }
    mode = mode == M_COMPARE ? M_BUDGET : mode;
    hits.clear();
    refresh(true);
  }
  void new_doc() {
    std::string name = pb::fmt(tx::NEW_NAME, {std::to_string(++untitled)});
    pb::Budget b = pb::Budget::blank(name);
    b.calc = default_calc;
    auto d = std::make_unique<Doc>();
    d->b = std::move(b);
    d->name = name;
    docs.push_back(std::move(d));
    cur = (int)docs.size() - 1;
    if (mode == M_COMPARE) mode = M_BUDGET;
    refresh(true);
  }
  void switch_doc(int i) {
    if (i < 0 || i >= (int)docs.size() || i == cur) return;
    commit_edits();
    if (mode == M_COMPARE && i == cmp_src) cmp_src = cur;
    cur = i;
    hits.clear();
    refresh(true);
  }
  bool ask_save(int i) {
    if (!live || i < 0 || i >= (int)docs.size() || !docs[(size_t)i]->dirty) return true;
    int r = fl_choice("%s", tx::BTN_CANCEL, tx::BTN_DISCARD, tx::BTN_SAVE, pb::fmt(tx::ASK_SAVE, {docs[(size_t)i]->name}).c_str());
    if (r == 0) return false;
    if (r == 2) {
      int keep = cur;
      cur = i;
      bool ok = save(false);
      cur = keep;
      return ok;
    }
    return true;
  }
  void close_doc(int i) {
    if (i < 0 || i >= (int)docs.size() || !ask_save(i)) return;
    if (docs[(size_t)i]->ai_job) docs[(size_t)i]->ai_job->cancel = true;
    docs.erase(docs.begin() + i);
    if (cmp_src == i) cmp_src = -1;
    else if (cmp_src > i) cmp_src--;
    if (docs.empty()) {
      new_doc();
      return;
    }
    if (cur >= i) cur = std::max(0, cur - 1);
    if (mode == M_COMPARE && docs.size() < 2) mode = M_BUDGET;
    refresh(true);
  }

  // ---- los libros de Excel en pestañas
  BookDoc& K() { return *books[(size_t)cur_book]; }
  void pick_tab(int i) {
    int nd = (int)docs.size();
    if (i >= nd) { show_book(i - nd); return; }
    if (cur_book >= 0) {
      int keep = cur;
      leave_to_budget();
      if (i == keep) return;
    }
    switch_doc(i);
    refresh_links(false, true);
  }
  void show_book(int k) {
    if (k < 0 || k >= (int)books.size()) return;
    commit_edits();
    keep_view();
    cur_book = k;
    ribbon->cur = RT_DOCS;
    message.clear();
    if (K().type == 1) {
      imgv->pic = &K().pic;
      imgv->st = K().iview;
      imgv->changed();
      docs_ribbon();
      refresh(true);
      if (live) imgv->take_focus();
      return;
    }
    if (K().type == 3) {
      docv->doc = K().docx.get();
      docv->changed();
      docv->caret = K().dcaret;
      docv->anchor = K().danchor;
      docv->top = K().dtop;
      docs_ribbon();
      refresh(true);
      if (live) docv->take_focus();
      return;
    }
    if (K().type == 2) {
      pdfv->pdf = K().pdf.get();
      pdfv->changed();
      pdfv->st = K().pview;
      if (!K().pdf_query.empty()) pdfv->find(K().pdf_query);
      docs_ribbon();
      refresh(true);
      if (live) pdfv->take_focus();
      return;
    }
    sheetv->bk = &K().b;
    sheetv->st = K().view;
    sheetv->editing = false;
    sheetv->ed->hide();
    docs_ribbon();
    refresh(true);
    sheetv->sync_bar();
    book_selected();
    if (live) sheetv->take_focus();
  }
  // Del libro al presupuesto: con los vínculos al día.
  // Lo que se ve del documento de delante (la hoja y su selección, o el zoom), para volver a él.
  void keep_view() {
    if (cur_book < 0) return;
    if (is_img()) K().iview = imgv->st;
    else if (is_pdf()) K().pview = pdfv->st;
    else if (is_word()) {
      K().dcaret = docv->caret;
      K().danchor = docv->anchor;
      K().dtop = docv->top;
    }
    else {
      sheetv->commit();
      K().view = sheetv->st;
    }
  }
  // La pestaña Documentos de la cinta, según lo que hay delante: un libro o una imagen.
  void docs_ribbon() {
    const Fl_Color blue = 0x2563eb00, green = 0x16a34a00, gold = 0xca8a0400, violet = 0x7c3aed00, red = 0xdc262600, teal = 0x0f766e00, gray = 0x64748b00;
    std::vector<std::vector<pb::RButton>> g = {{{pb::I_OPEN, A_BOOK_OPEN, tx::B_BOOK_OPEN, gold}, {pb::I_XLSX, A_BOOK_NEW, tx::B_BOOK_NEW, green},
                                                {pb::I_WORD, A_DOC_NEW, tx::B_DOC_NEW, blue}, {pb::I_SAVE, A_BOOK_SAVE, tx::B_BOOK_SAVE, blue},
                                                {pb::I_SAVEAS, A_BOOK_SAVEAS, tx::B_BOOK_SAVEAS, blue}}};
    if (is_word()) {
      g[0] = {{pb::I_OPEN, A_BOOK_OPEN, tx::B_DOC_OPEN, gold}, {pb::I_WORD, A_DOC_NEW, tx::B_DOC_NEW, blue}, {pb::I_SAVE, A_BOOK_SAVE, tx::B_DOC_SAVE, blue},
              {pb::I_SAVEAS, A_BOOK_SAVEAS, tx::B_BOOK_SAVEAS, blue}};
      g.push_back({{pb::I_BOLD, A_DOC_B, tx::B_DOC_B, gray}, {pb::I_ITALIC, A_DOC_I, tx::B_DOC_I, gray}, {pb::I_UNDERLINE, A_DOC_U, tx::B_DOC_U, gray}});
      g.push_back({{pb::I_PARA, A_DOC_NORMAL, tx::B_DOC_NORMAL, gray}, {pb::I_H1, A_DOC_H1, tx::B_DOC_H1, blue}, {pb::I_H2, A_DOC_H2, tx::B_DOC_H2, blue}});
      g.push_back({{pb::I_AL_L, A_DOC_AL_L, tx::B_DOC_AL_L, gray}, {pb::I_AL_C, A_DOC_AL_C, tx::B_DOC_AL_C, gray}, {pb::I_AL_R, A_DOC_AL_R, tx::B_DOC_AL_R, gray},
                   {pb::I_AL_J, A_DOC_AL_J, tx::B_DOC_AL_J, gray}});
      g.push_back({{pb::I_BULLETS, A_DOC_BULLETS, tx::B_DOC_BULLETS, violet}, {pb::I_NUMBERS, A_DOC_NUMBERS, tx::B_DOC_NUMBERS, violet}, {pb::I_TABLE, A_DOC_TABLE, tx::B_DOC_TABLE, green}});
      g.push_back({{pb::I_SEARCH, A_DOC_FIND, tx::B_PDF_FIND, blue}, {pb::I_LINK, A_BOOK_LINK, tx::B_PIC_LINK, violet}});
    } else if (is_img()) {
      g.push_back({{pb::I_ROT_L, A_IMG_ROTL, tx::B_IMG_ROTL, blue}, {pb::I_ROT_R, A_IMG_ROTR, tx::B_IMG_ROTR, blue}, {pb::I_FLIP_H, A_IMG_FLIPH, tx::B_IMG_FLIPH, violet},
                   {pb::I_FLIP_V, A_IMG_FLIPV, tx::B_IMG_FLIPV, violet}, {pb::I_CROP, A_IMG_CROP, tx::B_IMG_CROP, green}, {pb::I_RESIZE, A_IMG_RESIZE, tx::B_IMG_RESIZE, teal}});
      g.push_back({{pb::I_ZOOM_IN, A_IMG_ZOOMIN, tx::B_IMG_ZOOMIN, gray}, {pb::I_ZOOM_OUT, A_IMG_ZOOMOUT, tx::B_IMG_ZOOMOUT, gray}, {pb::I_FIT, A_IMG_FIT, tx::B_IMG_FIT, gray},
                   {pb::I_IMAGE, A_IMG_100, tx::B_IMG_100, gray}});
      g.push_back({{pb::I_LINK, A_BOOK_LINK, tx::B_PIC_LINK, violet}});
    } else if (is_pdf()) {
      g.push_back({{pb::I_ZOOM_IN, A_IMG_ZOOMIN, tx::B_IMG_ZOOMIN, gray}, {pb::I_ZOOM_OUT, A_IMG_ZOOMOUT, tx::B_IMG_ZOOMOUT, gray}, {pb::I_FIT, A_IMG_FIT, tx::B_PDF_WIDTH, gray},
                   {pb::I_PDF, A_IMG_100, tx::B_IMG_100, gray}});
      g.push_back({{pb::I_SEARCH, A_PDF_FIND, tx::B_PDF_FIND, blue}, {pb::I_DOWN, A_PDF_NEXT, tx::B_PDF_NEXT, blue}, {pb::I_COPY, A_PDF_COPY, tx::B_PDF_COPY, teal}});
      g.push_back({{pb::I_LINK, A_BOOK_LINK, tx::B_PIC_LINK, violet}});
    } else {
      g.push_back({{pb::I_SUMMARY, A_BOOK_SUM, tx::B_BOOK_SUM, green}, {pb::I_PLUS, A_SHEET_ADD, tx::B_SHEET_ADD, blue}, {pb::I_DELETE, A_SHEET_DEL, tx::B_SHEET_DEL, red}});
      g.push_back({{pb::I_LINK, A_BOOK_LINK, tx::B_BOOK_LINK, violet}, {pb::I_RECALC, A_LINK_REFRESH, tx::B_LINK_REFRESH, teal}});
    }
    ribbon->tabs[RT_DOCS].groups = g;
    ribbon->redraw();
  }
  void leave_to_budget() {
    if (cur_book < 0) return;
    keep_view();
    cur_book = -1;
    docs_ribbon();
    if (ribbon->cur == RT_DOCS) ribbon->cur = 1;
    refresh(true);
    refresh_links(false, true);
  }
  bool ask_save_book(int k) {
    if (!live || !books[(size_t)k]->dirty) return true;
    int r = fl_choice("%s", tx::BTN_CANCEL, tx::BTN_DISCARD, tx::BTN_SAVE, pb::fmt(tx::ASK_SAVE, {books[(size_t)k]->name}).c_str());
    if (r == 0) return false;
    if (r == 2) {
      int keep = cur_book;
      cur_book = k;
      bool ok = save_book(false);
      cur_book = keep;
      return ok;
    }
    return true;
  }
  void close_book(int k) {
    if (k < 0 || k >= (int)books.size() || !ask_save_book(k)) return;
    if (cur_book == k && !is_img() && !is_pdf() && !is_word()) sheetv->commit();
    books.erase(books.begin() + k);
    if (cur_book == k) {
      cur_book = -1;
      sheetv->bk = nullptr;
      imgv->pic = nullptr;
      imgv->changed();
      pdfv->pdf = nullptr;
      pdfv->changed();
      docv->doc = nullptr;
      docv->changed();
      docs_ribbon();
      if (ribbon->cur == RT_DOCS) ribbon->cur = 1;
    } else if (cur_book > k) {
      cur_book--;
      if (is_img()) imgv->pic = &K().pic;
      else if (is_pdf()) pdfv->pdf = K().pdf.get();
      else if (is_word()) docv->doc = K().docx.get();
      else sheetv->bk = &K().b;
    }
    refresh(true);
  }
  // Leer un libro del disco: xlsx, xls o CSV (por lo que trae, no solo por la extensión).
  bool load_book(const std::string& path, BookDoc& d, std::string& err) {
    std::string raw;
    if (!pb::read_file(path, raw)) { err = pb::fmt(tx::ERR_READ, {path}); return false; }
    std::string ext = pb::ext_of(path);
    d.path = path;
    d.name = pb::base_name(path);
    if (pb::is_image_data(raw) || pb::is_image_ext(ext)) {
      d.type = 1;
      d.kind = pb::upper(ext) == "JPG" || pb::upper(ext) == "JPEG" ? 1 : pb::upper(ext) == "PNG" ? 0 : 2;   // bmp y gif se guardan en PNG
      return pb::load_pic(raw, d.pic, err);
    }
    // Word: un zip con word/document.xml, o el .doc de 97-2003 (con su WordDocument)
    std::string ue = pb::upper(ext), wd;
    if ((pb::is_zip(raw) && raw.find("word/document.xml") != std::string::npos) || ue == "DOCX" || ue == "DOCM") {
      d.type = 3;
      d.docx = std::make_unique<pb::Docx>();
      return pb::read_docx(raw, *d.docx, err);
    }
    if ((raw.compare(0, 4, "\xD0\xCF\x11\xE0") == 0 && pb::cfb_stream(raw, "WordDocument", wd)) || ue == "DOC") {
      d.type = 3;
      d.kind = 1;
      d.docx = std::make_unique<pb::Docx>();
      return pb::read_doc(raw, *d.docx, err);
    }
    if (pb::is_pdf_data(raw) || pb::upper(ext) == "PDF") {
      d.type = 2;
      d.pdf = std::make_unique<pb::Pdf>();
      return d.pdf->load(raw, err);
    }
    if (pb::is_zip(raw)) { d.kind = ext == "xls" ? 1 : 0; return pb::read_book_xlsx(raw, d.b, err); }
    if (raw.compare(0, 4, "\xD0\xCF\x11\xE0") == 0) { d.kind = 1; return pb::read_book_xls(raw, d.b, err); }
    if (ext == "xlsx" || ext == "xlsm" || ext == "xls") { err = ext == "xls" ? tx::ERR_XLS : tx::ERR_XLSX; return false; }
    d.kind = 2;
    return pb::read_book_csv(raw, d.b, pb::strip_ext(d.name), d.sep);
  }
  bool open_book(const std::string& path) {
    for (size_t k = 0; k < books.size(); k++)
      if (books[k]->path == path) { show_book((int)k); return true; }
    auto d = std::make_unique<BookDoc>();
    std::string err;
    if (!load_book(path, *d, err)) { fail(err); return false; }
    books.push_back(std::move(d));
    show_book((int)books.size() - 1);
    const BookDoc& nb = *books.back();
    message = nb.type == 1   ? pb::fmt(tx::MSG_IMG_OPENED, {nb.name, std::to_string(nb.pic.w), std::to_string(nb.pic.h)})
              : nb.type == 2 ? pb::fmt(tx::MSG_PDF_OPENED, {nb.name, std::to_string(nb.pdf->page_count())})
              : nb.type == 3 ? pb::fmt(nb.kind == 1 ? tx::MSG_DOC_OPENED97 : tx::MSG_DOC_OPENED, {nb.name, std::to_string(pb::docx_paras(*nb.docx).size())})
                             : pb::fmt(tx::MSG_BOOK_OPENED, {nb.name, std::to_string(nb.b.sheets.size())});
    status();
    return true;
  }
  void new_book() {
    auto d = std::make_unique<BookDoc>();
    d->name = pb::fmt(tx::BOOK_NEW_NAME, {std::to_string(++untitled_book)});
    pb::XSheet s;
    s.name = std::string(tx::SHEET_BASE) + "1";
    d->b.sheets.push_back(s);
    books.push_back(std::move(d));
    show_book((int)books.size() - 1);
  }
  // Guardar: el xlsx y el CSV en su sitio; un .xls o un libro nuevo, como .xlsx donde se elija.
  bool save_book(bool as) {
    if (cur_book < 0) return false;
    if (is_img()) return save_image(as);
    if (is_pdf()) return save_pdf_copy();
    if (is_word()) return save_word(as);
    sheetv->commit();
    BookDoc& d = K();
    std::string path = d.path;
    bool to_csv = d.kind == 2 && !as;
    if (as || path.empty() || d.kind == 1) {
      if (!live && !as) return false;
      DlgSave.title(tx::DLG_BOOK_SAVE);
      DlgSave.filter(tx::FILTER_XLSX);
      DlgSave.filename((pb::strip_ext(d.name) + ".xlsx").c_str());
      path = DlgSave.execute();
      if (path.empty()) return false;
      if (pb::ext_of(path) != "xlsx") path += ".xlsx";
      to_csv = false;
    }
    return save_book_to(path, to_csv);
  }
  // Una imagen: PNG o JPEG en su sitio; BMP y GIF (o «Guardar como»), donde se elija.
  bool save_image(bool as) {
    BookDoc& d = K();
    std::string path = d.path;
    if (as || path.empty() || d.kind == 2) {
      if (!live) return false;
      DlgSave.title(tx::DLG_IMG_SAVE);
      DlgSave.filter(tx::FILTER_IMG_SAVE);
      DlgSave.filename((pb::strip_ext(d.name) + (d.kind == 1 ? ".jpg" : ".png")).c_str());
      path = DlgSave.execute();
      if (path.empty()) return false;
      std::string e = pb::upper(pb::ext_of(path));
      if (e != "PNG" && e != "JPG" && e != "JPEG") path += ".png";
    }
    return save_image_to(path);
  }
  bool save_image_to(const std::string& path) {
    BookDoc& d = K();
    if (!pb::save_pic(d.pic, path)) { fail(pb::fmt(tx::ERR_WRITE, {path})); return false; }
    // las fotos de las partidas que apuntaban al archivo de antes
    if (!d.path.empty() && d.path != path)
      for (auto& doc : docs)
        for (auto& [code, x] : doc->b.c)
          for (auto& g : x.pics)
            if (g == d.path) { g = path; doc->dirty = true; }
    d.path = path;
    d.name = pb::base_name(path);
    std::string e = pb::upper(pb::ext_of(path));
    d.kind = e == "JPG" || e == "JPEG" ? 1 : 0;
    d.dirty = false;
    message = pb::fmt(tx::MSG_IMG_SAVED, {d.name});
    refresh(false);
    return true;
  }
  // Cambiar los píxeles (con deshacer): girar, voltear, recortar, cambiar el tamaño.
  void image_edit(const std::function<pb::Pic(const pb::Pic&)>& fn) {
    if (!is_img()) return;
    BookDoc& d = K();
    d.pundo.push_back(d.pic);
    if (d.pundo.size() > 8) d.pundo.erase(d.pundo.begin());
    d.predo.clear();
    d.pic = fn(d.pic);
    d.dirty = true;
    imgv->changed();
    imgv->fit();
    refresh(false);
  }
  void image_undo(bool redo_it) {
    BookDoc& d = K();
    auto& from = redo_it ? d.predo : d.pundo;
    auto& to = redo_it ? d.pundo : d.predo;
    if (from.empty()) return;
    to.push_back(d.pic);
    d.pic = from.back();
    from.pop_back();
    d.dirty = true;
    imgv->changed();
    imgv->fit();
    message = redo_it ? tx::MSG_REDO : tx::MSG_UNDO;
    refresh(false);
  }
  void image_crop() {
    int x, y, w, h;
    if (!is_img() || !imgv->selection(x, y, w, h)) { fail(tx::ERR_IMG_NOSEL); return; }
    image_edit([&](const pb::Pic& p) { return pb::crop(p, x, y, w, h); });
  }
  // El tamaño nuevo: el ancho en píxeles o un porcentaje («50%»); el alto, en proporción.
  bool image_resize_to(const std::string& v0) {
    if (!is_img()) return false;
    std::string v = pb::trim(v0);
    double n;
    bool pct = !v.empty() && v.back() == '%';
    if (pct) v.pop_back();
    if (!pb::num(pb::trim(v), n) || n <= 0) { fail(tx::ERR_IMG_SIZE); return false; }
    const pb::Pic& p = K().pic;
    int w = pct ? (int)std::lround(p.w * n / 100) : (int)std::lround(n);
    if (w < 1 || w > 20000) { fail(tx::ERR_IMG_SIZE); return false; }
    int h = std::max(1, (int)std::lround((double)p.h * w / p.w));
    image_edit([&](const pb::Pic& a) { return pb::resize(a, w, h); });
    return true;
  }
  void image_resize() {
    if (!live || !is_img()) return;
    const char* v = fl_input("%s", std::to_string(K().pic.w).c_str(), pb::fmt(tx::ASK_IMG_SIZE, {std::to_string(K().pic.w), std::to_string(K().pic.h)}).c_str());
    if (v) image_resize_to(v);
  }
  // La imagen de delante, a la partida elegida en la obra: una foto más de la partida.
  // ---- Word: nuevo, desde la obra, guardar, deshacer y el formato
  void new_word() {
    auto d = std::make_unique<BookDoc>();
    d->type = 3;
    d->docx = std::make_unique<pb::Docx>();
    pb::new_docx(*d->docx);
    d->name = pb::fmt(tx::DOC_NEW_NAME, {std::to_string(++untitled_book)});
    books.push_back(std::move(d));
    show_book((int)books.size() - 1);
  }
  void budget_word() {
    if (!has_doc()) return;
    commit_edits();
    auto d = std::make_unique<BookDoc>();
    d->type = 3;
    d->docx = std::make_unique<pb::Docx>();
    pb::docx_from_budget(*d->docx, B());
    const pb::Concept* r = B().get(B().root);
    d->name = pb::fmt(tx::DOC_BUDGET_NAME, {pb::safe_name(r ? r->name : D().name)});
    d->dirty = true;
    books.push_back(std::move(d));
    show_book((int)books.size() - 1);
    message = pb::fmt(tx::MSG_DOC_BUDGET, {K().name});
    status();
  }
  bool save_word_to(const std::string& path) {
    BookDoc& d = K();
    if (!pb::write_file(path, pb::write_docx(*d.docx))) { fail(pb::fmt(tx::ERR_WRITE, {path})); return false; }
    d.path = path;
    d.name = pb::base_name(path);
    d.kind = 0;
    d.docx->kind = 0;
    d.dirty = false;
    message = pb::fmt(tx::MSG_DOC_SAVED, {d.name});
    refresh(true);
    return true;
  }
  bool save_word(bool as) {
    BookDoc& d = K();
    std::string path = d.path;
    if (as || path.empty() || d.kind == 1) {
      DlgSave.title(tx::DLG_DOC_SAVE);
      DlgSave.filter(tx::FILTER_DOCX);
      DlgSave.filename((pb::strip_ext(d.name) + ".docx").c_str());
      path = DlgSave.execute();
      if (path.empty()) return false;
      if (pb::upper(pb::ext_of(path)) != "DOCX") path += ".docx";
    }
    return save_word_to(path);
  }
  // Antes de cambiar el documento: la foto para deshacer (lo que se escribe seguido va junto).
  void word_before(int kind) {
    if (!is_word()) return;
    BookDoc& d = K();
    if (kind == 1 && d.last_edit == 1) return;
    d.dundo.push_back({d.docx->body, docv->caret});
    if (d.dundo.size() > 80) d.dundo.erase(d.dundo.begin());
    d.dredo.clear();
    d.last_edit = kind;
  }
  void word_changed() {
    if (!is_word()) return;
    K().dirty = true;
    message.clear();
    refresh(false);
  }
  void word_undo(bool redo_it) {
    BookDoc& d = K();
    auto& from = redo_it ? d.dredo : d.dundo;
    auto& to = redo_it ? d.dundo : d.dredo;
    if (from.empty()) return;
    to.push_back({d.docx->body, docv->caret});
    d.docx->body = from.back().first;
    docv->caret = docv->anchor = from.back().second;
    from.pop_back();
    d.docx->version++;
    d.dirty = true;
    d.last_edit = 0;
    // el cursor dentro de lo que hay
    int np = (int)pb::docx_paras(*d.docx).size();
    if (docv->caret.p >= np) docv->caret = docv->anchor = {np - 1, 0};
    docv->caret.off = docv->anchor.off = std::min(docv->caret.off, pb::para_len(docv->para(docv->caret.p)));
    message = redo_it ? tx::MSG_REDO : tx::MSG_UNDO;
    docv->show_caret();
    docv->redraw();
    refresh(false);
  }
  // El estilo de los párrafos elegidos: el normal, o un título (por su nombre, el id lo pone el documento).
  void word_style(const char* name) {
    std::string id = name ? pb::docx_style_id(*K().docx, name) : "";
    std::string def = K().docx->def_para;
    docv->para_do([&](pb::DPara& p) {
      p.style = id == def ? "" : id;
      // el formato directo del tamaño y del color lo pone el estilo
      for (auto& r : p.runs)
        if (r.kind == 0) { r.sz = 0; r.color.clear(); r.b = -1; }
    });
  }
  void word_list(bool numbered) {
    int want = pb::docx_list_id(*K().docx, numbered);
    bool all = true;
    auto ps = pb::docx_paras(*K().docx);
    for (int k = docv->sel_a().p; k <= docv->sel_b().p; k++) all = all && ps[(size_t)k].p().num_id == want;
    docv->para_do([&](pb::DPara& p) {
      p.num_id = all ? 0 : want;
      p.ilvl = 0;
    });
  }
  // Una tabla de 3 × 3 detrás del párrafo del cursor (en el cuerpo).
  void word_table() {
    BookDoc& d = K();
    auto ps = pb::docx_paras(*d.docx);
    pb::PRef r = ps[(size_t)std::min((int)ps.size() - 1, docv->caret.p)];
    if (r.depth > 0) { fail(tx::ERR_DOC_TABLE_IN); return; }
    word_before(0);
    double cw = d.docx->pw - d.docx->ml - d.docx->mr;
    pb::DBlock t;
    t.kind = 1;
    t.t = pb::docx_make_table({{tx::DOC_TABLE_H1, tx::DOC_TABLE_H2, tx::DOC_TABLE_H3}, {"", "", ""}, {"", "", ""}}, {cw / 3, cw / 3, cw / 3}, true);
    r.c->insert(r.c->begin() + (long)r.i + 1, t);
    r.c->insert(r.c->begin() + (long)r.i + 2, pb::docx_text_para(""));
    d.docx->version++;
    // el cursor, en la primera celda de la segunda fila (la primera lleva los títulos)
    docv->caret = docv->anchor = {docv->caret.p + 4, 0};
    docv->edited();
  }
  void word_find() {
    std::string q = K().pdf_query;
    if (live) {
      const char* r = fl_input("%s", q.c_str(), tx::ASK_DOC_FIND);
      if (!r) return;
      q = r;
    }
    word_find_text(q);
  }
  bool word_find_text(const std::string& q) {
    K().pdf_query = pb::trim(q);
    bool ok = docv->find_next(K().pdf_query);
    message = ok ? "" : pb::fmt(tx::MSG_PDF_NOTFOUND, {K().pdf_query});
    status();
    return ok;
  }
  // Un PDF no se cambia: «Guardar como» deja una copia donde se elija.
  bool save_pdf_copy() {
    BookDoc& d = K();
    DlgSave.title(tx::DLG_PDF_SAVE);
    DlgSave.filter(tx::FILTER_PDF);
    DlgSave.filename(d.name.c_str());
    std::string p = DlgSave.execute();
    if (p.empty()) return false;
    if (pb::upper(pb::ext_of(p)) != "PDF") p += ".pdf";
    if (!pb::write_file(p, d.pdf->raw)) { fail(pb::fmt(tx::ERR_WRITE, {p})); return false; }
    message = pb::fmt(tx::MSG_PDF_SAVED, {pb::base_name(p)});
    status();
    return true;
  }
  void pdf_find() {
    if (!is_pdf()) return;
    std::string q = K().pdf_query;
    if (live) {
      const char* r = fl_input("%s", q.c_str(), tx::ASK_PDF_FIND);
      if (!r) return;
      q = r;
    }
    pdf_find_text(q);
  }
  int pdf_find_text(const std::string& q) {
    K().pdf_query = pb::trim(q);
    int n = pdfv->find(K().pdf_query);
    message = K().pdf_query.empty() ? "" : n ? pb::fmt(tx::MSG_PDF_FOUND, {K().pdf_query, std::to_string(n)}) : pb::fmt(tx::MSG_PDF_NOTFOUND, {K().pdf_query});
    status();
    ribbon->redraw();
    return n;
  }
  // El texto de la página que se ve, al portapapeles.
  std::string pdf_copy() {
    if (!is_pdf()) return "";
    int p = pdfv->page();
    std::string t = pb::pdf_text(*K().pdf, p);
    if (t.empty()) message = pb::fmt(tx::MSG_PDF_NOTEXT, {std::to_string(p + 1)});
    else {
      Fl::copy(t.c_str(), (int)t.size(), 1);
      message = pb::fmt(tx::MSG_PDF_COPIED, {std::to_string(p + 1)});
    }
    status();
    return t;
  }
  bool add_pic_to_item(const std::string& path) {
    std::string it = sel_item();
    if (mode != M_BUDGET || it.empty()) { fail(pb::fmt(tx::ERR_LINK_ITEM, {D().name})); return false; }
    if (path.empty()) { fail(tx::ERR_PIC_UNSAVED); return false; }
    pb::Concept* x = B().ptr(it);
    if (!x) return false;
    if (std::find(x->pics.begin(), x->pics.end(), path) != x->pics.end()) { message = pb::fmt(tx::MSG_PIC_ALREADY, {pb::base_name(path), it}); status(); return false; }
    before();
    B().ptr(it)->pics.push_back(path);
    bottom_tab = 4;
    after(pb::fmt(tx::MSG_PIC_ADDED, {pb::base_name(path), it}));
    return true;
  }
  bool save_book_to(const std::string& path, bool csv) {
    BookDoc& d = K();
    std::string data = csv ? pb::write_book_csv(d.b, sheetv->st.sheet, d.sep) : pb::write_book_xlsx(d.b);
    if (!pb::write_file(path, data)) { fail(tx::ERR_BOOK_SAVE); return false; }
    // Los vínculos a este libro sin guardar («*nombre») pasan a su archivo.
    std::string old = d.path.empty() ? "*" + d.name : d.path;
    for (auto& doc : docs)
      for (auto& [key, me] : doc->b.m)
        for (auto& l : me.lines)
          if (!l.xrange.empty() && l.xfile == old && old != path) { l.xfile = path; doc->dirty = true; }
    d.path = path;
    d.name = pb::base_name(path);
    d.kind = csv ? 2 : 0;
    d.dirty = false;
    message = pb::fmt(tx::MSG_BOOK_SAVED, {d.name});
    book_selected();
    refresh(false);
    return true;
  }
  void book_before() {
    if (cur_book < 0) return;
    K().undo.push_back(K().b.sheets);
    if (K().undo.size() > 60) K().undo.erase(K().undo.begin());
    K().redo.clear();
  }
  void book_changed() {
    if (cur_book < 0) return;
    K().dirty = true;
    book_selected();
    refresh(false);
  }
  void book_undo(bool redo_it) {
    auto& from = redo_it ? K().redo : K().undo;
    auto& to = redo_it ? K().undo : K().redo;
    if (from.empty()) return;
    sheetv->commit();
    to.push_back(K().b.sheets);
    K().b.sheets = from.back();
    from.pop_back();
    K().b.changed();
    K().dirty = true;
    sheetv->st.sheet = std::min(sheetv->st.sheet, (int)K().b.sheets.size() - 1);
    message = redo_it ? tx::MSG_REDO : tx::MSG_UNDO;
    sheetv->sync_bar();
    book_selected();
    refresh(false);
  }
  // Lo elegido en el libro: la suma que se puede asociar a una partida.
  void book_selected() {
    if (cur_book < 0) return;
    BookDoc& d = K();
    pb::XRange x = sheetv->sel();
    link_src.ok = x.s >= 0 && x.s < (int)d.b.sheets.size();
    if (!link_src.ok) return;
    link_src.file = d.path.empty() ? "*" + d.name : d.path;
    link_src.book = d.name;
    link_src.sheet = d.b.sheets[(size_t)x.s].name;
    // las filas o columnas enteras, solo hasta donde hay datos
    const pb::XSheet& sh = d.b.sheets[(size_t)x.s];
    if (x.r1 >= 1048575) x.r1 = std::max(x.r0, sh.rows() - 1);
    if (x.c1 >= 16383) x.c1 = std::max(x.c0, sh.cols() - 1);
    link_src.range = pb::range_name(x);
    link_src.sum = d.b.range_sum(x, &link_src.count);
    status();
    ribbon->redraw();
  }
  void add_sheet() {
    if (cur_book < 0) return;
    sheetv->commit();
    book_before();
    pb::XSheet s;
    s.name = K().b.unique_sheet_name(tx::SHEET_BASE);
    K().b.sheets.push_back(s);
    K().b.changed();
    sheetv->st = pb::SheetView::State();
    sheetv->st.sheet = (int)K().b.sheets.size() - 1;
    book_changed();
    sheetv->sync_bar();
  }
  void del_sheet() {
    if (cur_book < 0 || K().b.sheets.size() < 2) return;
    int s = sheetv->st.sheet;
    if (live && fl_choice("%s", tx::BTN_CANCEL, tx::BTN_DELETE, nullptr, pb::fmt(tx::ASK_SHEET_DEL, {K().b.sheets[(size_t)s].name}).c_str()) != 1) return;
    sheetv->commit();
    book_before();
    K().b.sheets.erase(K().b.sheets.begin() + s);
    K().b.changed();
    sheetv->st = pb::SheetView::State();
    sheetv->st.sheet = std::max(0, s - 1);
    book_changed();
    sheetv->sync_bar();
  }
  bool rename_sheet_to(int i, const std::string& name0) {
    std::string name = pb::trim(name0);
    if (cur_book < 0 || i < 0 || i >= (int)K().b.sheets.size() || name.empty()) return false;
    int other = K().b.sheet_index(name);
    if (other >= 0 && other != i) { fail(tx::ERR_SHEET_NAME); return false; }
    book_before();
    K().b.sheets[(size_t)i].name = name;
    K().b.changed();
    book_changed();
    return true;
  }
  void rename_sheet(int i) {
    if (!live || cur_book < 0) return;
    const char* v = fl_input("%s", K().b.sheets[(size_t)i].name.c_str(), tx::ASK_SHEET_NAME);
    if (v) rename_sheet_to(i, v);
  }
  // Autosuma: =SUM de lo elegido debajo (o, con una sola celda, de los números de encima).
  void autosum() {
    if (cur_book < 0) return;
    sheetv->commit();
    pb::XSheet* s = sheetv->sheet();
    if (!s) return;
    pb::XRange x = sheetv->sel();
    if (x.r1 >= 1048575 || x.c1 >= 16383) return;
    if (x.r0 == x.r1 && x.c0 == x.c1) {
      int r = x.r0 - 1;
      while (r >= 0 && K().b.value(x.s, r, x.c0).t == pb::XV_NUM) r--;
      if (r == x.r0 - 1) { fail(tx::ERR_SUM_NONE); return; }
      sheetv->set_cell(x.r0, x.c0, "=SUM(" + pb::cell_name(r + 1, x.c0) + ":" + pb::cell_name(x.r0 - 1, x.c0) + ")");
      return;
    }
    book_before();
    if (x.r0 == x.r1) {   // una fila: la suma a la derecha
      s->cells[{x.r0, x.c1 + 1}].in = "=SUM(" + pb::range_name(x) + ")";
    } else {
      for (int c = x.c0; c <= x.c1; c++) s->cells[{x.r1 + 1, c}].in = "=SUM(" + pb::cell_name(x.r0, c) + ":" + pb::cell_name(x.r1, c) + ")";
    }
    K().b.changed();
    book_changed();
    sheetv->sync_bar();
  }
  // ---- las mediciones vinculadas a un Excel
  bool has_links() {
    if (!has_doc()) return false;
    for (auto& [key, me] : B().m)
      for (auto& l : me.lines)
        if (!l.xrange.empty()) return true;
    return false;
  }
  // Una línea nueva en la medición de la partida elegida con la suma de lo elegido en el libro.
  bool add_link_line() {
    if (!link_src.ok) { fail(tx::ERR_LINK_NOSEL); return false; }
    std::string it = sel_item(), ch = chap();
    if (mode != M_BUDGET || it.empty()) { fail(pb::fmt(tx::ERR_LINK_ITEM, {D().name})); return false; }
    if (link_src.count == 0) { fail(tx::ERR_LINK_NONUM); return false; }
    before();
    auto& me = B().m[pb::Budget::mkey(ch, it)];
    pb::MLine nl;
    nl.comment = pb::fmt(tx::LINK_COMMENT, {link_src.sheet, link_src.range, link_src.book});
    nl.f[0] = pb::plain(link_src.sum, 6);
    nl.xfile = link_src.file;
    nl.xsheet = link_src.sheet;
    nl.xrange = link_src.range;
    me.lines.push_back(nl);
    B().measured(ch, it);
    bottom_tab = 0;
    meas->cur_r = (int)me.lines.size() - 1;
    after(pb::fmt(tx::MSG_LINKED, {link_src.sheet + "!" + link_src.range, pb::qty(link_src.sum)}));
    return true;
  }
  // El libro de ejemplo (pruebas, capturas y manual): los cuadros eléctricos por planta.
  static pb::Book sample_book() {
    pb::Book b;
    b.sheets.push_back({tx::XS_SHEET, {}, {{0, 170}, {1, 90}, {2, 90}, {3, 110}}});
    auto& s = b.sheets[0].cells;
    s[{0, 0}].in = tx::XS_TITLE;
    auto head = pb::split(tx::XS_HEAD, '|'), rows = pb::split(tx::XS_ROWS, '|');
    for (int c = 0; c < 4 && c < (int)head.size(); c++) s[{2, c}].in = head[(size_t)c];
    const double n[] = {1, 6, 6, 4}, p[] = {1480, 385.5, 385.5, 412};
    for (int r = 0; r < 4 && r < (int)rows.size(); r++) {
      s[{3 + r, 0}].in = rows[(size_t)r];
      s[{3 + r, 1}].in = pb::plain(n[r], 6);
      s[{3 + r, 2}].in = pb::plain(p[r], 6);
      s[{3 + r, 2}].dp = 2;
      s[{3 + r, 3}].in = "=B" + std::to_string(4 + r) + "*C" + std::to_string(4 + r);
      s[{3 + r, 3}].dp = 2;
    }
    s[{7, 0}].in = tx::XS_TOTAL;
    s[{7, 1}].in = "=SUM(B4:B7)";
    s[{7, 3}].in = "=SUM(D4:D7)";
    s[{7, 3}].dp = 2;
    b.sheets.push_back({tx::XS_SHEET2, {}, {{0, 320}}});
    b.sheets[1].cells[{0, 0}].in = tx::XS_NOTE;
    b.changed();
    return b;
  }
  const pb::Book* open_book_for(const std::string& file) {
    for (auto& b : books)
      if ((!b->path.empty() && b->path == file) || (b->path.empty() && file == "*" + b->name)) return &b->b;
    return nullptr;
  }
  // Pone al día las líneas vinculadas: con los libros abiertos y, con disk, leyendo los
  // archivos (si no están donde se guardaron, se buscan junto a la obra). Devuelve cuántas cambiaron.
  int refresh_links(bool disk, bool quiet) {
    if (!has_doc()) return 0;
    struct Change {
      std::string key;
      size_t i;
      std::string v;
    };
    std::vector<Change> changes;
    std::map<std::string, std::unique_ptr<BookDoc>> loaded;
    int total = 0, missing = 0;
    for (auto& [key, me] : B().m)
      for (size_t i = 0; i < me.lines.size(); i++) {
        const pb::MLine& l = me.lines[i];
        if (l.xrange.empty()) continue;
        total++;
        const pb::Book* bk = open_book_for(l.xfile);
        if (!bk && disk && !l.xfile.empty() && l.xfile[0] != '*') {
          auto it = loaded.find(l.xfile);
          if (it == loaded.end()) {
            auto d = std::make_unique<BookDoc>();
            std::string err, p = l.xfile;
            bool ok = load_book(p, *d, err);
            if (!ok && !D().path.empty()) {
              std::string dir = D().path.substr(0, D().path.find_last_of("/\\") + 1);
              ok = load_book(dir + pb::base_name(l.xfile), *d, err);
            }
            it = loaded.emplace(l.xfile, ok ? std::move(d) : nullptr).first;
          }
          if (it->second) bk = &it->second->b;
        }
        double v;
        if (!bk || !pb::link_sum(*bk, l.xsheet, l.xrange, v)) { missing++; continue; }
        std::string s = pb::plain(v, 6);
        if (s != l.f[0]) changes.push_back({key, i, s});
      }
    std::string extra = missing ? pb::fmt(tx::LINKS_MISSING, {std::to_string(missing)}) : "";
    if (!changes.empty()) {
      before();
      std::set<std::string> keys;
      for (auto& c : changes) {
        B().m[c.key].lines[c.i].f[0] = c.v;
        keys.insert(c.key);
      }
      for (auto& k : keys) {
        size_t sl = k.find('\\');
        B().measured(k.substr(0, sl), k.substr(sl + 1));
      }
      after(pb::fmt(tx::MSG_LINKS, {std::to_string(total), std::to_string(changes.size())}) + extra);
    } else if (!quiet) {
      message = total ? pb::fmt(tx::MSG_LINKS, {std::to_string(total), "0"}) + extra : std::string(tx::MSG_LINKS_NONE);
      status();
    }
    return (int)changes.size();
  }

  // ---- cambios con deshacer
  void before() {
    commit_edits();
    D().undo.push_back(B());
    if (D().undo.size() > 80) D().undo.erase(D().undo.begin());
    D().redo.clear();
  }
  void after(const std::string& msg = "") {
    D().dirty = true;
    B().touch();
    if (!msg.empty()) message = msg;
    refresh(true);
  }
  void undo(bool redo_it) {
    auto& from = redo_it ? D().redo : D().undo;
    auto& to = redo_it ? D().undo : D().redo;
    if (from.empty()) return;
    commit_edits();
    to.push_back(B());
    B() = from.back();
    from.pop_back();
    D().dirty = true;
    B().touch();
    message = redo_it ? tx::MSG_REDO : tx::MSG_UNDO;
    refresh(true);
  }
  void commit_edits() {
    for (pb::Grid* g : {grid, meas, decomp, props, bank, certgrid})
      if (g && g->editing) g->commit(false);
  }
  void fail(const std::string& e) {
    message = e;
    if (live) fl_alert("%s", e.c_str());
    status();
  }

  // ---- refrescar
  void fix_selection() {
    Doc& d = D();
    // Que el camino del capítulo siga existiendo.
    std::vector<std::string> ok;
    std::string parent = B().root;
    for (auto& c : d.chap) {
      const pb::Concept* p = B().get(parent);
      bool found = false;
      if (p)
        for (auto& k : p->kids) found = found || k.code == c;
      if (!found || !can_enter(c)) break;
      ok.push_back(c);
      parent = c;
    }
    d.chap = ok;
    clines = B().lines(chap());
    if (d.line >= (int)clines.size()) d.line = (int)clines.size() - 1;
  }
  void refresh(bool all = true) {
    if (!has_doc()) return;
    filling = true;
    fix_selection();
    if (all) fill_tree();
    fill_main();
    fill_bottom();
    fill_right();
    if (mode == M_BANK) fill_bank();
    if (mode == M_SUMMARY) summary->refresh(&B(), D().path.empty() ? "" : pb::base_name(D().path));
    if (mode == M_COMPARE) fill_compare();
    if (mode == M_GANTT) fill_gantt();
    if (mode == M_CERT) fill_cert();
    if (mode == M_AI) fill_ai();
    doctabs->names.clear();
    doctabs->dirty.clear();
    doctabs->icons.clear();
    for (auto& x : docs) {
      doctabs->names.push_back(x->name);
      doctabs->dirty.push_back(x->dirty);
      doctabs->icons.push_back(pb::I_BUDGET);
    }
    for (auto& x : books) {
      doctabs->names.push_back(x->name);
      doctabs->dirty.push_back(x->dirty);
      doctabs->icons.push_back(x->type == 1 ? pb::I_IMAGE : x->type == 2 ? pb::I_PDF : x->type == 3 ? pb::I_WORD : pb::I_XLSX);
    }
    doctabs->cur = cur_book >= 0 ? (int)docs.size() + cur_book : cur;
    doctabs->redraw();
    const pb::Concept* r = B().get(B().root);
    header->title = cur_book >= 0 ? pb::fmt(is_img() ? tx::HEAD_IMG : is_pdf() ? tx::HEAD_PDF : is_word() ? tx::HEAD_DOC : tx::HEAD_BOOK, {app_name(), books[(size_t)cur_book]->name}) : pb::fmt(tx::HEAD_TITLE, {app_name(), r ? r->name : D().name});
    copy_label(win_title().c_str());
    filling = false;
    lay();
    status();
  }
  void status() {
    if (!has_doc()) return;
    double t = B().total(B().root), s = B().sale_total(B().root);
    std::string st = " " + pb::fmt(tx::ST_TOTALS, {pb::money(t, B().currency), pb::money(s, B().currency), pb::pct(t > 0 ? (s / t - 1) * 100 : 0)});
    if (mode == M_COMPARE) st = std::string(" ") + tx::ST_COMPARE;
    if (is_img()) {
      const pb::Pic& p = K().pic;
      int sx, sy, sw, sh;
      st = " " + pb::fmt(tx::ST_IMG, {std::to_string(p.w), std::to_string(p.h), std::to_string((int)std::lround(imgv->zoom() * 100))});
      if (imgv->selection(sx, sy, sw, sh)) st += "     " + pb::fmt(tx::ST_IMG_SEL, {std::to_string(sw), std::to_string(sh), std::to_string(sx), std::to_string(sy)});
    } else if (is_pdf()) {
      st = " " + pb::fmt(tx::ST_PDF, {std::to_string(pdfv->page() + 1), std::to_string(K().pdf->page_count()), std::to_string((int)std::lround(pdfv->zoom() * 100))});
      if (!pdfv->hits.empty())
        st += "     " + pb::fmt(tx::ST_PDF_HITS, {K().pdf_query, std::to_string(pdfv->hit_cur + 1), std::to_string(pdfv->hits.size())});
    } else if (is_word()) {
      std::string all = pb::docx_text(*K().docx);
      size_t words = 0;
      bool in = false;
      for (char ch : all) {
        bool sp = ch == ' ' || ch == '\n' || ch == '\t';
        if (!sp && !in) words++;
        in = !sp;
      }
      st = " " + pb::fmt(tx::ST_DOC, {std::to_string(docv->caret_page() + 1), std::to_string(docv->pages), std::to_string(words), std::to_string((int)std::lround(docv->zoom() / 1.333 * 100))});
    } else if (cur_book >= 0) {
      const pb::XRange x = sheetv->sel();
      int n = 0;
      double sum = sheetv->bk ? sheetv->bk->range_sum(x, &n) : 0;
      st = " " + pb::fmt(tx::ST_BOOK, {link_src.sheet + "!" + pb::range_name(x), pb::gen_num(sum), n ? pb::gen_num(sum / n) : std::string("—"), std::to_string(n)});
    }
    if (!message.empty()) st += "     ·     " + message;
    else if (license.state != pb::lic::L_PRO) st += std::string("     ·     ") + (license.state == pb::lic::L_EXPIRED ? tx::LIC_ST_EXPIRED : tx::LIC_ST_EDU);
    Status->text(st);
  }

  // ---- el árbol (capítulos)
  static Fl_RGB_Image* row_icon() {
    static unsigned char px[1 * 28 * 4] = {0};
    static Fl_RGB_Image* img = new Fl_RGB_Image(px, 1, 28, 4);
    return img;
  }
  bool tree_match(const std::string& code, const std::string& q, int depth = 0) {
    if (q.empty()) return true;
    const pb::Concept* x = B().get(code);
    if (!x || depth > 30) return false;
    if (pb::fold(code).find(q) != std::string::npos || pb::fold(x->name).find(q) != std::string::npos) return true;
    if (!pb::is_group(x->kind)) return false;   // la búsqueda entra en capítulos y partidas
    for (auto& k : x->kids)
      if (in_tree(code, k.code) && tree_match(k.code, q, depth + 1)) return true;
    return false;
  }
  // En el árbol, como en Odoo: capítulos, sus partidas y lo que hay dentro de cada partida.
  // Lo de dentro de un capítulo o de una partida va al árbol (las bases de
  // precios cuelgan recursos directamente de los capítulos).
  bool in_tree(const std::string& parent, const std::string&) {
    pb::Kind pk = B().kind(parent);
    return pb::is_group(pk) || pk == pb::K_ITEM;
  }
  void add_tree(Fl_Tree_Item* parent, const std::string& code, std::vector<std::string> path, const std::string& q, int depth,
                const std::string& amount = "") {
    if (depth > 30) return;
    const pb::Concept* x = B().get(code);
    if (!x) return;
    auto* it = new pb::Item(tree, code);
    it->usericon(row_icon());
    it->kind = x->kind;
    it->name = x->name;
    it->path = path;
    it->amount = pb::is_group(x->kind) ? pb::number(B().total(code), 0) : amount;
    parent->add(tree->prefs(), code.c_str(), it);
    bool group = pb::is_group(x->kind);
    // Lo de dentro de una partida son hojas: elegirlas elige su línea.
    bool leaves = !group;
    std::vector<pb::Line> ls = B().lines(code);
    for (size_t i = 0; i < x->kids.size(); i++) {
      auto& k = x->kids[i];
      if (!in_tree(code, k.code) || (group && !tree_match(k.code, q))) continue;
      auto p2 = path;
      p2.push_back(k.code);
      std::string am = i < ls.size() && ls[i].code == k.code ? pb::number(ls[i].amount, 0) : "";
      const pb::Concept* y = B().get(k.code);
      if (leaves || (!pb::is_group(B().kind(k.code)) && (!y || y->kids.empty()))) {
        {
          auto* lf = new pb::Item(tree, k.code);
          lf->usericon(row_icon());
          lf->kind = B().kind(k.code);
          lf->name = y ? y->name : "";
          lf->path = p2;
          lf->leaf = true;
          lf->amount = am;
          it->add(tree->prefs(), k.code.c_str(), lf);
          continue;
        }
      }
      add_tree(it, k.code, p2, q, depth + 1, am);
    }
    if (!group) {
      if (D().opened.count(code)) it->open();
      else it->close();
    } else if (D().closed.count(code) && q.empty() && depth > 0) it->close();
    else it->open();
  }
  pb::Item* find_tree(Fl_Tree_Item* it, const std::vector<std::string>& path) {
    if (!it) return nullptr;
    auto* x = dynamic_cast<pb::Item*>(it);
    if (x && x->path == path) return x;
    for (int i = 0; i < it->children(); i++)
      if (auto* f = find_tree(it->child(i), path)) return f;
    return nullptr;
  }
  void fill_tree() {
    if (!has_doc()) return;
    std::string q = pb::fold(pb::trim(treeSearch->value()));
    tree->clear_children(tree->root());
    add_tree(tree->root(), B().root, {}, q, 0);
    pb::Item* sel = nullptr;
    if (!sel_code().empty()) {   // la línea elegida, si está en el árbol como hoja
      auto p = D().chap;
      p.push_back(sel_code());
      sel = find_tree(tree->root(), p);
      if (sel && !sel->leaf) sel = nullptr;
    }
    if (!sel) sel = find_tree(tree->root(), D().chap);
    if (sel) tree->select_only(sel, 0);
    tree->redraw();
  }
  void tree_event() {
    auto* it = dynamic_cast<pb::Item*>(tree->callback_item());
    if (!it || filling) return;
    switch (tree->callback_reason()) {
      case FL_TREE_REASON_OPENED:
        if (pb::is_group(it->kind)) D().closed.erase(it->code);
        else D().opened.insert(it->code);
        break;
      case FL_TREE_REASON_CLOSED:
        if (pb::is_group(it->kind)) D().closed.insert(it->code);
        else D().opened.erase(it->code);
        break;
      case FL_TREE_REASON_SELECTED:
      case FL_TREE_REASON_RESELECTED:
        commit_edits();
        if (mode == M_GANTT) {   // en la programación, el árbol lleva a su fila del Gantt
          for (size_t r = 0; r < ggrid->data.size(); r++)
            if (sch.rows[(size_t)ggrid->data[r].tag].code == it->code) { ggrid->select((int)r, false); pick_gantt((int)r); break; }
          break;
        }
        D().line = -1;
        if (it->leaf) {   // un recurso (o una partida sin descomponer): su línea en el padre
          std::vector<std::string> p(it->path.begin(), it->path.end() - 1);
          D().chap = p;
          fix_selection();
          int n = 0, want = 0;
          for (int i = 0; it->parent() && i < it->parent()->children() && it->parent()->child(i) != it; i++)
            if (auto* s = dynamic_cast<pb::Item*>(it->parent()->child(i)); s && s->code == it->code) want++;
          for (size_t i = 0; i < clines.size(); i++)
            if (clines[i].code == it->code && n++ == want) D().line = (int)i;
          if (!pb::is_group(B().kind(chap()))) bottom_tab = 1;
        } else {
          D().chap = it->path;
        }
        if (mode != M_BUDGET && mode != M_BANK) mode = M_BUDGET;
        if (mode == M_BANK) mode = M_BUDGET;
        refresh(false);
        break;
      default: break;
    }
  }
  void expand(bool open) {
    if (open) D().closed.clear();
    else
      for (auto& [k, x] : B().c)
        if (x.kind == pb::K_CHAPTER) D().closed.insert(k);
    fill_tree();
  }

  // ---- la tabla del capítulo: partidas y subcapítulos con coste, margen y venta
  std::vector<std::string> bim_ids(const std::string& parent, const std::string& code) {
    std::vector<std::string> ids;
    const pb::Concept* x = B().get(code);
    if (x && !x->bim.empty()) ids.push_back(x->bim);
    if (const pb::Measure* me = B().measure(parent, code))
      for (auto& l : me->lines)
        if (!l.bim.empty() && std::find(ids.begin(), ids.end(), l.bim) == ids.end()) ids.push_back(l.bim);
    return ids;
  }
  void fill_main() {
    const pb::Budget& b = B();
    std::string ch = chap();
    bool in_item = inside_item();
    std::vector<pb::Col> cols = {
        {tx::COL_CONCEPT, 9, false, pb::E_NONE}, {tx::COL_CODE, 10, false, pb::E_TEXT}, {tx::COL_NAME, 28, false, pb::E_TEXT},
        {tx::COL_UNIT, 5, false, pb::E_TEXT},    {in_item ? tx::COL_YIELD : tx::COL_QTY, 9, true, pb::E_NUM},     {tx::COL_COST, 9, true, pb::E_NUM},
        {tx::COL_AMOUNT, 10, true, pb::E_NONE},  {tx::COL_MARGIN, 7, true, pb::E_NUM},  {tx::COL_PRICE, 9, true, pb::E_NUM},
        {tx::COL_SALE, 10, true, pb::E_NONE},    {tx::COL_BIM, 11, false, pb::E_TEXT, true}};
    std::vector<pb::Row> rows;
    double ta = 0, ts = 0;
    std::vector<bool> keep;
    for (auto& r : grid->data) keep.push_back(r.checked);
    for (size_t i = 0; i < clines.size(); i++) {
      const pb::Line& l = clines[i];
      const pb::Concept* x = b.get(l.code);
      pb::Row r;
      r.kind = l.kind;
      r.badge = 0;
      r.bold = pb::is_group(l.kind);
      auto ids = bim_ids(ch, l.code);
      std::string link = ids.empty() ? "" : ids.size() == 1 ? ids[0] : ids[0] + " +" + std::to_string(ids.size() - 1);
      bool pctline = l.kind == pb::K_PCT;
      r.cells = {"", l.code, x ? x->name : "", x ? x->unit : "", pctline ? pb::number(l.qty * 100, 2) + " %" : pb::qty(l.qty),
                 pb::number(l.price), pb::number(l.amount), pctline ? "" : pb::pct(l.margin), pctline ? "" : pb::number(l.sprice),
                 pb::number(l.sale), link};
      if (pb::is_group(l.kind)) r.ro = {3, 5, 8};
      else if (x && !x->kids.empty()) r.ro = {5};
      if (pctline) r.ro = {5, 7, 8, 10};
      if (l.measured) r.ro.push_back(4);
      if (in_item) {   // dentro de una partida: coste, sin margen ni venta propios
        r.cells[7] = r.cells[8] = r.cells[9] = "";
        for (int c : {7, 8, 9}) r.ro.push_back(c);
      }
      r.checked = i < keep.size() && keep[i] && grid->data.size() == clines.size() + 1;
      ta += l.amount;
      ts += l.sale;
      rows.push_back(r);
    }
    if (!clines.empty()) {
      pb::Row t;
      t.total = true;
      t.cells = {"", "", tx::TOTAL, "", "", "", pb::number(pb::round2(ta)), pb::pct(ta > 0 ? (ts / ta - 1) * 100 : 0), "", pb::number(pb::round2(ts)), ""};
      if (in_item) t.cells[7] = t.cells[9] = "";
      rows.push_back(t);
    }
    if (in_item)   // sin margen, precio de venta ni importe de venta
      for (int c : {7, 8, 9}) cols[(size_t)c].hidden = true;
    // Con el visor BIM abierto, los enlaces ya se ven en él: más sitio para el nombre.
    if (show_panel) cols[10].hidden = true;
    grid->cur_r = D().line;
    grid->set(cols, rows, tx::EMPTY_CHAPTER);
    const pb::Concept* c = b.get(ch);
    // El camino: capítulo › subcapítulo › partida en la que se ha entrado.
    std::string path;
    for (auto& p : D().chap) path += (path.empty() ? "" : "  ›  ") + pb::Budget::bare(p);
    pMain->title = std::string(in_item ? tx::P_DECOMP_OF : tx::P_MAIN) + (c && ch != b.root ? "  ·  " + path + "  " + c->name : "");
    pMain->icons.clear();
    if (!D().chap.empty()) pMain->icons = {pb::I_BACK};
    pMain->right = pb::fmt(tx::N_LINES, {std::to_string(clines.size())});
    pMain->redraw();
  }
  void pick_line(int r) {
    if (r >= (int)clines.size()) r = -1;
    if (r == D().line) return;
    commit_edits();
    D().line = r;
    text_snap = false;
    fill_bottom();
    fill_right();
    lay();
    ribbon->redraw();
  }
  // Doble clic en un subcapítulo: entrar en él.
  // Doble clic en una fila con algo dentro (un capítulo, una partida con su
  // descomposición, un auxiliar): entrar en ella. Sin nada dentro: editar.
  bool enter_line(int r) {
    if (r < 0 || r >= (int)clines.size() || !can_enter(clines[(size_t)r].code)) return false;
    commit_edits();
    D().chap.push_back(clines[(size_t)r].code);
    D().line = -1;
    D().closed.erase(chap());
    if (!pb::is_group(B().kind(chap()))) {
      bottom_tab = 1;
      D().opened.insert(chap());   // en el árbol, la partida se abre y enseña sus descompuestos
    }
    message = pb::fmt(tx::MSG_INSIDE, {pb::Budget::bare(chap())});
    refresh(true);
    status();
    return true;
  }
  // Subir un nivel (la flecha del título o Alt+↑).
  void go_up() {
    if (!has_doc() || D().chap.empty()) return;
    commit_edits();
    std::string from = D().chap.back();
    D().chap.pop_back();
    fix_selection();
    D().line = -1;
    for (size_t i = 0; i < clines.size(); i++)
      if (clines[i].code == from) D().line = (int)i;
    refresh(true);
  }
  void fold_tree(bool fold) {
    tree_folded = fold;
    save_config();
    lay();
  }
  void open_line(int r) {
    if (r < 0 || r >= (int)clines.size()) return;
    if (can_enter(clines[(size_t)r].code)) {
      D().chap.push_back(clines[(size_t)r].code);
      D().line = -1;
      D().closed.erase(chap());
      refresh(true);
    } else {
      bottom_tab = 1;
      lay();
    }
  }
  void edit_main(int r, int c, const std::string& v) {
    if (r < 0 || r >= (int)clines.size()) return;
    pb::Line l = clines[(size_t)r];
    std::string ch = chap(), err;
    double n = 0;
    bool isnum = pb::user_num(v, n);
    before();
    pb::Concept* x = B().ptr(l.code);
    pb::Concept* p = B().ptr(ch);
    if (!x || !p) return;
    switch (c) {
      case 1:
        if (!B().rename(l.code, v, err)) { D().undo.pop_back(); fail(err); refresh(false); return; }
        break;
      case 2: x->name = pb::trim(v); break;
      case 3: x->unit = pb::trim(v); break;
      case 4:
        if (!isnum) { D().undo.pop_back(); fail(tx::ERR_NUMBER); return; }
        p->kids[(size_t)r].qty = l.kind == pb::K_PCT ? n / 100 : n;
        break;
      case 5:
        if (!isnum) { D().undo.pop_back(); fail(tx::ERR_NUMBER); return; }
        x->price = n;
        break;
      case 7:
        if (pb::trim(v).empty()) { x->margin = -1; break; }
        if (!isnum) { D().undo.pop_back(); fail(tx::ERR_NUMBER); return; }
        if (pb::is_group(l.kind)) set_margin_under(l.code, n, 0);
        else x->margin = n;
        break;
      case 8:
        if (!isnum) { D().undo.pop_back(); fail(tx::ERR_NUMBER); return; }
        if (l.price > 0) x->margin = pb::round2((n / l.price - 1) * 100 * 10000) / 10000;
        break;
      case 10: x->bim = pb::trim(v); break;
      default: D().undo.pop_back(); return;
    }
    after(tx::MSG_CHANGED);
  }
  void set_margin_under(const std::string& code, double m, int depth) {
    const pb::Concept* x = B().get(code);
    if (!x || depth > 30) return;
    for (auto& k : x->kids) {
      pb::Kind kk = B().kind(k.code);
      if (pb::is_group(kk)) set_margin_under(k.code, m, depth + 1);
      else if (kk == pb::K_ITEM) B().ptr(k.code)->margin = m;
    }
  }
  std::vector<int> checked_lines() {
    std::vector<int> v;
    for (size_t i = 0; i < clines.size() && i < grid->data.size(); i++)
      if (grid->data[i].checked) v.push_back((int)i);
    if (v.empty() && D().line >= 0) v.push_back(D().line);
    return v;
  }

  // ---- abajo: mediciones, descomposición, propiedades BIM y texto
  void fill_bottom() {
    const pb::Budget& b = B();
    std::string it = sel_item(), ch = chap();
    // Dentro de una partida, abajo va la propia partida (en su capítulo).
    if (inside_item() && it == ch) ch = D().chap.size() >= 2 ? D().chap[D().chap.size() - 2] : b.root;
    const pb::Concept* x = it.empty() ? nullptr : b.get(it);
    pb::Line l;
    if (x) b.line_in(ch, it, l);
    pBottom->right = x ? it + "  ·  " + pb::fit(x->name, 380) + "  ·  " + pb::qty(l.qty) + " " + x->unit + " × " + pb::number(l.price) + " = " + pb::money(l.amount, b.currency) : "";
    pBottom->redraw();
    // Mediciones.
    {
      std::vector<pb::Col> cols = {{tx::COL_SPACE, 26, false, pb::E_TEXT}, {tx::COL_N, 8, true, pb::E_NUM},      {tx::COL_L, 9, true, pb::E_NUM},
                                   {tx::COL_W, 9, true, pb::E_NUM},        {tx::COL_H, 9, true, pb::E_NUM},      {tx::COL_FORMULA, 12, false, pb::E_TEXT},
                                   {tx::COL_PARTIAL, 11, true, pb::E_NONE}, {tx::COL_BIM, 12, false, pb::E_TEXT, true}};
      std::vector<pb::Row> rows;
      const pb::Measure* me = x ? b.measure(ch, it) : nullptr;
      if (me) {
        for (auto& ml : me->lines) {
          pb::Row r;
          if (ml.type == 1 || ml.type == 2) {
            r.cells = {ml.type == 1 ? tx::MT_PARTIAL : tx::MT_ACCUM, "", "", "", "", "", pb::qty(ml.partial), ""};
            r.muted = true;
            r.ro = {1, 2, 3, 4, 5, 7};
          } else {
            r.cells = {ml.comment, ml.f[0], ml.f[1], ml.f[2], ml.f[3], ml.formula, ml.has ? pb::qty(ml.partial) : "", ml.bim};
            for (int k = 1; k <= 4; k++) {
              double v;
              if (pb::num(r.cells[(size_t)k], v)) r.cells[(size_t)k] = pb::number(v, 2);
            }
          }
          rows.push_back(r);
        }
        pb::Row t;
        t.total = true;
        t.cells = {tx::MEAS_TOTAL, "", "", "", "", "", pb::qty(me->total), x ? x->unit : ""};
        rows.push_back(t);
      }
      meas->set(cols, rows, !x ? tx::PICK_ITEM : tx::NO_MEAS);
    }
    // Descomposición.
    {
      std::vector<pb::Col> cols = {{tx::COL_KIND, 9, false, pb::E_NONE},   {tx::COL_CODE, 10, false, pb::E_TEXT}, {tx::COL_NAME, 30, false, pb::E_TEXT},
                                   {tx::COL_UNIT, 6, false, pb::E_TEXT},   {tx::COL_YIELD, 10, true, pb::E_NUM},  {tx::COL_PRICE, 10, true, pb::E_NUM},
                                   {tx::COL_AMOUNT, 10, true, pb::E_NONE}, {tx::COL_SHARE, 8, true, pb::E_NONE}};
      bool apu = b.calc == 1;
      // El APU: con la cuadrilla y por grupos (materiales, mano de obra, equipo y herramienta…).
      if (apu)
        cols = {{tx::COL_KIND, 9, false, pb::E_NONE},  {tx::COL_CODE, 10, false, pb::E_TEXT},  {tx::COL_NAME, 27, false, pb::E_TEXT},
                {tx::COL_UNIT, 6, false, pb::E_TEXT},  {tx::COL_CREW, 8, true, pb::E_NUM},     {tx::COL_APU_QTY, 9, true, pb::E_NUM},
                {tx::COL_PRICE, 9, true, pb::E_NUM},   {tx::COL_AMOUNT, 9, true, pb::E_NONE}, {tx::COL_SHARE, 7, true, pb::E_NONE}};
      std::vector<pb::Row> rows;
      if (x) {
        auto ls = b.lines(it);
        double tot = 0;
        for (auto& dl : ls) tot += dl.amount;
        auto line_row = [&](size_t i) {
          const pb::Line& dl = ls[i];
          const pb::Concept* y = b.get(dl.code);
          pb::Row r;
          r.kind = dl.kind;
          r.badge = 0;
          r.tag = (int)i;
          bool pc = dl.kind == pb::K_PCT;
          std::string q = pc ? pb::number(dl.qty * 100, 2) + " %" : pb::qty(dl.qty), share = tot > 0 ? pb::number(dl.amount * 100 / tot, 1) + " %" : "";
          std::string unit = y ? (pc && y->pbase == 1 ? std::string(tx::PCT_LABOR) : y->unit) : "";
          if (apu) {
            double crew = i < x->kids.size() ? x->kids[i].crew : 0;
            bool crewable = dl.kind == pb::K_LABOR || dl.kind == pb::K_EQUIP;
            r.cells = {"", dl.code, y ? y->name : "", unit, crew > 0 ? pb::number(crew, 2) : "", q, pb::number(dl.price), pb::number(dl.amount), share};
            r.ro.clear();
            if (!crewable) r.ro.push_back(4);
            if (pc || (y && !y->kids.empty())) r.ro.push_back(6);
          } else {
            r.cells = {"", dl.code, y ? y->name : "", unit, q, pb::number(dl.price), pb::number(dl.amount), share};
            if (pc || (y && !y->kids.empty())) r.ro = {5};
          }
          rows.push_back(r);
        };
        if (apu) {
          for (int g = 0; g < pb::G_COUNT; g++) {
            double sub = 0;
            bool any = false;
            for (size_t i = 0; i < ls.size(); i++) {
              if (b.apu_group(ls[i]) != g) continue;
              if (!any) {
                pb::Row h;
                h.bold = true;
                h.muted = true;
                h.cells = {"", "", pb::upper(pb::group_name(g)), "", "", "", "", "", ""};
                h.ro = {1, 2, 3, 4, 5, 6};
                rows.push_back(h);
              }
              any = true;
              line_row(i);
              sub += ls[i].amount;
            }
            if (any) {
              pb::Row s;
              s.muted = true;
              s.cells = {"", "", pb::fmt(tx::RP_SUBTOTAL, {pb::group_name(g)}), "", "", "", "", pb::number(pb::round2(sub)), tot > 0 ? pb::number(sub * 100 / tot, 1) + " %" : ""};
              s.ro = {1, 2, 3, 4, 5, 6};
              rows.push_back(s);
            }
          }
        } else
          for (size_t i = 0; i < ls.size(); i++) line_row(i);
        if (!ls.empty()) {
          pb::Row t;
          t.total = true;
          if (apu) {
            t.cells = {"", "", tx::DIRECT_COST, x->unit, "", x->rend > 0 ? pb::fmt(tx::YIELD_SHORT, {pb::number(x->rend, 2)}) : "", "", pb::number(pb::round2(tot)), "100 %"};
            rows.push_back(t);
            pb::Row u;
            u.total = true;
            double ind = pb::round2(tot * b.indirect());
            u.cells = {"", "", pb::fmt(tx::RP_IND_APU, {pb::number(b.indirect() * 100, 2)}) + " → " + tx::RP_UNIT_PRICE, x->unit, "", "", "",
                       pb::number(pb::round2(pb::round2(tot) + ind)), ""};
            rows.push_back(u);
          } else {
            t.cells = {"", "", tx::DIRECT_COST, x->unit, "", "", pb::number(pb::round2(tot)), "100 %"};
            rows.push_back(t);
          }
        }
      }
      decomp->set(cols, rows, !x ? tx::PICK_ITEM : tx::NO_DECOMP);
    }
    // Propiedades BIM.
    {
      std::vector<pb::Col> cols = {{tx::COL_PROP, 30, false, pb::E_NONE}, {tx::COL_VALUE, 70, false, pb::E_TEXT}};
      std::vector<pb::Row> rows;
      std::string code = x ? it : sel_code();
      const pb::Concept* y = code.empty() ? b.get(ch) : b.get(code);
      if (code.empty()) code = ch;
      if (y) {
        auto ids = bim_ids(ch, code);
        std::string all;
        for (auto& i : ids) all += (all.empty() ? "" : ", ") + i;
        auto row = [&](const char* k, const std::string& v, bool ed) {
          pb::Row r;
          r.cells = {k, v};
          if (!ed) r.ro = {1};
          rows.push_back(r);
        };
        row(tx::PR_CODE, code, true);
        row(tx::PR_NAME, y->name, true);
        row(tx::PR_KIND, pb::kind_name(y->kind), false);
        row(tx::PR_UNIT, y->unit, !pb::is_group(y->kind));
        row(tx::PR_IFC, y->bim, true);
        row(tx::PR_LINKED, all.empty() ? "—" : all, false);
        row(tx::PR_MARGIN, y->kind == pb::K_ITEM ? (y->margin < 0 ? pb::fmt(tx::PR_DEFAULT, {pb::pct(b.margin)}) : pb::pct(y->margin)) : "—", y->kind == pb::K_ITEM);
        row(tx::PR_COST, pb::money(b.unit(code), b.currency), false);
        row(tx::PR_PARENTS, std::to_string(b.parents(code).size()), false);
        if (y->kind == pb::K_ITEM) row(tx::PR_YIELD, y->rend > 0 ? pb::number(y->rend, 2) + " " + y->unit + tx::PER_DAY : "", true);
      }
      props->set(cols, rows, tx::PICK_ITEM);
    }
    // Texto.
    filling = true;
    const pb::Concept* tc = x ? x : b.get(sel_code().empty() ? ch : sel_code());
    char* raw = tbuf->text();
    std::string cur_text = raw ? raw : "";
    free(raw);
    if (cur_text != (tc ? tc->text : "")) tbuf->text(tc ? tc->text.c_str() : "");
    filling = false;
    text_snap = false;
    // Imágenes: las fotos y planos del concepto.
    pics_code = tc ? text_code() : "";
    pics->files.clear();
    pics->names.clear();
    if (tc)
      for (auto& g : tc->pics) {
        pics->files.push_back(pic_path(g));
        pics->names.push_back(pb::base_name(g));
      }
    if (pics->cur >= (int)pics->files.size()) pics->cur = (int)pics->files.size() - 1;
    pics->redraw();
  }
  // Dónde está una foto: tal cual o, si la obra se movió (o vino de un BC3), junto a ella.
  std::string pic_path(const std::string& g) {
    if (pb::file_exists(g) || D().path.empty()) return g;
    std::string dir = D().path.substr(0, D().path.find_last_of("/\\") + 1);
    std::string beside = dir + pb::base_name(g);
    return pb::file_exists(beside) ? beside : g;
  }
  void del_pic(int i) {
    pb::Concept* x = B().ptr(pics_code);
    if (!x || i < 0 || i >= (int)x->pics.size()) return;
    before();
    B().ptr(pics_code)->pics.erase(B().ptr(pics_code)->pics.begin() + i);
    after(tx::MSG_PIC_REMOVED);
  }
  std::string text_code() {
    std::string it = sel_item();
    return !it.empty() ? it : !sel_code().empty() ? sel_code() : chap();
  }
  void text_changed() {
    if (filling || !has_doc()) return;
    pb::Concept* x = B().ptr(text_code());
    if (!x) return;
    if (!text_snap) {
      before();
      text_snap = true;
    }
    char* s = tbuf->text();
    x->text = s;
    free(s);
    if (!D().dirty) {
      D().dirty = true;
      doctabs->dirty[(size_t)cur] = true;
      doctabs->redraw();
    }
  }
  void edit_meas(int r, int c, const std::string& v) {
    std::string it = sel_item(), ch = chap();
    auto mi = B().m.find(pb::Budget::mkey(ch, it));
    if (it.empty() || mi == B().m.end() || r < 0 || r >= (int)mi->second.lines.size()) return;
    double n = 0;
    if (c >= 1 && c <= 4 && !pb::trim(v).empty() && !pb::user_num(v, n)) { fail(tx::ERR_NUMBER); return; }
    if (c == 5 && !pb::trim(v).empty()) {
      double vars[4] = {1, 0, 0, 0}, out;
      if (!pb::eval(v, vars, out)) { fail(pb::fmt(tx::ERR_FORMULA, {v})); return; }
    }
    before();
    pb::MLine& l = B().m[pb::Budget::mkey(ch, it)].lines[(size_t)r];
    if (c == 0) l.comment = pb::trim(v);
    else if (c >= 1 && c <= 4) l.f[c - 1] = pb::trim(v).empty() ? "" : pb::plain(n, 4);
    else if (c == 5) l.formula = pb::trim(v);
    else if (c == 7) l.bim = pb::trim(v);
    B().measured(ch, it);
    after(tx::MSG_MEASURED);
  }
  void add_meas(int type) {
    std::string it = sel_item(), ch = chap();
    if (it.empty()) { fail(tx::PICK_ITEM); return; }
    before();
    pb::Line l;
    B().line_in(ch, it, l);
    auto& me = B().m[pb::Budget::mkey(ch, it)];
    pb::MLine nl;
    nl.type = type;
    // La primera línea guarda la cantidad que ya tenía la partida.
    if (type == 0) {
      nl.comment = me.lines.empty() ? tx::MEAS_FIRST : "";
      nl.f[0] = me.lines.empty() ? pb::plain(l.qty, 4) : "1";
    }
    int at = meas->cur_r >= 0 && meas->cur_r < (int)me.lines.size() ? meas->cur_r + 1 : (int)me.lines.size();
    me.lines.insert(me.lines.begin() + at, nl);
    B().measured(ch, it);
    bottom_tab = 0;
    meas->cur_r = at;
    after(tx::MSG_MEASURED);
    if (type == 0) { meas->select(at, false); meas->cur_c = 0; meas->start(at, 0); }
  }
  void del_meas() {
    std::string it = sel_item(), ch = chap();
    auto mi = B().m.find(pb::Budget::mkey(ch, it));
    int r = meas->cur_r;
    if (it.empty() || mi == B().m.end() || r < 0 || r >= (int)mi->second.lines.size()) return;
    before();
    auto& lines = B().m[pb::Budget::mkey(ch, it)].lines;
    lines.erase(lines.begin() + r);
    B().measured(ch, it);
    after(tx::MSG_DELETED);
  }
  void edit_decomp(int r, int c, const std::string& v) {
    std::string it = sel_item(), err;
    pb::Concept* x = it.empty() ? nullptr : B().ptr(it);
    r = decomp_kid(r);
    if (!x || r < 0 || r >= (int)x->kids.size()) return;
    std::string code = x->kids[(size_t)r].code;
    // En el APU la columna 4 es la cuadrilla y las de después van una más allá.
    if (B().calc == 1) {
      if (c == 4) {
        double n = 0;
        if (pb::trim(v).empty()) n = 0;
        else if (!pb::user_num(v, n) || n < 0) { fail(tx::ERR_NUMBER); return; }
        before();
        B().ptr(it)->kids[(size_t)r].crew = n;
        B().apu_apply(it);
        after(B().ptr(it)->rend > 0 || n == 0 ? std::string(tx::MSG_CHANGED) : std::string(tx::MSG_NEED_YIELD));
        return;
      }
      if (c > 4) c--;
    }
    double n = 0;
    if ((c == 4 || c == 5) && !pb::user_num(v, n)) { fail(tx::ERR_NUMBER); return; }
    before();
    x = B().ptr(it);
    pb::Concept* y = B().ptr(code);
    if (!y) return;
    switch (c) {
      case 1:
        if (!B().rename(code, v, err)) { D().undo.pop_back(); fail(err); refresh(false); return; }
        break;
      case 2: y->name = pb::trim(v); break;
      case 3: y->unit = pb::trim(v); break;
      case 4:
        x->kids[(size_t)r].qty = y->kind == pb::K_PCT ? n / 100 : n;
        x->kids[(size_t)r].crew = 0;   // la cantidad escrita a mano manda
        break;
      case 5: y->price = n; break;
      default: D().undo.pop_back(); return;
    }
    after(c == 5 ? pb::fmt(tx::MSG_PRICE, {code}) : std::string(tx::MSG_CHANGED));
  }
  void delete_decomp() {
    std::string it = sel_item();
    int r = decomp_kid(decomp->cur_r);
    const pb::Concept* x = it.empty() ? nullptr : B().get(it);
    if (!x || r < 0 || r >= (int)x->kids.size()) return;
    before();
    B().remove_child(it, r);
    after(tx::MSG_DELETED);
  }
  void edit_props(int r, int, const std::string& v) {
    std::string it = sel_item();
    std::string code = !it.empty() ? it : !sel_code().empty() ? sel_code() : chap(), err;
    before();
    pb::Concept* y = B().ptr(code);
    if (!y) return;
    double n;
    switch (r) {
      case 0:
        if (!B().rename(code, v, err)) { D().undo.pop_back(); fail(err); refresh(false); return; }
        break;
      case 1: y->name = pb::trim(v); break;
      case 3: y->unit = pb::trim(v); break;
      case 4: y->bim = pb::trim(v); break;
      case 9:
        if (y->kind != pb::K_ITEM) { D().undo.pop_back(); return; }
        // Solo el número del principio («20 m3/jornada» → 20).
        if (pb::trim(v).empty()) y->rend = 0;
        else if (pb::user_num(pb::trim(v).substr(0, pb::trim(v).find(' ')), n) && n > 0) y->rend = n;
        else { D().undo.pop_back(); fail(tx::ERR_NUMBER); return; }
        B().apu_apply(code);
        break;
      case 6:
        if (pb::trim(v).empty()) y->margin = -1;
        else if (pb::user_num(v, n)) y->margin = n;
        else { D().undo.pop_back(); fail(tx::ERR_NUMBER); return; }
        break;
      default: D().undo.pop_back(); return;
    }
    after(tx::MSG_CHANGED);
  }

  // ---- a la derecha: el visor BIM y los costes
  void fill_right() {
    const pb::Budget& b = B();
    std::string ch = chap(), code = sel_code();
    pb::BimFocus f;
    if (!code.empty()) {
      const pb::Concept* x = b.get(code);
      f.title = code + "  " + (x ? x->name : "");
      f.ids = bim_ids(ch, code);
      if (x) pb::bim_words(x->name, f);
      if (const pb::Measure* me = b.measure(ch, code))
        for (auto& l : me->lines) pb::bim_words(l.comment, f);
      for (auto& p : D().chap)
        if (const pb::Concept* c = b.get(p)) pb::bim_words(c->name, f);
      // Un subcapítulo: lo que miden sus partidas.
      if (x && pb::is_group(x->kind))
        for (auto& k : x->kids) {
          if (const pb::Concept* y = b.get(k.code)) pb::bim_words(y->name, f);
          for (auto& i : bim_ids(code, k.code)) f.ids.push_back(i);
        }
    } else if (ch != b.root) {
      const pb::Concept* c = b.get(ch);
      f.title = pb::Budget::bare(ch) + "  " + (c ? c->name : "");
      if (c) pb::bim_words(c->name, f);
      if (c)
        for (auto& k : c->kids)
          for (auto& i : bim_ids(ch, k.code)) f.ids.push_back(i);
    }
    if (f.ids.size() > 12) f.ids.resize(12);
    bim->f = f;
    bim->redraw();
    pRight->title = tx::P_BIM;
    // Costes de la línea elegida (o del capítulo).
    pb::CostData d;
    d.cur = b.currency;
    std::string target = code.empty() ? ch : code;
    const pb::Concept* x = b.get(target);
    if (x) {
      d.empty = false;
      d.code = pb::Budget::bare(target);
      d.title = x->name;
      double mult = 1;
      pb::Line l;
      if (!code.empty() && b.line_in(ch, code, l)) {
        mult = l.qty;
        d.cost = l.amount;
        d.sale = l.sale;
      } else {
        d.cost = b.total(target);
        d.sale = b.sale_total(target);
      }
      if (!code.empty() && !pb::is_group(x->kind)) b.explode(target, mult, d.acc, d.hours);
      else b.breakdown(target, mult, d.acc, d.hours);
    }
    cost->d = d;
    cost->redraw();
  }

  // ---- el banco de precios: todos los recursos, cuánto se usan y su precio
  void fill_bank() {
    const pb::Budget& b = B();
    std::map<std::string, pb::Use> u;
    b.uses(b.root, 1, u, "");
    pb::Kind want[6] = {pb::K_COUNT, pb::K_MATERIAL, pb::K_LABOR, pb::K_EQUIP, pb::K_SUB, pb::K_OTHER};
    bank_codes.clear();
    for (int k : {pb::K_MATERIAL, pb::K_LABOR, pb::K_EQUIP, pb::K_SUB, pb::K_OTHER})
      for (auto& code : b.order) {
        const pb::Concept* x = b.get(code);
        if (!x || x->kind != k || !x->kids.empty()) continue;
        if (want[bank_filter] != pb::K_COUNT && x->kind != want[bank_filter]) continue;
        bank_codes.push_back(code);
      }
    std::vector<pb::Col> cols = {{tx::COL_KIND, 9, false, pb::E_NONE}, {tx::COL_CODE, 9, false, pb::E_TEXT}, {tx::COL_NAME, 32, false, pb::E_TEXT},
                                 {tx::COL_UNIT, 5, false, pb::E_TEXT}, {tx::COL_PRICE, 9, true, pb::E_NUM}, {tx::COL_USES, 7, true, pb::E_NONE},
                                 {tx::COL_TOTALQ, 11, true, pb::E_NONE}, {tx::COL_TOTALA, 12, true, pb::E_NONE}};
    std::vector<pb::Row> rows;
    double tot = 0;
    for (auto& code : bank_codes) {
      const pb::Concept* x = b.get(code);
      pb::Row r;
      r.kind = x->kind;
      r.badge = 0;
      auto it = u.find(code);
      double q = it == u.end() ? 0 : it->second.qty, a = it == u.end() ? 0 : it->second.amount;
      tot += a;
      r.cells = {"", code, x->name, x->unit, pb::number(x->price), std::to_string(it == u.end() ? 0 : it->second.items.size()), pb::qty(pb::round2(q * 1000) / 1000),
                 pb::number(a)};
      r.muted = it == u.end();
      rows.push_back(r);
    }
    if (!rows.empty()) {
      pb::Row t;
      t.total = true;
      t.cells = {"", "", pb::fmt(tx::BANK_TOTAL, {std::to_string(bank_codes.size())}), "", "", "", "", pb::number(tot)};
      rows.push_back(t);
    }
    chips->cur = bank_filter;
    bank->set(cols, rows, tx::BANK_EMPTY);
    pBank->right = tx::BANK_HINT;
    pBank->redraw();
  }
  void edit_bank(int r, int c, const std::string& v) {
    if (r < 0 || r >= (int)bank_codes.size()) return;
    std::string code = bank_codes[(size_t)r], err;
    double n = 0;
    if (c == 4 && !pb::user_num(v, n)) { fail(tx::ERR_NUMBER); return; }
    before();
    pb::Concept* x = B().ptr(code);
    if (!x) return;
    if (c == 1) {
      if (!B().rename(code, v, err)) { D().undo.pop_back(); fail(err); refresh(false); return; }
    } else if (c == 2) x->name = pb::trim(v);
    else if (c == 3) x->unit = pb::trim(v);
    else if (c == 4) x->price = n;
    else { D().undo.pop_back(); return; }
    after(c == 4 ? pb::fmt(tx::MSG_PRICE, {code}) : std::string(tx::MSG_CHANGED));
  }
  void delete_resource() {
    int r = bank->cur_r;
    if (r < 0 || r >= (int)bank_codes.size()) return;
    std::string code = bank_codes[(size_t)r];
    auto ps = B().parents(code);
    if (!ps.empty()) { fail(pb::fmt(tx::ERR_IN_USE, {code, std::to_string(ps.size())})); return; }
    before();
    B().c.erase(code);
    B().order.erase(std::find(B().order.begin(), B().order.end(), code));
    after(tx::MSG_DELETED);
  }

  // ---- la vista comparativa: copiar partidas de un presupuesto a otro (arrastrando)
  void build_nodes(const pb::Budget& b, const std::string& code, std::vector<std::string> path, std::vector<Node>& out, const std::set<std::string>& closed, int depth) {
    const pb::Concept* x = b.get(code);
    if (!x || depth > 30) return;
    for (size_t i = 0; i < x->kids.size(); i++) {
      Node n;
      n.path = path;
      n.parent = code;
      n.idx = (int)i;
      n.code = x->kids[i].code;
      n.kind = b.kind(n.code);
      if (!pb::is_group(n.kind) && n.kind != pb::K_ITEM) continue;
      out.push_back(n);
      if (pb::is_group(n.kind) && !closed.count(n.code)) {
        auto p2 = path;
        p2.push_back(n.code);
        build_nodes(b, n.code, p2, out, closed, depth + 1);
      }
    }
  }
  std::vector<pb::Row> node_rows(const pb::Budget& b, const std::vector<Node>& nodes, const std::set<std::string>& closed, double& ta, double& ts) {
    std::vector<pb::Row> rows;
    ta = b.total(b.root);
    ts = b.sale_total(b.root);
    for (auto& n : nodes) {
      pb::Line l;
      b.line_in(n.parent, n.code, l);
      const pb::Concept* x = b.get(n.code);
      pb::Row r;
      r.kind = n.kind;
      r.badge = 0;
      r.indent = (int)n.path.size();
      r.expander = pb::is_group(n.kind) ? (closed.count(n.code) ? 0 : 1) : -1;
      r.bold = pb::is_group(n.kind);
      r.lock = true;
      std::string name = (pb::is_group(n.kind) ? "[" + pb::Budget::bare(n.code) + "] " : "") + (x ? x->name : "");
      r.cells = {"", pb::is_group(n.kind) ? "" : n.code, name, pb::qty(l.qty), pb::number(l.price), pb::number(l.amount), pb::pct(l.margin), pb::number(l.sprice), pb::number(l.sale)};
      rows.push_back(r);
    }
    pb::Row t;
    t.total = true;
    t.cells = {"", "", tx::TOTAL, "", "", pb::number(ta), "", "", pb::number(ts)};
    rows.push_back(t);
    return rows;
  }
  void fill_compare() {
    if (cmp_src < 0 || cmp_src >= (int)docs.size() || cmp_src == cur) {
      cmp_src = -1;
      for (int i = 0; i < (int)docs.size(); i++)
        if (i != cur) { cmp_src = i; break; }
    }
    if (cmp_src < 0) { mode = M_BUDGET; return; }
    const pb::Budget& a = docs[(size_t)cmp_src]->b;
    const pb::Budget& b = B();
    std::vector<pb::Col> cols = {{tx::COL_CONCEPT, 9, false, pb::E_NONE}, {tx::COL_CODE, 10, false, pb::E_NONE}, {tx::COL_NAME, 28, false, pb::E_NONE},
                                 {tx::COL_QTY, 9, true, pb::E_NONE},      {tx::COL_COST, 9, true, pb::E_NONE},   {tx::COL_AMOUNT, 10, true, pb::E_NONE},
                                 {tx::COL_MARGIN, 7, true, pb::E_NONE},    {tx::COL_PRICE, 9, true, pb::E_NONE},  {tx::COL_SALE, 10, true, pb::E_NONE}};
    // Media pantalla por presupuesto: lo justo para copiar (cantidad, coste y venta).
    for (int c : {4, 6, 7}) cols[(size_t)c].hidden = true;
    nodesA.clear();
    nodesB.clear();
    build_nodes(a, a.root, {}, nodesA, cmp_closedA, 0);
    build_nodes(b, b.root, {}, nodesB, cmp_closedB, 0);
    double ta, ts;
    std::vector<bool> keep;
    for (auto& r : cmpA->data) keep.push_back(r.checked);
    auto ra = node_rows(a, nodesA, cmp_closedA, ta, ts);
    for (size_t i = 0; i < ra.size() && i < keep.size() && keep.size() == ra.size(); i++) ra[i].checked = keep[i];
    cmpA->set(cols, ra, "");
    auto rb = node_rows(b, nodesB, cmp_closedB, ta, ts);
    cmpB->set(cols, rb, "");
    pCmpA->title = pb::fmt(tx::CMP_SOURCE, {docs[(size_t)cmp_src]->name});
    pCmpB->title = pb::fmt(tx::CMP_TARGET, {D().name});
    pCmpA->right = tx::CMP_HINT;
    pCmpA->redraw();
    pCmpB->redraw();
  }
  void cmp_toggle(bool a, int r) {
    auto& nodes = a ? nodesA : nodesB;
    auto& closed = a ? cmp_closedA : cmp_closedB;
    if (r < 0 || r >= (int)nodes.size()) return;
    const std::string& c = nodes[(size_t)r].code;
    if (closed.count(c)) closed.erase(c);
    else closed.insert(c);
    fill_compare();
  }
  // Copia las filas marcadas (o la elegida) del origen al destino, delante o dentro de la fila «target».
  int copy_rows(int target) {
    if (cmp_src < 0) return 0;
    const pb::Budget& a = docs[(size_t)cmp_src]->b;
    std::vector<int> pick;
    for (size_t i = 0; i < nodesA.size() && i < cmpA->data.size(); i++)
      if (cmpA->data[i].checked) pick.push_back((int)i);
    if (pick.empty() && cmpA->cur_r >= 0 && cmpA->cur_r < (int)nodesA.size()) pick.push_back(cmpA->cur_r);
    if (pick.empty()) { fail(tx::CMP_NOTHING); return 0; }
    // Una fila marcada dentro de un capítulo también marcado va con él.
    pb::Clip all;
    for (int i : pick) {
      const Node& n = nodesA[(size_t)i];
      bool inside = false;
      for (int j : pick)
        if (j != i && std::find(n.path.begin(), n.path.end(), nodesA[(size_t)j].code) != n.path.end()) inside = true;
      if (inside) continue;
      pb::Clip c = pb::copy(a, n.parent, {n.idx});
      for (auto& [k, v] : c.c)
        if (!all.c.count(k)) { all.c[k] = v; all.order.push_back(k); }
      for (auto& [k, v] : c.m) all.m[k] = v;
      for (auto& t : c.top) all.top.push_back(t);
    }
    std::string parent = B().root;
    int at = -1;
    if (target >= 0 && target < (int)nodesB.size()) {
      const Node& n = nodesB[(size_t)target];
      if (pb::is_group(n.kind)) parent = n.code;
      else { parent = n.parent; at = n.idx + 1; }
    }
    before();
    std::string err;
    int done = pb::paste(B(), all, parent, at, err);
    if (!done) { D().undo.pop_back(); fail(err); return 0; }
    cmp_closedB.erase(parent);
    for (auto& r : cmpA->data) r.checked = false;
    after(pb::fmt(tx::CMP_DONE, {std::to_string(done), pb::Budget::bare(parent)}));
    return done;
  }
  void cmp_drag(int phase, int x, int y) {
    if (phase == 0) {
      int n = 0;
      for (auto& r : cmpA->data) n += r.checked ? 1 : 0;
      if (!n) n = 1;
      ghost->text = pb::fmt(tx::DRAG_N, {std::to_string(n)});
      ghost->show_at(x, y);
      return;
    }
    if (phase == 1) {
      ghost->show_at(x, y);
      int r = cmpB->row_at(x, y);
      if (r >= (int)nodesB.size()) r = -1;
      if (r != cmpB->drop_r) { cmpB->drop_r = r; cmpB->redraw(); }
      return;
    }
    ghost->hide();
    int r = cmpB->row_at(x, y);
    bool inside = x >= cmpB->x() && x < cmpB->x() + cmpB->w() && y >= cmpB->y() && y < cmpB->y() + cmpB->h();
    cmpB->drop_r = -1;
    redraw();
    if (inside) copy_rows(r >= (int)nodesB.size() ? -1 : r);
  }

  // ---- crear capítulos, partidas y recursos
  void new_chapter(bool sub) {
    std::string row = sel_code();
    bool into_row = sub && !row.empty() && pb::is_group(B().kind(row));
    std::vector<std::string> path = group_path();
    if (inside_item()) into_row = false;
    if (into_row) path.push_back(row);
    else if (!sub && !path.empty()) path.pop_back();
    std::string parent = path.empty() ? B().root : path.back();
    before();
    std::string code = B().chapter_code(parent);
    B().create(pb::K_CHAPTER, code, tx::NEW_CHAPTER, "");
    B().insert_child(parent, {code, 1});
    // Entrar en el capítulo nuevo.
    path.push_back(code);
    D().chap = path;
    D().line = -1;
    after(pb::fmt(tx::MSG_NEW_CHAPTER, {code}));
  }
  void new_item() {
    if (inside_item()) {   // una partida nueva va en el capítulo, no dentro de otra partida
      D().chap = group_path();
      fix_selection();
      D().line = -1;
    }
    std::string parent = chap();
    before();
    std::string code = B().item_code(parent);
    B().create(pb::K_ITEM, code, tx::NEW_ITEM, "ud");
    int at = D().line >= 0 ? D().line + 1 : -1;
    B().insert_child(parent, {code, 1}, at);
    after(pb::fmt(tx::MSG_NEW_ITEM, {code}));
    int idx = at < 0 ? (int)clines.size() - 1 : at;
    D().line = idx;
    grid->select(idx, false);
    fill_bottom();
    fill_right();
    grid->cur_c = 2;
    if (live) grid->start(idx, 2);
  }
  void new_resource(pb::Kind k) {
    const char* names[pb::K_COUNT] = {"", "", "", tx::NEW_MATERIAL, tx::NEW_LABOR, tx::NEW_EQUIP, tx::NEW_SUB, tx::NEW_PCT, ""};
    const char* units[pb::K_COUNT] = {"", "", "", "ud", "h", "h", "ud", "%", ""};
    if (mode == M_BANK) {
      if (k == pb::K_PCT) return;
      before();
      std::string code = B().resource_code(k);
      B().create(k, code, names[k], units[k]);
      bank_filter = 0;
      after(pb::fmt(tx::MSG_NEW_RES, {code}));
      int r = (int)(std::find(bank_codes.begin(), bank_codes.end(), code) - bank_codes.begin());
      bank->select(r, false);
      bank->cur_c = 2;
      if (live) bank->start(r, 2);
      return;
    }
    std::string it = sel_item();
    if (it.empty()) { fail(tx::PICK_ITEM); return; }
    before();
    std::string code = B().resource_code(k);
    B().create(k, code, names[k], units[k]);
    B().insert_child(it, {code, k == pb::K_PCT ? 0.02 : 1});
    bottom_tab = 1;
    after(pb::fmt(tx::MSG_NEW_RES, {code}));
    int r = decomp_row((int)B().get(it)->kids.size() - 1);
    decomp->select(r, false);
    decomp->cur_c = 2;
    if (live && k != pb::K_PCT) decomp->start(r, 2);
  }
  // La herramienta menor: un % sobre la mano de obra de la partida (5 % de entrada).
  void new_tools() {
    std::string it = sel_item();
    if (it.empty()) { fail(tx::PICK_ITEM); return; }
    before();
    std::string code;
    for (auto& [k, x] : B().c)
      if (x.kind == pb::K_PCT && x.pbase == 1) { code = k; break; }
    if (code.empty()) {
      code = B().c.count("%HM") ? B().resource_code(pb::K_PCT) : "%HM";
      B().create(pb::K_PCT, code, tx::NEW_TOOLS, "%").pbase = 1;
    }
    B().insert_child(it, {code, 0.05});
    bottom_tab = 1;
    after(pb::fmt(tx::MSG_NEW_RES, {code}));
  }
  // En el APU la descomposición va por grupos: la fila de cada línea y la línea de cada fila.
  int decomp_kid(int r) { return r >= 0 && r < (int)decomp->data.size() ? decomp->data[(size_t)r].tag : -1; }
  int decomp_row(int kid) {
    for (size_t r = 0; r < decomp->data.size(); r++)
      if (decomp->data[r].tag == kid) return (int)r;
    return kid;
  }
  bool add_existing(const std::string& code, double q = 1) {
    std::string it = sel_item();
    if (it.empty() || !B().get(code)) return false;
    before();
    B().insert_child(it, {code, q});
    bottom_tab = 1;
    after(pb::fmt(tx::MSG_ADDED, {code, it}));
    return true;
  }
  // Elegir un recurso del banco de precios (una ventana pequeña con buscador).
  void pick_from_bank() {
    if (sel_item().empty()) { fail(tx::PICK_ITEM); return; }
    std::vector<std::string> codes;
    for (auto& code : B().order) {
      const pb::Concept* x = B().get(code);
      if (x && pb::is_resource(x->kind) && x->kids.empty()) codes.push_back(code);
    }
    Fl_Double_Window win(640, 470, tx::PICK_TITLE);
    win.set_modal();
    win.color(pb::T().card);
    Fl_Input q(16, 16, 608, 30);
    q.box(FL_BORDER_BOX);
    q.color(pb::T().input);
    q.textcolor(pb::T().ink);
    q.when(FL_WHEN_CHANGED);
    pb::Grid g(16, 56, 608, 350);
    g.theme();
    Fl_Button ok(484, 422, 140, 32, tx::BTN_ADD), cancel(334, 422, 140, 32, tx::BTN_CANCEL);
    ok.color(pb::T().accent);
    ok.labelcolor(FL_WHITE);
    ok.box(FL_FLAT_BOX);
    cancel.box(FL_FLAT_BOX);
    cancel.color(pb::T().hover);
    cancel.labelcolor(pb::T().ink);
    win.end();
    std::vector<std::string> shown;
    std::string chosen;
    auto fill = [&]() {
      std::string f = pb::fold(q.value());
      shown.clear();
      std::vector<pb::Row> rows;
      for (auto& code : codes) {
        const pb::Concept* x = B().get(code);
        if (!f.empty() && pb::fold(code).find(f) == std::string::npos && pb::fold(x->name).find(f) == std::string::npos) continue;
        pb::Row r;
        r.kind = x->kind;
        r.badge = 0;
        r.cells = {"", code, x->name, x->unit, pb::number(x->price)};
        shown.push_back(code);
        rows.push_back(r);
      }
      g.cur_r = rows.empty() ? -1 : 0;
      g.set({{tx::COL_KIND, 9, false, pb::E_NONE}, {tx::COL_CODE, 10, false, pb::E_NONE}, {tx::COL_NAME, 40, false, pb::E_NONE}, {tx::COL_UNIT, 6, false, pb::E_NONE}, {tx::COL_PRICE, 10, true, pb::E_NONE}},
            rows, tx::BANK_EMPTY);
    };
    fill();
    struct Ctx {
      std::function<void()> fill, done;
      Fl_Window* w;
    } ctx;
    ctx.fill = fill;
    ctx.w = &win;
    ctx.done = [&]() {
      if (g.cur_r >= 0 && g.cur_r < (int)shown.size()) chosen = shown[(size_t)g.cur_r];
      win.hide();
    };
    q.callback([](Fl_Widget*, void* c) { ((Ctx*)c)->fill(); }, &ctx);
    g.on_activate = [&](int) { ctx.done(); };
    ok.callback([](Fl_Widget*, void* c) { ((Ctx*)c)->done(); }, &ctx);
    cancel.callback([](Fl_Widget*, void* c) { ((Ctx*)c)->w->hide(); }, &ctx);
    win.show();
    q.take_focus();
    while (win.shown()) Fl::wait();
    if (!chosen.empty()) add_existing(chosen);
  }

  // ---- un formulario sencillo (datos de la obra, ajustar precios)
  struct Field {
    const char* label;
    std::string value;
    int kind = 0;   // 0 texto, 1 casilla, 2 lista (las opciones van en value separadas por |, la elegida en sel)
    int sel = 0;
  };
  bool form(const char* title, std::vector<Field>& fields) {
    int H = 70 + (int)fields.size() * 40;
    Fl_Double_Window win(470, H, title);
    win.set_modal();
    win.color(pb::T().card);
    std::vector<Fl_Widget*> ws;
    int y = 18;
    for (auto& f : fields) {
      if (f.kind == 1) {
        auto* c = new Fl_Check_Button(200, y, 250, 28, f.label);
        c->labelcolor(pb::T().ink);
        c->value(f.value == "1");
        ws.push_back(c);
      } else {
        auto* l = new Fl_Box(16, y, 176, 28, f.label);
        l->align(FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
        l->labelcolor(pb::T().ink2);
        l->labelsize(13);
        if (f.kind == 2) {
          auto* ch = new Fl_Choice(200, y, 250, 28);
          for (auto& o : pb::split(f.value, '|')) ch->add(o.c_str());
          ch->value(f.sel);
          ch->color(pb::T().input);
          ch->textcolor(pb::T().ink);
          ws.push_back(ch);
        } else {
          auto* in = f.kind == 3 ? new Fl_Secret_Input(200, y, 250, 28) : new Fl_Input(200, y, 250, 28);
          in->value(f.value.c_str());
          in->box(FL_BORDER_BOX);
          in->color(pb::T().input);
          in->textcolor(pb::T().ink);
          ws.push_back(in);
        }
      }
      y += 40;
    }
    Fl_Button ok(310, H - 46, 140, 32, tx::BTN_OK), cancel(160, H - 46, 140, 32, tx::BTN_CANCEL);
    ok.box(FL_FLAT_BOX);
    ok.color(pb::T().accent);
    ok.labelcolor(FL_WHITE);
    cancel.box(FL_FLAT_BOX);
    cancel.color(pb::T().hover);
    cancel.labelcolor(pb::T().ink);
    win.end();
    bool accepted = false;
    struct Ctx {
      bool* a;
      Fl_Window* w;
    } ctx{&accepted, &win};
    ok.callback([](Fl_Widget*, void* c) { *((Ctx*)c)->a = true; ((Ctx*)c)->w->hide(); }, &ctx);
    cancel.callback([](Fl_Widget*, void* c) { ((Ctx*)c)->w->hide(); }, &ctx);
    win.show();
    while (win.shown()) Fl::wait();
    if (!accepted) return false;
    for (size_t i = 0; i < fields.size(); i++) {
      if (fields[i].kind == 1) fields[i].value = ((Fl_Check_Button*)ws[i])->value() ? "1" : "0";
      else if (fields[i].kind == 2) fields[i].sel = ((Fl_Choice*)ws[i])->value();
      else fields[i].value = ((Fl_Input*)ws[i])->value();
    }
    return true;
  }
  bool apply_settings(const std::string& name, const std::string& owner, const std::string& cur_s, const std::string& margin, const std::string& ci,
                      const std::string& gg, const std::string& bi, const std::string& iva, bool all, int calc = -1, const std::string& adm = "",
                      const std::string& imp = "", const std::string& uti = "", int iva_u = -1) {
    double v[8];
    const std::string* s[8] = {&margin, &ci, &gg, &bi, &iva, &adm, &imp, &uti};
    for (int i = 0; i < 8; i++)
      if (i >= 5 && s[i]->empty()) v[i] = -1;
      else if (!pb::user_num(*s[i], v[i])) { fail(tx::ERR_NUMBER); return false; }
    before();
    pb::Budget& b = B();
    if (pb::Concept* r = b.ptr(b.root)) r->name = pb::trim(name);
    b.owner = pb::trim(owner);
    b.currency = pb::upper(pb::trim(cur_s)).empty() ? "EUR" : pb::upper(pb::trim(cur_s));
    b.margin = v[0];
    b.ci = v[1];
    b.gg = v[2];
    b.bi = v[3];
    b.iva = v[4];
    if (calc >= 0) b.calc = calc;
    if (v[5] >= 0) b.adm = v[5];
    if (v[6] >= 0) b.imp = v[6];
    if (v[7] >= 0) b.uti = v[7];
    if (iva_u >= 0) b.iva_u = iva_u == 1;
    if (all)
      for (auto& [k, x] : b.c)
        if (x.kind == pb::K_ITEM) x.margin = -1;
    after(tx::MSG_SETTINGS);
    return true;
  }
  void settings() {
    pb::Budget& b = B();
    const pb::Concept* r = b.get(b.root);
    std::vector<Field> f = {{tx::FD_NAME, r ? r->name : ""}, {tx::FD_OWNER, b.owner}, {tx::FD_CURRENCY, b.currency},
                            {tx::FD_MARGIN, pb::number(b.margin, 2, false)}, {tx::FD_CI, pb::number(b.ci, 2, false)}, {tx::FD_GG, pb::number(b.gg, 2, false)},
                            {tx::FD_BI, pb::number(b.bi, 2, false)}, {tx::FD_IVA, pb::number(b.iva, 2, false)}, {tx::FD_ALL, "0", 1},
                            {tx::FD_CALC, std::string(tx::CALC_STD) + "|" + tx::CALC_APU, 2, b.calc}, {tx::FD_ADM, pb::number(b.adm, 2, false)},
                            {tx::FD_IMP, pb::number(b.imp, 2, false)}, {tx::FD_UTI, pb::number(b.uti, 2, false)}, {tx::FD_IVA_U, b.iva_u ? "1" : "0", 1}};
    if (form(tx::FD_TITLE, f))
      apply_settings(f[0].value, f[1].value, f[2].value, f[3].value, f[4].value, f[5].value, f[6].value, f[7].value, f[8].value == "1", f[9].sel, f[10].value,
                     f[11].value, f[12].value, f[13].value == "1" ? 1 : 0);
  }
  bool apply_adjust(int which, const std::string& percent) {
    double p;
    if (!pb::user_num(percent, p)) { fail(tx::ERR_NUMBER); return false; }
    pb::Kind k[5] = {pb::K_COUNT, pb::K_MATERIAL, pb::K_LABOR, pb::K_EQUIP, pb::K_SUB};
    before();
    int n = B().adjust(k[std::max(0, std::min(4, which))], p);
    after(pb::fmt(tx::MSG_ADJUSTED, {std::to_string(n), pb::number(p, 2)}));
    return true;
  }
  void adjust() {
    std::vector<Field> f = {{tx::FD_WHICH, std::string(tx::F_ALL) + "|" + tx::F_MATERIAL + "|" + tx::F_LABOR + "|" + tx::F_EQUIP + "|" + tx::F_SUB, 2, 0}, {tx::FD_PERCENT, "5"}};
    if (form(tx::FD_ADJUST, f)) apply_adjust(f[0].sel, f[1].value);
  }

  // ---- archivos: SQLite (la obra), BC3 (importar y exportar) y CSV
  bool open_path(const std::string& p0) {
    std::string p = p0, err;
    pb::Budget b;
    if (pb::is_sqlite(p)) {
      if (!pb::load_db(p, b, err)) { fail(err); return false; }
      add_doc(std::move(b), p, pb::strip_ext(pb::base_name(p)));
    } else {
      std::string raw;
      if (!pb::read_file(p, raw)) { fail(pb::fmt(tx::ERR_READ, {p})); return false; }
      if (!pb::parse_any(p, raw, b, err)) { fail(err); return false; }
      b.source = pb::base_name(p);
      add_doc(std::move(b), "", pb::strip_ext(pb::base_name(p)));
    }
    message = pb::fmt(tx::MSG_OPENED, {pb::base_name(p)});
    status();
    return true;
  }
  void open_sample() {
    pb::Budget b;
    std::string err;
    pb::parse_bc3(pb::SAMPLE, b, err);
    b.source = tx::SAMPLE_NAME;
    pb::sample_plan(b);
    add_doc(std::move(b), "", tx::SAMPLE_DOC);
    message = tx::MSG_SAMPLE;
    status();
  }
  bool save_to(const std::string& p0) {
    std::string p = p0, err;
    if (pb::ext_of(p) != "sqlite" && pb::ext_of(p) != "db") p += ".sqlite";
    if (!pb::save_db(B(), p, err)) { fail(err); return false; }
    D().path = p;
    D().name = pb::strip_ext(pb::base_name(p));
    D().dirty = false;
    message = pb::fmt(tx::MSG_SAVED, {pb::base_name(p)});
    refresh(false);
    return true;
  }
  bool save(bool as) {
    commit_edits();
    if (!as && !D().path.empty()) return save_to(D().path);
    DlgSave.title(tx::DLG_SAVE);
    DlgSave.filter(tx::FILTER_DB);
    DlgSave.filename(D().name + ".sqlite");
    std::string p = DlgSave.execute();
    return !p.empty() && save_to(p);
  }
  // Importar un BC3 dentro del capítulo elegido (sus capítulos y partidas).
  bool import_into(const std::string& p) {
    std::string raw, err;
    pb::Budget o;
    if (!pb::read_file(p, raw)) { fail(pb::fmt(tx::ERR_READ, {p})); return false; }
    if (!pb::parse_any(p, raw, o, err)) { fail(err); return false; }
    std::vector<int> all;
    for (size_t i = 0; i < o.get(o.root)->kids.size(); i++) all.push_back((int)i);
    pb::Clip c = pb::copy(o, o.root, all);
    std::string parent = chap();
    before();
    int n = pb::paste(B(), c, parent, -1, err);
    if (!n) { D().undo.pop_back(); fail(err); return false; }
    after(pb::fmt(tx::MSG_IMPORTED, {std::to_string(n), pb::base_name(p)}));
    return true;
  }
  bool export_bc3(const std::string& p) {
    commit_edits();
    if (!pb::write_file(p, pb::to_bc3(B()))) { fail(pb::fmt(tx::ERR_WRITE, {p})); return false; }
    message = pb::fmt(tx::MSG_EXPORTED, {pb::base_name(p)});
    status();
    return true;
  }
  bool export_plan_xml(const std::string& p0) {
    std::string p = pb::ends_with(pb::fold(p0), ".xml") ? p0 : p0 + ".xml";
    if (!pb::write_file(p, pb::to_plan_xml(B()))) { fail(pb::fmt(tx::ERR_WRITE, {p})); return false; }
    message = pb::fmt(tx::MSG_XML_EXPORTED, {pb::base_name(p)});
    status();
    return true;
  }
  bool import_plan_xml(const std::string& p) {
    std::string raw, err;
    if (!pb::read_file(p, raw)) { fail(pb::fmt(tx::ERR_READ, {p})); return false; }
    pb::Budget copy = B();
    int n = pb::read_plan_xml(copy, raw, err);
    if (n < 0) { fail(pb::fmt(tx::ERR_XML, {pb::base_name(p)})); return false; }
    before();
    B().plan = copy.plan;
    gantt->fitted = false;
    if (mode != M_GANTT) mode = M_GANTT;
    after(pb::fmt(tx::MSG_XML_IMPORTED, {std::to_string(n), pb::base_name(p)}));
    return true;
  }
  bool export_p2000(const std::string& p0) {
    std::string p = pb::ends_with(pb::fold(p0), ".xlsx") ? p0 : p0 + ".xlsx";
    if (!pb::write_file(p, pb::to_p2000(B()))) { fail(pb::fmt(tx::ERR_WRITE, {p})); return false; }
    message = pb::fmt(tx::MSG_P2000, {pb::base_name(p)});
    status();
    return true;
  }
  // ---- la certificación de obra
  int cert_k() {
    if (!has_doc() || B().certs.empty()) return -1;
    int k = D().cert;
    return k < 0 || k >= (int)B().certs.size() ? (int)B().certs.size() - 1 : k;
  }
  // ---- la IA: un chat con Claude sobre la obra abierta
  bool ai_keychain() const { return live && !fl_getenv("DMS_BUDGET_CONFIG"); }
  std::string ai_key() {
    if (!ai_key_read) {
      ai_key_cache = pb::ai_key_get(config_dir(), ai_keychain());
      ai_key_read = true;
    }
    if (!ai_key_cache.empty()) return ai_key_cache;
    const char* env = fl_getenv("ANTHROPIC_API_KEY");
    return env && live ? pb::trim(env) : "";
  }
  const pb::ChatMsg* ai_last() {
    if (!has_doc() || D().ai_job) return nullptr;
    for (auto it = D().chat.rbegin(); it != D().chat.rend(); ++it)
      if (!it->user) return it->state == pb::AI_ERROR || pb::trim(it->text).empty() ? nullptr : &*it;
    return nullptr;
  }
  void fill_ai() {
    chatv->msgs = &D().chat;
    chatv->has_key = !ai_mock.empty() || !ai_key().empty();
    chatv->model = ai_model;
    chatv->set_busy((bool)D().ai_job);
    pAi->right = std::string(tx::AI_NAME) + "  ·  " + ai_model;
    pAi->redraw();
  }
  void ai_ask(const std::string& q) {
    if (!has_doc() || D().ai_job || pb::trim(q).empty()) return;
    commit_edits();
    Doc& d = D();
    std::string ctx = pb::ai_context(B(), sel_item());
    pb::ChatMsg u;
    u.user = true;
    u.text = q;
    u.api = pb::ai_user_text(ctx, d.ai_ctx, q);
    d.chat.push_back(u);
    d.chat.push_back(pb::ChatMsg());
    ribbon->cur = 7;
    mode = M_AI;
    std::string key = ai_mock.empty() ? ai_key() : "mock";
    if (key.empty()) {
      d.chat.back().state = pb::AI_ERROR;
      d.chat.back().text = tx::ERR_AI_NO_KEY;
      refresh(false);
      return;
    }
    d.ai_ctx_next = ctx;
    std::vector<pb::ChatMsg> sent(d.chat.begin(), d.chat.end() - 1);
    std::string body = pb::ai_body(ai_model, sent);
    if (!ai_mock.empty()) {
      // Sin red: la respuesta pasa por el mismo lector de eventos que la de verdad.
      d.ai_job = std::make_shared<pb::AiJob>();
      d.ai_job->id = ++pb::ai_counter();
      int id = d.ai_job->id;
      pb::SseState st;
      std::vector<std::pair<int, std::string>> evs;
      pb::sse_feed(st, pb::sse_of(ai_mock), evs);
      for (auto& [k, t] : evs) ai_event({id, k, t});
      auto fin = pb::sse_finish(st, 0);
      ai_event({id, fin.first, fin.second});
      return;
    }
    d.ai_job = pb::ai_start(config_dir(), key, body);
    message = tx::MSG_AI_ASKING;
    refresh(false);
  }
  void ai_event(const pb::AiEvent& e) {
    Doc* d = nullptr;
    for (auto& x : docs)
      if (x->ai_job && x->ai_job->id == e.job) d = x.get();
    if (!d || d->chat.empty()) return;
    pb::ChatMsg& m = d->chat.back();
    switch (e.kind) {
      case pb::EV_TEXT: m.text += e.text; break;
      case pb::EV_RESTART: m.text.clear(); break;
      case pb::EV_DONE: case pb::EV_CUT:
        m.state = e.kind == pb::EV_CUT ? pb::AI_CUT : pb::AI_OK;
        d->ai_ctx = d->ai_ctx_next;
        d->ai_job.reset();
        message = tx::MSG_AI_DONE;
        break;
      case pb::EV_ERROR:
        m.state = pb::AI_ERROR;
        m.text = e.text;
        d->ai_job.reset();
        if (e.text == std::string(tx::ERR_AI_KEY)) { ai_key_cache.clear(); ai_key_read = false; }
        message = e.text;
        break;
    }
    if (has_doc() && d == &D() && mode == M_AI) {
      if (e.kind == pb::EV_TEXT || e.kind == pb::EV_RESTART) chatv->redraw();
      else { fill_ai(); status(); ribbon->redraw(); }
    }
  }
  void ai_stop() {
    if (!has_doc() || !D().ai_job) return;
    D().ai_job->cancel = true;
    D().ai_job.reset();
    if (!D().chat.empty()) D().chat.back().state = pb::AI_STOPPED;
    message = tx::AI_STOPPED;
    refresh(false);
  }
  // La última respuesta, en limpio, al portapapeles.
  void ai_copy() {
    const pb::ChatMsg* m = ai_last();
    if (!m) return;
    std::string s;
    for (auto& [l, b] : pb::ai_lines(m->text)) s += l + "\n";
    s = pb::trim(s);
    if (live) Fl::copy(s.c_str(), (int)s.size(), 1);
    message = tx::MSG_AI_COPIED;
    status();
  }
  // La clave API y el modelo.
  bool set_ai(const std::string& key, const std::string& model, bool forget) {
    bool ok = true;
    if (forget) {
      ok = pb::ai_key_set(config_dir(), ai_keychain(), "");
      message = tx::MSG_AI_KEY_DELETED;
    } else if (!pb::trim(key).empty()) {
      ok = pb::ai_key_set(config_dir(), ai_keychain(), pb::trim(key));
      message = ok ? tx::MSG_AI_KEY_SAVED : tx::ERR_AI_KEY_SAVE;
    }
    ai_key_cache.clear();
    ai_key_read = false;
    std::string m = pb::trim(model);
    ai_model = m.empty() ? pb::AI_MODEL : m;
    save_config();
    if (mode == M_AI) fill_ai();
    status();
    return ok;
  }
  // ---- la licencia: educativa sin clave; profesional con una clave firmada
  // El nombre de la app con su versión entre paréntesis: «Presupuestos de obra (1.0.166)».
  static std::string app_name() { return std::string(tx::APP) + " (" + tx::APP_VERSION + ")"; }
  std::string win_title() {
    std::string t = (cur_book >= 0 ? books[(size_t)cur_book]->name + " — " : has_doc() ? D().name + " — " : std::string()) + app_name();
    if (license.state != pb::lic::L_PRO) t += std::string(" (") + tx::LIC_EDU + ")";
    return t;
  }
  void apply_license() {
    license = pb::lic::parse(license_key, lic_pk);
    pb::lic::report_mark() = license.state == pb::lic::L_PRO ? "" : tx::LIC_MARK;
    if (licscr) licscr->l = license;
  }
  void lic_msg(const std::string& m, bool ok) {
    licscr->msg = m;
    licscr->msg_ok = ok;
    licscr->l = license;
    licscr->layout();
    licscr->redraw();
  }
  void lic_changed() {
    save_config();
    apply_license();
    copy_label(win_title().c_str());
    status();
  }
  bool activate_license(const std::string& key) {
    std::string k;
    for (char c : key)
      if (!std::isspace((unsigned char)c)) k += c;
    if (k.empty()) { lic_msg(tx::LIC_ERR_EMPTY, false); return false; }
    pb::lic::License l = pb::lic::parse(k, lic_pk);
    if (l.state == pb::lic::L_EXPIRED) { lic_msg(pb::fmt(tx::LIC_ERR_OLD, {l.expires}), false); return false; }
    if (l.state != pb::lic::L_PRO) { lic_msg(tx::LIC_ERR_BAD, false); return false; }
    license_key = k;
    lic_changed();
    licscr->key->value("");
    std::string who = l.holder + (l.company.empty() ? "" : " · " + l.company);
    message = pb::fmt(tx::LIC_OK, {who});
    status();
    lic_msg(message, true);
    return true;
  }
  void remove_license() {
    license_key.clear();
    lic_changed();
    message = tx::LIC_REMOVED;
    status();
    lic_msg(message, true);
  }
  void show_license() {
    licscr->l = license;
    licscr->msg.clear();
    licscr->key->value("");
    Menu1->deactivate();
    licscr->resize(0, 0, w(), h());
    licscr->show();
    licscr->key->take_focus();
    redraw();
  }
  void hide_license() {
    licscr->hide();
    if (!locked) Menu1->activate();
    redraw();
  }
  void buy_license() {
    if (live) fl_open_uri(tx::LIC_BUY_URL);
  }
  void ai_settings() {
    std::vector<Field> f = {{tx::AI_F_KEY, "", 3}, {tx::AI_F_MODEL, ai_model}, {tx::AI_F_FORGET, "0", 1}};
    if (form(ai_key().empty() ? tx::AI_F_TITLE : tx::AI_F_TITLE_SET, f)) set_ai(f[0].value, f[1].value, f[2].value == "1");
  }
  // Las capturas: una respuesta hecha con los números de la obra (sin red).
  std::string ai_shot_answer() {
    const pb::Budget& b = B();
    double pem = b.total(b.root);
    auto cl = b.closing(pem);
    std::vector<std::pair<double, std::string>> chs, its;
    int n_items = 0;
    std::function<void(const std::string&, double)> walk = [&](const std::string& code, double mult) {
      for (auto& l : b.lines(code)) {
        const pb::Concept* x = b.get(l.code);
        if (pb::is_group(l.kind)) {
          if (code == b.root) chs.push_back({mult * l.amount, pb::ai_code(l.code) + " " + (x ? x->name : "")});
          walk(l.code, mult * l.qty);
        } else if (l.kind == pb::K_ITEM) {
          n_items++;
          its.push_back({mult * l.amount, pb::ai_code(l.code) + " " + (x ? x->name : "")});
        }
      }
    };
    walk(b.root, 1);
    std::sort(chs.rbegin(), chs.rend());
    std::sort(its.rbegin(), its.rend());
    auto line = [&](size_t i) {
      return i < chs.size() ? chs[i].second + ": " + pb::money(chs[i].first, b.currency) + " (" + pb::number(pem > 0 ? chs[i].first / pem * 100 : 0, 1) + " %)" : std::string();
    };
    const pb::Concept* r = b.get(b.root);
    return pb::fmt(tx::AI_SHOT_ANSWER, {r ? r->name : "", pb::money(pem, b.currency), pb::money(cl.empty() ? pem : cl.back().v, b.currency), line(0), line(1), line(2),
                                         its.empty() ? "" : its[0].second, std::to_string(n_items)});
  }
  void fill_cert() {
    const pb::Budget& b = B();
    int k = cert_k();
    std::vector<pb::Col> cols = {{tx::COL_CODE, 9, false, pb::E_NONE},     {tx::COL_NAME, 19, false, pb::E_NONE},   {tx::COL_UNIT, 4, false, pb::E_NONE},
                                 {tx::CT_C_BUDGET, 11, true, pb::E_NONE},   {tx::COL_PRICE, 8, true, pb::E_NONE},    {tx::CT_H_PREV, 8, true, pb::E_NONE},
                                 {tx::CT_H_NOW, 8, true, pb::E_NUM},        {tx::CT_H_ORIGIN, 8, true, pb::E_NUM},   {tx::CT_C_PCT, 8, true, pb::E_NUM},
                                 {tx::CT_H_A_NOW, 12, true, pb::E_NONE},   {tx::CT_H_A_ORIGIN, 12, true, pb::E_NONE}};
    std::vector<pb::Row> rows;
    crows.clear();
    if (k >= 0) {
      crows = pb::cert_rows(b, (size_t)k);
      for (size_t i = 0; i < crows.size(); i++) {
        const pb::CertRow& x = crows[i];
        const pb::Concept* y = b.get(x.code);
        pb::Row r;
        r.tag = (int)i;
        r.indent = x.depth;
        r.kind = y ? y->kind : pb::K_OTHER;
        r.glyph = true;
        if (x.group) {
          r.bold = true;
          r.cells = {pb::Budget::bare(x.code), y ? y->name : "", "", "", "", "", "", "", x.a_budget > 0 ? pb::number(x.a_origin * 100 / x.a_budget, 1) : "",
                     pb::number(x.a_now), pb::number(x.a_origin)};
          r.ro = {6, 7, 8};
        } else {
          r.cells = {x.code, y ? y->name : "", y ? y->unit : "", pb::qty(x.qty), pb::number(x.price), x.prev != 0 ? pb::qty(x.prev) : "", x.now != 0 ? pb::qty(x.now) : "",
                     x.origin != 0 ? pb::qty(x.origin) : "", x.qty != 0 && x.origin != 0 ? pb::number(x.origin * 100 / x.qty, 1) : "", x.a_now != 0 ? pb::number(x.a_now) : "",
                     x.a_origin != 0 ? pb::number(x.a_origin) : ""};
          r.muted = x.origin == 0;
          if (x.origin > x.qty + 1e-6) r.red = {7, 8};   // más de lo presupuestado
        }
        rows.push_back(r);
      }
      pb::CertTotals t = pb::cert_totals(crows);
      auto cn = pb::cert_closing(b, t.now), co = pb::cert_closing(b, t.origin);
      for (size_t i = 0; i < cn.size(); i++) {
        pb::Row r;
        r.total = cn[i].strong;
        r.muted = !cn[i].strong;
        r.cells = {"", cn[i].label, "", "", "", "", "", "", "", pb::number(cn[i].v), pb::number(co[i].v)};
        r.ro = {6, 7, 8};
        rows.push_back(r);
      }
      const pb::Cert& c = b.certs[(size_t)k];
      pCert->right = pb::fmt(tx::CT_HEAD, {std::to_string(k + 1), std::to_string(b.certs.size()), c.day ? pb::show_date(c.day) : "—", c.name,
                                           pb::money(t.origin, b.currency), pb::number(t.budget > 0 ? t.origin * 100 / t.budget : 0, 1)});
    } else
      pCert->right = "";
    certgrid->set(cols, rows, tx::CT_EMPTY);
    pCert->redraw();
  }
  void edit_cert(int r, int c, const std::string& v) {
    int k = cert_k();
    if (k < 0 || r < 0 || r >= (int)certgrid->data.size()) return;
    int i = certgrid->data[(size_t)r].tag;
    if (i < 0 || i >= (int)crows.size() || crows[(size_t)i].group) return;
    pb::CertRow x = crows[(size_t)i];
    double n = 0;
    if (pb::trim(v).empty()) n = 0;
    else if (!pb::user_num(v, n)) { fail(tx::ERR_NUMBER); return; }
    double now = c == 6 ? n : c == 7 ? n - x.prev : c == 8 ? x.qty * n / 100 - x.prev : x.now;
    before();
    std::string key = pb::Budget::mkey(x.parent, x.code);
    if (std::fabs(now) < 1e-9) B().certs[(size_t)k].q.erase(key);
    else B().certs[(size_t)k].q[key] = now;
    after(tx::MSG_CHANGED);
  }
  void new_cert() {
    before();
    pb::Cert c;
    c.day = B().plan.status ? B().plan.status : pb::today_day();
    c.name = pb::fmt(tx::CT_NAME_N, {std::to_string(B().certs.size() + 1)});
    B().certs.push_back(c);
    D().cert = (int)B().certs.size() - 1;
    ribbon->cur = 6;
    mode = M_CERT;
    after(pb::fmt(tx::MSG_CERT_NEW, {std::to_string(B().certs.size())}));
  }
  bool set_cert_data(const std::string& day, const std::string& name, const std::string& ret) {
    int k = cert_k(), d = 0;
    double rp = 0;
    if (k < 0) return false;
    if (!pb::trim(day).empty() && !(d = pb::parse_date(day))) { fail(tx::ERR_DATE); return false; }
    if (!pb::user_num(ret, rp) || rp < 0 || rp > 100) { fail(tx::ERR_NUMBER); return false; }
    before();
    B().certs[(size_t)k].day = d;
    B().certs[(size_t)k].name = pb::trim(name);
    B().retention = rp;
    after(tx::MSG_CHANGED);
    return true;
  }
  void edit_cert_data() {
    int k = cert_k();
    if (k < 0) return;
    const pb::Cert& c = B().certs[(size_t)k];
    std::vector<Field> f = {{tx::CT_F_DATE, c.day ? pb::show_date(c.day) : ""}, {tx::CT_F_NAME, c.name}, {tx::CT_F_RET, pb::number(B().retention, 2, false)}};
    if (form(tx::CT_F_TITLE, f)) set_cert_data(f[0].value, f[1].value, f[2].value);
  }
  bool export_cert(bool pdf, const std::string& p0) {
    commit_edits();
    int k = cert_k();
    if (k < 0) return false;
    std::string ext = pdf ? ".pdf" : ".xlsx", p = pb::ends_with(pb::fold(p0), ext.c_str()) ? p0 : p0 + ext;
    pb::Report r = pb::report_cert(B(), (size_t)k);
    if (!pb::write_file(p, pdf ? pb::report_pdf(r) : pb::report_xlsx(r))) { fail(pb::fmt(tx::ERR_WRITE, {p})); return false; }
    message = pb::fmt(tx::MSG_REPORT, {pb::base_name(p)});
    status();
    return true;
  }
  // Los informes «APU formato estándar» y «Presupuesto formato estándar», en PDF o en Excel.
  bool export_report(bool apu, bool pdf, const std::string& p0) {
    commit_edits();
    std::string ext = pdf ? ".pdf" : ".xlsx", p = pb::ends_with(pb::fold(p0), ext.c_str()) ? p0 : p0 + ext;
    pb::Report r = apu ? pb::report_apu(B()) : pb::report_budget(B());
    if (!pb::write_file(p, pdf ? pb::report_pdf(r) : pb::report_xlsx(r))) { fail(pb::fmt(tx::ERR_WRITE, {p})); return false; }
    message = pb::fmt(tx::MSG_REPORT, {pb::base_name(p)});
    status();
    return true;
  }
  bool export_xlsx(const std::string& p0) {
    commit_edits();
    std::string p = p0;
    if (pb::ext_of(p) != "xlsx") p += ".xlsx";
    if (!pb::write_file(p, pb::to_xlsx(B()))) { fail(pb::fmt(tx::ERR_WRITE, {p})); return false; }
    message = pb::fmt(tx::MSG_EXPORTED, {pb::base_name(p)});
    status();
    return true;
  }

  // ---- copiar, pegar, borrar y mover
  void copy_lines() {
    auto idx = checked_lines();
    if (idx.empty()) { fail(tx::PICK_LINE); return; }
    clip = pb::copy(B(), chap(), idx);
    // También al portapapeles del sistema: se puede pegar en otra ventana de la app.
    if (live) {
      std::string t = pb::clip_text(clip);
      Fl::copy(t.c_str(), (int)t.size(), 1);
    }
    message = pb::fmt(tx::MSG_COPIED, {std::to_string(clip.top.size())});
    status();
    ribbon->redraw();
  }
  void paste_lines(bool from_system = false) {
    // Primero se mira el portapapeles del sistema (lo copiado en otra ventana).
    if (live && !from_system) {
      asking_clip = true;
      Fl::paste(*this, 1);   // llega como FL_PASTE (en X11, un poco después)
      return;
    }
    if (clip.empty()) return;
    std::string err;
    // Recursos: a la partida elegida; capítulos y partidas: al capítulo.
    bool res = false;
    for (auto& t : clip.top) {
      auto it = clip.c.find(t.code);
      res = res || (it != clip.c.end() && (pb::is_resource(it->second.kind) || it->second.kind == pb::K_PCT));
    }
    std::string parent = res ? sel_item() : chap();
    if (parent.empty()) { fail(tx::PICK_ITEM); return; }
    before();
    int n = pb::paste(B(), clip, parent, res ? -1 : D().line, err);
    if (!n) { D().undo.pop_back(); fail(err); return; }
    after(pb::fmt(tx::MSG_PASTED, {std::to_string(n)}));
  }
  void delete_lines() {
    if (mode == M_BANK) { delete_resource(); return; }
    if (bottom_tab == 1 && Fl::focus() == decomp) { delete_decomp(); return; }
    if (bottom_tab == 0 && Fl::focus() == meas) { del_meas(); return; }
    auto idx = checked_lines();
    if (idx.empty()) { fail(tx::PICK_LINE); return; }
    if (live && fl_choice("%s", tx::BTN_CANCEL, tx::BTN_DELETE, nullptr, pb::fmt(tx::ASK_DELETE, {std::to_string(idx.size())}).c_str()) != 1) return;
    before();
    std::sort(idx.rbegin(), idx.rend());
    for (int i : idx) B().remove_child(chap(), i);
    D().line = std::min(D().line, (int)B().get(chap())->kids.size() - 1);
    for (auto& r : grid->data) r.checked = false;
    after(pb::fmt(tx::MSG_DELETED_N, {std::to_string(idx.size())}));
  }
  void move(int dir) {
    if (bottom_tab == 0 && Fl::focus() == meas) {
      std::string it = sel_item(), ch = chap();
      auto mi = B().m.find(pb::Budget::mkey(ch, it));
      int r = meas->cur_r;
      if (mi == B().m.end() || r < 0 || r + dir < 0 || r + dir >= (int)mi->second.lines.size()) return;
      before();
      auto& ls = B().m[pb::Budget::mkey(ch, it)].lines;
      std::swap(ls[(size_t)r], ls[(size_t)(r + dir)]);
      B().measured(ch, it);
      meas->cur_r = r + dir;
      after();
      return;
    }
    if (bottom_tab == 1 && Fl::focus() == decomp) {
      int r = decomp_kid(decomp->cur_r);
      std::string it = sel_item();
      if (it.empty() || r < 0) return;
      before();
      if (!B().move_child(it, r, dir)) { D().undo.pop_back(); return; }
      decomp->cur_r = decomp_row(r + dir);
      after();
      return;
    }
    int r = D().line;
    if (r < 0) return;
    before();
    if (!B().move_child(chap(), r, dir)) { D().undo.pop_back(); return; }
    D().line = r + dir;
    after();
  }
  void duplicate() {
    int r = D().line;
    if (r < 0) { fail(tx::PICK_LINE); return; }
    before();
    std::string code = B().duplicate(chap(), r);
    D().line = r + 1;
    after(pb::fmt(tx::MSG_DUPLICATED, {code}));
  }

  // ---- buscar en toda la obra (Intro: el siguiente)
  void walk_hits(const std::string& code, std::vector<std::string> path, const std::string& q, int depth) {
    const pb::Concept* x = B().get(code);
    if (!x || depth > 30) return;
    for (size_t i = 0; i < x->kids.size(); i++) {
      const std::string& k = x->kids[i].code;
      const pb::Concept* y = B().get(k);
      if (!y) continue;
      bool m = pb::fold(k).find(q) != std::string::npos || pb::fold(y->name).find(q) != std::string::npos;
      if (!m && y->kind == pb::K_ITEM)
        for (auto& r : y->kids) {
          const pb::Concept* z = B().get(r.code);
          m = m || pb::fold(r.code).find(q) != std::string::npos || (z && pb::fold(z->name).find(q) != std::string::npos);
        }
      if (m) hits.push_back({path, (int)i});
      if (pb::is_group(y->kind)) {
        auto p2 = path;
        p2.push_back(k);
        walk_hits(k, p2, q, depth + 1);
      }
    }
  }
  void search() {
    std::string q = pb::fold(pb::trim(Search->value()));
    if (q.empty()) return;
    if (q != last_query) {
      last_query = q;
      hits.clear();
      hit = -1;
      walk_hits(B().root, {}, q, 0);
    }
    if (hits.empty()) {
      message = pb::fmt(tx::NOT_FOUND, {Search->value()});
      status();
      return;
    }
    hit = (hit + 1) % (int)hits.size();
    D().chap = hits[(size_t)hit].first;
    D().line = hits[(size_t)hit].second;
    for (auto& c : D().chap) D().closed.erase(c);
    mode = M_BUDGET;
    message = pb::fmt(tx::FOUND, {std::to_string(hit + 1), std::to_string(hits.size())});
    refresh(true);
  }

  // ---- las acciones de la cinta y del menú
  bool can(int a) {
    if (!has_doc()) return a == A_NEW || a == A_OPEN || a == A_SAMPLE || a == A_LICENSE || a == A_BOOK_OPEN || a == A_BOOK_NEW;
    switch (a) {
      case A_BOOK_OPEN: case A_BOOK_NEW: return true;
      case A_BOOK_SAVE: return cur_book >= 0 && !is_pdf();
      case A_DOC_NEW: return true;
      case A_DOC_BUDGET: return has_doc();
      case A_DOC_B: case A_DOC_I: case A_DOC_U: case A_DOC_NORMAL: case A_DOC_H1: case A_DOC_H2: case A_DOC_AL_L: case A_DOC_AL_C: case A_DOC_AL_R: case A_DOC_AL_J:
      case A_DOC_BULLETS: case A_DOC_NUMBERS: case A_DOC_TABLE: case A_DOC_FIND: return is_word();
      case A_BOOK_SAVEAS: return cur_book >= 0;
      case A_BOOK_SUM: case A_SHEET_ADD: return cur_book >= 0 && !is_img() && !is_pdf() && !is_word();
      case A_SHEET_DEL: return cur_book >= 0 && !is_img() && !is_pdf() && !is_word() && books[(size_t)cur_book]->b.sheets.size() > 1;
      case A_BOOK_LINK: return is_img() || is_pdf() || is_word() ? !K().path.empty() : cur_book >= 0 && link_src.ok;
      case A_IMG_ROTL: case A_IMG_ROTR: case A_IMG_FLIPH: case A_IMG_FLIPV: case A_IMG_RESIZE: return is_img();
      case A_IMG_ZOOMIN: case A_IMG_ZOOMOUT: case A_IMG_FIT: case A_IMG_100: return is_img() || is_pdf() || is_word();
      case A_PDF_FIND: case A_PDF_COPY: return is_pdf();
      case A_PDF_NEXT: return is_pdf() && pdfv->hits.size() > 1;
      case A_IMG_CROP: { int a, b2, c, d; return is_img() && imgv->selection(a, b2, c, d); }
      case A_LINK_REFRESH: return has_links();
      default: break;
    }
    if (cur_book >= 0) {   // con un libro delante, solo lo que vale para él
      switch (a) {
        case A_NEW: case A_OPEN: case A_SAMPLE: case A_LOCK: case A_PIN: case A_PREFS: case A_THEME: case A_LICENSE: case A_SAVE: case A_SAVEAS: return true;
        case A_UNDO: return is_pdf() ? false : is_word() ? !K().dundo.empty() : is_img() ? !K().pundo.empty() : !books[(size_t)cur_book]->undo.empty();
        case A_REDO: return is_pdf() ? false : is_word() ? !K().dredo.empty() : is_img() ? !K().predo.empty() : !books[(size_t)cur_book]->redo.empty();
        default: return false;
      }
    }
    bool item = !sel_item().empty(), line = D().line >= 0 || !checked_lines().empty();
    switch (a) {
      case A_UNDO: return !D().undo.empty();
      case A_REDO: return !D().redo.empty();
      case A_DUP: case A_UP: case A_DOWN: return mode == M_BUDGET && (line || Fl::focus() == meas || Fl::focus() == decomp);
      case A_COPY: case A_DELETE: return mode == M_BANK || (mode == M_BUDGET && line);
      case A_PASTE: return mode == M_BUDGET && (!clip.empty() || (live && Fl::clipboard_contains(Fl::clipboard_plain_text)));
      case A_MATERIAL: case A_LABOR: case A_EQUIP: case A_SUB: return mode == M_BANK || item;
      case A_PCT: case A_TOOLS: case A_FROM_BANK: case A_MLINE: case A_MSUB: return mode == M_BUDGET && item;
      case A_MLINK: return mode == M_BUDGET && item && link_src.ok;
      case A_MDEL: return mode == M_BUDGET && item && B().measure(chap(), sel_item());
      case A_COPYTO: return mode == M_COMPARE;
      case A_COMPARE: return docs.size() > 1 || mode == M_COMPARE;
      case A_SUBCHAPTER: case A_CHAPTER: case A_ITEM: return mode == M_BUDGET;
      case A_CLEARBASE: return B().plan.base != 0;
      case A_CERT_PREV: return cert_k() > 0;
      case A_CERT_NEXT: return cert_k() >= 0 && cert_k() + 1 < (int)B().certs.size();
      case A_CERT_EDIT: case A_CERT_PROGRESS: case A_CERT_REST: case A_REP_CERT: case A_REP_CERT_X: return cert_k() >= 0;
      case A_CERT_DEL: return !B().certs.empty();
      case A_AI_SUMMARY: case A_AI_REVIEW: case A_AI_SAVE: case A_AI_MEMO: return !D().ai_job;
      case A_AI_EXPLAIN: return !D().ai_job && !sel_item().empty();
      case A_AI_NEW: return !D().ai_job && !D().chat.empty();
      case A_AI_STOP: return (bool)D().ai_job;
      case A_AI_COPY: return ai_last() != nullptr;
      case A_UNLEVEL: {
        for (auto& [k, t] : B().plan.t)
          if (t.lvl) return true;
        return false;
      }
      default: return true;
    }
  }
  bool checked(int a) {
    switch (a) {
      case A_VIEW_BUDGET: return mode == M_BUDGET;
      case A_BANK: return mode == M_BANK;
      case A_SUMMARY: return mode == M_SUMMARY;
      case A_COMPARE: return mode == M_COMPARE;
      case A_PANEL: return show_panel && mode == M_BUDGET;
      case A_GANTT: return mode == M_GANTT;
      case A_CRIT: return crit_on;
      case A_ONLYCRIT: return only_crit;
      case A_CLEARBASE: return false;
      case A_THEME: return dark;
      case A_CALC: return has_doc() && B().calc == 1;
      case A_CERT: return mode == M_CERT;
      case A_AI: return mode == M_AI;
      default: return false;
    }
  }
  void set_mode(Mode m) {
    commit_edits();
    mode = m;
    refresh(false);
    ribbon->redraw();
  }
  void act(int a) {
    if (!has_doc() && a != A_NEW && a != A_OPEN && a != A_SAMPLE) return;
    message.clear();
    switch (a) {
      case A_NEW: new_doc(); break;
      case A_OPEN: {
        DlgOpen.title(tx::DLG_OPEN);
        DlgOpen.filter(tx::FILTER_OPEN);
        std::string p = DlgOpen.execute();
        if (!p.empty()) open_path(p);
        break;
      }
      case A_SAVE: if (cur_book >= 0) save_book(false); else save(false); break;
      case A_SAVEAS: if (cur_book >= 0) save_book(true); else save(true); break;
      case A_IMPORT: {
        DlgOpen.title(tx::DLG_IMPORT);
        DlgOpen.filter(tx::FILTER_IMPORT);
        std::string p = DlgOpen.execute();
        if (!p.empty()) import_into(p);
        break;
      }
      case A_EXPORT_BC3: {
        DlgSave.title(tx::DLG_EXPORT);
        DlgSave.filter(tx::FILTER_BC3);
        DlgSave.filename(D().name + ".bc3");
        std::string p = DlgSave.execute();
        if (!p.empty()) export_bc3(p);
        break;
      }
      case A_EXPORT_XLSX: {
        DlgSave.title(tx::DLG_XLSX);
        DlgSave.filter(tx::FILTER_XLSX);
        DlgSave.filename(D().name + ".xlsx");
        std::string p = DlgSave.execute();
        if (!p.empty()) export_xlsx(p);
        break;
      }
      case A_SAMPLE: open_sample(); break;
      case A_UNDO: if (is_word()) word_undo(false); else if (is_img()) image_undo(false); else if (cur_book >= 0) book_undo(false); else undo(false); break;
      case A_REDO: if (is_word()) word_undo(true); else if (is_img()) image_undo(true); else if (cur_book >= 0) book_undo(true); else undo(true); break;
      case A_BOOK_OPEN: {
        DlgOpen.title(tx::DLG_BOOK_OPEN);
        DlgOpen.filter(tx::FILTER_BOOK);
        std::string p = DlgOpen.execute();
        if (!p.empty()) open_book(p);
        break;
      }
      case A_BOOK_NEW: new_book(); break;
      case A_BOOK_SAVE: save_book(false); break;
      case A_BOOK_SAVEAS: save_book(true); break;
      case A_BOOK_SUM: autosum(); break;
      case A_SHEET_ADD: add_sheet(); break;
      case A_SHEET_DEL: del_sheet(); break;
      case A_BOOK_LINK:
        if (is_img() || is_pdf() || is_word()) {
          std::string p = K().path;
          leave_to_budget();
          add_pic_to_item(p);
        } else {
          leave_to_budget();
          add_link_line();
        }
        break;
      case A_IMG_ROTL: image_edit(pb::rot_ccw); break;
      case A_IMG_ROTR: image_edit(pb::rot_cw); break;
      case A_IMG_FLIPH: image_edit(pb::flip_h); break;
      case A_IMG_FLIPV: image_edit(pb::flip_v); break;
      case A_IMG_CROP: image_crop(); break;
      case A_IMG_RESIZE: image_resize(); break;
      case A_IMG_ZOOMIN: if (is_word()) docv->set_zoom(docv->zoom() * 1.25); else if (is_pdf()) pdfv->set_zoom(pdfv->zoom() * 1.25); else imgv->set_zoom(imgv->zoom() * 1.25); break;
      case A_IMG_ZOOMOUT: if (is_word()) docv->set_zoom(docv->zoom() * 0.8); else if (is_pdf()) pdfv->set_zoom(pdfv->zoom() * 0.8); else imgv->set_zoom(imgv->zoom() * 0.8); break;
      case A_IMG_FIT: if (is_word()) docv->fit(); else if (is_pdf()) pdfv->fit(); else imgv->fit(); break;
      case A_IMG_100: if (is_word()) docv->set_zoom(1.333); else if (is_pdf()) pdfv->set_zoom(1); else imgv->set_zoom(1); break;
      case A_PDF_FIND: pdf_find(); break;
      case A_PDF_NEXT: pdfv->next_hit(true); break;
      case A_PDF_COPY: pdf_copy(); break;
      case A_DOC_NEW: new_word(); break;
      case A_DOC_BUDGET: budget_word(); break;
      case A_DOC_B: docv->toggle(0); break;
      case A_DOC_I: docv->toggle(1); break;
      case A_DOC_U: docv->toggle(2); break;
      case A_DOC_NORMAL: word_style(nullptr); break;
      case A_DOC_H1: word_style("heading 1"); break;
      case A_DOC_H2: word_style("heading 2"); break;
      case A_DOC_AL_L: case A_DOC_AL_C: case A_DOC_AL_R: case A_DOC_AL_J: {
        int al = a - A_DOC_AL_L;
        docv->para_do([&](pb::DPara& p) { p.align = al; });
        break;
      }
      case A_DOC_BULLETS: word_list(false); break;
      case A_DOC_NUMBERS: word_list(true); break;
      case A_DOC_TABLE: word_table(); break;
      case A_DOC_FIND: word_find(); break;
      case A_MLINK: add_link_line(); break;
      case A_LINK_REFRESH: if (cur_book >= 0) leave_to_budget(); refresh_links(true, false); break;
      case A_CHAPTER: new_chapter(false); break;
      case A_SUBCHAPTER: new_chapter(true); break;
      case A_ITEM: new_item(); break;
      case A_DUP: duplicate(); break;
      case A_COPY: copy_lines(); break;
      case A_PASTE: paste_lines(); break;
      case A_DELETE: delete_lines(); break;
      case A_UP: move(-1); break;
      case A_DOWN: move(1); break;
      case A_MARGIN: case A_SETTINGS: settings(); break;
      case A_LOCK: lock(); break;
      case A_GANTT: set_mode(mode == M_GANTT ? M_BUDGET : M_GANTT); break;
      case A_SCHEDULE: case A_CHAIN: case A_CALENDAR: case A_CRIT: case A_ONLYCRIT: case A_ZOOM_IN: case A_ZOOM_OUT:
      case A_BASELINE: case A_CLEARBASE: case A_STATUS: case A_UPDATE: case A_LEVEL: case A_UNLEVEL:
        plan_act(a);
        break;
      case A_XML_EXPORT: {
        DlgSave.title(tx::DLG_XML_EXPORT);
        DlgSave.filter(tx::FILTER_XML);
        DlgSave.filename(D().name + ".xml");
        std::string p = DlgSave.execute();
        if (!p.empty()) export_plan_xml(p);
        break;
      }
      case A_XML_IMPORT: {
        DlgOpen.title(tx::DLG_XML_IMPORT);
        DlgOpen.filter(tx::FILTER_XML);
        std::string p = DlgOpen.execute();
        if (!p.empty()) import_plan_xml(p);
        break;
      }
      case A_EXPORT_P2000: {
        DlgSave.title(tx::DLG_P2000);
        DlgSave.filter(tx::FILTER_XLSX);
        DlgSave.filename(D().name + ".xlsx");
        std::string p = DlgSave.execute();
        if (!p.empty()) export_p2000(p);
        break;
      }
      case A_PIN: ask_pin(); break;
      case A_PREFS: prefs(); break;
      case A_CERT: ribbon->cur = 6; set_mode(mode == M_CERT ? M_BUDGET : M_CERT); break;
      case A_CERT_NEW: new_cert(); break;
      case A_CERT_PREV: case A_CERT_NEXT:
        D().cert = std::max(0, cert_k() + (a == A_CERT_NEXT ? 1 : -1));
        if (mode != M_CERT) mode = M_CERT;
        refresh(false);
        break;
      case A_CERT_EDIT: edit_cert_data(); break;
      case A_CERT_PROGRESS: case A_CERT_REST: {
        before();
        int n = a == A_CERT_PROGRESS ? pb::cert_from_progress(B(), (size_t)cert_k()) : pb::cert_rest(B(), (size_t)cert_k());
        after(pb::fmt(a == A_CERT_PROGRESS ? tx::MSG_CERT_PROGRESS : tx::MSG_CERT_REST, {std::to_string(n)}));
        break;
      }
      case A_CERT_DEL:
        before();
        B().certs.pop_back();
        D().cert = (int)B().certs.size() - 1;
        after(tx::MSG_CERT_DELETED);
        break;
      case A_AI: ribbon->cur = 7; set_mode(mode == M_AI ? M_BUDGET : M_AI); break;
      case A_AI_NEW:
        D().chat.clear();
        D().ai_ctx.clear();
        message = tx::MSG_AI_NEW;
        ribbon->cur = 7;
        set_mode(M_AI);
        break;
      case A_AI_SUMMARY: ai_ask(tx::Q_AI_SUMMARY); break;
      case A_AI_REVIEW: ai_ask(tx::Q_AI_REVIEW); break;
      case A_AI_SAVE: ai_ask(tx::Q_AI_SAVE); break;
      case A_AI_MEMO: ai_ask(tx::Q_AI_MEMO); break;
      case A_AI_EXPLAIN: {
        std::string it = sel_item();
        const pb::Concept* x = B().get(it);
        ai_ask(pb::fmt(tx::Q_AI_EXPLAIN, {pb::ai_code(it), x ? x->name : ""}));
        break;
      }
      case A_AI_STOP: ai_stop(); break;
      case A_AI_COPY: ai_copy(); break;
      case A_AI_KEY: ai_settings(); break;
      case A_LICENSE: show_license(); break;
      case A_REP_CERT: case A_REP_CERT_X: {
        bool pdf = a == A_REP_CERT;
        DlgSave.title(tx::DLG_REP_CERT);
        DlgSave.filter(pdf ? tx::FILTER_PDF : tx::FILTER_XLSX);
        DlgSave.filename(D().name + " - " + pb::fmt(tx::CT_FILE_N, {std::to_string(cert_k() + 1)}) + (pdf ? ".pdf" : ".xlsx"));
        std::string p = DlgSave.execute();
        if (!p.empty()) export_cert(pdf, p);
        break;
      }
      case A_RECALC:
        before();
        for (auto& [k, me] : B().m) {
          size_t sl = k.find('\\');
          B().measured(k.substr(0, sl), k.substr(sl + 1));
        }
        after(pb::fmt(tx::MSG_RECALC, {pb::money(B().total(B().root), B().currency)}));
        break;
      case A_MATERIAL: new_resource(pb::K_MATERIAL); break;
      case A_LABOR: new_resource(pb::K_LABOR); break;
      case A_EQUIP: new_resource(pb::K_EQUIP); break;
      case A_SUB: new_resource(pb::K_SUB); break;
      case A_PCT: new_resource(pb::K_PCT); break;
      case A_TOOLS: new_tools(); break;
      case A_CALC:
        before();
        B().calc = B().calc == 1 ? 0 : 1;
        after(B().calc == 1 ? tx::MSG_CALC_APU : tx::MSG_CALC_STD);
        break;
      case A_REP_APU: case A_REP_APU_X: case A_REP_BUD: case A_REP_BUD_X: {
        bool apu = a == A_REP_APU || a == A_REP_APU_X, pdf = a == A_REP_APU || a == A_REP_BUD;
        DlgSave.title(apu ? tx::DLG_REP_APU : tx::DLG_REP_BUD);
        DlgSave.filter(pdf ? tx::FILTER_PDF : tx::FILTER_XLSX);
        DlgSave.filename(D().name + (apu ? " - APU" : " - " + std::string(tx::RP_BUDGET_SHEET)) + (pdf ? ".pdf" : ".xlsx"));
        std::string p = DlgSave.execute();
        if (!p.empty()) export_report(apu, pdf, p);
        break;
      }
      case A_FROM_BANK: pick_from_bank(); break;
      case A_BANK: set_mode(mode == M_BANK ? M_BUDGET : M_BANK); break;
      case A_ADJUST: adjust(); break;
      case A_MLINE: add_meas(0); break;
      case A_MSUB: add_meas(1); break;
      case A_MDEL: bottom_tab = 0; del_meas(); break;
      case A_VIEW_BUDGET: set_mode(M_BUDGET); break;
      case A_SUMMARY: set_mode(mode == M_SUMMARY ? M_BUDGET : M_SUMMARY); break;
      case A_COMPARE:
        if (mode == M_COMPARE) set_mode(M_BUDGET);
        else if (docs.size() > 1) { ribbon->cur = 1; set_mode(M_COMPARE); }
        break;
      case A_SWAP:
        if (cmp_src >= 0) { int t = cur; cur = cmp_src; cmp_src = t; refresh(true); }
        break;
      case A_COPYTO: copy_rows(cmpB->cur_r); break;
      case A_EXPAND: expand(true); break;
      case A_COLLAPSE: expand(false); break;
      case A_PANEL: show_panel = !show_panel; save_config(); if (mode != M_BUDGET) mode = M_BUDGET; refresh(false); break;
      case A_THEME: dark = !dark; save_config(); apply_theme(); refresh(true); break;
      default: break;
    }
    status();
    ribbon->redraw();
  }

  // ============================================================ la programación de obra
  pb::Cal cal() { return pb::Cal(B().plan); }
  const pb::Act* gantt_act(int r) {
    if (r < 0 || r >= (int)ggrid->data.size()) return nullptr;
    int i = ggrid->data[(size_t)r].tag;
    return i >= 0 && i < (int)sch.rows.size() ? &sch.rows[(size_t)i] : nullptr;
  }
  std::string gantt_code() {
    const pb::Act* a = gantt_act(ggrid->cur_r);
    return a ? a->code : "";
  }
  static std::string short_date(int d) {
    std::string s = pb::show_date(d);
    return s.size() == 10 ? s.substr(0, 6) + s.substr(8) : s;
  }
  static std::string days_text(double d) { return pb::number(d, std::fabs(d - std::round(d)) < 1e-9 ? 0 : 1); }
  void fill_gantt() {
    pb::Budget& b = B();
    std::string keep = gantt_code();
    sch = pb::schedule(b);
    pb::Cal c = cal();
    std::vector<pb::Row> rows;
    gantt->rows.clear();
    gantt->links.clear();
    std::map<int, int> at;   // fila del programa → fila de la tabla
    int ncrit = 0, last = c.date(0);
    for (size_t i = 0; i < sch.rows.size(); i++) {
      const pb::Act& a = sch.rows[i];
      if (!a.summary && a.crit) ncrit++;
      if (only_crit && !a.crit) continue;
      if (a.summary && a.last < a.first) continue;
      const pb::Concept* x = b.get(a.code);
      const pb::Task* t = pb::task_of(b.plan, a.code);
      pb::Row r;
      r.kind = a.summary ? pb::K_CHAPTER : pb::K_ITEM;
      r.glyph = true;
      r.indent = a.level;
      r.bold = a.summary;
      r.tag = (int)i;
      int s = c.date(a.es), f = a.ef > a.es ? c.finish(a.ef) : s;
      last = std::max(last, f);
      double done = t ? t->done : 0;
      if (a.summary) {   // el avance del capítulo, pesado por coste
        double ev = 0;
        for (int k = a.first; k <= a.last; k++) {
          const pb::Act& y = sch.rows[(size_t)k];
          const pb::Task* ty = pb::task_of(b.plan, y.code);
          if (!y.summary && ty) ev += y.cost * ty->done / 100;
        }
        done = a.cost > 0 ? ev / a.cost * 100 : 0;
      }
      r.cells = {pb::Budget::bare(a.code), "[" + pb::Budget::bare(a.code) + "] " + (x ? x->name : a.code), days_text(a.summary ? a.len : a.dur), short_date(s), short_date(f),
                 a.summary || !t ? "" : pb::preds_text(t->preds), pb::number(done, 0) + " %", days_text(a.tf)};
      if (a.summary) r.ro = {2, 3, 5, 6};
      if (a.tf < 0 || (crit_on && a.crit)) r.red = {7};
      if (a.late) r.red.push_back(4);
      at[(int)i] = (int)rows.size();
      rows.push_back(r);
      pb::GRow g;
      g.summary = a.summary;
      g.task = !a.summary;
      g.crit = a.crit;
      g.late = a.late;
      g.milestone = !a.summary && a.len <= 0;
      g.s = s;
      g.f = g.milestone ? s - 1 : f;
      g.done = done;
      if (t && t->bstart) { g.bs = t->bstart; g.bf = t->bend; last = std::max(last, t->bend); }
      if (t && t->deadline) { g.dl = t->deadline; last = std::max(last, t->deadline); }
      gantt->rows.push_back(g);
    }
    // Los vínculos, de fila a fila.
    for (auto& [i, gr] : at) {
      const pb::Act& a = sch.rows[(size_t)i];
      const pb::Task* t = pb::task_of(b.plan, a.code);
      if (a.summary || !t) continue;
      for (auto& l : t->preds) {
        int from = -1;
        auto it = sch.at.find(l.code);
        if (it != sch.at.end() && at.count(it->second)) from = at[it->second];
        else
          for (auto& [k, v] : at)
            if (sch.rows[(size_t)k].summary && sch.rows[(size_t)k].code == l.code) from = v;
        if (from >= 0) gantt->links.push_back({from, gr, l.type, a.crit && sch.rows[(size_t)ggrid_tag(rows, from)].crit});
      }
    }
    gantt->d0 = c.date(0) - 2;
    gantt->d1 = std::max(last, b.plan.status) + 7;
    gantt->status = b.plan.status;
    gantt->week = c.week;
    gantt->hol = c.hol;
    gantt->crit_on = crit_on;
    std::vector<pb::Col> cols = {{tx::GC_CODE, 9, false, pb::E_NONE, false, true}, {tx::GC_NAME, 30, false, pb::E_NONE}, {tx::GC_DUR, 6, true, pb::E_NUM},
                                 {tx::GC_START, 9, true, pb::E_TEXT}, {tx::GC_END, 9, true, pb::E_NONE}, {tx::GC_PREDS, 11, false, pb::E_TEXT},
                                 {tx::GC_DONE, 6, true, pb::E_NUM}, {tx::GC_FLOAT, 6, true, pb::E_NONE}};
    ggrid->set(cols, rows, tx::GANTT_EMPTY);
    int sel = -1;
    for (size_t r = 0; r < ggrid->data.size(); r++)
      if (sch.rows[(size_t)ggrid->data[r].tag].code == keep) sel = (int)r;
    ggrid->cur_r = sel;
    if (sel >= 0) ggrid->select(sel, false);
    gantt->cur = sel;
    pGantt->title = tx::P_GANTT;
    pGantt->right = pb::fmt(tx::P_GANTT_INFO, {pb::show_date(c.date(0)), pb::show_date(sch.end ? c.finish(sch.end) : c.date(0)), std::to_string(sch.end), std::to_string(ncrit)});
    if (!gantt->fitted && gantt->w() > 100) gantt->fit();
    gantt->sync();
    gantt->redraw();
    fill_plan();
  }
  static int ggrid_tag(const std::vector<pb::Row>& rows, int r) { return r >= 0 && r < (int)rows.size() ? rows[(size_t)r].tag : 0; }
  void pick_gantt(int r) {
    if (r < 0) return;
    if (ggrid->cur_r != r) ggrid->select(r, false);
    gantt->cur = r;
    gantt->redraw();
    fill_plan();
    ribbon->redraw();
  }
  // Un cambio en el programa: deshacer, guardar y volver a calcular.
  void plan_changed() {
    D().dirty = true;
    pb::Sched s = pb::schedule(B());
    message = pb::fmt(tx::MSG_PLAN_EDIT, {pb::show_date(cal().finish(s.end))});
    if (s.cycle) message = tx::MSG_CYCLE;
    refresh(false);
  }
  void edit_gantt(int r, int col, const std::string& v) {
    const pb::Act* a = gantt_act(r);
    if (!a || a->summary) return;
    std::string code = a->code;
    int es = a->es;
    double num = 0;
    std::string val = pb::trim(v);
    if ((col == 2 || col == 6) && !val.empty() && !pb::user_num(val, num)) { fail(tx::ERR_NUMBER); return; }
    int day = 0;
    if (col == 3 && !val.empty() && !(day = pb::parse_date(val))) { fail(tx::ERR_DATE); return; }
    std::vector<pb::Link> ls;
    if (col == 5) {
      std::string bad;
      ls = pb::parse_preds(B(), val, bad);
      ls.erase(std::remove_if(ls.begin(), ls.end(), [&](const pb::Link& l) { return l.code == code; }), ls.end());
      if (!bad.empty()) { fail(pb::fmt(tx::ERR_PREDS, {bad})); return; }
    }
    before();
    pb::Task& t = B().plan.t[code];
    switch (col) {
      case 2: t.dur = val.empty() ? -1 : std::max(0.0, num); break;
      case 3:
        if (val.empty()) { t.cons = pb::C_ASAP; t.cdate = 0; }
        else { t.cons = pb::C_SNET; t.cdate = day; }
        break;
      case 5: t.preds = ls; break;
      case 6:
        t.done = std::max(0.0, std::min(100.0, num));
        if (t.done > 0 && !t.astart) t.astart = cal().date(es);
        if (t.done <= 0) t.astart = 0;
        break;
      default: break;
    }
    plan_changed();
  }
  // Arrastrar una barra: moverla (No comenzar antes del) o alargarla (duración manual).
  void gantt_drag(int r, int mv, int rs) {
    const pb::Act* a = gantt_act(r);
    if (!a || a->summary) return;
    std::string code = a->code;
    int es = a->es, len = (int)a->len;
    before();
    pb::Task& t = B().plan.t[code];
    if (mv) {
      t.cons = pb::C_SNET;
      t.cdate = cal().date(std::max(0, es + mv));
    }
    if (rs) t.dur = std::max(1, len + rs);
    plan_changed();
  }

  // ---- abajo: la ficha, los recursos y la curva S
  enum { FI_ITEM_R, FI_DUR_R, FI_CREW_R, FI_PREDS_R, FI_CONS_R, FI_CDATE_R, FI_DL_R, FI_ASTART_R, FI_DONE_R, FI_AC_R, FI_COST_R, FI_DATES_R, FI_FLOAT_R, FI_BASE_R };
  void fill_plan() {
    ptabs->cur = plan_tab;
    if (plan_tab == 0) fill_ficha();
    else if (plan_tab == 1) fill_res();
    else fill_scurve();
  }
  void fill_ficha() {
    pb::Budget& b = B();
    std::vector<pb::Col> cols = {{tx::FI_PROP, 14, false, pb::E_NONE}, {tx::FI_VALUE, 16, false, pb::E_TEXT}, {tx::FI_NOTE, 30, false, pb::E_NONE}};
    std::vector<pb::Row> rows;
    const pb::Act* a = gantt_act(ggrid->cur_r);
    auto row = [&](const char* k, const std::string& v, const std::string& note, bool ro) {
      pb::Row r;
      r.cells = {k, v, note};
      r.ro = {0, 2};
      if (ro) r.ro.push_back(1);
      rows.push_back(r);
    };
    if (a) {
      pb::Cal c = cal();
      const pb::Concept* x = b.get(a->code);
      std::string dates = pb::show_date(c.date(a->es)) + "  →  " + pb::show_date(a->ef > a->es ? c.finish(a->ef) : c.date(a->es));
      row(tx::FI_ITEM, pb::Budget::bare(a->code), x ? x->name : "", true);
      if (a->summary) {
        row(tx::FI_DATES, dates, tx::FI_CHAPTER, true);
        row(tx::FI_COST, pb::money(a->cost, b.currency), "", true);
        row(tx::FI_FLOAT, days_text(a->tf) + " d", a->crit ? tx::FI_CRIT_YES : tx::FI_CRIT_NO, true);
        for (auto& r : rows) r.ro = {0, 1, 2};
      } else {
        const pb::Task* t = pb::task_of(b.plan, a->code);
        pb::Task def;
        if (!t) t = &def;
        double crew = t->crew > 0 ? t->crew : b.plan.crew;
        row(tx::FI_DUR, days_text(a->dur),
            a->autodur ? pb::fmt(tx::FI_DUR_AUTO, {pb::number(a->hours, 1), pb::number(b.plan.hours, 0), pb::number(crew, 0)}) : std::string(tx::FI_DUR_MAN), false);
        row(tx::FI_CREW, t->crew > 0 ? pb::number(t->crew, 0) : "", pb::fmt(tx::FI_CREW_NOTE, {pb::number(b.plan.crew, 0)}), false);
        row(tx::FI_PREDS, pb::preds_text(t->preds), tx::FI_PREDS_NOTE, false);
        row(tx::FI_CONS, pb::cons_name(t->cons), tx::FI_CONS_NOTE, true);
        row(tx::FI_CDATE, pb::show_date(t->cdate), "", t->cons == pb::C_ASAP || t->cons == pb::C_ALAP);
        row(tx::FI_DEADLINE, pb::show_date(t->deadline), tx::FI_DL_NOTE, false);
        row(tx::FI_ASTART, pb::show_date(t->astart), "", false);
        row(tx::FI_DONE, pb::number(t->done, 0), "", false);
        row(tx::FI_AC, t->ac > 0 ? pb::number(t->ac, 2) : "", "", false);
        row(tx::FI_COST, pb::money(a->cost, b.currency), "", true);
        row(tx::FI_DATES, dates, "", true);
        row(tx::FI_FLOAT, days_text(a->tf) + " / " + days_text(a->ff) + " d", a->crit ? tx::FI_CRIT_YES : tx::FI_CRIT_NO, true);
        if (a->tf < 0 || a->crit) rows.back().red = {1, 2};
        std::string base = tx::FI_NOBASE, var;
        if (t->bstart) {
          base = pb::show_date(t->bstart) + "  →  " + pb::show_date(t->bend);
          int fin = a->ef > a->es ? c.finish(a->ef) : c.date(a->es);
          int dv = c.index(fin) - c.index(t->bend);
          var = pb::fmt(tx::FI_VAR, {(dv > 0 ? "+" : "") + std::to_string(dv)});
        }
        row(tx::FI_BASE, base, var, true);
      }
    }
    ficha->set(cols, rows, tx::FI_PICK);
  }
  void edit_ficha(int r, int, const std::string& v) {
    const pb::Act* a = gantt_act(ggrid->cur_r);
    if (!a || a->summary) return;
    std::string code = a->code, val = pb::trim(v);
    int es = a->es;
    double num = 0;
    int day = 0;
    bool is_num = r == FI_DUR_R || r == FI_CREW_R || r == FI_DONE_R || r == FI_AC_R;
    bool is_date = r == FI_CDATE_R || r == FI_DL_R || r == FI_ASTART_R;
    if (is_num && !val.empty() && !pb::user_num(val, num)) { fail(tx::ERR_NUMBER); return; }
    if (is_date && !val.empty() && !(day = pb::parse_date(val))) { fail(tx::ERR_DATE); return; }
    if (r == FI_PREDS_R) { edit_gantt(ggrid->cur_r, 5, v); return; }
    before();
    pb::Task& t = B().plan.t[code];
    switch (r) {
      case FI_DUR_R: t.dur = val.empty() ? -1 : std::max(0.0, num); break;
      case FI_CREW_R: t.crew = std::max(0.0, num); break;
      case FI_CDATE_R:
        t.cdate = day;
        if (!day) t.cons = pb::C_ASAP;
        break;
      case FI_DL_R: t.deadline = day; break;
      case FI_ASTART_R: t.astart = day; break;
      case FI_DONE_R:
        t.done = std::max(0.0, std::min(100.0, num));
        if (t.done > 0 && !t.astart) t.astart = cal().date(es);
        break;
      case FI_AC_R: t.ac = std::max(0.0, num); break;
      default: D().undo.pop_back(); return;
    }
    plan_changed();
  }
  // La restricción: un menú con las ocho.
  void pick_cons() {
    const pb::Act* a = gantt_act(ggrid->cur_r);
    if (!a || a->summary) return;
    std::string code = a->code;
    int es = a->es;
    std::vector<Fl_Menu_Item> items;
    for (int i = 0; i < pb::C_COUNT; i++) items.push_back({pb::cons_name(i), 0, nullptr, (void*)(intptr_t)i, 0, 0, 0, 0, 0});
    items.push_back({nullptr, 0, nullptr, nullptr, 0, 0, 0, 0, 0});
    const Fl_Menu_Item* m = items[0].popup(Fl::event_x(), Fl::event_y());
    if (!m) return;
    int c = (int)(intptr_t)m->user_data();
    before();
    pb::Task& t = B().plan.t[code];
    t.cons = c;
    if (c != pb::C_ASAP && c != pb::C_ALAP && !t.cdate) t.cdate = cal().date(es);
    plan_changed();
  }
  void fill_res() {
    pb::Budget& b = B();
    res_use = pb::usage(b, sch);
    std::vector<pb::Col> cols = {{tx::RC_CODE, 10, false, pb::E_NONE}, {tx::RC_NAME, 22, false, pb::E_NONE}, {tx::RC_HOURS, 8, true, pb::E_NONE},
                                 {tx::RC_PEAK, 8, true, pb::E_NONE}, {tx::RC_MAX, 7, true, pb::E_NUM}, {tx::RC_STATE, 10, false, pb::E_NONE}};
    std::vector<pb::Row> rows;
    int sel = -1;
    for (size_t i = 0; i < res_use.size(); i++) {
      const pb::Usage& u = res_use[i];
      const pb::Concept* x = b.get(u.code);
      double cap = pb::capacity(b, u.code);
      auto it = b.plan.maxu.find(u.code);
      pb::Row r;
      r.kind = b.kind(u.code);
      r.glyph = true;
      bool over = cap > 0 && u.peak > cap + 1e-6;
      r.cells = {u.code, x ? x->name : "", pb::number(u.total, 0), pb::number(u.peak, 1), it != b.plan.maxu.end() && it->second > 0 ? pb::number(it->second, 0) : "",
                 cap <= 0 ? tx::RC_NOCAP : over ? tx::RC_OVER : tx::RC_OK};
      if (over) r.red = {3, 5};
      if (cap <= 0) r.muted = false;
      r.ro = {0, 1, 2, 3, 5};
      if (u.code == res_sel) sel = (int)i;
      rows.push_back(r);
    }
    if (sel < 0 && !res_use.empty()) { sel = 0; res_sel = res_use[0].code; }
    resgrid->set(cols, rows, tx::RES_EMPTY);
    resgrid->cur_r = sel;
    if (sel >= 0) resgrid->select(sel, false);
    // El histograma del recurso elegido.
    reschart->v.clear();
    reschart->dates.clear();
    reschart->title.clear();
    reschart->note.clear();
    reschart->status = b.plan.status;
    if (sel >= 0) {
      const pb::Usage& u = res_use[(size_t)sel];
      pb::Cal c = cal();
      reschart->v = u.day;
      for (size_t d = 0; d < u.day.size(); d++) reschart->dates.push_back(c.date((int)d));
      reschart->cap = pb::capacity(b, u.code);
      const pb::Concept* x = b.get(u.code);
      reschart->title = u.code + " · " + (x ? x->name : "");
      double mu = b.plan.maxu.count(u.code) ? b.plan.maxu.at(u.code) : 0;
      reschart->note = mu > 0 ? pb::fmt(tx::RES_NOTE, {pb::number(mu, 0), pb::number(b.plan.hours, 0), pb::number(reschart->cap, 0)}) : std::string(tx::RES_NOTE_NOCAP);
    }
    reschart->redraw();
  }
  void edit_res(int r, int, const std::string& v) {
    if (r < 0 || r >= (int)res_use.size()) return;
    double num = 0;
    std::string val = pb::trim(v);
    if (!val.empty() && !pb::user_num(val, num)) { fail(tx::ERR_NUMBER); return; }
    before();
    if (val.empty() || num <= 0) B().plan.maxu.erase(res_use[(size_t)r].code);
    else B().plan.maxu[res_use[(size_t)r].code] = num;
    res_sel = res_use[(size_t)r].code;
    plan_changed();
  }
  void fill_scurve() {
    pb::Budget& b = B();
    pb::Cal c = cal();
    int n = std::max(1, sch.end);
    int bend = 0;
    for (auto& [k, t] : b.plan.t)
      if (t.bstart) bend = std::max(bend, c.index(t.bend + 1));
    n = std::max(n, bend);
    if (b.plan.status) n = std::max(n, c.index(b.plan.status + 1));
    scurve->dates.clear();
    scurve->base.assign((size_t)n, 0);
    scurve->plan.assign((size_t)n, 0);
    for (int d = 0; d < n; d++) scurve->dates.push_back(c.date(d));
    bool base = b.plan.base != 0;
    for (auto& a : sch.rows) {
      if (a.summary) continue;
      const pb::Task* t = pb::task_of(b.plan, a.code);
      int bs = 0, be = 0;
      if (base && t && t->bstart) { bs = c.index(t->bstart); be = c.index(t->bend + 1); }
      for (int d = 0; d < n; d++) {
        scurve->plan[(size_t)d] += a.cost * pb::planned_frac(a.es, a.ef, d + 1);
        if (base && t && t->bstart) scurve->base[(size_t)d] += t->bcost * pb::planned_frac(bs, be, d + 1);
      }
    }
    if (!base) scurve->base.clear();
    scurve->ev = b.plan.ev;
    scurve->e = pb::earned(b, sch);
    scurve->status = b.plan.status;
    scurve->cur = b.currency;
    static const char* const labels[11] = {tx::EV_BAC, tx::EV_PV, tx::EV_EV, tx::EV_AC, tx::EV_SPI, tx::EV_CPI, tx::EV_EAC, tx::EV_L_BASE, tx::EV_L_PLAN, tx::EV_L_EV, tx::EV_L_AC};
    scurve->labels = labels;
    scurve->redraw();
  }

  // ---- calendario, fecha de estado y el resto de acciones de la cinta
  void calendar() {
    pb::Plan& p = B().plan;
    std::string hol;
    for (int d : p.holidays) hol += (hol.empty() ? "" : ", ") + pb::show_date(d);
    int wk = p.week == "1111110" ? 1 : p.week == "1111111" ? 2 : 0;
    std::vector<Field> f = {{tx::CAL_START, pb::show_date(cal().start)}, {tx::CAL_WEEK, tx::CAL_WEEKS, 2, wk}, {tx::CAL_HOL, hol},
                            {tx::CAL_HOURS, pb::number(p.hours, 1)}, {tx::CAL_CREW, pb::number(p.crew, 0)}};
    if (!form(tx::CAL_TITLE, f)) return;
    apply_calendar(f[0].value, f[1].sel, f[2].value, f[3].value, f[4].value);
  }
  bool apply_calendar(const std::string& start, int wk, const std::string& hol, const std::string& hours, const std::string& crew) {
    int d = pb::parse_date(start);
    if (!d) { fail(tx::ERR_DATE); return false; }
    std::set<int> hs;
    std::string t = hol;
    for (char& ch : t)
      if (ch == ';' || ch == '\n') ch = ',';
    for (auto& s : pb::split(t, ',')) {
      if (pb::trim(s).empty()) continue;
      int h = pb::parse_date(s);
      if (!h) { fail(std::string(tx::ERR_DATE) + " (" + pb::trim(s) + ")"); return false; }
      hs.insert(h);
    }
    double h = 8, c = 2;
    if (!pb::user_num(hours, h) || !pb::user_num(crew, c) || h <= 0 || h > 24 || c <= 0) { fail(tx::ERR_NUMBER); return false; }
    before();
    pb::Plan& p = B().plan;
    p.start = d;
    p.week = wk == 1 ? "1111110" : wk == 2 ? "1111111" : "1111100";
    p.holidays = hs;
    p.hours = h;
    p.crew = c;
    gantt->fitted = false;
    after(tx::MSG_CAL_SAVED);
    return true;
  }
  void status_date() {
    pb::Plan& p = B().plan;
    std::vector<Field> f = {{tx::ST_DATE, pb::show_date(p.status ? p.status : pb::today_day())}, {tx::ST_RESCHED, p.resched ? "1" : "0", 1}};
    if (!form(tx::ST_TITLE, f)) return;
    set_status(f[0].value, f[1].value == "1");
  }
  bool set_status(const std::string& v, bool resched) {
    int d = 0;
    if (!pb::trim(v).empty() && !(d = pb::parse_date(v))) { fail(tx::ERR_DATE); return false; }
    before();
    B().plan.status = d;
    B().plan.resched = resched && d;
    pb::record_ev(B());
    after(d ? pb::fmt(tx::MSG_STATUS, {pb::show_date(d)}) : std::string(tx::MSG_STATUS_OFF));
    return true;
  }
  void plan_act(int a) {
    if (mode != M_GANTT) set_mode(M_GANTT);
    switch (a) {
      case A_SCHEDULE: {
        pb::Sched s = pb::schedule(B());
        int nc = 0;
        for (auto& x : s.rows) nc += !x.summary && x.crit;
        message = s.cycle ? std::string(tx::MSG_CYCLE)
                          : pb::fmt(tx::MSG_SCHEDULED, {pb::show_date(cal().finish(s.end)), std::to_string(s.end), std::to_string(nc)});
        refresh(false);
        break;
      }
      case A_CHAIN: {
        before();
        int n = pb::chain(B());
        if (!n) { D().undo.pop_back(); message = pb::fmt(tx::MSG_CHAINED, {"0"}); refresh(false); break; }
        after(pb::fmt(tx::MSG_CHAINED, {std::to_string(n)}));
        break;
      }
      case A_CALENDAR: calendar(); break;
      case A_CRIT: crit_on = !crit_on; refresh(false); break;
      case A_ONLYCRIT: only_crit = !only_crit; refresh(false); break;
      case A_ZOOM_IN: gantt->zoom(1.5, gantt->x() + gantt->w() / 2); break;
      case A_ZOOM_OUT: gantt->zoom(1 / 1.5, gantt->x() + gantt->w() / 2); break;
      case A_BASELINE: before(); pb::save_baseline(B()); after(tx::MSG_BASELINE); break;
      case A_CLEARBASE: before(); pb::clear_baseline(B()); after(tx::MSG_BASE_CLEARED); break;
      case A_STATUS: status_date(); break;
      case A_UPDATE: {
        if (!B().plan.status) { status_date(); if (!B().plan.status) break; }
        before();
        int n = pb::update_as_scheduled(B());
        pb::record_ev(B());
        after(pb::fmt(tx::MSG_UPDATED, {std::to_string(n)}));
        break;
      }
      case A_LEVEL: {
        std::string r = res_sel;
        if (r.empty() || pb::capacity(B(), r) <= 0) {
          r.clear();
          for (auto& [k, v] : B().plan.maxu)
            if (v > 0) { r = k; break; }
        }
        if (r.empty()) { plan_tab = 1; fail(tx::MSG_NO_LEVEL); refresh(false); break; }
        before();
        int n = pb::level(B(), r);
        const pb::Concept* x = B().get(r);
        after(pb::fmt(tx::MSG_LEVELED, {std::to_string(n), pb::number(B().plan.maxu[r], 0), x ? x->name : r}));
        break;
      }
      case A_UNLEVEL: {
        before();
        int n = pb::unlevel(B());
        after(pb::fmt(tx::MSG_UNLEVELED, {std::to_string(n)}));
        break;
      }
      default: break;
    }
  }

  // ---- los eventos del diseño
  void form_create() override {
    set_fonts();
    setup();
    callback([](Fl_Widget*, void*) { if (self()) self()->quit(); });
#ifdef __APPLE__
    fl_open_callback([](const char* p) { if (self() && p) self()->open_path(p); });
#endif
    new_doc();
    open_sample();
    lay();
  }
  // ---- el bloqueo con PIN: tapa la ventana hasta que se escribe el PIN
  // (guarda un resumen con sal, no el PIN; bloquea la pantalla, no cifra la obra).
  static std::string pin_digest(const std::string& salt, const std::string& pin) {
    uint64_t h = 1469598103934665603ULL;
    std::string s = salt + ":" + pin;
    for (int round = 0; round < 20000; round++)
      for (unsigned char c : s + std::to_string(round)) { h ^= c; h *= 1099511628211ULL; }
    char buf[20];
    std::snprintf(buf, sizeof buf, "%016llx", (unsigned long long)h);
    return buf;
  }
  // El PIN se guarda como PBKDF2-HMAC-SHA256 con una sal al azar: «pbkdf2$vueltas$sal$resumen».
  static const int PIN_ROUNDS = 100000;
  static std::string pin_hash_of(const std::string& pin) {
    std::string salt = pb::random_salt();
    return "pbkdf2$" + std::to_string(PIN_ROUNDS) + "$" + pb::hex(salt) + "$" + pb::hex(pb::pbkdf2_sha256(pin, salt, PIN_ROUNDS));
  }
  bool pin_ok(const std::string& pin) const {
    if (pb::starts_with(pin_hash, "pbkdf2$")) {
      auto p = pb::split(pin_hash, '$');
      int rounds = p.size() == 4 ? std::atoi(p[1].c_str()) : 0;
      if (rounds < 1 || rounds > 10000000) return false;
      return pb::hex(pb::pbkdf2_sha256(pin, pb::unhex(p[2]), rounds)) == p[3];
    }
    // El formato de antes (1.0.161): «sal:resumen».
    size_t c = pin_hash.find(':');
    return c != std::string::npos && pin_digest(pin_hash.substr(0, c), pin) == pin_hash.substr(c + 1);
  }
  static bool valid_pin(const std::string& p) {
    if (p.size() < 4 || p.size() > 12) return false;
    for (char ch : p)
      if (ch < '0' || ch > '9') return false;
    return true;
  }
  bool set_pin(const std::string& old, const std::string& a, const std::string& b) {
    if (!pin_hash.empty() && !pin_ok(old)) { fail(tx::PIN_WRONG); return false; }
    if (!valid_pin(a)) { fail(tx::PIN_RULE); return false; }
    if (a != b) { fail(tx::PIN_MISMATCH); return false; }
    pin_hash = pin_hash_of(a);
    save_config();
    message = tx::PIN_SAVED;
    status();
    return true;
  }
  bool ask_pin() {
    std::vector<Field> f;
    if (!pin_hash.empty()) f.push_back({tx::PIN_OLD, "", 3});
    f.push_back({tx::PIN_NEW, "", 3});
    f.push_back({tx::PIN_REPEAT, "", 3});
    if (!form(pin_hash.empty() ? tx::PIN_SET_TITLE : tx::PIN_CHANGE_TITLE, f)) return false;
    size_t o = pin_hash.empty() ? 0 : 1;
    return set_pin(o ? f[0].value : "", f[o].value, f[o + 1].value);
  }
  void lock() {
    if (pin_hash.empty() && (!live || !ask_pin())) return;
    commit_edits();
    locked = true;
    pin_fails = 0;
    lockscr->error.clear();
    lockscr->sub = pb::fmt(tx::LOCK_SUB, {has_doc() ? D().name : std::string(tx::APP)});
    Menu1->deactivate();
    lockscr->resize(0, 0, w(), h());
    lockscr->show();
    lockscr->pin->take_focus();
    redraw();
  }
  bool unlock(const std::string& v) {
    if (!pin_ok(v)) {
      pin_fails++;
      lockscr->error = pb::fmt(tx::PIN_FAILS, {std::to_string(pin_fails)});
      lockscr->redraw();
      return false;
    }
    // Un PIN guardado con el formato de antes pasa al de ahora.
    if (!pb::starts_with(pin_hash, "pbkdf2$")) {
      pin_hash = pin_hash_of(v);
      save_config();
    }
    locked = false;
    lockscr->hide();
    Menu1->activate();
    message = tx::UNLOCKED;
    status();
    redraw();
    return true;
  }
  void quit() {
    if (locked) return;   // bloqueada: primero el PIN
    commit_edits();
    for (int i = 0; i < (int)docs.size(); i++) {
      cur = i;
      if (!ask_save(i)) { refresh(true); return; }
    }
    for (int k = 0; k < (int)books.size(); k++)
      if (!ask_save_book(k)) return;
    hide();
  }
  int handle(int e) override {
    if (e == FL_PASTE && asking_clip) {
      asking_clip = false;
      pb::Clip c;
      if (pb::clip_from_text(Fl::event_text() ? Fl::event_text() : "", c)) clip = c;
      paste_lines(true);
      return 1;
    }
    if (locked) return e == FL_SHORTCUT ? 1 : FormDesign::handle(e);   // bloqueada: los atajos no llegan a nada
    if (licscr && licscr->visible()) {   // la licencia abierta: Esc la cierra; los atajos no llegan al presupuesto
      if (e == FL_SHORTCUT && Fl::event_key() == FL_Escape) { hide_license(); return 1; }
      return e == FL_SHORTCUT ? 1 : FormDesign::handle(e);
    }
    if (e == FL_SHORTCUT && (Fl::event_state() & FL_COMMAND) && Fl::event_key() == 'l') { act(A_LOCK); return 1; }
    if (e == FL_SHORTCUT && Fl::event_key() == FL_Up && (Fl::event_state() & FL_ALT) && mode == M_BUDGET) { go_up(); return 1; }
    if (e == FL_SHORTCUT && (Fl::event_state() & FL_COMMAND)) {
      int k = Fl::event_key();
      bool sh = Fl::event_state() & FL_SHIFT;
      int a = -1;
      if (k == 'z') a = sh ? A_REDO : A_UNDO;
      else if (k == 'y') a = A_REDO;
      else if (k == 'c') a = mode == M_COMPARE ? A_COPYTO : A_COPY;
      else if (k == 'v') a = A_PASTE;
      else if (k == 'd') a = A_DUP;
      else if (k == 's') a = sh ? A_SAVEAS : A_SAVE;
      else if (k == 'o') a = A_OPEN;
      else if (k == 'n') a = A_NEW;
      else if (k == 'e') a = A_EXPORT_BC3;
      else if (k == 'f') { Search->take_focus(); return 1; }
      if (a >= 0) {
        if (can(a)) act(a);
        return 1;
      }
    }
    return FormDesign::handle(e);
  }
  void Search_enter() override { search(); }
  void Menu1_click(const std::string& item) override {
    static const std::vector<std::pair<const char*, int>> map = {
        {tx::MP_NEW, A_NEW}, {tx::MP_OPEN, A_OPEN}, {tx::MP_SAVE, A_SAVE}, {tx::MP_SAVEAS, A_SAVEAS}, {tx::MP_IMPORT, A_IMPORT},
        {tx::MP_EXPORT, A_EXPORT_BC3}, {tx::MP_XLSX, A_EXPORT_XLSX}, {tx::MP_P2000, A_EXPORT_P2000}, {tx::MP_XML_EXPORT, A_XML_EXPORT}, {tx::MP_XML_IMPORT, A_XML_IMPORT}, {tx::MP_SAMPLE, A_SAMPLE}, {tx::MP_UNDO, A_UNDO}, {tx::MP_REDO, A_REDO},
        {tx::MP_COPY, A_COPY}, {tx::MP_PASTE, A_PASTE}, {tx::MP_DUP, A_DUP}, {tx::MP_DELETE, A_DELETE}, {tx::MP_BUDGET, A_VIEW_BUDGET},
        {tx::MP_BANK, A_BANK}, {tx::MP_SUMMARY, A_SUMMARY}, {tx::MP_COMPARE, A_COMPARE}, {tx::MP_GANTT, A_GANTT}, {tx::MP_THEME, A_THEME}, {tx::MP_PANEL, A_PANEL}, {tx::MP_LOCK, A_LOCK}, {tx::MP_PIN, A_PIN},
        {tx::MP_SETTINGS, A_SETTINGS}, {tx::MP_PREFS, A_PREFS}, {tx::MP_CALC, A_CALC}, {tx::MP_REP_APU, A_REP_APU}, {tx::MP_REP_APU_X, A_REP_APU_X}, {tx::MP_REP_BUD, A_REP_BUD},
        {tx::MP_REP_BUD_X, A_REP_BUD_X}, {tx::MP_CERT, A_CERT}, {tx::MP_REP_CERT, A_REP_CERT}, {tx::MP_REP_CERT_X, A_REP_CERT_X},
        {tx::MP_AI, A_AI}, {tx::MP_AI_KEY, A_AI_KEY}, {tx::MP_LICENSE, A_LICENSE},
        {tx::MP_BOOK_OPEN, A_BOOK_OPEN}, {tx::MP_BOOK_NEW, A_BOOK_NEW}, {tx::MP_DOC_NEW, A_DOC_NEW}, {tx::MP_DOC_BUDGET, A_DOC_BUDGET}};
    for (auto& [p, a] : map)
      if (item == p) {
        if (can(a)) act(a);
        return;
      }
    if (item == tx::MP_CLOSE) close_doc(cur);
    else if (item == tx::MP_QUIT) quit();
    else if (item == tx::MP_FIND) Search->take_focus();
    else if (item == tx::MP_ABOUT) fl_message("%s\n\n%s%s", app_name().c_str(), tx::ABOUT_TEXT, tx::LIC_ABOUT);
  }

  // ---- capturas y pruebas, sin ventana
  void render_to(const std::string& file) {
    Fl_Image_Surface surf(w(), h(), 0);
    Fl_Surface_Device::push_current(&surf);
    fl_color(color());
    fl_rectf(0, 0, w(), h());
    for (int i = 0; i < children(); i++) {
      Fl_Widget* c = child(i);
      if (c->visible()) surf.draw(c, c->x(), c->y());
    }
    Fl_RGB_Image* img = surf.image();
    Fl_Surface_Device::pop_current();
    if (!file.empty()) fl_write_png(file.c_str(), img);
    delete img;
  }
  // Una «foto de la obra» para las pruebas, las capturas y el manual: el edificio del visor BIM.
  void bim_photo(const std::string& path, int W = 960, int H = 640) {
    int bx = bim->x(), by = bim->y(), bw = bim->w(), bh = bim->h();
    bim->resize(0, 0, W, H);
    Fl_Image_Surface surf(W, H, 0);
    Fl_Surface_Device::push_current(&surf);
    fl_color(FL_WHITE);
    fl_rectf(0, 0, W, H);
    surf.draw(bim, 0, 0);
    Fl_RGB_Image* img = surf.image();
    Fl_Surface_Device::pop_current();
    pb::Pic p;
    pb::from_fl(img, p);
    delete img;
    pb::save_pic(p, path);
    bim->resize(bx, by, bw, bh);
  }
  void go(const std::vector<std::string>& path, const std::string& code) {
    D().chap = path;
    D().line = -1;
    fix_selection();
    for (size_t i = 0; i < clines.size(); i++)
      if (clines[i].code == code) D().line = (int)i;
    refresh(true);
  }
  int start_hidden() {
    live = false;
    setup();
    new_doc();
    open_sample();
    lay();
    return 0;
  }
  int shots(const std::string& dir) {
    fl_make_path(dir.c_str());
    size(1440, 900);
    start_hidden();
    // La ventana principal, como en la imagen de referencia.
    go({"03#", "03.01#"}, "03.01.002");
    right_tab = 0;
    bottom_tab = 0;
    refresh(true);
    render_to(dir + "/window.png");
    // Descomposición de la fotovoltaica y el panel de costes.
    go({"03#", "03.01#"}, "03.01.004");
    bottom_tab = 1;
    right_tab = 1;
    refresh(true);
    render_to(dir + "/decomposition.png");
    // Banco de precios.
    ribbon->cur = 3;
    set_mode(M_BANK);
    render_to(dir + "/bank.png");
    // Resumen.
    ribbon->cur = 5;
    set_mode(M_SUMMARY);
    render_to(dir + "/summary.png");
    // Vista comparativa: el ejemplo como origen y una obra nueva como destino.
    ribbon->cur = 1;
    set_mode(M_BUDGET);
    new_doc();
    new_chapter(false);
    B().ptr(chap())->name = "Electricidad e iluminación";
    D().chap.clear();
    cmp_src = 0;
    set_mode(M_COMPARE);
    for (size_t i = 0; i < nodesA.size(); i++)
      if (nodesA[i].code == "03.01.002") {
        cmpA->data[i].checked = true;
        cmpA->select((int)i, false);
        int X, Y, W, H;
        cmpA->find_cell(Fl_Table::CONTEXT_CELL, (int)i, 3, X, Y, W, H);
        cmp_drag(0, X + 20, Y + H / 2);
        cmpB->find_cell(Fl_Table::CONTEXT_CELL, 0, 3, X, Y, W, H);
        cmp_drag(1, X + 60, Y + H / 2 + 4);
      }
    render_to(dir + "/compare.png");
    ghost->hide();
    cmpB->drop_r = -1;
    // Modo oscuro.
    dark = true;
    apply_theme();
    switch_doc(0);
    set_mode(M_BUDGET);
    ribbon->cur = 1;
    go({"04#"}, "04.001");
    bottom_tab = 0;
    right_tab = 0;
    refresh(true);
    render_to(dir + "/dark.png");
    // Doble clic en una partida: sus descompuestos en la tabla.
    dark = false;
    apply_theme();
    go({"03#", "03.01#"}, "03.01.004");
    enter_line(D().line);
    pick_line(0);
    bottom_tab = 1;
    refresh(true);
    render_to(dir + "/inside.png");
    // La programación: Gantt con ruta crítica, línea base y fecha de estado.
    ribbon->cur = 4;
    set_mode(M_GANTT);
    plan_tab = 0;
    for (size_t r = 0; r < ggrid->data.size(); r++)
      if (sch.rows[(size_t)ggrid->data[r].tag].code == "02.002") pick_gantt((int)r);
    refresh(false);
    render_to(dir + "/gantt.png");
    plan_tab = 1;
    res_sel = "MO001";
    refresh(false);
    render_to(dir + "/gantt-resources.png");
    plan_tab = 2;
    refresh(false);
    render_to(dir + "/gantt-scurve.png");
    dark = true;
    apply_theme();
    plan_tab = 0;
    refresh(false);
    render_to(dir + "/gantt-dark.png");
    dark = false;
    apply_theme();
    plan_tab = 0;
    ribbon->cur = 1;
    set_mode(M_BUDGET);
    // El árbol y el visor plegados a los bordes.
    go({"04#"}, "04.001");
    tree_folded = true;
    show_panel = false;
    bottom_tab = 0;
    refresh(true);
    lay();
    render_to(dir + "/folded.png");
    tree_folded = false;
    show_panel = true;
    lay();
    // El APU: el forjado con su rendimiento y cuadrillas, la herramienta menor,
    // el resumen con el AIU y los dos informes en formato estándar.
    {
      go({"02#"}, "02.002");
      before();
      B().calc = 1;
      pb::Concept* x = B().ptr("02.002");
      x->rend = 12;
      for (auto& k : x->kids)
        if (k.code == "MO001" || k.code == "MO002") k.crew = k.code == "MO001" ? 1 : 2;
        else if (k.code == "EQ003") k.crew = 0.5;
      B().apu_apply("02.002");
      new_tools();
      ribbon->cur = 1;
      bottom_tab = 1;
      right_tab = 1;
      refresh(true);
      render_to(dir + "/apu.png");
      bottom_tab = 2;
      refresh(false);
      props->select((int)props->data.size() - 1, false);
      props->row_position((int)props->data.size() - 1);
      render_to(dir + "/apu-yield.png");
      ribbon->cur = 5;
      set_mode(M_SUMMARY);
      render_to(dir + "/apu-summary.png");
      pb::write_file(dir + "/apu-report.pdf", pb::report_pdf(pb::report_apu(B(), "02.002")));
      pb::write_file(dir + "/apu-budget.pdf", pb::report_pdf(pb::report_budget(B())));
      pb::write_file(dir + "/apu-report.xlsx", pb::report_xlsx(pb::report_apu(B())));
      undo(false);
      undo(false);
      ribbon->cur = 1;
      bottom_tab = 0;
      right_tab = 0;
      set_mode(M_BUDGET);
    }
    // La certificación: la primera según el avance y la segunda con lo de noviembre.
    {
      size_t nu = D().undo.size();
      new_cert();
      B().certs.back().name = tx::CT_SHOT_1;
      pb::cert_from_progress(B(), 0);
      new_cert();
      B().certs.back().name = tx::CT_SHOT_2;
      B().certs.back().day = B().certs[0].day + 30;
      for (auto& x : pb::cert_rows(B(), 1))
        if (!x.group && (x.code == "02.002" || x.code == "03.01.002" || x.code == "04.001" || x.code == "01.002"))
          B().certs.back().q[pb::Budget::mkey(x.parent, x.code)] = pb::round2(std::max(0.0, std::min(x.qty * 0.35, x.qty - x.prev)));
      B().touch();
      ribbon->cur = 6;
      set_mode(M_CERT);
      render_to(dir + "/cert.png");
      pb::write_file(dir + "/cert-report.pdf", pb::report_pdf(pb::report_cert(B(), 1)));
      while (D().undo.size() > nu) undo(false);
      ribbon->cur = 1;
      set_mode(M_BUDGET);
    }
    // El asistente IA: vacío, con sus sugerencias, y con una respuesta (hecha con los números de la obra, sin red).
    {
      ai_mock = "-";
      ribbon->cur = 7;
      message.clear();
      set_mode(M_AI);
      render_to(dir + "/ai-empty.png");
      ai_mock = ai_shot_answer();
      ai_ask(tx::Q_AI_SUMMARY);
      render_to(dir + "/ai.png");
      act(A_AI_NEW);
      ai_mock.clear();
      ribbon->cur = 1;
      set_mode(M_BUDGET);
    }
    // DMS_BUDGET_SHOT_OPEN=archivo: un presupuesto de verdad, abierto en su primer capítulo.
    if (const char* real = fl_getenv("DMS_BUDGET_SHOT_OPEN")) {
      auto t0 = std::chrono::steady_clock::now();
      auto lap = [&](const char* what) {
        auto t1 = std::chrono::steady_clock::now();
        std::printf("  %s: %lld ms\n", what, (long long)std::chrono::duration_cast<std::chrono::milliseconds>(t1 - t0).count());
        t0 = t1;
      };
      if (open_path(real)) {
        lap("abrir");
        const pb::Concept* r = B().get(B().root);
        if (r && !r->kids.empty()) {
          std::vector<std::string> p = {r->kids[0].code};
          const pb::Concept* c = B().get(p[0]);
          if (c && !c->kids.empty() && pb::is_group(B().kind(c->kids[0].code))) p.push_back(c->kids[0].code);
          const pb::Concept* last = B().get(p.back());
          go(p, last && !last->kids.empty() ? last->kids[0].code : "");
        }
        bottom_tab = 1;
        refresh(true);
        render_to(dir + "/real.png");
        lap("capítulo");
        if (D().line >= 0) enter_line(D().line);
        render_to(dir + "/real-inside.png");
        lap("partida");
        set_mode(M_GANTT);
        render_to(dir + "/real-gantt.png");
        lap("gantt");
        set_mode(M_BANK);
        render_to(dir + "/real-bank.png");
        lap("banco");
        set_mode(M_SUMMARY);
        render_to(dir + "/real-summary.png");
        lap("resumen");
        set_mode(M_BUDGET);
        close_doc(cur);
      }
    }
    // La licencia: la educativa y una profesional (firmada con la clave de las pruebas).
    {
      std::string keep_pk = lic_pk, keep_key = license_key;
      message.clear();
      show_license();
      render_to(dir + "/license.png");
      lic_pk = "c59359ad370ab810c4554138b13837cf641df3ba0b1e71d778fc55c01f2cefd5";
      activate_license("BIM30-QklNMzAtMXxULTF8QW5hIFDDqXJlenxPYnJhcyBQw6lyZXogUy5MLnwzfDIwOTktMTItMzF8MjAyNi0xMi0wOQ.y1BV5LEmPxZtxGS050k7Fz0iPfOYByYTd-kMdRXGZbcRWXpFT1W48KyB6qMnReTIizoJq-1jyhFn9r0wxfvqDQ");
      licscr->msg.clear();
      render_to(dir + "/license-pro.png");
      hide_license();
      lic_pk = keep_pk;
      license_key = keep_key;
      apply_license();
      message.clear();
    }
    // Documentos: el libro de Excel en su pestaña y la medición vinculada.
    {
      std::string xl = dir + "/" + tx::XS_FILE;
      pb::write_file(xl, pb::write_book_xlsx(sample_book()));
      go({"03#", "03.01#"}, "03.01.002");
      open_book(xl);
      sheetv->select(3, 1, false);
      sheetv->select(6, 1, true);
      message.clear();
      status();
      render_to(dir + "/book.png");
      pick_tab(0);
      go({"03#", "03.01#"}, "03.01.002");
      bottom_tab = 0;
      right_tab = 0;
      ribbon->cur = 2;
      act(A_MLINK);
      refresh(true);
      render_to(dir + "/book-link.png");
      undo(false);
      close_book(0);
      std::remove(xl.c_str());
      ribbon->cur = 1;
      message.clear();
      refresh(true);
    }
    // El presupuesto en PDF en su pestaña, con lo buscado resaltado; queda en la partida (se ve con la foto).
    std::string pdf_sample = dir + "/" + tx::PDF_SAMPLE;
    {
      pb::write_file(pdf_sample, pb::report_pdf(pb::report_budget(B())));
      go({"03#", "03.01#"}, "03.01.004");
      open_book(pdf_sample);
      pdfv->set_zoom(1.2);
      pdf_find_text(tx::PDF_SAMPLE_FIND);
      pdfv->st.top = 0;
      pdfv->redraw();
      message.clear();
      status();
      render_to(dir + "/pdf.png");
      act(A_BOOK_LINK);
      close_book(0);
      message.clear();
    }
    // El presupuesto en Word, con el título del capítulo elegido.
    {
      act(A_DOC_BUDGET);
      docv->set_zoom(1.05);
      docv->caret = {2, 0};
      docv->anchor = {2, pb::para_len(docv->para(2))};
      docv->top = 0;
      message.clear();
      status();
      render_to(dir + "/word.png");
      K().dirty = false;
      close_book((int)books.size() - 1);
      message.clear();
    }
    // Una foto de la obra en su pestaña, con un rectángulo para recortar, y las fotos de la partida.
    {
      std::string ph = dir + "/" + tx::IMG_SAMPLE;
      go({"03#", "03.01#"}, "03.01.004");
      bim_photo(ph, 1200, 800);
      open_book(ph);
      imgv->select(330, 150, 540, 470);
      message.clear();
      status();
      render_to(dir + "/image.png");
      act(A_BOOK_LINK);
      go({"03#", "03.01#"}, "03.01.004");
      bottom_tab = 4;
      right_tab = 0;
      refresh(true);
      render_to(dir + "/item-pics.png");
      undo(false);
      undo(false);
      close_book(0);
      std::remove(ph.c_str());
      std::remove(pdf_sample.c_str());
      bottom_tab = 0;
      message.clear();
      refresh(true);
    }
    // Bloqueada con PIN.
    if (pin_hash.empty()) set_pin("", "2468", "2468");
    lock();
    render_to(dir + "/lock.png");
    unlock("2468");
    std::printf("shots ok %s\n", dir.c_str());
    return 0;
  }
  int ui_test() {
    std::string tmp = fl_getenv("DMS_BUDGET_TMP") ? fl_getenv("DMS_BUDGET_TMP") : "/tmp";
    size(1440, 900);
    start_hidden();
    std::setvbuf(stdout, nullptr, _IONBF, 0);   // que se vea lo que falló aunque algo se rompa después
    int f = 0;
    auto chk = [&](bool ok, const char* what) {
      if (!ok) { std::printf("FAIL %s\n", what); f++; }
    };
    auto close_to = [](double a, double b) { return std::fabs(a - b) < 0.006; };
    render_to("");
    chk(docs.size() == 1 && D().name == tx::SAMPLE_DOC && B().root == "ACACIAS##", "empieza con el ejemplo (en la pestaña de la obra nueva)");
    chk(tree->root()->children() == 1 && tree->root()->child(0)->children() == 5, "árbol con cinco capítulos");
    chk(clines.size() == 5 && grid->data.size() == 6 && grid->data.back().total, "tabla de la raíz con su total");
    // Ir a un capítulo desde el árbol.
    auto* it = find_tree(tree->root(), {"03#", "03.01#"});
    chk(it != nullptr, "subcapítulo en el árbol");
    if (it) {
      tree->select_only(it, 0);
      D().chap = it->path;
      D().line = -1;
      refresh(false);
    }
    chk(chap() == "03.01#" && clines.size() == 4, "cuatro partidas de electricidad");
    pick_line(2);
    chk(sel_item() == "03.01.003" && meas->data.size() == 3 && meas->data.back().total, "mediciones de la iluminación de emergencia");
    chk(meas->data.size() == 3 && meas->data.back().cells[6] == pb::qty(24), "24 luminarias");
    chk(bim->f.floor[0] && bim->f.floor[3] && bim->f.ids.size() == 2, "el visor BIM resalta las plantas");
    render_to("");
    // Editar en la tabla: el margen y el precio de venta.
    edit_main(2, 7, "20");
    chk(close_to(B().margin_of("03.01.003"), 20), "margen de la partida");
    pb::Line l;
    B().line_in("03.01#", "03.01.003", l);
    chk(close_to(l.sprice, pb::round2(l.price * 1.2)), "precio de venta con el margen");
    edit_main(2, 8, pb::number(l.price * 1.5));
    B().line_in("03.01#", "03.01.003", l);
    chk(std::fabs(B().margin_of("03.01.003") - 50) < 0.05, "margen desde el precio de venta");
    undo(false);
    undo(false);
    chk(close_to(B().margin_of("03.01.003"), 15), "deshacer dos veces");
    undo(true);
    chk(close_to(B().margin_of("03.01.003"), 20), "rehacer");
    // Las mediciones mandan en la cantidad.
    bottom_tab = 0;
    lay();
    edit_meas(0, 1, "10");
    B().line_in("03.01#", "03.01.003", l);
    chk(close_to(l.qty, 28) && meas->data[2].cells[6] == pb::qty(28), "cambiar una medición");
    meas->cur_r = 1;
    add_meas(0);
    chk(B().measure("03.01#", "03.01.003")->lines.size() == 3, "añadir una línea de medición");
    edit_meas(2, 0, "Sótano");
    edit_meas(2, 1, "2");
    edit_meas(2, 5, "a*3");
    B().line_in("03.01#", "03.01.003", l);
    chk(close_to(l.qty, 34), "línea con fórmula");
    edit_meas(2, 5, "a*(3");
    chk(!message.empty() && close_to(l.qty, 34), "fórmula mal escrita: no cambia");
    // Recursos: material nuevo, del banco y porcentaje.
    new_resource(pb::K_MATERIAL);
    const pb::Concept* x = B().get("03.01.003");
    chk(x && x->kids.size() == 5 && B().kind(x->kids.back().code) == pb::K_MATERIAL && bottom_tab == 1, "añadir un material");
    std::string mt = x ? x->kids.back().code : "";
    edit_decomp(4, 2, "Señal fotoluminiscente");
    edit_decomp(4, 5, "12,5");
    edit_decomp(4, 4, "1");
    chk(B().get(mt) && B().get(mt)->name == "Señal fotoluminiscente" && close_to(B().get(mt)->price, 12.5), "nombre y precio del material");
    chk(add_existing("MO002", 0.1) && B().get("03.01.003")->kids.size() == 6, "un recurso del banco");
    new_resource(pb::K_LABOR);
    new_resource(pb::K_EQUIP);
    new_resource(pb::K_SUB);
    chk(B().get("03.01.003")->kids.size() == 9, "mano de obra, equipo y subcontrato");
    decomp->cur_r = 8;
    delete_decomp();
    chk(B().get("03.01.003")->kids.size() == 8, "quitar una línea de la descomposición");
    // El banco de precios: subir el precio de un material cambia las partidas.
    double before_total = B().total(B().root);
    set_mode(M_BANK);
    bank_filter = 1;
    fill_bank();
    int r = (int)(std::find(bank_codes.begin(), bank_codes.end(), "MT005") - bank_codes.begin());
    chk(r < (int)bank_codes.size() && bank->data[(size_t)r].cells[5] == "1", "el banco sabe dónde se usa");
    edit_bank(r, 4, "48,90");
    chk(close_to(B().get("MT005")->price, 48.9) && B().total(B().root) > before_total, "precio del banco en toda la obra");
    chk(apply_adjust(2, "10") && close_to(B().get("MO001")->price, 24.31), "ajustar la mano de obra un 10 %");
    set_mode(M_BUDGET);
    // Capítulos y partidas nuevos, duplicar, copiar, pegar, mover y borrar.
    D().chap = {};
    new_chapter(false);
    chk(chap() == "06#" && B().get("ACACIAS##")->kids.size() == 6, "capítulo nuevo");
    new_item();
    chk(clines.size() == 1 && clines[0].code == "06.001", "partida nueva");
    edit_main(0, 5, "100");
    edit_main(0, 4, "3");
    chk(close_to(B().total("06#"), 300), "partida sin descomponer: precio × cantidad");
    duplicate();
    chk(clines.size() == 2 && close_to(B().total("06#"), 600), "duplicar");
    move(-1);
    chk(D().line == 0 && clines[0].code != "06.001", "subir");
    grid->data[0].checked = grid->data[1].checked = true;
    copy_lines();
    chk(clip.top.size() == 2, "copiar dos partidas");
    paste_lines();
    chk(clines.size() == 4 && close_to(B().total("06#"), 1200), "pegar");
    for (auto& rr : grid->data) rr.checked = false;
    D().line = 3;
    delete_lines();
    chk(clines.size() == 3, "borrar");
    std::string err;
    chk(B().rename("06.001", "NUEVA", err) && B().get("NUEVA"), "renombrar");
    // Datos de la obra y márgenes para todas.
    chk(apply_settings("Las Acacias II", "Promotora", "eur", "18", "0", "13", "6", "10", true), "datos de la obra");
    chk(close_to(B().margin_of("03.01.004"), 18) && B().currency == "EUR" && B().get(B().root)->name == "Las Acacias II", "margen para todas");
    // Guardar en SQLite, abrir de nuevo y exportar/importar BC3.
    double total = B().total(B().root), sale = B().sale_total(B().root);
    chk(save_to(tmp + "/acacias"), "guardar en SQLite");
    chk(D().path == tmp + "/acacias.sqlite" && !D().dirty && D().name == "acacias", "la pestaña toma el nombre");
    chk(export_bc3(tmp + "/acacias.bc3") && export_xlsx(tmp + "/acacias.xlsx"), "exportar BC3 y Excel");
    chk(open_path(tmp + "/acacias.sqlite") && docs.size() == 2 && close_to(B().total(B().root), total) && close_to(B().sale_total(B().root), sale), "abrir la base");
    chk(open_path(tmp + "/acacias.bc3") && docs.size() == 3 && close_to(B().total(B().root), total), "abrir el BC3 exportado");
    std::string csv;
    pb::Budget xb;
    std::string xerr;
    chk(pb::read_file(tmp + "/acacias.xlsx", csv) && pb::is_zip(csv) && pb::parse_xlsx(csv, xb, xerr) && xb.get("03.01.004") &&
            close_to(xb.total(xb.root), total) && close_to(xb.sale_total(xb.root), sale),
        "Excel escrito: con los márgenes y al céntimo");
    // Importar el BC3 dentro de un capítulo de una obra nueva.
    new_doc();
    chk(import_into(tmp + "/acacias.bc3") && close_to(B().total(B().root), total), "importar un BC3");
    // Vista comparativa: copiar una partida arrastrando del origen al destino.
    new_doc();
    new_chapter(false);
    D().chap.clear();
    cmp_src = 0;
    set_mode(M_COMPARE);
    chk(mode == M_COMPARE && !nodesA.empty() && nodesB.size() == 1, "dos presupuestos lado a lado");
    int src = -1;
    for (size_t i = 0; i < nodesA.size(); i++)
      if (nodesA[i].code == "03.01.004") src = (int)i;
    chk(src >= 0, "la fotovoltaica en el origen");
    cmpA->select(src, false);
    cmp_drag(0, cmpA->x() + 50, cmpA->y() + 60);
    chk(ghost->visible(), "el rótulo al arrastrar");
    int bx = cmpB->x() + 80, by = 0;
    {
      int X, Y, W, H;
      cmpB->find_cell(Fl_Table::CONTEXT_CELL, 0, 1, X, Y, W, H);
      by = Y + H / 2;
    }
    cmp_drag(1, bx, by);
    chk(cmpB->drop_r == 0, "el destino marca dónde se suelta");
    cmp_drag(2, bx, by);
    chk(!ghost->visible() && B().get("01#") && B().get("01#")->kids.size() == 1 && B().get("03.01.004"), "soltar copia la partida");
    chk(B().measure("01#", "03.01.004") == nullptr && close_to(B().total(B().root), docs[0]->b.lines("03.01#")[3].amount), "con su importe");
    chk(copy_rows(-1) == 1 && B().get(B().root)->kids.size() == 2, "copiar al destino con el botón");
    set_mode(M_BUDGET);
    // Tema oscuro.
    act(A_THEME);
    chk(dark && pb::T().dark && grid->color() == pb::T().card, "modo oscuro");
    act(A_THEME);
    chk(!dark, "modo claro");
    // Buscar en toda la obra.
    switch_doc(0);
    Search->value("emergencia");
    search();
    chk(!hits.empty() && sel_code() == "03.01.003", "buscar");
    Search->value("nada-de-esto");
    search();
    chk(message.find("nada-de-esto") != std::string::npos, "sin resultados");
    // Doble clic en una partida: entrar en sus descompuestos y volver a subir.
    set_mode(M_BUDGET);
    go({"02#"}, "02.002");
    size_t nk = B().get("02.002")->kids.size();
    chk(enter_line(D().line) && inside_item() && chap() == "02.002" && clines.size() == nk, "doble clic: los descompuestos de la partida");
    chk(grid->cols[4].title == std::string(tx::COL_YIELD) && pMain->icons.size() == 1 && pMain->title.find("02  ›  02.002") != std::string::npos,
        "rendimiento, el camino y la flecha para subir");
    chk(!enter_line(0), "un material sin descomposición no se abre: se edita");
    {
      auto* ti = (pb::Item*)tree->first_selected_item();
      chk(ti && ti->path.size() >= 2 && ti->path[1] == "02.002", "el árbol marca la partida (o su línea), como en Odoo");
      // Una hoja del árbol (un recurso de la partida) elige su línea.
      pb::Item* part = find_tree(tree->root(), {"02#", "02.002"});
      chk(part && !part->leaf && part->children() == (int)nk && part->kind == pb::K_ITEM, "la partida en el árbol con sus descompuestos");
      if (part && part->children() > 1) {
        auto* lf = (pb::Item*)part->child(1);
        tree->select_only(lf, 1);
        chk(lf->leaf && chap() == "02.002" && sel_code() == lf->code && D().line == 1, "elegir un descompuesto en el árbol");
      }
    }
    act(A_MATERIAL);
    chk(B().get("02.002")->kids.size() == nk + 1, "un recurso nuevo va dentro de la partida");
    undo(false);
    chk(B().get("02.002")->kids.size() == nk && inside_item(), "deshacer sin salir de la partida");
    go_up();
    chk(chap() == "02#" && sel_code() == "02.002" && !inside_item(), "subir un nivel deja la partida elegida");
    chk(enter_line(D().line), "volver a entrar");
    act(A_ITEM);
    chk(chap() == "02#" && B().get("02#")->kids.size() == 3, "una partida nueva va en el capítulo, no dentro de otra");
    undo(false);
    go({"02#"}, "02.002");
    // Plegar el árbol y el visor BIM hacia los bordes.
    fold_tree(true);
    chk(edgeL->visible() && !pTree->visible() && grid->x() < 80, "árbol plegado al borde izquierdo");
    fold_tree(false);
    chk(!edgeL->visible() && pTree->visible(), "árbol desplegado");
    act(A_PANEL);
    chk(edgeR->visible() && !pRight->visible() && edgeR->x() + edgeR->w() > w() - 20, "visor plegado al borde derecho");
    act(A_PANEL);
    chk(!edgeR->visible() && pRight->visible(), "visor desplegado");
    // Bloquear con PIN.
    std::string keep_pin = pin_hash;
    pin_hash.clear();
    chk(!set_pin("", "12a4", "12a4") && !set_pin("", "1234", "1235") && pin_hash.empty(), "PIN no válido o distinto");
    chk(set_pin("", "1234", "1234") && pin_hash.find("1234") == std::string::npos && pin_ok("1234") && !pin_ok("4321"), "PIN guardado como resumen");
    lock();
    chk(locked && lockscr->visible() && !Menu1->active() && lockscr->x() == 0 && lockscr->w() == w(), "bloqueada: la pantalla tapa la ventana");
    quit();
    chk(locked, "no se cierra sin el PIN");
    chk(!unlock("9999") && locked && lockscr->error.find('1') != std::string::npos, "PIN incorrecto");
    chk(unlock("1234") && !locked && !lockscr->visible() && Menu1->active(), "desbloqueada");
    chk(!set_pin("0000", "5678", "5678") && set_pin("1234", "5678", "5678") && pin_ok("5678") && !pin_ok("1234"), "cambiar el PIN pide el actual");
    // El PIN cifrado (PBKDF2-SHA256 con sal) y el formato de antes, que se pone al día al desbloquear.
    chk(pb::starts_with(pin_hash, "pbkdf2$100000$") && pb::split(pin_hash, '$').size() == 4 && pb::split(pin_hash, '$')[2].size() == 32,
        "PIN: PBKDF2-SHA256 con sal");
    {
      std::string h1 = pin_hash_of("5678"), h2 = pin_hash_of("5678");
      chk(h1 != h2, "PIN: cada vez otra sal");
    }
    pin_hash = "0011aabb:" + pin_digest("0011aabb", "2468");
    chk(pin_ok("2468") && !pin_ok("1357"), "PIN: el formato de antes sigue valiendo");
    lock();
    chk(unlock("2468") && pb::starts_with(pin_hash, "pbkdf2$") && pin_ok("2468"), "PIN: al desbloquear pasa al formato nuevo");
    // La configuración local: idioma, cálculo por defecto, tema, paneles y PIN, de ida y vuelta.
    {
      bool kd = dark, kp = show_panel, kt = tree_folded;
      int kc = default_calc;
      default_calc = 1;
      dark = true;
      std::string txt = config_text();
      chk(txt.find("lang=" + std::string(tx::LANG_CODE)) != std::string::npos && txt.find("calc=apu") != std::string::npos && txt.find("pin=pbkdf2$") != std::string::npos &&
              txt.find("2468") == std::string::npos,
          "configuración: idioma, cálculo y PIN cifrado");
      std::string ph = pin_hash;
      default_calc = 0;
      dark = false;
      pin_hash.clear();
      parse_config(txt);
      chk(default_calc == 1 && dark && pin_hash == ph && lang_pref == tx::LANG_CODE, "configuración: se vuelve a leer igual");
      new_doc();
      chk(B().calc == 1, "configuración: una obra nueva con el cálculo por defecto (APU)");
      close_doc(cur);
      std::string other = std::string(tx::LANG_CODE) == "es" ? "en" : "es";
      apply_prefs(other == "en" ? 1 : 0, 0, false);
      chk(lang_pref == other && default_calc == 0 && !dark && config_text().find("lang=" + other) != std::string::npos, "preferencias: idioma y cálculo");
      lang_pref = tx::LANG_CODE;
      dark = kd; show_panel = kp; tree_folded = kt; default_calc = kc;
      apply_theme();
    }
    pin_hash = keep_pin;
    save_config();
    // Exportar a Excel y volver a abrirlo: lo mismo, al céntimo.
    {
      std::string xl = tmp + "/ui.xlsx";
      double t0 = B().total(B().root);
      chk(export_xlsx(tmp + "/ui"), "exportar a Excel");
      pb::Budget back;
      std::string raw, err;
      chk(pb::read_file(xl, raw) && pb::parse_any(xl, raw, back, err) && close_to(back.total(back.root), t0), "el Excel vuelve igual");
      size_t nd = docs.size();
      chk(open_path(xl) && docs.size() == nd + 1 && close_to(B().total(B().root), t0), "abrir el Excel en una pestaña");
      close_doc(cur);
    }
    // Copiar en un presupuesto y pegar en otro (y por el texto del portapapeles, entre ventanas).
    {
      switch_doc(0);
      set_mode(M_BUDGET);
      go({"02#"}, "02.002");
      double t02 = B().total("02.002") > 0 ? B().unit("02.002") : 0;
      copy_lines();
      std::string text = pb::clip_text(clip);
      new_doc();
      new_chapter(false);
      paste_lines(true);
      chk(B().get("02.002") && close_to(B().unit("02.002"), t02) && B().get("MO001") && clines.size() == 1, "pegar una partida en otro presupuesto");
      pb::Clip c2;
      chk(pb::clip_from_text(text, c2) && c2.top.size() == 1 && c2.c.count("02.002") && c2.c.count("MT001"), "lo copiado, como texto para otra ventana");
      new_doc();
      new_chapter(false);
      clip = c2;
      paste_lines(true);
      chk(B().get("02.002") && close_to(B().unit("02.002"), t02) && B().measure(chap(), "02.002"), "pegar desde otra ventana, con sus mediciones");
      close_doc(cur);
      close_doc(cur);
      switch_doc(0);
    }
    // La programación: el Gantt del ejemplo, editar, arrastrar, deshacer.
    {
      switch_doc(0);
      set_mode(M_GANTT);
      chk(mode == M_GANTT && ggrid->data.size() == sch.rows.size() && gantt->rows.size() == ggrid->data.size() && !gantt->links.empty(), "el Gantt del ejemplo");
      chk(sch.end > 50 && !sch.cycle && B().plan.status && !B().plan.ev.empty(), "programa, fecha de estado y valor ganado del ejemplo");
      int r = -1;
      for (size_t i = 0; i < ggrid->data.size(); i++)
        if (sch.rows[(size_t)ggrid->data[i].tag].code == "04.002") r = (int)i;
      chk(r >= 0, "la partida en el Gantt");
      pick_gantt(r);
      chk(ficha->data.size() > 10 && ficha->data[0].cells[1] == "04.002", "la ficha de la actividad");
      int end0 = sch.end;
      size_t nu = D().undo.size();
      edit_gantt(r, 2, "40");
      chk(B().plan.t["04.002"].dur == 40 && D().undo.size() == nu + 1, "duración manual");
      edit_gantt(r, 5, "04.001FC+3");
      chk(B().plan.t["04.002"].preds.size() == 1 && B().plan.t["04.002"].preds[0].lag == 3, "predecesoras escritas");
      edit_gantt(r, 5, "NO-EXISTE");
      chk(B().plan.t["04.002"].preds.size() == 1, "una predecesora que no existe no se guarda");
      gantt_drag(r, 5, 0);
      chk(B().plan.t["04.002"].cons == pb::C_SNET && B().plan.t["04.002"].cdate, "arrastrar la barra: No comenzar antes del");
      undo(false);
      undo(false);
      undo(false);
      chk(B().plan.t["04.002"].dur < 0 && pb::schedule(B()).end == end0, "deshacer los cambios del programa");
      // La ficha: fecha límite que no se cumple.
      pick_gantt(r);
      edit_ficha(FI_DL_R, 1, pb::show_date(pb::Cal(B().plan).date(10)));
      chk(B().plan.t["04.002"].deadline && sch.rows[(size_t)sch.at["04.002"]].late && sch.rows[(size_t)sch.at["04.002"]].tf < 0, "fecha límite: holgura negativa");
      undo(false);
      // Recursos: máximo y redistribución.
      plan_tab = 1;
      fill_plan();
      int mo = -1;
      for (size_t i = 0; i < res_use.size(); i++)
        if (res_use[i].code == "MO002") mo = (int)i;
      chk(mo >= 0, "el peón en recursos");
      edit_res(mo, 4, "1");
      res_sel = "MO002";
      chk(B().plan.maxu["MO002"] == 1, "máximo de unidades");
      act(A_LEVEL);
      double peak = 0;
      for (auto& u : pb::usage(B(), pb::schedule(B())))
        if (u.code == "MO002") peak = u.peak;
      chk(peak <= pb::capacity(B(), "MO002") + 1e-6 || can(A_UNLEVEL), "redistribuir: no pasa del máximo (o se movió lo que cabe)");
      act(A_UNLEVEL);
      chk(!can(A_UNLEVEL), "quitar la redistribución");
      // Calendario y fecha de estado.
      chk(apply_calendar("02/03/2026", 0, "19/03/2026", "8", "2"), "calendario");
      chk(B().plan.holidays.size() == 1 && B().plan.week == "1111100", "festivos del calendario");
      chk(!apply_calendar("32/13/2026", 0, "", "8", "2"), "una fecha mala no se guarda");
      chk(set_status("15/04/2026", false) && B().plan.status == pb::days_from_civil(2026, 4, 15), "fecha de estado");
      act(A_UPDATE);
      chk(B().plan.t["01.001"].done == 100, "actualizar según lo programado");
      plan_tab = 2;
      fill_plan();
      chk(scurve->e.bac > 0 && !scurve->plan.empty(), "la curva S");
      // XML de programación y Plantilla 2000.
      chk(export_plan_xml(tmp + "/ui-plan"), "exportar la programación en XML");
      pb::Plan keep = B().plan;
      before();
      B().plan = pb::Plan();
      chk(import_plan_xml(tmp + "/ui-plan.xml") && pb::schedule(B()).end == pb::schedule([&] { pb::Budget x = B(); x.plan = keep; return x; }()).end,
          "importar la programación en XML");
      double t0 = B().total(B().root);
      chk(export_p2000(tmp + "/ui-p2000"), "exportar en Plantilla 2000");
      size_t nd = docs.size();
      chk(open_path(tmp + "/ui-p2000.xlsx") && docs.size() == nd + 1 && close_to(B().total(B().root), t0), "abrir la Plantilla 2000, al céntimo");
      close_doc(cur);
      switch_doc(0);
      plan_tab = 0;
      set_mode(M_BUDGET);
    }
    // El APU: cálculo, rendimiento, cuadrilla, herramienta menor y los informes.
    {
      set_mode(M_BUDGET);
      go({"02#"}, "02.002");
      double std_total = B().total(B().root);
      size_t nk = B().get("02.002")->kids.size();
      act(A_CALC);
      chk(B().calc == 1 && checked(A_CALC), "APU: el tipo de cálculo cambia");
      chk(decomp->data.size() > nk && decomp->data[0].tag == -1 && decomp->data[1].tag >= 0, "APU: la descomposición por grupos");
      edit_props(9, 1, "12 m3/jornada");
      chk(close_to(B().get("02.002")->rend, 12), "APU: el rendimiento de la partida");
      edit_decomp(decomp_row(2), 4, "1");
      chk(close_to(B().get("02.002")->kids[2].crew, 1) && close_to(B().get("02.002")->kids[2].qty, 8.0 / 12), "APU: la cuadrilla da la cantidad (1 × 8 h / 12)");
      edit_decomp(decomp_row(3), 5, "0,5");
      chk(close_to(B().get("02.002")->kids[3].qty, 0.5) && B().get("02.002")->kids[3].crew == 0, "APU: la cantidad a mano");
      new_tools();
      const pb::Concept* x = B().get("02.002");
      chk(x->kids.size() == nk + 1 && B().get(x->kids.back().code)->pbase == 1 && close_to(x->kids.back().qty, 0.05), "APU: la herramienta menor");
      std::string rp = tmp + "/ui-rep";
      chk(export_report(true, true, rp + "-apu") && export_report(true, false, rp + "-apu") && export_report(false, true, rp + "-budget") &&
              export_report(false, false, rp + "-budget"),
          "APU: los informes en PDF y en Excel");
      std::string raw;
      chk(pb::read_file(rp + "-apu.pdf", raw) && raw.compare(0, 5, "%PDF-") == 0 && pb::read_file(rp + "-budget.xlsx", raw) && pb::is_zip(raw), "APU: los archivos de los informes");
      chk(apply_settings("Las Acacias II", "Promotora", "eur", "18", "0", "13", "6", "10", false, 1, "8", "4", "6", 0) && close_to(B().adm, 8) &&
              close_to(B().uti, 6) && !B().iva_u,
          "APU: el AIU en los datos de la obra");
      for (int i = 0; i < 6; i++) undo(false);
      chk(B().calc == 0 && close_to(B().total(B().root), std_total) && B().get("02.002")->kids.size() == nk, "APU: deshacer");
    }
    // La certificación de obra: nueva, lo actual a mano, a origen, %, según el avance, todo lo pendiente.
    {
      set_mode(M_BUDGET);
      act(A_CERT_NEW);
      chk(mode == M_CERT && B().certs.size() == 1 && cert_k() == 0 && !certgrid->data.empty(), "certificación: nueva");
      int r = -1;
      for (size_t i = 0; i < certgrid->data.size(); i++)
        if (certgrid->data[i].tag >= 0 && crows[(size_t)certgrid->data[i].tag].code == "01.002") r = (int)i;
      chk(r >= 0, "certificación: la partida en la tabla");
      edit_cert(r, 6, "2");
      chk(close_to(pb::cert_qty(B(), 0, pb::Budget::mkey("01#", "01.002")), 2), "certificación: lo actual");
      act(A_CERT_NEW);
      edit_cert(r, 7, "5");
      chk(B().certs.size() == 2 && close_to(pb::cert_qty(B(), 1, pb::Budget::mkey("01#", "01.002")), 3), "certificación: a origen menos lo anterior");
      edit_cert(r, 8, "100");
      chk(close_to(pb::cert_qty(B(), 1, pb::Budget::mkey("01#", "01.002")), 4), "certificación: el % a origen");
      chk(set_cert_data("30/11/2026", "Noviembre", "10") && B().certs[1].name == "Noviembre" && close_to(B().retention, 10), "certificación: fecha, nombre y retención");
      act(A_CERT_PREV);
      chk(cert_k() == 0 && can(A_CERT_NEXT) && !can(A_CERT_PREV), "certificación: ir a la anterior");
      act(A_CERT_NEXT);
      act(A_CERT_REST);
      pb::CertTotals t = pb::cert_totals(crows);
      chk(std::fabs(t.origin - t.budget) < 0.1, "certificación: todo lo pendiente");
      std::string cp = tmp + "/ui-cert";
      std::string raw;
      chk(export_cert(true, cp) && export_cert(false, cp) && pb::read_file(cp + ".pdf", raw) && raw.compare(0, 5, "%PDF-") == 0, "certificación: PDF y Excel");
      act(A_CERT_DEL);
      chk(B().certs.size() == 1, "certificación: eliminar la última");
      for (int i = 0; i < 8; i++) undo(false);
      chk(B().certs.empty(), "certificación: deshacer");
      set_mode(M_BUDGET);
      ribbon->cur = 1;
    }
    // La IA: JSON, los eventos del streaming, el cuerpo de la petición y el chat (sin red).
    {
      bool ok = false;
      pb::Json j = pb::parse_json("{\"a\":[1,2.5,\"x\\u00e9\\ud83d\\ude00\"],\"b\":{\"c\":true,\"d\":null}}", &ok);
      chk(ok && j["a"][1].n == 2.5 && j["a"][2].str() == "x\xc3\xa9\xf0\x9f\x98\x80" && j["b"]["c"].b, "IA: leer JSON");
      chk(pb::jstr("a\"b\\\n\x01") == "\"a\\\"b\\\\\\n\\u0001\"", "IA: escribir JSON");
      std::vector<std::pair<int, std::string>> ev;
      pb::SseState s1;
      pb::sse_feed(s1, pb::sse_of("Hola mundo, \xc2\xbfqu\xc3\xa9 tal? Una respuesta algo m\xc3\xa1s larga que un trozo."), ev);
      std::string got;
      for (auto& [k, t] : ev)
        if (k == pb::EV_TEXT) got += t;
      chk(got == "Hola mundo, \xc2\xbfqu\xc3\xa9 tal? Una respuesta algo m\xc3\xa1s larga que un trozo." && ev.size() > 2 && pb::sse_finish(s1, 0).first == pb::EV_DONE, "IA: streaming");
      pb::SseState s2;
      ev.clear();
      pb::sse_feed(s2, "data: {\"type\":\"content_block_delta\",\"delta\":{\"type\":\"text_delta\",\"text\":\"A\"}}\n"
                       "data: {\"type\":\"content_block_start\",\"content_block\":{\"type\":\"fallback\"}}\n"
                       "data: {\"type\":\"content_block_delta\",\"delta\":{\"type\":\"text_delta\",\"text\":\"B\"}}\n", ev);
      chk(ev.size() == 3 && ev[1].first == pb::EV_RESTART && ev[2].second == "B", "IA: el respaldo descarta lo anterior");
      pb::SseState s3;
      pb::sse_feed(s3, "data: {\"type\":\"content_block_delta\",\"delta\":{\"type\":\"text_delta\",\"text\":\"A\"}}\ndata: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"refusal\"}}\n\n200\n", ev);
      chk(pb::sse_finish(s3, 0).second == std::string(tx::ERR_AI_REFUSAL), "IA: declina");
      pb::SseState s4;
      pb::sse_feed(s4, "{\"type\":\"error\",\"error\":{\"type\":\"authentication_error\",\"message\":\"invalid x-api-key\"}}\n401\n", ev);
      chk(pb::sse_finish(s4, 0).second == std::string(tx::ERR_AI_KEY), "IA: clave mala");
      pb::SseState s5;
      chk(pb::sse_finish(s5, 6).second == std::string(tx::ERR_AI_NETWORK) && pb::sse_finish(s5, -1).second == std::string(tx::ERR_NO_CURL_AI), "IA: sin red ni curl");
      pb::SseState s6;
      pb::sse_feed(s6, "event: error\ndata: {\"type\":\"error\",\"error\":{\"type\":\"overloaded_error\",\"message\":\"Overloaded\"}}\n\n200\n", ev);
      chk(pb::sse_finish(s6, 0).second == std::string(tx::ERR_AI_BUSY), "IA: saturada");
      pb::SseState s7;
      pb::sse_feed(s7, "data: {\"type\":\"content_block_delta\",\"delta\":{\"type\":\"text_delta\",\"text\":\"A\"}}\ndata: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"max_tokens\"}}\n200", ev);
      chk(pb::sse_finish(s7, 0).first == pb::EV_CUT, "IA: respuesta cortada");
      auto ls = pb::ai_lines("## T\xc3\xadtulo\n**negrita** y `x`\n- uno\n  * dos");
      chk(ls.size() == 4 && ls[0].second && ls[0].first == "T\xc3\xadtulo" && ls[1].first == "negrita y x" && ls[2].first == "\xe2\x80\xa2 uno" && ls[3].first == "  \xe2\x80\xa2 dos",
          "IA: el texto en limpio");
      // Lo que ve la IA: el cierre, los capítulos y la partida elegida con su descompuesto.
      set_mode(M_BUDGET);
      go({"02#"}, "02.002");
      const pb::Concept* fx = B().get("02.002");
      std::string ctx = pb::ai_context(B(), sel_item());
      chk(sel_item() == "02.002" && ctx.find(pb::number(B().total(B().root))) != std::string::npos &&
              ctx.find(pb::fmt(tx::AI_C_FOCUS, {"02.002", fx->name, fx->unit, pb::number(B().unit("02.002"))})) != std::string::npos &&
              ctx.find("03.01.002") != std::string::npos,
          "IA: los datos de la obra");
      chk(can(A_AI_EXPLAIN) && can(A_AI_SUMMARY) && !can(A_AI_NEW) && !can(A_AI_STOP) && !can(A_AI_COPY), "IA: botones al empezar");
      ai_mock = "Primera **respuesta**\n- con una lista";
      act(A_AI_EXPLAIN);
      chk(mode == M_AI && ribbon->cur == 7 && D().chat.size() == 2 && D().chat[1].text == ai_mock && D().chat[1].state == pb::AI_OK && !D().ai_job &&
              D().chat[0].api.compare(0, 7, "<obra>\n") == 0 && D().chat[0].text.find("02.002") != std::string::npos,
          "IA: preguntar por la partida");
      ai_mock = "Segunda";
      ai_ask("\xc2\xbfY el cap\xc3\xadtulo 03?");
      chk(D().chat.size() == 4 && D().chat[2].api == D().chat[2].text && D().chat[3].text == "Segunda", "IA: los datos solo van si cambian");
      D().chat.push_back({true, "x", "x"});
      D().chat.push_back({false, "fallo", "", pb::AI_ERROR});
      pb::Json b = pb::parse_json(pb::ai_body(ai_model, D().chat), &ok);
      chk(ok && b["model"].str() == "claude-opus-5-5" && b["stream"].b && b["fallbacks"].str() == "default" && b["output_config"]["effort"].str() == "medium" &&
              b["max_tokens"].n == 64000 && b["system"].str() == tx::AI_SYSTEM && b["messages"].a.size() == 4 && b["messages"][1]["role"].str() == "assistant" &&
              b["messages"][3]["content"].str() == "Segunda" && b["cache_control"]["type"].str() == "ephemeral",
          "IA: el cuerpo de la petición (sin los turnos que fallaron)");
      D().chat.resize(4);
      chk(can(A_AI_COPY) && can(A_AI_NEW), "IA: copiar y chat nuevo");
      act(A_AI_COPY);
      chk(message == tx::MSG_AI_COPIED, "IA: copiar la respuesta");
      render_to("");
      act(A_AI_NEW);
      chk(D().chat.empty() && D().ai_ctx.empty() && mode == M_AI, "IA: chat nuevo");
      // La clave (en las pruebas, en un archivo de la carpeta de configuración, solo para el usuario).
      if (fl_getenv("DMS_BUDGET_CONFIG")) {
        chk(set_ai("sk-ant-prueba", "", false) && ai_key() == "sk-ant-prueba" && ai_model == pb::AI_MODEL, "IA: guardar la clave");
#ifndef _WIN32
        struct stat sb;
        chk(stat((config_dir() + "/anthropic.key").c_str(), &sb) == 0 && (sb.st_mode & 0777) == 0600, "IA: la clave solo la lee el usuario");
#endif
        std::string cfg;
        pb::read_file(config_path(), cfg);
        chk(cfg.find("sk-ant") == std::string::npos, "IA: la clave no va en presupuestos.cfg");
        // DMS_BUDGET_AI_URL: un servidor local que contesta en streaming (curl de verdad, en otro hilo).
        if (fl_getenv("DMS_BUDGET_AI_URL")) {
          Fl::lock();
          ai_mock.clear();
          ai_ask("Hola");
          for (int i = 0; i < 300 && D().ai_job; i++) Fl::wait(0.05);
          chk(D().chat.size() == 2 && D().chat[1].state == pb::AI_OK && D().chat[1].text == "Hola desde el servidor de prueba, con \xc3\xb1 y acentos.", "IA: streaming con curl");
          act(A_AI_NEW);
        }
        chk(set_ai("", "", true) && ai_key().empty(), "IA: borrar la clave");
        ai_mock.clear();
        ai_ask("Hola");
        chk(D().chat.size() == 2 && D().chat[1].state == pb::AI_ERROR && D().chat[1].text == tx::ERR_AI_NO_KEY && !D().ai_job, "IA: sin clave");
        act(A_AI_NEW);
      }
      ribbon->cur = 1;
      set_mode(M_BUDGET);
    }
    // La licencia: educativa sin clave; una clave firmada (aquí, con la clave de las pruebas) la hace profesional.
    {
      std::string keep_pk = lic_pk, keep_key = license_key;
      auto has = [](const std::string& s, const std::string& w) { return s.find(w) != std::string::npos; };
      license_key.clear();
      apply_license();
      message.clear();
      status();
      chk(license.state == pb::lic::L_EDU && pb::lic::report_mark() == tx::LIC_MARK && has(win_title(), tx::LIC_EDU) && has(Status->text(), tx::LIC_ST_EDU),
          "licencia: educativa sin clave");
      chk(has(win_title(), std::string("(") + tx::APP_VERSION + ")") && std::string(tx::APP_VERSION).find('.') != std::string::npos, "la versión entre paréntesis en el título");
      pb::Report rp;
      rp.title = "Prueba";
      rp.heads = {"A"};
      rp.w = {10};
      rp.right = {false};
      chk(has(pb::report_pdf(rp), pb::to_ansi(tx::LIC_MARK)), "licencia: la marca en el pie del PDF");
      show_license();
      chk(licscr->visible() && !Menu1->active() && !licscr->remove->visible(), "licencia: se abre");
      render_to("");
      chk(!activate_license("  ") && licscr->msg == tx::LIC_ERR_EMPTY, "licencia: sin clave");
      chk(!activate_license("BIM30-hola.adios") && licscr->msg == tx::LIC_ERR_BAD, "licencia: clave falsa");
      chk(!activate_license("BIM30-QklNMzAtMXxULTF8QW5hIFDDqXJlenxPYnJhcyBQw6lyZXogUy5MLnwzfDIwOTktMTItMzF8MjAyNi0xMi0wOQ.y1BV5LEmPxZtxGS050k7Fz0iPfOYByYTd-kMdRXGZbcRWXpFT1W48KyB6qMnReTIizoJq-1jyhFn9r0wxfvqDQ") && licscr->msg == tx::LIC_ERR_BAD, "licencia: firmada con otra clave");
      lic_pk = "c59359ad370ab810c4554138b13837cf641df3ba0b1e71d778fc55c01f2cefd5";
      chk(!activate_license("BIM30-QklNMzAtMXxULTN8Q2FkdWNhZGF8WHwxfDIwMjAtMDEtMDF8MjAxOS0wMS0wMQ.QbviYeMwGuKBauNnIeUlbYNH8js5nOMr8MzGByuNUNTOViwz_m5x0e41eTlTKHn4yLv1-eVuXdgJdAdi75ITBg") && has(licscr->msg, "2020-01-01") && license.state == pb::lic::L_EDU, "licencia: caducada");
      std::string k = "BIM30-QklNMzAtMXxULTF8QW5hIFDDqXJlenxPYnJhcyBQw6lyZXogUy5MLnwzfDIwOTktMTItMzF8MjAyNi0xMi0wOQ.y1BV5LEmPxZtxGS050k7Fz0iPfOYByYTd-kMdRXGZbcRWXpFT1W48KyB6qMnReTIizoJq-1jyhFn9r0wxfvqDQ";
      k.insert(40, "\n  ");
      chk(activate_license(" " + k + " ") && license.state == pb::lic::L_PRO && license.holder == "Ana Pérez" && licscr->msg_ok && licscr->remove->visible(),
          "licencia: activada");
      chk(pb::lic::report_mark().empty() && !has(win_title(), tx::LIC_EDU) && has(config_text(), "license=BIM30-QklNMzAtMXxULTF8QW5hIFDDqXJlenxPYnJhcyBQw6lyZXogUy5MLnwzfDIwOTktMTItMzF8MjAyNi0xMi0wOQ.y1BV5LEmPxZtxGS050k7Fz0iPfOYByYTd-kMdRXGZbcRWXpFT1W48KyB6qMnReTIizoJq-1jyhFn9r0wxfvqDQ\n") && !has(pb::report_pdf(rp), pb::to_ansi(tx::LIC_MARK)),
          "licencia: profesional sin marca y guardada");
      render_to("");
      license_key.clear();
      parse_config(config_text() + "license=BIM30-QklNMzAtMXxULTF8QW5hIFDDqXJlenxPYnJhcyBQw6lyZXogUy5MLnwzfDIwOTktMTItMzF8MjAyNi0xMi0wOQ.y1BV5LEmPxZtxGS050k7Fz0iPfOYByYTd-kMdRXGZbcRWXpFT1W48KyB6qMnReTIizoJq-1jyhFn9r0wxfvqDQ\n");
      apply_license();
      chk(license.state == pb::lic::L_PRO && license.seats == 3, "licencia: se lee del archivo de configuración");
      remove_license();
      chk(license.state == pb::lic::L_EDU && !has(config_text(), "license=") && pb::lic::report_mark() == tx::LIC_MARK, "licencia: quitada");
      hide_license();
      chk(!licscr->visible() && Menu1->active(), "licencia: se cierra");
      lic_pk = keep_pk;
      license_key = keep_key;
      apply_license();
      message.clear();
    }
    // Documentos: un libro de Excel en su pestaña, editarlo y asociar unas celdas a la medición.
    {
      std::string xl = tmp + "/cuadros.xlsx";
      pb::write_file(xl, pb::write_book_xlsx(sample_book()));
      int nd = (int)docs.size();
      chk(open_book(xl) && books.size() == 1 && cur_book == 0 && ribbon->cur == RT_DOCS, "libro: se abre en su pestaña");
      render_to("");
      chk(doctabs->names.size() == (size_t)nd + 1 && doctabs->cur == nd && doctabs->icons.back() == pb::I_XLSX && sheetv->visible() && !pMain->visible() && !pTree->visible(),
          "libro: la pestaña, con su icono, y la hoja en lugar del presupuesto");
      chk(win_title().find("cuadros.xlsx") != std::string::npos, "libro: su nombre a la vista");
      pb::Book& bk = K().b;
      chk(bk.sheets.size() == 2 && bk.sheets[0].name == tx::XS_SHEET && std::fabs(bk.value(0, 7, 1).n - 17) < 1e-9 && std::fabs(bk.value(0, 7, 3).n - 7754) < 0.006,
          "libro: hojas y fórmulas calculadas");
      // Elegir B4:B7: la suma en la barra de estado.
      sheetv->select(3, 1, false);
      sheetv->select(6, 1, true);
      chk(link_src.ok && link_src.range == "B4:B7" && link_src.count == 4 && std::fabs(link_src.sum - 17) < 1e-9 && link_src.sheet == tx::XS_SHEET, "libro: lo elegido y su suma");
      chk(std::string(Status->text()).find(pb::fmt(tx::ST_BOOK, {"B4:B7", pb::gen_num(17), pb::gen_num(4.25), "4"})) != std::string::npos, "libro: suma, promedio y recuento abajo");
      // Escribir: un número, una fórmula en español, deshacer.
      sheetv->set_cell(8, 1, "2,5");
      chk(bk.sheets[0].cells[{8, 1}].in == "2.5" && K().dirty && D().name != K().name, "libro: escribir un número");
      sheetv->set_cell(9, 1, "=SUMA(B4:B7)*2");
      chk(bk.sheets[0].cells[{9, 1}].in == "=SUM(B4:B7)*2" && std::fabs(bk.value(0, 9, 1).n - 34) < 1e-9, "libro: una fórmula en español");
      act(A_UNDO);
      act(A_UNDO);
      chk(!bk.sheets[0].at(8, 1) && !bk.sheets[0].at(9, 1), "libro: deshacer");
      act(A_REDO);
      chk(bk.sheets[0].at(8, 1) != nullptr, "libro: rehacer");
      act(A_UNDO);
      // Copiar y pegar una fórmula: las referencias se mueven.
      sheetv->select(7, 3, false);
      sheetv->copy();
      sheetv->select(7, 2, false);
      sheetv->paste_text(sheetv->clip_text);
      chk(bk.sheets[0].at(7, 2) && bk.sheets[0].at(7, 2)->in == "=SUM(C4:C7)", "libro: pegar una fórmula mueve sus referencias");
      act(A_UNDO);
      // Autosuma bajo una columna.
      sheetv->select(3, 2, false);
      sheetv->select(6, 2, true);
      act(A_BOOK_SUM);
      chk(bk.sheets[0].at(7, 2) && bk.sheets[0].at(7, 2)->in == "=SUM(C4:C7)", "libro: autosuma");
      act(A_UNDO);
      // Hojas: una nueva, renombrarla, quitarla.
      act(A_SHEET_ADD);
      chk(bk.sheets.size() == 3 && sheetv->st.sheet == 2, "libro: hoja nueva");
      chk(rename_sheet_to(2, "Resumen") && bk.sheets[2].name == "Resumen" && !rename_sheet_to(2, tx::XS_SHEET), "libro: renombrar la hoja");
      act(A_SHEET_DEL);
      chk(bk.sheets.size() == 2, "libro: quitar la hoja");
      sheetv->st.sheet = 0;
      render_to("");
      // Asociar B4:B7 a «Cuadros de distribución» (03.01.002).
      sheetv->select(3, 1, false);
      sheetv->select(6, 1, true);
      // la obra de ejemplo, la que tiene la electricidad
      int sample = 0;
      for (int k = 0; k < nd; k++)
        if (docs[(size_t)k]->b.get("03.01.002")) { sample = k; break; }
      pick_tab(sample);
      chk(cur_book < 0 && pMain->visible() && !sheetv->visible(), "libro: volver al presupuesto");
      auto* ch = find_tree(tree->root(), {"03#", "03.01#"});
      if (ch) {
        tree->select_only(ch, 0);
        D().chap = ch->path;
        D().line = -1;
        refresh(false);
      }
      pick_line(1);
      chk(sel_item() == "03.01.002" && can(A_MLINK), "vínculo: la partida elegida y el botón activo");
      size_t nlines = B().measure("03.01#", "03.01.002") ? B().measure("03.01#", "03.01.002")->lines.size() : 0;
      act(A_MLINK);
      pb::Line l;
      B().line_in("03.01#", "03.01.002", l);
      const pb::Measure* me = B().measure("03.01#", "03.01.002");
      chk(me && me->lines.size() == nlines + 1 && me->lines.back().xrange == "B4:B7" && me->lines.back().xfile == xl, "vínculo: una línea nueva con su libro y sus celdas");
      chk(me && std::fabs(me->lines.back().partial - 17) < 1e-6 && l.measured, "vínculo: la cantidad sale de la suma");
      double before_qty = l.qty;
      render_to("");
      // Cambiar el libro: al volver a la obra, la medición se pone al día.
      pick_tab(nd);
      sheetv->set_cell(6, 1, "9");
      chk(std::fabs(K().b.range_sum({0, 3, 1, 6, 1}) - 22) < 1e-9, "vínculo: cambia el libro");
      pick_tab(sample);
      B().line_in("03.01#", "03.01.002", l);
      chk(std::fabs(l.qty - before_qty - 5) < 1e-6 && message.find(pb::fmt(tx::MSG_LINKS, {"1", "1"})) == 0, "vínculo: al volver, la cantidad al día");
      act(A_UNDO);
      B().line_in("03.01#", "03.01.002", l);
      chk(std::fabs(l.qty - before_qty) < 1e-6, "vínculo: deshacer la puesta al día");
      // Guardar el libro y cerrarlo; «Actualizar vínculos» lo lee del disco.
      pick_tab(nd);
      chk(save_book(false) && !K().dirty, "libro: guardar");
      close_book(0);
      chk(books.empty() && cur_book < 0 && doctabs->names.size() == (size_t)nd, "libro: cerrar su pestaña");
      act(A_LINK_REFRESH);
      B().line_in("03.01#", "03.01.002", l);
      chk(std::fabs(l.qty - before_qty - 5) < 1e-6, "vínculo: actualizar desde el archivo");
      // Un libro nuevo sin guardar: el vínculo «*nombre» pasa al archivo al guardarlo.
      act(A_BOOK_NEW);
      chk(books.size() == 1 && K().b.sheets.size() == 1 && K().path.empty(), "libro nuevo");
      sheetv->set_cell(0, 0, "12");
      sheetv->select(0, 0, false);
      act(A_BOOK_LINK);
      me = B().measure("03.01#", "03.01.002");
      chk(cur_book < 0 && me && me->lines.back().xfile == "*" + books[0]->name, "vínculo: con un libro sin guardar");
      pick_tab(nd);
      chk(save_book_to(tmp + "/nuevo.xlsx", false) && B().measure("03.01#", "03.01.002")->lines.back().xfile == tmp + "/nuevo.xlsx", "vínculo: al guardar el libro, su archivo");
      close_book(0);
      // CSV
      pb::write_file(tmp + "/datos.csv", "Zona;Metros\nP1;12,5\nP2;7,5\n");
      chk(open_book(tmp + "/datos.csv") && K().kind == 2 && K().sep == ';' && std::fabs(K().b.value(0, 1, 1).n - 12.5) < 1e-9, "libro: abrir un CSV");
      close_book(0);
      // Un archivo que no es un libro.
      pb::write_file(tmp + "/roto.xlsx", "no es un zip");
      message.clear();
      chk(!open_book(tmp + "/roto.xlsx") && books.empty(), "libro: un xlsx roto no se abre");
      render_to("");
      message.clear();
    }
    // Imágenes: una foto en su pestaña, girarla, recortarla, cambiarle el tamaño, guardarla y añadirla a una partida.
    {
      int nd = (int)docs.size();
      int sample = 0;
      for (int k = 0; k < nd; k++)
        if (docs[(size_t)k]->b.get("03.01.002")) { sample = k; break; }
      std::string ph = tmp + "/obra.png";
      bim_photo(ph, 300, 200);
      chk(open_book(ph) && cur_book == 0 && is_img() && K().pic.w == 300 && K().pic.h == 200, "imagen: se abre en su pestaña");
      render_to("");
      chk(doctabs->icons.back() == pb::I_IMAGE && imgv->visible() && !sheetv->visible() && !pMain->visible(), "imagen: su pestaña y el visor");
      bool crop_btn = false, sum_btn = false;
      for (auto& g : ribbon->tabs[RT_DOCS].groups)
        for (auto& bt : g) { crop_btn = crop_btn || bt.action == A_IMG_CROP; sum_btn = sum_btn || bt.action == A_BOOK_SUM; }
      chk(crop_btn && !sum_btn && can(A_IMG_ROTL) && !can(A_IMG_CROP) && !can(A_BOOK_SUM), "imagen: la cinta con sus botones");
      act(A_IMG_ROTR);
      chk(K().pic.w == 200 && K().pic.h == 300 && K().dirty, "imagen: girar a la derecha");
      act(A_UNDO);
      chk(K().pic.w == 300 && K().pic.h == 200, "imagen: deshacer");
      act(A_IMG_FLIPH);
      act(A_IMG_FLIPH);
      chk(K().pundo.size() == 2, "imagen: voltear dos veces");
      imgv->select(50, 20, 120, 80);
      chk(can(A_IMG_CROP) && std::string(Status->text()).find(pb::fmt(tx::ST_IMG_SEL, {"120", "80", "50", "20"})) != std::string::npos, "imagen: la selección en la barra de estado");
      act(A_IMG_CROP);
      chk(K().pic.w == 120 && K().pic.h == 80 && !imgv->sel, "imagen: recortar");
      chk(image_resize_to("50%") && K().pic.w == 60 && K().pic.h == 40, "imagen: cambiar el tamaño en %");
      chk(!image_resize_to("abc") && image_resize_to("90") && K().pic.w == 90 && K().pic.h == 60, "imagen: cambiar el tamaño en píxeles");
      double z = imgv->zoom();
      act(A_IMG_ZOOMIN);
      chk(imgv->zoom() > z * 1.2 && !imgv->st.fit, "imagen: acercar");
      act(A_IMG_FIT);
      chk(imgv->st.fit, "imagen: ajustar");
      std::string jp = tmp + "/obra-recorte.jpg";
      chk(save_image_to(jp) && !K().dirty && K().name == "obra-recorte.jpg" && K().kind == 1, "imagen: guardar como JPEG");
      pb::Pic back;
      std::string raw, e;
      chk(pb::read_file(jp, raw) && pb::load_pic(raw, back, e) && back.w == 90 && back.h == 60, "imagen: el JPEG guardado se vuelve a abrir");
      // a la partida «Cuadros de distribución»
      pick_tab(sample);
      go({"03#", "03.01#"}, "03.01.002");
      pick_tab(nd);
      chk(is_img() && can(A_BOOK_LINK), "imagen: se puede añadir a la partida");
      act(A_BOOK_LINK);
      const pb::Concept* cx = B().get("03.01.002");
      chk(cur_book < 0 && cx && cx->pics.size() == 1 && cx->pics[0] == jp && bottom_tab == 4, "fotos: añadida a la partida");
      render_to("");
      chk(pics->visible() && pics->files.size() == 1 && pics->files[0] == jp, "fotos: en la pestaña Imágenes");
      act(A_BOOK_LINK);
      pick_tab(nd);
      act(A_BOOK_LINK);
      chk(B().get("03.01.002")->pics.size() == 1, "fotos: no se repite");
      del_pic(0);
      chk(B().get("03.01.002")->pics.empty(), "fotos: quitar");
      act(A_UNDO);
      chk(B().get("03.01.002")->pics.size() == 1, "fotos: deshacer");
      close_book(0);
      chk(books.empty(), "imagen: cerrar su pestaña");
      pics->on_open(0);
      chk(books.size() == 1 && is_img() && K().path == jp, "fotos: doble clic la abre");
      close_book(0);
      pb::write_file(tmp + "/rota.png", "\x89PNG\r\n\x1a\nnada");
      message.clear();
      chk(!open_book(tmp + "/rota.png") && books.empty(), "imagen: una rota no se abre");
      undo(false);
      bottom_tab = 0;
      message.clear();
      render_to("");
    }
    // PDF: el presupuesto en PDF en su pestaña, buscar, copiar el texto y añadirlo a una partida.
    {
      int nd = (int)docs.size();
      int sample = 0;
      for (int k = 0; k < nd; k++)
        if (docs[(size_t)k]->b.get("03.01.002")) { sample = k; break; }
      pick_tab(sample);
      std::string pp = tmp + "/presupuesto.pdf";
      pb::write_file(pp, pb::report_pdf(pb::report_budget(B())));
      chk(open_book(pp) && is_pdf() && K().pdf->page_count() >= 1, "pdf: se abre en su pestaña");
      render_to("");
      chk(doctabs->icons.back() == pb::I_PDF && pdfv->visible() && !sheetv->visible() && !imgv->visible() && !pMain->visible(), "pdf: su pestaña y el visor");
      chk(std::string(Status->text()).find(pb::fmt(tx::ST_PDF, {"1", std::to_string(K().pdf->page_count()), std::to_string((int)std::lround(pdfv->zoom() * 100))})) != std::string::npos,
          "pdf: la página en la barra de estado");
      bool find_btn = false, crop_btn = false;
      for (auto& g : ribbon->tabs[RT_DOCS].groups)
        for (auto& bt : g) { find_btn = find_btn || bt.action == A_PDF_FIND; crop_btn = crop_btn || bt.action == A_IMG_CROP; }
      chk(find_btn && !crop_btn && can(A_PDF_COPY) && !can(A_BOOK_SAVE) && can(A_BOOK_SAVEAS) && !can(A_UNDO), "pdf: la cinta con sus botones");
      chk(pdf_find_text("cuadros de distribucion") >= 1 && pdfv->hit_cur == 0 && message == pb::fmt(tx::MSG_PDF_FOUND, {"cuadros de distribucion", std::to_string(pdfv->hits.size())}), "pdf: buscar sin mayúsculas ni tildes");
      chk(pdf_find_text("no-esta-en-el-pdf") == 0 && pdfv->hits.empty(), "pdf: lo que no está");
      double z = pdfv->zoom();
      act(A_IMG_ZOOMIN);
      chk(pdfv->zoom() > z * 1.2 && !pdfv->st.fit, "pdf: acercar");
      act(A_IMG_FIT);
      chk(pdfv->st.fit, "pdf: ajustar al ancho");
      std::string txt = pdf_copy();
      chk(txt.find("03.01.002") != std::string::npos && message == pb::fmt(tx::MSG_PDF_COPIED, {"1"}), "pdf: copiar el texto de la página");
      if (K().pdf->page_count() > 1) {
        pdfv->go_page(1);
        chk(pdfv->page() == 1, "pdf: ir a la página 2");
        pdfv->go_page(0);
      }
      pick_tab(sample);
      go({"03#", "03.01#"}, "03.01.004");
      pick_tab(nd);
      chk(is_pdf() && can(A_BOOK_LINK), "pdf: se puede añadir a la partida");
      act(A_BOOK_LINK);
      const pb::Concept* cx = B().get("03.01.004");
      chk(cur_book < 0 && cx && std::find(cx->pics.begin(), cx->pics.end(), pp) != cx->pics.end() && bottom_tab == 4, "pdf: añadido a la partida");
      render_to("");
      chk(pics->visible() && !pics->files.empty() && pics->files.back() == pp && pb::PicStrip::thumb(pp) != nullptr, "pdf: su miniatura en la pestaña");
      close_book(0);
      chk(books.empty(), "pdf: cerrar su pestaña");
      pics->on_open((int)pics->files.size() - 1);
      chk(books.size() == 1 && is_pdf() && K().path == pp, "pdf: doble clic lo abre");
      close_book(0);
      pb::write_file(tmp + "/roto.pdf", "%PDF-1.4\nnada");
      message.clear();
      chk(!open_book(tmp + "/roto.pdf") && books.empty(), "pdf: uno roto no se abre");
      undo(false);
      bottom_tab = 0;
      message.clear();
      render_to("");
    }
    // Word: uno nuevo, escribir, formato, deshacer, guardar y abrir; el presupuesto en Word y añadirlo a la partida.
    {
      int nd = (int)docs.size();
      int sample = 0;
      for (int k = 0; k < nd; k++)
        if (docs[(size_t)k]->b.get("03.01.002")) { sample = k; break; }
      pick_tab(sample);
      size_t nb = books.size();
      act(A_DOC_NEW);
      render_to("");
      chk(books.size() == nb + 1 && is_word() && docv->visible() && !sheetv->visible() && !pdfv->visible() && doctabs->icons.back() == pb::I_WORD, "word: uno nuevo en su pestaña");
      bool bold_btn = false, sum_btn = false;
      for (auto& g : ribbon->tabs[RT_DOCS].groups)
        for (auto& bt : g) { bold_btn = bold_btn || bt.action == A_DOC_B; sum_btn = sum_btn || bt.action == A_BOOK_SUM; }
      chk(bold_btn && !sum_btn && can(A_BOOK_SAVE) && !can(A_UNDO), "word: la cinta con sus botones");
      docv->type("Memoria");
      docv->enter(false);
      docv->type("La obra");
      docv->type(" empieza");
      chk(pb::docx_text(*K().docx) == "Memoria\nLa obra empieza\n" && docv->caret == (pb::DPos{1, 15}) && K().dirty, "word: escribir e Intro");
      chk(K().dundo.size() == 3, "word: lo escrito seguido se deshace junto");
      act(A_UNDO);
      chk(pb::docx_text(*K().docx) == "Memoria\n\n" && can(A_REDO), "word: deshacer");
      act(A_REDO);
      chk(pb::docx_text(*K().docx) == "Memoria\nLa obra empieza\n", "word: rehacer");
      docv->caret = {0, 0};
      docv->anchor = {0, 7};
      act(A_DOC_H1);
      chk(docv->para(0).style == pb::docx_style_id(*K().docx, "heading 1"), "word: Título 1");
      docv->caret = docv->anchor = {1, 3};
      docv->select_word();
      act(A_DOC_B);
      chk(docv->is_on(0) && pb::docx_range_text(*K().docx, docv->sel_a(), docv->sel_b()) == "obra", "word: negrita en la palabra");
      act(A_DOC_AL_C);
      act(A_DOC_BULLETS);
      chk(docv->para(1).align == 1 && docv->para(1).num_id == pb::docx_list_id(*K().docx, false), "word: centrar y viñetas");
      act(A_DOC_TABLE);
      chk(K().docx->body.size() == 4 && K().docx->body[2].kind == 1 && docv->caret.p == 5, "word: una tabla detrás del párrafo");
      docv->type("Excavaci\xC3\xB3n");
      chk(pb::para_text(docv->para(5)) == "Excavaci\xC3\xB3n" && pb::para_text(docv->para(2)) == tx::DOC_TABLE_H1, "word: escribir en una celda");
      {
        docv->layout();
        int pages0 = docv->pages, np = docv->para_count();
        pb::DPos keep = docv->caret;
        docv->caret = docv->anchor = {1, pb::para_len(docv->para(1))};
        docv->page_break();
        docv->layout();
        chk(docv->pages == pages0 + 1 && docv->para_count() == np + 1, "word: salto de página");
        docv->backspace();
        docv->layout();
        chk(docv->pages == pages0 && docv->para_count() == np + 1 && pb::para_len(docv->para(2)) == 0, "word: quitar el salto de página");
        docv->backspace();   // la viñeta (el párrafo nuevo sigue en la lista)
        docv->backspace();
        chk(docv->para_count() == np, "word: y unir el párrafo");
        docv->caret = docv->anchor = keep;
      }
      chk(word_find_text("empieza") && pb::docx_range_text(*K().docx, docv->sel_a(), docv->sel_b()) == "empieza", "word: buscar");
      chk(!word_find_text("no-esta") && message == pb::fmt(tx::MSG_PDF_NOTFOUND, {"no-esta"}), "word: lo que no está");
      std::string wp = tmp + "/memoria.docx";
      chk(save_word_to(wp) && !K().dirty && K().name == "memoria.docx", "word: guardar");
      std::string text = pb::docx_text(*K().docx);
      close_book((int)books.size() - 1);
      chk(open_book(wp) && is_word() && pb::docx_text(*K().docx) == text && pb::docx_paras(*K().docx)[1].p().num_id != 0, "word: abrirlo de nuevo");
      chk(std::string(Status->text()).find(pb::fmt(tx::ST_DOC, {"1", "1", "8", std::to_string((int)std::lround(docv->zoom() / 1.333 * 100))})) != std::string::npos, "word: página, palabras y zoom en la barra de estado");
      // añadir a la partida
      pick_tab(sample);
      go({"03#", "03.01#"}, "03.01.004");
      pick_tab(nd + (int)books.size() - 1);
      chk(is_word() && can(A_BOOK_LINK), "word: se puede añadir a la partida");
      act(A_BOOK_LINK);
      const pb::Concept* cx = B().get("03.01.004");
      chk(cx && std::find(cx->pics.begin(), cx->pics.end(), wp) != cx->pics.end(), "word: añadido a la partida");
      undo(false);
      close_book((int)books.size() - 1);
      close_book((int)books.size() - 1);
      // el presupuesto en Word
      pick_tab(sample);
      act(A_DOC_BUDGET);
      chk(is_word() && K().dirty && pb::docx_text(*K().docx).find(pb::number(B().total(B().root))) != std::string::npos, "word: el presupuesto de la obra");
      close_book((int)books.size() - 1);
      pb::write_file(tmp + "/roto.docx", "PK\x03\x04 nada");
      message.clear();
      chk(!open_book(tmp + "/roto.docx") && books.size() == nb, "word: uno roto no se abre");
      message.clear();
      render_to("");
    }
    // Cerrar pestañas (sin preguntar en las pruebas).
    size_t n = docs.size();
    close_doc((int)n - 1);
    chk(docs.size() == n - 1, "cerrar una pestaña");
    render_to("");
    if (!f) std::printf("uitest ok\n");
    return f ? 1 : 0;
  }
};
''';
