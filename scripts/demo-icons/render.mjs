// Los iconos de las demos (scripts/demo-icons/<ejemplo>.png, 1024×1024): un
// cuadrado redondeado con degradado y un símbolo blanco de Lucide (ISC,
// scripts/demo-icons/lucide). build_demos.py los convierte en .icns y .ico.
// Para cambiar uno: editar `demos` y volver a generarlos (hace falta Playwright):
//
//   PLAYWRIGHT_DIR=<carpeta con node_modules/playwright> node scripts/demo-icons/render.mjs [ejemplo ...]
//
// Con ejemplos, solo esos (los demás PNG no se tocan).
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
const here = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(path.join(process.env.PLAYWRIGHT_DIR || here, 'node_modules', 'x.js'));
const { chromium } = require('playwright');
const dir = path.join(here, 'lucide'), out = here;
// seed: [icono de Lucide, color claro, color oscuro]
const demos = {
  agenda: ['calendar-days', '#ff7a59', '#e8433b'],
  calculator: ['calculator', '#7b8794', '#3e4c59'],
  cpp_explorer: ['folder-open', '#5aaef5', '#1c5fc6'],
  cpp_racing: ['flag', '#ff5a4f', '#c3141c'],
  cpp_image_editor: ['palette', '#4aa3ff', '#1d4fd1'],
  cpp_flights: ['plane', '#38bdf8', '#0369a1'],
  cpp_hardware: ['cpu', '#34d399', '#047857'],
  cpp_wifi: ['wifi', '#60a5fa', '#4338ca'],
  cpp_console: ['square-terminal', '#4b5563', '#111827'],
  pascal_malecon: ['flashlight', '#f08a5a', '#5a2a7a'],
  pascal_docker: ['container', '#3b9cff', '#1849b8'],
  pascal_launcher: ['layout-grid', '#a78bfa', '#4c2fc4'],
  cpp_webmon: ['activity', '#34d399', '#047857'],
  cpp_clocks: ['earth', '#38bdf8', '#0e5ba8'],
  cpp_recorder: ['video', '#fb7185', '#be123c'],
  cpp_mywa: ['message-circle-heart', '#4ade80', '#128c4a'],
  cpp_minilang: ['languages', '#818cf8', '#3f3fd1'],
  cpp_pass: ['shield-check', '#60a5fa', '#1e3a8a'],
  cpp_ccusage: ['chart-column', '#f0a07e', '#b4482a'],
  pascal_travel: ['map', '#4fd1c5', '#0b5f6b'],
  cpp_radio: ['radio', '#f472b6', '#6d28d9'],
  cpp_blocks: ['blocks', '#22d3ee', '#7c3aed'],
  cpp_bc3: ['construction', '#fbbf24', '#b45309'],
  cpp_tower: ['tower-control', '#4ade80', '#15803d'],
  cpp_cshbackup: ['hard-drive-download', '#2dd4bf', '#0f5f8a'],
  cpp_capture: ['camera', '#818cf8', '#2563eb'],
  cpp_docsync: ['package', '#4ade80', '#15803d'],
  cpp_budget: ['construction', '#facc15', '#15803d'],
  pascal_opend: ['pen-tool', '#34d399', '#0b7a5c'],
  domino: ['dices', '#3fbf6f', '#17602f'],
  currency: ['coins', '#ffc53d', '#e08e0b'],
  disk_usage: ['hard-drive', '#5ac8fa', '#1f7fd6'],
  file_renamer: ['file-pen-line', '#a78bfa', '#6d3fd6'],
  investor: ['chart-candlestick', '#34d399', '#0f8a5f'],
  mp3_player: ['music', '#ff6b9d', '#d6246e'],
  notepad: ['notebook-pen', '#fcd34d', '#d9a400'],
  pascal_odoo: ['database-backup', '#a2708a', '#5a3a52'],
  pdf_editor: ['file-text', '#ff6b6b', '#c81e1e'],
  pdf20: ['files', '#fb7185', '#7c2d12'],
  port_scanner: ['radar', '#2dd4bf', '#0b7f79'],
  pos: ['shopping-cart', '#60a5fa', '#1d4ed8'],
  train_monitor: ['train-front', '#4b5d7a', '#1c2a44'],
};
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
const only = process.argv.slice(2);
for (const [seed, [icon, a, b]] of Object.entries(demos)) {
  if (only.length && !only.includes(seed)) continue;
  const svg = fs.readFileSync(`${dir}/${icon}.svg`, 'utf8').replace(/<!--.*?-->/, '')
    .replace(/width="24"/, 'width="520"').replace(/height="24"/, 'height="520"')
    .replace(/stroke="currentColor"/, 'stroke="#fff"').replace(/stroke-width="2"/, 'stroke-width="1.7"');
  await page.setContent(`<html><body style="margin:0;background:transparent">
  <div style="position:absolute;left:100px;top:92px;width:824px;height:824px;border-radius:186px;
    background:linear-gradient(160deg, ${a} 0%, ${b} 100%);
    box-shadow:0 18px 30px rgba(0,0,0,.28), inset 0 2px 0 rgba(255,255,255,.35), inset 0 -6px 18px rgba(0,0,0,.12);
    display:flex;align-items:center;justify-content:center;overflow:hidden">
    <div style="position:absolute;inset:0;background:radial-gradient(120% 70% at 30% 0%, rgba(255,255,255,.28), transparent 60%)"></div>
    <div style="filter:drop-shadow(0 10px 14px rgba(0,0,0,.22));display:flex">${svg}</div>
  </div></body></html>`);
  await page.screenshot({ path: `${out}/${seed}.png`, omitBackground: true });
  console.log(seed);
}
await browser.close();
