# Cambios

Las versiones se llevan en el archivo `VERSION` y se cambian en todas partes
con `node scripts/version.mjs <versión|patch|minor|major>`.

## 1.0.205 — 2026-12-11

- **bim30.com**: en la página de cada obra de ejemplo, un clic en una lámina, en un diagrama o en la vista 3D la abre en grande en una ventana modal; se pasa de una a otra con las flechas (en pantalla o del teclado) o deslizando el dedo, con su número y su nombre, zoom a tamaño real, descarga y Esc para cerrar.

## 1.0.204 — 2026-12-11

- **Presupuestos de obra (C++): la base de precios, a mano en el presupuesto.** En el borde derecho hay ahora una franja **Base de precios**: con el visor BIM plegado va debajo de la suya, y con el visor abierto, a su derecha. Un clic pone al lado del presupuesto la base que se importó o se abrió en la pestaña **Base de precios** (su árbol, el buscador y la ficha), lista para arrastrar sus partidas a los capítulos. El botón **Base al lado** está también en la pestaña **Inicio**.
- **Manual** y capturas al día.

## 1.0.203 — 2026-12-11

- **Décima obra de ejemplo**: una **casa sobre una cascada**, inspirada en la Casa de la Cascada de Frank Lloyd Wright y redibujada con planos propios y aproximados, hecha entera por la API (`scripts/examples/casa_cascada.py`, 322 llamadas en la primera pasada): tres niveles (395 m² y 190 m² de terrazas) sobre un arroyo que cae 4,50 m; **veinte láminas** A3 (emplazamiento con las curvas de nivel de un levantamiento de 613 puntos, nivel del arroyo con los machones y su cimentación, las tres plantas, cubiertas, alzados sur y oeste, secciones A-A y B-B, perfiles del arroyo y de la cascada, planta de estructura, los dos **voladizos calculados** por la app —la viga V1 de 40×120 que vuela 5,50 m y la V2 de 40×100 que vuela 5,00 m— con sus cargas, flectores, cortantes, deformada y reacciones, y las instalaciones de **electricidad**, **fontanería y saneamiento** y **climatización**); el modelo 3D con el terreno, el arroyo, la cascada y la poza; el presupuesto de 41 partidas medido desde los planos, la programación, la memoria con el cálculo y el armado de los voladizos y los cuadros en Excel. Publicada en bim30.com.
- **Presupuestos de obra (C++)**: en la imagen para el render (y en `POST /api/v1/render`), un plano con **terreno** enseña también lo que queda por debajo de la cota 0 (un cauce, una poza, un sótano en ladera): lo enterrado lo tapa el propio terreno. Sin terreno, lo de debajo de la cota 0 sigue sin verse.
- `publish_example.py` enlaza las partidas con todas las láminas en que se miden, no solo con las diez primeras.
- **Manual**: la vista 3D explica las cotas de base y el terreno en el render.

## 1.0.202 — 2026-12-11

- **Presupuestos de obra (C++): SIG** en el CAD, en una pestaña nueva. **Ubicar** da al origen del plano una latitud, una longitud y un giro, y debajo del dibujo se ve un **mapa de fondo**: OpenStreetMap, satélite, topográfico (OpenTopoMap) o cualquier servidor de teselas `{z}/{x}/{y}` (también `file://`), con su **opacidad**. Las teselas se descargan en segundo plano y se guardan en la caché (`DMS_GIS_CACHE`; `DMS_GIS_OFFLINE` no descarga nada). La proyección es local (Mercator con su escala en la latitud del origen): las medidas del plano son las del terreno.
- **Datos en cada objeto** (`clave = valor`): **Punto con datos**, **Datos** de lo elegido, y el panel lateral da la latitud y la longitud de los puntos y la lista de sus datos. **Colorear por un dato** (números en 5 intervalos iguales; textos, un color por valor) con leyenda, y **Rótulos** por otro dato. Se guardan con el plano, en el `.b30` y en el JSON de dibujo (`"d"` en cada objeto y la operación `gis`).
- **Importar GeoJSON o CSV** (latitud y longitud, separado por comas, punto y coma o tabuladores) con todas sus propiedades como datos, y **exportar GeoJSON** lo elegido o el plano entero.
- **Láminas con el mapa**: en PNG y en PDF, el mapa en toda la zona del dibujo, los rellenos y los puntos con su color, los rótulos, la leyenda, el norte y la atribución. Las imágenes del PDF van comprimidas (deflate con códigos de Huffman propios de cada bloque) y, si varias láminas tienen el mismo mapa, se guarda una sola vez.
- **API**: nuevas rutas `GET`, `PUT` y `PATCH /plans/{n}/gis` (ubicación, mapa, opacidad, `color_by`, `label_by`; las claves de los datos y la leyenda con cuántos hay de cada), `GET /plans/{n}/gis/geojson` y `POST /plans/{n}/gis/points` (`points` con `lat`, `lon` y `data`, un `geojson` o un `csv`); `POST /export` acepta `geojson`; una medición desde el plano acepta un filtro `data` y la partida mide solo los objetos con esos datos; `POST /screenshot` con la vista `gis`. Nuevas herramientas MCP `get_gis`, `set_gis` y `add_gis_points` (46).
- **Novena obra de ejemplo**: la **renovación del alumbrado público y el arbolado de un barrio** (unas manzanas de Chamberí, en Madrid), hecha entera por la API (`scripts/examples/alumbrado_barrio.py`, 205 llamadas) sobre las calles de OpenStreetMap: 239 farolas (153 se sustituyen por LED, 60 se mantienen y 26 son nuevas, de 26,81 kW a 11,36 kW), 236 árboles por especie y actuación, el mobiliario de la plaza de Olavide, 3 cuadros con sus circuitos y 495 m de canalización; ocho láminas A3 sobre el mapa, el presupuesto medido por datos, la programación, la memoria, el inventario en Excel y en GeoJSON. Publicada en bim30.com.
- **Manual** con la sección «SIG: el plano sobre un mapa, con datos en cada objeto», la página de la demo con su ficha y la captura de la pestaña SIG.

## 1.0.201 — 2026-12-11

- **Presupuestos de obra (C++): piezas en STL** en el CAD. **Importar STL** (pestaña **Plano**, o **Archivo → Abrir** un `.stl`, que hace un plano nuevo en milímetros) lee STL en texto o binario, con varios sólidos, en mm, cm, m, pulgadas o pies. La pieza entra como una **malla**, un objeto nuevo del plano: en **planta** es la pieza misma, que se ve en la vista 3D a su cota y se mide (**volumen** y **superficie**: una partida vinculada a una malla los toma, y con un factor, por ejemplo, los kilos de filamento); en **alzado**, **lateral** e **isométrica** la app la dibuja con las **aristas ocultas quitadas** (bordes, contorno y pliegues de más de 25°), lista para las láminas. Las mallas se mueven, giran, escalan y hacen simetría, se guardan con la obra y van al DXF (la planta como `3DFACE`, las otras vistas como líneas). El panel da su vista, los triángulos, el tamaño y el volumen, o dice que está abierta. **Exportar STL** escribe lo elegido o el plano entero en STL binario, en mm: las mallas y también los muros, los forjados y los demás objetos con altura.
- **Láminas en milímetros**: en los planos en mm o cm, las escalas empiezan en 1:1, 1:2 y 1:5, el cajetín dice **Milímetros** o **Centímetros** y la barra de escala va en mm; la vista 3D se acerca a las piezas pequeñas.
- **API**: nuevas rutas `GET /plans/{n}/stl` (las mallas con su vista, triángulos, tamaño, superficie y volumen), `POST /plans/{n}/stl` (importar desde `path`, `data` en base64 o `text`, con `views`, `units`, `at`, `gap`, `keep_position`, `layer`, `name`, `material` y `color`; con un índice nuevo y `plan_name`, en un plano nuevo en mm) y `POST /plans/{n}/stl/export`; `POST /export` acepta `stl`, y `GET /plans/{n}` deja fuera los vértices de las mallas salvo con `?mesh=1`. Nuevas herramientas MCP `import_stl` y `export_stl` (43).
- **Octava obra de ejemplo**: un **brazo robótico de escritorio impreso en 3D** (4 ejes y pinza, alcance de 340 mm), hecho entero por la API (`scripts/examples/brazo_robotico.py`, 167 llamadas): las ocho piezas en STL, cada una importada en cuatro vistas; nueve láminas (conjunto, despiece, base y plato, brazo y antebrazo, muñeca y pinza, bandejas de impresión, esquema eléctrico, alcance y lista de piezas); el modelo 3D montado con sus cinco servos; el presupuesto de 14 partidas con los kilos de PETG medidos desde el volumen de cada pieza y los servos contados en el modelo; la programación, la memoria, la lista de piezas en Excel y el conjunto exportado otra vez a STL por la app. Para bim30.com.
- Las demos en dos idiomas ya no abren el ejecutable del otro idioma cuando corren un guion de la API (`DMS_BUDGET_SCRIPT`) o con `DMS_LANG_KEEP`: el guion se hace en el idioma del ejecutable que se lanza.
- **Manual** con la sección «Piezas en STL», la página de la demo con su ficha y las capturas al día.

## 1.0.200 — 2026-12-11

- **Presupuestos de obra (C++): carreteras** en la pestaña **Tierras** del CAD. Una carretera es un **eje** (línea, polilínea o arco de la capa `EJE`) con su **sección tipo** (ancho de la plataforma y bombeo), un **paso** entre perfiles, el PK de origen y la **rasante**: vértices `[PK, cota, acuerdo]` con rectas y **acuerdos parabólicos**. La app pone un perfil cada paso sobre el terreno: la cota de la rasante, la plataforma con su bombeo y los **taludes** de desmonte y de terraplén hasta cortar el terreno (con su pie), las **áreas** de desmonte y de terraplén, los **volúmenes** por la media de las áreas y el **diagrama de masas**; el desmonte, el terraplén y la superficie afectada de las carreteras se suman a los de la parcela. En planta, la plataforma en gris, los taludes por su altura, el pie de los taludes y los **PK** cada 100 m (cada 500 m si pasa de 20 km); en la vista 3D, la carretera recorta el terreno. Una partida vinculada al eje mide el desmonte, el terraplén y la superficie afectada de su carretera.
- **Perfiles de carretera**: el **longitudinal**, con el terreno, la rasante, los vértices (PK, cota y acuerdo), los extremos de los acuerdos, las **pendientes** en % y la guitarra de PK, terreno, rasante y diferencias; y los **transversales**, cada tantos metros o en los PK que se digan, con la plataforma, los taludes, el rayado, las áreas y la guitarra de distancias al eje y cotas, nombrados por su PK.
- **Láminas**: una **ventana** (`{"op":"window","box":[x0,y0,x1,y1]}` en el JSON de dibujo, guardada con el plano) recorta la lámina a un tramo; las escalas llegan a 1:10.000, 1:20.000, 1:25.000 y 1:50.000, con la escala gráfica a su medida.
- **API**: `PUT /plans/{n}/earth` con `roads` (por `axis` o por `axis_points`, que dibuja el eje); `GET /plans/{n}/earth` da cada carretera con su longitud, sus perfiles, el desmonte, el terraplén y el balance; nueva ruta `GET /plans/{n}/earth/road?axis=&every=` con la tabla de perfiles (PK, X, Y, terreno, rasante, diferencia, áreas, dónde cortan los taludes, volúmenes acumulados y masas); `POST /plans/{n}/earth/section` con `road` dibuja el longitudinal (`profile: true`, `from`, `to`) o los transversales (`every` o `stations`, `half_width`). Nueva herramienta MCP `get_road` (41 herramientas) y `earth_sections` con carreteras.
- **Séptima obra de ejemplo**: una **carretera de 10 km** entre dos núcleos, hecha entera por la API (`scripts/examples/carretera.py`, unas 310 llamadas): el levantamiento del pasillo (6.953 puntos), el eje con cuatro curvas, la rasante con sus acuerdos, un perfil cada 20 m, cuatro obras de drenaje transversal, catorce láminas (planta general, cuatro plantas por tramos, cuatro perfiles longitudinales, perfiles transversales cada 500 m, sección tipo y firme, diagrama de masas y esquema de la obra), la vista 3D del paso del arroyo, el presupuesto de 27 partidas medido desde el eje, la programación y la memoria, publicada en bim30.com con la tabla de la carretera. Los ejemplos pueden enseñar más de diez láminas.
- **Manual** con la sección de las carreteras, la página de la demo con su ficha, y en bim30.com la pregunta «¿Diseña carreteras?», la tarjeta de la portada, las novedades y el dossier con las siete obras.

## 1.0.199 — 2026-12-11

- **Web (bim30.com): dossier de BIM30**, en el menú de arriba (Dossier / Brochure) y en `/dossier` y `/en/dossier`: ocho hojas A4 apaisadas al estilo de un folleto abierto, en turquesa y blanco, con lo que ofrece la app (presupuesto, planos y BIM, obra), el recorrido de una obra de la descarga a la entrega, del plano al presupuesto (arquitectura, estructura y tierras), la programación (Gantt, curva S y certificaciones), la IA y la API, las seis obras de ejemplo, los formatos y la licencia. Las hojas se miden en proporción a su ancho, así la página y el PDF son iguales; el PDF (español e inglés) se descarga desde la página y se rehace con `scripts/dossier-pdf.sh`.

## 1.0.198 — 2026-12-11

- **Presupuestos de obra (C++)**: nueva pestaña **Tierras** en el CAD, el **movimiento de tierras** de ERPSqlite. Los **puntos del terreno** se dan con un clic y su cota (`TPUNTO`), se importan de un CSV, TXT o XYZ (o se pegan) o se carga el ejemplo; la app los **triangula** (Delaunay) y, con una **rasante** (`RASANTE 101,5`) o unas **plataformas** a su cota (polilíneas cerradas en la capa `PLATAFORMAS`: `PLATAFORMA 104,5`), calcula el **desmonte** y el **terraplén** con sus **taludes** (`TALUD 1 1,5`), lo que sobra **esponjado** (`ESPONJ 1,25`) o lo que falta, y la **superficie afectada**, en total y por plataforma. Se ven las zonas por profundidades, las **curvas de nivel** del terreno y del terreno acabado y los puntos con su cota; **Perfil** dibuja el perfil de una línea con el rayado y la guitarra de distancias, cotas y diferencias, y **Crear partidas** hace el capítulo (desbroce, excavación, terraplén y transporte o préstamo) medido desde el terreno. Las mediciones nuevas `desmonte`, `terraplén`, `transporte`, `préstamo` y `superficie afectada` se ponen al día si cambia el terreno o una plataforma; las láminas sacan la leyenda del desmonte y del terraplén con los volúmenes, y la vista 3D, el terreno acabado en colores.
- **API para una IA**: `GET`/`PUT /plans/{n}/earth` (puntos, rasante, taludes, esponjamiento, plataformas y lo que se ve; los volúmenes, también por plataforma), `POST /plans/{n}/earth/section` (perfiles en un plano nuevo o en uno dado, en `columns` columnas) y `POST /plans/{n}/earth/items`; las mediciones desde el plano aceptan `cut`, `fill`, `haul`, `borrow` y `earth-area`, y la captura, la vista `earth`. Ya son 40 herramientas MCP. Las láminas eligen también las escalas 1:1250, 1:1500 y 1:2500.
- **Web (bim30.com): sexta obra de ejemplo, «Movimiento de tierras de una parcela de 5 ha»**: 250 × 200 m con un cerro, una loma y una vaguada, para una nave logística, su patio y una balsa de laminación. Hecha entera por la API (`scripts/examples/movimiento_tierras.py`): el levantamiento de 546 puntos, tres plataformas con sus taludes, 23.617 m³ de desmonte y 21.685 m³ de terraplén, ocho láminas (topografía, plataformas, desmonte y terraplén, perfiles longitudinales y transversales, perfiles de la balsa, replanteo y circulación de tierras), el presupuesto medido desde el terreno, la programación con duraciones que salen de los volúmenes, la memoria con el balance de tierras y los cuadros de puntos y volúmenes en Excel. Su página tiene una sección y una diapositiva del movimiento de tierras.
- Su manual en PDF trae el capítulo «Movimiento de tierras».

## 1.0.197 — 2026-12-11

- **Presupuestos de obra (C++)**: **la IA ve la app**. Nueva ruta de la API `POST /api/v1/screenshot`: una captura PNG de la ventana en la vista que se pida (el presupuesto en una partida, dentro de una partida, el Gantt, los recursos, la curva S, el resumen, el banco de precios, la certificación, la IA, un plano, su vista 3D o los diagramas de su cálculo), con lo elegido por capa o por nombre BIM, la cámara 3D y, con `item` en un plano, los objetos que miden la partida. La herramienta MCP `screenshot` devuelve además la imagen, para que el asistente compruebe lo que ha hecho; vale con un token de solo lectura. Ya son 36 herramientas MCP. En los guiones (`DMS_BUDGET_SCRIPT`), la barra de estado enseña la ruta de una app instalada.
- **Web (bim30.com): Blog**, en el menú de arriba, con cuatro artículos en español e inglés, cada uno con más de 15 capturas de la app hechas por la nueva ruta (`scripts/blog/blog_shots.py`): **cómo integrar la IA** (el asistente, los servidores MCP y la API, con las cinco obras de ejemplo), **cómo usar la API** (una caseta de jardín construida llamada a llamada, con una captura después de cada paso), **cómo vincular el presupuesto con los planos** (volúmenes, áreas, caras de muro, puertas, longitudes y unidades por su nombre BIM) y **del presupuesto a la programación** (Gantt, ruta crítica, recursos, curva S y certificación).
- Su manual en PDF trae la captura por la API.

## 1.0.196 — 2026-12-11

- **Web (bim30.com): quinta obra de ejemplo, «Lancha con flybridge»**: una lancha de recreo de 12,40 m de casco (13,30 m con la plataforma de baño) y 4,05 m de manga, casco planeador en V de fibra de vidrio y dos motores diésel de 370 kW con línea de ejes. Hecha entera por la API de la app (`scripts/examples/lancha_flybridge.py`): el guion calcula las formas del casco y, de integrar sus secciones, el desplazamiento (13,1 t), el centro de carena, la estabilidad inicial (GM 1,71 m) y la superficie mojada. Diez láminas A3: perfil exterior, planta de cubierta, flybridge, cubierta principal (salón, cocina y gobierno interior), cubierta inferior (dos camarotes, aseo y cámara de máquinas), plano de formas, sección maestra y estructura (largueros, varengas y mamparos), cámara de máquinas y propulsión, instalaciones (electricidad y fontanería) y pesos y prestaciones (el cuadro de pesos y la curva de velocidad por la fórmula de Crouch: 29,6 nudos de máxima y 25,6 de crucero). El presupuesto se mide desde los planos (el casco, por su planta por el factor que sale de las formas; los motores, las hélices, los depósitos, los puntos de luz y los equipos, por su nombre BIM; el cableado y las tuberías, por la longitud de sus capas), con la programación de la construcción, la memoria en Word, el cuadro de pesos en Excel y la vista 3D con la obra viva y la flotación.
- **Presupuestos de obra (C++)**: en la vista 3D, los **contornos curvos se ven lisos**: en una polilínea cerrada de muchos puntos (un círculo, una elipse, un casco), entre dos tramos que giran poco no se dibuja la arista vertical.
- **Web (bim30.com)**: el **menú de arriba en el móvil** (un botón que abre todos los enlaces y Descargar); en las obras de ejemplo, la superficie de cada fila puede llevar su unidad (la luz del puente, en m) y una obra puede dar su propia cifra de cabecera (la eslora de la lancha).
- Su manual en PDF trae los contornos curvos lisos en la vista 3D.

## 1.0.195 — 2026-12-11

- **Web (bim30.com): cuarta obra de ejemplo, «Puente Bailey»**: un puente de paneles tipo Bailey de 30,48 m de luz y 3,28 m de calzada sobre un río, con dos celosías de dos pisos a cada lado y cordones de refuerzo (doble-doble reforzado, 80 paneles), sobre dos estribos de hormigón armado. Hecho entero por la API de la app (`scripts/examples/puente_bailey.py`). Diez láminas A3: planta y emplazamiento, alzado, sección transversal, la celosía de cálculo y las cinco del **cálculo** (cargas, axiles, cortantes, flectores, deformada y reacciones), y los estribos. El **cálculo de la celosía** de un lado (142 barras, pasadores en las uniones de los paneles) con el peso propio, la sobrecarga de la calzada y un camión de 30 t con impacto en el centro y junto al apoyo (dos combinaciones de estado límite último y una de servicio para la flecha); todas las barras pasan la comprobación del acero. El presupuesto se mide desde los planos: paneles, pasadores, postes, cordones de refuerzo, traviesas, bastidores y tirantes, contados por su nombre BIM; el tablero y los largueros, por su superficie y su longitud; los estribos, por su volumen. Con la programación (el lanzamiento del puente incluido), la memoria descriptiva y de cálculo en Word, el cálculo en Excel y la vista 3D con el cauce y las orillas en bancales.
- **Presupuestos de obra (C++)**: **secciones de varios perfiles iguales** en el cálculo de estructuras: un número delante del perfil los junta, separados y unidos con presillas (`EST 4UPN100` son cuatro UPN 100, con cuatro veces el área y la inercia, y pandean con el radio de giro del eje fuerte de cada uno).
- **Presupuestos de obra (C++)**: los **rótulos del cálculo ya no se pisan**: los de cargas juntas se escalonan y, en los diagramas de axiles, cortantes y flectores, si dos valores caen en el mismo sitio se queda el mayor; vale en el plano y en las láminas que dibuja la API.
- Su manual en PDF trae las secciones de varios perfiles y cómo se colocan los rótulos.

## 1.0.194 — 2026-12-10

- **Web (bim30.com): tercera obra de ejemplo, «Casa de una planta: proyecto eléctrico»**: el proyecto eléctrico de una casa de 160 m² (tres dormitorios, dos baños, salón comedor, cocina, despacho y lavadero), hecho entero por la API de la app (`scripts/examples/casa_electrica.py`). Siete láminas A3: distribución y superficies, alumbrado (downlights, plafones, colgantes, apliques, interruptores y conmutadores con sus mandos, detectores de humo y extractores), tomas de corriente y usos (uso general, zonas húmedas, cocina y horno, lavadora, lavavajillas, termo, secadora y la bomba de calor con cuatro unidades interiores), canalizaciones (la línea de cada circuito en árbol desde el cuadro), esquema unifilar (IGA de 40 A, protector de sobretensiones, tres diferenciales de 30 mA, AFDD en los circuitos de los dormitorios y un interruptor automático por circuito), acometida, derivación individual y puesta a tierra, y la leyenda con las alturas de montaje. Once circuitos calculados con la ITC-BT-25 (previsión, protección, sección por intensidad y caída de tensión tramo a tramo), la derivación individual y la resistencia de la puesta a tierra. El presupuesto se mide desde los planos: los mecanismos, las luminarias y los aparatos del cuadro, contados por su nombre BIM; los cables, por la longitud de la línea de cada circuito. Con la programación, la memoria técnica en Word, el cálculo de los circuitos en Excel y la vista 3D; su página en bim30.com tiene una sección y una diapositiva del cálculo eléctrico.

## 1.0.193 — 2026-12-10

- **Web (bim30.com): segunda obra de ejemplo, «Nave industrial con cerchas Pratt»**: 720 m² (20 × 36 m), siete pórticos de pilares HEB 240 con cerchas Pratt de angulares dobles, cerramiento y cubierta de panel sándwich y solera de hormigón. Hecha entera por la API de la app (`scripts/examples/nave_industrial.py`): diez láminas (planta general, cubierta, alzados, pórtico tipo, cimentación y pluviales, y las cinco del **cálculo**: cargas, axiles, cortantes, flectores, deformada y reacciones), el **cálculo del pórtico** con tres combinaciones de estado límite último y una de servicio (puestas con `PUT /plans/{n}/structure` y calculadas con `/analyze`), la vista 3D, el presupuesto medido desde los planos (el acero, por la longitud de cada sección del pórtico por su peso y por los pórticos), la programación, la **memoria descriptiva y de cálculo** en Word y el cálculo barra a barra en Excel. Su página tiene una sección «Cálculo de la estructura» con las combinaciones, el aprovechamiento de cada sección y los diagramas.
- **Presupuestos de obra (C++)**: **tejados a dos aguas** en el CAD (la pendiente en negativo: `PEND -6`, o `"pt": -6` en el JSON): la cumbrera de punta a punta del lado largo y dos piñones verticales; se miden en verdadera magnitud y el render con IA los respeta. Nuevo material **panel metálico** (panel sándwich o chapa, en bandas de 1 m).
- Su manual en PDF trae los tejados a dos aguas y el material nuevo.

## 1.0.192 — 2026-12-10

- **Presupuestos de obra (C++)**: nueva pestaña **Estructura** en el CAD, el **cálculo de estructuras** de ERPSqlite (método de la rigidez, pórticos y cerchas planas). Las **barras** son las líneas de las capas `EST <sección>`: perfiles de acero (`IPE`, `HEB`, `UPN`, `SHS`, `RHS`, `CHS`, `L` y `2L`) o secciones b × h en cm, con su módulo elástico. Se ponen **apoyos** (empotrado, articulado, deslizante), **rótulas**, **cargas puntuales** (o momentos) y **repartidas** (uniformes, triangulares o trapeciales) con un clic o con órdenes (`BARRA IPE200`, `EMP`, `ART`, `DESX`, `ROTULA`, `CARGA 10 abajo`, `CREP 5 abajo`, `CALC`, `DIAG M`). **Calcular** dice si es isostática, hiperestática (y su grado) o inestable, y dibuja los **axiles** (tracción en rojo, compresión en azul), **cortantes**, **flectores**, la **deformada** y las **reacciones**, con la **comprobación del acero** (S275, pandeo curva b más flexión). Todo se guarda con el plano y se deshace.
- **API para una IA**: `GET`/`PUT /plans/{n}/structure` (barras, apoyos, rótulas y cargas) y `GET`/`POST /plans/{n}/analyze` (clasificación, reacciones, axil, cortante y flector máximos de cada barra, flecha y aprovechamiento del acero); con `draw`, los diagramas se escriben como capas, en el mismo plano o en uno nuevo, para las **láminas**. Ya son 34 herramientas MCP.
- Su manual en PDF trae, en el capítulo del plano, la sección «Cálculo de estructuras».

## 1.0.191 — 2026-12-10

- **Web: menú «Ejemplos»** (también en inglés, «Examples») con obras completas hechas con la app de presupuestos. La primera, **Casa mediterránea de dos plantas** (3 dormitorios, 3 baños, porche, terraza y galería de servicio), redibujada a partir de la planta comercial de un modelo de casa publicado en internet, con medidas aproximadas y planos propios: **diez láminas** (plantas baja y alta, cubierta, tres alzados, corte, cimentación, electricidad y agua y alcantarillado) en PDF, PNG y DXF, la **vista 3D** del modelo, el **presupuesto** medido desde los planos (11 capítulos, 33 partidas), la **programación** (122 días laborables, con vínculos y esperas de fraguado), la **memoria descriptiva** en Word, el cuadro de superficies y la programación en Excel, y la obra `.b30`. Todo se descarga en un **.zip** o archivo por archivo, y tiene su página y una **presentación** en diapositivas que se imprime en A4 apaisado. La sección **«Presupuesto enlazado con los planos»** enseña las 18 partidas medidas en los planos: al elegir una se ve su lámina con los objetos que la miden en naranja y sus líneas de medición (plano, medida, objetos y parcial).
- **Presupuestos de obra (C++)**: **Láminas PDF** (pestaña Plano). Todos los planos de la obra en láminas **A3 apaisadas** en un solo PDF vectorial, con el dibujo a la mayor escala normal que cabe, un **cajetín** (obra, plano, escala, número de lámina, fecha, unidades) y una **barra de escala**.
- **Tejados a cuatro aguas** en el CAD: una polilínea cerrada con **pendiente** (orden `PEND <grados>`, o `"pt"` en el JSON) se levanta en la vista 3D como tejado (dos faldones y dos limas en un rectángulo, una pirámide en otra forma), con la teja colocada a lo largo del alero, y su superficie se mide en **verdadera magnitud**; el render con IA sabe que son tejados inclinados. Las juntas de los materiales ya no salen fuera de la cara.
- La **ruta desde la que se ejecuta la app** sale a la derecha de la barra de estado (acortada si no cabe; entera al dejar el ratón encima): un clic la copia, por ejemplo para configurar el puente de Claude Desktop.
- **API para una IA**: las láminas (`plans-pdf`) y cada una en PNG (`plan-png`) en `POST /export`, que crea la carpeta si no existe; **medir desde un plano** (`POST /items/{código}/measurements` con `plan`, `layer`, `bim` o `ids` y `measure`), con su vínculo como **Vincular a la partida**; el **render** con IA de la vista 3D (`POST /render` y `GET /render`, con `yaw`, `pitch` y `zoom`, o solo la vista con `snapshot`, sin llamar a nadie); `plan-png` con `item` resalta en naranja los objetos que miden esa partida; las mediciones de `GET /items/{código}` dicen su plano, su medida y cuántos objetos; `POST /plans/{n}/draw` puede renombrar el plano. Ya son 31 herramientas MCP. Las tablas de Word desde Markdown aceptan **negrita** en las celdas.
- Con `DMS_BUDGET_SCRIPT` la app hace sin ventana una lista de llamadas a su API (y guarda las respuestas que se piden, creando su carpeta): así se construye entera la obra de ejemplo (`scripts/examples/casa_mediterranea.py`).
- Su manual en PDF trae, en el capítulo del plano, la sección «Láminas PDF» y los tejados, y en «API para una IA» las rutas nuevas.

## 1.0.190 — 2026-12-10

- **Presupuestos de obra (C++)**: **API para una IA** (pestaña IA). Cualquier asistente (Claude Code, Claude Desktop, ChatGPT, Gemini u otro que haga llamadas HTTP o use MCP) se conecta a la app y trabaja en la obra abierta: **dibuja los planos** (JSON del CAD), **crea el presupuesto** (capítulos, partidas, recursos, mediciones, precios o copiados de la base de precios), **lo programa** (fecha de comienzo, semana laboral, duraciones, vínculos FS/SS/FF/SF y avance; un vínculo en bucle se deshace), **escribe la documentación** en Word (desde Markdown, con títulos, listas, negrita y tablas) y Excel (columnas y filas) y la abre en la app, **exporta** (PDF, Excel, BC3, Word, PowerPoint, XML de programación y DXF) y guarda. Son una API REST en `/api/v1` y un servidor MCP en `/mcp` con 29 herramientas, solo en este equipo (127.0.0.1, puerto 7130). Cada asistente entra con su **token** (nombre, caducidad de 30 o 90 días o ninguna, y solo lectura si se quiere); la app guarda solo su huella SHA-256. **Copiar la guía para la IA** copia una guía con el token, los pasos y todas las rutas para pegarla en el chat de cualquier IA (o **Guardar la guía…** en `BIM30-API.md`). Cada cambio se ve al momento, la barra de estado dice qué hizo la IA y todo se deshace. Para Claude Desktop, la propia app hace de puente MCP por stdio.
- Su manual en PDF explica la API en el capítulo del asistente IA («API para una IA»).

## 1.0.189 — 2026-12-10

- **Presupuestos de obra (C++)**: la **base de precios al lado del presupuesto**. **Base al lado** (en Presupuesto, Base de precios y Vista) la pone a la derecha, de arriba abajo, con su árbol, su buscador y una ficha estrecha (precio por unidad, mano de obra y rendimiento por jornada); se oculta con el mismo botón y la app lo recuerda. **Arrastre** una partida o un capítulo de la base a un capítulo del árbol del presupuesto (entra al final), a una partida (entra detrás, en su capítulo) o a la tabla; un recurso, a una partida. El destino se marca mientras arrastra y se deshace como todo lo demás.
- Su manual en PDF explica la base al lado y el arrastre en «La base de precios».

## 1.0.188 — 2026-12-10

- **Presupuestos de obra (C++)**: nueva pestaña **Base de precios**. Abre aparte una obra (`.b30`), un **BC3** o un Excel como **base de conceptos** (también la obra abierta o la base del ejemplo; varias a la vez, que se vuelven a abrir solas), con un árbol de capítulos y partidas y un buscador por código o descripción. Cada partida enseña su **ficha**: dónde está, código, naturaleza, descripción, **precio por unidad**, la **mano de obra** en horas por unidad, lo que rinde el oficio principal en una **jornada** de 8 horas y el **descompuesto por grupos** (mano de obra, equipo, materiales, otros) con subtotales y coste directo. **Copiar al presupuesto** (o un doble clic) lleva un capítulo o una partida, con todo su descompuesto, al capítulo que se ve, y un recurso a la partida elegida; los recursos que ya están iguales se usan, y se deshace. Funciona sin ninguna obra abierta: al copiar se crea una.
- La ventana de **Servidores MCP** ya no tapa la lista con su explicación; en una ventana estrecha, las pestañas de la cinta se juntan para caber.
- Su manual en PDF trae el capítulo «La base de precios», con un ejemplo paso a paso.

## 1.0.187 — 2026-12-10

- **Presupuestos de obra (C++)**: el **asistente IA trabaja con cualquier servicio**, no solo con Claude. En **Clave API** se elige el servicio (Anthropic, OpenAI, Google Gemini, OpenRouter, DeepSeek, Mistral, Groq, Ollama o LM Studio en el propio equipo, u otro compatible con OpenAI con su URL), su clave (en el Llavero, una por servicio) y el modelo, de la lista que da el propio servicio. Todos contestan en directo y usan las herramientas de los servidores MCP: con Claude, los de internet los conecta Anthropic; con los demás, la app los llama por HTTP y devuelve el resultado. Los de este equipo (Ollama, LM Studio) no piden clave y la obra no sale del equipo. Los mensajes de error dicen qué servicio falló.
- **Importar de Claude** lee también los servidores MCP de **Claude Code** (`~/.claude.json`, también los de cada proyecto, con su token), además de los de Claude Desktop; si no hay ninguno, explica que los conectores de claude.ai no se pueden importar.
- Su manual en PDF trae la sección «El servicio de IA y la clave» con los servicios, sus claves y sus modelos.

## 1.0.186 — 2026-12-10

- **Presupuestos de obra (C++)**: **materiales** en el CAD. Cada objeto puede llevar un material (ladrillo, bloque de hormigón, hormigón, piedra, baldosa, madera, césped, vidrio, enlucido o teja) con el botón **Material** o la orden `MAT ladrillo` (`MAT -` lo quita), con deshacer. La vista 3D lo enseña con su color y sus juntas (hiladas, piezas, tablas), que de lejos se juntan para que no salga un borrón, y el panel de la derecha dice el material de lo elegido. Se guarda con la obra y va en el JSON (`"mt"`, también en `set`). En el ejemplo, las fachadas son de ladrillo, los tabiques enlucidos, el núcleo de bloque y la estructura de hormigón.
- **Render con IA**: convierte la vista 3D en una foto realista con **Google Gemini** u **OpenAI** (cada uno con su clave, guardada en el Llavero). Se elige la luz (día soleado, atardecer, nublado o noche), jardín, coche, personas y una indicación libre. Se manda la vista a 1536 × 1024 sin resaltar nada ni lo enterrado, con una descripción que pide la misma geometría y los mismos huecos y nombra los materiales; si el modelo no está en la cuenta, prueba el siguiente. La foto se guarda junto a la obra, va a las fotos de la partida elegida (o de la obra) y se abre en su pestaña.
- **Destino C++**: los diálogos propios de la app (ajustes, claves, JSON) también salen centrados sobre su ventana.
- Su manual en PDF trae la sección «Materiales y render con IA», con capturas nuevas en español e inglés.

## 1.0.185 — 2026-12-10

- **Presupuestos de obra (C++)**: **vista 3D** del plano. El botón **Vista 3D** (en las pestañas Plano y Arquitectura, o la orden `3D`) enseña los muros con su altura y sus huecos (mochetas, dinteles y alféizares), las puertas con su hoja, las ventanas con su vidrio translúcido, los forjados y las zapatas a su cota, y lo demás con altura extruido con el color de su capa. Se gira arrastrando, se desplaza con ⇧ o el botón central y se acerca con la rueda; un clic elige el objeto, que se puede vincular a una partida igual que en planta, y la partida elegida se resalta también en 3D. **Corte a 1,5 m** corta el edificio para ver la planta por dentro, con lo cortado en gris oscuro. `2D` (o cualquier orden de dibujo) vuelve a la planta.
- La imagen se hace con un z-buffer (cada píxel con su profundidad), al doble de tamaño y reducida para que los bordes salgan suaves; al girar va a tamaño normal para ir más rápido.
- El ejemplo: las fachadas tienen las ventanas de sus cuatro plantas, el forjado queda bajo la cota 0 y el vaciado del sótano y las zapatas por debajo (las mediciones no cambian salvo la fachada, que descuenta ahora sus 16 ventanas).
- **Destino C++**: los avisos (guardar cambios, borrar, preguntas) salen centrados sobre la ventana de la app y no donde está el ratón.
- Su manual en PDF trae la sección «La vista 3D», con capturas nuevas en español e inglés.

## 1.0.184 — 2026-12-10

- **Presupuestos de obra (C++)**: **muros, puertas y ventanas** en el CAD de la obra (segunda fase, como en ERPSqlite). La pestaña nueva **Arquitectura** de la cinta dibuja **muros** con espesor y altura (esquinas en inglete; un número cambia el espesor y `H` la altura), **habitaciones** de cuatro muros de una vez, **puertas** (de una hoja, de dos, correderas o de garaje, con su hoja y su giro) y **ventanas** (con su marco, vidrio y antepecho), que se ponen con un clic sobre el muro, del lado al que abren. Los huecos van dentro del muro: se mueven, copian, giran y deshacen con él; un clic sobre uno lo elige para **voltearlo** o **quitarlo** sin tocar el muro. Órdenes nuevas: `MU`/`WALL`, `PU`/`DOOR`, `VE`/`WINDOW`, `HAB`/`ROOM` y `F`.
- **Las mediciones descuentan los huecos**: en m² un muro mide una cara sin sus puertas ni ventanas, en m³ su volumen sin ellas, y las partidas de puertas o de ventanas en unidades cuentan las que tienen los muros elegidos. A la derecha, lo elegido dice el espesor, la altura, cuántas puertas y ventanas tiene y el tamaño del hueco elegido.
- **JSON, DXF y la obra**: los muros van en JSON con el formato de ERPSqlite (`"t": "wall"` y `"xd": {"th", "ops"}`), así que una IA puede dibujarlos (las instrucciones para la IA los explican); se exportan a DXF dibujados (caras, jambas, puertas y ventanas) con su altura y se guardan en el `.b30`. La planta tipo del ejemplo tiene ahora fachadas de 30 cm con sus ventanas y tabiques con las puertas de las viviendas.
- Su manual en PDF trae la sección «Muros, puertas y ventanas», con capturas nuevas en español e inglés.

## 1.0.183 — 2026-12-10

- **Presupuestos de obra (C++)**: **un CAD dentro de la obra** (basado en el módulo CAD de ERPSqlite), primera fase. La pestaña **Plano** de la cinta abre los planos de la obra, que van dentro del mismo `.b30` y se deshacen como todo lo demás: dibujar **líneas, polilíneas, rectángulos, círculos, arcos, textos y cotas**; **mover, copiar, girar, escalar, simetría, desfase y borrar**; **medir** distancias y áreas; **capas** (actual, encender y apagar, bloquear); **línea de órdenes** con las órdenes de los programas de CAD en español e inglés (`L`, `PL`, `C`, `M`, `CO`…) y coordenadas absolutas, relativas (`@4,3`) y polares (`@6<90`); **forzado** a extremos, puntos medios, centros e intersecciones, **orto** y **rejilla**; ventanas de selección y zoom con la rueda.
- **Los objetos miden las partidas**: con la partida elegida en el árbol y los objetos en el plano, **Vincular a la partida** añade una línea de medición con su longitud (m), su área o la superficie de sus lados si son muros con altura (m²), su volumen (m³) o cuántos son; al cambiar el plano, la medición y el importe se ponen al día solos.
- **El visor BIM es el plano**: a la derecha del presupuesto se ve el plano de la obra con los objetos de la partida elegida resaltados; doble clic lo abre. El ejemplo trae su planta tipo enlazada con las partidas.
- **Abrir DXF, DWG y JSON** (desde Abrir o desde la pestaña Plano) y **exportar DXF y JSON**. El DWG, que es un formato cerrado, se abre con un conversor gratuito instalado (ODA File Converter o LibreDWG); si no hay ninguno, la app dice qué instalar.
- **Dibujar con JSON**: las operaciones del CAD de ERPSqlite (`layer`, `add`, `move`, `copy`, `rotate`, `scale`, `mirror`, `set`, `delete`), con un ejemplo y un botón que copia las instrucciones para que una IA dibuje.
- Su manual en PDF trae el capítulo «El plano (CAD)», con capturas nuevas en español e inglés.

## 1.0.182 — 2026-12-10

- **Presupuestos de obra (C++)**: **Acerca de, rehecho**. Ayuda → Acerca de ya no es un aviso con todo el texto en una línea que se salía de la pantalla: abre una pantalla propia, como la de la licencia, con el icono, el nombre y la **versión**, la **licencia** con la que funciona (educativa o profesional, con su titular), qué es la app y **ocho tarjetas** con lo que hace (presupuestos, mediciones y BIM, programación, certificación, asistente IA, documentos, formatos abiertos y privacidad), quién la hizo y botones para ir a la **Licencia…**, a **bim30.com** o al **Manual (PDF)**. Esc, Intro o **Cerrar** vuelven a la obra.
- Textos: la web, el manual, las guías, las novedades y bim30.com hablan de los totales de forma más sencilla, sin coletillas.
- Su manual en PDF trae la sección «Acerca de» en el capítulo Licencia, con la captura nueva en español e inglés.

## 1.0.181 — 2026-12-09

- **Presupuestos de obra (C++)**: **la obra en su propio archivo, `.b30`**. **Guardar** propone `.b30` y lo añade si se escribe el nombre sin extensión; por dentro sigue siendo una base SQLite, así que cualquier herramienta de SQLite la lee. **Abrir** muestra los `.b30` junto a los BC3 y Excel, y sigue abriendo los `.sqlite` y `.db` de versiones anteriores (al guardarlos conservan su nombre; **Guardar como** los pasa a `.b30`). En macOS, la app se asocia a los `.b30`: un doble clic en el Finder abre el presupuesto en su pestaña.
- **Arreglado en el destino C++ (FLTK)**: en macOS, el diálogo **Abrir** dejaba en gris todos los archivos cuando el filtro tenía varias extensiones (por ejemplo, los presupuestos `.sqlite`), porque FLTK recibía los patrones separados por espacios. Ahora van como `*.{b30,sqlite,bc3,xlsx}` y se pueden elegir; vale para todas las apps C++ que hace DMarlon Studio.
- Su manual en PDF lo explica en «La obra en su archivo .b30».

## 1.0.180 — 2026-12-09

- **Presupuestos de obra (C++)**: **Nuevo pregunta qué crear**. Desde la cinta, el menú **Archivo**, el **+** de las pestañas o ⌘/Ctrl + N sale un diálogo con seis tarjetas: **Presupuesto**, **Documento** (Word, .docx), **Hoja de cálculo** (un libro de Excel con una hoja), **PDF** (una página A4 en blanco para marcar y anotar), **Imagen** (un lienzo blanco de 1280 × 720 en PNG) y **Presentación** (un .pptx con su portada, con el mismo tema que la que sale de la obra). Cada uno se abre en su pestaña con su cinta, y al guardarlo pregunta dónde; Esc o **Cancelar** no crean nada. La tarjeta **Nuevo presupuesto** de la pantalla de inicio sigue creando la obra sin preguntar.
- Arreglado: con un documento delante, el presupuesto nuevo se quedaba detrás de él; ahora pasa delante.
- Su manual en PDF lo explica en «Primeros pasos», con una captura nueva del diálogo en español e inglés.

## 1.0.179 — 2026-12-09

- **Presupuestos de obra (C++)**: **clic derecho en el árbol**. Sobre un capítulo, una partida o un recurso abre su menú: **Abrir**, **Nuevo subcapítulo dentro** y **Nueva partida dentro** (en la raíz, **Nuevo capítulo** y **Nueva partida**), **Nuevo capítulo / Nueva partida al mismo nivel** (justo detrás), **Copiar**, **Cortar**, **Pegar** (dentro de un capítulo o detrás de una partida), **Duplicar**, **Subir**, **Bajar**, **Eliminar**, y **Expandir todo lo de dentro** o **Contraer**. Trabaja sobre el nodo pulsado sin tener que buscarlo en la tabla, y todo se deshace con ⌘/Ctrl + Z.
- **Sin la barra oscura del buscador**: la cinta sube justo debajo del menú y gana sitio para la obra; el **candado** (bloquear con PIN) y las **iniciales** del usuario pasan a la derecha de las pestañas de la cinta. El nombre de la obra sigue en el título de la ventana, y ⌘/Ctrl + F lleva al filtro del árbol, que busca capítulos y partidas por código o nombre.
- Su manual en PDF trae la sección «El menú del árbol (clic derecho)» y la ventana al día, con las capturas nuevas en español e inglés.

## 1.0.178 — 2026-12-09

- **Presupuestos de obra (C++)**: **ya no abre presupuestos por su cuenta**. Al arrancar no carga el ejemplo ni crea una obra vacía, y al cerrar la pestaña del último presupuesto no aparece otro «Presupuesto N»: queda la nueva **pantalla de inicio**, con cuatro tarjetas: **Nuevo presupuesto**, **Abrir presupuesto** (SQLite, BC3 o Excel), **Abrir el ejemplo** y **Abrir un documento** (Excel, Word, PowerPoint, PDF o una imagen).
- Sin presupuesto, la cinta y los menús solo dejan crear o abrir (y el tema, las preferencias, la clave de la IA, los servidores MCP, la licencia y el bloqueo); la barra de estado dice «Sin presupuesto abierto». Los libros y documentos se abren y se editan igual en su pestaña, aunque no se enlazan a ninguna partida hasta que haya un presupuesto; al cerrarlos, vuelve la pantalla de inicio.
- Su manual en PDF lo explica en «Primeros pasos», con una captura nueva de la pantalla de inicio en español e inglés.

## 1.0.177 — 2026-12-09

- **Presupuestos de obra (C++)**: **la tabla de arriba no cambia nunca**. En un capítulo, dentro de una partida o dentro de un recurso, las columnas son las mismas y con los mismos títulos: Concepto, Código, Nombre, Ud, **Cantidad**, Costo, Importe, Margen, Precio, Importe venta y Enlace BIM. Dentro de una partida, la columna ya no pasa a llamarse Rendimiento: en Cantidad va lo que entra de cada recurso en una unidad de la partida, y el rendimiento sigue abajo, en la pestaña **Descomposición**.
- **La cantidad, abajo**: la barra de la cantidad deja de ocupar sitio encima de la tabla y pasa a la cabecera del panel **Medición / Desglose de cantidades**, a la derecha del título, con el código, el nombre, la cantidad para escribirla y su precio e importe. Vale para la línea elegida en un capítulo y, dentro de una partida, para la propia partida; si sale de las mediciones solo se lee, con el enlace **Ver las mediciones** cuando esa pestaña no está abierta.
- Su manual en PDF lo explica en «Entrar en una partida», con las capturas al día en español e inglés.

## 1.0.176 — 2026-12-09

- **Presupuestos de obra (C++)**: **las mismas columnas siempre**. Al entrar en una partida, la tabla ya no quita columnas: lleva las mismas que un capítulo (Concepto, Código, Nombre, Ud, Rendimiento, Costo, Importe, Margen, Precio e Importe venta, y Enlace BIM con el visor cerrado), así las columnas no bailan al pasar de un capítulo a una partida. El **Margen** es el de la partida y, con él, el **Precio** y el **Importe venta** de cada recurso; el total de la venta es el precio de venta de la partida, el mismo que en su capítulo. Esas tres columnas solo se leen dentro de la partida.
- Su manual en PDF lo explica en «Entrar en una partida», con la captura al día en español e inglés.

## 1.0.175 — 2026-12-09

- **Presupuestos de obra (C++)**: **editar en las tablas se ve otra vez**. Al cambiar una celda (doble clic, Intro, F2 o empezar a escribir), el cuadro de edición quedaba tapado por la propia celda: se veía un recuadro en blanco sin el número y, a veces, lo que se escribía iba a parar al buscador de arriba. Ahora el cuadro se pinta encima de la celda, con lo que se escribe y un borde de color, y el teclado se queda en la tabla al elegir una fila o al moverse por ella.
- **La cantidad de la partida, a la vista**: dentro de una partida, encima de los descompuestos, la barra **Cantidad de la partida** enseña cuántas unidades lleva la obra, con su precio y su importe, y se cambia ahí mismo (Intro para guardar, Esc para dejarla como estaba, ⌘/Ctrl + Z para deshacer). Si la partida tiene mediciones, la cantidad sale de ellas y el enlace **Ver las mediciones** abre su pestaña.
- En el árbol de presupuesto, los capítulos y las partidas se abren con **+** y se cierran con **−** (antes, triángulos); lo mismo en la vista comparativa.
- Su manual en PDF explica la barra de la cantidad y cómo editar una celda, con la captura de dentro de la partida al día en español e inglés.

## 1.0.174 — 2026-12-09

- **Presupuestos de obra (C++)**: **anotar un PDF**. En la pestaña de un PDF, la cinta de **Documentos** trae **Resaltar** (se arrastra sobre el texto y se resalta letra a letra y renglón a renglón, como en un lector; fuera del texto, el rectángulo arrastrado), **Nota** (se pulsa donde dejarla y se escribe el comentario), **Recuadro** (para rodear una fila, una cota o una zona del plano) y **Color** (amarillo, verde, azul y rosa, para lo nuevo y para la nota elegida). Una nota se elige con un clic: la barra de estado dice qué es, en qué página y su comentario; doble clic o Intro lo cambia, **Borrar nota** (o Supr) la quita y ⌘/Ctrl + Z deshace.
- **Guardar** deja las notas **en el mismo PDF**, como anotaciones normales (/Highlight, /Text y /Square con su aspecto), así que se ven en Acrobat, Vista Previa, Edge o Chrome. Se añaden al final del archivo (una actualización incremental, también si el PDF tiene la tabla de objetos en un flujo): lo que ya tenía el PDF (contenido, firmas, formularios y enlaces) no se toca. **Guardar como** deja una copia con las notas. Con la licencia profesional, cada nota lleva como autor el nombre del titular.
- Las notas hechas con otros programas (resaltados, subrayados, tachados, notas y recuadros) se ven y se pueden borrar o cambiar; **Copiar notas** pone todas en texto, página a página, con lo resaltado entre «» y su comentario, para un correo o un acta. Un PDF cifrado se ve, pero no se guardan notas en él. Se probó guardando y volviendo a leer más de 300 PDF reales.
- La cinta del PDF queda más corta para que quepa todo: **Siguiente** y **Tamaño real** salen de la cinta (Intro o F3 va al próximo resultado).
- Su manual en PDF amplía el capítulo «Documentos» con la sección «Anotar un PDF» y una captura nueva en español e inglés.

## 1.0.173 — 2026-12-09

- **Presupuestos de obra (C++)**: **partidas enlazadas con carpetas y archivos del equipo**. **Documentos → Enlazar carpeta** (o **Enlazar archivo**, o el botón derecho en la pestaña **Imágenes y documentos**) enlaza a la partida elegida la carpeta de la obra, la de las fotos de un tramo o cualquier archivo (un plano DWG, una hoja de cálculo, un vídeo). No se copian: la obra guarda dónde están (en el .sqlite y en el registro `~F` del BC3) y se leen allí cada vez; si ya no están, la tarjeta lo dice en rojo.
- Una carpeta se abre en su pestaña (con **Abrir carpeta** también sin enlazarla) con todos sus archivos, los de las subcarpetas incluidos, y **lo que se saca de cada uno**: las páginas y las palabras de un PDF o un Word, las diapositivas de un PowerPoint, las hojas y las celdas con números de un Excel o un CSV (sin volver a calcular las fórmulas) y el tamaño y la fecha de cada foto (la de la cámara, del EXIF). Se leen en otro hilo, sin parar la ventana, y lo ya leído no se vuelve a leer.
- **Buscar en los archivos** (⌘/Ctrl + F) busca una palabra en lo que dicen todos y en sus nombres, sin mayúsculas ni tildes, con cuántas veces sale y un trozo de alrededor; **Copiar la lista** la deja lista para pegar en Excel; **Abrir el archivo** lo abre en su pestaña (o con su programa, un DWG o un vídeo) y **Mostrar en la carpeta**, en el Finder o el Explorador.
- **Preguntar a la IA** lleva lo que dicen los archivos (o solo los encontrados) a la próxima pregunta del asistente, con una pregunta ya escrita sobre las mediciones, materiales, marcas, precios y plazos para la partida; la IA dice de qué archivo sale cada dato.
- Su manual en PDF amplía el capítulo «Documentos» con la sección de las carpetas enlazadas y tres capturas nuevas en español e inglés.

## 1.0.172 — 2026-12-09

- **Presupuestos de obra (C++)**: **servidores MCP en el asistente IA**. La IA puede usar herramientas de fuera de la app (la tarifa de un proveedor, un ERP, una base de precios, las carpetas de las obras) con servidores **MCP** (Model Context Protocol). Los de **internet** (una URL https, con su token si lo pide) los conecta la API de Anthropic con el conector MCP; los de **este equipo** son programas, como en Claude Desktop (por ejemplo `npx -y @modelcontextprotocol/server-filesystem …`): la app los arranca con el PATH de la terminal, lee sus herramientas, se las ofrece a Claude y **pregunta antes de cada llamada** (Permitir, Permitir siempre en esta sesión o No).
- Nueva ventana **Servidores MCP** (pestaña IA o menú Ver): añadir, editar, quitar, activar o desactivar, **Probar** (arranca el programa o llama a la URL y dice cuántas herramientas tiene) e **Importar de Claude Desktop**. La lista va en `mcp.json`, con el formato de Claude Desktop y solo legible por el usuario.
- En el chat, cada respuesta enseña en gris las herramientas que usó («Usó proveedor · buscar_precio»), y arriba a la derecha cuántos servidores hay activados. Las respuestas con herramientas van en varias vueltas (con el razonamiento y las llamadas tal cual), y si la entrada de una herramienta llega mal, la IA recibe el error en vez de llamarla.
- Su manual en PDF amplía el capítulo «Asistente IA» con la sección de los servidores MCP y una captura nueva en español e inglés.

## 1.0.171 — 2026-12-09

- **Presupuestos de obra (C++)**: **PowerPoint en pestañas**. **Documentos → Abrir documento** abre también presentaciones de **PowerPoint** en su pestaña (con el icono naranja), con las miniaturas a la izquierda, la diapositiva en el centro y sus notas debajo: textos con viñetas, numeración, giro y los colores del tema, formas (rectángulos, elipses, flechas, cheurones, conectores…), tablas con sus bandas, imágenes recortadas y fondos. **.pptx**, **.pptm** y **.ppsx** se ven, se presentan y se les cambia el texto de los cuadros y de las celdas (doble clic, Intro o **Editar texto**), con deshacer; al guardar solo se reescriben las diapositivas cambiadas y lo demás (animaciones, transiciones, gráficos…) queda tal cual, y un .ppsx sigue siendo un pase de diapositivas. Un **.ppt** o **.pps** de PowerPoint 97-2003 se lee (textos con su estilo, formas, grupos, tablas y fondos) para verlo, buscar en él, copiar su texto y presentarlo.
- La cinta de Documentos trae los botones de PowerPoint: **Anterior** y **Siguiente**, **Editar texto**, **Presentar** a pantalla completa (F5), **Buscar** sin mayúsculas ni tildes (va a la diapositiva y elige el cuadro), **Copiar texto** de la diapositiva y **Añadir a la partida** (registro `~F` del BC3). La barra de estado dice la diapositiva y lo elegido.
- **Informes → Presupuesto en PowerPoint** hace una presentación de 16:9 con su tema y su patrón: la portada con la obra, el propietario y el total, el resumen por capítulos (importe y %) y el resumen del presupuesto, para la oferta o la reunión con el cliente; se abre igual en PowerPoint y en LibreOffice.
- Su manual en PDF amplía el capítulo «Documentos: Excel, Word, PowerPoint, imágenes y PDF», con capturas nuevas en español e inglés.

## 1.0.170 — 2026-12-09

- **Presupuestos de obra (C++)**: **Word en pestañas**. **Documentos → Abrir documento** abre también documentos de **Word** en su pestaña (con el icono azul), con las páginas como al imprimirlas (papel, márgenes y saltos de página), y se escribe directamente en ellas: **.docx** y **.docm** se abren, editan y guardan, y lo que la app no cambia (encabezados y pies, comentarios, campos, gráficos…) se guarda tal cual; un **.doc** de Word 97-2003 se lee (texto, párrafos y tablas) y se guarda como .docx. **Nuevo Word** (también en **Archivo → Nuevo documento de Word**) hace uno en blanco, en A4 y con sus estilos.
- La cinta de Documentos trae los botones de Word: **negrita, cursiva y subrayado** (⌘/Ctrl + B, I, U), **Normal, Título 1 y Título 2** con los estilos del propio documento, **alineación** a la izquierda, centrada, a la derecha y justificada, **viñetas y numeración**, **tabla**, **buscar** sin mayúsculas ni tildes y **añadir a la partida**. Se ven las imágenes, las tablas (con celdas unidas y sombreadas), las listas y las tabulaciones; Intro, Mayús + Intro (salto de línea) y ⌘/Ctrl + Intro (salto de página), copiar y pegar con otras apps, deshacer y rehacer, y en la barra de estado la página, las palabras y el zoom.
- **Informes → Presupuesto en Word** hace un documento con el nombre de la obra, el propietario, el resumen por capítulos (importe y %) y el cierre del presupuesto (estándar o APU), para completar la memoria o la oferta.
- Un Word va a la partida como sus fotos y PDF (registro `~F` del BC3); la pestaña de abajo pasa a llamarse **Imágenes y documentos**.
- Su manual en PDF amplía el capítulo «Documentos: Excel, Word, imágenes y PDF», con capturas nuevas en español e inglés.

## 1.0.169 — 2026-12-09

- **Presupuestos de obra (C++)**: **PDF en pestañas**. **Documentos → Abrir documento** abre también **PDF** (fichas técnicas, planos, pliegos, ofertas o los propios informes de la app) en su pestaña, con las páginas una debajo de otra, zoom (⌘/Ctrl + rueda, acercar, alejar, ajustar al ancho y tamaño real), una barra para ir a cualquier sitio y las teclas de pasar página. **Buscar** encuentra una palabra o una frase en todo el PDF sin distinguir mayúsculas ni tildes y la recuadra (Intro o **Siguiente** va a la próxima); **Copiar texto** lleva el de la página al portapapeles; **Guardar como** deja una copia.
- El PDF se lee sin librerías (objetos y flujos de objetos, filtros Flate, LZW y ASCII85 con sus predictores, árbol de páginas, fuentes con ToUnicode); en macOS las páginas se dibujan con el motor de PDF del sistema y en Windows con un intérprete propio que pinta textos, rellenos, líneas e imágenes.
- **Añadir a la partida** también con un PDF: la pestaña de abajo pasa a llamarse **Imágenes y PDF** y enseña su primera página en miniatura; se guarda en el .sqlite y en BC3 (registro `~F`, que también se lee).
- Su manual en PDF amplía el capítulo «Documentos: Excel, imágenes y PDF», con capturas nuevas en español e inglés.

## 1.0.168 — 2026-12-09

- **Presupuestos de obra (C++)**: **imágenes en pestañas**. **Documentos → Abrir documento** abre también fotos y planos en **PNG, JPEG, BMP y GIF** en su propia pestaña (las fotos del móvil, derechas según su EXIF), con un visor con zoom (⌘/Ctrl + rueda hacia el ratón, acercar, alejar, ajustar y tamaño real) y la cinta de Documentos con los botones de la imagen: **girar** a la izquierda y a la derecha, **voltear** horizontal y vertical, **recortar** un rectángulo elegido con el ratón y **cambiar el tamaño** en píxeles o en %, con deshacer. Se guarda en **PNG** o en **JPEG** (con un codificador propio, sin librerías).
- **Fotos de las partidas**: **Añadir a la partida** pone la imagen entre las fotos de la partida elegida; la nueva pestaña **Imágenes** del panel de abajo las enseña en miniatura (doble clic la abre, Supr la quita). Se guardan en el .sqlite (tabla `concept_picture`) y en BC3 (registro `~G`), que también se lee; si la obra cambia de carpeta, se buscan junto a ella.
- Su manual en PDF amplía el capítulo «Documentos: Excel e imágenes», con capturas nuevas en español e inglés.

## 1.0.167 — 2026-12-09

- **Presupuestos de obra (C++)**: **documentos de Excel en pestañas**. Nueva pestaña **Documentos** en la cinta para **abrir, editar y crear libros de Excel** junto a las obras, cada uno en su propia pestaña (con el icono verde de hoja de cálculo): **.xlsx/.xlsm** con sus hojas, fórmulas, anchos de columna y formatos de número; **.xls** de Excel 97-2003 (leído del contenedor OLE y sus registros BIFF8) y **CSV** con «;», «,» o tabulador, en UTF-8 o Windows-1252. La hoja tiene barra de fórmulas, selección de rangos, filas y columnas, copiar, cortar y pegar con Excel o LibreOffice (las fórmulas mueven sus referencias), autosuma, hojas nuevas, renombrar y eliminar, deshacer por libro, y en la barra de estado la suma, el promedio y el recuento de lo elegido. Las fórmulas más usadas se escriben en español o en inglés (SUMA/SUM, PROMEDIO, SUMAPRODUCTO, SUMAR.SI, CONTAR.SI, REDONDEAR, SI, Y, O…) con referencias a otras hojas; se respetan las **tablas de Excel** (`Tabla1[[#Esta fila];[PRECIO]]`) y la **precisión de pantalla**. Se guarda como .xlsx (o CSV).
- **Mediciones vinculadas a Excel**: con unas celdas elegidas en un libro, **Mediciones → Desde Excel** (o **Documentos → Asociar a la partida**) añade a la partida una línea de medición con su suma; si el libro cambia, la línea se pone al día al volver a la obra, y **Actualizar vínculos** lo lee del disco (o junto a la obra, si se movió). El vínculo se guarda en el .sqlite (tabla `measurement_link`).
- Probado con los Excel de obras reales de 00/por_implmentar: sus 8289 fórmulas dan lo mismo que en Excel, también al pasarlos a .xls y CSV. Su manual en PDF trae el capítulo «Documentos: libros de Excel», con capturas nuevas en español e inglés.

## 1.0.166 — 2026-12-09

- **Presupuestos de obra (C++)**: **licencia**. El código sigue público, con la licencia **PolyForm Noncommercial 1.0.0**: gratis para aprender, enseñar, investigar y uso no comercial. El uso profesional necesita una **licencia profesional de BIM30**, que se activa en **Ayuda → Licencia…** pegando una clave `BIM30-…` con el titular, la empresa, los puestos y la caducidad **firmados con Ed25519**: la app lleva solo la clave pública y comprueba la firma sin conexión (SHA-512 y Ed25519 en C++ sin librerías, probados con los vectores de FIPS 180 y RFC 8032). Sin licencia profesional, el pie de los informes en PDF dice «Licencia educativa · uso no comercial» y el título y la barra de estado lo indican; todas las funciones son las mismas. La clave se guarda en `presupuestos.cfg` (`license=`); se puede quitar o cambiar por otra.
- La descarga para macOS y Windows lleva `LICENSE.md` (en español e inglés, con el texto de la licencia) y el código, su aviso de copyright.
- bim30.com: página de la licencia (educativa y profesional) y un script para firmar las claves, una a una o todas las de un archivo JSON (`npm run licencias`), con la clave privada fuera del repositorio.
- Su manual en PDF trae el capítulo «Licencia», con capturas nuevas en español e inglés.

## 1.0.165 — 2026-12-09

- **Presupuestos de obra (C++)**: **asistente IA**. Nueva pestaña **IA** en la cinta con un chat integrado con **Claude** (Opus 5.5, la API de mensajes de Anthropic) que conoce la obra abierta: los datos y el cierre, los capítulos y partidas con cantidades, precios e importes, la partida elegida con su descompuesto y lo certificado. La respuesta llega en directo (streaming) desde otro hilo; botones y sugerencias para **resumir la obra**, **revisar el presupuesto**, **explicar la partida**, **ideas de ahorro** y **redactar la memoria**; detener, copiar la respuesta y chat nuevo. La **clave API** va en el Llavero de macOS (en Windows, en un archivo solo para el usuario), nunca en la línea de órdenes de curl ni en `presupuestos.cfg`; el modelo se puede cambiar. Si el modelo declina, el servidor sigue con otro (fallbacks); los datos de la obra solo se vuelven a mandar cuando cambian.
- En inglés, la pestaña y los informes «Presupuesto» se llaman «Budget» (antes salía «Construction Budget»).
- Su manual en PDF trae el capítulo «Asistente IA», con capturas nuevas en español e inglés.

## 1.0.164 — 2026-12-09

- **Presupuestos de obra (C++)**: **certificación de obra**. Nueva pestaña **Certificación** en la cinta con su vista: cada certificación guarda lo ejecutado en su periodo y la app calcula lo **anterior**, lo **actual** y lo **a origen** de cada partida, con su % e importes al precio del presupuesto; se escribe en Actual, A origen o % origen. **Según el avance** certifica con el % físico del seguimiento de la programación y **Todo lo pendiente** cierra la obra. El resumen sigue el cierre del presupuesto (estándar o APU) y añade la **retención de garantía** y el **líquido a percibir**; fecha, nombre y retención en «Fecha y retención». Informe **Certificación** en PDF y Excel, el Resumen muestra lo certificado a origen y todo se guarda en SQLite y se deshace.
- Las columnas de las tablas piden el ancho de su título entero, para que no se corte.
- Su manual en PDF trae el capítulo «Certificación de obra», con capturas nuevas en español e inglés.

## 1.0.163 — 2026-12-09

- **Presupuestos de obra (C++)**: configuración local en `presupuestos.cfg` con el **idioma**, el **tipo de cálculo de las obras nuevas** (Estándar o APU) y el **PIN de bloqueo cifrado** con PBKDF2-HMAC-SHA256 (sal al azar de 16 bytes y 100.000 vueltas; nunca el PIN), además del modo oscuro y los paneles. Nueva ventana **Preferencias** (Vista y menú Ver). Un PIN guardado con la versión anterior sigue valiendo y pasa al formato nuevo al desbloquear.
- Con APU por defecto, una obra nueva, el ejemplo y lo que se abre de BC3 o Excel empiezan en APU; una obra guardada en SQLite mantiene el suyo.

## 1.0.162 — 2026-12-09

- **Presupuestos de obra (C++)**: presupuesto tipo **APU** (análisis de precios unitarios) además del estándar. Cada presupuesto elige su tipo de cálculo (botón «Cálculo APU» o «Datos de la obra»); en el APU la partida lleva su **rendimiento** y cada mano de obra o equipo su **cuadrilla** (la cantidad sale de cuadrilla × jornada ÷ rendimiento), la descomposición va por grupos (materiales, mano de obra, equipo y herramienta, subcontratos y transporte, otros) con sus subtotales, la **herramienta menor** es un % sobre la mano de obra, y el cierre es costo directo + **AIU** (administración, imprevistos y utilidad) con el IVA sobre la utilidad o sobre todo. Todo se guarda en SQLite y se deshace.
- Informes **APU formato estándar** y **Presupuesto formato estándar**, cada uno en **PDF** (escrito por la app, A4 con cabecera y número de página) y en **Excel**, desde la pestaña y el menú Informes.
- Su manual en PDF trae el capítulo del APU, con capturas nuevas en español e inglés.
- Pruebas: la del dominó admite que la primera mano cierre la partida (a veces se llega a los puntos en una sola mano); en GitHub la compilación de la 1.0.161 falló por eso.

## 1.0.161 — 2026-12-09

- Nueva demo **Presupuestos de obra (C++)**: presupuestos de obra al estilo de una suite de oficina, inspirados en BIM30, con una cinta de pestañas; el árbol de capítulos (verde), partidas (amarillo) y recursos con sus iconos; descompuestos con materiales, mano de obra, equipos, subcontratos y medios auxiliares en porcentaje; mediciones con fórmulas y enlaces BIM; coste, margen y venta; un banco de precios; varios presupuestos en pestañas para comparar, copiar y pegar entre ellos (también por el portapapeles del sistema y desde las bases de precios de la web con «Copiar BC3»); modo claro y oscuro y bloqueo con PIN.
- Programación de obra: diagrama de Gantt con duraciones por rendimiento, vínculos FC, CC, FF y CF con desfases en días, días naturales o porcentaje, camino crítico, restricciones, fechas límite y calendario con festivos; seguimiento con línea base, fecha de estado, actualizar según lo programado, redistribución de recursos, curva S y valor ganado (SPI, CPI y EAC); exportar e importar la programación en XML.
- La obra se guarda en un archivo SQLite que se comparte, y se importa y exporta en BC3 (FIEBDC-3), Excel BIM30 y Plantilla 2000; abre también bases de precios BC3 enteras (más de 44.000 conceptos).
- Su página de demo trae, además de «Cómo funciona» y «Cómo se hizo», el **manual completo en PDF** de la app, en español e inglés (scripts/build-docs.mjs imprime los manuales de las demos de landing/content/app-manuals).

## 1.0.160 — 2026-12-04

- **Sincronizar Documentos (C++)**: con el enlace de una carpeta, «Una carpeta nueva con el nombre de la local» se crea dentro de la carpeta del enlace (antes se pedía en la raíz de Documentos, donde el enlace no puede crear nada, y la sincronización fallaba).

## 1.0.159 — 2026-12-04

- Pruebas: la del diseñador de Flutter busca Python antes de abrir la pantalla; en los ejecutores lentos de GitHub su límite de tiempo quedaba pendiente al terminar y la compilación de la 1.0.158 falló por eso.

## 1.0.158 — 2026-12-04

- **Sincronizar Documentos (C++)**: el enlace de una carpeta (o solo su clave `fds_…`) pegado en el campo «Clave API» de «Servidores de Odoo…» ya funciona: antes solo se reconocía en «Dirección» y la clave se usaba como clave API, y Odoo respondía «no acepta la clave API». Un servidor ya guardado así se arregla solo: una clave `fds_…` siempre va a las rutas del enlace.

## 1.0.157 — 2026-12-04

- Nueva demo **Sincronizar Documentos (C++)**: mantiene iguales carpetas del equipo y carpetas de Documentos (falcon_document) de Odoo 19 o posterior, en los dos sentidos y con sus subcarpetas, con varias carpetas y varios servidores, cada una con su sentido (los dos, solo subir o solo bajar) y cada cuánto (de cada minuto a cada hora, o a mano). Se conecta con la API JSON-2 y una clave API (que va al Llavero) o con el enlace de una carpeta («Sincronizar con un equipo» en falcon_document 20.0.1.1.9), que solo llega a esa carpeta y se revoca. Lo borrado va a la papelera del otro lado, si un archivo cambia en los dos se quedan los dos y una sincronización automática no borra en masa. Vive en la barra de menús de macOS y junto al reloj de Windows como una caja verde dibujada en código (azul al sincronizar, roja si falla). Con su página de demo (cómo funciona y cómo se hizo), capturas en español e inglés, icono y manual.

## 1.0.156 — 2026-11-25

- Nueva demo **Captura y prompt (C++)**: una cámara en la barra de menús de macOS (en Windows, junto al reloj) que captura un área, una ventana o la pantalla, también con ⌃⌥⌘4, ⌃⌥⌘5 y ⌃⌥⌘3 desde cualquier app (en Windows, Ctrl+Alt+Mayús), y la abre para marcarla con lápiz, resaltador, flecha, línea, rectángulo, óvalo, texto, números de paso, pixelado y recorte, con deshacer y rehacer. Cada captura lleva su comentario y va a un PDF con una portada para el prompt general y los comentarios como campos editables, o se copia como prompt con la ruta de cada imagen. El PDF se escribe a mano en C++ (las imágenes en PNG con su predictor y un AcroForm), sin bibliotecas. Con su página de demo (cómo funciona y cómo se hizo), capturas en español e inglés, icono y manual.

## 1.0.155 — 2026-11-23

- Demos: ya compilan todas las de Windows y las de Python de macOS. Las de Pascal en macOS vuelven a salir para la arquitectura que se pueda (el FPC de Homebrew solo trae el compilador de Apple Silicon): el script volvía a probar con la otra, pero desde la 1.0.152 el error llega con otro tipo y ya no lo recogía.

## 1.0.154 — 2026-11-23

- Demos (GitHub Actions), siguiente ronda de lo que enseñan los avisos:
  - Windows: **Grabador de pantalla** y **MyWhatsapp** (`DELETE` es una macro de winnt.h), **Explorador de archivos** (`M_PI`), **Inspector del equipo** (`min`/`max` y `MEM_FREE` de windows.h) y **DMarlonPass** (MinGW no declara `rand_s`: ahora el azar criptográfico de Windows con RtlGenRandom) compilan; comprobado con MinGW y con sus pruebas.
  - macOS: Pillow ya no publica ruedas universal2, así que las demos de Python salen para Apple Silicon cuando el Python de la compilación lo trae; las de Pascal reciben la carpeta de Lazarus (`--lazarusdir`).

## 1.0.153 — 2026-11-23

- Demos (compilación en GitHub Actions), con los errores que ya enseña la 1.0.152:
  - Windows: **Relojes del mundo** (MinGW no define `M_PI`), **Visor BC3** (`near` es una macro de windows.h) y **Torre de control** (`ST_BLOCKED` también) vuelven a compilar; comprobado con MinGW. La salida del script va en UTF-8 (la consola de Windows rompía con algunos caracteres).
  - macOS: **Editor PDF** y **Dominó** (PyInstaller universal2 rechazaba el módulo AVIF de Pillow 12, que solo viene para una arquitectura: se excluye, las demos no leen AVIF) y las de **Pascal** (el cask de Lazarus de Homebrew está desactivado desde el 1 de septiembre: ahora FPC de Homebrew y lazbuild de Lazarus 4.8 compilado de su código).

## 1.0.152 — 2026-11-23

- Demos: la compilación de las demos (GitHub Actions) fallaba entera desde la 1.0.47 (6 de noviembre) y la release «demos» no se actualizaba, así que las demos nuevas no tenían descarga. Ahora una demo que no compila no deja sin publicar a las demás: se avisa en el resumen del trabajo con las últimas líneas de su error y se sigue con la siguiente; la release sale con las que compilan (y falla solo si no compila ninguna).

## 1.0.151 — 2026-11-23

- Web: **Next.js 16.4.1 → 16.4.6** (y eslint-config-next), que corrige tres avisos de seguridad de gravedad media: fugas de la caché entre parámetros de ruta con `use cache` (GHSA-mfr8-8qww-v76h, GHSA-vc7v-qv4w-wrv8) y un salto del rechazo de SVG en la optimización de imágenes (GHSA-7qx7-33qx-rqx2). `npm audit` sin vulnerabilidades; la web compila, pasa TypeScript y ESLint y sus páginas responden igual.

## 1.0.150 — 2026-11-23

- Respaldos de community.sh (C++): **servidores Linux por SSH**. Con «Servidores SSH…» se añaden servidores (Ubuntu, Debian…) con su nombre, dirección, puerto, usuario y cómo se entra: con una **clave SSH** (sin contraseña; la de ~/.ssh o un archivo) o con una **contraseña**, que se guarda en el Llavero de macOS (en Windows, en un archivo que solo lee el usuario). «Probar la conexión» dice cuántas bases tiene o qué falla.
  - Las bases de PostgreSQL de cada servidor salen en la misma lista que las instancias del panel, con su tamaño, y se respaldan con la misma secuencia, la misma carpeta (servidor › base) y el mismo «Eliminar tras N días»: cada una se vuelca con **pg_dump** (formato custom) por SSH directamente a un archivo `.dump`, que solo se queda si empieza por `PGDMP`.
  - En el servidor se usa PostgreSQL como postgres: entrando como root o postgres, o con un usuario con sudo sin contraseña para postgres. Con contraseña, ssh la lee con SSH_ASKPASS de un archivo temporal que solo lee el usuario. La huella de cada servidor se guarda la primera vez en un known_hosts propio.
  - Errores explicados: clave o contraseña que no valen, servidor que no contesta, huella cambiada, usuario sin permiso para PostgreSQL, servidor sin PostgreSQL, volcado vacío y falta del programa ssh.
- **Historial** (Archivo › Ver el historial): cada respaldo apunta lo que bajó y lo que falló, y por qué. El aviso del final se calcula con cómo ha quedado cada uno y nombra el primero que falló («9 bajados · 1 con errores (bim17: …)»).
- Probado: sus pruebas internas, la de la interfaz (añadir, validar, probar y quitar servidores), la compilación para Windows con MinGW y, contra un servidor Ubuntu 24.04 de verdad con PostgreSQL 16 (en un contenedor), con clave, con contraseña, con un usuario sin permiso, con una contraseña y una clave que no valen y con el servidor apagado; el volcado se restaura con sus filas.

## 1.0.149 — 2026-11-23

- Respaldos de community.sh (C++):
  - **Más frecuencias**: cada hora, cada 2, 3, 4, 6 o 12 horas, cada día o cada semana. Cada hora va en punto (la hora de inicio no cuenta); cada 2 a 12 horas se cuentan desde la hora elegida (cada 2 horas desde las 03:00: 03:00, 05:00, 07:00…). La frecuencia se guarda en horas y los ajustes de la 1.0.148 se leen bien.
  - **Eliminar tras N días**, 3 por defecto (1, 2, 3, 7, 14 o 30 días, o nunca), en lugar de conservar los N últimos: cada hora, al bajar uno y al cambiar los días se borran los bajados hace más de esos días. Siempre se queda el más reciente de cada instancia (si el panel deja de contestar, no se queda sin ninguno) y solo se borra lo que bajó la app.
  - La ayuda y la pantalla de inicio dicen dónde se crea el token con los nombres del panel: **Configuración › API › Generar token**. La app se descarga también desde la web de community.sh (communitysh.xyz) y desde su menú Backups.

## 1.0.148 — 2026-11-23

- Nueva demo: **Respaldos de community.sh (C++)**, una app nativa con FLTK para macOS y Windows que baja a su equipo los respaldos de las instancias de Odoo de su panel de **community.sh**:
  - Se conecta con la dirección del panel y un **token personal** (en el panel: Ajustes › API › Crear token) por la API REST del panel; el token se guarda en el Llavero de macOS y va a curl en un archivo que solo lee el usuario.
  - Las instancias del panel salen en una lista con su último respaldo en el panel (archivo, fecha, tamaño y si lleva adjuntos) y lo que hay en el equipo; se marcan las que se quieren respaldar.
  - **La secuencia se elige**: cada 6 o 12 horas, cada día o cada semana, a la hora en punto que se quiera y, si es semanal, el día. Si el equipo estaba apagado o dormido a esa hora, respalda en cuanto vuelve.
  - **La carpeta se elige** (con el diálogo de carpetas del sistema o escribiéndola), con una subcarpeta por instancia, y se **conservan los últimos** 3, 7, 14, 30 o todos: solo se borran los archivos que bajó la propia app.
  - Con «Crear un respaldo nuevo», el panel hace uno en ese momento (con o sin los adjuntos) y la app sigue su tarea hasta que termina; sin ella, se baja el último que ya tenga (basta un token de solo lectura).
  - Cada archivo se baja a un `.part` con su progreso y solo se queda si el tamaño coincide con el del panel; lo que ya estaba bajado no se vuelve a bajar. Los errores se explican (token caducado o de solo lectura, panel caído, sin respaldos…).
  - Vive en la **barra de menús de macOS** (NSStatusItem) y en el **área de notificación de Windows** (Shell_NotifyIcon, con su menú y sus globos): el próximo respaldo, el último, cada instancia con «Bajar ahora» y «Abrir su carpeta», y «Respaldar ahora». Avisa al terminar y puede abrirse al iniciar sesión, ya en la barra (LaunchAgent en macOS, la clave Run en Windows). En español y en inglés.
  - Probado: sus pruebas internas (el JSON del panel, la secuencia, los ajustes, conservar los últimos, curl y los errores), la de la interfaz sin ventana y, contra un panel de community.sh de verdad en local, la lista de instancias, el respaldo más reciente, uno nuevo con su tarea, la descarga idéntica byte a byte, el que ya estaba, el token de solo lectura, el token malo y el panel apagado.

## 1.0.147 — 2026-11-17

- MiniLang: el **curso de 10.000 palabras va por temas**, como un curso de verdad, en vez de por lo que se usa cada palabra («a, that, you…»):
  - De A1 a B1, un programa en orden: saludos, por favor y gracias, presentarse, el verbo to be (y luego sus negativas y preguntas), this y that, los números, los colores, la familia, have y has, los posesivos, los días y la hora, la comida, la casa, el presente simple, do y does, las preguntas, can, there is, los gustos, la ropa, el cuerpo y el tiempo; en A2, el presente continuo, el pasado, el futuro, los comparativos, must y should, los viajes…; en B1, el presente perfecto, los condicionales, la pasiva, los relativos, los phrasal verbs, el estilo indirecto…
  - Cada tema toma frases de Tatoeba que lo practican (la gramática se reconoce en la frase; el vocabulario, por sus palabras), cortas y con una, dos o tres palabras nuevas según el nivel, sin repetir siempre lo mismo y sin tacos.
  - De B2 a C2, hasta las 10.000 palabras, las frases se agrupan por la gramática del nivel (pasado perfecto, tercer condicional, conectores…) o por el campo de la palabra que enseñan (personas y oficios, lugares, comer y beber, sentimientos…, según WordNet).
  - En inglés, el curso de español va igual: greetings, the verbs ser and estar, negatives, questions, articles… Cada unidad lleva su icono.
  - Si ya tenía instalado el curso anterior, la app lo cambia sola por el nuevo y lo avisa; como las unidades son otras, se empieza por la primera (o por la prueba de nivel) y la experiencia se queda.

## 1.0.146 — 2026-11-14

- Nueva demo: **Torre de control (C++)**, una app nativa con FLTK para ver todas las sesiones de **Claude Code** abiertas en el equipo (en VS Code, en la terminal o en otros editores), sin configurar nada:
  - Lee lo que Claude Code deja en `~/.claude`: `sessions/` dice qué sesiones están abiertas y si trabajan o esperan; el `.jsonl` de cada conversación (y de sus subagentes) da el título, la última orden, la herramienta que usa ahora, las tareas, los archivos que ha tocado y los tokens. Se lee en otro hilo y, después de la primera vez, solo lo nuevo, cada dos segundos.
  - Una fila por sesión, como la torre de control web: el proyecto, de qué va, la rama y el modelo; «AHORA» con lo que hace («Ejecuta…», «Edita…», «Espera a 2 subagentes»); el estado (trabajando, te pregunta, te espera, en reposo o cerrada); un robot que avanza hacia la meta con las tareas o, sin ellas, la última hora de trabajo; los subagentes que siguen; y «PROBANDO EN» con el puerto donde prueba la app.
  - El detalle de cada fila: tareas hechas y por hacer (o los últimos pasos y los archivos), los subagentes con su paso actual, la orden y la respuesta, órdenes, herramientas, errores, tokens, coste con la API y contexto; botones para abrir la carpeta en VS Code, copiar «claude --resume» o abrir la app.
  - Los agentes pueden informar de su avance con un POST a un servidor local (solo en 127.0.0.1) con el mismo JSON de la torre de control web (agente, rol, estado, tarea, url, hechas y pendientes); «Agentes…» copia las instrucciones para Claude.
  - Filtro (solo las abiertas, las últimas 24 h o 7 días), orden (actividad, estado, proyecto) y búsqueda al escribir; al cerrar, se queda en la barra de menús de macOS con las que trabajan y avisa cuando una termina o pregunta algo. En español y en inglés.

## 1.0.145 — 2026-11-14

- Nueva demo web: **PSIQUE**, los **20 tests de personalidad** más usados en una sola página, con preguntas propias (226) inspiradas en los modelos de psicología más conocidos:
  - Los cinco grandes (OCEAN), el tipo de personalidad de 4 letras (con nombres propios para los 16 tipos), el eneagrama con su ala, el estilo DISC, la autoestima, la inteligencia emocional, el estilo de apego, los lenguajes del amor, la satisfacción con la vida, el estrés percibido, el optimismo, la perseverancia (grit), la mentalidad de crecimiento, la empatía, la resiliencia, el estilo de aprendizaje, las inteligencias múltiples, los intereses vocacionales (RIASEC), la tríada oscura y la asertividad.
  - Una pregunta cada vez (ratón, dedo o teclas 1 a 5), con ítems directos e inversos, y el resultado de cada test explicado con barras por dimensión.
  - **Su perfil**: un resumen en pocas palabras, sus claves, el radar de los cinco grandes, el bienestar y una **tarjeta para compartir** en PNG (descargar, compartir o copiar el texto).
  - Orientativo, no es un diagnóstico; las respuestas se guardan solo en el navegador. En español y en inglés, y adaptada al móvil.

## 1.0.144 — 2026-11-14

- Nueva demo: **Visor BC3 (C++)**, un visor nativo con FLTK de presupuestos de obra en el formato de intercambio **FIEBDC-3 (.bc3)** que exportan Presto, Arquímedes y casi todos los programas de mediciones:
  - Lee los registros ~V, ~K, ~C, ~D, ~Y, ~T, ~M y ~L, en los juegos de caracteres 850, 437 y ANSI (y UTF-8), con registros partidos en varias líneas, sinónimos y referencias a capítulos sin el «#».
  - Un árbol con el presupuesto, los capítulos y subcapítulos, las partidas y sus descompuestos (mano de obra, maquinaria, materiales, auxiliares y porcentajes), cada uno con su insignia e importe; las ramas se llenan al abrirlas.
  - Para cada concepto: cabecera con unidad, cantidad, precio e importe; la descomposición (clic en una línea para bajar a ella), las mediciones con subtotales parciales, acumulados y fórmulas, y el texto con el pliego de condiciones.
  - Recalcula los precios con sus reglas: porcentajes con máscara («MO%AUX» solo sobre la mano de obra), partidas auxiliares, el redondeo y los costes indirectos del ~K (se usa la forma que cuadra con el archivo); si un precio no coincide con el del archivo, lo avisa. Probado con archivos BC3 reales de otros programas.
  - Resumen del presupuesto: datos del archivo, ejecución material, gastos generales, beneficio industrial, ejecución por contrata e IVA, en qué se va el dinero (mano de obra, maquinaria, materiales…) y las partidas de mayor importe.
  - Búsqueda por código o texto (sin acentos; Intro pasa al siguiente), exportación de capítulos y partidas a CSV, arrastrar y soltar, abrir desde el Finder y un presupuesto de ejemplo (reforma de vivienda). En español y en inglés.

## 1.0.143 — 2026-11-14

- Nueva demo web: **RUTA PELIGROSA**, un juego de ruta para que los conductores de cargas peligrosas de Argentina aprendan la ley manejando una cisterna, con estilo de juego de mundo abierto (minimapa, estrellas de infracción, misiones) y nombres propios:
  - **10 misiones** por rutas reales (Campana → Rosario por la RN 9, Bahía Blanca → Neuquén por la RN 22, Luján de Cuyo → San Luis por la RN 7, San Juan → Jáchal por la RN 40…), cada una con su carga (nafta, gasoil, GLP, ácido sulfúrico, explosivos, amoníaco, GNC, sodio), su paisaje y su hora del día (atardecer y noche con las luces de verdad).
  - **100 pruebas**: 70 teóricas (paneles naranjas, números de riesgo, clases, documentación del art. 35 del Anexo S, equipamiento, manipuleo, cantidades exentas, emergencias, alcohol cero, capacitación de la Disp. ANSV 56/2025) y 30 de manejo (80 km/h con carga peligrosa, 60 en las travesías urbanas, 20 en pasos a nivel y escuelas, luces bajas en ruta nacional, no adelantar con doble línea y detenerse en el control).
  - Cada respuesta explica la norma y **cita su fuente** (Ley 24.449, Ley 27.714, Decreto 779/95, Res. 195/97, Disp. ANSV 56/2025).
  - Al final, un **diploma para compartir** en PNG (descargar, compartir o copiar el texto), con la puntuación, el rango y el repaso de las pruebas falladas. Es un juego educativo, sin validez oficial.
  - En español y en inglés, con controles táctiles en el móvil.

## 1.0.142 — 2026-11-14

- Nueva demo: **20pdf**, una suite de PDF con **20 herramientas** en Python con tkinter, todo en el equipo y sin subir nada a internet:
  - Conversión: Word a PDF (con LibreOffice si está; si no, el conversor propio con títulos, negritas, listas, tablas e imágenes), PDF a Word, Excel a PDF (tablas limpias), PDF a JPG/PNG (72 a 300 ppp) y PDF a PowerPoint (diapositivas exactas o con el texto editable).
  - Edición: escribir texto, poner imágenes o tapar sobre la página; marca de agua de texto o logotipo; numeración con encabezado o pie; rotar páginas; notas, resaltados, rectángulos, elipses, líneas y textos como anotaciones.
  - Organización: unir, dividir (por página, cada N o por tramos), organizar con miniaturas (mover, girar, eliminar, páginas en blanco) y extraer.
  - Seguridad: proteger con AES-256 y permisos, desbloquear (con la clave y el permiso), **firma digital PAdES verificable** con pyHanko y un certificado propio (con la firma dibujada) y verificación de firmas, y **censura de verdad** (por recuadros o buscando palabras: lo de debajo desaparece del archivo).
  - Optimización: comprimir (imágenes y contenido) y **OCR** con Vision de macOS, con el texto invisible en su sitio para buscar y copiar.
- Probado con archivos de verdad: las 20 herramientas, la ventana (organizar, editar y censurar desde la vista previa) y el arranque; la app empaquetada lleva una autoprueba (`DMS_20PDF_SELFTEST=1`). Arreglado que la primera compilación se cerrara al abrirla (la vista previa medía 1 píxel al arrancar).
- Demos de Python: `COLLECT = [...]` en el código mete paquetes enteros con sus datos (plantillas, certificados) en la app, y `REQUIRES` acepta condiciones de sistema (`; sys_platform == "darwin"`).
- Web: la página de 20pdf con su guía, sus capturas (resultados reales de las herramientas) y «Cómo se hizo» (6 pasos con el código), su tarjeta, su icono y su línea en el manual.

## 1.0.141 — 2026-11-14

- Nueva demo: **Bloques Neón (C++)**, un juego de bloques que caen en C++ con FLTK, con nombre y aspecto propios: las siete piezas con su bolsa de siete, las tres siguientes, la reserva, la pieza fantasma, giros con rebote en las paredes, caída rápida y suave, combos, dos de cuatro filas seguidas, niveles que aceleran cada 10 filas, la meta del nivel y el récord guardado. Una ciudad de neón de noche dibujada en código, bloques de cristal, destellos y chispas al limpiar filas, el texto grande que salta («¡CUATRO FILAS!», «COMBO x6») y la pantalla que tiembla; teclas sostenidas a su ritmo, pausa y sonidos del sistema en macOS.
- **Plan de viaje: el dosier también se guarda en imágenes**, una PNG por página («Dosier Lisboa - página 1.png»…): al guardar el dosier se elige PDF o imágenes, y en Archivo está «Guardar el dosier en imágenes…».
- Web: la página de Bloques Neón con su guía, sus capturas y «Cómo se hizo» (6 pasos con el código), su tarjeta, su icono y su línea en el manual; la guía de Plan de viaje lo cuenta.

## 1.0.140 — 2026-11-14

- Web, demos: nueva demo web **ARCHITECT · El Despertar de los Pesos**, un juego educativo de redes neuronales que se juega en el navegador: cuatro misiones (sesgo de datos, pesos y activación, descenso de gradiente y overfitting) con la red 3 → 4 → 2 dibujada en vivo (sus pesos se cambian con un clic), las curvas de pérdida de entrenamiento y validación, el mapa del gradiente con su mínimo local y global, y una consola que explica cada época. Una sola página en HTML, JavaScript y Canvas, en español y en inglés, con su página de demo, su guía y sus capturas.

## 1.0.139 — 2026-11-14

- Nueva demo: **Mesa de radio (C++)**, emisoras de internet de todo el mundo en una mesa de mezclas nativa en C++ con FLTK: seis canales con su fader, ▶ y silencio (pueden sonar varias a la vez, cada una a su volumen), pads de colores en dos bancos que buscan emisoras por género en **Radio Browser** (también por nombre y por país), una pantalla con lo que suena en cada canal (metadatos ICY) y el tiempo en el aire, la rueda para sintonizar, REC que graba la emisora tal como llega (en Música › Mesa de radio) y mandos de volumen general, fundido al cambiar de emisora y apagado automático.
- Suena con AVPlayer en macOS (AVFoundation desde C++ con el runtime de Objective-C, un reproductor por canal) y con ffplay en Windows y Linux. Probado de verdad: la búsqueda, lo que suena en emisoras reales y AVPlayer sonando.
- **Plan de viaje: arreglado que se quedara colgado sin terminar el plan.** Al acabar Claude Code, la app liberaba el hilo de trabajo dentro de su propio aviso de fin y la ventana se quedaba esperando para siempre; ahora el hilo se libera solo, hay una prueba de ese camino y, si Claude Code no contesta en 8 minutos, se cancela.
- Web: la página de la Mesa de radio con su guía, sus capturas y «Cómo se hizo» (6 pasos con el código), su tarjeta, su icono y su línea en el manual.

## 1.0.138 — 2026-11-14

- Nueva demo: **Plan de viaje (Pascal)**, un planificador de viajes en Object Pascal con Lazarus que trabaja con **Claude Code**: con el origen, el destino, los días, el ritmo, el presupuesto y lo que le interesa, le pide a Claude Code (la orden `claude -p` con un esquema JSON, en otro hilo y con la opción de cancelar) un plan por los lugares interesantes del destino, día a día y en orden, con la hora, una descripción, un consejo y dónde comer, además de cómo llegar, la mejor época, el presupuesto y consejos.
- El plan se ve y se guarda como **imagen vertical** (1080 × 1920, para el móvil o las historias; se mide antes de dibujar para que quepa todo con el mayor detalle posible) o como **dosier en PDF** (portada, una página por día con su línea de tiempo y los consejos), hecho con fpPDF con las páginas en JPEG (menos de 1 MB). El plan también se guarda y se abre en JSON, y trae un ejemplo (Madrid → Lisboa, 3 días).
- Probado de verdad con Claude Code (Madrid → Oporto, 2 días, en unos 40 segundos) y en inglés (la app pide el plan en el idioma de la interfaz).
- Web: la página de la demo con su guía, sus capturas y «Cómo se hizo» (6 pasos con el código), su tarjeta, su icono y su línea en el manual.

## 1.0.137 — 2026-11-14

- Nueva demo: **Uso de Claude Code (C++)**, su uso de Claude Code día a día en una app nativa en C++ con FLTK: los tokens, lo que cuestan y las sesiones en un **mapa de calor como el de GitHub** (un cuadrado por día del último año, en cuatro tonos), con las cifras de hoy, los últimos 7 días, el mes y el año, la racha de días seguidos, las barras de los últimos 30 días por modelo y las tablas por modelo y por proyecto. Ver coste, tokens o sesiones; pasar el ratón o pulsar un día enseña su detalle (entrada, salida, caché, sesiones, mensajes y modelos).
- Dos orígenes: los **registros locales** de Claude Code (`~/.claude/projects`, sirve con cualquier plan, también Pro y Max; el coste es lo que costaría con la API, con los precios de cada modelo, la caché de 5 minutos y de 1 hora y el modo rápido) y la **API de Claude Code Analytics** (`/v1/organizations/usage_report/claude_code`) con una clave de administrador, que da además las líneas, los commits y las PR de cada persona. Los registros se leen una vez, sin copiar las líneas, y luego solo lo nuevo; cada mensaje se cuenta una vez. Comprobado con 7,6 GB de registros reales (10 s la primera vez) contra un cálculo aparte en Python: los mismos mensajes y el mismo coste.
- Vive en la **barra de menús** de macOS con lo gastado hoy y un menú con la semana, el mes, los últimos 7 días y el gasto por modelo; se actualiza sola cada 15 minutos. Presupuesto mensual con aviso al pasarlo, exportar a CSV y ajustes (la clave se guarda solo para su usuario y va a curl en un archivo, no en la línea de órdenes).
- Web: la página de la demo con su guía, sus capturas y «Cómo se hizo» (8 pasos con el código), su tarjeta, su icono y su línea en el manual.

## 1.0.136 — 2026-11-12

- Web, página de demos: al pulsar la captura de una demo se abre una **vista previa** a pantalla completa con sus cuatro capturas (la demo y los tres pasos de su guía, con su título), su descripción y el enlace a su página. Con las flechas (o ← → del teclado, o deslizando en el móvil) se pasa a la demo anterior o a la siguiente; ↑ ↓ cambian de captura y Esc la cierra. Respeta el filtro por lenguaje y ⌘/Ctrl + clic sigue abriendo la página de la demo.
- La dirección lleva la demo que se está viendo (`/demos?ver=pascal_opend`), para compartirla.

## 1.0.135 — 2026-11-12

- Nueva demo: **OpenD++ (Pascal)**, un editor de diseño de interfaces en Object Pascal con Lazarus, inspirado en las herramientas de diseño colaborativo pero con otra distribución: las herramientas en una columna a la izquierda, el inspector a su lado, las capas, la biblioteca y los comentarios a la derecha, y las páginas como pestañas arriba, con reglas y barra de estado.
- OpenD++: marcos con 16 tamaños de dispositivo (teléfono, tableta, escritorio, redes y presentaciones), rectángulos, elipses, líneas, flechas, polígonos, estrellas, pluma con curvas (y edición de sus puntos), texto con fuente, tamaño, interlineado, espaciado y alineación, e imágenes como relleno de cualquier forma. Grupos, marcos que recortan, componentes con instancias (con sus textos cambiados y «Separar la instancia»), diseño automático en fila o columna con hueco, margen y abrazar el contenido, guías inteligentes con distancias, alinear y repartir, orden de capas, ocultar y bloquear, estilos de color, varias páginas, comentarios con chinchetas, deshacer y rehacer, copiar y pegar, y guardar y abrir diseños .opend.
- OpenD++: modo Prototipo (arrastrar una capa hasta otra pantalla, con animación disolver, deslizar o empujar, y Presentar a pantalla completa), modo Código (el CSS y el Flutter de cada capa y las medidas entre capas), exportar a PNG (1x a 4x, con transparencia) y SVG, y tema claro y oscuro.
- OpenD++: menú **IA**: copia (o guarda) una plantilla JSON con las instrucciones, el formato y un ejemplo para pedirle un diseño a ChatGPT, Claude u otra IA; su respuesta se pega en OpenD++ (o con ⌘V en el lienzo) y se crean las páginas, los marcos, los componentes, las instancias y los enlaces del prototipo. También copia la selección como JSON para pedir cambios.
- OpenD++: todo se dibuja con un rasterizador propio en Pascal (cobertura exacta por píxel, transparencias, degradados, sombras con desenfoque, texto e imágenes), nítido en Retina. En español y en inglés, con sus pruebas internas sin ventana y las capturas dibujadas por la propia app.
- Web: la página de la demo con su guía, sus capturas y «Cómo se hizo» (6 pasos con el código), su tarjeta, su icono y su línea en el manual.

## 1.0.134 — 2026-11-11

- MyWhatsapp 1.0.33: **modo consola**. Archivo › Abrir el modo consola abre la Terminal con `MyWhatsapp --console` (también se puede escribir a mano): la misma app, sin ventana, con todo. Ve los chats y los que esperan respuesta, abre uno y lee sus mensajes (numerados), busca, escribe y envía (también archivos, arrastrándolos a la terminal), reenvía, pide respuestas a la IA, las mejora o corrige, traduce, pregunta al asistente e investiga un mensaje, y lleva tareas, CRM, panel de cifras, etiquetas, ficha, mensajes diarios, modo ocupado, plantillas, estados, varios números, el PIN y las claves. Las órdenes valen en español y en inglés («ayuda» / «help»).
- MyWhatsapp: en la consola, lo que en la ventana es un diálogo es una pregunta (sí/no, una ficha campo a campo, un menú numerado) y lo que llega mientras tanto (un mensaje nuevo, las respuestas de la IA, la del asistente) sale encima de la línea de la orden. El código QR para vincular WhatsApp se dibuja en la terminal. El PIN se pide sin que se vea y la consola no sale en el Dock.
- Demos bilingües: al abrirse en el otro idioma, la demo conserva los argumentos (por ejemplo `--console`).
- Web: el paso 16 de «Cómo se hizo» de MyWhatsapp (el modo consola), la tarjeta, la guía y el manual.

## 1.0.133 — 2026-11-11

- Nueva demo: **DMarlonPass (C++)**, un gestor de contraseñas compatible con KeePass y KeePassXC, nativo en C++ con FLTK y sin bibliotecas. Abre y guarda archivos .kdbx (KDBX 4; también abre los KDBX 3.1 de KeePass 2 y los guarda como KDBX 4) con AES-256 o ChaCha20, Argon2d, Argon2id o AES-KDF, contraseña maestra y archivo de clave (lee y crea el XML 2.0 de KeePass).
- DMarlonPass: toda la criptografía escrita en el código y comprobada con los vectores oficiales: SHA-256 y SHA-512 (FIPS 180-4), HMAC-SHA-256 (RFC 4231), AES-256 (FIPS 197), ChaCha20 (RFC 7539), Salsa20, BLAKE2b (RFC 7693) y Argon2 (RFC 9106). El formato, con HMAC por bloques, valores protegidos con ChaCha20 y gzip. Compatibilidad probada en los dos sentidos con keepassxc-cli y pykeepass; las pruebas internas llevan dentro una base de datos de cada uno.
- DMarlonPass: grupos, entradas con historial (la versión anterior al editar), papelera, búsqueda, generador de contraseñas con medidor de fuerza, revisión de seguridad (vacías, débiles, repetidas y de más de un año), copiar con el portapapeles que se vacía a los 20 s, atajos como en KeePass y bloqueo a los 5 minutos que borra de la memoria lo descifrado. Lo que no conoce del archivo (iconos, adjuntos, campos propios) se guarda tal cual; los archivos se escriben aparte y se renombran, con permisos solo para la persona.
- Web: la página de la demo con su guía, sus capturas y «Cómo se hizo» (8 pasos con el código), su tarjeta, su icono y su línea en el manual.

## 1.0.132 — 2026-11-11

- MiniLang: **curso de inglés de 10.000 palabras**, de A1 a C2: 400 unidades y unas 19.000 frases reales de Tatoeba (tatoeba.org, CC BY 2.0 FR). Cada unidad enseña unas 25 palabras nuevas, en frases que solo usan palabras ya vistas; el inicio dice cuántas palabras lleva («103 de 10.000 palabras») y baja solo hasta la unidad por la que va. En inglés, la misma app trae el curso de español de 10.000 palabras.
- MiniLang: el curso grande va dentro de la app (Contents/Resources/paquetes) y se instala solo la primera vez; el curso corto de 180 frases sigue en «Idiomas…», con su progreso aparte. Unidades con sus propias lecciones (hasta 8), nivel C2 y prueba de nivel por tramos en los cursos grandes.
- El script que arma el curso (scripts/demo-extra/minilang/build_course.py): ordena las palabras por lo que se usan en dos millones de frases, deja fuera los nombres propios y elige para cada palabra las frases que se entienden con ella.
- Web: «Cómo se hizo» de MiniLang con el paso 8 (el curso de 10.000 palabras) y la tarjeta, la guía y el manual al día.

## 1.0.131 — 2026-11-11

- MiniLang: el botón «Comprobar» / «Continuar» ya no desaparece. Al pasar el ratón por las respuestas, el dibujo se repintaba encima del botón y lo tapaba; ahora se repinta el tablero entero, con el campo y el botón encima. Una prueba de la interfaz lo comprueba.

## 1.0.130 — 2026-11-11

- Nueva demo: **MiniLang (C++)**, para aprender idiomas con juegos cortos, nativa en C++ con FLTK. Cada unidad tiene tres lecciones de diez juegos: elegir la traducción (también con las teclas 1 a 4), ordenar las palabras, unir parejas, escribir la traducción y escuchar y escribir (con la voz del Mac). Con vidas (vuelven solas; el repaso devuelve una), experiencia, meta diaria, racha de días y repaso espaciado (cada frase vuelve a los 1, 2, 4, 7, 15 o 30 días). Las erratas y los acentos se aceptan, avisando.
- MiniLang: el curso de inglés va de A1 a C1 (15 unidades, 180 frases, de los saludos a las expresiones y el inglés formal), con prueba de nivel para saltar lo que ya se sabe. En inglés, la misma app enseña español. Los idiomas son paquetes .json: francés, italiano, alemán y portugués (primeros pasos) se instalan desde «Idiomas…», y «Importar un paquete…» acepta los hechos por otros.
- MiniLang vive en la barra de menús de macOS con la racha y lo que falta para la meta («🔥 6  15/20»); su menú abre la lección siguiente o un repaso rápido.
- Web: la página de la demo con su guía, sus capturas y «Cómo se hizo» (7 pasos con el código), su tarjeta, su icono y su línea en el manual.

## 1.0.129 — 2026-11-11

- MyWhatsapp 1.0.32: **varios números en pestañas**. Arriba de la lista, una pestaña por número y «+» (o Archivo › Añadir otro número…) para vincular otro con su código QR. Cada número tiene sus chats, sus tareas, su CRM, sus fichas, sus etiquetas y sus mensajes diarios; los ajustes, las claves de la IA, las plantillas, los modos ocupado y los colores son comunes. Todos siguen conectados a la vez: la pestaña de otro número cuenta lo que le llega. Clic derecho en una pestaña: cambiarle el nombre o quitar el número (se desvincula; sus datos se quedan en el Mac). WhatsApp Desktop y el panel de cifras son del número principal.
- Web: el paso 15 de «Cómo se hizo» de MyWhatsapp (los números en pestañas) y la tarjeta de la demo.

## 1.0.128 — 2026-11-11

- MyWhatsapp 1.0.31: **colores de la app** (Ver › Colores… o ⚙️ Ajustes): una sola ficha con el tema (claro, oscuro o como el sistema), el color de la app (verde, azul, morado, naranja, rosa o gris), el fondo del chat (clásico, blanco, gris, azul, verde o rosa suave) y el color de sus mensajes. Cada color tiene su versión clara y oscura; «Volver a los colores de siempre» lo deja como estaba. Los colores con significado (la edad de las tareas, las etapas del CRM, las etiquetas) no cambian.
- Web: el paso 14 de «Cómo se hizo» de MyWhatsapp (los colores).

## 1.0.127 — 2026-11-11

- MyWhatsapp 1.0.30: el chat con la IA (🤖 Asistente) tiene barra de desplazamiento vertical: se arrastra o se pulsa para saltar.
- MyWhatsapp: las respuestas de la IA salen en texto plano: si la IA escribe en Markdown (**negrita**, # títulos, tablas, listas con «-»), la app lo limpia y las listas salen con «•». También en el análisis del panel y en «Valorar a esta persona». Y al asistente se le pide texto plano.
- MyWhatsapp: la conexión con WhatsApp (el puente) se cierra siempre con la app: si la app muere sin avisar, el puente lo nota y se desconecta; nunca hay dos conectados a la misma cuenta (un candado del sistema), y si lo hubiera, la app lo dice. La tubería con el puente ya no la heredan otros procesos (curl).

## 1.0.126 — 2026-11-11

- MyWhatsapp 1.0.29: **🤖 Asistente**, en la barra de apps: un chat con la IA sobre sus chats («¿qué chats tengo sin responder desde hace 3 días?», «¿qué hago con @juan?»). Cada pregunta lleva un resumen de los chats recientes (por responder, etiquetas, tareas, etapa del CRM) y, con @nombre, esa conversación con su ficha, su lead y sus tareas; con Claude puede buscar en la web.
- MyWhatsapp: clic derecho sobre un mensaje › **🤖 Investigar con la IA**: lo lleva al asistente para analizarlo; las respuestas listas salen con «Usar como respuesta», que las deja en el borrador del chat del cliente. En el asistente, Enter nunca envía nada por WhatsApp.
- MyWhatsapp: la lista de chats de la izquierda tiene barra de desplazamiento (se arrastra o se pulsa para saltar).
- Web: el paso 13 de «Cómo se hizo» de MyWhatsapp (el asistente) y la captura del asistente.

## 1.0.125 — 2026-11-11

- **MyWhatsapp 1.0.28: la barra de apps, a la derecha.** Una columna con cada parte de MyWhatsapp, con su icono y su nombre: 💬 Chats (vuelve al último chat), ✅ Tareas, 💼 CRM, 📊 Panel, 🎨 Estados, 📋 Plantillas, 🏷 Etiquetas (el filtro) y 🔕 Ocupado (en naranja si hay un modo activo); abajo, 🔒 Bloquear (o poner el PIN) y ⚙️ Ajustes (las claves de la IA, conectar WhatsApp, el PIN, el tema y la barra lateral compacta). La abierta sale resaltada. El chat y el panel de abajo se estrechan para dejarle sitio, y la barra se queda a la derecha al ensanchar la ventana. Los botones 📊 💼 🎨 de la fila de Tareas pasan a la barra (📦 Archivados se queda).
- Probado con la prueba de la interfaz: la barra a la derecha del chat y del panel, sus diez botones, abrir el CRM (resaltado), volver a los chats y las opciones de Ajustes; las pruebas del diseñador, el panel y el CRM se abren ahora desde la barra.

## 1.0.124 — 2026-11-11

- **MyWhatsapp 1.0.27: mensajes automáticos diarios.** En un chat, «⋯ › 📅 Mensaje automático…» abre una ficha: activo, la hora (08:30), los días (todos, de lunes a viernes o fines de semana), qué decirle («Desearle buen día con cariño»), «✨ Que lo escriba la IA» (un mensaje distinto cada día, según lo último que hablaron; si no, se envía el texto tal cual) y «Revisar antes de enviar». A su hora, se envía (por el puente o la API oficial) o, para revisar (o sin WhatsApp conectado), se deja como respuesta propuesta en el chat («Enviar» / «Usar») y se avisa en la barra de menús («📅 Revisar el mensaje para Laura»). Sale una vez al día, y solo en las dos horas siguientes a su hora: si la app estaba cerrada, ese día se salta (nada de «buenos días» por la tarde). El chat lleva «📅 08:30» en la cabecera. Se guardan en `programados.jsonl`.
- Probado: las pruebas internas (guardar y leer; cuándo toca: a su hora, antes no, más de dos horas tarde no, el sábado con «de lunes a viernes» no, y no se repite el mismo día) y la de la interfaz (la ficha y la hora en la cabecera, que toca y queda para revisar, en la barra de menús, la propuesta al abrir el chat, y por el puente de prueba, que sale tal cual).

## 1.0.123 — 2026-11-11

- **MyWhatsapp 1.0.26: las cifras del panel llevan a sus chats.** Un clic en «Mensajes recibidos», «Enviados» o «Chats activos» filtra la lista con los chats activos en ese periodo; en «Responde en» o «Por responder ahora», con los que esperan su respuesta; en «Sin respuesta», con los que no le contestan (el panel sigue a la vista); «Tareas pendientes» abre las tareas, «Leads abiertos» el CRM, y un nombre de «Quién más le escribe» abre su chat.
- **MyWhatsapp: el análisis de la IA se desplaza.** El texto del análisis del panel (y el de «Valorar a esta persona») se desplaza con la rueda o el trackpad dentro de su tarjeta, con una barrita que dice por dónde va.
- **MyWhatsapp: el modo ocupado, también solo para un contacto.** En un chat, «⋯ › 🔕 Ocupado con este contacto…» elige uno de sus modos solo para esa persona: si le escribe después, se le contesta solo (una vez), y a los demás no se les envía nada (salvo que también tenga un modo general activo; con los dos, ese contacto recibe el suyo). Sale en la cabecera del chat («🔕 En una reunión»; un clic lo cambia o lo quita) y se recuerda al volver a abrir la app.
- Probado: las pruebas internas (a quién se contesta con un modo solo para un contacto; guardarlo y leerlo) y la de la interfaz (cada cifra del panel y adónde lleva, el análisis largo que se desplaza, activar el modo para un contacto, verlo en la cabecera y quitarlo, y por el puente de prueba: si ese contacto no escribe no se envía nada, y si escribe se le contesta solo a él).

## 1.0.122 — 2026-11-11

- **MyWhatsapp 1.0.25: el panel de sus mensajes, con IA.** El botón «📊», en la fila de Tareas, abre un panel con las cifras de los últimos 7 o 30 días: mensajes recibidos y enviados, chats activos, lo que tarda en responder (el tiempo típico —la mediana— y la media, en chats individuales), los chats por responder ahora y sin respuesta, las tareas pendientes y los leads abiertos con su importe; debajo, los mensajes por día (recibidos y enviados), a qué hora le escriben y quién más le escribe. Se calcula en otro hilo con recuentos sobre la base de WhatsApp Desktop, sin leer ningún mensaje, y cada mensaje se cuenta una vez aunque WhatsApp Desktop lo guarde repetido. «✨ Análisis con IA» manda solo esas cifras y los nombres de los chats (nunca un mensaje) y devuelve tres conclusiones, tres recomendaciones y una alerta si hace falta.
- Probado: las pruebas internas (el panel con una base inventada: el mensaje repetido cuenta una vez, por hora, quién más escribe, lo que tardo en contestar y un periodo sin mensajes; los tiempos para leerlos) y la de la interfaz (abrir el panel, 7 y 30 días, el análisis y cerrarlo, y que a la IA solo van cifras y nombres); con los chats de este equipo, solo con recuentos, salen 3.107 recibidos y 2.880 enviados en 30 días (con los repetidos habrían sido 4.185).

## 1.0.121 — 2026-11-11

- **MyWhatsapp 1.0.24: etiquetas.** En un chat, «⋯ › 🏷 Etiquetas…» pone o quita las suyas, crea una (con su nombre y su color, en una ficha) o la borra. Salen en la cabecera del chat (pastillas de color junto al nombre), como cuadritos de color en la lista y como filtros en el desplegable («🏷 Cliente  5»). Las de WhatsApp también se ven: las lee de WhatsApp Desktop (`Labels.sqlite`, solo lectura; en este equipo no hay ninguna) y las recibe el puente cuando cambian en el teléfono (también cuando se borran); esas se cambian en el teléfono. Las suyas se guardan en `etiquetas.jsonl`.
- Probado: las pruebas internas (una `Labels.sqlite` inventada, solo las activas; guardar y leer las suyas) y la de la interfaz (la etiqueta en la cabecera, crear una y ponerla, quitarla, filtrar por ella, una de WhatsApp por el puente, que no se cambia aquí, y borrada en WhatsApp); el puente, compilado de nuevo con sus pruebas.

## 1.0.120 — 2026-11-11

- **MyWhatsapp 1.0.23: CRM.** El botón «💼», en la fila de Tareas, abre un tablero con los leads por etapas (Nuevo, Contactado, Propuesta, Negociación, Ganado y Perdido): cada columna dice cuántos hay y su importe, y arriba, cuántos están abiertos, cuánto hay en juego y cuánto se ha ganado. Cada tarjeta lleva el lead, su chat, su importe y una bolita según los días sin moverse; ◀ ▶ la pasan de etapa, un clic abre su chat y ✕ la borra. Desde un chat, «⋯ › 💼 CRM…» lo añade (un lead enlazado al chat) o le cambia la etapa, y la etapa sale en la cabecera del chat (un clic la cambia o lo quita del CRM). Se guardan en `crm.jsonl`.
- **MyWhatsapp: la ficha del contacto, como en Odoo.** «⋯ › 👤 Ficha del contacto…» abre una ficha con todo: tipo (individual o compañía), título, nombre, empresa, puesto, calle, calle 2, ciudad, provincia, C.P., país, NIF, teléfono, móvil, correo, web, etiquetas y notas internas. Se guarda en MyWhatsapp (`fichas.jsonl`) y, con su casilla, también en Contactos (una vCard con la dirección, el puesto y el NIF, que la app Contactos añade y iCloud lleva al iPhone).
- **MyWhatsapp: los datos, en una sola ventana.** Lo que antes se preguntaba con varias ventanas seguidas ahora es una ficha de dos columnas, con «Guardar» y «Cancelar»: los modos ocupado (nombre, mensaje y «✨ Que conteste la IA»), las plantillas, el PIN (y repetirlo), las claves de la IA, la conexión con la API oficial, los textos de un estado y los leads.
- Probado: las pruebas internas (leer y guardar los leads, los importes con miles y decimales en los dos formatos, las fichas, la vCard completa) y la de la interfaz: el tablero, pasar un lead a «Ganado», un lead desde un chat con su importe, la etapa en la cabecera, cambiarla y quitarla, la ficha del contacto (guardada, y en Contactos con la dirección, el puesto y el NIF), y cada ficha nueva (modos, plantillas, PIN —también dos distintos—, textos del estado). La ficha del contacto y el tablero tienen capturas.

## 1.0.119 — 2026-11-11

- **MyWhatsapp 1.0.22: añadir el contacto de un chat a sus Contactos (y al teléfono).** En el botón «⋯» de un chat individual, «👤 Añadir a mis contactos…» pregunta el nombre y los apellidos (ya rellenos con el nombre del chat), la empresa y el correo, hace una ficha vCard con el teléfono del chat y la abre con la app Contactos de macOS, que pregunta si añadirla; desde ahí, iCloud la lleva al iPhone. Así MyWhatsapp no necesita permiso sobre sus contactos y es usted quien confirma. Si el número ya está en su agenda (la que guarda WhatsApp Desktop, consultada solo para ese número), avisa con el nombre que tiene antes de crear otro. En los grupos no se ofrece.
- Probado: las pruebas internas (la vCard con comas, punto y coma y saltos de línea escapados) y la de la interfaz (la ficha con el nombre del chat, el teléfono y lo escrito, y que en un grupo no se puede); con la agenda de este equipo, solo contando, la consulta encuentra los contactos guardados.

## 1.0.118 — 2026-11-11

- **MyWhatsapp 1.0.21: los ✓ de sus mensajes.** Junto a la hora de cada mensaje suyo salen los ✓ de WhatsApp: ✓ enviado, ✓✓ entregado y ✓✓ en azul, leído (o escuchado, en las notas de voz). Salen del estado que guarda WhatsApp Desktop (`ZMESSAGESTATUS`) y, en lo que va por el QR, de los acuses de recibo que pasa el puente (`wabridge`: entregado y leído), que suben el estado aunque lleguen antes que el propio mensaje; al juntar Desktop y el puente se queda el estado más avanzado. En este equipo, contando sin leer nada, en 40 chats: 772 leídos, 130 entregados y 48 enviados.
- Probado: las pruebas internas (el estado leído de la base, los acuses, el orden en que lleguen y juntar con Desktop), la de la interfaz y la de la app empaquetada, y el puente compilado de nuevo con sus pruebas.

## 1.0.117 — 2026-11-11

- **MyWhatsapp 1.0.20: el bloqueo con PIN ya no deja ver nada.** La pantalla del candado tapaba la ventana, pero la conversación se redibuja cada segundo y volvía a pintarse por encima, así que se veían los chats. Ahora, al bloquear, se esconde todo lo de la ventana (la lista, el chat, el panel de abajo y la barra de estado) y solo queda el candado con el campo del PIN; al poner el PIN bueno vuelve todo. La prueba de la interfaz comprueba que, bloqueada, no queda nada visible salvo el candado, y hay una captura del bloqueo.
- El puente de WhatsApp (`wabridge`) ya pasa los acuses de recibo de sus mensajes (entregado y leído) y marca como enviado lo que envía: es la base de los ✓ de la próxima versión.

## 1.0.116 — 2026-11-11

- **MyWhatsapp tiene su propia versión: la 1.0.19.** Va en el título de la ventana y en Acerca de, y Ayuda › Novedades enseña lo nuevo de cada versión, de la 1.0.1 (leer los chats y proponer respuestas) a esta. Sube con cada cambio de la app, aparte de la versión del estudio.
- **MyWhatsapp: bloqueo con PIN de 4 cifras.** Archivo › Bloqueo con PIN… pone el PIN (dos veces; se guarda resumido en el Llavero, nunca tal cual). Con PIN, la app se abre bloqueada; Cmd+L la bloquea al momento, y se bloquea sola tras 1, 5 o 15 minutos sin usarla (o nunca). Bloqueada, un candado tapa toda la ventana, no responden los atajos ni los menús (salvo Salir) y el menú de la barra de menús no enseña los nombres de los chats. Es un bloqueo de pantalla: no cifra los datos. Para quitarlo pide el PIN de ahora.
- **MyWhatsapp: «✨ Valorar a esta persona».** En el botón «⋯» de la cabecera: la IA lee los últimos mensajes del chat y responde, con respeto y sin etiquetas, cómo es esa persona al comunicarse, qué le importa, cómo tratarle, qué evitar y un siguiente paso; sale en una tarjeta sobre el chat, con «Copiar». Avisa la primera vez de que la conversación se envía a la IA.
- Probado con la prueba de la interfaz: poner el PIN, bloquear (la barra sin nombres), un PIN malo, el bueno, quitarlo, y la tarjeta de la valoración.

## 1.0.115 — 2026-11-11

- **MyWhatsapp: arrastrar archivos al chat para enviarlos.** Al arrastrar archivos desde el Finder sobre la conversación, se resalta con «📎 Suelte para enviar a …»; al soltarlos, pregunta («¿Enviar 2 archivos a Laura?», con sus nombres) y los envía (lo escrito en el borrador va de pie con el primero). Soltarlos sobre el borrador también los envía, en vez de pegar sus rutas. Entiende las rutas tal cual y como `file://` con espacios codificados, y no envía carpetas.
- **MyWhatsapp: la lista, más compacta.** Los filtros ya no ocupan dos filas: son un desplegable («Todos ▾», o el filtro activo con su número) junto a «««» y «🔕 Ocupado», en una sola fila. Estados y Archivados pasan a ser dos botones (🎨 y 📦 con su número) en la fila de Tareas.
- **MyWhatsapp: la barra lateral se pliega.** «««» (o Ver › Barra lateral compacta) la deja en solo las fotos, con los números de sin leer y las bolitas de las tareas; «»»» la vuelve a abrir. Se recuerda al volver a abrir la app. Al ensanchar la ventana, en el panel de abajo crece el borrador.
- **MyWhatsapp: reenviar mensajes.** El clic derecho sobre un mensaje trae «Reenviar…»: se elige uno de los 15 chats más recientes o se busca otro por su nombre, y se envía el texto (y el archivo, si está descargado).
- **MyWhatsapp: limpiar un chat (solo en MyWhatsapp).** El botón «⋯» de la cabecera trae «Limpiar el chat»: tras confirmar, se ocultan sus mensajes hasta ese momento (en WhatsApp no se borra nada) y «Deshacer la limpieza» los vuelve a enseñar.
- **MyWhatsapp: plantillas de mensajes.** «📋 Plantillas», junto al borrador, inserta un mensaje guardado ({nombre} se cambia por el nombre del contacto); vienen cuatro (saludo, gracias, presupuesto enviado y horario de atención) y se crean, editan y borran desde el mismo menú.
- **MyWhatsapp: el icono de la barra de menús dice «chats por responder / tareas pendientes»** (por ejemplo «15 / 3») y su menú trae «✅ Tareas pendientes», que las abre.
- Probado: las pruebas internas (las rutas al soltar, también `file://`) y la de la interfaz: arrastrar y soltar un archivo (se envía por el puente de prueba), plegar y abrir la barra, cada filtro desde el desplegable, los archivados, insertar, crear y borrar una plantilla, limpiar el chat y deshacerlo, reenviar, y el menú de la barra con las tareas.

## 1.0.114 — 2026-11-11

- **MyWhatsapp: diseñar, editar y publicar estados de WhatsApp.** La fila «🎨 Estados», en la lista, abre un diseñador al estilo Canva en la zona del chat: siete plantillas con degradados y adornos (Cielo, Atardecer, Menta, Noche, Papel, Oferta y WhatsApp), título, texto, pie (un hashtag, una web o una llamada a la acción), un emoji grande y una foto suya, con la vista previa vertical (9:16) al lado. «✨ Con IA» pregunta de qué trata el estado y la IA escribe el título, el texto, el pie y el emoji y elige la plantilla (sin inventar precios ni fechas). Los estados quedan guardados (`estados.jsonl`), en miniatura a la izquierda, para volver a editarlos o borrarlos. «⬇ Guardar imagen» lo guarda como PNG de 1080×1920 y «📤 Publicar», tras confirmar, lo publica como estado de WhatsApp: el puente (`wabridge`) tiene una orden nueva, `status`, que lo envía a `status@broadcast` con la privacidad de estados de su WhatsApp. Publicar necesita WhatsApp vinculado por QR (la API oficial de Business no publica estados). El diseño se dibuja con FLTK en una superficie fuera de pantalla, a cualquier tamaño, y las vistas previas quedan en caché.
- Probado: las pruebas internas (guardar y leer los diseños, leer lo que propone la IA aunque venga entre ```, la imagen de 1080×1920), la de la interfaz (abrir el diseñador, elegir la plantilla, cambiar el título, quitar la foto, nuevo, borrar, guardar la imagen y volver a leerla, y el aviso sin WhatsApp vinculado), la publicación de verdad por un puente de prueba, un estado con IA contra un servidor de prueba de Claude, y el puente en Go compilado de nuevo con sus pruebas.

## 1.0.112 — 2026-11-11

- **MyWhatsapp: el modo ocupado (las respuestas automáticas), siempre a mano.** En la barra de menús, el menú del icono trae los modos ocupado: un clic activa uno (otro clic en el mismo lo desactiva) sin abrir la ventana, y con un modo activo el icono pasa a ser una luna. En la ventana, arriba a la derecha de los filtros, el botón «🔕 Ocupado» abre el menú de los modos; con uno activo, sale en naranja con su nombre.
- Probado: activar un modo y desactivarlo desde la barra de menús, y el botón de la lista con el modo activo.

## 1.0.111 — 2026-11-11

- **MyWhatsapp: arreglado «por responder» (salía 742) y todo lo que compara con la fecha.** La función que daba «ahora» contaba los segundos desde que se encendió el equipo, no la fecha: servía para medir intervalos, pero se usaba también para comparar con la fecha de los mensajes. Por eso el filtro «Por responder (3 días)» y el número de la barra de menús contaban casi todos los chats (742 en este equipo; con la fecha de verdad son 13), la hora local junto a la bandera salía mal, las tareas se guardaban con una fecha equivocada (sus bolitas no cambiaban de color) y un modo ocupado habría contestado a todos los chats individuales cuyo último mensaje no era suyo, no solo a quien escribiera después de activarlo (en este equipo no había ningún modo activo: no se envió nada). Ahora todo eso usa la fecha de verdad; las tareas ya guardadas reciben la de ahora. Las pruebas usaban una fecha fija y no lo veían: ahora hay pruebas con la fecha de verdad (el filtro, la barra y la hora local), y se comprobó con los chats de este equipo, solo contando, que salen los 13 que dice la base de datos.
- **MyWhatsapp: «✨ Mejorar» y «Aa Corregir» junto al borrador.** «✨ Mejorar» manda lo que escribe (con la conversación, para el contexto) a la IA, que lo devuelve más claro y natural, en el mismo idioma, tono e intención; sale como una respuesta propuesta, con «Enviar», «Usar» y «Copiar», sin tocar el borrador. «Aa Corregir» corrige solo la ortografía, los acentos, la gramática y la puntuación, en el mismo borrador, y Cmd+Z lo deshace. Probado con la prueba de la interfaz (sin texto, mejorar, corregir, Cmd+Z y nada que corregir).

## 1.0.110 — 2026-11-11

- **MyWhatsapp: respuestas automáticas con IA.** Al crear o editar un modo ocupado se elige cómo contesta: «Contestar con este mensaje, tal cual» o «✨ Que conteste la IA». Con IA, el texto del modo es su instrucción (por ejemplo «En una reunión hasta las 18:00»): cuando alguien le escribe en privado, la IA elegida (Claude o ChatGPT) lee los últimos mensajes de ese chat y escribe una respuesta breve y natural, en el idioma de la conversación, sin inventar datos ni prometer nada en su nombre; se envía una vez por persona, como los demás. Si la IA falla o no hay clave, se envía el texto del modo tal cual, para que nadie se quede sin respuesta. Al elegirlo, avisa de que esos mensajes se envían a la IA. En el menú, los modos con IA llevan ✨.
- Probado: guardar y leer los modos con IA, crear uno y pasarlo a IA desde el menú, la respuesta sin clave (sale el texto del modo por el puente de prueba) y una respuesta automática de verdad contra un servidor de prueba de Claude.

## 1.0.109 — 2026-11-11

- **MyWhatsapp en la barra de menús, con cuántos chats esperan respuesta.** Arriba, en la barra de menús de macOS, MyWhatsapp enseña su icono y el número de chats por responder (le escribieron en los últimos 3 días y el último mensaje no es suyo; sin los archivados). Su menú los lista, del más reciente al más antiguo, con el nombre, el último mensaje y la hora: uno abre MyWhatsapp en ese chat. Al cerrar la ventana (o con Archivo › Esconder en la barra de menús), la app no se cierra: sale del Dock y sigue en la barra, con el puente conectado y el modo ocupado contestando. «Abrir MyWhatsapp» la vuelve a enseñar y «Salir de MyWhatsapp» la cierra de verdad. Está hecho en C++ con el runtime de Objective-C (NSStatusItem, como el monitor de sitios web); el menú solo se rehace cuando cambia algo.
- Probado: las pruebas internas (quiénes esperan respuesta: el orden, los que contesté, los archivados y los de hace más de 3 días) y la de la interfaz (el número y el menú con los chats de ejemplo, y abrir un chat desde el menú).

## 1.0.108 — 2026-11-11

- **MyWhatsapp: modos ocupado, tantos como quiera.** En Archivo › Modo ocupado… se elige un modo («En una reunión», «Conduciendo», «De vacaciones» o los que cree con «+ Nuevo modo…», cada uno con su mensaje; también se editan y se borran). Mientras hay uno activo, a quien le escriba en privado después de activarlo se le contesta solo con el mensaje de ese modo, una vez por persona (no a los grupos ni a los archivados), por el puente o la API oficial; a quién se contestó se guarda, así que al volver a abrir la app no se repite. La barra de estado dice «🔕 Ocupado: …». Sin WhatsApp conectado para enviar, la app lo avisa al activarlo.
- Probado: las pruebas internas (guardar y leer los modos; a quién se contesta: solo a los chats individuales cuyo último mensaje es suyo, llegado después de activarlo y sin respuesta automática antes) y la de la interfaz: activar, crear, editar, borrar el activo y desactivar, y la respuesta automática de verdad por un puente de prueba, que sale una sola vez aunque se compruebe dos.

## 1.0.107 — 2026-11-11

- **MyWhatsapp: la foto del contacto, en grande.** Tocar la foto en la cabecera del chat la abre en el visor, con su nombre arriba y «⬇ Descargar».
- **MyWhatsapp: el texto que tapa la cabecera ya no se selecciona.** Las líneas de un mensaje que quedan bajo la cabecera, al subir, no cuentan para seleccionar.
- La prueba de «descargar la foto» de la 1.0.106 fallaba al correr con una carpeta de ajustes nueva (guardaba la copia en una carpeta que aún no existía): era la prueba, no la app; ahora crea la carpeta antes. Probado: la prueba de la interfaz completa, también con la carpeta de ajustes vacía, y la de la app empaquetada.

## 1.0.106 — 2026-11-11

- **MyWhatsapp: las fotos, primero en grande.** Tocar una foto (o un sticker) ya no la abre fuera: se ve en grande sobre la conversación, lo más grande que quepa, con su pie de foto arriba y tres botones: «⬇ Descargar» (pregunta dónde guardar una copia, en Descargas por defecto; los stickers se guardan como PNG), «Abrir con su programa» y ✕. Esc o ✕ lo cierran. Los documentos, vídeos y notas de voz se siguen abriendo con su programa.
- Probado: la prueba de la interfaz toca la foto del chat de ejemplo, comprueba que el visor solo tiene sus botones (nada del chat debajo), descarga la copia y la vuelve a leer como imagen de 520 píxeles de ancho, y la cierra con Esc.

## 1.0.105 — 2026-11-11

- **MyWhatsapp: los chats archivados, aparte.** Los chats que archivó en WhatsApp (`ZARCHIVED`) ya no se mezclan con los demás: quedan detrás de una fila «📦 Archivados» con cuántos hay, como en WhatsApp, y «← Archivados» vuelve a la lista.
- **MyWhatsapp: filtros predefinidos en la lista.** Encima de los chats, fijos: «Todos», «Con tareas» (los que tienen tareas pendientes), «Por responder (3 días)» (le escribieron en los últimos 3 días y el último mensaje no es suyo) y «Sin respuesta» (escribió usted y no le han contestado), cada uno con cuántos chats tiene.
- Probado: la consulta con una base inventada que tiene un chat archivado, y la prueba de la interfaz con clics en cada filtro, en los archivados y en volver.

## 1.0.104 — 2026-11-11

- **MyWhatsapp: chatear en otro idioma con IA.** «🌐 Traducir», en la cabecera de cada chat, elige el idioma del contacto: «Detectar el idioma» o uno concreto (inglés, castellano, portugués, francés, italiano, alemán, chino, árabe o ruso), y queda guardado para ese contacto. Debajo de cada mensaje recibido sale su traducción a su idioma; al enviar, lo que escribe se traduce al idioma del otro y se envía traducido, y en su bocadillo ve lo enviado con su original debajo. Las traducciones las hace la IA elegida (Claude o ChatGPT) por tandas, con un JSON con el idioma detectado y una traducción por mensaje, y se guardan en `traducciones.jsonl` para no pedirlas otra vez. La primera vez avisa de que esos mensajes se envían a la IA.
- **MyWhatsapp: la bandera y la hora local del contacto.** Bajo el nombre del chat sale la bandera de su país (por el prefijo del teléfono) y su hora local, con la base de zonas horarias del sistema; en los grupos, las de los países de quienes escriben (hasta tres), con sus teléfonos de la agenda.
- **MyWhatsapp: los stickers se ven.** Los stickers son WebP, que FLTK no lee: en macOS, `sips` los convierte a PNG en otro hilo (una vez) y se dibujan en el bocadillo, más pequeños, como en WhatsApp.
- **MyWhatsapp: se ve lo que se busca.** El campo de «🔍 Buscar» quedaba tapado cada vez que la conversación se redibujaba; ahora se dibuja siempre encima.
- Probado: las pruebas internas (las claves de las traducciones, leer la respuesta de la IA aunque venga entre ```, una que no cuadra, el país de un teléfono con los prefijos de República Dominicana y Estados Unidos, la bandera, la hora de Madrid, Buenos Aires y La Habana contra la base de zonas, los países de un grupo, y un sticker WebP de verdad convertido con sips), la de la interfaz (el chat de ejemplo en italiano con su traducción, dejar de traducir, elegir el idioma, la bandera de Italia y los dos países del grupo) y una traducción contra un servidor de prueba de Claude que comprobó la clave, la versión y el modelo.

## 1.0.103 — 2026-11-11

- **MyWhatsapp: seleccionar y copiar texto en el chat.** Arrastre sobre el texto de los mensajes para seleccionarlo (también de varios mensajes) y Cmd+C lo copia con sus saltos de línea; el doble clic toma el mensaje entero. El clic derecho sobre un mensaje abre un menú: Copiar la selección, Copiar el mensaje o Convertir en tarea. Como la conversación la dibuja el código, al dibujar cada línea se guarda dónde empieza cada letra para saber cuál hay bajo el ratón.
- **MyWhatsapp: buscar en el chat y subir por el historial.** «🔍 Buscar» en la cabecera (o Cmd+F) busca en todo el chat (de WhatsApp Desktop carga hasta 5000 mensajes), resalta cada acierto (el actual, en naranja), dice «3 de 7» y salta de uno a otro con ▲ ▼ o Enter (Mayúsculas+Enter hacia delante); Esc la cierra. La rueda del ratón ya sube por la conversación: al llegar arriba se cargan 200 mensajes más, y una flecha ↓ vuelve abajo.
- **MyWhatsapp: la edad de las tareas, con colores.** Cada tarea pendiente lleva una bolita: verde si tiene menos de 24 horas, naranja si pasa de 24 y roja si pasa de 72. El chat del que salió lleva la misma bolita en la lista (la de su tarea pendiente más antigua).
- **MyWhatsapp: sin mensajes repetidos.** WhatsApp Desktop a veces guarda el mismo mensaje dos veces (sobre todo fotos, notas de voz y documentos) y salían dobles. Ahora se juntan por su id de WhatsApp (ZSTANZAID), que es el mismo que trae el puente, así que lo que llega por el QR tampoco se repite con lo de Desktop. En este equipo, contando sin leer nada: en 80 chats, los 3.569 mensajes del puente coinciden por id con los de Desktop y las parejas sospechosas pasaron de 2.091 a 5.
- Probado: las pruebas internas (los ids, juntar Desktop y el puente, los colores por edad, la tarea más antigua de un chat) y la de la interfaz con el ratón y el teclado de verdad: arrastrar para seleccionar, Cmd+C, doble clic, el menú del clic derecho, buscar, Esc, Cmd+F, la rueda y la flecha para volver abajo.

## 1.0.102 — 2026-11-11

- **MyWhatsapp: tareas que se crean desde un chat.** Arriba de la lista de chats hay una fila «✅ Tareas» con las pendientes; al pulsarla, la zona del chat enseña las tareas (pendientes primero, la más nueva arriba; las hechas, tachadas) para marcarlas como hechas, volver al chat del que salieron («Abrir el chat») o borrarlas, y «+ Nueva tarea» crea una suelta. Desde un chat, «+ Tarea» en la cabecera propone como tarea el último mensaje que le escribieron, y el clic derecho sobre cualquier mensaje lo convierte en tarea (también una foto o un documento, con su nombre); siempre se puede retocar el texto antes de guardarla. Cada tarea recuerda su chat y la fecha. Se guardan en `tareas.jsonl`, en la carpeta de la app y solo para el usuario; también en Ver › Tareas. Probado: sus pruebas internas (guardar y leer, el orden, el texto de un mensaje largo o de un adjunto) y la de la interfaz con clics de verdad: la fila de la lista, marcar como hecha, abrir el chat de una tarea, «+ Tarea», el clic derecho sobre un mensaje (y que el izquierdo no crea nada), borrar y una tarea sin chat.

## 1.0.101 — 2026-11-11

- **MyWhatsapp: botón «Enviar ➤», Enter para enviar y envío de verdad, sin la app de WhatsApp.** Junto al borrador están «Enviar ➤» y «📎 Adjuntar»; Enter en el borrador envía y Mayúsculas+Enter hace otra línea (se atrapa con `Fl::event_dispatch` antes de que llegue al campo). Cada respuesta propuesta tiene también «Enviar», que la manda tal cual. La primera vez se elige cómo conectar WhatsApp (Archivo › Conectar WhatsApp para enviar…): con la **API oficial de WhatsApp Business** (la Cloud API de Meta: el identificador del número y el token, que va al Llavero; textos y adjuntos, que se suben antes como formulario; solo chats individuales) o como **dispositivo vinculado con un código QR**, igual que WhatsApp Web, para enviar y recibir en todos los chats y grupos. Este segundo modo lo hace `wabridge`, un programa nuevo en Go con la biblioteca whatsmeow que va dentro de la app: la app lo arranca, le habla por stdin/stdout con una línea JSON por orden, enseña el QR en una ventanita y, una vez vinculado, recibe por él los mensajes, los adjuntos (se descargan a la carpeta de la app) y el historial que manda el teléfono; todo se guarda en `mensajes.jsonl` (solo lo lee el usuario) y se junta con lo de WhatsApp Desktop sin repetir mensajes. La sesión se guarda solo en el equipo, con permisos solo para el usuario. Como no es oficial y va contra las condiciones de WhatsApp, la app avisa del riesgo de bloqueo antes de activarlo. La barra de estado dice cómo se envía («sin conectar», «API oficial», «vinculado (QR)»), y Archivo › Desconectar WhatsApp lo deshace. La demo de macOS y la de Windows llevan el puente compilado (el flujo de las demos instala Go).
- **MyWhatsapp: en los grupos se ve quién escribe.** WhatsApp Desktop ya no guarda el nombre del remitente en claro y salía un código. Ahora se busca en la agenda de WhatsApp Desktop (`ContactsV2.sqlite`, adjuntada a la consulta en solo lectura), luego en el nombre del miembro del grupo, luego en su nombre de perfil («~ Ana», como WhatsApp) y, si no hay ninguno, se pone su teléfono. Ese nombre también es el que lee la IA. En este equipo, en 60 grupos, los 1.118 mensajes de otros tienen nombre (contado sin leer ninguno).
- Probado: las pruebas internas (los cuerpos y las respuestas de la Graph API, el token caducado, los grupos, los tipos de archivo, lo que llega por el puente sin repetir y en orden, juntarlo con Desktop, guardar y leer `mensajes.jsonl`, y los nombres de los grupos con una agenda inventada), la de la interfaz (Enter con un puente de prueba que contesta como el de verdad, «Enviar» en una sugerencia, Mayúsculas+Enter), la API oficial contra un servidor de prueba que comprobó el token, el JSON y la subida del archivo, las pruebas del puente en Go, y la app arrancando el puente de verdad hasta recibir un QR de WhatsApp (sin vincular ninguna cuenta y sin abrir ventanas).

## 1.0.100 — 2026-11-11

- **MyWhatsapp: el resumen de cada chat ya se lee.** En las versiones nuevas de WhatsApp Desktop, la columna del último mensaje guarda datos codificados en vez de texto, y la lista los enseñaba tal cual. Ahora el resumen sale del último mensaje de verdad del chat; si es una foto o un documento, pone «📷 Foto» o «📄 contrato.pdf» (y su texto, si lleva).

## 1.0.99 — 2026-11-11

- **MyWhatsapp ya abre con las fotos de perfil de verdad.** Se cerraba al dibujar la lista si algún contacto tenía la foto en `.jpg`: la copia a su tamaño de una imagen compartida de FLTK se borraba directamente y dejaba roto el registro de imágenes. Ahora cada imagen se carga según sus primeros bytes (JPEG, PNG o BMP), sin imágenes compartidas. Las pruebas cargan fotos de verdad desde el disco (también con la extensión cambiada) y se comprobó que las 614 fotos de perfil de este equipo se cargan, solo contándolas.

## 1.0.98 — 2026-11-11

- **MyWhatsapp: todos los chats, fotos de perfil, adjuntos y tema claro u oscuro.** La lista ya no se queda en 300: carga todos los chats de WhatsApp Desktop (y solo dibuja los que se ven). Cada chat lleva la foto de perfil del contacto, la que WhatsApp guarda en `Media/Profile` (la miniatura de 96×96), recortada en un círculo, en la lista y en la nueva cabecera del chat, con su nombre y su teléfono (o «Grupo»). Los mensajes con adjuntos se ven en la conversación: las fotos descargadas, dentro del bocadillo (un clic las abre); los documentos, vídeos y notas de voz, con su icono, su nombre y su tamaño, y los que WhatsApp no tiene descargados en el equipo lo dicen. En Ver: tema claro, tema oscuro o como el sistema (cambia solo cuando cambia macOS), con los colores de WhatsApp en los dibujos y en los controles del diseño. Se ha quitado «Abrir en WhatsApp»: la app no depende de la de WhatsApp; enviar directamente llegará con la conexión propia. El modo de demostración y las pruebas ya no leen nunca la base de datos de verdad.

## 1.0.97 — 2026-11-11

- **MyWhatsapp (C++): lee sus chats de WhatsApp y propone respuestas con la IA de Claude o de ChatGPT, nuevo ejemplo del estudio y demo para macOS y Windows.** En el Mac lee los chats de WhatsApp Desktop de su base de datos SQLite, en solo lectura y con el SQLite del sistema cargado con `dlopen` (sin bibliotecas nuevas), y se pone al día cada pocos segundos; sin WhatsApp Desktop (o en Windows), importa un chat exportado del iPhone o de Android. La conversación se ve como en WhatsApp (bocadillos, quién escribe en los grupos, horas) y la lista de chats tiene buscador, sin leer y hora del último mensaje. «Sugerir respuestas» manda los últimos 40 mensajes del chat abierto (solo entonces, y avisando la primera vez) a Claude o a ChatGPT, con el estilo elegido (natural, formal, breve, cariñoso o de negocio), lo que quiere decir y unas líneas sobre usted, y devuelve tres respuestas en el idioma del chat. «Usar» la pasa al borrador, «Copiar» la copia y «Abrir en WhatsApp» abre el chat con el texto escrito (`whatsapp://send`), para revisarla y enviarla usted: la app no envía nada. Claude se llama por su API de Mensajes con curl (C++ no tiene SDK oficial): `claude-opus-5-5` con esfuerzo bajo, `anthropic-version: 2026-10-21` y las respuestas de respaldo del servidor (`fallbacks: "default"`) si el modelo declina; ChatGPT, por la API de OpenAI con el modelo que elija. Las claves se guardan en el Llavero de macOS y van a curl en un archivo temporal que solo lee el usuario. Probado: sus pruebas internas (el lector de JSON, los cuerpos de las peticiones, las respuestas de Claude y de OpenAI, la negativa del modelo, los chats exportados de iPhone y de Android, una base de datos inventada con la forma de la de WhatsApp y los enlaces), la de la interfaz con clics, las dos API contra un servidor de prueba que comprobó cabeceras y cuerpo, y la consulta de chats contra la base real de este equipo solo contando filas, sin leer ningún mensaje. Las capturas usan chats inventados.
- **Lanzador de apps: la lista completa, en un submenú.** El menú del icono queda corto (buscar, favoritas y recientes) y todas las apps de la carpeta van en «Todas las aplicaciones (27) ›», que macOS desplaza solo cuando la lista es larga (con más de 40, una opción por letra dentro).

## 1.0.96 — 2026-11-11

- **Grabador de pantalla (C++): para hacer vídeos de YouTube, nuevo ejemplo del estudio y demo para macOS y Windows.** Graba la pantalla entera, una zona de 16:9 (1920×1080 o 1280×720, centrada y ajustada si la pantalla es más pequeña) o una vertical de 1080×1920 para Shorts, con el sonido del micrófono, los clics y el cursor (casillas del diseño), cuenta atrás de 0 a 10 segundos y límite de 1 a 15 minutos. Al grabar, la ventana se esconde para no salir en el vídeo y la barra de menús cuenta «Grabando en 3…» y luego el tiempo («🔴 4:12»), con «Detener y guardar» y «Cancelar sin guardar». En macOS graba `screencapture` (se lanza con `posix_spawn` y se para con SIGINT para que el vídeo quede cerrado); en Windows y Linux, ffmpeg si está instalado. Las grabaciones quedan en Películas › DMarlon Studio, en tarjetas con su miniatura (QuickLook), duración, resolución y tamaño, leídos del propio vídeo (átomos `mvhd` y `tkhd`), con Mostrar, Subir a YouTube (abre la página de subida y el vídeo en el Finder) y A la Papelera. La demo declara el uso del micrófono en su Info.plist. Probado: sus pruebas internas (la lectura de un .mov, las zonas, las órdenes de screencapture y ffmpeg y la lista), la de la interfaz con clics, una grabación de verdad de 1280×720 parada con SIGINT y una prueba de humo que graba 2 segundos con la app y comprueba que la ventana vuelve con el vídeo en la lista (los vídeos de prueba se borraron al momento).

## 1.0.95 — 2026-11-11

- **Relojes del mundo: su hora y, al lado, la del país que marque.** La barra de menús empieza con su hora (📍) y sigue con la de los países marcados, con su bandera: «📍 17:02   🇨🇺 12:02»; los que tienen su misma hora no se repiten. Se marca con un clic en el país del menú del icono o con «En la barra» en su tarjeta; por defecto, el primer país de la lista con otra hora. «Mostrar mi hora en la barra» (en el menú del icono y en Archivo) la quita o la pone. Si venía de la versión anterior con solo su propia hora marcada, se marca también el primer país con otra hora.

## 1.0.94 — 2026-11-11

- **Monitor de sitios web: escáner de puertos.** Cada sitio tiene ahora el botón **Puertos** (y «Escanear puertos» en su menú de la barra, que avisa con el resultado): resuelve su servidor y prueba a la vez los 33 puertos habituales (SSH, web, correo, DNS, bases de datos, Docker, RDP, VNC, Odoo 8069 y 8072…) con conexiones TCP no bloqueantes y un tiempo máximo, en otro hilo. Bajo el sitio salen los abiertos, con su servicio, y en ámbar los que no conviene tener abiertos a internet, con el consejo de cerrarlos o limitarlos a sus IP; «Volver a escanear» lo repite. Está pensado para servidores propios o con permiso, y así lo dice. Probado: la prueba interna abre un puerto en este equipo y comprueba que sale abierto y que uno cerrado no, y que un servidor que no existe da error; la prueba de la interfaz abre y cierra la zona de puertos; y un escaneo de verdad de este equipo encontró justo los puertos de la lista que estaban escuchando.

## 1.0.93 — 2026-11-11

- **Relojes del mundo (C++): la hora de varios países en la barra de menús, nuevo ejemplo del estudio y demo para macOS y Windows.** Por defecto España, Argentina, Venezuela, República Dominicana y Cuba, y otros 34 países para elegir con la lista del diseño; se ordenan con flechas, se quitan, y cada uno se pone o se quita de la barra con un clic (en la tarjeta o en el menú del icono). La barra enseña las horas elegidas con su bandera («🇪🇸 17:02   🇨🇺 12:02») y el menú, todas, con «mañana» o «ayer» y la diferencia con la hora local; formato de 24 o de 12 horas. En la ventana, cada país es una tarjeta con su esfera (oscura de noche), la fecha, la diferencia y su UTC. El horario de verano va en el código (reglas de la Unión Europea, Estados Unidos, Cuba, Chile, Australia y Nueva Zelanda, con un calendario propio), así que funciona igual en Windows. Probado: las pruebas internas comparan, para los 39 países y cada 3 horas de 2025 a 2027, la hora de la app con la base de zonas del sistema (341 640 horas, todas iguales); así apareció que Cuba se quedó en el horario de verano en noviembre de 2026 (tzdata 2026f), que ya está en la regla. La prueba de la interfaz añade países, cambia el formato y hace clic en «En la barra», en las flechas y en «Quitar».
- **Las capturas en inglés de las demos de C++ ya salen en inglés**: el ejecutable inglés de la demo se relanzaba en español según la preferencia de idioma guardada. Las del monitor de sitios se han rehecho. Las capturas y las pruebas de los relojes y del monitor ya no guardan sus datos de ejemplo en la carpeta de ajustes.

## 1.0.92 — 2026-11-11

- **Monitor de sitios web: los botones Abrir, Pausar y Quitar de cada sitio ya funcionan.** El clic caía en la tarjeta del sitio (que también se puede pulsar para elegirla) porque se apuntaba después de los botones; ahora va antes y los botones, encima, ganan el clic. La prueba de la interfaz hace clic en el centro de cada botón y pulsa Pausar con un evento de ratón de verdad.

## 1.0.91 — 2026-11-11

- **Monitor de sitios web (C++): comprueba cada pocos minutos si sus webs contestan y vive en la barra de menús, nuevo ejemplo del estudio y demo para macOS y Windows.** Se añaden direcciones (basta con «ejemplo.com») y un nombre con los campos del diseño; cada sitio se comprueba en el momento y después cada 2 minutos, o cada 1, 5, 10, 15 o 30 (el Combobox del diseño). Las peticiones las hace `curl` en otros hilos (GET con redirecciones y tiempo máximo) y la ventana nunca se congela. La lista, dibujada en código, enseña el estado (en línea, lento si pasa de 2 s, caído o en pausa), el código HTTP, el tiempo de respuesta, la disponibilidad, desde cuándo está así y un historial en barras con las últimas comprobaciones; cada sitio se puede abrir, pausar o quitar, y todo se guarda. En macOS, el botón de cerrar o «Minimizar a la barra de menús» esconde la ventana y saca la app del Dock: queda un icono (el globo del sistema, o un triángulo si algún sitio falla) con cuántos están en línea y un menú con cada sitio (abrir, comprobar ya, pausar, disponibilidad y última comprobación), el intervalo y la vuelta a la ventana; cuando un sitio se cae o vuelve, macOS avisa. El icono se hace desde C++ con el runtime de Objective-C (`objc_msgSend`, una clase creada en tiempo de ejecución para los clics) y, como `Fl::run` terminaría sin ventanas, la app espera con `Fl::wait` mientras está en la barra. Probado: sus pruebas internas (direcciones, la salida de curl, los estados, el guardado y el menú), una prueba de la interfaz sin ventana, una comprobación de verdad contra un servidor local que contesta y un puerto donde no hay nada, y la app en la barra de menús de verdad.

## 1.0.90 — 2026-11-11

- **Lanzador de apps (Pascal): una app de la barra de menús que lanza las aplicaciones de su propia carpeta, nuevo ejemplo del estudio y demo para macOS y Windows.** Sabe dónde está por `ParamStr(0)` (en macOS sube hasta su paquete `.app`) y lista las apps de esa carpeta y de sus subcarpetas (`.app` en macOS; `.exe` y `.lnk` en Windows), sin incluirse a sí misma: déjela junto a las demos del estudio y las tendrá todas a un clic. El menú lleva el icono de cada app, el mismo que el Finder (`NSWorkspace.iconForFile`, dibujado a 32 píxeles y puesto en 16 puntos para que se vea nítido en Retina), y su nombre traducido (`displayNameAtPath`); arriba, las favoritas y las seis últimas que abrió, guardadas en un archivo de texto. «Buscar…» abre el panel: el buscador es el Entry del diseño (su evento Intro abre la elegida) y las apps van en teselas dibujadas en código, con estrella para las favoritas; la búsqueda no distingue acentos ni mayúsculas y pone primero las apps con una palabra que empieza así; las flechas eligen. Cada medio minuto mira la carpeta otra vez. Probado: sus pruebas internas crean apps de mentira y comprueban el orden, la búsqueda, las favoritas, las recientes, el menú (con los iconos de 16 puntos en el menú de verdad), el panel y que no se lanza a sí misma (`DMS_LAUNCHER_SELFTEST`); las capturas de la web las dibuja la propia app con las demos del estudio (`DMS_LAUNCHER_SHOT`).
- **El icono de la barra de menús ya no es un cuadrado** (Lanzador y Docker): al pasar el dibujo por `TIcon` se perdía la transparencia y macOS pintaba la plantilla entera. Ahora la imagen se pone con su canal alfa en el `NSImage` del icono y se marca como plantilla; una prueba comprueba la esquina transparente y el dibujo opaco, y se ha visto en la barra de verdad.
- **«Cómo se hizo» con ficha técnica**: el lenguaje, la tecnología, los componentes del Diseñador (y para qué sirve cada uno) y las bibliotecas y APIs, además de los pasos, las capturas del IDE y el código.

## 1.0.89 — 2026-11-11

- **Docker en la barra de menús (Pascal): una app que vive en la barra de menús de macOS (en Windows, junto al reloj), nuevo ejemplo del estudio y demo para macOS y Windows.** Su icono (un `TTrayIcon` con su menú; en macOS, una imagen plantilla que el sistema pinta del color de la barra, y sin icono en el Dock mientras no se abre la ventana) muestra los contenedores de Docker: cuántos hay en marcha, agrupados por proyecto de Compose y con los puertos que publica cada uno, y los parados en su submenú. Cada contenedor tiene su submenú para abrir sus direcciones en el navegador (los puertos publicados, en http o https para el 443 y el 8443), pararlo, reiniciarlo, iniciarlo, copiar su ID o la orden para entrar en él; «Parar todos…» pregunta antes. `docker ps` se ejecuta cada tres segundos (el Timer del diseño) en un hilo, igual que las acciones, así que el menú nunca se congela. Como una app abierta desde el Finder no tiene el PATH de la terminal, busca `docker` donde lo dejan Docker Desktop, Homebrew, OrbStack, Colima o Rancher Desktop; si el motor está parado, lo dice y ofrece abrir Docker Desktop. «Abrir el panel…» enseña la misma lista en una ventana dibujada en código, con los puertos como enlaces y los botones de cada contenedor; cerrarla no cierra la app. Probado: sus pruebas internas sin ventana (los puertos, la lista, el menú, el icono y el panel, `DMS_DOCKER_SELFTEST`) y, con un contenedor nginx de verdad y el PATH mínimo de una app del Finder, la app lo encuentra, lo para y lo vuelve a arrancar (`DMS_DOCKER_LIVE`); las capturas de la web las dibuja la propia app (`DMS_DOCKER_SHOT`).
- **Demos: «Cómo se hizo».** La página de cada demo puede llevar ahora, además de cómo funciona, cómo se hizo en el estudio: los pasos, las capturas del IDE (el Diseñador, la pestaña Código y el código generado, que saca `examples_screenshots_test.dart`) y fragmentos del código de verdad del ejemplo, resaltados como en los cursos. Empieza con la de Docker.

## 1.0.88 — 2026-11-09

- **Consola (C++)**: la orden se resalta mientras se escribe, como en iTerm con zsh-syntax-highlighting: la primera palabra en verde si existe (una orden, un alias, una función o un atajo) y en rojo si no (en zsh; fish lo hace solo; si ya tiene zsh-syntax-highlighting, se respeta). El panel de la cola ya no ocupa la derecha: la terminal va a todo el ancho y la cola se abre con Ver → Mostrar la cola (⌘B). Los atajos pueden llevar varias órdenes, una por línea, que se ejecutan una detrás de otra. Probado con una zsh de verdad: `cd` sale en verde y una orden que no existe en rojo, y un atajo de dos líneas ejecuta las dos.

## 1.0.87 — 2026-11-09

- **Consola (C++)**: una consola en C++17 con FLTK inspirada en iTerm. Cada pestaña es la shell del usuario (zsh, bash o fish; PowerShell con ConPTY en Windows) en su propio pseudoterminal, con su configuración, sus alias y su prompt; la terminal es `Fl_Terminal`, con el teclado de un xterm, copiar y pegar, y el tamaño que llega a la shell. La consola añade a la shell una marca que avisa al volver al prompt (el código de salida y la carpeta) y otra al empezar cada orden: con ellas, la **cola de órdenes** manda las órdenes de una en una, cada una cuando ha terminado la anterior, con su código y lo que ha tardado, y puede pararse si una falla; las pestañas se llaman como la orden en marcha o la carpeta. **Órdenes guardadas** con Ctrl+Espacio (o ⌘;): una lista junto al cursor, filtrada por lo escrito en la línea, que escribe la elegida sin ejecutarla, la quita con Supr y guarda lo escrito. **Atajos** (Órdenes → Atajos…): un nombre, como `conectar-servidor`, que ejecuta su orden; son funciones de la shell, así que uno puede llamar a otro y reciben `$1`, `$2`…; la shell los vuelve a leer en cada prompt. `history` saca las 10 últimas órdenes para elegir una (la primera vez, del historial de zsh o bash) y `ayuda` (o `help`) escribe en la terminal sus órdenes, sus teclas y los atajos. Diez apariencias, de Clásica a Fósforo verde, Ámbar o Papel: los colores ANSI se traducen a los de cada una y lo ya escrito se repinta al cambiar. Probado: sus pruebas internas (los colores, las marcas de la shell, el teclado, la cola, las guardadas, los atajos y el historial) y una prueba de la interfaz sin ventana que, además de recorrer las pestañas y la lista, abre una zsh de verdad, ejecuta una cola con una orden que falla, comprueba que se para, que el tamaño llega a la shell, que una orden guardada se escribe y se ejecuta y que un atajo llama a otro; ejemplo del estudio y demo en español e inglés.

## 1.0.86 — 2026-11-09

- **Wifi de casa (C++)**: una app en C++17 con FLTK que analiza la wifi de casa y da una nota de 0 a 100 con lo grave, lo importante y lo que se puede mejorar, con qué hacer en cada caso. Lee la red a la que está conectado el equipo y las de alrededor (canal, banda, ancho, señal, ruido, seguridad y estándar) con `system_profiler` en macOS, `netsh wlan` en Windows y `nmcli` en Linux; dibuja un mapa de los canales de 2,4 y 5 GHz con el canal más libre en verde; prueba desde dentro de casa qué deja abierto el router (Telnet, FTP, la página de configuración con o sin HTTPS, TR-069), si anuncia UPnP y cuánto tarda en responder. Comprueba la contraseña de la wifi en el propio equipo (lo larga que es, si es de las más usadas, si lleva el nombre de la red, años o secuencias del teclado) y estima cuánto tardarían en adivinarla con una tarjeta gráfica o con cien; no se guarda, no se envía y no sale en el informe, que se copia o se guarda como texto. Se analiza al abrir y cada minuto. En macOS, sin permiso de ubicación, los nombres de las redes salen como «Red 1», «Red 2»… Probado: sus pruebas internas (la seguridad escrita de cada forma, system_profiler, netsh en español, nmcli, los canales que se pisan, las contraseñas, el diagnóstico y el informe sin la contraseña) y una prueba de la interfaz sin ventana que recorre cada sección y analiza la wifi de verdad del equipo; ejemplo del estudio y demo en español e inglés, con capturas de una casa de ejemplo.

## 1.0.85 — 2026-11-09

- **Buscador de vuelos (Next.js)**: el buscador de vuelos de C++ como web de Next.js con servidor. Las rutas (origen y destino como ciudad o código IATA, ida de un mes o un día, vuelta, moneda, solo directos y un precio para avisar) se guardan en el navegador y se analizan al abrir y cada 30 minutos mientras la web está abierta. El servidor consulta la Data API de Travelpayouts (los precios de todas las aerolíneas y agencias de Aviasales y lo más barato de cada día) con el token de `TRAVELPAYOUTS_TOKEN`, que nunca llega a la página, resuelve las ciudades con su autocompletado y monta los enlaces de compra con el marcador de afiliado (`TRAVELPAYOUTS_MARKER`); sin token, inventa precios creíbles por la distancia que cambian cada media hora. Cada ruta enseña el mejor precio, el precio medio, cuánto ha cambiado y lo más barato que se ha visto; el detalle, el precio de cada día del mes (un toque abre ese día en Aviasales), lo más barato de cada aerolínea y cómo cambia el mejor precio, dibujados en dos Lienzos. Avisa cuando baja o pasa por debajo del precio de la ruta, también con una notificación del navegador. Se prueba en la página de demos. Probado: el servidor (ciudades, fechas, datos de ejemplo y enlaces) y un recorrido en Chrome (las rutas de ejemplo, el error al añadir, una ruta nueva, el detalle y quitarla).

## 1.0.84 — 2026-11-09

- **Velocidad de internet (Next.js)**: una web de Next.js con servidor que mide la conexión con su propio servidor. El ping y el jitter salen de doce peticiones mínimas (la mediana y cuánto cambia de una a otra); la bajada, de cuatro descargas a la vez durante 10 segundos, contando los bytes según llegan y sin el primer segundo; la subida, de tres envíos a la vez durante 8 segundos, de 1 a 4 MB cada uno (el límite de Vercel por petición). Como mucho gasta 100 MB de bajada y 25 MB de subida por medición. Un indicador dibujado en un Lienzo marca la velocidad de cada momento, al acabar dice para qué alcanza la conexión (videollamadas, 4K, juegos, una casa con varias personas, subir a la nube) y cada medición se guarda en el historial del navegador. El servidor responde al eco, envía bytes al azar con un `Response` que no se puede comprimir, cuenta los que recibe y dice la IP y, en Vercel, la ciudad del que pregunta. Se prueba en la página de demos. Probado: el servidor (los bytes de la descarga, la cuenta de la subida y la información), una medición entera en Chrome y, con la conexión frenada en Chrome, que mide lo que debe (312 Mbps con 310 y 59,5 con 60).
- **Editor de pantallas**: una lista, un Expanded o un Spacer dentro de algo que se ajusta a lo que lleva (por ejemplo, una lista dentro de una tarjeta) ya no rompe la vista previa: ocupa lo suyo.

## 1.0.83 — 2026-11-09

- **Next.js con servidor.** En una web de Next.js hecha con pantallas, lo que va después de una línea `// @server` en el código es el servidor (`lib/server.js`): claves, APIs de otros sitios y lo que no debe llegar al navegador. La app llama a cada función que exporta con `await server.nombre({ … })` (el estudio genera la ruta `app/api/[fn]/route.js`); si devuelve un `Response`, sale tal cual, y `serverUrl()` da su dirección. Las webs también se pueden generar dentro de una subcarpeta (las rutas y la API van debajo).
- **El mundo en directo (Next.js)**: un mapa del mundo con los aviones (OpenSky Network, o adsb.lol si no responde), los barcos (el AIS del mar Báltico de Fintraffic) y los trenes (Renfe Cercanías y VR de Finlandia) en directo. El servidor descarga y junta los datos, los guarda un rato en memoria y, si una fuente falla, sirve sus últimos datos buenos; la web los pide cada 30 segundos, mueve cada avión y cada barco por su rumbo y su velocidad entre una lectura y otra y dibuja miles de puntos en un Lienzo con la tierra de Natural Earth (1:110 millones y, al acercarse, 1:50 millones). Capas, zonas, ficha de cada uno con seguimiento en el mapa, lista con búsqueda por nombre, línea u operador y una página con el estado de cada fuente. Sin cuenta, OpenSky da el mundo entero cada 15 minutos; con `OPENSKY_CLIENT_ID` y `OPENSKY_CLIENT_SECRET`, cada 90 segundos. Se prueba en la página de demos (corre en el servidor de la web). Probado: `next build`, el servidor con datos de ejemplo y un recorrido en Chrome (capas, zonas, toque, lista y fuentes), y con los datos de verdad.
- **Editor de pantallas**: la vista previa se desplaza cuando la pantalla no cabe (como en la web), salvo que algo ocupe el alto que sobra.

## 1.0.82 — 2026-11-09

- **Inspector del equipo (C++)**: una app en C++17 con FLTK que analiza el ordenador y saca un informe en PDF. Once secciones: resumen, sistema operativo, procesador (núcleos de rendimiento y de eficiencia, hilos, frecuencia y cachés), memoria (tipo, fabricante y módulos), modelo y firmware (o placa base y BIOS), gráficos y pantallas (resolución, cómo se ve, tipo y fecha de fabricación), almacenamiento (volúmenes, disco físico, tipo, conexión y S.M.A.R.T.), red (IPv4, router, DNS), batería y energía (carga, ciclos, estado, capacidad máxima y cargador), audio y periféricos (el árbol USB y Bluetooth). En macOS lee sysctl y `system_profiler -json`; en Windows, la API de Win32 y PowerShell (`Get-CimInstance`, en JSON); en Linux, `/proc`; nada sale del equipo. Cada segundo mide el uso del procesador y de cada núcleo, la memoria por partes (apps, fija, comprimida y caché), el tráfico de red, el espacio de los discos y la batería, con la gráfica del último minuto. El informe de varias páginas se guarda en PDF (`Fl_PDF_File_Surface`), se imprime (`Fl_Printer`), se guarda como texto o se copia; los números de serie, el UUID, las direcciones MAC y el usuario se ocultan salvo que se pidan (Ver → Mostrar números de serie). Un clic en un dato lo copia. Probado: sus pruebas internas (los datos de un Mac y de un PC de ejemplo, los números, el texto, las páginas, las lecturas en directo y el análisis de verdad del equipo) y una prueba de la interfaz sin ventana que recorre cada sección, copia, oculta y enseña los números de serie y genera el PDF y el texto; ejemplo del estudio y demo en español e inglés, con capturas de un Mac de ejemplo.

## 1.0.81 — 2026-11-09

- **Buscador de vuelos (C++)**: una app en C++17 con FLTK que vigila rutas de avión. Con el origen y el destino (ciudades o códigos IATA), la ida (un mes o un día), la vuelta si la hay, la moneda y un precio para avisar, analiza los precios de todas las aerolíneas con la Data API de Travelpayouts (la de Aviasales) al abrirse y cada 30 minutos mientras está abierta. De cada ruta enseña el mejor precio, el precio medio, lo que ha cambiado desde el análisis anterior y lo más barato que se ha visto; lo más barato de cada aerolínea con la ida, la vuelta, las escalas y la duración, y un botón «Comprar» que abre ese vuelo en Aviasales (compara las agencias y la web de la aerolínea); el precio de cada día del mes (clic en un día para comprarlo) y cómo cambia el mejor precio en cada análisis. Avisa con una notificación del sistema cuando el precio baja o pasa por debajo del suyo. Las consultas van con el programa curl del sistema en otro hilo, el JSON se lee a mano y las rutas, el token y el marcador de afiliado se guardan en el ordenador. Sin token, enseña datos de ejemplo creíbles (por la distancia) que cambian cada media hora. Probado: sus pruebas internas (fechas, dinero, JSON, el análisis y los avisos) y una prueba de la interfaz sin ventana (añadir con cada error, analizar, el reloj, cambiar de ruta y quitar); ejemplo del estudio y demo en español e inglés.

## 1.0.80 — 2026-11-09

- **Editor de imágenes (C++)**: un editor por capas en C++17 con FLTK, al estilo de los programas de retoque. Doce herramientas (mover, marco rectangular, recortar con proporciones, pincel con dureza y opacidad, borrador, bote de pintura, degradado lineal o radial, formas, texto, cuentagotas, mano y zoom); capas con opacidad, ocho modos de fusión, combinar y acoplar; historial con un clic en cada paso (las capas que no cambian se comparten); tamaño de imagen (vecino, bilineal o bicúbica), tamaño de lienzo con ancla, girar 90°, 180° o un ángulo cualquiera y voltear; niveles con histograma, tono y saturación, brillo y contraste, blanco y negro, sepia, invertir, umbral y posterizar; desenfoque gaussiano, máscara de enfoque, ruido, pixelar, bordes, relieve y viñeta, con vista previa y solo en la selección si la hay. Abre PNG, JPEG, BMP, GIF y SVG, guarda PNG con transparencia, JPEG (con su calidad) y BMP con codificadores propios, y un proyecto con capas (.dmi); copia y pega con el portapapeles del sistema y abre las imágenes que se arrastran a la ventana. El lienzo se ve nítido en pantallas Retina. Abre con una imagen de ejemplo de tres capas (un atardecer en el Malecón dibujado en código). Probado: sus pruebas internas (girar, fusionar, historial, ajustes, filtros, pintar y los archivos de ida y vuelta, el JPEG leído con libjpeg) y una prueba de la interfaz sin ventana que usa cada herramienta, cada orden y cada diálogo y hace clic en cada zona, también con AddressSanitizer; ejemplo del estudio y demo en español e inglés.

## 1.0.79 — 2026-11-09

- **Lienzo en el editor de pantallas.** Un componente nuevo para dibujar con código: **Dibujar** llama a un método de `App` con `ctx` (el contexto 2D; en Flutter, el `Canvas`), `w` y `h` cada vez que la app avisa, **Al tocar** recibe `x` e `y`, y se ajusta al ancho y al alto de la pantalla con su **Proporción**. Funciona en HTML, React, Vue, Next.js y Flutter (en React Native, de momento, enseña un aviso). Probado: compila con Vite en React y Vue y sin avisos en Flutter (`canvas_test.dart`).
- **Dominó doble 9 (web)**: el dominó de la mesa de cuatro como web en HTML y JavaScript, con un Lienzo; se juega en la página de demos, también en el móvil. Sus pruebas juegan treinta partidas en node, comprueban que ninguna ficha de la mesa pisa a otra y que la computadora gana a quien juega al azar; además se jugó una mano entera con toques en Chrome, en escritorio y en móvil.

## 1.0.78 — 2026-11-09

- **Demos de la web: filtro por lenguaje.** En la barra de la página de demos, botones para ver solo las de Python, C++, Pascal, Flutter, HTML, React o Vue, con cuántas hay de cada uno; las secciones que se quedan vacías se ocultan y el filtro va en la dirección (`?tech=cpp`) para poder compartirlo.

## 1.0.77 — 2026-11-09

- **Dominó doble 9: la ventana se agranda, se maximiza y pasa a pantalla completa** (menú Ver o F11; Esc para salir). La mesa se dibuja a escala, sin deformarse, al tamaño de la ventana, y el ratón sigue cayendo en su ficha; lo que sobra queda como borde de madera. La prueba de la ventana juega la mano con la mesa maximizada.

## 1.0.76 — 2026-11-09

- **Dominó doble 9 (Python): un juego de mesa, nuevo ejemplo del estudio y demo para macOS y Windows.** Dominó cubano en una mesa de cuatro: usted y su compañero (enfrente) contra dos rivales que juega la computadora, 10 fichas cada uno y 15 que no se juegan, sale el doble más alto, quien no lleva pasa, dominó (la pareja ganadora se anota todos los tantos que quedan) y tranque (gana quien tenga menos), y partida a 100 o a 200 tantos. La computadora suelta las fichas gordas, se queda con la mano de un número, no le cierra el juego al compañero y pone los números a los que pasaron los rivales. La mesa, las fichas de colores y la cadena, que gira como una serpiente al llegar al borde con los dobles atravesados, se dibujan en un lienzo de tkinter. Sus pruebas juegan cuarenta partidas enteras sin ventana, comprueban que ninguna ficha de la mesa pisa a otra y que la computadora gana a quien juega al azar, y juegan una mano con la ventana oculta (`domino_test.dart`). Las capturas de la web salen del mismo dibujo con Pillow, sin abrir la ventana (`DMS_DOMINO_SHOT`).

## 1.0.75 — 2026-11-09

- **Bajo la Sombra del Malecón (Pascal): una aventura gráfica de investigación, nuevo ejemplo del estudio y demo para macOS y Windows.** La Habana de 2026, en pleno apagón: usted es Mikel, ex-perito judicial, y busca a Ramiro «el Gestor», un mediador del mercado informal que ha desaparecido. Tiene cuatro actos (el Malecón, el puerto, el taller de Yari y Miramar), nueve personajes con su retrato, pistas y objetos en una libreta, una linterna que se gasta al examinar a oscuras, una barra de alerta en el puerto, una clave que descifrar antes de que se caiga la red y tres finales. Tiene el aspecto de los juegos VGA de MS-DOS: una pantalla de 360×220 píxeles con su paleta de 256 colores, dibujada píxel a píxel en código (escenas con tramado, retratos, iconos y letras sacadas de la fuente del sistema sin suavizar) y ampliada tres veces. Sus pruebas internas juegan la partida entera sin ventana, con los tres finales (`pascal_malecon_test.dart`), y las capturas de la web salen del propio juego (`DMS_MALECON_SHOT`).

## 1.0.74 — 2026-11-09

- **Carrera de motos (C++): un juego nativo con FLTK, nuevo ejemplo del estudio y demo para macOS y Windows.** Pista en pseudo-3D como en los arcades (segmentos proyectados con curvas y cuestas, niebla a lo lejos, pianos, escapatorias, grava, gradas, olivos y carteles), la moto que se inclina en las curvas, siete rivales que frenan antes de cada curva, trazan por dentro y adelantan, semáforo de salida, 1, 3 o 5 vueltas, tres dificultades, caídas contra los árboles, clasificación con las diferencias en segundos, minimapa, cuadro de mandos (marcha, velocidad, revoluciones, neumáticos) y récord de vuelta guardado. Todo se dibuja en código, sin imágenes; el Timer del diseño mueve la carrera 60 veces por segundo (6 ms por imagen a 1280×720). Sus pruebas internas corren una carrera entera sin ventana y comprueban que con las teclas del jugador se termina sin caerse (`cpp_racing_test.dart`). Las capturas de la web salen del propio juego, sin abrir la ventana (`DMS_RACING_SHOT`).

## 1.0.73 — 2026-11-09

- **Cada demo de escritorio es una sola aplicación en español y en inglés**, con el menú **Idioma / Language** para cambiarlo: la app se cierra como siempre y se vuelve a abrir en el otro idioma, que queda guardado para todas las demos (la primera vez, el del sistema). En la web hay una sola descarga por sistema (`<demo>-macOS.zip`, `<demo>-Windows.zip`) y en macOS el nombre de la app sale en el idioma del sistema. Las de Python llevan los dos programas y un lanzador; las de Pascal y C++, los dos ejecutables juntos (`scripts/demo-lang`, `scripts/build_demos.py`). Probado en macOS con la calculadora (Python), Odoo sin conexión (Pascal) y el explorador de archivos (C++).

## 1.0.72 — 2026-11-08

- **Odoo sin conexión (Pascal): ventas y compras de principio a fin, también sin conexión.** Productos nuevos (ficha con nombre, referencia interna, precio y coste; en Odoo, un consumible que se vende y se compra), clientes y **proveedores** (casilla «Proveedor» en la ficha), presupuestos y **solicitudes de compra** (nueva página **Compras**), y los pasos de cada pedido con **Confirmar**, **Facturar** y **Registrar pago** (banco o efectivo). Todo se apunta en el equipo y, al sincronizar, Odoo hace los mismos pasos en orden: crea el producto y el contacto, el pedido, lo confirma, crea y publica la factura (o la factura de proveedor, con su fecha) y registra el pago. Cada paso mira antes cómo está en Odoo, así que un envío cortado sigue donde se quedó y reenviarlo no duplica nada. Al descargar se lee de Odoo si cada pedido está facturado o pagado.
- Probado de verdad contra Odoo 18, 19 y 20 (la prueba de `util_pascal_odoo_test.dart` hace la venta y la compra completas, las reenvía como si la respuesta se hubiera perdido y comprueba que Odoo tiene un solo pedido, una factura pagada y un pago).

## 1.0.71 — 2026-11-07

- **Un proyecto con el IDE en cada curso de bases de datos** (página «Proyecto» de cada curso, con la captura del Diseñador, la app funcionando con la tienda del curso, los pasos, el código y el proyecto para descargar y abrir con **Abrir proyecto**): un **Panel de la tienda** de escritorio (Python) con Conexión de datos, Tablas de datos, cifras y un gráfico para SQLite, PostgreSQL, MySQL y MongoDB, y un **Catálogo de la tienda** de Flutter con FalconDatabase (funciona tal cual con el proyecto del curso) y con Firebase. Son también ejemplos del estudio.
- **MongoDB en Conexión de datos**: las Tablas de datos y el código de las ventanas de escritorio leen MongoDB con la misma consulta JSON del módulo Bases de datos (`?` para los parámetros); el estudio ofrece instalar `pymongo`.
- **Firebase en Flutter**: `lib/db.dart` puede usar el emulador de Firestore (nuevo campo en las propiedades de la app).
- **Nueva demo: Explorador de archivos en C++ (FLTK)** al estilo de Windows 7, para macOS y Windows: árbol de carpetas, pestañas, vistas de iconos, lista y detalles, barra de dirección por partes, favoritos, copiar, cortar y pegar con Ctrl/Cmd+C, X y V usando el portapapeles del sistema (entre dos exploradores y con el Finder), papelera, propiedades, buscador y modo claro, oscuro o del sistema. También es un ejemplo del destino C++.
- Los menús de las apps de C++ dibujan sus separadores.

## 1.0.70 — 2026-11-07

- **Curso de FalconDatabase** en la web (/cursos/falcondatabase y /en/courses/falcondatabase): 40 lecciones, básico y avanzado, de la primera consulta a los filtros, la paginación, la columna JSON, insertar, cambiar y borrar, las reglas de acceso, las tablas con dueño, el inicio de sesión, los errores de validación y el cliente de Flutter (`lib/db.dart`) que genera el estudio. Se ejecutan de verdad contra un proyecto de FalconDatabase con la tienda de ejemplo, que se puede leer con su clave pública desde el módulo Bases de datos.
- FalconDatabase: «1 fila en total» en singular. Los mensajes en inglés de MongoDB («Index created…») ya salen traducidos en el curso.

## 1.0.69 — 2026-11-07

- **Curso de Firebase (Cloud Firestore)** en la web (/cursos/firebase y /en/courses/firebase): 40 lecciones, básico y avanzado, de documentos y colecciones a mapas, listas, subcolecciones, consultas de grupo, agregados, desnormalización, paginación, reglas de seguridad y el cliente de Flutter que genera el estudio, con consultas que se ejecutan de verdad en el módulo Bases de datos contra el emulador de Firestore sobre la tienda de ejemplo (`shop.json`).
- **Firebase en el módulo Bases de datos:** `"set": {"hours.close": "22:00"}` cambia solo ese subcampo del mapa (antes lo borraba) y `"where": {"campo": null}` busca los valores nulos (`IS_NULL`; con `neq`, los que no lo son).

## 1.0.68 — 2026-11-07

- **Curso de PostgreSQL** en la web (/cursos/postgres y /en/courses/postgres): 40 lecciones, básico y avanzado, de la primera consulta a `DISTINCT ON`, `RETURNING`, CTE recursivas, funciones de ventana, `FILTER`, `jsonb`, arrays, `generate_series`, vistas materializadas, `EXPLAIN`, `SAVEPOINT`, `ON CONFLICT`, PL/pgSQL, disparadores, enums, dominios y `LATERAL`, con scripts que se ejecutan de verdad en el módulo Bases de datos sobre la tienda de ejemplo (`shop.sql`, PostgreSQL 16).

## 1.0.67 — 2026-11-07

- **Curso de MongoDB** en la web (/cursos/mongodb y /en/courses/mongodb): 40 lecciones, básico y avanzado, de `find` y los operadores de consulta a los arrays, el pipeline de agregación (`$group`, `$unwind`, `$lookup`, `$facet`, `$bucket`, `$graphLookup`), índices únicos y el diseño de documentos, con consultas JSON que se ejecutan de verdad en el módulo Bases de datos sobre la tienda de ejemplo (`shop.json`).

## 1.0.66 — 2026-11-07

- **Curso de MySQL** en la web (/cursos/mysql y /en/courses/mysql): 40 lecciones, básico y avanzado, de la primera consulta a JSON_TABLE, CTE recursivas, funciones de ventana, transacciones, procedimientos con `DELIMITER //`, funciones, disparadores y restricciones CHECK, con scripts que se ejecutan de verdad en el módulo Bases de datos sobre la tienda de ejemplo (`shop.sql`, MySQL 8.4).

## 1.0.65 — 2026-11-07

- **Curso de SQLite** en la web (/cursos/sqlite y /en/courses/sqlite): 40 lecciones, básico y avanzado, con scripts que se ejecutan de verdad en el módulo Bases de datos sobre una tienda de ejemplo que se puede descargar (`shop.sql`). Cada lección enseña su script, el resultado de cada consulta en tablas y la pantalla Bases de datos del estudio.
- **Bases de datos: scripts.** Varias consultas en el editor se ejecutan una tras otra y cada una deja su resultado en una pestaña. Si hay texto seleccionado, solo se ejecuta la selección. Los `;` de las cadenas, los comentarios, los bloques `$$` de PostgreSQL y los disparadores de SQLite no cortan; en MySQL vale `DELIMITER //`. En MongoDB, FalconDatabase y Firebase, un JSON tras otro (con comentarios `//`).
- **Bases de datos: más consultas.** MongoDB: `projection`, `count`, `distinct`, `createIndex`, `indexes` y `drop`, y los errores de escritura (clave duplicada…) ya se ven. FalconDatabase y Firebase: `update` y `delete` con `where`. Firebase: subcolecciones, consultas de grupo, `select`, `offset`, orden por varios campos y `count`, `sum` y `avg`.
- **Bases de datos: mejor resultado.** `CREATE` y demás dicen «Hecho» en vez de «0 filas afectadas»; «1 fila afectada» en singular; fechas como `2024-01-05`; `RETURNING` de SQLite muestra sus filas; los errores de SQLite, con su texto («FOREIGN KEY constraint failed»); los `enum` de PostgreSQL se ven.
- La web: la página de cursos separa **Lenguajes** y **Bases de datos**, y el código en negrita de los textos ya se ve bien.

## 1.0.64 — 2026-11-07

- **Curso de tkinter** (básico y avanzado, 40 lecciones, español e
  inglés): todos los componentes de tkinter y ttk, uno por lección, de la
  primera ventana y las etiquetas a la tabla de datos, las pestañas, los
  menús, los diálogos, el lienzo con un gráfico y una aplicación de
  productos como proyecto. Cada imagen lleva **la ventana de verdad** que
  abre el ejemplo, capturada al ejecutarlo, y cada lección dice qué
  componente de la paleta del destino Escritorio (Python) es.
- Los cursos ya pueden mostrar ventanas: `scripts/courses/tk_run.py` abre
  cada ejemplo, captura sus ventanas (también las secundarias) y las cierra.

## 1.0.63 — 2026-11-07

- **Curso de Go avanzado** (20 lecciones, español e inglés): interfaces,
  switch de tipos, incrustación, errores con `Is`/`As` y `%w`, `defer` y
  `recover`, genéricos, `sort`, goroutines, canales y `select`, grupos de
  trabajadores, `Mutex`, `context`, JSON, comprobaciones con tablas,
  manejadores HTTP con `httptest` y un procesador de pedidos como proyecto.
- **Los 14 cursos, completos**: Python, JavaScript, C, C++, Pascal, Go y
  Dart, básico y avanzado; 280 lecciones en español y en inglés.
- **Portada**: sección de cursos con los siete lenguajes.
- Los ejemplos de Go se compilan sin cgo (`CGO_ENABLED=0`).

## 1.0.62 — 2026-11-07

- **Curso de Pascal avanzado** (20 lecciones, español e inglés): clases y
  propiedades, herencia y métodos virtuales, clases abstractas e
  interfaces, excepciones y `try/finally`, punteros y lista enlazada,
  genéricos (`fgl` y `Generics.Collections`), `TStringList`, tipos
  procedurales, sobrecarga de operadores, recursión, quicksort, `StrUtils`,
  JSON con `fpjson` y un pequeño banco como proyecto: el Object Pascal de
  las aplicaciones de Lazarus del estudio.

## 1.0.61 — 2026-11-07

- **Curso de Dart avanzado** (20 lecciones, español e inglés): clases y
  constructores con nombre y `factory`, miembros privados, herencia,
  interfaces, mixins, extensiones, enums mejorados, genéricos, records,
  patrones y clases selladas, operadores, `Future`, `Stream`, isolates,
  JSON y generadores, con un procesador de pedidos como proyecto: la capa
  de lógica de una app de Flutter.

## 1.0.60 — 2026-11-07

- **Curso de Go básico** (20 lecciones, español e inglés): variables y
  `:=`, constantes, `Printf`, lectura del teclado, `if`, `switch` y `for`,
  arrays, slices y mapas, funciones con varios resultados, errores como
  valores, estructuras, métodos y punteros, `strings` y `strconv`, `range`,
  archivos y el inventario de una tienda como proyecto: el lenguaje del
  servidor del destino Web (Go) del estudio.

## 1.0.59 — 2026-11-07

- **Curso de Dart básico** (20 lecciones, español e inglés): `var`,
  `final` y `const`, números, cadenas e interpolación, lectura del teclado,
  `if` y expresiones `switch`, bucles, listas, conjuntos y mapas, funciones
  y parámetros con nombre, seguridad frente a `null`, métodos de colecciones,
  excepciones, archivos y un carrito de la compra como proyecto: la base de
  las apps de Flutter que diseña el estudio.

## 1.0.58 — 2026-11-07

- **Curso de C avanzado** (20 lecciones, español e inglés): punteros a
  punteros, `malloc`/`realloc`/`free`, cadenas a fondo, `const`, punteros a
  funciones, `qsort` y `bsearch`, lista enlazada, pila y cola, árbol
  binario, tabla hash, uniones y campos de bits, operadores de bits, el
  preprocesador, funciones variádicas, `errno`, archivos binarios,
  vuelta atrás y un gestor de inventario como proyecto. Sin fugas de memoria.

## 1.0.57 — 2026-11-07

- **Curso de Pascal básico** (20 lecciones, español e inglés): `WriteLn` y
  `ReadLn`, tipos, `div` y `mod`, formatos, `if` y `case`, bucles, arrays
  estáticos y dinámicos, cadenas, procedimientos y funciones, parámetros
  `var` y `const`, registros, enumerados y conjuntos, archivos de texto y la
  factura de una tienda como proyecto. Compilado con Free Pascal, como las
  aplicaciones de Lazarus del estudio.

## 1.0.56 — 2026-11-07

- **Curso de C++ avanzado** (20 lecciones, español e inglés): clases y
  encapsulación, herencia y polimorfismo, sobrecarga de operadores, RAII,
  punteros inteligentes, mover y copiar, plantillas, lambdas, algoritmos e
  iteradores de la STL, `optional`/`variant`, `enum class`, excepciones
  propias, `std::function`, `constexpr` y un editor de formas como proyecto.

## 1.0.55 — 2026-11-07

- **Curso de C++ básico** (20 lecciones, español e inglés): `cout` y
  `cin`, tipos y `auto`, `<cmath>`, `std::string`, decisiones y bucles,
  `std::vector` y `sort`, funciones, referencias, sobrecarga, `std::map`,
  pares y enlaces estructurados, `<iomanip>`, excepciones, archivos y un
  carrito de la compra como proyecto. Cada ejemplo, compilado en C++17 y
  ejecutado de verdad, con su salida y su imagen en DMarlon Studio.

## 1.0.54 — 2026-11-07

- **Curso de C básico** (20 lecciones, español e inglés): `printf` y
  `scanf`, tipos, operadores, decisiones y bucles, arrays, cadenas,
  funciones y prototipos, ámbito y `static`, punteros, estructuras,
  enumeraciones, archivos de texto y un cuaderno de notas como proyecto.
  Cada ejemplo, compilado con `-Wall` y ejecutado de verdad, con su salida y
  su imagen en DMarlon Studio.

## 1.0.53 — 2026-11-07

- **Curso de Python avanzado** (20 lecciones, español e inglés):
  comprensiones, `*args`/`**kwargs`, lambdas, clausuras, decoradores,
  generadores, iteradores, clases, herencia, métodos especiales,
  dataclasses, enumeraciones y `match`, excepciones propias y `with`, tipos y
  genéricos, `collections`, `itertools`/`functools`, recursividad, JSON y
  expresiones regulares, `asyncio` y un inventario con pruebas como
  proyecto. Cada ejemplo, con su salida real y su imagen en DMarlon Studio.

## 1.0.52 — 2026-11-07

- **Curso de JavaScript avanzado** (20 lecciones, español e inglés): ámbito
  y clausuras, `this`, prototipos, clases y campos privados, iteradores y
  generadores, Map/Set, composición y memoización, promesas y async/await,
  el bucle de eventos, módulos, errores propios, expresiones regulares,
  Proxy, EventEmitter y una cola de pedidos como proyecto. Cada ejemplo, con
  su salida real y su imagen en DMarlon Studio.

## 1.0.51 — 2026-11-07

- **Cursos** (menú nuevo de la web, en español e inglés): un curso por cada
  lenguaje del estudio, básico y avanzado, de 20 lecciones. Cada lección es
  un programa completo que se ha ejecutado de verdad, con su explicación, su
  salida real, la imagen del código y la salida en DMarlon Studio, un
  ejercicio y cómo probarlo en el estudio. Ya están **Python básico** y
  **JavaScript básico**; los demás llegan en las versiones siguientes.
- **500 iconos de aplicación** en el estudio: cada proyecto con ventana lleva
  uno sin hacer nada, elegido por las palabras del nombre (en español o en
  inglés) y con un color fijo para ese nombre; si cambia el nombre, el icono
  lo sigue. **Galería…** los muestra con un buscador y 12 colores; el que se
  elige se queda. **Automático** vuelve al del estudio.
- **Demos**: la de Pascal (Odoo sin conexión) ya no se cierra al tocar un
  campo de texto en macOS, y cada demo lleva su icono en la .app y en el .exe.
- Las demos de macOS se pueden firmar con Developer ID y notarizar en CI
  (`scripts/mac-signing-secrets.sh`): en cuanto estén los secretos, abren sin
  avisos.

## 1.0.50 — 2026-11-06

- **Manual**: sección nueva «Ejemplo: Odoo sin conexión y obras BIM» en el
  capítulo de Pascal (español e inglés), con su captura, los pasos para
  hacer una obra y su presupuesto por conceptos, los atajos del árbol y
  cómo se calculan los importes y se evitan los duplicados.
- **Página de la demo** «Odoo sin conexión»: el tercer paso son ahora los
  presupuestos de obra de BIM 2.0, con su captura; la tarjeta lo dice.
- En inglés, «Project» ya no se monta sobre la lista de obras.

## 1.0.49 — 2026-11-06

- **Obras BIM, como el árbol de conceptos de BIM 2.0** (su manual): a la
  izquierda el árbol con ⊞/⊟ y el icono de cada tipo (capítulo, partida,
  material, mano de obra, equipo, subcontrata), «[código] nombre»; a la
  derecha lo que hay dentro de lo elegido con Código, Nombre, Cantidad,
  Costo, Saldo y «Detalle», los recursos en cursiva y la fila de totales;
  arriba, la obra y el presupuesto, el botón «+», el de inicio, la ruta
  (Presupuestos / … › Concepto) y «UPD · Enviar a Odoo».
- Los atajos de BIM: N añade un hijo, Mayús + N al mismo nivel, Supr
  elimina, Intro abre, U envía y E / Mayús + E abre o cierra todo.
- Probado de verdad contra Odoo 18 (todo, también el punto de venta) y 20
  con BIM 2.0.

## 1.0.48 — 2026-11-06

- **Obras BIM en «Odoo sin conexión» (Pascal)**: si Odoo tiene BIM 2.0
  (`base_bim_2`), una página nueva para crear **obras y presupuestos por
  conceptos** también sin conexión: capítulos, partidas y recursos (mano de
  obra, equipo, material, subcontrata y función) con cantidad, precio y
  unidad, y los importes calculados como en BIM (recurso = cantidad × precio;
  partida = su cantidad × la suma de sus recursos; capítulo = la suma).
  «Guardar y enviar a Odoo» sube la obra, el presupuesto y su árbol, en
  orden, y pide a BIM que recalcule (UPD). **Sin duplicados**: la referencia
  DMS-… va en las observaciones de la obra, en el origen del presupuesto y en
  el «id_import» de cada concepto, y un envío cortado sigue donde se quedó.
  Los presupuestos de Odoo se ven en el mismo árbol. Probado contra Odoo 20
  con BIM 2.0.
- Las lecturas se repiten solas si el servidor (o su proxy) responde 502, 503
  o 504; las escrituras no, y se reintentan al sincronizar sin duplicar.
- El origen de las ventas del punto de venta llegaba a Odoo mal codificado
  («TPV Â· Tarjeta»): ahora «TPV · Tarjeta».

## 1.0.47 — 2026-11-06

- **Odoo sin conexión (Pascal)**, decimotercera demo de escritorio: se
  descarga ya compilada para macOS (Apple Silicon e Intel) y Windows desde la
  página Demos, con su página de cómo funciona en tres capturas (panel, venta
  sin conexión y sincronización).
- **Odoo 8**, probado de verdad: la entrega del punto de venta se valida con
  `do_transfer` (la 8 no tiene `do_new_transfer`). Ya van de Odoo 8 a 20.
- La prueba contra Odoo vende productos que se entregan (no servicios).
- La página de la tienda de Flutter enseña el carrito en su tercer paso.

## 1.0.46 — 2026-11-06

- **Una página por demo** (`/demos/<demo>`, en español y en inglés): qué es,
  sus botones de descarga o de prueba, lo que demuestra y **cómo funciona en
  tres pasos con su captura**. Las 18 demos de la web la tienen, enlazada
  desde su tarjeta («Cómo funciona»), con la anterior y la siguiente.
- **Odoo sin conexión (Pascal)**, ejemplo nuevo de Lazarus: panel de ventas
  con indicadores y gráficos, clientes, productos, presupuestos y un **punto
  de venta** que crea en Odoo el pedido confirmado, la entrega validada y la
  factura publicada. Trabaja con y sin conexión y sincroniza sin duplicados,
  retomando cada venta donde se quedó. Probado contra Odoo 9 a 20 por JSON-RPC
  (las rutas del cliente web); con OpenSSL dentro de la app.
- El botón de pago de la tienda decía «Payable» en inglés: ahora «Pay».

## 1.0.45 — 2026-11-06

- **Seguimiento de trenes**, ejemplo y duodécima demo de escritorio: los
  trenes de Cercanías y Rodalies en directo con los datos abiertos de Renfe
  (GTFS y GTFS-Realtime, licencia CC BY 4.0). Sitúa cada tren en su línea,
  avisa cuando dos de la misma línea y sentido se acercan (distancia y
  tiempo, umbrales configurables) o cuando uno se para fuera de una
  estación, y dibuja la malla de circulación y el mapa de la línea. Sin
  conexión, una simulación con estaciones reales. Demo educativa: no es un
  sistema de seguridad, y lo dice.

## 1.0.44 — 2026-11-06

- **Demos móviles y web** en la página Demos, que se prueban sin instalar
  nada:
  - **Móvil**: la tienda con login, los envíos y las tareas de Flutter,
    compiladas para el navegador y abiertas dentro de un teléfono, y como
    **APK de Android** (lo compila GitHub Actions).
  - **Web**: la misma tienda en **HTML**, **React** y **Vue**, publicada en
    la propia web.
  - `scripts/build_live_demos.py` las compila; la página tiene secciones
    Escritorio, Móvil y Web.
- **Reproductor MP3**, ejemplo y undécima demo de escritorio: reloj
  digital, analizador de espectro, título que se desplaza, kbps y kHz, lista
  de reproducción con listas M3U y etiquetas ID3 leídas sin bibliotecas; el
  sonido, con `pygame`.
- El carrusel de la portada lleva el logotipo también en los ejemplos nuevos.
- CI: las pruebas que fallan salen como anotaciones con su error.

## 1.0.43 — 2026-11-06

- **Demos para descargar** en la web (menú **Demos**, dmarlonstudio.com/demos):
  diez utilidades hechas con el estudio y compiladas para **macOS y
  Windows**, en español y en inglés (en macOS se abren siempre en claro), para enseñar lo que se puede hacer con
  él: calculadora, bloc de notas, editor de PDF, espacio en disco, escáner de
  puertos, inversor de bolsa, punto de venta, agenda, conversor de moneda y
  renombrar archivos. Cada una tiene su captura con el logotipo de su
  tecnología y lo que demuestra. Las compila GitHub Actions
  (`.github/workflows/demos.yml`): el estudio exporta cada ejemplo y
  `scripts/build_demos.py` lo empaqueta con PyInstaller; los paquetes de pip
  que necesite se declaran en el código con `REQUIRES = [...]`.
- **Seis ejemplos nuevos** de escritorio (tkinter):
  - **Editor de PDF** (con `pypdf`): girar, borrar, mover, duplicar, insertar
    otro PDF, extraer, dividir, propiedades, sello de texto, contraseña y
    deshacer.
  - **Espacio en disco**: un mapa del disco al estilo de WinDirStat
    (rectángulos por tamaño y colores por tipo, con zoom), árbol de
    carpetas, los 100 archivos más grandes y totales por tipo; análisis en
    segundo plano y «Mostrar en la carpeta», «Abrir» y «Mover a la
    Papelera» (nunca borra para siempre).
  - **Escáner de puertos**: conexiones TCP en paralelo con progreso,
    servicio y cabecera de cada puerto, y exportación a CSV.
  - **Inversor de bolsa (demo)**: empresas ficticias con precios simulados
    en vivo, compra y venta con comisión, cartera, órdenes y gráfico.
  - **Punto de venta** al estilo del de Odoo: productos con imagen (se puede
    cambiar), categorías, teclado de cantidad, descuento y precio, cobro con
    cambio, ticket y pedidos del día en SQLite. Se conecta a **Odoo** con
    URL, usuario y contraseña (la sesión del cliente web): descarga los
    productos con su precio e imagen y crea y confirma los pedidos en Ventas;
    sin conexión los deja pendientes y los envía después, sin duplicarlos.
  - **Renombrar archivos**: reglas encadenadas, vista previa con conflictos,
    intercambios seguros y deshacer.
- **Portada**: las capturas del carrusel de Flutter, React Native, Next.js,
  C++, Pascal y consola no se veían (eran PNG y se pedían en JPEG); ahora
  `scripts/build-docs.mjs` convierte también las del carrusel y las de las
  demos. Cada captura lleva el logotipo de su tecnología.

## 1.0.42 — 2026-11-06

- **Web (Vue)** con el editor de pantallas: las mismas pantallas y la misma
  lógica que las otras webs, pero cada pantalla es un componente `.vue` con
  su plantilla (`v-for`, `v-if`, `@click`). Web de una sola página con Vue y
  Vite (rutas tras `#`), publicable como archivos estáticos en cualquier
  hosting. Vite y Vue se instalan solos la primera vez, compartidos con
  React. Ejemplo **Tienda web (Vue)**: se compila con Vite y se recorre en
  Chrome de verdad en cada versión.
- **Web (Go)** con el editor de pantallas: las mismas pantallas y la misma
  lógica, servidas por un servidor de Go (solo la biblioteca estándar) con
  una API REST que guarda los datos en archivos JSON (`api.list`, `api.add`,
  `api.update`, `api.remove`). `go build` deja un solo ejecutable con la web
  dentro. Ejemplo **Tienda web (Go)**: los pedidos se guardan en el
  servidor; se recorre en Chrome de verdad y los datos siguen al reiniciar.
- El manual en PDF vuelve a incluir los capítulos nuevos (React Native,
  React, HTML, Vue y Go).

## 1.0.41 — 2026-11-06

- **Web (HTML)** con el editor de pantallas: las mismas pantallas y la misma
  lógica que Next.js y React, en HTML, CSS y JavaScript sin nada más (sin
  compilar, sin Node.js ni dependencias). Ejecutar la sirve con un servidor
  propio del estudio y se recarga al guardar; Exportar deja la carpeta lista
  para abrir `index.html` o subirla a cualquier hosting. Ejemplo **Tienda
  web (HTML)**: se recorre en Chrome de verdad en cada versión.
- Webs con pantallas: las tarjetas de una lista se separan como en Flutter.

## 1.0.40 — 2026-11-06

- **Web (React)** con el editor de pantallas: las mismas pantallas y la
  misma lógica que Next.js, como web de una sola página con React y Vite
  (rutas tras `#`), publicable como archivos estáticos en cualquier hosting.
  Vite se instala solo la primera vez. Ejemplo **Tienda web (React)**: se
  compila con Vite y se recorre en Chrome de verdad en cada versión.

## 1.0.39 — 2026-11-05

- **React Native (móvil)** con el editor de pantallas: las mismas pantallas,
  menú y plantillas que Flutter, generadas con los componentes de React
  Native (Expo) y la lógica en JavaScript (`lib/app.js`). Ejecutar arranca
  Expo y la abre en el simulador de teléfono del estudio (se recarga al
  guardar) y da la dirección para verla en el teléfono con Expo Go. React
  Native y Expo se instalan solos la primera vez, compartidos por todos los
  proyectos.
- Ejemplo **Tienda (React Native)**: se exporta y se recorre en Chrome de
  verdad en cada versión.

## 1.0.38 — 2026-11-05

- **Web (Next.js) con el editor de pantallas**: el mismo editor que Flutter
  (pantallas, árbol de widgets, propiedades, menú y las 20 plantillas)
  genera una web de verdad: cada pantalla es una página de React con HTML y
  CSS adaptables (contenido centrado en escritorio; menú lateral o barra de
  abajo según el ancho). La lógica va en `lib/app.js`. En el editor, la
  vista previa se ve en escritorio o en móvil.
- Ejemplo **Tienda web (Next.js)**: login, catálogo, ficha, carrito y pago.
  Se compila con `next build` y se recorre en Chrome de verdad en cada
  versión.
- Las mismas pantallas valen para Flutter y para la web (`.isEmpty` y
  `.isNotEmpty` se traducen), y en la web un botón dentro de una tarjeta ya
  no abre también la tarjeta.
- Los proyectos de Next.js anteriores siguen como «Web (Next.js,
  formulario)».

## 1.0.37 — 2026-11-05

- **Flutter (escritorio)**: el mismo editor al estilo de FlutterFlow, con la
  vista previa en una ventana de macOS. Ejecutar abre la app en su ventana
  nativa (macOS, Windows o Linux) y al guardar se recarga en caliente.
- **Menú de la app** (Pantalla|icono|texto): barra lateral en ventanas
  anchas y barra de abajo en las estrechas, en escritorio y en móvil.
- Ejemplo **Inventario (Flutter escritorio)**: panel con cifras y avisos de
  poco stock, productos con búsqueda, ficha con existencias y alta. Su
  recorrido se prueba en cada versión, y la app de escritorio se abre de
  verdad en su ventana y se recarga.

## 1.0.36 — 2026-11-05

- Flutter: **+** en Pantallas abre una galería con las **20 pantallas más
  usadas** (inicio de sesión, registro, recuperar contraseña, bienvenida,
  inicio, lista, detalle, perfil, editar perfil, ajustes, notificaciones,
  mensajes, conversación, búsqueda, carrito, pago, pedido confirmado, panel,
  contacto y ayuda) o una en blanco, con la vista previa real en el color de
  la app. Las 20 juntas compilan sin avisos.

## 1.0.35 — 2026-11-05

- **Flutter con FalconDatabase y Firebase**: en las propiedades de la app,
  Base de datos → Conectar con. El estudio genera `lib/db.dart`, la misma
  forma para los dos: `db.signIn`, `db.table('t').list/get/insert/update/
  delete` y `DbError`. Probado contra FalconDatabase de verdad (tablas,
  login, tabla con acceso solo con sesión); el de Firebase compila sin
  avisos y queda pendiente de probar con un proyecto real.
- Ejemplo **Notas en la nube (Flutter + FalconDatabase)**: login y notas en
  una tabla de FalconDatabase.
- Flutter: las acciones pueden esperar (`if (await app.entrar())
  home:Notas`).

## 1.0.34 — 2026-11-05

- Ejemplo de Flutter **Tienda con login**: entrar (con aviso si la clave es
  mala), catálogo con búsqueda y categorías, ficha de producto, carrito con
  cantidades y total, pago y salir. Su recorrido completo se prueba en cada
  versión dentro de la app generada.
- Flutter: las pantallas abiertas se vuelven a dibujar en cuanto App avisa
  de un cambio (antes, a veces, una lista no se actualizaba al quitar un
  filtro).
- Flutter: acciones con condición (`if (app.entrar()) home:Catalogo`),
  `home:Pantalla` para empezar de nuevo desde una pantalla, botones en la
  barra superior con insignia (el carrito con su cantidad) y filas que
  pasan a varias líneas si no caben.

## 1.0.33 — 2026-11-05

- **Apps móviles con Flutter**, al estilo de FlutterFlow: la pestaña Diseño
  tiene las pantallas y el árbol de widgets a la izquierda, la paleta y un
  teléfono con la vista previa en el centro, y las propiedades a la derecha.
  Los widgets se enlazan con la lógica de `lib/app.dart` (una clase `App`):
  textos con `${…}`, expresiones con `=` y acciones como `app.agregar()`,
  `go:Detalle(item)` o `back`.
- **Simulador del estudio**: Ejecutar compila la app con Flutter para la web
  y la abre dentro de un marco de teléfono (iPhone, Pixel, Galaxy o iPad
  mini, girable), sin Xcode ni Android. Al guardar se vuelve a compilar y se
  recarga solo.
- Dos demos: **Envíos** (resumen por estado, lista con filtro, detalle con
  seguimiento y alta) y **Tareas** (con filtros, guardadas en el teléfono).
- Ayuda (F1) y autocompletado de Dart; exportar el proyecto de Flutter.
- Web y manual: Flutter entre los entornos, con su capítulo.

## 1.0.32 — 2026-11-05

- **Aplicaciones de consola** en Python, C, C++ y Pascal: un programa sin
  ventana en un solo archivo (`main.py`, `main.c`, `main.cpp` o `main.pas`).
  Ejecutar compila si hace falta (Pascal con Free Pascal, sin Lazarus) y lo
  que escribe el programa sale en la pestaña Salida; cuando pide algo, se
  responde en el campo de abajo y la respuesta queda detrás de la pregunta,
  como en un terminal.
- Ejemplos de consola: **Gestión de animales** (altas, bajas y vacunas, con
  las próximas dosis y las pendientes, guardado en `animales.json`) y
  **Adivina el número** en los cuatro lenguajes.
- El ejemplo de C++ ya no da el aviso de `show()` al compilar.
- Web y manual: la consola entre los entornos.

## 1.0.31 — 2026-11-05

- **FalconDatabase** en el módulo Bases de datos: con la referencia del
  proyecto y su clave (y correo y contraseña si las tablas piden sesión) se
  ven las tablas con sus columnas y se consulta con un JSON:
  `{"table": "productos", "where": {"precio": "gte.10"}, "order": "id.desc"}`,
  con `insert`, `update` y `delete` para cambiar datos. Probado contra
  FalconDatabase de verdad.
- **Firebase (Cloud Firestore)**, también en Bases de datos: colecciones,
  consultas con filtros y orden, y altas, cambios y bajas, con la clave web y
  un usuario de Firebase Authentication, o con el emulador local.
- Web: FalconDatabase entre las bases de datos de la portada.

## 1.0.30 — 2026-11-05

- Pascal en macOS: la aplicación compilada se abría en segundo plano, sin
  ventana visible ni icono en el Dock, y el estudio parecía quedarse en
  «Compilando…». Ahora es una aplicación normal que se pone delante al abrir.
- Pascal y C++: tras compilar, la Salida avisa de que la aplicación está
  abierta y de cómo terminarla.

## 1.0.29 — 2026-11-05

- **Destino Pascal con Lazarus**: aplicaciones de escritorio nativas en
  Object Pascal con los componentes de la LCL de siempre (`TLabel`,
  `TButton`, `TEdit`, `TMemo`…). El código va en la unidad `Form1.pas`
  (`TForm1 = class(TFormDesign)`): al crear un evento, el estudio declara el
  método en la clase y lo escribe en `implementation`. Ejecutar compila con
  `lazbuild` y abre la aplicación; los errores llevan su línea de
  `Form1.pas`. Si falta Lazarus, ofrece instalarlo. Resaltado,
  autocompletado y ayuda de Pascal, exportar el proyecto de Lazarus y el
  ejemplo «Calculadora (Pascal)», que también funciona con el teclado.
- **Ayuda**: muchos más conceptos en Python (`pass`, `return`, `elif`,
  `lambda`, `with`, listas por comprensión, `json`, `datetime`…), JavaScript,
  C++ y Pascal.
- **MySQL 8**: el módulo Bases de datos ya conecta con la autenticación por
  defecto de MySQL 8 (`caching_sha2_password`), repitiendo con conexión
  cifrada cuando el servidor lo pide. SQLite, PostgreSQL, MySQL y MongoDB se
  prueban contra servidores reales.
- Web: entornos, backends y bases de datos con sus logotipos en la portada.

## 1.0.28 — 2026-11-05

- **Ayuda en el código**: clic derecho sobre una palabra → **Ayuda** (o
  **F1**) abre un panel a la derecha con la firma, la explicación y un ejemplo
  de cada comando, en Python, JavaScript y C++ (también lo propio del estudio:
  `self.Label1.text`, `storage`, `dms_run`…). Se busca cualquier comando, se
  cambia de lenguaje y el ejemplo se copia o se inserta en el cursor. El menú
  del clic derecho también copia, corta y pega.

## 1.0.27 — 2026-11-05

- **Subproyectos**: un proyecto puede tener partes, cada una con su propio
  destino (por ejemplo, «Odoo» con «bd» en Python y «front» en Next.js). Se
  crean desde el panel del proyecto con **Añadir subproyecto…**, cuelgan del
  nodo Proyecto del árbol y un clic los abre en su pestaña; desde un
  subproyecto, «Parte de» vuelve al proyecto. Cada uno es una carpeta dentro
  de la del proyecto y no aparece suelto en la lista.

## 1.0.26 — 2026-11-05

- C++: arreglado el icono de la ventana, que impedía compilar las
  aplicaciones de FLTK en la 1.0.25.

## 1.0.25 — 2026-11-05

- **Autocompletado** en el código del Diseñador (Python, JavaScript y C++):
  **Ctrl+Espacio** muestra lo que se puede escribir; tras `self.`, `this.` o
  `Label1->`, los componentes de la ventana y lo de cada uno. También aparece
  al escribir.
- El árbol empieza por el nodo **Proyecto** (en todos los lenguajes): nombre,
  descripción, destino, carpeta e **icono de la aplicación**, que se elige
  con el diálogo de archivos o se **genera con IA** (SVG convertido a PNG de
  512 × 512). Lo usan la ventana (tkinter, Electron, C++), la extensión de
  Chrome y la web de Next.js.
- Esc cierra el buscador y devuelve el cursor al código; F4, F5, F7, F8 y F9
  funcionan también con el cursor en el código, y al detenerse el depurador
  el cursor va a la línea.
- Manual: el proyecto, su icono y el autocompletado.

## 1.0.24 — 2026-11-05

- Nuevo destino **C++ (FLTK)**: aplicaciones de escritorio nativas con el
  mismo Diseñador. El código va en `Form1.cpp` (`class Form1 : public
  FormDesign`, con los eventos como métodos `override`) y cada componente es
  una clase de FLTK con métodos sencillos (`Label1->text("Hola")`).
  - **Ejecutar** compila con el compilador del equipo y FLTK y abre la
    aplicación; los errores salen con su línea de `Form1.cpp`.
  - Si falta FLTK o el compilador, el estudio ofrece **Instalar** (Homebrew
    en macOS).
  - **Depurar** compila con `-g`; **Exportar** crea las fuentes con un
    `Makefile`.
  - Ejemplo **Calculadora (C++)**.
- **Ir a la carpeta** en el menú «…» de cada proyecto.
- Landing: C++ entre los entornos disponibles. Manual: capítulo **C++ con
  FLTK**.

## 1.0.23 — 2026-11-05

- Nuevo destino **Web (Next.js)**: el diseño es la página de un proyecto de
  Next.js (app router) y el código, el mismo JavaScript con React que en
  Electron, ahora en módulos (las líneas de su código no cambian).
  - **Ejecutar** arranca `next dev` con los módulos del entorno compartido
    (Next.js se instala una sola vez) y abre el navegador cuando está listo.
  - `this.storage` guarda en el navegador; **Depurar** con las herramientas
    del navegador; **Exportar** deja el proyecto listo para npm o Vercel.
  - Ejemplos **Calculadora (Next.js)** y **Lista de tareas (Next.js)**,
    probados con `next dev` y Chromium.
- El diálogo «Nuevo proyecto» muestra los destinos en fichas.
- Landing: Next.js entre los entornos disponibles. Manual: capítulo **Web
  con Next.js**.

## 1.0.22 — 2026-11-05

- Nuevo destino **Extensión de Chrome** (Manifest V3), en la misma app: el
  diseño es la ventana emergente de la extensión y el código, JavaScript (el
  mismo motor de React que Electron, empaquetado dentro de la extensión).
  - Desde el código: `this.storage` (guardar datos), `this.currentTab()`,
    `this.openTab(url)`, `this.runInPage(función)` (código en la página
    abierta) y `this.badge(texto)`.
  - **Ejecutar** abre una vista previa de la ventana emergente; **Depurar**,
    con las herramientas de desarrollo; **Cargar en Chrome** la prepara y
    abre `chrome://extensions` con los pasos; **Exportar** crea la carpeta y
    el `.zip` para la Chrome Web Store.
  - Ejemplos **Notas por sitio** y **Contador de palabras**, probados en un
    Chromium de verdad.
- **⌘F / Ctrl+F** en las pestañas Código y Generado del Diseñador: buscar
  (con mayúsculas y expresiones regulares), ir de un resultado a otro y, en
  el código, reemplazar.
- Landing: las extensiones de Chrome, entre los entornos disponibles y en el
  carrusel. Manual: capítulo **Extensiones de Chrome**.

## 1.0.21 — 2026-11-05

- Nuevo destino **Electron + React** (escritorio), en la misma app: al crear
  la aplicación se elige entre Escritorio (Python), Web (Flask) y Electron +
  React. El mismo Diseñador; el código de los eventos, en **JavaScript**
  (`Form1.js`), con componentes de propiedades sencillas
  (`this.Label1.text = "Hola"`) que React vuelve a pintar.
  - Componentes: etiqueta, botón, entrada, contraseña, imagen, texto,
    casilla, opción, lista, combo, escala, marco, vista HTML, tabla, barra de
    progreso, páginas, barra de estado, menú nativo, temporizador y diálogos
    de abrir y guardar.
  - **Ejecutar** instala la primera vez Electron y React (con Node.js) y
    los comparte entre proyectos; la salida y los errores, con su línea de
    `Form1.js`, llegan a la pestaña Salida.
  - **Depurar** abre las herramientas de desarrollo de Chromium con sus
    puntos de parada.
  - **Exportar** crea una carpeta lista para `npm install` y `npm start`.
  - Ejemplos **Calculadora (Electron)** y **Bloc de notas (Electron)**.
  - El servidor MCP y el panel de Claude Code también conocen el destino.
- Landing: Electron + React entre los entornos probados y en el carrusel.
- Manual: capítulo **Electron + React**.

## 1.0.20 — 2026-11-05

- **Depurador** en el Diseñador, para proyectos de escritorio y web, sin
  instalar nada:
  - **Puntos de parada** en el margen del código (clic o F5), con
    **condición** (clic derecho).
  - **Depurar** (Mayús+F9), **Continuar** (F9), **Entrar** (F7), **Pasar por
    encima** (F8), **Salir de la función** (Mayús+F8), **Ejecutar hasta el
    cursor** (F4), **Pausar** y **Detener** (Ctrl+F2); la línea en curso se
    marca con una flecha amarilla.
  - Pestañas **Variables** (con listas, diccionarios y objetos desplegables),
    **Pila** (con la traza de los errores), **Evaluar** (también
    asignaciones), **Puntos de parada** y cuándo detenerse en las
    **excepciones**.
  - **Historial** de las líneas ejecutadas, **Llamadas** (el flujo de
    funciones con su duración), **Rendimiento** por función y **Objetos**
    vivos de cada clase.
  - **Pruebas**: ejecuta y depura las pruebas de `unittest` de la carpeta
    `tests`, y crea una de ejemplo.
- Manual: capítulo **Depurar** y atajos nuevos.

## 1.0.19 — 2026-11-05

- Componente **Vista HTML** (escritorio y web): HTML escrito por el código,
  con enlaces y formularios `data-action` que llaman al evento **Al pulsar un
  enlace o enviar un formulario** con un `HtmlAction`. Con **Página completa
  (web)** la página entera es la vista: una web normal, con su propio CSS.
  En el escritorio muestra el HTML sencillo con enlaces y formularios.
- **Blog web** y **Tienda web** rehechos como webs de verdad, con diseño
  propio: portada, categorías, buscador, artículos con comentarios y boletín
  en el blog; ofertas, ficha de producto, carrito, pago simulado y
  confirmación en la tienda.
- Los dos traen **cuentas**: crear cuenta, entrar y salir, con contraseñas en
  PBKDF2 con sal y espera tras cinco fallos. La primera cuenta es la de
  administración y ve el **Panel**: entradas, comentarios y papeles en el
  blog; ventas por categoría, pedidos y stock en la tienda, donde cada
  cliente ve sus pedidos en **Mi cuenta**.
- Si a un proyecto le falta un paquete de Python (Flask, el SDK de
  Anthropic, un controlador de base de datos o pystray), el estudio ofrece
  **Instalar** con el pip del mismo Python que lo ejecuta, y después sigue.
- Landing: el carrusel muestra el blog y la tienda tal como se ven en el
  navegador.

## 1.0.18 — 2026-11-05

- **Servidor MCP** para conectar DMarlon Studio con Claude (Ajustes →
  Conectar con Claude): mientras la app está abierta, Claude Code u otro
  cliente MCP puede listar, leer, crear y modificar proyectos (componentes,
  eventos y código), generar el Python, ejecutarlos y leer su salida. Solo en
  este equipo y con token; **Añadir a Claude Code** lo da de alta con un clic.
  Las pestañas abiertas se recargan solas con los cambios.
- Landing: página **Novedades** con el historial de versiones, generada a
  partir de este CHANGELOG; la versión del pie lleva a ella.

## 1.0.17 — 2026-11-05

- Componente **Asistente IA** (escritorio y web): Claude desde el código de
  las apps con el SDK oficial de Anthropic: `ask`, `chat` con memoria,
  `summarize`, `translate`, `classify`, `extract` (JSON con esquema) y sus
  variantes `*_async` sin congelar la ventana. Claude Opus 5.5 por defecto,
  con reintento en otro modelo si los filtros rechazan la petición. Al
  ejecutar desde el estudio recibe la clave de Ajustes por el entorno, y el
  estudio avisa si falta el SDK.
- Ejemplo **Asistente de textos** (también en web).

## 1.0.16 — 2026-11-05

- Componentes **Informe PDF** e **Informe Excel** (escritorio y web): títulos,
  texto, tablas con totales y cabecera en cada página, imágenes JPEG y número
  de página en PDF; libros .xlsx con varias hojas, tipos (números, fechas,
  casillas), cabecera fija con filtro y columnas a medida. Solo la biblioteca
  estándar de Python: no hay que instalar nada. En web se descargan.
- Ejemplo **Informes** (también en web).

## 1.0.15 — 2026-11-05

- Ejemplo **Visor 3D**: cubo, pirámide, esfera y toro dibujados con Python en
  un lienzo (perspectiva, orden por profundidad y luz por cara), giro con el
  ratón, animación, zoom y modo alambre.
- La lista de proyectos se abre en **tarjetas** (se ve el diseño de cada
  uno); la vista de lista se recuerda si se elige.

## 1.0.14 — 2026-11-05

- Landing: solo se anuncian los destinos que ya funcionan, **tkinter** y
  **Flask** (portada, sección «Entornos», dossier y manual).
- El **manual** abre directamente en su primer capítulo, con el índice de
  todos los capítulos al lado (en el móvil, desplegable) y el PDF a mano.

## 1.0.13 — 2026-11-05

- Diseñador: la lista de proyectos es un **explorador paginado** con columnas
  que se ordenan (nombre, tipo, componentes, modificado y carpeta),
  **buscador**, elección de 10, 15, 25 o 50 por página y **menú del botón
  derecho**: sobre un proyecto, abrir, ejecutar, mostrar la carpeta, GitHub,
  presupuesto de IA, duplicar y eliminar; sobre el fondo, **Agregar nuevo ›**
  proyecto de escritorio, proyecto web o abrir carpeta. Sigue habiendo vista
  de tarjetas.
- Botones, menús y etiquetas con esquinas de 6 px en lugar de redondeados.
- Manual y capturas actualizados.

## 1.0.12 — 2026-11-05

- Landing: **carrusel de ejemplos** en la portada con capturas reales del
  estudio (14 ejemplos, en español e inglés), que avanza solo, se pausa y se
  maneja con flechas o con el teclado.
- Hoja de ruta con todos los destinos: tkinter, Flask, Electron + React,
  Next.js, C++ (FLTK), Pascal (Lazarus), Flutter y React Native (también en el
  README y en el manual).
- Corregido el ejemplo **Correo**: su método `run` tapaba el que abre la
  ventana (`TypeError: run() missing 3 required positional arguments`). Una
  prueba nueva impide que un ejemplo redefina métodos de `FormDesign`.
- Diseñador: la cabecera de las tablas ya no se sale cuando las columnas
  suman más que la tabla, y los textos del gráfico usan Helvetica.

## 1.0.11 — 2026-11-05

- Ejemplo **Correo**: recibir por IMAP, leer, responder y enviar por SMTP con
  adjuntos, con la cuenta en la pestaña «Cuenta» y la red en segundo plano.
- Manual ampliado (es/en): pestañas de proyectos, posición de la ventana,
  centrar, copiar entre proyectos, componente Gráfico, lista de ejemplos,
  adjuntos en los chats, presupuesto de IA y GitHub.

## 1.0.10 — 2026-11-05

- Landing: el selector de tema es un interruptor **claro / oscuro** visible
  (luna o sol) que cambia a la primera; hasta el primer clic sigue el tema del
  sistema.

## 1.0.9 — 2026-11-05

- Ejemplo **Ventanas y diálogos**: mensajes (información, aviso, error,
  pregunta Sí/No/Cancelar), pedir un nombre, un número o un color, elegir un
  archivo, una ficha en otra ventana que devuelve el resultado, un diálogo
  modal propio y varias notas no modales a la vez.

## 1.0.8 — 2026-11-05

- Diseñador: componente **Gráfico** (líneas, área, barras y velas) para
  escritorio y web, con leyenda, rejilla, formato de los números, tooltip al
  pasar el ratón y puntos en vivo (`set_series`, `add_point`, `set_candles`).
- Demos nuevas: **Ventas mensuales** (gráfico de líneas, área o barras, con
  modo en vivo) y **Bolsa de valores** (velas, media móvil, volumen y
  cotización en vivo con datos simulados), también en web.

## 1.0.7 — 2026-11-05

- Diseñador: **pestañas de proyectos**. Varios proyectos abiertos a la vez,
  cada uno con sus cambios, deshacer y consola; punto en la pestaña con
  cambios sin guardar; cerrar con ✕ o clic central.
- **Adjuntos** (📎) en los chats de IA: imágenes y archivos de texto o código
  para Claude Code, «Claude implementa» y el Chat con la IA.
- Nueve ejemplos nuevos: **Bloc de notas**, **Agenda**, **Conversor de
  moneda**, **La serpiente** y **Reproductor de música** (escritorio), y
  **CRM web**, **Facturador web**, **Blog web** y **Tienda web**. Guardan sus
  datos en la carpeta del proyecto y funcionan sin configurar nada.

## 1.0.6 — 2026-11-05

- Diseñador, componentes nuevos (escritorio y web): **Cinta de opciones** al
  estilo Office, **Integración API** (REST con autenticación por variables de
  entorno y llamadas en segundo plano), **Icono de bandeja** (pystray),
  **Contraseña**, **Imagen** (se copia a `images/` del proyecto) y los
  diálogos **Abrir** y **Guardar**. La Barra de estado admite un icono.
- La ventana puede abrirse **centrada en la pantalla** (por defecto en las
  nuevas), en su posición por defecto o en una posición manual.
- Botones para **centrar** lo seleccionado en la ventana o en su marco.
- **Copiar componentes entre proyectos**, con el código de sus eventos, por
  el portapapeles del sistema.
- **Presupuesto de IA** por proyecto: gasto en Claude por herramienta,
  modelo y día, con tope mensual o total que avisa o bloquea.
- **GitHub** desde el Diseñador: publicar el proyecto o confirmar y subir.
- La consola del Diseñador y la terminal del Editor se **redimensionan** y se
  **minimizan**.
- Diálogos con esquinas menos redondeadas.
- Ejemplos nuevos: «Editor de notas» y «Consulta API».

## 1.0.5 — 2026-11-05

- Diseñador: componentes nuevos **Menú** (opciones por líneas, submenús con
  sangría, un manejador `Menu1_click(item)`), **Barra de progreso**, **Barra
  de estado** (abajo, a todo el ancho), **Temporizador** (cada N ms, con
  `start`/`stop`) y **Control de páginas** (pestañas; cada componente en su
  página). En escritorio (tkinter) y en web (Flask).
- Ejemplos nuevos: «Cronómetro» y «Ficha de cliente» (también en web). Los
  ejemplos nuevos aparecen en áreas de trabajo ya creadas.
- Corregido `AttributeError: 'Form1' object has no attribute 'root'` cuando el
  código define su propio `__init__`: la ventana se crea antes y el evento
  «Al abrir» se ejecuta después.
- Botón «Copiar la salida» en la consola del Diseñador y en la terminal.
- En los chats, Intro envía y Mayús+Intro salta de línea.

## 1.0.4 — 2026-11-05

- Diseñador: **chat con Claude Code** desplegable a la derecha (botón del
  robot). Usa la sesión de Claude Code del equipo, sin clave de API: edita el
  diseño y el código del proyecto, y el resultado se carga en el Diseñador
  como un paso que se puede deshacer.

## 1.0.3 — 2026-11-05

- Diseñador: ejecutar (▶, F9) en verde y detener (■) en rojo.

## 1.0.2 — 2026-11-05

- Diseñador: la paleta de componentes es ahora una sola barra de iconos,
  sin texto; el nombre y la ayuda salen al pasar el ratón.

## 1.0.1 — 2026-11-05

Primera versión de DMarlon Studio, separada de la app «Código» de ERPSqlite.

- **Diseñador** de ventanas para tkinter (escritorio) y Flask (web), con
  proyectos en carpetas del disco y ejemplos incluidos.
- **Editor** al estilo de VS Code con git, GitHub, terminal y chat con la IA.
- **Bases de datos** (SQLite, PostgreSQL, MySQL/MariaDB, MongoDB), cliente de
  **API**, **FTP** y **Diagramas** de flujo y entidad-relación.
- **Claude implementa**: en el Editor, Claude (API de Anthropic, Claude Opus 5.5)
  explora la carpeta abierta y propone cambios en varios archivos, que se
  revisan con su diff y se aplican. Claude es la IA por defecto.
- Interfaz en **español e inglés** (Ajustes → Idioma).
- Tema claro y oscuro, con botón en la barra lateral.
- Icono propio de la aplicación.
- Landing en Next.js en español (`/`) e inglés (`/en`), con modo oscuro y
  descargas para macOS y Windows.
