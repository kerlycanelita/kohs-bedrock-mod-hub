/** What the site's pages share: the words in two languages, the bar, the list of mods, and what GitHub says of them. */
import { geode, tint } from './geode.js';

export const $ = (s, r = document) => r.querySelector(s);
export const $$ = (s, r = document) => [...r.querySelectorAll(s)];
export const make = (tag, props = {}, ...kids) => {
  const e = Object.assign(document.createElement(tag), props);
  e.append(...kids.filter((k) => k !== null && k !== undefined));
  return e;
};
export const still = matchMedia('(prefers-reduced-motion: reduce)');
/** Where the site begins, whatever page this is. */
export const ROOT = new URL('../', import.meta.url).href;
export const REPO = 'kerlycanelita/kohs-bedrock-mod-hub';

// ---------------------------------------------------------------------------------------------- the words

/** English is what everyone gets, and what the pages are written in; these are the same words for who asks for Spanish. */
const ES = {
  'title.list': 'Mods · KoHs Bedrock',
  skip: 'Saltar al contenido', menu: 'Menú', mods: 'Mods', make: 'Haz uno', client: 'El cliente', donate: 'Donar', lang: 'English', get: 'Descargar el cliente',
  lead: 'Para <a href="https://kerlycanelita.github.io/kohs-bedrock/">KoHs Bedrock</a>, el cliente para Minecraft Bedrock. Un archivo pequeño cada uno: cambian lo que ves y oyes, nunca lo que haces.',
  find: 'Buscar', sort: 'Ordenar', 'sort.new': 'Los últimos', 'sort.most': 'Los más descargados', 'sort.name': 'Por nombre', tags: 'Clases',
  install: 'Cómo se instala',
  i1: 'Descárgalo.', i2: 'En el launcher, abre <b>Mods</b> y pulsa <b>CARPETA DE MODS</b>. Suelta el archivo en esa carpeta.', i3: 'Enciéndelo ahí, o en el juego: pulsa <b>K</b> y luego <b>MODS</b>. No hace falta reiniciar.',
  need: 'Necesitas <a href="https://kerlycanelita.github.io/kohs-bedrock/#install">KoHs Bedrock</a> y Minecraft 26.70 o 26.60 en Windows.',
  newer: 'Cuando un mod tuyo tiene una versión nueva, su tarjeta en el menú K dice <b>ACTUALIZAR</b>.',
  'make.say': 'Escríbelo con la API, en Rhai o en Luau, pruébalo en tu juego y mándalo. Zyme lee cada uno antes de ponerlo; cuando lo aprueba, sale aquí solo.',
  'make.fair': 'Ningún mod juega por ti: la API no tiene forma de apuntar, pulsar, moverse ni colocar.', api: 'La API', send: 'Cómo mandarlo',
  beta: 'Esto es una beta', 'beta.say': 'Esta web funciona en un alojamiento gratuito, con lo que eso permite. Lo que donen los jugadores pagará una infraestructura mucho mejor.',
  legal: 'No es un producto oficial de Minecraft. No está aprobado por Mojang ni Microsoft, ni asociado a ellos. Las imágenes de los objetos son de Mojang. Cada mod es de su autor.',
  back: 'Todos los mods', about: 'Qué es', changes: 'Qué cambió', versions: 'Versiones', details: 'Detalles', maker: 'Quién lo hizo',
};
const keep = (() => { try { return localStorage; } catch { return null; } })();
const asked = new URLSearchParams(location.search).get('lang');
if (asked === 'es' || asked === 'en') keep?.setItem('lang', asked);
export let lang = (asked ?? keep?.getItem('lang')) === 'es' ? 'es' : 'en';

const english = new Map();
const told = new Set();
/** Runs now and every time the language changes. */
export const say = (f) => (told.add(f), f());
export const T = (en, es) => (lang === 'es' ? es : en);
export function dress() {
  document.documentElement.lang = lang;
  for (const e of $$('[data-t]')) {
    if (!english.has(e)) english.set(e, e.innerHTML);
    const words = lang === 'es' ? (ES[e.dataset.t] ?? english.get(e)) : english.get(e);
    if (e.innerHTML !== words) e.innerHTML = words;
  }
  for (const e of $$('[data-t-label]')) {
    e.dataset.en ??= e.getAttribute('aria-label') ?? '';
    e.setAttribute('aria-label', T(e.dataset.en, ES[e.dataset.tLabel] ?? e.dataset.en));
  }
  const title = document.documentElement.dataset.title;
  if (title) (dress.title ??= document.title), (document.title = T(dress.title, ES[title]));
  told.forEach((f) => f());
}

export const count = (n) => n.toLocaleString(lang === 'es' ? 'es' : 'en');
export const weight = (n) => (n < 100_000 ? `${Math.max(1, Math.round(n / 1024))} KB` : `${(n / 1_048_576).toLocaleString(lang === 'es' ? 'es' : 'en', { maximumFractionDigits: 1 })} MB`);
export const downloads = (n) => (n === 1 ? T('1 download', '1 descarga') : T(`${count(n)} downloads`, `${count(n)} descargas`));
export function ago(date) {
  const days = Math.max(0, Math.floor((Date.now() - new Date(date.length === 10 ? `${date}T12:00` : date)) / 86_400_000));
  if (days < 1) return T('today', 'hoy');
  const say = new Intl.RelativeTimeFormat(lang, { numeric: 'auto' });
  return days < 30 ? say.format(-days, 'day') : days < 365 ? say.format(-Math.round(days / 30), 'month') : say.format(-Math.round(days / 365), 'year');
}
export const day = (date) => new Date(date.length === 10 ? `${date}T12:00` : date).toLocaleDateString(lang === 'es' ? 'es' : 'en', { day: 'numeric', month: 'short', year: 'numeric' });

export const TAGS = {
  crystals: ['Crystals', 'Cristales'], combat: ['Combat', 'Combate'], inventory: ['Inventory', 'Inventario'], hud: ['HUD', 'HUD'],
  effects: ['Effects', 'Efectos'], sound: ['Sound', 'Sonido'], utility: ['Utility', 'Utilidad'], example: ['Example', 'Ejemplo'],
};
export const tagged = (t) => T(...(TAGS[t] ?? [t, t]));

// ---------------------------------------------------------------------------------------------- one colour at a time

const parts = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
const mixed = (hex, to, k) => `#${parts(hex).map((v, i) => Math.round(v + (to[i] - v) * k).toString(16).padStart(2, '0')).join('')}`;
export const colorOf = (mod) => (/^#[0-9a-f]{6}$/i.test(mod?.page?.color ?? '') ? mod.page.color : '#b056ff');
export const channels = (hex) => parts(hex).join(' ');
/** The page takes a colour: the light in the stone, and what is lit. */
export function dye(hex) {
  tint(hex, mixed(hex, [0, 0, 0], 0.45));
  document.documentElement.style.setProperty('--acc', channels(hex));
  document.documentElement.style.setProperty('--glow', mixed(hex, [255, 255, 255], 0.42));
}

// ---------------------------------------------------------------------------------------------- the mods

/** The list the client reads too: only what was approved into the repository is in it. */
export const mods = fetch(`${ROOT}index.json`, { cache: 'no-cache' })
  .then((r) => { if (!r.ok) throw new Error(String(r.status)); return r.json(); })
  .then((j) => j.mods.map((m) => ({ ...m, folder: m.source.replace(/^mods\//, ''), page: m.page ?? {} })));
export const described = (m) => (lang === 'es' && m.description_es) || m.description;
/** A picture of the notes, in the language spoken when there is one: page.es.png beside page.png. */
export function inTongue(m, path) {
  const es = path.replace(/\.(\w+)$/, '.es.$1');
  return lang === 'es' && m.pictures?.some((p) => p.file === es) ? es : path;
}
export const filmOf = (m, gif) => m.page.films?.find((f) => f === gif.replace(/\.gif$/, '.mp4'));

/** A film with no sound, that plays while it is looked at. */
export function film(src, poster) {
  const v = make('video', { src, muted: true, loop: true, playsInline: true, preload: 'none', controls: still.matches });
  if (poster) v.poster = poster;
  if (!still.matches) new IntersectionObserver((e) => (e.at(-1).isIntersecting ? v.play().catch(() => (v.controls = true)) : v.pause()), { threshold: 0.35 }).observe(v);
  return v;
}

/** What GitHub says, kept for a while: it answers sixty questions an hour to each home. `trim` leaves what is used of it. */
async function github(path, minutes, trim) {
  const name = `mods-${path}`;
  try {
    const kept = JSON.parse(keep.getItem(name));
    if (kept && Date.now() - kept.at < minutes * 60_000) return kept.said;
  } catch { /* nothing kept */ }
  const r = await fetch(`https://api.github.com/${path}`, { headers: { accept: 'application/vnd.github+json' } });
  if (!r.ok) throw new Error(`GitHub: ${r.status}`);
  const said = trim(await r.json());
  try { keep.setItem(name, JSON.stringify({ at: Date.now(), said })); } catch { /* no room */ }
  return said;
}

/** Each version of each mod is a release of the repository, and GitHub counts its downloads: `<folder>-<version>`. */
export const releases = () => github(`repos/${REPO}/releases?per_page=100`, 10, (all) => all.filter((r) => !r.draft).map((r) => ({ tag: r.tag_name, at: r.published_at, files: r.assets.map((a) => ({ name: a.name, url: a.browser_download_url, size: a.size, downloads: a.download_count })) })));
export function versionsOf(all, m) {
  return all.filter((r) => r.tag.startsWith(`${m.folder}-`)).flatMap((r) => r.files.filter((f) => f.name === `${m.folder}.kohsmod` && f.url.startsWith(`https://github.com/${REPO}/`)).map((f) => ({ ...f, version: r.tag.slice(m.folder.length + 1), at: r.at })));
}
/** Where a mod's file comes from: its release, which counts it, or the repository's own copy while there is none. */
export const fileOf = (m, versions = []) => versions.find((v) => v.version === m.version)?.url ?? ROOT + m.file;

/** Who made it, as their GitHub profile says it. */
export const maker = async (login) => {
  const [who, links] = await Promise.all([
    github(`users/${login}`, 60, ({ login, name, bio, blog, avatar_url, html_url }) => ({ login, name, bio, blog, avatar_url, html_url })),
    github(`users/${login}/social_accounts`, 60, (all) => all.map(({ url }) => url)).catch(() => []),
  ]);
  return { ...who, links };
};

// ---------------------------------------------------------------------------------------------- the bar and the rest

export function begin() {
  geode($('#geode'));
  const root = document.documentElement;
  const [bar, menu, places] = [$('.bar'), $('.menu'), $('#places')];
  const fold = (open) => (menu.setAttribute('aria-expanded', open), bar.classList.toggle('open', open), root.classList.toggle('still', open));
  menu.addEventListener('click', () => fold(menu.getAttribute('aria-expanded') !== 'true'));
  places.addEventListener('click', (e) => e.target.closest('a') && fold(false));
  addEventListener('keydown', (e) => e.key === 'Escape' && bar.classList.contains('open') && (fold(false), menu.focus()));
  matchMedia('(min-width: 1001px)').addEventListener('change', () => fold(false));
  $('.lang').addEventListener('click', () => {
    lang = lang === 'es' ? 'en' : 'es';
    keep?.setItem('lang', lang);
    dress();
  });
  const down = () => root.classList.toggle('down', scrollY > 24);
  addEventListener('scroll', down, { passive: true });
  down();
  for (const b of $$('.copy')) {
    const said = $('.copied', b.closest('section'));
    b.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(b.dataset.copy);
        said.textContent = T('Copied: paste it in PayPal, under Send.', 'Copiado: pégalo en PayPal, en «Enviar».');
      } catch {
        said.textContent = b.dataset.copy;
      }
    });
  }
  dress();
  root.classList.add('ready');
}
