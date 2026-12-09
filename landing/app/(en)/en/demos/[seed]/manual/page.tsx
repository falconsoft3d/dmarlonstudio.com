import { notFound } from "next/navigation";
import { ManualPrint } from "@/components/manual/views";
import { APP_MANUALS, appManualPath } from "@/content/app-manuals";
import { pageMetadata } from "@/lib/metadata";

export const dynamicParams = false;

export function generateStaticParams() {
  return Object.keys(APP_MANUALS).map((seed) => ({ seed }));
}

export async function generateMetadata({ params }: PageProps<"/en/demos/[seed]/manual">) {
  const { seed } = await params;
  const m = APP_MANUALS[seed]?.en;
  if (!m) return {};
  return pageMetadata("en", {
    title: m.ui.title,
    description: m.ui.intro,
    paths: { es: appManualPath(seed, "es"), en: appManualPath(seed, "en") },
    noIndex: true,
  });
}

/** El manual completo de la app, para imprimirlo a PDF (scripts/build-docs.mjs). */
export default async function Page({ params }: PageProps<"/en/demos/[seed]/manual">) {
  const { seed } = await params;
  const m = APP_MANUALS[seed]?.en;
  if (!m) notFound();
  return <ManualPrint lang="en" manual={m} />;
}
