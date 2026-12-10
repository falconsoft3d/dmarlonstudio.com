import type { Lang } from "@/lib/i18n";

/**
 * Una parte grande de una demo explicada en su página, entre «Cómo funciona»
 * y «Cómo se hizo»: qué es, el flujo en pocos pasos y cada pieza con su
 * captura (las del manual de la app: /demos/<idioma>/<ejemplo>-m-<nombre>.jpg).
 */
export type FeatureItem = { title: string; text: string; points: string[]; image: string; alt: string };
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
          ],
          image: "cad-mat",
          alt: "Una fachada de ladrillo elegida en la vista 3D, con su material a la derecha",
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
      ],
      manual: "El manual en PDF lo cuenta paso a paso en su capítulo «El plano (CAD)», con todas las órdenes, las unidades de medición y el formato JSON.",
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
          ],
          image: "cad-mat",
          alt: "A brick facade selected in the 3D view, with its material on the right",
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
      ],
      manual: "The PDF manual covers it step by step in its chapter “The plan (CAD)”, with every command, the measuring units and the JSON format.",
    },
  ],
};

export const FEATURES: Record<Lang, Record<string, DemoFeature[]>> = { es, en };

export const featureImage = (seed: string, lang: Lang, name: string) => `/demos/${lang}/${seed}-m-${name}.jpg`;
