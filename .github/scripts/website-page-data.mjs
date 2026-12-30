// Writes the built site's pages as data, so the iPhone app can draw them natively: each page's title, introduction,
// "In plain English" box, headings, text, tables and charts, in the page's own order and words.
//
//   node scripts/page-data.mjs                  every page, from out/ into out/data/pages/
//   node scripts/page-data.mjs --print reserves  one page, in short, for a person to read
//
// It reads the HTML that Next.js wrote, which React keeps well formed, so a small parser is enough. What only works in a
// browser (a calculator's boxes, a map, a filter) is left out, and the page says so with `interactive`.
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'

const BASE = '/Riverhead-NY-Budget-Web-App'

// ---- Reading the HTML

const VOID = new Set(['area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'source', 'track', 'wbr'])
const NAMED = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' ' }
const decode = (s) => s.replace(/&(?:#x([0-9a-f]+)|#(\d+)|([a-z]+));/gi, (all, hex, dec, name) => (hex ? String.fromCodePoint(parseInt(hex, 16)) : dec ? String.fromCodePoint(+dec) : NAMED[name.toLowerCase()] ?? all))

export function parse(html) {
  const root = { tag: '#root', attrs: {}, kids: [] }
  const open = [root]
  const token = /<!--[\s\S]*?-->|<![^>]*>|<(script|style)\b[^>]*>[\s\S]*?<\/\1>|<\/([a-z][\w:-]*)\s*>|<([a-z][\w:-]*)((?:\s+[^\s=>/]+(?:="[^"]*")?)*)\s*(\/?)>|[^<]+/gi
  for (const [text, raw, close, tag, attrs, self] of html.matchAll(token)) {
    if (raw || text.startsWith('<!')) continue
    if (close) {
      const at = open.findLastIndex((n) => n.tag === close.toLowerCase())
      if (at > 0) open.length = at
    } else if (tag) {
      const node = { tag: tag.toLowerCase(), attrs: {}, kids: [], parent: open.at(-1) }
      for (const [, name, value] of attrs.matchAll(/([^\s=>/]+)(?:="([^"]*)")?/g)) node.attrs[name.toLowerCase()] = decode(value ?? '')
      node.parent.kids.push(node)
      if (!self && !VOID.has(node.tag)) open.push(node)
    } else {
      open.at(-1).kids.push({ tag: '#text', text: decode(text), attrs: {}, kids: [], parent: open.at(-1) })
    }
  }
  return root
}

const props = (text) => Object.fromEntries(text.split(';').filter((p) => p.includes(':')).map((p) => [p.slice(0, p.indexOf(':')).trim(), p.slice(p.indexOf(':') + 1).trim()]))
// What the style sheet says of a class on its own. Rules for narrower or wider screens, and for one element inside another, are passed over.
const SHEET = {}
for (const [, selectors, body] of readFileSync(new URL('../app/site.css', import.meta.url), 'utf8').replace(/\/\*[\s\S]*?\*\//g, '').replace(/@[^{;]+\{(?:[^{}]*\{[^{}]*\})*[^{}]*\}/g, '').matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
  for (const selector of selectors.split(',')) if (/^\.[\w-]+$/.test(selector.trim())) Object.assign((SHEET[selector.trim().slice(1)] ??= {}), props(body))
}
const styleOf = (n) => (n.style ??= Object.assign({}, ...[...classes(n)].map((c) => SHEET[c] ?? {}), props(n.attrs.style ?? '')))
const classes = (n) => (n.classes ??= new Set((n.attrs.class ?? '').split(/\s+/).filter(Boolean)))
const has = (n, name) => classes(n).has(name)
const find = (n, test) => { for (const k of n.kids) { if (test(k)) return k; const f = find(k, test); if (f) return f } return null }
const all = (n, test, found = []) => { for (const k of n.kids) { if (test(k)) found.push(k); all(k, test, found) } return found }
const byClass = (n, name) => find(n, (k) => has(k, name))
const byTag = (n, tag) => find(n, (k) => k.tag === tag)
const percent = (v) => (v == null ? null : +parseFloat(v).toFixed(2))
const px = (n) => { const m = /^([\d.]+)(px|rem|em)?$/.exec(styleOf(n)['font-size'] ?? ''); return m ? +m[1] * (m[2] && m[2] !== 'px' ? 16 : 1) : null }
const weight = (n) => +(styleOf(n)['font-weight'] ?? 0) || 0

/** What a reader on a phone does not see. */
const isHidden = (n) => {
  if (n.tag === 'svg' || n.tag === 'script' || n.tag === 'style' || 'hidden' in n.attrs || n.attrs['aria-hidden'] === 'true') return true
  if (has(n, 'rbl-sr-only') || has(n, 'rbl-narrow-hide') || has(n, 'rbl-on-this-page') || has(n, 'rbl-tip')) return true
  const s = styleOf(n)
  return s.display === 'none' || (s.position === 'absolute' && s.width === '1px')
}
const CONTROLS = new Set(['input', 'select', 'textarea', 'button', 'option'])

/** A colour token's name: "series-blue" from "var(--rbl-series-blue)". */
const colour = (v) => /var\(--rbl-([\w-]+)\)/.exec(v ?? '')?.[1] ?? (/^#[0-9a-f]{6}$/i.test(v ?? '') ? v : undefined)

// ---- Words

const INLINE = new Set(['#text', 'a', 'abbr', 'b', 'bdi', 'br', 'cite', 'code', 'em', 'i', 'mark', 'q', 's', 'small', 'span', 'strong', 'sub', 'sup', 'time', 'u', 'var', 'wbr', 'label'])
const isInline = (n) => INLINE.has(n.tag) && !/^(block|flex|grid|table|list-item)/.test(styleOf(n).display ?? '') && n.kids.every((k) => isHidden(k) || isInline(k))
const visible = (n) => n.kids.filter((k) => !isHidden(k) && (k.tag !== '#text' || k.text.trim()))

function link(href) {
  if (!href || href.startsWith('#')) return undefined
  if (href.startsWith(`${BASE}/`)) return href.slice(BASE.length)
  return /^(https?:|mailto:|tel:)/.test(href) ? href : undefined
}

/** The words in a node, as runs that share a look: { t, b, i, href }. */
function runs(nodes, look = {}, out = []) {
  let before = null
  for (const n of nodes) {
    // Two boxes side by side: the space between them is in the style sheet.
    if (before && n.tag !== '#text' && !/^su[bp]$/.test(n.tag) && !isHidden(n)) {
      const next = plainTextOf(n)
      if (before.tag !== '#text' ? !/^\s*[),.;:!?’”%]/.test(next) : /[\w%)]$/.test(before.text) && /^[\w$+−]/.test(next)) out.push({ t: ' ', ...look })
    }
    if (!isHidden(n)) before = n
    if (n.tag === '#text') { out.push({ t: n.text.replace(/\s+/g, ' '), ...look }); continue }
    if (n.tag === 'br') { out.push({ t: '\n', ...look }); continue }
    if (isHidden(n) || (CONTROLS.has(n.tag) && !look.controls)) continue
    const next = { ...look }
    if (n.tag === 'strong' || n.tag === 'b' || (n.tag !== 'a' && weight(n) >= 700)) next.b = true
    if (n.tag === 'em' || n.tag === 'i' || styleOf(n)['font-style'] === 'italic') next.i = true
    if (n.tag === 'a') next.href = link(n.attrs.href)
    // A line of its own, or a box in a row of boxes, has space around it that its HTML does not.
    const gap = !isInline(n) ? '\n' : /^inline-(block|flex|grid)/.test(styleOf(n).display ?? '') || styleOf(n)['margin-left'] ? ' ' : ''
    if (gap) out.push({ t: gap, ...look })
    if (n.tag === 'q') out.push({ t: '“', ...next })
    runs(parts(n), next, out)
    if (n.tag === 'q') out.push({ t: '”', ...next })
    if (gap) out.push({ t: gap, ...look })
  }
  return out
}

const plainTextOf = (n) => (n.tag === '#text' ? n.text : n.kids.map(plainTextOf).join(''))

/** A row of boxes, and its parts with a dot between them, since the space between two boxes is not in the HTML. */
const isRow = (n) => /^(inline-)?(flex|grid)/.test(styleOf(n).display ?? '') && visible(n).length > 1
const parts = (n) => (isRow(n) ? spaced(n) : n.kids)
const textNode = (text) => ({ tag: '#text', text, attrs: {}, kids: [] })
function spaced(n) {
  const kids = visible(n), out = []
  kids.forEach((k, i) => {
    const before = i && flat(plainText([kids[i - 1]])).trim(), after = flat(plainText([k])).trim()
    if (before && after) out.push(textNode(/[,:;.(–—→·|]$/.test(before) || /^[),.;:·(–—|]/.test(after) || before.length < 3 ? ' ' : ' · '))
    out.push(k)
  })
  return out
}

/** Text as the app reads it: a string, or a list of strings and runs. */
function words(nodes, { plain = false, controls = false } = {}) {
  const joined = []
  for (const r of runs(Array.isArray(nodes) ? nodes : [nodes], controls ? { controls } : {})) {
    delete r.controls
    if (plain) { delete r.b; delete r.i; delete r.href }
    const last = joined.at(-1)
    if (last && last.b === r.b && last.i === r.i && last.href === r.href) last.t += r.t
    else joined.push(r)
  }
  let before = '\n'
  for (const r of joined) {
    r.t = r.t.replace(/[ \t]*\n[\s]*/g, '\n').replace(/ {2,}/g, ' ')
    if (/\s$/.test(before)) r.t = r.t.replace(before.endsWith('\n') ? /^\s+/ : /^ +/, '')
    if (r.t) before = r.t
  }
  const kept = joined.filter((r) => r.t)
  // No space is left at the end of a line.
  kept.forEach((r, i) => { if (kept[i + 1]?.t.startsWith('\n')) r.t = r.t.trimEnd() })
  // The app draws its own arrow after a link.
  for (const r of kept) if (r.href) r.t = r.t.replace(/\s*[→↗]\s*$/, '')
  if (kept.length) { kept.at(-1).t = kept.at(-1).t.trimEnd(); if (!kept.at(-1).t) kept.pop() }
  if (!kept.length) return ''
  if (kept.every((r) => !r.b && !r.i && !r.href)) return kept.map((r) => r.t).join('')
  return kept.map((r) => (r.b || r.i || r.href ? Object.fromEntries(Object.entries({ t: r.t, b: r.b, i: r.i, href: r.href }).filter(([, v]) => v !== undefined)) : r.t))
}
const plainText = (nodes, options) => words(nodes, { ...options, plain: true })
export const flat = (text) => (typeof text === 'string' ? text : (text ?? []).map((r) => (typeof r === 'string' ? r : r.t)).join(''))

// ---- Charts (components/charts)

function chart(figure) {
  const plot = byClass(figure, 'rbl-chart') ?? byClass(figure, 'rbl-fig-plot') ?? figure
  const spec = { type: 'chart', title: plainText(byClass(figure, 'rbl-fig-title') ?? []) }
  const lede = byClass(figure, 'rbl-fig-lede')
  if (lede) spec.lede = words(lede.kids)
  const swatch = (n) => { const s = byClass(n, 'rbl-swatch'); return s ? { color: colour(styleOf(s)['--c']), ...(has(s, 'is-hatched') && { hatched: true }) } : {} }
  const legend = byClass(figure, 'rbl-fig-legend')
  if (legend) spec.legend = legend.kids.filter((k) => k.tag === 'li').map((li) => ({ label: plainText(li.kids), ...swatch(li) }))

  const columns = all(plot, (n) => has(n, 'rbl-col'))
  const lines = byClass(plot, 'rbl-lines-plot')
  if (columns.length) {
    const labels = byClass(plot, 'rbl-cols-labels')?.kids ?? []
    spec.columns = columns.map((c, i) => {
      const bar = byClass(c, 'rbl-col-bar'), value = byClass(c, 'rbl-col-value'), small = labels[i] && byTag(labels[i], 'small')
      return {
        label: plainText((labels[i]?.kids ?? []).filter((k) => k !== small)), ...(small && { sub: plainText(small.kids) }), value: plainText(value?.kids ?? []),
        from: percent(styleOf(bar).bottom), height: percent(/([\d.]+)%/.exec(styleOf(bar).height)?.[1]), color: colour(styleOf(bar)['--c']),
        ...(has(value ?? bar, 'is-strong') && { strong: true }), ...(has(bar, 'is-hatched') && { hatched: true }), ...(has(bar, 'is-block') && { floats: true }),
      }
    })
    const zero = byClass(plot, 'rbl-cols-zero'), line = byClass(plot, 'rbl-ref-line')
    if (zero && percent(styleOf(zero).bottom)) spec.zero = percent(styleOf(zero).bottom)
    if (line) spec.line = percent(styleOf(line).bottom)
  } else if (lines) {
    const dots = all(lines, (n) => has(n, 'rbl-lines-dot')), order = [...new Set(dots.map((d) => styleOf(d).background))]
    const names = spec.legend ?? []
    spec.lines = order.map((c, i) => ({
      color: colour(c), label: names.find((l) => l.color === colour(c))?.label ?? names[i]?.label ?? spec.title,
      points: dots.filter((d) => styleOf(d).background === c).map((d) => [percent(styleOf(d).left), percent(styleOf(d).bottom)]),
      ends: all(lines, (n) => has(n, 'rbl-lines-end')).filter((e) => styleOf(byTag(e, 'i') ?? e).background === c).map((e) => plainText(e.kids.filter((k) => k.tag === '#text')))[0],
      ...(all(lines, (n) => n.tag === 'path' && styleOf(n).fill === c).length && { area: true }),
    }))
    spec.ticks = all(lines, (n) => has(n, 'rbl-lines-tick')).map((t) => ({ at: percent(styleOf(t).bottom), label: plainText(t.kids) }))
    spec.labels = (byClass(plot, 'rbl-lines-labels')?.kids ?? []).filter((l) => !has(l, 'is-thinned')).map((l) => ({ at: percent(styleOf(l).left), label: plainText(l.kids) }))
  } else if (byClass(plot, 'rbl-stackbar')) {
    const parts = byClass(plot, 'rbl-stackbar').kids
    spec.stack = byClass(plot, 'rbl-stacklist').kids.filter((k) => k.tag === 'li').map((li, i) => ({
      label: plainText(byClass(li, 'rbl-stacklist-name').kids), share: percent(styleOf(parts[i]).width), text: plainText(byTag(li, 'strong').kids),
      value: plainText(byClass(li, 'rbl-stacklist-value').kids), ...swatch(li), ...(byTag(li, 'small') && { note: plainText(byTag(li, 'small').kids) }),
    }))
  } else if (byClass(plot, 'rbl-limits')) {
    spec.bars = byClass(plot, 'rbl-limits').kids.filter((k) => k.tag === 'li').map((li) => {
      const [name, value] = [byTag(li, 'span'), byTag(li, 'strong')], track = byClass(li, 'rbl-limits-track')
      const marks = track.kids.filter((k) => has(k, 'rbl-limits-mark'))
      return {
        label: plainText(name.kids), value: plainText(value.kids), parts: track.kids.filter((k) => k.tag === 'span').map((p) => ({ width: percent(styleOf(p).width), color: colour(styleOf(p).background) })),
        ...(marks.length && { mark: percent(styleOf(marks[0]).left) }), ...(byTag(li, 'small') && { note: plainText(byTag(li, 'small').kids) }),
      }
    })
  } else if (byClass(plot, 'rbl-diverging')) {
    const rows = byClass(plot, 'rbl-diverging').kids.filter((k) => k.tag === 'li')
    spec.split = rows.map((li) => {
      const bar = byTag(byClass(li, 'rbl-diverging-plot'), 'i')
      return { label: plainText(byTag(li, 'span').kids), value: plainText(byTag(li, 'strong').kids), from: percent(styleOf(bar).left), width: percent(styleOf(bar).width), color: colour(styleOf(bar).background) }
    })
    spec.zero = percent(styleOf(byClass(rows[0], 'rbl-diverging-plot'))['--zero'])
  } else {
    // Bars in rows (BarRows) and one box a year (StatusStrip) are plain elements.
    const tracks = all(plot, (n) => n.attrs.role === 'img' && /:/.test(n.attrs['aria-label'] ?? '') && styleOf(n).background === 'var(--rbl-track)')
    const boxes = all(plot, (n) => n.attrs.title && styleOf(n)['text-align'] === 'center' && /1px solid/.test(styleOf(n).border ?? ''))
    if (tracks.length) {
      spec.bars = tracks.map((track) => {
        const row = track.parent, [head, , note] = row.kids.filter((k) => k.tag === 'div'), [label, value] = head.kids.filter((k) => k.tag === 'span'), bar = track.kids[0]
        return {
          label: plainText(label.kids), value: plainText(value.kids), parts: [{ width: percent(styleOf(bar).width), color: colour(styleOf(bar)['--c'] ?? styleOf(bar).background) }],
          ...(note && { note: plainText(note.kids) }), ...(weight(label) >= 800 && { strong: true }), ...(has(bar, 'is-hatched') && { hatched: true }),
        }
      })
    } else if (boxes.length) {
      spec.status = boxes.map((box) => {
        const [mark, label] = box.kids.filter((k) => k.tag === 'div')
        return { label: plainText(label.kids), mark: plainText([{ ...mark, attrs: {} }]), color: colour(styleOf(mark).color), meaning: plainText(find(box, (k) => k.tag === 'span')?.kids ?? []) }
      })
    }
  }
  const key = byClass(plot, 'rbl-ref-key')
  if (key) spec.key = plainText(key.kids)
  const grid = byTag(byClass(figure, 'rbl-fig-table') ?? { kids: [] }, 'table')
  if (grid) spec.table = table(grid)
  const base = byClass(figure, 'rbl-fig-base'), source = byClass(figure, 'rbl-fig-source')
  if (base) spec.note = plainText(base.kids)
  if (source) spec.source = words(source.kids)
  // A drawing this does not know keeps its title, and the app links to it.
  if (!spec.columns && !spec.lines && !spec.stack && !spec.bars && !spec.split && !spec.status) spec.drawing = true
  return spec
}

// ---- Tables

function table(node) {
  const rowsIn = (tag) => all(node, (n) => n.tag === 'tr' && (n.parent.tag === tag))
  const cells = (tr, options) => tr.kids.filter((k) => (k.tag === 'td' || k.tag === 'th') && !isHidden(k)).flatMap((k) => {
    const text = words(parts(k), options)
    return [text, ...Array(Math.max(0, (+k.attrs.colspan || 1) - 1)).fill('')]
  })
  const head = rowsIn('thead').at(-1)
  const spec = { type: 'table', columns: head ? cells(head, { plain: true, controls: true }).map(flat) : [], rows: [] }
  const caption = byTag(node, 'caption')
  if (caption && !isHidden(caption)) spec.title = plainText(caption.kids)
  for (const tr of [...rowsIn('tbody'), ...rowsIn('tfoot')]) {
    if (isHidden(tr)) continue
    const row = { cells: cells(tr) }
    if (!row.cells.some((c) => flat(c))) continue
    const s = styleOf(tr)
    if (tr.parent.tag === 'tfoot' || +s['font-weight'] >= 700) row.strong = true
    spec.rows.push(row)
  }
  return spec
}

// ---- Boxes and sections

const TONES = [['info', /--rbl-info-bg/], ['warn', /--rbl-(warn|note)-bg/], ['good', /--rbl-(success|teal)-bg/], ['bad', /--rbl-danger-bg/], ['inset', /--rbl-surface-[23]/], ['plain', /--rbl-surface\)|--rbl-card/]]
function box(n) {
  const s = styleOf(n)
  if (has(n, 'rbl-infographic')) return 'plain'
  const edge = /1(\.5)?px solid|2px solid/.test(s.border ?? ''), fill = s.background ?? s['background-color'] ?? ''
  if (!s['border-radius'] || (!edge && !fill)) return null
  const tone = TONES.find(([, re]) => re.test(fill))?.[0] ?? (edge ? 'plain' : null)
  const line = /--rbl-(warn|danger|success|info)/.exec(`${s.border ?? ''}${s['border-color'] ?? ''}`)?.[1]
  return tone === 'plain' && line ? { warn: 'warn', danger: 'bad', success: 'good', info: 'info' }[line] : tone
}

/** One figure with what it is and a note: two to four short lines, one of them large. */
function tile(n) {
  const lines = visible(n).filter((k) => k.tag !== '#text')
  if (lines.length < 2 || lines.length > 4 || visible(n).some((k) => k.tag === '#text') || !lines.every((k) => k.kids.every((c) => isHidden(c) || isInline(c)))) return null
  const size = lines.map((k) => px(k) ?? 0), big = size.indexOf(Math.max(...size)), value = flat(plainText(lines[big].kids))
  // A figure, or a word such as "None" or "Aa2" in a figure's place. A line of large words is a heading.
  if (size[big] < 18 || !value || value.length > 34 || !(/\d/.test(value) || value.length <= 12)) return null
  if (lines.some((k) => plainTextOf(k).length > 130)) return null
  const rest = lines.map((k) => words(parts(k))).filter((_, i) => i !== big).filter((t) => flat(t))
  if (!rest.length) return null
  // The label is the line above the figure, or the first one under it.
  return { label: flat(rest[0]), value, ...(rest.length > 1 && { note: rest.length === 2 ? rest[1] : rest.slice(1).map(flat).join('. ') }) }
}

const linkRow = (anchors) => ({ type: 'links', links: anchors.map((a) => ({ title: flat(plainText(a.kids)).replace(/\s*[→↗]\s*$/, ''), href: link(a.attrs.href) })) })

function blocks(nodes, page) {
  const out = []
  let line = []
  const flush = () => {
    const text = words(line)
    if (flat(text).trim()) out.push({ type: 'text', text })
    line = []
  }
  const push = (...list) => { flush(); out.push(...list.filter(Boolean)) }
  for (const n of nodes) {
    if (isHidden(n) || (n.tag === '#text' && !n.text.trim() && !line.length)) continue
    if (CONTROLS.has(n.tag)) { page.interactive = true; continue }
    // The name of a box to type in, a menu or a choice. The words beside a tick box are kept when they say something.
    if (n.tag === 'label' && (find(n, (k) => k.attrs.type === 'radio') || plainTextOf(n).length <= 40 || (plainTextOf(n).length <= 70 && !find(n, (k) => k.attrs.type === 'checkbox')))) continue
    if (isInline(n) && !(n.tag === 'label' && find(n, (k) => CONTROLS.has(k.tag)))) { line.push(n); continue }
    push(...block(n, page))
  }
  flush()
  return tidy(out)
}

function block(n, page) {
  const s = styleOf(n)
  if (/^h[1-6]$/.test(n.tag)) { const text = plainText(parts(n)); return text ? [{ type: 'heading', level: +n.tag[1], text, ...(n.attrs.id && { id: n.attrs.id }) }] : [] }
  if ('data-plain-callout' in n.attrs) return [{ type: 'plain', ...plainBox(n) }]
  if (n.attrs['data-provenance-status']) return [{ type: 'source', status: n.attrs['data-provenance-status'], text: words(visible(n).slice(1).flatMap((k, i) => (i ? [{ tag: 'br', attrs: {}, kids: [] }, k] : [k]))) }]
  if (n.tag === 'figure' && has(n, 'rbl-fig')) return [chart(n)]
  if (n.tag === 'table') return [table(n)]
  if (n.tag === 'hr') return []
  // The attendance page's strips: one small bar for each meeting.
  if (has(n, 'rbl-att-years') || has(n, 'rbl-att-key')) {
    const isKey = has(n, 'rbl-att-key'), rows = n.kids.filter((k) => k.tag === (isKey ? 'span' : 'li')).map((k) => {
      const strip = byClass(k, 'rbl-att-strip'), name = byTag(k, 'b'), note = byTag(k, 'small'), rest = (isKey ? k : k.kids.at(-1)).kids.filter((c) => c !== note && c !== strip)
      return {
        ...(name && { label: plainText(name.kids) }), text: plainText(rest), ...(note && { note: plainText(note.kids) }),
        marks: strip.kids.map((i) => ({ here: '0', part: '1', away: '2' })[i.attrs['data-kind']] ?? '-').join(''),
      }
    })
    return [...(isKey ? [{ type: 'text', text: plainText(n.kids.filter((k) => k.tag === '#text')).replace(/:$/, '.') }] : []), { type: 'strips', rows }]
  }
  if (n.tag === 'p') {
    const only = visible(n)
    if (only.length > 1 && only.every((k) => k.tag === 'a' && link(k.attrs.href) && isInline(k))) return [linkRow(only)]
    const text = words(parts(n))
    if (!flat(text).trim()) return n.kids.some((k) => !isInline(k) && !isHidden(k)) ? blocks(n.kids, page) : []
    const small = (px(n) ?? 16) <= 13.5 || /text-(muted|faint)/.test(s.color ?? '')
    return [{ type: 'text', text, ...(small && { note: true }) }]
  }
  if (n.tag === 'ul' || n.tag === 'ol') {
    const items = n.kids.filter((k) => k.tag === 'li' && !isHidden(k)).map((li) => blocks(li.kids, page)).filter((b) => b.length)
    if (!items.length) return []
    const ordered = n.tag === 'ol' && { ordered: true }
    if (items.every((b) => b.length === 1 && b[0].type === 'text')) return [{ type: 'list', items: items.map((b) => b[0].text), ...ordered }]
    return [{ type: 'items', items, ...ordered }]
  }
  if (n.tag === 'dl') {
    const terms = all(n, (k) => k.tag === 'dt'), rows = terms.map((dt) => {
      const siblings = dt.parent.kids, dd = siblings.slice(siblings.indexOf(dt) + 1).find((k) => k.tag === 'dd')
      return { name: words(parts(dt)), value: words(dd ? parts(dd) : []) }
    }).filter((r) => flat(r.name) || flat(r.value))
    return rows.length ? [{ type: 'facts', rows }] : []
  }
  if (n.tag === 'details') {
    const summary = n.kids.find((k) => k.tag === 'summary'), inside = blocks(n.kids.filter((k) => k !== summary), page)
    if (!inside.length) return []
    const title = byTag(summary, 'h3') ?? byTag(summary, 'h2') ?? byTag(summary, 'h4')
    const fact = title && words(summary.kids.filter((k) => k !== title && !find(k, (c) => c === title)))
    return [{ type: 'more', title: title ? plainText(parts(title)) : flat(plainText(parts(summary))), ...(fact && flat(fact) && { fact }), ...(n.attrs.id && { id: n.attrs.id }), blocks: inside }]
  }
  if (n.tag === 'blockquote') {
    const inside = blocks(n.kids, page)
    return inside.length ? [{ type: 'quote', blocks: inside }] : []
  }
  if (n.tag === 'a') {
    const href = link(n.attrs.href), parts = blocks(n.kids, page)
    if (!parts.length) return []
    const [first, ...rest] = parts.flatMap((b) => (b.type === 'tiles' ? b.tiles.flatMap((t) => [t.value, t.label, t.note].filter(Boolean)) : [b.text ?? b.title])).filter(Boolean)
    if (!first) return []
    return href ? [{ type: 'links', links: [{ title: flat(first).replace(/\s*[→↗]\s*$/, ''), ...(rest.length && { detail: rest.map(flat).join('. ').replace(/\.\. /g, '. ').replace(/\s*[→↗]\s*$/, '') }), href }] }] : parts
  }
  if (n.tag === 'img') return []
  if (n.tag === 'nav' && all(n, (k) => k.tag === 'a').every((k) => k.attrs.href?.startsWith('#'))) return []

  // A box, a grid or a plain wrapper.
  const one = tile(n)
  if (one) return [{ type: 'tiles', tiles: [one] }]
  const kids = visible(n)
  // Links to places on the same page: the app scrolls instead.
  if (kids.length > 1 && kids.every((k) => k.tag === 'a' && k.attrs.href?.startsWith('#'))) return []
  // A row of links.
  if (kids.length > 1 && kids.every((k) => k.tag === 'a' && isInline(k) && link(k.attrs.href))) return [linkRow(kids)]
  // "Name … figure" on one line, with a bar between them in some.
  const simple = (k) => k.tag !== '#text' && k.kids.every((c) => isHidden(c) || isInline(c))
  const isPair = kids.length === 2 && kids.every(simple) && ((s.display === 'flex' && s['justify-content'] === 'space-between') || (s.display === 'grid' && !/repeat/.test(s['grid-template-columns'] ?? 'repeat')))
  if (isPair && flat(plainText(kids[0].kids)) && flat(plainText(kids[0].kids)).length <= 90) {
    return [{ type: 'facts', rows: [{ name: words(parts(kids[0])), value: words([kids[1]]) }] }]
  }
  // A bar under its line.
  if (/--rbl-(track|surface-3|border-subtle)/.test(s.background ?? '') && kids.length === 0) {
    const fill = n.kids.find((k) => k.tag === 'div' || k.tag === 'span')
    const width = fill && percent(/([\d.]+)%/.exec(styleOf(fill).width ?? '')?.[1])
    return width != null && !Number.isNaN(width) ? [{ type: 'bar', width, color: colour(styleOf(fill).background) }] : []
  }
  const inside = blocks(kids.every((k) => k.tag === '#text' || isInline(k)) ? parts(n) : n.kids, page), tone = box(n)
  if (!inside.length) return []
  if (tone && !(inside.length === 1 && ['tiles', 'links', 'more'].includes(inside[0].type))) {
    const tool = find(n, (k) => k.tag === 'input' || k.tag === 'select' || k.tag === 'textarea') && !JSON.stringify(inside).includes('"tool":true')
    return [{ type: 'card', ...(tone !== 'plain' && { tone }), ...(n.attrs.id && { id: n.attrs.id }), ...(tool && { tool }), blocks: inside }]
  }
  return inside
}

/** Joins what belongs together: neighbouring tiles, links and lines of figures. */
function tidy(list) {
  const out = []
  for (const b of list) {
    const last = out.at(-1)
    if (last?.type === b.type && b.type === 'tiles') last.tiles.push(...b.tiles)
    else if (last?.type === b.type && b.type === 'links') last.links.push(...b.links)
    else if (last?.type === b.type && b.type === 'facts') last.rows.push(...b.rows)
    else if (b.type === 'bar' && last?.type === 'facts') { Object.assign(last.rows.at(-1), { width: b.width, color: b.color }) }
    else if (b.type === 'bar') continue
    else out.push(b)
  }
  return out
}

function plainBox(n) {
  const heading = find(n, (k) => /^h[1-6]$/.test(k.tag)), text = byClass(n, 'rbl-plain-text'), tips = n.kids.find((k) => k.tag === 'ul')
  const page = {}
  return {
    title: plainText(heading.kids), blocks: blocks(text.kids, page),
    ...(tips && { tips: tips.kids.filter((k) => k.tag === 'li').map((li) => { const label = li.kids.find((k) => k.tag === 'strong'); return { label: flat(plainText(label.kids)).replace(/:$/, ''), text: words(li.kids.filter((k) => k !== label)) } }) }),
  }
}

// ---- A page

export function pageData(html, path) {
  const main = byTag(parse(html), 'main')
  const header = main && byClass(main, 'rbl-page-header'), content = main && byClass(main, 'rbl-page-content')
  if (!header || !content) return null
  const topic = byClass(header, 'rbl-topic-link'), page = { path, title: plainText(byTag(header, 'h1').kids), intro: words(byTag(header, 'p').kids) }
  if (topic) page.topic = plainText(topic.kids).replace(/:.*$/, '')
  page.blocks = blocks(content.kids, page)
  if (page.blocks[0]?.type === 'plain') { const { type, ...plain } = page.blocks.shift(); page.plain = plain }
  return page
}

/** The home page's own pieces: what is new, and the fact each topic is introduced with. */
export function homeData(html) {
  const main = byTag(parse(html), 'main'), topics = byClass(main, 'home-topics'), hall = byClass(main, 'home-townhall')
  const hero = byClass(main, 'home-hero-text'), fresh = hall && all(hall, (n) => n.tag === 'li' && byTag(n, 'small'))
  if (!topics || !hero || !fresh?.length) throw new Error('The home page has changed: page-data.mjs cannot find its topics or what is new.')
  return {
    path: '/', title: plainText(byTag(hero, 'h1').kids), intro: words(byTag(hero, 'p').kids),
    fresh: fresh.map((li) => ({ title: plainText(byTag(li, 'a').kids), detail: plainText(byTag(li, 'small').kids), href: link(byTag(li, 'a').attrs.href) })),
    facts: topics.kids.filter((n) => n.tag === 'li').map((li) => {
      const text = byTag(li, 'p'), figure = byTag(text, 'strong'), share = byClass(li, 'home-share'), to = byTag(byClass(li, 'home-topic-links'), 'a')
      const bar = share && byTag(share, 'span'), mark = share && byTag(share, 'i')
      return {
        topic: plainText(byTag(li, 'h3').kids), figure: plainText(figure.kids), text: plainText(text.kids.filter((k) => k !== figure)), title: plainText(to.kids).replace(/\s*→$/, ''), href: link(to.attrs.href),
        ...(bar && { share: percent(styleOf(bar).width) }), ...(mark && { mark: percent(styleOf(mark).left) }),
      }
    }),
  }
}

// ---- From the command line

function show(list, depth = 0) {
  const pad = '  '.repeat(depth), cut = (t, n = 150) => { const x = flat(t).replace(/\n/g, ' / '); return x.length > n ? `${x.slice(0, n)}…` : x }
  for (const b of list) {
    if (b.type === 'heading') console.log(`${pad}${'#'.repeat(b.level)} ${b.text}`)
    else if (b.type === 'text') console.log(`${pad}${b.note ? '(note) ' : ''}${cut(b.text)}`)
    else if (b.type === 'list') b.items.forEach((t) => console.log(`${pad}- ${cut(t)}`))
    else if (b.type === 'items') b.items.forEach((i) => { console.log(`${pad}*`); show(i, depth + 1) })
    else if (b.type === 'tiles') b.tiles.forEach((t) => console.log(`${pad}[${t.value}] ${t.label}${t.note ? ` (${cut(t.note, 70)})` : ''}`))
    else if (b.type === 'facts') b.rows.forEach((r) => console.log(`${pad}${cut(r.name, 80)} … ${cut(r.value, 80)}${r.width != null ? ` ▮${r.width}% ${r.color}` : ''}`))
    else if (b.type === 'table') { console.log(`${pad}TABLE ${b.title ?? ''} | ${b.columns.join(' | ')}`); b.rows.slice(0, 3).forEach((r) => console.log(`${pad}  ${r.strong ? '! ' : ''}${r.cells.map((c) => cut(c, 40)).join(' | ')}`)); if (b.rows.length > 3) console.log(`${pad}  … ${b.rows.length} rows`) }
    else if (b.type === 'links') b.links.forEach((l) => console.log(`${pad}→ ${l.title} (${l.href})${l.detail ? ` ${cut(l.detail, 80)}` : ''}`))
    else if (b.type === 'chart') { const kind = ['columns', 'lines', 'stack', 'bars', 'split', 'status', 'drawing'].find((k) => b[k]); console.log(`${pad}CHART ${kind} “${b.title}” ${cut(JSON.stringify(b[kind]), 200)}${b.table ? ` +table ${b.table.rows.length}` : ''}`) }
    else if (b.type === 'strips') b.rows.forEach((r) => console.log(`${pad}${r.label ?? ''} ${r.marks} ${r.text}${r.note ? ` (${r.note})` : ''}`))
    else if (b.type === 'source') console.log(`${pad}SOURCE ${b.status}: ${cut(b.text)}`)
    else { console.log(`${pad}<${b.type}${b.tone ? ` ${b.tone}` : ''}>${b.title ? ` ${b.title}` : ''}${b.fact ? ` · ${cut(b.fact, 90)}` : ''}`); show(b.blocks, depth + 1); b.tips?.forEach((t) => console.log(`${pad}  · ${t.label}: ${cut(t.text, 100)}`)) }
  }
}

if (process.argv[1] && import.meta.url.endsWith(process.argv[1].split('/').pop())) {
  const args = process.argv.slice(2), print = args.includes('--print'), wanted = args.filter((a) => !a.startsWith('--'))
  const slugs = wanted.length ? wanted : readdirSync('out', { recursive: true, withFileTypes: true }).filter((f) => f.name === 'index.html').map((f) => f.parentPath.replace(/^out\/?/, '')).filter((p) => p && p !== '404')
  let count = 0, bytes = 0
  if (!print && !wanted.length) {
    mkdirSync('out/data/pages', { recursive: true })
    writeFileSync('out/data/pages/home.json', JSON.stringify(homeData(readFileSync('out/index.html', 'utf8'))))
  }
  for (const slug of slugs.sort()) {
    const file = join('out', slug, 'index.html')
    if (!existsSync(file)) throw new Error(`No page at ${file}`)
    const page = pageData(readFileSync(file, 'utf8'), `/${slug}/`)
    if (!page) continue
    if (print) {
      console.log(`== ${page.title} [${page.topic}]${page.interactive ? ' (interactive)' : ''}\n${flat(page.intro)}`)
      if (page.plain) show([{ type: 'plain', ...page.plain }])
      show(page.blocks)
      continue
    }
    const to = join('out/data/pages', `${slug.replaceAll('/', '-')}.json`), json = JSON.stringify(page)
    mkdirSync(dirname(to), { recursive: true })
    writeFileSync(to, json)
    count++; bytes += json.length
  }
  if (!print) console.log(`${count} pages as data, ${Math.round(bytes / 1024)} KB.`)
}
