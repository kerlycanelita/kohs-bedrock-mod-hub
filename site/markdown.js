/**
 * A mod's words in Markdown, put on the page as elements. They are somebody else's: nothing in them is ever read as a page, a
 * link only goes to https and a picture is only one of the mod's own. What is not understood stays as it was written.
 */
import { make } from './base.js';

const MARKS = /(`+)([\s\S]+?)\1(?!`)|!\[([^\]]*)\]\(\s*<?([^)\s>]+)>?[^)]*\)|\[([^\]]+)\]\(\s*<?([^)\s>]+)>?[^)]*\)|\*\*([\s\S]+?)\*\*|~~([\s\S]+?)~~|\*([^*\s](?:[^*]*[^*\s])?)\*|(?<!\w)_([^_\s](?:[^_]*[^_\s])?)_(?!\w)/;
const OWN = /^[A-Za-z0-9_-][A-Za-z0-9_.-]*$/;

/** Words with their marks: strong, code, links and pictures. */
function inline(text, picture) {
  const out = [];
  while (text) {
    const m = MARKS.exec(text);
    if (!m) { out.push(text); break; }
    if (m.index) out.push(text.slice(0, m.index));
    const [whole, , code, alt, src, words, href, strong, gone, soft, softer] = m;
    if (code !== undefined) out.push(make('code', { textContent: code.trim() }));
    else if (src !== undefined) out.push(OWN.test(src) ? picture(src, alt) : alt);
    else if (href !== undefined) out.push(/^https:\/\//.test(href) ? make('a', { href, target: '_blank', rel: 'noopener nofollow ugc' }, ...inline(words, picture)) : words);
    else if (strong !== undefined) out.push(make('b', {}, ...inline(strong, picture)));
    else if (gone !== undefined) out.push(make('s', {}, ...inline(gone, picture)));
    else out.push(make('em', {}, ...inline(soft ?? softer, picture)));
    text = text.slice(m.index + whole.length);
  }
  return out;
}

const BREAKS = /^(#{1,6}\s|>|```|\s*([-*+]|\d+[.)])\s|\s*([-*_])(\s*\3){2,}\s*$)/;

/** `picture(name, words)` makes the element of one of the mod's pictures. */
export function markdown(text, picture, top = 2) {
  const out = document.createDocumentFragment();
  const lines = text.replace(/\r\n?/g, '\n').split('\n');
  for (let i = 0; i < lines.length; ) {
    const line = lines[i];
    const head = /^(#{1,6})\s+(.*?)\s*#*$/.exec(line);
    if (!line.trim()) i++;
    else if (head) {
      out.append(make(`h${Math.min(6, top + head[1].length - 1)}`, {}, ...inline(head[2], picture)));
      i++;
    } else if (/^\s*([-*_])(\s*\1){2,}\s*$/.test(line)) {
      out.append(make('hr'));
      i++;
    } else if (line.startsWith('```')) {
      const code = [];
      for (i++; i < lines.length && !lines[i].startsWith('```'); i++) code.push(lines[i]);
      i++;
      out.append(make('pre', {}, make('code', { textContent: code.join('\n') })));
    } else if (line.startsWith('>')) {
      const said = [];
      for (; i < lines.length && lines[i].startsWith('>'); i++) said.push(lines[i].replace(/^>\s?/, ''));
      out.append(make('blockquote', {}, markdown(said.join('\n'), picture, top)));
    } else if (/^\s*([-*+]|\d+[.)])\s/.test(line)) {
      const list = make(/^\s*\d/.test(line) ? 'ol' : 'ul');
      for (; i < lines.length && lines[i].trim() && (/^\s*([-*+]|\d+[.)])\s/.test(lines[i]) || /^\s{2,}\S/.test(lines[i])); i++) {
        const item = /^\s*(?:[-*+]|\d+[.)])\s+(?:\[( |x)\]\s+)?(.*)$/i.exec(lines[i]);
        if (item) list.append(make('li', { className: item[1] ? (item[1] === ' ' ? 'todo' : 'done') : '' }, ...inline(item[2], picture)));
        else list.lastElementChild?.append(' ', ...inline(lines[i].trim(), picture));
      }
      out.append(list);
    } else {
      const words = [line.trim()];
      for (i++; i < lines.length && lines[i].trim() && !BREAKS.test(lines[i]); i++) words.push(lines[i].trim());
      out.append(make('p', {}, ...inline(words.join(' '), picture)));
    }
  }
  return out;
}
