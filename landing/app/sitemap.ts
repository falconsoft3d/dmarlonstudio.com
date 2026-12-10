import type { MetadataRoute } from "next";
import { ALL_DEMOS } from "@/components/demos";
import {
  LEVELS,
  courseAlternates,
  hasLevel,
  lessonAlternates,
  lessonsOf,
  levelAlternates,
  projectAlternates,
  projectOf,
  publishedCourses,
} from "@/content/courses";
import { chapterAlternates, manualOf } from "@/content/manual";
import { EXAMPLES, exampleAlternates, presentationAlternates } from "@/content/examples";
import { demoAlternates } from "@/lib/demos";
import { HOME, LANGS, PATHS, type Alternates } from "@/lib/i18n";
import { SITE_URL } from "@/lib/site";

/** Cada página en los dos idiomas, con su versión en el otro. */
function both(paths: Alternates, priority: number, changeFrequency: "weekly" | "monthly"): MetadataRoute.Sitemap {
  const languages = Object.fromEntries(LANGS.map((l) => [l, `${SITE_URL}${paths[l]}`]));
  return LANGS.map((l) => ({
    url: `${SITE_URL}${paths[l]}`,
    changeFrequency,
    priority: l === "es" ? priority : priority - 0.1,
    alternates: { languages },
  }));
}

export default function sitemap(): MetadataRoute.Sitemap {
  return [
    ...both(HOME, 1, "weekly"),
    ...both(PATHS.manual, 0.8, "weekly"),
    ...manualOf("es").chapters.flatMap((_, i) => both(chapterAlternates(i), 0.7, "monthly")),
    ...both(PATHS.demos, 0.8, "weekly"),
    ...ALL_DEMOS.flatMap((d) => both(demoAlternates(d.seed), 0.7, "monthly")),
    ...both(PATHS.examples, 0.8, "weekly"),
    ...EXAMPLES.flatMap((e) => [...both(exampleAlternates(e.slug), 0.7, "monthly"), ...both(presentationAlternates(e.slug), 0.5, "monthly")]),
    ...both(PATHS.courses, 0.8, "weekly"),
    ...publishedCourses().flatMap((c) => [
      ...both(courseAlternates(c.id), 0.8, "weekly"),
      ...LEVELS.filter((l) => hasLevel(c.id, l)).flatMap((l) => [
        ...both(levelAlternates(c.id, l), 0.7, "monthly"),
        ...lessonsOf(c.id, l).flatMap((x) => both(lessonAlternates(c.id, l, x), 0.6, "monthly")),
      ]),
      ...(projectOf(c.id) ? both(projectAlternates(c.id), 0.7, "monthly") : []),
    ]),
    ...both(PATHS.dossier, 0.7, "monthly"),
    ...both(PATHS.changelog, 0.6, "weekly"),
  ];
}
