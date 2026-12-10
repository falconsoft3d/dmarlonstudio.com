import { notFound } from "next/navigation";
import { ExampleDetail } from "@/components/examples";
import { EXAMPLES, exampleAlternates, exampleFile, exampleOf } from "@/content/examples";
import { pageMetadata } from "@/lib/metadata";

export const dynamicParams = false;

export function generateStaticParams() {
  return EXAMPLES.map((e) => ({ slug: e.slug }));
}

export async function generateMetadata({ params }: PageProps<"/en/examples/[slug]">) {
  const { slug } = await params;
  const e = exampleOf(slug);
  if (!e) return {};
  const d = e.data.en;
  return pageMetadata("en", { title: d.name, description: e.text.en.summary, paths: exampleAlternates(slug), image: exampleFile(slug, "en", d.view3d) });
}

export default async function Page({ params }: PageProps<"/en/examples/[slug]">) {
  const { slug } = await params;
  if (!exampleOf(slug)) notFound();
  return <ExampleDetail lang="en" slug={slug} />;
}
