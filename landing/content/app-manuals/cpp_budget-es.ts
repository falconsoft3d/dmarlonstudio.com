import type { Manual } from "@/content/manual/types";

// Las tres capturas de los pasos de la página de la demo se reutilizan.
const STEP: Record<string, number> = { window: 1, gantt: 2, "gantt-scurve": 3 };
const shot = (name: string) =>
  STEP[name] ? `/demos/es/cpp_budget-${STEP[name]}.jpg` : `/demos/es/cpp_budget-m-${name}.jpg`;

/** Manual completo de Presupuestos de obra (C++), en español. La traducción está en cpp_budget-en.ts. */
export const budgetEs: Manual = {
  ui: {
    title: "Presupuestos de obra",
    subtitle:
      "Manual completo: presupuesto, mediciones, el plano (CAD) con muros, puertas y ventanas, recursos, base de precios, programación de obra, seguimiento, certificación, asistente IA y su API para Claude o ChatGPT, documentos (Excel, imágenes y PDF) y licencia, con BC3, Excel BIM30, Plantilla 2000 y el archivo .b30",
    intro:
      "Cómo se usa la app de presupuestos de obra hecha con DMarlon Studio en C++: cada pestaña de la cinta, cada panel y cada formato de archivo, con ejemplos sobre la obra de muestra.",
    contents: "Contenido",
    chapter: "Capítulo",
    previous: "Anterior",
    next: "Siguiente",
    onThisPage: "En esta página",
    downloadPdf: "Descargar el manual en PDF",
    allChapters: "Todos los capítulos",
    version: "Versión",
    printTitle: "Manual de la aplicación",
  },
  chapters: [
    // ------------------------------------------------------------------ 1
    {
      slug: "introduccion",
      title: "Introducción",
      summary: "Qué es la app, cómo es su ventana y cómo empezar con la obra de ejemplo.",
      sections: [
        {
          id: "que-es",
          title: "Qué es",
          blocks: [
            {
              type: "p",
              text: "**Presupuestos de obra** es una aplicación de escritorio para macOS y Windows, escrita en C++ con FLTK, que lleva el presupuesto de una obra de construcción de principio a fin: capítulos, partidas y sus recursos (materiales, mano de obra, equipos y subcontratos), mediciones con enlaces BIM, un CAD con el plano de la obra (muros, puertas y ventanas) del que salen las mediciones, márgenes y precio de venta, un banco de precios, la programación de obra con diagrama de Gantt y el seguimiento con línea base, fecha de estado y valor ganado.",
            },
            {
              type: "p",
              text: "La obra se guarda en un único archivo **BIM30** (`.b30`, por dentro una base SQLite) que se puede compartir, y se importa y exporta en **BC3** (FIEBDC-3), **Excel BIM30**, **Plantilla 2000** y **XML de programación**. Todo funciona en español y en inglés, en modo claro u oscuro.",
            },
            {
              type: "img",
              src: shot("window"),
              alt: "La ventana de Presupuestos de obra con la obra de ejemplo",
              caption: "La ventana principal: la cinta arriba, el árbol a la izquierda, la tabla de partidas en el centro, el visor BIM a la derecha y las mediciones abajo.",
            },
          ],
        },
        {
          id: "ventana",
          title: "La ventana",
          blocks: [
            {
              type: "table",
              head: ["Parte", "Para qué sirve"],
              rows: [
                ["**Cinta**", "Justo debajo del menú: las pestañas **Inicio**, **Presupuesto**, **Mediciones**, **Recursos y precios**, **Programación**, **Informes** y **Vista**, con sus botones agrupados, y a la derecha el candado (bloquear con PIN) y las iniciales del usuario. El nombre de la obra va en el título de la ventana."],
                ["**Pestañas de presupuestos**", "Cada presupuesto abierto en su pestaña; el **+** abre uno nuevo. Un punto (•) marca los cambios sin guardar."],
                ["**Árbol de presupuesto (WBS)**", "Capítulos, partidas y recursos con su importe; **+** abre y **−** cierra. Arriba, un filtro para buscar capítulos y partidas por código o nombre (⌘F / Ctrl+F); los botones expanden, contraen o pliegan el panel. El **clic derecho** en un nodo abre su menú (ver abajo)."],
                ["**Presupuesto y partidas**", "Las líneas del capítulo o de la partida elegida: concepto, código, nombre, unidad, cantidad, coste, importe, margen, precio e importe de venta."],
                ["**Visor BIM**", "El edificio con los elementos IFC vinculados a la partida resaltados, y la pestaña **Costes** con el desglose."],
                ["**Panel de abajo**", "**Mediciones**, **Descomposición**, **Propiedades BIM** y **Texto** de la partida elegida."],
                ["**Barra de estado**", "Coste, venta y margen de toda la obra, y el último aviso."],
              ],
            },
            {
              type: "p",
              text: "Los paneles se pliegan hacia los bordes con el botón de su esquina y se agrandan arrastrando la separación. Así queda más sitio para la tabla en pantallas pequeñas.",
            },
            {
              type: "img",
              src: shot("folded"),
              alt: "Los paneles laterales plegados a los bordes",
              caption: "Con el árbol y el visor BIM plegados, la tabla ocupa todo el ancho.",
            },
          ],
        },
        {
          id: "menu-arbol",
          title: "El menú del árbol (clic derecho)",
          blocks: [
            {
              type: "p",
              text: "El **clic derecho** sobre un capítulo, una partida o un recurso del árbol abre su menú, que trabaja sobre ese nodo sin tener que buscarlo antes en la tabla:",
            },
            {
              type: "table",
              head: ["Orden", "Qué hace"],
              rows: [
                ["**Abrir**", "Entra en el capítulo o en la partida (su descompuesto en la tabla)."],
                ["**Nuevo subcapítulo dentro** / **Nueva partida dentro**", "En un capítulo, añade un subcapítulo o una partida al final de él. En la raíz de la obra: **Nuevo capítulo** y **Nueva partida**."],
                ["**Nuevo capítulo al mismo nivel** / **Nueva partida al mismo nivel**", "Añade uno nuevo justo detrás del pulsado, en el mismo capítulo."],
                ["**Copiar**, **Cortar** y **Pegar**", "Copian o cortan el nodo con todo lo de dentro; **Pegar dentro** (en un capítulo) lo deja al final de él y **Pegar** (en una partida), detrás."],
                ["**Duplicar**, **Subir** y **Bajar**", "Una copia con otro código, o un puesto arriba o abajo en su capítulo."],
                ["**Eliminar**", "Lo quita (pide confirmación)."],
                ["**Expandir todo lo de dentro** / **Contraer**", "Abre el capítulo con todos sus subcapítulos, o lo cierra."],
              ],
            },
            {
              type: "note",
              text: "Todo lo del menú se deshace con ⌘Z / Ctrl+Z, como desde la cinta.",
            },
          ],
        },
        {
          id: "empezar",
          title: "Primeros pasos",
          blocks: [
            {
              type: "ol",
              items: [
                "Abra la app. Sin ningún presupuesto abierto ve la **pantalla de inicio**: **Nuevo presupuesto**, **Abrir presupuesto** (.b30, BC3 o Excel), **Abrir el ejemplo** o **Abrir un documento** (Excel, Word, PowerPoint, PDF o una imagen). El ejemplo es el **Edificio Las Acacias**, un edificio de 12 viviendas con cinco capítulos, mediciones, enlaces BIM y una programación de obra ya seguida.",
                "Pulse un capítulo en el árbol: la tabla muestra sus líneas. Haga doble clic en una partida para entrar en ella y ver su descompuesto.",
                "Cambie una cantidad o un precio escribiendo en la tabla: todo se recalcula al momento, hasta el total de la obra.",
                "Guarde con **Inicio › Guardar** (⌘S / Ctrl+S): la obra va a un archivo `.b30`.",
              ],
            },
            {
              type: "note",
              text: "Todo lo que cambia se puede deshacer con **Deshacer** (⌘Z / Ctrl+Z) y rehacer con **Rehacer** (⇧⌘Z / Ctrl+Y).",
            },
            {
              type: "img",
              src: shot("start"),
              alt: "La pantalla de inicio sin ningún presupuesto abierto",
              caption: "Sin presupuesto abierto: crear uno, abrir uno guardado, el ejemplo o un documento.",
            },
            {
              type: "p",
              text: "La app no crea presupuestos por su cuenta: al abrirla no hay ninguno y, al cerrar la pestaña del último, vuelve la pantalla de inicio. Mientras tanto, la cinta solo deja crear o abrir; los libros y documentos se pueden abrir y editar igual, aunque no se pueden enlazar a una partida hasta que haya un presupuesto.",
            },
            {
              type: "p",
              text: "**Nuevo** (en la cinta, en **Archivo**, con el **+** de las pestañas o con ⌘N / Ctrl+N) pregunta qué crear: un **Presupuesto**, un **Documento** de Word, una **Hoja de cálculo**, un **PDF** de una página A4 en blanco, una **Imagen** (un lienzo blanco de 1280 × 720) o una **Presentación** con su portada. Cada uno se abre en su pestaña, con su cinta, y al guardarlo pregunta dónde. Esc o **Cancelar** no crean nada. La tarjeta **Nuevo presupuesto** de la pantalla de inicio crea la obra sin preguntar.",
            },
            {
              type: "img",
              src: shot("new"),
              alt: "El diálogo de Nuevo con las seis cosas que se pueden crear",
              caption: "Nuevo: presupuesto, documento, hoja de cálculo, PDF, imagen o presentación.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 2
    {
      slug: "presupuesto",
      title: "El presupuesto",
      summary: "Capítulos, partidas y recursos: crear, ordenar, entrar en una partida y calcular precios.",
      sections: [
        {
          id: "estructura",
          title: "Capítulos, partidas y recursos",
          blocks: [
            {
              type: "p",
              text: "Un presupuesto es un árbol. La **obra** contiene **capítulos**; un capítulo contiene subcapítulos y **partidas**; una partida se descompone en **recursos** con su rendimiento (cantidad por unidad de partida). El icono de cada línea dice qué es:",
            },
            {
              type: "table",
              head: ["Icono", "Naturaleza", "Qué es"],
              rows: [
                ["Cuatro cuadros verdes", "**Capítulo**", "Agrupa partidas y subcapítulos; su importe es la suma de lo que contiene."],
                ["Lista amarilla", "**Partida**", "Una unidad de obra con su unidad (m², m³, ud…), su cantidad medida y su precio."],
                ["«m» marrón", "**Material**", "Un material con su precio por unidad."],
                ["Persona naranja", "**Mano de obra**", "Horas de un oficio (oficial, peón…)."],
                ["Engranaje verde azulado", "**Equipo**", "Maquinaria por horas o por días."],
                ["«S» morada", "**Subcontrato**", "Un trabajo contratado a otra empresa."],
                ["«%»", "**Medios auxiliares**", "Un porcentaje sobre la suma de las líneas anteriores de la partida."],
              ],
            },
            {
              type: "p",
              text: "En la tabla, la columna **Concepto** muestra la naturaleza con una etiqueta de color, para reconocer cada línea de un vistazo.",
            },
          ],
        },
        {
          id: "crear",
          title: "Crear y ordenar",
          blocks: [
            {
              type: "p",
              text: "En la pestaña **Presupuesto** de la cinta:",
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Nuevo capítulo** / **Subcapítulo**", "Añade un capítulo al nivel del elegido o uno dentro de él."],
                ["**Nueva partida**", "Añade una partida al capítulo y deja el nombre listo para escribir."],
                ["**Duplicar**", "Copia la línea con otro código (⌘D / Ctrl+D)."],
                ["**Copiar** / **Pegar**", "Copia líneas y las pega en este presupuesto o en otro (capítulo 5)."],
                ["**Eliminar**", "Quita las líneas marcadas (pide confirmación)."],
                ["**Subir** / **Bajar**", "Cambia el orden dentro del capítulo."],
                ["**Recalcular**", "Vuelve a calcular todos los precios desde los recursos."],
                ["**Margen y precios**", "Abre los datos de la obra con los márgenes (capítulo 4)."],
              ],
            },
            {
              type: "p",
              text: "Marque varias líneas con la casilla de la izquierda para borrarlas, copiarlas o moverlas a la vez. El código, el nombre, la unidad, la cantidad y el precio se escriben directamente en la tabla: doble clic en la celda, **Intro** o **F2**, o empezar a escribir. La celda se abre en blanco con lo que se escribe y un borde de color; **Intro** lo guarda, **Tab** pasa a la siguiente celda, **↑** y **↓** a la fila de arriba o de abajo y **Esc** lo deja como estaba. En el árbol, **+** abre un capítulo o una partida y **−** lo cierra.",
            },
          ],
        },
        {
          id: "entrar",
          title: "Entrar en una partida",
          blocks: [
            {
              type: "p",
              text: "Haga **doble clic** en una partida (o en un capítulo) para entrar en ella: la tabla pasa a mostrar su descompuesto, y el título enseña el camino (obra › capítulo › partida). La flecha del título, o **Alt+↑**, sube un nivel. El árbol abre la partida y marca la línea elegida.",
            },
            {
              type: "img",
              src: shot("inside"),
              alt: "Dentro de una partida: su descompuesto en la tabla",
              caption: "Dentro de la partida: las mismas columnas que en un capítulo, y abajo su cantidad en la cabecera del panel.",
            },
            {
              type: "p",
              text: "La **cantidad** de la partida se ve y se cambia abajo, en la cabecera del panel **Medición / Desglose de cantidades**, a la derecha del título: el código, el nombre y la cantidad con su precio y su importe (cantidad × precio). Sirve para la línea elegida en un capítulo y, dentro de una partida, para la propia partida. Se escribe y se pulsa **Intro** (o se pasa a otra cosa); **Esc** deja la de antes y ⌘/Ctrl + Z la deshace. Si la partida tiene mediciones, la cantidad sale de ellas y no se escribe a mano: el enlace **Ver las mediciones** abre su pestaña.",
            },
            {
              type: "p",
              text: "El precio de la partida es la suma de sus recursos: **rendimiento × precio** de cada uno, y los porcentajes sobre las líneas anteriores. Si una partida no tiene descompuesto, su precio se escribe a mano. La tabla lleva siempre las mismas columnas que en un capítulo, con los mismos títulos: en **Cantidad** va lo que entra de cada recurso en una unidad de la partida (su rendimiento, que también se ve abajo en **Descomposición**), y el **Margen** de la partida con el **Precio** y el **Importe venta** de cada recurso; el total de la venta es el precio de venta de la partida en su capítulo.",
            },
          ],
        },
        {
          id: "descompuesto",
          title: "El descompuesto en el panel de abajo",
          blocks: [
            {
              type: "p",
              text: "Sin entrar en la partida, la pestaña **Descomposición** del panel de abajo enseña sus recursos con el tipo, el rendimiento, el precio, el importe y el **% del coste** de cada uno.",
            },
            {
              type: "img",
              src: shot("decomposition"),
              alt: "La pestaña Descomposición del panel inferior",
              caption: "El descompuesto de la partida elegida, sin salir del capítulo.",
            },
          ],
        },
        {
          id: "precios",
          title: "Coste, margen y venta",
          blocks: [
            {
              type: "p",
              text: "Cada línea lleva su **coste** (lo que cuesta hacerla) y su **margen**: el **precio** de venta es el coste más el margen y el **importe de venta**, el precio por la cantidad. Una partida sin margen propio usa el de la obra. Los totales se redondean como en el documento de origen.",
            },
            {
              type: "code",
              code: "Importe       = Cantidad × Coste\nPrecio venta  = Coste × (1 + Margen)\nImporte venta = Cantidad × Precio venta",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 3
    {
      slug: "mediciones",
      title: "Mediciones y BIM",
      summary: "Líneas de medición con unidades, largo, ancho, alto y fórmulas, y su vínculo con el modelo IFC.",
      sections: [
        {
          id: "lineas",
          title: "Líneas de medición",
          blocks: [
            {
              type: "p",
              text: "Elija una partida y abra la pestaña **Mediciones** del panel de abajo. Cada línea lleva un espacio o descripción, **Uds (N)**, **Largo (X)**, **Ancho (Y)**, **Alto (Z)**, una **Fórmula** opcional y su **Parcial**. La suma de los parciales es la cantidad de la partida.",
            },
            {
              type: "p",
              text: "En la pestaña **Mediciones** de la cinta: **Añadir línea**, **Subtotal** (parcial o acumulado) y **Eliminar línea**.",
            },
            {
              type: "note",
              text: "En la fórmula, `a`, `b`, `c` y `d` son las unidades, el largo, el ancho y el alto. Por ejemplo `a*b*c*0.5` para medio volumen, o `(b+c)*2*d` para el perímetro por la altura. Se admiten `+ - * / ^` y paréntesis.",
            },
          ],
        },
        {
          id: "bim",
          title: "Vínculos BIM",
          blocks: [
            {
              type: "p",
              text: "La columna **Enlace BIM** de cada línea de medición guarda el identificador IFC del elemento medido. El **Visor BIM** de la derecha resalta los elementos vinculados de la partida elegida (en el plano de la obra, si tiene uno; si no, en el esquema del edificio), y la pestaña **Propiedades BIM** muestra su código, naturaleza, unidad, identificadores, elementos vinculados, margen, coste unitario y dónde se usa.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 3b
    {
      slug: "plano",
      title: "El plano (CAD)",
      summary: "Un CAD dentro de la obra: para qué sirve, dibujar y editar en 2D, muros, puertas y ventanas, la vista 3D, materiales y render con IA, capas, DXF, DWG y JSON, y objetos que miden las partidas, con un ejemplo paso a paso.",
      sections: [
        {
          id: "plano-que-es",
          title: "Qué es y para qué sirve",
          blocks: [
            {
              type: "p",
              text: "Un presupuesto se mide sobre los planos: metros de tabique, metros cuadrados de fachada, metros cúbicos de zapatas, cuántas puertas. Lo normal es medir en un programa de CAD y copiar los números a mano, y cuando el plano cambia hay que volver a medir. En esta app el **plano está dentro de la obra** y las mediciones **salen de él**: cada línea de medición puede estar vinculada a objetos del plano y se pone al día sola cuando esos objetos cambian.",
            },
            {
              type: "p",
              text: "El CAD está basado en el de **ERPSqlite** y trabaja como los programas de CAD de siempre: línea de órdenes, forzado a puntos, ORTO, rejilla y capas. Además dibuja con **elementos de obra** (muros con espesor y altura, puertas y ventanas), abre y guarda **DXF**, abre **DWG** y lee y escribe **JSON**, el formato con el que también puede dibujar una IA.",
            },
            {
              type: "ol",
              items: ["**Tenga el plano**: ábralo (DXF, DWG o JSON), dibújelo en las pestañas **Plano** y **Arquitectura**, o pulse **Abrir el ejemplo**.", "**Elija la partida** en el árbol: sus objetos se resaltan en el plano.", "**Elija los objetos** que la miden y pulse **Vincular a la partida**: se añade una línea de medición con su longitud, su área, su volumen o cuántos hay, según la unidad de la partida.", "**Cambie el plano** cuando haga falta: la medición y el importe de la partida se ponen al día solos, y con deshacer vuelven."],
            },
            {
              type: "note",
              text: "Los planos se guardan dentro del archivo `.b30` de la obra: no hay que llevar los DXF aparte. El **Visor BIM** de la derecha del presupuesto es este mismo plano.",
            },
          ],
        },
        {
          id: "plano-pestana",
          title: "La pestaña Plano",
          blocks: [
            {
              type: "p",
              text: "La obra lleva sus **planos** dentro, en el mismo archivo `.b30`, con deshacer como todo lo demás. La pestaña **Plano** de la cinta los abre: el árbol de capítulos y partidas sigue a la izquierda, el plano en el centro, la **línea de órdenes** debajo y a la derecha los **planos de la obra**, sus **capas**, **lo elegido** y **la partida**.",
            },
            {
              type: "img",
              src: shot("cad"),
              alt: "La pestaña Plano con la planta del ejemplo, la fachada de la partida resaltada y el panel de capas",
              caption: "La planta del ejemplo: al elegir la partida de fachada en el árbol, sus objetos se resaltan en el plano.",
            },
            {
              type: "p",
              text: "Al elegir una partida en el árbol, sus objetos se **resaltan** (los de sus elementos BIM y los vinculados a sus mediciones). **Abrir el ejemplo** trae una planta tipo con fachadas, tabiques, zapatas, forjado, ascensor y cotas, enlazada con las partidas del presupuesto.",
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Nuevo plano**", "Un plano vacío en la obra, con las capas Tabiques, Cotas y Textos."],
                ["**Abrir plano**", "Lee un **DXF**, un **DWG** o un **JSON** y lo añade a la obra (si no hay obra abierta, crea una)."],
                ["**Exportar DXF/JSON**", "Guarda el plano como DXF (R12, que lee cualquier programa de CAD) o como JSON."],
                ["**Línea**, **Polilínea**, **Rectángulo**, **Círculo**, **Arco**, **Texto**, **Cota**", "Las órdenes de dibujo."],
                ["**Mover**, **Copiar**, **Girar**, **Simetría**, **Desfase**, **Borrar**", "Las órdenes de edición sobre lo elegido."],
                ["**Medir** y **Área**", "La distancia entre dos puntos, o el área y el perímetro de un contorno."],
                ["**Vincular a la partida**", "Lo elegido mide la partida del árbol (ver más abajo)."],
                ["**Dibujar con JSON**", "Pegar un dibujo en JSON, el mismo formato que escribe una IA."],
                ["**Vista 3D** y **Corte a 1,5 m**", "El plano en 3D, entero o cortado para ver por dentro (ver «La vista 3D»)."],
                ["**Material** y **Render con IA**", "El material de lo elegido y una foto realista de la vista 3D (ver «Materiales y render con IA»)."],
                ["**Encajar**", "Ver todo el plano."],
              ],
            },
          ],
        },
        {
          id: "plano-dibujar",
          title: "Dibujar y editar",
          blocks: [
            {
              type: "p",
              text: "Como en los programas de CAD, cada orden pide lo que necesita en la **línea de órdenes**: se contesta con un clic en el plano o escribiendo. Basta con empezar a escribir sobre el plano y lo escrito va a la línea de órdenes; **Intro** o **espacio** la mandan, **Esc** cancela y **↑ ↓** recuperan las anteriores.",
            },
            {
              type: "table",
              head: ["Se escribe", "Qué es"],
              rows: [
                ["`L`, `PL`, `REC`, `C`, `A`, `T`, `COTA`", "Línea, polilínea, rectángulo, círculo, arco, texto y cota (también en inglés: `LINE`, `CIRCLE`, `DIM`…)."],
                ["`M`, `CO`, `GI`, `ES`, `SI`, `EQ`, `E`", "Mover, copiar, girar, escalar, simetría, desfase y borrar (también `MOVE`, `COPY`, `ROTATE`, `SCALE`, `MIRROR`, `OFFSET`, `ERASE`)."],
                ["`12,5`", "El punto de coordenadas x = 12, y = 5."],
                ["`@4,3`", "Relativo: 4 a la derecha y 3 arriba del último punto."],
                ["`@6<90`", "Polar: 6 de distancia con un ángulo de 90° desde el último punto."],
                ["`5`", "Una distancia hacia donde está el ratón (o el radio, el ángulo o el factor que se pida)."],
                ["`C`", "En una línea o polilínea, cierra el contorno."],
                ["`Z`, `U`, `TODO`", "Encajar, deshacer y elegir todo."],
                ["`3D`, `2D`, `CORTE`", "La vista 3D, volver a la planta y cortar a 1,5 m."],
                ["`MAT ladrillo`, `MAT -`", "Poner o quitar el material de lo elegido."],
              ],
            },
            {
              type: "ul",
              items: [
                "**Elegir**: clic en un objeto (con ⇧ se añade o se quita); una ventana de izquierda a derecha elige lo que queda dentro y de derecha a izquierda lo que toca. **Supr** borra lo elegido.",
                "**Forzado (REFENT, F3)**: el cursor se engancha a los extremos, puntos medios, centros, cuadrantes e intersecciones.",
                "**ORTO (F8)** dibuja solo en horizontal y vertical; **REJILLA (F7)** enciende o apaga la rejilla.",
                "**Rueda** para acercar y alejar donde está el ratón; botón central o **espacio + arrastrar** para desplazar; **clic derecho** es Intro.",
              ],
            },
            {
              type: "p",
              text: "A la derecha, **Capas**: clic en el nombre la hace la actual (en la que se dibuja), el **ojo** la apaga o enciende y el **candado** la bloquea para no cambiarla. Debajo, **Lo elegido** dice qué es, su capa, su elemento BIM, su altura y lo que mide.",
            },
          ],
        },
        {
          id: "plano-arquitectura",
          title: "Muros, puertas y ventanas",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Arquitectura** de la cinta dibuja con elementos de obra: **muros** con espesor y altura, **habitaciones** (cuatro muros de una vez) y las **puertas** y **ventanas** que van dentro de los muros. Los huecos son parte del muro: se mueven, copian, giran y deshacen con él, y al medir se descuentan solos.",
            },
            {
              type: "img",
              src: shot("arch"),
              alt: "La planta tipo de cerca: muros con espesor, puertas con su giro y ventanas en la fachada",
              caption: "Los muros de la planta tipo, con las puertas de las viviendas y las ventanas de la fachada; a la derecha, la ventana elegida y lo que mide la fachada sin sus huecos.",
            },
            {
              type: "table",
              head: ["Orden", "Qué hace"],
              rows: [
                ["**Muro** (`MU`, `WALL`)", "Se marcan los puntos del **eje**; `C` cierra y **Intro** termina. Antes del primer punto, un número cambia el **espesor** (0,20 m al empezar) y `H` seguido de un número, la **altura** (2,70 m). Las esquinas se ingletan."],
                ["**Habitación** (`HAB`, `ROOM`)", "Dos esquinas (o `@ancho,fondo`) y quedan los cuatro muros, cerrados, con el espesor y la altura de la orden Muro."],
                ["**Puerta** (`PU`, `DOOR`)", "Clic sobre un muro, del lado al que debe abrir: la puerta queda centrada ahí, con su hoja y su giro. Un número antes cambia el **ancho** (0,825 m; a partir de 1,30 m es de dos hojas)."],
                ["**Ventana** (`VE`, `WINDOW`)", "Clic sobre un muro: una ventana de 1,20 × 1,20 m con el antepecho a 0,90 m. Un número antes cambia el ancho."],
                ["**Voltear el hueco** (`F`)", "Con una puerta elegida, la abre al otro lado y luego cambia el lado de la bisagra."],
                ["**Borrar** (Supr)", "Con un clic sobre una puerta o ventana, se elige solo el hueco: Borrar lo quita y deja el muro."],
              ],
            },
            {
              type: "p",
              text: "Si el hueco no cabe (el tramo es más corto o pisa otro hueco), la app lo dice y no lo pone. Al elegir un muro, **Lo elegido** muestra su espesor, su altura y cuántas puertas y ventanas tiene; si se pulsó sobre un hueco, también su tamaño.",
            },
          ],
        },
        {
          id: "plano-estructura",
          title: "Cálculo de estructuras: cargas, axiles, cortantes y flectores",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Estructura** calcula pórticos y cerchas planas por el método de la rigidez, como el módulo de estructuras de ERPSqlite: se dibujan las **barras** en el plano, se ponen los **apoyos**, las **rótulas** y las **cargas**, y **Calcular** da los **axiles** (N), los **cortantes** (V), los **flectores** (M), la **deformada** y las **reacciones**, con la comprobación de las barras de acero.",
            },
            {
              type: "img",
              src: shot("cad-struct"),
              alt: "El pórtico tipo de una nave con su cercha Pratt calculado: diagonales a tracción en rojo, montantes y cordón superior a compresión en azul",
              caption: "El pórtico de una nave con cercha Pratt: 6 kN/m en la cubierta y 2 kN/m de viento en el pilar. Axiles: en rojo lo traccionado (las diagonales y el cordón inferior), en azul lo comprimido (montantes, cordón superior y pilares).",
            },
            {
              type: "table",
              head: ["Botón (orden)", "Qué hace"],
              rows: [
                ["**Barra** (`BARRA IPE200`)", "Pide la **sección** y deja dibujando líneas en su capa, `EST IPE200`. Toda línea o polilínea en una capa `EST …` es una barra: perfiles de acero (`IPE`, `HEB`, `UPN`, `SHS100x5`, `RHS120x80x5`, `CHS114x5`, `L60x6`, `2L80x8`) o secciones b × h en cm (`EST 30x50`). Un número delante pone varios perfiles iguales juntos, separados y unidos con presillas, como los cordones de un puente de paneles: `EST 4UPN100` son cuatro UPN 100, que pandean con el radio de giro del eje fuerte de cada uno. Las barras se parten solas donde se tocan o se cruzan."],
                ["**Módulo E** (`EMOD 30`)", "El módulo elástico, en GPa, de las secciones b × h (hormigón o madera); los perfiles llevan el del acero, 210 GPa."],
                ["**Empotrado**, **Articulado**, **Deslizante** (`EMP`, `ART`, `DESX`, `DESY`)", "Un apoyo en el nudo que se pulse: impide los dos movimientos y el giro, los dos movimientos, o solo el vertical (`DESY`, solo el horizontal)."],
                ["**Rótula** (`ROTULA`)", "Libera el giro de todas las barras en ese nudo: en una cercha se pone en todos sus nudos."],
                ["**Carga puntual** (`CARGA 10 abajo`)", "kN en un nudo o sobre una barra, hacia abajo, arriba, izquierda o derecha; con `horario` o `antihorario`, un momento en kN·m."],
                ["**Carga repartida** (`CREP 5 abajo`, `CREP 0 8 abajo`)", "kN/m entre dos puntos de una barra (o de varias en línea): uniforme o, con dos valores, triangular o trapecial."],
                ["**Quitar** (`EBORRAR`)", "Quita el apoyo, la rótula o la carga más cercana al clic."],
                ["**Calcular** (`CALC`)", "Resuelve la estructura y dice en la barra de estado si es **isostática**, **hiperestática** (y de qué grado) o **inestable**, con el axil, el cortante y el flector máximos y el aprovechamiento del acero."],
                ["**Axiles**, **Cortantes**, **Flectores**, **Deformada**, **Reacciones** (`DIAG N`, `V`, `M`, `D`, `R`)", "El diagrama que se ve sobre el plano; otra vez el mismo botón lo quita (`DIAG 0`). Se rehace solo al cambiar una barra, un apoyo o una carga."],
              ],
            },
            {
              type: "img",
              src: shot("cad-struct-m"),
              alt: "Los flectores del mismo pórtico: parábolas en el cordón superior entre nudos y el momento de los pilares por el viento",
              caption: "Los flectores, dibujados del lado de la fibra traccionada: el cordón superior trabaja entre nudos por la carga repartida, y los pilares, por el viento.",
            },
            {
              type: "ul",
              items: [
                "Los axiles constantes (las barras de una cercha) se ven como una banda del color de la barra con su valor; los que cambian, los cortantes y los flectores, como un diagrama rayado con su máximo. Los rótulos no se pisan: los de cargas juntas se escalonan y, si dos valores del diagrama caen en el mismo sitio, se queda el mayor (todos están en el resultado del cálculo).",
                "**La comprobación del acero** (S275, γM = 1,05) suma la tracción o el pandeo (curva b, con la longitud de la barra entre nudos) y la flexión: por encima de 100 % la barra no vale. Las secciones b × h se calculan, pero no se comprueban.",
                "Los apoyos, las rótulas y las cargas se guardan con el plano y se deshacen como el dibujo. Si algo queda fuera de las barras, el cálculo lo avisa.",
                "Por la **API**, `PUT /plans/{n}/structure` pone los apoyos y las cargas, `GET /plans/{n}/analyze` da el resultado barra a barra y `POST /plans/{n}/analyze` con `draw` escribe los diagramas en capas (o en un plano nuevo) para sacarlos en **Láminas PDF**.",
              ],
            },
            {
              type: "note",
              text: "Es un cálculo elástico de primer orden en el plano, pensado para predimensionar y para la memoria; un proyecto de estructura lo firma un técnico con su propio cálculo y las combinaciones de la norma.",
            },
          ],
        },
        {
          id: "plano-tierras",
          title: "Movimiento de tierras: terreno, plataformas, desmonte y terraplén",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Tierras** calcula el movimiento de tierras de una parcela, como el módulo de ERPSqlite: se dan los **puntos del terreno** (X, Y y cota), la app los **triangula** y, con una **rasante** o unas **plataformas** a su cota, calcula el **desmonte** y el **terraplén** con sus **taludes**, el **esponjamiento** de lo que sobra y la **superficie afectada**. Las partidas del presupuesto se miden desde el terreno: si cambia una plataforma, se ponen al día solas.",
            },
            {
              type: "img",
              src: shot("cad-earth"),
              alt: "Una parcela con dos plataformas y una balsa: el desmonte en naranjas y el terraplén en verdes, con las curvas del terreno y las del proyecto",
              caption: "Desmonte (naranjas) y terraplén (verdes) por profundidades, con los taludes alrededor de cada plataforma; en marrón, las curvas del terreno, y en rojo, las del terreno acabado. La barra de estado da los volúmenes.",
            },
            {
              type: "table",
              head: ["Botón (orden)", "Qué hace"],
              rows: [
                ["**Punto** (`TPUNTO`)", "Un punto del terreno en cada clic, a la cota que se escriba (la última se repite)."],
                ["**Importar puntos**", "Un CSV, TXT o XYZ de la estación total o del GPS: cada línea, `nombre; X; Y; Z; Z proyecto` o `X Y Z`. También se pueden pegar."],
                ["**Ejemplo** (`TEJEMPLO`)", "El terreno de ejemplo de ERPSqlite, para probar."],
                ["**Rasante** (`RASANTE 101,5`)", "La cota de proyecto de todos los puntos que no tengan la suya (`RASANTE -` la quita)."],
                ["**Plataforma** (`PLATAFORMA 104,5`)", "Una explanada a su cota: una polilínea cerrada en la capa `PLATAFORMAS`. Con polilíneas elegidas, las convierte; si no, se dibuja."],
                ["**Taludes** (`TALUD 1 1,5`)", "Los taludes de desmonte y de terraplén, en horizontal por 1 de vertical: desde el borde de cada plataforma hasta cortar el terreno."],
                ["**Esponjamiento** (`ESPONJ 1,25`)", "Lo que sobra se transporta esponjado: 1,25 es un 25 % más al cargarlo."],
                ["**Calcular** (`TIERRAS`)", "Los puntos, los triángulos, el desmonte, el terraplén, lo que sobra o lo que falta y la superficie afectada, en la barra de estado."],
                ["**Desmonte y terraplén**, **Curvas de nivel**, **Ver puntos**", "Lo que se ve sobre el plano: las zonas por profundidades, las curvas (del terreno y del proyecto; `CURVAS 0,5` cambia la equidistancia) y los puntos con su nombre y su cota."],
                ["**Perfil** (`PERFIL`)", "Con una línea o una polilínea elegida, dibuja en un plano nuevo el perfil del terreno y del proyecto, con el rayado del desmonte y del terraplén y la guitarra de distancias, cotas y diferencias."],
                ["**Crear partidas**", "Un capítulo con el desbroce, la excavación, el terraplén y el transporte a vertedero (o el préstamo), cada uno medido desde el terreno."],
              ],
            },
            {
              type: "img",
              src: shot("cad-earth-pts"),
              alt: "Los puntos del levantamiento con su nombre y su cota, y las curvas de nivel del terreno",
              caption: "Ver puntos: cada punto del levantamiento con su nombre y su cota, sobre las curvas de nivel.",
            },
            {
              type: "ul",
              items: [
                "**El cálculo**: el terreno se triangula (Delaunay) y el proyecto se evalúa en una malla fina; en cada triángulo, el volumen se parte por la línea donde el proyecto corta al terreno. Cada plataforma da su desmonte y su terraplén con sus taludes.",
                "**La medición desde el terreno**: al vincular una partida con el plano, las medidas `desmonte`, `terraplén`, `transporte`, `préstamo` y `superficie afectada` miden todo el terreno o solo las plataformas elegidas.",
                "**En las láminas**: el desmonte y el terraplén salen con su leyenda por profundidades y los volúmenes, entre la escala gráfica y el cajetín.",
                "Por la **API**, `PUT /plans/{n}/earth` pone los puntos, la rasante, los taludes y las plataformas; `GET /plans/{n}/earth` da los volúmenes (también por plataforma); `POST /plans/{n}/earth/section` dibuja perfiles (en `columns` columnas) y `POST /plans/{n}/earth/items` crea las partidas.",
              ],
            },
            {
              type: "note",
              text: "Es un cálculo de proyecto con la malla de puntos que se dé: cuanto más denso el levantamiento, más fiel. La obra se liquida con los perfiles medidos en el terreno.",
            },
          ],
        },
        {
          id: "plano-carretera",
          title: "Carreteras: eje, rasante, perfiles y diagrama de masas",
          blocks: [
            {
              type: "p",
              text: "En la pestaña **Tierras**, una **carretera** es un **eje** (una línea, una polilínea o un arco de la capa `EJE`) con su **sección tipo** (el ancho de la plataforma y el bombeo) y su **rasante**: los vértices con su PK, su cota y la longitud del acuerdo. La app la calcula sobre el terreno cada tantos metros (el **paso**): en cada perfil, la cota de la rasante en el eje, la plataforma con su bombeo, los **taludes** de desmonte y de terraplén hasta cortar el terreno y las **áreas**; entre perfiles, los **volúmenes** por la media de las áreas, y a lo largo del eje, el **diagrama de masas**.",
            },
            {
              type: "img",
              src: shot("cad-road"),
              alt: "Una carretera de 1,2 km sobre las curvas de nivel: la plataforma en gris, los taludes por alturas y los PK a lo largo del eje",
              caption: "La planta de la carretera: la plataforma en gris, los taludes coloreados por su altura (naranjas en desmonte, verdes en terraplén) y los PK a lo largo del eje. La barra de estado da el desmonte y el terraplén.",
            },
            {
              type: "table",
              head: ["Dato", "Qué es"],
              rows: [
                ["**Eje**", "La línea de la carretera. Por la API se da por su `axis` (el id del objeto) o por sus puntos (`axis_points`), y entonces la app lo dibuja en la capa `EJE`."],
                ["**Ancho** y **bombeo**", "El ancho total de la plataforma (calzada, arcenes y bermas) y su caída a cada lado del eje, en %."],
                ["**Paso** e **inicio**", "Cada cuántos metros hay un perfil y el PK del origen del eje."],
                ["**Vértices de la rasante**", "`[PK, cota, acuerdo]`: rectas entre vértices y acuerdos parabólicos de la longitud que se diga. Las pendientes y los acuerdos salen en el perfil longitudinal."],
              ],
            },
            {
              type: "ul",
              items: [
                "**En planta**: la plataforma en gris, los taludes por su altura, el pie de los taludes en marrón y los PK cada 100 m (cada 500 m si el eje pasa de 20 km), rotulados cada 500 m. En la **vista 3D**, la carretera recorta el terreno.",
                "**El perfil longitudinal**: el terreno, la rasante, los vértices con su PK, su cota y su acuerdo, las pendientes en % y la guitarra de PK, cotas y diferencias, con la escala vertical que se pida (por ejemplo, ×20).",
                "**Los perfiles transversales**, cada tantos metros o en los PK que se digan: la plataforma, los taludes, el rayado del desmonte y del terraplén, sus áreas y la guitarra de distancias al eje y cotas.",
                "**La medición**: una partida vinculada al eje mide el desmonte, el terraplén y la superficie afectada de la carretera, como una plataforma.",
                "**Láminas por tramos**: una **ventana** (`{\"op\":\"window\",\"box\":[x0,y0,x1,y1]}` en el JSON de dibujo) recorta la lámina a un tramo del trazado; las escalas llegan a 1:50.000.",
                "Por la **API**, `PUT /plans/{n}/earth` con `roads` pone las carreteras; `GET /plans/{n}/earth/road?axis=&every=` da la tabla de perfiles (PK, terreno, rasante, diferencia, áreas, dónde cortan los taludes, volúmenes acumulados y masas), y `POST /plans/{n}/earth/section` con `road` dibuja el longitudinal (`profile: true`) o los transversales (`every` o `stations`). Para una IA, la herramienta MCP `get_road`.",
              ],
            },
            {
              type: "note",
              text: "Es un cálculo de proyecto con una sección tipo simétrica, sin peraltes ni sobreanchos; las cunetas, el firme y las obras de drenaje se miden en sus partidas. La obra se liquida con los perfiles medidos en el terreno. En bim30.com hay una carretera de 10 km hecha entera por la API.",
            },
          ],
        },
        {
          id: "plano-stl",
          title: "Piezas en STL: importar, dibujar sus vistas y exportar",
          blocks: [
            {
              type: "p",
              text: "**Importar STL** (en la pestaña **Plano**) trae un modelo 3D en **STL**, en texto o binario, el formato que sale de cualquier programa de CAD y que leen las impresoras 3D. La pieza entra como una **malla**: un objeto del plano con sus triángulos. En **planta** es la pieza misma: se ve en la **vista 3D** a su cota y se mide (volumen y superficie). El **alzado**, el **lateral** y la **isométrica** la dibujan con las **aristas ocultas quitadas**, como líneas, para las láminas. **Exportar STL** hace lo contrario: escribe lo elegido (o todo el plano) en STL binario, en milímetros.",
            },
            {
              type: "img",
              src: shot("cad-stl"),
              alt: "Una pieza en STL en cuatro vistas: planta, alzado, lateral e isométrica, con el panel de la malla",
              caption: "Un soporte importado en planta, alzado, lateral e isométrica, en un plano en milímetros. El panel da la vista, los triángulos, el tamaño y el volumen de la malla elegida.",
            },
            {
              type: "table",
              head: ["Dato", "Qué es"],
              rows: [
                ["**Vista**", "Planta (y 3D), alzado, lateral o isométrica. Solo la planta va a la vista 3D; las otras vistas son dibujo, aunque guardan la pieza y también miden."],
                ["**Triángulos**", "Los de la malla, tal como vienen en el STL (hasta 2 millones)."],
                ["**Tamaño**", "Largo × ancho × alto de la pieza, en las unidades del plano."],
                ["**Volumen**", "El de la pieza si la malla está cerrada; si tiene agujeros, la app dice **abierta (sin volumen)**."],
              ],
            },
            {
              type: "ul",
              items: [
                "**Unidades**: un STL no las dice; la app lo lee en **milímetros**, salvo que se pida centímetros, metros, pulgadas o pies. **Archivo → Abrir** un `.stl` hace un plano nuevo en milímetros con la pieza en planta; **Importar STL** la pone a la derecha de lo que ya hay.",
                "**Editar**: mover, girar, escalar y hacer simetría valen con las mallas (la simetría da la vuelta a los triángulos para que sigan mirando hacia fuera).",
                "**Medir**: una partida vinculada a una malla mide su **volumen** (m³) o su **superficie** (m²), y con un factor, lo que se quiera: los kilos de filamento de una pieza impresa, por ejemplo.",
                "**Láminas**: en los planos en milímetros, las escalas empiezan en 1:1, 1:2 y 1:5, el cajetín dice **Milímetros** y la barra de escala va en mm.",
                "**DXF**: la malla en planta sale como caras `3DFACE` y las otras vistas, como líneas. **Exportar STL** escribe también los muros, los forjados y los demás objetos con altura, como los ve la vista 3D.",
                "Por la **API**, `GET /plans/{n}/stl` lista las mallas (vista, triángulos, tamaño, superficie y volumen); `POST /plans/{n}/stl` importa un STL (`path`, `data` en base64 o `text`) con sus `views` (`top`, `front`, `side`, `iso`), `units`, `at`, `gap`, `keep_position`, `layer`, `name` y `color`, y con un índice nuevo y `plan_name` hace el plano; `POST /plans/{n}/stl/export` lo escribe, y `POST /export` acepta `stl`. Para una IA, las herramientas MCP `import_stl` y `export_stl`.",
              ],
            },
            {
              type: "note",
              text: "Las aristas que se ven salen de los bordes, del contorno de la pieza y de los pliegues de más de 25°; las caras curvas hechas de muchos triángulos se dibujan lisas. En bim30.com hay un brazo robótico para imprimir en 3D hecho entero por la API: sus piezas en STL, nueve láminas, el presupuesto con el filamento medido desde el modelo y la programación.",
            },
          ],
        },
        {
          id: "plano-sig",
          title: "SIG: el plano sobre un mapa, con datos en cada objeto",
          blocks: [
            {
              type: "p",
              text: "La pestaña **SIG** pone el plano sobre la Tierra. **Ubicar** le da al origen del plano (0, 0) una **latitud** y una **longitud** (y, si hace falta, un giro): desde ese momento cada punto del plano tiene sus coordenadas geográficas y debajo del dibujo se ve un **mapa de fondo**. Cada objeto puede llevar **datos**, pares **clave = valor** (`elemento = farola; potencia = 150; actuacion = sustituir`), que sirven para colorear, rotular, medir y exportar.",
            },
            {
              type: "img",
              src: shot("cad-gis"),
              alt: "Una plaza sobre OpenStreetMap con sus farolas, árboles, bancos y papeleras de un color por elemento",
              caption: "La plaza de Olavide (Madrid) sobre OpenStreetMap: los puntos se colorean por su elemento, con leyenda y norte. El panel da la latitud y la longitud del punto elegido y sus datos.",
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Ubicar**", "La latitud y la longitud del origen del plano, y su giro en grados (el norte del plano respecto al norte verdadero). Vacío, el plano deja de estar ubicado."],
                ["**Mapa de fondo**", "Ninguno, **OpenStreetMap**, **satélite**, **topográfico** (OpenTopoMap) o la dirección de un servidor de teselas con `{z}`, `{x}` e `{y}` (también `file://` para teselas en el disco)."],
                ["**Opacidad**", "Lo que se ve el mapa, de 0 a 100 %: más baja, el dibujo destaca más."],
                ["**Punto con datos**", "Un punto donde se pinche; la app pide sus datos a continuación."],
                ["**Datos**", "Los datos de lo elegido, en una línea `clave = valor; clave = valor`. Una clave sin valor se borra."],
                ["**Colorear por un dato**", "Los puntos y las áreas cerradas toman el color de un dato: si son números, en **5 intervalos iguales** de claro a oscuro; si son textos, un color por valor (los 9 más frecuentes; los demás, en gris). La leyenda sale arriba a la izquierda."],
                ["**Rótulos**", "Cada objeto lleva escrito el valor de un dato al lado (su código, por ejemplo)."],
                ["**Importar GeoJSON o CSV**", "Puntos, líneas y polígonos de un GeoJSON, o puntos de un CSV con columnas de latitud y longitud (separado por comas, punto y coma o tabuladores), con todas sus propiedades como datos, en la capa **SIG**. Si el plano no estaba ubicado, se ubica en la esquina suroeste de lo importado."],
                ["**Exportar GeoJSON**", "Lo elegido (o todo el plano) en latitud y longitud, con sus datos como propiedades: se abre en QGIS, en geojson.io o en cualquier programa de mapas."],
              ],
            },
            {
              type: "ul",
              items: [
                "**Las teselas** se descargan en segundo plano y se guardan en la caché del usuario, así que el mapa se ve aunque luego no haya red. Con la variable `DMS_GIS_OFFLINE` la app no descarga nada; con `DMS_GIS_CACHE`, guarda las teselas en otra carpeta.",
                "**La medición por datos**: en la API, una medición desde el plano acepta un filtro `data` (`{\"actuacion\": \"sustituir\"}`): la partida mide solo los objetos con esos datos. Así, una partida cuenta las farolas que se sustituyen y otra las nuevas, del mismo plano.",
                "**Las láminas** llevan el mapa a 90 ppp en toda la zona del dibujo, los rellenos y los puntos con su color, los rótulos, la **leyenda**, el **norte** (girado si el plano lo está) y la **atribución** del mapa. En el PDF, el mapa va comprimido y, si varias láminas tienen el mismo, se guarda una sola vez.",
                "**La medida es la del plano**: la app usa una proyección local (Mercator con su escala en la latitud del origen), así que las distancias y las áreas del plano son las de verdad en el terreno, con un error de milímetros en un barrio y de pocos centímetros en varios kilómetros.",
                "Por la **API**, `GET /plans/{n}/gis` da la ubicación, el mapa, las claves de los datos y la leyenda; `PUT /plans/{n}/gis` los cambia (`lat`, `lon`, `rotation`, `base`, `opacity`, `color_by`, `label_by`); `POST /plans/{n}/gis/points` añade puntos (`points` con `lat`, `lon` y `data`), un `geojson` o un `csv`; `GET /plans/{n}/gis/geojson` exporta, y `POST /export` acepta `geojson`. Para una IA, las herramientas MCP `get_gis`, `set_gis` y `add_gis_points`.",
              ],
            },
            {
              type: "note",
              text: "Los mapas de OpenStreetMap y OpenTopoMap tienen sus propias condiciones de uso: la app los pide de pocos en pocos, guarda lo descargado y pone su atribución en la pantalla y en las láminas. En bim30.com hay un ejemplo hecho entero por la API: la renovación del alumbrado y el arbolado de un barrio de Madrid, con sus calles de OpenStreetMap, ocho láminas sobre el mapa y el presupuesto medido por datos.",
            },
          ],
        },
        {
          id: "plano-3d",
          title: "La vista 3D",
          blocks: [
            {
              type: "p",
              text: "**Vista 3D** (en las pestañas **Plano** y **Arquitectura**, o la orden `3D`) enseña el plano en tres dimensiones: los **muros** con su altura y sus huecos (mochetas, dinteles y alféizares), las **puertas** con su hoja, las **ventanas** con su vidrio, y los demás objetos con altura (forjados, zapatas, vaciados) a su **cota**, con el color de su capa o de su **material**. Lo que no tiene altura queda como líneas en el suelo. Los contornos curvos (un círculo, una elipse, el casco de un barco dibujado como polilínea de muchos puntos) se ven **lisos**: entre dos tramos que giran poco no se dibuja arista vertical.",
            },
            {
              type: "img",
              src: shot("cad-3d"),
              alt: "La planta tipo del ejemplo en 3D: las fachadas con las ventanas de sus cuatro plantas sobre el vaciado del sótano",
              caption: "El ejemplo en 3D: las fachadas con sus ventanas, el forjado y, debajo, el vaciado del sótano y las zapatas. La fachada de la partida elegida sale resaltada.",
            },
            {
              type: "table",
              head: ["Con el ratón", "Qué hace"],
              rows: [["Arrastrar", "Girar alrededor del modelo."], ["⇧ + arrastrar, el botón central o espacio + arrastrar", "Desplazar la vista."], ["Rueda", "Acercar y alejar."], ["Clic", "Elegir el objeto (con ⇧, añadirlo o quitarlo): se puede vincular a la partida como en planta."], ["**Encajar** (`Z`)", "Ver todo el modelo."]],
            },
            {
              type: "p",
              text: "**Corte a 1,5 m** corta el edificio a esa altura, como un plano de planta, para ver por dentro las habitaciones, los tabiques y las puertas; lo cortado sale en gris oscuro. Vuelva a pulsarlo para ver el edificio entero.",
            },
            {
              type: "img",
              src: shot("cad-3d-cut"),
              alt: "El ejemplo cortado a 1,5 m: las viviendas, el núcleo, los tabiques y las puertas",
              caption: "Cortado a 1,5 m: las cuatro viviendas, el núcleo y las puertas de entrada.",
            },
            {
              type: "note",
              text: "La vista 3D sale del mismo plano: al cambiar un muro, una puerta o una capa en planta, cambia en 3D. Para dibujar se vuelve a la planta con `2D`, con **Vista 3D** otra vez o con cualquier orden de dibujo.",
            },
            {
              type: "p",
              text: "Cada objeto se levanta desde su **cota de base** hasta su **altura**, así que una casa de varias plantas se monta en un solo plano: los muros y las losas de cada planta a su cota, los machones desde el cauce y las terrazas en voladizo. En la imagen para el render (la que da también `POST /api/v1/render`) lo que queda por debajo de la cota 0 no se ve, como la excavación o las zapatas; si el plano tiene **terreno** (pestaña **Tierras**), se ve todo y lo enterrado lo tapa el propio terreno, de modo que salen un cauce, una poza o un sótano en ladera. La obra de ejemplo de la casa sobre la cascada se ha hecho así.",
            },
          ],
        },
        {
          id: "plano-render",
          title: "Materiales y render con IA",
          blocks: [
            {
              type: "p",
              text: "Cada objeto puede llevar un **material**: ladrillo, bloque de hormigón, hormigón, piedra, baldosa, madera, césped, vidrio, enlucido, teja o **panel metálico** (panel sándwich o chapa, en bandas de 1 m). Elija los objetos y pulse **Material** (o escriba `MAT ladrillo`; `MAT -` lo quita). En la vista 3D se ven con su color y sus juntas (las hiladas del ladrillo, las piezas del bloque, las tablas de la madera), y a la derecha sale el material de lo elegido. Se guarda con la obra, se deshace y va en el JSON (`\"mt\": \"brick\"`).",
            },
            {
              type: "p",
              text: "Un **tejado** se dibuja en planta como una polilínea cerrada (el contorno del alero) con su **pendiente**: elíjala y escriba `PEND 25` (grados; `PEND 0` la quita). En la vista 3D se levanta a **cuatro aguas**: en un rectángulo, dos faldones y dos limas con la cumbrera a lo largo del lado largo; en otra forma, una pirámide. Con la pendiente en negativo (`PEND -6`, `\"pt\": -6`) es **a dos aguas**: la cumbrera va de punta a punta del lado largo y los extremos quedan como piñones verticales, como en una nave. Con el material **teja**, las hiladas van paralelas al alero. Al medir su superficie se cuenta en **verdadera magnitud** (la planta entre el coseno de la pendiente), y el render con IA sabe que son tejados inclinados. En el JSON es `\"pt\": 25`.",
            },
            {
              type: "img",
              src: shot("cad-mat"),
              alt: "Una fachada de ladrillo elegida en la vista 3D, con su material a la derecha",
              caption: "Las fachadas del ejemplo, de ladrillo; los tabiques, enlucidos; el núcleo, de bloque, y la estructura, de hormigón.",
            },
            {
              type: "p",
              text: "**Render con IA** convierte la vista 3D en una **foto realista** del edificio, con **Google Gemini** o con **OpenAI**. Ponga la vista como quiera la foto (girar, acercar), pulse el botón y elija:",
            },
            {
              type: "table",
              head: ["Campo", "Qué es"],
              rows: [
                ["**Servicio**", "Google Gemini (modelo `gemini-2.5-flash-image`) u OpenAI (`gpt-image-2`; si su cuenta no lo tiene, prueba los anteriores)."],
                ["**Clave API**", "La de ese servicio (aistudio.google.com o platform.openai.com). Se guarda en el Llavero del sistema, una por servicio; déjela vacía si ya está guardada."],
                ["**Modelo**", "Vacío: el de siempre. Escriba otro si su cuenta tiene uno más nuevo."],
                ["**Luz**", "Día soleado, atardecer, nublado o noche con las luces encendidas."],
                ["**Jardín**, **coche**, **personas**", "Lo que se añade alrededor."],
                ["**Algo más**", "Una indicación libre (por ejemplo «con una piscina pequeña»)."],
              ],
            },
            {
              type: "p",
              text: "La app manda la vista 3D a 1536 × 1024 píxeles, sin resaltar nada y sin lo enterrado (vaciados y zapatas), junto con una descripción que pide **la misma geometría, los mismos huecos y el mismo encuadre** y que nombra los materiales de cada elemento. Tarda entre medio minuto y dos minutos; mientras, se puede seguir trabajando.",
            },
            {
              type: "img",
              src: shot("cad-render-view"),
              alt: "La imagen de la vista 3D que se manda al servicio de render",
              caption: "Lo que se manda: el edificio con sus materiales y sus ventanas, sobre el cielo. El servicio lo devuelve convertido en foto.",
            },
            {
              type: "p",
              text: "La foto se guarda **junto a la obra** (`<obra> - render 1.png`, `render 2`…), se añade a las **fotos de la partida elegida** (o de la obra, si no hay ninguna) y se abre en su pestaña, donde se puede recortar, anotar o exportar. Con deshacer se quita de las fotos.",
            },
            {
              type: "note",
              text: "El render lo hace el servicio elegido con su clave: cada imagen se cobra en su cuenta de ese servicio. La vista 3D y su descripción salen del equipo solo al pulsar **Render con IA**.",
            },
          ],
        },
        {
          id: "plano-medir",
          title: "Medir las partidas desde el plano",
          blocks: [
            {
              type: "p",
              text: "Elija la partida en el árbol, los objetos en el plano y pulse **Vincular a la partida**: se añade una **línea de medición** con lo que miden, según la unidad de la partida:",
            },
            {
              type: "table",
              head: ["Unidad de la partida", "Lo que se mide"],
              rows: [
                ["m", "La **longitud** (líneas, polilíneas, arcos, perímetros)."],
                ["m²", "El **área** de las formas cerradas; si son muros o líneas con altura (fachadas), la **superficie de una cara**: largo por altura, sin las puertas y ventanas de los muros."],
                ["m³", "El **volumen**: el área por la altura (en los muros, sin sus huecos)."],
                ["ud", "Cuántos objetos hay; si la partida es de **puertas** o de **ventanas** y lo elegido son muros, cuántas puertas o ventanas tienen."],
              ],
            },
            {
              type: "p",
              text: "La línea queda **vinculada**: al mover, estirar, escalar o borrar esos objetos, la medición y el importe de la partida se ponen al día solos (y con deshacer vuelven). Los vínculos se guardan con la obra.",
            },
            {
              type: "note",
              text: "La altura de los objetos (para la superficie de las caras y el volumen) es la de los muros, o viene del DXF (el grosor de cada objeto) o del JSON (`hz`).",
            },
            {
              type: "img",
              src: shot("cad-viewer"),
              alt: "El presupuesto con el plano a la derecha y las zapatas de la partida resaltadas",
              caption: "El visor del panel de la derecha es el plano: aquí, las zapatas de la partida 02.001.",
            },
            {
              type: "p",
              text: "En la vista del presupuesto, el **Visor BIM** de la derecha enseña el plano de la obra con los objetos de la partida elegida resaltados y, abajo, sus identificadores. Un **doble clic** abre el plano en su pestaña.",
            },
          ],
        },
        {
          id: "plano-ejemplo",
          title: "Ejemplo: medir un tabique desde el plano",
          blocks: [
            {
              type: "p",
              text: "Un tabique de 5 m de largo y 2,70 m de alto con una puerta, medido en una partida en **m²**. Empiece con un plano vacío (**Nuevo plano**) y la partida del tabique en el árbol (si no la tiene, créela con la unidad `m2`).",
            },
            {
              type: "ol",
              items: ["En la pestaña **Arquitectura**, pulse **Muro** (o escriba `MU` e Intro).", "Antes del primer punto, escriba `0.1` e Intro para un espesor de 10 cm; luego `H` e Intro y `2.7` e Intro para la altura.", "Escriba `0,0` e Intro para el primer punto, `@5,0` e Intro para el segundo, e Intro otra vez para terminar: queda un muro de 5 m.", "Pulse **Puerta** y haga clic sobre el muro, del lado al que debe abrir: queda una puerta de 0,825 × 2,03 m.", "Elija la partida del tabique en el árbol, haga clic en el muro y pulse **Vincular a la partida**. La línea de medición dice **11,83 m²**: 5 × 2,70 = 13,50 m² menos el hueco de la puerta (1,67 m²).", "Pulse **Ventana** y haga clic en otro punto del muro: la medición baja sola a **10,39 m²** (la ventana de 1,20 × 1,20 m se descuenta).", "Deshaga (`U` o el botón de deshacer): la ventana desaparece y la medición vuelve a 11,83 m²."],
            },
            {
              type: "p",
              text: "Lo mismo vale para cualquier objeto: una polilínea cerrada mide su área en m², una línea su longitud en m, y una partida en unidades de **puertas** o **ventanas** cuenta los huecos de los muros elegidos.",
            },
          ],
        },
        {
          id: "plano-laminas",
          title: "Láminas PDF: los planos para imprimir",
          blocks: [
            {
              type: "p",
              text: "**Láminas PDF**, en la pestaña **Plano**, convierte los planos de la obra en láminas **A3 apaisadas**, una por plano, en un solo PDF: el dibujo a escala, un **cajetín** con el nombre de la obra, el del plano, la escala, el número de lámina (`01/10`), la fecha y las unidades, y una **barra de escala**. Los muros salen rellenos de gris con sus caras, puertas y ventanas; los textos y las cotas, con el color de su capa (el blanco y el amarillo pasan a negro para que se vean en papel).",
            },
            {
              type: "img",
              src: shot("laminas"),
              alt: "Lámina A3 de la planta baja de la casa de ejemplo, con cotas, recintos, cajetín y barra de escala",
              caption: "La planta baja de la obra de ejemplo, a 1:75. La escala se elige sola: la mayor de las normales (1:20, 1:25, 1:50, 1:75, 1:100…) con la que el plano cabe con aire alrededor.",
            },
            {
              type: "ul",
              items: [
                "El PDF lleva todos los planos de la obra, en su orden; el plano **Modelo 3D** (o cualquier otro) se puede dejar fuera desde la API.",
                "Las láminas son vectoriales: se amplían sin perder calidad y el texto se puede buscar.",
                "Desde la API, `POST /api/v1/export` con `\"format\": \"plans-pdf\"` hace el mismo PDF (con `plans` para elegir los planos y `scale` para fijar la escala) y `\"format\": \"plan-png\"` saca una lámina en PNG (con `dpi` y `number`; con `item`, los objetos que miden esa partida salen en naranja). Si la carpeta de destino no existe, se crea.",
                "En la web hay una **obra de ejemplo** entera con sus diez láminas, la vista 3D, el presupuesto, la programación y los documentos, para descargar: [Obras de ejemplo](/ejemplos/casa-mediterranea).",
              ],
            },
          ],
        },
        {
          id: "plano-archivos",
          title: "DXF, DWG y JSON",
          blocks: [
            {
              type: "ul",
              items: [
                "**DXF**: lee líneas, polilíneas (con arcos), círculos, arcos, elipses, splines, textos, cotas, puntos, sólidos y los bloques insertados (también en matriz), con sus capas, colores y unidades. Al exportar, cada objeto lleva su elemento BIM, que vuelve al leerlo; los muros salen dibujados (sus caras, jambas, puertas y ventanas) con su altura.",
                "**DWG**: es un formato cerrado; para abrirlo hace falta un conversor gratuito instalado, **ODA File Converter** (opendesign.com) o **LibreDWG**. Si no hay ninguno, la app dice qué instalar. También puede guardarse como DXF desde el programa de CAD.",
                "**JSON**: el formato del CAD de ERPSqlite, con sus capas y sus objetos (también los muros, con su espesor y sus huecos) o con operaciones.",
              ],
            },
          ],
        },
        {
          id: "plano-json",
          title: "Dibujar con JSON (y con una IA)",
          blocks: [
            {
              type: "p",
              text: "**Dibujar con JSON** abre un editor con un ejemplo. El JSON lleva un mensaje y una lista de **operaciones** que se hacen en orden: `layer` (crear una capa), `current_layer`, `add` (dibujar objetos), `move`, `copy`, `rotate`, `scale`, `mirror`, `set` (cambiar capa, color, elemento BIM, texto, altura o material) y `delete`. Las medidas van en metros y los ángulos en grados.",
            },
            {
              type: "code",
              code: "{\"message\": \"Una habitación\", \"ops\": [\n  {\"op\": \"layer\", \"name\": \"Tabiques\", \"color\": 8},\n  {\"op\": \"add\", \"entities\": [\n    {\"t\": \"wall\", \"p\": [[0,0],[6,0],[6,4],[0,4]], \"cl\": true, \"hz\": 2.7,\n     \"xd\": {\"th\": 0.2, \"ops\": [\n       {\"k\": \"door\", \"at\": 1, \"w\": 0.825, \"h\": 2.03},\n       {\"k\": \"window\", \"at\": 15, \"w\": 1.2, \"h\": 1.2, \"sill\": 0.9}]}},\n    {\"t\": \"dim\", \"p\": [[0,0],[6,0],[3,-0.8]]}\n  ]}\n]}",
            },
            {
              type: "p",
              text: "Un muro (`wall`) lleva los puntos de su eje y, en `xd`, su espesor (`th`) y sus huecos (`ops`): `k` es `door` o `window`, `at` la distancia de su centro al primer punto del eje, `w` y `h` su ancho y alto y `sill` el antepecho; `sd: -1` abre la puerta al otro lado y `hg: \"e\"` pone la bisagra al final.",
            },
            {
              type: "p",
              text: "**Copiar las instrucciones para la IA** copia la descripción del formato: péguela en su IA junto con lo que quiere dibujar («un local de 8 × 5 m con dos puertas») y pegue su respuesta en el editor. Lo dibujado queda elegido, listo para moverlo o vincularlo a una partida.",
            },
            {
              type: "img",
              src: shot("cad-json"),
              alt: "Una habitación dibujada desde el JSON de ejemplo",
              caption: "El JSON de ejemplo, dibujado: los muros con sus puertas y su ventana, una cota y un texto.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 4
    {
      slug: "recursos",
      title: "Recursos, banco de precios y márgenes",
      summary: "Añadir materiales, mano de obra, equipos y subcontratos, cambiar precios en toda la obra y fijar márgenes.",
      sections: [
        {
          id: "anadir",
          title: "Añadir recursos a una partida",
          blocks: [
            {
              type: "p",
              text: "Dentro de una partida, la pestaña **Recursos y precios** añade un **Material**, **Mano de obra**, un **Equipo**, un **Subcontrato** o **Medios aux. %**. **Del banco de precios** abre la lista de los recursos que ya tiene la obra para añadir uno sin repetirlo.",
            },
          ],
        },
        {
          id: "banco",
          title: "El banco de precios",
          blocks: [
            {
              type: "p",
              text: "**Banco de precios** (en la cinta o en **Ver**) lista todos los recursos de la obra, filtrados por **Todos**, **Materiales**, **Mano de obra**, **Equipos**, **Subcontratos** u **Otros**, con en cuántas partidas se usan, la cantidad en obra y el importe en obra. Cambie un precio aquí y cambia en todas las partidas que lo usan.",
            },
            {
              type: "img",
              src: shot("bank"),
              alt: "El banco de precios",
              caption: "El banco de precios: un precio cambiado aquí cambia en toda la obra.",
            },
            {
              type: "p",
              text: "**Ajustar precios** sube o baja un porcentaje a la vez los precios de un tipo de recurso (por ejemplo, todos los materiales un 3 %).",
            },
          ],
        },
        {
          id: "datos",
          title: "Datos de la obra y márgenes",
          blocks: [
            {
              type: "p",
              text: "**Datos de la obra** (en **Vista** o en **Ver › Datos de la obra…**) guarda el nombre, el propietario, la moneda, el **margen por defecto**, los **costes indirectos**, los **gastos generales**, el **beneficio industrial** y el **IVA**. La casilla **Aplicar este margen a todas las partidas** quita los márgenes propios de cada partida. Aquí también se elige el **Tipo de cálculo** (Estándar o APU) y los porcentajes del AIU (ver el capítulo del APU).",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ base de precios
    {
      slug: "base-de-precios",
      title: "La base de precios",
      summary: "Abrir una obra o un BC3 como base de conceptos, ver la ficha de cada partida con su mano de obra y su descompuesto, y copiar capítulos, partidas y recursos al presupuesto.",
      sections: [
        {
          id: "base-que-es",
          title: "Qué es",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Base de precios** abre aparte una obra (`.b30`), un **BC3** o un Excel para usarlo como **base de conceptos**: no se abre como presupuesto, se consulta y se copia de ella. Sus capítulos, sus partidas (con todo su descompuesto) y sus recursos pasan al presupuesto abierto con un clic. Funciona también sin ningún presupuesto abierto: al copiar, se crea uno nuevo.",
            },
            {
              type: "img",
              src: shot("pdb"),
              alt: "La pestaña Base de precios con una partida elegida",
              caption: "La base del ejemplo: a la izquierda el árbol con su buscador; a la derecha la ficha de la partida (código, precio por unidad, mano de obra y rendimiento por jornada) y su descompuesto por grupos.",
            },
            {
              type: "note",
              text: "No es lo mismo que el **banco de precios** (capítulo anterior): el banco lista los recursos de la obra que tiene abierta; la base de precios trae conceptos de otros archivos.",
            },
          ],
        },
        {
          id: "base-abrir",
          title: "Abrir una base",
          blocks: [
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Abrir base**", "Elige una obra `.b30`, un BC3 o un Excel y lo abre como base. También se puede arrastrar el archivo al árbol de la izquierda."],
                ["**La obra abierta**", "Usa como base una copia de la obra que está editando (por ejemplo, para repetir partidas en otro presupuesto)."],
                ["**Base del ejemplo**", "Abre la del Edificio Las Acacias para probar: 12 partidas y 27 recursos."],
                ["**Copiar al presupuesto**", "Copia lo elegido en el árbol (también el botón azul de la ficha o un doble clic en la partida)."],
                ["**Cerrar base**", "Quita la base elegida de la lista."],
              ],
            },
            {
              type: "p",
              text: "Puede tener varias bases abiertas a la vez: cada una es una rama del árbol, con cuántas partidas tiene. Las que vienen de un archivo se vuelven a abrir solas la próxima vez que entre en la pestaña. El buscador filtra por código o por descripción en todas las bases a la vez y deja los capítulos que llevan a lo encontrado.",
            },
          ],
        },
        {
          id: "base-ficha",
          title: "La ficha de una partida",
          blocks: [
            {
              type: "p",
              text: "Al elegir una partida, la ficha enseña dónde está (la base y sus capítulos), el **código**, su naturaleza, la descripción, el texto largo si lo tiene y el **precio por unidad**. Debajo van unas cajas con datos que se calculan del descompuesto:",
            },
            {
              type: "table",
              head: ["Caja", "Cómo se calcula"],
              rows: [
                ["**Mano de obra**", "Las horas de mano de obra por unidad de la partida (la suma de sus recursos de mano de obra medidos en horas). En el ejemplo, 0,800 h/m3."],
                ["**El oficio principal**", "La mano de obra con más horas y lo que hace en una jornada de 8 horas: 8 ÷ horas por unidad. Con 0,400 h/m3, 20,00 m3/jornada."],
                ["**Recursos**", "Cuántas líneas tiene el descompuesto."],
              ],
            },
            {
              type: "p",
              text: "La tabla de abajo es el **descompuesto por grupos** (mano de obra, equipo y herramienta, materiales, subcontratos, otros), cada línea con su código, unidad, descripción, rendimiento, precio e importe, el subtotal de cada grupo y el **coste directo**. Si elige un capítulo, la ficha dice cuántos capítulos, partidas y recursos tiene y la tabla lista sus líneas con su cantidad, precio e importe: un doble clic en una línea la abre.",
            },
          ],
        },
        {
          id: "base-copiar",
          title: "Copiar al presupuesto",
          blocks: [
            {
              type: "table",
              head: ["Lo que copia", "Adónde va"],
              rows: [
                ["Un **capítulo**", "Al capítulo que se ve en el presupuesto, con todo lo de dentro (sus partidas con sus mediciones y su descompuesto)."],
                ["Una **partida**", "Al capítulo que se ve, con su descompuesto y su texto, con **cantidad 1** y sin las mediciones de la otra obra: luego escriba las suyas."],
                ["Un **recurso**", "A la partida elegida en el presupuesto, con su rendimiento. Si no hay ninguna partida elegida, la app lo dice."],
              ],
            },
            {
              type: "p",
              text: "Los recursos que ya están en el presupuesto con el mismo código y el mismo precio se usan, no se repiten; si el código existe con otro contenido, lo copiado entra con otro código (por ejemplo, `MO001_2`) para no cambiar lo que ya tenía. La barra de estado dice en qué obra se copia y, después de copiar, cuántos conceptos nuevos entraron. **Deshacer** (⌘Z / Ctrl+Z) quita la copia.",
            },
          ],
        },
        {
          id: "base-al-lado",
          title: "La base al lado del presupuesto (arrastrar)",
          blocks: [
            {
              type: "p",
              text: "**Base al lado** (en las pestañas **Inicio**, **Presupuesto**, **Base de precios** y **Vista**), o un clic en la franja **Base de precios** del borde derecho (debajo de la del visor BIM cuando está plegado, o a su derecha cuando está abierto), pone la base de precios a la derecha del presupuesto, de arriba abajo, en lugar del visor: su árbol con el buscador y, debajo, la ficha estrecha de lo elegido (precio por unidad, mano de obra y rendimiento por jornada). Se oculta con el mismo botón o con el icono de su título, y la app recuerda si la dejó abierta.",
            },
            {
              type: "img",
              src: shot("pdb-side"),
              alt: "El presupuesto con la base de precios a la derecha y un capítulo marcado al arrastrar",
              caption: "Arrastrando la zapata 02.001 desde la base: el capítulo «Instalaciones» del árbol queda marcado como destino.",
            },
            {
              type: "table",
              head: ["Suéltela sobre…", "Qué pasa"],
              rows: [
                ["Un **capítulo** (o la obra) del árbol", "La partida o el capítulo arrastrado entra al final de ese capítulo, con una unidad."],
                ["Una **partida** del árbol", "La partida arrastrada entra justo detrás, en el mismo capítulo. Un recurso arrastrado entra dentro de esa partida."],
                ["La **tabla** de partidas", "Entra en el capítulo que se ve (un recurso, en la partida en la que ha entrado)."],
              ],
            },
            {
              type: "p",
              text: "Mientras arrastra, el nodo de destino se marca en azul y la barra de estado dice dónde soltar. Al soltar, el capítulo de destino queda elegido con la línea nueva; **Deshacer** la quita. El botón **Copiar** de la ficha hace lo mismo sin arrastrar, en el capítulo que se ve.",
            },
          ],
        },
        {
          id: "base-ejemplo",
          title: "Ejemplo: una zapata desde la base del ejemplo",
          blocks: [
            {
              type: "ol",
              items: [
                "Cree un **presupuesto nuevo** (o no abra ninguno: se crea al copiar).",
                "En la pestaña **Base de precios**, pulse **Base del ejemplo**.",
                "Escriba **zapata** en el buscador y elija **02.001 Zapata de hormigón armado HA-25**: 168,46 €/m3, 0,800 h/m3 de mano de obra y 20,00 m3 por jornada del oficial de 1ª.",
                "Pulse **Copiar al presupuesto**: la partida entra con sus seis recursos (dos de mano de obra, el camión bomba, el hormigón, el acero y los medios auxiliares).",
                "Vuelva a la pestaña **Presupuesto** y escriba su medición: el importe sale de su precio por la cantidad.",
              ],
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ APU
    {
      slug: "apu",
      title: "APU: análisis de precios unitarios",
      summary: "El cálculo APU con rendimiento y cuadrilla, la herramienta menor, el AIU y los informes en formato estándar (PDF y Excel).",
      sections: [
        {
          id: "estandar-o-apu",
          title: "Estándar o APU",
          blocks: [
            {
              type: "p",
              text: "Cada presupuesto se calcula de una de dos formas. El cálculo **Estándar** suma la ejecución material y le añade los **gastos generales**, el **beneficio industrial** y el **IVA**. El cálculo **APU** (análisis de precios unitarios) parte del **costo directo** de cada partida, con sus recursos agrupados en materiales, mano de obra, equipo y herramienta, subcontratos y transporte, y otros, y le añade el **AIU**: **administración**, **imprevistos** y **utilidad**.",
            },
            {
              type: "p",
              text: "El tipo de cálculo se cambia con el botón **Cálculo APU** de la pestaña **Presupuesto** (o en **Informes › Cálculo APU**), y también en **Datos de la obra › Tipo de cálculo**. Se guarda con la obra en SQLite y se puede deshacer.",
            },
            {
              type: "img",
              src: shot("apu-summary"),
              alt: "El resumen de la obra con el cálculo APU",
              caption: "El resumen con el cálculo APU: costo directo, administración, imprevistos, utilidad, subtotal, IVA sobre la utilidad y total.",
            },
          ],
        },
        {
          id: "rendimiento-cuadrilla",
          title: "Rendimiento y cuadrilla",
          blocks: [
            {
              type: "p",
              text: "En el APU, la mano de obra y los equipos se calculan con el **rendimiento** de la partida (cuántas unidades se hacen en una jornada) y la **cuadrilla** de cada línea (cuántas personas o máquinas trabajan en ella):",
            },
            {
              type: "code",
              code: "cantidad = cuadrilla × jornada ÷ rendimiento\n\n  oficial: 1 × 8 h ÷ 12 m3 = 0,6667 h por m3\n  peón:    2 × 8 h ÷ 12 m3 = 1,3333 h por m3\n  grúa:  0,5 × 8 h ÷ 12 m3 = 0,3333 h por m3",
            },
            {
              type: "ol",
              items: [
                "Entre en la partida y abra **Propiedades BIM** abajo: escriba el **Rendimiento (por jornada)**, por ejemplo `12`.",
                "En **Descomposición**, escriba la **Cuadrilla** de cada mano de obra o equipo. La **Cantidad** sale sola.",
                "Si cambia el rendimiento, cambian todas las cantidades que salen de una cuadrilla; las escritas a mano se quedan como están.",
              ],
            },
            {
              type: "img",
              src: shot("apu"),
              alt: "La descomposición de una partida en el cálculo APU",
              caption: "En el APU la descomposición va por grupos, con la cuadrilla, el subtotal de cada grupo, el costo directo y el precio unitario con el AIU.",
            },
            {
              type: "note",
              text: "La jornada son las horas por día de **Programación › Calendario** (8 h de entrada). Si el recurso se mide en horas (h, hh, hora), la cantidad sale en horas; si se mide en días o jornales, en jornadas.",
            },
            {
              type: "img",
              src: shot("apu-yield"),
              alt: "El rendimiento de la partida en sus propiedades",
              caption: "El rendimiento se escribe en las propiedades de la partida.",
            },
          ],
        },
        {
          id: "herramienta-menor",
          title: "Herramienta menor",
          blocks: [
            {
              type: "p",
              text: "**Herram. menor**, en la pestaña **Recursos y precios**, añade a la partida un porcentaje sobre su **mano de obra** (5 % de entrada; se cambia en la columna Cantidad). A diferencia de los medios auxiliares, que se calculan sobre todas las líneas anteriores, la herramienta menor solo cuenta la mano de obra, y en el APU va en el grupo de equipo y herramienta.",
            },
          ],
        },
        {
          id: "aiu",
          title: "El AIU y el IVA",
          blocks: [
            {
              type: "p",
              text: "Los porcentajes del AIU están en **Datos de la obra**: **APU: administración**, **APU: imprevistos** y **APU: utilidad** (10 %, 5 % y 5 % de entrada). La casilla **APU: el IVA solo sobre la utilidad** aplica el IVA a la utilidad, como se hace en los contratos de obra con AIU; sin marcar, el IVA va sobre todo el subtotal.",
            },
            {
              type: "table",
              head: ["Concepto", "Cálculo", "Ejemplo"],
              rows: [
                ["Costo directo", "La suma de las partidas", "6.140,00"],
                ["Administración (10 %)", "Costo directo × 10 %", "614,00"],
                ["Imprevistos (5 %)", "Costo directo × 5 %", "307,00"],
                ["Utilidad (5 %)", "Costo directo × 5 %", "307,00"],
                ["Subtotal", "Costo directo + AIU", "7.368,00"],
                ["IVA sobre la utilidad (19 %)", "Utilidad × 19 %", "58,33"],
                ["Total con IVA", "Subtotal + IVA", "7.426,33"],
              ],
            },
          ],
        },
        {
          id: "informes",
          title: "Informes en formato estándar",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Informes** (y el menú **Informes**) saca dos informes, cada uno en **PDF** para imprimir o en **Excel** para seguir trabajando:",
            },
            {
              type: "table",
              head: ["Informe", "Qué lleva"],
              rows: [
                ["**APU formato estándar**", "Cada partida con su rendimiento, sus recursos por grupos (código, descripción, unidad, cuadrilla, cantidad, precio y parcial), el subtotal de cada grupo, el costo directo, el AIU y el precio unitario."],
                ["**Presupuesto formato estándar**", "Los capítulos y sus partidas con ítem, descripción, unidad, cantidad, valor unitario y valor total, el total de cada capítulo y el cierre: costo directo y AIU en el APU, o ejecución material, gastos generales y beneficio en el estándar, con el IVA."],
              ],
            },
            {
              type: "img",
              src: shot("apu-report"),
              alt: "El informe APU formato estándar en PDF",
              caption: "APU formato estándar en PDF: el forjado con su rendimiento, sus grupos, el costo directo, el AIU y el precio unitario.",
            },
            {
              type: "img",
              src: shot("apu-budget"),
              alt: "El informe Presupuesto formato estándar en PDF",
              caption: "Presupuesto formato estándar en PDF, con el cierre del APU.",
            },
            {
              type: "note",
              text: "Los PDF usan las fuentes de cualquier lector de PDF, con la página A4, el título, la obra y la fecha arriba, y el número de página abajo. Los Excel llevan la fila de títulos fija y los números como números.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 5
    {
      slug: "copiar",
      title: "Varios presupuestos: copiar, pegar y comparar",
      summary: "Trabajar con varios presupuestos abiertos y pasar capítulos y partidas de uno a otro.",
      sections: [
        {
          id: "pestanas",
          title: "Varios presupuestos abiertos",
          blocks: [
            {
              type: "p",
              text: "Cada presupuesto abierto tiene su pestaña bajo la cinta. El **+** crea uno nuevo; la **×** lo cierra (si hay cambios sin guardar, lo pregunta).",
            },
          ],
        },
        {
          id: "copiar-pegar",
          title: "Copiar y pegar entre presupuestos",
          blocks: [
            {
              type: "ol",
              items: [
                "Marque las líneas (capítulos, partidas o recursos) y pulse **Copiar** (⌘C / Ctrl+C).",
                "Vaya a la pestaña del otro presupuesto, elija el capítulo (o entre en la partida, para recursos) y pulse **Pegar** (⌘V / Ctrl+V).",
              ],
            },
            {
              type: "p",
              text: "Se copian con todo lo que llevan dentro: subcapítulos, descompuestos, mediciones, enlaces BIM y textos. Si un código ya existe en el destino con otro contenido, el pegado recibe un código nuevo para no pisar nada.",
            },
            {
              type: "note",
              text: "La copia también va al portapapeles del sistema: se puede pegar en otra ventana de la app, incluso en otro equipo con la misma app. En un capítulo solo van capítulos y partidas; los recursos se pegan dentro de una partida.",
            },
          ],
        },
        {
          id: "pegar-bc3",
          title: "Pegar un BC3 de una base de precios",
          blocks: [
            {
              type: "p",
              text: "Las bases de precios de la web que ofrecen **Copiar BC3** (por ejemplo, la de bim20.com) copian la partida con su descompuesto en formato FIEBDC-3. Elija un capítulo en la app y pulse **Pegar** (⌘V / Ctrl+V): entra la partida con su mano de obra, sus equipos, sus materiales, sus medios auxiliares y su texto, con el precio de la base. Si se copia un BC3 entero, se pegan sus capítulos.",
            },
            {
              type: "note",
              text: "También vale para un BC3 abierto en un editor de texto: seleccione sus registros (~C, ~D, ~T…), cópielos y péguelos.",
            },
          ],
        },
        {
          id: "comparar",
          title: "Comparar presupuestos",
          blocks: [
            {
              type: "p",
              text: "**Comparar presupuestos** pone dos presupuestos lado a lado: el **origen** a la izquierda y el **destino** a la derecha. Marque capítulos o partidas del origen y arrástrelos al destino, o use **Copiar** para pasarlos al capítulo elegido del destino.",
            },
            {
              type: "img",
              src: shot("compare"),
              alt: "Comparar dos presupuestos",
              caption: "Dos presupuestos lado a lado: se arrastran capítulos y partidas completos, con sus mediciones y enlaces BIM.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 6
    {
      slug: "archivos",
      title: "Archivos: .b30, BC3, Excel y Plantilla 2000",
      summary: "Guardar y compartir la obra, e importar y exportar los formatos del sector.",
      sections: [
        {
          id: "sqlite",
          title: "La obra en su archivo .b30",
          blocks: [
            {
              type: "p",
              text: "**Guardar** escribe toda la obra en un archivo **.b30** (por ejemplo `Edificio.b30`): conceptos, descompuestos, mediciones, textos, enlaces BIM, márgenes y la programación de obra con su línea base y su seguimiento. Es un solo archivo, fácil de enviar o de dejar en una carpeta compartida; **Abrir** lo vuelve a cargar tal cual. Por dentro es una base de datos SQLite, así que se puede leer con cualquier herramienta de SQLite.",
            },
            {
              type: "p",
              text: "Al guardar una obra nueva, el diálogo propone `.b30` y, si escribe el nombre sin extensión, se la pone. **Abrir** muestra los `.b30` junto a los BC3 y Excel, y sigue abriendo los `.sqlite` y `.db` guardados con versiones anteriores (al guardarlos siguen con su nombre; **Guardar como** los pasa a `.b30`). En macOS, la app instalada se asocia a los `.b30`: un doble clic en el Finder abre el presupuesto en su pestaña.",
            },
          ],
        },
        {
          id: "formatos",
          title: "Formatos que lee y escribe",
          blocks: [
            {
              type: "table",
              head: ["Formato", "Importar", "Exportar", "Qué lleva"],
              rows: [
                ["**BC3 (FIEBDC-3)**", "Sí", "Sí (⌘E / Ctrl+E)", "Conceptos, descompuestos con rendimientos y porcentajes, mediciones, textos; juegos de caracteres 850, 437 y ANSI."],
                ["**Excel BIM30**", "Sí", "Sí", "Una hoja con Código, Nat, Ud, Resumen, CanPres, Pres, ImpPres, márgenes y venta, y las líneas de medición."],
                ["**Plantilla 2000**", "Sí", "Sí", "La tabla PARTIDA, NAT, UNIDAD, DESCRIPCIÓN, MEDICIÓN, PRECIO e IMPORTE, con fórmulas."],
                ["**XML de programación**", "Sí", "Sí", "Las tareas, duraciones, vínculos, restricciones, avance y línea base (capítulo 8)."],
              ],
            },
            {
              type: "p",
              text: "**Importar BC3/Excel** mete el archivo dentro del capítulo elegido; **Abrir** también abre un BC3 o un Excel como presupuesto nuevo. La app reconoce sola si un Excel es BIM30 o Plantilla 2000 por su fila de títulos.",
            },
            {
              type: "p",
              text: "También se abren bases de precios BC3 enteras, con decenas de miles de conceptos (recursos que cuelgan directamente de sus capítulos, como «Precios unitarios › Mano de obra»): el árbol muestra capítulos, partidas y recursos, y el banco de precios los lista todos.",
            },
          ],
        },
        {
          id: "plantilla-2000",
          title: "La Plantilla 2000",
          blocks: [
            {
              type: "p",
              text: "Es un Excel con una tabla de siete columnas. Los capítulos llevan el código terminado en `#`; la fila de cada partida lleva la NAT vacía y su PRECIO es la suma de los importes de su descompuesto; debajo van sus recursos:",
            },
            {
              type: "table",
              head: ["NAT", "Recurso"],
              rows: [
                ["MO", "Mano de obra"],
                ["MAT", "Material"],
                ["EQUIPO", "Equipo"],
                ["SUB", "Subcontrato"],
                ["%", "Medios auxiliares: MEDICIÓN es la base / 100 y PRECIO, el porcentaje"],
                ["PARTIDA", "Una partida usada dentro de otra"],
                ["OTROS", "Cualquier otro"],
              ],
            },
            {
              type: "p",
              text: "Al exportar, la app añade fuera de la tabla una columna **NIVEL** con la profundidad de cada capítulo, para que al volver a importar se recuperen los subcapítulos tal cual.",
            },
          ],
        },
        {
          id: "exactitud",
          title: "Los mismos totales que el original",
          blocks: [
            {
              type: "p",
              text: "Al importar un BC3 o un Excel, la app recalcula todo desde los recursos con el mismo redondeo que el archivo de origen, y el total coincide. Una obra que entra en BC3 y sale en Excel BIM30, Plantilla 2000, SQLite y otra vez BC3 conserva sus capítulos y su total.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 7
    {
      slug: "programacion",
      title: "Programación de obra",
      summary: "El diagrama de Gantt: duraciones por rendimiento, vínculos, camino crítico, restricciones y calendario.",
      sections: [
        {
          id: "gantt",
          title: "El diagrama de Gantt",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Programación** de la cinta (o **Ver › Programación (Gantt)**) cambia la tabla por la programación de obra: a la izquierda cada capítulo y partida con sus **Días**, **Comienzo**, **Fin**, **Predec.**, **% Físico** y **Holgura**; a la derecha, las barras sobre el calendario.",
            },
            {
              type: "img",
              src: shot("gantt"),
              alt: "La programación de obra con el diagrama de Gantt",
              caption: "Capítulos como barras resumen negras, tareas críticas en rojo, el avance dentro de cada barra, la línea base gris y la fecha de estado en azul.",
            },
            {
              type: "ul",
              items: [
                "**Arrastrar** una barra la mueve (queda la restricción «No comenzar antes del»); arrastrar su borde derecho cambia la duración.",
                "**⌘ / Ctrl + rueda** acerca y aleja; **Acercar** y **Alejar** hacen lo mismo desde la cinta.",
                "Los fines de semana y festivos se sombrean; arriba van los meses y los días o semanas según el zoom.",
                "Elegir una fila en el árbol la busca en el Gantt.",
              ],
            },
          ],
        },
        {
          id: "duracion",
          title: "Duración por rendimiento",
          blocks: [
            {
              type: "p",
              text: "Si no escribe la duración, la app la calcula con las horas del descompuesto: para cada recurso de mano de obra (o de equipo, si no hay mano de obra), **horas totales ÷ (horas por día × cuadrilla)**, redondeado hacia arriba, y se queda con el mayor. Por defecto, 8 horas al día y una cuadrilla de 2.",
            },
            {
              type: "code",
              code: "Forjado 02.002: 468 h de oficial ÷ (8 h/día × 2) = 29,25 → 30 días",
            },
            {
              type: "p",
              text: "Escriba otra duración en **Días** para fijarla. La pestaña **Ficha de la actividad** del panel de abajo explica de dónde sale cada valor y permite cambiar la cuadrilla de cada tarea.",
            },
          ],
        },
        {
          id: "vinculos",
          title: "Vínculos y desfases",
          blocks: [
            {
              type: "p",
              text: "En **Predec.** se escriben las predecesoras de cada tarea, separadas por comas: el código, el tipo de vínculo y un desfase opcional.",
            },
            {
              type: "table",
              head: ["Tipo", "Significa", "Ejemplo"],
              rows: [
                ["**FC**", "Fin a comienzo: empieza cuando termina la otra", "`02.001` o `02.001FC`"],
                ["**CC**", "Comienzo a comienzo", "`01.001CC+2`"],
                ["**FF**", "Fin a fin", "`03.01.002FF`"],
                ["**CF**", "Comienzo a fin", "`04.001CF`"],
              ],
            },
            {
              type: "p",
              text: "El desfase va en días laborables (`+2`), en días naturales (`+7dt`) o en porcentaje de la duración de la predecesora (`+50%`); con signo menos es un adelanto. Un capítulo como predecesora vale por todas sus partidas. **Encadenar en FC** une las partidas marcadas una tras otra. Si los vínculos forman un ciclo, la app lo rompe y avisa en la barra de estado para que revise las predecesoras.",
            },
          ],
        },
        {
          id: "critico",
          title: "Camino crítico y holguras",
          blocks: [
            {
              type: "p",
              text: "**Programar** calcula las fechas (pasada hacia delante y hacia atrás). La **holgura total** es lo que una tarea se puede retrasar sin retrasar la obra; las de holgura cero forman el **camino crítico**, que **Ruta crítica** pinta en rojo. **Solo críticas** oculta las demás.",
            },
          ],
        },
        {
          id: "restricciones",
          title: "Restricciones y fecha límite",
          blocks: [
            {
              type: "p",
              text: "En la **Ficha de la actividad** de cada tarea se elige su restricción con doble clic: **Lo antes posible**, **Lo más tarde posible**, **Debe comenzar el**, **Debe terminar el**, **No comenzar antes del**, **No comenzar después del**, **No terminar antes del** o **No terminar después del**, con su fecha.",
            },
            {
              type: "p",
              text: "La **fecha límite** no mueve la tarea: si se pasa, su holgura sale negativa y el Gantt marca la fecha con una flecha.",
            },
          ],
        },
        {
          id: "calendario",
          title: "El calendario",
          blocks: [
            {
              type: "p",
              text: "**Calendario** fija el comienzo de la obra, los días laborables (**Lunes a viernes**, **Lunes a sábado** o **Todos los días**), los festivos (fechas dd/mm/aaaa separadas por comas), las horas por día y la cuadrilla por defecto. Las duraciones y los desfases en días cuentan solo los laborables.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 8
    {
      slug: "seguimiento",
      title: "Seguimiento de la obra",
      summary: "Línea base, fecha de estado, avance, recursos y redistribución, curva S y valor ganado.",
      sections: [
        {
          id: "linea-base",
          title: "Línea base",
          blocks: [
            {
              type: "p",
              text: "**Guardar línea base** fotografía las fechas y el coste de cada tarea. Desde entonces, el Gantt dibuja la línea base como una barra gris bajo cada tarea, para ver lo que se ha movido. **Borrar línea base** la quita.",
            },
          ],
        },
        {
          id: "estado",
          title: "Fecha de estado y avance",
          blocks: [
            {
              type: "ul",
              items: [
                "**Fecha de estado**: el día al que se refiere el seguimiento (la línea azul discontinua). Con **Reprogramar lo pendiente después de ella**, el trabajo que falta de las tareas atrasadas se pasa después de esa fecha.",
                "**% Físico**: lo hecho de cada tarea; se escribe en la tabla o en la ficha. Una tarea empezada guarda su comienzo real.",
                "**Actualizar según lo programado**: pone a cada tarea el avance que debería tener en la fecha de estado.",
                "**Coste real**: lo gastado en cada tarea, en su ficha, para el valor ganado.",
              ],
            },
          ],
        },
        {
          id: "recursos",
          title: "Recursos y redistribución",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Recursos** del panel de abajo lista cada recurso con sus horas y su **Máx. ud.** (cuántas personas o máquinas hay a la vez). El histograma muestra la carga por día y la línea de capacidad; lo que pasa por encima sale en rojo.",
            },
            {
              type: "img",
              src: shot("gantt-resources"),
              alt: "El histograma de recursos",
              caption: "La carga diaria de un recurso con su capacidad.",
            },
            {
              type: "p",
              text: "Elija un recurso, escriba su **Máx. ud.** y pulse **Redistribuir recursos**: la app retrasa las partidas que no caben hasta que la carga no pasa de ese máximo, y dice cuántas movió. **Quitar redistribución** lo deshace.",
            },
          ],
        },
        {
          id: "valor-ganado",
          title: "Curva S y valor ganado",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Curva S y valor ganado** compara lo previsto con lo hecho y lo gastado, con las curvas de la línea base, de la programación actual, del valor ganado y del coste real, y estos indicadores:",
            },
            {
              type: "table",
              head: ["Indicador", "Qué es"],
              rows: [
                ["**BAC**", "Presupuesto total de la obra."],
                ["**PV**", "Valor planificado: lo que debería estar hecho en la fecha de estado, según la línea base."],
                ["**EV**", "Valor ganado: el coste de cada tarea por su % físico."],
                ["**AC**", "Coste real gastado."],
                ["**SPI = EV / PV**", "Menos de 1: la obra va atrasada."],
                ["**CPI = EV / AC**", "Menos de 1: la obra cuesta más de lo previsto."],
                ["**EAC = BAC / CPI**", "Lo que costará la obra al final si sigue así."],
              ],
            },
            {
              type: "img",
              src: shot("gantt-scurve"),
              alt: "La curva S y el valor ganado",
              caption: "La curva S con los indicadores de plazo y de coste.",
            },
          ],
        },
        {
          id: "xml",
          title: "Exportar e importar la programación",
          blocks: [
            {
              type: "p",
              text: "**Exportar XML** guarda la programación en un XML compatible con las herramientas de planificación habituales: cada tarea con su código, duración, fechas, vínculos con su tipo y desfase, restricción, avance y línea base. **Importar XML** lee ese archivo y lo aplica a las partidas que tengan el mismo código.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 9
    {
      slug: "certificacion",
      title: "Certificación de obra",
      summary: "Certificar lo ejecutado cada periodo: anterior, actual y a origen, la retención de garantía y el líquido a percibir, con sus informes.",
      sections: [
        {
          id: "que-es-certificar",
          title: "Qué es una certificación",
          blocks: [
            {
              type: "p",
              text: "Una **certificación** es la relación valorada de lo ejecutado en un periodo (normalmente un mes) que se presenta al cliente para cobrarlo. Cada certificación guarda solo la cantidad ejecutada en su periodo de cada partida; la app calcula a partir de ahí lo **anterior** (la suma de las certificaciones previas), lo **actual** y lo **a origen**, y lo valora al precio del presupuesto.",
            },
            {
              type: "p",
              text: "Todo se hace en la pestaña **Certificación** de la cinta, que abre su propia vista. La certificación funciona igual en los presupuestos estándar y en los de tipo APU: el resumen de abajo usa el mismo cierre que el presupuesto.",
            },
            {
              type: "img",
              src: shot("cert"),
              alt: "La vista de la certificación de obra",
              caption: "La certificación nº 2: anterior, actual y a origen de cada partida, con los importes y el resumen.",
            },
          ],
        },
        {
          id: "nueva-certificacion",
          title: "Crear y recorrer certificaciones",
          blocks: [
            {
              type: "ul",
              items: [
                "**Nueva certificación** añade la siguiente, con la fecha de estado de la programación (o la de hoy) y el nombre «Certificación N». La vista pasa a ella.",
                "**Anterior** y **Siguiente** recorren las certificaciones; la cabecera muestra cuál es (Nº 2 de 2), su fecha, su nombre y lo certificado a origen con su porcentaje del presupuesto.",
                "**Fecha y retención** cambia la fecha y el nombre de la certificación (por ejemplo, «Noviembre») y el porcentaje de retención de garantía de la obra.",
                "**Eliminar la última** quita la última certificación. Se quita siempre la última para que lo anterior de las demás no cambie.",
              ],
            },
          ],
        },
        {
          id: "columnas-certificacion",
          title: "Las columnas: anterior, actual y a origen",
          blocks: [
            {
              type: "table",
              head: ["Columna", "Qué es"],
              rows: [
                ["**Cant. presup.**", "La cantidad de la partida en el presupuesto (su medición)."],
                ["**Precio**", "El precio de la partida en el presupuesto: la certificación se valora con él."],
                ["**Anterior**", "Lo certificado en las certificaciones previas."],
                ["**Actual**", "Lo ejecutado en este periodo. Se escribe aquí."],
                ["**A origen**", "Anterior + actual. También se puede escribir: la app calcula el actual."],
                ["**% origen**", "Lo certificado a origen sobre la cantidad presupuestada. Escriba un 60 y la partida queda al 60 %."],
                ["**Importe actual** e **Importe a origen**", "Las cantidades por el precio. Los capítulos suman los importes de sus partidas."],
              ],
            },
            {
              type: "p",
              text: "Se puede escribir en cualquiera de las tres columnas editables (**Actual**, **A origen** o **% origen**): las otras se recalculan. Una celda vacía o un cero deja la partida sin certificar en el periodo. Como en todo el programa, **Deshacer** devuelve el cambio.",
            },
          ],
        },
        {
          id: "certificar-rapido",
          title: "Según el avance y todo lo pendiente",
          blocks: [
            {
              type: "ul",
              items: [
                "**Según el avance** certifica en el periodo lo que dice el seguimiento de la programación: a origen, la cantidad presupuestada por el **% físico** de cada tarea, menos lo anterior. Así la certificación sale del mismo avance que el valor ganado.",
                "**Todo lo pendiente** certifica lo que le falta a cada partida para llegar al 100 %: es la certificación final, que cierra la obra.",
              ],
            },
          ],
        },
        {
          id: "resumen-certificacion",
          title: "El resumen: retención y líquido a percibir",
          blocks: [
            {
              type: "p",
              text: "Debajo de las partidas, el resumen de la certificación muestra dos columnas de importes, la del periodo y la de a origen, con el mismo cierre del presupuesto (ejecución material, gastos generales, beneficio industrial e IVA en el estándar; costo directo, administración, imprevistos, utilidad e IVA en el APU) y dos líneas más:",
            },
            {
              type: "ul",
              items: [
                "**Retención de garantía**: el porcentaje que el cliente retiene hasta la recepción de la obra (un 5 % por defecto), sobre la base antes del IVA.",
                "**Líquido a percibir**: el total con IVA menos la retención. Es lo que se cobra.",
              ],
            },
            {
              type: "p",
              text: "El **Resumen** de la obra (pestaña Vista) añade una línea con lo certificado a origen cuando hay certificaciones.",
            },
          ],
        },
        {
          id: "informes-certificacion",
          title: "Informes de la certificación",
          blocks: [
            {
              type: "p",
              text: "**Certificación PDF** y **Certificación Excel** (también en el menú Informes) imprimen la certificación que se está viendo: código, descripción, unidad, anterior, actual, a origen, precio e importes, solo de las partidas certificadas, con los capítulos y su suma, el resumen con la retención y el líquido a percibir, y el porcentaje certificado a origen. El PDF repite la cabecera en cada página y numera las páginas; el Excel deja fija la fila de títulos.",
            },
            {
              type: "img",
              src: shot("cert-report"),
              alt: "El informe de la certificación en PDF",
              caption: "La primera página de la certificación nº 2 en PDF.",
            },
          ],
        },
        {
          id: "certificacion-sqlite",
          title: "Dónde se guarda",
          blocks: [
            {
              type: "p",
              text: "Las certificaciones se guardan con la obra en su archivo **.b30** (tablas `certification` y `certification_line`), con la retención entre los datos de la obra. Si cambia el código de una partida, sus certificaciones la siguen. BC3 y Excel BIM30 no llevan certificaciones: para compartirlas, envíe el `.sqlite` o los informes.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 10
    {
      slug: "asistente-ia",
      title: "Asistente IA",
      summary: "Un chat sobre la obra abierta con la IA que elija (Claude, OpenAI, Gemini, OpenRouter, DeepSeek, Mistral, Groq u Ollama y LM Studio en su equipo): resumir, revisar, explicar partidas, ideas de ahorro y redactar la memoria, y servidores MCP con herramientas de fuera.",
      sections: [
        {
          id: "que-hace-ia",
          title: "Qué hace",
          blocks: [
            {
              type: "p",
              text: "La pestaña **IA** de la cinta abre un chat con la IA que elija (**Claude**, **GPT**, **Gemini**, un modelo en su propio equipo…) que conoce la obra abierta: sus datos, el cierre del presupuesto, los capítulos y partidas con sus cantidades, precios e importes, la partida elegida con su descompuesto y lo certificado. Pregúntele por un precio, pídale que revise el presupuesto, que explique una partida o que redacte un texto para el cliente. La respuesta aparece mientras se escribe.",
            },
            {
              type: "img",
              src: shot("ai-empty"),
              alt: "El asistente IA vacío, con sus sugerencias",
              caption: "El chat al abrirlo: la caja para escribir y cuatro sugerencias para empezar.",
            },
          ],
        },
        {
          id: "clave-api",
          title: "El servicio de IA y la clave",
          blocks: [
            {
              type: "p",
              text: "El asistente trabaja con **el servicio de IA que elija**, con **su propia clave**. Pulse **Clave API** (pestaña IA o menú Ver): primero elija el **servicio**, escriba su clave y, si hace falta, su URL; después la app le pide al servicio su **lista de modelos** para que elija uno (si no la da, se escribe a mano). El uso se cobra en la cuenta de ese servicio, según lo que se pregunte.",
            },
            {
              type: "table",
              head: ["Servicio", "Clave", "Modelo de siempre"],
              rows: [
                ["**Anthropic (Claude)**", "platform.claude.com", "`claude-opus-5-5`, con herramientas MCP de internet conectadas por Anthropic"],
                ["**OpenAI**", "platform.openai.com", "`gpt-5.5`"],
                ["**Google Gemini**", "aistudio.google.com", "`gemini-flash-latest`"],
                ["**OpenRouter**", "openrouter.ai", "`openrouter/auto` (cientos de modelos con una sola clave)"],
                ["**DeepSeek**, **Mistral**, **Groq**", "La consola de cada uno", "`deepseek-chat`, `mistral-large-latest`, `openai/gpt-oss-120b`"],
                ["**Ollama**, **LM Studio** (en este equipo)", "Sin clave", "El que tenga abierto; la obra no sale del equipo"],
                ["**Otro compatible con OpenAI**", "Si la pide", "El que diga su servidor (ponga su URL, por ejemplo `https://mi-servidor/v1`)"],
              ],
            },
            {
              type: "p",
              text: "Todos contestan en directo y usan las herramientas de los **servidores MCP**: con Claude, los de internet los conecta Anthropic; con los demás servicios, la app llama a los de internet y a los de este equipo y devuelve el resultado al modelo. Cada servicio guarda su clave, su URL y su modelo: al volver a uno, siguen ahí.",
            },
            {
              type: "ul",
              items: [
                "En macOS, la clave se guarda en el **Llavero**; en Windows, en un archivo de la carpeta de configuración que solo puede leer el usuario. Nunca va en `presupuestos.cfg` ni en la obra.",
                "Si no hay clave guardada, la app usa la variable de entorno del servicio, si existe: `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, `OPENROUTER_API_KEY`, `DEEPSEEK_API_KEY`, `MISTRAL_API_KEY` o `GROQ_API_KEY`.",
                "Una clave por servicio: la de Gemini o la de OpenAI sirven también para el **Render con IA** del plano.",
                "**Borrar la clave guardada** la quita del Llavero o del archivo.",
              ],
            },
          ],
        },
        {
          id: "preguntar-ia",
          title: "Preguntar",
          blocks: [
            {
              type: "p",
              text: "Escriba en la caja de abajo y pulse **Intro** (Mayús+Intro hace una línea nueva) o el botón de la flecha. Los botones de la cinta hacen las preguntas más habituales:",
            },
            {
              type: "table",
              head: ["Botón", "Qué pide"],
              rows: [
                ["**Resumir la obra**", "Qué es, cuánto cuesta, qué capítulos pesan más y qué llama la atención."],
                ["**Revisar el presupuesto**", "Partidas sin precio o sin medición, precios fuera de mercado, capítulos vacíos y errores probables, con su código."],
                ["**Explicar la partida**", "La partida elegida en la tabla: qué incluye su descompuesto, de dónde sale su precio y qué revisar."],
                ["**Ideas de ahorro**", "Formas concretas de bajar el coste sin perder calidad, con el ahorro aproximado."],
                ["**Redactar la memoria**", "Una memoria breve del presupuesto para el cliente."],
              ],
            },
            {
              type: "img",
              src: shot("ai"),
              alt: "Una respuesta del asistente IA sobre la obra",
              caption: "«Resumir la obra»: la IA cita los capítulos y las partidas con sus importes.",
            },
          ],
        },
        {
          id: "respuestas-ia",
          title: "Las respuestas",
          blocks: [
            {
              type: "ul",
              items: [
                "La respuesta llega por partes y se ve mientras se escribe. **Detener** (o Esc) la corta.",
                "**Copiar la respuesta** copia la última en texto limpio, para pegarla en un correo o en el texto de una partida.",
                "**Nuevo chat** empieza de cero. Cada obra abierta tiene su chat; el chat no se guarda con la obra.",
                "Si la respuesta es muy larga y se corta, la app lo dice debajo; pida que continúe.",
              ],
            },
          ],
        },
        {
          id: "mcp-ia",
          title: "Servidores MCP: herramientas de fuera para la IA",
          blocks: [
            {
              type: "p",
              text: "Los servidores **MCP** (Model Context Protocol, el estándar abierto de Anthropic) dan a la IA herramientas que no están en la app: la tarifa de un proveedor, su ERP, una base de precios de la empresa, las carpetas de las obras… Con ellos puede preguntar «compara el precio de esta partida con la tarifa del proveedor» y la IA consulta la herramienta antes de contestar. Se ponen en **Servidores MCP** (pestaña IA o menú Ver).",
            },
            {
              type: "table",
              head: ["Dónde está el servidor", "Cómo funciona"],
              rows: [
                ["**En internet** (una URL `https://`)", "Lo conecta la propia API de Anthropic (el conector MCP): la app solo manda su dirección y su token, si lo pide. Sus herramientas se usan sin preguntar."],
                ["**En este equipo** (un programa)", "Como en Claude Desktop: la app arranca el programa (por ejemplo `npx -y @modelcontextprotocol/server-filesystem /Users/yo/Obras`), lee sus herramientas y las ofrece a la IA. **Antes de cada llamada pregunta**: **Permitir**, **Permitir siempre** (en esta sesión) o **No**."],
              ],
            },
            {
              type: "img",
              src: shot("ai-mcp"),
              alt: "El asistente IA con una respuesta que usó dos herramientas de un servidor MCP",
              caption: "La IA usó dos herramientas del servidor «proveedor» (se ven en gris arriba de la respuesta) para comparar el precio de la partida con su tarifa. Arriba a la derecha, cuántos servidores MCP están activados.",
            },
            {
              type: "table",
              head: ["Botón de la ventana", "Qué hace"],
              rows: [
                ["**Añadir…, Editar…**", "El nombre, dónde está (en internet o en este equipo), la URL o el programa con sus argumentos, el token (si lo pide) y las variables de entorno (`CLAVE=valor; OTRA=valor`)."],
                ["**Activar / desactivar**", "Lo deja en la lista sin usarlo."],
                ["**Probar**", "Arranca el programa (o llama a la URL) y dice cuántas herramientas tiene, o por qué no funciona."],
                ["**Importar de Claude**", "Copia los servidores que ya use en **Claude Desktop** (`claude_desktop_config.json`) y en **Claude Code** (`~/.claude.json`, también los de cada proyecto, con su token). Los conectores de claude.ai (Gmail, Calendar…) son de su cuenta de Claude y no se pueden importar."],
              ],
            },
            {
              type: "ul",
              items: [
                "La lista se guarda en `mcp.json`, en la carpeta de configuración, con el mismo formato que la de Claude Desktop y solo legible por el usuario (puede llevar tokens).",
                "Los programas se arrancan con el PATH de su terminal (Homebrew, nvm…), la primera vez que pregunte en el chat, y siguen abiertos mientras la app lo esté.",
                "La respuesta enseña en gris qué herramientas usó («Usó proveedor · buscar_precio»). Lo que devuelven las herramientas va al servicio de IA con la conversación: conecte solo servidores de confianza.",
              ],
            },
          ],
        },
        {
          id: "api-ia",
          title: "API para una IA: Claude, ChatGPT y otros asistentes en la app",
          blocks: [
            {
              type: "p",
              text: "Al revés que los servidores MCP de arriba (herramientas de fuera para la IA de la app), la **API para una IA** abre la propia app a un asistente de fuera: **Claude Code**, **Claude Desktop**, **ChatGPT** u otro programa puede leer el presupuesto abierto y trabajar en él como usted: **dibujar los planos**, **crear el presupuesto** (capítulos, partidas, recursos, mediciones y precios, o copiados de la base de precios), **programarlo** (fecha de comienzo, duraciones y vínculos), **escribir la documentación** en Word y Excel, exportar (PDF, Excel, BC3, Word, PowerPoint, XML, DXF) y guardar. Cada cambio se ve al momento en la app, con la ruta en la barra de estado («IA: POST /api/v1/items · Partida 02.003 añadida por la IA»), y se deshace con **Deshacer**.",
            },
            {
              type: "img",
              src: shot("api"),
              alt: "La pestaña IA con la partida que acaba de añadir un asistente por la API",
              caption: "El asistente añadió el bordillo al capítulo 02 con una llamada a la API: sale seleccionado en el árbol y en la tabla, y la barra de estado dice qué hizo. El botón **API para una IA** está a la derecha de la cinta.",
            },
            {
              type: "table",
              head: ["Parte", "Qué es"],
              rows: [
                ["**API REST** (`/api/v1`)", "Rutas en JSON: `GET /project`, `GET /tree`, `GET /items?q=`, `POST /items`, `PATCH /items/{código}`, `POST /items/{código}/resources`, `POST /items/{código}/measurements`, `GET /resources`, `GET /plans`, `POST /plans/{n}/draw`, `PUT /plans/{n}/structure`, `POST /plans/{n}/analyze`, `POST /price-databases/copy`, `GET /schedule`, `PATCH /schedule/{código}`, `POST /export` (también las láminas: `plans-pdf` y `plan-png`), `POST /documents`, `POST /render`, `POST /screenshot`, `POST /save`, `POST /undo`… `GET /api/v1` las lista todas."],
                ["**Servidor MCP** (`/mcp`)", "Las mismas operaciones como 36 herramientas (`draw_plan`, `add_item`, `add_resource`, `update_task`, `create_word_document`…), por HTTP, para Claude Code y otros clientes MCP."],
                ["**Tokens**", "Cada asistente entra con su token (`b30_` y 40 cifras), con un nombre, una caducidad (30 días, 90 días o nunca) y, si se quiere, **solo lectura**. La app guarda solo su huella (SHA-256): el token se ve una vez, al crearlo, y se copia solo."],
              ],
            },
            {
              type: "table",
              head: ["En la ventana API para una IA", "Qué hace"],
              rows: [
                ["**Activar la API en este equipo**", "Abre el servidor en `127.0.0.1` (puerto 7130, se puede cambiar): solo este ordenador puede entrar. Se recuerda al cerrar la app."],
                ["**Nuevo token / Revocar**", "Crea un token o lo anula al momento; la lista dice cuándo se usó por última vez."],
                ["**Copiar la guía para la IA**", "Crea un token y copia una guía en inglés (la entienden todas) con el token ya puesto: cómo trabajar paso a paso (planos, presupuesto, programación, documentos), todas las rutas, los errores, ejemplos con `curl`, el formato JSON del plano y cómo conectarse desde Claude Code, Claude Desktop y ChatGPT. **Péguela en el chat de cualquier IA** que pueda hacer llamadas HTTP o usar MCP."],
                ["**Guardar la guía…**", "Lo mismo, en un archivo `BIM30-API.md` para dárselo al asistente o guardarlo."],
                ["**Copiar la URL de MCP**", "Copia `http://127.0.0.1:7130/mcp`."],
              ],
            },
            {
              type: "p",
              text: "Para **Claude Code** basta una línea en la terminal (la guía la trae con su token):",
            },
            {
              type: "code",
              code: "claude mcp add --transport http bim30 http://127.0.0.1:7130/mcp \\\n  --header \"Authorization: Bearer b30_…\"",
            },
            {
              type: "ul",
              items: [
                "**Claude Desktop** arranca los servidores como programas: la guía trae el bloque para `claude_desktop_config.json`, que usa la propia app como puente (`BIM30_MCP_BRIDGE=1`) hacia la que está abierta. La ruta del programa está a la derecha de la barra de estado: un clic la copia.",
                "**ChatGPT** y otros asistentes de la web no llegan a `127.0.0.1`: hace falta un túnel HTTPS (por ejemplo `cloudflared`) y el token en la URL. Quien tenga esa URL entra en sus presupuestos: cierre el túnel y revoque el token al acabar.",
                "La app tiene que estar abierta con la API activada. Si hay un diálogo abierto, la llamada espera; los errores llegan en JSON (`401` token, `403` solo lectura, `404` no existe, `409` no hay obra abierta o el precio sale del descompuesto).",
                "Los tokens se guardan en `api-tokens.json`, en la carpeta de configuración, solo legible por el usuario.",
                "**Medir desde un plano**: `POST /items/{código}/measurements` con `plan` y `layer` (o `bim` o `ids`) y `measure` (`count`, `length`, `area`, `side`, `volume`, `doors`, `windows`) añade una línea vinculada al plano, como **Vincular a la partida**; con `factor` la multiplica (por ejemplo por la altura).",
                "**Render**: `POST /render` hace el render con IA de la vista 3D de un plano (con `yaw`, `pitch` y `zoom` para encuadrarla) con la clave del usuario, y `GET /render` dice cuándo acaba. Con `snapshot` y una ruta guarda solo la vista 3D, sin llamar a ningún servicio.",
                "**Captura**: `POST /screenshot` guarda en un PNG la ventana de la app en la vista que se pida (`budget`, `item`, `gantt`, `resources`, `scurve`, `summary`, `bank`, `cert`, `ai`, `plan`, `3d` o `structure`), con la partida (`item`), el plano (`plan`), lo elegido por capa o nombre BIM, el diagrama del cálculo o la cámara de la vista 3D; con `item` en un plano, elige los objetos que miden la partida. La herramienta MCP `screenshot` devuelve además la imagen: **la IA ve la app**. Vale también con un token de solo lectura.",
              ],
            },
          ],
        },
        {
          id: "privacidad-ia",
          title: "Qué se envía",
          blocks: [
            {
              type: "p",
              text: "Al servicio de IA elegido van sus preguntas, las respuestas anteriores del mismo chat y un resumen de la obra en texto: los datos y el cierre, los capítulos y partidas con cantidades, precios e importes, la partida elegida con su descompuesto y lo certificado. El resumen solo se vuelve a mandar cuando la obra cambia. No se envían archivos, salvo lo que dicen los de una carpeta cuando se pulsa **Preguntar a la IA** en su pestaña; con servidores MCP, también va lo que devuelven sus herramientas.",
            },
          ],
        },
        {
          id: "errores-ia",
          title: "Si algo falla",
          blocks: [
            {
              type: "table",
              head: ["Mensaje", "Qué hacer"],
              rows: [
                ["Falta la clave API", "Póngala en **Clave API**."],
                ["La clave API no es válida", "Revísela o cree otra en la consola de ese servicio."],
                ["Demasiadas peticiones o sin saldo", "Espere un poco o revise el plan de la cuenta."],
                ["La API está saturada", "Pruebe de nuevo en unos segundos."],
                ["No se pudo hablar con el servicio", "Revise la conexión a internet; con Ollama o LM Studio, que estén abiertos y con un modelo cargado."],
                ["La IA no quiso contestar", "Reformule la pregunta."],
                ["No se pudo usar «servidor»", "En **Servidores MCP**, pulse **Probar**: dice si falta el programa, si no contesta o si el token no vale."],
              ],
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 11
    {
      slug: "licencia",
      title: "Licencia",
      summary: "Gratis para aprender y para uso no comercial; el uso profesional necesita una licencia de BIM30 que se activa con una clave.",
      sections: [
        {
          id: "acerca-de",
          title: "Acerca de",
          blocks: [
            {
              type: "p",
              text: "**Ayuda → Acerca de Presupuestos de obra** abre una pantalla con la app y su versión, la licencia con la que funciona (educativa o profesional, con el titular), lo que hace en ocho tarjetas y quién la hizo. Desde ella se va a la **Licencia…**, a **bim30.com** o al **Manual (PDF)**; **Cerrar**, Esc o Intro vuelven a la obra.",
            },
            {
              type: "img",
              src: shot("about"),
              alt: "La pantalla Acerca de con la versión, la licencia y las funciones de la app",
              caption: "Ayuda → Acerca de: la versión, la licencia y lo que hace la app.",
            },
          ],
        },
        {
          id: "dos-licencias",
          title: "Educativa y profesional",
          blocks: [
            {
              type: "p",
              text: "El código de la app es público, pero su uso tiene dos licencias. Las dos tienen **todas las funciones**: lo que cambia es para qué se puede usar.",
            },
            {
              type: "table",
              head: ["Licencia", "Para quién", "Coste"],
              rows: [
                ["**Educativa**", "Aprender, enseñar, investigar y uso personal sin fines comerciales: estudiantes, profesores, centros educativos, entidades sin ánimo de lucro y administraciones públicas.", "Gratis, sin clave"],
                ["**Profesional**", "Trabajo con fines comerciales: presupuestos, mediciones, certificaciones o programación de obra para clientes, para su empresa o como autónomo.", "De pago, con una clave a su nombre"],
              ],
            },
            {
              type: "img",
              src: shot("license"),
              alt: "La ventana Licencia con la licencia educativa",
              caption: "Ayuda → Licencia…: sin clave, la app está en licencia educativa.",
            },
          ],
        },
        {
          id: "activar-licencia",
          title: "Activar la licencia profesional",
          blocks: [
            {
              type: "ol",
              items: [
                "Compre la licencia en **bim30.com/licencia** (botón **Comprar una licencia profesional** de la ventana). Recibirá una **clave** que empieza por `BIM30-`.",
                "Abra **Ayuda → Licencia…**.",
                "Pegue la clave en **Clave de la licencia profesional** (da igual si lleva saltos de línea o espacios) y pulse **Activar** o Intro.",
              ],
            },
            {
              type: "img",
              src: shot("license-pro"),
              alt: "La ventana Licencia con una licencia profesional activada",
              caption: "Con la licencia activada: titular, empresa, puestos, hasta cuándo vale y su número.",
            },
            {
              type: "ul",
              items: [
                "La clave lleva sus datos **firmados** (Ed25519): la app comprueba la firma en el equipo, **sin conexión**, y no envía ningún dato.",
                "Se guarda en `presupuestos.cfg` (línea `license=`), con el resto de las preferencias. No es un secreto: no sirve para otra cosa que mostrar sus datos.",
                "**Puestos** es en cuántos equipos puede usarla a la vez; copie la misma clave en cada uno.",
                "**Quitar la licencia** la borra de este equipo (por ejemplo, para pasarla a otro). **Cambiar a otra clave** sustituye la de ahora, por ejemplo al renovarla.",
              ],
            },
          ],
        },
        {
          id: "marca-educativa",
          title: "Qué cambia sin licencia profesional",
          blocks: [
            {
              type: "ul",
              items: [
                "El pie de los informes en PDF dice **«Licencia educativa · uso no comercial»**.",
                "El título de la ventana y la barra de estado indican la licencia educativa.",
                "Nada más: todas las funciones, formatos e informes son los mismos.",
              ],
            },
            {
              type: "note",
              tone: "info",
              text: "Si la licencia profesional caduca, la app vuelve a la educativa (con la marca en los PDF) hasta que active la clave renovada. Sus obras no cambian.",
            },
          ],
        },
        {
          id: "codigo-licencia",
          title: "El código fuente",
          blocks: [
            {
              type: "p",
              text: "El código se publica con la licencia **PolyForm Noncommercial 1.0.0**: puede leerlo, cambiarlo y compartirlo para cualquier fin no comercial, siempre con la licencia y su aviso de copyright. El texto completo va en `LICENSE.md`, dentro de la descarga (en macOS, en Contenido/Resources de la app).",
            },
          ],
        },
        {
          id: "errores-licencia",
          title: "Si la clave no se activa",
          blocks: [
            {
              type: "table",
              head: ["Mensaje", "Qué hacer"],
              rows: [
                ["Pegue la clave que recibió…", "La caja estaba vacía: pegue la clave completa."],
                ["La clave no es válida", "Falta un trozo o se cambió algún carácter: cópiela de nuevo entera, de `BIM30-` hasta el final."],
                ["La clave es buena pero caducó", "Renueve la licencia y active la clave nueva."],
              ],
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 12
    {
      slug: "documentos-excel",
      title: "Documentos: Excel, Word, PowerPoint, imágenes, PDF y carpetas",
      summary: "Abrir, editar y crear libros de Excel (xlsx, xls) y CSV, abrir, editar y crear documentos de Word (docx, doc), ver, presentar y cambiar presentaciones de PowerPoint (pptx, ppsx, ppt), ver y retocar imágenes y leer PDF, en pestañas junto a la obra; llevar la suma de unas celdas a la medición de una partida, y las fotos y los documentos a la partida; y enlazar las partidas con carpetas y archivos del equipo para ver lo que dice cada uno, buscar en todos y pasárselo a la IA.",
      sections: [
        {
          id: "abrir-libro",
          title: "Abrir y crear libros",
          blocks: [
            {
              type: "p",
              text: "La pestaña **Documentos** de la cinta abre hojas de cálculo **en su propia pestaña**, junto a las obras: puede tener a la vez dos presupuestos y tres libros de Excel, y pasar de uno a otro con un clic. Los libros tienen el icono verde de hoja de cálculo.",
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Abrir documento**", "Abre un **.xlsx** o **.xlsm** (con sus hojas, fórmulas, anchos de columna y formatos de número), un **.xls** de Excel 97-2003 (con sus valores) o un **.csv** (con «;», «,» o tabulador, en UTF-8 o Windows-1252). También en **Archivo → Abrir documento (Excel, Word, PowerPoint, imagen, PDF)…**."],
                ["**Nuevo libro**", "Un libro vacío con una hoja."],
                ["**Guardar libro**", "Guarda el xlsx o el CSV en su sitio. Un .xls o un libro nuevo se guarda como **.xlsx** donde elija."],
                ["**Guardar como**", "Lo guarda como .xlsx con otro nombre."],
                ["**Autosuma**", "Escribe `=SUM(…)` debajo de lo elegido (o, con una sola celda, de los números que tiene encima)."],
                ["**Nueva hoja / Eliminar hoja**", "Añade una hoja o quita la que está a la vista (con su confirmación). Doble clic en la pestaña de una hoja para cambiarle el nombre."],
                ["**Asociar a la partida**", "Lleva la suma de lo elegido a la medición de la partida elegida en la obra (ver más abajo)."],
                ["**Actualizar vínculos**", "Vuelve a leer las sumas de las mediciones vinculadas."],
              ],
            },
            {
              type: "img",
              src: shot("book"),
              alt: "Un libro de Excel abierto en su pestaña con cuatro celdas elegidas",
              caption: "Un libro en su pestaña: la barra de fórmulas, la hoja y, abajo, sus hojas; en la barra de estado, la suma, el promedio y el recuento de lo elegido.",
            },
          ],
        },
        {
          id: "editar-libro",
          title: "Editar la hoja",
          blocks: [
            {
              type: "ul",
              items: [
                "Escriba en una celda para empezar a editarla; **Intro** baja, **Tab** va a la derecha y **Esc** cancela. **F2** o doble clic edita lo que ya tiene.",
                "Arrastre o use **Mayús + flechas** para elegir un rango; haga clic en la letra de una columna o el número de una fila para elegirla entera. **⌘A / Ctrl+A** elige toda la hoja.",
                "**⌘C / ⌘X / ⌘V** (Ctrl en Windows) copian, cortan y pegan, también desde y hacia Excel o LibreOffice (como texto con tabuladores). Las fórmulas pegadas mueven sus referencias, como en Excel; `$A$1` no se mueve.",
                "**Supr** borra lo elegido. **⌘Z / ⌘⇧Z** deshacen y rehacen, en cada libro por separado.",
                "Los números se escriben con la coma decimal del idioma (`2,5`), y `15%` vale 0,15. Un texto que empieza por `'` se queda como texto (`'0123`).",
              ],
            },
            {
              type: "p",
              text: "Las fórmulas empiezan por `=` y se pueden escribir en español o en inglés, con «;» entre argumentos: `=SUMA(B4:B7)`, `=REDONDEAR(PROMEDIO(C4:C7);2)`, `=SI(B8>10;\"mucho\";\"poco\")`, `=SUMAR.SI(B4:B7;\">3\";D4:D7)`, `=Notas!A1` o `='Hoja 2'!B3`.",
            },
            {
              type: "table",
              head: ["Funciones", "En español"],
              rows: [
                ["SUM, AVERAGE, MIN, MAX, COUNT, COUNTA, PRODUCT, SUMPRODUCT", "SUMA, PROMEDIO, MIN, MAX, CONTAR, CONTARA, PRODUCTO, SUMAPRODUCTO"],
                ["SUMIF, COUNTIF", "SUMAR.SI, CONTAR.SI"],
                ["ROUND, ROUNDUP, ROUNDDOWN, INT, ABS, SQRT, POWER", "REDONDEAR, REDONDEAR.MAS, REDONDEAR.MENOS, ENTERO, ABS, RAIZ, POTENCIA"],
                ["IF, AND, OR, NOT, TRUE, FALSE", "SI, Y, O, NO, VERDADERO, FALSO"],
                ["CONCATENATE y el operador &", "CONCATENAR"],
              ],
            },
            {
              type: "note",
              tone: "info",
              text: "Una función que la app no conoce conserva el valor que guardó Excel. Se respetan también las referencias a tablas de Excel (`Tabla1[[#Esta fila];[PRECIO]]`) y la opción «precisión de pantalla» de los libros que la usan: con los Excel de obras reales, cada fórmula da lo mismo que en Excel.",
            },
          ],
        },
        {
          id: "vincular-medicion",
          title: "Llevar unas celdas a la medición",
          blocks: [
            {
              type: "p",
              text: "Una medición puede salir de un Excel: por ejemplo, el instalador manda los cuadros eléctricos por planta y la partida **Cuadros de distribución** debe tener su suma.",
            },
            {
              type: "ol",
              items: [
                "En la pestaña del libro, elija las celdas (por ejemplo **B4:B7**). La barra de estado enseña su suma.",
                "Vuelva a la pestaña de la obra y elija la partida.",
                "En **Mediciones**, pulse **Desde Excel** (o, desde el libro, **Documentos → Asociar a la partida**).",
              ],
            },
            {
              type: "p",
              text: "Se añade una línea de medición con la descripción `Excel Mediciones!B4:B7 · cuadros-electricos.xlsx` y la suma en **Uds (N)**; la cantidad de la partida se recalcula.",
            },
            {
              type: "img",
              src: shot("book-link"),
              alt: "La medición de Cuadros de distribución con una línea vinculada al Excel",
              caption: "La línea vinculada (17 cuadros) junto a las líneas escritas a mano.",
            },
            {
              type: "ul",
              items: [
                "Si cambia el libro abierto, al volver a la obra la línea se **pone al día sola** (la barra de estado dice cuántas cambiaron) y se puede deshacer.",
                "Con el libro cerrado, **Actualizar vínculos** lo lee del disco; si la obra se movió de carpeta, lo busca junto a ella.",
                "Con un libro nuevo sin guardar, el vínculo pasa a su archivo al guardarlo.",
                "El vínculo (archivo, hoja y celdas) se guarda con la obra en el **.b30** (tabla `measurement_link`). En BC3 y Excel BIM30 la línea sale como una línea normal con su valor.",
              ],
            },
          ],
        },
        {
          id: "imagenes",
          title: "Imágenes: ver, girar, recortar",
          blocks: [
            {
              type: "p",
              text: "**Abrir documento** abre también fotos y planos en imagen (**PNG, JPEG, BMP y GIF**) en su propia pestaña. Las fotos del móvil salen derechas: se respeta la orientación que guarda la cámara. Con una imagen delante, la pestaña **Documentos** de la cinta cambia sus botones:",
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Girar a la izquierda / derecha**", "Gira la imagen 90°."],
                ["**Voltear horizontal / vertical**", "La refleja, como en un espejo."],
                ["**Recortar**", "Arrastre sobre la imagen para elegir un rectángulo (se ve su tamaño en píxeles) y pulse Recortar: queda solo lo elegido. Esc quita la selección."],
                ["**Cambiar tamaño**", "Escriba el ancho nuevo en píxeles (`1200`) o un porcentaje (`50%`); el alto sigue la proporción."],
                ["**Acercar, Alejar, Ajustar, Tamaño real**", "El zoom. También ⌘/Ctrl + rueda (hacia el ratón), `+`, `-`, `0` (ajustar) y `1` (tamaño real); la rueda desplaza y Alt + arrastrar mueve la imagen."],
                ["**Añadir a la partida**", "Añade la imagen a las fotos de la partida elegida en la obra (ver abajo)."],
              ],
            },
            {
              type: "img",
              src: shot("image"),
              alt: "Una foto de la obra en su pestaña con un rectángulo elegido para recortar",
              caption: "Una imagen en su pestaña: la selección con su tamaño y, abajo, los píxeles, el zoom y lo elegido.",
            },
            {
              type: "ul",
              items: [
                "**⌘Z / ⌘⇧Z** deshacen y rehacen cada cambio de la imagen.",
                "**Guardar** escribe PNG o JPEG en su sitio; un BMP o un GIF, o **Guardar como**, se guarda en **PNG** (sin pérdida) o **JPEG** (más ligero, para fotos) donde elija.",
              ],
            },
          ],
        },
        {
          id: "pdf",
          title: "PDF: ver, buscar y copiar",
          blocks: [
            {
              type: "p",
              text: "**Abrir documento** abre también **PDF** en su propia pestaña: fichas técnicas, planos, pliegos, ofertas de proveedores o los propios informes de la app. Las páginas van una debajo de otra, como en un lector de PDF, y la pestaña **Documentos** de la cinta enseña sus botones:",
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Acercar, Alejar**", "El zoom. También ⌘/Ctrl + rueda, `+` y `-`."],
                ["**Ajustar al ancho**", "La página ocupa el ancho de la ventana (también `0`); es como se abre."],
                ["**Buscar**", "Busca una palabra o una frase en todo el PDF, sin distinguir mayúsculas ni tildes («distribucion» encuentra «Distribución»). Lo encontrado se recuadra en amarillo y el actual en naranja; la barra de estado dice cuántos hay. Intro o F3 va al próximo y Mayús + Intro vuelve al anterior."],
                ["**Copiar texto**", "Copia el texto de la página que se ve, línea a línea, para pegarlo en la memoria, en un correo o en el texto de una partida."],
                ["**Resaltar, Nota, Recuadro…**", "Anotar el PDF: ver la sección siguiente."],
                ["**Guardar**", "Guarda las notas en el mismo PDF (solo se activa si hay notas nuevas o cambiadas)."],
                ["**Guardar como**", "Deja una copia del PDF, con sus notas, donde elija."],
                ["**Añadir a la partida**", "Añade el PDF a los documentos de la partida elegida en la obra (ver abajo)."],
              ],
            },
            {
              type: "img",
              src: shot("pdf"),
              alt: "El presupuesto en PDF en su pestaña con lo buscado recuadrado",
              caption: "Un PDF en su pestaña: lo buscado («cuadros») recuadrado y, abajo, la página, el zoom y el resultado.",
            },
            {
              type: "ul",
              items: [
                "La rueda desplaza; arrastrar la página la mueve como con la mano; la barra de la derecha lleva a cualquier sitio; Re Pág / Av Pág, Inicio y Fin pasan de página.",
                "En macOS las páginas se dibujan con el motor de PDF del sistema; en Windows, con uno propio de la app que lee los textos (con sus fuentes y acentos), los rellenos, las líneas y las imágenes (JPEG y sin comprimir).",
                "Un PDF protegido con contraseña, o uno roto, no se abre y la app lo avisa. Un PDF escaneado (solo imágenes) se ve, pero no tiene texto que buscar ni copiar.",
              ],
            },
          ],
        },
        {
          id: "pdf-notas",
          title: "Anotar un PDF: resaltar, notas y recuadros",
          blocks: [
            {
              type: "p",
              text: "En la pestaña **Documentos**, un PDF tiene además los botones para marcarlo: resaltar un texto, dejar una nota con un comentario o rodear una zona con un recuadro. Las marcas se guardan **dentro del mismo PDF**, como anotaciones normales, así que se ven en Acrobat, en Vista Previa, en Edge o en Chrome, y quien lo reciba puede leerlas, contestarlas o borrarlas.",
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Resaltar**", "Arrastre sobre el texto: se resalta letra a letra y renglón a renglón, como en un lector de PDF. Fuera del texto (un plano escaneado, una imagen) resalta el rectángulo que arrastre. La herramienta sigue puesta hasta que pulse Esc o el botón otra vez."],
                ["**Nota**", "Pulse donde quiera dejarla y escriba el comentario. Queda el icono de la nota; al elegirla, su comentario se ve al lado."],
                ["**Recuadro**", "Arrastre para rodear una fila, una cota o una zona del plano."],
                ["**Color**", "Amarillo, verde, azul y rosa, por turno: para lo que haga después y para la nota elegida. Los recuadros van en un tono más fuerte (rojo, verde, azul y rosa oscuro)."],
                ["**Borrar nota**", "Quita la nota elegida (también Supr)."],
                ["**Copiar notas**", "Todas las notas del PDF en texto, página a página, con lo resaltado entre «» y el comentario, para pegarlas en un correo o en un acta de obra."],
              ],
            },
            {
              type: "img",
              src: shot("pdf-notes"),
              alt: "El presupuesto en PDF con una partida resaltada, una fila en un recuadro verde y una nota con su comentario",
              caption: "Una partida resaltada, otra en un recuadro verde y una nota elegida con su comentario; abajo, cuántas notas hay y lo que dice la elegida.",
            },
            {
              type: "ul",
              items: [
                "Pulse una nota, un resaltado o un recuadro para elegirlo: la barra de estado dice qué es, en qué página y su comentario. Doble clic o Intro cambia el comentario; ⌘/Ctrl + Z deshace y ⌘/Ctrl + Mayús + Z rehace.",
                "**Guardar** (⌘/Ctrl + S) añade las notas al final del mismo archivo: lo que ya tenía el PDF (el contenido, las firmas, los formularios y los enlaces) no se toca. **Guardar como** deja una copia con las notas y la pestaña pasa a ser la copia. Si cierra la pestaña con notas sin guardar, la app lo pregunta.",
                "Con la licencia profesional, cada nota lleva como autor el nombre del titular.",
                "Las notas que se hicieron con otros programas (resaltados, subrayados, tachados, notas y recuadros) se ven y se pueden borrar o cambiar de comentario o de color. Los cuadros de texto de otros programas se pueden borrar, pero no cambiar.",
                "Un PDF cifrado se puede ver, pero no se pueden guardar notas en él; la app lo avisa al guardar.",
              ],
            },
          ],
        },
        {
          id: "word",
          title: "Word: abrir, editar y crear documentos",
          blocks: [
            {
              type: "p",
              text: "**Abrir documento** abre también documentos de **Word** en su propia pestaña, con el icono azul: la memoria, el pliego de condiciones, una carta al cliente o el acta de replanteo. Las páginas se ven como al imprimirlas (tamaño del papel, márgenes, saltos de página) y se escribe directamente en ellas.",
            },
            {
              type: "table",
              head: ["Formato", "Qué se hace"],
              rows: [
                ["**.docx** (y .docm)", "Abrir, editar y guardar. Lo que la app no sabe cambiar (encabezados y pies, comentarios, campos, cuadros de texto, gráficos…) se guarda tal cual, sin perderse."],
                ["**.doc** (Word 97-2003)", "Abrir y editar su texto, con sus párrafos y tablas; al guardar se convierte en **.docx**."],
              ],
            },
            {
              type: "p",
              text: "La pestaña **Documentos** de la cinta cambia a los botones de Word:",
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Nuevo Word**", "Un documento en blanco, en A4 y con sus estilos (también **Archivo → Nuevo documento de Word**)."],
                ["**Guardar, Guardar como**", "Guarda el **.docx** (⌘/Ctrl + S); «Guardar como» elige otro nombre."],
                ["**Negrita, Cursiva, Subrayado**", "En lo seleccionado o en lo que se escriba a continuación (⌘/Ctrl + B, I, U)."],
                ["**Normal, Título 1, Título 2**", "El estilo de los párrafos elegidos: los títulos usan los estilos del propio documento, así que en Word salen en el índice."],
                ["**Izquierda, Centrar, Derecha, Justificar**", "La alineación de los párrafos elegidos."],
                ["**Viñetas, Numerar**", "Una lista con viñetas o numerada (otra vez, la quita)."],
                ["**Tabla**", "Una tabla de tres columnas detrás del párrafo, con su fila de títulos; el cursor queda en la primera celda."],
                ["**Buscar**", "Busca una palabra sin distinguir mayúsculas ni tildes y la selecciona; otra vez, la siguiente."],
                ["**Añadir a la partida**", "Añade el documento guardado a la partida elegida, como un PDF o una foto."],
              ],
            },
            {
              type: "img",
              src: shot("word"),
              alt: "El presupuesto de la obra en Word en su pestaña, con el título de un capítulo seleccionado",
              caption: "**Informes → Presupuesto en Word**: el presupuesto de la obra en un documento de Word, con el resumen por capítulos y el de gastos generales, beneficio e IVA, listo para completar.",
            },
            {
              type: "p",
              text: "**Presupuesto en Word** (en la pestaña **Informes** y en el menú **Informes**) hace un documento con el nombre de la obra, el propietario, el resumen por capítulos (importe y peso de cada uno) y el cierre del presupuesto (el mismo que el del informe, estándar o APU). Es el punto de partida de la memoria o de la oferta: se completa en la pestaña y se guarda como cualquier **.docx**.",
            },
            {
              type: "ul",
              items: [
                "Se escribe como en Word: Intro parte el párrafo, Mayús + Intro hace un salto de línea, ⌘/Ctrl + Intro un salto de página; las flechas, Inicio/Fin, Re Pág/Av Pág y Alt (⌥) + flecha (de palabra en palabra) mueven el cursor, y con Mayús seleccionan. Doble clic selecciona una palabra.",
                "Copiar, cortar y pegar texto (⌘/Ctrl + C, X, V) con otras apps; ⌘/Ctrl + A selecciona todo; **Deshacer** y **Rehacer** recuerdan los últimos cambios (lo escrito seguido se deshace de una vez).",
                "Se ven las imágenes, las tablas (con celdas unidas y sombreadas), las listas, las tabulaciones y los saltos de página. El texto se dibuja con las fuentes del sistema, así que una línea puede partirse en otro sitio que en Word; el archivo guardado es el mismo.",
                "⌘/Ctrl + rueda y ⌘/Ctrl + `+` y `-` cambian el zoom; ⌘/Ctrl + `0` lo ajusta al ancho. La barra de estado dice la página, el número de palabras y el zoom.",
              ],
            },
          ],
        },
        {
          id: "powerpoint",
          title: "PowerPoint: ver, presentar y cambiar los textos",
          blocks: [
            {
              type: "p",
              text: "**Abrir documento** abre también presentaciones de **PowerPoint** en su pestaña, con el icono naranja: la presentación de la oferta al cliente, la de la reunión de obra o la del concurso. A la izquierda van las miniaturas de las diapositivas; en el centro, la diapositiva con sus textos, formas, tablas, imágenes y fondo, y debajo, sus notas.",
            },
            {
              type: "table",
              head: ["Formato", "Qué se hace"],
              rows: [
                ["**.pptx** (y .pptm)", "Ver, presentar y cambiar los textos de los cuadros y de las tablas. Lo demás (animaciones, transiciones, gráficos, SmartArt, vídeos…) se guarda tal cual."],
                ["**.ppsx** (pase de diapositivas)", "Lo mismo; al guardar sigue siendo un **.ppsx**, que en PowerPoint empieza directamente a presentar."],
                ["**.ppt** y **.pps** (PowerPoint 97-2003)", "Ver, buscar, copiar el texto y presentar, con sus textos, colores, formas, tablas y fondos. No se cambian: «Guardar como» deja una copia."],
              ],
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Anterior, Siguiente**", "Pasa de diapositiva (también las flechas, Re Pág/Av Pág, la barra espaciadora o un clic en la miniatura)."],
                ["**Editar texto**", "Cambia el texto del cuadro o de la celda elegida (o del primer cuadro de la diapositiva): se escribe encima, Intro hace otra línea y ⌘/Ctrl + Intro o un clic fuera lo acepta; Esc lo deja como estaba. Doble clic o Intro sobre un cuadro hacen lo mismo."],
                ["**Presentar**", "La presentación a pantalla completa desde la diapositiva que se ve (F5); las flechas, la barra espaciadora o un clic pasan de diapositiva y Esc sale."],
                ["**Buscar**", "Busca una palabra sin distinguir mayúsculas ni tildes, en los cuadros y en las tablas, y va a su diapositiva con el cuadro elegido; otra vez, la siguiente."],
                ["**Copiar texto**", "Copia el texto de la diapositiva (⌘/Ctrl + C copia el del cuadro elegido)."],
                ["**Guardar, Guardar como, Añadir a la partida**", "Como en un Word: guarda la presentación y la añade a la partida elegida."],
              ],
            },
            {
              type: "img",
              src: shot("slides"),
              alt: "El presupuesto de la obra en PowerPoint en su pestaña, con una celda de la tabla de capítulos elegida",
              caption: "**Informes → Presupuesto en PowerPoint**: la diapositiva de los capítulos, con una celda elegida para cambiar su texto; a la izquierda, las miniaturas, y abajo, la diapositiva y lo elegido.",
            },
            {
              type: "p",
              text: "**Presupuesto en PowerPoint** (en la pestaña **Informes** y en el menú **Informes**) hace una presentación de 16:9 con la portada (el nombre de la obra, el propietario y el total), el resumen por capítulos (importe y peso de cada uno, nueve por diapositiva) y el resumen del presupuesto con los gastos generales, el beneficio y el IVA. Lleva su tema y su patrón, así que en PowerPoint se le pueden añadir diapositivas con el mismo aspecto.",
            },
            {
              type: "ul",
              items: [
                "**Deshacer** y **Rehacer** recuerdan los cambios de texto; al guardar solo se reescriben las diapositivas cambiadas, y el resto del archivo queda igual.",
                "Las diapositivas se dibujan con las fuentes del sistema: una línea puede partirse en otro sitio que en PowerPoint, pero el archivo guardado es el mismo. Los gráficos y los SmartArt se ven con su imagen de vista previa, o como un recuadro con su nombre.",
              ],
            },
          ],
        },
        {
          id: "fotos-partida",
          title: "Las fotos y los documentos de una partida",
          blocks: [
            {
              type: "p",
              text: "Cada partida (y cada capítulo o recurso) puede llevar sus fotos, planos, PDF, documentos de Word y presentaciones de PowerPoint: el estado de la obra, un detalle constructivo, la ficha técnica de un material, la oferta de un proveedor o un acta.",
            },
            {
              type: "ol",
              items: [
                "Elija la partida en la obra.",
                "Abra la imagen, el PDF, el Word o el PowerPoint en **Documentos → Abrir documento** (uno nuevo, guárdelo antes).",
                "Pulse **Añadir a la partida**.",
              ],
            },
            {
              type: "img",
              src: shot("item-pics"),
              alt: "La pestaña Imágenes y documentos de una partida con un PDF y una foto en miniatura",
              caption: "Abajo, la pestaña **Imágenes y documentos** de la partida: el presupuesto en PDF (su primera página) y una foto, en miniatura.",
            },
            {
              type: "ul",
              items: [
                "Doble clic (o Intro) en una miniatura la abre en su pestaña; **Supr** la quita de la partida (el archivo sigue en su sitio). Se puede deshacer.",
                "La obra guarda la ruta de cada archivo en el **.b30** (tabla `concept_picture`) y en **BC3**: las imágenes en el registro `~G` y los PDF, los Word y los PowerPoint en el `~F` (documentos), que también se leen. Si la obra cambia de carpeta, los archivos se buscan junto a ella.",
              ],
            },
          ],
        },
        {
          id: "carpetas-partida",
          title: "Carpetas y archivos enlazados: lo que dice cada uno",
          blocks: [
            {
              type: "p",
              text: "Una partida también se puede **enlazar** con una carpeta del equipo (la de la obra, la de las fotos de un tramo, la de las ofertas de un proveedor) o con cualquier archivo: un plano DWG, una hoja de cálculo, un vídeo. No se copian: la obra guarda dónde están y la app los lee allí cada vez, así que lo que se añada después a la carpeta también se ve.",
            },
            {
              type: "ol",
              items: [
                "Elija la partida en la obra.",
                "Pulse **Documentos → Enlazar carpeta** (o **Enlazar archivo**), o el botón derecho en la pestaña **Imágenes y documentos** de la partida, y elíjala.",
                "La carpeta aparece en la partida con cuántos archivos tiene; doble clic la abre en su pestaña.",
              ],
            },
            {
              type: "img",
              src: shot("folder"),
              alt: "La carpeta de la obra en su pestaña, con lo que tiene cada archivo",
              caption: "La carpeta **enlazada a la partida 03.01.002** en su pestaña: cada archivo (también los de las subcarpetas) con su tipo, tamaño, fecha y lo que se sacó de él: las páginas y las palabras de un PDF o un Word, las diapositivas de un PowerPoint, las hojas y las celdas con números de un Excel y el tamaño y la fecha de cada foto.",
            },
            {
              type: "table",
              head: ["Archivo", "Qué se lee"],
              rows: [
                ["PDF", "Las páginas y su texto."],
                ["Word (.docx, .docm, .doc)", "El texto, con sus tablas."],
                ["PowerPoint (.pptx, .ppsx, .ppt, .pps)", "Las diapositivas y sus textos."],
                ["Excel (.xlsx, .xlsm, .xls) y CSV", "Las hojas y lo que hay en cada celda (de las fórmulas, el valor que guardó Excel)."],
                ["Fotos (JPEG, PNG, BMP, GIF)", "El tamaño en píxeles y, en las de una cámara o un móvil, la fecha en que se hizo (EXIF)."],
                ["Texto (.txt, .md)", "El texto."],
                ["Lo demás (DWG, vídeos, HEIC…)", "El tipo, el tamaño y la fecha; se abren con su programa."],
              ],
            },
            {
              type: "table",
              head: ["Botón", "Qué hace"],
              rows: [
                ["**Abrir el archivo**", "Abre el archivo elegido en su pestaña (también con doble clic o Intro); un plano DWG o un vídeo, con el programa del sistema."],
                ["**Mostrar en la carpeta**", "Enseña el archivo en el Finder o en el Explorador."],
                ["**Actualizar**", "Vuelve a leer la carpeta; lo que no cambió no se lee otra vez."],
                ["**Buscar en los archivos**", "Busca una palabra en lo que dicen todos los archivos y en sus nombres, sin distinguir mayúsculas ni tildes (⌘/Ctrl + F): quedan los que la tienen, con cuántas veces sale y un trozo de alrededor. Buscar con el texto vacío vuelve a la lista entera."],
                ["**Copiar la lista**", "Copia la lista (o lo encontrado) con lo que tiene cada archivo, separada por tabuladores, para pegarla en Excel."],
                ["**Preguntar a la IA**", "Lleva lo que dicen los archivos (o solo los encontrados) a la próxima pregunta del asistente."],
                ["**Enlazar a la partida, Enlazar el archivo**", "Enlaza la carpeta, o el archivo elegido, a la partida elegida en la obra."],
              ],
            },
            {
              type: "img",
              src: shot("folder-find"),
              alt: "Lo encontrado al buscar «zanja» en los archivos de la carpeta",
              caption: "**Buscar en los archivos** con «zanja»: el Excel de mediciones, las notas de obra y una foto (por su nombre), cada uno con un trozo de lo que dice.",
            },
            {
              type: "p",
              text: "**Preguntar a la IA** pasa a la pestaña **IA** con una pregunta ya escrita (qué dicen los archivos y qué datos sirven para la partida: mediciones, materiales, marcas, precios y plazos), que se puede cambiar antes de enviarla. Lo que dicen los archivos va con esa pregunta, una sola vez, y la IA dice de qué archivo sale cada dato. Para no mandar de más, busque antes: solo van los archivos encontrados.",
            },
            {
              type: "img",
              src: shot("item-links"),
              alt: "La pestaña Imágenes y documentos de una partida con una carpeta, un PDF, una foto y un plano DWG",
              caption: "La pestaña **Imágenes y documentos** de la partida, con la carpeta de la obra (y cuántos archivos tiene), la ficha técnica en PDF, una foto y un plano DWG.",
            },
            {
              type: "ul",
              items: [
                "**Abrir carpeta** (en **Documentos** y en el menú **Archivo**) abre cualquier carpeta en una pestaña sin enlazarla. Los archivos se leen por dentro poco a poco, sin parar la ventana; mientras, su columna dice «Leyendo…».",
                "El botón derecho en la pestaña **Imágenes y documentos**: abrir, mostrar en la carpeta, quitar de la partida (la carpeta sigue en su sitio) y enlazar otra carpeta u otro archivo.",
                "Si una carpeta o un archivo ya no está (se movió, se renombró o está en un disco sin conectar), su tarjeta lo dice en rojo; si la obra cambió de carpeta, se buscan junto a ella.",
                "La obra guarda los enlaces en el **.b30** y en el **BC3** (en el registro `~F`, como los documentos).",
                "No se leen por dentro los archivos de más de 80 MB ni los .xls de Excel 95 o anterior (la lista dice por qué).",
              ],
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 13
    {
      slug: "informes-vista",
      title: "Informes y vista",
      summary: "El resumen de la obra, el modo oscuro, el idioma, el bloqueo con PIN y las preferencias.",
      sections: [
        {
          id: "resumen",
          title: "El resumen de la obra",
          blocks: [
            {
              type: "p",
              text: "**Informes › Resumen** muestra la obra en una página: nombre, propietario, archivo y contenido; los totales (ejecución material, gastos generales, beneficio industrial, ejecución por contrata, IVA y total); la venta con márgenes y el beneficio; las horas; en qué se va el dinero por naturaleza y cada capítulo de coste a venta.",
            },
            {
              type: "img",
              src: shot("summary"),
              alt: "El resumen de la obra",
              caption: "El resumen: totales, márgenes y el reparto del coste.",
            },
          ],
        },
        {
          id: "oscuro",
          title: "Modo claro u oscuro",
          blocks: [
            {
              type: "p",
              text: "**Vista › Modo oscuro** cambia toda la app, el Gantt incluido, a colores oscuros. La elección se recuerda, como los paneles plegados.",
            },
            {
              type: "img",
              src: shot("dark"),
              alt: "La app en modo oscuro",
              caption: "El modo oscuro.",
            },
          ],
        },
        {
          id: "idioma",
          title: "Idioma",
          blocks: [
            {
              type: "p",
              text: "La app está en español y en inglés. La primera vez sigue el idioma del sistema; el menú **Idioma / Language** cambia al otro y se recuerda. Los archivos que exporta son los mismos en los dos idiomas.",
            },
          ],
        },
        {
          id: "pin",
          title: "Bloquear con PIN",
          blocks: [
            {
              type: "p",
              text: "El candado a la derecha de las pestañas de la cinta, **Vista › Bloquear** o **⌘L / Ctrl+L** tapan la obra con una pantalla de bloqueo. La primera vez se elige un PIN de 4 a 12 cifras; **Cambiar PIN** lo cambia pidiendo el actual. Mientras está bloqueada, ningún atajo hace nada.",
            },
            {
              type: "img",
              src: shot("lock"),
              alt: "La pantalla de bloqueo",
              caption: "La sesión bloqueada: la obra queda a salvo hasta escribir el PIN.",
            },
          ],
        },
        {
          id: "preferencias",
          title: "Preferencias y configuración local",
          blocks: [
            {
              type: "p",
              text: "**Vista › Preferencias** (o **Ver › Preferencias…**) guarda en un archivo de configuración local el **idioma**, el **tipo de cálculo de las obras nuevas** (Estándar o APU) y el **modo oscuro**. Con APU por defecto, una obra nueva, el ejemplo y lo que se abre de BC3 o Excel empiezan en APU; una obra guardada en SQLite mantiene el suyo. El idioma nuevo se aplica al volver a abrir la app.",
            },
            {
              type: "table",
              head: ["Clave", "Qué guarda"],
              rows: [
                ["`lang`", "El idioma: `es` o `en`"],
                ["`calc`", "El cálculo de las obras nuevas: `standard` o `apu`"],
                ["`dark`, `panel`, `tree`", "El modo oscuro y los paneles plegados"],
                ["`pin`", "El PIN cifrado: `pbkdf2$100000$sal$resumen` (PBKDF2-HMAC-SHA256 con una sal al azar de 16 bytes y 100.000 vueltas; nunca el PIN)"],
              ],
            },
            {
              type: "note",
              text: "El archivo es `presupuestos.cfg`, en `~/Library/Application Support/DMarlon Studio Demos/` en macOS y en `%APPDATA%\\DMarlon Studio Demos\\` en Windows. Un PIN guardado con una versión anterior sigue valiendo y pasa al formato nuevo la primera vez que se desbloquea.",
            },
          ],
        },
      ],
    },
    // ------------------------------------------------------------------ 14
    {
      slug: "atajos",
      title: "Atajos y preguntas frecuentes",
      summary: "Todos los atajos de teclado y respuestas a las dudas más comunes.",
      sections: [
        {
          id: "atajos",
          title: "Atajos de teclado",
          blocks: [
            {
              type: "table",
              head: ["Atajo (macOS / Windows)", "Acción"],
              rows: [
                ["⌘N / Ctrl+N", "Nuevo: elegir qué crear (presupuesto, documento, hoja, PDF, imagen o presentación)"],
                ["⌘O / Ctrl+O", "Abrir"],
                ["⌘S / Ctrl+S", "Guardar"],
                ["⇧⌘S / Ctrl+Mayús+S", "Guardar como"],
                ["⌘E / Ctrl+E", "Exportar BC3"],
                ["⌘Z / Ctrl+Z", "Deshacer"],
                ["⇧⌘Z / Ctrl+Y", "Rehacer"],
                ["⌘C / Ctrl+C", "Copiar"],
                ["⌘V / Ctrl+V", "Pegar"],
                ["⌘D / Ctrl+D", "Duplicar"],
                ["⌘F / Ctrl+F", "Filtrar el árbol por código o nombre"],
                ["⌘L / Ctrl+L", "Bloquear con PIN"],
                ["Alt+↑", "Subir un nivel (dentro de una partida)"],
                ["Doble clic", "Entrar en una partida o capítulo"],
                ["⌘ / Ctrl + rueda", "Zoom del Gantt"],
                ["Intro, Tab, F2, Supr, flechas", "En la hoja de un libro: editar y moverse como en Excel"],
                ["Intro / F3, Re Pág / Av Pág, Inicio / Fin", "En un PDF: el próximo resultado de Buscar y pasar de página"],
                ["⌘/Ctrl + B, I, U", "En un Word: negrita, cursiva y subrayado"],
                ["Mayús + Intro, ⌘/Ctrl + Intro", "En un Word: salto de línea y salto de página"],
                ["Flechas, Intro / F2, Tab, F5", "En un PowerPoint: pasar de diapositiva, cambiar el texto del cuadro, el cuadro siguiente y presentar"],
                ["⌘/Ctrl + F, Intro", "En una carpeta: buscar en lo que dicen los archivos y abrir el elegido"],
              ],
            },
          ],
        },
        {
          id: "faq",
          title: "Preguntas frecuentes",
          blocks: [
            {
              type: "table",
              head: ["Pregunta", "Respuesta"],
              rows: [
                ["¿Puedo usarla en mi empresa sin pagar?", "Para aprender o probarla, sí. Para el trabajo profesional (presupuestos para clientes, su empresa o como autónomo) necesita la licencia profesional: Ayuda → Licencia…."],
                ["¿Puedo sumar celdas de un Excel en una medición?", "Sí: abra el Excel en **Documentos**, elija las celdas y pulse **Mediciones → Desde Excel** con la partida elegida. La línea se pone al día si cambia el libro."],
                ["¿Cómo comparto una obra?", "Guárdela y envíe el archivo `.b30`; quien lo abra ve lo mismo, con la programación y el seguimiento. Para otro programa de presupuestos, exporte a BC3."],
                ["¿El total importado es el mismo del archivo?", "Sí: la app recalcula desde los recursos con el mismo redondeo que el programa de origen, también los medios auxiliares en porcentaje, y el total sale igual."],
                ["¿Por qué no puedo pegar recursos en un capítulo?", "En un capítulo solo van capítulos y partidas: entre en una partida (doble clic) y pegue allí."],
                ["¿Por qué una tarea tiene holgura negativa?", "Tiene una fecha límite o una restricción que no se cumple: revise su ficha."],
                ["¿Dónde se guardan las preferencias?", "El modo claro u oscuro, los paneles plegados, el idioma, el cálculo por defecto y el PIN cifrado con PBKDF2-SHA256 (nunca el PIN) se guardan en `presupuestos.cfg`, en la carpeta de configuración del usuario, con el modelo de la IA si se cambió; la clave API de la IA va en el Llavero de macOS (en Windows, en su propio archivo solo para el usuario); la obra, siempre en su archivo."],
              ],
            },
          ],
        },
      ],
    },
  ],
};
