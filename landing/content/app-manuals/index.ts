/**
 * Manuales completos de algunas demos (los de las apps grandes): se ven en
 * /demos/<semilla>/manual y scripts/build-docs.mjs los imprime a PDF en
 * public/docs/apps/<semilla>-<idioma>.pdf, que enlaza la página de la demo.
 * Cada manual va en <semilla>-es.ts y <semilla>-en.ts, con los mismos capítulos.
 */
import type { Manual } from "@/content/manual/types";
import type { Lang } from "@/lib/i18n";
import { budgetEn } from "./cpp_budget-en";
import { budgetEs } from "./cpp_budget-es";

export const APP_MANUALS: Record<string, Record<Lang, Manual>> = {
  cpp_budget: { es: budgetEs, en: budgetEn },
};

/** El PDF del manual de la demo [seed] en [lang]. */
export const appManualPdf = (seed: string, lang: Lang) => `/docs/apps/${seed}-${lang}.pdf`;

/** La página que se imprime a PDF. */
export const appManualPath = (seed: string, lang: Lang) =>
  lang === "es" ? `/demos/${seed}/manual` : `/en/demos/${seed}/manual`;
