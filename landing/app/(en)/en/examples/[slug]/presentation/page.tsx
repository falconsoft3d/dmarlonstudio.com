import { notFound } from "next/navigation";
import { ExamplePresentation } from "@/components/examples";
import { EXAMPLES, EXAMPLES_UI, exampleOf, presentationAlternates } from "@/content/examples";
import { pageMetadata } from "@/lib/metadata";

export const dynamicParams = false;

export function generateStaticParams() {
  return EXAMPLES.map((e) => ({ slug: e.slug }));
}

export async function generateMetadata({ params }: PageProps<"/en/examples/[slug]/presentation">) {
  const { slug } = await params;
  const e = exampleOf(slug);
  if (!e) return {};
  return pageMetadata("en", { title: `${EXAMPLES_UI.en.presentation} · ${e.data.en.name}`, description: e.text.en.summary, paths: presentationAlternates(slug) });
}

export default async function Page({ params }: PageProps<"/en/examples/[slug]/presentation">) {
  const { slug } = await params;
  if (!exampleOf(slug)) notFound();
  return <ExamplePresentation lang="en" slug={slug} />;
}
