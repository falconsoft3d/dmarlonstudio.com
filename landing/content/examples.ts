/**
 * Obras de ejemplo de la app de presupuestos (BIM30): cada una, hecha entera con la app por su
 * API (scripts/examples/<obra>.py), con sus planos, su vista 3D, su presupuesto, su programación
 * y sus documentos, que se descargan en un .zip. Los archivos están en public/ejemplos/<slug>/<idioma>/
 * y los datos que enseña la página, en content/examples/<slug>.json (scripts/examples/publish_example.py).
 */
import casa from "./examples/casa-mediterranea.json";
import type { Alternates, Lang } from "@/lib/i18n";

export type ExampleData = (typeof casa)["es"];

type ExampleText = {
  /** Una línea, para la lista y las metas. */
  summary: string;
  /** El párrafo de arriba de la página. */
  intro: string;
  /** De dónde sale la obra. */
  source: string;
  /** Lo que tiene, en pocas palabras. */
  facts: string[];
  /** El texto para el render con IA. */
  renderNote: string;
};

export type Example = {
  slug: string;
  data: Record<Lang, ExampleData>;
  text: Record<Lang, ExampleText>;
  /** La partida medida en los planos que se enseña primero (y en la presentación). */
  featuredItem?: string;
};

export const EXAMPLES: Example[] = [
  {
    slug: casa.slug,
    data: { es: casa.es, en: casa.en },
    featuredItem: "04.001",
    text: {
      es: {
        summary: "Vivienda de dos plantas con tres dormitorios y tres baños: diez planos, vista 3D, presupuesto, programación y memoria.",
        intro:
          "Una vivienda unifamiliar aislada de estilo mediterráneo, de dos plantas, con tres dormitorios y tres baños. Toda la obra se ha hecho con BIM30 por su API, con las mismas llamadas que puede hacer cualquier IA: los planos, el modelo 3D, el presupuesto medido desde los planos, la programación con sus vínculos, la memoria en Word y los cuadros en Excel.",
        source:
          "La casa se ha redibujado a partir de la planta comercial de un modelo de casa publicado en internet: la distribución es la misma, las medidas son aproximadas y los planos, el presupuesto y la programación son propios.",
        facts: ["2 plantas", "3 dormitorios", "3 baños", "Porche, terraza y galería de servicio"],
        renderNote:
          "La vista 3D sale del modelo de la obra, sin retocar. Con una clave de OpenAI o de Google Gemini, la app la convierte en una foto realista (Plano › Render con IA, o POST /api/v1/render).",
      },
      en: {
        summary: "Two-storey house with three bedrooms and three bathrooms: ten drawings, 3D view, budget, schedule and project description.",
        intro:
          "A detached two-storey Mediterranean-style family house with three bedrooms and three bathrooms. The whole project was made with BIM30 through its API, with the same calls any AI can make: the drawings, the 3D model, the budget measured from the drawings, the schedule with its links, the project description in Word and the tables in Excel.",
        source:
          "The house was redrawn from the published sales plan of a house model: the layout is the same, the measurements are approximate, and the drawings, budget and schedule are our own.",
        facts: ["2 storeys", "3 bedrooms", "3 bathrooms", "Porch, terrace and service yard"],
        renderNote:
          "The 3D view comes straight from the project's model. With an OpenAI or Google Gemini key, the app turns it into a realistic photo (Plan › Render with AI, or POST /api/v1/render).",
      },
    },
  },
];

export function exampleOf(slug: string): Example | undefined {
  return EXAMPLES.find((e) => e.slug === slug);
}

export function exampleAlternates(slug: string): Alternates {
  return { es: `/ejemplos/${slug}`, en: `/en/examples/${slug}` };
}

export function presentationAlternates(slug: string): Alternates {
  return { es: `/ejemplos/${slug}/presentacion`, en: `/en/examples/${slug}/presentation` };
}

/** La URL de un archivo de la obra (con espacios y tildes). */
export function exampleFile(slug: string, lang: Lang, path: string): string {
  return `/ejemplos/${slug}/${lang}/${path.split("/").map(encodeURIComponent).join("/")}`;
}

/** Los textos de las páginas de ejemplos. */
export const EXAMPLES_UI = {
  es: {
    title: "Obras de ejemplo",
    description:
      "Obras completas hechas con BIM30, la app de presupuestos de obra: planos, vista 3D, presupuesto, programación y documentos, para descargar en una carpeta.",
    eyebrow: "Ejemplos",
    lead: "Cada ejemplo es una obra entera hecha con la app de presupuestos por su API: diez planos, la vista 3D, el presupuesto, la programación y los documentos. Todo se descarga en una carpeta y la obra se abre con BIM30.",
    open: "Ver la obra",
    presentation: "Presentación",
    downloadAll: "Descargar la carpeta (.zip)",
    openB30: "La obra para BIM30 (.b30)",
    built: "construidos",
    plansN: "planos",
    weeks: "semanas",
    budget: "Presupuesto",
    sections: {
      plans: "Planos",
      plansText: "Diez láminas A3 con su cajetín, su escala y su barra de escala, sacadas de los planos de la obra. Están en un PDF, y cada una en PNG y en DXF.",
      allPdf: "Todas en PDF",
      view3d: "Vista 3D",
      budget: "Presupuesto",
      budgetText: "Las partidas se miden desde los planos: los muros, los suelos, las puertas y las ventanas, con su vínculo al plano.",
      linked: "Presupuesto enlazado con los planos",
      linkedText:
        "Estas partidas no se escriben a mano: se miden en los planos. Cada línea de medición guarda el plano, la capa y la medida (superficie, longitud, volumen, cara de los muros o puertas), y si cambia el dibujo cambia la cantidad. Elija una partida: en naranja, los objetos del plano que la miden.",
      linkedItems: "partidas medidas en los planos",
      measuredOn: "Medida en",
      objects: "objetos",
      line: "Línea de medición",
      quantity: "Cantidad",
      price: "Precio",
      measures: { count: "número", length: "longitud", area: "superficie", side: "cara de los muros", volume: "volumen", doors: "puertas", windows: "ventanas" },
      openSheet: "Abrir la lámina",
      chapter: "Capítulo",
      amount: "Importe",
      items: "partidas",
      cost: "Presupuesto de ejecución material",
      sale: "Presupuesto de contrata (con gastos generales y beneficio)",
      perM2: "por m² construido",
      schedule: "Programación",
      scheduleText: "Cada partida con su duración y sus vínculos (fin-comienzo y comienzo-comienzo, con esperas para el fraguado). En rojo, el camino crítico.",
      from: "del",
      to: "al",
      workingDays: "días laborables",
      rooms: "Superficies",
      room: "Recinto",
      area: "m²",
      ground: "Planta baja",
      upper: "Planta alta",
      outdoor: "Exterior",
      porch: "Porche",
      terrace: "Terraza",
      files: "Archivos",
      filesText: "Lo mismo que hay en el .zip, uno por uno.",
      how: "Cómo se hizo",
      howText:
        "Un guion en Python escribe las llamadas a la API de la app (unas 290) y la app las hace una tras otra: crea la obra, dibuja los once planos, crea los capítulos, las partidas y sus recursos, mide desde los planos, programa la obra, la guarda y exporta todo. Una IA conectada a la app puede hacer lo mismo con las mismas llamadas.",
      script: "El guion, en GitHub",
      apiManual: "La API en el manual",
    },
    slides: {
      house: "La casa",
      plans: "Planos",
      budget: "Presupuesto",
      schedule: "Programación",
      linked: "Presupuesto y planos",
      linkedText: "Cada línea se mide en el plano: en naranja, los objetos que la miden. Si cambia el dibujo, cambia la cantidad.",
      docs: "Todo en una carpeta",
      made: "Hecha con BIM30",
      madeText: "Planos, modelo 3D, presupuesto, programación y documentos: una sola app, y una API para que cualquier IA trabaje con ella.",
      back: "Volver a la obra",
      print: "Para imprimir o guardar en PDF: Archivo › Imprimir (apaisado).",
    },
  },
  en: {
    title: "Sample projects",
    description:
      "Complete projects made with BIM30, the construction budget app: drawings, 3D view, budget, schedule and documents, to download in one folder.",
    eyebrow: "Examples",
    lead: "Each example is a whole project made with the budget app through its API: ten drawings, the 3D view, the budget, the schedule and the documents. Everything downloads in one folder and the project opens in BIM30.",
    open: "See the project",
    presentation: "Presentation",
    downloadAll: "Download the folder (.zip)",
    openB30: "The project for BIM30 (.b30)",
    built: "built",
    plansN: "drawings",
    weeks: "weeks",
    budget: "Budget",
    sections: {
      plans: "Drawings",
      plansText: "Ten A3 sheets with title block, scale and scale bar, made from the project's plans. They come as one PDF, and each one as PNG and DXF.",
      allPdf: "All as PDF",
      view3d: "3D view",
      budget: "Budget",
      budgetText: "The items are measured from the drawings: walls, floors, doors and windows, each linked to its plan.",
      linked: "Budget linked to the drawings",
      linkedText:
        "These items are not typed in: they are measured on the drawings. Each measurement line keeps the plan, the layer and the measure (area, length, volume, wall faces or doors), and when the drawing changes the quantity changes. Pick an item: the plan objects that measure it are in orange.",
      linkedItems: "items measured on the drawings",
      measuredOn: "Measured on",
      objects: "objects",
      line: "Measurement line",
      quantity: "Quantity",
      price: "Price",
      measures: { count: "count", length: "length", area: "area", side: "wall faces", volume: "volume", doors: "doors", windows: "windows" },
      openSheet: "Open the sheet",
      chapter: "Chapter",
      amount: "Amount",
      items: "items",
      cost: "Construction cost",
      sale: "Contract price (with overheads and profit)",
      perM2: "per built m²",
      schedule: "Schedule",
      scheduleText: "Each item with its duration and links (finish-to-start and start-to-start, with waits for the concrete to cure). The critical path is in red.",
      from: "from",
      to: "to",
      workingDays: "working days",
      rooms: "Areas",
      room: "Room",
      area: "m²",
      ground: "Ground floor",
      upper: "Upper floor",
      outdoor: "Outdoor",
      porch: "Porch",
      terrace: "Terrace",
      files: "Files",
      filesText: "The same as in the .zip, one by one.",
      how: "How it was made",
      howText:
        "A Python script writes the calls to the app's API (about 290) and the app makes them one after another: it creates the project, draws the eleven plans, creates the chapters, the items and their resources, measures from the plans, schedules the work, saves it and exports everything. An AI connected to the app can do the same with the same calls.",
      script: "The script, on GitHub",
      apiManual: "The API in the manual",
    },
    slides: {
      house: "The house",
      plans: "Drawings",
      budget: "Budget",
      schedule: "Schedule",
      linked: "Budget and drawings",
      linkedText: "Each line is measured on the drawing: the objects that measure it are in orange. When the drawing changes, the quantity changes.",
      docs: "Everything in one folder",
      made: "Made with BIM30",
      madeText: "Drawings, 3D model, budget, schedule and documents: one app, and an API so any AI can work with it.",
      back: "Back to the project",
      print: "To print or save as PDF: File › Print (landscape).",
    },
  },
} satisfies Record<Lang, unknown>;

export type ExamplesUi = (typeof EXAMPLES_UI)["es"];

export function money(lang: Lang, v: number, currency = "EUR"): string {
  return new Intl.NumberFormat(lang === "es" ? "es-ES" : "en-GB", { style: "currency", currency, maximumFractionDigits: 0 }).format(v);
}

export function num(lang: Lang, v: number, d = 2): string {
  return new Intl.NumberFormat(lang === "es" ? "es-ES" : "en-GB", { minimumFractionDigits: d, maximumFractionDigits: d }).format(v);
}

export function date(lang: Lang, iso: string): string {
  const [y, m, d] = iso.split("-").map(Number);
  return new Intl.DateTimeFormat(lang === "es" ? "es-ES" : "en-GB", { day: "numeric", month: "short", year: "numeric", timeZone: "UTC" }).format(
    new Date(Date.UTC(y, m - 1, d)),
  );
}

export function fileSize(lang: Lang, n: number): string {
  if (n < 1024 * 1024) return `${Math.max(1, Math.round(n / 1024))} KB`;
  return `${num(lang, n / 1024 / 1024, 1)} MB`;
}
