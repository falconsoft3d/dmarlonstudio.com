// Presupuestos de obra en C++ (FLTK): el diseño, el código, el inglés y, si
// hay compilador, que compila y pasan sus pruebas internas sin ventana.
import 'dart:io';

import 'package:dmarlon_studio/code/tk_cpp.dart';
import 'package:dmarlon_studio/code/tk_cpp_run.dart';
import 'package:dmarlon_studio/code/tk_examples.dart';
import 'package:dmarlon_studio/code/tk_model.dart';
import 'package:dmarlon_studio/code/tk_unit.dart';
import 'package:dmarlon_studio/i18n/po.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String id(String s) => s;

/// Escribe el proyecto del ejemplo en [dir] y lo compila con FLTK.
Future<String> build(TkExample e, Directory dir) async {
  for (final f in TkCpp.files(e.design, e.code).entries) {
    File(p.join(dir.path, f.key)).writeAsStringSync(f.value);
  }
  final (cflags, ldflags) = await TkCppTools.flags();
  final exe = p.join(dir.path, Platform.isWindows ? 'app.exe' : 'app');
  final r = await Process.run(TkCppTools.compiler()!, [
    '-std=c++17',
    '-O2',
    '-Wall',
    ...cflags,
    'main.cpp',
    '-o',
    exe,
    ...ldflags,
  ], workingDirectory: dir.path);
  expect(r.exitCode, 0, reason: '${r.stderr}');
  // Sin avisos del compilador en el código (los del enlazador no cuentan).
  expect(
    '${r.stderr}',
    isNot(matches(RegExp(r'\.(cpp|h):\d+:\d+: warning'))),
    reason: '${r.stderr}',
  );
  return exe;
}

bool get _canBuild =>
    TkCppTools.compiler() != null && TkCppTools.fltkConfig() != null;

void main() {
  final e = tkCppExamples(id).firstWhere((e) => e.seed == 'cpp_budget');

  test(
    'diseño: C++, sin problemas, con la cinta, el área de trabajo y la barra',
    () {
      final d = e.design;
      expect(d.isCpp, isTrue);
      expect(d.problems(), isEmpty);
      for (final w in d.widgets) {
        expect(tkCppKinds, contains(w.kind), reason: w.name);
      }
      final names = {for (final w in d.widgets) w.name};
      expect(
        names,
        containsAll([
          'Menu1',
          'DlgOpen',
          'DlgSave',
          'TopBar',
          'Search',
          'RibbonHost',
          'WorkHost',
          'Status',
        ]),
      );
      const unit = CppUnit();
      for (final m in TkCpp.handlers(d).keys) {
        if (m == 'form_create' || m == 'form_close') continue;
        expect(e.code, contains('void $m('), reason: m);
        expect(unit.lineOf(e.code, m), isNotNull, reason: m);
      }
      expect(unit.hasClass(e.code, 'Form1'), isTrue);
    },
  );

  test('código: BC3, SQLite, márgenes, BIM y las pruebas internas', () {
    final code = TkCpp.files(e.design, e.code)['Form1.cpp']!;
    for (final s in [
      '~V|',
      '~X|',
      'NATURALEZA',
      'MARGEN',
      'sqlite3_open_v2',
      'CREATE TABLE',
      'decomposition',
      'measurement',
      'winsqlite3.dll',
      'dlopen',
      'Fl_Table_Row',
      'Fl_Image_Surface',
      'DMS_BUDGET_SELFTEST',
      'DMS_BUDGET_UITEST',
      'DMS_BUDGET_SHOT',
    ]) {
      expect(code, contains(s), reason: s);
    }
    final used = RegExp(r'tx::([A-Z_0-9]+)').allMatches(code).map((m) => m[1]);
    for (final k in used.toSet()) {
      expect(code, contains('const char* const $k ='), reason: k);
    }
  });

  test('en inglés: los textos se traducen y el código es el mismo', () {
    final catalog = catalogOf(File('assets/i18n/en.po').readAsStringSync());
    String en(String s) => catalog[s] ?? s;
    final x = tkCppExamples(en).firstWhere((e) => e.seed == 'cpp_budget');
    expect(x.name, 'Construction Budgets (C++)');
    expect(x.code, contains('const char* const APP = "Construction Budgets";'));
    expect(
      x.code.substring(x.code.indexOf('namespace pb')),
      e.code.substring(e.code.indexOf('namespace pb')),
    );
  });

  test(
    'de verdad: compila con FLTK y pasan sus pruebas internas',
    () async {
      if (!_canBuild) return markTestSkipped('Sin compilador de C++ o FLTK.');
      final keep = Platform.environment['DMS_BUDGET_DUMP'];
      final tmp = keep != null
          ? (Directory(keep)..createSync(recursive: true))
          : await Directory.systemTemp.createTemp('dms_budget_');
      if (keep == null) addTearDown(() => tmp.delete(recursive: true));
      final exe = await build(e, tmp);
      final env = {
        'DMS_BUDGET_TMP': tmp.path,
        'DMS_BUDGET_CONFIG': p.join(tmp.path, 'config'),
      };
      final r = await Process.run(
        exe,
        const [],
        environment: {...env, 'DMS_BUDGET_SELFTEST': '1'},
      ).timeout(const Duration(minutes: 2));
      expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
      expect('${r.stdout}', contains('selftest ok'));
      if (Platform.isMacOS) {
        final u = await Process.run(
          exe,
          const [],
          environment: {...env, 'DMS_BUDGET_UITEST': '1'},
        ).timeout(const Duration(minutes: 2));
        expect(u.exitCode, 0, reason: '${u.stdout}${u.stderr}');
        expect('${u.stdout}', contains('uitest ok'));
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  // Las obras de verdad de 00/por_implmentar (no van al repositorio): cada una
  // se abre y vuelve igual al céntimo por BC3, SQLite, Excel BIM30 y Plantilla
  // 2000; las que se conocen, con su total (el BC3 y el Excel de la misma obra).
  test(
    'obras de verdad (00/por_implmentar): totales al céntimo en todos los formatos',
    () async {
      final dir = Directory(p.join('..', '00', 'por_implmentar'));
      if (!dir.existsSync()) return markTestSkipped('Sin 00/por_implmentar.');
      if (!_canBuild) return markTestSkipped('Sin compilador de C++ o FLTK.');
      const known = {
        'G26-083.bc3': '124620.79',
        'G26-083.xlsx': '124620.79',
        'S26-080.bc3': '363396.14',
        'S26-080.xlsx': '362851.16',
        'PLANTILLA 2000.xlsx': '825.00',
        'PLANTILLA 2000_TEST.xlsx': '750.00',
        'PREOC 2026.bc3': '0.00',
      };
      final tmp = await Directory.systemTemp.createTemp('dms_budget_real_');
      addTearDown(() => tmp.delete(recursive: true));
      final exe = await build(e, tmp);
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => RegExp(r'\.(bc3|xlsx)$', caseSensitive: false).hasMatch(f.path))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      expect(files, isNotEmpty);
      for (final f in files) {
        final r = await Process.run(exe, const [], environment: {
          'DMS_BUDGET_PROBE': f.absolute.path,
          'DMS_BUDGET_TMP': tmp.path,
        }).timeout(const Duration(minutes: 3));
        final out = '${r.stdout}${r.stderr}';
        final name = p.basename(f.path);
        expect(r.exitCode, 0, reason: '$name\n$out');
        expect(out, contains('probe ok'), reason: name);
        final want = known[name];
        if (want != null) expect(out, contains('total $want '), reason: '$name\n$out');
        // El mismo Excel abierto como libro en su pestaña: cada fórmula calcula
        // lo mismo que guardó Excel, y guardarlo lo deja igual.
        if (name.toLowerCase().endsWith('.xlsx')) {
          final b = await Process.run(exe, const [], environment: {
            'DMS_BUDGET_BOOKPROBE': f.absolute.path,
            'DMS_BUDGET_TMP': tmp.path,
          }).timeout(const Duration(minutes: 3));
          final bout = '${b.stdout}${b.stderr}';
          expect(b.exitCode, 0, reason: 'libro $name\n$bout');
          expect(bout, contains('bookprobe ok'), reason: 'libro $name');
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  // DMS_BUDGET_SHOTS=carpeta: las capturas de la web, en español y en inglés
  // (window, decomposition, bank, summary, compare y dark en <carpeta>/<idioma>).
  test('capturas', () async {
    final out = Platform.environment['DMS_BUDGET_SHOTS'];
    if (out == null) return markTestSkipped('Sin DMS_BUDGET_SHOTS.');
    if (!_canBuild) return markTestSkipped('Sin compilador de C++ o FLTK.');
    final catalog = catalogOf(File('assets/i18n/en.po').readAsStringSync());
    for (final (lang, t) in [
      ('es', id),
      ('en', (String s) => catalog[s] ?? s),
    ]) {
      final x = tkCppExamples(t).firstWhere((e) => e.seed == 'cpp_budget');
      final tmp = await Directory.systemTemp.createTemp('dms_budget_shots_');
      addTearDown(() => tmp.delete(recursive: true));
      final exe = await build(x, tmp);
      final r = await Process.run(
        exe,
        const [],
        environment: {
          'DMS_BUDGET_SHOT': p.join(out, lang),
          'DMS_BUDGET_TMP': tmp.path,
          'DMS_BUDGET_CONFIG': p.join(tmp.path, 'config'),
        },
      ).timeout(const Duration(minutes: 2));
      expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  // La parte de Windows (winsqlite3.dll) no se compila en macOS: con MinGW
  // (brew install mingw-w64) se comprueba que compila.
  test(
    'Windows: compila con MinGW (sin avisos)',
    () async {
      const gxx = 'x86_64-w64-mingw32-g++';
      final which = await Process.run('which', [gxx]);
      final cfg = TkCppTools.fltkConfig();
      if (which.exitCode != 0 || cfg == null) {
        return markTestSkipped('Sin MinGW o sin FLTK.');
      }
      final inc = (await Process.run(cfg, [
        '--includedir',
      ])).stdout.toString().trim();
      final tmp = await Directory.systemTemp.createTemp('dms_budget_win_');
      addTearDown(() => tmp.delete(recursive: true));
      for (final f in TkCpp.files(e.design, e.code).entries) {
        File(p.join(tmp.path, f.key)).writeAsStringSync(f.value);
      }
      final r = await Process.run(gxx, [
        '-std=c++17',
        '-fsyntax-only',
        '-Wall',
        '-I$inc',
        'main.cpp',
      ], workingDirectory: tmp.path);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      expect(
        '${r.stderr}',
        isNot(matches(RegExp(r'Form1\.cpp:\d+:\d+: (warning|error)'))),
        reason: '${r.stderr}',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
