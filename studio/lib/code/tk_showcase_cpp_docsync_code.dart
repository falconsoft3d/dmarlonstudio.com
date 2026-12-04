part of 'tk_examples.dart';

// El código en C++ de Sincronizar Documentos (tk_showcase_cpp_docsync.dart):
// va tal cual en Form1.cpp, después de los textos (namespace tx).
const _docsyncIncludes = r'''#include <algorithm>
#include <atomic>
#include <cctype>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <functional>
#include <map>
#include <memory>
#include <set>
#include <string>
#include <thread>
#include <utility>
#include <vector>
#include <sys/types.h>
#include <sys/stat.h>
#include <FL/Fl_Box.H>
#include <FL/Fl_Button.H>
#include <FL/Fl_Choice.H>
#include <FL/Fl_Double_Window.H>
#include <FL/Fl_Hold_Browser.H>
#include <FL/Fl_Image_Surface.H>
#include <FL/Fl_Input.H>
#include <FL/Fl_Native_File_Chooser.H>
#include <FL/Fl_PNG_Image.H>
#include <FL/Fl_Secret_Input.H>
#include <FL/fl_ask.H>
#include <FL/fl_draw.H>
#include <FL/fl_utf8.h>
#include <FL/filename.H>
#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <shellapi.h>
#else
#include <fcntl.h>
#include <spawn.h>
#include <sys/file.h>
#include <sys/wait.h>
#include <unistd.h>
extern char** environ;
#endif
#ifdef __APPLE__
#include <crt_externs.h>
#include <mach-o/dyld.h>
#include <objc/message.h>
#include <objc/runtime.h>
#endif
''';

const _docsyncCode = r'''
// ============================================================ los datos
// Carpetas de este equipo sincronizadas con carpetas de Documentos
// (falcon_document) de uno o más servidores de Odoo 19 o posterior. Todo va por
// la API JSON-2 de Odoo con una clave API (Authorization: Bearer …):
//   POST /json/2/falcon.document/search_read   la carpeta y todo lo que tiene
//   POST /json/2/falcon.document/read          el contenido de un archivo
//   POST /json/2/falcon.document/create        una carpeta o un archivo nuevo
//   POST /json/2/falcon.document/write         un archivo cambiado
//   POST /json/2/falcon.document/action_trash  a la papelera de Documentos
// Las peticiones las hace curl (lo traen macOS y Windows 10 y posteriores) en
// otro hilo; la clave va en un archivo temporal que solo lee el usuario.
namespace ds {

inline int imax(int a, int b) { return a > b ? a : b; }
inline int imin(int a, int b) { return a < b ? a : b; }

std::string fmt(std::string s, std::initializer_list<std::string> args) {
  int i = 0;
  for (const auto& a : args) {
    std::string key = "{" + std::to_string(i++) + "}";
    for (size_t p = s.find(key); p != std::string::npos; p = s.find(key, p + a.size())) s.replace(p, key.size(), a);
  }
  return s;
}
std::vector<std::string> split(const std::string& s, char sep) {
  std::vector<std::string> out;
  size_t a = 0;
  while (true) {
    size_t b = s.find(sep, a);
    out.push_back(s.substr(a, b == std::string::npos ? std::string::npos : b - a));
    if (b == std::string::npos) break;
    a = b + 1;
  }
  return out;
}
std::string trim(const std::string& s) {
  size_t a = s.find_first_not_of(" \t\r\n"), b = s.find_last_not_of(" \t\r\n");
  return a == std::string::npos ? "" : s.substr(a, b - a + 1);
}
std::string lower(std::string s) {
  for (auto& c : s) c = (char)std::tolower((unsigned char)c);
  return s;
}
bool starts(const std::string& s, const std::string& p) { return s.compare(0, p.size(), p) == 0; }
bool ends(const std::string& s, const std::string& p) {
  return s.size() >= p.size() && s.compare(s.size() - p.size(), p.size(), p) == 0;
}
// Sin tabuladores ni saltos de línea (para guardar en una línea).
std::string clean(const std::string& s) {
  std::string o;
  for (char c : s) o += (c == '\t' || c == '\n' || c == '\r') ? ' ' : c;
  return trim(o);
}
long long now_t() { return (long long)std::time(nullptr); }
double parse_num(const std::string& s) {
  size_t i = 0;
  while (i < s.size() && s[i] == ' ') i++;
  bool neg = i < s.size() && s[i] == '-';
  if (i < s.size() && (s[i] == '-' || s[i] == '+')) i++;
  double v = 0;
  while (i < s.size() && std::isdigit((unsigned char)s[i])) v = v * 10 + (s[i++] - '0');
  if (i < s.size() && s[i] == '.') {
    i++;
    double f = 0.1;
    while (i < s.size() && std::isdigit((unsigned char)s[i])) {
      v += (s[i++] - '0') * f;
      f /= 10;
    }
  }
  return neg ? -v : v;
}
long long to_ll(const std::string& s) { return (long long)parse_num(s); }

// ------------------------------------------------------------ JSON
struct J {
  enum T { NUL, BOOL, NUM, STR, ARR, OBJ } t = NUL;
  bool b = false;
  double n = 0;
  std::string s;
  std::vector<J> items;
  std::vector<std::string> keys;
  const J& operator[](const std::string& k) const {
    static const J none;
    for (size_t i = 0; i < keys.size(); i++)
      if (keys[i] == k) return items[i];
    return none;
  }
  std::string str() const {
    if (t == STR) return s;
    if (t == NUM) {
      char buf[40];
      std::snprintf(buf, sizeof buf, "%.0f", n);
      return buf;
    }
    if (t == BOOL) return b ? "true" : "false";
    return "";
  }
  long long num() const { return t == NUM ? (long long)n : t == STR ? to_ll(s) : 0; }
  bool truthy() const { return t == BOOL ? b : t == NUM ? n != 0 : t == STR ? (s == "true" || s == "1") : false; }
};

struct JParser {
  const std::string& s;
  size_t i = 0;
  bool ok = true;
  explicit JParser(const std::string& text) : s(text) {}
  void ws() {
    while (i < s.size() && (s[i] == ' ' || s[i] == '\n' || s[i] == '\r' || s[i] == '\t')) i++;
  }
  bool lit(const char* w) {
    size_t n = std::strlen(w);
    if (s.compare(i, n, w) != 0) return false;
    i += n;
    return true;
  }
  unsigned hex4() {
    unsigned v = 0;
    for (int k = 0; k < 4; k++, i++) {
      if (i >= s.size()) { ok = false; return 0; }
      char c = s[i];
      v <<= 4;
      if (c >= '0' && c <= '9') v |= (unsigned)(c - '0');
      else if (c >= 'a' && c <= 'f') v |= (unsigned)(c - 'a' + 10);
      else if (c >= 'A' && c <= 'F') v |= (unsigned)(c - 'A' + 10);
      else ok = false;
    }
    return v;
  }
  static void utf8(std::string& o, unsigned c) {
    if (c < 0x80) o += (char)c;
    else if (c < 0x800) { o += (char)(0xC0 | (c >> 6)); o += (char)(0x80 | (c & 0x3F)); }
    else if (c < 0x10000) { o += (char)(0xE0 | (c >> 12)); o += (char)(0x80 | ((c >> 6) & 0x3F)); o += (char)(0x80 | (c & 0x3F)); }
    else {
      o += (char)(0xF0 | (c >> 18));
      o += (char)(0x80 | ((c >> 12) & 0x3F));
      o += (char)(0x80 | ((c >> 6) & 0x3F));
      o += (char)(0x80 | (c & 0x3F));
    }
  }
  std::string string() {
    std::string o;
    i++;   // la comilla
    // Los trozos sin escapes van de una vez (el contenido de un archivo en base64 es largo).
    while (i < s.size() && s[i] != '"') {
      size_t run = s.find_first_of("\"\\", i);
      if (run == std::string::npos) run = s.size();
      if (run > i) {
        o.append(s, i, run - i);
        i = run;
        continue;
      }
      i++;   // la barra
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
          if (c1 >= 0xD800 && c1 < 0xDC00 && s.compare(i, 2, "\\u") == 0) {
            i += 2;
            unsigned c2 = hex4();
            if (c2 >= 0xDC00 && c2 < 0xE000) c1 = 0x10000 + ((c1 - 0xD800) << 10) + (c2 - 0xDC00);
          }
          utf8(o, c1);
          break;
        }
        default: o += e;
      }
    }
    if (i >= s.size()) ok = false;
    else i++;
    return o;
  }
  J value(int depth) {
    J v;
    ws();
    if (i >= s.size() || depth > 64) { ok = false; return v; }
    char c = s[i];
    if (c == '{' || c == '[') {
      bool obj = c == '{';
      v.t = obj ? J::OBJ : J::ARR;
      i++;
      ws();
      if (i < s.size() && s[i] == (obj ? '}' : ']')) { i++; return v; }
      while (ok) {
        if (obj) {
          ws();
          if (i >= s.size() || s[i] != '"') { ok = false; break; }
          v.keys.push_back(string());
          ws();
          if (i >= s.size() || s[i] != ':') { ok = false; break; }
          i++;
        }
        v.items.push_back(value(depth + 1));
        ws();
        if (i < s.size() && s[i] == ',') { i++; continue; }
        if (i < s.size() && s[i] == (obj ? '}' : ']')) { i++; break; }
        ok = false;
      }
    } else if (c == '"') {
      v.t = J::STR;
      v.s = string();
    } else if (lit("true")) {
      v.t = J::BOOL;
      v.b = true;
    } else if (lit("false")) {
      v.t = J::BOOL;
    } else if (lit("null")) {
    } else {
      size_t st = i;
      while (i < s.size() && (std::isdigit((unsigned char)s[i]) || s[i] == '-' || s[i] == '+' || s[i] == '.' || s[i] == 'e' || s[i] == 'E')) i++;
      if (st == i) { ok = false; return v; }
      v.t = J::NUM;
      v.n = parse_num(s.substr(st, i - st));
    }
    return v;
  }
};
bool parse_json(const std::string& text, J& out) {
  JParser p(text);
  out = p.value(0);
  p.ws();
  return p.ok && p.i == text.size();
}
// Un texto como cadena de JSON.
std::string json_str(const std::string& s) {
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
        } else {
          o += (char)c;
        }
    }
  }
  return o + "\"";
}

// ------------------------------------------------------------ base64
// Odoo da y recibe el contenido de los archivos en base64.
const char* const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
std::string b64_encode(const std::string& in) {
  std::string out;
  out.reserve((in.size() + 2) / 3 * 4);
  size_t i = 0;
  for (; i + 2 < in.size(); i += 3) {
    unsigned v = ((unsigned)(unsigned char)in[i] << 16) | ((unsigned)(unsigned char)in[i + 1] << 8) | (unsigned char)in[i + 2];
    out += B64[(v >> 18) & 63];
    out += B64[(v >> 12) & 63];
    out += B64[(v >> 6) & 63];
    out += B64[v & 63];
  }
  if (i < in.size()) {
    unsigned v = (unsigned)(unsigned char)in[i] << 16;
    if (i + 1 < in.size()) v |= (unsigned)(unsigned char)in[i + 1] << 8;
    out += B64[(v >> 18) & 63];
    out += B64[(v >> 12) & 63];
    out += i + 1 < in.size() ? B64[(v >> 6) & 63] : '=';
    out += '=';
  }
  return out;
}
bool b64_decode(const std::string& in, std::string& out) {
  static int table[256];
  static bool ready = false;
  if (!ready) {
    for (int& t : table) t = -1;
    for (int k = 0; k < 64; k++) table[(unsigned char)B64[k]] = k;
    table[(unsigned char)'-'] = 62;   // también la variante para URL
    table[(unsigned char)'_'] = 63;
    ready = true;
  }
  out.clear();
  out.reserve(in.size() / 4 * 3);
  unsigned v = 0;
  int bits = 0;
  for (unsigned char c : in) {
    if (c == '=') break;
    if (c == '\n' || c == '\r' || c == ' ' || c == '\t') continue;
    int d = table[c];
    if (d < 0) return false;
    v = (v << 6) | (unsigned)d;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      out += (char)((v >> bits) & 0xFF);
    }
  }
  return true;
}

// ------------------------------------------------------------ nombres y rutas
// «mi-odoo.com», «https://mi-odoo.com/odoo/action-89» → «https://mi-odoo.com».
std::string normalize_base(const std::string& raw) {
  std::string u = trim(raw);
  if (u.empty() || u.find(' ') != std::string::npos) return "";
  if (!starts(lower(u), "http://") && !starts(lower(u), "https://")) u = "https://" + u;
  size_t host = u.find("://") + 3;
  size_t slash = u.find_first_of("/?#", host);
  if (slash != std::string::npos) u = u.substr(0, slash);
  if (host >= u.size()) return "";
  std::string h = lower(u.substr(host));
  bool local = starts(h, "localhost") || starts(h, "127.0.0.1");
  if (!local && h.find('.') == std::string::npos) return "";
  return u;
}
// Un nombre de archivo o de carpeta válido en macOS y en Windows.
std::string safe_name(const std::string& s) {
  std::string o;
  for (char c : s) {
    unsigned char u = (unsigned char)c;
    o += (u < 32 || std::strchr("<>:\"/\\|?*", c)) ? '_' : c;
  }
  while (!o.empty() && (o.back() == '.' || o.back() == ' ')) o.pop_back();
  while (!o.empty() && o[0] == ' ') o.erase(0, 1);
  return o.empty() ? "_" : o;
}
#ifdef _WIN32
const char* const SEP = "\\";
#else
const char* const SEP = "/";
#endif
std::string join(const std::string& dir, const std::string& name) {
  if (dir.empty()) return name;
  char last = dir.back();
  return (last == '/' || last == '\\') ? dir + name : dir + SEP + name;
}
// Las rutas relativas van siempre con «/»; en el disco, con el separador del sistema.
std::string native_rel(const std::string& rel) {
  std::string o = rel;
#ifdef _WIN32
  for (auto& c : o)
    if (c == '/') c = '\\';
#endif
  return o;
}
std::string path_of(const std::string& root, const std::string& rel) { return rel.empty() ? root : join(root, native_rel(rel)); }
std::string base_name(const std::string& p) {
  std::string s = p;
  while (s.size() > 1 && (s.back() == '/' || s.back() == '\\')) s.pop_back();
  size_t k = s.find_last_of("/\\");
  return k == std::string::npos ? s : s.substr(k + 1);
}
std::string parent_rel(const std::string& rel) {
  size_t k = rel.find_last_of('/');
  return k == std::string::npos ? "" : rel.substr(0, k);
}
// «informe.pdf» + « (copia local)» → «informe (copia local).pdf».
std::string with_suffix(const std::string& name, const std::string& suffix) {
  size_t dot = name.find_last_of('.');
  if (dot == std::string::npos || dot == 0) return name + suffix;
  return name.substr(0, dot) + suffix + name.substr(dot);
}
const char* const PART = ".dspart";            // un archivo que se está bajando
const char* const TRASH_DIR = ".docsync-trash";  // lo que se borró en Odoo, en el equipo
// Lo que no se sincroniza: ocultos, temporales de Office, del sistema y de la app.
bool skip_name(const std::string& n) {
  if (n.empty() || n[0] == '.') return true;
  if (starts(n, "~$")) return true;
  std::string l = lower(n);
  return ends(l, ".tmp") || ends(l, PART) || l == "thumbs.db" || l == "desktop.ini" || l == "icon\r";
}

// ------------------------------------------------------------ números y fechas
std::string num(double v, int dec) {
  char b[64];
  std::snprintf(b, sizeof b, "%.*f", dec, v);
  std::string s = b;
  for (auto& c : s)
    if (c == '.') c = tx::DEC[0];
  return s;
}
std::string human(long long bytes) {
  if (bytes < 0) bytes = 0;
  const char* units[] = {"B", "KB", "MB", "GB", "TB"};
  double v = (double)bytes;
  int u = 0;
  while (v >= 1024 && u < 4) { v /= 1024; u++; }
  return (u == 0 ? std::to_string(bytes) : num(v, v < 10 ? 1 : 0)) + " " + units[u];
}
struct tm local(long long t) {
  time_t tt = (time_t)t;
  struct tm v;
#ifdef _WIN32
  localtime_s(&v, &tt);
#else
  localtime_r(&tt, &v);
#endif
  return v;
}
std::string hhmm(const struct tm& v) {
  char b[16];
  std::snprintf(b, sizeof b, "%02d:%02d", v.tm_hour, v.tm_min);
  return b;
}
// «hace un momento», «hace 5 min», «hoy 09:12», «ayer 18:40», «03/12 18:40».
std::string when(long long t, long long now) {
  if (t <= 0) return tx::NEVER;
  long long d = now - t;
  if (d >= -5 && d < 60) return tx::JUST_NOW;
  if (d >= 60 && d < 3600) return fmt(tx::MIN_AGO, {std::to_string(d / 60)});
  if (d < 0 && d > -3600) return fmt(tx::IN_MIN, {std::to_string((-d + 59) / 60)});
  struct tm v = local(t), n = local(now);
  if (v.tm_year == n.tm_year) {
    if (v.tm_yday == n.tm_yday) return fmt(tx::TODAY, {hhmm(v)});
    if (v.tm_yday == n.tm_yday + 1) return fmt(tx::TOMORROW, {hhmm(v)});
    if (v.tm_yday == n.tm_yday - 1) return fmt(tx::YESTERDAY, {hhmm(v)});
  }
  char b[32];
  std::snprintf(b, sizeof b, "%02d/%02d %s", v.tm_mday, v.tm_mon + 1, hhmm(v).c_str());
  return b;
}
std::string stamp(long long t) {
  struct tm v = local(t);
  char b[32];
  std::snprintf(b, sizeof b, "%04d-%02d-%02d %02d%02d", v.tm_year + 1900, v.tm_mon + 1, v.tm_mday, v.tm_hour, v.tm_min);
  return b;
}

// Sincronizar cada 1, 5, 15, 30 o 60 minutos, o solo a mano (0).
const int EVERY_M[] = {1, 5, 15, 30, 60, 0};
const int EVERY_N = 6;
int every_index(int minutes) {
  for (int i = 0; i < EVERY_N; i++)
    if (EVERY_M[i] == minutes) return i;
  return 1;
}

// ------------------------------------------------------------ archivos
std::string config_dir() {
  if (const char* o = fl_getenv("DMS_DOCSYNC_CONFIG")) return o;
#ifdef _WIN32
  const char* a = fl_getenv("APPDATA");
  return std::string(a ? a : ".") + "\\DMarlon Studio Demos\\docsync";
#elif defined(__APPLE__)
  const char* h = fl_getenv("HOME");
  return std::string(h ? h : ".") + "/Library/Application Support/DMarlon Studio Demos/docsync";
#else
  const char* h = fl_getenv("HOME");
  return std::string(h ? h : ".") + "/.config/DMarlon Studio Demos/docsync";
#endif
}
bool testing() { return fl_getenv("DMS_DOCSYNC_CONFIG") != nullptr; }
std::string home_dir() {
#ifdef _WIN32
  const char* h = fl_getenv("USERPROFILE");
#else
  const char* h = fl_getenv("HOME");
#endif
  return h ? h : ".";
}
bool read_file(const std::string& path, std::string& out, size_t limit = 0) {
  FILE* f = fl_fopen(path.c_str(), "rb");
  if (!f) return false;
  out.clear();
  char buf[65536];
  size_t n;
  while ((n = std::fread(buf, 1, sizeof buf, f)) > 0) {
    out.append(buf, n);
    if (limit && out.size() >= limit) break;
  }
  std::fclose(f);
  return true;
}
bool write_file(const std::string& path, const std::string& data) {
  FILE* f = fl_fopen(path.c_str(), "wb");
  if (!f) return false;
  bool ok = std::fwrite(data.data(), 1, data.size(), f) == data.size();
  return std::fclose(f) == 0 && ok;
}
// Un archivo que solo lee el usuario (la clave API va en él).
bool write_private(const std::string& path, const std::string& data) {
#ifdef _WIN32
  return write_file(path, data);   // %APPDATA% ya es solo del usuario
#else
  int fd = open(path.c_str(), O_WRONLY | O_CREAT | O_TRUNC, 0600);
  if (fd < 0) return false;
  fchmod(fd, 0600);
  size_t done = 0;
  while (done < data.size()) {
    ssize_t n = ::write(fd, data.data() + done, data.size() - done);
    if (n <= 0) break;
    done += (size_t)n;
  }
  return close(fd) == 0 && done == data.size();
#endif
}
long long file_size(const std::string& path) {
  struct stat st;
  if (fl_stat(path.c_str(), &st) != 0) return -1;
  return (long long)st.st_size;
}
bool exists(const std::string& path) { return file_size(path) >= 0; }
bool is_dir(const std::string& path) { return !path.empty() && fl_filename_isdir(path.c_str()) != 0; }
// Pone un archivo en su sitio (en Windows, renombrar no pisa el que había).
bool replace_file(const std::string& from, const std::string& to) {
  if (exists(to) && !is_dir(to)) fl_unlink(to.c_str());
  return fl_rename(from.c_str(), to.c_str()) == 0;
}

// ------------------------------------------------------------ curl
std::string curl_quote(const std::string& s) {
  std::string o = "\"";
  for (char c : s) {
    if (c == '\n' || c == '\r') continue;
    if (c == '"' || c == '\\') o += '\\';
    o += c;
  }
  return o + "\"";
}
struct Req {
  std::string base, token, db, path, body_file, out_file;
  int max_time = 60;   // 0: sin límite (pero una transferencia parada se corta)
};
std::string curl_config(const Req& r) {
  std::string c = "url = " + curl_quote(r.base + r.path) + "\n";
  c += "request = \"POST\"\n";
  c += "header = " + curl_quote("Authorization: Bearer " + r.token) + "\n";
  c += "header = \"Content-Type: application/json\"\n";
  c += "header = \"Accept: application/json\"\n";
  if (!r.db.empty()) c += "header = " + curl_quote("X-Odoo-Database: " + r.db) + "\n";
  c += "data-binary = " + curl_quote("@" + r.body_file) + "\n";
  c += "silent\nshow-error\nconnect-timeout = 15\n";
  if (r.max_time > 0) c += "max-time = " + std::to_string(r.max_time) + "\n";
  else c += "speed-limit = 1\nspeed-time = 120\n";
  c += "user-agent = \"DMarlonStudio-DocumentsSync/1.0\"\n";
  if (!r.out_file.empty()) c += "output = " + curl_quote(r.out_file) + "\n";
  c += "write-out = \"\\n%{http_code}\"\n";
  return c;
}

#ifdef _WIN32
std::wstring wide(const std::string& s) {
  unsigned n = fl_utf8towc(s.c_str(), (unsigned)s.size(), nullptr, 0);
  std::wstring w(n, L'\0');
  fl_utf8towc(s.c_str(), (unsigned)s.size(), &w[0], n + 1);
  return w;
}
#endif

int run_capture(const std::string& cfg_path, std::string& out) {
  out.clear();
#ifdef _WIN32
  SECURITY_ATTRIBUTES sa{sizeof(sa), nullptr, TRUE};
  HANDLE rd = nullptr, wr = nullptr;
  if (!CreatePipe(&rd, &wr, &sa, 0)) return -1;
  SetHandleInformation(rd, HANDLE_FLAG_INHERIT, 0);
  STARTUPINFOW si{};
  si.cb = sizeof(si);
  si.dwFlags = STARTF_USESTDHANDLES;
  si.hStdOutput = wr;
  si.hStdError = wr;
  si.hStdInput = GetStdHandle(STD_INPUT_HANDLE);
  PROCESS_INFORMATION pi{};
  std::wstring cmd = L"curl.exe -K \"" + wide(cfg_path) + L"\"";
  BOOL ok = CreateProcessW(nullptr, &cmd[0], nullptr, nullptr, TRUE, CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi);
  CloseHandle(wr);
  if (!ok) { CloseHandle(rd); return -1; }
  char buf[65536];
  DWORD n = 0;
  while (ReadFile(rd, buf, sizeof buf, &n, nullptr) && n > 0) out.append(buf, n);
  CloseHandle(rd);
  WaitForSingleObject(pi.hProcess, INFINITE);
  DWORD code = 1;
  GetExitCodeProcess(pi.hProcess, &code);
  CloseHandle(pi.hProcess);
  CloseHandle(pi.hThread);
  return (int)code;
#else
  std::string q = "'";
  for (char c : cfg_path) q += c == '\'' ? std::string("'\\''") : std::string(1, c);
  q += "'";
  std::string cmd = "/usr/bin/curl -K " + q + " 2>&1";
  if (access("/usr/bin/curl", X_OK) != 0) cmd = "curl -K " + q + " 2>&1";
  FILE* p = popen(cmd.c_str(), "r");
  if (!p) return -1;
  char buf[65536];
  size_t n;
  while ((n = std::fread(buf, 1, sizeof buf, p)) > 0) out.append(buf, n);
  int st = pclose(p);
  if (!WIFEXITED(st)) return -1;
  return WEXITSTATUS(st) == 127 ? -1 : WEXITSTATUS(st);
#endif
}

struct Resp {
  int code = 0;   // el código HTTP; 0 si no hubo respuesta; -1 sin curl
  std::string body, error;
  bool link = false;
};
Resp parse_resp(const std::string& out, int exit_code) {
  Resp r;
  size_t nl = out.find_last_of('\n');
  std::string last = trim(nl == std::string::npos ? out : out.substr(nl + 1));
  r.body = nl == std::string::npos ? "" : out.substr(0, nl);
  if (!last.empty() && std::isdigit((unsigned char)last[0])) r.code = std::atoi(last.c_str());
  if (exit_code < 0) {
    r.code = -1;
    r.error = tx::E_NO_CURL;
  } else if (r.code == 0) {
    std::string e = trim(r.body);
    size_t k = e.find_last_of('\n');
    if (k != std::string::npos) e = trim(e.substr(k + 1));
    size_t p = e.find(") ");
    if (starts(e, "curl:") && p != std::string::npos) e = e.substr(p + 2);
    r.error = e.empty() ? tx::E_BAD_ANSWER : e;
  }
  return r;
}
std::atomic<int>& counter() {
  static std::atomic<int> c{0};
  return c;
}
std::string temp_file(const char* what) {
  std::string dir = config_dir();
  fl_make_path(dir.c_str());
  return join(dir, std::string(what) + "-" + std::to_string(now_t()) + "-" + std::to_string(counter()++) + ".tmp");
}

// Un servidor de Odoo: su dirección, la base de datos (vacía si solo hay una)
// y la clave API del usuario (en el Llavero; aquí, solo en memoria).
struct Server {
  int id = 0;
  std::string name, url, db, key;
  bool link = false;   // un enlace de una carpeta («Sincronizar con un equipo»), no una clave API
};
// Las llamadas con un enlace: las mismas que la API JSON-2, solo en la carpeta enlazada.
const char* const SYNC_PATH = "/falcon_document/sync/1/";
// La clave de un enlace de carpeta (fds_<id>_<…>): con ella se llama a las rutas
// del enlace, no a JSON-2, aunque se haya pegado en el campo de la clave API.
bool link_key(const std::string& k) {
  if (!starts(k, "fds_") || k.size() < 40) return false;
  for (char c : k)
    if (!std::isalnum((unsigned char)c) && c != '_' && c != '-') return false;
  return true;
}
// Una llamada a un método de falcon.document (u otro modelo) por JSON-2.
Resp rpc(const Server& s, const std::string& method, const std::string& body, const std::string& out_file = "", int max_time = 60,
         const std::string& model = "falcon.document") {
  Resp r;
  std::string bf = temp_file("body"), cf = temp_file("req");
  Req q;
  q.base = s.url;
  q.token = s.key;
  q.db = s.db;
  bool link = s.link || link_key(s.key);
  q.path = link ? std::string(SYNC_PATH) + method : "/json/2/" + model + "/" + method;
  q.body_file = bf;
  q.out_file = out_file;
  q.max_time = max_time;
  if (!write_private(bf, body) || !write_private(cf, curl_config(q))) {
    fl_unlink(bf.c_str());
    r.error = fmt(tx::E_FOLDER, {config_dir()});
    return r;
  }
  std::string out;
  int code = run_capture(cf, out);
  fl_unlink(cf.c_str());
  fl_unlink(bf.c_str());
  r = parse_resp(out, code);
  r.link = link;
  // Con «output», un error de Odoo también va al archivo: se lee para el mensaje.
  if (!out_file.empty() && r.code != 200 && r.code > 0) read_file(out_file, r.body, 65536);
  return r;
}
// El mensaje de error de una respuesta de Odoo (con el suyo si lo hay).
std::string odoo_error(const Resp& r) {
  if (r.code == -1) return tx::E_NO_CURL;
  if (r.code == 0) return fmt(tx::E_CONNECT, {r.error});
  if (r.code == 401) return r.link ? tx::E_LINK : tx::E_KEY;
  if (r.code == 403) return tx::E_FORBIDDEN;
  if (r.code == 404 && r.link) return tx::E_NO_LINKS;
  if (r.code == 404) return r.body.find("falcon.document") != std::string::npos ? tx::E_NO_MODULE : tx::E_NO_API;
  if (r.code == 429) return tx::E_RATE;
  std::string detail;
  J j;
  if (parse_json(trim(r.body), j)) detail = clean(j["message"].str());
  if (detail.size() > 200) detail = detail.substr(0, 200) + "…";
  std::string e = fmt(tx::E_HTTP, {std::to_string(r.code)});
  return detail.empty() ? e : e + ": " + detail;
}
// El enlace de «Sincronizar con un equipo» de una carpeta de Odoo:
// https://mi-odoo.com/falcon_document/sync?db=base#fds_12_… (la clave va tras el #).
std::string url_decode(const std::string& v) {
  std::string o;
  for (size_t i = 0; i < v.size(); i++) {
    if (v[i] == '%' && i + 2 < v.size() && std::isxdigit((unsigned char)v[i + 1]) && std::isxdigit((unsigned char)v[i + 2])) {
      o += (char)std::stoi(v.substr(i + 1, 2), nullptr, 16);
      i += 2;
    } else {
      o += v[i] == '+' ? ' ' : v[i];
    }
  }
  return o;
}
bool parse_link(const std::string& text, Server& out) {
  std::string t = trim(text);
  size_t hash = t.find('#'), at = t.find("/falcon_document/sync");
  if (hash == std::string::npos || at == std::string::npos || at > hash) return false;
  std::string key = trim(t.substr(hash + 1));
  if (!link_key(key)) return false;
  std::string base = normalize_base(t.substr(0, at));
  if (base.empty()) return false;
  std::string query = t.substr(at, hash - at), db;
  size_t q = query.find("db=");
  if (q != std::string::npos && (query[q - 1] == '?' || query[q - 1] == '&')) db = url_decode(query.substr(q + 3, query.find('&', q) - q - 3));
  out.url = base;
  out.db = db;
  out.key = key;
  out.link = true;
  return true;
}

// ------------------------------------------------------------ lo de cada lado
// En Odoo: los documentos de la carpeta y de sus subcarpetas (lo de la papelera
// no viene).
struct RemoteItem {
  int id = 0, parent = 0;
  bool dir = false;
  std::string name, wd, rel;
  long long size = 0;
};
std::vector<RemoteItem> parse_remote(const J& j) {
  std::vector<RemoteItem> v;
  for (const auto& r : j.items) {
    RemoteItem x;
    x.id = (int)r["id"].num();
    x.name = r["name"].str();
    x.dir = r["is_folder"].truthy();
    const J& p = r["parent_id"];
    x.parent = p.t == J::ARR && !p.items.empty() ? (int)p.items[0].num() : (int)p.num();
    x.wd = r["write_date"].str();
    x.size = r["file_size"].num();
    if (x.id > 0) v.push_back(x);
  }
  return v;
}
// Clave: la ruta en minúsculas (en macOS y Windows «A.pdf» y «a.pdf» son el mismo).
using RemoteMap = std::map<std::string, RemoteItem>;
RemoteMap remote_map(std::vector<RemoteItem> items, int root, bool& root_found) {
  RemoteMap out;
  root_found = false;
  std::map<int, std::vector<const RemoteItem*>> kids;
  std::sort(items.begin(), items.end(), [](const RemoteItem& a, const RemoteItem& b) { return a.id < b.id; });
  for (const auto& r : items) {
    if (r.id == root) root_found = true;
    else kids[r.parent].push_back(&r);
  }
  std::function<void(int, const std::string&, int)> walk = [&](int pid, const std::string& prefix, int depth) {
    std::set<std::string> used;
    for (const RemoteItem* r : kids[pid]) {
      std::string n = safe_name(r->name);
      if (skip_name(n)) continue;
      if (used.count(lower(n))) n = with_suffix(n, " (" + std::to_string(r->id) + ")");
      used.insert(lower(n));
      RemoteItem x = *r;
      x.rel = prefix.empty() ? n : prefix + "/" + n;
      out[lower(x.rel)] = x;
      if (x.dir && depth < 30) walk(x.id, x.rel, depth + 1);
    }
  };
  if (root_found) walk(root, "", 0);
  return out;
}

// En el equipo: los archivos y carpetas de la carpeta local.
struct LocalItem {
  bool dir = false;
  long long mtime = 0, size = 0;
  std::string rel;
};
using LocalMap = std::map<std::string, LocalItem>;
void scan(const std::string& root, const std::string& rel, int depth, LocalMap& out) {
  std::string dir = path_of(root, rel);
  dirent** list = nullptr;
  int n = fl_filename_list(dir.c_str(), &list);
  if (n < 0) return;
  for (int i = 0; i < n; i++) {
    std::string name = list[i]->d_name;
    while (!name.empty() && (name.back() == '/' || name.back() == '\\')) name.pop_back();
    if (name == "." || name == ".." || skip_name(name)) continue;
    std::string path = join(dir, name);
    struct stat st;
    if (fl_stat(path.c_str(), &st) != 0) continue;
    LocalItem x;
    x.dir = is_dir(path);
    x.mtime = x.dir ? 0 : (long long)st.st_mtime;
    x.size = x.dir ? 0 : (long long)st.st_size;
    x.rel = rel.empty() ? name : rel + "/" + name;
    out[lower(x.rel)] = x;
    if (x.dir && depth < 30 && out.size() < 50000) scan(root, x.rel, depth + 1, out);
  }
  fl_filename_free_list(&list, n);
}

// Lo que quedó igual en los dos lados la última vez (el estado de la carpeta).
struct Known {
  bool dir = false;
  int rid = 0;
  std::string wd, rel;
  long long mtime = 0, size = 0;
};
using KnownMap = std::map<std::string, Known>;
std::string serialize_known(int root, const KnownMap& k) {
  std::string s = "root\t" + std::to_string(root) + "\n";
  for (const auto& [key, x] : k)
    s += x.rel + "\t" + (x.dir ? "1" : "0") + "\t" + std::to_string(x.rid) + "\t" + x.wd + "\t" + std::to_string(x.mtime) + "\t" +
         std::to_string(x.size) + "\n";
  return s;
}
// Si la carpeta de Odoo ya no es la misma, lo sabido no vale.
KnownMap parse_known(const std::string& text, int root) {
  KnownMap k;
  bool same = false;
  for (const auto& line : split(text, '\n')) {
    auto f = split(line, '\t');
    if (f.size() == 2 && f[0] == "root") same = to_ll(f[1]) == root;
    else if (same && f.size() >= 6 && !f[0].empty()) {
      Known x;
      x.rel = f[0];
      x.dir = f[1] == "1";
      x.rid = (int)to_ll(f[2]);
      x.wd = f[3];
      x.mtime = to_ll(f[4]);
      x.size = to_ll(f[5]);
      k[lower(x.rel)] = x;
    }
  }
  return k;
}

// ------------------------------------------------------------ el plan
// Cada sincronización compara los dos lados con lo que se sabía de la última:
// lo nuevo de un lado va al otro, lo cambiado se sube o se baja, lo borrado
// de un lado se borra en el otro (a la papelera de Documentos, o a la carpeta
// .docsync-trash del equipo) y, si un archivo cambió en los dos, se quedan
// los dos (el de este equipo como «… (copia local …)»).
enum Mode { M_BOTH = 0, M_UP = 1, M_DOWN = 2 };
enum ActKind { RECORD = 1, FORGET, MKDIR_LOCAL, DOWN, MKDIR_REMOTE, UP_NEW, UP_CHANGE, TRASH_REMOTE, TRASH_LOCAL, CONFLICT };
struct Action {
  int kind = 0;
  std::string key;
};
std::vector<Action> plan(const LocalMap& lm, const RemoteMap& rm, const KnownMap& km, int mode) {
  std::set<std::string> keys;
  for (const auto& e : lm) keys.insert(e.first);
  for (const auto& e : rm) keys.insert(e.first);
  for (const auto& e : km) keys.insert(e.first);
  std::vector<Action> acts;
  auto add = [&](int kind, const std::string& k) { acts.push_back({kind, k}); };
  for (const auto& k : keys) {
    auto l = lm.find(k);
    auto r = rm.find(k);
    auto n = km.find(k);
    bool L = l != lm.end(), R = r != rm.end(), K = n != km.end();
    if (L && R) {
      if (l->second.dir != r->second.dir) continue;   // un archivo y una carpeta con el mismo nombre: no se toca
      if (l->second.dir) {
        if (!K || n->second.rid != r->second.id) add(RECORD, k);
        continue;
      }
      bool lc = !K || l->second.mtime != n->second.mtime || l->second.size != n->second.size;
      bool rc = !K || r->second.wd != n->second.wd;
      if (!K && l->second.size == r->second.size) { add(RECORD, k); continue; }   // ya estaba en los dos
      if (lc && rc) add(mode == M_UP ? UP_CHANGE : mode == M_DOWN ? DOWN : CONFLICT, k);
      else if (lc && mode != M_DOWN) add(UP_CHANGE, k);
      else if (rc && mode != M_UP) add(DOWN, k);
    } else if (L) {
      bool synced = K && !n->second.dir == !l->second.dir;
      if (synced && mode != M_UP) add(TRASH_LOCAL, k);   // se borró en Odoo
      else if (mode != M_DOWN) add(l->second.dir ? MKDIR_REMOTE : UP_NEW, k);
      else if (K) add(FORGET, k);
    } else if (R) {
      if (K && mode != M_DOWN) add(TRASH_REMOTE, k);   // se borró en el equipo
      else if (mode != M_UP) add(r->second.dir ? MKDIR_LOCAL : DOWN, k);
      else if (K) add(FORGET, k);
    } else {
      add(FORGET, k);
    }
  }
  // Lo de dentro de una carpeta que se borra entero va con ella.
  std::set<std::string> gone;
  for (const auto& a : acts)
    if (a.kind == TRASH_LOCAL || a.kind == TRASH_REMOTE) gone.insert(a.key);
  std::vector<Action> out;
  for (const auto& a : acts) {
    bool inside = false;
    for (size_t p = a.key.find('/'); p != std::string::npos && !inside; p = a.key.find('/', p + 1)) inside = gone.count(a.key.substr(0, p)) > 0;
    if (inside) {
      if (km.count(a.key)) out.push_back({FORGET, a.key});
      continue;
    }
    out.push_back(a);
  }
  return out;
}
// Cuántos documentos sabidos se irían a la papelera (en uno u otro lado).
int trashed_count(const std::vector<Action>& acts, const KnownMap& km) {
  int n = 0;
  for (const auto& a : acts) {
    if (a.kind != TRASH_LOCAL && a.kind != TRASH_REMOTE) continue;
    for (const auto& e : km)
      if (e.first == a.key || starts(e.first, a.key + "/")) n++;
  }
  return n;
}
// Una sincronización automática no borra más de la mitad de lo sabido (un
// disco sin montar, una carpeta vaciada por error): hace falta pedirla a mano.
bool too_many_deletes(int trashed, int known) { return trashed > 20 && trashed * 2 > known; }

// ------------------------------------------------------------ las carpetas sincronizadas
enum PState { P_IDLE = 0, P_QUEUED, P_SYNCING, P_OK, P_ERROR };
struct Pair {
  int id = 0, server = 0, remote_id = 0, mode = M_BOTH;
  bool on = true;
  std::string local, remote_path;
  // cómo fue la última vez
  long long last_t = 0;
  int up = 0, down = 0, del = 0, conflicts = 0, skipped = 0;
  std::string error;
  // mientras sincroniza (no se guarda)
  int state = P_IDLE, done = 0, total = 0;
  std::string cur;
};
struct Settings {
  int every = 5;   // minutos (0: solo a mano)
  bool login = false;
  long long next_run = 0, last_run = 0;
  std::vector<Server> servers;
  std::vector<Pair> pairs;
};
std::string serialize(const Settings& s) {
  std::string o = "docsync\t1\n";
  o += "every\t" + std::to_string(s.every) + "\n";
  o += "login\t" + std::string(s.login ? "1" : "0") + "\n";
  o += "next\t" + std::to_string(s.next_run) + "\n";
  o += "last\t" + std::to_string(s.last_run) + "\n";
  for (const auto& v : s.servers)
    o += "server\t" + std::to_string(v.id) + "\t" + clean(v.name) + "\t" + clean(v.url) + "\t" + clean(v.db) + "\t" + (v.link ? "1" : "0") + "\n";
  for (const auto& p : s.pairs)
    o += "pair\t" + std::to_string(p.id) + "\t" + std::to_string(p.server) + "\t" + std::to_string(p.remote_id) + "\t" + std::to_string(p.mode) +
         "\t" + (p.on ? "1" : "0") + "\t" + std::to_string(p.last_t) + "\t" + std::to_string(p.up) + "\t" + std::to_string(p.down) + "\t" +
         std::to_string(p.del) + "\t" + std::to_string(p.conflicts) + "\t" + clean(p.error) + "\t" + clean(p.remote_path) + "\t" +
         clean(p.local) + "\n";
  return o;
}
void parse_settings(const std::string& text, Settings& s) {
  s = Settings();
  for (const auto& line : split(text, '\n')) {
    auto f = split(line, '\t');
    if (f.size() < 2) continue;
    if (f[0] == "every") s.every = (int)to_ll(f[1]);
    else if (f[0] == "login") s.login = f[1] == "1";
    else if (f[0] == "next") s.next_run = to_ll(f[1]);
    else if (f[0] == "last") s.last_run = to_ll(f[1]);
    else if (f[0] == "server" && f.size() >= 5) {
      Server v;
      v.id = (int)to_ll(f[1]);
      v.name = f[2];
      v.url = f[3];
      v.db = f[4];
      v.link = f.size() >= 6 && f[5] == "1";
      if (v.id > 0) s.servers.push_back(v);
    } else if (f[0] == "pair" && f.size() >= 14) {
      Pair p;
      p.id = (int)to_ll(f[1]);
      p.server = (int)to_ll(f[2]);
      p.remote_id = (int)to_ll(f[3]);
      p.mode = (int)to_ll(f[4]);
      p.on = f[5] == "1";
      p.last_t = to_ll(f[6]);
      p.up = (int)to_ll(f[7]);
      p.down = (int)to_ll(f[8]);
      p.del = (int)to_ll(f[9]);
      p.conflicts = (int)to_ll(f[10]);
      p.error = f[11];
      p.remote_path = f[12];
      p.local = f[13];
      p.state = p.error.empty() ? (p.last_t ? P_OK : P_IDLE) : P_ERROR;
      if (p.id > 0) s.pairs.push_back(p);
    }
  }
  if (std::find(std::begin(EVERY_M), std::end(EVERY_M), s.every) == std::end(EVERY_M)) s.every = 5;
}
std::string state_file(int pair) { return join(config_dir(), "state-" + std::to_string(pair) + ".tsv"); }
const Server* find_server(const std::vector<Server>& v, int id) {
  for (const auto& s : v)
    if (s.id == id) return &s;
  return nullptr;
}

// ------------------------------------------------------------ la sincronización
// Lo que el hilo cuenta a la ventana.
enum EvKind { EV_START = 1, EV_PROGRESS, EV_REMOTE, EV_PAIR_DONE, EV_ALL_DONE, EV_TEST, EV_FOLDERS, EV_LINK };
struct Ev {
  int kind = 0, pair = 0, id = 0, server = 0, done = 0, total = 0;
  int up = 0, down = 0, del = 0, conflicts = 0, skipped = 0;
  std::string error, text, user;
  std::vector<std::pair<int, std::string>> folders;
};
using Post = std::function<void(const Ev&)>;
const long long MAX_FILE = 100LL * 1024 * 1024;   // más grandes no se sincronizan

// Las carpetas de Documentos de un servidor, como «Clientes › Contratos».
std::vector<std::pair<int, std::string>> folder_paths(const J& j) {
  std::map<int, std::pair<int, std::string>> by;
  for (const auto& r : j.items) {
    const J& p = r["parent_id"];
    int parent = p.t == J::ARR && !p.items.empty() ? (int)p.items[0].num() : 0;
    by[(int)r["id"].num()] = {parent, r["name"].str()};
  }
  std::vector<std::pair<int, std::string>> out;
  for (const auto& [id, pn] : by) {
    std::string path = pn.second;
    int up = pn.first, guard = 0;
    while (up && by.count(up) && guard++ < 30) {
      path = by[up].second + " › " + path;
      up = by[up].first;
    }
    out.push_back({id, path});
  }
  std::sort(out.begin(), out.end(), [](const auto& a, const auto& b) { return lower(a.second) < lower(b.second); });
  return out;
}
Ev fetch_folders(const Server& s, int kind) {
  Ev e;
  e.kind = kind;
  e.server = s.id;
  Resp r = rpc(s, "search_read",
               "{\"domain\":[[\"is_folder\",\"=\",true]],\"fields\":[\"name\",\"parent_id\"],\"limit\":5000,\"order\":\"name\"}");
  J j;
  if (r.code != 200) e.error = odoo_error(r);
  else if (!parse_json(trim(r.body), j) || j.t != J::ARR) e.error = tx::E_BAD_ANSWER;
  else e.folders = folder_paths(j);
  return e;
}
// Un enlace pegado: a qué carpeta llega, como quién, y sus subcarpetas.
Ev fetch_link(const Server& s) {
  Ev e;
  e.kind = EV_LINK;
  Resp r = rpc(s, "info", "{}");
  J j;
  if (r.code != 200) e.error = odoo_error(r);
  else if (!parse_json(trim(r.body), j) || j.t != J::OBJ || j["id"].num() <= 0) e.error = tx::E_BAD_ANSWER;
  if (!e.error.empty()) return e;
  e.id = (int)j["id"].num();
  e.text = j["name"].str();
  e.user = j["user"].str();
  Ev f = fetch_folders(s, EV_LINK);
  e.error = f.error;
  e.folders = f.folders;
  return e;
}

struct Syncer {
  Pair p;
  Server s;
  Post post;
  const std::atomic<bool>& cancel;
  bool force = false;   // a mano: sin el límite de borrados
  KnownMap km;
  RemoteMap rm;
  LocalMap lm;
  Ev res;
  std::string trash_stamp;
  Syncer(const Pair& pair, const Server& server, Post po, const std::atomic<bool>& c) : p(pair), s(server), post(std::move(po)), cancel(c) {
    res.kind = EV_PAIR_DONE;
    res.pair = p.id;
  }

  std::string lpath(const std::string& rel) const { return path_of(p.local, rel); }
  int dir_id(const std::string& rel) const {
    if (rel.empty()) return p.remote_id;
    auto k = km.find(lower(rel));
    if (k != km.end() && k->second.rid) return k->second.rid;
    auto r = rm.find(lower(rel));
    return r != rm.end() ? r->second.id : 0;
  }
  void save() const {
    fl_make_path(config_dir().c_str());
    write_file(state_file(p.id), serialize_known(p.remote_id, km));
  }
  void remember(const std::string& rel, bool dir, int rid, const std::string& wd) {
    Known x;
    x.rel = rel;
    x.dir = dir;
    x.rid = rid;
    x.wd = wd;
    if (!dir) {
      struct stat st;
      if (fl_stat(lpath(rel).c_str(), &st) == 0) {
        x.mtime = (long long)st.st_mtime;
        x.size = (long long)st.st_size;
      }
    }
    km[lower(rel)] = x;
  }
  void forget_tree(const std::string& key) {
    for (auto it = km.begin(); it != km.end();) {
      if (it->first == key || starts(it->first, key + "/")) it = km.erase(it);
      else ++it;
    }
  }
  // El write_date de un documento después de subirlo.
  std::string write_date(int id, std::string& err) {
    Resp r = rpc(s, "read", "{\"ids\":[" + std::to_string(id) + "],\"fields\":[\"write_date\"]}");
    J j;
    if (r.code != 200) { err = odoo_error(r); return ""; }
    if (!parse_json(trim(r.body), j) || j.t != J::ARR || j.items.empty()) { err = tx::E_BAD_ANSWER; return ""; }
    return j.items[0]["write_date"].str();
  }
  std::string create(const std::string& fields, int& id) {
    Resp r = rpc(s, "create", "{\"vals_list\":[{" + fields + "}]}", "", 0);
    J j;
    if (r.code != 200) return odoo_error(r);
    if (!parse_json(trim(r.body), j) || j.t != J::ARR || j.items.empty()) return tx::E_BAD_ANSWER;
    id = (int)j.items[0].num();
    return "";
  }
  // Baja el documento [id] a [rel] (primero a un .dspart).
  std::string download(int id, const std::string& rel, std::string& wd) {
    std::string out = temp_file("down");
    Resp r = rpc(s, "read", "{\"ids\":[" + std::to_string(id) + "],\"fields\":[\"file\",\"write_date\"]}", out, 0);
    if (r.code != 200) {
      fl_unlink(out.c_str());
      return odoo_error(r);
    }
    std::string text;
    read_file(out, text);
    fl_unlink(out.c_str());
    J j;
    if (!parse_json(trim(text), j) || j.t != J::ARR) return tx::E_BAD_ANSWER;
    if (j.items.empty()) return fmt(tx::E_GONE, {rel});
    const J& f = j.items[0]["file"];
    // Odoo 20: {"content": base64, "size": n}; Odoo 19: el base64.
    const std::string& b = f.t == J::OBJ ? f["content"].s : f.s;
    std::string data;
    if (!b64_decode(b, data)) return tx::E_BAD_ANSWER;
    std::string dest = lpath(rel), part = dest + PART;
    fl_make_path(path_of(p.local, parent_rel(rel)).c_str());
    if (!write_file(part, data)) {
      fl_unlink(part.c_str());
      return fmt(tx::E_WRITE, {dest});
    }
    if (!replace_file(part, dest)) {
      fl_unlink(part.c_str());
      return fmt(tx::E_WRITE, {dest});
    }
    wd = j.items[0]["write_date"].str();
    return "";
  }
  // Lee el archivo local para subirlo; "" si se puede.
  std::string read_local(const std::string& rel, std::string& b64, bool& skipped) {
    long long size = file_size(lpath(rel));
    if (size > MAX_FILE) {
      skipped = true;
      return "";
    }
    std::string data;
    if (!read_file(lpath(rel), data)) return fmt(tx::E_READ, {lpath(rel)});
    b64 = b64_encode(data);
    return "";
  }
  std::string upload_new(const std::string& rel) {
    std::string b64;
    bool skip = false;
    std::string e = read_local(rel, b64, skip);
    if (!e.empty()) return e;
    if (skip) { res.skipped++; return ""; }
    int parent = dir_id(parent_rel(rel)), id = 0;
    if (!parent) return fmt(tx::E_NO_PARENT, {rel});
    e = create("\"name\":" + json_str(base_name(rel)) + ",\"parent_id\":" + std::to_string(parent) + ",\"file\":\"" + b64 + "\"", id);
    if (!e.empty()) return e;
    std::string wd = write_date(id, e);
    if (!e.empty()) return e;
    remember(rel, false, id, wd);
    res.up++;
    return "";
  }
  std::string run_action(const Action& a) {
    const LocalItem* l = lm.count(a.key) ? &lm.at(a.key) : nullptr;
    const RemoteItem* r = rm.count(a.key) ? &rm.at(a.key) : nullptr;
    std::string rel = l ? l->rel : r ? r->rel : km.count(a.key) ? km.at(a.key).rel : a.key;
    std::string e, wd;
    switch (a.kind) {
      case RECORD:
        if (r) remember(rel, r->dir, r->id, r->wd);
        return "";
      case FORGET:
        km.erase(a.key);
        return "";
      case MKDIR_LOCAL:
        fl_make_path(lpath(r->rel).c_str());
        if (!is_dir(lpath(r->rel))) return fmt(tx::E_WRITE, {lpath(r->rel)});
        remember(r->rel, true, r->id, r->wd);
        return "";
      case DOWN:
        e = download(r->id, rel, wd);
        if (!e.empty()) return e;
        remember(rel, false, r->id, wd);
        res.down++;
        return "";
      case MKDIR_REMOTE: {
        int parent = dir_id(parent_rel(rel)), id = 0;
        if (!parent) return fmt(tx::E_NO_PARENT, {rel});
        e = create("\"name\":" + json_str(base_name(rel)) + ",\"is_folder\":true,\"parent_id\":" + std::to_string(parent), id);
        if (!e.empty()) return e;
        remember(rel, true, id, "");
        res.up++;
        return "";
      }
      case UP_NEW:
        return upload_new(rel);
      case UP_CHANGE: {
        std::string b64;
        bool skip = false;
        e = read_local(rel, b64, skip);
        if (!e.empty()) return e;
        if (skip) { res.skipped++; return ""; }
        int id = r->id;
        Resp w = rpc(s, "write", "{\"ids\":[" + std::to_string(id) + "],\"vals\":{\"file\":\"" + b64 + "\"}}", "", 0);
        if (w.code != 200) return odoo_error(w);
        wd = write_date(id, e);
        if (!e.empty()) return e;
        remember(rel, false, id, wd);
        res.up++;
        return "";
      }
      case TRASH_REMOTE: {
        Resp t = rpc(s, "action_trash", "{\"ids\":[" + std::to_string(r->id) + "]}");
        if (t.code != 200 && t.code != 422) return odoo_error(t);   // 422: ya no estaba
        forget_tree(a.key);
        res.del++;
        return "";
      }
      case TRASH_LOCAL: {
        std::string dest = path_of(join(join(p.local, TRASH_DIR), trash_stamp), native_rel(rel));
        fl_make_path(dest.substr(0, dest.find_last_of("/\\")).c_str());
        if (fl_rename(lpath(rel).c_str(), dest.c_str()) != 0) return fmt(tx::E_WRITE, {lpath(rel)});
        forget_tree(a.key);
        res.del++;
        return "";
      }
      case CONFLICT: {
        // Se quedan los dos: el de este equipo, con otro nombre, también se sube.
        std::string copy = parent_rel(rel);
        std::string name = with_suffix(base_name(rel), fmt(tx::CONFLICT_SUFFIX, {stamp(now_t())}));
        copy = copy.empty() ? name : copy + "/" + name;
        if (fl_rename(lpath(rel).c_str(), lpath(copy).c_str()) != 0) return fmt(tx::E_WRITE, {lpath(rel)});
        e = download(r->id, rel, wd);
        if (!e.empty()) return e;
        remember(rel, false, r->id, wd);
        res.down++;
        res.conflicts++;
        return upload_new(copy);
      }
    }
    return "";
  }
  void progress(int done, int total, const std::string& cur) {
    Ev e;
    e.kind = EV_PROGRESS;
    e.pair = p.id;
    e.done = done;
    e.total = total;
    e.text = cur;
    post(e);
  }
  Ev run() {
    if (trim(p.local).empty() || !is_dir(p.local)) {
      res.error = fmt(tx::E_LOCAL_MISSING, {p.local});
      return res;
    }
    // La carpeta nueva en Odoo, con el nombre de la local; con un enlace, dentro
    // de su carpeta (fuera de ella el enlace no puede crear nada).
    if (p.remote_id <= 0) {
      std::string parent, inside;
      if (s.link || link_key(s.key)) {
        Resp r = rpc(s, "info", "{}");
        J j;
        if (r.code != 200) { res.error = odoo_error(r); return res; }
        if (!parse_json(trim(r.body), j) || j.t != J::OBJ || j["id"].num() <= 0) { res.error = tx::E_BAD_ANSWER; return res; }
        parent = ",\"parent_id\":" + std::to_string((long long)j["id"].num());
        inside = j["name"].str() + " › ";
      }
      int id = 0;
      std::string e = create("\"name\":" + json_str(base_name(p.local)) + ",\"is_folder\":true" + parent, id);
      if (!e.empty()) { res.error = e; return res; }
      p.remote_id = id;
      p.remote_path = inside + base_name(p.local);
      Ev x;
      x.kind = EV_REMOTE;
      x.pair = p.id;
      x.id = id;
      x.text = p.remote_path;
      post(x);
    }
    Resp r = rpc(s, "search_read",
                 "{\"domain\":[[\"id\",\"child_of\"," + std::to_string(p.remote_id) +
                     "]],\"fields\":[\"name\",\"is_folder\",\"parent_id\",\"write_date\",\"file_size\"]}",
                 "", 120);
    J j;
    if (r.code != 200) { res.error = odoo_error(r); return res; }
    if (!parse_json(trim(r.body), j) || j.t != J::ARR) { res.error = tx::E_BAD_ANSWER; return res; }
    bool found = false;
    rm = remote_map(parse_remote(j), p.remote_id, found);
    if (!found) { res.error = tx::E_REMOTE_GONE; return res; }
    scan(p.local, "", 0, lm);
    std::string text;
    if (read_file(state_file(p.id), text)) km = parse_known(text, p.remote_id);
    auto acts = plan(lm, rm, km, p.mode);
    int gone = trashed_count(acts, km);
    if (!force && too_many_deletes(gone, (int)km.size())) {
      res.error = fmt(tx::E_MASS, {std::to_string(gone)});
      return res;
    }
    trash_stamp = stamp(now_t());
    int total = 0, done = 0;
    for (const auto& a : acts) total += (a.kind == RECORD || a.kind == FORGET) ? 0 : 1;
    for (const auto& a : acts) {
      if (cancel) break;
      bool work = a.kind != RECORD && a.kind != FORGET;
      if (work) progress(done, total, base_name(lm.count(a.key) ? lm.at(a.key).rel : rm.count(a.key) ? rm.at(a.key).rel : a.key));
      std::string e = run_action(a);
      if (!e.empty()) {
        res.error = e;
        break;
      }
      if (work && ++done % 20 == 0) save();
    }
    save();
    return res;
  }
};
Ev sync_pair(const Pair& p, const Server& s, const Post& post, const std::atomic<bool>& cancel, bool force) {
  Syncer y(p, s, post, cancel);
  y.force = force;
  return y.run();
}

// ------------------------------------------------------------ la clave API
// En el Llavero de macOS; en Windows y Linux, en un archivo de la carpeta de
// ajustes que solo lee el usuario.
std::string sh_quote(const std::string& s) {
  std::string q = "'";
  for (char c : s) q += c == '\'' ? std::string("'\\''") : std::string(1, c);
  return q + "'";
}
std::string server_service(int id) { return "docsync odoo " + std::to_string(id); }
std::string secret_file(const std::string& service) { return join(config_dir(), safe_name(service) + ".key"); }
std::string secret_get(const std::string& service) {
#ifdef __APPLE__
  if (!testing()) {
    std::string cmd = "/usr/bin/security find-generic-password -a dmarlon-docsync -s " + sh_quote(service) + " -w 2>/dev/null";
    FILE* p = popen(cmd.c_str(), "r");
    if (!p) return "";
    char buf[512];
    std::string out;
    size_t n;
    while ((n = std::fread(buf, 1, sizeof buf, p)) > 0) out.append(buf, n);
    pclose(p);
    return trim(out);
  }
#endif
  std::string v;
  read_file(secret_file(service), v);
  return trim(v);
}
void secret_set(const std::string& service, const std::string& value) {
  fl_make_path(config_dir().c_str());
#ifdef __APPLE__
  if (!testing()) {
    std::string cmd = "/usr/bin/security add-generic-password -U -a dmarlon-docsync -s " + sh_quote(service) + " -w " + sh_quote(value) +
                      " >/dev/null 2>&1";
    int r = std::system(cmd.c_str());
    (void)r;
    return;
  }
#endif
  write_private(secret_file(service), value);
}
void secret_del(const std::string& service) {
#ifdef __APPLE__
  if (!testing()) {
    std::string cmd = "/usr/bin/security delete-generic-password -a dmarlon-docsync -s " + sh_quote(service) + " >/dev/null 2>&1";
    int r = std::system(cmd.c_str());
    (void)r;
    return;
  }
#endif
  fl_unlink(secret_file(service).c_str());
}

// ------------------------------------------------------------ el sistema
std::string exe_path() {
#ifdef _WIN32
  wchar_t w[MAX_PATH * 2];
  DWORD n = GetModuleFileNameW(nullptr, w, MAX_PATH * 2);
  char buf[MAX_PATH * 6];
  fl_utf8fromwc(buf, sizeof buf, w, n);
  return buf;
#elif defined(__APPLE__)
  char buf[4096];
  uint32_t n = sizeof buf;
  if (_NSGetExecutablePath(buf, &n) != 0) return "";
  char real[4096];
  return realpath(buf, real) ? real : buf;
#else
  char buf[4096];
  ssize_t n = readlink("/proc/self/exe", buf, sizeof buf - 1);
  return n > 0 ? std::string(buf, (size_t)n) : "";
#endif
}
std::string xml_escape(const std::string& s) {
  std::string o;
  for (char c : s) {
    if (c == '&') o += "&amp;";
    else if (c == '<') o += "&lt;";
    else if (c == '>') o += "&gt;";
    else if (c == '"') o += "&quot;";
    else o += c;
  }
  return o;
}
// Abrir al iniciar sesión, ya en la barra (-iconic): un LaunchAgent en macOS
// y la clave Run del registro en Windows.
std::string login_plist(const std::string& exe) {
  return "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
         "<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n"
         "<plist version=\"1.0\"><dict>\n"
         "  <key>Label</key><string>xyz.dmarlonstudio.docsync</string>\n"
         "  <key>ProgramArguments</key><array><string>" + xml_escape(exe) + "</string><string>-iconic</string></array>\n"
         "  <key>RunAtLoad</key><true/>\n"
         "</dict></plist>\n";
}
std::string login_file() {
  if (testing()) return join(config_dir(), "login-item.plist");
  return home_dir() + "/Library/LaunchAgents/xyz.dmarlonstudio.docsync.plist";
}
bool login_set(bool on) {
#ifdef _WIN32
  if (!testing()) {
    HKEY k;
    if (RegOpenKeyExW(HKEY_CURRENT_USER, L"Software\\Microsoft\\Windows\\CurrentVersion\\Run", 0, KEY_SET_VALUE, &k) != ERROR_SUCCESS)
      return false;
    LONG r;
    if (on) {
      std::wstring cmd = L"\"" + wide(exe_path()) + L"\" -iconic";
      r = RegSetValueExW(k, L"DMarlon Documents Sync", 0, REG_SZ, (const BYTE*)cmd.c_str(), (DWORD)((cmd.size() + 1) * sizeof(wchar_t)));
    } else {
      r = RegDeleteValueW(k, L"DMarlon Documents Sync");
      if (r == ERROR_FILE_NOT_FOUND) r = ERROR_SUCCESS;
    }
    RegCloseKey(k);
    return r == ERROR_SUCCESS;
  }
#endif
  std::string f = login_file();
  if (!on) {
    fl_unlink(f.c_str());
    return !exists(f);
  }
  fl_make_path(f.substr(0, f.find_last_of("/\\")).c_str());
  return write_file(f, login_plist(exe_path()));
}
bool started_iconic() {
#ifdef _WIN32
  const wchar_t* c = GetCommandLineW();
  return c && wcsstr(c, L" -iconic") != nullptr;
#elif defined(__APPLE__)
  int n = *_NSGetArgc();
  char** v = *_NSGetArgv();
  for (int i = 1; i < n; i++)
    if (std::strcmp(v[i], "-iconic") == 0) return true;
  return false;
#else
  return false;
#endif
}
// Una sola copia de la app abierta (dos a la vez sincronizarían lo mismo).
bool single_instance() {
  if (testing()) return true;
#ifdef _WIN32
  HANDLE m = CreateMutexW(nullptr, TRUE, L"Local\\DMarlonStudio.DocumentsSync");
  return m && GetLastError() != ERROR_ALREADY_EXISTS;
#else
  fl_make_path(config_dir().c_str());
  int fd = open(join(config_dir(), "app.lock").c_str(), O_RDWR | O_CREAT, 0600);
  return fd < 0 || flock(fd, LOCK_EX | LOCK_NB) == 0;
#endif
}
// Abre una carpeta, un archivo o una dirección con su programa.
void open_path(const std::string& path) {
#ifdef _WIN32
  ShellExecuteW(nullptr, L"open", wide(path).c_str(), nullptr, nullptr, SW_SHOWNORMAL);
#else
#ifdef __APPLE__
  const char* tool = "/usr/bin/open";
#else
  const char* tool = "xdg-open";
#endif
  pid_t pid;
  std::string p = path;
  char* argv[] = {(char*)tool, (char*)p.c_str(), nullptr};
  if (posix_spawnp(&pid, tool, nullptr, nullptr, argv, environ) == 0) {
    std::thread([pid] { int st; waitpid(pid, &st, 0); }).detach();
  }
#endif
}
void notify_mac(const std::string& title, const std::string& text) {
#ifdef __APPLE__
  auto safe = [](std::string s) {
    std::string o;
    for (char c : s)
      if (c != '"' && c != '\\' && c != '\'' && c != '\n') o += c;
    return o;
  };
  std::string cmd = "/usr/bin/osascript -e 'display notification \"" + safe(text) + "\" with title \"" + safe(title) + "\"' >/dev/null 2>&1";
  std::thread([cmd] { int r = std::system(cmd.c_str()); (void)r; }).detach();
#else
  (void)title;
  (void)text;
#endif
}
// Documentos en el navegador.
std::string odoo_link(const Server& s) { return s.url + "/odoo/action-falcon_document.action_falcon_document"; }

// ------------------------------------------------------------ el menú de la barra
struct MenuEntry {
  std::string title;
  int tag = 0;
  bool enabled = true, sep = false;
  int dot = -1;
  std::vector<MenuEntry> sub;
};
enum Act { A_SYNC_ONE = 1, A_FOLDER_ONE = 2, A_ODOO_ONE = 3, A_SYNC = 50, A_WINDOW = 52, A_QUIT = 53, A_TO_BAR = 54 };
inline int tag(int act, int idx) { return act * 1000 + idx; }
MenuEntry text_entry(const std::string& t) {
  MenuEntry e;
  e.title = t;
  e.enabled = false;
  return e;
}
MenuEntry sep_entry() {
  MenuEntry e;
  e.sep = true;
  return e;
}
MenuEntry act_entry(const std::string& t, int tg) {
  MenuEntry e;
  e.title = t;
  e.tag = tg;
  return e;
}
const char* state_emoji(int st) {
  switch (st) {
    case P_OK: return "✅";
    case P_ERROR: return "⚠️";
    case P_QUEUED: case P_SYNCING: return "🔄";
    default: return "⚪️";
  }
}
std::string short_state(const Pair& p, long long now) {
  if (!p.on) return tx::ST_PAUSED;
  switch (p.state) {
    case P_QUEUED: return tx::ST_QUEUED;
    case P_SYNCING: return p.total ? fmt(tx::ST_PROGRESS_SHORT, {std::to_string(p.done), std::to_string(p.total)}) : tx::ST_LOOKING;
    case P_ERROR: return tx::ST_ERROR_SHORT;
    default: return p.last_t ? when(p.last_t, now) : tx::ST_NEVER_SHORT;
  }
}
std::vector<MenuEntry> bar_menu(const Settings& st, bool running, int done, int total, long long now) {
  std::vector<MenuEntry> m;
  m.push_back(text_entry(fmt(tx::BAR_NEXT, {st.every > 0 && st.next_run > 0 ? when(st.next_run, now) : std::string(tx::BAR_MANUAL)})));
  m.push_back(text_entry(fmt(tx::BAR_LAST, {when(st.last_run, now)})));
  m.push_back(sep_entry());
  int shown = 0;
  for (int i = 0; i < (int)st.pairs.size() && shown < 25; i++) {
    const Pair& p = st.pairs[(size_t)i];
    shown++;
    MenuEntry e;
    e.title = base_name(p.local) + "  ·  " + short_state(p, now);
    e.dot = p.on ? p.state : P_IDLE;
    e.sub.push_back(act_entry(tx::BAR_SYNC_ONE, tag(A_SYNC_ONE, i)));
    e.sub.push_back(act_entry(tx::BAR_OPEN_FOLDER, tag(A_FOLDER_ONE, i)));
    e.sub.push_back(act_entry(tx::BAR_OPEN_ODOO, tag(A_ODOO_ONE, i)));
    if (!p.error.empty() && p.state == P_ERROR) {
      e.sub.push_back(sep_entry());
      e.sub.push_back(text_entry(p.error.size() > 90 ? p.error.substr(0, 90) + "…" : p.error));
    }
    m.push_back(e);
  }
  if (shown) m.push_back(sep_entry());
  if (running) m.push_back(text_entry(fmt(tx::BAR_RUNNING, {std::to_string(done), std::to_string(total)})));
  else m.push_back(act_entry(tx::BAR_SYNC, tag(A_SYNC, 0)));
  m.push_back(act_entry(tx::BAR_WINDOW, tag(A_WINDOW, 0)));
  m.push_back(sep_entry());
  m.push_back(act_entry(tx::BAR_QUIT, tag(A_QUIT, 0)));
  return m;
}
std::string menu_key(const std::vector<MenuEntry>& m) {
  std::string k;
  for (const auto& e : m) k += e.title + "|" + std::to_string(e.tag) + "|" + std::to_string(e.dot) + "{" + menu_key(e.sub) + "}";
  return k;
}
// Un texto para un menú de FLTK: «/», «&», «\» y «_» no son órdenes.
std::string menu_label(const std::string& s) {
  std::string o;
  for (char c : s) {
    if (c == '/' || c == '\\' || c == '&' || c == '_') o += '\\';
    o += c;
  }
  return o;
}

// ------------------------------------------------------------ la lista
inline Fl_Color rgb(unsigned c) { return fl_rgb_color((uchar)(c >> 16), (uchar)(c >> 8), (uchar)c); }
void round_box(int x, int y, int w, int h, int r, Fl_Color fill, Fl_Color line) {
  fl_color(fill);
  fl_rounded_rectf(x, y, w, h, r);
  fl_color(line);
  fl_rounded_rect(x, y, w, h, r);
}
std::string fit(const std::string& s, int w) {
  if ((int)fl_width(s.c_str()) <= w) return s;
  std::string t = s;
  while (!t.empty() && (int)fl_width((t + "…").c_str()) > w) {
    t.pop_back();
    while (!t.empty() && ((unsigned char)t.back() & 0xC0) == 0x80) t.pop_back();
  }
  return t + "…";
}
const char* mode_text(int m) { return m == M_UP ? tx::MODE_UP : m == M_DOWN ? tx::MODE_DOWN : tx::MODE_BOTH; }
// El icono de la app: una caja verde (la tapa clara, los lados más oscuros y
// una cinta), en RGBA de n×n, sin fondo. Con badge, un punto abajo a la
// derecha: 1 sincronizando (azul), 2 con un error (rojo).
struct Pt {
  double x, y;
};
bool in_poly(const std::vector<Pt>& p, double x, double y) {
  int side = 0;
  for (size_t i = 0; i < p.size(); i++) {
    const Pt& a = p[i];
    const Pt& b = p[(i + 1) % p.size()];
    double c = (b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x);
    if (c > 0) {
      if (side < 0) return false;
      side = 1;
    } else if (c < 0) {
      if (side > 0) return false;
      side = -1;
    }
  }
  return true;
}
std::vector<unsigned char> box_icon(int n, int badge) {
  struct Face {
    std::vector<Pt> p;
    unsigned c;
  };
  const std::vector<Face> faces = {
      {{{0.5, 0.05}, {0.95, 0.27}, {0.5, 0.49}, {0.05, 0.27}}, 0x4ade80},       // la tapa
      {{{0.05, 0.27}, {0.5, 0.49}, {0.5, 0.97}, {0.05, 0.75}}, 0x16a34a},       // el lado izquierdo
      {{{0.5, 0.49}, {0.95, 0.27}, {0.95, 0.75}, {0.5, 0.97}}, 0x166534},       // el derecho
      {{{0.23, 0.182}, {0.32, 0.138}, {0.77, 0.358}, {0.68, 0.402}}, 0xbbf7d0},  // la cinta
      {{{0.68, 0.402}, {0.77, 0.358}, {0.77, 0.6}, {0.68, 0.644}}, 0x86efac},   // y por el lado
  };
  const unsigned dot = badge == 1 ? 0x2563eb : 0xdc2626;
  const int SS = 4;
  std::vector<unsigned char> out((size_t)n * (size_t)n * 4, 0);
  for (int y = 0; y < n; y++)
    for (int x = 0; x < n; x++) {
      int r = 0, g = 0, b = 0, hits = 0;
      for (int sy = 0; sy < SS; sy++)
        for (int sx = 0; sx < SS; sx++) {
          double u = (x + (sx + 0.5) / SS) / n, v = (y + (sy + 0.5) / SS) / n;
          long c = -1;
          for (const auto& f : faces)
            if (in_poly(f.p, u, v)) c = (long)f.c;
          if (badge == 1 || badge == 2) {
            double d = (u - 0.78) * (u - 0.78) + (v - 0.78) * (v - 0.78);
            if (d <= 0.22 * 0.22) c = d <= 0.16 * 0.16 ? (long)dot : 0xffffff;
          }
          if (c < 0) continue;
          r += (int)((c >> 16) & 255);
          g += (int)((c >> 8) & 255);
          b += (int)(c & 255);
          hits++;
        }
      if (!hits) continue;
      unsigned char* o = &out[((size_t)y * (size_t)n + (size_t)x) * 4];
      o[0] = (unsigned char)(r / hits);
      o[1] = (unsigned char)(g / hits);
      o[2] = (unsigned char)(b / hits);
      o[3] = (unsigned char)(hits * 255 / (SS * SS));
    }
  return out;
}
// Una carpeta dibujada (de este equipo o de Odoo).
void folder_icon(int x, int y, Fl_Color c) {
  fl_color(c);
  fl_rounded_rectf(x, y + 3, 12, 6, 2);
  fl_rounded_rectf(x, y + 6, 26, 18, 3);
}
class ListView : public Fl_Widget {
public:
  struct Hit {
    int x, y, w, h, act, idx;
  };
  Settings* st = nullptr;
  int scroll = 0, content_h = 0;
  std::vector<Hit> hits;
  std::function<void(int, int)> on_act;
  ListView(int X, int Y, int W, int H) : Fl_Widget(X, Y, W, H) {}
  int hit_at(int X, int Y) const {
    for (int i = (int)hits.size() - 1; i >= 0; i--) {
      const Hit& h = hits[(size_t)i];
      if (X >= h.x && X < h.x + h.w && Y >= h.y && Y < h.y + h.h) return i;
    }
    return -1;
  }
  int handle(int e) override {
    if (e == FL_PUSH) {
      int i = hit_at(Fl::event_x(), Fl::event_y());
      if (i >= 0 && on_act) on_act(hits[(size_t)i].act, hits[(size_t)i].idx);
      return 1;
    }
    if (e == FL_MOUSEWHEEL) {
      scroll = imax(0, imin(scroll + Fl::event_dy() * 36, imax(0, content_h - h())));
      redraw();
      return 1;
    }
    if (e == FL_ENTER || e == FL_LEAVE || e == FL_MOVE) return 1;
    return Fl_Widget::handle(e);
  }
  void button(int bx, int by, int bw, int bh, const char* label, int act, int idx, bool primary) {
    round_box(bx, by, bw, bh, 8, primary ? rgb(0x714b67) : rgb(0xffffff), primary ? rgb(0x714b67) : rgb(0xcbd5e1));
    fl_font(FL_HELVETICA_BOLD, 13);
    fl_color(primary ? FL_WHITE : rgb(0x1f2937));
    fl_draw(label, bx, by, bw, bh, FL_ALIGN_CENTER);
    hits.push_back({bx, by, bw, bh, act, idx});
  }
  void empty_card(const char* title, const char* help, const char* btn, int act) {
    int cw = imin(w() - 80, 720), cx = x() + (w() - cw) / 2, cy = y() + 60;
    round_box(cx, cy, cw, 200, 14, rgb(0xffffff), rgb(0xe2e8f0));
    fl_font(FL_HELVETICA_BOLD, 20);
    fl_color(rgb(0x111827));
    fl_draw(title, cx + 30, cy + 26, cw - 60, 30, FL_ALIGN_LEFT);
    fl_font(FL_HELVETICA, 15);
    fl_color(rgb(0x4b5563));
    fl_draw(help, cx + 30, cy + 66, cw - 60, 80, (Fl_Align)(FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP));
    button(cx + 30, cy + 150, 230, 34, btn, act, -1, true);
  }
  void draw() override {
    fl_push_clip(x(), y(), w(), h());
    fl_color(rgb(0xf4f6f9));
    fl_rectf(x(), y(), w(), h());
    hits.clear();
    if (!st || st->servers.empty() || st->pairs.empty()) {
      if (!st || st->servers.empty()) empty_card(tx::EMPTY_TITLE, tx::EMPTY_HELP, tx::BTN_ADD_SERVER, 10);
      else empty_card(tx::EMPTY_PAIRS_TITLE, tx::EMPTY_PAIRS, tx::BTN_ADD_FOLDER, 11);
      content_h = 0;
      fl_pop_clip();
      return;
    }
    long long now = now_t();
    int left = x() + 14, right = x() + w() - 14;
    int col_odoo = left + 380, col_state = left + imax(660, (w() - 28) * 3 / 5);
    int yy = y() + 10 - scroll;
    fl_font(FL_HELVETICA_BOLD, 11);
    fl_color(rgb(0x64748b));
    fl_draw(tx::COL_LOCAL, left + 52, yy + 14);
    fl_draw(tx::COL_ODOO, col_odoo, yy + 14);
    fl_draw(tx::COL_STATE, col_state, yy + 14);
    yy += 24;
    for (int i = 0; i < (int)st->pairs.size(); i++) {
      const Pair& p = st->pairs[(size_t)i];
      const int ch = 92;
      if (yy + ch >= y() && yy <= y() + h()) {
        round_box(left, yy, right - left, ch, 12, p.on ? rgb(0xffffff) : rgb(0xf8fafc), rgb(0xe2e8f0));
        // la casilla: en pausa o no
        int bx = left + 16, by = yy + 18;
        round_box(bx, by, 22, 22, 6, p.on ? rgb(0x714b67) : rgb(0xffffff), p.on ? rgb(0x714b67) : rgb(0x94a3b8));
        if (p.on) {
          fl_color(FL_WHITE);
          fl_line_style(FL_SOLID, 3);
          fl_line(bx + 5, by + 11, bx + 9, by + 16, bx + 17, by + 6);
          fl_line_style(0);
        }
        hits.push_back({bx - 8, by - 8, 38, 38, 0, i});
        // en este equipo
        folder_icon(left + 50, yy + 14, rgb(0x3b82f6));
        fl_font(FL_HELVETICA_BOLD, 15);
        fl_color(p.on ? rgb(0x0f172a) : rgb(0x64748b));
        fl_draw(fit(base_name(p.local), col_odoo - left - 110).c_str(), left + 84, yy + 32);
        fl_font(FL_HELVETICA, 12);
        fl_color(rgb(0x64748b));
        fl_draw(fit(p.local, col_odoo - left - 70).c_str(), left + 52, yy + 58);
        fl_draw(fit(mode_text(p.mode), col_odoo - left - 70).c_str(), left + 52, yy + 78);
        // la flecha y Odoo
        fl_font(FL_HELVETICA_BOLD, 18);
        fl_color(rgb(0x94a3b8));
        fl_draw(p.mode == M_UP ? "→" : p.mode == M_DOWN ? "←" : "⇄", col_odoo - 34, yy + 34);
        const Server* sv = find_server(st->servers, p.server);
        int ow = col_state - col_odoo - 20;
        folder_icon(col_odoo, yy + 14, rgb(0x714b67));
        fl_font(FL_HELVETICA_BOLD, 15);
        fl_color(rgb(0x0f172a));
        std::string rname = p.remote_id ? p.remote_path : std::string(tx::REMOTE_NEW);
        fl_draw(fit(rname, ow - 36).c_str(), col_odoo + 34, yy + 32);
        fl_font(FL_HELVETICA, 12);
        fl_color(rgb(0x64748b));
        fl_draw(fit(sv ? sv->name + " · " + sv->url : std::string(tx::E_NO_SERVER), ow).c_str(), col_odoo, yy + 58);
        // el estado
        int sw = right - col_state - 12;
        int line1 = yy + 32, line2 = yy + 52;
        if (!p.on) {
          fl_font(FL_HELVETICA, 13);
          fl_color(rgb(0x94a3b8));
          fl_draw(tx::ST_PAUSED, col_state, line1);
        } else if (p.state == P_SYNCING) {
          double pct = p.total > 0 ? (double)p.done / (double)p.total : 0;
          round_box(col_state, yy + 20, sw, 10, 5, rgb(0xe2e8f0), rgb(0xe2e8f0));
          if (pct > 0) {
            fl_color(rgb(0x714b67));
            fl_rounded_rectf(col_state, yy + 20, imax(10, (int)(sw * pct)), 10, 5);
          }
          fl_font(FL_HELVETICA, 12);
          fl_color(rgb(0x5b3b53));
          std::string t = p.total ? fmt(tx::ST_PROGRESS, {std::to_string(p.done), std::to_string(p.total), p.cur}) : std::string(tx::ST_LOOKING);
          fl_draw(fit(t, sw).c_str(), col_state, line2);
        } else if (p.state == P_QUEUED) {
          fl_font(FL_HELVETICA, 13);
          fl_color(rgb(0x5b3b53));
          fl_draw(tx::ST_QUEUED, col_state, line1);
        } else if (p.state == P_ERROR) {
          fl_font(FL_HELVETICA_BOLD, 13);
          fl_color(rgb(0xb91c1c));
          fl_draw(tx::ST_ERROR_SHORT, col_state, yy + 28);
          fl_font(FL_HELVETICA, 12);
          fl_draw(p.error.c_str(), col_state, yy + 34, sw, 30, (Fl_Align)(FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP | FL_ALIGN_CLIP));
        } else if (p.last_t) {
          fl_font(FL_HELVETICA_BOLD, 13);
          fl_color(rgb(0x15803d));
          fl_draw(fit("✓ " + fmt(tx::ST_OK, {ds::when(p.last_t, now)}), sw).c_str(), col_state, line1);
          fl_font(FL_HELVETICA, 12);
          fl_color(rgb(0x64748b));
          std::string t = fmt(tx::ST_COUNTS, {std::to_string(p.up), std::to_string(p.down), std::to_string(p.del)});
          if (p.conflicts) t += "  ·  " + fmt(tx::ST_CONFLICTS, {std::to_string(p.conflicts)});
          fl_draw(fit(t, sw).c_str(), col_state, line2);
        } else {
          fl_font(FL_HELVETICA, 13);
          fl_color(rgb(0x94a3b8));
          fl_draw(fit(tx::ST_NEVER, sw).c_str(), col_state, line1);
        }
        // los botones
        int bw1 = 104, bw2 = 80, bw3 = 72, by2 = yy + ch - 34;
        int bx3 = right - 12 - bw3, bx2 = bx3 - 8 - bw2, bx1 = bx2 - 8 - bw1;
        button(bx1, by2, bw1, 26, tx::BTN_SYNC, 1, i, false);
        button(bx2, by2, bw2, 26, tx::BTN_FOLDER, 2, i, false);
        button(bx3, by2, bw3, 26, tx::BTN_EDIT, 3, i, false);
      }
      yy += ch + 10;
    }
    content_h = yy + scroll - y();
    if (scroll > imax(0, content_h - h())) scroll = imax(0, content_h - h());
    fl_pop_clip();
  }
};

// ------------------------------------------------------------ pruebas internas
Settings demo_settings(long long now) {
  Settings s;
  s.every = 5;
  s.last_run = now - 120;
  s.next_run = now + 180;
  Server a;
  a.id = 1;
  a.name = "erp20";
  a.url = "https://mis-odoo-20-erp20.communitysh.xyz";
  Server b;
  b.id = 2;
  b.name = tx::DEMO_OFFICE;
  b.url = "https://odoo.example.com";
  b.db = "oficina";
  s.servers = {a, b};
#ifdef _WIN32
  std::string home = "C:\\Users\\demo\\Documents\\";
#else
  std::string home = "/Users/demo/Documents/";
#endif
  auto add = [&](int id, int server, const char* local, const char* remote, int mode, int state, long long ago, int up, int down, int del) {
    Pair p;
    p.id = id;
    p.server = server;
    p.local = home + local;
    p.remote_id = 100 + id;
    p.remote_path = remote;
    p.mode = mode;
    p.state = state;
    p.last_t = ago ? now - ago : 0;
    p.up = up;
    p.down = down;
    p.del = del;
    s.pairs.push_back(p);
  };
  add(1, 1, tx::DEMO_F1, tx::DEMO_R1, M_BOTH, P_OK, 120, 3, 1, 0);
  add(2, 1, tx::DEMO_F2, tx::DEMO_R2, M_UP, P_OK, 120, 12, 0, 0);
  add(3, 2, tx::DEMO_F3, tx::DEMO_R3, M_DOWN, P_ERROR, 7200, 0, 0, 0);
  s.pairs[2].error = tx::E_KEY;
  add(4, 1, tx::DEMO_F4, tx::DEMO_R4, M_BOTH, P_OK, 86400 + 3600, 0, 4, 1);
  s.pairs[3].conflicts = 1;
  return s;
}

LocalItem li(const std::string& rel, bool dir, long long mtime, long long size) {
  LocalItem x;
  x.rel = rel;
  x.dir = dir;
  x.mtime = mtime;
  x.size = size;
  return x;
}
RemoteItem ri(const std::string& rel, bool dir, int id, const std::string& wd, long long size) {
  RemoteItem x;
  x.rel = rel;
  x.dir = dir;
  x.id = id;
  x.wd = wd;
  x.size = size;
  return x;
}
Known kn(const std::string& rel, bool dir, int id, const std::string& wd, long long mtime, long long size) {
  Known x;
  x.rel = rel;
  x.dir = dir;
  x.rid = id;
  x.wd = wd;
  x.mtime = mtime;
  x.size = size;
  return x;
}
int kind_of(const std::vector<Action>& v, const std::string& key) {
  for (const auto& a : v)
    if (a.key == key) return a.kind;
  return 0;
}

int selftest() {
  int f = 0;
  auto chk = [&](bool ok, const char* what) {
    if (!ok) {
      std::printf("FAIL %s\n", what);
      f++;
    }
  };
  // base64 y JSON
  std::string bin;
  for (int i = 0; i < 256; i++) bin += (char)i;
  for (size_t n : {0, 1, 2, 3, 4, 5, 255, 256}) {
    std::string part = bin.substr(0, n), back;
    chk(b64_decode(b64_encode(part), back) && back == part, "base64 ida y vuelta");
  }
  chk(b64_encode("hola") == "aG9sYQ==", "base64 de hola");
  std::string out;
  chk(b64_decode("aG9s\nYQ==", out) && out == "hola", "base64 con saltos");
  chk(!b64_decode("a*b", out), "base64 malo");
  chk(json_str("a\"b\\c\nd\x01") == "\"a\\\"b\\\\c\\nd\\u0001\"", "json_str");
  J j;
  chk(parse_json(json_str("Informe ñ \"2026\".pdf"), j) && j.s == "Informe ñ \"2026\".pdf", "json_str se lee");
  chk(parse_json("[{\"id\":2,\"file\":{\"content\":\"aG9sYQ==\",\"size\":4}}]", j) && j.items[0]["file"]["content"].s == "aG9sYQ==",
      "el archivo de Odoo 20");
  // direcciones
  chk(normalize_base("mis-odoo.communitysh.xyz/odoo/action-89") == "https://mis-odoo.communitysh.xyz", "dirección con ruta");
  chk(normalize_base("http://localhost:8069/") == "http://localhost:8069", "localhost");
  chk(normalize_base("no vale") == "" && normalize_base("intranet") == "", "dirección mala");
  // nombres
  chk(safe_name("a/b:c?.") == "a_b_c_", "nombre seguro");
  chk(with_suffix("informe.pdf", " (2)") == "informe (2).pdf" && with_suffix("LEEME", " (2)") == "LEEME (2)", "sufijo");
  chk(skip_name(".DS_Store") && skip_name("~$carta.docx") && skip_name("x.tmp") && skip_name("a.pdf.dspart") && skip_name(TRASH_DIR) &&
          !skip_name("carta.docx"),
      "lo que no se sincroniza");
  chk(parent_rel("a/b/c.txt") == "a/b" && parent_rel("c.txt") == "", "carpeta de una ruta");
  chk(base_name("/Users/demo/Facturas/") == "Facturas", "nombre de una carpeta");
  // Odoo: el árbol de la carpeta (con nombres repetidos y lo de la papelera fuera)
  const char* listing =
      "[{\"id\":10,\"name\":\"Raiz\",\"is_folder\":true,\"parent_id\":false,\"write_date\":\"w\",\"file_size\":0},"
      "{\"id\":11,\"name\":\"Fotos\",\"is_folder\":true,\"parent_id\":[10,\"Raiz\"],\"write_date\":\"w\",\"file_size\":0},"
      "{\"id\":12,\"name\":\"a.jpg\",\"is_folder\":false,\"parent_id\":[11,\"Fotos\"],\"write_date\":\"w1\",\"file_size\":5},"
      "{\"id\":13,\"name\":\"A.JPG\",\"is_folder\":false,\"parent_id\":[11,\"Fotos\"],\"write_date\":\"w2\",\"file_size\":6},"
      "{\"id\":14,\"name\":\"x/y.txt\",\"is_folder\":false,\"parent_id\":[10,\"Raiz\"],\"write_date\":\"w3\",\"file_size\":1},"
      "{\"id\":15,\"name\":\"suelto.txt\",\"is_folder\":false,\"parent_id\":[99,\"En la papelera\"],\"write_date\":\"w\",\"file_size\":1}]";
  chk(parse_json(listing, j), "lista de Odoo");
  bool found = false;
  RemoteMap rm = remote_map(parse_remote(j), 10, found);
  chk(found && rm.size() == 4, "árbol de Odoo");
  chk(rm.count("fotos/a.jpg") && rm.count("fotos/a (13).jpg") && rm.at("fotos/a (13).jpg").rel == "Fotos/A (13).JPG", "nombres repetidos");
  chk(rm.count("x_y.txt") && !rm.count("suelto.txt"), "nombres con barra; lo de la papelera fuera");
  remote_map(parse_remote(j), 77, found);
  chk(!found, "la carpeta de Odoo ya no está");
  auto paths = folder_paths(j);
  chk(paths.size() == 6 && paths[0].second == "Raiz" && paths.back().second == "suelto.txt", "carpetas ordenadas");
  bool sub = false;
  for (const auto& p : paths) sub = sub || p.second == "Raiz › Fotos";
  chk(sub, "la ruta de una carpeta");
  // el plan
  LocalMap lm;
  RemoteMap r2;
  KnownMap km;
  auto L = [&](const std::string& rel, bool dir, long long m, long long s) { lm[lower(rel)] = li(rel, dir, m, s); };
  auto R = [&](const std::string& rel, bool dir, int id, const std::string& wd, long long s) { r2[lower(rel)] = ri(rel, dir, id, wd, s); };
  auto K = [&](const std::string& rel, bool dir, int id, const std::string& wd, long long m, long long s) { km[lower(rel)] = kn(rel, dir, id, wd, m, s); };
  L("nuevo.txt", false, 1, 3);                                   // nuevo en el equipo
  R("de-odoo.pdf", false, 2, "w", 9);                           // nuevo en Odoo
  L("igual.txt", false, 5, 4); R("igual.txt", false, 3, "w", 4); K("igual.txt", false, 3, "w", 5, 4);
  L("local.txt", false, 9, 4); R("local.txt", false, 4, "w", 4); K("local.txt", false, 4, "w", 5, 4);      // cambió aquí
  L("remoto.txt", false, 5, 4); R("remoto.txt", false, 5, "w2", 8); K("remoto.txt", false, 5, "w", 5, 4);  // cambió allí
  L("ambos.txt", false, 9, 4); R("ambos.txt", false, 6, "w2", 8); K("ambos.txt", false, 6, "w", 5, 4);     // en los dos
  L("borrado-alli.txt", false, 5, 4); K("borrado-alli.txt", false, 7, "w", 5, 4);
  R("borrado-aqui.txt", false, 8, "w", 4); K("borrado-aqui.txt", false, 8, "w", 5, 4);
  K("en-ninguno.txt", false, 9, "w", 5, 4);
  L("Carpeta", true, 0, 0);
  L("Carpeta/dentro.txt", false, 5, 4);
  L("ya.txt", false, 5, 4); R("ya.txt", false, 10, "w", 4);    // ya estaba en los dos, sin estado
  L("vieja", true, 0, 0); L("vieja/a.txt", false, 1, 1);
  K("vieja", true, 11, "", 0, 0); K("vieja/a.txt", false, 12, "w", 1, 1);
  auto acts = plan(lm, r2, km, M_BOTH);
  chk(kind_of(acts, "nuevo.txt") == UP_NEW, "nuevo aquí: se sube");
  chk(kind_of(acts, "de-odoo.pdf") == DOWN, "nuevo allí: se baja");
  chk(kind_of(acts, "igual.txt") == 0, "igual: nada");
  chk(kind_of(acts, "local.txt") == UP_CHANGE, "cambiado aquí: se sube");
  chk(kind_of(acts, "remoto.txt") == DOWN, "cambiado allí: se baja");
  chk(kind_of(acts, "ambos.txt") == CONFLICT, "cambiado en los dos: se quedan los dos");
  chk(kind_of(acts, "borrado-alli.txt") == TRASH_LOCAL, "borrado en Odoo: a la papelera del equipo");
  chk(kind_of(acts, "borrado-aqui.txt") == TRASH_REMOTE, "borrado aquí: a la papelera de Documentos");
  chk(kind_of(acts, "en-ninguno.txt") == FORGET, "en ninguno: se olvida");
  chk(kind_of(acts, "carpeta") == MKDIR_REMOTE && kind_of(acts, "carpeta/dentro.txt") == UP_NEW, "carpeta nueva con lo de dentro");
  int ic = -1, id = -1;
  for (int i = 0; i < (int)acts.size(); i++) {
    if (acts[(size_t)i].key == "carpeta") ic = i;
    if (acts[(size_t)i].key == "carpeta/dentro.txt") id = i;
  }
  chk(ic >= 0 && ic < id, "la carpeta antes que lo de dentro");
  chk(kind_of(acts, "ya.txt") == RECORD, "ya en los dos: se apunta");
  chk(kind_of(acts, "vieja") == TRASH_LOCAL && kind_of(acts, "vieja/a.txt") == FORGET, "una carpeta borrada va entera");
  auto up = plan(lm, r2, km, M_UP);
  chk(kind_of(up, "de-odoo.pdf") == 0 && kind_of(up, "remoto.txt") == 0 && kind_of(up, "ambos.txt") == UP_CHANGE &&
          kind_of(up, "borrado-alli.txt") == UP_NEW && kind_of(up, "nuevo.txt") == UP_NEW,
      "solo subir");
  auto down = plan(lm, r2, km, M_DOWN);
  chk(kind_of(down, "nuevo.txt") == 0 && kind_of(down, "local.txt") == 0 && kind_of(down, "ambos.txt") == DOWN &&
          kind_of(down, "borrado-aqui.txt") == DOWN && kind_of(down, "de-odoo.pdf") == DOWN,
      "solo bajar");
  chk(trashed_count(acts, km) == 4, "lo que se borraría");
  chk(!too_many_deletes(4, 13) && !too_many_deletes(20, 21) && too_many_deletes(21, 40) && !too_many_deletes(21, 42), "el límite de borrados");
  // el estado y los ajustes
  KnownMap k2 = parse_known(serialize_known(10, km), 10);
  chk(k2.size() == km.size() && k2.at("igual.txt").rid == 3 && k2.at("igual.txt").wd == "w" && k2.at("vieja").dir, "el estado");
  chk(parse_known(serialize_known(10, km), 11).empty(), "otra carpeta de Odoo: sin estado");
  Settings s = demo_settings(1000000);
  Settings s2;
  parse_settings(serialize(s), s2);
  chk(s2.servers.size() == 2 && s2.servers[1].db == "oficina" && s2.pairs.size() == 4 && s2.pairs[2].error == tx::E_KEY &&
          s2.pairs[2].state == P_ERROR && s2.pairs[1].mode == M_UP && s2.pairs[0].local == s.pairs[0].local && s2.every == 5,
      "los ajustes");
  chk(serialize(s).find(tx::E_KEY) != std::string::npos && serialize(s).find("Bearer") == std::string::npos, "sin la clave en los ajustes");
  // curl
  Req q;
  q.base = "https://x.example.com";
  q.token = "k\"1";
  q.db = "prod";
  q.path = "/json/2/falcon.document/read";
  q.body_file = "/tmp/b.json";
  std::string cfg = curl_config(q);
  chk(cfg.find("header = \"Authorization: Bearer k\\\"1\"") != std::string::npos && cfg.find("X-Odoo-Database: prod") != std::string::npos &&
          cfg.find("data-binary = \"@/tmp/b.json\"") != std::string::npos,
      "la petición");
  Resp e404;
  e404.code = 404;
  e404.body = "{\"message\": \"the model 'falcon.document' does not exist\"}";
  chk(odoo_error(e404) == tx::E_NO_MODULE, "sin el módulo");
  e404.body = "<html>Not Found</html>";
  chk(odoo_error(e404) == tx::E_NO_API, "sin la API JSON-2");
  Resp e422;
  e422.code = 422;
  e422.body = "{\"name\": \"odoo.exceptions.UserError\", \"message\": \"Choose the documents first.\"}";
  chk(odoo_error(e422) == fmt(tx::E_HTTP, {"422"}) + ": Choose the documents first.", "el mensaje de Odoo");
  // el menú
  s.pairs[0].state = P_SYNCING;
  s.pairs[0].done = 2;
  s.pairs[0].total = 5;
  auto m = bar_menu(s, true, 1, 3, 1000000);
  chk(m.size() == 12 && m[3].sub.size() == 3 && m[3].sub[0].tag == tag(A_SYNC_ONE, 0), "el menú de la barra");
  chk(m[5].sub.size() == 5 && m[5].dot == P_ERROR, "con el error");
  chk(menu_label("Clientes › A/B & C_D") == "Clientes › A\\/B \\& C\\_D", "texto de un menú");
  // el enlace de una carpeta
  Server lk;
  const std::string KEY = "fds_12_" + std::string(40, 'a') + "-_Z9";
  chk(parse_link("  https://erp.example.com/falcon_document/sync?db=mi%20base#" + KEY + "\n", lk) && lk.url == "https://erp.example.com" &&
          lk.db == "mi base" && lk.key == KEY && lk.link,
      "el enlace");
  chk(parse_link("erp.example.com/falcon_document/sync#" + KEY, lk) && lk.url == "https://erp.example.com" && lk.db.empty(), "el enlace sin base de datos");
  chk(!parse_link("https://erp.example.com/falcon_document/sync?db=x", lk) && !parse_link("https://erp.example.com/odoo#" + KEY, lk) &&
          !parse_link("https://erp.example.com/falcon_document/sync#fds_1_corta", lk) &&
          !parse_link("https://erp.example.com/falcon_document/sync#" + KEY + "\"", lk),
      "lo que no es un enlace");
  chk(link_key(KEY) && !link_key("fds_1_corta") && !link_key("37ca375c5992450f76ddd32959a9f9b7436fa945") && !link_key(KEY + " x"),
      "la clave de un enlace (fds_…), no una clave API");
  Settings sl;
  sl.servers.push_back(lk);
  sl.servers[0].id = 7;
  Settings sl2;
  parse_settings(serialize(sl), sl2);
  chk(sl2.servers.size() == 1 && sl2.servers[0].link && serialize(sl).find(KEY) == std::string::npos, "el enlace en los ajustes (sin la clave)");
  Resp l401;
  l401.code = 401;
  l401.link = true;
  chk(odoo_error(l401) == tx::E_LINK, "un enlace revocado");
  l401.code = 404;
  chk(odoo_error(l401) == tx::E_NO_LINKS, "un Odoo sin enlaces");
  Req lq;
  lq.path = std::string(SYNC_PATH) + "read";
  chk(lq.path == "/falcon_document/sync/1/read", "la ruta del enlace");
  // el icono
  auto px = box_icon(32, 0), pe = box_icon(32, 2);
  auto at = [](const std::vector<unsigned char>& v, int x, int y) { return &v[(size_t)(y * 32 + x) * 4]; };
  chk(px.size() == 32 * 32 * 4 && at(px, 0, 0)[3] == 0 && at(px, 16, 3)[3] == 255 && at(px, 16, 3)[1] > at(px, 16, 3)[0] &&
          at(px, 8, 20)[1] > at(px, 8, 20)[2],
      "el icono: una caja verde");
  chk(at(pe, 25, 25)[0] > 200 && at(pe, 25, 25)[1] < 80 && at(px, 25, 25)[1] > at(px, 25, 25)[0], "el icono con un error");
  if (!f) std::printf("selftest ok\n");
  return f ? 1 : 0;
}

// Con un Odoo de verdad (DMS_DOCSYNC_LIVE=https://… DMS_DOCSYNC_KEY=… y una
// carpeta vacía en DMS_DOCSYNC_DIR): crea una carpeta en Documentos y prueba
// subir, bajar, cambiar, borrar en los dos lados y un conflicto.
int live_test(const std::string& url) {
  const char* key = fl_getenv("DMS_DOCSYNC_KEY");
  const char* dir = fl_getenv("DMS_DOCSYNC_DIR");
  if (!key || !dir) {
    std::printf("falta DMS_DOCSYNC_KEY o DMS_DOCSYNC_DIR\n");
    return 2;
  }
  Server s;
  s.id = 1;
  s.url = normalize_base(url);
  s.key = key;
  if (const char* db = fl_getenv("DMS_DOCSYNC_DB")) s.db = db;
  int f = 0;
  auto chk = [&](bool ok, const char* what) {
    std::printf("%s %s\n", ok ? "ok  " : "FAIL", what);
    if (!ok) f++;
  };
  std::atomic<bool> cancel{false};
  Post post = [](const Ev&) {};
  std::string local = join(dir, "Sync " + std::to_string(now_t()));
  fl_make_path(join(local, "Sub").c_str());
  write_file(join(local, "uno.txt"), "uno");
  write_file(join(join(local, "Sub"), "dos.txt"), "dos");
  Pair p;
  p.id = 1;
  p.local = local;
  Ev e = sync_pair(p, s, [&](const Ev& x) { if (x.kind == EV_REMOTE) { p.remote_id = x.id; p.remote_path = x.text; } }, cancel, false);
  chk(e.error.empty() && p.remote_id > 0 && e.up == 3, "primera vez: la carpeta, la subcarpeta y dos archivos");
  if (!e.error.empty()) std::printf("  %s\n", e.error.c_str());
  auto remote = [&]() {
    Resp r = rpc(s, "search_read", "{\"domain\":[[\"id\",\"child_of\"," + std::to_string(p.remote_id) +
                                       "]],\"fields\":[\"name\",\"is_folder\",\"parent_id\",\"write_date\",\"file_size\"]}");
    J j;
    parse_json(trim(r.body), j);
    bool fnd;
    return remote_map(parse_remote(j), p.remote_id, fnd);
  };
  RemoteMap rm = remote();
  chk(rm.count("uno.txt") && rm.count("sub/dos.txt") && rm.at("uno.txt").size == 3, "están en Odoo");
  // Un archivo nuevo en Odoo, uno cambiado aquí
  int id = 0;
  Syncer y(p, s, post, cancel);
  chk(y.create("\"name\":\"de-odoo.txt\",\"parent_id\":" + std::to_string(p.remote_id) + ",\"file\":\"" + b64_encode("desde odoo") + "\"", id).empty(),
      "uno nuevo en Odoo");
  write_file(join(local, "uno.txt"), "uno cambiado");
  e = sync_pair(p, s, post, cancel, false);
  std::string text;
  read_file(join(local, "de-odoo.txt"), text);
  chk(e.error.empty() && e.down == 1 && e.up == 1 && text == "desde odoo", "se baja el nuevo y se sube el cambiado");
  rm = remote();
  chk(rm.at("uno.txt").size == 12, "el cambio está en Odoo");
  e = sync_pair(p, s, post, cancel, false);
  chk(e.error.empty() && e.up == 0 && e.down == 0 && e.del == 0, "sin cambios: nada");
  // Borrar aquí y allí
  fl_unlink(join(join(local, "Sub"), "dos.txt").c_str());
  Resp t = rpc(s, "action_trash", "{\"ids\":[" + std::to_string(id) + "]}");
  chk(t.code == 200, "a la papelera en Odoo");
  e = sync_pair(p, s, post, cancel, false);
  rm = remote();
  chk(e.error.empty() && e.del == 2 && !rm.count("sub/dos.txt") && !exists(join(local, "de-odoo.txt")), "borrados en los dos lados");
  // Conflicto
  write_file(join(local, "uno.txt"), "cambio local");
  Resp w = rpc(s, "write", "{\"ids\":[" + std::to_string(rm.at("uno.txt").id) + "],\"vals\":{\"file\":\"" + b64_encode("cambio en odoo") + "\"}}");
  chk(w.code == 200, "cambiado en Odoo");
  e = sync_pair(p, s, post, cancel, false);
  read_file(join(local, "uno.txt"), text);
  LocalMap lm;
  scan(local, "", 0, lm);
  int copies = 0;
  for (const auto& x : lm) copies += x.second.rel.find("uno (") == 0 ? 1 : 0;
  rm = remote();
  int rcopies = 0;
  for (const auto& x : rm) rcopies += x.second.rel.find("uno (") == 0 ? 1 : 0;
  chk(e.error.empty() && e.conflicts == 1 && text == "cambio en odoo" && copies == 1 && rcopies == 1, "conflicto: se quedan los dos");
  // Sin clave buena
  Server bad = s;
  bad.key = "mala";
  e = sync_pair(p, bad, post, cancel, false);
  chk(e.error == tx::E_KEY, "una clave mala");
  // Con el enlace de la carpeta (en Odoo, «Sincronizar con un equipo»)
  const std::string W = "falcon.document.sync.wizard";
  Resp wz = rpc(s, "create", "{\"vals_list\":[{\"folder_id\":" + std::to_string(p.remote_id) + ",\"name\":\"live\"}]}", "", 60, W);
  J jw;
  int wid = wz.code == 200 && parse_json(trim(wz.body), jw) && jw.t == J::ARR && !jw.items.empty() ? (int)jw.items[0].num() : 0;
  Resp ac = rpc(s, "action_create", "{\"ids\":[" + std::to_string(wid) + "]}", "", 60, W);
  Resp rd = rpc(s, "read", "{\"ids\":[" + std::to_string(wid) + "],\"fields\":[\"link\"]}", "", 60, W);
  J jl;
  std::string link_text = rd.code == 200 && parse_json(trim(rd.body), jl) && jl.t == J::ARR && !jl.items.empty() ? jl.items[0]["link"].str() : "";
  Server ls;
  bool parsed = parse_link(link_text, ls);
  chk(wid > 0 && ac.code == 200 && parsed, "el enlace de la carpeta");
  ls.id = 2;
  ls.url = s.url;   // web.base.url puede no ser la dirección de aquí (un túnel)
  Ev info = fetch_link(ls);
  chk(info.error.empty() && info.id == p.remote_id && info.folders.size() >= 2, "el enlace llega a su carpeta");
  std::string local2 = join(dir, "Link " + std::to_string(now_t()));
  fl_make_path(local2.c_str());
  write_file(join(local2, "desde-el-enlace.txt"), "enlace");
  Pair q;
  q.id = 2;
  q.local = local2;
  q.remote_id = info.id;
  q.remote_path = info.text;
  e = sync_pair(q, ls, post, cancel, false);
  read_file(join(local2, "uno.txt"), text);
  rm = remote();
  chk(e.error.empty() && e.up == 1 && e.down >= 2 && text == "cambio en odoo" && rm.count("desde-el-enlace.txt"), "sincroniza con el enlace");
  int out = 0;
  Syncer yo(p, s, post, cancel);
  yo.create("\"name\":\"fuera.txt\",\"file\":\"" + b64_encode("fuera") + "\"", out);
  Resp ro = rpc(ls, "read", "{\"ids\":[" + std::to_string(out) + "],\"fields\":[\"name\"]}");
  Resp co = rpc(ls, "create", "{\"vals_list\":[{\"name\":\"x.txt\"}]}");
  chk(out > 0 && ro.code == 403 && co.code == 403, "nada fuera de la carpeta");
  rpc(s, "action_trash", "{\"ids\":[" + std::to_string(out) + "]}");
  Resp sl = rpc(s, "search_read", "{\"domain\":[[\"folder_id\",\"=\"," + std::to_string(p.remote_id) + "]],\"fields\":[\"name\"]}", "", 60,
                "falcon.document.sync");
  J js;
  std::string ids;
  if (sl.code == 200 && parse_json(trim(sl.body), js))
    for (const auto& x : js.items) ids += (ids.empty() ? "" : ",") + std::to_string((int)x["id"].num());
  Resp rv = rpc(s, "action_revoke", "{\"ids\":[" + ids + "]}", "", 60, "falcon.document.sync");
  e = sync_pair(q, ls, post, cancel, false);
  chk(rv.code == 200 && e.error == tx::E_LINK, "revocado: deja de funcionar");
  std::printf(f ? "live FAIL\n" : "live ok\n");
  return f ? 1 : 0;
}
}  // namespace ds

// ============================================================ la barra de menús / la bandeja
namespace bar {
inline std::function<void(int)>& handler() {
  static std::function<void(int)> h;
  return h;
}
#ifdef __APPLE__
template <class R = id, class... A>
R msg(id o, const char* s, A... a) {
  return ((R(*)(id, SEL, A...))objc_msgSend)(o, sel_registerName(s), a...);
}
inline id cls(const char* n) { return (id)objc_getClass(n); }
inline id str(const std::string& s) { return msg(cls("NSString"), "stringWithUTF8String:", s.c_str()); }

extern "C" void* objc_autoreleasePoolPush(void);
extern "C" void objc_autoreleasePoolPop(void*);
struct Pool {
  void* p = objc_autoreleasePoolPush();
  ~Pool() { objc_autoreleasePoolPop(p); }
};
void on_act(id, SEL, id sender) {
  long t = msg<long>(sender, "tag");
  if (handler()) handler()((int)t);
}
id target() {
  static id t = nullptr;
  if (!t) {
    Class c = objc_allocateClassPair((Class)objc_getClass("NSObject"), "DmsDocSyncTarget", 0);
    class_addMethod(c, sel_registerName("dmsAct:"), (IMP)on_act, "v@:@");
    objc_registerClassPair(c);
    t = msg(msg((id)c, "alloc"), "init");
  }
  return t;
}
id& item() {
  static id i = nullptr;
  return i;
}
bool available() { return item() != nullptr; }
bool create() {
  Pool pool;
  id sb = msg(cls("NSStatusBar"), "systemStatusBar");
  if (!sb) return false;
  id it = msg<id, double>(sb, "statusItemWithLength:", -1.0);
  if (!it) return false;
  msg(it, "retain");
  item() = it;
  return true;
}
// La caja verde como NSImage de pt puntos (el doble de píxeles, para Retina).
struct Size2 {
  double w, h;
};
id image(int badge, int pt) {
  static std::map<int, id> cache;
  int k = badge * 10000 + pt;
  if (cache.count(k)) return cache[k];
  const int n = pt * 2;
  id rep = msg<id, unsigned char**, long, long, long, long, BOOL, BOOL, id, long, long>(
      msg(cls("NSBitmapImageRep"), "alloc"),
      "initWithBitmapDataPlanes:pixelsWide:pixelsHigh:bitsPerSample:samplesPerPixel:hasAlpha:isPlanar:colorSpaceName:bytesPerRow:bitsPerPixel:",
      nullptr, (long)n, (long)n, 8L, 4L, YES, NO, str("NSDeviceRGBColorSpace"), (long)n * 4, 32L);
  if (!rep) return nullptr;
  auto px = ds::box_icon(n, badge);
  unsigned char* d = msg<unsigned char*>(rep, "bitmapData");
  for (size_t i = 0; i < px.size(); i += 4) {  // alfa premultiplicado
    unsigned a = px[i + 3];
    d[i] = (unsigned char)(px[i] * a / 255);
    d[i + 1] = (unsigned char)(px[i + 1] * a / 255);
    d[i + 2] = (unsigned char)(px[i + 2] * a / 255);
    d[i + 3] = (unsigned char)a;
  }
  id img = msg<id, Size2>(msg(cls("NSImage"), "alloc"), "initWithSize:", Size2{(double)pt, (double)pt});
  msg<void, id>(img, "addRepresentation:", rep);
  msg<void>(rep, "release");
  cache[k] = img;  // se queda para siempre (son tres)
  return img;
}
void set(int badge, const std::string& title, const std::string&) {
  if (!item()) return;
  Pool pool;
  id b = msg(item(), "button");
  if (!b) return;
  id img = image(badge, 18);
  if (img) {
    msg<void, id>(b, "setImage:", img);
    msg<void, long>(b, "setImagePosition:", 2);
  }
  msg<void, id>(b, "setTitle:", str(img ? title : "⇅" + title));
}
id build(const std::vector<ds::MenuEntry>& entries) {
  id m = msg(msg(cls("NSMenu"), "alloc"), "init");
  msg<void, BOOL>(m, "setAutoenablesItems:", NO);
  for (const auto& e : entries) {
    if (e.sep) {
      msg<void, id>(m, "addItem:", msg(cls("NSMenuItem"), "separatorItem"));
      continue;
    }
    std::string t = e.dot >= 0 ? std::string(ds::state_emoji(e.dot)) + "  " + e.title : e.title;
    SEL action = e.tag ? sel_registerName("dmsAct:") : (SEL) nullptr;
    id it = msg<id, id, SEL, id>(msg(cls("NSMenuItem"), "alloc"), "initWithTitle:action:keyEquivalent:", str(t), action, str(""));
    msg<void, id>(it, "setTarget:", target());
    msg<void, long>(it, "setTag:", (long)e.tag);
    msg<void, BOOL>(it, "setEnabled:", (e.enabled || !e.sub.empty()) ? YES : NO);
    if (!e.sub.empty()) {
      id sm = build(e.sub);
      msg<void, id>(it, "setSubmenu:", sm);
      msg<void>(sm, "release");
    }
    msg<void, id>(m, "addItem:", it);
    msg<void>(it, "release");
  }
  return m;
}
void menu(const std::vector<ds::MenuEntry>& entries) {
  if (!item()) return;
  Pool pool;
  id m = build(entries);
  msg<void, id>(item(), "setMenu:", m);
  msg<void>(m, "release");
}
void dock(bool visible) {
  Pool pool;
  id app = msg(cls("NSApplication"), "sharedApplication");
  msg<void, long>(app, "setActivationPolicy:", visible ? 0L : 1L);
  if (visible) {
    if (id img = image(0, 128)) msg<void, id>(app, "setApplicationIconImage:", img);
    msg<void, BOOL>(app, "activateIgnoringOtherApps:", YES);
  }
}
void notify(const std::string& title, const std::string& text) { ds::notify_mac(title, text); }
void remove() {
  if (!item()) return;
  Pool pool;
  msg<void, id>(msg(cls("NSStatusBar"), "systemStatusBar"), "removeStatusItem:", item());
  msg<void>(item(), "release");
  item() = nullptr;
}
#elif defined(_WIN32)
const UINT WM_TRAY = WM_APP + 17;
struct Tray {
  HWND hwnd = nullptr;
  NOTIFYICONDATAW nid{};
  std::vector<ds::MenuEntry> entries;
  UINT created_msg = 0;
  bool added = false;
};
Tray& tray() {
  static Tray t;
  return t;
}
void copy_w(wchar_t* dst, size_t n, const std::string& s) {
  std::wstring w = ds::wide(s);
  if (w.size() >= n) w = w.substr(0, n - 1);
  wcsncpy(dst, w.c_str(), n);
  dst[n - 1] = 0;
}
HMENU build(const std::vector<ds::MenuEntry>& entries) {
  HMENU m = CreatePopupMenu();
  for (const auto& e : entries) {
    if (e.sep) {
      AppendMenuW(m, MF_SEPARATOR, 0, nullptr);
      continue;
    }
    std::wstring t = ds::wide(e.title);
    std::wstring safe;
    for (wchar_t c : t) {
      if (c == L'&') safe += L'&';
      safe += c;
    }
    if (!e.sub.empty()) AppendMenuW(m, MF_POPUP | MF_STRING, (UINT_PTR)build(e.sub), safe.c_str());
    else AppendMenuW(m, MF_STRING | (e.enabled && e.tag ? 0 : MF_GRAYED), (UINT_PTR)e.tag, safe.c_str());
  }
  return m;
}
// La caja verde como HICON, del tamaño de los iconos pequeños del sistema.
HICON box(int badge) {
  static std::map<int, HICON> cache;
  if (cache.count(badge)) return cache[badge];
  int n = GetSystemMetrics(SM_CXSMICON);
  if (n < 16) n = 16;
  auto px = ds::box_icon(n, badge);
  BITMAPV5HEADER bi{};
  bi.bV5Size = sizeof(bi);
  bi.bV5Width = n;
  bi.bV5Height = -n;
  bi.bV5Planes = 1;
  bi.bV5BitCount = 32;
  bi.bV5Compression = BI_BITFIELDS;
  bi.bV5RedMask = 0x00FF0000;
  bi.bV5GreenMask = 0x0000FF00;
  bi.bV5BlueMask = 0x000000FF;
  bi.bV5AlphaMask = 0xFF000000;
  void* bits = nullptr;
  HDC dc = GetDC(nullptr);
  HBITMAP color = CreateDIBSection(dc, (BITMAPINFO*)&bi, DIB_RGB_COLORS, &bits, nullptr, 0);
  ReleaseDC(nullptr, dc);
  if (!color || !bits) return nullptr;
  unsigned char* d = (unsigned char*)bits;
  for (size_t i = 0; i < px.size(); i += 4) {
    d[i] = px[i + 2];
    d[i + 1] = px[i + 1];
    d[i + 2] = px[i];
    d[i + 3] = px[i + 3];
  }
  std::vector<unsigned char> zeros((size_t)((n + 15) / 16 * 2 * n), 0);
  HBITMAP mask = CreateBitmap(n, n, 1, 1, zeros.data());
  ICONINFO ii{};
  ii.fIcon = TRUE;
  ii.hbmMask = mask;
  ii.hbmColor = color;
  HICON h = CreateIconIndirect(&ii);
  DeleteObject(color);
  DeleteObject(mask);
  if (h) cache[badge] = h;
  return h;
}
void add_icon() {
  Tray& t = tray();
  t.added = Shell_NotifyIconW(NIM_ADD, &t.nid) != FALSE;
}
void popup() {
  Tray& t = tray();
  HMENU m = build(t.entries);
  POINT pt;
  GetCursorPos(&pt);
  SetForegroundWindow(t.hwnd);
  TrackPopupMenu(m, TPM_RIGHTBUTTON | TPM_BOTTOMALIGN, pt.x, pt.y, 0, t.hwnd, nullptr);
  PostMessageW(t.hwnd, WM_NULL, 0, 0);
  DestroyMenu(m);
}
LRESULT CALLBACK proc(HWND h, UINT m, WPARAM w, LPARAM l) {
  Tray& t = tray();
  if (m == WM_TRAY) {
    if (l == WM_LBUTTONUP || l == WM_RBUTTONUP || l == WM_CONTEXTMENU) popup();
    else if (l == WM_LBUTTONDBLCLK && handler()) handler()(ds::tag(ds::A_WINDOW, 0));
    return 0;
  }
  if (m == WM_COMMAND && HIWORD(w) == 0) {
    int tg = (int)LOWORD(w);
    if (tg && handler()) handler()(tg);
    return 0;
  }
  if (t.created_msg && m == t.created_msg) {
    add_icon();
    return 0;
  }
  return DefWindowProcW(h, m, w, l);
}
bool available() { return tray().hwnd != nullptr && tray().added; }
bool create() {
  Tray& t = tray();
  HINSTANCE inst = GetModuleHandleW(nullptr);
  WNDCLASSW wc{};
  wc.lpfnWndProc = proc;
  wc.hInstance = inst;
  wc.lpszClassName = L"DmsDocSyncTray";
  RegisterClassW(&wc);
  t.hwnd = CreateWindowExW(WS_EX_TOOLWINDOW, wc.lpszClassName, L"", WS_POPUP, 0, 0, 0, 0, nullptr, nullptr, inst, nullptr);
  if (!t.hwnd) return false;
  t.created_msg = RegisterWindowMessageW(L"TaskbarCreated");
  t.nid.cbSize = sizeof(t.nid);
  t.nid.hWnd = t.hwnd;
  t.nid.uID = 1;
  t.nid.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
  t.nid.uCallbackMessage = WM_TRAY;
  HICON icon = box(0);
  if (!icon) icon = LoadIconW(nullptr, MAKEINTRESOURCEW(32512));
  t.nid.hIcon = icon;
  copy_w(t.nid.szTip, 128, tx::APP);
  add_icon();
  return t.added;
}
void set(int badge, const std::string&, const std::string& tip) {
  Tray& t = tray();
  if (!t.added) return;
  copy_w(t.nid.szTip, 128, tip);
  t.nid.uFlags = NIF_TIP;
  if (HICON h = box(badge)) {
    t.nid.hIcon = h;
    t.nid.uFlags |= NIF_ICON;
  }
  Shell_NotifyIconW(NIM_MODIFY, &t.nid);
  t.nid.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
}
void menu(const std::vector<ds::MenuEntry>& entries) { tray().entries = entries; }
void dock(bool) {}
void notify(const std::string& title, const std::string& text) {
  Tray& t = tray();
  if (!t.added) return;
  t.nid.uFlags = NIF_INFO;
  copy_w(t.nid.szInfoTitle, 64, title);
  copy_w(t.nid.szInfo, 256, text);
  t.nid.dwInfoFlags = NIIF_INFO;
  Shell_NotifyIconW(NIM_MODIFY, &t.nid);
  t.nid.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
}
void remove() {
  Tray& t = tray();
  if (t.added) Shell_NotifyIconW(NIM_DELETE, &t.nid);
  t.added = false;
  if (t.hwnd) DestroyWindow(t.hwnd);
  t.hwnd = nullptr;
}
#else
bool available() { return false; }
bool create() { return false; }
void set(int, const std::string&, const std::string&) {}
void menu(const std::vector<ds::MenuEntry>&) {}
void dock(bool) {}
void notify(const std::string&, const std::string&) {}
void remove() {}
#endif
}  // namespace bar

// ============================================================ la ventana
class Form1 : public FormDesign {
public:
  ds::Settings st;
  ds::ListView* view = nullptr;
  bool running = false, in_bar = false, quitting = false, live = true;
  int run_total = 0, run_done = 0;
  int sum_up = 0, sum_down = 0, sum_del = 0, sum_bad = 0;
  std::string first_error;
  std::vector<std::string> log_mem;
  std::shared_ptr<std::atomic<bool>> cancel = std::make_shared<std::atomic<bool>>(false);
  std::string message, bar_key;
  long long message_until = 0;

  static Form1*& self() {
    static Form1* f = nullptr;
    return f;
  }

  Form1() {
    if (fl_getenv("DMS_DOCSYNC_SELFTEST")) std::exit(ds::selftest());
    if (const char* u = fl_getenv("DMS_DOCSYNC_LIVE")) std::exit(ds::live_test(u));
    if (fl_getenv("DMS_DOCSYNC_UITEST")) { set_fonts(); std::exit(ui_test()); }
    if (const char* d = fl_getenv("DMS_DOCSYNC_SHOT")) { set_fonts(); std::exit(shots(d)); }
    if (!ds::single_instance()) {
      fl_message("%s", tx::ALREADY_OPEN);
      std::exit(0);
    }
  }
  static void set_fonts() {
#ifdef _WIN32
    Fl::set_font(FL_HELVETICA, " Segoe UI");
    Fl::set_font(FL_HELVETICA_BOLD, "BSegoe UI");
#elif defined(__APPLE__)
    Fl::set_font(FL_HELVETICA, "HelveticaNeue");
    Fl::set_font(FL_HELVETICA_BOLD, "HelveticaNeue-Bold");
#endif
  }

  void setup() {
    self() = this;
    BoardHint->hide();
    Board->box(FL_FLAT_BOX);
    Top->box(FL_FLAT_BOX);
    Top->resizable(nullptr);
    resizable(Board);
    view = new ds::ListView(Board->x(), Board->y(), Board->w(), Board->h());
    Board->add(view);
    Board->resizable(view);
    view->st = &st;
    view->on_act = [](int act, int idx) { if (self()) self()->row_act(act, idx); };
    // Cerrar la esconde en la barra; un cierre desde el código cierra de verdad.
    callback([](Fl_Widget*, void*) {
      if (Fl::event() == FL_SHORTCUT && Fl::event_key() == FL_Escape) return;
      if (!self()) return;
      if (Fl::event() == FL_CLOSE) self()->close_clicked();
      else self()->close_for_good();
    });
  }

  void form_create() override {
    set_fonts();
    Fl::lock();
    setup();
    load();
    {
      // la caja verde en la ventana (Windows y Linux; en macOS, el Dock)
      static std::vector<unsigned char> px = ds::box_icon(64, 0);
      Fl_RGB_Image img(px.data(), 64, 64, 4);
      icon(&img);
    }
    if (bar::create()) bar::handler() = [](int t) { if (self()) self()->bar_act(t); };
    else BtnBar->copy_label(tx::MINIMIZE);
    refresh();
    if (ds::started_iconic() && bar::available())
      Fl::add_timeout(0.4, [](void*) { if (self()) self()->to_bar(); });
  }
  void form_close() override { save(); }

  // ---- guardar
  std::string settings_file() const { return ds::join(ds::config_dir(), "settings.tsv"); }
  void load() {
    std::string text;
    if (ds::read_file(settings_file(), text)) ds::parse_settings(text, st);
    Every->index(ds::every_index(st.every));
    Login->checked(st.login);
    // Al abrir, una pasada enseguida.
    long long now = ds::now_t();
    if (st.every > 0) st.next_run = now + 8;
  }
  void save() {
    if (!live) return;
    fl_make_path(ds::config_dir().c_str());
    ds::write_file(settings_file(), ds::serialize(st));
  }
  int pair_index(int id) const {
    for (int i = 0; i < (int)st.pairs.size(); i++)
      if (st.pairs[(size_t)i].id == id) return i;
    return -1;
  }

  // ---- sincronizar
  // Todas las carpetas activas (o solo [only], a mano: sin el límite de borrados).
  void start_sync(int only = -1) {
    if (running) { say(tx::ALREADY_RUNNING); return; }
    long long now = ds::now_t();
    if (only < 0) {
      st.last_run = now;
      st.next_run = st.every > 0 ? now + st.every * 60 : 0;
    }
    std::vector<std::pair<ds::Pair, ds::Server>> items;
    for (int i = 0; i < (int)st.pairs.size(); i++) {
      ds::Pair& p = st.pairs[(size_t)i];
      if (only >= 0 ? i != only : !p.on) continue;
      const ds::Server* sv = ds::find_server(st.servers, p.server);
      if (!sv) {
        p.state = ds::P_ERROR;
        p.error = tx::E_NO_SERVER;
        continue;
      }
      p.state = ds::P_QUEUED;
      items.push_back({p, *sv});
    }
    if (items.empty()) {
      save();
      say(st.pairs.empty() ? tx::NEED_PAIR : tx::NONE_ACTIVE);
      return;
    }
    running = true;
    run_total = (int)items.size();
    run_done = 0;
    sum_up = sum_down = sum_del = sum_bad = 0;
    first_error.clear();
    cancel->store(false);
    save();
    refresh();
    if (!live) return;
    auto flag = cancel;
    bool force = only >= 0;
    std::thread([items, flag, force]() mutable {
      auto post = [](const ds::Ev& e) { Fl::awake(on_event, new ds::Ev(e)); };
      for (auto& it : items) {
        if (*flag) break;
        it.second.key = ds::secret_get(ds::server_service(it.second.id));
        ds::Ev s;
        s.kind = ds::EV_START;
        s.pair = it.first.id;
        post(s);
        ds::Ev r = it.second.key.empty() ? ds::Ev() : ds::sync_pair(it.first, it.second, post, *flag, force);
        if (it.second.key.empty()) {
          r.kind = ds::EV_PAIR_DONE;
          r.pair = it.first.id;
          r.error = tx::E_NO_KEY;
        }
        post(r);
      }
      ds::Ev d;
      d.kind = ds::EV_ALL_DONE;
      post(d);
    }).detach();
  }
  static void on_event(void* p) {
    std::unique_ptr<ds::Ev> e(static_cast<ds::Ev*>(p));
    if (self()) self()->apply(*e);
  }
  void apply(const ds::Ev& e) {
    int i = pair_index(e.pair);
    switch (e.kind) {
      case ds::EV_START:
        if (i >= 0) {
          ds::Pair& p = st.pairs[(size_t)i];
          p.state = ds::P_SYNCING;
          p.done = p.total = 0;
          p.cur.clear();
        }
        break;
      case ds::EV_PROGRESS:
        if (i >= 0) {
          st.pairs[(size_t)i].done = e.done;
          st.pairs[(size_t)i].total = e.total;
          st.pairs[(size_t)i].cur = e.text;
        }
        refresh();
        return;
      case ds::EV_REMOTE:
        if (i >= 0) {
          st.pairs[(size_t)i].remote_id = e.id;
          st.pairs[(size_t)i].remote_path = e.text;
        }
        break;
      case ds::EV_PAIR_DONE: {
        run_done++;
        if (i < 0) break;
        ds::Pair& p = st.pairs[(size_t)i];
        std::string name = ds::base_name(p.local);
        p.error = e.error;
        if (!e.error.empty()) {
          p.state = ds::P_ERROR;
          sum_bad++;
          if (first_error.empty()) first_error = name + ": " + e.error;
          log_line(ds::fmt(tx::LOG_ERR, {name, e.error}));
        } else {
          p.state = ds::P_OK;
          p.last_t = ds::now_t();
          p.up = e.up;
          p.down = e.down;
          p.del = e.del;
          p.conflicts = e.conflicts;
          p.skipped = e.skipped;
          sum_up += e.up;
          sum_down += e.down;
          sum_del += e.del;
          if (e.up || e.down || e.del || e.conflicts)
            log_line(ds::fmt(tx::LOG_OK, {name, std::to_string(e.up), std::to_string(e.down), std::to_string(e.del), std::to_string(e.conflicts)}));
        }
        break;
      }
      case ds::EV_ALL_DONE:
        running = false;
        // Solo avisa si algo cambió o falló (cada pocos minutos no molesta).
        if (sum_bad || sum_up || sum_down || sum_del) {
          std::string text = sum_bad ? ds::fmt(tx::NOTIFY_ERROR, {first_error.size() > 160 ? first_error.substr(0, 160) + "…" : first_error})
                                     : ds::fmt(tx::NOTIFY_DONE, {std::to_string(sum_up), std::to_string(sum_down), std::to_string(sum_del)});
          bar::notify(tx::APP, text);
          say(text);
        }
        break;
      case ds::EV_TEST: {
        std::string m;
        bool ok = e.error.empty();
        if (!ok) m = e.error;
        else m = ds::fmt(tx::SV_TEST_OK, {std::to_string(e.folders.size())});
        if (sw.note) {
          sw.note->copy_label(m.c_str());
          sw.note->labelcolor(ok ? ds::rgb(0x15803d) : ds::rgb(0xb91c1c));
          sw.note->redraw();
        }
        return;
      }
      case ds::EV_LINK:
        if (pw.win) pw_linked(e);
        return;
      case ds::EV_FOLDERS:
        if (pw.win && e.server == pw_server()) {
          pw.folders = e.folders;
          pw.loading = false;
          if (!e.error.empty()) pw_note(e.error, true);
          else pw_note(ds::fmt(tx::PW_LOADED, {std::to_string(e.folders.size())}), false);
          pw_fill_remote(pw.keep_id);
        }
        return;
    }
    save();
    refresh();
  }

  // ---- lo que se ve
  void say(const std::string& m) {
    message = m;
    message_until = ds::now_t() + 6;
    refresh();
  }
  std::string status_text() const {
    long long now = ds::now_t();
    if (!message.empty() && now < message_until) return message;
    if (running) return ds::fmt(tx::RUNNING, {std::to_string(ds::imin(run_done + 1, run_total)), std::to_string(run_total)});
    if (st.servers.empty()) return tx::NO_SERVERS;
    int on = 0;
    for (const auto& p : st.pairs) on += p.on ? 1 : 0;
    std::string s = ds::fmt(tx::HEAD, {std::to_string(st.pairs.size()), std::to_string(on)});
    s += "  ·  " + ds::fmt(tx::NEXT, {st.every > 0 ? ds::when(st.next_run, now) : std::string(tx::BAR_MANUAL)});
    s += "  ·  " + ds::fmt(tx::LAST, {ds::when(st.last_run, now)});
    return s;
  }
  void refresh() {
    Status->text(" " + status_text());
    BtnSync->enabled(!running);
    if (view) view->redraw();
    if (bar::available()) {
      long long now = ds::now_t();
      bool err = false;
      for (const auto& p : st.pairs) err = err || (p.on && p.state == ds::P_ERROR);
      std::string title = running ? " " + std::to_string(ds::imin(run_done + 1, run_total)) + "/" + std::to_string(run_total) : "";
      bar::set(running ? 1 : err ? 2 : 0, title,
               std::string(tx::APP) + "\n" + status_text());
      auto m = ds::bar_menu(st, running, ds::imin(run_done + 1, run_total), run_total, now);
      std::string key = ds::menu_key(m);
      if (key != bar_key) {
        bar_key = key;
        bar::menu(m);
      }
    }
  }

  // ---- la barra
  void to_bar() {
    if (!bar::available()) { iconize(); return; }
    if (in_bar) return;
    save();
    in_bar = true;
    hide();
    bar::dock(false);
    refresh();
    while (in_bar && !quitting) Fl::wait(1e20);
    if (quitting) quit_now();
  }
  void from_bar() {
    bar::dock(true);
    in_bar = false;
    show();
    refresh();
  }
  void close_clicked() {
    if (bar::available()) to_bar();
    else quit();
  }
  void close_for_good() {
    save();
    bar::remove();
    in_bar = false;
    hide();
  }
  void quit() {
    quitting = true;
    if (!in_bar) quit_now();
  }
  void quit_now() {
    cancel->store(true);
    save();
    bar::remove();
    hide();
    std::exit(0);
  }
  void bar_act(int t) {
    int act = t / 1000, idx = t % 1000;
    switch (act) {
      case ds::A_SYNC_ONE: row_act(1, idx); break;
      case ds::A_FOLDER_ONE: row_act(2, idx); break;
      case ds::A_ODOO_ONE: open_odoo(idx); break;
      case ds::A_SYNC: start_sync(); break;
      case ds::A_WINDOW: if (in_bar) from_bar(); else show(); break;
      case ds::A_TO_BAR: to_bar(); break;
      case ds::A_QUIT: quit(); break;
    }
  }
  void open_odoo(int idx) {
    if (idx < 0 || idx >= (int)st.pairs.size()) return;
    const ds::Server* sv = ds::find_server(st.servers, st.pairs[(size_t)idx].server);
    if (sv && live) ds::open_path(ds::odoo_link(*sv));
  }
  void row_act(int act, int idx) {
    if (act == 10) { servers_dialog(); return; }
    if (act == 11) { pair_dialog(-1); return; }
    if (idx < 0 || idx >= (int)st.pairs.size()) return;
    ds::Pair& p = st.pairs[(size_t)idx];
    if (act == 0) {
      p.on = !p.on;
      if (!p.on && p.state != ds::P_SYNCING) p.state = p.error.empty() ? ds::P_IDLE : ds::P_ERROR;
    } else if (act == 1) {
      start_sync(idx);
    } else if (act == 2 && live) {
      ds::open_path(p.local);
    } else if (act == 3) {
      pair_dialog(idx);
    }
    save();
    refresh();
  }

  // ---- el historial
  std::string log_file() const { return ds::join(ds::config_dir(), "history.log"); }
  void log_line(const std::string& line) {
    if (!live) {
      log_mem.push_back(line);
      return;
    }
    struct tm v = ds::local(ds::now_t());
    char b[32];
    std::strftime(b, sizeof b, "%Y-%m-%d %H:%M:%S", &v);
    std::string path = log_file();
    fl_make_path(ds::config_dir().c_str());
    if (ds::file_size(path) > 512 * 1024) {
      std::string old;
      ds::read_file(path, old);
      old = old.substr(old.size() / 2);
      size_t nl = old.find('\n');
      ds::write_file(path, nl == std::string::npos ? "" : old.substr(nl + 1));
    }
    if (FILE* f = fl_fopen(path.c_str(), "ab")) {
      std::fprintf(f, "%s  %s\n", b, line.c_str());
      std::fclose(f);
    }
  }
  void show_log() {
    if (!live) return;
    if (ds::file_size(log_file()) < 0) log_line(tx::LOG_EMPTY);
    ds::open_path(log_file());
  }

  // ---- los servidores de Odoo
  struct ServersWin {
    Fl_Double_Window* win = nullptr;
    Fl_Hold_Browser* list = nullptr;
    Fl_Input *name = nullptr, *url = nullptr, *db = nullptr;
    Fl_Secret_Input* key = nullptr;
    Fl_Button* del = nullptr;
    Fl_Box* note = nullptr;
    int sel = -1;
  } sw;
  void sv_build() {
    if (sw.win) return;
    auto* w = new Fl_Double_Window(780, 440, tx::SV_TITLE);
    w->color(ds::rgb(0xf4f6f9));
    w->begin();
    auto* help = new Fl_Box(16, 10, 748, 52, tx::SV_HELP);
    help->align(FL_ALIGN_INSIDE | FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP);
    help->labelsize(12);
    help->labelcolor(ds::rgb(0x4b5563));
    sw.list = new Fl_Hold_Browser(16, 70, 250, 300);
    sw.list->callback([](Fl_Widget*, void*) { if (self()) self()->sv_load(self()->sw.list->value() - 1); });
    const int x = 420, wd = 344;
    sw.name = new Fl_Input(x, 70, wd, 28, tx::SV_NAME);
    sw.url = new Fl_Input(x, 104, wd, 28, tx::SV_URL);
    sw.url->tooltip(tx::SV_URL_HINT);
    sw.db = new Fl_Input(x, 138, wd, 28, tx::SV_DB);
    sw.db->tooltip(tx::SV_DB_HINT);
    sw.key = new Fl_Secret_Input(x, 172, wd, 28, tx::SV_KEY);
    sw.key->tooltip(tx::SV_KEY_HINT);
    sw.note = new Fl_Box(282, 212, 482, 158);
    sw.note->align(FL_ALIGN_INSIDE | FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP);
    sw.note->labelsize(13);
    auto* b_new = new Fl_Button(16, 390, 120, 32, tx::SV_NEW);
    b_new->callback([](Fl_Widget*, void*) { if (self()) self()->sv_load(-1); });
    sw.del = new Fl_Button(146, 390, 120, 32, tx::SV_DEL);
    sw.del->callback([](Fl_Widget*, void*) { if (self()) self()->sv_delete(); });
    auto* b_test = new Fl_Button(420, 390, 170, 32, tx::SV_TEST);
    b_test->callback([](Fl_Widget*, void*) { if (self()) self()->sv_test(); });
    auto* b_save = new Fl_Button(600, 390, 90, 32, tx::SV_SAVE);
    b_save->color(ds::rgb(0x714b67));
    b_save->labelcolor(FL_WHITE);
    b_save->labelfont(FL_HELVETICA_BOLD);
    b_save->callback([](Fl_Widget*, void*) { if (self()) self()->sv_save(); });
    auto* b_close = new Fl_Button(700, 390, 64, 32, tx::SV_CLOSE);
    b_close->callback([](Fl_Widget*, void*) { if (self()) self()->sw.win->hide(); });
    w->end();
    w->set_modal();
    sw.win = w;
  }
  // Un servidor en las listas; los de un enlace lo dicen.
  static std::string server_label(const ds::Server& v, bool url) {
    std::string t = v.name + (url ? "  —  " + v.url : "");
    return v.link ? t + "  (" + tx::SV_LINK_TAG + ")" : t;
  }
  void sv_fill() {
    sw.list->clear();
    for (const auto& v : st.servers) sw.list->add(ds::menu_label(server_label(v, false)).c_str());
    if (sw.sel >= 0 && sw.sel < (int)st.servers.size()) sw.list->value(sw.sel + 1);
  }
  void sv_note(const std::string& m, int color) {
    sw.note->labelcolor(ds::rgb((unsigned)color));
    sw.note->copy_label(m.c_str());
    sw.note->redraw();
  }
  void sv_load(int i) {
    sw.sel = (i >= 0 && i < (int)st.servers.size()) ? i : -1;
    ds::Server v;
    if (sw.sel >= 0) v = st.servers[(size_t)sw.sel];
    sw.name->value(v.name.c_str());
    sw.url->value(v.url.c_str());
    sw.db->value(v.db.c_str());
    sw.key->value("");
    if (sw.sel >= 0) sw.del->activate();
    else sw.del->deactivate();
    if (sw.sel < 0) sw.list->deselect();
    sv_note(sw.sel >= 0 ? tx::SV_KEY_KEEP : st.servers.empty() ? tx::SV_EMPTY : "", 0x4b5563);
  }
  // Los datos de la ventana; "" si valen, o lo que falta.
  std::string sv_read(ds::Server& v) {
    ds::Server lk;
    // un enlace pegado en la dirección o en la clave
    if (ds::parse_link(sw.url->value(), lk) || ds::parse_link(sw.key->value(), lk)) {
      v = lk;
      v.name = ds::clean(sw.name->value());
      if (v.name.empty()) v.name = v.url.substr(v.url.find("://") + 3);
      sw.url->value(v.url.c_str());
      sw.db->value(v.db.c_str());
      sw.key->value(v.key.c_str());
      return "";
    }
    v.link = sw.sel >= 0 && st.servers[(size_t)sw.sel].link;
    v.url = ds::normalize_base(sw.url->value());
    if (v.url.empty()) return tx::SV_ERR_URL;
    v.name = ds::clean(sw.name->value());
    if (v.name.empty()) {
      v.name = v.url.substr(v.url.find("://") + 3);
      v.name = v.name.substr(0, v.name.find_first_of(".:"));
    }
    v.db = ds::clean(sw.db->value());
    v.key = ds::trim(sw.key->value());
    if (!v.key.empty()) v.link = ds::link_key(v.key);   // solo la clave de un enlace (fds_…) en la clave
    if (v.key.empty() && sw.sel >= 0) v.key = live ? ds::secret_get(ds::server_service(st.servers[(size_t)sw.sel].id)) : "guardada";
    if (v.key.empty()) return tx::SV_ERR_KEY;
    return "";
  }
  void sv_save() {
    ds::Server v;
    std::string err = sv_read(v);
    if (!err.empty()) { sv_note(err, 0xb91c1c); return; }
    bool typed = sw.key->value()[0] != 0;
    if (sw.sel >= 0) {
      v.id = st.servers[(size_t)sw.sel].id;
      st.servers[(size_t)sw.sel] = v;
    } else {
      int id = 1;
      for (const auto& x : st.servers) id = ds::imax(id, x.id + 1);
      v.id = id;
      st.servers.push_back(v);
      sw.sel = (int)st.servers.size() - 1;
    }
    if (live && typed) ds::secret_set(ds::server_service(v.id), v.key);
    st.servers[(size_t)sw.sel].key.clear();
    save();
    sv_fill();
    sw.key->value("");
    sv_note(ds::fmt(tx::SV_SAVED, {v.name}), 0x15803d);
    refresh();
  }
  void sv_delete() {
    if (sw.sel < 0) return;
    ds::Server v = st.servers[(size_t)sw.sel];
    int used = 0;
    for (const auto& p : st.pairs) used += p.server == v.id ? 1 : 0;
    if (live && fl_choice("%s", tx::BTN_NO, tx::BTN_YES, nullptr, ds::fmt(tx::SV_ASK_DEL, {v.name, std::to_string(used)}).c_str()) != 1) return;
    std::vector<ds::Pair> keep;
    for (const auto& p : st.pairs) {
      if (p.server != v.id) keep.push_back(p);
      else if (live) fl_unlink(ds::state_file(p.id).c_str());
    }
    st.pairs = keep;
    st.servers.erase(st.servers.begin() + sw.sel);
    if (live) ds::secret_del(ds::server_service(v.id));
    save();
    sv_fill();
    sv_load(-1);
    refresh();
  }
  void sv_test() {
    ds::Server v;
    std::string err = sv_read(v);
    if (!err.empty()) { sv_note(err, 0xb91c1c); return; }
    sv_note(ds::fmt(tx::SV_TESTING, {v.url}), 0x4b5563);
    if (!live) return;
    std::thread([v] { Fl::awake(on_event, new ds::Ev(ds::fetch_folders(v, ds::EV_TEST))); }).detach();
  }
  void servers_dialog() {
    sv_build();
    sv_fill();
    sv_load(sw.sel >= 0 ? sw.sel : st.servers.empty() ? -1 : 0);
    sw.win->show();
  }

  // ---- una carpeta sincronizada: la del equipo, el servidor, la de Odoo y el sentido
  struct PairWin {
    Fl_Double_Window* win = nullptr;
    Fl_Input* local = nullptr;
    Fl_Choice *server = nullptr, *remote = nullptr, *mode = nullptr;
    Fl_Button* del = nullptr;
    Fl_Box* note = nullptr;
    int sel = -1, keep_id = 0;
    std::string keep_path;
    bool loading = false;
    std::vector<std::pair<int, std::string>> folders;
    ds::Server pending;   // el enlace pegado, mientras se comprueba
  } pw;
  void pw_build() {
    if (pw.win) return;
    auto* w = new Fl_Double_Window(760, 380, tx::PW_TITLE);
    w->color(ds::rgb(0xf4f6f9));
    w->begin();
    auto* help = new Fl_Box(16, 10, 728, 52, tx::PW_HELP);
    help->align(FL_ALIGN_INSIDE | FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP);
    help->labelsize(12);
    help->labelcolor(ds::rgb(0x4b5563));
    const int x = 190;
    pw.local = new Fl_Input(x, 72, 440, 30, tx::PW_LOCAL);
    auto* pick = new Fl_Button(640, 72, 104, 30, tx::PW_PICK);
    pick->callback([](Fl_Widget*, void*) { if (self()) self()->pw_pick(); });
    pw.server = new Fl_Choice(x, 112, 390, 30, tx::PW_SERVER);
    pw.server->callback([](Fl_Widget*, void*) { if (self()) self()->pw_load_folders(); });
    auto* paste = new Fl_Button(590, 112, 154, 30, tx::PW_PASTE);
    paste->tooltip(tx::PW_PASTE_HINT);
    paste->callback([](Fl_Widget*, void*) { if (self()) self()->pw_paste(); });
    pw.remote = new Fl_Choice(x, 152, 440, 30, tx::PW_REMOTE);
    auto* reload = new Fl_Button(640, 152, 104, 30, tx::PW_RELOAD);
    reload->callback([](Fl_Widget*, void*) { if (self()) self()->pw_load_folders(); });
    pw.mode = new Fl_Choice(x, 192, 554, 30, tx::PW_MODE);
    pw.mode->add(ds::menu_label(tx::MODE_BOTH).c_str());
    pw.mode->add(ds::menu_label(tx::MODE_UP).c_str());
    pw.mode->add(ds::menu_label(tx::MODE_DOWN).c_str());
    pw.note = new Fl_Box(x, 232, 554, 80);
    pw.note->align(FL_ALIGN_INSIDE | FL_ALIGN_LEFT | FL_ALIGN_TOP | FL_ALIGN_WRAP);
    pw.note->labelsize(13);
    pw.del = new Fl_Button(16, 330, 150, 32, tx::PW_DEL);
    pw.del->callback([](Fl_Widget*, void*) { if (self()) self()->pw_delete(); });
    auto* b_save = new Fl_Button(540, 330, 110, 32, tx::SV_SAVE);
    b_save->color(ds::rgb(0x714b67));
    b_save->labelcolor(FL_WHITE);
    b_save->labelfont(FL_HELVETICA_BOLD);
    b_save->callback([](Fl_Widget*, void*) { if (self()) self()->pw_save(); });
    auto* b_close = new Fl_Button(660, 330, 84, 32, tx::SV_CLOSE);
    b_close->callback([](Fl_Widget*, void*) { if (self()) self()->pw.win->hide(); });
    w->end();
    w->set_modal();
    pw.win = w;
  }
  void pw_note(const std::string& m, bool bad) {
    pw.note->labelcolor(bad ? ds::rgb(0xb91c1c) : ds::rgb(0x4b5563));
    pw.note->copy_label(m.c_str());
    pw.note->redraw();
  }
  int pw_server() const {
    int k = pw.server ? pw.server->value() : -1;
    return k >= 0 && k < (int)st.servers.size() ? st.servers[(size_t)k].id : 0;
  }
  // Con una clave API, la primera es una carpeta nueva en Odoo con el nombre de
  // la local; con un enlace, solo su carpeta y las de dentro.
  int pw_offset() const {
    const ds::Server* sv = ds::find_server(st.servers, pw_server());
    return sv && sv->link ? 0 : 1;
  }
  void pw_fill_remote(int keep) {
    const int off = pw_offset();
    pw.remote->clear();
    if (off) pw.remote->add(ds::menu_label(tx::REMOTE_NEW).c_str());
    int pick = 0;
    bool listed = false;
    for (size_t i = 0; i < pw.folders.size(); i++) {
      pw.remote->add(ds::menu_label(pw.folders[i].second).c_str());
      if (pw.folders[i].first == keep) { pick = (int)i + off; listed = true; }
    }
    if (keep && !listed) {   // la de antes, aunque no haya llegado la lista
      pw.folders.insert(pw.folders.begin(), {keep, pw.keep_path});
      pw.remote->clear();
      if (off) pw.remote->add(ds::menu_label(tx::REMOTE_NEW).c_str());
      for (const auto& f : pw.folders) pw.remote->add(ds::menu_label(f.second).c_str());
      pick = off;
    }
    pw.remote->value(pick);
    pw.remote->redraw();
  }
  void pw_load_folders() {
    int sid = pw_server();
    const ds::Server* sv = ds::find_server(st.servers, sid);
    if (!sv) return;
    pw.folders.clear();
    pw_fill_remote(pw.keep_id);
    pw.loading = true;
    pw_note(ds::fmt(tx::PW_LOADING, {sv->name}), false);
    if (!live) return;
    ds::Server v = *sv;
    std::thread([v]() mutable {
      v.key = ds::secret_get(ds::server_service(v.id));
      Fl::awake(on_event, new ds::Ev(ds::fetch_folders(v, ds::EV_FOLDERS)));
    }).detach();
  }
  void pw_pick() {
    Fl_Native_File_Chooser ch;
    ch.type(Fl_Native_File_Chooser::BROWSE_DIRECTORY);
    ch.title(tx::PW_LOCAL);
    std::string start = ds::trim(pw.local->value());
    ch.directory((start.empty() ? ds::home_dir() : start).c_str());
    if (ch.show() == 0 && ch.filename()) pw.local->value(ch.filename());
  }
  void pw_fill_servers(int pick_id) {
    pw.server->clear();
    int k = 0;
    for (size_t i = 0; i < st.servers.size(); i++) {
      pw.server->add(ds::menu_label(server_label(st.servers[i], true)).c_str());
      if (st.servers[i].id == pick_id) k = (int)i;
    }
    pw.server->value(st.servers.empty() ? -1 : k);
    pw.server->redraw();
  }
  void pair_dialog(int idx) {
    prune_links();
    pw_build();
    pw.sel = idx >= 0 && idx < (int)st.pairs.size() ? idx : -1;
    pw.pending = ds::Server();
    ds::Pair p;
    if (pw.sel >= 0) p = st.pairs[(size_t)pw.sel];
    else if (!st.servers.empty()) p.server = st.servers[0].id;
    pw.local->value(p.local.c_str());
    pw_fill_servers(p.server);
    pw.mode->value(p.mode);
    pw.keep_id = p.remote_id;
    pw.keep_path = p.remote_path;
    if (pw.sel >= 0) pw.del->activate();
    else pw.del->deactivate();
    pw.folders.clear();
    pw.remote->clear();
    if (st.servers.empty()) pw_note(tx::PW_NO_SERVER, false);
    else pw_load_folders();
    pw.win->show();
  }
  // El enlace de una carpeta (en Odoo: «Sincronizar con un equipo»): se comprueba
  // en otro hilo y llega como EV_LINK.
  void pw_paste(const char* given = nullptr) {
    const char* t = given ? given : fl_input("%s", "", tx::PW_PASTE_ASK);
    if (!t) return;
    ds::Server v;
    if (!ds::parse_link(t, v)) { pw_note(tx::PW_LINK_BAD, true); return; }
    pw.pending = v;
    pw_note(tx::PW_LINKING, false);
    if (!live) return;
    std::thread([v] { Fl::awake(on_event, new ds::Ev(ds::fetch_link(v))); }).detach();
  }
  void pw_linked(const ds::Ev& e) {
    if (pw.pending.key.empty()) return;
    if (!e.error.empty()) { pw_note(e.error, true); return; }
    ds::Server v = pw.pending;
    pw.pending = ds::Server();
    int id = 1;
    for (const auto& x : st.servers) id = ds::imax(id, x.id + 1);
    v.id = id;
    v.name = e.text.empty() ? tx::SV_LINK_TAG : e.text;
    if (live) ds::secret_set(ds::server_service(v.id), v.key);
    v.key.clear();
    st.servers.push_back(v);
    save();
    pw_fill_servers(v.id);
    pw.folders = e.folders;
    pw.keep_id = e.id;
    pw.keep_path = e.text;
    pw_fill_remote(e.id);
    pw_note(ds::fmt(tx::PW_LINKED, {e.text, e.user}), false);
  }
  // Los enlaces que ya no usa ninguna carpeta (pegados y no guardados, o de una
  // carpeta que se dejó de sincronizar) se olvidan, con su clave.
  void prune_links() {
    std::vector<ds::Server> keep;
    for (const auto& v : st.servers) {
      bool used = false;
      for (const auto& p : st.pairs) used = used || p.server == v.id;
      if (!v.link || used) keep.push_back(v);
      else if (live) ds::secret_del(ds::server_service(v.id));
    }
    if (keep.size() != st.servers.size()) {
      st.servers = keep;
      save();
    }
  }
  void pw_save() {
    std::string local = ds::trim(pw.local->value());
    while (local.size() > 1 && (local.back() == '/' || local.back() == '\\')) local.pop_back();
    if (local.empty() || (live && !ds::is_dir(local))) { pw_note(tx::PW_ERR_LOCAL, true); return; }
    int sid = pw_server();
    if (!sid) { pw_note(tx::NEED_SERVER_FIRST, true); return; }
    int r = pw.remote->value() - pw_offset();
    int remote_id = r >= 0 && r < (int)pw.folders.size() ? pw.folders[(size_t)r].first : 0;
    std::string remote_path = remote_id ? pw.folders[(size_t)r].second : "";
    if (!remote_id && !pw_offset()) { pw_note(tx::PW_ERR_REMOTE, true); return; }
    for (int i = 0; i < (int)st.pairs.size(); i++) {
      if (i == pw.sel) continue;
      const ds::Pair& o = st.pairs[(size_t)i];
      bool same_local = ds::lower(o.local) == ds::lower(local);
      bool nested = ds::starts(ds::lower(local), ds::lower(o.local) + ds::SEP) || ds::starts(ds::lower(o.local), ds::lower(local) + ds::SEP);
      if (same_local || nested) { pw_note(ds::fmt(tx::PW_ERR_TAKEN, {o.local}), true); return; }
      if (remote_id && o.server == sid && o.remote_id == remote_id) { pw_note(ds::fmt(tx::PW_ERR_REMOTE_TAKEN, {o.local}), true); return; }
    }
    ds::Pair p;
    if (pw.sel >= 0) p = st.pairs[(size_t)pw.sel];
    bool changed = p.local != local || p.server != sid || p.remote_id != remote_id;
    p.local = local;
    p.server = sid;
    p.remote_id = remote_id;
    p.remote_path = remote_path;
    p.mode = ds::imax(0, pw.mode->value());
    if (changed) {   // otra pareja de carpetas: lo sabido ya no vale
      p.last_t = 0;
      p.up = p.down = p.del = p.conflicts = 0;
      p.error.clear();
      p.state = ds::P_IDLE;
    }
    if (pw.sel >= 0) {
      st.pairs[(size_t)pw.sel] = p;
    } else {
      int id = 1;
      for (const auto& x : st.pairs) id = ds::imax(id, x.id + 1);
      p.id = id;
      st.pairs.push_back(p);
      pw.sel = (int)st.pairs.size() - 1;
    }
    if (changed && live) fl_unlink(ds::state_file(p.id).c_str());
    save();
    pw.win->hide();
    say(ds::fmt(tx::PW_SAVED, {ds::base_name(local)}));
    if (live && !running) start_sync(pw.sel);
  }
  void pw_delete() {
    if (pw.sel < 0) return;
    ds::Pair p = st.pairs[(size_t)pw.sel];
    if (live && fl_choice("%s", tx::BTN_NO, tx::BTN_YES, nullptr, ds::fmt(tx::PW_ASK_DEL, {ds::base_name(p.local)}).c_str()) != 1) return;
    st.pairs.erase(st.pairs.begin() + pw.sel);
    if (live) fl_unlink(ds::state_file(p.id).c_str());
    pw.sel = -1;
    prune_links();
    save();
    pw.win->hide();
    refresh();
  }

  // ---- eventos del diseño
  void BtnServers_click() override { servers_dialog(); }
  void BtnAdd_click() override { pair_dialog(-1); }
  void BtnSync_click() override { start_sync(); }
  void BtnBar_click() override { to_bar(); }
  void Every_select() override {
    int k = Every->index();
    st.every = ds::EVERY_M[k >= 0 && k < ds::EVERY_N ? k : 1];
    st.next_run = st.every > 0 ? ds::now_t() + st.every * 60 : 0;
    save();
    say(st.every > 0 ? ds::fmt(tx::EVERY_SET, {ds::when(st.next_run, ds::now_t())}) : std::string(tx::EVERY_MANUAL));
  }
  void Login_click() override {
    bool on = Login->checked();
    if (live && !ds::login_set(on)) {
      Login->checked(!on);
      say(tx::LOGIN_FAIL);
      return;
    }
    st.login = on;
    save();
    say(on ? tx::LOGIN_ON : tx::LOGIN_OFF);
  }
  void Tick_timer() override {
    long long now = ds::now_t();
    if (!running && st.every > 0 && st.next_run > 0 && now >= st.next_run) start_sync();
    refresh();
  }
  void Menu1_click(const std::string& item) override {
    if (item == tx::MP_SYNC) start_sync();
    else if (item == tx::MP_SERVERS) servers_dialog();
    else if (item == tx::MP_ADD) pair_dialog(-1);
    else if (item == tx::MP_LOG) show_log();
    else if (item == tx::MP_BAR) to_bar();
    else if (item == tx::MP_QUIT) quit();
    else if (item == tx::MP_HOW) fl_message("%s", tx::HOW_TEXT);
    else if (item == tx::MP_ABOUT) fl_message("%s", tx::ABOUT_TEXT);
  }

  // ---- capturas y pruebas de la interfaz, sin ventana
  static void render_win(Fl_Window* w, const std::string& file) {
    Fl_Image_Surface surf(w->w(), w->h(), 0);
    Fl_Surface_Device::push_current(&surf);
    fl_color(w->color());
    fl_rectf(0, 0, w->w(), w->h());
    for (int i = 0; i < w->children(); i++) {
      Fl_Widget* c = w->child(i);
      if (!c->visible()) continue;
      surf.draw(c, c->x(), c->y());
      // La etiqueta a la izquierda de un campo la pinta la ventana, no el campo.
      Fl_Align a = c->align();
      if (c->label() && *c->label() && !(a & FL_ALIGN_INSIDE) && (a & FL_ALIGN_LEFT) && !(a & (FL_ALIGN_TOP | FL_ALIGN_BOTTOM))) {
        fl_font(c->labelfont(), c->labelsize());
        fl_color(c->labelcolor());
        fl_draw(c->label(), 0, c->y(), c->x() - 8, c->h(), FL_ALIGN_RIGHT);
      }
    }
    Fl_RGB_Image* img = surf.image();
    Fl_Surface_Device::pop_current();
    if (!file.empty()) fl_write_png(file.c_str(), img);
    delete img;
  }
  void demo_state(int W, int H) {
    Fl::screen_count();
    live = false;
    setup();
    size(W, H);
    st = ds::demo_settings(ds::now_t());
    Every->index(ds::every_index(st.every));
    Login->checked(true);
    message.clear();
    refresh();
  }
  static int draw_menu(int x, int y, const std::vector<ds::MenuEntry>& m, int hi, int* hi_y) {
    const int rowh = 34, seph = 12;
    fl_font(FL_HELVETICA, 16);
    int w = 320, h = 12;
    for (const auto& e : m) {
      w = ds::imax(w, (int)fl_width(e.title.c_str()) + (e.dot >= 0 ? 70 : 40) + (e.sub.empty() ? 0 : 30));
      h += e.sep ? seph : rowh;
    }
    for (int k = 6; k >= 1; k--) {
      fl_color(fl_rgb_color((uchar)(40 - 4 * k), (uchar)(52 - 4 * k), (uchar)(80 - 4 * k)));
      fl_rounded_rectf(x - k, y - k + 4, w + 2 * k, h + 2 * k, 14 + k);
    }
    ds::round_box(x, y, w, h, 14, ds::rgb(0xf3f3f5), ds::rgb(0xc4c4ca));
    int yy = y + 6;
    for (int i = 0; i < (int)m.size(); i++) {
      const auto& e = m[(size_t)i];
      if (e.sep) {
        fl_color(ds::rgb(0xd8d8dc));
        fl_line(x + 16, yy + seph / 2, x + w - 16, yy + seph / 2);
        yy += seph;
        continue;
      }
      Fl_Color col = e.enabled || !e.sub.empty() ? ds::rgb(0x1d1d1f) : ds::rgb(0x8e8e93);
      if (i == hi) {
        fl_color(ds::rgb(0x2f6fea));
        fl_rounded_rectf(x + 6, yy, w - 12, rowh, 8);
        col = FL_WHITE;
        if (hi_y) *hi_y = yy;
      }
      int tx0 = x + 22;
      if (e.dot >= 0) {
        Fl_Color dc = e.dot == ds::P_OK ? ds::rgb(0x22c55e) : e.dot == ds::P_ERROR ? ds::rgb(0xf59e0b) : e.dot == ds::P_IDLE ? ds::rgb(0x9ca3af)
                                                                                                                              : ds::rgb(0x8b5cf6);
        fl_color(dc);
        fl_pie(x + 24, yy + rowh / 2 - 7, 14, 14, 0, 360);
        tx0 = x + 50;
      }
      fl_font(FL_HELVETICA, 16);
      fl_color(col);
      fl_draw(e.title.c_str(), tx0, yy + 23);
      if (!e.sub.empty()) {
        fl_font(FL_HELVETICA, 20);
        fl_draw("›", x + w - 24, yy + 24);
      }
      yy += rowh;
    }
    return x + w;
  }
  void desk(const std::string& file, int open_pair, int sub_hi) {
    const int W = 1600, H = 1000, BarH = 40;
    Fl_Image_Surface surf(W, H, 0);
    Fl_Surface_Device::push_current(&surf);
    for (int yy = 0; yy < H; yy++) {
      double t = yy / (double)H;
      fl_color(fl_rgb_color((uchar)(60 + 50 * t), (uchar)(40 + 40 * t), (uchar)(80 + 50 * t)));
      fl_line(0, yy, W, yy);
    }
    fl_color(ds::rgb(0xdedfe6));
    fl_rectf(0, 0, W, BarH);
    fl_font(FL_HELVETICA_BOLD, 16);
    fl_color(ds::rgb(0x1d1d1f));
    fl_draw("09:41", W - 70, 26);
    // El icono: la caja verde.
    int ix = W - 640;
    fl_color(ds::rgb(0xc4c6d0));
    fl_rounded_rectf(ix - 8, 5, 40, BarH - 10, 8);
    {
      auto px = ds::box_icon(26, running ? 1 : 0);
      Fl_RGB_Image box(px.data(), 26, 26, 4);
      box.draw(ix - 1, 7);
    }
    auto m = ds::bar_menu(st, running, ds::imin(run_done + 1, run_total), run_total, ds::now_t());
    int item = -1;
    for (int i = 0, k = 0; i < (int)m.size(); i++)
      if (m[(size_t)i].dot >= 0 && k++ == open_pair) item = i;
    int hy = 0;
    int right = draw_menu(ix - 12, BarH + 4, m, open_pair >= 0 ? item : -1, &hy);
    if (open_pair >= 0 && item >= 0) draw_menu(right + 2, hy - 6, m[(size_t)item].sub, sub_hi, nullptr);
    Fl_RGB_Image* img = surf.image();
    Fl_Surface_Device::pop_current();
    fl_write_png(file.c_str(), img);
    delete img;
  }
  int shots(const std::string& dir) {
    fl_make_path(dir.c_str());
    demo_state(1600, 1000);
    render_win(this, dir + "/window.png");
    desk(dir + "/menu.png", -1, -1);
    // Sincronizando: una a medias y otra en cola.
    running = true;
    run_total = 3;
    run_done = 1;
    st.pairs[1].state = ds::P_SYNCING;
    st.pairs[1].done = 7;
    st.pairs[1].total = 12;
    st.pairs[1].cur = "IMG_2041.jpg";
    st.pairs[3].state = ds::P_QUEUED;
    refresh();
    render_win(this, dir + "/running.png");
    desk(dir + "/menu-running.png", 1, 0);
    running = false;
    st = ds::demo_settings(ds::now_t());
    refresh();
    // Los servidores de Odoo, con la prueba de conexión.
    sv_build();
    sv_fill();
    sv_load(0);
    sv_note(ds::fmt(tx::SV_TEST_OK, {"14"}), 0x15803d);
    render_win(sw.win, dir + "/servers.png");
    // Una carpeta: la local, el servidor, la de Odoo y el sentido.
    pair_dialog(0);
    pw.folders = {{101, tx::DEMO_R1}, {120, tx::DEMO_R4}, {121, tx::DEMO_R2}};
    pw_fill_remote(101);
    pw_note(ds::fmt(tx::PW_LOADED, {"3"}), false);
    render_win(pw.win, dir + "/folder.png");
    std::printf("shots ok %s\n", dir.c_str());
    return 0;
  }
  int ui_test() {
    demo_state(1100, 720);
    int f = 0;
    auto chk = [&](bool ok, const char* what) {
      if (!ok) {
        std::printf("FAIL %s\n", what);
        f++;
      }
    };
    // la frecuencia
    Every->index(0);
    Every_select();
    chk(st.every == 1 && st.next_run > ds::now_t() && st.next_run <= ds::now_t() + 60, "cada minuto");
    Every->index(ds::EVERY_N - 1);
    Every_select();
    chk(st.every == 0 && st.next_run == 0 && message == tx::EVERY_MANUAL, "solo a mano");
    Tick_timer();
    chk(!running, "a mano no sincroniza solo");
    Every->index(1);
    Every_select();
    st.next_run = 1;
    Tick_timer();
    chk(running && run_total == 4, "le toca: sincroniza todas");
    chk(st.next_run > ds::now_t() + 200, "la próxima, dentro de 5 minutos");
    BtnSync_click();
    chk(message == tx::ALREADY_RUNNING, "una a la vez");
    // lo que cuenta el hilo
    ds::Ev e;
    e.kind = ds::EV_START;
    e.pair = 1;
    apply(e);
    chk(st.pairs[0].state == ds::P_SYNCING, "empieza");
    e = ds::Ev();
    e.kind = ds::EV_PROGRESS;
    e.pair = 1;
    e.done = 2;
    e.total = 5;
    e.text = "a.pdf";
    apply(e);
    render_win(this, "");
    chk(st.pairs[0].done == 2 && st.pairs[0].cur == "a.pdf", "el progreso");
    e = ds::Ev();
    e.kind = ds::EV_PAIR_DONE;
    e.pair = 1;
    e.up = 2;
    e.down = 1;
    apply(e);
    e = ds::Ev();
    e.kind = ds::EV_PAIR_DONE;
    e.pair = 2;
    e.error = "x";
    apply(e);
    e = ds::Ev();
    e.kind = ds::EV_ALL_DONE;
    apply(e);
    chk(!running && st.pairs[0].state == ds::P_OK && st.pairs[0].up == 2 && st.pairs[1].state == ds::P_ERROR && st.pairs[1].error == "x", "terminado");
    chk(message == ds::fmt(tx::NOTIFY_ERROR, {ds::base_name(st.pairs[1].local) + ": x"}), "el aviso, con el error");
    chk(log_mem.size() == 2 && log_mem[1] == ds::fmt(tx::LOG_ERR, {ds::base_name(st.pairs[1].local), "x"}), "el historial");
    // la lista: pausar, sincronizar una, editar
    render_win(this, "");
    chk(view->hits.size() >= 16, "dibujada");
    for (const auto& h : view->hits)
      if (h.act == 0 && h.idx == 2) {
        Fl::e_x = h.x + h.w / 2;
        Fl::e_y = h.y + h.h / 2;
        view->handle(FL_PUSH);
        break;
      }
    chk(!st.pairs[2].on, "en pausa con el ratón");
    st.next_run = 1;
    Tick_timer();
    chk(running && run_total == 3, "en pausa no se sincroniza");
    running = false;
    row_act(1, 2);
    chk(running && run_total == 1, "a mano, aunque esté en pausa");
    running = false;
    e = ds::Ev();
    e.kind = ds::EV_REMOTE;
    e.pair = 3;
    e.id = 555;
    e.text = "Nueva";
    apply(e);
    chk(st.pairs[2].remote_id == 555 && st.pairs[2].remote_path == "Nueva", "la carpeta nueva en Odoo");
    // el menú de la barra
    bar_act(ds::tag(ds::A_SYNC_ONE, 0));
    chk(running && run_total == 1, "sincronizar desde el menú");
    running = false;
    // los servidores
    sv_build();
    sv_load(-1);
    sw.url->value("no vale");
    sv_save();
    chk(std::string(sw.note->label()) == tx::SV_ERR_URL, "dirección mala");
    sw.url->value("mi-odoo.example.com/odoo");
    sw.key->value("");
    sv_save();
    chk(std::string(sw.note->label()) == tx::SV_ERR_KEY, "falta la clave");
    sw.key->value("clave-123");
    sv_save();
    chk(st.servers.size() == 3 && st.servers[2].name == "mi-odoo" && st.servers[2].url == "https://mi-odoo.example.com" && st.servers[2].id == 3 &&
            st.servers[2].key.empty() && sw.list->size() == 3,
        "servidor guardado (la clave, aparte)");
    ds::Ev t;
    t.kind = ds::EV_TEST;
    t.folders = {{1, "A"}, {2, "B"}};
    apply(t);
    chk(std::string(sw.note->label()) == ds::fmt(tx::SV_TEST_OK, {"2"}), "probar la conexión");
    // el enlace de una carpeta (o solo su clave) pegado en la clave API
    {
      const std::string fkey = "fds_9_" + std::string(40, 'k');
      ds::Server r;
      sw.url->value("mi-odoo.example.com");
      sw.key->value(("https://obra.example.com/falcon_document/sync?db=obra#" + fkey).c_str());
      chk(sv_read(r).empty() && r.link && r.url == "https://obra.example.com" && r.db == "obra" && r.key == fkey, "el enlace en la clave");
      sw.url->value("https://erp.example.com");
      sw.db->value("erp");
      sw.key->value(fkey.c_str());
      chk(sv_read(r).empty() && r.link && r.url == "https://erp.example.com" && r.db == "erp", "solo la clave del enlace en la clave");
      sw.key->value("clave-123");
      chk(sv_read(r).empty() && !r.link, "una clave API");
      sv_load(2);
    }
    // una carpeta nueva
    pair_dialog(-1);
    pw.server->value(2);
    ds::Ev fe;
    fe.kind = ds::EV_FOLDERS;
    fe.server = 3;
    fe.folders = {{40, "Clientes"}, {41, "Clientes › Contratos"}};
    apply(fe);
    chk(pw.remote->size() >= 3 && pw.remote->value() == 0, "las carpetas de Odoo");
    pw.local->value("");
    pw_save();
    chk(std::string(pw.note->label()) == tx::PW_ERR_LOCAL, "falta la carpeta local");
    pw.local->value(st.pairs[0].local.c_str());
    pw_save();
    chk(std::string(pw.note->label()) == ds::fmt(tx::PW_ERR_TAKEN, {st.pairs[0].local}), "una carpeta ya sincronizada");
    pw.local->value((st.pairs[0].local + ds::SEP + "Dentro").c_str());
    pw_save();
    chk(std::string(pw.note->label()) == ds::fmt(tx::PW_ERR_TAKEN, {st.pairs[0].local}), "una dentro de otra");
    pw.local->value("/tmp/Proyectos/");
    pw.remote->value(2);
    pw.mode->value(ds::M_DOWN);
    pw_save();
    chk(st.pairs.size() == 5 && st.pairs[4].local == "/tmp/Proyectos" && st.pairs[4].server == 3 && st.pairs[4].remote_id == 41 &&
            st.pairs[4].remote_path == "Clientes › Contratos" && st.pairs[4].mode == ds::M_DOWN && st.pairs[4].id == 5,
        "carpeta guardada");
    // al iniciar sesión
    Login->checked(true);
    Login_click();
    chk(st.login && message == tx::LOGIN_ON, "al iniciar sesión");
    // los ajustes
    ds::Settings s2;
    ds::parse_settings(ds::serialize(st), s2);
    chk(s2.pairs.size() == 5 && s2.servers.size() == 3 && s2.every == 5 && s2.login && !s2.pairs[2].on, "guardado");
    // quitar el servidor quita sus carpetas
    sv_load(2);
    sv_delete();
    chk(st.servers.size() == 2 && st.pairs.size() == 4, "quitar el servidor (y sus carpetas)");
    // una carpeta con un enlace pegado
    pair_dialog(-1);
    pw_paste("no es un enlace");
    chk(std::string(pw.note->label()) == tx::PW_LINK_BAD, "pegar algo que no es un enlace");
    const std::string link = "https://obra.example.com/falcon_document/sync?db=obra#fds_9_" + std::string(40, 'k');
    pw_paste(link.c_str());
    chk(std::string(pw.note->label()) == tx::PW_LINKING && pw.pending.link && pw.pending.db == "obra", "pegar el enlace");
    ds::Ev le;
    le.kind = ds::EV_LINK;
    le.id = 50;
    le.text = "Obra";
    le.user = "Marlon";
    le.folders = {{50, "Obra"}, {51, "Obra › Fotos"}};
    apply(le);
    chk(st.servers.size() == 3 && st.servers[2].link && st.servers[2].name == "Obra" && st.servers[2].key.empty() &&
            pw_server() == st.servers[2].id && pw.remote->size() == 3 && pw.remote->value() == 0 &&
            std::string(pw.note->label()) == ds::fmt(tx::PW_LINKED, {"Obra", "Marlon"}),
        "el enlace comprobado: su carpeta, sin «nueva»");
    pw.local->value("/tmp/Obra");
    pw.remote->value(1);
    pw_save();
    chk(st.pairs.size() == 5 && st.pairs[4].server == st.servers[2].id && st.pairs[4].remote_id == 51 && st.pairs[4].remote_path == "Obra › Fotos",
        "carpeta con un enlace guardada");
    // pegado y no guardado: se olvida
    pair_dialog(-1);
    pw_paste(link.c_str());
    apply(le);
    chk(st.servers.size() == 4, "otro enlace pegado");
    pw.win->hide();
    pair_dialog(-1);
    chk(st.servers.size() == 3, "el que no se guardó se olvida");
    pw.win->hide();
    // dejar de sincronizar la del enlace también lo olvida
    pair_dialog(4);
    pw_delete();
    chk(st.servers.size() == 2 && st.pairs.size() == 4, "sin carpetas, sin enlace");
    if (!f) std::printf("uitest ok\n");
    return f ? 1 : 0;
  }
};
''';
