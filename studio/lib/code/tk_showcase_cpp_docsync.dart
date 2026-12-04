part of 'tk_examples.dart';

// ---------------------------------------- sincronizar documentos de Odoo (C++)
/// Sincroniza carpetas de este equipo con carpetas de Documentos
/// (falcon_document) de uno o más servidores de Odoo: lo que se pone en la
/// carpeta local se sube y lo que se sube en Odoo se baja. En los dos
/// sentidos, solo subir o solo bajar, cada pocos minutos o a mano. Vive en la
/// barra de menús de macOS y en el área de notificación de Windows. En C++17
/// con FLTK; las peticiones a la API JSON-2 de Odoo, con curl.
TkExample tkCppDocSync(String Function(String) t) {
  final app = t(markTr('Sincronizar Documentos'));
  final mFile = t(markTr('Archivo')), mHelp = t(markTr('Ayuda'));
  final lines = <String>[];
  final paths = <String, String>{};
  void item(String id, String label, String prefix) {
    lines.add('  $label');
    paths['MP_$id'] = '$prefix/$label';
  }

  lines.add(mFile);
  item('SYNC', t(markTr('Sincronizar ahora')), mFile);
  item('ADD', t(markTr('Añadir carpeta…')), mFile);
  item('SERVERS', t(markTr('Servidores de Odoo…')), mFile);
  item('LOG', t(markTr('Ver el historial')), mFile);
  lines.add('  -');
  item('BAR', t(markTr('Minimizar a la barra')), mFile);
  item('QUIT', t(markTr('Salir')), mFile);
  lines.add(mHelp);
  item('HOW', t(markTr('Cómo funciona')), mHelp);
  item('ABOUT', t(markTr('Acerca de Sincronizar Documentos')), mHelp);
  final modeBoth = t(markTr('En los dos sentidos'));
  final modeUp = t(markTr('Solo subir a Odoo'));
  final modeDown = t(markTr('Solo bajar de Odoo'));
  final texts = <String, String>{
    'APP': app,
    'DEC': t(markTr(',')),
    ...paths,
    'HOW_TEXT': t(
      markTr(
        'Lo más sencillo: en Odoo abra la carpeta, pulse «Sincronizar con un equipo» y cree el enlace; aquí, en «Añadir carpeta…», pulse «Pegar un enlace…» y péguelo. El enlace solo llega a esa carpeta y se puede revocar en Odoo.\n\nO con una clave API: en «Servidores de Odoo…» añada su Odoo (19 o posterior, con el módulo Documentos): la dirección y una clave API (en Odoo: su usuario › Preferencias › Seguridad de la cuenta › Nueva clave API). Si el servidor tiene varias bases de datos, escriba también la suya.\n\nEn «Añadir carpeta…» elija una carpeta de este equipo, el servidor y la carpeta de Documentos con la que se une (o una nueva con el mismo nombre), y el sentido: en los dos sentidos, solo subir o solo bajar.\n\nLo que pone en la carpeta local se sube y lo que se sube en Odoo se baja, con sus subcarpetas. Lo que se borra en un lado va a la papelera del otro (en Odoo, a la Papelera de Documentos; en el equipo, a la carpeta oculta .docsync-trash). Si un archivo cambia en los dos lados, se quedan los dos: el de este equipo como «… (copia local …)». Los archivos de más de 100 MB no se sincronizan.\n\nUna sincronización automática nunca borra más de la mitad de lo que había (un disco sin conectar, una carpeta vaciada por error): pulse «Sincronizar» en esa carpeta para hacerlo a propósito.\n\nCerrar la ventana la esconde: sigue en la barra de menús (en Windows, junto al reloj), con cada carpeta y «Sincronizar todo».',
      ),
    ),
    'ABOUT_TEXT': t(
      markTr(
        'Una demo de DMarlon Studio hecha en C++ con FLTK. La ventana, su menú, los botones y el reloj se diseñaron en el Diseñador del estudio; la lista se dibuja en código, Odoo se llama con curl por su API JSON-2 en otro hilo y el icono de la barra se hace con el runtime de Objective-C en macOS y con Shell_NotifyIcon en Windows.',
      ),
    ),
    'NEVER': t(markTr('nunca')),
    'JUST_NOW': t(markTr('hace un momento')),
    'MIN_AGO': t(markTr('hace {0} min')),
    'IN_MIN': t(markTr('dentro de {0} min')),
    'TODAY': t(markTr('hoy {0}')),
    'TOMORROW': t(markTr('mañana {0}')),
    'YESTERDAY': t(markTr('ayer {0}')),
    'MODE_BOTH': modeBoth,
    'MODE_UP': modeUp,
    'MODE_DOWN': modeDown,
    'CONFLICT_SUFFIX': t(markTr(' (copia local {0})')),
    'REMOTE_NEW': t(markTr('Una carpeta nueva con el nombre de la local')),
    'COL_LOCAL': t(markTr('EN ESTE EQUIPO')),
    'COL_ODOO': t(markTr('EN DOCUMENTOS DE ODOO')),
    'COL_STATE': t(markTr('ESTADO')),
    'BTN_SYNC': t(markTr('Sincronizar')),
    'BTN_FOLDER': t(markTr('Carpeta')),
    'BTN_EDIT': t(markTr('Editar')),
    'BTN_ADD_SERVER': t(markTr('Añadir un servidor…')),
    'BTN_ADD_FOLDER': t(markTr('Añadir una carpeta…')),
    'EMPTY_TITLE': t(markTr('Conecte su Odoo')),
    'EMPTY_HELP': t(
      markTr(
        'Añada un servidor de Odoo 19 o posterior con el módulo Documentos: su dirección y una clave API (en Odoo: su usuario › Preferencias › Seguridad de la cuenta › Nueva clave API).',
      ),
    ),
    'EMPTY_PAIRS_TITLE': t(markTr('Añada una carpeta')),
    'EMPTY_PAIRS': t(
      markTr(
        'Elija una carpeta de este equipo y la carpeta de Documentos con la que se sincroniza: lo que ponga en una aparece en la otra.',
      ),
    ),
    'ST_PAUSED': t(markTr('En pausa')),
    'ST_QUEUED': t(markTr('En cola')),
    'ST_LOOKING': t(markTr('Comparando los dos lados…')),
    'ST_PROGRESS': t(markTr('{0} de {1} · {2}')),
    'ST_PROGRESS_SHORT': t(markTr('{0} de {1}')),
    'ST_OK': t(markTr('Sincronizada {0}')),
    'ST_COUNTS': t(markTr('↑ {0} subidos · ↓ {1} bajados · {2} borrados')),
    'ST_CONFLICTS': t(markTr('{0} con cambios en los dos lados')),
    'ST_NEVER': t(markTr('Todavía no se ha sincronizado')),
    'ST_NEVER_SHORT': t(markTr('sin sincronizar')),
    'ST_ERROR_SHORT': t(markTr('No se pudo sincronizar')),
    'E_NO_CURL': t(markTr('No encuentro curl')),
    'E_CONNECT': t(markTr('No se puede conectar con Odoo: {0}')),
    'E_KEY': t(
      markTr(
        'Odoo no acepta la clave API: puede estar mal copiada, haber caducado o ser de otra base de datos',
      ),
    ),
    'E_FORBIDDEN': t(
      markTr('Su usuario de Odoo no tiene permiso para estos documentos'),
    ),
    'E_NO_MODULE': t(markTr('Ese Odoo no tiene el módulo Documentos')),
    'E_NO_API': t(
      markTr(
        'No encuentro la API de Odoo: hace falta Odoo 19 o posterior (¿es correcta la dirección o falta la base de datos?)',
      ),
    ),
    'E_LINK': t(
      markTr(
        'El enlace ya no vale: se revocó o la carpeta está en la papelera. Cree otro en Odoo con «Sincronizar con un equipo».',
      ),
    ),
    'E_NO_LINKS': t(
      markTr(
        'Ese Odoo no tiene los enlaces de sincronización: actualice el módulo Documentos.',
      ),
    ),
    'E_RATE': t(markTr('Odoo pide esperar un poco: demasiadas peticiones')),
    'E_HTTP': t(markTr('Odoo contestó {0}')),
    'E_BAD_ANSWER': t(markTr('Odoo contestó algo que no entiendo')),
    'E_FOLDER': t(markTr('No puedo escribir en la carpeta {0}')),
    'E_WRITE': t(markTr('No puedo escribir {0}')),
    'E_READ': t(markTr('No puedo leer {0}')),
    'E_GONE': t(markTr('{0} ya no está en Odoo')),
    'E_NO_PARENT': t(markTr('No encuentro en Odoo la carpeta de {0}')),
    'E_LOCAL_MISSING': t(
      markTr('La carpeta {0} no está (¿un disco sin conectar?)'),
    ),
    'E_REMOTE_GONE': t(
      markTr(
        'La carpeta de Documentos ya no está (¿se envió a la papelera?): elija otra en Editar',
      ),
    ),
    'E_MASS': t(
      markTr(
        'Se borrarían {0} documentos de golpe: si es a propósito, pulse Sincronizar en esta carpeta',
      ),
    ),
    'E_NO_SERVER': t(markTr('El servidor de esta carpeta ya no está')),
    'E_NO_KEY': t(
      markTr(
        'Falta la clave API del servidor: escríbala en Servidores de Odoo',
      ),
    ),
    'NO_SERVERS': t(markTr('Sin servidores: añada su Odoo para empezar')),
    'NEED_PAIR': t(markTr('Añada una carpeta para sincronizar')),
    'NONE_ACTIVE': t(markTr('Todas las carpetas están en pausa')),
    'NEED_SERVER_FIRST': t(markTr('Primero añada un servidor de Odoo')),
    'ALREADY_RUNNING': t(markTr('Ya se está sincronizando')),
    'RUNNING': t(markTr('Sincronizando {0} de {1}…')),
    'HEAD': t(markTr('{0} carpetas · {1} activas')),
    'NEXT': t(markTr('Próxima: {0}')),
    'LAST': t(markTr('Última: {0}')),
    'EVERY_SET': t(markTr('Próxima sincronización: {0}')),
    'EVERY_MANUAL': t(
      markTr('Solo a mano: pulse Sincronizar ahora cuando quiera'),
    ),
    'LOGIN_ON': t(markTr('Se abrirá al iniciar sesión, ya en la barra')),
    'LOGIN_OFF': t(markTr('Ya no se abrirá al iniciar sesión')),
    'LOGIN_FAIL': t(markTr('No he podido cambiar el inicio de sesión')),
    'ALREADY_OPEN': t(
      markTr(
        'Sincronizar Documentos ya está abierta: búsquela en la barra de menús (en Windows, junto al reloj).',
      ),
    ),
    'NOTIFY_DONE': t(markTr('↑ {0} subidos · ↓ {1} bajados · {2} borrados')),
    'NOTIFY_ERROR': t(markTr('No se pudo sincronizar {0}')),
    'BAR_NEXT': t(markTr('Próxima: {0}')),
    'BAR_LAST': t(markTr('Última: {0}')),
    'BAR_MANUAL': t(markTr('a mano')),
    'BAR_SYNC': t(markTr('Sincronizar todo')),
    'BAR_RUNNING': t(markTr('Sincronizando… {0} de {1}')),
    'BAR_SYNC_ONE': t(markTr('Sincronizar ahora')),
    'BAR_OPEN_FOLDER': t(markTr('Abrir la carpeta')),
    'BAR_OPEN_ODOO': t(markTr('Abrir Documentos en Odoo')),
    'BAR_WINDOW': t(markTr('Abrir la ventana…')),
    'BAR_QUIT': t(markTr('Salir')),
    'MINIMIZE': t(markTr('Minimizar')),
    'BTN_NO': t(markTr('No')),
    'BTN_YES': t(markTr('Sí')),
    'LOG_OK': t(
      markTr('✓ {0}: {1} subidos, {2} bajados, {3} borrados, {4} conflictos'),
    ),
    'LOG_ERR': t(markTr('✗ {0}: {1}')),
    'LOG_EMPTY': t(markTr('Historial de la sincronización')),
    'SV_TITLE': t(markTr('Servidores de Odoo')),
    'SV_HELP': t(
      markTr(
        'Odoo 19 o posterior con el módulo Documentos. La clave API se crea en Odoo: su usuario › Preferencias › Seguridad de la cuenta › Nueva clave API; se guarda en el Llavero de este equipo. Con la clave, la app ve lo mismo que usted en Documentos.',
      ),
    ),
    'SV_NAME': t(markTr('Nombre')),
    'SV_URL': t(markTr('Dirección')),
    'SV_URL_HINT': t(
      markTr(
        'Como https://mi-empresa.odoo.com, o pegue aquí el enlace de una carpeta',
      ),
    ),
    'SV_DB': t(markTr('Base de datos')),
    'SV_DB_HINT': t(markTr('Vacío si el servidor tiene una sola')),
    'SV_KEY': t(markTr('Clave API')),
    'SV_KEY_HINT': t(
      markTr('Preferencias › Seguridad de la cuenta › Nueva clave API'),
    ),
    'SV_KEY_KEEP': t(
      markTr('Deje la clave en blanco para mantener la guardada.'),
    ),
    'SV_NEW': t(markTr('Nuevo')),
    'SV_SAVE': t(markTr('Guardar')),
    'SV_DEL': t(markTr('Quitar')),
    'SV_TEST': t(markTr('Probar la conexión')),
    'SV_CLOSE': t(markTr('Cerrar')),
    'SV_SAVED': t(markTr('Guardado: {0}. Ya puede añadir sus carpetas.')),
    'SV_TESTING': t(markTr('Probando {0}…')),
    'SV_TEST_OK': t(markTr('Conectado: {0} carpetas en Documentos')),
    'SV_ASK_DEL': t(
      markTr(
        '¿Quitar el servidor «{0}» y sus {1} carpetas sincronizadas? Los archivos se quedan en los dos lados.',
      ),
    ),
    'SV_ERR_URL': t(
      markTr('Esa dirección no vale: escriba algo como mi-empresa.odoo.com'),
    ),
    'SV_ERR_KEY': t(markTr('Escriba la clave API')),
    'SV_LINK_TAG': t(markTr('enlace')),
    'SV_EMPTY': t(markTr('Sin servidores: rellene los datos y pulse Guardar.')),
    'PW_TITLE': t(markTr('Carpeta sincronizada')),
    'PW_HELP': t(
      markTr(
        'Una carpeta de este equipo y una de Documentos: lo que ponga en una aparece en la otra, con sus subcarpetas. Lo borrado va a la papelera del otro lado; si un archivo cambia en los dos, se quedan los dos.',
      ),
    ),
    'PW_LOCAL': t(markTr('En este equipo')),
    'PW_PICK': t(markTr('Elegir…')),
    'PW_SERVER': t(markTr('Servidor')),
    'PW_REMOTE': t(markTr('En Documentos')),
    'PW_RELOAD': t(markTr('Recargar')),
    'PW_PASTE': t(markTr('Pegar un enlace…')),
    'PW_PASTE_HINT': t(
      markTr(
        'El enlace de una carpeta: en Odoo, ábrala y pulse «Sincronizar con un equipo». Sin clave API: solo llega a esa carpeta.',
      ),
    ),
    'PW_PASTE_ASK': t(
      markTr(
        'Pegue el enlace de la carpeta (en Odoo, en la carpeta: «Sincronizar con un equipo»):',
      ),
    ),
    'PW_LINK_BAD': t(
      markTr(
        'Eso no es un enlace de sincronización de Documentos: en Odoo, abra la carpeta y pulse «Sincronizar con un equipo».',
      ),
    ),
    'PW_LINKING': t(markTr('Comprobando el enlace…')),
    'PW_LINKED': t(
      markTr(
        'Enlazada con «{0}» como {1}: elija la carpeta de este equipo y pulse Guardar.',
      ),
    ),
    'PW_NO_SERVER': t(
      markTr(
        'Pegue el enlace de una carpeta de Odoo con «Pegar un enlace…», o añada un servidor con su clave API en «Servidores…».',
      ),
    ),
    'PW_ERR_REMOTE': t(markTr('Elija la carpeta de Documentos')),
    'PW_MODE': t(markTr('Sentido')),
    'PW_DEL': t(markTr('Dejar de sincronizar')),
    'PW_LOADING': t(markTr('Cargando las carpetas de {0}…')),
    'PW_LOADED': t(markTr('{0} carpetas en Documentos')),
    'PW_SAVED': t(markTr('{0}: se sincroniza ahora')),
    'PW_ERR_LOCAL': t(markTr('Elija una carpeta de este equipo que exista')),
    'PW_ERR_TAKEN': t(markTr('Esa carpeta choca con {0}, que ya se sincroniza')),
    'PW_ERR_REMOTE_TAKEN': t(
      markTr('Esa carpeta de Documentos ya se sincroniza con {0}'),
    ),
    'PW_ASK_DEL': t(
      markTr(
        '¿Dejar de sincronizar «{0}»? Los archivos se quedan en los dos lados.',
      ),
    ),
    'DEMO_OFFICE': t(markTr('Oficina')),
    'DEMO_F1': t(markTr('Facturas 2026')),
    'DEMO_R1': t(markTr('Segunda Oportunidad › Comprobantes y Facturas')),
    'DEMO_F2': t(markTr('Fotos de la obra')),
    'DEMO_R2': t(markTr('Casas › Obra Las Palmas')),
    'DEMO_F3': t(markTr('Contratos')),
    'DEMO_R3': t(markTr('Clientes › Contratos')),
    'DEMO_F4': t(markTr('Planos')),
    'DEMO_R4': t(markTr('Documentos Base BIM 2.0')),
  };
  final consts = [
    for (final MapEntry(:key, :value) in texts.entries)
      'const char* const $key = ${jsonEncode(value)};',
  ].join('\n');
  const top = '#f6f7fb';
  final design =
      TkDesign(
          width: 1100,
          height: 720,
          target: tkTargetCpp,
          props: {
            'title': app,
            'bg': '#f4f6f9',
            'position': 'center',
            'resizable': true,
          },
          events: {'create': 'form_create', 'close': 'form_close'},
        )
        ..widgets.addAll([
          _w(
            'Menu',
            'Menu1',
            1040,
            8,
            32,
            32,
            {'items': lines.join('\n')},
            {'command': 'Menu1_click'},
          ),
          // Cada segundo: el progreso y, cuando toca, la sincronización.
          _w(
            'Timer',
            'Tick',
            1000,
            8,
            32,
            32,
            {'interval': 1000},
            {'command': 'Tick_timer'},
          ),
          _w('Frame', 'Top', 0, 0, 1100, 100, {'bg': top}),
          _w(
            'Button',
            'BtnServers',
            16,
            14,
            200,
            32,
            {'text': t(markTr('Servidores de Odoo…'))},
            {'command': 'BtnServers_click'},
          )..parent = 'Top',
          _w(
            'Button',
            'BtnAdd',
            226,
            14,
            200,
            32,
            {
              'text': t(markTr('Añadir carpeta…')),
              'bg': '#714b67',
              'fg': '#ffffff',
              'font_bold': true,
            },
            {'command': 'BtnAdd_click'},
          )..parent = 'Top',
          _w('Label', 'LblEvery', 446, 14, 100, 32, {
            'text': t(markTr('Sincronizar')),
            'bg': top,
            'fg': '#374151',
            'font_size': 13,
            'anchor': 'e',
          })..parent = 'Top',
          _w(
            'Combobox',
            'Every',
            552,
            14,
            190,
            32,
            {
              'items': [
                t(markTr('cada minuto')),
                t(markTr('cada 5 minutos')),
                t(markTr('cada 15 minutos')),
                t(markTr('cada 30 minutos')),
                t(markTr('cada hora')),
                t(markTr('solo a mano')),
              ].join('\n'),
              'text': t(markTr('cada 5 minutos')),
            },
            {'select': 'Every_select'},
          )..parent = 'Top',
          _w(
            'Button',
            'BtnSync',
            898,
            14,
            186,
            32,
            {
              'text': t(markTr('Sincronizar ahora')),
              'bg': '#16a34a',
              'fg': '#ffffff',
              'font_bold': true,
            },
            {'command': 'BtnSync_click'},
          )..parent = 'Top',
          _w(
            'Checkbutton',
            'Login',
            16,
            56,
            320,
            30,
            {'text': t(markTr('Abrir al iniciar sesión')), 'bg': top},
            {'command': 'Login_click'},
          )..parent = 'Top',
          _w(
            'Button',
            'BtnBar',
            898,
            56,
            186,
            30,
            {'text': t(markTr('Minimizar a la barra'))},
            {'command': 'BtnBar_click'},
          )..parent = 'Top',
          _w('Frame', 'Board', 0, 100, 1100, 596, {'bg': '#f4f6f9'}),
          // Solo para el Diseñador: la app la oculta al arrancar.
          _w('Label', 'BoardHint', 150, 300, 800, 40, {
            'text': t(
              markTr(
                'La lista de carpetas sincronizadas la dibuja el código de Form1.cpp',
              ),
            ),
            'fg': '#6b7280',
            'bg': '#f4f6f9',
            'font_size': 14,
          })..parent = 'Board',
          _w('StatusBar', 'Status', 0, 696, 1100, 24, {'text': ''}),
        ]);

  final code =
      '''// ${t(markTr('Sincronizar Documentos en C++ con FLTK: carpetas de este equipo unidas a carpetas de Documentos de Odoo, en los dos sentidos, desde la barra de menús o junto al reloj de Windows.'))}
$_docsyncIncludes
// Los textos de la interfaz (los traduce el estudio con el resto del ejemplo).
namespace tx {
$consts
}  // namespace tx
$_docsyncCode''';
  return TkExample(
    'cpp_docsync',
    t(markTr('Sincronizar Documentos (C++)')),
    t(
      markTr(
        'Une carpetas de su equipo con carpetas de Documentos de uno o más servidores de Odoo: lo que pone en la carpeta se sube y lo que se sube en Odoo se baja, cada pocos minutos, desde la barra de menús de macOS o junto al reloj de Windows.',
      ),
    ),
    design,
    code,
  );
}
