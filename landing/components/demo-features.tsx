import { FileDown } from "lucide-react";
import { appManualPdf } from "@/content/app-manuals";
import { FEATURES, featureImage } from "@/content/demo-features";
import type { Lang } from "@/lib/i18n";

const TEXT = {
  es: { manual: "Descargar el manual en PDF" },
  en: { manual: "Download the PDF manual" },
} satisfies Record<Lang, unknown>;

/** Las partes grandes de una demo (p. ej. el CAD de Presupuestos de obra), cada una con su flujo y sus capturas. */
export function DemoFeatures({ lang, seed, hasManual }: { lang: Lang; seed: string; hasManual: boolean }) {
  const features = FEATURES[lang][seed];
  if (!features?.length) return null;
  return (
    <>
      {features.map((f) => (
        <section key={f.id} id={f.id} className="border-t border-line">
          <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6">
            <p className="text-xs font-medium tracking-wide text-accent uppercase">{f.tag}</p>
            <h2 className="mt-2 max-w-3xl text-2xl font-semibold tracking-tight text-balance sm:text-3xl">{f.title}</h2>
            <p className="mt-4 max-w-3xl text-lg leading-relaxed text-muted text-pretty">{f.intro}</p>

            <div className="mt-10 rounded-xl border border-line bg-surface p-6">
              <h3 className="font-semibold">{f.flowTitle}</h3>
              <ol className="mt-4 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
                {f.flow.map((s, n) => (
                  <li key={s} className="flex gap-3">
                    <span className="inline-grid size-7 shrink-0 place-items-center rounded-full bg-accent text-sm font-semibold text-on-accent">
                      {n + 1}
                    </span>
                    <span className="text-sm leading-relaxed text-pretty">{s}</span>
                  </li>
                ))}
              </ol>
            </div>

            <div className="mt-14 space-y-16">
              {f.items.map((it, n) => (
                <div key={it.title} className="grid items-center gap-8 md:grid-cols-[minmax(0,1.3fr)_minmax(0,1fr)]">
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img
                    src={featureImage(seed, lang, it.image)}
                    alt={it.alt}
                    loading="lazy"
                    className={`w-full rounded-xl border border-line shadow-lg shadow-black/5 ${n % 2 ? "md:order-2" : ""}`}
                  />
                  <div>
                    <h3 className="text-xl font-semibold">{it.title}</h3>
                    <p className="mt-2 leading-relaxed text-muted text-pretty">{it.text}</p>
                    <ul className="mt-4 space-y-1.5 text-sm">
                      {it.points.map((p) => (
                        <li key={p} className="flex gap-2">
                          <span className="mt-2 size-1.5 shrink-0 rounded-full bg-accent" aria-hidden />
                          {p}
                        </li>
                      ))}
                    </ul>
                    {it.link && (
                      <a href={it.link.href} className="mt-4 inline-block text-sm font-medium text-accent hover:underline">
                        {it.link.label} →
                      </a>
                    )}
                  </div>
                </div>
              ))}
            </div>

            <div className="mt-14 flex max-w-3xl flex-col gap-3 rounded-xl border border-line bg-canvas p-5 text-sm leading-relaxed sm:flex-row sm:items-center sm:justify-between">
              <p className="text-pretty">{f.manual}</p>
              {hasManual && (
                <a
                  href={appManualPdf(seed, lang)}
                  download
                  className="inline-flex shrink-0 items-center gap-2 rounded-md border border-line bg-soft px-3 py-2 font-medium text-ink transition-colors hover:border-accent hover:text-accent"
                >
                  <FileDown className="size-4" aria-hidden />
                  {TEXT[lang].manual}
                </a>
              )}
            </div>
          </div>
        </section>
      ))}
    </>
  );
}
