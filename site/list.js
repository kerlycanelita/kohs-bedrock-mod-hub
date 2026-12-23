/** The first page: every mod approved, to search, to choose by kind and to put in order. */
import { $, TAGS, T, ago, begin, channels, colorOf, count, described, downloads, dye, fileOf, film, filmOf, inTongue, make, mods, releases, ROOT, say, tagged, versionsOf, weight } from './base.js';

const wanted = new URLSearchParams(location.search);
const look = { words: wanted.get('q') ?? '', tag: wanted.get('tag') ?? '', sort: wanted.get('sort') ?? 'new' };
const [list, none, find, sort, kinds] = [$('.list'), $('.none'), $('.find input'), $('.sort select'), $('.kinds')];

/** What is seen of a mod: its picture, or the film of its GIF. */
function sight(m) {
  const gif = m.pictures?.find((p) => p.file.endsWith('.gif') && filmOf(m, p.file));
  if (gif) return film(ROOT + filmOf(m, gif.file), m.page.picture ? undefined : '');
  if (!m.page.picture) return null;
  const img = make('img', { alt: '', loading: 'lazy' });
  say(() => (img.src = ROOT + inTongue(m, m.page.picture)));
  return img;
}

function row(m) {
  const page = `m/${m.folder}/`;
  const [desc, tags, meta, get, name] = [make('p', { className: 'desc' }), make('p', { className: 'tags' }), make('p', { className: 'meta' }), make('a', { className: 'solid' }), make('a', { href: page, textContent: m.name })];
  const by = make('p', { className: 'by' });
  const icon = make('img', { className: 'icon', src: ROOT + (m.page.icon ?? 'site/img/book.png'), width: 128, height: 128, alt: '' });
  const seen = sight(m);
  const li = make('li', {}, icon, make('div', { className: 'what' }, make('h2', {}, name), by, desc, tags), seen && make('div', { className: 'sight' }, seen), make('div', { className: 'get' }, get, meta));
  li.style.setProperty('--own', channels(colorOf(m)));
  li.addEventListener('pointerenter', () => dye(colorOf(m)));
  li.addEventListener('focusin', () => dye(colorOf(m)));
  m.dress = () => {
    by.textContent = T(`by ${m.author}`, `de ${m.author}`);
    desc.textContent = described(m);
    tags.textContent = (m.page.tags ?? []).map(tagged).join('  ·  ');
    get.textContent = T('Download', 'Descargar');
    get.setAttribute('aria-label', `${get.textContent} ${m.name}`);
    get.href = fileOf(m, m.versions);
    const total = m.versions?.reduce((a, v) => a + v.downloads, 0);
    meta.textContent = [`${m.version}, ${weight(m.size)}`, total ? downloads(total) : '', m.page.updated ? T(`updated ${ago(m.page.updated)}`, `actualizado ${ago(m.page.updated)}`) : ''].filter(Boolean).join(' · ');
  };
  say(() => m.dress());
  m.row = li;
}

const total = (m) => (m.versions ?? []).reduce((a, v) => a + v.downloads, 0);
const ORDERS = {
  new: (a, b) => (b.page.updated ?? '').localeCompare(a.page.updated ?? '') || a.name.localeCompare(b.name),
  most: (a, b) => total(b) - total(a) || a.name.localeCompare(b.name),
  name: (a, b) => a.name.localeCompare(b.name),
};

let all = [];
const plain = (t) => t.toLowerCase().normalize('NFD').replace(/\p{M}/gu, '');
function show() {
  const words = plain(look.words).split(/\s+/).filter(Boolean);
  const said = (m) => plain([m.name, m.author, m.description, m.description_es ?? '', ...(m.page.tags ?? []).flatMap((t) => TAGS[t] ?? [t])].join(' '));
  const here = all.filter((m) => (!look.tag || m.page.tags?.includes(look.tag)) && words.every((w) => said(m).includes(w))).sort(ORDERS[look.sort] ?? ORDERS.new);
  list.replaceChildren(...here.map((m) => m.row));
  none.hidden = !!here.length || !all.length;
  none.textContent = T('No mod has that. Try another word, or all the kinds.', 'Ningún mod tiene eso. Prueba otra palabra, o todas las clases.');
  for (const b of kinds.children) b.setAttribute('aria-pressed', String(b.dataset.tag === look.tag));
  const at = new URLSearchParams();
  if (look.words) at.set('q', look.words);
  if (look.tag) at.set('tag', look.tag);
  if (look.sort !== 'new') at.set('sort', look.sort);
  history.replaceState(null, '', `${location.pathname}${at.size ? `?${at}` : ''}${location.hash}`);
}

begin();
find.value = look.words;
find.addEventListener('input', () => { look.words = find.value.trim(); show(); });
sort.value = ORDERS[look.sort] ? look.sort : 'new';
sort.addEventListener('change', () => { look.sort = sort.value; show(); });
kinds.addEventListener('click', (e) => { if (e.target.dataset.tag !== undefined) { look.tag = e.target.dataset.tag; show(); } });

try {
  all = await mods;
  all.forEach(row);
  const used = Object.keys(TAGS).filter((t) => all.some((m) => m.page.tags?.includes(t)));
  if (!used.includes(look.tag)) look.tag = '';
  for (const t of ['', ...used]) {
    const b = make('button', { type: 'button' });
    b.dataset.tag = t;
    say(() => (b.textContent = t ? tagged(t) : T('All', 'Todos')));
    kinds.append(b);
  }
  show();
  const said = $('.many');
  say(() => (said.textContent = all.length === 1 ? T('1 mod', '1 mod') : T(`${count(all.length)} mods`, `${count(all.length)} mods`)));
  releases().then((r) => { all.forEach((m) => { m.versions = versionsOf(r, m); m.dress(); }); show(); }).catch(() => {});
} catch {
  say(() => (none.textContent = T('The list did not load. Try again in a moment.', 'La lista no cargó. Prueba otra vez en un momento.')));
  none.hidden = false;
}
