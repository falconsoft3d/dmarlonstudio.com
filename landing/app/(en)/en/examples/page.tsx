import { ExamplesIndex } from "@/components/examples";
import { EXAMPLES_UI } from "@/content/examples";
import { PATHS } from "@/lib/i18n";
import { pageMetadata } from "@/lib/metadata";

const u = EXAMPLES_UI.en;
export const metadata = pageMetadata("en", { title: u.title, description: u.description, paths: PATHS.examples });

export default function Page() {
  return <ExamplesIndex lang="en" />;
}
