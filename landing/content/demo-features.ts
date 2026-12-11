import type { Lang } from "@/lib/i18n";

/**
 * Una parte grande de una demo explicada en su página, entre «Cómo funciona»
 * y «Cómo se hizo»: qué es, el flujo en pocos pasos y cada pieza con su
 * captura (las del manual de la app: /demos/<idioma>/<ejemplo>-m-<nombre>.jpg).
 */
export type FeatureItem = { title: string; text: string; points: string[]; image: string; alt: string; link?: { href: string; label: string } };
export type DemoFeature = {
  id: string;
  tag: string;
  title: string;
  intro: string;
  flowTitle: string;
  flow: string[];
  items: FeatureItem[];
  /** El capítulo del manual en PDF donde sigue la explicación. */
  manual: string;
};

const es: Record<string, DemoFeature[]> = {
  cpp_budget: [
    {
      id: "cad",
      tag: "El plano (CAD)",
      title: "Un CAD dentro de la obra que mide las partidas",
      intro:
        "La obra lleva sus planos dentro, en el mismo archivo .b30 y con deshacer como todo lo demás. Se dibujan como en cualquier programa de CAD, con líneas, muros, puertas y ventanas, o se abren de un DXF, un DWG o un JSON, y se ven en 3D. Después, cada objeto se vincula a una partida y su medición sale del plano: si el plano cambia, la medición y el importe cambian con él. El visor BIM de la derecha del presupuesto es este mismo plano.",
      flowTitle: "De la planta a la partida, en cuatro pasos",
      flow: [
        "Abra un plano (DXF, DWG o JSON), dibújelo en la pestaña Plano o Arquitectura, o abra el ejemplo.",
        "Elija la partida en el árbol de la izquierda: sus objetos se resaltan en el plano.",
        "Elija los objetos que la miden y pulse «Vincular a la partida»: se añade una línea de medición con su longitud, su área, su volumen o cuántos hay, según la unidad.",
        "Mueva, estire o borre esos objetos: la medición y el importe de la partida se ponen al día solos.",
      ],
      items: [
        {
          title: "Dibuje y edite como en un CAD",
          text: "Cada orden pide lo que necesita en la línea de órdenes, y se contesta con un clic o escribiendo: L para una línea, PL para una polilínea, C para un círculo, @4,3 para un punto relativo o @6<90 para uno polar. El cursor se engancha a extremos, puntos medios, centros e intersecciones.",
          points: [
            "Línea, polilínea, rectángulo, círculo, arco, texto y cota",
            "Mover, copiar, girar, escalar, simetría, desfase y borrar",
            "Forzado (F3), ORTO (F8), rejilla (F7) y capas con ojo y candado",
          ],
          image: "cad",
          alt: "La pestaña Plano con la planta del ejemplo, la fachada de la partida resaltada y el panel de capas",
        },
        {
          title: "Muros, puertas y ventanas",
          text: "En la pestaña Arquitectura se dibuja con elementos de obra: muros con su espesor y su altura, habitaciones de cuatro muros de una vez y las puertas y ventanas, que se ponen con un clic sobre el muro, del lado al que abren. Los huecos son parte del muro: se mueven, se copian y se deshacen con él.",
          points: [
            "Esquinas en inglete y espesor y altura de cada muro",
            "Puertas de una hoja, de dos, correderas o de garaje, con su giro",
            "Si un hueco no cabe o pisa otro, la app lo avisa y no lo pone",
          ],
          image: "arch",
          alt: "La planta tipo de cerca: muros con espesor, puertas con su giro y ventanas en la fachada",
        },
        {
          title: "El edificio en 3D",
          text: "Vista 3D enseña el mismo plano en tres dimensiones: los muros con su altura y sus huecos, las puertas con su hoja, las ventanas con su vidrio y los forjados y las zapatas a su cota. Se gira arrastrando, se acerca con la rueda y un clic elige el objeto para vincularlo a una partida. Corte a 1,5 m lo abre como una maqueta para ver las habitaciones por dentro.",
          points: [
            "Sale del mismo plano: lo que cambia en planta cambia en 3D",
            "La partida elegida se resalta también en 3D",
            "Al cortar, lo cortado sale en gris oscuro, como en una sección",
          ],
          image: "cad-3d",
          alt: "La planta tipo del ejemplo en 3D: las fachadas con las ventanas de sus cuatro plantas",
        },
        {
          title: "Materiales y render con IA",
          text: "Cada objeto lleva su material (ladrillo, bloque, hormigón, piedra, madera, vidrio, teja…) y la vista 3D lo enseña con sus juntas. Render con IA manda esa vista a Google Gemini o a OpenAI, con la clave de cada uno, y devuelve una foto realista del edificio con la misma geometría y los mismos huecos, con la luz, el jardín, el coche o las personas que se pidan.",
          points: [
            "La foto se guarda junto a la obra y va a las fotos de la partida",
            "La descripción nombra el material de cada elemento",
            "Lo enterrado no sale en la foto; la clave se guarda en el Llavero",
            "Tejados a cuatro o a dos aguas: un contorno con su pendiente (PEND 25 o PEND -6), medidos en verdadera magnitud",
          ],
          image: "cad-mat",
          alt: "Una fachada de ladrillo elegida en la vista 3D, con su material a la derecha",
        },
        {
          title: "Cálculo de estructuras",
          text: "La pestaña Estructura calcula pórticos y cerchas planas por el método de la rigidez (el módulo de ERPSqlite): barras en capas con su sección (EST IPE200, EST 2L80x8, EST 30x50), apoyos empotrados, articulados o deslizantes, rótulas y cargas puntuales o repartidas. Calcular da los axiles, cortantes y flectores, la deformada y las reacciones, y comprueba el acero.",
          points: [
            "Tracción en rojo y compresión en azul; flectores del lado traccionado",
            "Isostática, hiperestática (con su grado) o inestable, en la barra de estado",
            "Perfiles IPE, HEB, UPN, SHS, RHS, CHS, L y 2L, o b × h en cm",
            "Por la API: apoyos y cargas, el resultado barra a barra y los diagramas como planos para las láminas",
          ],
          image: "cad-struct",
          alt: "El pórtico de una nave con cercha Pratt calculado: axiles en rojo y azul",
        },
        {
          title: "Movimiento de tierras",
          text: "La pestaña Tierras calcula el movimiento de tierras de una parcela (el módulo de ERPSqlite): los puntos del levantamiento se triangulan y, con una rasante o unas plataformas a su cota, da el desmonte y el terraplén con sus taludes, lo que sobra esponjado y la superficie afectada. Dibuja los perfiles con su guitarra y crea las partidas, medidas desde el terreno.",
          points: [
            "Puntos a mano, importados de CSV o XYZ, o pegados",
            "Plataformas con su cota y taludes de desmonte y de terraplén",
            "Zonas por profundidades, curvas de nivel del terreno y del proyecto",
            "Por la API: puntos, plataformas, volúmenes por plataforma, perfiles y partidas",
          ],
          image: "cad-earth",
          alt: "Una parcela con dos plataformas y una balsa: el desmonte en naranjas y el terraplén en verdes",
        },
        {
          title: "Carreteras",
          text: "En la misma pestaña, una carretera es un eje con su sección tipo y su rasante. La app pone un perfil cada tantos metros sobre el terreno, con la plataforma, el bombeo y los taludes hasta cortar el terreno, y da el desmonte, el terraplén y el diagrama de masas. Dibuja el perfil longitudinal con los acuerdos y las pendientes y los transversales con sus áreas.",
          points: [
            "Rasante con vértices y acuerdos parabólicos",
            "Tabla de perfiles: PK, terreno, rasante, áreas, volúmenes y masas",
            "Láminas por tramos con una ventana, hasta 1:50.000",
            "Por la API y la herramienta MCP get_road: una carretera de 10 km en bim30.com",
          ],
          image: "cad-road",
          alt: "Una carretera sobre las curvas de nivel: la plataforma en gris, los taludes por alturas y los PK",
        },
        {
          title: "Piezas en STL",
          text: "Importa modelos 3D en STL, el formato de los programas de CAD y de las impresoras 3D. La pieza entra como una malla: en planta se ve en 3D y se mide (volumen y superficie), y en alzado, lateral e isométrica la app la dibuja con las aristas ocultas quitadas, lista para las láminas. Exporta a STL lo elegido o el plano entero, con los muros y los forjados.",
          points: [
            "STL en texto o binario, en mm, cm, m, pulgadas o pies",
            "Láminas a 1:1, 1:2 y 1:5 en los planos en milímetros",
            "Una partida mide el volumen de la pieza: el filamento de una impresión, por ejemplo",
            "Por la API y las herramientas MCP import_stl y export_stl: un brazo robótico en bim30.com",
          ],
          image: "cad-stl",
          alt: "Una pieza en STL en planta, alzado, lateral e isométrica, con el panel de la malla",
        },
        {
          title: "SIG: el plano sobre el mapa",
          text: "Ubique el plano con una latitud y una longitud y la pestaña SIG pone debajo un mapa de fondo: OpenStreetMap, satélite, topográfico o el servidor de teselas que usted diga, con su opacidad. Cada objeto lleva sus datos (clave = valor): una farola, su potencia y lo que se hace con ella; un árbol, su especie. Los puntos y las áreas se colorean por un dato, con leyenda, y se rotulan por otro.",
          points: [
            "Importa GeoJSON y CSV con latitud y longitud; exporta GeoJSON",
            "Una partida mide solo los objetos con un dato: las farolas que se sustituyen, por ejemplo",
            "Las láminas en PDF llevan el mapa, la leyenda, el norte y la atribución",
            "Por la API y las herramientas MCP get_gis, set_gis y add_gis_points: el alumbrado de un barrio en bim30.com",
          ],
          image: "cad-gis",
          alt: "Una plaza sobre OpenStreetMap con sus farolas, árboles, bancos y papeleras coloreados por elemento",
        },
        {
          title: "La medición sale del plano",
          text: "Lo que mide un objeto depende de la unidad de la partida: metros de longitud, metros cuadrados de área (o de una cara de muro, sin sus puertas y ventanas), metros cúbicos de volumen (también sin los huecos) o unidades. Una partida de puertas o de ventanas cuenta los huecos de los muros elegidos.",
          points: [
            "Los vínculos se guardan con la obra y vuelven con deshacer",
            "En el presupuesto, el visor de la derecha es el plano con la partida resaltada",
            "Doble clic en el visor abre el plano en su pestaña",
          ],
          image: "cad-viewer",
          alt: "El presupuesto con el plano a la derecha y las zapatas de la partida resaltadas",
        },
        {
          title: "DXF, DWG y JSON, y una IA que dibuja",
          text: "Abre DXF con sus capas, bloques, colores y unidades; DWG con un conversor gratuito (ODA File Converter o LibreDWG); y JSON con el formato del CAD de ERPSqlite. Exporta DXF, que lee cualquier programa de CAD, y JSON. Con «Dibujar con JSON», copie las instrucciones para su IA, pídale lo que quiere («un local de 8 × 5 m con dos puertas») y pegue la respuesta: queda dibujado y elegido, listo para vincularlo.",
          points: [
            "Cada objeto exportado a DXF lleva su elemento BIM, que vuelve al leerlo",
            "Los muros salen en el DXF con sus caras, sus huecos y su altura",
            "El JSON dibuja con operaciones: capas, objetos, mover, copiar, girar…",
          ],
          image: "cad-json",
          alt: "Una habitación dibujada desde el JSON de ejemplo",
        },
        {
          title: "Láminas PDF para imprimir",
          text: "El botón Láminas PDF convierte todos los planos de la obra en láminas A3 apaisadas, en un solo PDF: el dibujo a una escala normal que cabe sola, el cajetín con la obra, el plano, la escala, el número de lámina y la fecha, y una barra de escala.",
          points: [
            "Vectoriales: se amplían sin perder calidad",
            "La escala se elige sola: 1:50, 1:75, 1:100…",
            "También por la API: plans-pdf y cada lámina en PNG",
            "Con una partida, la lámina resalta en naranja los objetos que la miden",
          ],
          image: "laminas",
          alt: "Lámina A3 de la planta baja de la casa de ejemplo, con su cajetín",
          link: { href: "/ejemplos/casa-mediterranea", label: "Ver la obra de ejemplo: diez láminas, presupuesto y programación" },
        },
      ],
      manual: "El manual en PDF lo cuenta paso a paso en su capítulo «El plano (CAD)», con todas las órdenes, las unidades de medición y el formato JSON.",
    },
    {
      id: "pdb",
      tag: "Base de precios",
      title: "Una base de conceptos de la que se copia al presupuesto",
      intro:
        "La pestaña Base de precios abre aparte una obra .b30, un BC3 o un Excel para usarlo como base de conceptos. Se busca por código o descripción, cada partida enseña su ficha con el precio por unidad, la mano de obra y lo que rinde en una jornada, y con un clic pasa al presupuesto con todo su descompuesto.",
      flowTitle: "De la base al presupuesto, en tres pasos",
      flow: [
        "Abra una base: una obra guardada, un BC3 de un banco de precios, la obra abierta o la base del ejemplo.",
        "Busque y elija la partida: la ficha enseña su precio, su mano de obra en horas por unidad y su descompuesto por grupos.",
        "Pulse «Copiar al presupuesto», haga doble clic o, con la base al lado del presupuesto, arrástrela al capítulo que quiera: entra con sus recursos y se deshace como todo lo demás.",
      ],
      items: [
        {
          title: "La ficha de cada partida",
          text: "Dónde está, el código, la descripción y el precio por unidad; debajo, la mano de obra por unidad, el oficio principal con lo que hace en una jornada de 8 horas y el descompuesto por grupos (mano de obra, equipo, materiales, otros) con sus subtotales y el coste directo.",
          points: [
            "Mano de obra: la suma de las horas por unidad",
            "Rendimiento por jornada: 8 horas ÷ horas por unidad",
            "El mismo descompuesto que tendrá en el presupuesto",
          ],
          image: "pdb",
          alt: "La ficha de la partida 02.001 Zapata de hormigón armado en la base del ejemplo",
        },
        {
          title: "Varias bases, un buscador",
          text: "Cada base es una rama del árbol y se vuelve a abrir sola la próxima vez. El buscador filtra por código o descripción en todas a la vez y deja los capítulos que llevan a lo encontrado; un capítulo enseña sus partidas con la cantidad, el precio y el importe.",
          points: [
            "Obras .b30, BC3 y Excel, o una copia de la obra abierta",
            "Arrastre un archivo al árbol para abrirlo como base",
            "Doble clic en una línea del capítulo para verla",
          ],
          image: "pdb-chapter",
          alt: "El capítulo de cimentación filtrado con el buscador",
        },
        {
          title: "Copiar sin repetir",
          text: "Un capítulo o una partida van al capítulo que se ve, con una unidad y sin las mediciones de la otra obra; un recurso, a la partida elegida con su rendimiento. Los recursos que ya están con el mismo precio se usan; si cambian, lo copiado entra con otro código para no tocar lo que ya había.",
          points: [
            "Sin presupuesto abierto, copiar crea uno nuevo",
            "La barra de estado dice adónde se copia y cuántos conceptos entraron",
            "Deshacer quita la copia",
          ],
          image: "pdb-copied",
          alt: "El presupuesto con la zapata copiada y sus seis recursos",
        },
        {
          title: "Al lado del presupuesto, para arrastrar",
          text: "Base al lado pone la base a la derecha del presupuesto, con su árbol y una ficha estrecha. Arrastre una partida a un capítulo del árbol (entra al final), a otra partida (entra detrás) o a la tabla; un recurso, a una partida. El destino se marca mientras arrastra.",
          points: [
            "Se muestra y se oculta con un botón; la app lo recuerda",
            "El capítulo de destino queda elegido con la línea nueva",
            "Deshacer quita lo que se soltó",
          ],
          image: "pdb-side",
          alt: "El presupuesto con la base de precios a la derecha y un capítulo marcado al arrastrar",
        },
      ],
      manual: "El manual en PDF lo explica en su capítulo «La base de precios», con un ejemplo paso a paso.",
    },
    {
      id: "api",
      tag: "API para una IA",
      title: "Claude, ChatGPT u otro asistente trabajando en su presupuesto",
      intro: "La API para una IA abre la app a un asistente de fuera: Claude Code, Claude Desktop, ChatGPT u otro programa puede dibujar los planos, crear el presupuesto, programarlo y escribir su documentación en Word y Excel, con su propio token y solo desde este equipo.",
      flowTitle: "Conectar un asistente, en tres pasos",
      flow: [
        "En la pestaña IA, pulse API para una IA y active la API: queda abierta solo en este equipo.",
        "Pulse «Copiar la guía para la IA»: crea un token y copia una guía con todo lo que el asistente necesita saber.",
        "Péguela en el chat de su IA (o la línea de Claude Code): desde ahí dibuja los planos, crea el presupuesto, lo programa y escribe la documentación, y usted lo ve en la app.",
      ],
      items: [
        {
          title: "Lo que hace la IA se ve y se deshace",
          text: "Cada llamada se nota en la app al momento: la partida nueva sale en el árbol y en la tabla, y la barra de estado dice qué ruta se usó y qué cambió. Todo pasa por el mismo deshacer que lo que hace usted.",
          points: [
            "API REST en /api/v1 y servidor MCP en /mcp, con 34 herramientas",
            "Planos, presupuesto, programación, documentos en Word y Excel y exportar",
            "Tokens con nombre, caducidad y solo lectura; se guarda solo su huella",
          ],
          image: "api",
          alt: "La pestaña IA con una partida que acaba de añadir un asistente por la API",
        },
      ],
      manual: "El manual en PDF lo explica en el capítulo del asistente IA, en «API para una IA», con la configuración de Claude Code, Claude Desktop y ChatGPT.",
    },
  ],
};

const en: Record<string, DemoFeature[]> = {
  cpp_budget: [
    {
      id: "cad",
      tag: "The plan (CAD)",
      title: "A CAD inside the project that measures the items",
      intro:
        "The project carries its plans inside, in the same .b30 file and with undo like everything else. You draw them as in any CAD program, with lines, walls, doors and windows, or open them from a DXF, DWG or JSON file, and see them in 3D. Then each object is linked to an item and its measurement comes from the plan: if the plan changes, the measurement and the amount change with it. The BIM viewer on the right of the budget is this same plan.",
      flowTitle: "From the floor plan to the item, in four steps",
      flow: [
        "Open a plan (DXF, DWG or JSON), draw it on the Plan or Architecture tab, or open the sample.",
        "Choose the item in the tree on the left: its objects are highlighted on the plan.",
        "Choose the objects that measure it and press “Link to item”: a measurement line is added with their length, area, volume or count, depending on the unit.",
        "Move, stretch or erase those objects: the item's measurement and amount update by themselves.",
      ],
      items: [
        {
          title: "Draw and edit as in a CAD",
          text: "Each command asks for what it needs on the command line, and you answer with a click or by typing: L for a line, PL for a polyline, C for a circle, @4,3 for a relative point or @6<90 for a polar one. The cursor snaps to endpoints, midpoints, centers and intersections.",
          points: [
            "Line, polyline, rectangle, circle, arc, text and dimension",
            "Move, copy, rotate, scale, mirror, offset and erase",
            "Object snap (F3), ORTHO (F8), grid (F7) and layers with eye and lock",
          ],
          image: "cad",
          alt: "The Plan tab with the sample floor plan, the item's facade highlighted and the layers panel",
        },
        {
          title: "Walls, doors and windows",
          text: "On the Architecture tab you draw with building elements: walls with their thickness and height, four-wall rooms in one go, and doors and windows, placed with a click on the wall, on the side they open to. Openings are part of the wall: they move, copy and undo with it.",
          points: [
            "Mitred corners and a thickness and height for each wall",
            "Single, double, sliding or garage doors, with their swing",
            "If an opening doesn't fit or overlaps another, the app says so and doesn't place it",
          ],
          image: "arch",
          alt: "The typical floor up close: walls with thickness, doors with their swing and windows on the facade",
        },
        {
          title: "The building in 3D",
          text: "3D view shows the same plan in three dimensions: walls with their height and openings, doors with their leaf, windows with their glass, and slabs and footings at their elevation. Drag to orbit, zoom with the wheel, and a click selects the object to link it to an item. Cut at 1.5 m opens it like a model to see the rooms inside.",
          points: [
            "It comes from the same plan: what changes in plan changes in 3D",
            "The selected item is highlighted in 3D too",
            "When cut, what is cut shows in dark grey, as in a section",
          ],
          image: "cad-3d",
          alt: "The sample typical floor in 3D: the facades with the windows of their four floors",
        },
        {
          title: "Materials and AI render",
          text: "Each object carries its material (brick, block, concrete, stone, wood, glass, roof tile…) and the 3D view shows it with its joints. AI render sends that view to Google Gemini or OpenAI, with each one's key, and returns a photorealistic image of the building with the same geometry and the same openings, with the light, garden, car or people you ask for.",
          points: [
            "The photo is saved next to the project and goes to the item's photos",
            "The description names each element's material",
            "What is underground is left out; the key is kept in the keychain",
            "Hipped or gable roofs: an outline with its pitch (PITCH 25 or PITCH -6), measured in true magnitude",
          ],
          image: "cad-mat",
          alt: "A brick facade selected in the 3D view, with its material on the right",
        },
        {
          title: "Structural analysis",
          text: "The Structure tab analyses plane frames and trusses with the stiffness method (ERPSqlite's module): bars on layers named after their section (EST IPE200, EST 2L80x8, EST 30x50), fixed, pinned or roller supports, hinges and point or line loads. Analyse gives the axial forces, shear and bending moments, the deflected shape and the reactions, and checks the steel.",
          points: [
            "Tension in red and compression in blue; moments on the tension side",
            "Statically determinate, indeterminate (with its degree) or unstable, in the status bar",
            "IPE, HEB, UPN, SHS, RHS, CHS, L and 2L profiles, or b × h in cm",
            "Through the API: supports and loads, the result bar by bar and the diagrams as plans for the sheets",
          ],
          image: "cad-struct",
          alt: "A shed frame with a Pratt truss, analysed: axial forces in red and blue",
        },
        {
          title: "Earthworks",
          text: "The Earthworks tab calculates the earthworks of a site (ERPSqlite's module): the survey points are triangulated and, with a grade or pads at their level, it gives the cut and fill with their slopes, the swollen surplus and the affected area. It draws the sections with their table and creates the items, measured from the terrain.",
          points: [
            "Points by hand, imported from CSV or XYZ, or pasted",
            "Pads at their level, with cut and fill slopes",
            "Zones by depth, ground and design contours",
            "Through the API: points, pads, volumes per pad, sections and items",
          ],
          image: "cad-earth",
          alt: "A site with two pads and a pond: cut in oranges and fill in greens",
        },
        {
          title: "Roads",
          text: "On the same tab, a road is a centre line with its typical section and its grade line. The app places a section every so many metres over the ground, with the formation, the crossfall and the slopes down to the ground, and gives the cut, the fill and the mass haul diagram. It draws the long profile with the vertical curves and grades, and the cross sections with their areas.",
          points: [
            "Grade line with vertices and parabolic vertical curves",
            "Table of sections: chainage, ground, grade, areas, volumes and mass haul",
            "Sheets by stretch with a window, up to 1:50,000",
            "Through the API and the get_road MCP tool: a 10 km road on bim30.com",
          ],
          image: "cad-road",
          alt: "A road over the contours: the formation in grey, the slopes by height and the chainages",
        },
        {
          title: "STL parts",
          text: "It imports 3D models in STL, the format of CAD programs and 3D printers. The part comes in as a mesh: in top view it shows in 3D and is measured (volume and surface), and in front, side and isometric views the app draws it with hidden edges removed, ready for the sheets. It exports the selection or the whole plan to STL, walls and slabs included.",
          points: [
            "Text or binary STL, in mm, cm, m, inches or feet",
            "Sheets at 1:1, 1:2 and 1:5 on plans in millimetres",
            "An item measures the part's volume: the filament of a print, for example",
            "Through the API and the import_stl and export_stl MCP tools: a robot arm on bim30.com",
          ],
          image: "cad-stl",
          alt: "An STL part in top, front, side and isometric views, with the mesh panel",
        },
        {
          title: "GIS: the plan on the map",
          text: "Locate the plan with a latitude and a longitude and the GIS tab puts a base map underneath: OpenStreetMap, satellite, topographic or the tile server you choose, with its opacity. Each object carries its data (key = value): a street lamp, its power and what is done with it; a tree, its species. Points and areas are coloured by one field, with a legend, and labelled by another.",
          points: [
            "It imports GeoJSON and CSV with latitude and longitude; it exports GeoJSON",
            "An item measures only the objects with a given value: the lamps being replaced, for example",
            "PDF sheets carry the map, the legend, the north arrow and the attribution",
            "Through the API and the get_gis, set_gis and add_gis_points MCP tools: a neighbourhood's street lighting on bim30.com",
          ],
          image: "cad-gis",
          alt: "A square on OpenStreetMap with its lamps, trees, benches and bins coloured by element",
        },
        {
          title: "The measurement comes from the plan",
          text: "What an object measures depends on the item's unit: metres of length, square metres of area (or of one wall face, without its doors and windows), cubic metres of volume (also without the openings) or units. An item for doors or windows counts the openings of the chosen walls.",
          points: [
            "Links are saved with the project and come back with undo",
            "In the budget, the viewer on the right is the plan with the item highlighted",
            "Double-clicking the viewer opens the plan in its tab",
          ],
          image: "cad-viewer",
          alt: "The budget with the plan on the right and the item's footings highlighted",
        },
        {
          title: "DXF, DWG and JSON, and an AI that draws",
          text: "It opens DXF with its layers, blocks, colours and units; DWG with a free converter (ODA File Converter or LibreDWG); and JSON in the ERPSqlite CAD format. It exports DXF, which any CAD program reads, and JSON. With “Draw with JSON”, copy the instructions for your AI, ask it for what you want (“an 8 × 5 m shop with two doors”) and paste the answer: it is drawn and selected, ready to link.",
          points: [
            "Each object exported to DXF carries its BIM element, which comes back when read",
            "Walls go to DXF with their faces, openings and height",
            "JSON draws with operations: layers, objects, move, copy, rotate…",
          ],
          image: "cad-json",
          alt: "A room drawn from the sample JSON",
        },
        {
          title: "PDF sheets ready to print",
          text: "The PDF sheets button turns every plan in the project into landscape A3 sheets, in a single PDF: the drawing at a standard scale that fits by itself, the title block with the project, the plan, the scale, the sheet number and the date, and a scale bar.",
          points: [
            "Vector graphics: they zoom without losing quality",
            "The scale is chosen for you: 1:50, 1:75, 1:100…",
            "Also through the API: plans-pdf and each sheet as PNG",
            "With an item, the sheet shows the objects that measure it in orange",
          ],
          image: "laminas",
          alt: "A3 sheet of the sample house's ground floor, with its title block",
          link: { href: "/en/examples/casa-mediterranea", label: "See the sample project: ten sheets, budget and schedule" },
        },
      ],
      manual: "The PDF manual covers it step by step in its chapter “The plan (CAD)”, with every command, the measuring units and the JSON format.",
    },
    {
      id: "pdb",
      tag: "Price database",
      title: "A concept database you copy from into the budget",
      intro:
        "The Price database tab opens a .b30 project, a BC3 file or an Excel workbook on its own to use it as a concept database. You search by code or description, each item shows its card with the unit price, the labor and what it yields in a day, and one click brings it into the budget with its whole breakdown.",
      flowTitle: "From the database to the budget, in three steps",
      flow: [
        "Open a database: a saved project, a BC3 file from a price bank, the open project or the sample database.",
        "Search and pick the item: the card shows its price, its labor in hours per unit and its breakdown by group.",
        "Click “Copy to budget”, double-click or, with the database alongside the budget, drag it onto the chapter you want: it comes in with its resources and undoes like everything else.",
      ],
      items: [
        {
          title: "Each item's card",
          text: "Where it is, the code, the description and the unit price; below, the labor per unit, the main trade with what it does in an 8-hour day, and the breakdown by group (labor, equipment, materials, others) with subtotals and the direct cost.",
          points: [
            "Labor: the sum of the hours per unit",
            "Output per day: 8 hours ÷ hours per unit",
            "The same breakdown it will have in the budget",
          ],
          image: "pdb",
          alt: "The card of item 02.001 reinforced concrete footing in the sample database",
        },
        {
          title: "Several databases, one search box",
          text: "Each database is a branch of the tree and opens again by itself next time. The search box filters by code or description in all of them at once and keeps the chapters that lead to what it found; a chapter shows its items with quantity, price and amount.",
          points: [
            ".b30 projects, BC3 and Excel, or a copy of the open project",
            "Drag a file onto the tree to open it as a database",
            "Double-click a chapter line to see it",
          ],
          image: "pdb-chapter",
          alt: "The foundations chapter filtered with the search box",
        },
        {
          title: "Copying without duplicates",
          text: "A chapter or an item goes into the chapter shown, with one unit and without the other project's measurements; a resource goes into the picked item with its yield. Resources already there with the same price are reused; if they differ, the copy comes in under another code so nothing you had changes.",
          points: [
            "With no budget open, copying creates a new one",
            "The status bar says where it copies and how many concepts came in",
            "Undo removes the copy",
          ],
          image: "pdb-copied",
          alt: "The budget with the copied footing and its six resources",
        },
        {
          title: "Alongside the budget, to drag from",
          text: "Database alongside puts the database on the right of the budget, with its tree and a narrow card. Drag an item onto a chapter of the tree (it goes at the end), onto another item (it goes after it) or onto the table; a resource, onto an item. The target is highlighted while you drag.",
          points: [
            "Shown and hidden with one button; the app remembers it",
            "The target chapter is picked with the new line",
            "Undo removes what you dropped",
          ],
          image: "pdb-side",
          alt: "The budget with the price database on the right and a chapter highlighted while dragging",
        },
      ],
      manual: "The PDF manual explains it in its chapter “The price database”, with a step-by-step example.",
    },
    {
      id: "api",
      tag: "API for AI",
      title: "Claude, ChatGPT or another assistant working on your budget",
      intro: "The API for AI opens the app to an outside assistant: Claude Code, Claude Desktop, ChatGPT or another program can draw the plans, build the budget, schedule it and write its documents in Word and Excel, with its own token and only from this computer.",
      flowTitle: "Connect an assistant, in three steps",
      flow: [
        "In the AI tab, click API for AI and turn the API on: it stays open on this computer only.",
        "Click “Copy the guide for the AI”: it creates a token and copies a guide with everything the assistant needs to know.",
        "Paste it into your AI's chat (or the Claude Code line): from there it draws the plans, builds the budget, schedules it and writes the documents, and you see it in the app.",
      ],
      items: [
        {
          title: "What the AI does is visible and undoable",
          text: "Each call shows in the app at once: the new item appears in the tree and the table, and the status bar says which route was used and what changed. Everything goes through the same undo as your own work.",
          points: [
            "REST API at /api/v1 and MCP server at /mcp, with 34 tools",
            "Plans, budget, schedule, Word and Excel documents and export",
            "Tokens with a name, an expiry and read-only; only their fingerprint is kept",
          ],
          image: "api",
          alt: "The AI tab with an item an assistant just added through the API",
        },
      ],
      manual: "The PDF manual explains it in the AI assistant chapter, under “API for AI”, with the setup for Claude Code, Claude Desktop and ChatGPT.",
    },
  ],
};

export const FEATURES: Record<Lang, Record<string, DemoFeature[]>> = { es, en };

export const featureImage = (seed: string, lang: Lang, name: string) => `/demos/${lang}/${seed}-m-${name}.jpg`;
