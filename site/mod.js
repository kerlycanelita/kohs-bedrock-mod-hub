/** A mod's own page: what it is, what changed, its versions, how to put it in and who made it. */
import { $, $$, T, ago, begin, colorOf, count, day, described, downloads, dye, fileOf, film, filmOf, inTongue, make, maker, mods, releases, REPO, ROOT, say, tagged, versionsOf, weight } from './base.js';
import { markdown } from './markdown.js';

const folder = document.documentElement.dataset.mod;
dye(document.documentElement.dataset.color);
begin();

// ---------------------------------------------------------------------------------------------- the tabs

const tabs = $$('[role=tab]');
function open(id, move) {
  for (const t of tabs) {
    const on = t.getAttribute('aria-controls') === id;
    t.setAttribute('aria-selected', String(on));
    t.tabIndex = on ? 0 : -1;
    $(`#${t.getAttribute('aria-controls')}`).hidden = !on;
    if (on && move) t.focus();
  }
}
for (const t of tabs) t.addEventListener('click', () => { open(t.getAttribute('aria-controls')); history.replaceState(null, '', `#${t.getAttribute('aria-controls')}`); });
$('[role=tablist]').addEventListener('keydown', (e) => {
  const step = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
  if (step) open(tabs[(tabs.findIndex((t) => t.tabIndex === 0) + step + tabs.length) % tabs.length].getAttribute('aria-controls'), true);
});
open(['changes', 'versions'].includes(location.hash.slice(1)) ? location.hash.slice(1) : 'about');

// ---------------------------------------------------------------------------------------------- the mod

const put = (dl, name, value) => value && dl.append(make('dt', { textContent: name }), make('dd', {}, value));
const out = (href, words) => make('a', { href, target: '_blank', rel: 'noopener nofollow ugc', textContent: words });

/** The name of the place a link goes to. */
const PLACES = { 'discord.gg': 'Discord', 'discord.com': 'Discord', 'youtube.com': 'YouTube', 'youtu.be': 'YouTube', 'x.com': 'X', 'twitter.com': 'X', 'instagram.com': 'Instagram', 'tiktok.com': 'TikTok', 'twitch.tv': 'Twitch', 'modrinth.com': 'Modrinth', 'curseforge.com': 'CurseForge', 'buymeacoffee.com': 'Buy Me a Coffee', 'ko-fi.com': 'Ko-fi', 'patreon.com': 'Patreon', 'paypal.me': 'PayPal', 'reddit.com': 'Reddit', 'facebook.com': 'Facebook', 'linkedin.com': 'LinkedIn', 'bsky.app': 'Bluesky' };
function goes(url) {
  try {
    const u = new URL(/^https?:\/\//i.test(url) ? url : `https://${url}`);
    if (!/^https?:$/.test(u.protocol) || u.username || u.password) return null;
    const host = u.hostname.replace(/^www\./, '');
    return [u.href, PLACES[host] ?? PLACES[host.split('.').slice(-2).join('.')] ?? host];
  } catch {
    return null;
  }
}

try {
  const m = (await mods).find((m) => m.folder === folder);
  if (!m) throw new Error('gone');
  dye(colorOf(m));
  let versions = [];
  const get = $('.head .solid');
  const [size, tags, facts] = [$('.head small'), $('.head .tags'), $('.facts dl')];
  $('.head .icon').src = ROOT + (m.page.icon ?? 'site/img/book.png');

  // A picture of the mod's: a GIF's film when it has one, and each at its own size, so that nothing jumps as they come.
  const picture = (name, words) => {
    const file = inTongue(m, `changes/${folder}/${name}`);
    const own = m.pictures?.find((p) => p.file === file);
    const reel = filmOf(m, file);
    const e = reel ? film(ROOT + reel) : make('img', { src: ROOT + file, alt: words, loading: 'lazy' });
    if (own) (e.width = own.width), (e.height = own.height);
    if (reel) e.setAttribute('aria-label', words);
    return e;
  };
  const read = async (path) => { const r = await fetch(ROOT + path, { cache: 'no-cache' }); if (!r.ok) throw new Error(path); return r.text(); };

  const about = async () => {
    const at = m.page.about && (m.page.about[T('en', 'es')] ?? m.page.about.en);
    const text = at ? await read(at) : described(m);
    $('#about .words').replaceChildren(markdown(text, picture));
  };
  const changes = async () => {
    const at = m.notes && (m.notes[T('en', 'es')] ?? m.notes.en);
    if (!at) return;
    // Its first heading is the mod's name, which is over it already.
    $('#changes .words').replaceChildren(markdown((await read(at.file)).replace(/^\uFEFF?\s*#\s.*\n/, ''), picture));
  };
  const options = async () => {
    const all = JSON.parse(await read(`${m.source}/manifest.json`)).options ?? [];
    const word = (v) => (typeof v === 'string' ? v : v?.[T('en', 'es')] ?? v?.en ?? '');
    const range = (o) => (o.choices ? (Array.isArray(o.choices) ? o.choices : (o.choices[T('en', 'es')] ?? o.choices.en ?? [])).map(word).join(', ') : o.min !== undefined ? T(`from ${o.min} to ${o.max}`, `de ${o.min} a ${o.max}`) : o.type === 'color' ? T('any colour', 'cualquier color') : o.type === 'toggle' ? T('on or off', 'sí o no') : '');
    $('.options').hidden = !all.length;
    $('.options h2').textContent = T('What you can change', 'Lo que puedes cambiar');
    $('.options dl').replaceChildren(...all.flatMap((o) => [make('dt', { textContent: word(o.name) || o.id }), make('dd', { textContent: word(o.hint) || range(o) })]));
  };
  const table = () => {
    const rows = versions.length ? versions : [{ version: m.version, at: m.page.updated, size: m.size, url: ROOT + m.file }];
    $('#versions .words').replaceChildren(make('div', { className: 'wide' }, make('table', {}, make('thead', {}, make('tr', {}, ...[T('Version', 'Versión'), T('Published', 'Publicada'), T('Size', 'Tamaño'), T('Downloads', 'Descargas'), ''].map((h) => make('th', { scope: 'col', textContent: h })))), make('tbody', {}, ...rows.map((v) => {
      const a = make('a', { href: v.url, textContent: T('Download', 'Descargar') });
      a.setAttribute('aria-label', `${a.textContent} ${m.name} ${v.version}`);
      return make('tr', {}, make('td', { textContent: v.version }), make('td', { textContent: v.at ? day(v.at) : '' }), make('td', { textContent: weight(v.size) }), make('td', { textContent: v.downloads === undefined ? '' : count(v.downloads) }), make('td', {}, a));
    })))));
  };
  const head = () => {
    const total = versions.reduce((a, v) => a + v.downloads, 0);
    $('.head .by').textContent = T(`by ${m.author}`, `de ${m.author}`);
    $('.head .desc').textContent = described(m);
    tags.textContent = (m.page.tags ?? []).map(tagged).join('  ·  ');
    get.textContent = T('Download', 'Descargar');
    get.href = fileOf(m, versions);
    size.textContent = [m.version, weight(m.size), total ? downloads(total) : ''].filter(Boolean).join(' · ');
    facts.replaceChildren();
    if (m.minecraft?.length) put(facts, 'Minecraft', `${m.minecraft.join(T(' and ', ' y '))}, Windows`);
    if (m.needs?.client) put(facts, 'KoHs Bedrock', T(`${m.needs.client} or newer`, `${m.needs.client} o más nuevo`));
    put(facts, T('Written in', 'Escrito en'), `${m.page.script ?? 'Rhai'}, API ${m.api}`);
    if (m.page.updated) put(facts, T('Updated', 'Actualizado'), `${day(m.page.updated)} (${ago(m.page.updated)})`);
    put(facts, T('Its code', 'Su código'), out(`https://github.com/${REPO}/tree/main/${m.source}`, 'GitHub'));
    // What else its maker leads to, by the names `tools/pages.py` takes.
    const more = { website: T('Website', 'Web'), discord: 'Discord', youtube: 'YouTube', tiktok: 'TikTok', modrinth: 'Modrinth', donate: T('Donate', 'Donar') };
    for (const [key, name] of Object.entries(more)) if (/^https:\/\//.test(m.links?.[key] ?? '')) put(facts, name, out(m.links[key], new URL(m.links[key]).host));
    put(facts, T('Something fails?', '¿Algo falla?'), out('https://discord.gg/9t2VxEF7UU', T('Tell it on Discord', 'Cuéntalo en Discord')));
    put(facts, 'SHA-256', make('code', { textContent: m.sha256 }));
  };
  say(() => { head(); table(); Promise.all([about(), changes(), options()]).catch(() => {}); });
  releases().then((r) => { versions = versionsOf(r, m); head(); table(); }).catch(() => {});

  // Who made it: their own words and links, as GitHub has them.
  const card = $('.maker');
  const person = m.page.github;
  const bare = () => $('.who', card).replaceChildren(make('div', {}, make('b', { textContent: m.author })));
  bare();
  if (person) {
    maker(person).then((who) => {
      const links = [[who.html_url, 'GitHub'], ...[...who.links, who.blog].filter(Boolean).map(goes)].filter(Boolean);
      const seen = new Set();
      const face = /^https:\/\/avatars\.githubusercontent\.com\//.test(who.avatar_url ?? '') ? make('img', { src: `${who.avatar_url}${who.avatar_url.includes('?') ? '&' : '?'}s=144`, width: 72, height: 72, alt: '' }) : null;
      $('.who', card).replaceChildren(...[face, make('div', {}, make('b', { textContent: who.name || who.login }), make('small', { textContent: `@${who.login}` }))].filter(Boolean));
      $('.bio', card).textContent = who.bio ?? '';
      $('.links', card).replaceChildren(...links.filter(([url]) => !seen.has(url) && seen.add(url)).slice(0, 8).map(([url, name]) => out(url, name)));
      say(() => ($('.from', card).textContent = T('Information provided by GitHub.', 'Información proporcionada por GitHub.')));
    }).catch(() => $('.links', card).replaceChildren(out(`https://github.com/${person}`, 'GitHub')));
  }
} catch {
  say(() => ($('#about .words').textContent = T('This mod did not load. Try again in a moment.', 'Este mod no cargó. Prueba otra vez en un momento.')));
}
