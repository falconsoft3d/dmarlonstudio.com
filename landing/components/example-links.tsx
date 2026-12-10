"use client";

import { useState } from "react";

/** Una partida medida en los planos, ya con sus textos (la página los prepara). */
export type LinkedItem = {
  code: string;
  name: string;
  chapter: string;
  unit: string;
  price: string;
  quantity: string;
  amount: string;
  lines: { comment: string; measure: string; plan: string; objects: number; partial: string }[];
  sheets: { plan: string; src: string }[];
};

type Labels = { measuredOn: string; objects: string; line: string; quantity: string; price: string; amount: string; openSheet: string };

/**
 * El presupuesto enlazado con el CAD: a la izquierda las partidas medidas en
 * los planos; a la derecha la lámina con sus objetos en naranja y sus líneas
 * de medición (plano, medida, objetos y parcial).
 */
export function ExampleLinks({ items, first, l }: { items: LinkedItem[]; first: number; l: Labels }) {
  const [sel, setSel] = useState(first);
  const [sheet, setSheet] = useState(0);
  const it = items[sel];
  const sh = it.sheets[Math.min(sheet, it.sheets.length - 1)];
  return (
    <div className="grid gap-6 lg:grid-cols-[minmax(0,20rem)_minmax(0,1fr)]">
      <ul className="max-h-[36rem] divide-y divide-line/60 overflow-y-auto rounded-lg border border-line bg-surface text-sm" role="listbox" aria-label={l.measuredOn}>
        {items.map((x, i) => (
          <li key={x.code}>
            <button
              type="button"
              role="option"
              aria-selected={i === sel}
              onClick={() => {
                setSel(i);
                setSheet(0);
              }}
              className={`flex w-full items-baseline gap-2 px-3 py-2 text-left transition-colors ${i === sel ? "bg-accent/10 text-ink" : "text-muted hover:bg-soft hover:text-ink"}`}
            >
              <span className="font-mono text-xs">{x.code}</span>
              <span className="flex-1">{x.name}</span>
              <span className="shrink-0 text-xs tabular-nums">{x.amount}</span>
            </button>
          </li>
        ))}
      </ul>

      <div className="min-w-0">
        <p className="text-xs text-muted">
          <span className="font-mono">{it.code}</span> · {it.chapter}
        </p>
        <h3 className="mt-1 text-lg font-semibold">{it.name}</h3>
        <p className="mt-1 text-sm text-muted tabular-nums">
          {l.quantity}: {it.quantity} {it.unit} · {l.price}: {it.price} · {l.amount}: <span className="font-medium text-ink">{it.amount}</span>
        </p>

        {it.sheets.length > 1 && (
          <div className="mt-4 flex flex-wrap gap-2" role="tablist">
            {it.sheets.map((s, i) => (
              <button
                key={s.src}
                type="button"
                role="tab"
                aria-selected={s === sh}
                onClick={() => setSheet(i)}
                className={`rounded-full border px-3 py-1 text-xs transition-colors ${s === sh ? "border-accent bg-accent/10 text-ink" : "border-line text-muted hover:text-ink"}`}
              >
                {s.plan}
              </button>
            ))}
          </div>
        )}
        <figure className="mt-3 overflow-hidden rounded-lg border border-line bg-white">
          <a href={sh.src} target="_blank" rel="noopener">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={sh.src} alt={`${it.code} ${it.name} · ${sh.plan}`} width={1323} height={935} className="h-auto w-full" />
          </a>
          <figcaption className="flex items-center justify-between gap-2 border-t border-line bg-surface px-3 py-2 text-xs text-muted">
            <span>
              {l.measuredOn} {sh.plan}
            </span>
            <a href={sh.src} target="_blank" rel="noopener" className="hover:text-accent">
              {l.openSheet}
            </a>
          </figcaption>
        </figure>

        <table className="mt-4 w-full text-sm">
          <thead>
            <tr className="border-b border-line text-left text-xs text-muted">
              <th className="py-2 pr-3 font-medium">{l.line}</th>
              <th className="hidden py-2 pr-3 font-medium sm:table-cell">{l.measuredOn}</th>
              <th className="py-2 text-right font-medium">{it.unit}</th>
            </tr>
          </thead>
          <tbody>
            {it.lines.map((m, i) => (
              <tr key={i} className="border-b border-line/60 align-top">
                <td className="py-2 pr-3">{m.comment}</td>
                <td className="hidden py-2 pr-3 text-xs text-muted sm:table-cell">
                  {m.plan ? (
                    <>
                      {m.plan} · {m.measure} · {m.objects} {l.objects}
                    </>
                  ) : (
                    "—"
                  )}
                </td>
                <td className="py-2 text-right tabular-nums">{m.partial}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
