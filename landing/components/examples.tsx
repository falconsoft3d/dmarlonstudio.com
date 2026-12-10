import { ArrowLeft, Box, CalendarRange, Download, FileDown, FileText, Layers, Presentation, Ruler } from "lucide-react";
import { ExampleLinks, type LinkedItem } from "@/components/example-links";
import { SiteFooter } from "@/components/site-footer";
import { SiteHeader } from "@/components/site-header";
import { contentOf } from "@/content";
import {
  EXAMPLES,
  EXAMPLES_UI,
  date,
  exampleAlternates,
  exampleFile,
  exampleOf,
  fileSize,
  money,
  num,
  presentationAlternates,
  type Example,
  type ExampleData,
  type ExamplesUi,
} from "@/content/examples";
import { demoAlternates } from "@/lib/demos";
import { REPO_URL } from "@/lib/downloads";
import { PATHS, type Lang } from "@/lib/i18n";

const SCRIPT_URL = `${REPO_URL}/blob/main/scripts/examples`;

function builtArea(d: ExampleData) {
  return d.built.ground + d.built.upper;
}

/** Las cifras de la obra, en una fila. */
function Stats({ lang, d, u }: { lang: Lang; d: ExampleData; u: ExamplesUi }) {
  const stats = [
    { icon: Ruler, value: `${num(lang, builtArea(d), 0)} m²`, label: u.built },
    { icon: Layers, value: String(d.plans.length), label: u.plansN },
    { icon: FileText, value: money(lang, d.budget.cost, d.budget.currency), label: u.budget.toLowerCase() },
    { icon: CalendarRange, value: String(Math.round(d.schedule.days / 5)), label: u.weeks },
  ];
  return (
    <dl className="grid grid-cols-2 gap-3 sm:grid-cols-4">
      {stats.map((s) => (
        <div key={s.label} className="rounded-lg border border-line bg-soft px-3 py-2.5">
          <dt className="flex items-center gap-1.5 text-xs text-muted">
            <s.icon className="size-3.5" aria-hidden />
            {s.label}
          </dt>
          <dd className="mt-1 font-semibold tabular-nums">{s.value}</dd>
        </div>
      ))}
    </dl>
  );
}

/** Diagrama de barras de la programación, en SVG (sin JavaScript). */
export function Gantt({ lang, d, compact = false }: { lang: Lang; d: ExampleData; compact?: boolean }) {
  const tasks = compact ? d.schedule.tasks.filter((t) => t.level === 0) : d.schedule.tasks;
  const day = (iso: string) => Date.UTC(+iso.slice(0, 4), +iso.slice(5, 7) - 1, +iso.slice(8, 10)) / 864e5;
  const t0 = day(d.schedule.start);
  const t1 = day(d.schedule.finish) + 1;
  const W = 1000;
  const L = compact ? 300 : 360;
  const rowH = compact ? 30 : 20;
  const top = 26;
  const H = top + tasks.length * rowH + 6;
  const x = (iso: string) => L + ((day(iso) - t0) / (t1 - t0)) * (W - L - 8);
  // una marca al principio de cada mes
  const months: { x: number; label: string }[] = [];
  const s = new Date(d.schedule.start + "T00:00:00Z");
  for (let m = new Date(Date.UTC(s.getUTCFullYear(), s.getUTCMonth() + 1, 1)); m.getTime() / 864e5 < t1; m = new Date(Date.UTC(m.getUTCFullYear(), m.getUTCMonth() + 1, 1))) {
    const iso = m.toISOString().slice(0, 10);
    months.push({ x: x(iso), label: new Intl.DateTimeFormat(lang === "es" ? "es-ES" : "en-GB", { month: "short", timeZone: "UTC" }).format(m) });
  }
  const cut = (t: string, n: number) => (t.length > n ? t.slice(0, n - 1) + "…" : t);
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="h-auto w-full" role="img" aria-label={`${d.name} · ${date(lang, d.schedule.start)} – ${date(lang, d.schedule.finish)}`}>
      <text x={L} y={14} className="fill-muted" fontSize={11}>
        {date(lang, d.schedule.start)}
      </text>
      {months.map((m) => (
        <g key={m.x}>
          <line x1={m.x} x2={m.x} y1={top - 6} y2={H} className="stroke-line" strokeWidth={1} />
          <text x={m.x + 3} y={14} className="fill-muted" fontSize={11}>
            {m.label}
          </text>
        </g>
      ))}
      {tasks.map((t, i) => {
        const y = top + i * rowH;
        const sum = t.level === 0;
        const bx = x(t.start);
        const bw = Math.max(3, x(t.finish) + (W - L - 8) / (t1 - t0) - bx);
        const bh = sum ? (compact ? 14 : 8) : 10;
        const fill = t.critical && !sum ? "#dc2626" : sum ? "var(--color-ink, #111)" : "var(--color-accent, #2563eb)";
        return (
          <g key={t.code}>
            <text x={sum ? 4 : 18} y={y + rowH / 2 + 4} fontSize={compact ? 13 : 11} fontWeight={sum ? 600 : 400} className="fill-ink">
              {cut(`${t.code} ${t.name}`, compact ? 40 : 52)}
            </text>
            <rect x={bx} y={y + (rowH - bh) / 2} width={bw} height={bh} rx={2} fill={fill} opacity={sum ? 0.75 : 0.9} />
          </g>
        );
      })}
    </svg>
  );
}

/** El presupuesto por capítulos, con una barra por su peso. */
function Chapters({ lang, d, u }: { lang: Lang; d: ExampleData; u: ExamplesUi }) {
  const s = u.sections;
  const max = Math.max(...d.budget.chapters.map((c) => c.amount));
  return (
    <table className="w-full text-sm">
      <thead>
        <tr className="border-b border-line text-left text-xs text-muted">
          <th className="py-2 pr-3 font-medium">{s.chapter}</th>
          <th className="hidden py-2 pr-3 font-medium sm:table-cell" />
          <th className="py-2 text-right font-medium">{s.amount}</th>
        </tr>
      </thead>
      <tbody>
        {d.budget.chapters.map((c) => (
          <tr key={c.code} className="border-b border-line/60">
            <td className="py-2 pr-3">
              <span className="font-mono text-xs text-muted">{c.code}</span> {c.name}
              <span className="ml-1 text-xs text-muted">
                · {c.items} {s.items}
              </span>
            </td>
            <td className="hidden w-40 py-2 pr-3 sm:table-cell">
              <div className="h-2 rounded-full bg-soft">
                <div className="h-2 rounded-full bg-accent" style={{ width: `${(100 * c.amount) / max}%` }} />
              </div>
            </td>
            <td className="py-2 text-right tabular-nums">{money(lang, c.amount, d.budget.currency)}</td>
          </tr>
        ))}
      </tbody>
      <tfoot>
        <tr>
          <td className="pt-3 pr-3 font-semibold" colSpan={2}>
            {s.cost}
          </td>
          <td className="pt-3 text-right font-semibold tabular-nums">{money(lang, d.budget.cost, d.budget.currency)}</td>
        </tr>
        <tr>
          <td className="pt-1 pr-3 text-muted" colSpan={2}>
            {s.sale}
          </td>
          <td className="pt-1 text-right text-muted tabular-nums">{money(lang, d.budget.sale, d.budget.currency)}</td>
        </tr>
        <tr>
          <td className="pt-1 pr-3 text-xs text-muted" colSpan={3}>
            {money(lang, d.budget.cost / builtArea(d), d.budget.currency)} {s.perM2}
          </td>
        </tr>
      </tfoot>
    </table>
  );
}

function Rooms({ lang, d, u }: { lang: Lang; d: ExampleData; u: ExamplesUi }) {
  const s = u.sections;
  const groups: [string, [string, number][]][] = [
    [s.ground, d.rooms.ground.map((r) => [String(r[0]), Number(r[1])])],
    [s.upper, d.rooms.upper.map((r) => [String(r[0]), Number(r[1])])],
    [s.outdoor, [[s.porch, d.rooms.porch], [s.terrace, d.rooms.terrace]]],
  ];
  return (
    <div className="grid gap-6 sm:grid-cols-3">
      {groups.map(([g, rows]) => (
        <div key={g}>
          <p className="text-xs font-medium tracking-wide text-muted uppercase">{g}</p>
          <ul className="mt-2 divide-y divide-line/60 text-sm">
            {rows.map(([n, a]) => (
              <li key={n} className="flex justify-between py-1.5">
                <span>{n}</span>
                <span className="tabular-nums text-muted">
                  {num(lang, a)} {s.area}
                </span>
              </li>
            ))}
          </ul>
        </div>
      ))}
    </div>
  );
}

function ButtonLink({ href, children, primary = false, download = false }: { href: string; children: React.ReactNode; primary?: boolean; download?: boolean }) {
  return (
    <a
      href={href}
      download={download || undefined}
      className={
        primary
          ? "inline-flex items-center justify-center gap-2 rounded-md bg-accent px-4 py-2 text-sm font-medium text-on-accent transition-colors hover:bg-accent-strong"
          : "inline-flex items-center justify-center gap-2 rounded-md border border-line bg-soft px-4 py-2 text-sm font-medium text-ink transition-colors hover:border-accent hover:text-accent"
      }
    >
      {children}
    </a>
  );
}

function Section({ id, title, text, children }: { id: string; title: string; text?: string; children: React.ReactNode }) {
  return (
    <section id={id} className="border-t border-line">
      <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6">
        <h2 className="text-2xl font-semibold tracking-tight">{title}</h2>
        {text && <p className="mt-2 max-w-3xl text-muted text-pretty">{text}</p>}
        <div className="mt-6">{children}</div>
      </div>
    </section>
  );
}

/** /ejemplos: la lista de obras. */
export function ExamplesIndex({ lang }: { lang: Lang }) {
  const t = contentOf(lang);
  const u = EXAMPLES_UI[lang];
  return (
    <>
      <SiteHeader lang={lang} t={t} alternates={PATHS.examples} />
      <main className="flex-1">
        <section className="mx-auto max-w-6xl px-4 pt-12 pb-16 sm:px-6">
          <p className="text-sm font-semibold tracking-wide text-accent uppercase">{u.eyebrow}</p>
          <h1 className="mt-2 text-3xl font-semibold tracking-tight sm:text-4xl">{u.title}</h1>
          <p className="mt-4 max-w-3xl text-lg leading-relaxed text-muted text-pretty">{u.lead}</p>
          <div className="mt-10 grid gap-6 md:grid-cols-2">
            {EXAMPLES.map((e) => (
              <ExampleCard key={e.slug} lang={lang} e={e} u={u} />
            ))}
          </div>
        </section>
      </main>
      <SiteFooter lang={lang} t={t} />
    </>
  );
}

function ExampleCard({ lang, e, u }: { lang: Lang; e: Example; u: ExamplesUi }) {
  const d = e.data[lang];
  const href = exampleAlternates(e.slug)[lang];
  return (
    <article className="overflow-hidden rounded-xl border border-line bg-surface shadow-sm">
      <a href={href} className="block bg-soft">
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={exampleFile(e.slug, lang, d.view3d)} alt={d.name} width={1536} height={1024} className="h-auto w-full" />
      </a>
      <div className="p-5">
        <h2 className="text-xl font-semibold tracking-tight">
          <a href={href} className="hover:text-accent">
            {d.name}
          </a>
        </h2>
        <p className="mt-2 text-muted">{e.text[lang].summary}</p>
        <div className="mt-4">
          <Stats lang={lang} d={d} u={u} />
        </div>
        <div className="mt-5 flex flex-wrap gap-2">
          <ButtonLink href={href} primary>
            {u.open}
          </ButtonLink>
          <ButtonLink href={presentationAlternates(e.slug)[lang]}>
            <Presentation className="size-4" aria-hidden />
            {u.presentation}
          </ButtonLink>
          <ButtonLink href={exampleFile(e.slug, lang, d.zip.path)} download>
            <Download className="size-4" aria-hidden />
            .zip · {fileSize(lang, d.zip.size)}
          </ButtonLink>
        </div>
      </div>
    </article>
  );
}

/** /ejemplos/<obra>: la obra entera. */
/** Las partidas medidas en los planos, con sus textos ya hechos para la parte que corre en el navegador. */
function linkedItems(lang: Lang, slug: string, d: ExampleData, u: ExamplesUi): LinkedItem[] {
  const ms: Record<string, string> = u.sections.measures;
  const cur = d.budget.currency;
  return d.links.map((x) => ({
    code: x.code,
    name: x.name,
    chapter: x.chapter,
    unit: x.unit,
    price: money(lang, x.price, cur),
    quantity: num(lang, x.quantity),
    amount: money(lang, x.amount, cur),
    lines: x.lines.map((m) => ({
      comment: m.comment,
      measure: ms[m.measure ?? ""] ?? m.measure ?? "",
      plan: m.plan ?? "",
      objects: m.objects ?? 0,
      partial: num(lang, m.partial),
    })),
    sheets: x.sheets.map((q) => ({ plan: q.plan, src: exampleFile(slug, lang, q.png) })),
  }));
}

export function ExampleDetail({ lang, slug }: { lang: Lang; slug: string }) {
  const e = exampleOf(slug)!;
  const t = contentOf(lang);
  const u = EXAMPLES_UI[lang];
  const s = u.sections;
  const d = e.data[lang];
  const x = e.text[lang];
  const f = (p: string) => exampleFile(slug, lang, p);
  const pdf = d.files.find((q) => q.path.startsWith(d.dirs.planos + "/") && q.path.endsWith(".pdf"))!;
  const dxfOf = (i: number) => d.files.filter((q) => q.path.endsWith(".dxf"))[i];
  const groups = [d.dirs.planos, d.dirs.render, d.dirs.pres, d.dirs.prog, d.dirs.docs];
  return (
    <>
      <SiteHeader lang={lang} t={t} alternates={exampleAlternates(slug)} />
      <main className="flex-1">
        <section className="mx-auto max-w-6xl px-4 pt-10 pb-12 sm:px-6">
          <a href={PATHS.examples[lang]} className="inline-flex items-center gap-1.5 text-sm text-muted transition-colors hover:text-ink">
            <ArrowLeft className="size-4" aria-hidden />
            {u.title}
          </a>
          <div className="mt-6 grid items-start gap-10 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.15fr)]">
            <div>
              <p className="text-sm font-semibold tracking-wide text-accent uppercase">{u.eyebrow}</p>
              <h1 className="mt-2 text-3xl font-semibold tracking-tight text-balance sm:text-4xl">{d.name}</h1>
              <p className="mt-4 text-lg leading-relaxed text-muted text-pretty">{x.intro}</p>
              <ul className="mt-4 flex flex-wrap gap-2">
                {x.facts.map((q) => (
                  <li key={q} className="rounded-full border border-line px-3 py-1 text-sm">
                    {q}
                  </li>
                ))}
              </ul>
              <div className="mt-6 flex flex-wrap gap-2">
                <ButtonLink href={f(d.zip.path)} primary download>
                  <Download className="size-4" aria-hidden />
                  {u.downloadAll} · {fileSize(lang, d.zip.size)}
                </ButtonLink>
                <ButtonLink href={presentationAlternates(slug)[lang]}>
                  <Presentation className="size-4" aria-hidden />
                  {u.presentation}
                </ButtonLink>
                <ButtonLink href={f(d.b30)} download>
                  <FileDown className="size-4" aria-hidden />
                  {u.openB30}
                </ButtonLink>
              </div>
              <p className="mt-5 text-xs leading-relaxed text-muted">{x.source}</p>
            </div>
            <div>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={f(d.view3d)} alt={`${s.view3d} · ${d.name}`} width={1536} height={1024} className="h-auto w-full rounded-xl border border-line shadow-md" />
              <div className="mt-4">
                <Stats lang={lang} d={d} u={u} />
              </div>
            </div>
          </div>
        </section>

        <Section id="planos" title={s.plans} text={s.plansText}>
          <div className="mb-5">
            <ButtonLink href={f(pdf.path)} download>
              <FileDown className="size-4" aria-hidden />
              {s.allPdf} · {fileSize(lang, pdf.size)}
            </ButtonLink>
          </div>
          <div className="grid gap-5 sm:grid-cols-2">
            {d.plans.map((p, i) => (
              <figure key={p.png} className="overflow-hidden rounded-lg border border-line bg-white">
                <a href={f(p.png)}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={f(p.png)} alt={p.name} width={1984} height={1403} loading="lazy" className="h-auto w-full" />
                </a>
                <figcaption className="flex items-center justify-between gap-2 border-t border-line bg-surface px-3 py-2 text-sm">
                  <span>{p.name}</span>
                  <span className="flex gap-3 text-xs">
                    <a href={f(p.png)} download className="text-muted hover:text-accent">
                      PNG
                    </a>
                    {dxfOf(i) && (
                      <a href={f(dxfOf(i).path)} download className="text-muted hover:text-accent">
                        DXF
                      </a>
                    )}
                  </span>
                </figcaption>
              </figure>
            ))}
          </div>
        </Section>

        <Section id="vista-3d" title={s.view3d} text={x.renderNote}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={f(d.view3d)} alt={`${s.view3d} · ${d.name}`} width={1536} height={1024} loading="lazy" className="h-auto w-full max-w-4xl rounded-xl border border-line" />
        </Section>

        <Section id="superficies" title={s.rooms}>
          <Rooms lang={lang} d={d} u={u} />
        </Section>

        <Section id="presupuesto" title={s.budget} text={s.budgetText}>
          <div className="max-w-4xl">
            <Chapters lang={lang} d={d} u={u} />
          </div>
        </Section>

        {d.links.length > 0 && (
          <Section id="enlazado" title={s.linked} text={`${s.linkedText} ${d.links.length} ${s.linkedItems}.`}>
            <ExampleLinks
              items={linkedItems(lang, slug, d, u)}
              first={Math.max(0, d.links.findIndex((q) => q.code === e.featuredItem))}
              l={{ measuredOn: s.measuredOn, objects: s.objects, line: s.line, quantity: s.quantity, price: s.price, amount: s.amount, openSheet: s.openSheet }}
            />
          </Section>
        )}

        <Section
          id="programacion"
          title={s.schedule}
          text={`${s.scheduleText} ${date(lang, d.schedule.start)} – ${date(lang, d.schedule.finish)} · ${d.schedule.days} ${s.workingDays}.`}
        >
          <div className="overflow-x-auto rounded-lg border border-line bg-surface p-3">
            <div className="min-w-[760px]">
              <Gantt lang={lang} d={d} />
            </div>
          </div>
        </Section>

        <Section id="archivos" title={s.files} text={s.filesText}>
          <div className="grid gap-6 md:grid-cols-2">
            {groups.map((g) => (
              <div key={g}>
                <p className="flex items-center gap-1.5 font-mono text-sm font-medium">
                  <Box className="size-4 text-muted" aria-hidden />
                  {g}/
                </p>
                <ul className="mt-2 divide-y divide-line/60 text-sm">
                  {d.files
                    .filter((q) => q.path.startsWith(g + "/"))
                    .map((q) => (
                      <li key={q.path} className="flex justify-between gap-3 py-1.5">
                        <a href={f(q.path)} download className="truncate hover:text-accent">
                          {q.path.slice(g.length + 1)}
                        </a>
                        <span className="shrink-0 text-xs text-muted tabular-nums">{fileSize(lang, q.size)}</span>
                      </li>
                    ))}
                </ul>
              </div>
            ))}
          </div>
        </Section>

        <Section id="como-se-hizo" title={s.how} text={s.howText}>
          <div className="flex flex-wrap gap-2">
            <ButtonLink href={`${SCRIPT_URL}/casa_mediterranea.py`}>{s.script}</ButtonLink>
            <ButtonLink href={`${demoAlternates("cpp_budget")[lang]}#api`}>{s.apiManual}</ButtonLink>
          </div>
        </Section>
      </main>
      <SiteFooter lang={lang} t={t} />
    </>
  );
}

/** Una diapositiva 16:9: en pantalla, una tras otra; al imprimir, una página apaisada cada una. */
function Slide({ n, total, name, children }: { n: number; total: number; name: string; children: React.ReactNode }) {
  return (
    <section className="example-slide relative mx-auto flex aspect-[16/9] w-full max-w-6xl snap-start flex-col overflow-hidden rounded-xl bg-surface shadow-xl ring-1 ring-line">
      <div className="flex min-h-0 flex-1 flex-col p-[4%]">{children}</div>
      <div className="flex items-center justify-between px-[4%] pb-[2%] text-xs text-muted">
        <span>{name} · BIM30</span>
        <span className="font-mono">
          {n} / {total}
        </span>
      </div>
    </section>
  );
}

function SlideTitle({ eyebrow, children }: { eyebrow: string; children: React.ReactNode }) {
  return (
    <div className="mb-[2%]">
      <p className="text-xs font-semibold tracking-wide text-accent uppercase sm:text-sm">{eyebrow}</p>
      <h2 className="mt-1 text-xl font-semibold tracking-tight sm:text-3xl">{children}</h2>
    </div>
  );
}

/** /ejemplos/<obra>/presentacion: la obra en diapositivas. */
export function ExamplePresentation({ lang, slug }: { lang: Lang; slug: string }) {
  const e = exampleOf(slug)!;
  const u = EXAMPLES_UI[lang];
  const s = u.sections;
  const sl = u.slides;
  const d = e.data[lang];
  const x = e.text[lang];
  const f = (p: string) => exampleFile(slug, lang, p);
  const pairs = [0, 2, 4, 6, 8].map((i) => d.plans.slice(i, i + 2));
  const top = d.links.find((q) => q.code === e.featuredItem) ?? d.links[0] ?? null;
  const total = 6 + pairs.length + (top ? 1 : 0);
  let n = 0;
  return (
    <main className="example-deck min-h-screen snap-y snap-mandatory space-y-8 overflow-y-auto bg-canvas px-4 py-8 print:space-y-0 print:p-0">
      <div className="mx-auto flex max-w-6xl items-center justify-between text-sm text-muted print:hidden">
        <a href={exampleAlternates(slug)[lang]} className="inline-flex items-center gap-1.5 hover:text-ink">
          <ArrowLeft className="size-4" aria-hidden />
          {sl.back}
        </a>
        <span className="hidden sm:inline">{sl.print}</span>
      </div>

      <Slide n={++n} total={total} name={d.name}>
        <div className="grid min-h-0 flex-1 items-center gap-[4%] md:grid-cols-[1fr_1.3fr]">
          <div>
            <p className="text-sm font-semibold tracking-wide text-accent uppercase">{u.eyebrow}</p>
            <h1 className="mt-2 text-2xl font-semibold tracking-tight text-balance sm:text-5xl">{d.name}</h1>
            <p className="mt-4 hidden text-muted sm:block">{x.summary}</p>
            <ul className="mt-4 flex flex-wrap gap-2">
              {x.facts.map((q) => (
                <li key={q} className="rounded-full border border-line px-3 py-1 text-xs sm:text-sm">
                  {q}
                </li>
              ))}
            </ul>
          </div>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={f(d.view3d)} alt={d.name} width={1536} height={1024} className="h-auto max-h-full w-full rounded-lg object-contain" />
        </div>
      </Slide>

      <Slide n={++n} total={total} name={d.name}>
        <SlideTitle eyebrow={sl.house}>
          {num(lang, builtArea(d), 0)} m² {u.built}
        </SlideTitle>
        <div className="min-h-0 flex-1 overflow-hidden text-xs sm:text-sm">
          <Rooms lang={lang} d={d} u={u} />
        </div>
        <p className="mt-2 text-xs text-muted">{x.source}</p>
      </Slide>

      {pairs.map((pp, k) => (
        <Slide key={k} n={++n} total={total} name={d.name}>
          <SlideTitle eyebrow={`${sl.plans} · ${2 * k + 1}–${2 * k + pp.length} / ${d.plans.length}`}>{pp.map((p) => p.name).join(" · ")}</SlideTitle>
          <div className="grid min-h-0 flex-1 grid-cols-2 gap-[2%]">
            {pp.map((p) => (
              // eslint-disable-next-line @next/next/no-img-element
              <img key={p.png} src={f(p.png)} alt={p.name} width={1984} height={1403} className="h-auto max-h-full w-full rounded border border-line bg-white object-contain" />
            ))}
          </div>
        </Slide>
      ))}

      <Slide n={++n} total={total} name={d.name}>
        <SlideTitle eyebrow={s.view3d}>{d.name}</SlideTitle>
        <div className="flex min-h-0 flex-1 items-center justify-center">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={f(d.view3d)} alt={d.name} width={1536} height={1024} className="h-auto max-h-full w-auto max-w-full rounded-lg object-contain" />
        </div>
      </Slide>

      <Slide n={++n} total={total} name={d.name}>
        <SlideTitle eyebrow={sl.budget}>{money(lang, d.budget.cost, d.budget.currency)}</SlideTitle>
        <div className="min-h-0 flex-1 overflow-hidden text-xs sm:text-sm [&_td]:py-[0.35%]">
          <Chapters lang={lang} d={d} u={u} />
        </div>
      </Slide>

      {top && (
        <Slide n={++n} total={total} name={d.name}>
          <SlideTitle eyebrow={`${sl.linked} · ${d.links.length} ${s.linkedItems}`}>
            <span className="font-mono text-base text-muted sm:text-xl">{top.code}</span> {top.name}
          </SlideTitle>
          <div className="grid min-h-0 flex-1 gap-[3%] md:grid-cols-[1fr_1.6fr]">
            <div className="min-h-0 overflow-hidden text-xs sm:text-sm">
              <p className="text-muted">
                {num(lang, top.quantity)} {top.unit} × {money(lang, top.price, d.budget.currency)} ={" "}
                <span className="font-semibold text-ink">{money(lang, top.amount, d.budget.currency)}</span>
              </p>
              <ul className="mt-3 space-y-2">
                {top.lines.map((m, i) => (
                  <li key={i} className="rounded-lg border border-line bg-soft px-3 py-2">
                    <span className="flex justify-between gap-2">
                      <span>{m.comment}</span>
                      <span className="tabular-nums">{num(lang, m.partial)}</span>
                    </span>
                    {m.plan && (
                      <span className="text-muted">
                        {m.plan} · {(s.measures as Record<string, string>)[m.measure ?? ""] ?? m.measure} · {m.objects} {s.objects}
                      </span>
                    )}
                  </li>
                ))}
              </ul>
              <p className="mt-3 text-muted">{sl.linkedText}</p>
            </div>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={f(top.sheets[0].png)} alt={`${top.code} · ${top.sheets[0].plan}`} width={1323} height={935} className="h-auto max-h-full w-full rounded border border-line bg-white object-contain" />
          </div>
        </Slide>
      )}

      <Slide n={++n} total={total} name={d.name}>
        <SlideTitle eyebrow={sl.schedule}>
          {date(lang, d.schedule.start)} – {date(lang, d.schedule.finish)} · {d.schedule.days} {s.workingDays}
        </SlideTitle>
        <div className="flex min-h-0 flex-1 items-center">
          <Gantt lang={lang} d={d} compact />
        </div>
      </Slide>

      <Slide n={++n} total={total} name={d.name}>
        <SlideTitle eyebrow={sl.docs}>{sl.made}</SlideTitle>
        <p className="max-w-3xl text-muted sm:text-lg">{sl.madeText}</p>
        <ul className="mt-4 grid gap-2 text-xs sm:grid-cols-2 sm:text-sm">
          {[d.dirs.planos, d.dirs.render, d.dirs.pres, d.dirs.prog, d.dirs.docs].map((g) => (
            <li key={g} className="rounded-lg border border-line bg-soft px-3 py-2">
              <span className="font-mono font-medium">{g}/</span>
              <span className="ml-2 text-muted">
                {d.files
                  .filter((q) => q.path.startsWith(g + "/"))
                  .map((q) => q.path.split(".").pop()!.toUpperCase())
                  .filter((v, i, a) => a.indexOf(v) === i)
                  .join(" · ")}
              </span>
            </li>
          ))}
          <li className="rounded-lg border border-line bg-soft px-3 py-2">
            <span className="font-mono font-medium">{d.b30}</span>
          </li>
        </ul>
        <div className="mt-auto pt-4 print:hidden">
          <ButtonLink href={f(d.zip.path)} primary download>
            <Download className="size-4" aria-hidden />
            {u.downloadAll} · {fileSize(lang, d.zip.size)}
          </ButtonLink>
        </div>
      </Slide>
    </main>
  );
}
