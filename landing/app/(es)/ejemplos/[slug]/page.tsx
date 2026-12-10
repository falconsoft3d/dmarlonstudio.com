import { notFound } from "next/navigation";
import { ExampleDetail } from "@/components/examples";
import { EXAMPLES, exampleAlternates, exampleFile, exampleOf } from "@/content/examples";
import { pageMetadata } from "@/lib/metadata";

export const dynamicParams = false;

export function generateStaticParams() {
  return EXAMPLES.map((e) => ({ slug: e.slug }));
}

export async function generateMetadata({ params }: PageProps<"/ejemplos/[slug]">) {
  const { slug } = await params;
  const e = exampleOf(slug);
  if (!e) return {};
  const d = e.data.es;
  return pageMetadata("es", { title: d.name, description: e.text.es.summary, paths: exampleAlternates(slug), image: exampleFile(slug, "es", d.view3d) });
}

export default async function Page({ params }: PageProps<"/ejemplos/[slug]">) {
  const { slug } = await params;
  if (!exampleOf(slug)) notFound();
  return <ExampleDetail lang="es" slug={slug} />;
}
