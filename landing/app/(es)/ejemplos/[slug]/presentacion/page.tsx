import { notFound } from "next/navigation";
import { ExamplePresentation } from "@/components/examples";
import { EXAMPLES, EXAMPLES_UI, exampleOf, presentationAlternates } from "@/content/examples";
import { pageMetadata } from "@/lib/metadata";

export const dynamicParams = false;

export function generateStaticParams() {
  return EXAMPLES.map((e) => ({ slug: e.slug }));
}

export async function generateMetadata({ params }: PageProps<"/ejemplos/[slug]/presentacion">) {
  const { slug } = await params;
  const e = exampleOf(slug);
  if (!e) return {};
  return pageMetadata("es", { title: `${EXAMPLES_UI.es.presentation} · ${e.data.es.name}`, description: e.text.es.summary, paths: presentationAlternates(slug) });
}

export default async function Page({ params }: PageProps<"/ejemplos/[slug]/presentacion">) {
  const { slug } = await params;
  if (!exampleOf(slug)) notFound();
  return <ExamplePresentation lang="es" slug={slug} />;
}
