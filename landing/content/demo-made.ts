/**
 * «Cómo se hizo» de cada demo: los pasos en DMarlon Studio, con capturas del
 * IDE (studio/test/examples_screenshots_test.dart, lista `made`: el Diseñador,
 * la pestaña Código y la del código generado, en public/examples/<idioma>/)
 * y fragmentos del código de verdad del ejemplo.
 */
import type { Lang } from "@/lib/i18n";

/** La captura del IDE: el Diseñador, la pestaña Código o el código generado. */
export type IdeShot = "design" | "code" | "generated";

export type MadeStep = {
  title: string;
  text: string;
  shot?: IdeShot;
  /** Un fragmento del código del ejemplo: el archivo y sus líneas. */
  code?: { file: string; text: string };
};

/** La ficha técnica: el lenguaje, la tecnología, los componentes del
 * Diseñador (y para qué sirve cada uno) y las bibliotecas o APIs. */
export type TechSheet = {
  language: string;
  target: string;
  components: { name: string; kind: string; text: string }[];
  apis: string[];
};

export type DemoMade = { intro: string; tech: TechSheet; steps: MadeStep[] };

export const ideImage = (seed: string, lang: Lang, shot: IdeShot) =>
  `/examples/${lang}/${seed}${shot === "design" ? "" : `-${shot}`}.jpg`;

// ---- Docker en la barra de menús (Pascal): fragmentos de Form1.pas
const dockerTray = `TrayMenu := TPopupMenu.Create(Self);
Tray := TTrayIcon.Create(Self);
Tray.PopUpMenu := TrayMenu;
Tray.OnClick := @TrayClick;
Application.QueueAsyncCall(@StartUp, 0);

procedure TForm1.StartUp(Data: PtrInt);
begin
  {$IFDEF DARWIN}
  NSApp.setActivationPolicy(NSApplicationActivationPolicyAccessory);
  {$ENDIF}
  Rebuild;
  SetIcon;
  Tray.Show;
  Tick.Enabled := True;
  Reload;
end;`;

const dockerJob = `const
  ListFormat = '{{.ID}}'#9'{{.Names}}'#9'{{.Image}}'#9'{{.State}}'#9 +
    '{{.Status}}'#9'{{.Ports}}'#9'{{.Label "com.docker.compose.project"}}';

procedure TDockJob.Execute;
var
  V: string;
begin
  if IsList then
  begin
    Code := RunDocker(Exe, ['ps', '-a', '--no-trunc', '--format', ListFormat], Output);
    if (Code = 0) and WantVersion and
      (RunDocker(Exe, ['version', '--format', '{{.Server.Version}}'], V) = 0) then
      Version := Trim(V);
  end
  else
    Code := RunDocker(Exe, Args, Output);
end;

procedure TForm1.Tick_timer;
begin
  Reload;
end;`;

const dockerPorts = `// «0.0.0.0:8080->80/tcp, :::8080->80/tcp» → http://localhost:8080
if (R = '443') or (R = '8443') or (HostPort = '443') or (HostPort = '8443') then
  Url := 'https://'
else
  Url := 'http://';
Url := Url + Host + ':' + HostPort;`;

const dockerMenu = `for k := 0 to High(B.Urls) do
  AddItem(Sub, Fmt(tx_OPEN, [B.Urls[k]]), 'open'#9 + B.Urls[k], H);
AddSep(Sub);
AddItem(Sub, tx_STOP, 'stop'#9 + B.Id, H);
AddItem(Sub, tx_RESTART, 'restart'#9 + B.Id, H);

// …
if (K = 'open') or (K = 'url') then
  OpenURL(V)
else if K = 'stop' then
  Run(['stop', V], [V], tx_STOPPING)`;

// ---- Lanzador de apps (Pascal): fragmentos de Form1.pas
const launcherScan = `function SelfPath: string;
var
  P: string;
begin
  P := ExpandFileName(ParamStr(0));
  Result := P;
  {$IFDEF DARWIN}
  P := ExtractFileDir(ExtractFileDir(ExtractFileDir(P)));
  if LowerCase(ExtractFileExt(P)) = '.app' then Result := P;
  {$ENDIF}
end;

function HomeDir: string;
begin
  Result := ExtractFileDir(SelfPath);
end;

// …
if SameFileName(ExcludeTrailingPathDelimiter(P), SelfPath) then Continue;
if E = '.app' then
  AddApp(List, P)
else if Deep and ((R.Attr and faDirectory) <> 0) then
  ScanDir(List, P, False);`;

const launcherIcon = `Img := NSWorkspace.sharedWorkspace.iconForFile(NS(Path));
Rep := NSBitmapImageRep(NSBitmapImageRep.alloc.initWithBitmapDataPlanes_pixelsWide_pixelsHigh__colorSpaceName_bitmapFormat_bytesPerRow_bitsPerPixel(
  nil, Size, Size, 8, 4, True, False, NSDeviceRGBColorSpace, 0, Size * 4, 32));
Ctx := NSGraphicsContext.graphicsContextWithBitmapImageRep(Rep);
NSGraphicsContext.classSaveGraphicsState;
NSGraphicsContext.setCurrentContext(Ctx);
Img.drawInRect_fromRect_operation_fraction(NSMakeRect(0, 0, Size, Size),
  NSMakeRect(0, 0, 0, 0), NSCompositeSourceOver, 1.0);`;

const launcherMenu = `Result.Bitmap := Icon;
{$IFDEF DARWIN}
// 32 píxeles en 16 puntos: nítido en Retina.
if Result.Bitmap.Handle <> 0 then
  TCocoaBitmap(Result.Bitmap.Handle).Image.setSize(NSMakeSize(16, 16));
{$ENDIF}

// …
L := Letter(Apps[i].Name);
if Sub = nil then Sub := AddItem(Root, L, 'sub', nil);
AddItem(Sub, Apps[i].Name, 'open'#9 + Apps[i].Path, H, AppIcon(Apps[i].Path, MenuIcon));`;

const launcherSearch = `k := Pos(Q, Apps[i].Key);
if k = 0 then Continue;
Starts := (k = 1) or (Pos(' ' + Q, Apps[i].Key) > 0);

// …
procedure TForm1.Search_enter;
var
  L: TAppArray;
begin
  L := Matches;
  if (FSel >= 0) and (FSel < Length(L)) and (Trim(Query) <> '') then
    Act('open'#9 + L[FSel].Path)
  else if Length(L) > 0 then
    Act('open'#9 + L[0].Path);
end;`;

// ---- OpenD++ (Pascal): fragmentos de Form1.pas
const opendRaster = `{ Acumula el área con signo de un tramo (como font-rs): al sumar cada fila
  sale la cobertura exacta de cada píxel, con la regla de no-cero. }
procedure AccLine(var C: TCov; X0, Y0, X1, Y1: Double);
// …
  while y < yEnd do
  begin
    ls := y * C.Stride;
    dy := Min(y + 1, Y1) - Max(y, Y0);
    xnext := x + dxdy * dy;
    d := dy * dir;
    // … el tramo reparte su área entre los píxeles que cruza
  end;

{ Pinta la cobertura con la pintura Src: color, degradado, imagen o texto. }
procedure Composite(const C: TCov; const Src: TPaintSrc; Alpha: Double; DX: Integer = 0; DY: Integer = 0);
// …
      case Src.Kind of
        pkLinear: col := Mix(Src.C1, Src.C2, t);
        pkImage: col := SampleImg(Src.Img, q.X, q.Y, Src.Clamp);
        pkMask: cov := cov * SampleMask(Src.Mask, q.X, q.Y);
      end;
      BlendPx(Surf.P[py * Surf.W + px], col, cov * Alpha);`;

const opendDraw = `procedure DrawNodeAt(N: TNode; const PM: TMat; Op: Double; Ov: TStringList);
begin
  if not N.Visible then Exit;
  a := Op * N.Opacity;
  if N.Kind = kGroup then
  begin
    for i := 0 to N.Count - 1 do DrawNodeAt(N.Kid(i), PM, a, Ov);
    Exit;
  end;
  M := MatMul(PM, LocalMat(N));       // posición y giro de la capa
  if N.Kind = kInstance then
  begin
    DrawInstance(N, M, a);            // dibuja los hijos del componente
    Exit;
  end;
  P := XfPoly(Outline(N, MatScale(M)), M);
  if N.ShOn then ShadowPolys(PP, WithA(N.ShColor, a), N.ShX * sc, N.ShY * sc, N.ShBlur * sc);
  if N.Kind = kText then DrawTextNode(N, M, a, Ov)
  else if N.Fill.Vis then FillPolys(PP, PaintOf(N.Fill, M, N.W, N.H), a);
  if N.Clip then Surf.Clip := ClipRectOf(PP);   // un marco recorta lo de dentro
  for i := 0 to N.Count - 1 do DrawNodeAt(N.Kid(i), M, a, Ov);
  StrokeNode(N, N, P, M, a);
end;`;

const opendLayout = `{ Coloca los hijos de un marco con diseño automático. }
procedure Relayout(F: TNode);
begin
  pos := F.Pad;
  for i := 0 to F.Count - 1 do
  begin
    k := F.Kid(i);
    if F.Layout = 1 then
    begin
      MoveNode(k, pos - k.X, 0);
      pos := pos + k.W + F.Gap;
      cross := Max(cross, k.H);
    end
    else
    begin
      MoveNode(k, 0, pos - k.Y);
      pos := pos + k.H + F.Gap;
      cross := Max(cross, k.W);
    end;
  end;
  if F.Hug then
    if F.Layout = 1 then F.W := pos - F.Gap + F.Pad else F.H := pos - F.Gap + F.Pad;
end;`;

const opendJson = `{ Lee un diseño en JSON (el de la plantilla, aunque venga con texto alrededor). }
function ImportJson(const Txt: string; out Msg: string): Boolean;
// …
  a := Pos('{', s);                     // quita lo que la IA escribe alrededor
  while (b > a) and not (s[b] in ['}', ']']) do Dec(b);
  data := GetJSON(Copy(s, a, b - a + 1));
  // … cada página, sus marcos y sus capas
  JNode(TJSONObject(arr[j]), pg.Root, 0, 0);
  ResolvePending;   // enlaces del prototipo e instancias, por nombre
  NormalizeAll;     // textos, grupos y diseño automático`;

// ---- Monitor de sitios web (C++): fragmentos de Form1.cpp
const webmonCurl = `std::string curl_config(const std::string& url) {
  std::string c = "url = " + curl_quote(url) + "\\n";
  c += "silent\\nshow-error\\nlocation\\nmax-time = 20\\nconnect-timeout = 10\\n";
  c += "output = \\"/dev/null\\"\\n";
  c += "write-out = \\"\\\\n%{http_code} %{time_total}\\"\\n";
  return c;
}

void check(int i) {
  sites[i].checking = true;
  std::string url = sites[i].url;
  std::thread([url] {
    auto* d = new ProbeDone{url, um::probe(url), um::now_t()};
    Fl::awake(done, d);   // el resultado vuelve al hilo de la ventana
  }).detach();
}`;

const webmonBar = `template <class R = id, class... A>
R msg(id o, const char* s, A... a) {
  return ((R(*)(id, SEL, A...))objc_msgSend)(o, sel_registerName(s), a...);
}

bool create() {
  id sb = msg(cls("NSStatusBar"), "systemStatusBar");
  id it = msg<id, double>(sb, "statusItemWithLength:", -1.0);
  msg(it, "retain");
  item() = it;
  return true;
}

// Las opciones del menú llaman a una clase hecha en tiempo de ejecución.
Class c = objc_allocateClassPair((Class)objc_getClass("NSObject"), "DmsWebMonitorTarget", 0);
class_addMethod(c, sel_registerName("dmsAct:"), (IMP)on_act, "v@:@");
objc_registerClassPair(c);`;

const webmonLoop = `void to_bar() {
  save();
  in_bar = true;
  hide();
  bar::dock(false);   // fuera del Dock: setActivationPolicy:1
  refresh();
  // Sin ventanas, Fl::run terminaría: aquí sigue la app (como un diálogo).
  while (in_bar && !quitting) Fl::wait(1e20);
  if (quitting) quit_now();
}`;

const webmonState = `bool add(const Check& c) {
  bool first = history.empty();
  bool was = !first && is_up(history.back().code);
  bool now = is_up(c.code);
  if (first || was != now) changed = c.t;
  history.push_back(c);
  if (history.size() > KEEP) history.erase(history.begin(), history.begin() + (history.size() - KEEP));
  return !first && was != now;   // → aviso de macOS
}`;

// ---- Relojes del mundo (C++): fragmentos de Form1.cpp
const clocksRules = `bool is_dst(long long t, Rule r, int std_min) {
  // …
  case R_EU:   // último domingo de marzo y de octubre, a la 1:00 UTC
    start = at(nth_sunday(y, 3, -1), 60);
    end = at(nth_sunday(y, 10, -1), 60);
    return t >= start && t < end;
  case R_CUBA:
    // Salvo de marzo de 2026 a noviembre de 2027: Cuba se quedó en el
    // horario de verano (tzdata 2026f).
    if (t >= at(days_from_civil(2026, 3, 8), 300) && t < at(days_from_civil(2027, 11, 7), 300)) return true;
    start = at(nth_sunday(y, 3, 2), 0 - std_min);
    end = at(nth_sunday(y, 11, 1), 60 - (std_min + 60));
    return t >= start && t < end;
  case R_CHILE:   // en el hemisferio sur, al revés
    start = at(nth_sunday(y, 9, 1), 240);
    end = at(nth_sunday(y, 4, 1), 180);
    return t >= start || t < end;
  // …
}`;

const clocksZones = `const Zone ZONES[] = {
    {"ES", "ES", "Europe/Madrid", 60, R_EU},
    {"AR", "AR", "America/Argentina/Buenos_Aires", -180, R_NONE},
    {"VE", "VE", "America/Caracas", -240, R_NONE},
    {"DO", "DO", "America/Santo_Domingo", -240, R_NONE},
    {"CU", "CU", "America/Havana", -300, R_CUBA},
    // … 34 más
};
const char* const DEFAULTS[] = {"ES", "AR", "VE", "DO", "CU"};`;

const clocksTest = `// Compara las reglas con la base de zonas del sistema (en macOS y Linux):
// cada 3 horas de 2025 a 2027, para cada país.
for (int i = 0; i < ZONE_N; i++) {
  setenv("TZ", ZONES[i].iana, 1);
  tzset();
  for (long long t = from; t < to; t += 3 * 3600) {
    int sys = local_offset_min(t), ours = offset_min(i, t);
    if (sys != ours) bad++;
  }
}`;

const clocksBar = `std::string bar_title(const Settings& s, long long t) {
  std::string o;
  int here = local_offset_min(t);
  if (s.show_here) o = "📍 " + time_text(clock_at(t, here), s.h24);
  for (const auto& k : s.clocks) {
    if (!contains(s.in_bar, k)) continue;
    int i = zone_index(k);
    if (s.show_here && offset_min(i, t) == here) continue;
    if (!o.empty()) o += "   ";
    o += flag(i) + " " + time_text(clock_at(t, offset_min(i, t)), s.h24);
  }
  return o;   // «📍 17:02   🇨🇺 12:02»
}`;

const webmonScan = `// Todos los puertos a la vez: conexiones no bloqueantes y un select.
for (int port : ports) {
  sock_t s = socket(family, SOCK_STREAM, 0);
  set_nonblock(s);
  if (connect(s, (sockaddr*)&a, len) == 0) r.open.push_back(port);
  else pending.push_back({port, s});
}
while (!pending.empty() && now_s() < end) {
  // … FD_SET de cada uno y select(…, &w, &x, &tv)
  getsockopt(p.s, SOL_SOCKET, SO_ERROR, (char*)&err, &el);
  if (err == 0 && FD_ISSET(p.s, &w)) r.open.push_back(p.port);
}`;

// ---- Grabador de pantalla (C++): fragmentos de Form1.cpp
const recArgs = `std::vector<std::string> screencapture_args(const Options& o, const Area& a, const std::string& file) {
  std::vector<std::string> v = {"/usr/sbin/screencapture", "-x", "-v"};
  if (o.cursor) v.push_back("-C");
  if (o.clicks) v.push_back("-k");
  if (o.mic) v.push_back("-g");
  if (a.w > 0) v.push_back("-R" + std::to_string(a.x) + "," + std::to_string(a.y) + "," + std::to_string(a.w) + "," + std::to_string(a.h));
  if (o.limit_s > 0) v.push_back("-V" + std::to_string(o.limit_s));
  v.push_back(file);
  return v;
}`;

const recStartStop = `posix_spawn(&pid_, argv[0], nullptr, nullptr, argv.data(), environ);

// …
void stop() {
  kill(pid_, SIGINT);   // como Ctrl+C: screencapture cierra el vídeo
  int st = 0;
  waitpid(pid_, &st, 0);
}`;

const recArea = `// Una zona de [aw]×[ah] centrada en la pantalla; si no cabe, la más
// grande con la misma forma (los vídeos de YouTube son 16:9).
Area centered(int sw, int sh, int aw, int ah) {
  Area a;
  double k = std::min(1.0, std::min(sw / (double)aw, sh / (double)ah));
  a.w = (int)(aw * k) / 2 * 2;
  a.h = (int)(ah * k) / 2 * 2;
  a.x = (sw - a.w) / 2;
  a.y = (sh - a.h) / 2;
  return a;
}`;

const recMovie = `// La duración (átomo mvhd) y el tamaño (tkhd de la pista de vídeo).
size_t i = d.find("mvhd");
const unsigned char* p = b + i + 4;
if (p[0] == 0) {
  uint32_t scale = be32(p + 12), dur = be32(p + 16);
  if (scale) v.seconds = dur / (double)scale;
}
for (size_t k = d.find("tkhd"); k != std::string::npos; k = d.find("tkhd", k + 4)) {
  // … el ancho y el alto, en 16.16, al final del átomo
}`;

// ---- MyWhatsapp (C++): fragmentos de Form1.cpp
const mywaDb = `const char* sql =
    "SELECT Z_PK, ZPARTNERNAME, ZCONTACTJID, ZLASTMESSAGEDATE, ZLASTMESSAGETEXT, ZUNREADCOUNT "
    "FROM ZWACHATSESSION WHERE IFNULL(ZREMOVED,0)=0 AND IFNULL(ZHIDDEN,0)=0 "
    "AND ZCONTACTJID NOT LIKE '%status%' AND ZLASTMESSAGEDATE IS NOT NULL "
    "ORDER BY ZLASTMESSAGEDATE DESC LIMIT 300";

// Solo lectura: «?mode=ro», con el SQLite del sistema (dlopen).
std::string uri = "file:" + path + "?mode=ro";
q.open_v2(uri.c_str(), &db, OPEN_READONLY | OPEN_URI, nullptr);`;

const mywaClaude = `std::string claude_body(const std::string& system, const std::string& user) {
  return "{\\"model\\":" + jstr(CLAUDE_MODEL) +
         ",\\"max_tokens\\":4000,\\"output_config\\":{\\"effort\\":\\"low\\"},\\"fallbacks\\":\\"default\\",\\"system\\":" + jstr(system) +
         ",\\"messages\\":[{\\"role\\":\\"user\\",\\"content\\":" + jstr(user) + "}]}";
}

auto r = post_json(anthropic_url(),
                   {"Content-Type: application/json", "x-api-key: " + s.claude_key, "anthropic-version: 2026-10-21",
                    "anthropic-beta: server-side-fallback-2026-07-01"},
                   claude_body(sys, usr));`;

const mywaParse = `AiReply parse_claude(int http, const std::string& body) {
  AiReply r;
  Json j = parse_json(body, &ok);
  // …
  if (j["stop_reason"].str() == "refusal") {
    r.error = tx::ERR_AI_REFUSAL;
    return r;
  }
  std::string text;
  for (const auto& b : j["content"].a)
    if (b["type"].str() == "text") text += b["text"].str();
  r.options = split_options(text);   // tres respuestas separadas por «---»
  return r;
}`;

const mywaSend = `// La foto: «Media/Profile/…» + «.thumb» (96×96) o «.jpg».
std::string pic = col(st, 6);
if (!pic.empty()) {
  std::string b = base_dir(path) + "/" + pic;
  if (file_exists(b + ".thumb")) c.pic = b + ".thumb";
  else if (file_exists(b + ".jpg")) c.pic = b + ".jpg";
}

// …
// Los adjuntos descargados están en «Message/Media/…».
if (!local.empty() && file_exists(base_dir(path) + "/Message/" + local)) m.media = base_dir(path) + "/Message/" + local;`;

const mywaEnter = `// Enter en el borrador envía; Mayúsculas+Enter, otra línea.
static int dispatch(int e, Fl_Window* w) {
  Form1* f = self();
  if (f && e == FL_KEYBOARD && Fl::focus() == f->Draft &&
      (Fl::event_key() == FL_Enter || Fl::event_key() == FL_KP_Enter) &&
      !(Fl::event_state() & (FL_SHIFT | FL_CTRL | FL_ALT | FL_META))) {
    f->send_draft("");
    return 1;
  }
  return Fl::handle_(e, w);
}

// API oficial de WhatsApp Business (Cloud API de Meta)
std::string cloud_text_body(const std::string& to, const std::string& text) {
  return "{\\"messaging_product\\":\\"whatsapp\\",\\"recipient_type\\":\\"individual\\",\\"to\\":" + jstr(to) +
         ",\\"type\\":\\"text\\",\\"text\\":{\\"preview_url\\":true,\\"body\\":" + jstr(text) + "}}";
}`;

const mywaBridge = `// wabridge (Go + whatsmeow): habla con la app por stdin/stdout,
// una línea JSON por mensaje.
case "send", "send_file":
  to, err := types.ParseJID(c.To)
  // …
  if c.Cmd == "send" {
    msg = &waE2E.Message{Conversation: proto.String(c.Text)}
  } else {
    data, _ := os.ReadFile(c.Path)
    kind, mime := mediaKind(c.Path, data[:min(512, len(data))])
    up, err := b.cli.Upload(ctx, data, uploadType[kind])
    // …
    msg = fileMessage(kind, mime, filepath.Base(c.Path), c.Caption, up)
  }
  resp, err := b.cli.SendMessage(ctx, to, msg)`;

const mywaWho = `// Quién escribe en un grupo: el nombre de la agenda, el del grupo, el de su
// perfil («~ Ana», como WhatsApp) o su teléfono.
std::string sender_name(const std::string& book, const std::string& first, const std::string& push,
                        const std::string& member_jid, const std::string& raw_push) {
  if (!trim(book).empty()) return trim(book);
  if (!trim(first).empty()) return trim(first);
  if (!trim(push).empty()) return "~ " + trim(push);
  std::string ph = phone_of(member_jid);
  if (!ph.empty()) return "+" + ph;
  if (!raw_push.empty() && !looks_encoded(raw_push)) return raw_push;
  return "";
}`;

const mywaTasks = `// Clic derecho sobre un bocadillo: ese mensaje es la tarea.
case FL_PUSH: {
  bool right = Fl::event_button() == FL_RIGHT_MOUSE;
  for (const auto& h : hits)
    if (Fl::event_inside(h.x, h.y, h.w, h.h) && on_act && (h.act == 6) == right) {
      on_act(h.act, h.idx);
      break;
    }
  return 1;
}

// Cada tarea, una línea JSON en tareas.jsonl, con el chat del que salió.
std::string task_line(const Task& t) {
  return "{\\"id\\":" + std::to_string(t.id) + ",\\"title\\":" + jstr(t.title) + ",\\"jid\\":" + jstr(t.jid) +
         ",\\"chat\\":" + jstr(t.chat) + ",\\"t\\":" + std::to_string(t.created) + ",\\"done\\":" + (t.done ? "true" : "false") + "}";
}`;

const mywaSelect = `// La letra bajo el ratón: cada línea dibujada guarda dónde empieza cada letra.
bool pos_at(int mx, int my, bool strict, Pos& out) const {
  const LineBox* best = nullptr;
  int dist = 1 << 30;
  for (const auto& b : boxes) {
    bool in_y = my >= b.y && my < b.y + 19;
    if (strict && !(in_y && mx >= b.x - 4 && mx <= b.xs.back() + 6)) continue;
    int d = in_y ? 0 : std::min(std::abs(my - b.y), std::abs(my - (b.y + 19)));
    if (d < dist) { dist = d; best = &b; }
  }
  if (!best) return false;
  out = {best->msg, best->line, best->at.back()};
  for (size_t k = 0; k + 1 < best->xs.size(); k++)
    if (mx < (best->xs[k] + best->xs[k + 1]) / 2) { out.ch = best->at[k]; break; }
  return true;
}`;

const mywaAssist = `// El asistente: la conversación entera y, con Claude, la búsqueda en la web.
std::string claude_turns_body(const std::string& system, const std::vector<Turn>& turns, bool web) {
  std::string m;
  for (const auto& t : turns) m += (m.empty() ? "" : ",") + std::string("{\\"role\\":") + (t.user ? "\\"user\\"" : "\\"assistant\\"") + ",\\"content\\":" + jstr(t.text) + "}";
  return "{\\"model\\":" + jstr(CLAUDE_MODEL) + ",\\"max_tokens\\":4000,\\"output_config\\":{\\"effort\\":\\"medium\\"},\\"fallbacks\\":\\"default\\",\\"system\\":" +
         jstr(system) + ",\\"messages\\":[" + m + "]" +
         (web ? ",\\"tools\\":[{\\"type\\":\\"web_search_20260209\\",\\"name\\":\\"web_search\\",\\"max_uses\\":3}]" : "") + "}";
}
// Las respuestas listas van entre «<<<RESPUESTA» y «>>>»: cada una, una tarjeta con
// «Usar como respuesta», que la deja en el borrador del chat del cliente.
auto sp = split_replies(text);   // {el texto, las respuestas}`;
const mywaColors = `// Encima del tema claro u oscuro: el color de la app, el fondo y los bocadillos ("" = del color de la app).
void apply_colors(const std::string& accent, const std::string& chat, const std::string& bubbles) {
  Theme& t = th();
  const Palette& a = palettes()[(size_t)palette_index(accent)];
  const Palette& b = palettes()[(size_t)palette_index(bubbles.empty() ? accent : bubbles)];
  const ChatBg& c = chat_backgrounds()[(size_t)chat_bg_index(chat)];
  t.accent = t.dark ? a.accent_d : a.accent;
  t.button = t.dark ? a.button_d : a.button;
  t.soft = t.dark ? a.soft_d : a.soft;
  t.out = t.dark ? b.out_d : b.out;
  t.out_line = t.dark ? b.out_d : b.out_line;
  t.chat = t.dark ? c.dark : c.light;
}`;

const mywaConsole = `// MyWhatsapp --console: la misma app, sin abrir la ventana. Los diálogos se cambian por preguntas en la terminal…
confirm = [this](const std::string& q) { return con_yes(q); };
ask_text = [this](const char* q, std::string& io) { return con_ask(q, io); };
choose = [this](const std::vector<std::string>& items) { return con_choose(items); };
form = [this](const std::string& t, std::vector<wa::FormField>& fs, const char* ok) { return con_form(t, fs, ok); };
created();   // como al abrir la ventana: los ajustes, los chats, el puente…
con::start_reader();   // un hilo lee las líneas; la app sigue atendiendo al puente y a la IA
while (!con_quit) {
  std::string l;
  if (!con_read(con_prompt(), l)) break;   // mientras espera: Fl::wait(0.25) y con_watch()
  con_exec(l);
}

// El código QR del puente, con medios bloques: dos filas de módulos por línea.
out += t && b ? "█" : t ? "▀" : b ? "▄" : " ";`;

const mywaAccounts = `// Lo que llega de un puente: el del número que se ve, como siempre; el de otro, se cuenta en su pestaña.
void on_bridge_from(const std::string& id, const std::string& line) {
  int k = account_index(id);
  if (k < 0) return;   // un número quitado (su puente se está cerrando)
  if (k == account) {
    on_bridge(line);
    update_tabs();
    return;
  }
  bool ok = false;
  wa::Json j = wa::parse_json(line, &ok);
  if (!ok) return;
  std::string ev = j["ev"].str();
  Account& a = accounts[(size_t)k];
  if (ev == "msg" && !j["mine"].b && j["chat"].str() != "status@broadcast") a.unread++;
  else if (ev == "ready") a.linked = true;
  else if (ev == "logged_out" || ev == "exit") a.linked = false;
  update_tabs();
}`;

const psKey = `// La clave compuesta: SHA-256 de la contraseña y, si hay, de la clave del archivo de clave.
Bytes composite_key(const std::string& password, const Bytes& keyfile_key) {
  Bytes parts = sha256(bytes(password));
  if (!keyfile_key.empty()) parts.insert(parts.end(), keyfile_key.begin(), keyfile_key.end());
  Bytes k = sha256(parts);
  wipe(parts);
  return k;
}
Bytes transform_key(const Kdf& kdf, const Bytes& composite) {
  if (kdf.type == K_AESKDF) {
    Aes256 a(kdf.salt.data());
    Bytes k = composite;
    for (uint64_t r = 0; r < kdf.iterations; r++) {
      a.encrypt(k.data(), k.data());
      a.encrypt(k.data() + 16, k.data() + 16);
    }
    Bytes out = sha256(k);
    wipe(k);
    return out;
  }
  return argon2(kdf.type == K_ARGON2ID ? ARGON2_ID : ARGON2_D, composite, kdf.salt, (uint32_t)kdf.iterations,
                (uint32_t)std::min<uint64_t>(kdf.memory / 1024, 0xffffffffu), kdf.parallelism, 32, Bytes(), Bytes(), kdf.version);
}`;

const psArgon = `// G(X, Y): out = P(X ^ Y) ^ X ^ Y (y, si «xor_out», también ^ out).
void fill_block(const Block& x, const Block& y, Block& out, bool xor_out) {
  Block r, tmp;
  for (int i = 0; i < 128; i++) r.v[i] = x.v[i] ^ y.v[i];
  tmp = r;
  if (xor_out)
    for (int i = 0; i < 128; i++) tmp.v[i] ^= out.v[i];
  uint64_t* v = r.v;
  for (int i = 0; i < 8; i++) {
    int b = 16 * i;
    perm(v, b, b + 1, b + 2, b + 3, b + 4, b + 5, b + 6, b + 7, b + 8, b + 9, b + 10, b + 11, b + 12, b + 13, b + 14, b + 15);
  }
  for (int i = 0; i < 8; i++) {
    int b = 2 * i;
    perm(v, b, b + 1, b + 16, b + 17, b + 32, b + 33, b + 48, b + 49, b + 64, b + 65, b + 80, b + 81, b + 96, b + 97, b + 112, b + 113);
  }
  for (int i = 0; i < 128; i++) out.v[i] = tmp.v[i] ^ r.v[i];
}`;

const psBlocks = `// Bloques de 1 MiB con su HMAC; al final, uno vacío.
size_t p = 0;
for (uint64_t index = 0;; index++) {
  size_t sz = std::min<size_t>(1 << 20, enc.size() - p);
  Bytes msg;
  add64(msg, index);
  add32(msg, (uint32_t)sz);
  msg.insert(msg.end(), enc.begin() + (long)p, enc.begin() + (long)(p + sz));
  Bytes mac = hmac_sha256(block_key(index), msg);
  out.insert(out.end(), mac.begin(), mac.end());
  add32(out, (uint32_t)sz);
  out.insert(out.end(), enc.begin() + (long)p, enc.begin() + (long)(p + sz));
  p += sz;
  if (sz == 0) break;
}`;

const psProtect = `// Los valores protegidos (las contraseñas) van cifrados dentro del XML con un flujo aparte.
struct InnerStream {
  std::unique_ptr<ChaCha20> chacha;
  std::unique_ptr<Salsa20> salsa;
  InnerStream(uint32_t id, const Bytes& key) {
    if (id == 3) {
      Bytes h = sha512(key);
      chacha.reset(new ChaCha20(h.data(), h.data() + 32));
      wipe(h);
    } else if (id == 2) {
      Bytes h = sha256(key);
      static const uint8_t nonce[8] = {0xE8, 0x30, 0x09, 0x4B, 0x97, 0x20, 0x5D, 0x2A};
      salsa.reset(new Salsa20(h.data(), nonce));
      wipe(h);
    }
  }
  bool ok() const { return chacha || salsa; }
  void apply(Bytes& b) {
    if (chacha) chacha->apply(b.data(), b.size());
    else if (salsa) salsa->apply(b.data(), b.size());
  }
};
void unprotect(Node* n, InnerStream& st) {
  if (n->attr("Protected") == "True") {
    Bytes b = unb64(n->text);
    st.apply(b);
    n->text.assign(b.begin(), b.end());
    wipe(b);
  }
  for (auto& k : n->kids) unprotect(k.get(), st);
}`;

const psTest = `// Las bases de datos de KeePassXC y de pykeepass.
Database db;
std::string err;
bool ok3 = open_kdbx(unb64(FIXTURE_3), composite_key("prueba123", Bytes()), db, err);
Node* root = ok3 ? root_group(db) : nullptr;
Node* banco = root && !entries(root).empty() ? entries(root)[0] : nullptr;
chk(ok3 && db.major == 3 && db.kdf.type == K_AESKDF && banco && field(banco, "Title") == "Banco" && field(banco, "Password") == "Clave-Del-Banco-99" &&
        db.binaries.size() == 1 && db.binaries[0] == bytes("hola adjunto\\n") && field(entries(groups(root)[0])[0], "Password") == "ñandú€",
    "abrir una base de datos de KeePassXC (KDBX 3.1, AES-KDF, Salsa20)");`;

const psLock = `// Bloquear: se borra de la memoria todo lo descifrado y la clave.
void lock_now(bool keep_file) {
  if (unlocked && db.xml) db.xml->wipe_all();
  db = kp::Database();
  kp::wipe(master_key);
  unlocked = false;
  dirty = false;
  cur_group = nullptr;
  view->list.clear();
  view->rows.clear();
  view->selected = -1;
  view->show_password = false;
  view->auditing = false;
  search.clear();
  Search->value("");
  if (clip_until > 0) {
    copy("");
    clip_until = 0;
  }
  view->mode = keep_file && !path.empty() ? kp::M_LOCKED : kp::M_WELCOME;
  refresh();
}`;

const mlCourse = `# El programa de A1 a B1, en orden. Los títulos van en el idioma que ya se habla.
CURRICULUM = {
    "en": [
        (0, G, "Saludos", "👋",
         r"\\b(hello|hi|hey|good (morning|afternoon|evening|night)|goodbye|bye|how are you|welcome)\\b", None, 32),
        (0, G, "Por favor y gracias", "🙏",
         r"\\b(thanks|thank you|sorry|excuse me|you're welcome)\\b|^please\\b|, please\\b", None, 32),
        (0, G, "Presentarse", "🙋",
         r"\\b(my name|your name|i'm from|are you from|nice to meet|how old)\\b", None, 32),
        (0, G, "El verbo to be: I am, you are", "🧍",
         r"^(i am|i'm|you are|you're|he is|he's|she is|it is|we are|they are)\\b",
         r"\\b(not|n't)\\b|\\?|\\b(am|is|are) \\w+ing\\b", 40),
        (0, G, "To be: frases negativas", "🚫", r"\\b(am not|'m not|isn't|aren't)\\b", r"\\?", 36),
        (0, G, "To be: preguntas", "❓", r"^(am|is|are) [a-z' ]+\\?$", None, 36),
        (0, "t:numbers", None, None, None, None, 32),   # los temas de vocabulario
        (0, "t:colors", None, None, None, None, 28),
        (0, "t:family", None, None, None, None, 36),
        # … el presente, can, there is, la ropa; en A2 el pasado y el futuro; en B1 los condicionales…
    ],
}

# Cada tema, con sus frases: una a una, las que traen las palabras nuevas justas
# (una en A1, dos en A2, tres en B1), sin repetir mucho lo mismo, de las más usadas y cortas.
while pool and len(picked) < n:
    best = min(pool, key=lambda t: (abs(len(vocab[t] - known) - ideal) + uses[key_of[t]] // 3 + named[t],
                                    top[t] // 300, abs(len(t.split()) - good), zlib.crc32(t.encode())))
    pool.remove(best)
    uses[key_of[best]] += 1
    picked.append(best)
    known |= vocab[best]`;

const mlInstall = `// Instalar un idioma del catálogo: su paquete queda en la carpeta «paquetes».
bool install(const std::string& target) {
  std::string src = ml::ui_lang();
  if (!ml::in_catalog(target, src)) return false;
  ml::Pack p = ml::build_pack(target, src);
  for (const auto& q : packs)
    if (q.id == p.id) return true;
  if (!demo) {
    fl_make_path(ml::packs_dir().c_str());
    if (!ml::write_file(ml::packs_dir() + "/" + p.id + ".json", ml::pack_json(p))) return false;
  }
  packs.push_back(p);
  return true;
}`;

const mlLesson = `// Una lección: diez juegos con las frases nuevas de esa parte de la unidad y alguna de repaso.
std::vector<Exercise> make_lesson(const Pack& p, int u, int k, bool tts, unsigned seed) {
  std::mt19937 rng(seed);
  int n = (int)p.units[(size_t)u].items.size();
  int a = k * n / LESSONS, b = (k + 1) * n / LESSONS;
  std::vector<std::pair<int, int>> focus;
  for (int i = a; i < b; i++) focus.push_back({u, i});
  std::vector<std::pair<int, int>> review;
  for (int i = 0; i < a; i++) review.push_back({u, i});
  if (review.empty() && u > 0)
    for (int i = 0; i < (int)p.units[(size_t)u - 1].items.size(); i++) review.push_back({u - 1, i});
  std::shuffle(review.begin(), review.end(), rng);
  for (size_t i = 0; i < review.size() && i < 2; i++) focus.push_back(review[i]);
  static const Kind pattern[LESSONS][10] = {
      {K_CHOOSE, K_CHOOSE, K_BUILD, K_MATCH, K_CHOOSE_REV, K_BUILD, K_CHOOSE, K_BUILD, K_LISTEN, K_BUILD},
      {K_BUILD, K_CHOOSE, K_MATCH, K_BUILD, K_CHOOSE_REV, K_LISTEN, K_TYPE, K_BUILD, K_TYPE, K_BUILD},
      {K_BUILD, K_TYPE, K_MATCH, K_LISTEN, K_TYPE, K_BUILD, K_CHOOSE_REV, K_TYPE, K_LISTEN, K_TYPE}};
  std::vector<Exercise> out;
  size_t next = 0;
  for (Kind kind : pattern[std::max(0, std::min(LESSONS - 1, k))]) {
    auto f = focus[next++ % focus.size()];
    if (kind == K_MATCH) f = {u, a};
    out.push_back(make_exercise(kind, p, f.first, f.second, tts, rng));
  }
  return out;
}`;

const mlCheck = `Check check_text(const std::string& typed, const std::vector<std::string>& ok) {
  Check r;
  if (ok.empty()) return r;
  r.best = ok[0];
  std::string t = norm(typed, false), tf = norm(typed, true);
  if (t.empty()) return r;
  for (const auto& a : ok)
    if (norm(a, false) == t) return {V_OK, a};
  for (const auto& a : ok)
    if (norm(a, true) == tf) return {V_ACCENT, a};
  int best = 1 << 30;
  std::vector<uint32_t> T = cps(tf);
  for (const auto& a : ok) {
    int d = levenshtein(cps(norm(a, true)), T);
    if (d < best) {
      best = d;
      r.best = a;
    }
  }
  size_t len = cps(norm(r.best, true)).size();
  int allow = len >= 16 ? 2 : len >= 5 ? 1 : 0;
  r.v = best <= allow ? V_TYPO : V_WRONG;
  return r;
}`;

const mlRemember = `// Recordar una frase: bien, sube y se repasa más tarde; mal, baja y se repasa ya.
void remember(Progress& p, int u, int i, bool ok, long long today) {
  auto& m = p.mem[mem_key(u, i)];
  int s = ok ? std::min(6, m.first + 1) : std::max(0, m.first - 2);
  m = {s, today + (ok ? INTERVALS[s] : 0)};
}
void add_xp(Stats& s, int xp, long long today) {
  if (s.xp_day != today) {
    s.xp_today = 0;
    s.xp_day = today;
  }
  s.xp_today += xp;
  if (s.last_day == today - 1) s.streak++;
  else if (s.last_day != today) s.streak = 1;
  s.last_day = today;
  if (std::find(s.days.begin(), s.days.end(), today) == s.days.end()) s.days.push_back(today);
  while (s.days.size() > 60) s.days.erase(s.days.begin());
}`;

const mlSpeak = `void speak(const std::string& text, const std::string& lang, bool slow) {
#ifdef __APPLE__
  static std::atomic<int> last{0};
  int prev = last.exchange(0);
  if (prev > 0) kill((pid_t)prev, SIGTERM);   // la anterior se calla
  std::vector<std::string> args = {"/usr/bin/say"};
  std::string v = voice_for(lang);
  if (!v.empty()) {
    args.push_back("-v");
    args.push_back(v);
  }
  if (slow) {
    args.push_back("-r");
    args.push_back("115");
  }
  args.push_back(text);
  std::vector<char*> argv;
  for (auto& a : args) argv.push_back(&a[0]);
  argv.push_back(nullptr);
  pid_t pid = 0;
  if (posix_spawn(&pid, "/usr/bin/say", nullptr, nullptr, argv.data(), environ) == 0) {
    last = (int)pid;
    std::thread([pid] {
      int st = 0;
      waitpid(pid, &st, 0);
      int expected = (int)pid;
      last.compare_exchange_strong(expected, 0);   // ya terminó: no se le manda nada más
    }).detach();
  }
#else
  (void)text;
  (void)lang;
  (void)slow;
#endif
}`;

const mywaTranslate = `// Lo recibido: una tanda de mensajes a la IA, que devuelve JSON con el idioma
// y una traducción por mensaje; se guardan y no se vuelven a pedir.
std::thread([s, jid, sys, usr, keys, n] {
  wa::AiText r = wa::ai_ask(s, sys, usr);
  auto* d = new TransDone{jid, "", r.error, keys, {}};
  if (d->error.empty() && !wa::parse_translation(r.text, n, d->language, d->items)) d->error = tx::ERR_AI_ANSWER;
  Fl::awake(trans_done, d);
}).detach();

// La bandera y la hora del país, por el prefijo del teléfono.
for (const Country* k : chat_countries(*chat)) {
  std::string tm = time_in(k->tz, t_now);
  sub += "   ·   " + flag_of(k->iso) + (tm.empty() ? "" : " " + fmt(tx::LOCAL_TIME, {tm}));
}`;

// ---- Uso de Claude Code (C++): fragmentos de Form1.cpp
const ccLite = `bool parse_log_line(const char* b, const char* e, LogMsg& m) {
  Lite j(b, e);
  double cc = 0, c5 = -1, c1 = -1;
  bool ok = j.object([&](const std::string& k) {
    if (k == "type") return j.str(&m.type);
    if (k == "timestamp") return j.str(&m.ts);
    if (k == "sessionId") return j.str(&m.session);
    if (k == "requestId") return j.str(&m.request);
    if (k == "cwd") return j.str(&m.cwd);
    if (k != "message") return false;
    return j.object([&](const std::string& mk) {
      if (mk == "id") return j.str(&m.id);
      if (mk == "model") return j.str(&m.model);
      if (mk != "usage") return false;
      m.usage = true;
      return j.object([&](const std::string& uk) {
        if (uk == "input_tokens") return j.number(&m.t.in);
        if (uk == "output_tokens") return j.number(&m.t.out);
        if (uk == "cache_read_input_tokens") return j.number(&m.t.cr);
        if (uk == "cache_creation_input_tokens") return j.number(&cc);
        if (uk == "speed") return j.str(&m.speed);
        if (uk != "cache_creation") return false;
        return j.object([&](const std::string& ck) {
          if (ck == "ephemeral_5m_input_tokens") return j.number(&c5);
          if (ck == "ephemeral_1h_input_tokens") return j.number(&c1);
          return false;
        });
      });
    });
  });
  if (!ok) return false;
  if (c5 < 0 && c1 < 0) m.t.w5 = cc;
  else {
    m.t.w1 = std::max(0.0, c1);
    m.t.w5 = c5 >= 0 ? c5 : std::max(0.0, cc - m.t.w1);
  }
  return true;
}`;

const ccScan = `void count_line(const char* b, const char* e, const std::string& folder, LocalCache& c, ScanStats& st) {
  std::string_view sv(b, (size_t)(e - b));
  if (sv.find("\"usage\"") == std::string_view::npos || sv.find("\"assistant\"") == std::string_view::npos) return;
  LogMsg m;
  if (!parse_log_line(b, e, m) || m.type != "assistant" || !m.usage) return;
  if (!starts(m.model, "claude")) return;   // «<synthetic>»: avisos de Claude Code, sin coste
  long long t = parse_iso(m.ts);
  if (t < 0) return;
  if (!m.id.empty() && !c.seen.insert(hash64("m:" + m.id + ":" + m.request)).second) return;
  int day = local_day(t);
  Agg a;
  a.t = m.t;
  a.cost = cost_of(m.model, m.t, m.speed == "fast");
  a.msgs = 1;
  if (!m.session.empty() && c.seen.insert(hash64("s:" + m.session + ":" + std::to_string(day))).second) a.sessions = 1;
  c.rows[{day, m.model, project_name(m.cwd, folder)}].add(a);
  c.msgs++;
  st.msgs++;
}`;

const ccPrice = `Price price_of(const std::string& model, double prompt_tokens = 0) {
  std::string m = lower(model);
  auto is = [&](const char* k) { return m.find(k) != std::string::npos; };
  if (is("fable-5-2") || is("mythos-5-2")) return {8, 10, 16, 0.20, 40};
  if (is("fable-5-1") || is("mythos-5-1")) return {10, 12.5, 20, 0.25, 50};
  if (is("fable") || is("mythos")) return {10, 12.5, 20, 1, 50};
  if (is("opus-5-5")) return {4, 5, 8, 0.20, 20};
  if (is("opus-4-1") || is("opus-4-0") || is("opus-4-2025") || m == "claude-opus-4" || is("3-opus"))
    return {15, 18.75, 30, 1.5, 75};
  if (is("opus")) return {5, 6.25, 10, 0.5, 25};   // Opus 5, 4.8, 4.7, 4.6 y 4.5
  if (is("sonnet-5-5")) return {2, 2.5, 4, 0.10, 10};
  if (is("sonnet-5")) return {2, 2.5, 4, 0.20, 10};
  if (is("sonnet")) return {3, 3.75, 6, 0.30, 15};
  if (is("haiku-5-5")) {
    if (prompt_tokens > 100000) return {0.5, 0.625, 1, 0.05, 2.5};
    return {0.10, 0.125, 0.20, 0.01, 0.50};
  }
  if (is("haiku-4-5")) return {1, 1.25, 2, 0.10, 5};
  if (is("haiku-3-5") || is("3-5-haiku")) return {0.8, 1, 1.6, 0.08, 4};
  if (is("haiku")) return {0.25, 0.3, 0.5, 0.03, 1.25};
  return {3, 3.75, 6, 0.30, 15};
}`;

const ccApi = `bool fetch_day(const std::string& key, int day, Rows& rows, std::string& err, int& code) {
  std::vector<std::string> hdr = {"x-api-key: " + trim(key), std::string("anthropic-version: ") + API_VERSION,
                                  "Accept: application/json"};
  std::string page;
  for (int k = 0; k < 50; k++) {
    std::string url = api_base() + "/v1/organizations/usage_report/claude_code?starting_at=" + iso_day(day) + "&limit=1000";
    if (!page.empty()) url += "&page=" + url_encode(page);
    Http h = http_get(url, hdr);
    code = h.code;
    if (h.code != 200) {
      err = api_error(h);
      return false;
    }
    bool more = false;
    std::string next;
    if (!parse_report(h.body, rows, next, more)) {
      err = tx::ERR_BAD_ANSWER;
      return false;
    }
    if (!more || next.empty()) return true;
    page = next;
  }
  return true;
}`;

const ccHeat = `    int start = today - weekday(today) - (cols - 1) * 7;
    std::vector<double> vals;
    double sum = 0;
    int active = 0;
    for (int d = start; d <= today; d++) {
      Agg a = day_agg(d);
      double v = ::cu::metric(a, metric);
      vals.push_back(v);
      sum += v;
      if (a.active()) active++;
    }
    auto q = quartiles(vals);
    // …
    for (int c = 0; c < cols; c++)
      for (int r = 0; r < 7; r++) {
        int d = start + c * 7 + r;
        if (d > today) break;
        int cx = gx + c * step, cy = gy + r * step;
        fl_color(rgb(HEAT[level(::cu::metric(day_agg(d), metric), q)]));
        fl_rounded_rectf(cx, cy, cell, cell, 3);
        if (d == selected) {
          fl_color(rgb(0x1f2937));
          fl_line_style(FL_SOLID, 2);
          fl_rounded_rect(cx - 1, cy - 1, cell + 2, cell + 2, 3);
          fl_line_style(0);
        }
        hits.push_back({cx - 1, cy - 1, step, step, d});
      }`;

const ccBar = `std::string bar_title(const Rows& rows, int today, int m) {
  double v = metric(total(rows, today, today), m);
  if (m == M_TOKENS) return " " + tokens(v);
  if (m == M_SESSIONS) return " " + num(v, 0);
  return " " + money(v);
}

  void to_bar() {
    if (!bar::available()) { iconize(); return; }
    if (in_bar) return;
    save_settings();
    in_bar = true;
    hide();
    bar::dock(false);
    refresh();
    // Sin ventanas, Fl::run terminaría: aquí sigue la app (como un diálogo).
    while (in_bar && !quitting) Fl::wait(1e20);
    if (quitting) quit_now();
  }`;

// ---- Plan de viaje (Pascal): fragmentos de Form1.pas
const trClaude = `    P.Executable := Exe;
    P.Parameters.Add('-p');
    P.Parameters.Add('--output-format');
    P.Parameters.Add('json');
    P.Parameters.Add('--no-session-persistence');
    P.Parameters.Add('--tools=');   // sin herramientas: solo escribe el plan
    P.Parameters.Add('--json-schema');
    P.Parameters.Add(SCHEMA);
    P.Options := [poUsePipes];
    P.ShowWindow := swoHide;`;

const trParse = `function ParseClaude(const Output: string; out P: TPlan; out Err: string): Boolean;
var
  D, S: TJSONData;
  O: TJSONObject;
begin
  P := Default(TPlan);
  Err := '';
  Result := False;
  try
    D := GetJSON(Output);
  except
    Err := tx_ERR_ANSWER;
    Exit;
  end;
  try
    if not (D is TJSONObject) then begin Err := tx_ERR_ANSWER; Exit; end;
    O := TJSONObject(D);
    if O.Get('is_error', False) then
    begin
      Err := Fmt(tx_ERR_CLAUDE, [Str(O, 'result')]);
      Exit;
    end;
    S := O.Find('structured_output');
    if S is TJSONObject then Result := ParsePlan(TJSONObject(S), P)
    else Result := ParsePlanText(Str(O, 'result'), P);
    if not Result then Err := tx_ERR_ANSWER;
  finally
    D.Free;
  end;
end;`;

const trFit = `procedure RenderPoster(Cv: TCanvas; const P: TPlan);
var
  Level: Integer;
  Sc: Double;
begin
  for Level := 0 to 2 do
  begin
    Sc := 1;
    while (Sc > 0.79) and (DrawPoster(Cv, P, Level, Sc, False) > PH - 170) do Sc := Sc - 0.04;
    if DrawPoster(Cv, P, Level, Sc, False) <= PH - 170 then
    begin
      DrawPoster(Cv, P, Level, Sc, True);
      Exit;
    end;
  end;
  Sc := 0.8;
  while (Sc > 0.5) and (DrawPoster(Cv, P, 2, Sc, False) > PH - 170) do Sc := Sc - 0.04;
  DrawPoster(Cv, P, 2, Sc, True);
end;`;

const trPdf = `    Doc.Options := [poUseRawJPEG];   // el origen, abajo a la izquierda: la imagen ocupa la página entera
    Doc.DefaultPaperType := ptA4;
    Doc.DefaultUnitOfMeasure := uomMillimeters;
    Doc.Infos.Title := P.Title;
    Doc.Infos.Producer := 'DMarlon Studio';
    Doc.StartDocument;
    Sec := Doc.Sections.AddSection;
    for i := 0 to PageCount(P) - 1 do
    begin
      B := NewBitmap(AW, AH);
      J := TJPEGImage.Create;
      try
        RenderPage(B.Canvas, P, i);
        J.CompressionQuality := 88;
        J.Assign(B);
        Tmp := GetTempDir + 'dms-viaje-' + IntToStr(GetProcessID) + '-' + IntToStr(i) + '.jpg';
        J.SaveToFile(Tmp);
      finally
        J.Free;
        B.Free;
      end;
      ix := Doc.Images.AddFromFile(Tmp, False);
      DeleteFile(Tmp);
      Pg := Doc.Pages.AddPage;
      Sec.AddPage(Pg);
      Pg.DrawImage(0, 0, 210.0, 297.0, ix);
    end;`;

// ---- Mesa de radio (C++): fragmentos de Form1.cpp
const rdIcy = `Icy parse_icy(const std::string& data) {
  Icy r;
  size_t pos = 0;
  std::string block;
  // Las cabeceras (puede haber varias si hubo redirecciones): la última manda.
  while (pos < data.size() && (data.compare(pos, 5, "HTTP/") == 0 || data.compare(pos, 4, "ICY ") == 0)) {
    size_t e = data.find("\r\n\r\n", pos);
    if (e == std::string::npos) return r;
    block = data.substr(pos, e - pos);
    pos = e + 4;
  }
  if (block.empty()) return r;
  r.name = header_value(block, "icy-name");
  r.metaint = std::atoi(header_value(block, "icy-metaint").c_str());
  if (r.metaint <= 0 || pos + (size_t)r.metaint >= data.size()) return r;
  size_t m = pos + (size_t)r.metaint;
  size_t len = (unsigned char)data[m] * 16u;
  std::string meta = data.substr(m + 1, std::min(len, data.size() - m - 1));
  size_t a = meta.find("StreamTitle='");
  if (a != std::string::npos) {
    a += 13;
    size_t b = meta.find("';", a);
    r.title = trim(meta.substr(a, b == std::string::npos ? std::string::npos : b - a));
    r.ok = true;
  }
  return r;
}`;

const rdPlayer = `  void open(const std::string& url) {
    close();
    url_ = url;
#ifdef __APPLE__
    if (av_ready()) {
      id u = msg(cls("NSURL"), "URLWithString:", nsstr(url));
      if (u) p_ = msg(msg(cls("AVPlayer"), "alloc"), "initWithURL:", u);
      if (p_) {
        msg<void, float>(p_, "setVolume:", (float)vol_);
        msg<void>(p_, "play");
      }
      return;
    }
#endif
    restart();
  }`;

const rdFade = `  void step(double dt) {
    double rate = m.fade > 0 ? dt / m.fade : 1.0;
    for (int i = 0; i < rd::CH_N; i++) {
      double t = rd::target_gain(m, i);
      double& g = m.gain[i];
      g = g < t ? std::min(t, g + rate) : std::max(t, g - rate);
      if (live) {
        players[i]->volume(g);
        players[i]->tick();
      }
    }
    for (auto it = dying.begin(); it != dying.end();) {
      it->second -= rate;
      if (it->second <= 0) {
        it->first->close();
        it = dying.erase(it);
      } else {
        it->first->volume(it->second);
        ++it;
      }
    }
  }`;

const rdSearch = `std::string search_url(const std::string& tag, const std::string& name, const std::string& country) {
  std::string u = api_base() + "/json/stations/search?order=votes&reverse=true&limit=60&hidebroken=true";
  if (!tag.empty()) u += "&tag=" + url_encode(tag);
  if (!name.empty()) u += "&name=" + url_encode(name);
  if (!country.empty()) u += "&countrycode=" + url_encode(country);
  return u;
}`;

// ---- Bloques Neón (C++): fragmentos de Form1.cpp
const nbBag = `  void bag_fill() {
    while (queue.size() < 7) {
      int bag[PIECES] = {0, 1, 2, 3, 4, 5, 6};
      for (int i = PIECES - 1; i > 0; i--) std::swap(bag[i], bag[rnd() % (uint32_t)(i + 1)]);
      for (int k : bag) queue.push_back(k);
    }
  }`;

const nbRotate = `  bool rotate(int dir) {
    if (over || paused || cur.kind == 1) return false;
    static const Cell KICKS[] = {{0, 0}, {-1, 0}, {1, 0}, {0, -1}, {-2, 0}, {2, 0}, {-1, -1}, {1, -1}};
    Piece p = cur;
    p.rot = (p.rot + dir + 4) % 4;
    for (const Cell& k : KICKS) {
      Piece q = p;
      q.x += k.x;
      q.y += k.y;
      if (fits(q)) {
        cur = q;
        touch();
        return true;
      }
    }
    return false;
  }`;

const nbLock = `    c.lines = (int)c.rows.size();
    if (c.lines > 0) {
      static const int BASE[5] = {0, 100, 300, 500, 800};
      combo++;
      int pts = BASE[c.lines] * level;
      if (c.lines == 4 && last_quad) {
        pts = pts * 3 / 2;   // dos de cuatro seguidas: la mitad más
        c.b2b = true;
      }
      last_quad = c.lines == 4;
      pts += 50 * combo * level;
      c.points = pts;
      c.combo = combo;
      score += pts;
      int before = level;
      lines += c.lines;
      level = std::max(start_level, 1 + lines / 10);
      c.level_up = level > before;
    } else {
      combo = -1;
    }`;

const nbKeys = `  void frame(double dt) {
    arena->now += dt;
    arena->advance(dt);
    if (arena->mode == 1 && !game.paused && !game.over) {
      if (held) {
        das_t += dt;
        while (das_t > 0.17) {   // tras 0,17 s, una columna cada 0,05 s
          if (!game.shift(held)) break;
          das_t -= 0.05;
        }
      }
      if (soft) {
        soft_t += dt;
        while (soft_t > 0.04) {
          soft_t -= 0.04;
          game.soft_drop();
        }
      }
      cleared(game.step(dt));
      if (game.over) finished();
    }
    arena->redraw();
  }`;

// ---- 20pdf (Python): fragmentos de app.py
const p20Redact = `def redact(files, outdir, opts, progress=None):
    """Censurar de verdad: las páginas tocadas se vuelven imagen con los
    recuadros en negro, así lo de debajo desaparece del archivo."""
    src = files[0]
    password = opts.get("password", "")
    reader = open_reader(src, password)
    boxes = {}
    for b in opts.get("boxes", []):
        boxes.setdefault(b["page"], []).append((b["x0"], b["y0"], b["x1"], b["y1"]))
    for n, bs in find_text_boxes(src, opts.get("terms", []), password).items():
        boxes.setdefault(n, []).extend(bs)
    if not boxes:
        raise ValueError(T("NO_REDACTIONS"))
    dpi = int(opts.get("dpi", 200))
    writer = PdfWriter()
    for n, page in enumerate(reader.pages):
        if n not in boxes:
            writer.add_page(page)
            continue
        w, h = page_size(page)
        img = render(src, n, dpi / 72.0, password).convert("RGB")
        d = ImageDraw.Draw(img)
        sx, sy = img.width / w, img.height / h
        for (x0, y0, x1, y1) in boxes[n]:
            d.rectangle([x0 * sx, (h - y1) * sy, x1 * sx, (h - y0) * sy], fill=(0, 0, 0))
        buf = io.BytesIO()
        img.save(buf, "JPEG", quality=88)
        buf.seek(0)
        writer.add_page(overlay_page(w, h, lambda c: c.drawImage(ImageReader(buf), 0, 0, w, h)))
    writer.add_metadata({"/Producer": "20pdf"})
    out = free_path(os.path.join(outdir, stem(src) + T("SUFFIX_REDACT") + ".pdf"))
    write(writer, out)
    return result([out], T("DONE_REDACT", sum(len(v) for v in boxes.values()), len(boxes)))`;

const p20Sign = `    signer = signers.SimpleSigner.load_pkcs12(p12, passphrase=None)
    src = files[0]
    page = int(opts.get("page", 0))
    box = opts.get("box") or (36, 36, 236, 106)
    style_args = dict(stamp_text=T("SIGN_STAMP"), border_width=1,
                      text_box_style=ph_text.TextBoxStyle(font_size=9))
    if opts.get("drawing") and os.path.exists(opts["drawing"]):
        style_args["background"] = images.PdfImage(opts["drawing"])
        style_args["background_opacity"] = 0.9
    out = free_path(os.path.join(outdir, stem(src) + T("SUFFIX_SIGNED") + ".pdf"))
    with open(src, "rb") as inf:
        w = IncrementalPdfFileWriter(inf)
        field = "Firma%d" % int(time.time())
        fields.append_signature_field(w, sig_field_spec=fields.SigFieldSpec(field, on_page=page, box=tuple(box)))
        meta = signers.PdfSignatureMetadata(field_name=field, reason=opts.get("reason") or None,
                                            location=opts.get("location") or None, name=name)
        pdf_signer = signers.PdfSigner(meta, signer=signer, stamp_style=TextStampStyle(**style_args))
        with open(out, "wb") as outf:
            pdf_signer.sign_pdf(w, output=outf)`;

const p20Ocr = `            def draw(c, w, h, words=words):
                for (text, x, y, bw, bh) in words:
                    size = max(4, bh * h * 0.85)
                    tw = stringWidth(text, "Helvetica", size) or 1
                    t = c.beginText()
                    t.setTextRenderMode(3)   # invisible
                    t.setFont("Helvetica", size)
                    t.setHorizScale(max(10, min(400, bw * w / tw * 100)))
                    t.setTextOrigin(x * w, y * h + bh * h * 0.15)
                    t.textOut(text)
                    c.drawText(t)`;

const p20Stamp = `def stamp(writer_page, w, h, draw):
    """Dibuja encima de una página (con su giro pasado al contenido)."""
    if writer_page.get("/Rotate", 0):
        writer_page.transfer_rotation_to_content()
        w, h = page_size(writer_page)
    ox, oy = float(writer_page.mediabox.left), float(writer_page.mediabox.bottom)
    ov = overlay_page(w + ox, h + oy, lambda c: (c.translate(ox, oy), draw(c, w, h)))
    writer_page.merge_page(ov)`;

// ---- Visor BC3 (C++): fragmentos de Form1.cpp
const bcDecode = `inline std::string decode(const std::string& raw, const std::string& charset) {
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
}`;

const bcPercent = `      if (l.kind == K_PERCENT) {
        // El código antes del % es la máscara: se aplica a las líneas anteriores que empiezan así.
        std::string mask = k.code.substr(0, k.code.find('%'));
        double base = 0;
        for (auto& p : out)
          if (p.code.compare(0, mask.size(), mask) == 0) base += p.amount;
        l.price = base;
        l.amount = round2(base * q);`;

const bcMeasure = `inline void compute(Measure& m) {
  double total = 0, since = 0;
  for (auto& l : m.lines) {
    double v[4] = {0, 0, 0, 0};
    bool present[4];
    for (int k = 0; k < 4; k++) present[k] = num(l.f[k], v[k]);
    l.has = false;
    if (l.type == 1) { l.partial = since; l.has = true; since = 0; continue; }
    if (l.type == 2) { l.partial = total; l.has = true; continue; }
    if (l.type == 3) {
      double r;
      if (eval(l.comment, v, r)) { l.partial = r; l.has = true; }
    } else {
      double r = 1;
      for (int k = 0; k < 4; k++)
        if (present[k]) { r *= v[k]; l.has = true; }
      l.partial = l.has ? r : 0;
    }
    if (l.has) { total += l.partial; since += l.partial; }
  }
  m.computed = total;
}`;

const bcCi = `  // El CI del ~K: ¿va dentro de los precios de las partidas? Se elige lo que cuadra con el archivo.
  const Concept* r = b.get(b.root);
  if (b.ci > 0 && r && r->has_price) {
    b.ci_mode = false;
    b.clear_memo();
    double without = b.total(b.root);
    b.ci_mode = true;
    b.clear_memo();
    double with = b.total(b.root);
    b.ci_mode = std::fabs(with - r->price) < std::fabs(without - r->price);
  }`;

const bcItem = `  int draw_item_content(int render) override {
    int X = label_x(), Y = label_y(), W = label_w() - Fl::scrollbar_size() - 2, H = label_h();
    if (!render) return X + W;
    const Budget* b = budget;
    fl_color(drawbgcolor());
    fl_rectf(X, Y, W, H);
    Fl_Color fg = is_selected() ? FL_WHITE : INK;
    badge(X + 2, Y + (H - 16) / 2, 40, 16, kind);
    int x = X + 50;
    fl_font(FL_HELVETICA_BOLD, 13);
    std::string am = kind == K_PERCENT || !b ? "" : money(amount, b->currency);
    int aw = am.empty() ? 0 : (int)fl_width(am.c_str()) + 14;
    fl_color(fg);
    fl_draw(code.c_str(), x, Y, W, H, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    int cw = (int)fl_width(code.c_str()) + 10;
    const Concept* cc = b ? b->get(code) : nullptr;
    fl_font(kind == K_CHAPTER || kind == K_ROOT ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
    fl_color(is_selected() ? FL_WHITE : kind == K_CHAPTER || kind == K_ROOT ? INK : 0x33415500);
    if (cc) fl_draw(fit(cc->summary, X + W - x - cw - aw).c_str(), x + cw, Y, W, H, FL_ALIGN_LEFT | FL_ALIGN_INSIDE);
    if (!am.empty()) {
      fl_font(kind == K_CHAPTER || kind == K_ROOT ? FL_HELVETICA_BOLD : FL_HELVETICA, 13);
      fl_color(is_selected() ? FL_WHITE : kind == K_CHAPTER || kind == K_ROOT ? ACCENT : MUTED);
      fl_draw(am.c_str(), X, Y, W - 8, H, FL_ALIGN_RIGHT | FL_ALIGN_INSIDE);
    }
    return X + W;
  }`;

// ---- Torre de control (C++): fragmentos de Form1.cpp
const twSettle = `void settle(Session& s, double now) {
  if (!s.open) {
    s.state = ST_CLOSED;
    return;
  }
  const Step* pend = s.pending();
  std::string st = lower(s.status);
  bool waiting_input = has(st, "wait") || has(st, "permission") || has(st, "input") || has(st, "block");
  if (!s.ask.empty() || waiting_input) s.state = ST_ASK;
  else if (s.api_error && st != "busy") s.state = ST_ERROR;
  else if (st == "busy" || (st.empty() && (pend || s.ended < s.turn) && now - s.mtime < 300)) s.state = ST_WORK;
  else if (now - std::max({s.ended, s.last, s.status_t}) > 30 * 60) s.state = ST_IDLE;
  else s.state = ST_WAIT;
  // Al esperar, nada está en marcha (si se interrumpió, quedan pasos sin cerrar).
  if (s.state == ST_WAIT || s.state == ST_IDLE)
    for (auto& x : s.steps)
      if (x.st == 0 && x.name != "Agent" && x.name != "Task") x.st = 1;
}`;

const twScan = `if (registry) {
  for (const auto& name : list_dir(reg)) {
    if (!ends(name, ".json")) continue;
    std::string text;
    Json j;
    if (!read_file(reg + "/" + name, text) || !parse_json(text, j)) continue;
    int pid = (int)j["pid"].num();
    std::string id = j["sessionId"].str();
    if (id.empty() || !pid_alive(pid) || open_ids.count(id)) continue;
    open_ids.insert(id);
    std::string cwd = j["cwd"].str();
    std::string file = find_file(id, cwd);
    Session s;
    if (!file.empty()) {
      Parse& p = parse_of(file, id);
      p.s.open = true;
      p.s.file = file;
      p.s.pid = pid;
      p.s.status = j["status"].str();
      p.s.status_t = j["statusUpdatedAt"].num() / 1000.0;
      p.s.name = j["name"].str();
      if (!cwd.empty()) p.s.cwd = cwd;
      if (p.s.entry.empty()) p.s.entry = j["entrypoint"].str();
      if (p.s.first == 0) p.s.first = j["startedAt"].num() / 1000.0;
      subagents(p.s, now);
      s = fill(p, now);`;

const twRead = `void read_new(const std::string& path, Parse& p) {
  FileInfo fi = stat_of(path);
  if (fi.size < 0) return;
  if (fi.size < p.off) {
    Parse fresh;
    fresh.s.id = p.s.id;
    p = std::move(fresh);
  }
  p.s.mtime = fi.mtime;
  if (fi.size == p.off) return;
  FILE* f = fl_fopen(path.c_str(), "rb");
  if (!f) return;
#ifdef _WIN32
  _fseeki64(f, p.off, SEEK_SET);
#else
  fseeko(f, (off_t)p.off, SEEK_SET);
#endif
  std::vector<char> buf(1 << 20);
  size_t n;
  while ((n = std::fread(buf.data(), 1, buf.size(), f)) > 0) {
    p.off += (long long)n;
    size_t a = 0;
    for (size_t i = 0; i < n; i++) {
      if (buf[i] != '\\n') continue;
      if (p.rest.empty()) {
        if (i - a < (8u << 20)) parse_line(std::string(buf.data() + a, i - a), p);
      } else {
        p.rest.append(buf.data() + a, i - a);
        if (p.rest.size() < (8u << 20)) parse_line(p.rest, p);
        p.rest.clear();
      }
      a = i + 1;
    }
    if (a < n && p.rest.size() < (16u << 20)) p.rest.append(buf.data() + a, n - a);
  }
  std::fclose(f);
}`;

const twTokens = `  // Los tokens, una vez por mensaje (Claude Code escribe un registro por bloque).
  std::string mid = m["id"].str();
  const Json& u = m["usage"];
  if (u.t == Json::OBJ && (mid.empty() || p.msgs.insert(mid).second)) {
    double in = u["input_tokens"].num(), out = u["output_tokens"].num(), cr = u["cache_read_input_tokens"].num(),
           cw = u["cache_creation_input_tokens"].num();
    s.in += in;
    s.out += out;
    s.cr += cr;
    s.cw += cw;
    Price pr = price_of(model.empty() ? s.model : model);
    s.cost += (in * pr.in + cw * pr.cw + cr * pr.cr + out * pr.out) / 1e6;
    if (in + cr + cw > 0) s.ctx = in + cr + cw;
  }`;

const twPost = `if (method != "POST" && method != "PUT") return reply(405, "Method Not Allowed", "{\\"ok\\":false}");
(void)path;
Report r;
std::string err = parse_report(body, r, now_t());
if (!err.empty()) return reply(400, "Bad Request", "{\\"ok\\":false,\\"error\\":" + jq(err) + "}");
{
  std::lock_guard<std::mutex> g(mu);
  put_report(reports, r);
}
if (on_report) on_report(r);
return reply(200, "OK", "{\\"ok\\":true}");`;

const twRobot = `void robot(int cx, int by, unsigned col, int state, double phase) {
  bool work = state == ST_WORK;
  int dy = work ? (int)std::lround(std::sin(phase * 2.4) * 2) : 0;
  int y = by + dy;
  Fl_Color c = state == ST_CLOSED || state == ST_IDLE ? mix(col, BG, 0.55) : rgb(col);
  fl_color(c);
  fl_line(cx, y - 25, cx, y - 21);
  fl_pie(cx - 2, y - 28, 5, 5, 0, 360);
  fl_rounded_rectf(cx - 11, y - 21, 22, 14, 4);
  fl_rectf(cx - 7, y - 6, 14, 5);
  fl_rectf(cx - 6, y - 1, 4, 3);
  fl_rectf(cx + 2, y - 1, 4, 3);
  // Los ojos: abiertos al trabajar, rayas al esperar, cruces con error.
  fl_color(state == ST_ERROR || state == ST_BLOCKED ? rgb(0xffd7d5) : work && std::fmod(phase, 3.2) < 3.0 ? rgb(0xffffff) : rgb(0x1f1f23));
  if (state == ST_ERROR || state == ST_BLOCKED) {
    fl_line(cx - 7, y - 17, cx - 3, y - 13);
    fl_line(cx - 3, y - 17, cx - 7, y - 13);
    fl_line(cx + 3, y - 17, cx + 7, y - 13);
    fl_line(cx + 7, y - 17, cx + 3, y - 13);
  } else if (work || state == ST_ASK || state == ST_DONE) {
    fl_rectf(cx - 7, y - 16, 4, 4);
    fl_rectf(cx + 3, y - 16, 4, 4);
  } else {
    fl_rectf(cx - 7, y - 14, 4, 2);
    fl_rectf(cx + 3, y - 14, 4, 2);
  }
  if (state == ST_ASK) {   // un bocadillo con «?»
    fl_color(rgb(0xf0883e));
    fl_rounded_rectf(cx + 10, y - 38, 16, 14, 4);
    fl_color(rgb(0x18181b));
    fl_font(FL_HELVETICA_BOLD, 11);
    fl_draw("?", cx + 15, y - 27);
  }
}`;

const dsPlan = `  for (const auto& k : keys) {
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
`;

const dsRpc = `Resp rpc(const Server& s, const std::string& method, const std::string& body, const std::string& out_file = "", int max_time = 60,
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
}`;

const dsLink = `// La clave de un enlace de carpeta (fds_<id>_<…>): con ella se llama a las rutas
// del enlace, no a JSON-2, aunque se haya pegado en el campo de la clave API.
bool link_key(const std::string& k) {
  if (!starts(k, "fds_") || k.size() < 40) return false;
  for (char c : k)
    if (!std::isalnum((unsigned char)c) && c != '_' && c != '-') return false;
  return true;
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
}`;

const dsBox = `  const std::vector<Face> faces = {
      {{{0.5, 0.05}, {0.95, 0.27}, {0.5, 0.49}, {0.05, 0.27}}, 0x4ade80},       // la tapa
      {{{0.05, 0.27}, {0.5, 0.49}, {0.5, 0.97}, {0.05, 0.75}}, 0x16a34a},       // el lado izquierdo
      {{{0.5, 0.49}, {0.95, 0.27}, {0.95, 0.75}, {0.5, 0.97}}, 0x166534},       // el derecho
      {{{0.23, 0.182}, {0.32, 0.138}, {0.77, 0.358}, {0.68, 0.402}}, 0xbbf7d0},  // la cinta
      {{{0.68, 0.402}, {0.77, 0.358}, {0.77, 0.6}, {0.68, 0.644}}, 0x86efac},   // y por el lado
  };
`;

const cbSlot = `long long next_slot(long long from, int every, int hour, int wday) {
  struct tm d = local(from);
  d.tm_min = 0;
  d.tm_sec = 0;
  int step = every >= 24 ? 24 : (every < 1 ? 1 : every);
  for (int k = 0; k <= 24 * 8; k++) {
    struct tm c = d;
    c.tm_hour = d.tm_hour + k;
    c.tm_isdst = -1;
    time_t x = std::mktime(&c);
    if ((long long)x <= from) continue;
    struct tm v = local((long long)x);
    if (v.tm_min != 0) continue;
    int dh = ((v.tm_hour - hour) % 24 + 24) % 24;
    if (dh % step != 0) continue;
    if (every == WEEK_H && (v.tm_wday + 6) % 7 != wday) continue;
    return (long long)x;
  }
  return from + 86400;
}`;

const cbCurl = `std::string curl_config(const Req& r) {
  std::string c = "url = " + curl_quote(r.base + r.path) + "\\n";
  if (r.method != "GET") c += "request = " + curl_quote(r.method) + "\\n";
  c += "header = " + curl_quote("Authorization: Bearer " + r.token) + "\\n";
  c += "header = \\"Accept: application/json\\"\\n";
  if (!r.data.empty() || r.method == "POST") c += "data = " + curl_quote(r.data) + "\\n";
  c += "silent\\nshow-error\\nlocation\\nconnect-timeout = 15\\n";
  if (r.max_time > 0) c += "max-time = " + std::to_string(r.max_time) + "\\n";
  else c += "speed-limit = 1\\nspeed-time = 300\\n";   // una descarga parada se corta
  c += "user-agent = \\"DMarlonStudio-CommunityBackups/1.0\\"\\n";
  if (!r.out_file.empty()) c += "output = " + curl_quote(r.out_file) + "\\n";
  c += "write-out = \\"\\\\n%{http_code}\\"\\n";
  return c;
}`;

const cbFresh = `  if (job.fresh) {
    state(B_CREATING, "");
    Req q = base;
    q.method = "POST";
    q.path = "/api/instances/" + std::to_string(id) + "/backup/";
    q.data = std::string("include_filestore=") + (job.fs ? "true" : "false");
    Resp r = http(q);
    if (r.code < 200 || r.code > 299) { state(B_ERROR, http_error(r, true)); return; }
    J j;
    long long task = parse_json(trim(r.body), j) ? j["task_id"].num() : 0;
    if (task <= 0) { state(B_ERROR, tx::E_BAD_ANSWER); return; }
    long long until = now_t() + 4 * 3600;
    int fails = 0;
    sleep_s(3, cancel);
    while (!cancel) {
      Req t = base;
      t.path = "/api/tasks/" + std::to_string(task) + "/";
      Resp a = http(t);
      J tj;
      if (a.code == 200 && parse_json(trim(a.body), tj)) {
        fails = 0;
        std::string st = tj["status"].str();
        if (st == "done") break;
        if (st == "failed") { state(B_ERROR, fmt(tx::E_TASK_FAILED, {task_error(tj)})); return; }
      } else if (a.code == 401 || a.code == 403 || a.code == 404 || ++fails > 30) {
        state(B_ERROR, http_error(a, false));
        return;
      }
      if (now_t() > until) { state(B_ERROR, tx::E_TIMEOUT); return; }
      sleep_s(10, cancel);
    }
    if (cancel) return;
  }`;

const cbDownload = `  std::string part = dest + ".part";
  fl_unlink(part.c_str());
  Ev d;
  d.kind = EV_STATE;
  d.id = id;
  d.state = B_DOWNLOADING;
  d.part = part;
  d.total = b.size;
  post(d);
  Req g = base;
  g.path = "/api/backups/" + std::to_string(b.id) + "/download/";
  g.out_file = part;
  g.max_time = 0;
  Resp gr = http(g);
  if (gr.code != 200) {
    if (gr.code > 0) read_file(part, gr.body, 4096);   // el error del panel quedó en el archivo
    fl_unlink(part.c_str());
    state(B_ERROR, http_error(gr, false));
    return;
  }
  long long got = file_size(part);
  if (got < 0 || (b.size > 0 && got != b.size)) {
    fl_unlink(part.c_str());
    state(B_ERROR, fmt(tx::E_SIZE, {human(got < 0 ? 0 : got), human(b.size)}));
    return;
  }
  fl_unlink(dest.c_str());
  if (fl_rename(part.c_str(), dest.c_str()) != 0) {
    fl_unlink(part.c_str());
    state(B_ERROR, fmt(tx::E_RENAME, {dest}));
    return;
  }
  done.state = B_OK;
  done.size = got;
  post(done);`;

const cbKeep = `std::vector<std::string> prune_got(std::vector<Got>& g, long long now, int days) {
  std::vector<std::string> drop;
  if (days <= 0) return drop;
  std::vector<Got> rest;
  for (size_t i = 0; i < g.size(); i++) {
    bool newest = true;
    for (size_t k = 0; k < g.size(); k++)
      if (k != i && g[k].inst == g[i].inst && (g[k].t > g[i].t || (g[k].t == g[i].t && k > i))) newest = false;
    if (!newest && now - g[i].t > (long long)days * 86400) drop.push_back(g[i].path);
    else rest.push_back(g[i]);
  }
  g = rest;
  return drop;
}`;

const cbTray = `LRESULT CALLBACK proc(HWND h, UINT m, WPARAM w, LPARAM l) {
  Tray& t = tray();
  if (m == WM_TRAY) {
    if (l == WM_LBUTTONUP || l == WM_RBUTTONUP || l == WM_CONTEXTMENU) popup();
    else if (l == WM_LBUTTONDBLCLK && handler()) handler()(cb::tag(cb::A_WINDOW, 0));
    return 0;
  }
  if (m == WM_COMMAND && HIWORD(w) == 0) {
    int tg = (int)LOWORD(w);
    if (tg && handler()) handler()(tg);
    return 0;
  }
  if (t.created_msg && m == t.created_msg) {   // el Explorador se reinició
    add_icon();
    return 0;
  }
  return DefWindowProcW(h, m, w, l);
}`;

const cbSsh = `void backup_ssh(const Job& job, const JobItem& it, const Post& post, const std::atomic<bool>& cancel);
void run_job(const Job& job, const Post& post, const std::atomic<bool>& cancel) {
  for (const auto& it : job.items) {
    if (cancel) break;
    if (it.src > 0) backup_ssh(job, it, post, cancel);
    else backup_one(job, it.id, it.name, post, cancel);
  }
  Ev e;
  e.kind = EV_DONE;
  post(e);
}`;

// ---- Captura y prompt (C++): fragmentos de Form1.cpp
const cpCapture = `pid_t start(int mode, const std::string& file) {
  std::vector<std::string> a = {"/usr/sbin/screencapture"};
  if (mode == AREA) a.push_back("-i");
  else if (mode == WINDOW) a.insert(a.end(), {"-i", "-W"});
  a.push_back(file);
  return cp::spawn(a);
}
bool finished(pid_t pid) {
  int st;
  pid_t r = waitpid(pid, &st, WNOHANG);
  return r == pid || r < 0;
}`;

const cpBar = `bool create() {
  Pool pool;
  id sb = msg(cls("NSStatusBar"), "systemStatusBar");
  if (!sb) return false;
  id it = msg<id, double>(sb, "statusItemWithLength:", -2.0);   // NSSquareStatusItemLength
  if (!it) return false;
  msg(it, "retain");
  item() = it;
  id b = msg(it, "button");
  id img = nullptr;
  if (class_getClassMethod((Class)objc_getClass("NSImage"), sel_registerName("imageWithSystemSymbolName:accessibilityDescription:")))
    img = msg<id, id, id>(cls("NSImage"), "imageWithSystemSymbolName:accessibilityDescription:", str("camera.fill"), str(tx::APP));
  if (b && img) {
    msg<void, BOOL>(img, "setTemplate:", YES);
    msg<void, id>(b, "setImage:", img);
  } else if (b) {
    msg<void, id>(b, "setTitle:", str("◉"));
  }
  if (b) msg<void, id>(b, "setToolTip:", str(tx::APP));
  hotkeys();
  return true;`;

const cpHotkeys = `bool hotkeys() {
  void* h = dlopen("/System/Library/Frameworks/Carbon.framework/Carbon", RTLD_LAZY);
  if (!h) return false;
  typedef void* (*TargetFn)();
  typedef int32_t (*InstallFn)(void*, HandlerFn, unsigned long, const EvType*, void*, void**);
  typedef int32_t (*RegisterFn)(uint32_t, uint32_t, HkId, void*, uint32_t, void**);
  auto app_target = (TargetFn)dlsym(h, "GetApplicationEventTarget");
  auto install = (InstallFn)dlsym(h, "InstallEventHandler");
  auto reg = (RegisterFn)dlsym(h, "RegisterEventHotKey");
  get_param() = (GetParamFn)dlsym(h, "GetEventParameter");
  if (!app_target || !install || !reg || !get_param()) return false;
  void* t = app_target();
  EvType spec{0x6B657962 /* 'keyb' */, 5 /* kEventHotKeyPressed */};
  if (install(t, on_hotkey, 1, &spec, nullptr, nullptr) != 0) return false;
  const uint32_t mods = 0x100 | 0x800 | 0x1000;   // cmd, option, control
  const struct { uint32_t code; int act; } keys[] = {{0x15, A_AREA}, {0x17, A_WINDOW}, {0x14, A_SCREEN}};
  bool ok = true;
  for (const auto& k : keys) {
    void* ref = nullptr;
    ok = reg(k.code, mods, HkId{0x444D4350 /* 'DMCP' */, (uint32_t)k.act}, t, 0, &ref) == 0 && ok;
  }
  return ok;
}`;

const cpMark = `    case T_MARK: {
      std::vector<Pt> dev;
      for (const auto& p : sh.pts) dev.push_back({v.X(p.x), v.Y(p.y)});
      Raster r = raster_stroke(dev, sh.width * 2.2 * v.s, sh.color, 0.38);
      if (!r.px.empty()) {
        Fl_RGB_Image img(r.px.data(), r.w, r.h, 4);
        img.draw(r.x, r.y);
      }
      break;
    }`;

const cpPng = `bool png_chunks(const std::string& d, Png& out) {
  static const char sig[] = "\\x89PNG\\r\\n\\x1a\\n";
  if (d.size() < 33 || d.compare(0, 8, sig, 8) != 0) return false;
  size_t i = 8;
  bool rgb8 = false;
  out = Png{};
  while (i + 12 <= d.size()) {
    unsigned len = be32(d, i);
    std::string type = d.substr(i + 4, 4);
    if (i + 12 + len > d.size()) return false;
    if (type == "IHDR" && len >= 13) {
      out.w = (int)be32(d, i + 8);
      out.h = (int)be32(d, i + 12);
      rgb8 = d[i + 16] == 8 && d[i + 17] == 2 && d[i + 20] == 0;
    } else if (type == "IDAT") {
      out.idat.append(d, i + 8, len);
    } else if (type == "IEND") {
      break;
    }
    i += 12 + len;
  }
  return rgb8 && out.w > 0 && out.h > 0 && !out.idat.empty();
}`;

const cpField = `    if (pdf_image(e.path, tmp, png)) {
      int im = pdf.reserve();
      pdf.set(im, Pdf::stream(" /Type /XObject /Subtype /Image /Width " + std::to_string(png.w) + " /Height " +
                                  std::to_string(png.h) +
                                  " /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode"
                                  " /DecodeParms << /Predictor 15 /Colors 3 /BitsPerComponent 8 /Columns " +
                                  std::to_string(png.w) + " >>",
                              png.idat));
      double k = std::min(aw / png.w, ah / png.h), w = png.w * k, h = png.h * k;
      double x = ax + (aw - w) / 2, y = ay + (ah - h) / 2;
      c += "q " + num(w) + " 0 0 " + num(h) + " " + num(x) + " " + num(y) + " cm /Im0 Do Q\\n";
      c += "0.8 0.8 0.83 RG 0.5 w " + num(x) + " " + num(y) + " " + num(w) + " " + num(h) + " re S\\n";
      xobj = "/Im0 " + ref(im);`;

const cpOverlay = `bool pick(const cp::Img& full, int mode, const std::vector<cp::Box>& wins, cp::Box& out) {
  int X, Y, W, H;
  Fl::screen_xywh(X, Y, W, H, 0);
  Overlay o(full, mode, wins, X, Y, W, H);
  o.set_modal();
  o.show();
  o.take_focus();
  while (o.shown() && !o.done) Fl::wait(0.1);
  o.hide();
  if (o.ok) out = o.result;
  return o.ok;
}`;

// ---- Presupuestos de obra (C++): fragmentos de Form1.cpp
const pbRibbon = String.raw`ribbon->tabs = {
    {tx::R_HOME,
     {{{pb::I_NEW, A_NEW, tx::B_NEW, blue}, {pb::I_OPEN, A_OPEN, tx::B_OPEN, gold}, {pb::I_SAVE, A_SAVE, tx::B_SAVE, blue}},
      {{pb::I_IMPORT, A_IMPORT, tx::B_IMPORT, teal}, {pb::I_EXPORT, A_EXPORT_BC3, tx::B_EXPORT, teal}, {pb::I_XLSX, A_EXPORT_XLSX, tx::B_XLSX, green}},
      {{pb::I_UNDO, A_UNDO, tx::B_UNDO, gray}, {pb::I_REDO, A_REDO, tx::B_REDO, gray}},
      {{pb::I_SAMPLE, A_SAMPLE, tx::B_SAMPLE, orange}}}},
    {tx::R_BUDGET,
     {{{pb::I_CHAPTER, A_CHAPTER, tx::B_CHAPTER, gold}, {pb::I_SUBCHAPTER, A_SUBCHAPTER, tx::B_SUBCHAPTER, gold}, {pb::I_ITEM, A_ITEM, tx::B_ITEM, blue}},
      {{pb::I_DUP, A_DUP, tx::B_DUP, blue}, {pb::I_COPY, A_COPY, tx::B_COPY, blue}, {pb::I_PASTE, A_PASTE, tx::B_PASTE, blue}, {pb::I_DELETE, A_DELETE, tx::B_DELETE, red}},
      …`;

const pbGlyph = String.raw`switch (k) {
  case K_CHAPTER:   // cuatro cuadros verdes
    fl_rectf(x, y, 6, 6); fl_rectf(x + 8, y, 6, 6); fl_rectf(x, y + 8, 6, 6); fl_rectf(x + 8, y + 8, 6, 6);
    break;
  case K_ITEM:      // una lista amarilla
    for (int r = 0; r < 3; r++) { fl_rectf(x, y + r * 5, 4, 4); fl_rectf(x + 5, y + r * 5, 9, 4); }
    break;
  case K_MATERIAL:  // una «m» marrón
    fl_font(FL_TIMES_BOLD_ITALIC, 17);
    fl_draw("m", x - 1, y + 12);
    break;
  …`;

const pbPct = String.raw`if (l.kind == K_PCT) {
  // El código antes del % es la máscara: se aplica a las líneas anteriores
  // que empiezan así, porcentajes incluidos.
  std::string mask = k.code.substr(0, k.code.find('%'));
  double base = 0;
  for (auto& p : out)
    if (p.code.compare(0, mask.size(), mask) == 0) base += p.amount;
  l.price = base;
  l.amount = round2(base * l.qty);
}

// Al leer el BC3: un % con rendimiento 0 lleva el porcentaje en su precio.
for (auto& ch : x.kids)
  if (ch.qty == 0) {
    const Concept* p = b.get(ch.code);
    if (p && p->kind == K_PCT && p->price != 0 && p->kids.empty()) ch.qty = p->price / 100;
  }`;

const pbSqlite = String.raw`bool load() {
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
  …
}`;

const pbYield = String.raw`// La duración por rendimiento: el recurso que más tarda marca la partida.
inline double yield_days(const Budget& b, const std::string& item, double qty, double crew, double& hours) {
  hours = 0;
  double days = 0, h = b.plan.hours > 0 ? b.plan.hours : 8;
  if (crew <= 0) crew = b.plan.crew > 0 ? b.plan.crew : 1;
  for (auto& [code, hr] : work_hours(b, item, qty)) {
    hours = std::max(hours, hr);
    days = std::max(days, std::ceil(hr / (h * crew) - 1e-9));
  }
  return std::max(1.0, days);
}`;

const pbApu = String.raw`// APU: la cantidad de una línea con cuadrilla, por el rendimiento de la partida.
double apu_qty(const std::string& item, const Child& k) const {
  const Concept* x = get(item);
  const Concept* y = get(k.code);
  if (!x || !y || x->rend <= 0 || k.crew <= 0) return k.qty;
  double j = hourly(y->unit) ? plan.hours : 1;   // horas o jornadas
  return k.crew * j / x->rend;
}
// El cierre APU: costo directo, AIU y el IVA sobre la utilidad (o sobre todo).
double a = round2(base * adm / 100), i = round2(base * imp / 100), u = round2(base * uti / 100);
double sub = round2(base + a + i + u), tax = round2((iva_u ? u : sub) * iva / 100);

// El informe en PDF, escrito a mano: Helvetica de las 14 fuentes base, en WinAnsi.
ops += "BT /F2 8 Tf " + f(x) + " " + f(y) + " Td " + pdf_str(to_ansi(text)) + " Tj ET\n";`;

const pbCert = String.raw`// Certificación: cada una guarda lo de su periodo; lo anterior es la suma de las previas.
inline double cert_prev(const Budget& b, size_t k, const std::string& key) {
  double s = 0;
  for (size_t i = 0; i < k && i < b.certs.size(); i++) s += cert_qty(b, i, key);
  return s;
}
// Según el avance: a origen, la cantidad por el % físico de la tarea, menos lo anterior.
double want = r.qty * done / 100 - r.prev;
// El cierre de la certificación: el del presupuesto, la retención y el líquido.
inline std::vector<TRow> cert_closing(const Budget& b, double base) {
  auto r = b.closing(base);
  double sub = r.size() >= 3 ? r[r.size() - 3].v : base, total = r.empty() ? base : r.back().v;
  double ret = round2(sub * b.retention / 100);
  r.push_back({fmt(tx::CT_RETENTION, {pc(b.retention)}), -ret});
  r.push_back({tx::CT_NET, round2(total - ret), true});
  return r;
}`;

const pbLic = String.raw`// La licencia profesional: una clave «BIM30-<datos>.<firma>» firmada con Ed25519.
// La app solo lleva la clave pública: comprueba la firma sin conexión (SHA-512 y la
// aritmética de TweetNaCl, sin librerías) y nadie puede fabricar una clave nueva.
inline License parse(std::string key, const std::string& pk_hex = PUBLIC_KEY, const std::string& today = today_iso()) {
  ...
  std::string data, sig;
  if (!b64url(k.substr(6, dot - 6), data) || !b64url(k.substr(dot + 1), sig)) return l;
  if (pk_hex.size() != 64 || !ed25519_verify(sig, data, from_hex(pk_hex))) return l;
  // «BIM30-1|id|titular|empresa|puestos|caduca|emitida»
  ...
  l.state = (!l.expires.empty() && l.expires < today) ? L_EXPIRED : L_PRO;
  return l;
}

// Sin licencia profesional, el pie de cada página de los informes en PDF lleva la marca.
std::string left = pdf_fit(to_ansi(r.title + "  ·  " + tx::APP +
    (lic::report_mark().empty() ? "" : "  ·  " + lic::report_mark())), false, 7.5, TW * 0.7);
`;

const pbImage = String.raw`// Una foto: PNG, JPEG, BMP o GIF con las clases de FLTK, y derecha según el EXIF de la cámara.
inline bool load_pic(const std::string& raw, Pic& p, std::string& err) {
  ...
  else if (raw.compare(0, 3, "\xFF\xD8\xFF") == 0) { im.reset(new Fl_JPEG_Image("jpeg", d, (int)raw.size())); o = jpeg_orientation(raw); }
  ...
  if (o != 1) p = orient(p, o);   // 6: girada a la derecha, 8: a la izquierda…
  return true;
}

// Guardar en JPEG sin librerías: color a YCbCr, la DCT de cada bloque de 8 × 8,
// cuantizar con las tablas del estándar y Huffman, en zigzag.
for (int i = 0; i < 64; i++) z[i] = (int)std::lround(F[ZZ[i]] / q[ZZ[i]]);
int diff = z[0] - pdc;
wr.bits(dc.code[cat(diff)], dc.len[cat(diff)]);
...

// Las fotos de una partida viajan en BC3 como ~G|concepto|archivo1\archivo2\|
if (!x->pics.empty()) {
  o += "~G|" + field(code) + "|";
  for (auto& g : x->pics) o += field(g) + "\\";
  o += "|\r\n";
}
`;

const pbBook = String.raw`// Un libro de Excel en su pestaña: las celdas guardan lo escrito («in», con las fórmulas
// en inglés y comas, como en el xlsx) y el valor se calcula al pedirlo, con memoria.
struct XCell { std::string in, cached; signed char dp = -1; bool pct = false; };
inline XVal Book::value(int s, int r, int c) const {
  ...
  if (busy.count(key) || busy.size() > 150) return XVal::err("#CIRC!");   // referencia circular
  busy.insert(key);
  XVal v = eval_formula(s, in.substr(1));   // =SUMA(B4:B7) se guardó como =SUM(B4:B7)
  busy.erase(key);
  // «Precisión de pantalla» de Excel: la fórmula vale lo que enseña su formato.
  if (shown_precision && v.t == XV_NUM && cell->dp >= 0) {
    double p = std::pow(10.0, cell->dp + (cell->pct ? 2 : 0));
    v.n = std::round(v.n * p) / p;
  }
  memo[key] = v;
  return v;
}

// La medición vinculada: la línea guarda el archivo, la hoja y las celdas; sus unidades
// son la suma, que se vuelve a calcular al volver a la obra o con «Actualizar vínculos».
pb::MLine nl;
nl.comment = pb::fmt(tx::LINK_COMMENT, {link_src.sheet, link_src.range, link_src.book});
nl.f[0] = pb::plain(link_src.sum, 6);
nl.xfile = link_src.file;  nl.xsheet = link_src.sheet;  nl.xrange = link_src.range;
me.lines.push_back(nl);
B().measured(ch, it);
`;

const pbWord = String.raw`// Un párrafo de vuelta a su XML: lo que se cambió (estilo, lista, alineación) se pone
// en el orden del esquema de Word; el resto del <w:pPr> original se queda tal cual.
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
    np.kids = {XN::el("w:ilvl", " w:val=\"" + std::to_string(p.ilvl) + "\""),
               XN::el("w:numId", " w:val=\"" + std::to_string(p.num_id) + "\"")};
    xn_set(pp, "w:numPr", &np, PPR_ORDER);
  }
  if (p.align >= 0) {
    static const char* jc[] = {"left", "center", "right", "both"};
    XN j = XN::el("w:jc", std::string(" w:val=\"") + jc[p.align] + "\"");
    xn_set(pp, "w:jc", &j, PPR_ORDER);
  }
  if (!pp.kids.empty()) n.kids.push_back(pp);
  // los trozos, con su hipervínculo alrededor (si lo tenían): el texto con su formato,
  // las imágenes y lo demás con su XML de siempre
  // …
  return n;
}
`;
const pbSlides = String.raw`// Cambiar el texto de un cuadro (o de una celda): los párrafos nuevos copian el formato
// del primer trozo del párrafo de antes; <a:bodyPr> y <a:lstStyle> se quedan como estaban.
inline bool ppt_set_text(Pptx& d, int si, int shi, int r, int c, const std::string& text) {
  if (d.kind == 2) return false;                       // un .ppt de 97-2003 no se cambia
  PSlide& s = d.slides[(size_t)si];
  XN* body = ppt_txbody(s, s.shapes[(size_t)shi], r, c);   // <p:txBody> o el <a:txBody> de la celda
  if (!body) return false;
  std::vector<XN> olds, keep;
  for (auto& k : body->kids) {
    if (k.tag == "a:p") olds.push_back(k);
    else if (k.tag == "a:bodyPr" || k.tag == "a:lstStyle") keep.push_back(k);
  }
  body->kids = keep;
  // lines: el texto partido por '\n', un párrafo por línea
  for (size_t k = 0; k < lines.size(); k++) {
    const XN& tp = olds[std::min(k, olds.size() - 1)];   // el párrafo que da el formato
    XN p = XN::el("a:p", tp.at);
    if (const XN* pp = tp.child("a:pPr")) p.kids.push_back(*pp);
    // … un <a:r> con el <a:rPr> de antes y el texto, y el <a:endParaRPr>
    body->kids.push_back(p);
  }
  s.dirty = true;                                      // al guardar, solo se reescribe esta diapositiva
  ppt_build(d, s);                                     // las formas, otra vez, para dibujarlas
  d.version++;
  return true;
}
`;
const pbMcp = String.raw`// Un servidor MCP de este equipo: una petición JSON-RPC por su entrada y la
// respuesta (con el mismo id) por su salida; lo demás que escriba se ignora y
// sus propias peticiones (ping, roots/list) se contestan.
bool request(const std::string& method, const std::string& params, Json& result, std::string& err, int timeout_s) {
  std::lock_guard<std::mutex> rl(req_mu);
  int id = next_id++;
  write_line("{\"jsonrpc\":\"2.0\",\"id\":" + std::to_string(id) + ",\"method\":" + jstr(method) + ",\"params\":" + params + "}");
  while (true) {
    std::string line = wait_line(timeout_s);        // la lee otro hilo
    Json j = parse_json(line, &ok);
    if (!ok) continue;                               // no es MCP
    if (!j["method"].str().empty()) { answer_server(j); continue; }
    if (j["id"].n != id) continue;
    if (j["error"].t == Json::OBJ) { err = j["error"]["message"].str(); return false; }
    result = j["result"];
    return true;
  }
}

// En el chat: si la respuesta pide herramientas («tool_use»), se guardan sus
// bloques tal cual (con el razonamiento), se llaman (con permiso) y sus
// resultados vuelven a la API en otra vuelta, hasta que contesta.
case pb::EV_TOOLS: ai_tools(*d, e.text); break;          // pedir permiso y llamarlas
case pb::EV_TOOLRES: ai_tool_results(*d, e.text); break; // otra vuelta con los resultados
`;
const pbFolder = String.raw`// Una carpeta enlazada: sus archivos por fuera al momento (tipo, tamaño, fecha) y por
// dentro en otro hilo; la ventana recoge lo leído y lo guarda en la caché.
inline std::shared_ptr<DirReader> dir_read_async(std::vector<FileInfo> todo) {
  auto r = std::make_shared<DirReader>();
  std::thread([r, todo]() mutable {
    for (auto& f : todo) {
      if (r->stop) break;
      file_read(f);                          // PDF, Word, PowerPoint, Excel, fotos, texto
      std::lock_guard<std::mutex> g(r->mu);
      r->done.push_back(std::move(f));
    }
    r->finished = true;
  }).detach();
  return r;
}

// De un libro, lo que guardó Excel (sin volver a calcular las fórmulas).
std::string cell = in.empty() ? in : in[0] == '\'' ? in.substr(1) : in[0] == '=' ? c.cached : in;
if (plain_num(cell, num)) f.nums++;

// De una foto, la fecha de la cámara: DateTimeOriginal (0x9003) en el EXIF.
if (tag == 0x8769) exif = t + u32(e + 8);    // IFD0 → el IFD de Exif
if (tag == 0x9003) orig = ascii(e);          // «2026:05:14 10:32:07» → «14/05/2026 10:32»

// Buscar sin mayúsculas ni tildes, con un trozo de alrededor de lo encontrado.
int h = text_find(f.text, query, snippet);
`;
const pbGridEdit = String.raw`// Fl_Table pinta las celdas DESPUÉS de sus hijos: el cuadro de edición quedaba tapado
// por la celda que se está cambiando. Se pinta el último, recortado a la tabla.
void draw() override {
  Fl_Table_Row::draw();
  if (editing && in->visible()) {
    fl_push_clip(tix, tiy, tiw, tih);
    draw_child(*in);
    fl_pop_clip();
  }
}
// Colocar los paneles los esconde y los vuelve a enseñar; al esconder el que tiene
// el foco, FLTK lo da al primer campo de la ventana (el buscador). Se devuelve.
void lay() {
  Fl_Widget* f = Fl::focus();
  lay_panels();
  if (f && f != Fl::focus() && f->window() == this && f->visible_r()) Fl::focus(f);
}
// Dentro de una partida, las mismas columnas: margen de la partida y venta de cada recurso.
r.cells[7] = pb::pct(im);
r.cells[8] = pb::number(pb::round2(l.price * (1 + im / 100)));
r.cells[9] = pb::number(pb::round2(l.amount * (1 + im / 100)));
// La cantidad escrita en la cabecera de abajo: la de la línea que enseña ese panel.
void edit_item_qty(const std::string& v) {
  pb::Line l;
  if (qty_code.empty() || !B().line_in(qty_parent, qty_code, l) || l.measured) return;
  double n = 0;
  if (!pb::user_num(v, n)) { fail(tx::ERR_NUMBER); fill_qty_bar(qty_parent, qty_code); return; }
  pb::Concept* p = B().ptr(qty_parent);           // el capítulo de la línea
  int idx = -1;
  for (size_t i = 0; i < p->kids.size(); i++)
    if (p->kids[i].code == qty_code) { idx = (int)i; break; }
  before();                                        // para deshacer
  p->kids[(size_t)idx].qty = n;
  after(tx::MSG_CHANGED);
}
`;
const pbStart = String.raw`// Al cerrar el último presupuesto no se crea otro: queda la pantalla de inicio.
void close_doc(int i) {
  if (i < 0 || i >= (int)docs.size() || !ask_save(i)) return;
  docs.erase(docs.begin() + i);
  if (docs.empty()) {
    cur = -1;                 // has_doc() es falso: nada lee D() ni B()
    mode = M_BUDGET;
    refresh(true);            // el árbol se vacía y lay() enseña la pantalla de inicio
    return;
  }
  ...
}
// Sin presupuesto, la cinta y los menús solo dejan crear o abrir (y los documentos,
// que no se enlazan a ninguna partida).
bool can(int a) {
  if (!has_doc()) {
    switch (a) {
      case A_NEW: case A_OPEN: case A_SAMPLE: case A_BOOK_OPEN: case A_BOOK_NEW: /* … */ return true;
      case A_LINK_DIR: case A_LINK_FILE: case A_BOOK_LINK: /* … */ return false;
      default: if (cur_book < 0) return false;   // con un libro delante, lo que vale para él
    }
  }
  ...
}
`;
const pbTreeMenu = String.raw`// El árbol avisa del clic derecho con el nodo que hay debajo del ratón.
if (e == FL_PUSH && Fl::event_button() == FL_RIGHT_MOUSE && on_menu) {
  if (Fl_Tree_Item* it = find_clicked()) on_menu(it);
  return 1;
}
// El nodo pulsado pasa a ser la línea elegida de su capítulo: así Copiar, Subir o
// Eliminar son las mismas acciones de la cinta, con su deshacer.
bool tree_pick_line(pb::Item* it) {
  int idx = tree_index(it);                       // su sitio en el capítulo de arriba
  if (idx < 0) return false;
  D().chap.assign(it->path.begin(), it->path.end() - 1);
  fix_selection();
  refresh(false);
  D().line = idx;
  refresh(false);
  return true;
}
// …
case TC_UP: case TC_DOWN: if (tree_pick_line(it)) move(cmd == TC_UP ? -1 : 1); break;
case TC_DELETE: if (tree_pick_line(it)) delete_lines(); break;
`;
const pbNewAsk = String.raw`// Nuevo (cinta, menú, ⌘N o el + de las pestañas) pasa siempre por act(A_NEW): pregunta qué crear.
case A_NEW: new_any(ask_new_kind()); break;

int ask_new_kind() {
  if (!live) return new_pick;                     // en las pruebas, sin ventana
  Fl_Double_Window win(720, 470, tx::NEW_ASK_TITLE);
  win.set_modal();
  pb::StartScreen s(0, 0, 720, 410);              // las mismas tarjetas que la pantalla de inicio
  new_cards(s);                                   // presupuesto, documento, hoja, PDF, imagen, presentación
  int chosen = -1;
  s.on_pick = [&](int i) { chosen = i; win.hide(); };
  ...
  while (win.shown()) Fl::wait();
  return chosen;                                  // -1: Esc o Cancelar
}
// Un PDF nuevo: una página A4 escrita a mano, con su tabla de objetos clásica
// para que las notas se guarden luego como en cualquier otro PDF.
std::string blank_pdf() {
  objs = {"<< /Type /Catalog /Pages 2 0 R >>", "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
          "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] ... >>", ...};
  ...
  out += "trailer\n<< /Size " + std::to_string(objs.size() + 1) + " /Root 1 0 R >>\nstartxref\n" + ...;
}
// Una presentación nueva: el mismo tema y patrón que «desde la obra», con solo la portada.
inline void new_pptx(Pptx& d) { pptx_make(d, nullptr); }
`;
const pbB30 = String.raw`// La obra se guarda como .b30: por dentro, la misma base SQLite de siempre.
bool save_to(const std::string& p0) {
  std::string p = p0, err;
  std::string e = pb::upper(pb::ext_of(p));
  if (e != "B30" && e != "SQLITE" && e != "DB") p += ".b30";   // un .sqlite de antes sigue igual
  if (!pb::save_db(B(), p, err)) { fail(err); return false; }
  ...
}
// Abrir no mira la extensión: si empieza por «SQLite format 3» es una obra guardada.
if (pb::is_sqlite(p)) pb::load_db(p, b, err); else pb::parse_any(p, raw, b, err);

// El diálogo del sistema compara el nombre con un solo patrón de FLTK: varios van
// como «*.{b30,sqlite,bc3,xlsx}», no separados por espacios (así no se veía ninguno).
if (exts) pats = "*.{" + pats + "}";

# build_demos.py: en macOS, la .app declara el tipo .b30 y se queda con él;
# un doble clic en el Finder llega a fl_open_callback, que abre la obra.
DOC_TYPES = {"cpp_budget": ("b30", "com.bim30.budget", "Presupuesto BIM30")}
`;
const pbAbout = String.raw`// Acerca de: una hoja encima de toda la ventana (como la licencia), no un fl_message.
class AboutSheet : public Fl_Group {
  lic::License l;                       // la licencia de ahora: educativa, profesional o caducada
  std::string version;
  Fl_Button *license, *web, *manual, *close;
  static const int CW = 860, CH = 560, SIDE = 280;
  void draw() override {
    // a la izquierda, la banda de la marca con su degradado y una retícula de plano;
    // a la derecha, qué es y ocho tarjetas con su icono dibujado en código
    for (int k = 0; k < 8; k++) { /* tarjeta, icono, título y una línea */ }
    draw_children();
  }
};
// Ayuda → Acerca de
else if (item == tx::MP_ABOUT) show_about();
`;
const pbAnyAi = String.raw`// Los servicios que no son Anthropic hablan el formato de OpenAI: el texto llega en
// «choices[].delta.content» y las funciones, a trozos, en «delta.tool_calls».
for (auto& tc : d["tool_calls"].a) {
  int i = tc["index"].t == Json::NUM ? (int)tc["index"].n : (int)st.calls.size() + pos;
  Json& k = st.calls[i];
  if (!tc["id"].str().empty()) k.set("id", Json::text(tc["id"].str()));
  const Json& f = tc["function"];
  if (!f["name"].str().empty() && k["name"].str().empty()) {
    k.set("name", Json::text(f["name"].str()));
    out.push_back({EV_TOOL, ai_tool_label(lb)});   // «servidor · herramienta», en gris
  }
  if (f["arguments"].t == Json::STR) k.set("args", Json::text(k["args"].str() + f["arguments"].s));
}
// …y el resultado de cada herramienta MCP vuelve como un mensaje «tool»:
out += ",{\"role\":\"tool\",\"tool_call_id\":" + pb::jstr(c.id) + ",\"content\":" + pb::jstr(pb::mcp_result_text(content)) + "}";`;

const pbStruct = String.raw`// Cada barra: su rigidez y sus cargas locales, con las rótulas condensadas, sumadas en la matriz global
for (auto& m : members) {
  M6 k = k_local(m);
  V6 f = f_local(m);   // las repartidas, integradas con Gauss
  condense(k, f, released(m));
  int idx[6] = {3 * m.i, 3 * m.i + 1, 3 * m.i + 2, 3 * m.j, 3 * m.j + 1, 3 * m.j + 2};
  ...
  for (int p = 0; p < 6; p++) {
    fg[idx[p]] += fgl[p];
    for (int q = 0; q < 6; q++) kg[idx[p]][idx[q]] += kt[p][q];
  }
}
// El grado de hiperestatismo y, con los apoyos quitados, el sistema: sin pivote es un mecanismo
degree = 3 * (int)members.size() - releases + restraints - (3 * used - trivial);
if (!gauss(a, rhs, x)) { error = tx::ST_E_UNSTABLE; return false; }

// El acero (S275, γM = 1,05): tracción o pandeo (curva b) más flexión
double lam = m.length / s.i / (CAD_PI * std::sqrt(s.E / s.fy));
double phi = 0.5 * (1 + 0.34 * (lam - 0.2) + lam * lam);
chi = std::min(1.0, 1 / (phi + std::sqrt(std::max(0.0, phi * phi - lam * lam))));
for (auto& q : m.samples) {
  double rn = q.n >= 0 ? q.n / npl : -q.n / (chi * npl);
  r = std::max(r, rn + (mpl > 0 ? std::fabs(q.m) / mpl : 0));
}`;

const pbSheets = String.raw`// Láminas: el plano a la mayor escala normal que cabe en el A3 con aire alrededor…
inline int sheet_scale_for(double wm, double hm, double aw, double ah) {
  static const int sc[] = {20, 25, 50, 75, 100, 125, 150, 200, 250, 500, 1000, 2000, 5000};
  for (int s : sc)
    if (wm * 1000 / s * 72 / 25.4 <= aw * 0.92 && hm * 1000 / s * 72 / 25.4 <= ah * 0.92) return s;
  return 10000;
}
// …centrado en la zona de dibujo (el marco menos la franja del cajetín), en puntos:
CBox b = cad_extents(pl, true);
s.scale = in.scale > 0 ? in.scale : sheet_scale_for(wm, hm, aw, ah);
double k = u * 1000.0 / s.scale * 72 / 25.4;   // puntos por unidad del dibujo
double ox = ax + (aw - (b.x1 - b.x0) * k) / 2 - b.x0 * k, oy = ay + (ah - (b.y1 - b.y0) * k) / 2 - b.y0 * k;
for (auto& x : pl.e) {
  if (x.type == CE_WALL) {
    for (auto& q : wall_solid(x)) add(1, TT(q), 0x8E9196, 0);        // el muro, relleno
    for (auto& pr : wall_prims(x)) add(0, TT(pr), 0x111111, 0.55);   // sus caras, puertas y ventanas
  }
  …
}

// Un guion de la API (DMS_BUDGET_SCRIPT): las llamadas, una tras otra, sin ventana.
// Así se construye entera la obra de ejemplo de la web.
for (auto& c : j["calls"].a) {
  std::string out;
  int st = api_call_local(method, path, body, out);
  if (method == "POST" && path.find("/render") != std::string::npos && st == 202)
    for (int i = 0; i < 4000 && rnd_busy; i++) Fl::wait(0.1);   // el render, hasta que acabe
  if (!c["save"].str().empty() && st < 400) pb::write_file(c["save"].str(), out);
  if (st >= 400 && !c["allow_fail"].b) return 1;
}`;

const pbApi = String.raw`// La API para una IA: el servidor escucha en su hilo (solo 127.0.0.1) y cada
// petición se contesta en el hilo de la ventana, que es el único que toca la obra.
static pb::HttpRes api_dispatch(const pb::HttpReq& r) {
  auto c = std::make_shared<ApiCall>();
  c->req = r;
  Fl::awake(api_awake, new std::shared_ptr<ApiCall>(c));   // api_handle, en la ventana
  std::unique_lock<std::mutex> lk(c->m);
  for (int i = 0; i < 1800 && !c->done; i++) c->cv.wait_for(lk, std::chrono::milliseconds(100));
  return c->res;
}
// Del token solo se guarda su SHA-256; MCP es JSON-RPC sobre las mismas rutas REST.
ApiToken* t = api_check(bearer);            // 401 si falta, no vale o caducó
if (r.path == "/mcp") res = api_mcp(r, t->ro);   // tools/call → api_route(...)
else res.status = api_route(r.method, seg, query, body, t->ro, out);`;
const pbPriceDb = String.raw`// Copiar de la base de precios: el concepto elegido (con todo lo que cuelga de él)
// va al capítulo que se ve, o a la partida elegida si es un recurso. «paste» usa los
// códigos que ya están iguales y pone otro código a los que cambian.
pb::Clip clip = pb::copy(d->b, parent, {pdb_idx});
if (!res) {   // la cantidad de la otra obra no vale aquí: una unidad, sin sus mediciones
  for (auto& t : clip.top) t.qty = 1;
  clip.m.erase("\\" + code);
}
size_t had = B().c.size();
before();
int n = pb::paste(B(), clip, to, -1, err);
if (!n) { D().undo.pop_back(); fail(err); return false; }
after(pb::fmt(tx::PDB_MSG_COPIED, {pb::Budget::bare(code), tc->name, std::to_string(B().c.size() - had)}));`;

const pbRender = String.raw`// El render con IA en otro hilo: la vista 3D a PNG, la petición con curl (Gemini u OpenAI)
// y, si el modelo ya no existe en la cuenta, el siguiente; la foto vuelve con Fl::awake.
std::thread([o, key, png, shot, prompt, models, dir, stamp, seq] {
  auto* res = new RndResult{seq, "", ""};
  if (o.provider != "openai") pb::write_private(body_path, pb::cad_render_body(shot, prompt));
  for (const std::string& m : models) {
    pb::write_private(cfg, pb::cad_render_curl(o, m, key, png, body_path, prompt, out));
    std::string code;
    int rc = pb::curl_stream(cfg, [&](const std::string& part) { code += part; }, no);
    std::string body;
    pb::read_file(out, body);
    if (rc != 0 && body.empty()) { res->err = tx::RND_ERR_NET; break; }
    bool gone = false;
    if (pb::cad_render_parse(o.provider, body, res->img, res->err, &gone)) { res->err.clear(); break; }
    if (!gone) break;   // otro error: se dice; el modelo no existe: se prueba el siguiente
  }
  Fl::awake(rnd_deliver, res);
}).detach();`;

const pb3d = String.raw`// La vista 3D con un z-buffer: cada píxel guarda 1/profundidad y solo se pinta lo que
// queda delante. Los triángulos se recortan antes por el plano cercano de la cámara.
auto tri = [&](SP a, SP b, SP c, unsigned col, int owner, bool glass) {
  double area = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
  if (std::fabs(area) < 1e-12) return;
  for (int y = y0; y <= y1; y++)
    for (int x = x0; x <= x1; x++) {
      double w0 = ..., w1 = ..., w2 = 1 - w0 - w1;      // coordenadas baricéntricas
      if (w0 < 0 || w1 < 0 || w2 < 0) continue;          // fuera del triángulo
      float iz = (float)(w0 * a.iz + w1 * b.iz + w2 * c.iz);
      size_t k = (size_t)y * W + x;
      if (iz <= zb[k]) continue;                         // hay algo delante
      if (glass) { px[k] = mix_rgb(px[k], col, 0.5); continue; }   // el vidrio, translúcido
      px[k] = col; zb[k] = iz; id[k] = owner;            // el objeto de cada píxel: elegir con un clic
    }
};
`;

const pbArch = String.raw`// Un muro guarda sus huecos: a [at] metros del inicio del eje. Lo que se ve en planta son
// las dos caras cortadas en cada hueco, las jambas y el símbolo de la puerta o la ventana.
inline std::vector<std::vector<CPt>> wall_prims(const CadEnt& x) {
  std::vector<std::vector<CPt>> out;
  auto segs = wall_segs(x);
  if (segs.empty()) return out;
  double h = x.wt / 2;
  auto L = wall_face(x, segs, 1), R = wall_face(x, segs, -1);   // caras con las esquinas en inglete
  auto ops = wall_open_by_seg(x, segs);
  for (size_t i = 0; i < segs.size(); i++) {
    const WSeg& g = segs[i];
    auto at = [&](double s, double off) { return g.a + g.u * s + g.n * off; };
    for (int f = 0; f < 2; f++) {
      const auto& face = f == 0 ? L[i] : R[i];
      double off = f == 0 ? h : -h;
      CPt from = face.first;
      for (auto& w : ops[i]) {
        out.push_back({from, at(w.s0, off)});
        from = at(w.s1, off);
      }
      out.push_back({from, face.second});
    }
    for (auto& w : ops[i]) {
      out.push_back({at(w.s0, h), at(w.s0, -h)});
      out.push_back({at(w.s1, h), at(w.s1, -h)});
      wall_symbol(out, x.ops[(size_t)w.i], g, w.s0, w.s1, h);
    }
  }
  return out;
}

// Medir: en m² una cara del muro sin sus huecos; en m³ su volumen sin ellos;
// las partidas de puertas o ventanas cuentan los huecos de los muros elegidos.
double holes = x->type == CE_WALL ? wall_holes(*x) : 0;
switch (kind) {
  case CQ_SIDE: q += (cad_len(*x) * std::fabs(x->height) - holes) * u * u; break;
  case CQ_VOL: q += (cad_area(*x) * std::fabs(x->height) - holes * x->wt) * u * u * u; break;
}`;

const pbCad = String.raw`// El plano va dentro de la obra: con deshacer (una copia del Budget) y en el .b30.
struct CadEnt { int id, type; std::vector<CPt> p; double r, a0, a1, height; std::string layer, bim; };
struct CadPlan { std::string name; std::vector<CadLayer> layers; std::vector<CadEnt> e; };
struct Budget { /* … */ std::vector<CadPlan> plans; };
// Una línea de medición vinculada guarda el plano, qué mide y los objetos:
struct MLine { /* … */ std::string cplan; int ckind = -1; std::vector<int> cids; };
// Tras cada cambio del plano, las mediciones vinculadas siguen a sus objetos.
for (auto& l : me.lines)
  if (l.ckind >= 0) l.f[0] = plain(cad_measure(*plan(l.cplan), l.cids, l.ckind), 6);
// Dibujar con JSON: las operaciones del CAD de ERPSqlite (lo que escribe una IA).
// {"ops":[{"op":"layer","name":"Muros"},{"op":"add","entities":[{"t":"pline","p":[[0,0],[6,0]],"hz":2.7}]}]}
int n = cad_json_apply(plan, text, selected, message);
`;
const pbPdfNote = String.raw`// Guardar las notas: una actualización incremental al final del mismo archivo. Lo que
// había no se toca; la página se reescribe con su /Annots y la nueva tabla apunta a /Prev.
out = raw;                                        // el PDF tal cual
for (auto& [p, list] : want) {
  PV pg = pdf.obj(pref);                          // la página
  for (auto& n : list) {
    if (n.obj) continue;                          // ya estaba en el archivo: se queda
    put(ap, 0, pdf_note_ap(n));                   // su aspecto (/AP), para cualquier lector
    put(an, 0, pdf_note_dict(n, pageref, ap));    // /Highlight, /Text o /Square
    arr.a.push_back(pv_ref(an));
  }
  pg.d["Annots"] = arr;
  put(pref, pgen, pdf_ser(pg));
}
out += "xref\n" + ... + "trailer\n<</Size " + std::to_string(next) + extra + " /Prev " + std::to_string(prev) + ">>";

// Resaltar al arrastrar: las letras en el orden de lectura, un trozo (QuadPoints) por renglón.
std::vector<double> q = pdf_select_quads(runs(page), ax, ay, bx, by);

// En pantalla, el resaltado se multiplica con la página, como con un rotulador.
px[k] = px[k] * ink[k] / 255;
`;
const pbPdf = String.raw`// Dibujar una página: en macOS con el motor de PDF del sistema; si no, con el nuestro.
inline bool pdf_render(Pdf& pdf, int page, double scale, Pic& out) {
#ifdef __APPLE__
  if (!pdf.encrypted && pdf_render_cg(pdf.raw, page, scale, out)) return true;
#endif
  return pdf_render_own(pdf, page, scale, out);   // Fl_Image_Surface + fl_* (Windows)
}

// El intérprete del contenido: cada operador cambia el estado o dibuja.
if (op == "Tf" && m >= 2) {                 // la fuente y su tamaño
  g.size = n(m - 1);
  if (const PV* fr = pdf.get(res, "Font").get(st[m - 2].s)) g.font = *fr;
} else if (op == "Td" && m >= 2) {          // a la línea siguiente
  tlm = PdfM{1, 0, 0, 1, n(m - 2), n(m - 1)}.mul(tlm);
  tm = tlm;
} else if (op == "TJ" && m >= 1) {          // texto con ajustes de espacio
  for (auto& x : st[m - 1].a) {
    if (x.t == PV::STR) show(x.s);
    else if (x.t == PV::NUM) tm = PdfM{1, 0, 0, 1, -x.n / 1000 * g.size * g.tz / 100, 0}.mul(tm);
  }
} else if (op == "re" && m >= 4) {          // un rectángulo (los fondos de las tablas)
  double x = n(m - 4), y = n(m - 3), w = n(m - 2), h = n(m - 1);
  sub.push_back({{x, y}, {x + w, y}, {x + w, y + h}, {x, y + h}, {x, y}});
}

// Cada carácter: su texto (por el ToUnicode de la fuente) y su ancho, y la pluma avanza.
void show(const std::string& s) {
  PdfFont& f = pdf.font(g.font);
  std::vector<std::pair<std::string, double>> chars;
  pdf.decode(f, s, chars);
  for (auto& ch : chars) {
    PdfM trm = PdfM{g.size * g.tz / 100, 0, 0, g.size, 0, g.ts}.mul(tm).mul(g.ctm);
    out.text(trm, ch.first, f, ch.second / 1000, g.fill, g.size);   // dibujar o recoger el texto
    double adv = ch.second / 1000 * g.size + g.tc + (ch.first == " " ? g.tw : 0);
    tm = PdfM{1, 0, 0, 1, adv * g.tz / 100, 0}.mul(tm);
  }
}

// Buscar: el texto de cada página con su sitio; lo encontrado se recuadra en el visor
// (a y b: dónde empieza y acaba, en proporción a los caracteres).
for (const PdfRun& r : pdf_runs(*pdf, p))
  for (size_t at = fold(r.text).find(q); at != std::string::npos; at = fold(r.text).find(q, at + 1))
    hits.push_back({p, r.x - x0 + r.w * a, h - (r.y - y0) - r.size * 0.95, r.w * (b - a), r.size * 1.25});
`;

const pbAi = String.raw`// La petición a Claude: Opus 5.5 en streaming, el respaldo del servidor si declina
// («fallbacks») y la caché del prompt. La clave va en el archivo de órdenes de curl.
return "{\"model\":" + jstr(model) + ",\"max_tokens\":64000,\"stream\":true,\"output_config\":{\"effort\":\"medium\"},"
       "\"fallbacks\":\"default\",\"cache_control\":{\"type\":\"ephemeral\"},\"system\":" + jstr(ai_system()) +
       ",\"messages\":[" + m + "]}";

// Cada línea «data:» del streaming: el texto se añade, un «fallback» lo descarta.
if (type == "content_block_delta" && j["delta"]["type"].str() == "text_delta") out.push_back({EV_TEXT, j["delta"]["text"].str()});
else if (type == "content_block_start" && j["content_block"]["type"].str() == "fallback") out.push_back({EV_RESTART, ""});

// curl en otro hilo; cada trozo llega a la ventana con Fl::awake.
std::thread([job] {
  SseState st;
  int code = curl_stream(job->cfg, [&](const std::string& part) { ... Fl::awake(ai_deliver, new AiEvent{job->id, EV_TEXT, text}); }, job->cancel);
  auto fin = sse_finish(st, code);
  Fl::awake(ai_deliver, new AiEvent{job->id, fin.first, fin.second});
}).detach();`;

const pbForward = String.raw`// Hacia delante.
for (int j : order) {
  Act& a = s.rows[(size_t)j];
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
    int need = (g.type == L_FC || g.type == L_CC) ? target : target - (int)a.len;
    es = std::max(es, need);
  }
  …`;

const es: Record<string, DemoMade> = {
  pascal_docker: {
    intro:
      "Se hizo entera en DMarlon Studio con el destino Pascal (Lazarus): el Diseñador pone la ventana, su menú y el reloj; el código de Form1.pas hace el icono de la barra, habla con Docker y dibuja el panel. Estos son los pasos, con el código de verdad del ejemplo.",
    tech: {
      language: "Object Pascal (Free Pascal 3.2)",
      target: "Escritorio con Lazarus (LCL): destino Pascal del estudio, compilado con lazbuild para macOS (Cocoa) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "El panel con la lista; no se abre al arrancar y al cerrarse solo se esconde." },
        { name: "Menu1", kind: "Menu", text: "Archivo (Actualizar, Parar todos, Cerrar la ventana, Salir) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Cada 3000 ms pide la lista a Docker." },
        { name: "Stage", kind: "Frame", text: "El hueco donde el código dibuja las tarjetas de los contenedores (un TPaintBox)." },
        { name: "StageHint", kind: "Label", text: "Solo se ve en el Diseñador: explica que el panel lo dibuja el código." },
      ],
      apis: [
        "TTrayIcon y TPopupMenu (LCL): el icono de la barra de menús y su menú",
        "TThread y TProcess: «docker ps», «docker stop», «docker start» y «docker restart» sin bloquear",
        "Cocoa (NSApp): fuera del Dock y el icono como plantilla",
        "OpenURL (LCLIntf): abrir las direcciones en el navegador",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto nuevo con destino Pascal (Lazarus). En el Diseñador: un Menu (Archivo y Ayuda), un Timer de 3000 ms que actualiza la lista y un Frame que ocupa la ventana, donde el código dibuja el panel. La ventana no se abre al arrancar: la app vive en la barra de menús.",
        shot: "design",
      },
      {
        title: "2. El estudio genera la clase de la ventana",
        text: "De ese diseño sale design.pas (pestaña «Pascal generado»): la clase TFormDesign con Menu1, Tick y Stage, y los métodos virtuales Menu1_click y Tick_timer. Form1.pas la hereda y sobrescribe solo lo que necesita; nunca se edita el código generado.",
        shot: "generated",
      },
      {
        title: "3. El icono en la barra de menús",
        text: "En la pestaña Código, form_create crea un TTrayIcon con su TPopupMenu. Ya con la aplicación en marcha, en macOS se quita del Dock (política «Accessory») y el icono se marca como plantilla para que el sistema lo pinte blanco o negro según la barra.",
        shot: "code",
        code: { file: "Form1.pas", text: dockerTray },
      },
      {
        title: "4. «docker ps» en segundo plano",
        text: "Cada tres segundos el Timer pide la lista a Docker en un hilo (TThread), con un formato de columnas separadas por tabuladores; así el menú nunca se queda congelado. Como una app abierta desde el Finder no tiene el PATH de la terminal, busca docker donde lo instalan Docker Desktop, Homebrew, OrbStack, Colima o Rancher Desktop.",
        code: { file: "Form1.pas", text: dockerJob },
      },
      {
        title: "5. Las direcciones y las acciones",
        text: "Los puertos publicados se convierten en direcciones (http, o https para el 443 y el 8443) y cada contenedor tiene su submenú: abrir sus direcciones en el navegador, parar, reiniciar o copiar la orden para entrar. Parar es otra orden de docker en su hilo, y al terminar la lista se actualiza sola.",
        code: { file: "Form1.pas", text: dockerMenu + "\n\n" + dockerPorts },
      },
      {
        title: "6. Probar y compilar",
        text: "Con F9 el estudio la compila con lazbuild y la abre. El ejemplo trae sus pruebas internas sin ventana (DMS_DOCKER_SELFTEST=1): los puertos, la lista, el menú, el icono y el panel; y con un contenedor de verdad, lo para y lo vuelve a arrancar. Las capturas de esta página las dibuja la propia app (DMS_DOCKER_SHOT).",
      },
    ],
  },
  pascal_launcher: {
    intro:
      "Se hizo en DMarlon Studio con el destino Pascal (Lazarus), reutilizando la idea de la demo de Docker: el Diseñador pone la ventana con su buscador; el código de Form1.pas busca las apps de la carpeta donde está el propio lanzador, saca sus iconos del sistema y arma el menú de la barra.",
    tech: {
      language: "Object Pascal (Free Pascal 3.2)",
      target: "Escritorio con Lazarus (LCL): destino Pascal del estudio, compilado con lazbuild para macOS (Cocoa) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "El panel: el buscador y las apps en teselas; no se abre al arrancar." },
        { name: "Menu1", kind: "Menu", text: "Archivo (Actualizar la lista, Cerrar la ventana, Salir) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Cada 30 000 ms vuelve a mirar su carpeta por si hay apps nuevas o borradas." },
        { name: "Search", kind: "Entry", text: "El buscador; su evento Intro (Search_enter) abre la app elegida." },
        { name: "Stage", kind: "Frame", text: "Donde el código dibuja las teselas con los iconos (un TPaintBox)." },
        { name: "StageHint", kind: "Label", text: "Solo se ve en el Diseñador." },
      ],
      apis: [
        "TTrayIcon y TPopupMenu (LCL), con un TBitmap por opción: el menú con los iconos de las apps",
        "ParamStr(0) y FindFirst / FindNext: las apps de la carpeta del lanzador y de sus subcarpetas (.app en macOS; .exe y .lnk en Windows)",
        "NSWorkspace.iconForFile y NSFileManager.displayNameAtPath (Cocoa): el icono y el nombre que enseña el Finder",
        "OpenDocument (LCLIntf): abrir la app",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino Pascal (Lazarus): un Entry arriba para buscar (con su evento Intro), un Frame debajo para las teselas, un Menu y un Timer de medio minuto. Como en la de Docker, la ventana no se abre sola: la app vive en la barra de menús.",
        shot: "design",
      },
      {
        title: "2. La clase que genera el estudio",
        text: "design.pas trae Search, Stage, Menu1 y Tick, y los métodos virtuales Search_enter, Tick_timer y Menu1_click; Form1.pas los sobrescribe.",
        shot: "generated",
      },
      {
        title: "3. Las apps de su carpeta",
        text: "El lanzador sabe dónde está por ParamStr(0): en macOS sube tres carpetas para llegar a su paquete .app. FindFirst recorre esa carpeta (y una más adentro) y se salta a sí mismo. El nombre es el que enseña el Finder, traducido, y la lista se ordena sin tener en cuenta acentos ni mayúsculas. Póngalo, por ejemplo, junto a las demos del estudio.",
        shot: "code",
        code: { file: "Form1.pas", text: launcherScan },
      },
      {
        title: "4. El icono de cada app",
        text: "NSWorkspace da el mismo icono que el Finder; se dibuja en un mapa de bits de 32 píxeles para el menú (16 puntos en Retina) o de 128 para el panel, y se guarda en una caché para no repetirlo. El icono de la barra no es un TIcon sin más: se pone su imagen con transparencia y se marca como plantilla, para que macOS lo pinte blanco o negro según la barra.",
        code: { file: "Form1.pas", text: launcherIcon },
      },
      {
        title: "5. El menú: favoritas, recientes y por letras",
        text: "Arriba van las favoritas (la estrella del panel) y las seis últimas que abrió; todas las demás, en el submenú «Todas las aplicaciones», que macOS desplaza solo cuando la lista es larga (con más de 40, una opción por letra). Las favoritas y las recientes se guardan en un archivo de texto.",
        code: { file: "Form1.pas", text: launcherMenu },
      },
      {
        title: "6. El buscador y el teclado",
        text: "Al escribir, primero salen las apps con una palabra que empieza así («co» → Consola, Conversor de moneda) y después las que solo lo contienen. Las flechas eligen e Intro abre. Sus pruebas internas (DMS_LAUNCHER_SELFTEST=1) crean apps de mentira y comprueban la búsqueda, las favoritas, el menú con iconos de 16 puntos y el panel.",
        code: { file: "Form1.pas", text: launcherSearch },
      },
    ],
  },
  pascal_opend: {
    intro:
      "Se hizo en DMarlon Studio con el destino Pascal (Lazarus): el Diseñador pone la ventana con su menú, el reloj y los diálogos de abrir, guardar, colocar imágenes y exportar; todo lo demás (el lienzo, la columna de herramientas, el inspector, las capas y la presentación) lo dibuja el código de Form1.pas con un rasterizador propio, igual en macOS que en Windows.",
    tech: {
      language: "Object Pascal (Free Pascal 3.2)",
      target: "Escritorio con Lazarus (LCL): destino Pascal del estudio, compilado con lazbuild para macOS (Cocoa) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "La ventana del editor (1360 × 840, se puede agrandar)." },
        { name: "Menu1", kind: "Menu", text: "Archivo, Editar, Objeto, Ver, IA y Ayuda; los atajos (⌘Z, ⌘G, ⌥⌘K…) se ponen desde el código." },
        { name: "Tick", kind: "Timer", text: "Cada 33 ms: el cursor del texto y las animaciones del prototipo (sin nada que mover, no dibuja)." },
        { name: "DlgOpen / DlgSave", kind: "OpenDialog / SaveDialog", text: "Abrir y guardar diseños .opend." },
        { name: "DlgImage", kind: "OpenDialog", text: "Colocar una imagen (PNG, JPG o BMP) o ponerla de relleno." },
        { name: "DlgExport", kind: "SaveDialog", text: "Exportar la selección a PNG (1x a 4x) o SVG." },
        { name: "DlgJson / DlgJsonSave", kind: "OpenDialog / SaveDialog", text: "Importar el diseño JSON de la IA y guardar la plantilla." },
        { name: "Stage", kind: "Frame", text: "Donde el código pone un TPaintBox con todo el editor." },
        { name: "StageHint", kind: "Label", text: "Solo se ve en el Diseñador." },
      ],
      apis: [
        "Un rasterizador propio en Pascal: cobertura exacta por píxel (suavizado), transparencias, degradados, imágenes, sombras con desenfoque y trazos dentro, centrados o fuera",
        "TBitmap y TLazIntfImage (LCL): el texto se dibuja una vez como máscara y se guarda; el resultado se copia a la ventana a la escala de la pantalla Retina",
        "fpjson y jsonparser (FCL): la plantilla JSON para la IA, importar sus diseños y exportar la selección",
        "TFPWriterPNG y base64 (FCL): exportar a PNG con transparencia y a SVG con las imágenes dentro",
        "Clipbrd (LCL): copiar y pegar capas, código CSS o Flutter y JSON",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino Pascal (Lazarus): un Menu con sus seis menús, un Timer, seis diálogos y un Frame que ocupa la ventana. Los textos del menú y de la app se traducen con el resto del ejemplo: en inglés sale la misma app en inglés.",
        shot: "design",
      },
      {
        title: "2. La clase que genera el estudio",
        text: "design.pas trae Menu1, Tick, los diálogos y Stage, y los métodos virtuales Menu1_click y Tick_timer; Form1.pas los sobrescribe y crea dentro de Stage un TPaintBox donde se dibuja todo.",
        shot: "generated",
      },
      {
        title: "3. Un rasterizador propio",
        text: "La LCL no tiene transparencias ni suavizado en todas partes, así que OpenD++ pinta en su propia memoria: cada forma se convierte en polígonos, se calcula cuánto cubre cada píxel (el mismo método que usan las fuentes) y se mezcla con su color, degradado, imagen o la máscara de un texto. Así sale igual en macOS y Windows, y la misma función exporta a PNG.",
        shot: "code",
        code: { file: "Form1.pas", text: opendRaster },
      },
      {
        title: "4. Las capas: marcos, grupos y componentes",
        text: "El documento es un árbol de capas con sus coordenadas respecto a su marco. Cada capa se dibuja con su matriz (posición y giro), su sombra, su relleno y su trazo; los marcos recortan lo de dentro y una instancia dibuja los hijos de su componente, con los textos que se cambiaron en ella.",
        code: { file: "Form1.pas", text: opendDraw },
      },
      {
        title: "5. Diseño automático y guías inteligentes",
        text: "Un marco con diseño automático coloca a sus hijos en fila o en columna, con su hueco y su margen, y puede abrazar el contenido. Al mover, las guías inteligentes alinean bordes y centros con las capas vecinas y enseñan la distancia al marco; deshacer guarda el documento antes de cada cambio.",
        code: { file: "Form1.pas", text: opendLayout },
      },
      {
        title: "6. Diseños hechos por una IA",
        text: "El menú IA copia una plantilla JSON con las instrucciones, el formato y un ejemplo (páginas, marcos, componentes, instancias, diseño automático y enlaces del prototipo). Se pega en ChatGPT, Claude u otra IA con lo que se quiere, y su respuesta se pega en OpenD++ (o con ⌘V en el lienzo). Las pruebas internas (DMS_OPEND_SELFTEST=1) importan la plantilla y comprueban el rasterizador, guardar y abrir, deshacer, agrupar, las instancias, el CSS y la presentación; las capturas de esta página las dibuja la propia app (DMS_OPEND_SHOT).",
        code: { file: "Form1.pas", text: opendJson },
      },
    ],
  },
  cpp_webmon: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana con sus campos, el intervalo, los botones, la barra de estado y el reloj; el código de Form1.cpp comprueba los sitios con curl, dibuja la lista con su historial y pone el icono en la barra de menús de macOS.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "La ventana del monitor; su botón de cerrar la esconde en la barra de menús." },
        { name: "Menu1", kind: "Menu", text: "Archivo (Añadir un sitio, Comprobar todos ahora, Minimizar a la barra de menús, Salir) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Cada 1000 ms: la cuenta atrás y, cuando toca, otra ronda de comprobaciones." },
        { name: "Top", kind: "Frame", text: "La franja de arriba con los campos y los botones." },
        { name: "Url / SiteName", kind: "Entry", text: "La dirección y el nombre del sitio; Intro (Url_enter) lo añade." },
        { name: "BtnAdd", kind: "Button", text: "Añade el sitio y lo comprueba en el momento." },
        { name: "Every", kind: "Combobox", text: "Comprobar cada 1, 2, 5, 10, 15 o 30 min (Every_select)." },
        { name: "BtnCheck / BtnBar", kind: "Button", text: "Comprobar todos ahora y minimizar a la barra de menús." },
        { name: "Board", kind: "Frame", text: "Donde el código dibuja la lista de sitios y sus puertos (un Fl_Widget propio)." },
        { name: "Status", kind: "StatusBar", text: "Cuántos sitios están en línea y la próxima comprobación." },
      ],
      apis: [
        "curl (lo traen macOS y Windows 10+): la petición GET, el código HTTP y el tiempo, con las opciones en un archivo temporal",
        "std::thread y Fl::awake: cada comprobación en su hilo, el resultado vuelve a la ventana",
        "Runtime de Objective-C (objc_msgSend, objc_allocateClassPair): NSStatusItem, NSMenu y el símbolo «globe» del sistema",
        "fl_draw y Fl_Image_Surface (FLTK): la lista, el historial y las capturas",
        "osascript: el aviso de macOS cuando un sitio se cae o vuelve",
        "Sockets (getaddrinfo, connect no bloqueante y select): el escáner de los 33 puertos habituales",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba, un Frame con dos Entry (dirección y nombre), el botón Añadir, un Combobox con el intervalo y dos botones; debajo, un Frame grande para la lista y una StatusBar; además, un Menu y un Timer de un segundo.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "De ese diseño sale la clase FormDesign (pestaña «C++ generado») con cada componente y los métodos virtuales BtnAdd_click, Url_enter, Every_select, Tick_timer y Menu1_click; Form1 la hereda en Form1.cpp y los sobrescribe.",
        shot: "generated",
      },
      {
        title: "3. Comprobar con curl, sin congelar la ventana",
        text: "Cada sitio se comprueba en su propio hilo con curl: una petición GET que sigue las redirecciones, con un tiempo máximo, y que escribe al final el código HTTP y lo que tardó. El resultado vuelve al hilo de la ventana con Fl::awake.",
        shot: "code",
        code: { file: "Form1.cpp", text: webmonCurl },
      },
      {
        title: "4. En línea, lento o caído, y el historial",
        text: "Un 2xx o 3xx es «en línea» (lento si pasa de 2 segundos); un error o ninguna respuesta, «caído». Cada sitio guarda sus últimas 500 comprobaciones; con ellas salen la disponibilidad, el «desde hace…» y las barras del historial, y el cambio de estado lanza el aviso.",
        code: { file: "Form1.cpp", text: webmonState },
      },
      {
        title: "5. La barra de menús desde C++",
        text: "FLTK no tiene icono de barra de menús, así que se hace con el runtime de Objective-C, que ya está en la app por FLTK: objc_msgSend crea el NSStatusItem y el NSMenu, y una clase creada en tiempo de ejecución recibe los clics del menú.",
        code: { file: "Form1.cpp", text: webmonBar },
      },
      {
        title: "6. Seguir viva sin ventana",
        text: "Fl::run termina cuando no queda ninguna ventana. Al minimizar a la barra, la app esconde la ventana, sale del Dock y espera eventos con Fl::wait, como hace un diálogo, hasta que vuelve a abrir la ventana o elige Salir. Sus pruebas (DMS_WEBMON_SELFTEST y DMS_WEBMON_UITEST) comprueban las direcciones, curl, los estados, el guardado, el menú y la interfaz sin abrir ventanas.",
        code: { file: "Form1.cpp", text: webmonLoop },
      },
      {
        title: "7. El escáner de puertos",
        text: "«Puertos» resuelve el servidor del sitio (getaddrinfo) y prueba sus 33 puertos habituales a la vez, con conexiones TCP no bloqueantes y un select con tiempo máximo, en otro hilo. Los abiertos salen bajo el sitio; los que no conviene abrir a internet (MySQL, Redis, RDP…), en ámbar. La prueba interna abre un puerto en este equipo y comprueba que sale abierto y uno cerrado no.",
        code: { file: "Form1.cpp", text: webmonScan },
      },
    ],
  },
  cpp_clocks: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana, la lista de países, el formato, los botones, la barra de estado y el reloj de un segundo; el código de Form1.cpp calcula la hora de cada país, dibuja las esferas y pone las horas en la barra de menús de macOS.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "Las tarjetas de los relojes; su botón de cerrar la esconde en la barra de menús." },
        { name: "Menu1", kind: "Menu", text: "Archivo (Minimizar a la barra, Volver a los relojes de siempre, Salir) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Cada 1000 ms: las agujas, la hora de la barra y el menú." },
        { name: "Top", kind: "Frame", text: "La franja de arriba." },
        { name: "Zone", kind: "Combobox", text: "Los 39 países para añadir (España, Argentina, Venezuela, República Dominicana, Cuba…)." },
        { name: "BtnAdd", kind: "Button", text: "Añade el país elegido." },
        { name: "Format", kind: "Combobox", text: "24 o 12 horas (Format_select)." },
        { name: "BtnBar", kind: "Button", text: "Minimizar a la barra de menús." },
        { name: "Board", kind: "Frame", text: "Donde el código dibuja las tarjetas con las esferas (un Fl_Widget propio)." },
        { name: "Status", kind: "StatusBar", text: "La hora de aquí, con segundos, y cuántos relojes hay." },
      ],
      apis: [
        "El calendario en el código (los algoritmos de días de Howard Hinnant): la hora de cada país sin depender de las zonas del sistema",
        "Las reglas del horario de verano: Unión Europea, Estados Unidos, Cuba, Chile, Australia y Nueva Zelanda",
        "setenv(\"TZ\") y tzset (solo en las pruebas): la base de zonas del sistema, para comprobar las reglas",
        "Runtime de Objective-C (objc_msgSend): NSStatusItem con las banderas y las horas, y su NSMenu",
        "fl_draw, fl_pie y fl_line (FLTK): las esferas y las agujas",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba, un Combobox con los países, el botón Añadir, otro Combobox con el formato y el botón de la barra; debajo, un Frame para las tarjetas y una StatusBar; además, un Menu y un Timer de un segundo.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae cada componente y los métodos virtuales BtnAdd_click, BtnBar_click, Format_select, Tick_timer y Menu1_click, que Form1 sobrescribe en Form1.cpp.",
        shot: "generated",
      },
      {
        title: "3. Los países y sus reglas",
        text: "Cada país lleva su diferencia normal con UTC y, si la cambia en verano, su regla. Por defecto salen España, Argentina, Venezuela, República Dominicana y Cuba; la zona del sistema (Europe/Madrid…) solo la usan las pruebas.",
        shot: "code",
        code: { file: "Form1.cpp", text: clocksZones },
      },
      {
        title: "4. El horario de verano, en el código",
        text: "Las reglas calculan el domingo del cambio con un calendario propio, sin zonas del sistema, para que la app funcione igual en Windows. Al comprobarlas apareció una excepción real: Cuba se quedó en el horario de verano en noviembre de 2026.",
        code: { file: "Form1.cpp", text: clocksRules },
      },
      {
        title: "5. Comprobado contra el sistema",
        text: "La prueba interna (DMS_CLOCKS_SELFTEST) compara, para los 39 países y cada 3 horas de 2025 a 2027, la hora de la app con la de la base de zonas del sistema: 341 640 horas, todas iguales. Así se encontró la excepción de Cuba.",
        code: { file: "Form1.cpp", text: clocksTest },
      },
      {
        title: "6. Las horas en la barra de menús",
        text: "El título del icono es su hora (📍) y, al lado, la de los países marcados, con su bandera (dos letras regionales en Unicode); los que tienen su misma hora no se repiten; se rehace cada segundo y el menú solo cuando cambia. Como en el monitor de sitios, el icono se hace desde C++ con el runtime de Objective-C y la app sigue viva en la barra con Fl::wait.",
        code: { file: "Form1.cpp", text: clocksBar },
      },
    ],
  },
  cpp_recorder: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana con las opciones (qué grabar, micrófono, clics, cursor, cuenta atrás y límite), el botón Grabar y la barra de estado; el código de Form1.cpp lanza el grabador del sistema, lleva el tiempo en la barra de menús y dibuja las grabaciones.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "Las opciones arriba y las grabaciones debajo; se esconde mientras graba." },
        { name: "Menu1", kind: "Menu", text: "Archivo (Grabar, Abrir la carpeta de grabaciones, Salir) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Cada segundo: la barra de estado y, si cambia la carpeta, la lista." },
        { name: "AreaKind", kind: "Combobox", text: "Pantalla completa, 1920×1080, 1280×720 o vertical para Shorts." },
        { name: "Mic / Clicks / Cursor", kind: "Checkbutton", text: "El sonido del micrófono, los clics y el cursor en el vídeo." },
        { name: "Countdown / Limit", kind: "Combobox", text: "La cuenta atrás (0 a 10 s) y el límite (hasta 15 min)." },
        { name: "BtnRecord", kind: "Button", text: "● Grabar (BtnRecord_click)." },
        { name: "BtnFolder", kind: "Button", text: "Abre la carpeta de grabaciones." },
        { name: "Board", kind: "Frame", text: "Donde el código dibuja las grabaciones (un Fl_Widget propio)." },
        { name: "Status", kind: "StatusBar", text: "Cuántas grabaciones hay y dónde, o lo último que pasó." },
      ],
      apis: [
        "screencapture (macOS): graba la pantalla o una zona, con el cursor, los clics y el micrófono; ffmpeg (gdigrab o x11grab) en Windows y Linux",
        "posix_spawn y kill(SIGINT): lanzar la grabación y pararla dejando el vídeo cerrado",
        "Los átomos mvhd y tkhd del .mov: la duración y la resolución, leídas del archivo",
        "qlmanage (QuickLook): las miniaturas",
        "Runtime de Objective-C: el tiempo en la barra de menús con «Detener y guardar»",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba, un Combobox con qué grabar, tres Checkbutton (micrófono, clics y cursor), dos Combobox (cuenta atrás y límite), el botón rojo Grabar y Abrir la carpeta; debajo, un Frame para las grabaciones y una StatusBar.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae cada componente con su tipo de FLTK (DmsCombo, DmsCheck…) y los métodos virtuales BtnRecord_click, BtnFolder_click, Tick_timer y Menu1_click, que Form1 sobrescribe.",
        shot: "generated",
      },
      {
        title: "3. La orden de grabar",
        text: "Las opciones de la ventana se convierten en los argumentos de screencapture: -v para vídeo, -C el cursor, -k los clics, -g el micrófono, -R la zona y -V el límite. En Windows y Linux se arma la orden de ffmpeg con lo mismo.",
        shot: "code",
        code: { file: "Form1.cpp", text: recArgs },
      },
      {
        title: "4. La zona de 16:9",
        text: "Las zonas de 1080p, 720p y vertical se centran en la pantalla; si la pantalla es más pequeña, se usa la más grande con la misma forma, para que YouTube no ponga bandas negras.",
        code: { file: "Form1.cpp", text: recArea },
      },
      {
        title: "5. Grabar y parar sin perder el vídeo",
        text: "La grabación es un proceso aparte: se lanza con posix_spawn y se para con SIGINT, como un Ctrl+C, para que screencapture cierre bien el archivo. Mientras tanto, la ventana se esconde y la app espera en la barra de menús con el tiempo. La prueba de humo (DMS_RECORDER_SMOKE) graba 2 segundos y comprueba que la ventana vuelve con el vídeo en la lista.",
        code: { file: "Form1.cpp", text: recStartStop },
      },
      {
        title: "6. Duración y resolución, del propio vídeo",
        text: "Spotlight tarda en saber la duración de un vídeo nuevo, así que la app lee los átomos del .mov: mvhd da la duración y el tkhd de la pista de vídeo, el ancho y el alto. Las miniaturas las hace QuickLook en otro hilo. La prueba interna (DMS_RECORDER_SELFTEST) arma un .mov mínimo y comprueba la lectura, las zonas y las órdenes.",
        code: { file: "Form1.cpp", text: recMovie },
      },
    ],
  },
  cpp_mywa: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana con la lista de chats, la zona de la conversación y el panel de la IA (proveedor, estilo, lo que quiere decir, el borrador y los botones); el código de Form1.cpp lee WhatsApp, llama a la IA y dibuja los chats y las respuestas.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "La lista a la izquierda, la conversación a la derecha y el panel de la IA debajo." },
        { name: "Menu1", kind: "Menu", text: "Archivo (Actualizar los chats, Importar un chat exportado, Claves de la IA, Conectar y Desconectar WhatsApp, Salir), Ver (tema) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Cada segundo: lo que llegó por el puente y, cada pocos, los mensajes nuevos de WhatsApp Desktop." },
        { name: "Side / Search", kind: "Frame / Entry", text: "La columna de los chats y su buscador." },
        { name: "ChatArea", kind: "Frame", text: "Donde el código dibuja los bocadillos y las tres respuestas propuestas." },
        { name: "AiBar", kind: "Frame", text: "El panel de la IA." },
        { name: "Provider / Tone", kind: "Combobox", text: "Claude o ChatGPT, y el estilo de la respuesta." },
        { name: "Intent", kind: "Entry", text: "Lo que quiere decir (opcional); Intro pide las respuestas." },
        { name: "BtnSuggest", kind: "Button", text: "✨ Sugerir respuestas." },
        { name: "Draft", kind: "Text", text: "El borrador; Enter lo envía (Mayúsculas+Enter, otra línea)." },
        { name: "BtnSend", kind: "Button", text: "Enviar ➤: manda el borrador al chat abierto." },
        { name: "BtnAttach", kind: "Button", text: "📎 Adjuntar: manda un archivo, con el borrador de pie." },
        { name: "Tareas", kind: "Código", text: "La fila de la lista y la vista de tareas las dibuja el código, en Side y en ChatArea." },
        { name: "Status", kind: "StatusBar", text: "Cuántos chats, de dónde, qué IA y cómo se envía." },
      ],
      apis: [
        "Claude por la API de Mensajes (HTTP con curl): claude-opus-5-5, esfuerzo bajo para respuestas rápidas y fallbacks del servidor si el modelo declina",
        "ChatGPT por la API de OpenAI (HTTP con curl), con el modelo que elija",
        "SQLite del sistema con dlopen: la base de datos de WhatsApp Desktop, solo lectura",
        "security (Llavero de macOS): las claves de la IA",
        "Fl_JPEG_Image y Fl_PNG_Image (FLTK): las fotos de perfil, las recibidas y el código QR",
        "API oficial de WhatsApp Business (Cloud API de Meta, Graph API con curl): enviar textos y adjuntos",
        "wabridge, un programa en Go con whatsmeow (el protocolo de WhatsApp Web): vincular con QR, enviar y recibir; la app lo arranca y le habla por stdin/stdout",
        "ContactsV2.sqlite de WhatsApp Desktop (solo lectura): los nombres de quien escribe en los grupos",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): a la izquierda un Frame con un Entry para buscar, a la derecha un Frame para la conversación y, debajo, otro con dos Combobox (IA y estilo), un Entry, el botón verde de sugerir, un Text para el borrador y los botones «Enviar ➤» y «📎 Adjuntar».",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae cada componente y los métodos virtuales BtnSuggest_click, Intent_enter, BtnSend_click, BtnAttach_click, Provider_select, Tick_timer y Menu1_click, que Form1 sobrescribe.",
        shot: "generated",
      },
      {
        title: "3. Leer WhatsApp sin tocarlo",
        text: "WhatsApp Desktop guarda los chats en una base de datos SQLite. La app la abre en solo lectura con el SQLite que trae macOS (cargado con dlopen, sin bibliotecas nuevas) y lee los chats y los últimos mensajes. Sin WhatsApp Desktop, lee un chat exportado del iPhone o de Android.",
        shot: "code",
        code: { file: "Form1.cpp", text: mywaDb },
      },
      {
        title: "4. Pedir respuestas a Claude",
        text: "C++ no tiene SDK oficial de Claude, así que la app llama a la API de Mensajes por HTTP con curl: Claude Opus 5.5 con esfuerzo bajo (son respuestas de chat cortas) y las respuestas de respaldo del servidor si el modelo declina. La clave va en un archivo temporal que solo puede leer el usuario, no en la línea de órdenes. ChatGPT va igual, con su API.",
        code: { file: "Form1.cpp", text: mywaClaude },
      },
      {
        title: "5. Leer la respuesta",
        text: "La respuesta se lee con un lector de JSON propio: solo los bloques de texto, y si el modelo declinó («refusal») se dice así. Las instrucciones piden tres respuestas separadas por «---», en el idioma del chat y sin inventar datos.",
        code: { file: "Form1.cpp", text: mywaParse },
      },
      {
        title: "6. Fotos, adjuntos y tema",
        text: "La foto de cada contacto sale de Media/Profile (la miniatura de 96×96) y se recorta en un círculo; las fotos recibidas se ven en el bocadillo y los documentos se abren con un clic. El tema claro u oscuro cambia los colores de los dibujos y de los controles del diseño. Sus pruebas (DMS_MYWA_SELFTEST) leen una base de datos inventada con la forma de la de WhatsApp, chats exportados de iPhone y Android y respuestas de Claude y de OpenAI; un servidor de prueba comprobó las cabeceras y el cuerpo de las dos API.",
        code: { file: "Form1.cpp", text: mywaSend },
      },
      {
        title: "7. Quién escribe en los grupos",
        text: "WhatsApp Desktop ya no guarda el nombre de quien escribe en claro (sale un código). La app lo busca en este orden: la agenda (ContactsV2.sqlite, adjuntada a la consulta en solo lectura), el nombre del miembro del grupo, el de su perfil («~ Ana») y, si no hay ninguno, su teléfono. Su prueba arma una agenda inventada y comprueba cada caso.",
        code: { file: "Form1.cpp", text: mywaWho },
      },
      {
        title: "8. Enviar: botón, Enter y la API oficial",
        text: "«Enviar ➤», Enter en el borrador o «Enviar» en una respuesta propuesta mandan el mensaje. Enter se atrapa con Fl::event_dispatch antes de que llegue al campo, y Mayúsculas+Enter sigue haciendo otra línea. Con la API oficial de WhatsApp Business se manda un JSON a la Graph API de Meta; los adjuntos se suben antes como formulario. Un servidor de prueba comprobó el token, el JSON y la subida del archivo.",
        code: { file: "Form1.cpp", text: mywaEnter },
      },
      {
        title: "9. El puente con WhatsApp (QR)",
        text: "Para usar su WhatsApp de siempre sin otra app, la demo lleva al lado wabridge, un programa en Go con la biblioteca whatsmeow (el protocolo de WhatsApp Web). La app lo arranca, le habla por stdin/stdout con una línea JSON por orden y enseña el código QR para vincularlo. Por él llegan los mensajes y los adjuntos, que se guardan en mensajes.jsonl y se juntan con los de WhatsApp Desktop sin repetirse. No es oficial, así que la app avisa del riesgo de bloqueo antes de activarlo.",
        code: { file: "main.go", text: mywaBridge },
      },
      {
        title: "10. Tareas desde un chat",
        text: "La fila «Tareas» la dibuja la misma lista de chats, arriba, con las pendientes; al pulsarla, la zona del chat cambia a la vista de tareas (pendientes primero, la más nueva arriba, y las hechas tachadas). «+ Tarea» en la cabecera toma el último mensaje que le escribieron y el clic derecho sobre un bocadillo, ese mensaje; cada tarea guarda el chat del que salió para volver a él. Se guardan en tareas.jsonl; las pruebas de la interfaz hacen los clics, también el derecho.",
        code: { file: "Form1.cpp", text: mywaTasks },
      },
      {
        title: "11. Seleccionar, buscar y subir",
        text: "La conversación la dibuja el código, así que seleccionar texto también: al dibujar cada línea se guarda dónde empieza cada letra, y el ratón se convierte en (mensaje, línea, letra). Arrastrar selecciona, el doble clic toma el mensaje entero y Cmd+C lo copia con sus saltos de línea. La rueda sube por el historial (al llegar arriba se cargan 200 mensajes más) y «🔍 Buscar» busca en todo el chat, resalta cada acierto y salta de uno a otro. Las tareas pendientes llevan una bolita verde, naranja o roja según su edad, también en el chat de la lista.",
        code: { file: "Form1.cpp", text: mywaSelect },
      },
      {
        title: "12. Otro idioma, banderas y stickers",
        text: "«🌐 Traducir» guarda, por contacto, el idioma (detectado o elegido). Lo recibido se traduce por tandas: la IA (con la misma función ai_ask que las sugerencias) devuelve un JSON con el idioma y una traducción por mensaje, que se guarda en traducciones.jsonl. Lo que escribe se traduce antes de enviarlo y su original queda debajo, en su bocadillo. La cabecera enseña la bandera y la hora local del país (por el prefijo del teléfono y la base de zonas horarias del sistema; en los grupos, la de quienes escriben). Los stickers son WebP: sips de macOS los pasa a PNG en otro hilo.",
        code: { file: "Form1.cpp", text: mywaTranslate },
      },
      {
        title: "13. El asistente: investigar un mensaje",
        text: "«🤖 Asistente», en la barra de apps, es un chat con la IA sobre sus chats. Cada pregunta lleva un resumen de los 60 chats más recientes (nombre, fecha, el principio del último mensaje, si espera respuesta, etiquetas, tareas y etapa del CRM) y, si nombra a alguien con @, su conversación, su ficha, su lead y sus tareas. El clic derecho sobre un mensaje de un cliente, «🤖 Investigar con la IA», abre el asistente con ese chat y ese mensaje. Con Claude, la petición lleva la herramienta de búsqueda en la web, por si hace falta algo de fuera; las respuestas listas se marcan entre «<<<RESPUESTA» y «>>>». Allí, Enter nunca envía nada por WhatsApp; las pruebas lo comprueban.",
        code: { file: "Form1.cpp", text: mywaAssist },
      },
      {
        title: "14. Los colores de la app",
        text: "Ver › Colores… (o ⚙️ Ajustes) abre una sola ficha con el tema, el color de la app, el fondo del chat y el de sus mensajes. Cada color es una paleta con su versión clara y oscura: el tema pone la base y apply_colors cambia encima el acento, los botones, lo resaltado, los bocadillos y el fondo. Los colores con significado (la edad de las tareas, las etapas del CRM, las etiquetas) no cambian. La prueba de la interfaz rellena la ficha, comprueba los colores en oscuro, que se guardan y que «Volver a los colores de siempre» los deja como estaban.",
        code: { file: "Form1.cpp", text: mywaColors },
      },
      {
        title: "15. Varios números en pestañas",
        text: "Cada número tiene su carpeta (la principal, la de siempre; los demás, cuentas/<id>) con su sesión de WhatsApp, sus mensajes, sus tareas, su CRM, sus fichas y sus etiquetas. Cada uno lleva su propio puente, todos a la vez: la clase Bridge ya no es única, cada puente guarda un número de generación distinto y sus líneas llegan a la ventana con el número del que vienen. Las del número que se ve siguen el camino de siempre; las de otro solo suman en su pestaña. Al cambiar de pestaña se cargan los datos de ese número; WhatsApp Desktop y el panel de cifras son del principal. Un candado del sistema impide dos puentes con la misma cuenta.",
        code: { file: "Form1.cpp", text: mywaAccounts },
      },
      {
        title: "16. El modo consola",
        text: "Archivo › Abrir el modo consola abre la Terminal con MyWhatsapp --console: la misma app, con todo, pero sin ventana. Se arranca igual que la ventana (los ajustes, los chats, los puentes de cada número) y lo que en la ventana es un diálogo se cambia por una pregunta en la terminal: confirmar, una ficha campo a campo, un menú numerado. Un hilo lee las órdenes (abrir, leer, enviar, sugerir, asistente, tareas, crm, panel, estados, cuentas…, en español o en inglés) y, mientras espera, la app sigue atendiendo al puente y a la IA: lo que llega (un mensaje nuevo, las respuestas propuestas, la del asistente) sale encima de la línea de la orden. El código QR para vincular se dibuja en la terminal con medios bloques, en negro sobre blanco. La prueba le pasa una lista de órdenes con los chats de ejemplo.",
        code: { file: "Form1.cpp", text: mywaConsole },
      },
    ],
  },
  cpp_minilang: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana con su menú, el temporizador, el campo para escribir, el botón Comprobar y la barra de estado; el código de Form1.cpp dibuja las unidades, los juegos y los resultados, lleva el progreso y los paquetes de idiomas, y deja la app en la barra de menús.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "El inicio, las lecciones, los resultados y los idiomas; al cerrarla, la app sigue en la barra de menús." },
        { name: "Menu1", kind: "Menu", text: "Archivo (lección siguiente, repaso, prueba de nivel, idiomas, importar), Ver (la meta diaria y la voz) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Cada segundo: las vidas que vuelven y la barra de menús al día." },
        { name: "Board", kind: "Frame", text: "Donde el código dibuja todo: las unidades, los juegos y los resultados (un Fl_Widget propio)." },
        { name: "Answer", kind: "Entry", text: "Para escribir la traducción o lo que se oye; Enter comprueba (Answer_enter)." },
        { name: "BtnCheck", kind: "Button", text: "Comprobar y Continuar (BtnCheck_click): verde si está bien, rojo si no." },
        { name: "Status", kind: "StatusBar", text: "El idioma, la unidad por la que va, la racha y la meta del día." },
      ],
      apis: [
        "Los paquetes de idiomas: un .json por idioma en la carpeta «paquetes», leído con un lector de JSON propio",
        "La distancia de Levenshtein: aceptar una errata o los acentos, avisando",
        "Repaso espaciado: cada frase vuelve a los 1, 2, 4, 7, 15 o 30 días según lo bien que se sabe",
        "say (macOS), lanzado con posix_spawn: la voz para escuchar y para oír lo que se acierta",
        "Runtime de Objective-C: la racha y la meta en la barra de menús, con la lección siguiente y el repaso",
        "Tatoeba (tatoeba.org, CC BY 2.0 FR): las frases del curso de 10.000 palabras, ordenadas por un script de Python",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): un Frame que ocupa la ventana (Board), dentro un Entry para escribir (Answer) y el botón Comprobar (BtnCheck), el Menu, el Timer y una StatusBar. El resto (las unidades, los juegos y los resultados) lo dibuja el código.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae cada componente y los métodos virtuales BtnCheck_click, Answer_enter, Tick_timer y Menu1_click, que Form1 sobrescribe. El campo y el botón se ponen encima del dibujo y el código los coloca según el juego.",
        shot: "generated",
      },
      {
        title: "3. Los idiomas son paquetes",
        text: "Cada idioma es un archivo .json con sus unidades (de A1 a C1) y sus frases, con las formas que valen separadas por «/» («I'm fine/I am fine»). Instalar uno escribe su archivo en la carpeta «paquetes»; al abrir, la app lee los que haya, y «Importar un paquete…» acepta los hechos por otros con el mismo formato. El curso de inglés trae 15 unidades y 180 frases; el de español, para quien habla inglés, las mismas al revés.",
        shot: "code",
        code: { file: "Form1.cpp", text: mlInstall },
      },
      {
        title: "4. Diez juegos por lección",
        text: "Cada unidad tiene tres lecciones. Una lección toma las frases nuevas de su parte de la unidad y dos de repaso, y arma diez juegos con un orden que va de reconocer a escribir: elegir la traducción, ordenar las palabras (con alguna de más para despistar), unir parejas, entender la frase, escribirla y escucharla. Sin voz en el equipo, escuchar pasa a escribir.",
        code: { file: "Form1.cpp", text: mlLesson },
      },
      {
        title: "5. Corregir con calma",
        text: "Las respuestas se comparan sin mayúsculas ni signos. Si solo faltan los acentos, vale avisando («Ojo con los acentos»); si hay una errata (una letra, o dos en frases largas), también vale y enseña cómo se escribe. Las palabras cortas no tienen margen: «no» y «na» no son lo mismo.",
        code: { file: "Form1.cpp", text: mlCheck },
      },
      {
        title: "6. Repaso, racha y vidas",
        text: "Cada frase guarda lo bien que se sabe y cuándo repasarla: bien, sube y tarda más en volver; mal, baja y vuelve hoy. La experiencia suma a la meta del día y la racha cuenta días seguidos (sin practicar ayer ni hoy, se pierde). Un fallo cuesta una vida y el juego vuelve al final; las vidas vuelven solas cada media hora. Las pruebas internas (DMS_MINILANG_SELFTEST) comprueban todo esto con fechas fijas, y las de la interfaz (DMS_MINILANG_UITEST) juegan lecciones enteras con clics.",
        code: { file: "Form1.cpp", text: mlRemember },
      },
      {
        title: "7. La voz y la barra de menús",
        text: "En macOS, say lee la frase con una voz del idioma (la busca entre las instaladas), más despacio con 🐢, y la anterior se calla al empezar otra. Al cerrar la ventana, MiniLang sigue en la barra de menús con la racha y lo que falta para la meta («🔥 6  15/20»); su menú abre la lección siguiente o un repaso rápido.",
        code: { file: "Form1.cpp", text: mlSpeak },
      },
      {
        title: "8. Un curso de 10.000 palabras, por temas",
        text: "El curso grande sale de Tatoeba, una colección libre de frases traducidas por personas (CC BY 2.0 FR). Un script de Python (scripts/demo-extra/minilang/build_course.py) lo ordena como un curso de verdad. De A1 a B1 sigue un programa: saludos, por favor y gracias, presentarse, el verbo to be (y luego sus negativas y preguntas), los números, la familia, el presente, el pasado, el futuro, los condicionales… La gramática de cada tema se reconoce en la frase con una expresión regular y el vocabulario, por sus palabras en inglés; de las frases que encajan toma, una a una, las cortas que traen una, dos o tres palabras nuevas (según el nivel), sin repetir siempre lo mismo. De B2 a C2, hasta las 10.000 palabras, las enseña de la más usada a la menos (contadas en dos millones de frases, sin nombres propios) y agrupa sus frases por la gramática del nivel o por el campo de la palabra en WordNet: personas, lugares, comer y beber, sentimientos… El resultado es un paquete .json que va dentro de la app; si ya tenía el curso anterior, lo cambia solo.",
        code: { file: "build_course.py", text: mlCourse },
      },
    ],
  },
  cpp_pass: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana con su menú, la barra de arriba (búsqueda y botones), el campo de la contraseña maestra, los diálogos de abrir y guardar y la barra de estado; el código de Form1.cpp trae toda la criptografía de KeePass escrita a mano, lee y escribe el formato KDBX y dibuja los grupos, las entradas y el bloqueo.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "La bienvenida, el bloqueo y la bóveda: grupos, entradas y la entrada elegida." },
        { name: "Menu1", kind: "Menu", text: "Archivo (nueva, abrir, guardar, bloquear), Contraseñas (entradas y grupos), Herramientas (generador, revisión, clave maestra, seguridad) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Cada segundo: vaciar el portapapeles a su hora y bloquear tras 5 minutos sin uso." },
        { name: "DlgOpen / DlgSave / DlgKey", kind: "OpenDialog / SaveDialog", text: "Abrir y guardar archivos .kdbx y elegir el archivo de clave." },
        { name: "Search", kind: "Entry", text: "Busca en títulos, usuarios, URL y notas mientras se escribe." },
        { name: "BtnAdd / BtnGen / BtnLock / BtnSave", kind: "Button", text: "Nueva entrada, generador, bloquear y guardar." },
        { name: "Board", kind: "Frame", text: "Donde el código dibuja todo (un Fl_Widget propio)." },
        { name: "Master / BtnUnlock", kind: "Password / Button", text: "La contraseña maestra y Desbloquear (Master_enter, BtnUnlock_click)." },
        { name: "Status", kind: "StatusBar", text: "El archivo, cuántas entradas y el cifrado y la derivación que usa." },
      ],
      apis: [
        "KDBX 4 (y lectura de KDBX 3.1): el formato de KeePass y KeePassXC",
        "AES-256-CBC, ChaCha20 y Salsa20; SHA-256, SHA-512 y HMAC-SHA-256; BLAKE2b; Argon2d y Argon2id, todo escrito en el código",
        "DEFLATE (gzip) para leer las bases de datos comprimidas",
        "arc4random_buf (macOS): el azar del sistema para las claves y el generador",
        "Probado con keepassxc-cli y pykeepass en los dos sentidos",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba, un Frame con la búsqueda y cuatro botones; debajo, otro Frame (Board) con el campo Password de la contraseña maestra y el botón Desbloquear; tres componentes de diálogo (OpenDialog y SaveDialog) para los archivos .kdbx y el de clave, el Menu, el Timer y la StatusBar.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae cada componente y los métodos virtuales BtnUnlock_click, Master_enter, BtnAdd_click, BtnGen_click, BtnLock_click, BtnSave_click, Tick_timer y Menu1_click. Los diálogos ya traen su título y su filtro (*.kdbx): DlgOpen.execute() devuelve la ruta elegida.",
        shot: "generated",
      },
      {
        title: "3. La clave: contraseña, archivo de clave y Argon2",
        text: "Como en KeePass, la clave compuesta es el SHA-256 de la contraseña y, si hay, el del archivo de clave (DMarlonPass lee y crea el XML 2.0 de KeePass). Después, la derivación la hace lenta a propósito: Argon2d o Argon2id con 64 MiB, o AES-KDF con millones de rondas. El tiempo de apertura se mide en el propio equipo al crear la base de datos.",
        shot: "code",
        code: { file: "Form1.cpp", text: psKey },
      },
      {
        title: "4. Argon2 sin bibliotecas",
        text: "Argon2 llena memoria con bloques de 1 KiB mezclados con BLAKE2b; este es su corazón, la función G de la RFC 9106. Las pruebas internas lo comprueban con los vectores oficiales de Argon2d, Argon2i y Argon2id, y hace 64 MiB en unos 130 ms.",
        code: { file: "Form1.cpp", text: psArgon },
      },
      {
        title: "5. El archivo: HMAC por bloques y AES o ChaCha20",
        text: "El encabezado va con su SHA-256 y su HMAC; el contenido, cifrado con AES-256-CBC o ChaCha20, se parte en bloques de 1 MiB y cada uno lleva su HMAC-SHA-256 con una clave propia. Si cambia un solo byte, no abre; si la contraseña no es la buena, falla el HMAC del encabezado. Cada vez que se guarda, la semilla, el vector inicial y la sal de Argon2 son nuevos.",
        code: { file: "Form1.cpp", text: psBlocks },
      },
      {
        title: "6. Las contraseñas, cifradas también dentro",
        text: "Dentro del archivo, el XML guarda las contraseñas cifradas otra vez con un flujo aparte (ChaCha20 en KDBX 4, Salsa20 en KDBX 3), en el orden del documento. DMarlonPass trabaja sobre ese mismo XML: lo que no conoce (iconos, adjuntos, campos propios, datos de otros programas) se guarda tal cual, y al editar, la versión anterior pasa al historial como en KeePass.",
        code: { file: "Form1.cpp", text: psProtect },
      },
      {
        title: "7. Comprobado con KeePassXC y pykeepass",
        text: "Las pruebas internas (DMS_PASS_SELFTEST) llevan dentro dos bases de datos de verdad: una creada con KeePassXC (KDBX 3.1, AES-KDF) y otra con pykeepass (KDBX 4, Argon2d, con un adjunto y un campo protegido). En el otro sentido, lo que guarda DMarlonPass (AES-256 y ChaCha20 con Argon2d, Argon2id o AES-KDF, con y sin archivo de clave) lo abren keepassxc-cli y pykeepass.",
        code: { file: "Form1.cpp", text: psTest },
      },
      {
        title: "8. Bloquear sin dejar rastro",
        text: "Al bloquear (a mano, con ⌘L o tras 5 minutos sin uso) se borra con ceros todo lo descifrado y la clave, de forma que el compilador no se lo salte; el portapapeles se vacía a los 20 segundos. Los archivos se escriben aparte y luego se renombran, con permisos solo para usted.",
        code: { file: "Form1.cpp", text: psLock },
      },
    ],
  },
  cpp_ccusage: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana con su menú, la barra de arriba (el origen, lo que se ve, el periodo y los botones), el reloj y la barra de estado; el código de Form1.cpp lee los registros de Claude Code o llama a la API de administración, calcula lo que cuesta cada mensaje y dibuja el panel con el mapa de calor.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "El panel: las cifras, el mapa de calor, las barras y las tablas." },
        { name: "Menu1", kind: "Menu", text: "Archivo (actualizar, exportar a CSV, ajustes, barra de menús, salir), Ver (coste, tokens, sesiones) y Ayuda (cómo funciona y los precios)." },
        { name: "Tick", kind: "Timer", text: "Cada segundo: la barra de estado, la medianoche y, cada 15 minutos, otra lectura." },
        { name: "Source / Metric / Period", kind: "Combobox", text: "De dónde salen los datos, qué se mide y el periodo de las tablas (Source_select, Metric_select, Period_select)." },
        { name: "BtnRefresh / BtnSettings / BtnBar", kind: "Button", text: "Actualizar ahora, los ajustes y minimizar a la barra de menús." },
        { name: "Board", kind: "Frame", text: "Donde el código pone el panel (un Fl_Widget propio que se dibuja entero)." },
        { name: "Status", kind: "StatusBar", text: "El origen, la hora de la última lectura y cuánto falta para la próxima, o cómo va la lectura." },
      ],
      apis: [
        "Los registros de Claude Code: un .jsonl por sesión en ~/.claude/projects, con el uso de cada respuesta",
        "La API de Claude Code Analytics (/v1/organizations/usage_report/claude_code) con una clave de administrador, por curl",
        "Los precios de la API de Anthropic por modelo: entrada, caché de 5 minutos y de 1 hora, lectura de la caché, salida y modo rápido",
        "NSStatusItem y NSMenu desde C++ con el runtime de Objective-C (objc_msgSend)",
        "Fl::awake para que los hilos que leen y bajan avisen a la ventana",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba, un Frame con tres Combobox (Origen, Ver y Periodo) y tres botones; debajo, otro Frame (Board) para el panel, el Menu, el Timer de un segundo y la StatusBar.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae cada componente y los métodos virtuales Source_select, Metric_select, Period_select, BtnRefresh_click, BtnSettings_click, BtnBar_click, Tick_timer y Menu1_click; Form1 los rellena y pone el panel dentro de Board.",
        shot: "generated",
      },
      {
        title: "3. Leer gigas sin copiarlos",
        text: "Los registros pesan gigas, y casi todo es el texto de las conversaciones. Cada línea se recorre sin copiarla: se leen solo las claves que interesan (el tipo, la fecha, la sesión, el modelo y el uso) y el resto se salta. Así, un texto que contenga «\"usage\"» no engaña: solo cuenta el uso de verdad, el del mensaje.",
        shot: "code",
        code: { file: "Form1.cpp", text: ccLite },
      },
      {
        title: "4. Cada mensaje, una vez",
        text: "Claude Code escribe la misma respuesta en varias líneas (una por trozo) y a veces en varios archivos: cada mensaje se cuenta una vez por su id y el de la petición. De cada archivo se recuerda hasta dónde se leyó, así que la siguiente lectura solo trae lo nuevo; una línea a medias se deja para la próxima vez. Comprobado con los registros de verdad contra un cálculo aparte en Python: los mismos mensajes y el mismo coste.",
        code: { file: "Form1.cpp", text: ccScan },
      },
      {
        title: "5. Lo que cuesta cada modelo",
        text: "El coste se calcula con el precio de cada modelo por millón de tokens: la entrada, la escritura en la caché de 5 minutos y de 1 hora, la lectura de la caché y la salida; el modo rápido cuesta el doble y Haiku 5.5 cambia de precio con más de 100.000 tokens de entrada. Con un plan Pro o Max no se paga así: es lo que costaría con la API.",
        code: { file: "Form1.cpp", text: ccPrice },
      },
      {
        title: "6. La API de Claude Code Analytics",
        text: "Con el origen «API de administración», la app pide cada día a /v1/organizations/usage_report/claude_code con su clave sk-ant-admin, página a página, en otro hilo. La clave va en un archivo de configuración de curl que solo lee usted, no en la línea de órdenes. Los días cerrados se guardan; hoy y ayer se vuelven a pedir.",
        code: { file: "Form1.cpp", text: ccApi },
      },
      {
        title: "7. El mapa de calor",
        text: "Como en GitHub: 53 columnas de semanas, de lunes a domingo, y cuatro tonos de verde según los cuartiles de los días con uso. Cada casilla se apunta para el ratón: al pasar por encima sale el día con sus cifras y al pulsarla, su detalle a la derecha.",
        code: { file: "Form1.cpp", text: ccHeat },
      },
      {
        title: "8. En la barra de menús",
        text: "El icono de la barra de menús es un NSStatusItem hecho desde C++ con objc_msgSend: lo gastado hoy junto al icono y un menú con la semana, el mes, los últimos 7 días y el gasto por modelo. Al cerrar la ventana, la app sale del Dock y sigue en la barra, leyendo cada 15 minutos.",
        code: { file: "Form1.cpp", text: ccBar },
      },
    ],
  },
  pascal_travel: {
    intro:
      "Se hizo en DMarlon Studio con el destino Pascal (Lazarus): el Diseñador pone la ventana con su menú, el panel de la izquierda con los campos, los combos, las casillas, las opciones y los botones, el reloj y la barra de estado; el código de Form1.pas llama a Claude Code, lee el plan y dibuja la imagen vertical y las páginas del dosier.",
    tech: {
      language: "Object Pascal (Free Pascal)",
      target: "Escritorio con Lazarus (LCL): destino Pascal del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "El panel de la izquierda y la vista previa." },
        { name: "Menu1", kind: "Menu", text: "Archivo (preparar, guardar, abrir y guardar el plan, el ejemplo), Ver (imagen o dosier) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Mientras Claude Code trabaja: el tiempo que lleva." },
        { name: "Origin / Dest", kind: "Entry", text: "El origen y el destino; Enter en el destino prepara el plan (Dest_enter)." },
        { name: "Days / Pace / Budget", kind: "Combobox", text: "Los días (1 a 14), el ritmo y el presupuesto." },
        { name: "ChkHistory… ChkKids", kind: "Checkbutton", text: "Lo que le interesa: van al encargo para Claude." },
        { name: "RadImage / RadDossier", kind: "Radiobutton", text: "Imagen vertical o dosier en PDF (RadImage_click, RadDossier_click)." },
        { name: "BtnPlan / BtnSave", kind: "Button", text: "Preparar el plan (o cancelarlo) y guardarlo." },
        { name: "Stage", kind: "Frame", text: "Donde el código pone la vista previa (un TPaintBox)." },
        { name: "Status", kind: "StatusBar", text: "El plan que se ve, el tiempo que tardó o el error." },
      ],
      apis: [
        "Claude Code: «claude -p --output-format json --json-schema …» con TProcess, en un TThread",
        "fpjson y jsonparser para leer el plan (structured_output)",
        "El lienzo de la LCL (TBitmap) para la imagen de 1080 × 1920 y las páginas A4",
        "fpPDF (fcl-pdf) para el dosier, con las páginas en JPEG",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino Pascal (Lazarus): a la izquierda, un Frame blanco con dos Entry (origen y destino), tres Combobox (días, ritmo y presupuesto), seis Checkbutton con los intereses, dos Radiobutton para el formato y dos Button; a la derecha, otro Frame (Stage) para la vista previa, el Menu, el Timer y la StatusBar.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase TFormDesign (pestaña «Pascal generado») crea cada componente y declara los métodos virtuales BtnPlan_click, BtnSave_click, RadImage_click, RadDossier_click, Dest_enter, Tick_timer y Menu1_click; TForm1 los rellena.",
        shot: "generated",
      },
      {
        title: "3. Claude Code desde la app",
        text: "El encargo (el origen, el destino, los días y lo demás) va a «claude -p» por la entrada estándar, en otro hilo. Con --json-schema, Claude Code responde con un objeto que sigue el esquema del plan; --tools= le quita las herramientas (solo escribe) y --no-session-persistence no guarda la sesión.",
        shot: "code",
        code: { file: "Form1.pas", text: trClaude },
      },
      {
        title: "4. Leer el plan",
        text: "La respuesta de «--output-format json» trae el plan ya validado en structured_output (o como texto en result) y, si algo falla, is_error con el motivo. Se lee con fpjson; los títulos de los días se limpian («Día 1: …») porque el número ya lo pone la app.",
        code: { file: "Form1.pas", text: trParse },
      },
      {
        title: "5. Una imagen vertical en la que todo quepa",
        text: "La imagen mide 1080 × 1920. Se mide antes de dibujar: con las descripciones en dos líneas, en una o sin ellas, y con la letra un poco más pequeña si hace falta; se dibuja con el mayor detalle que quepa. Un plan de dos días lleva todo; uno de siete, lo justo.",
        code: { file: "Form1.pas", text: trFit },
      },
      {
        title: "6. El dosier en PDF",
        text: "Cada página A4 se dibuja en el lienzo a 150 ppp (portada, una por día y los consejos), se guarda en JPEG y fpPDF la mete tal cual en el PDF (poUseRawJPEG): un dosier de cinco páginas pesa menos de 1 MB y se ve igual en cualquier lector.",
        code: { file: "Form1.pas", text: trPdf },
      },
    ],
  },
  cpp_radio: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana con su menú, la barra de búsqueda (el campo, el país y el botón), el reloj y la barra de estado; el código de Form1.cpp dibuja la mesa entera, busca en Radio Browser, lee lo que suena y hace sonar cada canal.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "La mesa: pantalla, mandos, canales y pads." },
        { name: "Menu1", kind: "Menu", text: "Archivo (grabar, carpeta de grabaciones), Canales (sonar, silenciar, vaciar, parar todo) y Ayuda." },
        { name: "Tick", kind: "Timer", text: "Diez veces por segundo: los fundidos, los medidores, el apagado y, cada 20 s, lo que suena." },
        { name: "Search / BtnSearch", kind: "Entry / Button", text: "Buscar emisoras por su nombre (Search_enter, BtnSearch_click)." },
        { name: "Country", kind: "Combobox", text: "El país de las emisoras (Country_select)." },
        { name: "Board", kind: "Frame", text: "Donde el código pone la mesa (un Fl_Widget propio)." },
        { name: "Status", kind: "StatusBar", text: "El canal elegido, lo que suena y la grabación." },
      ],
      apis: [
        "Radio Browser (api.radio-browser.info): una base de datos abierta de emisoras, por curl",
        "Los metadatos ICY de Shoutcast e Icecast (Icy-MetaData: 1, StreamTitle)",
        "AVPlayer (AVFoundation) desde C++ con el runtime de Objective-C, uno por canal",
        "ffplay (FFmpeg) en Windows y Linux",
        "curl también para grabar la emisora tal como llega",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK) y la ventana oscura: arriba, un Frame con el Entry de búsqueda, el Combobox del país y el botón; debajo, otro Frame (Board) para la mesa, el Menu, un Timer de 100 ms y la StatusBar.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae cada componente y los métodos virtuales Search_enter, BtnSearch_click, Country_select, Tick_timer y Menu1_click; Form1 los rellena y pone la mesa dentro de Board.",
        shot: "generated",
      },
      {
        title: "3. Buscar emisoras",
        text: "Cada pad de género busca en Radio Browser por su etiqueta (jazz, rock, news…), las más votadas primero y solo las que funcionan; con un país, solo las de ese país. La respuesta es JSON y se queda con las que tienen una dirección de audio válida.",
        shot: "code",
        code: { file: "Form1.cpp", text: rdSearch },
      },
      {
        title: "4. Lo que suena",
        text: "Cada 20 segundos, para los canales que suenan, se piden unos segundos de la emisora con «Icy-MetaData: 1»: el servidor intercala cada icy-metaint bytes un bloque con StreamTitle='Artista - Tema'. Probado con emisoras de verdad.",
        code: { file: "Form1.cpp", text: rdIcy },
      },
      {
        title: "5. Seis reproductores a la vez",
        text: "En macOS cada canal es un AVPlayer de AVFoundation, que se carga al vuelo y se usa desde C++ con objc_msgSend: initWithURL:, play, pause y setVolume:, cada uno con su volumen. En Windows y Linux, ffplay.",
        code: { file: "Form1.cpp", text: rdPlayer },
      },
      {
        title: "6. Fundidos y medidores",
        text: "Diez veces por segundo, el volumen de cada canal se acerca al que pide su fader por el general (o a cero si está en silencio), a la velocidad del mando de fundido; la emisora que se cambia se va apagando. Los medidores de la pantalla enseñan ese volumen.",
        code: { file: "Form1.cpp", text: rdFade },
      },
    ],
  },
  cpp_blocks: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana con su menú y un Timer de 16 ms (60 fotogramas por segundo); el código de Form1.cpp lleva el juego entero y lo dibuja todo, de la ciudad a las chispas.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "El juego: el pozo, los paneles, la ciudad y los efectos." },
        { name: "Menu1", kind: "Menu", text: "Juego (nueva partida, pausa, sonido, salir) y Ayuda (controles y acerca de)." },
        { name: "Tick", kind: "Timer", text: "Cada 16 ms: la caída, las teclas sostenidas, las chispas y el dibujo." },
        { name: "Board", kind: "Frame", text: "Donde el código pone el juego (un Fl_Widget propio que recibe el teclado)." },
      ],
      apis: [
        "FLTK: fl_draw para todo el dibujo y FL_KEYBOARD / FL_KEYUP para el teclado",
        "Sin bibliotecas de juegos: la lógica, las colisiones y la puntuación en el código",
        "afplay con los sonidos del sistema de macOS",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): un Frame (Board) que ocupa la ventana, el Menu y un Timer de 16 ms. Nada más: el resto se dibuja.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae el Frame y los métodos virtuales Tick_timer y Menu1_click; Form1 pone el juego dentro de Board y lo mueve con el reloj.",
        shot: "generated",
      },
      {
        title: "3. La bolsa de siete",
        text: "Las piezas no salen al azar sin más: se mete una de cada en una bolsa, se baraja y se sacan; cuando se acaba, otra bolsa. Así nunca pasa mucho sin la pieza larga.",
        shot: "code",
        code: { file: "Form1.cpp", text: nbBag },
      },
      {
        title: "4. Girar con rebote",
        text: "Al girar, si la pieza choca con la pared o con otros bloques, se prueba a empujarla una o dos columnas (o una fila arriba) antes de rendirse: es lo que deja girar pegado a la pared.",
        code: { file: "Form1.cpp", text: nbRotate },
      },
      {
        title: "5. Puntos, combos y niveles",
        text: "Al fijar la pieza se quitan las filas llenas: 100, 300, 500 u 800 puntos por el nivel, la mitad más si son dos de cuatro seguidas y un extra por combo. Cada 10 filas sube el nivel y la caída se acelera.",
        code: { file: "Form1.cpp", text: nbLock },
      },
      {
        title: "6. Teclas que se sostienen",
        text: "La repetición del teclado del sistema no vale para jugar: el juego guarda qué flecha está pulsada (FL_KEYBOARD y FL_KEYUP) y, en cada fotograma, la mueve sola tras 0,17 s, una columna cada 0,05 s.",
        code: { file: "Form1.cpp", text: nbKeys },
      },
    ],
  },
  pdf20: {
    intro:
      "Se hizo en DMarlon Studio con el destino Python (tkinter): el Diseñador pone la ventana con las 20 herramientas en etiquetas pulsables, la lista de archivos, el marco de las opciones, el Lienzo de la vista previa y los botones; el código de app.py lleva las 20 herramientas, cada una una función que se puede probar sin ventana.",
    tech: {
      language: "Python 3",
      target: "Escritorio con tkinter: destino Python del estudio, una app para macOS y Windows (con PyInstaller)",
      components: [
        { name: "Form1", kind: "Ventana", text: "Las herramientas a la izquierda, los archivos y opciones en el centro y la vista previa a la derecha." },
        { name: "BtnT1 … BtnT20", kind: "Label", text: "Las 20 herramientas: etiquetas pulsables de colores (BtnT1_click…)." },
        { name: "Files", kind: "Listbox", text: "Los archivos elegidos, en orden (Files_select)." },
        { name: "Opts", kind: "Frame", text: "Donde el código pone las opciones de cada herramienta." },
        { name: "Preview", kind: "Canvas", text: "La vista previa: clic y arrastre para poner textos, notas, recuadros o la firma (Preview_mouse_down, Preview_drag, Preview_mouse_up)." },
        { name: "BtnRun", kind: "Button", text: "Hacerlo (en otro hilo)." },
        { name: "Status", kind: "StatusBar", text: "Lo que se está haciendo y lo que salió." },
      ],
      apis: [
        "pypdf: unir, dividir, girar, anotar, cifrar con AES-256, comprimir",
        "pypdfium2: pintar las páginas (vista previa, imágenes, censura)",
        "reportlab: lo que se dibuja encima (marcas, números, textos) y Word/Excel a PDF",
        "python-docx, openpyxl, python-pptx y pdfminer.six: Word, Excel y PowerPoint",
        "pyHanko: firma PAdES y su verificación",
        "Vision de macOS (pyobjc): el OCR",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino Python (tkinter): un Frame oscuro con 20 Label pulsables en cinco grupos, un Listbox para los archivos, un Frame para las opciones, un Canvas para la vista previa con sus eventos de ratón, los botones y la StatusBar.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «Python generado») crea cada componente y enlaza sus eventos con los métodos de Form1: BtnT1_click a BtnT20_click, Files_select, Preview_mouse_down, Preview_drag, Preview_mouse_up, BtnRun_click…",
        shot: "generated",
      },
      {
        title: "3. Dibujar encima de una página",
        text: "Marcas de agua, números, textos y el OCR usan el mismo truco: se dibuja con reportlab una página transparente del mismo tamaño y pypdf la funde con la original. Si la página está girada, antes se pasa el giro al contenido.",
        shot: "code",
        code: { file: "app.py", text: p20Stamp },
      },
      {
        title: "4. Censurar de verdad",
        text: "Tapar con un recuadro negro no basta: el texto seguiría debajo. Las páginas tocadas se pintan como imagen con pypdfium2, se rellenan los recuadros y la página pasa a ser esa imagen; lo de debajo desaparece del archivo. Las palabras se buscan con pdfminer.six, letra a letra.",
        code: { file: "app.py", text: p20Redact },
      },
      {
        title: "5. Firma digital verificable",
        text: "La primera vez se crea un certificado propio (RSA de 2048 bits) que se guarda solo para el usuario; pyHanko firma el PDF en PAdES con un sello visible y la firma dibujada. La verificación comprueba que nada ha cambiado desde que se firmó.",
        code: { file: "app.py", text: p20Sign },
      },
      {
        title: "6. OCR con el texto en su sitio",
        text: "Cada página escaneada se pinta a 300 ppp y Vision de macOS reconoce las líneas con sus recuadros. Cada línea se escribe invisible (modo de texto 3) y estirada a su ancho: el PDF se ve igual, pero se puede buscar y copiar.",
        code: { file: "app.py", text: p20Ocr },
      },
    ],
  },
  cpp_bc3: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la barra con la búsqueda y los botones, los dos marcos del árbol y del detalle, la barra de estado, el menú y los diálogos de abrir y guardar; el código de Form1.cpp lee el formato FIEBDC-3, calcula los precios y crea el árbol, las tablas y el resumen.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "El visor: carga el .bc3, llena el árbol y enseña el detalle." },
        { name: "Menu1", kind: "Menu", text: "Archivo (abrir, ejemplo, exportar, salir), Ver (buscar, abrir y cerrar capítulos, resumen) y Ayuda." },
        { name: "Search", kind: "Entry", text: "La búsqueda por código o texto; Intro pasa al siguiente resultado." },
        { name: "BtnOpen, BtnSample, BtnExport", kind: "Button", text: "Abrir un .bc3, abrir el ejemplo y exportar a CSV." },
        { name: "TreeHost, DetailHost", kind: "Frame", text: "Donde el código pone el árbol (Fl_Tree) y el detalle (cabecera, Fl_Tabs y tablas)." },
        { name: "DlgOpen, DlgSave", kind: "OpenDialog / SaveDialog", text: "Los diálogos nativos para elegir el .bc3 y el CSV." },
        { name: "Status", kind: "StatusBar", text: "El archivo, el formato, el programa, los conceptos y el total." },
      ],
      apis: [
        "FLTK: Fl_Tree con nodos propios (Fl_Tree_Item::draw_item_content), Fl_Table_Row, Fl_Tabs y Fl_Text_Display",
        "El formato FIEBDC-3 leído en el código, sin bibliotecas: registros, juegos de caracteres y cálculos",
        "fl_open_callback: abrir un .bc3 desde el Finder; arrastrar y soltar sobre el árbol",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba un Frame con el título, la búsqueda (Entry) y tres botones; debajo, dos Frames para el árbol y el detalle; la barra de estado, el Menu y los diálogos de abrir y guardar.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae los widgets y los métodos virtuales Search_enter, BtnOpen_click, BtnSample_click, BtnExport_click y Menu1_click; Form1 crea dentro de los marcos el Fl_Tree, las pestañas y las tablas.",
        shot: "generated",
      },
      {
        title: "3. Los acentos de cada programa",
        text: "FIEBDC-3 dice en el registro ~V su juego de caracteres: 850 (el de por defecto), 437 o ANSI. Se pasa todo a UTF-8 con una tabla por juego; si el archivo ya viene en UTF-8, se respeta.",
        shot: "code",
        code: { file: "Form1.cpp", text: bcDecode },
      },
      {
        title: "4. Porcentajes con máscara",
        text: "Un concepto con % (medios auxiliares, herramientas…) no tiene precio propio: se aplica a las líneas anteriores de la descomposición. Lo que va antes del % es una máscara: «MO%AUX» solo suma las líneas cuyo código empieza por «MO».",
        code: { file: "Form1.cpp", text: bcPercent },
      },
      {
        title: "5. Mediciones con subtotales y fórmulas",
        text: "Cada línea de medición multiplica las unidades, la longitud, la anchura y la altura que traiga. El tipo 1 es un subtotal parcial, el 2 uno acumulado y el 3 una fórmula con a, b, c y d, que evalúa un pequeño analizador.",
        code: { file: "Form1.cpp", text: bcMeasure },
      },
      {
        title: "6. ¿Los costes indirectos van dentro?",
        text: "Unos programas dejan el CI del registro ~K dentro de cada partida y otros no. El visor calcula el total de las dos maneras y se queda con la que cuadra con el importe del archivo; si nada cuadra, lo avisa en la cabecera.",
        code: { file: "Form1.cpp", text: bcCi },
      },
    ],
  },
  cpp_tower: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la barra con el filtro, el orden, la búsqueda, la casilla de avisos y los botones, el marco donde van las filas, la barra de estado, el menú y el reloj de cada segundo; el código de Form1.cpp lee las sesiones de Claude Code en otro hilo, dibuja las filas con su robot, abre el servidor de los agentes y pone el icono en la barra de menús.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "La torre de control: lee las sesiones, pinta las filas, avisa y vive en la barra de menús." },
        { name: "Menu1", kind: "Menu", text: "Archivo (actualizar, instrucciones para los agentes, barra de menús, salir), Ver (qué sesiones, abrir y cerrar el detalle) y Ayuda." },
        { name: "Filter, Sort", kind: "Combobox", text: "Solo las abiertas, las de las últimas 24 h o las de 7 días; y el orden: actividad, estado o proyecto." },
        { name: "Search", kind: "Entry", text: "Busca al escribir en el proyecto, el título, la rama, el modelo y lo que hace ahora." },
        { name: "Notify", kind: "Checkbutton", text: "Avisar cuando una sesión que trabajaba termina o pregunta algo." },
        { name: "BtnAgents, BtnBar", kind: "Button", text: "Las instrucciones para los agentes y minimizar a la barra de menús." },
        { name: "Board", kind: "Frame", text: "Donde el código pone un Fl_Scroll con las filas dibujadas." },
        { name: "Tick", kind: "Timer", text: "Cada segundo, los relojes de las filas." },
        { name: "Status", kind: "StatusBar", text: "La carpeta de Claude Code, la hora de la última lectura y la dirección del servidor de los agentes." },
      ],
      apis: [
        "Los archivos de Claude Code: ~/.claude/sessions/<pid>.json (las abiertas, ocupadas o esperando) y los .jsonl de cada conversación y de sus subagentes",
        "Un hilo que lee cada dos segundos solo lo nuevo de cada archivo y avisa a la ventana con Fl::awake",
        "Un servidor HTTP mínimo con sockets en 127.0.0.1 para los informes de los agentes (POST, GET y DELETE)",
        "NSStatusItem y NSMenu desde C++ con el runtime de Objective-C; osascript para los avisos de macOS",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba un Frame oscuro con los combos Filter y Sort, la búsqueda (Entry), la casilla Notify y dos botones; debajo, el Frame Board para las filas; la barra de estado, el Menu y un Timer de un segundo.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae los widgets y los métodos virtuales Filter_select, Sort_select, Search_enter, Notify_click, BtnAgents_click, BtnBar_click, Tick_timer y Menu1_click; Form1 los sobrescribe y pone dentro de Board el Fl_Scroll con las filas.",
        shot: "generated",
      },
      {
        title: "3. Qué sesiones están abiertas",
        text: "Claude Code deja un archivo por sesión abierta en ~/.claude/sessions con su proceso, su carpeta y si está ocupada («busy») o esperando («idle»). Si el proceso sigue vivo, se busca su conversación en ~/.claude/projects (la carpeta es la ruta con «-» en lugar de «/» y «.»).",
        shot: "code",
        code: { file: "Form1.cpp", text: twScan },
      },
      {
        title: "4. Leer solo lo nuevo",
        text: "Las conversaciones pesan decenas de megas. Cada archivo se lee una vez y se guarda hasta dónde se llegó; cada dos segundos solo se leen las líneas nuevas. La primera lectura de un día entero tarda unos segundos; las siguientes, milisegundos.",
        code: { file: "Form1.cpp", text: twRead },
      },
      {
        title: "5. Los tokens, una vez por mensaje",
        text: "Claude Code escribe un registro por cada bloque de la respuesta (el texto y cada herramienta), todos con el mismo uso de tokens. Para no contarlos dos veces se guarda el id de cada mensaje; el coste se estima con el precio de cada modelo en la API.",
        code: { file: "Form1.cpp", text: twTokens },
      },
      {
        title: "6. Trabaja, te espera o te pregunta",
        text: "El estado sale del registro (ocupada o esperando) y de la conversación: una pregunta sin contestar (AskUserQuestion o un plan para aprobar) es «Te pregunta»; un turno terminado, «Te espera»; más de 30 minutos sin nada, «En reposo».",
        code: { file: "Form1.cpp", text: twSettle },
      },
      {
        title: "7. Los informes de los agentes",
        text: "Un servidor que solo escucha en 127.0.0.1 recibe un POST con el mismo JSON que la torre de control web (agente, rol, estado, tarea, url, hechas y pendientes, también con las claves en inglés). Cada informe sustituye al anterior del mismo agente y sale como otra fila.",
        code: { file: "Form1.cpp", text: twPost },
      },
      {
        title: "8. El robot de cada fila",
        text: "Las filas se dibujan con fl_draw: el robot se mueve arriba y abajo mientras trabaja, cierra los ojos al esperar, lleva un bocadillo con «?» si te pregunta y ojos en cruz si hay un error. Con tareas va hacia la meta; sin ellas, hacia «ahora» en la última hora de trabajo.",
        code: { file: "Form1.cpp", text: twRobot },
      },
    ],
  },
  cpp_capture: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la barra de herramientas (capturar, las diez herramientas, deshacer, los colores y el grosor), el marco del lienzo, el panel con el prompt general, la lista de capturas del PDF, el comentario y sus botones, la barra de estado y el menú; el código de Form1.cpp dibuja el lienzo de marcas, captura la pantalla, escribe el PDF a mano y pone la cámara en la barra de menús de macOS y junto al reloj de Windows.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "Captura y prompt: el lienzo, el panel del PDF y la cámara de la barra." },
        { name: "Menu1", kind: "Menu", text: "Archivo (capturar, abrir, guardar, copiar, exportar el PDF, copiar el prompt, minimizar a la barra), Edición (deshacer, rehacer, borrar las marcas) y Ayuda." },
        { name: "BtnArea, BtnWindow, BtnScreen", kind: "Button", text: "Capturar un área, una ventana o la pantalla entera." },
        { name: "ToolPen … ToolCrop", kind: "Button", text: "Las diez herramientas: lápiz, resaltador, flecha, línea, rectángulo, óvalo, texto, números de paso, pixelar y recortar (también con P, H, A, L, R, O, T, N, B y C)." },
        { name: "BtnUndo, BtnRedo", kind: "Button", text: "Deshacer y rehacer las marcas (⌘Z y ⇧⌘Z)." },
        { name: "Color1 … Color6, Size", kind: "Button, Combobox", text: "Los seis colores y el grosor del trazo y de la letra (fino, medio, grueso)." },
        { name: "Board", kind: "Frame", text: "Donde el código pone el lienzo que dibuja la captura y sus marcas." },
        { name: "Prompt, Comment", kind: "Text", text: "El prompt general (la portada del PDF) y el comentario de cada captura." },
        { name: "Shots, BtnUp, BtnDown, BtnRemove", kind: "Listbox, Button", text: "Las capturas del PDF con su comentario: elegir una la abre para seguir marcándola; subir, bajar y quitar." },
        { name: "BtnAdd, BtnSave, BtnCopy, BtnPreview", kind: "Button", text: "Añadir al PDF (o actualizar), guardar la imagen marcada, copiarla y abrirla en Vista Previa." },
        { name: "Editable, BtnPdf, BtnPrompt", kind: "Checkbutton, Button", text: "Comentarios editables en el PDF, exportarlo y copiar el prompt." },
        { name: "Status", kind: "StatusBar", text: "Dónde se guardó cada cosa y cuántas capturas hay en el PDF." },
      ],
      apis: [
        "screencapture de macOS (la captura del sistema, con área y ventana) lanzado con posix_spawn; en Windows, BitBlt de GDI y EnumWindows para las ventanas",
        "NSStatusItem y NSMenu desde C++ con el runtime de Objective-C; los atajos globales con RegisterEventHotKey (Carbon, con dlsym); en Windows, Shell_NotifyIconW y RegisterHotKey",
        "Fl_Image_Surface para la imagen final, Fl_Copy_Surface para el portapapeles y fl_write_png para guardarla",
        "Un PDF escrito a mano: Helvetica con WinAnsi, las imágenes en PNG tal cual (FlateDecode con /Predictor 15) y un AcroForm con campos de texto de varias líneas",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba un Frame con los botones de capturar, las diez herramientas, deshacer y rehacer, seis botones de color y el Combobox del grosor; a la izquierda, el Frame Board para el lienzo; a la derecha, otro Frame con el prompt general (Text), la lista de capturas (Listbox), el comentario (Text) y sus botones; la barra de estado y el Menu.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae los widgets y los métodos virtuales BtnArea_click, ToolArrow_click, Color1_click, Size_select, Shots_select, BtnAdd_click, BtnPdf_click, Menu1_click…; Form1 los sobrescribe y pone dentro de Board el lienzo de marcas.",
        shot: "generated",
      },
      {
        title: "3. Capturar con la herramienta del sistema",
        text: "En macOS se lanza screencapture, la misma captura de ⇧⌘4: -i para elegir un área (la barra espaciadora pasa a ventana) y -W para empezar por la ventana. La ventana se esconde para no salir en la foto y la app espera sin bloquearse, con Fl::wait, a que el proceso termine; si no hay archivo, se canceló con Esc.",
        shot: "code",
        code: { file: "Form1.cpp", text: cpCapture },
      },
      {
        title: "4. La cámara en la barra y los atajos",
        text: "El icono es un NSStatusItem con el símbolo camera.fill, hecho desde C++ con objc_msgSend. Los atajos ⌃⌥⌘4, 5 y 3 funcionan desde cualquier app con RegisterEventHotKey: Carbon ya está cargado en toda app de Cocoa, así que se busca con dlsym y no hace falta enlazarlo.",
        code: { file: "Form1.cpp", text: cpHotkeys },
      },
      {
        title: "5. Un resaltador transparente",
        text: "FLTK no dibuja líneas semitransparentes: el trazo del resaltador se rasteriza en una imagen RGBA (cápsulas con el borde suavizado) y se dibuja encima con su transparencia. Las mismas funciones dibujan el lienzo escalado y la imagen final a tamaño real con Fl_Image_Surface.",
        code: { file: "Form1.cpp", text: cpMark },
      },
      {
        title: "6. El PDF, a mano",
        text: "Sin bibliotecas: los PNG ya van comprimidos con zlib y el PDF entiende esos datos con el predictor de PNG, así que se copian los bloques IDAT tal cual. Cada página lleva la imagen ajustada y el comentario como campo de formulario (/FT /Tx) con su aspecto, que se puede reescribir en Vista Previa o Acrobat.",
        code: { file: "Form1.cpp", text: cpPng },
      },
      {
        title: "7. Elegir el área en Windows",
        text: "Windows no tiene un screencapture de línea de órdenes: se toma la pantalla con BitBlt y se abre encima una ventana sin bordes con esa imagen oscurecida, donde se arrastra el área o se pulsa una ventana (las de EnumWindows, de delante a atrás). Esc cancela.",
        code: { file: "Form1.cpp", text: cpOverlay },
      },
    ],
  },
  cpp_docsync: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la barra de arriba (servidores, añadir carpeta, cada cuánto, sincronizar, abrir al iniciar sesión y minimizar a la barra), el marco de la lista, la barra de estado, el menú y el reloj de cada segundo; el código de Form1.cpp compara cada carpeta del equipo con la suya de Documentos, sube y baja con curl en otro hilo, dibuja la lista y pone la caja verde en la barra de menús de macOS y en el área de notificación de Windows.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "Las carpetas sincronizadas: las compara, sube y baja, y vive en la barra." },
        { name: "Menu1", kind: "Menu", text: "Archivo (sincronizar ahora, añadir carpeta, servidores de Odoo, ver el historial, minimizar a la barra, salir) y Ayuda." },
        { name: "BtnServers, BtnAdd", kind: "Button", text: "Los servidores de Odoo (dirección, base de datos y clave API, que va al Llavero) y una carpeta nueva, también con el enlace de una carpeta." },
        { name: "Every", kind: "Combobox", text: "Cada cuánto: cada 1, 5, 15, 30 o 60 minutos, o solo a mano." },
        { name: "BtnSync, BtnBar", kind: "Button", text: "Sincronizar todo ahora y minimizar a la barra." },
        { name: "Login", kind: "Checkbutton", text: "Abrir al iniciar sesión, ya en la barra." },
        { name: "Board", kind: "Frame", text: "Donde el código dibuja una tarjeta por carpeta: la del equipo, la de Odoo, el sentido, el estado y sus botones." },
        { name: "Tick", kind: "Timer", text: "Cada segundo: el progreso y, cuando toca, la sincronización." },
        { name: "Status", kind: "StatusBar", text: "Cuántas carpetas, la próxima sincronización y la última." },
      ],
      apis: [
        "La API JSON-2 de Odoo 19 y 20 con una clave API: POST /json/2/falcon.document/search_read, read, create, write y action_trash, con Authorization: Bearer y X-Odoo-Database",
        "El enlace de una carpeta (falcon_document 20.0.1.1.9, «Sincronizar con un equipo»): las mismas llamadas en /falcon_document/sync/1/, solo en esa carpeta y revocable",
        "curl (el de macOS y el de Windows 10 y posteriores) con un archivo de configuración que solo lee el usuario y el cuerpo en otro archivo (--data-binary @); un hilo que avisa a la ventana con Fl::awake",
        "NSStatusItem, NSMenu y una NSImage dibujada píxel a píxel desde C++ con el runtime de Objective-C; en Windows, Shell_NotifyIconW con un HICON de CreateIconIndirect, TrackPopupMenu y sus globos",
        "El Llavero de macOS (security) para las claves; abrir al iniciar sesión con un LaunchAgent en macOS y la clave Run del registro en Windows",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba un Frame con los botones Servidores y Añadir carpeta, el combo de cada cuánto, Sincronizar, la casilla de abrir al iniciar sesión y Minimizar a la barra; debajo, el Frame Board para la lista; la barra de estado, el Menu y un Timer de un segundo.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae los widgets y los métodos virtuales BtnServers_click, BtnAdd_click, Every_select, BtnSync_click, Login_click, BtnBar_click, Tick_timer y Menu1_click; Form1 los sobrescribe y pone dentro de Board la lista dibujada.",
        shot: "generated",
      },
      {
        title: "3. Qué hacer con cada archivo",
        text: "Cada vez se juntan tres listas por ruta (en minúsculas): lo que hay en el equipo (fecha y tamaño), lo que hay en Odoo (write_date y tamaño) y lo que había la última vez que quedaron iguales. Con ellas se sabe qué cambió y dónde: se sube, se baja, se borra en el otro lado (a su papelera) o, si cambió en los dos, se quedan los dos. Solo subir y solo bajar usan la misma tabla.",
        shot: "code",
        code: { file: "Form1.cpp", text: dsPlan },
      },
      {
        title: "4. La API de Odoo con curl",
        text: "C++ no trae cliente HTTP: cada llamada es curl con un archivo de configuración (la dirección, la cabecera Authorization: Bearer, la base de datos y el cuerpo en otro archivo), escritos con permisos 0600 y borrados al terminar; así la clave no sale en la lista de procesos. Un archivo bajado va primero a un .dspart y solo se renombra cuando llega entero.",
        code: { file: "Form1.cpp", text: dsRpc },
      },
      {
        title: "5. El enlace de una carpeta",
        text: "Sin clave API: en Odoo, una carpeta con «Sincronizar con un equipo» da un enlace que se muestra una vez. La app lo lee (la dirección, la base de datos y, tras el #, la clave, que un navegador nunca manda al servidor) y hace las mismas llamadas en otra ruta, que solo llega a esa carpeta y sus subcarpetas, como quien hizo el enlace. Si se revoca, deja de funcionar al momento.",
        code: { file: "Form1.cpp", text: dsLink },
      },
      {
        title: "6. La caja verde",
        text: "El icono se dibuja en código: tres caras de una caja (la tapa clara, los lados más oscuros) y una cinta, con 16 muestras por píxel para los bordes suaves; un punto azul mientras sincroniza y rojo si algo falló. El mismo dibujo va a la barra de menús de macOS (una NSImage para Retina), a la bandeja de Windows (un HICON) y a la ventana.",
        code: { file: "Form1.cpp", text: dsBox },
      },
    ],
  },
  cpp_budget: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone la ventana, el menú, el buscador de la barra de arriba, los diálogos de abrir y guardar, el sitio de la cinta y del área de trabajo y la barra de estado; el código de Form1.cpp crea la cinta, el árbol, las tablas, el visor BIM, el Gantt y los gráficos, lee y escribe BC3, Excel y XML, y guarda la obra en SQLite.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "Presupuestos de obra: la cinta, los paneles y los presupuestos abiertos en pestañas." },
        { name: "Menu1", kind: "Menu", text: "Archivo (nuevo, abrir, guardar, importar y exportar BC3, Excel, Plantilla 2000 y XML), Edición (deshacer, copiar, pegar, duplicar, eliminar, buscar), Ver (también el asistente IA y su clave), Informes (cálculo APU y los informes en PDF y Excel) y Ayuda." },
        { name: "DlgOpen, DlgSave", kind: "OpenDialog, SaveDialog", text: "Abrir una obra (SQLite, BC3 o Excel) y guardarla en SQLite." },
        { name: "TopBar, Search", kind: "Frame, Entry", text: "La barra oscura de arriba con el buscador de toda la obra (Intro: el siguiente resultado)." },
        { name: "RibbonHost", kind: "Frame", text: "Donde el código pone la cinta con sus pestañas y botones dibujados." },
        { name: "WorkHost", kind: "Frame", text: "Donde van el árbol, la tabla o el Gantt, el visor BIM y el panel de abajo." },
        { name: "Status", kind: "StatusBar", text: "Coste, venta y margen de la obra y el último aviso." },
      ],
      apis: [
        "FIEBDC-3 (BC3) leído y escrito a mano: ~V, ~K, ~C, ~D, ~M, ~T, ~X y ~L, en los juegos 850, 437, ANSI y UTF-8",
        "Excel (.xlsx) escrito y leído a mano: un ZIP con deflate propio y el XML de SpreadsheetML, con tablas y fórmulas (Excel BIM30 y Plantilla 2000)",
        "SQLite cargado en tiempo de ejecución (dlopen en macOS y Linux, LoadLibrary con winsqlite3.dll en Windows), sin enlazarlo",
        "Programación por el método del camino crítico (pasada hacia delante y hacia atrás) con vínculos FC, CC, FF y CF, calendario laboral y valor ganado",
        "El portapapeles del sistema (Fl::copy y Fl::paste) para copiar entre presupuestos, ventanas y bases de precios de la web",
        "PDF 1.4 escrito a mano (Helvetica en WinAnsi, varias páginas) para los informes APU y de presupuesto en formato estándar",
        "La API de mensajes de Anthropic (Claude Opus 5.5) en streaming con curl en otro hilo, la clave en el Llavero de macOS y Fl::awake para pasar el texto a la ventana",
        "Fl_Table_Row, Fl_Tree y dibujo propio con fl_* para la cinta, los iconos, el Gantt, el histograma y la curva S, en modo claro y oscuro",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): el Menu, los diálogos de abrir y guardar, la barra oscura de arriba (Frame) con el buscador (Entry), un Frame para la cinta, otro para el área de trabajo y la barra de estado. Lo demás lo crea el código, porque una cinta y un Gantt no son componentes del Diseñador.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae los widgets y los métodos virtuales form_create, form_close, Search_enter y Menu1_click; Form1 los sobrescribe, monta la cinta dentro de RibbonHost y los paneles dentro de WorkHost.",
        shot: "generated",
      },
      {
        title: "3. La cinta, como datos",
        text: "Cada pestaña de la cinta es una lista de grupos y cada botón, su icono, su acción, su texto y su color. Los iconos se dibujan con fl_* (no hay imágenes), así que se ven bien a cualquier escala y en modo oscuro; un botón se apaga solo cuando su acción no se puede hacer.",
        shot: "code",
        code: { file: "Form1.cpp", text: pbRibbon },
      },
      {
        title: "4. Los iconos del árbol",
        text: "El árbol es un Fl_Tree con sus propios elementos: cada uno dibuja el icono de su naturaleza (cuatro cuadros verdes para el capítulo, una lista amarilla para la partida, una «m» para el material, una persona para la mano de obra…), el código, el nombre y el importe.",
        code: { file: "Form1.cpp", text: pbGlyph },
      },
      {
        title: "5. Precios y redondeo",
        text: "Cada línea se redondea como en el programa de origen, y los porcentajes (medios auxiliares, costes indirectos) se aplican a las líneas anteriores que empiezan por su máscara. Un % con rendimiento 0 en el BC3 lleva el porcentaje en su precio: con esa regla, las obras reales cuadran.",
        code: { file: "Form1.cpp", text: pbPct },
      },
      {
        title: "6. SQLite sin enlazarlo",
        text: "La obra se guarda en SQLite, pero la app no lo enlaza: busca la biblioteca del sistema al arrancar (la de macOS, o winsqlite3.dll de Windows) y toma sus funciones con dlsym o GetProcAddress. Así el ejecutable no depende de nada más que de FLTK.",
        code: { file: "Form1.cpp", text: pbSqlite },
      },
      {
        title: "7. La programación de obra",
        text: "La duración de cada partida sale de las horas de su descompuesto. Luego, un orden topológico de los vínculos (rompiendo los ciclos) y la pasada hacia delante, con los cuatro tipos de vínculo y los desfases en días laborables, naturales o porcentaje; la pasada hacia atrás da las holguras y el camino crítico.",
        code: { file: "Form1.cpp", text: pbYield + "\n\n" + pbForward },
      },
      {
        title: "8. El APU y los informes en PDF",
        text: "En el cálculo APU, cada partida guarda su rendimiento y cada línea su cuadrilla; la cantidad sale de cuadrilla × jornada ÷ rendimiento, y la herramienta menor es un % que solo cuenta la mano de obra. El cierre suma el AIU (administración, imprevistos y utilidad) y el IVA sobre la utilidad. Los informes «APU formato estándar» y «Presupuesto formato estándar» se arman una vez como filas y se escriben en Excel (SpreadsheetML) o en PDF, escrito a mano sin bibliotecas: páginas A4, la tabla con su cabecera en cada página y el pie con el número de página.",
        code: { file: "Form1.cpp", text: pbApu },
      },
      {
        title: "9. La certificación de obra",
        text: "Cada certificación guarda solo la cantidad de su periodo por partida, con la clave «capítulo\\partida» (la misma partida puede ir en dos capítulos). Lo anterior es la suma de las certificaciones previas, lo actual lo que se escribe y lo a origen la suma de los dos; todo se valora al precio del presupuesto y se cierra igual que él, con la retención de garantía y el líquido a percibir. Según el avance toma el % físico del seguimiento de la programación; el informe usa las mismas filas que el APU, en PDF o Excel.",
        code: { file: "Form1.cpp", text: pbCert },
      },
      {
        title: "10. El asistente IA",
        text: "La pestaña IA habla con la API de mensajes de Anthropic con curl, que ya trae macOS y Windows: la clave va en un archivo de órdenes que solo lee el usuario (y guardada en el Llavero), nunca en la línea de órdenes. La respuesta llega en streaming (SSE) en otro hilo y cada trozo pasa a la ventana con Fl::awake. Las instrucciones no cambian en toda la conversación y los datos de la obra van en el mensaje del usuario solo cuando cambian, así la caché del prompt se aprovecha. El chat se dibuja a mano: burbujas, viñetas y una caja donde Intro envía.",
        code: { file: "Form1.cpp", text: pbAi },
      },
      {
        title: "11. La licencia",
        text: "El código es público con la licencia PolyForm Noncommercial: gratis para aprender y para fines no comerciales. El uso profesional se activa con una clave que lleva los datos del titular firmados con Ed25519; la app trae solo la clave pública y comprueba la firma en el equipo, sin conexión, con SHA-512 y Ed25519 escritos en C++ sin librerías y probados con los vectores del RFC 8032. Las claves se firman con un script de Node (una a una o todas las de un JSON) y la privada nunca sale del equipo de quien las vende. Sin licencia profesional, los PDF llevan «Licencia educativa · uso no comercial» al pie.",
        code: { file: "Form1.cpp", text: pbLic },
      },
      {
        title: "12. Los libros de Excel",
        text: "La pestaña Documentos abre libros de Excel en pestañas junto a las obras, con una hoja dibujada a mano en FLTK (barra de fórmulas, selección, copiar y pegar con Excel, hojas). El xlsx se lee y se escribe con el mismo zip del Excel BIM30; el .xls de Excel 97-2003 se lee del contenedor OLE y sus registros BIFF8. Las fórmulas más usadas, también en español, se calculan con un intérprete propio que respeta las tablas de Excel y la precisión de pantalla: con los Excel de obras reales, sus miles de fórmulas dan lo mismo que en Excel. Unas celdas elegidas se llevan a la medición de una partida como una línea vinculada que se pone al día si cambia el libro.",
        code: { file: "Form1.cpp", text: pbBook },
      },
      {
        title: "13. Las imágenes",
        text: "Abrir documento también abre fotos y planos en su pestaña, con un visor propio (zoom hacia el ratón, desplazarse y elegir un rectángulo) y la cinta de Documentos con los botones de la imagen. Se leen con las clases de imagen de FLTK, poniendo derechas las fotos según el EXIF; girar, voltear, recortar y cambiar el tamaño son unas pocas líneas sobre los píxeles, y el JPEG se escribe con un codificador propio de línea base (DCT, tablas del estándar y Huffman). Cada partida guarda sus fotos, en SQLite y en el registro ~G del BC3, y las enseña en miniatura en la pestaña Imágenes.",
        code: { file: "Form1.cpp", text: pbImage },
      },
      {
        title: "14. Los PDF",
        text: "Abrir documento también abre PDF en su pestaña, con las páginas una debajo de otra. El archivo se lee sin librerías: sus objetos (también los de los flujos de objetos), los filtros Flate, LZW y ASCII85 con sus predictores, el árbol de páginas y las fuentes con su ToUnicode. En macOS las páginas se dibujan con el motor de PDF del sistema (CoreGraphics); en Windows, con un intérprete propio del contenido que pinta caminos, textos e imágenes con FLTK. El mismo intérprete saca el texto con su sitio, para buscar sin tildes y recuadrar lo encontrado, y para copiar la página. Un PDF va a la partida como sus fotos, en el registro ~F del BC3.",
        code: { file: "Form1.cpp", text: pbPdf },
      },
      {
        title: "15. Los documentos de Word",
        text: "Abrir documento también abre Word en su pestaña, con las páginas como al imprimirlas. Un .docx es un zip de XML: se lee con un pequeño árbol de XML propio, y el cuerpo pasa a párrafos, trozos de texto con su formato, tablas e imágenes, con los estilos, la numeración de las listas y el tamaño de la página. Al guardar solo se rehace lo que se puede cambiar; lo demás (encabezados, campos, gráficos…) vuelve tal cual, así que el archivo sigue abriéndose igual en Word. El widget de la pestaña reparte el texto en líneas y páginas, dibuja el cursor y la selección, y escribe, borra y da formato sobre ese modelo, con deshacer. Un .doc de Word 97-2003 se lee de su archivo compuesto (la tabla de piezas) y se guarda como .docx. «Presupuesto en Word» hace el documento con los capítulos y el cierre de la obra.",
        code: { file: "Form1.cpp", text: pbWord },
      },
      {
        title: "16. Las presentaciones de PowerPoint",
        text: "Abrir documento también abre PowerPoint en su pestaña, con las miniaturas a la izquierda. Un .pptx es otro zip de XML: cada forma de la diapositiva busca su marcador en el diseño y en el patrón, y su texto hereda el formato por esa cadena (la del cuadro, la del diseño, la del patrón y la de la presentación), con los colores del tema. El widget dibuja con FLTK los rellenos, las líneas, unas treinta geometrías, las tablas con sus bandas, las imágenes recortadas y el texto con viñetas, numeración y giro, y presenta a pantalla completa. Cambiar un texto reescribe solo sus párrafos y, al guardar, solo las diapositivas cambiadas. Un .ppt de 97-2003 se lee de su archivo compuesto: la cadena de ediciones, el directorio de objetos y el dibujo de Office de cada diapositiva, con sus grupos, sus estilos de texto y su fondo. «Presupuesto en PowerPoint» hace la presentación de la obra con su tema y su patrón.",
        code: { file: "Form1.cpp", text: pbSlides },
      },
      {
        title: "17. Servidores MCP para la IA",
        text: "El asistente IA puede usar herramientas de servidores MCP. Los de internet los conecta la API de Anthropic (el conector MCP): basta con nombrarlos en la petición. Los de este equipo son programas, como en Claude Desktop: la app los arranca con el PATH de la terminal, les habla JSON-RPC por su entrada y su salida (un hilo lee las líneas y otro espera la respuesta), y ofrece sus herramientas a Claude. El lector del streaming rehace cada bloque de la respuesta (texto, razonamiento y llamadas, con su entrada que llega a trozos); si la respuesta pide herramientas, la app pregunta al usuario, las llama en otro hilo y manda los resultados en otra vuelta. Las pruebas arrancan la propia app como servidor MCP de prueba.",
        code: { file: "Form1.cpp", text: pbMcp },
      },
      {
        title: "18. Carpetas enlazadas a las partidas",
        text: "Una partida guarda la ruta de una carpeta o de un archivo como sus fotos (en el .sqlite y en el registro ~F del BC3), sin copiarlo. La carpeta se abre en su pestaña: primero se listan sus archivos, con los de las subcarpetas, su tipo, tamaño y fecha; luego otro hilo los lee por dentro con los mismos lectores de las pestañas (PDF, Word, PowerPoint, Excel e imágenes, que no comparten nada entre hilos) y la ventana va poniendo lo leído en la lista, sin pararse. De un libro se toma el valor que guardó Excel en vez de recalcular, y de una foto, la fecha de la cámara del EXIF. Lo leído queda en una caché por tamaño y fecha, para buscar en todo sin tildes al momento y pasárselo a la IA junto con la pregunta.",
        code: { file: "Form1.cpp", text: pbFolder },
      },
      {
        title: "19. Anotar un PDF",
        text: "Los resaltados, las notas y los recuadros son anotaciones normales de PDF (/Highlight, /Text y /Square), con su aspecto (/AP) para que cualquier lector las dibuje igual. Al guardar no se reescribe el archivo: se añade al final una actualización incremental con las notas nuevas, las páginas cambiadas y una tabla de objetos que apunta a la anterior (también si el PDF la tiene en un flujo), así que el contenido, las firmas y los formularios quedan como estaban. Al arrastrar, las letras se eligen en el orden de lectura y se guarda un trozo por renglón; en pantalla el resaltado se multiplica con la página. Se probó guardando y volviendo a leer más de 300 PDF reales y comprobándolos con otro lector.",
        code: { file: "Form1.cpp", text: pbPdfNote },
      },
      {
        title: "20. Editar una celda y la cantidad de la partida",
        text: "Fl_Table pinta primero los widgets que lleva dentro y después todas las celdas, así que el cuadro de edición quedaba debajo de la celda que se estaba cambiando: se veía un recuadro en blanco. Ahora la tabla lo vuelve a pintar al final y, en esa celda, solo dibuja el borde. El teclado saltaba al buscador porque, al recolocar los paneles, se escondía el que tenía el foco y FLTK se lo daba al primer campo de la ventana; ahora se guarda quién lo tenía y se le devuelve. La cantidad de la línea que enseña el panel de abajo (la elegida o, dentro de una partida, la propia partida) va en la cabecera de ese panel: se cambia ahí con deshacer, y si sale de las mediciones solo se lee. La tabla de arriba guarda siempre las mismas columnas y títulos que en un capítulo: el margen de la partida da el precio y el importe de venta de cada recurso.",
        code: { file: "Form1.cpp", text: pbGridEdit },
      },
      {
        title: "21. Sin presupuesto: la pantalla de inicio",
        text: "La app ya no crea una obra al arrancar ni al cerrar la última: la lista de presupuestos puede quedar vacía. Todo lo que lee el presupuesto pregunta antes si hay uno (has_doc), el árbol y las tablas se vacían y la colocación de los paneles enseña en su lugar una pantalla de inicio dibujada en código, con cuatro tarjetas que llaman a las mismas acciones que la cinta. La cinta y los menús pasan por can(): sin presupuesto, solo crear y abrir, y los libros y documentos, que se abren igual pero no se enlazan a ninguna partida.",
        code: { file: "Form1.cpp", text: pbStart },
      },
      {
        title: "22. El menú del árbol con el clic derecho",
        text: "El árbol (un Fl_Tree) avisa del clic derecho con el nodo que hay debajo. El menú se arma según lo que es: la raíz, un capítulo, una partida o un recurso, con lo que no vale apagado (la primera línea no se sube). Cada orden deja antes el nodo como línea elegida de su capítulo y llama a la misma acción que la cinta, así que copiar, pegar, subir o eliminar se comportan igual y se deshacen igual. En las pruebas el menú no se enseña: se pasa la orden elegida y se comprueba el presupuesto que queda.",
        code: { file: "Form1.cpp", text: pbTreeMenu },
      },
      {
        title: "23. Nuevo: elegir qué crear",
        text: "Todas las entradas de Nuevo (la cinta, Archivo, ⌘N y el + de las pestañas) llegan a la misma acción, que ahora pregunta qué crear en un diálogo que reutiliza las tarjetas de la pantalla de inicio. Cada tipo tiene su creador: el presupuesto vacío, el docx, el libro con una hoja, un PDF de una página escrito a mano con su tabla de objetos clásica (para poder guardarle notas), un lienzo blanco de 1280 × 720 y una presentación con el mismo tema y patrón que la que sale de la obra, solo con la portada. En las pruebas no hay ventana: se elige el tipo y se comprueba cada pestaña nueva, y que el PDF y la presentación se leen de vuelta.",
        code: { file: "Form1.cpp", text: pbNewAsk },
      },
      {
        title: "24. El archivo .b30",
        text: "La obra tiene su propia extensión, .b30, que por dentro sigue siendo una base SQLite: guardar la propone y la añade si falta, y abrir reconoce la obra por su cabecera, no por el nombre, así que los .sqlite de antes se siguen abriendo. Al probarlo salió un fallo del destino C++ de DMarlon Studio: con varios patrones en el filtro del diálogo de macOS, FLTK los recibía separados por espacios y no coincidía ningún archivo; ahora van como *.{b30,sqlite,…}, para todas las apps C++. En macOS, el empaquetado declara el tipo .b30 en el Info.plist de la .app, y el doble clic en el Finder llega a fl_open_callback.",
        code: { file: "Form1.cpp", text: pbB30 },
      },
      {
        title: "25. Acerca de",
        text: "Antes, Ayuda → Acerca de era un fl_message con todo el texto en una línea que no cabía en la pantalla. Ahora es una hoja encima de la ventana, como la de la licencia: a la izquierda la marca con el icono, la versión y la licencia de ahora; a la derecha, qué es la app y ocho tarjetas con lo que hace, cada una con su icono dibujado en código. Sus botones llevan a la licencia, a bim30.com y al manual. Es un widget más, así que sale igual en las capturas del manual, y las pruebas comprueban que se abre, que lleva a la licencia y que se cierra.",
        code: { file: "Form1.cpp", text: pbAbout },
      },
      {
        title: "26. El plano (CAD)",
        text: "El visor BIM pasó a ser un CAD: el modelo (capas, objetos con su altura, medir, leer y escribir DXF) y el editor (órdenes con la línea de órdenes, forzado a puntos, orto, ventanas de selección) están portados del módulo CAD de ERPSqlite a C++ y FLTK. Los planos van dentro del Budget, así que deshacer y guardar en el .b30 funcionan sin código aparte. Vincular a la partida añade una línea de medición que recuerda el plano, qué mide (según la unidad) y los objetos; tras cada cambio del plano se vuelven a medir. Los dibujos en JSON usan las mismas operaciones que el CAD de ERPSqlite, para que una IA pueda dibujar. Las pruebas dibujan escribiendo órdenes, deshacen, vinculan una línea, la escalan con JSON y comprueban que la medición la sigue, exportan y vuelven a leer DXF y JSON y guardan la obra.",
        code: { file: "Form1.cpp", text: pbCad },
      },
      {
        title: "27. Muros, puertas y ventanas",
        text: "La pestaña Arquitectura añade al CAD los muros del módulo de arquitectura de ERPSqlite: un tipo de objeto nuevo con su eje, su espesor, su altura y sus huecos. Las caras se calculan con las esquinas en inglete y se cortan en cada puerta o ventana; el contorno sirve para elegirlo, forzar a sus esquinas y la ventana de selección, así que mover, girar, simetría o deshacer funcionan sin código aparte (la simetría solo da la vuelta al lado al que abren). Al medir, el muro descuenta sus huecos y las partidas de puertas o ventanas los cuentan. El JSON usa el mismo «xd» que ERPSqlite. Las pruebas escriben un muro con su espesor y su altura, ponen una puerta y una ventana con clics, comprueban que un hueco que pisa otro no entra, miden la cara sin huecos, voltean y quitan la puerta, dibujan una habitación y leen el muro desde JSON y desde la obra guardada.",
        code: { file: "Form1.cpp", text: pbArch },
      },
      {
        title: "28. La vista 3D",
        text: "La escena sale del plano, como en la vista 3D de ERPSqlite: cada muro da sus caras cortadas en franjas por los huecos (también los que van uno encima de otro), con mochetas, dintel, alféizar y la hoja o el vidrio; lo demás con altura se extruye a su cota. Pintar las caras de la más lejana a la más cercana fallaba en un edificio (las mochetas se veían a través de la fachada), así que se pinta con un z-buffer al doble de tamaño y se reduce; el mismo búfer dice qué objeto hay en cada píxel para elegir con un clic. Las pruebas cuentan las caras de un muro con su puerta, comprueban que su cara mide lo mismo que la medición sin el hueco, que al cortar no queda nada por encima y que los botones y las órdenes 3D, 2D y CORTE cambian de vista.",
        code: { file: "Form1.cpp", text: pb3d },
      },
      {
        title: "29. Materiales y render con IA",
        text: "Los materiales son los del CAD de ERPSqlite, con su color y el tamaño de sus piezas: las juntas se calculan sobre cada cara alineadas con el mundo (para que casen en las esquinas) y, de lejos, las hiladas se juntan de dos en dos para que no salga un borrón. El render saca la vista 3D a 1536 × 1024 sin resaltar nada ni lo enterrado, escribe una descripción en inglés con los materiales de cada elemento y la manda con curl en otro hilo, como el chat de la IA; la clave de cada servicio va al Llavero. Las pruebas no usan la red: comprueban la descripción, el cuerpo y la petición de cada servicio, el base64, el tamaño de la imagen, leen respuestas inventadas (con imagen, con error, sin imagen) y que la foto se guarda, va a las fotos de la partida, se abre y se deshace.",
        code: { file: "Form1.cpp", text: pbRender },
      },
      {
        title: "30. La IA con cualquier servicio",
        text: "El chat empezó con la API de Anthropic; para usar cualquier IA se añadió un segundo camino con el formato de OpenAI (chat/completions con streaming y funciones), que hablan OpenAI, Gemini, OpenRouter, DeepSeek, Mistral, Groq, Ollama y LM Studio. El lector de eventos junta el texto y las llamadas a funciones que llegan a trozos; las herramientas de los servidores MCP se ofrecen como funciones y su resultado vuelve como mensaje «tool». Con Claude los servidores de internet los conecta Anthropic; con los demás, la app los llama por HTTP. Cada servicio guarda su clave en el Llavero, su URL y su modelo, y la lista de modelos se pide al propio servicio. Importar de Claude lee también los servidores de Claude Code. Las pruebas, sin red, mandan respuestas inventadas de OpenAI y de Gemini: el texto a trozos, una función en dos vueltas, una clave mala, sin cuota y una respuesta cortada.",
        code: { file: "Form1.cpp", text: pbAnyAi },
      },
      {
        title: "31. La base de precios",
        text: "La base de precios abre obras o BC3 en un Budget aparte, sin pestaña de documento, y los guarda en la configuración para volver a abrirlos. La pestaña funciona con o sin obra: la disposición la elige la pestaña de la cinta antes que la pantalla de inicio. La ficha es un widget propio que pinta el precio, la etiqueta y las cajas de la mano de obra (horas por unidad y lo que rinde una jornada de 8 horas); el descompuesto usa la misma tabla que el presupuesto, por grupos. Copiar reutiliza el copiar y pegar entre presupuestos. Las pruebas abren la base del ejemplo, buscan, comprueban la ficha y el descompuesto, copian sin obra abierta, un recurso a una partida y un capítulo entero, deshacen y leen las bases de la configuración. La base al lado del presupuesto es un segundo árbol con la misma selección; arrastrar no usa el arrastre del sistema: el árbol de la base sigue al ratón y, al soltar, busca qué nodo del árbol del presupuesto hay debajo (un capítulo recibe al final, una partida pone la nueva detrás o recibe el recurso).",
        code: { file: "Form1.cpp", text: pbPriceDb },
      },
      {
        title: "32. La API para una IA",
        text: "La API no usa librerías: un servidor HTTP/1.1 pequeño con sockets (winsock en Windows) que solo escucha en 127.0.0.1, en su hilo. Como la obra solo se toca en el hilo de la ventana, cada petición se pasa con Fl::awake y el hilo del servidor espera la respuesta; mientras, los avisos (fl_alert) se callan para que un error no deje la llamada colgada. Las rutas REST y las 31 herramientas MCP (JSON-RPC por HTTP) comparten el mismo código, con before() y after() para que todo se pueda deshacer. Los tokens llevan 20 bytes al azar del sistema y solo se guarda su SHA-256. Para Claude Desktop, la misma app hace de puente MCP por stdio si arranca con BIM30_MCP_BRIDGE. Los documentos de Word se escriben desde Markdown (títulos, listas, negrita y tablas) con el mismo motor que abre y guarda los .docx en la app. Las pruebas llaman a cada ruta y a cada herramienta (también programan dos partidas con un vínculo, comprueban que un vínculo en bucle se deshace y exportan a cada formato), con token bueno, malo, caducado y de solo lectura, abren un puerto libre de verdad para una ida y vuelta con 300 KB, prueban el puente con la app abierta y cerrada y comprueban la guía que se da a la IA.",
        code: { file: "Form1.cpp", text: pbApi },
      },
      {
        title: "33. Láminas PDF y una obra de ejemplo hecha por la API",
        text: "Las láminas no usan librerías: cada plano se pasa a una lista de trazos, rellenos y textos en puntos (el muro relleno de gris con sus caras, las cotas, los textos y el cajetín), y esa lista se escribe como PDF vectorial con Helvetica o se pinta con Fl_Image_Surface para el PNG. La escala es la mayor de las normales con la que el plano cabe con aire alrededor. La obra de ejemplo de la web se construye entera con la API: un guion en Python escribe unas 290 llamadas (dibujar los once planos, crear capítulos, partidas y recursos, medir desde los planos con su vínculo, programar con duraciones y esperas de fraguado, exportar) y la app las hace una tras otra sin ventana con DMS_BUDGET_SCRIPT. Una segunda pasada lee la programación y el presupuesto que salieron y escribe la memoria en Word y los cuadros en Excel. Las pruebas hacen las láminas del ejemplo, un PDF de dos páginas, un PNG en una carpeta nueva, la vista 3D sin llamar a ningún servicio, una medición desde un plano que se deshace y un guion que para en el primer error.",
        code: { file: "Form1.cpp", text: pbSheets },
      },
      {
        title: "34. El cálculo de estructuras",
        text: "El cálculo es el de ERPSqlite (lib/cad/frame2d.dart) pasado a C++: un pórtico plano con tres grados de libertad por nudo, la rigidez de cada barra con sus rótulas condensadas, las cargas repartidas integradas con Gauss y un sistema resuelto con pivote, que avisa si la estructura es un mecanismo. El modelo sale del plano: las líneas de las capas EST se parten donde se tocan o se cruzan, y los apoyos, las rótulas y las cargas se guardan en el propio plano. Lo que se dibuja (símbolos, diagramas, deformada, reacciones) es una lista de trazos que pinta la vista y que la API escribe en capas para las láminas. Las pruebas comparan con resultados de libro: qL²/8 en una viga biapoyada, PL³/3EI en una ménsula y ±7,07 kN en una cercha.",
        code: { file: "Form1.cpp", text: pbStruct },
      },
    ],
  },
  cpp_cshbackup: {
    intro:
      "Se hizo en DMarlon Studio con el destino C++ (FLTK): el Diseñador pone los campos del panel, el token y la carpeta, los combos de la secuencia y de cuántos conservar, las casillas, los botones, el marco de la lista, la barra de estado, el menú y el reloj de cada segundo; el código de Form1.cpp llama a la API del panel con curl en otro hilo, dibuja la lista y pone el icono en la barra de menús de macOS y en el área de notificación de Windows.",
    tech: {
      language: "C++17",
      target: "Escritorio con FLTK 1.4: destino C++ del estudio, una app nativa para macOS (Apple Silicon e Intel) y Windows",
      components: [
        { name: "Form1", kind: "Ventana", text: "Los respaldos: conecta con el panel, programa, baja y vive en la barra." },
        { name: "Menu1", kind: "Menu", text: "Archivo (respaldar ahora, abrir la carpeta, minimizar a la barra, salir) y Ayuda." },
        { name: "PanelUrl, Token", kind: "Entry, Password", text: "La dirección del panel y el token personal (csh_…), que se guarda en el Llavero de macOS." },
        { name: "Folder, BtnFolder, BtnOpen", kind: "Entry, Button", text: "La carpeta de los respaldos, elegida con el diálogo de carpetas del sistema, y abrirla." },
        { name: "Every, At, Day", kind: "Combobox", text: "La secuencia: cada hora, cada 2, 3, 4, 6 o 12 horas, cada día o cada semana; la hora y, si es semanal, el día." },
        { name: "Keep", kind: "Combobox", text: "Eliminar los bajados tras 1, 2, 3 (por defecto), 7, 14 o 30 días, o nunca." },
        { name: "Fresh, Filestore, Login", kind: "Checkbutton", text: "Pedir un respaldo nuevo al panel, con los adjuntos o no, y abrir al iniciar sesión." },
        { name: "BtnConnect, BtnRun, BtnBar", kind: "Button", text: "Conectar, respaldar ahora y minimizar a la barra." },
        { name: "Board", kind: "Frame", text: "Donde el código dibuja la lista de instancias con su progreso." },
        { name: "Tick", kind: "Timer", text: "Cada segundo: el progreso de las descargas y, cuando toca, el respaldo." },
        { name: "Status", kind: "StatusBar", text: "Cuántas instancias, el próximo respaldo y el último." },
      ],
      apis: [
        "La API REST de community.sh con un token personal: GET /api/instances/, POST /api/instances/<id>/backup/, GET /api/tasks/<id>/, GET /api/backups/?instance=… y /api/backups/<id>/download/",
        "curl (el de macOS y el de Windows 10 y posteriores) con un archivo de configuración que solo lee el usuario; un hilo que avisa a la ventana con Fl::awake",
        "NSStatusItem y NSMenu desde C++ con el runtime de Objective-C; en Windows, Shell_NotifyIconW, TrackPopupMenu y sus globos",
        "Abrir al iniciar sesión: un LaunchAgent en macOS y la clave Run del registro en Windows",
        "ssh (el de macOS y el cliente OpenSSH de Windows) con pg_dump y psql en el servidor; SSH_ASKPASS para las contraseñas",
      ],
    },
    steps: [
      {
        title: "1. La ventana en el Diseñador",
        text: "Un proyecto con destino C++ (FLTK): arriba un Frame con el panel y el token, la carpeta, la secuencia (tres Combobox), tras cuántos días eliminarlos, tres casillas y los botones; debajo, el Frame Board para la lista; la barra de estado, el Menu y un Timer de un segundo.",
        shot: "design",
      },
      {
        title: "2. El código que genera el estudio",
        text: "La clase FormDesign (pestaña «C++ generado») trae los widgets y los métodos virtuales BtnConnect_click, Every_select, At_select, Day_select, Keep_select, Fresh_click, Login_click, BtnRun_click, Tick_timer y Menu1_click; Form1 los sobrescribe y pone dentro de Board la lista dibujada.",
        shot: "generated",
      },
      {
        title: "3. La secuencia",
        text: "La próxima vez se busca hora a hora desde ahora: a la hora en punto elegida y cada 1, 2, 3, 4, 6, 12 o 24 horas desde ella (todas dividen el día, así que las horas se repiten cada día) o, si es semanal, el día elegido. Con mktime, los cambios de hora de verano no la mueven. Si el equipo estaba apagado a esa hora, se respalda un minuto después de abrirse.",
        shot: "code",
        code: { file: "Form1.cpp", text: cbSlot },
      },
      {
        title: "4. curl con el token",
        text: "C++ no trae cliente HTTP: cada petición es curl con un archivo de configuración (url, método, la cabecera Authorization: Bearer y dónde guardar), escrito con permisos 0600 y borrado al terminar, así el token no sale en la lista de procesos. La última línea es el código HTTP.",
        code: { file: "Form1.cpp", text: cbCurl },
      },
      {
        title: "5. Un respaldo nuevo en el panel",
        text: "Con la casilla marcada, un POST pide el respaldo (con o sin adjuntos) y el panel contesta con una tarea; se pregunta por ella cada 10 segundos hasta que termina o falla. Un token de solo lectura no puede: el panel contesta 403 y la app lo explica.",
        code: { file: "Form1.cpp", text: cbFresh },
      },
      {
        title: "6. Bajar sin quedarse a medias",
        text: "Se baja a un .part con su progreso en la lista (el reloj mira cuánto lleva) y solo cuando el tamaño coincide con el del panel se le da su nombre. Si ya estaba bajado con el mismo tamaño, no se vuelve a bajar.",
        code: { file: "Form1.cpp", text: cbDownload },
      },
      {
        title: "7. Eliminar los antiguos",
        text: "La app apunta cada archivo que baja y cuándo. Al bajar uno, al cambiar los días y cada hora, borra los de más días de los elegidos (3 por defecto), salvo el más reciente de cada instancia: si el panel deja de contestar, no se queda sin ninguno. Nunca borra un archivo que no haya bajado ella.",
        code: { file: "Form1.cpp", text: cbKeep },
      },
      {
        title: "8. Junto al reloj de Windows",
        text: "En macOS es un NSStatusItem, como en el monitor de sitios. En Windows, una ventana escondida recibe los clics del icono de Shell_NotifyIcon y abre el mismo menú con TrackPopupMenu; si el Explorador se reinicia (TaskbarCreated), el icono vuelve.",
        code: { file: "Form1.cpp", text: cbTray },
      },
      {
        title: "9. Servidores Linux por SSH",
        text: "Cada base de PostgreSQL de un servidor se vuelca con pg_dump por SSH directamente a un archivo del equipo (formato custom, comprimido), como el usuario postgres: si se entra como root u otro usuario, con sudo -n. Con contraseña, ssh la pide al programa de SSH_ASKPASS, que la lee de un archivo que solo lee el usuario y se borra al terminar. El archivo solo se queda si empieza por PGDMP.",
        code: { file: "Form1.cpp", text: cbSsh },
      },
    ],
  },
};

const en: Record<string, DemoMade> = {
  pascal_docker: {
    intro:
      "It was made entirely in DMarlon Studio with the Pascal (Lazarus) target: the Designer provides the window, its menu and the timer; the code in Form1.pas makes the menu bar icon, talks to Docker and draws the panel. These are the steps, with the example's real code.",
    tech: {
      language: "Object Pascal (Free Pascal 3.2)",
      target: "Desktop with Lazarus (LCL): the studio's Pascal target, built with lazbuild for macOS (Cocoa) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The panel with the list; it does not open at startup and closing it only hides it." },
        { name: "Menu1", kind: "Menu", text: "File (Refresh, Stop all, Close the window, Quit) and Help." },
        { name: "Tick", kind: "Timer", text: "Every 3000 ms it asks Docker for the list." },
        { name: "Stage", kind: "Frame", text: "The area where the code draws the container cards (a TPaintBox)." },
        { name: "StageHint", kind: "Label", text: "Only visible in the Designer: it explains that the code draws the panel." },
      ],
      apis: [
        "TTrayIcon and TPopupMenu (LCL): the menu bar icon and its menu",
        "TThread and TProcess: “docker ps”, “docker stop”, “docker start” and “docker restart” without blocking",
        "Cocoa (NSApp): out of the Dock and the icon as a template",
        "OpenURL (LCLIntf): open the addresses in the browser",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A new project with the Pascal (Lazarus) target. In the Designer: a Menu (File and Help), a 3000 ms Timer that refreshes the list and a Frame filling the window, where the code draws the panel. The window does not open at startup: the app lives in the menu bar.",
        shot: "design",
      },
      {
        title: "2. The studio generates the window class",
        text: "That design becomes design.pas (the “Generated Pascal” tab): the TFormDesign class with Menu1, Tick and Stage, and the virtual methods Menu1_click and Tick_timer. Form1.pas inherits it and overrides only what it needs; the generated code is never edited.",
        shot: "generated",
      },
      {
        title: "3. The menu bar icon",
        text: "In the Code tab, form_create makes a TTrayIcon with its TPopupMenu. Once the app is running, on macOS it leaves the Dock (the “Accessory” policy) and the icon is marked as a template so the system tints it white or black to match the bar.",
        shot: "code",
        code: { file: "Form1.pas", text: dockerTray },
      },
      {
        title: "4. “docker ps” in the background",
        text: "Every three seconds the Timer asks Docker for the list on a thread (TThread), with tab-separated columns; that way the menu never freezes. Since an app opened from the Finder doesn't get the terminal's PATH, it looks for docker where Docker Desktop, Homebrew, OrbStack, Colima or Rancher Desktop install it.",
        code: { file: "Form1.pas", text: dockerJob },
      },
      {
        title: "5. Addresses and actions",
        text: "The published ports become addresses (http, or https for 443 and 8443) and each container gets its submenu: open its addresses in the browser, stop, restart or copy the command to get in. Stopping is another docker command on its own thread, and when it ends the list refreshes itself.",
        code: { file: "Form1.pas", text: dockerMenu + "\n\n" + dockerPorts },
      },
      {
        title: "6. Test and build",
        text: "F9 builds it with lazbuild and opens it. The example comes with its own windowless tests (DMS_DOCKER_SELFTEST=1): ports, list, menu, icon and panel; and with a real container, it stops it and starts it again. The screenshots on this page are drawn by the app itself (DMS_DOCKER_SHOT).",
      },
    ],
  },
  pascal_launcher: {
    intro:
      "It was made in DMarlon Studio with the Pascal (Lazarus) target, reusing the idea of the Docker demo: the Designer provides the window with its search box; the code in Form1.pas finds the apps in the folder where the launcher itself is, takes their icons from the system and builds the menu bar menu.",
    tech: {
      language: "Object Pascal (Free Pascal 3.2)",
      target: "Desktop with Lazarus (LCL): the studio's Pascal target, built with lazbuild for macOS (Cocoa) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The panel: the search box and the app tiles; it does not open at startup." },
        { name: "Menu1", kind: "Menu", text: "File (Refresh the list, Close the window, Quit) and Help." },
        { name: "Tick", kind: "Timer", text: "Every 30,000 ms it looks at its folder again for new or deleted apps." },
        { name: "Search", kind: "Entry", text: "The search box; its Enter event (Search_enter) opens the chosen app." },
        { name: "Stage", kind: "Frame", text: "Where the code draws the tiles with the icons (a TPaintBox)." },
        { name: "StageHint", kind: "Label", text: "Only visible in the Designer." },
      ],
      apis: [
        "TTrayIcon and TPopupMenu (LCL), with a TBitmap per item: the menu with the app icons",
        "ParamStr(0) and FindFirst / FindNext: the apps in the launcher’s folder and its subfolders (.app on macOS; .exe and .lnk on Windows)",
        "NSWorkspace.iconForFile and NSFileManager.displayNameAtPath (Cocoa): the icon and the name the Finder shows",
        "OpenDocument (LCLIntf): open the app",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the Pascal (Lazarus) target: an Entry at the top to search (with its Enter event), a Frame below for the tiles, a Menu and a half-minute Timer. As in the Docker demo, the window does not open by itself: the app lives in the menu bar.",
        shot: "design",
      },
      {
        title: "2. The class the studio generates",
        text: "design.pas has Search, Stage, Menu1 and Tick, and the virtual methods Search_enter, Tick_timer and Menu1_click; Form1.pas overrides them.",
        shot: "generated",
      },
      {
        title: "3. The apps in its folder",
        text: "The launcher knows where it is from ParamStr(0): on macOS it goes up three folders to reach its .app bundle. FindFirst walks that folder (and one level deeper) and skips itself. The name is the one the Finder shows, translated, and the list is sorted ignoring accents and case. Put it, for example, next to the studio’s demos.",
        shot: "code",
        code: { file: "Form1.pas", text: launcherScan },
      },
      {
        title: "4. Each app's icon",
        text: "NSWorkspace gives the same icon as the Finder; it is drawn into a 32-pixel bitmap for the menu (16 points on Retina) or 128 for the panel, and cached so it isn't drawn twice. The menu bar icon is not just a TIcon: its image is set with transparency and marked as a template, so macOS paints it white or black to match the bar.",
        code: { file: "Form1.pas", text: launcherIcon },
      },
      {
        title: "5. The menu: favorites, recent and by letter",
        text: "At the top go your favorites (the star in the panel) and the last six you opened; all the rest go in the “All apps” submenu, which macOS scrolls when the list is long (over 40, one item per letter). Favorites and recent apps are saved in a text file.",
        code: { file: "Form1.pas", text: launcherMenu },
      },
      {
        title: "6. Search and keyboard",
        text: "As you type, apps with a word starting that way come first (“co” → Console, Currency converter) and then those that only contain it. The arrow keys choose and Enter opens. Its own tests (DMS_LAUNCHER_SELFTEST=1) create fake apps and check search, favorites, the menu with 16-point icons and the panel.",
        code: { file: "Form1.pas", text: launcherSearch },
      },
    ],
  },
  pascal_opend: {
    intro:
      "It was made in DMarlon Studio with the Pascal (Lazarus) target: the Designer provides the window with its menu, the timer and the dialogs to open, save, place images and export; everything else (the canvas, the tool column, the inspector, the layers and the presentation) is drawn by the code in Form1.pas with its own rasterizer, the same on macOS and Windows.",
    tech: {
      language: "Object Pascal (Free Pascal 3.2)",
      target: "Desktop with Lazarus (LCL): the studio's Pascal target, built with lazbuild for macOS (Cocoa) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The editor window (1360 × 840, resizable)." },
        { name: "Menu1", kind: "Menu", text: "File, Edit, Object, View, AI and Help; the shortcuts (⌘Z, ⌘G, ⌥⌘K…) are set from the code." },
        { name: "Tick", kind: "Timer", text: "Every 33 ms: the text caret and the prototype animations (with nothing to move, it does not draw)." },
        { name: "DlgOpen / DlgSave", kind: "OpenDialog / SaveDialog", text: "Open and save .opend designs." },
        { name: "DlgImage", kind: "OpenDialog", text: "Place an image (PNG, JPG or BMP) or use it as a fill." },
        { name: "DlgExport", kind: "SaveDialog", text: "Export the selection to PNG (1x to 4x) or SVG." },
        { name: "DlgJson / DlgJsonSave", kind: "OpenDialog / SaveDialog", text: "Import the AI's JSON design and save the template." },
        { name: "Stage", kind: "Frame", text: "Where the code places a TPaintBox with the whole editor." },
        { name: "StageHint", kind: "Label", text: "Only visible in the Designer." },
      ],
      apis: [
        "Its own rasterizer in Pascal: exact per-pixel coverage (antialiasing), transparency, gradients, images, blurred shadows and inside, center or outside strokes",
        "TBitmap and TLazIntfImage (LCL): text is drawn once as a mask and cached; the result is copied to the window at the Retina screen scale",
        "fpjson and jsonparser (FCL): the JSON template for the AI, importing its designs and exporting the selection",
        "TFPWriterPNG and base64 (FCL): export to PNG with transparency and to SVG with the images embedded",
        "Clipbrd (LCL): copy and paste layers, CSS or Flutter code and JSON",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the Pascal (Lazarus) target: a Menu with its six menus, a Timer, six dialogs and a Frame filling the window. The menu and app texts are translated with the rest of the example: in English you get the same app in English.",
        shot: "design",
      },
      {
        title: "2. The class the studio generates",
        text: "design.pas has Menu1, Tick, the dialogs and Stage, and the virtual methods Menu1_click and Tick_timer; Form1.pas overrides them and creates a TPaintBox inside Stage where everything is drawn.",
        shot: "generated",
      },
      {
        title: "3. Its own rasterizer",
        text: "The LCL does not have transparency and antialiasing everywhere, so OpenD++ paints in its own memory: each shape becomes polygons, it works out how much of each pixel they cover (the same method fonts use) and blends it with its color, gradient, image or a text mask. So it looks the same on macOS and Windows, and the same function exports to PNG.",
        shot: "code",
        code: { file: "Form1.pas", text: opendRaster },
      },
      {
        title: "4. The layers: frames, groups and components",
        text: "The document is a tree of layers with coordinates relative to their frame. Each layer is drawn with its matrix (position and rotation), its shadow, its fill and its stroke; frames clip what is inside and an instance draws its component's children, with the texts changed in it.",
        code: { file: "Form1.pas", text: opendDraw },
      },
      {
        title: "5. Auto layout and smart guides",
        text: "A frame with auto layout places its children in a row or column, with gap and padding, and can hug its contents. When moving, the smart guides align edges and centers with neighbouring layers and show the distance to the frame; undo saves the document before each change.",
        code: { file: "Form1.pas", text: opendLayout },
      },
      {
        title: "6. Designs made by an AI",
        text: "The AI menu copies a JSON template with the instructions, the format and an example (pages, frames, components, instances, auto layout and prototype links). Paste it into ChatGPT, Claude or another AI with what you want, and paste its answer back into OpenD++ (or with ⌘V on the canvas). The built-in tests (DMS_OPEND_SELFTEST=1) import the template and check the rasterizer, saving and opening, undo, grouping, instances, CSS and the presentation; the screenshots on this page are drawn by the app itself (DMS_OPEND_SHOT).",
        code: { file: "Form1.pas", text: opendJson },
      },
    ],
  },
  cpp_webmon: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window with its fields, the interval, the buttons, the status bar and the timer; the code in Form1.cpp checks the sites with curl, draws the list with its history and puts the icon in the macOS menu bar.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The monitor window; its close button hides it in the menu bar." },
        { name: "Menu1", kind: "Menu", text: "File (Add a site, Check all now, Minimize to the menu bar, Quit) and Help." },
        { name: "Tick", kind: "Timer", text: "Every 1000 ms: the countdown and, when due, another round of checks." },
        { name: "Top", kind: "Frame", text: "The top strip with the fields and buttons." },
        { name: "Url / SiteName", kind: "Entry", text: "The site's address and name; Enter (Url_enter) adds it." },
        { name: "BtnAdd", kind: "Button", text: "Adds the site and checks it right away." },
        { name: "Every", kind: "Combobox", text: "Check every 1, 2, 5, 10, 15 or 30 min (Every_select)." },
        { name: "BtnCheck / BtnBar", kind: "Button", text: "Check all now and minimize to the menu bar." },
        { name: "Board", kind: "Frame", text: "Where the code draws the list of sites and their ports (a custom Fl_Widget)." },
        { name: "Status", kind: "StatusBar", text: "How many sites are up and the next check." },
      ],
      apis: [
        "curl (shipped with macOS and Windows 10+): the GET request, HTTP code and time, with the options in a temporary file",
        "std::thread and Fl::awake: each check on its own thread, the result goes back to the window",
        "Objective-C runtime (objc_msgSend, objc_allocateClassPair): NSStatusItem, NSMenu and the system “globe” symbol",
        "fl_draw and Fl_Image_Surface (FLTK): the list, the history and the screenshots",
        "osascript: the macOS notification when a site goes down or comes back",
        "Sockets (getaddrinfo, non-blocking connect and select): the scanner of the 33 usual ports",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top, a Frame with two Entry fields (address and name), the Add button, a Combobox with the interval and two buttons; below, a large Frame for the list and a StatusBar; plus a Menu and a one-second Timer.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "That design becomes the FormDesign class (the “Generated C++” tab) with each component and the virtual methods BtnAdd_click, Url_enter, Every_select, Tick_timer and Menu1_click; Form1 inherits it in Form1.cpp and overrides them.",
        shot: "generated",
      },
      {
        title: "3. Checking with curl, without freezing the window",
        text: "Each site is checked on its own thread with curl: a GET request that follows redirects, with a time limit, and writes the HTTP code and how long it took at the end. The result goes back to the window's thread with Fl::awake.",
        shot: "code",
        code: { file: "Form1.cpp", text: webmonCurl },
      },
      {
        title: "4. Up, slow or down, and the history",
        text: "A 2xx or 3xx is “up” (slow over 2 seconds); an error or no answer, “down”. Each site keeps its last 500 checks; from them come the uptime, the “for…” and the history bars, and a change of state triggers the notification.",
        code: { file: "Form1.cpp", text: webmonState },
      },
      {
        title: "5. The menu bar from C++",
        text: "FLTK has no menu bar icon, so it is made with the Objective-C runtime, already in the app through FLTK: objc_msgSend creates the NSStatusItem and the NSMenu, and a class created at run time receives the menu clicks.",
        code: { file: "Form1.cpp", text: webmonBar },
      },
      {
        title: "6. Staying alive without a window",
        text: "Fl::run ends when no window is left. When minimized to the bar, the app hides the window, leaves the Dock and waits for events with Fl::wait, like a dialog does, until you open the window again or choose Quit. Its tests (DMS_WEBMON_SELFTEST and DMS_WEBMON_UITEST) check addresses, curl, states, saving, the menu and the interface without opening windows.",
        code: { file: "Form1.cpp", text: webmonLoop },
      },
      {
        title: "7. The port scanner",
        text: "“Ports” resolves the site's server (getaddrinfo) and tries its 33 usual ports at once, with non-blocking TCP connections and a select with a time limit, on another thread. The open ones show under the site; those that should not be open to the internet (MySQL, Redis, RDP…), in amber. The internal test opens a port on this machine and checks it shows as open and a closed one does not.",
        code: { file: "Form1.cpp", text: webmonScan },
      },
    ],
  },
  cpp_clocks: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window, the country list, the format, the buttons, the status bar and the one-second timer; the code in Form1.cpp works out each country's time, draws the dials and puts the times in the macOS menu bar.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The clock cards; its close button hides it in the menu bar." },
        { name: "Menu1", kind: "Menu", text: "File (Minimize to the bar, Back to the default clocks, Quit) and Help." },
        { name: "Tick", kind: "Timer", text: "Every 1000 ms: the hands, the time in the bar and the menu." },
        { name: "Top", kind: "Frame", text: "The top strip." },
        { name: "Zone", kind: "Combobox", text: "The 39 countries to add (Spain, Argentina, Venezuela, Dominican Republic, Cuba…)." },
        { name: "BtnAdd", kind: "Button", text: "Adds the chosen country." },
        { name: "Format", kind: "Combobox", text: "24 or 12 hours (Format_select)." },
        { name: "BtnBar", kind: "Button", text: "Minimize to the menu bar." },
        { name: "Board", kind: "Frame", text: "Where the code draws the cards with the dials (a custom Fl_Widget)." },
        { name: "Status", kind: "StatusBar", text: "The local time, with seconds, and how many clocks there are." },
      ],
      apis: [
        "The calendar in the code (Howard Hinnant's day algorithms): each country's time without relying on the system's time zones",
        "Daylight saving rules: European Union, United States, Cuba, Chile, Australia and New Zealand",
        "setenv(\"TZ\") and tzset (tests only): the system's time zone database, to check the rules",
        "Objective-C runtime (objc_msgSend): NSStatusItem with the flags and times, and its NSMenu",
        "fl_draw, fl_pie and fl_line (FLTK): the dials and hands",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top, a Combobox with the countries, the Add button, another Combobox with the format and the bar button; below, a Frame for the cards and a StatusBar; plus a Menu and a one-second Timer.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (the “Generated C++” tab) has each component and the virtual methods BtnAdd_click, BtnBar_click, Format_select, Tick_timer and Menu1_click, which Form1 overrides in Form1.cpp.",
        shot: "generated",
      },
      {
        title: "3. The countries and their rules",
        text: "Each country has its normal UTC offset and, if it changes in summer, its rule. Spain, Argentina, Venezuela, the Dominican Republic and Cuba come by default; the system zone (Europe/Madrid…) is only used by the tests.",
        shot: "code",
        code: { file: "Form1.cpp", text: clocksZones },
      },
      {
        title: "4. Daylight saving, in the code",
        text: "The rules find the Sunday of the change with their own calendar, without system time zones, so the app works the same on Windows. Checking them revealed a real exception: Cuba stayed on summer time in November 2026.",
        code: { file: "Form1.cpp", text: clocksRules },
      },
      {
        title: "5. Checked against the system",
        text: "The internal test (DMS_CLOCKS_SELFTEST) compares, for the 39 countries and every 3 hours from 2025 to 2027, the app's time with the system's time zone database: 341,640 hours, all equal. That is how the Cuba exception was found.",
        code: { file: "Form1.cpp", text: clocksTest },
      },
      {
        title: "6. The times in the menu bar",
        text: "The icon's title is your time (📍) and, next to it, the marked countries' times with their flag (two Unicode regional letters); those with your same time are not repeated; it is rebuilt every second and the menu only when it changes. As in the website monitor, the icon is made from C++ with the Objective-C runtime and the app stays alive in the bar with Fl::wait.",
        code: { file: "Form1.cpp", text: clocksBar },
      },
    ],
  },
  cpp_recorder: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window with the options (what to record, microphone, clicks, cursor, countdown and limit), the Record button and the status bar; the code in Form1.cpp launches the system recorder, keeps the time in the menu bar and draws the recordings.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The options at the top and the recordings below; it hides while recording." },
        { name: "Menu1", kind: "Menu", text: "File (Record, Open the recordings folder, Quit) and Help." },
        { name: "Tick", kind: "Timer", text: "Every second: the status bar and, if the folder changes, the list." },
        { name: "AreaKind", kind: "Combobox", text: "Full screen, 1920×1080, 1280×720 or vertical for Shorts." },
        { name: "Mic / Clicks / Cursor", kind: "Checkbutton", text: "Microphone sound, clicks and cursor in the video." },
        { name: "Countdown / Limit", kind: "Combobox", text: "The countdown (0 to 10 s) and the limit (up to 15 min)." },
        { name: "BtnRecord", kind: "Button", text: "● Record (BtnRecord_click)." },
        { name: "BtnFolder", kind: "Button", text: "Opens the recordings folder." },
        { name: "Board", kind: "Frame", text: "Where the code draws the recordings (a custom Fl_Widget)." },
        { name: "Status", kind: "StatusBar", text: "How many recordings there are and where, or the last thing that happened." },
      ],
      apis: [
        "screencapture (macOS): records the screen or an area, with cursor, clicks and microphone; ffmpeg (gdigrab or x11grab) on Windows and Linux",
        "posix_spawn and kill(SIGINT): start the recording and stop it leaving the video closed",
        "The .mov's mvhd and tkhd atoms: duration and resolution, read from the file",
        "qlmanage (QuickLook): the thumbnails",
        "Objective-C runtime: the time in the menu bar with “Stop and save”",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top, a Combobox with what to record, three Checkbuttons (microphone, clicks and cursor), two Comboboxes (countdown and limit), the red Record button and Open the folder; below, a Frame for the recordings and a StatusBar.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (the “Generated C++” tab) has each component with its FLTK type (DmsCombo, DmsCheck…) and the virtual methods BtnRecord_click, BtnFolder_click, Tick_timer and Menu1_click, which Form1 overrides.",
        shot: "generated",
      },
      {
        title: "3. The record command",
        text: "The window's options become screencapture's arguments: -v for video, -C the cursor, -k clicks, -g the microphone, -R the area and -V the limit. On Windows and Linux the same goes into an ffmpeg command.",
        shot: "code",
        code: { file: "Form1.cpp", text: recArgs },
      },
      {
        title: "4. The 16:9 area",
        text: "The 1080p, 720p and vertical areas are centered on the screen; if the screen is smaller, the largest one with the same shape is used, so YouTube adds no black bars.",
        code: { file: "Form1.cpp", text: recArea },
      },
      {
        title: "5. Recording and stopping without losing the video",
        text: "Recording is a separate process: it starts with posix_spawn and stops with SIGINT, like Ctrl+C, so screencapture closes the file properly. Meanwhile, the window hides and the app waits in the menu bar with the time. The smoke test (DMS_RECORDER_SMOKE) records 2 seconds and checks the window comes back with the video in the list.",
        code: { file: "Form1.cpp", text: recStartStop },
      },
      {
        title: "6. Duration and resolution, from the video itself",
        text: "Spotlight takes a while to know a new video's duration, so the app reads the .mov's atoms: mvhd gives the duration and the video track's tkhd, the width and height. QuickLook makes the thumbnails on another thread. The internal test (DMS_RECORDER_SELFTEST) builds a minimal .mov and checks reading, areas and commands.",
        code: { file: "Form1.cpp", text: recMovie },
      },
    ],
  },
  cpp_mywa: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window with the chat list, the conversation area and the AI panel (provider, style, what you want to say, the draft and the buttons); the code in Form1.cpp reads WhatsApp, calls the AI and draws the chats and the replies.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The list on the left, the conversation on the right and the AI panel below." },
        { name: "Menu1", kind: "Menu", text: "File (Refresh chats, Import an exported chat, AI keys, Connect and Disconnect WhatsApp, Quit), View (theme) and Help." },
        { name: "Tick", kind: "Timer", text: "Every second: what arrived through the bridge and, every few, new messages from WhatsApp Desktop." },
        { name: "Side / Search", kind: "Frame / Entry", text: "The chat column and its search box." },
        { name: "ChatArea", kind: "Frame", text: "Where the code draws the bubbles and the three suggested replies." },
        { name: "AiBar", kind: "Frame", text: "The AI panel." },
        { name: "Provider / Tone", kind: "Combobox", text: "Claude or ChatGPT, and the style of the reply." },
        { name: "Intent", kind: "Entry", text: "What you want to say (optional); Enter asks for replies." },
        { name: "BtnSuggest", kind: "Button", text: "✨ Suggest replies." },
        { name: "Draft", kind: "Text", text: "The draft; Enter sends it (Shift+Enter, a new line)." },
        { name: "BtnSend", kind: "Button", text: "Send ➤: sends the draft to the open chat." },
        { name: "BtnAttach", kind: "Button", text: "📎 Attach: sends a file, with the draft as caption." },
        { name: "Tasks", kind: "Code", text: "The list row and the tasks view are drawn by the code, in Side and ChatArea." },
        { name: "Status", kind: "StatusBar", text: "How many chats, from where, which AI and how it sends." },
      ],
      apis: [
        "Claude through the Messages API (HTTP with curl): claude-opus-5-5, low effort for quick replies and server-side fallbacks if the model declines",
        "ChatGPT through the OpenAI API (HTTP with curl), with the model you choose",
        "The system's SQLite through dlopen: the WhatsApp Desktop database, read-only",
        "security (macOS Keychain): the AI keys",
        "Fl_JPEG_Image and Fl_PNG_Image (FLTK): profile pictures, received photos and the QR code",
        "Official WhatsApp Business API (Meta's Cloud API, Graph API with curl): sending texts and attachments",
        "wabridge, a Go program with whatsmeow (the WhatsApp Web protocol): link with a QR code, send and receive; the app starts it and talks to it over stdin/stdout",
        "WhatsApp Desktop's ContactsV2.sqlite (read-only): the names of who writes in groups",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: on the left a Frame with an Entry to search, on the right a Frame for the conversation and, below, another with two Comboboxes (AI and style), an Entry, the green suggest button, a Text for the draft and the “Send ➤” and “📎 Attach” buttons.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (the “Generated C++” tab) has each component and the virtual methods BtnSuggest_click, Intent_enter, BtnSend_click, BtnAttach_click, Provider_select, Tick_timer and Menu1_click, which Form1 overrides.",
        shot: "generated",
      },
      {
        title: "3. Reading WhatsApp without touching it",
        text: "WhatsApp Desktop keeps the chats in an SQLite database. The app opens it read-only with the SQLite that comes with macOS (loaded through dlopen, no new libraries) and reads the chats and the latest messages. Without WhatsApp Desktop, it reads a chat exported from an iPhone or Android.",
        shot: "code",
        code: { file: "Form1.cpp", text: mywaDb },
      },
      {
        title: "4. Asking Claude for replies",
        text: "C++ has no official Claude SDK, so the app calls the Messages API over HTTP with curl: Claude Opus 5.5 at low effort (they are short chat replies) and server-side fallbacks if the model declines. The key goes in a temporary file only the user can read, not on the command line. ChatGPT works the same, with its API.",
        code: { file: "Form1.cpp", text: mywaClaude },
      },
      {
        title: "5. Reading the answer",
        text: "The answer is read with a small JSON reader: only the text blocks, and if the model declined (“refusal”) the app says so. The instructions ask for three replies separated by “---”, in the chat's language and without making up details.",
        code: { file: "Form1.cpp", text: mywaParse },
      },
      {
        title: "6. Photos, attachments and theme",
        text: "Each contact's picture comes from Media/Profile (the 96×96 thumbnail) and is cropped into a circle; received photos show in the bubble and documents open with a click. The light or dark theme changes the colours of the drawings and of the design's controls. Its tests (DMS_MYWA_SELFTEST) read a made-up database shaped like WhatsApp's, chats exported from iPhone and Android and answers from Claude and OpenAI; a test server checked the headers and body of both APIs.",
        code: { file: "Form1.cpp", text: mywaSend },
      },
      {
        title: "7. Who writes in groups",
        text: "WhatsApp Desktop no longer stores the sender's name in clear text (it shows a code). The app looks it up in this order: the address book (ContactsV2.sqlite, attached read-only to the query), the group member's name, their profile name (“~ Ana”) and, if there is none, their phone number. Its test builds a made-up address book and checks each case.",
        code: { file: "Form1.cpp", text: mywaWho },
      },
      {
        title: "8. Sending: button, Enter and the official API",
        text: "“Send ➤”, Enter in the draft or “Send” on a suggested reply sends the message. Enter is caught with Fl::event_dispatch before it reaches the field, and Shift+Enter still makes a new line. With the official WhatsApp Business API, a JSON goes to Meta's Graph API; attachments are uploaded first as a form. A test server checked the token, the JSON and the file upload.",
        code: { file: "Form1.cpp", text: mywaEnter },
      },
      {
        title: "9. The bridge with WhatsApp (QR)",
        text: "To use your usual WhatsApp without another app, the demo ships wabridge next to it, a Go program with the whatsmeow library (the WhatsApp Web protocol). The app starts it, talks to it over stdin/stdout with one JSON line per command and shows the QR code to link it. Messages and attachments arrive through it, are saved to mensajes.jsonl and merged with WhatsApp Desktop's without duplicates. It is not official, so the app warns about the ban risk before enabling it.",
        code: { file: "main.go", text: mywaBridge },
      },
      {
        title: "10. Tasks from a chat",
        text: "The “Tasks” row is drawn by the chat list itself, at the top, with the pending count; clicking it switches the chat area to the tasks view (pending first, newest on top, and the done ones struck through). “+ Task” in the header takes the last message you received and a right-click on a bubble takes that message; each task keeps the chat it came from to go back to it. They are saved in tareas.jsonl; the interface tests make the clicks, the right one too.",
        code: { file: "Form1.cpp", text: mywaTasks },
      },
      {
        title: "11. Selecting, searching and scrolling",
        text: "The code draws the conversation, so it also handles text selection: drawing each line stores where each letter starts, and the mouse becomes (message, line, letter). Dragging selects, double-click takes the whole message and Cmd+C copies it with its line breaks. The wheel scrolls through the history (reaching the top loads 200 more messages) and “🔍 Search” searches the whole chat, highlights each hit and jumps between them. Pending tasks have a green, orange or red dot by age, also on the chat in the list.",
        code: { file: "Form1.cpp", text: mywaSelect },
      },
      {
        title: "12. Another language, flags and stickers",
        text: "“🌐 Translate” stores the language (detected or chosen) per contact. What you receive is translated in batches: the AI (through the same ai_ask function as the suggestions) returns JSON with the language and one translation per message, saved in traducciones.jsonl. What you write is translated before sending and your original stays below it, in your bubble. The header shows the country's flag and local time (from the phone prefix and the system's time zone database; in groups, those of who writes). Stickers are WebP: macOS's sips turns them into PNG on another thread.",
        code: { file: "Form1.cpp", text: mywaTranslate },
      },
      {
        title: "13. The assistant: investigating a message",
        text: "“🤖 Assistant”, in the app bar, is a chat with AI about your chats. Each question carries a summary of the 60 most recent chats (name, date, the start of the last message, whether it awaits a reply, labels, tasks and CRM stage) and, if you mention someone with @, their conversation, card, lead and tasks. Right-clicking a client's message, “🤖 Investigate with AI”, opens the assistant with that chat and that message. With Claude, the request carries the web search tool in case outside information is needed; ready replies are marked between “<<<RESPUESTA” and “>>>”. There, Enter never sends anything over WhatsApp; the tests check it.",
        code: { file: "Form1.cpp", text: mywaAssist },
      },
      {
        title: "14. The app colours",
        text: "View › Colours… (or ⚙️ Settings) opens a single sheet with the theme, the app colour, the chat background and that of your messages. Each colour is a palette with a light and a dark version: the theme sets the base and apply_colors changes the accent, buttons, highlights, bubbles and background on top. Colours with a meaning (task age, CRM stages, labels) don't change. The interface test fills in the sheet, checks the colours in dark mode, that they are saved and that “Back to the usual colours” restores them.",
        code: { file: "Form1.cpp", text: mywaColors },
      },
      {
        title: "15. Several numbers in tabs",
        text: "Each number has its own folder (the main one, the usual one; the others, cuentas/<id>) with its WhatsApp session, messages, tasks, CRM, cards and labels. Each has its own bridge, all running at once: the Bridge class is no longer a single instance, each bridge keeps a distinct generation number and its lines reach the window tagged with the number they come from. Lines from the visible number take the usual path; those from another just add to its tab. Switching tabs loads that number's data; WhatsApp Desktop and the figures panel belong to the main number. A system lock prevents two bridges on the same account.",
        code: { file: "Form1.cpp", text: mywaAccounts },
      },
      {
        title: "16. Console mode",
        text: "File › Open console mode opens Terminal with MyWhatsapp --console: the same app, with everything, but no window. It starts just like the window (settings, chats, each number's bridge) and whatever is a dialog in the window becomes a question in the terminal: a confirmation, a form field by field, a numbered menu. A thread reads the commands (open, read, send, suggest, assistant, tasks, crm, dash, status, accounts…, in English or Spanish) and, while it waits, the app keeps serving the bridge and the AI: whatever arrives (a new message, the suggested replies, the assistant's answer) is printed above the command line. The QR code for linking is drawn in the terminal with half blocks, black on white. The test feeds it a list of commands with the sample chats.",
        code: { file: "Form1.cpp", text: mywaConsole },
      },
    ],
  },
  cpp_minilang: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window with its menu, the timer, the typing field, the Check button and the status bar; the code in Form1.cpp draws the units, the games and the results, keeps the progress and the language packages, and leaves the app in the menu bar.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "Home, lessons, results and languages; when closed, the app stays in the menu bar." },
        { name: "Menu1", kind: "Menu", text: "File (next lesson, review, placement test, languages, import), View (daily goal and voice) and Help." },
        { name: "Tick", kind: "Timer", text: "Every second: lives coming back and the menu bar kept up to date." },
        { name: "Board", kind: "Frame", text: "Where the code draws everything: units, games and results (a custom Fl_Widget)." },
        { name: "Answer", kind: "Entry", text: "To type the translation or what you hear; Enter checks (Answer_enter)." },
        { name: "BtnCheck", kind: "Button", text: "Check and Continue (BtnCheck_click): green if right, red if not." },
        { name: "Status", kind: "StatusBar", text: "The language, the current unit, the streak and today's goal." },
      ],
      apis: [
        "Language packages: one .json per language in the “paquetes” folder, read with a small JSON reader",
        "Levenshtein distance: accepting a typo or missing accents, with a note",
        "Spaced repetition: each sentence comes back after 1, 2, 4, 7, 15 or 30 days depending on how well you know it",
        "say (macOS), launched with posix_spawn: the voice for listening and for hearing what you got right",
        "Objective-C runtime: the streak and goal in the menu bar, with the next lesson and a review",
        "Tatoeba (tatoeba.org, CC BY 2.0 FR): the sentences of the 10,000-word course, ordered by a Python script",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: a Frame filling the window (Board), inside it an Entry to type (Answer) and the Check button (BtnCheck), the Menu, the Timer and a StatusBar. Everything else (units, games and results) is drawn by the code.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (the “Generated C++” tab) has each component and the virtual methods BtnCheck_click, Answer_enter, Tick_timer and Menu1_click, which Form1 overrides. The field and the button sit on top of the drawing and the code places them for each game.",
        shot: "generated",
      },
      {
        title: "3. Languages are packages",
        text: "Each language is a .json file with its units (A1 to C1) and its sentences, with the accepted forms separated by “/” (“I'm fine/I am fine”). Installing one writes its file to the “paquetes” folder; on start the app reads whatever is there, and “Import a package…” accepts packages made by others in the same format. The English course has 15 units and 180 sentences; the Spanish one, for English speakers, the same ones reversed.",
        shot: "code",
        code: { file: "Form1.cpp", text: mlInstall },
      },
      {
        title: "4. Ten games per lesson",
        text: "Each unit has three lessons. A lesson takes the new sentences of its part of the unit plus two to review, and builds ten games in an order that goes from recognising to writing: choose the translation, put the words in order (with a few extra ones as decoys), match pairs, understand the sentence, write it and listen to it. Without a voice on the computer, listening becomes writing.",
        code: { file: "Form1.cpp", text: mlLesson },
      },
      {
        title: "5. Gentle checking",
        text: "Answers are compared without capitals or punctuation. If only the accents are missing, it counts with a note (“Watch the accents”); a typo (one letter, or two in long sentences) also counts and shows how it is spelled. Short words get no leeway: “no” and “na” are not the same.",
        code: { file: "Form1.cpp", text: mlCheck },
      },
      {
        title: "6. Review, streak and lives",
        text: "Each sentence keeps how well you know it and when to review it: right, it goes up and takes longer to come back; wrong, it goes down and comes back today. XP adds to the daily goal and the streak counts days in a row (skip yesterday and today and it is lost). A mistake costs a life and the game comes back at the end; lives return on their own every half hour. The internal tests (DMS_MINILANG_SELFTEST) check all of this with fixed dates, and the interface tests (DMS_MINILANG_UITEST) play whole lessons with clicks.",
        code: { file: "Form1.cpp", text: mlRemember },
      },
      {
        title: "7. The voice and the menu bar",
        text: "On macOS, say reads the sentence with a voice for the language (it picks one among those installed), slower with 🐢, and the previous one stops when another starts. When you close the window, MiniLang stays in the menu bar with the streak and what is left for the goal (“🔥 6  15/20”); its menu opens the next lesson or a quick review.",
        code: { file: "Form1.cpp", text: mlSpeak },
      },
      {
        title: "8. A 10,000-word course, topic by topic",
        text: "The big course comes from Tatoeba, a free collection of sentences translated by people (CC BY 2.0 FR). A Python script (scripts/demo-extra/minilang/build_course.py) orders it like a real course. From A1 to B1 it follows a syllabus: greetings, please and thank you, introducing yourself, the verb to be (then its negatives and questions), numbers, family, the present, the past, the future, conditionals… Each topic's grammar is recognised in the sentence with a regular expression and its vocabulary by its English words; from the sentences that fit it takes, one by one, the short ones that bring one, two or three new words (depending on the level), without repeating the same thing. From B2 to C2, up to 10,000 words, it teaches them from the most to the least used (counted across two million sentences, without proper names) and groups their sentences by the level's grammar or by the word's field in WordNet: people, places, eating and drinking, feelings… The result is a .json package shipped inside the app; if you already had the previous course, it swaps it by itself.",
        code: { file: "build_course.py", text: mlCourse },
      },
    ],
  },
  cpp_pass: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window with its menu, the top bar (search and buttons), the master password field, the open and save dialogs and the status bar; the code in Form1.cpp has all of KeePass's cryptography written by hand, reads and writes the KDBX format and draws the groups, the entries and the lock screen.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The welcome screen, the lock screen and the vault: groups, entries and the selected entry." },
        { name: "Menu1", kind: "Menu", text: "File (new, open, save, lock), Passwords (entries and groups), Tools (generator, review, master key, security) and Help." },
        { name: "Tick", kind: "Timer", text: "Every second: clear the clipboard on time and lock after 5 minutes without use." },
        { name: "DlgOpen / DlgSave / DlgKey", kind: "OpenDialog / SaveDialog", text: "Open and save .kdbx files and choose the key file." },
        { name: "Search", kind: "Entry", text: "Searches titles, usernames, URLs and notes as you type." },
        { name: "BtnAdd / BtnGen / BtnLock / BtnSave", kind: "Button", text: "New entry, generator, lock and save." },
        { name: "Board", kind: "Frame", text: "Where the code draws everything (a custom Fl_Widget)." },
        { name: "Master / BtnUnlock", kind: "Password / Button", text: "The master password and Unlock (Master_enter, BtnUnlock_click)." },
        { name: "Status", kind: "StatusBar", text: "The file, how many entries, and the cipher and derivation in use." },
      ],
      apis: [
        "KDBX 4 (and reading KDBX 3.1): the KeePass and KeePassXC format",
        "AES-256-CBC, ChaCha20 and Salsa20; SHA-256, SHA-512 and HMAC-SHA-256; BLAKE2b; Argon2d and Argon2id, all written in the code",
        "DEFLATE (gzip) to read compressed databases",
        "arc4random_buf (macOS): the system's randomness for keys and the generator",
        "Tested with keepassxc-cli and pykeepass in both directions",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top, a Frame with the search box and four buttons; below, another Frame (Board) with the Password field for the master password and the Unlock button; three dialog components (OpenDialog and SaveDialog) for .kdbx files and the key file, the Menu, the Timer and the StatusBar.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (the “Generated C++” tab) has each component and the virtual methods BtnUnlock_click, Master_enter, BtnAdd_click, BtnGen_click, BtnLock_click, BtnSave_click, Tick_timer and Menu1_click. The dialogs come with their title and filter (*.kdbx): DlgOpen.execute() returns the chosen path.",
        shot: "generated",
      },
      {
        title: "3. The key: password, key file and Argon2",
        text: "As in KeePass, the composite key is the SHA-256 of the password and, if there is one, of the key file (DMarlonPass reads and creates KeePass's XML 2.0 key files). Then the derivation makes it slow on purpose: Argon2d or Argon2id with 64 MiB, or AES-KDF with millions of rounds. The opening time is measured on the computer itself when the database is created.",
        shot: "code",
        code: { file: "Form1.cpp", text: psKey },
      },
      {
        title: "4. Argon2 without libraries",
        text: "Argon2 fills memory with 1 KiB blocks mixed with BLAKE2b; this is its heart, the G function from RFC 9106. The internal tests check it against the official Argon2d, Argon2i and Argon2id vectors, and it does 64 MiB in about 130 ms.",
        code: { file: "Form1.cpp", text: psArgon },
      },
      {
        title: "5. The file: per-block HMAC and AES or ChaCha20",
        text: "The header comes with its SHA-256 and its HMAC; the content, encrypted with AES-256-CBC or ChaCha20, is split into 1 MiB blocks, each with its own HMAC-SHA-256 key. If a single byte changes, it will not open; if the password is wrong, the header HMAC fails. Every save uses a new seed, initial vector and Argon2 salt.",
        code: { file: "Form1.cpp", text: psBlocks },
      },
      {
        title: "6. Passwords, encrypted inside too",
        text: "Inside the file, the XML keeps passwords encrypted again with a separate stream (ChaCha20 in KDBX 4, Salsa20 in KDBX 3), in document order. DMarlonPass works on that same XML: what it does not know (icons, attachments, custom fields, other programs' data) is saved as is, and when editing, the previous version goes to the history as in KeePass.",
        code: { file: "Form1.cpp", text: psProtect },
      },
      {
        title: "7. Checked with KeePassXC and pykeepass",
        text: "The internal tests (DMS_PASS_SELFTEST) carry two real databases: one created with KeePassXC (KDBX 3.1, AES-KDF) and one with pykeepass (KDBX 4, Argon2d, with an attachment and a protected field). In the other direction, what DMarlonPass saves (AES-256 and ChaCha20 with Argon2d, Argon2id or AES-KDF, with and without a key file) opens in keepassxc-cli and pykeepass.",
        code: { file: "Form1.cpp", text: psTest },
      },
      {
        title: "8. Locking without a trace",
        text: "On lock (by hand, with ⌘L or after 5 minutes without use) everything decrypted and the key are overwritten with zeros in a way the compiler cannot skip; the clipboard clears after 20 seconds. Files are written aside and then renamed, with permissions only for you.",
        code: { file: "Form1.cpp", text: psLock },
      },
    ],
  },
  cpp_ccusage: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window with its menu, the top bar (the source, what is shown, the period and the buttons), the timer and the status bar; the code in Form1.cpp reads the Claude Code logs or calls the Admin API, works out what each message costs and draws the dashboard with the heatmap.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The dashboard: the figures, the heatmap, the bars and the tables." },
        { name: "Menu1", kind: "Menu", text: "File (refresh, export to CSV, settings, menu bar, quit), View (cost, tokens, sessions) and Help (how it works and the prices)." },
        { name: "Tick", kind: "Timer", text: "Every second: the status bar, midnight and, every 15 minutes, another read." },
        { name: "Source / Metric / Period", kind: "Combobox", text: "Where the data comes from, what is measured and the period of the tables (Source_select, Metric_select, Period_select)." },
        { name: "BtnRefresh / BtnSettings / BtnBar", kind: "Button", text: "Refresh now, the settings and minimize to the menu bar." },
        { name: "Board", kind: "Frame", text: "Where the code puts the dashboard (its own Fl_Widget, drawn entirely in code)." },
        { name: "Status", kind: "StatusBar", text: "The source, the time of the last read and how long until the next, or how the read is going." },
      ],
      apis: [
        "The Claude Code logs: one .jsonl per session in ~/.claude/projects, with the usage of each response",
        "The Claude Code Analytics API (/v1/organizations/usage_report/claude_code) with an admin key, through curl",
        "Anthropic API prices per model: input, 5-minute and 1-hour cache, cache reads, output and fast mode",
        "NSStatusItem and NSMenu from C++ with the Objective-C runtime (objc_msgSend)",
        "Fl::awake so the threads that read and download notify the window",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top, a Frame with three Comboboxes (Source, View and Period) and three buttons; below, another Frame (Board) for the dashboard, the Menu, a one-second Timer and the StatusBar.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated C++” tab) has each component and the virtual methods Source_select, Metric_select, Period_select, BtnRefresh_click, BtnSettings_click, BtnBar_click, Tick_timer and Menu1_click; Form1 fills them in and puts the dashboard inside Board.",
        shot: "generated",
      },
      {
        title: "3. Reading gigabytes without copying them",
        text: "The logs weigh gigabytes, and almost all of it is the text of the conversations. Each line is walked through without copying it: only the keys that matter are read (the type, the date, the session, the model and the usage) and the rest is skipped. So a text that contains «\"usage\"» can't fool it: only the real usage, the message's, counts.",
        shot: "code",
        code: { file: "Form1.cpp", text: ccLite },
      },
      {
        title: "4. Each message, once",
        text: "Claude Code writes the same response on several lines (one per chunk) and sometimes in several files: each message is counted once by its id and its request's. For each file it remembers how far it read, so the next read only brings what's new; a half-written line is left for next time. Checked against the real logs with a separate calculation in Python: the same messages and the same cost.",
        code: { file: "Form1.cpp", text: ccScan },
      },
      {
        title: "5. What each model costs",
        text: "The cost uses each model's price per million tokens: input, 5-minute and 1-hour cache writes, cache reads and output; fast mode costs twice as much and Haiku 5.5 changes price above 100,000 input tokens. With a Pro or Max plan you don't pay this way: it's what it would cost with the API.",
        code: { file: "Form1.cpp", text: ccPrice },
      },
      {
        title: "6. The Claude Code Analytics API",
        text: "With the “Admin API” source, the app asks /v1/organizations/usage_report/claude_code for each day with your sk-ant-admin key, page by page, on another thread. The key goes in a curl config file that only you can read, not on the command line. Closed days are kept; today and yesterday are asked for again.",
        code: { file: "Form1.cpp", text: ccApi },
      },
      {
        title: "7. The heatmap",
        text: "Like GitHub's: 53 columns of weeks, Monday to Sunday, and four shades of green by the quartiles of the days with usage. Each square is recorded for the mouse: hovering shows the day with its figures and clicking shows its details on the right.",
        code: { file: "Form1.cpp", text: ccHeat },
      },
      {
        title: "8. In the menu bar",
        text: "The menu bar icon is an NSStatusItem made from C++ with objc_msgSend: today's spend next to the icon and a menu with the week, the month, the last 7 days and the spend by model. When you close the window, the app leaves the Dock and stays in the bar, reading every 15 minutes.",
        code: { file: "Form1.cpp", text: ccBar },
      },
    ],
  },
  pascal_travel: {
    intro:
      "It was made in DMarlon Studio with the Pascal (Lazarus) target: the Designer provides the window with its menu, the left panel with the fields, combo boxes, check boxes, options and buttons, the timer and the status bar; the code in Form1.pas calls Claude Code, reads the plan and draws the vertical image and the dossier pages.",
    tech: {
      language: "Object Pascal (Free Pascal)",
      target: "Desktop with Lazarus (LCL): the studio's Pascal target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The left panel and the preview." },
        { name: "Menu1", kind: "Menu", text: "File (prepare, save, open and save the plan, the example), View (image or dossier) and Help." },
        { name: "Tick", kind: "Timer", text: "While Claude Code works: how long it has taken." },
        { name: "Origin / Dest", kind: "Entry", text: "The origin and destination; Enter in the destination prepares the plan (Dest_enter)." },
        { name: "Days / Pace / Budget", kind: "Combobox", text: "The days (1 to 14), the pace and the budget." },
        { name: "ChkHistory… ChkKids", kind: "Checkbutton", text: "Your interests: they go into the request for Claude." },
        { name: "RadImage / RadDossier", kind: "Radiobutton", text: "Vertical image or PDF dossier (RadImage_click, RadDossier_click)." },
        { name: "BtnPlan / BtnSave", kind: "Button", text: "Prepare the plan (or cancel it) and save it." },
        { name: "Stage", kind: "Frame", text: "Where the code puts the preview (a TPaintBox)." },
        { name: "Status", kind: "StatusBar", text: "The plan shown, how long it took or the error." },
      ],
      apis: [
        "Claude Code: “claude -p --output-format json --json-schema …” with TProcess, in a TThread",
        "fpjson and jsonparser to read the plan (structured_output)",
        "The LCL canvas (TBitmap) for the 1080 × 1920 image and the A4 pages",
        "fpPDF (fcl-pdf) for the dossier, with the pages as JPEG",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the Pascal (Lazarus) target: on the left, a white Frame with two Entries (origin and destination), three Comboboxes (days, pace and budget), six Checkbuttons with the interests, two Radiobuttons for the format and two Buttons; on the right, another Frame (Stage) for the preview, the Menu, the Timer and the StatusBar.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The TFormDesign class (“Generated Pascal” tab) creates each component and declares the virtual methods BtnPlan_click, BtnSave_click, RadImage_click, RadDossier_click, Dest_enter, Tick_timer and Menu1_click; TForm1 fills them in.",
        shot: "generated",
      },
      {
        title: "3. Claude Code from the app",
        text: "The request (origin, destination, days and the rest) goes to “claude -p” through standard input, on another thread. With --json-schema, Claude Code answers with an object that follows the plan's schema; --tools= removes its tools (it only writes) and --no-session-persistence doesn't keep the session.",
        shot: "code",
        code: { file: "Form1.pas", text: trClaude },
      },
      {
        title: "4. Reading the plan",
        text: "The “--output-format json” answer carries the plan already validated in structured_output (or as text in result) and, if something fails, is_error with the reason. It is read with fpjson; day titles are cleaned (“Day 1: …”) because the app already adds the number.",
        code: { file: "Form1.pas", text: trParse },
      },
      {
        title: "5. A vertical image where everything fits",
        text: "The image is 1080 × 1920. It is measured before drawing: with descriptions on two lines, on one or without them, and with slightly smaller type if needed; it is drawn with the most detail that fits. A two-day plan gets everything; a seven-day one, just the essentials.",
        code: { file: "Form1.pas", text: trFit },
      },
      {
        title: "6. The PDF dossier",
        text: "Each A4 page is drawn on the canvas at 150 dpi (cover, one per day and the tips), saved as JPEG and fpPDF puts it into the PDF as is (poUseRawJPEG): a five-page dossier weighs less than 1 MB and looks the same in any reader.",
        code: { file: "Form1.pas", text: trPdf },
      },
    ],
  },
  cpp_radio: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window with its menu, the search bar (the field, the country and the button), the timer and the status bar; the code in Form1.cpp draws the whole desk, searches Radio Browser, reads what is playing and plays each channel.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The desk: screen, knobs, channels and pads." },
        { name: "Menu1", kind: "Menu", text: "File (record, recordings folder), Channels (play, mute, clear, stop all) and Help." },
        { name: "Tick", kind: "Timer", text: "Ten times a second: fades, meters, the sleep timer and, every 20 s, what is playing." },
        { name: "Search / BtnSearch", kind: "Entry / Button", text: "Find stations by name (Search_enter, BtnSearch_click)." },
        { name: "Country", kind: "Combobox", text: "The stations' country (Country_select)." },
        { name: "Board", kind: "Frame", text: "Where the code puts the desk (its own Fl_Widget)." },
        { name: "Status", kind: "StatusBar", text: "The selected channel, what is playing and the recording." },
      ],
      apis: [
        "Radio Browser (api.radio-browser.info): an open database of stations, through curl",
        "Shoutcast and Icecast ICY metadata (Icy-MetaData: 1, StreamTitle)",
        "AVPlayer (AVFoundation) from C++ through the Objective-C runtime, one per channel",
        "ffplay (FFmpeg) on Windows and Linux",
        "curl also to record the station as it arrives",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target and a dark window: at the top, a Frame with the search Entry, the country Combobox and the button; below, another Frame (Board) for the desk, the Menu, a 100 ms Timer and the StatusBar.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated C++” tab) has each component and the virtual methods Search_enter, BtnSearch_click, Country_select, Tick_timer and Menu1_click; Form1 fills them in and puts the desk inside Board.",
        shot: "generated",
      },
      {
        title: "3. Finding stations",
        text: "Each genre pad searches Radio Browser by its tag (jazz, rock, news…), most voted first and only working ones; with a country, only that country's. The answer is JSON, and only stations with a valid audio address are kept.",
        shot: "code",
        code: { file: "Form1.cpp", text: rdSearch },
      },
      {
        title: "4. What's playing",
        text: "Every 20 seconds, for the channels that are playing, a few seconds of the station are requested with “Icy-MetaData: 1”: every icy-metaint bytes the server inserts a block with StreamTitle='Artist - Title'. Tested with real stations.",
        code: { file: "Form1.cpp", text: rdIcy },
      },
      {
        title: "5. Six players at once",
        text: "On macOS each channel is an AVFoundation AVPlayer, loaded on the fly and used from C++ with objc_msgSend: initWithURL:, play, pause and setVolume:, each with its own volume. On Windows and Linux, ffplay.",
        code: { file: "Form1.cpp", text: rdPlayer },
      },
      {
        title: "6. Fades and meters",
        text: "Ten times a second, each channel's volume moves towards its fader times the master (or zero if muted), at the speed of the fade knob; the station being replaced fades away. The screen's meters show that volume.",
        code: { file: "Form1.cpp", text: rdFade },
      },
    ],
  },
  cpp_blocks: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window with its menu and a 16 ms Timer (60 frames per second); the code in Form1.cpp holds the whole game and draws everything, from the city to the sparks.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The game: the well, the panels, the city and the effects." },
        { name: "Menu1", kind: "Menu", text: "Game (new game, pause, sound, quit) and Help (controls and about)." },
        { name: "Tick", kind: "Timer", text: "Every 16 ms: falling, held keys, sparks and drawing." },
        { name: "Board", kind: "Frame", text: "Where the code puts the game (its own Fl_Widget that receives the keyboard)." },
      ],
      apis: [
        "FLTK: fl_draw for all the drawing and FL_KEYBOARD / FL_KEYUP for the keyboard",
        "No game libraries: the logic, collisions and scoring are in the code",
        "afplay with the macOS system sounds",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: a Frame (Board) filling the window, the Menu and a 16 ms Timer. Nothing else: the rest is drawn.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated C++” tab) has the Frame and the virtual methods Tick_timer and Menu1_click; Form1 puts the game inside Board and moves it with the timer.",
        shot: "generated",
      },
      {
        title: "3. The seven-bag",
        text: "Pieces don't just come out at random: one of each goes into a bag, it is shuffled and they are drawn; when it runs out, another bag. So you never go long without the long piece.",
        shot: "code",
        code: { file: "Form1.cpp", text: nbBag },
      },
      {
        title: "4. Rotating with kicks",
        text: "When rotating, if the piece hits the wall or other blocks, it tries pushing it one or two columns (or one row up) before giving up: that's what lets you rotate against the wall.",
        code: { file: "Form1.cpp", text: nbRotate },
      },
      {
        title: "5. Points, combos and levels",
        text: "When the piece locks, full lines are removed: 100, 300, 500 or 800 points times the level, half as much again for two fours in a row and an extra per combo. Every 10 lines the level goes up and falling speeds up.",
        code: { file: "Form1.cpp", text: nbLock },
      },
      {
        title: "6. Held keys",
        text: "The system's key repeat isn't good for playing: the game remembers which arrow is held (FL_KEYBOARD and FL_KEYUP) and, each frame, moves it by itself after 0.17 s, one column every 0.05 s.",
        code: { file: "Form1.cpp", text: nbKeys },
      },
    ],
  },
  pdf20: {
    intro:
      "It was made in DMarlon Studio with the Python (tkinter) target: the Designer provides the window with the 20 tools as clickable labels, the file list, the options frame, the preview Canvas and the buttons; the code in app.py holds the 20 tools, each a function that can be tested without a window.",
    tech: {
      language: "Python 3",
      target: "Desktop with tkinter: the studio's Python target, an app for macOS and Windows (with PyInstaller)",
      components: [
        { name: "Form1", kind: "Window", text: "The tools on the left, files and options in the middle and the preview on the right." },
        { name: "BtnT1 … BtnT20", kind: "Label", text: "The 20 tools: clickable colored labels (BtnT1_click…)." },
        { name: "Files", kind: "Listbox", text: "The chosen files, in order (Files_select)." },
        { name: "Opts", kind: "Frame", text: "Where the code puts each tool's options." },
        { name: "Preview", kind: "Canvas", text: "The preview: click and drag to place text, notes, boxes or the signature (Preview_mouse_down, Preview_drag, Preview_mouse_up)." },
        { name: "BtnRun", kind: "Button", text: "Do it (on another thread)." },
        { name: "Status", kind: "StatusBar", text: "What is being done and what came out." },
      ],
      apis: [
        "pypdf: merge, split, rotate, annotate, AES-256 encryption, compression",
        "pypdfium2: page rendering (preview, images, redaction)",
        "reportlab: what is drawn on top (marks, numbers, text) and Word/Excel to PDF",
        "python-docx, openpyxl, python-pptx and pdfminer.six: Word, Excel and PowerPoint",
        "pyHanko: PAdES signing and verification",
        "macOS Vision (pyobjc): OCR",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the Python (tkinter) target: a dark Frame with 20 clickable Labels in five groups, a Listbox for the files, a Frame for the options, a Canvas for the preview with its mouse events, the buttons and the StatusBar.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated Python” tab) creates each component and binds its events to Form1's methods: BtnT1_click to BtnT20_click, Files_select, Preview_mouse_down, Preview_drag, Preview_mouse_up, BtnRun_click…",
        shot: "generated",
      },
      {
        title: "3. Drawing on top of a page",
        text: "Watermarks, numbers, text and OCR use the same trick: reportlab draws a transparent page of the same size and pypdf merges it with the original. If the page is rotated, the rotation is moved into the content first.",
        shot: "code",
        code: { file: "app.py", text: p20Stamp },
      },
      {
        title: "4. Real redaction",
        text: "A black box on top isn't enough: the text would still be underneath. Affected pages are rendered as images with pypdfium2, the boxes are filled and the page becomes that image; what was underneath disappears from the file. Words are found with pdfminer.six, letter by letter.",
        code: { file: "app.py", text: p20Redact },
      },
      {
        title: "5. Verifiable digital signature",
        text: "The first time, the app creates its own certificate (2048-bit RSA) stored for the user only; pyHanko signs the PDF as PAdES with a visible stamp and the drawn signature. Verification checks that nothing changed since it was signed.",
        code: { file: "app.py", text: p20Sign },
      },
      {
        title: "6. OCR with text in place",
        text: "Each scanned page is rendered at 300 dpi and macOS Vision recognizes the lines with their boxes. Each line is written invisibly (text mode 3) and stretched to its width: the PDF looks the same, but can be searched and copied.",
        code: { file: "app.py", text: p20Ocr },
      },
    ],
  },
  cpp_bc3: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the bar with the search and the buttons, the two frames for the tree and the detail, the status bar, the menu and the open and save dialogs; the code in Form1.cpp reads the FIEBDC-3 format, calculates the prices and builds the tree, the tables and the summary.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The viewer: loads the .bc3, fills the tree and shows the detail." },
        { name: "Menu1", kind: "Menu", text: "File (open, sample, export, quit), View (search, expand and collapse chapters, summary) and Help." },
        { name: "Search", kind: "Entry", text: "Search by code or text; Enter jumps to the next result." },
        { name: "BtnOpen, BtnSample, BtnExport", kind: "Button", text: "Open a .bc3, open the sample and export to CSV." },
        { name: "TreeHost, DetailHost", kind: "Frame", text: "Where the code puts the tree (Fl_Tree) and the detail (header, Fl_Tabs and tables)." },
        { name: "DlgOpen, DlgSave", kind: "OpenDialog / SaveDialog", text: "The native dialogs to pick the .bc3 and the CSV." },
        { name: "Status", kind: "StatusBar", text: "The file, format, program, concepts and total." },
      ],
      apis: [
        "FLTK: Fl_Tree with its own items (Fl_Tree_Item::draw_item_content), Fl_Table_Row, Fl_Tabs and Fl_Text_Display",
        "The FIEBDC-3 format read in code, no libraries: records, character sets and calculations",
        "fl_open_callback: open a .bc3 from the Finder; drag and drop onto the tree",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top a Frame with the title, the search (Entry) and three buttons; below, two Frames for the tree and the detail; the status bar, the Menu and the open and save dialogs.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated C++” tab) has the widgets and the virtual methods Search_enter, BtnOpen_click, BtnSample_click, BtnExport_click and Menu1_click; Form1 creates the Fl_Tree, the tabs and the tables inside the frames.",
        shot: "generated",
      },
      {
        title: "3. Each program's accents",
        text: "FIEBDC-3 states its character set in the ~V record: 850 (the default), 437 or ANSI. Everything is converted to UTF-8 with one table per set; if the file is already UTF-8, it is kept.",
        shot: "code",
        code: { file: "Form1.cpp", text: bcDecode },
      },
      {
        title: "4. Masked percentages",
        text: "A concept with % (auxiliary means, tools…) has no price of its own: it applies to the previous lines of the breakdown. What comes before the % is a mask: “MO%AUX” only adds the lines whose code starts with “MO”.",
        code: { file: "Form1.cpp", text: bcPercent },
      },
      {
        title: "5. Measurements with subtotals and formulas",
        text: "Each measurement line multiplies the units, length, width and height it has. Type 1 is a partial subtotal, 2 a running one and 3 a formula with a, b, c and d, evaluated by a small parser.",
        code: { file: "Form1.cpp", text: bcMeasure },
      },
      {
        title: "6. Are indirect costs included?",
        text: "Some programs leave the ~K record's indirect costs inside each item and others don't. The viewer works out the total both ways and keeps the one that matches the file's amount; if nothing matches, the header says so.",
        code: { file: "Form1.cpp", text: bcCi },
      },
    ],
  },
  cpp_tower: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the bar with the filter, sort order, search, notification check box and buttons, the frame for the rows, the status bar, the menu and the one-second timer; the code in Form1.cpp reads the Claude Code sessions on another thread, draws the rows with their robot, opens the agents server and puts the icon in the menu bar.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The control tower: reads the sessions, paints the rows, notifies and lives in the menu bar." },
        { name: "Menu1", kind: "Menu", text: "File (refresh, instructions for agents, menu bar, quit), View (which sessions, expand and collapse details) and Help." },
        { name: "Filter, Sort", kind: "Combobox", text: "Only open ones, the last 24 h or 7 days; and the order: activity, state or project." },
        { name: "Search", kind: "Entry", text: "Searches as you type in the project, title, branch, model and what it is doing now." },
        { name: "Notify", kind: "Checkbutton", text: "Notify when a session that was working finishes or asks something." },
        { name: "BtnAgents, BtnBar", kind: "Button", text: "The instructions for agents and minimize to the menu bar." },
        { name: "Board", kind: "Frame", text: "Where the code puts an Fl_Scroll with the drawn rows." },
        { name: "Tick", kind: "Timer", text: "Every second, the clocks of the rows." },
        { name: "Status", kind: "StatusBar", text: "The Claude Code folder, the time of the last read and the agents server address." },
      ],
      apis: [
        "Claude Code's files: ~/.claude/sessions/<pid>.json (the open ones, busy or idle) and the .jsonl of each conversation and its subagents",
        "A thread that reads only what is new in each file every two seconds and tells the window with Fl::awake",
        "A minimal HTTP server with sockets on 127.0.0.1 for the agents' reports (POST, GET and DELETE)",
        "NSStatusItem and NSMenu from C++ with the Objective-C runtime; osascript for macOS notifications",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top a dark Frame with the Filter and Sort combo boxes, the search (Entry), the Notify check box and two buttons; below, the Board Frame for the rows; the status bar, the Menu and a one-second Timer.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated C++” tab) has the widgets and the virtual methods Filter_select, Sort_select, Search_enter, Notify_click, BtnAgents_click, BtnBar_click, Tick_timer and Menu1_click; Form1 overrides them and puts the Fl_Scroll with the rows inside Board.",
        shot: "generated",
      },
      {
        title: "3. Which sessions are open",
        text: "Claude Code leaves one file per open session in ~/.claude/sessions with its process, its folder and whether it is busy or idle. If the process is still alive, its conversation is looked up in ~/.claude/projects (the folder is the path with “-” instead of “/” and “.”).",
        shot: "code",
        code: { file: "Form1.cpp", text: twScan },
      },
      {
        title: "4. Read only what is new",
        text: "Conversations weigh tens of megabytes. Each file is read once and the position reached is kept; every two seconds only the new lines are read. The first read of a whole day takes a few seconds; the next ones, milliseconds.",
        code: { file: "Form1.cpp", text: twRead },
      },
      {
        title: "5. Tokens, once per message",
        text: "Claude Code writes one record per block of the answer (the text and each tool), all with the same token usage. To avoid counting them twice, the id of each message is kept; the cost is estimated with each model's API price.",
        code: { file: "Form1.cpp", text: twTokens },
      },
      {
        title: "6. Working, waiting for you or asking you",
        text: "The state comes from the registry (busy or idle) and from the conversation: an unanswered question (AskUserQuestion or a plan to approve) is “Asks you”; a finished turn, “Waiting for you”; more than 30 minutes with nothing, “Idle”.",
        code: { file: "Form1.cpp", text: twSettle },
      },
      {
        title: "7. Reports from agents",
        text: "A server that only listens on 127.0.0.1 receives a POST with the same JSON as the web control tower (agente, rol, estado, tarea, url, hechas and pendientes, or the English keys). Each report replaces the previous one from the same agent and shows up as another row.",
        code: { file: "Form1.cpp", text: twPost },
      },
      {
        title: "8. The robot in each row",
        text: "The rows are drawn with fl_draw: the robot bobs up and down while working, closes its eyes when waiting, has a “?” speech bubble when it asks you and crossed eyes on an error. With tasks it heads for the finish line; without them, towards “now” in the last hour of work.",
        code: { file: "Form1.cpp", text: twRobot },
      },
    ],
  },
  cpp_capture: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the toolbar (capture, the ten tools, undo, the colours and the width), the canvas frame, the panel with the general prompt, the list of captures in the PDF, the comment and its buttons, the status bar and the menu; the code in Form1.cpp draws the markup canvas, captures the screen, writes the PDF by hand and puts the camera in the macOS menu bar and next to the Windows clock.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "Capture & Prompt: the canvas, the PDF panel and the camera in the bar." },
        { name: "Menu1", kind: "Menu", text: "File (capture, open, save, copy, export the PDF, copy the prompt, minimize to the bar), Edit (undo, redo, clear the marks) and Help." },
        { name: "BtnArea, BtnWindow, BtnScreen", kind: "Button", text: "Capture an area, a window or the whole screen." },
        { name: "ToolPen … ToolCrop", kind: "Button", text: "The ten tools: pen, highlighter, arrow, line, rectangle, oval, text, step numbers, pixelate and crop (also with P, H, A, L, R, O, T, N, B and C)." },
        { name: "BtnUndo, BtnRedo", kind: "Button", text: "Undo and redo the marks (⌘Z and ⇧⌘Z)." },
        { name: "Color1 … Color6, Size", kind: "Button, Combobox", text: "The six colours and the width of the stroke and the text (thin, medium, thick)." },
        { name: "Board", kind: "Frame", text: "Where the code puts the canvas that draws the capture and its marks." },
        { name: "Prompt, Comment", kind: "Text", text: "The general prompt (the PDF cover) and the comment of each capture." },
        { name: "Shots, BtnUp, BtnDown, BtnRemove", kind: "Listbox, Button", text: "The captures in the PDF with their comments: choosing one opens it to keep marking it; move up, move down and remove." },
        { name: "BtnAdd, BtnSave, BtnCopy, BtnPreview", kind: "Button", text: "Add to the PDF (or update), save the marked image, copy it and open it in Preview." },
        { name: "Editable, BtnPdf, BtnPrompt", kind: "Checkbutton, Button", text: "Editable comments in the PDF, export it and copy the prompt." },
        { name: "Status", kind: "StatusBar", text: "Where each thing was saved and how many captures the PDF has." },
      ],
      apis: [
        "macOS screencapture (the system capture, with area and window) launched with posix_spawn; on Windows, GDI BitBlt and EnumWindows for the windows",
        "NSStatusItem and NSMenu from C++ with the Objective-C runtime; global shortcuts with RegisterEventHotKey (Carbon, via dlsym); on Windows, Shell_NotifyIconW and RegisterHotKey",
        "Fl_Image_Surface for the final image, Fl_Copy_Surface for the clipboard and fl_write_png to save it",
        "A hand-written PDF: Helvetica with WinAnsi, the images as PNG as they are (FlateDecode with /Predictor 15) and an AcroForm with multi-line text fields",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top a Frame with the capture buttons, the ten tools, undo and redo, six colour buttons and the width Combobox; on the left, the Board Frame for the canvas; on the right, another Frame with the general prompt (Text), the list of captures (Listbox), the comment (Text) and its buttons; the status bar and the Menu.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (the “Generated C++” tab) brings the widgets and the virtual methods BtnArea_click, ToolArrow_click, Color1_click, Size_select, Shots_select, BtnAdd_click, BtnPdf_click, Menu1_click…; Form1 overrides them and puts the markup canvas inside Board.",
        shot: "generated",
      },
      {
        title: "3. Capturing with the system tool",
        text: "On macOS it runs screencapture, the same capture as ⇧⌘4: -i to choose an area (the space bar switches to window) and -W to start with the window. The window hides so it is not in the shot and the app waits without blocking, with Fl::wait, for the process to finish; if there is no file, it was cancelled with Esc.",
        shot: "code",
        code: { file: "Form1.cpp", text: cpCapture },
      },
      {
        title: "4. The camera in the bar and the shortcuts",
        text: "The icon is an NSStatusItem with the camera.fill symbol, made from C++ with objc_msgSend. The ⌃⌥⌘4, 5 and 3 shortcuts work from any app with RegisterEventHotKey: Carbon is already loaded in every Cocoa app, so it is looked up with dlsym and does not need to be linked.",
        code: { file: "Form1.cpp", text: cpHotkeys },
      },
      {
        title: "5. A transparent highlighter",
        text: "FLTK does not draw semi-transparent lines: the highlighter stroke is rasterized into an RGBA image (capsules with a smoothed edge) and drawn on top with its transparency. The same functions draw the scaled canvas and the full-size final image with Fl_Image_Surface.",
        code: { file: "Form1.cpp", text: cpMark },
      },
      {
        title: "6. The PDF, by hand",
        text: "No libraries: PNGs are already compressed with zlib and PDF understands that data with the PNG predictor, so the IDAT chunks are copied as they are. Each page carries the fitted image and the comment as a form field (/FT /Tx) with its appearance, which can be rewritten in Preview or Acrobat.",
        code: { file: "Form1.cpp", text: cpPng },
      },
      {
        title: "7. Choosing the area on Windows",
        text: "Windows has no command-line screencapture: the screen is taken with BitBlt and a borderless window opens on top with that image darkened, where you drag the area or click a window (those from EnumWindows, front to back). Esc cancels.",
        code: { file: "Form1.cpp", text: cpOverlay },
      },
    ],
  },
  cpp_docsync: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the top bar (servers, add folder, how often, sync, open at login and minimize to the bar), the list frame, the status bar, the menu and the one-second timer; the code in Form1.cpp compares each folder of the computer with its folder in Documents, uploads and downloads with curl on another thread, draws the list and puts the green box in the macOS menu bar and the Windows notification area.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The synced folders: compares them, uploads and downloads, and lives in the bar." },
        { name: "Menu1", kind: "Menu", text: "File (sync now, add folder, Odoo servers, see the history, minimize to the bar, quit) and Help." },
        { name: "BtnServers, BtnAdd", kind: "Button", text: "The Odoo servers (address, database and API key, kept in the Keychain) and a new folder, also with the link of a folder." },
        { name: "Every", kind: "Combobox", text: "How often: every 1, 5, 15, 30 or 60 minutes, or only by hand." },
        { name: "BtnSync, BtnBar", kind: "Button", text: "Sync everything now and minimize to the bar." },
        { name: "Login", kind: "Checkbutton", text: "Open at login, already in the bar." },
        { name: "Board", kind: "Frame", text: "Where the code draws a card per folder: the one on the computer, the one in Odoo, the direction, the state and its buttons." },
        { name: "Tick", kind: "Timer", text: "Every second: the progress and, when it is time, the sync." },
        { name: "Status", kind: "StatusBar", text: "How many folders, the next sync and the last one." },
      ],
      apis: [
        "Odoo 19 and 20's JSON-2 API with an API key: POST /json/2/falcon.document/search_read, read, create, write and action_trash, with Authorization: Bearer and X-Odoo-Database",
        "The link of a folder (falcon_document 20.0.1.1.9, “Sync with a Computer”): the same calls on /falcon_document/sync/1/, only in that folder and revocable",
        "curl (the one in macOS and in Windows 10 and later) with a config file only the user can read and the body in another file (--data-binary @); a thread that tells the window with Fl::awake",
        "NSStatusItem, NSMenu and an NSImage drawn pixel by pixel from C++ with the Objective-C runtime; on Windows, Shell_NotifyIconW with an HICON from CreateIconIndirect, TrackPopupMenu and its balloons",
        "The macOS Keychain (security) for the keys; open at login with a LaunchAgent on macOS and the registry Run key on Windows",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top a Frame with the Servers and Add folder buttons, the how-often combo, Sync, the open-at-login checkbox and Minimize to the bar; below, the Board Frame for the list; the status bar, the Menu and a one-second Timer.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated C++” tab) brings the widgets and the virtual methods BtnServers_click, BtnAdd_click, Every_select, BtnSync_click, Login_click, BtnBar_click, Tick_timer and Menu1_click; Form1 overrides them and puts the drawn list inside Board.",
        shot: "generated",
      },
      {
        title: "3. What to do with each file",
        text: "Each time three lists are joined by path (lowercase): what is on the computer (date and size), what is in Odoo (write_date and size) and what there was the last time they were the same. With them it knows what changed and where: upload, download, delete on the other side (to its trash) or, if it changed on both, keep both. Upload only and download only use the same table.",
        shot: "code",
        code: { file: "Form1.cpp", text: dsPlan },
      },
      {
        title: "4. Odoo's API with curl",
        text: "C++ has no HTTP client: each call is curl with a config file (the address, the Authorization: Bearer header, the database and the body in another file), written with 0600 permissions and deleted at the end, so the key does not show in the process list. A downloaded file first goes to a .dspart and is only renamed when it has arrived whole.",
        code: { file: "Form1.cpp", text: dsRpc },
      },
      {
        title: "5. The link of a folder",
        text: "No API key: in Odoo, a folder with “Sync with a Computer” gives a link shown once. The app reads it (the address, the database and, after the #, the key, which a browser never sends to the server) and makes the same calls on another route, which only reaches that folder and its subfolders, as whoever made the link. If it is revoked, it stops working at once.",
        code: { file: "Form1.cpp", text: dsLink },
      },
      {
        title: "6. The green box",
        text: "The icon is drawn in code: three faces of a box (the light lid, the darker sides) and a tape, with 16 samples per pixel for smooth edges; a blue dot while syncing and a red one if something failed. The same drawing goes to the macOS menu bar (an NSImage for Retina), to the Windows tray (an HICON) and to the window.",
        code: { file: "Form1.cpp", text: dsBox },
      },
    ],
  },
  cpp_budget: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the window, the menu, the search box in the top bar, the open and save dialogs, the place for the ribbon and the work area, and the status bar; the code in Form1.cpp creates the ribbon, the tree, the tables, the BIM viewer, the Gantt chart and the charts, reads and writes BC3, Excel and XML, and saves the project in SQLite.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "Construction Budgets: the ribbon, the panels and the open budgets in tabs." },
        { name: "Menu1", kind: "Menu", text: "File (new, open, save, import and export BC3, Excel, Template 2000 and XML), Edit (undo, copy, paste, duplicate, delete, find), View (also the AI assistant and its key), Reports (APU calculation and the PDF and Excel reports) and Help." },
        { name: "DlgOpen, DlgSave", kind: "OpenDialog, SaveDialog", text: "Open a project (SQLite, BC3 or Excel) and save it in SQLite." },
        { name: "TopBar, Search", kind: "Frame, Entry", text: "The dark top bar with the search box for the whole project (Enter: next result)." },
        { name: "RibbonHost", kind: "Frame", text: "Where the code puts the ribbon with its drawn tabs and buttons." },
        { name: "WorkHost", kind: "Frame", text: "Where the tree, the table or the Gantt chart, the BIM viewer and the bottom panel go." },
        { name: "Status", kind: "StatusBar", text: "Cost, sale and margin of the project and the last message." },
      ],
      apis: [
        "FIEBDC-3 (BC3) read and written by hand: ~V, ~K, ~C, ~D, ~M, ~T, ~X and ~L, in the 850, 437, ANSI and UTF-8 character sets",
        "Excel (.xlsx) written and read by hand: a ZIP with its own deflate and the SpreadsheetML XML, with tables and formulas (BIM30 Excel and Template 2000)",
        "SQLite loaded at run time (dlopen on macOS and Linux, LoadLibrary with winsqlite3.dll on Windows), without linking it",
        "Scheduling with the critical path method (forward and backward pass) with FS, SS, FF and SF links, a working calendar and earned value",
        "The system clipboard (Fl::copy and Fl::paste) to copy between budgets, windows and web price databases",
        "PDF 1.4 written by hand (Helvetica in WinAnsi, several pages) for the APU and budget reports in standard format",
        "Anthropic's Messages API (Claude Opus 5.5) streamed with curl on another thread, the key in the macOS Keychain and Fl::awake to pass the text to the window",
        "Fl_Table_Row, Fl_Tree and custom drawing with fl_* for the ribbon, the icons, the Gantt chart, the histogram and the S-curve, in light and dark mode",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: the Menu, the open and save dialogs, the dark top bar (Frame) with the search box (Entry), a Frame for the ribbon, another for the work area and the status bar. The rest is created by the code, because a ribbon and a Gantt chart are not Designer components.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated C++” tab) brings the widgets and the virtual methods form_create, form_close, Search_enter and Menu1_click; Form1 overrides them, builds the ribbon inside RibbonHost and the panels inside WorkHost.",
        shot: "generated",
      },
      {
        title: "3. The ribbon, as data",
        text: "Each ribbon tab is a list of groups and each button is its icon, action, text and color. The icons are drawn with fl_* (there are no images), so they look right at any scale and in dark mode; a button greys out on its own when its action cannot be done.",
        shot: "code",
        code: { file: "Form1.cpp", text: pbRibbon },
      },
      {
        title: "4. The tree icons",
        text: "The tree is an Fl_Tree with its own items: each one draws the icon of its nature (four green squares for a chapter, a yellow list for an item, an “m” for a material, a person for labor…), the code, the name and the amount.",
        code: { file: "Form1.cpp", text: pbGlyph },
      },
      {
        title: "5. Prices and rounding",
        text: "Each line is rounded as in the source program, and percentages (auxiliary means, indirect costs) apply to the previous lines that start with their mask. A % with yield 0 in the BC3 carries the percentage in its price: with that rule, real projects match.",
        code: { file: "Form1.cpp", text: pbPct },
      },
      {
        title: "6. SQLite without linking it",
        text: "The project is saved in SQLite, but the app does not link it: it looks for the system library at startup (the macOS one, or Windows' winsqlite3.dll) and takes its functions with dlsym or GetProcAddress. So the executable depends on nothing but FLTK.",
        code: { file: "Form1.cpp", text: pbSqlite },
      },
      {
        title: "7. Construction scheduling",
        text: "The duration of each item comes from the hours in its breakdown. Then a topological order of the links (breaking loops) and the forward pass, with the four link types and lags in working days, calendar days or percent; the backward pass gives the float and the critical path.",
        code: { file: "Form1.cpp", text: pbYield + "\n\n" + pbForward },
      },
      {
        title: "8. APU and the PDF reports",
        text: "In the APU calculation, each item keeps its yield and each line its crew; the quantity is crew × working day ÷ yield, and minor tools are a % that only counts labor. The closing adds AIU (administration, contingencies and profit) and VAT on the profit. The «APU standard format» and «Budget standard format» reports are built once as rows and written to Excel (SpreadsheetML) or to PDF, written by hand with no libraries: A4 pages, the table with its header on every page and the footer with the page number.",
        code: { file: "Form1.cpp", text: pbApu },
      },
      {
        title: "9. Work certification",
        text: "Each certification only stores the quantity of its period per item, keyed «chapter\\item» (the same item can sit in two chapters). The previous amount is the sum of the earlier certifications, the current one is what you type and the amount to date is both added; everything is valued at the budget price and closed like the budget, with the retention and the net amount payable. From progress takes the physical % of the schedule tracking; the report uses the same rows as the APU one, as PDF or Excel.",
        code: { file: "Form1.cpp", text: pbCert },
      },
      {
        title: "10. The AI assistant",
        text: "The AI tab talks to Anthropic's Messages API with curl, which macOS and Windows already ship: the key goes in a config file only the user can read (and is saved in the Keychain), never on the command line. The answer is streamed (SSE) on another thread and each part reaches the window through Fl::awake. The instructions never change during the conversation and the project data goes in the user's message only when it changes, so the prompt cache is reused. The chat is drawn by hand: bubbles, bullets and a box where Enter sends.",
        code: { file: "Form1.cpp", text: pbAi },
      },
      {
        title: "11. The license",
        text: "The code is public under the PolyForm Noncommercial license: free for learning and non-commercial purposes. Professional use is activated with a key that carries the licensee's details signed with Ed25519; the app only ships the public key and checks the signature on the computer, offline, with SHA-512 and Ed25519 written in C++ with no libraries and tested against the RFC 8032 vectors. Keys are signed with a Node script (one by one or every one in a JSON file) and the private key never leaves the seller's computer. Without a professional license, PDFs carry «Educational license · non-commercial use» in the footer.",
        code: { file: "Form1.cpp", text: pbLic },
      },
      {
        title: "12. The Excel workbooks",
        text: "The Documents tab opens Excel workbooks in tabs next to the projects, with a sheet drawn by hand in FLTK (formula bar, selection, copy and paste with Excel, sheets). The xlsx is read and written with the same zip code as the BIM30 Excel; the Excel 97-2003 .xls is read from its OLE container and BIFF8 records. The most used formulas, in Spanish too, are computed by its own interpreter, which honours Excel tables and precision as displayed: with the Excel files of real projects, their thousands of formulas give the same results as in Excel. Selected cells go to an item's measurement as a linked line that updates when the workbook changes.",
        code: { file: "Form1.cpp", text: pbBook },
      },
      {
        title: "13. The images",
        text: "Open document also opens photos and drawings in their tab, with a viewer of its own (zoom towards the pointer, scrolling and selecting a rectangle) and the Documents ribbon showing the image buttons. They are read with FLTK's image classes, with photos turned upright from their EXIF; rotating, flipping, cropping and resizing are a few lines over the pixels, and JPEG is written by a baseline encoder of its own (DCT, the standard tables and Huffman). Each item keeps its pictures, in SQLite and in the BC3 ~G record, and shows them as thumbnails on the Pictures tab.",
        code: { file: "Form1.cpp", text: pbImage },
      },
      {
        title: "14. PDFs",
        text: "Open document also opens PDFs in their tab, with the pages one below the other. The file is read without libraries: its objects (also those inside object streams), the Flate, LZW and ASCII85 filters with their predictors, the page tree and the fonts with their ToUnicode. On macOS the pages are drawn by the system's PDF engine (CoreGraphics); on Windows, by our own content interpreter, which paints paths, text and images with FLTK. The same interpreter extracts the text with its position, to search ignoring accents and box the matches, and to copy the page. A PDF goes to the item like its photos, in the ~F record of the BC3.",
        code: { file: "Form1.cpp", text: pbPdf },
      },
      {
        title: "15. Word documents",
        text: "Open document also opens Word files in their tab, with the pages as they print. A .docx is a zip of XML: it is read with a small XML tree of our own, and the body becomes paragraphs, text runs with their formatting, tables and images, with the styles, the list numbering and the page size. Saving only rebuilds what can be changed; the rest (headers, fields, charts…) goes back as it was, so the file still opens the same in Word. The tab's widget breaks the text into lines and pages, draws the cursor and the selection, and types, deletes and formats on that model, with undo. A Word 97-2003 .doc is read from its compound file (the piece table) and saved as .docx. «Budget in Word» makes the document with the project's chapters and closing.",
        code: { file: "Form1.cpp", text: pbWord },
      },
      {
        title: "16. PowerPoint presentations",
        text: "Open document also opens PowerPoint files in their tab, with the thumbnails on the left. A .pptx is another zip of XML: each shape on the slide looks up its placeholder in the layout and the master, and its text inherits the formatting through that chain (the box's, the layout's, the master's and the presentation's), with the theme colours. The widget draws with FLTK the fills, the lines, some thirty geometries, tables with their bands, cropped images and text with bullets, numbering and rotation, and presents full screen. Changing a text rewrites only its paragraphs and, when saving, only the slides that changed. A 97-2003 .ppt is read from its compound file: the chain of edits, the object directory and each slide's Office drawing, with its groups, text styles and background. «Budget in PowerPoint» makes the project's presentation with its theme and master.",
        code: { file: "Form1.cpp", text: pbSlides },
      },
      {
        title: "17. MCP servers for the AI",
        text: "The AI assistant can use tools from MCP servers. Internet ones are connected by the Anthropic API (the MCP connector): naming them in the request is enough. Local ones are programs, as in Claude Desktop: the app starts them with the terminal's PATH, talks JSON-RPC over their input and output (one thread reads the lines and another waits for the answer), and offers their tools to Claude. The streaming reader rebuilds each block of the answer (text, reasoning and calls, with their input arriving in pieces); if the answer asks for tools, the app asks the user, calls them on another thread and sends the results in another round. The tests start the app itself as a test MCP server.",
        code: { file: "Form1.cpp", text: pbMcp },
      },
      {
        title: "18. Folders linked to the items",
        text: "An item keeps the path of a folder or a file like its photos (in the .sqlite file and in the BC3 ~F record), without copying it. The folder opens in its tab: first its files are listed, including those in subfolders, with their type, size and date; then another thread reads them inside with the same readers as the tabs (PDF, Word, PowerPoint, Excel and images, which share nothing between threads) and the window keeps putting what was read into the list without stopping. From a workbook it takes the value Excel saved instead of recalculating, and from a photo, the camera date in the EXIF. What was read stays in a cache keyed by size and date, to search everything ignoring accents at once and to give it to the AI with the question.",
        code: { file: "Form1.cpp", text: pbFolder },
      },
      {
        title: "19. Annotating a PDF",
        text: "Highlights, notes and boxes are standard PDF annotations (/Highlight, /Text and /Square), with their appearance (/AP) so that any reader draws them the same way. Saving does not rewrite the file: an incremental update is added at the end with the new notes, the changed pages and an object table that points to the previous one (also when the PDF keeps it in a stream), so the content, signatures and forms stay as they were. When dragging, letters are picked in reading order and one piece per line is stored; on screen the highlight is multiplied with the page. It was tested by saving and reading back more than 300 real PDFs and checking them with another reader.",
        code: { file: "Form1.cpp", text: pbPdfNote },
      },
      {
        title: "20. Editing a cell and the item quantity",
        text: "Fl_Table draws the widgets it holds first and then every cell, so the edit box ended up under the cell being changed: you saw a blank white box. Now the table draws it again at the end and, in that cell, only draws the border. Keystrokes jumped to the search box because laying out the panels hid the one with the focus, and FLTK gave it to the first field in the window; now it remembers who had it and gives it back. The quantity of the line shown in the bottom panel (the selected one or, inside an item, the item itself) sits in that panel's header: it is changed there with undo, and when it comes from the measurements it is read-only. The top table always keeps the same columns and titles as in a chapter: the item margin gives the sale price and sale amount of each resource.",
        code: { file: "Form1.cpp", text: pbGridEdit },
      },
      {
        title: "21. No budget: the start screen",
        text: "The app no longer creates a project on startup or when the last one is closed: the list of budgets can be empty. Everything that reads the budget first asks whether there is one (has_doc), the tree and the tables are emptied and the panel layout shows instead a start screen drawn in code, with four cards that call the same actions as the ribbon. The ribbon and the menus go through can(): with no budget, only create and open, plus workbooks and documents, which open as usual but are not linked to any item.",
        code: { file: "Form1.cpp", text: pbStart },
      },
      {
        title: "22. The tree menu on right-click",
        text: "The tree (an Fl_Tree) reports the right-click with the node under the mouse. The menu is built according to what it is: the root, a chapter, an item or a resource, with what does not apply turned off (the first line cannot move up). Each command first makes the node the selected line of its chapter and calls the same action as the ribbon, so copying, pasting, moving or deleting behave the same and are undone the same way. In the tests the menu is not shown: the chosen command is passed in and the resulting budget is checked.",
        code: { file: "Form1.cpp", text: pbTreeMenu },
      },
      {
        title: "23. New: choose what to create",
        text: "Every way into New (the ribbon, File, ⌘N and the tabs' +) reaches the same action, which now asks what to create in a dialog that reuses the start screen's cards. Each kind has its own creator: the empty budget, the docx, the workbook with one sheet, a one-page PDF written by hand with a classic object table (so notes can be saved on it), a white 1280 × 720 canvas and a presentation with the same theme and master as the one made from the project, with just the title slide. In the tests there is no window: the kind is picked and each new tab is checked, along with reading the PDF and the presentation back.",
        code: { file: "Form1.cpp", text: pbNewAsk },
      },
      {
        title: "24. The .b30 file",
        text: "The project has its own extension, .b30, which is still a SQLite database inside: saving suggests it and adds it when missing, and opening recognizes the project by its header, not its name, so older .sqlite files still open. Testing it turned up a bug in DMarlon Studio's C++ target: with several patterns in the macOS dialog filter, FLTK got them separated by spaces and no file matched; now they go as *.{b30,sqlite,…}, for every C++ app. On macOS, packaging declares the .b30 type in the .app's Info.plist, and a double-click in the Finder reaches fl_open_callback.",
        code: { file: "Form1.cpp", text: pbB30 },
      },
      {
        title: "25. About",
        text: "Help → About used to be an fl_message with all the text on one line that did not fit on the screen. Now it is a sheet over the window, like the license one: on the left the brand with the icon, the version and the current license; on the right, what the app is and eight cards with what it does, each with its icon drawn in code. Its buttons go to the license, to bim30.com and to the manual. It is one more widget, so it looks the same in the manual screenshots, and the tests check that it opens, leads to the license and closes.",
        code: { file: "Form1.cpp", text: pbAbout },
      },
      {
        title: "26. The plan (CAD)",
        text: "The BIM viewer became a CAD: the model (layers, objects with their height, measuring, reading and writing DXF) and the editor (commands on a command line, object snap, ortho, selection windows) are ported from the ERPSqlite CAD module to C++ and FLTK. Plans live inside the Budget, so undo and saving in the .b30 work with no extra code. Link to the item adds a measurement line that remembers the plan, what it measures (by the unit) and the objects; after every change to the plan they are measured again. JSON drawings use the same operations as the ERPSqlite CAD, so an AI can draw. The tests draw by typing commands, undo, link a line, scale it with JSON and check that the measurement follows, export and read back DXF and JSON and save the project.",
        code: { file: "Form1.cpp", text: pbCad },
      },
      {
        title: "27. Walls, doors and windows",
        text: "The Architecture tab adds the walls of the ERPSqlite architecture module to the CAD: a new object type with its axis, thickness, height and openings. The faces are computed with mitred corners and cut at each door or window; the outline is used to pick it, to snap to its corners and for window selection, so move, rotate, mirror and undo work with no extra code (mirror just flips the side the openings swing to). When measuring, the wall subtracts its openings and door or window items count them. The JSON uses the same \"xd\" as ERPSqlite. The tests type a wall with its thickness and height, place a door and a window with clicks, check that an opening overlapping another is refused, measure the face without openings, flip and remove the door, draw a room and read the wall back from JSON and from the saved project.",
        code: { file: "Form1.cpp", text: pbArch },
      },
      {
        title: "28. The 3D view",
        text: "The scene comes from the plan, as in ERPSqlite's 3D view: each wall gives its faces cut into strips by the openings (also stacked ones), with reveals, lintel, sill and the leaf or the glass; everything else with a height is extruded at its elevation. Painting the faces from the farthest to the nearest failed on a building (the reveals showed through the facade), so it is painted with a z-buffer at double size and scaled down; the same buffer tells which object is on each pixel to select with a click. The tests count the faces of a wall with its door, check that its face measures the same as the measurement without the opening, that nothing is left above the cut and that the buttons and the 3D, 2D and CUT commands switch views.",
        code: { file: "Form1.cpp", text: pb3d },
      },
      {
        title: "29. Materials and AI render",
        text: "The materials are those of ERPSqlite's CAD, with their colour and unit size: the joints are computed on each face aligned to the world (so they match at corners) and, from afar, courses are merged two by two so it does not blur. The render takes the 3D view at 1536 × 1024 with nothing highlighted and nothing underground, writes an English description naming each element's material and sends it with curl on another thread, like the AI chat; each service's key goes to the keychain. The tests use no network: they check the description, the body and the request for each service, base64, the image size, read made-up answers (with an image, an error, no image) and that the photo is saved, goes to the item's photos, opens and can be undone.",
        code: { file: "Form1.cpp", text: pbRender },
      },
      {
        title: "30. AI with any service",
        text: "The chat started with the Anthropic API; to use any AI a second path was added with the OpenAI format (chat/completions with streaming and functions), spoken by OpenAI, Gemini, OpenRouter, DeepSeek, Mistral, Groq, Ollama and LM Studio. The event reader joins the text and the function calls that arrive in pieces; MCP server tools are offered as functions and their result goes back as a «tool» message. With Claude, internet servers are connected by Anthropic; with the others, the app calls them over HTTP. Each service keeps its key in the keychain, its URL and its model, and the list of models is asked from the service itself. Import from Claude also reads Claude Code's servers. The tests, with no network, send made-up OpenAI and Gemini answers: text in pieces, a function in two rounds, a bad key, no quota and a cut answer.",
        code: { file: "Form1.cpp", text: pbAnyAi },
      },
      {
        title: "31. The price database",
        text: "The price database opens projects or BC3 files into a separate Budget, with no document tab, and keeps them in the settings to open them again. The tab works with or without a project: the layout follows the ribbon tab before the start screen. The card is its own widget that paints the price, the tag and the labor boxes (hours per unit and the output of an 8-hour day); the breakdown uses the same table as the budget, by group. Copying reuses copy and paste between budgets. The tests open the sample database, search, check the card and the breakdown, copy with no project open, a resource into an item and a whole chapter, undo and read the databases from the settings. The database alongside the budget is a second tree with the same selection; dragging does not use the system's drag and drop: the database tree follows the mouse and, on release, looks up which node of the budget tree is underneath (a chapter takes it at the end, an item puts the new one after it or takes the resource).",
        code: { file: "Form1.cpp", text: pbPriceDb },
      },
      {
        title: "32. The API for AI",
        text: "The API uses no libraries: a small HTTP/1.1 server with sockets (winsock on Windows) that listens only on 127.0.0.1, on its own thread. Since the project is only touched on the window's thread, each request is handed over with Fl::awake and the server thread waits for the answer; meanwhile alerts (fl_alert) stay quiet so an error never leaves the call hanging. The REST routes and the 31 MCP tools (JSON-RPC over HTTP) share the same code, with before() and after() so everything can be undone. Tokens carry 20 random bytes from the system and only their SHA-256 is kept. For Claude Desktop, the app itself acts as a stdio MCP bridge when started with BIM30_MCP_BRIDGE. Word documents are written from Markdown (headings, lists, bold and tables) with the same engine that opens and saves .docx files in the app. The tests call every route and every tool (they also schedule two items with a link, check that a looping link is undone and export to every format) with a good, bad, expired and read-only token, open a real free port for a 300 KB round trip, try the bridge with the app open and closed and check the guide given to the AI.",
        code: { file: "Form1.cpp", text: pbApi },
      },
      {
        title: "33. PDF sheets and a sample project built through the API",
        text: "The sheets use no libraries: each plan becomes a list of strokes, fills and texts in points (the wall filled in grey with its faces, the dimensions, the texts and the title block), and that list is written as a vector PDF with Helvetica or painted with Fl_Image_Surface for the PNG. The scale is the largest standard one at which the plan fits with room around it. The website's sample project is built entirely through the API: a Python script writes about 290 calls (draw the eleven plans, create chapters, items and resources, measure from the plans with their links, schedule with durations and curing waits, export) and the app makes them one after another with no window, through DMS_BUDGET_SCRIPT. A second pass reads the resulting schedule and budget and writes the project description in Word and the tables in Excel. The tests make the sample's sheets, a two-page PDF, a PNG in a new folder, the 3D view without calling any service, a measurement from a plan that is undone and a script that stops at the first error.",
        code: { file: "Form1.cpp", text: pbSheets },
      },
      {
        title: "34. Structural analysis",
        text: "The analysis is ERPSqlite's (lib/cad/frame2d.dart) ported to C++: a plane frame with three degrees of freedom per node, each bar's stiffness with its hinges condensed, line loads integrated with Gauss and a system solved with pivoting, which warns when the structure is a mechanism. The model comes from the plan: lines on EST layers are split where they meet or cross, and supports, hinges and loads are stored in the plan itself. What is drawn (symbols, diagrams, deflected shape, reactions) is a list of strokes that the view paints and the API writes as layers for the sheets. The tests compare against textbook results: qL²/8 for a simply supported beam, PL³/3EI for a cantilever and ±7.07 kN in a truss.",
        code: { file: "Form1.cpp", text: pbStruct },
      },
    ],
  },
  cpp_cshbackup: {
    intro:
      "It was made in DMarlon Studio with the C++ (FLTK) target: the Designer provides the panel, token and folder fields, the schedule and keep combos, the checkboxes, the buttons, the list frame, the status bar, the menu and the one-second timer; the code in Form1.cpp calls the panel's API with curl on another thread, draws the list and puts the icon in the macOS menu bar and the Windows notification area.",
    tech: {
      language: "C++17",
      target: "Desktop with FLTK 1.4: the studio's C++ target, a native app for macOS (Apple Silicon and Intel) and Windows",
      components: [
        { name: "Form1", kind: "Window", text: "The backups: connects to the panel, schedules, downloads and lives in the bar." },
        { name: "Menu1", kind: "Menu", text: "File (back up now, open the folder, minimize to the bar, quit) and Help." },
        { name: "PanelUrl, Token", kind: "Entry, Password", text: "The panel address and the personal token (csh_…), kept in the macOS Keychain." },
        { name: "Folder, BtnFolder, BtnOpen", kind: "Entry, Button", text: "The backups folder, chosen with the system folder dialog, and opening it." },
        { name: "Every, At, Day", kind: "Combobox", text: "The schedule: every hour, every 2, 3, 4, 6 or 12 hours, every day or every week; the time and, if weekly, the day." },
        { name: "Keep", kind: "Combobox", text: "Delete the downloaded ones after 1, 2, 3 (default), 7, 14 or 30 days, or never." },
        { name: "Fresh, Filestore, Login", kind: "Checkbutton", text: "Ask the panel for a new backup, with the attachments or not, and open at login." },
        { name: "BtnConnect, BtnRun, BtnBar", kind: "Button", text: "Connect, back up now and minimize to the bar." },
        { name: "Board", kind: "Frame", text: "Where the code draws the list of instances with their progress." },
        { name: "Tick", kind: "Timer", text: "Every second: the download progress and, when it is time, the backup." },
        { name: "Status", kind: "StatusBar", text: "How many instances, the next backup and the last one." },
      ],
      apis: [
        "The community.sh REST API with a personal token: GET /api/instances/, POST /api/instances/<id>/backup/, GET /api/tasks/<id>/, GET /api/backups/?instance=… and /api/backups/<id>/download/",
        "curl (the one in macOS and in Windows 10 and later) with a config file only the user can read; a thread that tells the window with Fl::awake",
        "NSStatusItem and NSMenu from C++ with the Objective-C runtime; on Windows, Shell_NotifyIconW, TrackPopupMenu and its balloons",
        "Open at login: a LaunchAgent on macOS and the registry Run key on Windows",
        "ssh (the macOS one and the Windows OpenSSH client) with pg_dump and psql on the server; SSH_ASKPASS for passwords",
      ],
    },
    steps: [
      {
        title: "1. The window in the Designer",
        text: "A project with the C++ (FLTK) target: at the top a Frame with the panel and token, the folder, the schedule (three Combobox), after how many days to delete them, three checkboxes and the buttons; below, the Board Frame for the list; the status bar, the Menu and a one-second Timer.",
        shot: "design",
      },
      {
        title: "2. The code the studio generates",
        text: "The FormDesign class (“Generated C++” tab) brings the widgets and the virtual methods BtnConnect_click, Every_select, At_select, Day_select, Keep_select, Fresh_click, Login_click, BtnRun_click, Tick_timer and Menu1_click; Form1 overrides them and puts the drawn list inside Board.",
        shot: "generated",
      },
      {
        title: "3. The schedule",
        text: "The next time is searched hour by hour from now: at the chosen hour sharp and every 1, 2, 3, 4, 6, 12 or 24 hours from it (they all divide the day, so the hours repeat every day) or, if weekly, on the chosen day. With mktime, daylight saving changes don't move it. If the computer was off at that time, it backs up a minute after opening.",
        shot: "code",
        code: { file: "Form1.cpp", text: cbSlot },
      },
      {
        title: "4. curl with the token",
        text: "C++ has no HTTP client: each request is curl with a config file (url, method, the Authorization: Bearer header and where to save), written with 0600 permissions and deleted when done, so the token never shows in the process list. The last line is the HTTP code.",
        code: { file: "Form1.cpp", text: cbCurl },
      },
      {
        title: "5. A new backup on the panel",
        text: "With the box ticked, a POST asks for the backup (with or without attachments) and the panel answers with a task; it is checked every 10 seconds until it finishes or fails. A read-only token can't: the panel answers 403 and the app explains it.",
        code: { file: "Form1.cpp", text: cbFresh },
      },
      {
        title: "6. Downloading without half files",
        text: "It downloads to a .part with its progress in the list (the timer checks how much is there) and only when the size matches the panel's does it get its name. If it was already downloaded with the same size, it is not downloaded again.",
        code: { file: "Form1.cpp", text: cbDownload },
      },
      {
        title: "7. Deleting the old ones",
        text: "The app records every file it downloads and when. When one arrives, when the days change and every hour, it deletes those older than the chosen days (3 by default), except the most recent of each instance: if the panel stops answering, it is never left without one. It never deletes a file it did not download.",
        code: { file: "Form1.cpp", text: cbKeep },
      },
      {
        title: "8. Next to the Windows clock",
        text: "On macOS it is an NSStatusItem, as in the website monitor. On Windows, a hidden window receives the clicks on the Shell_NotifyIcon icon and opens the same menu with TrackPopupMenu; if Explorer restarts (TaskbarCreated), the icon comes back.",
        code: { file: "Form1.cpp", text: cbTray },
      },
      {
        title: "9. Linux servers over SSH",
        text: "Each PostgreSQL database of a server is dumped with pg_dump over SSH straight into a file on the computer (custom format, compressed), as the postgres user: when logging in as root or another user, with sudo -n. With a password, ssh asks the SSH_ASKPASS program for it, which reads it from a file only the user can read and is deleted when done. The file is only kept if it starts with PGDMP.",
        code: { file: "Form1.cpp", text: cbSsh },
      },
    ],
  },
};

export const MADE: Record<Lang, Record<string, DemoMade>> = { es, en };
