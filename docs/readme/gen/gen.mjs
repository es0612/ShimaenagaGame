// ふわふわシマエナガ の README の絵: node docs/readme/gen/gen.mjs（リポジトリの一番上で流す）
// npm i --no-save opentype.js @expo-google-fonts/zen-maru-gothic
// 鳥・食べ物は、アプリの BirdView.swift と FoodView.swift と同じ形と色で描く。文は DATA だけを直す
import { Motion, at, build, circ, line, oval, pick, r1, rr, shape, steps, storeButton, svg, typeset } from './kit.mjs'
const { W, text, mid } = typeset({ 9: ['zen-maru-gothic', 'ZenMaruGothic', '900Black'], 7: ['zen-maru-gothic', 'ZenMaruGothic', '700Bold'] })

// ---- 中身（出どころ: docs/store/app-store-metadata.md、Shigusa.swift、FoodView.swift）
const DATA = {
  name: ['ふわふわ', 'シマエナガ'], sub: ['なでて、木の実をあげて、', 'しぐさを集めよう'],
  steps: [['木の実をあげる', ['雪や空をタップすると', '落ちて、食べにくる']], ['なでる', ['指でなぞると、', 'うれしそう']], ['しぐさを見る', ['なかよくなると、', '図鑑に載っていく']]],
}
// 図鑑。はじめの 8 つだけを見せて、あとの 4 つは「？」のままにする（ストアの画像と同じ）
const BOOK = ['grapes', 'onigiri', 'softCream', 'acorn', 'bread', 'lollipop', 'cake', 'dango']
const T = {
  light: { sky: ['#bfe1f8', '#e9f5fe'], snow: '#eef5fb', hill: '#d9e9f6', ink: '#6b4d3d', sub: '#7a5d4d', card: '#edf7fd', line: '#c4def0', cell: '#dbedfc', none: '#ebe6db', q: '#a89c8c', flake: '#ffffff' },
  dark: { sky: ['#14264a', '#3a5f8c'], snow: '#b9cfe4', hill: '#93aecb', ink: '#fff4e4', sub: '#dcd6cc', card: '#1a2c47', line: '#3b5578', cell: '#33527a', none: '#2a3a52', q: '#90a2ba', flake: '#dcebfa' },
}
const DARK = '#332b29', PINK = '#ff7394', SOFT = '#ff9eae', GOLD = '#ffc74d'
const DEFS = `<defs><radialGradient id="bd" cx=".45" cy=".38" r=".6"><stop offset=".5" stop-color="#fff"/><stop offset="1" stop-color="#e3ebf6"/></radialGradient><linearGradient id="wg" x1="0" y1="0" x2="0" y2="1"><stop stop-color="${DARK}"/><stop offset="1" stop-color="#6b4d3d"/></linearGradient><radialGradient id="ck"><stop offset=".35" stop-color="${SOFT}"/><stop offset="1" stop-color="${SOFT}" stop-opacity="0"/></radialGradient></defs>\n`
// 鳥（右向き）。x, y は体の真ん中、s は大きさ
const eyes = (s, closed) => [0, .28].map(d => closed ? rr(s * d - s * .045, -s * .131, s * .09, s * .022, s, DARK) : circ(s * d, -s * .12, s * .0375, DARK) + circ(s * d + s * .012, -s * .134, s * .012, '#fff')).join('')
const cheeks = s => [-.06, .34].map(d => circ(s * d, -s * .02, s * .085, 'url(#ck)')).join('')
const beak = (s, open) => oval(s * .14, -s * .04, s * .03, s * (open ? .045 : .0225), DARK)
const body = (s, wing = -28) => `<g transform="translate(${r1(-s * .52)} ${r1(s * .12)}) rotate(-22)">` + rr(-s * .25, -s * .045, s * .5, s * .09, s, DARK) + '</g>\n' + [-.1, .1].map(d => rr(s * d - s * .015, s * .4, s * .03, s * .12, s, DARK)).join('') + circ(0, 0, s * .46, 'url(#bd)') + wingOf(s, wing)
const wingOf = (s, a) => `<g transform="translate(${r1(-s * .13)} ${r1(s * .08)}) rotate(${a})">` + oval(-s * .17, 0, s * .17, s * .1, 'url(#wg)') + '</g>\n'
const bird = (x, y, s, f = {}) => at(x, y, body(s, f.wing) + (f.blush ? cheeks(s) : '') + eyes(s, f.closed) + beak(s, f.open), 1, f.rot)
const heart = (x, y, s, c, extra = '') => shape(`M${r1(x)} ${r1(y + s)}C${r1(x - s * 1.9)} ${r1(y - s * .25)} ${r1(x - s * .75)} ${r1(y - s * 1.45)} ${r1(x)} ${r1(y - s * .45)}C${r1(x + s * .75)} ${r1(y - s * 1.45)} ${r1(x + s * 1.9)} ${r1(y - s * .25)} ${r1(x)} ${r1(y + s)}z`, c, extra)
const spark = (x, y, s, c) => shape(`M${r1(x)} ${r1(y - s)}Q${r1(x)} ${r1(y)} ${r1(x + s)} ${r1(y)}Q${r1(x)} ${r1(y)} ${r1(x)} ${r1(y + s)}Q${r1(x)} ${r1(y)} ${r1(x - s)} ${r1(y)}Q${r1(x)} ${r1(y)} ${r1(x)} ${r1(y - s)}z`, c)
const note = (x, y, s, c) => oval(x - s * .3, y + s * .7, s * .36, s * .27, c) + line(`M${r1(x)} ${r1(y + s * .66)}V${r1(y - s * .8)}q${r1(s * .7)} ${r1(s * .2)} ${r1(s * .6)} ${r1(s * .8)}`, c, r1(s * .2))
const flake = (x, y, s, c) => line([0, 60, 120].map(a => { const q = a * Math.PI / 180, dx = Math.cos(q) * s, dy = Math.sin(q) * s; return `M${r1(x - dx)} ${r1(y - dy)}L${r1(x + dx)} ${r1(y + dy)}` }).join(''), c, r1(s * .26))
const berry = (x, y, s) => circ(x, y, s / 2, '#db293d') + circ(x - s * .16, y - s * .18, s * .125, '#fff', ' opacity=".7"') + rr(x - s * .05, y - s * .7, s * .1, s * .3, s, '#4d8c47')
const LEAF = '#5c9e4d', STEM = '#7a5433'
const FOOD = {
  grapes: s => rr(-s * .03, -s * .45, s * .06, s * .18, s, STEM) + at(s * .14, -s * .36, oval(0, 0, s * .13, s * .065, LEAF), 1, -25) + [[-.24, -.14], [0, -.14], [.24, -.14], [-.12, .08], [.12, .08], [0, .3]].map(([a, b]) => circ(s * a, s * b, s * .135, '#804dad') + circ(s * a - s * .04, s * b - s * .04, s * .035, '#fff', ' opacity=".45"')).join(''),
  onigiri: s => shape(`M0 ${r1(-s * .3)}L${r1(s * .34)} ${r1(s * .3)}H${r1(-s * .34)}z`, '#fcfcf7', ` stroke="#b8b8b3" stroke-width="${r1(s * .2)}" stroke-linejoin="round"`) + shape(`M0 ${r1(-s * .3)}L${r1(s * .34)} ${r1(s * .3)}H${r1(-s * .34)}z`, '#fcfcf7', ` stroke="#fcfcf7" stroke-width="${r1(s * .13)}" stroke-linejoin="round"`) + rr(-s * .17, s * .09, s * .34, s * .29, s * .03, '#1f2b24'),
  softCream: s => shape(`M${r1(-s * .22)} ${r1(s * .02)}h${r1(s * .44)}L${r1(s * .026)} ${r1(s * .48)}h${r1(-s * .052)}z`, '#e0a35c', ` stroke="#b37538" stroke-width="${r1(s * .03)}"`) + [0, 1, 2].map(i => oval(0, s * (-.02 - i * .14), s * (.58 - i * .15) / 2, s * .1, '#fff7e0', ` stroke="#dbccad" stroke-width="${r1(s * .025)}"`)).join('') + circ(0, -s * .4, s * .06, '#fff7e0', ` stroke="#dbccad" stroke-width="${r1(s * .025)}"`),
  acorn: s => oval(0, s * .12, s * .26, s * .32, '#bd783d') + oval(-s * .12, s * .16, s * .05, s * .1, '#fff', ' opacity=".35"') + oval(0, -s * .18, s * .32, s * .17, '#704d2e') + rr(-s * .035, -s * .48, s * .07, s * .16, s, '#704d2e'),
  bread: s => oval(0, -s * .16, s * .43, s * .23, '#d18f47') + rr(-s * .35, -s * .14, s * .7, s * .56, s * .06, '#d18f47') + oval(0, -s * .15, s * .36, s * .17, '#fff0c2') + rr(-s * .28, -s * .12, s * .56, s * .48, s * .04, '#fff0c2'),
  lollipop: s => { let d = ''; for (let i = 0; i <= 40; i++) { const a = i / 40 * 5 * Math.PI, r = s * .27 * i / 40; d += `${i ? 'L' : 'M'}${r1(Math.cos(a) * r)} ${r1(Math.sin(a) * r - s * .12)}` } return rr(-s * .04, s * .06, s * .08, s * .42, s, '#ede6d6', ` stroke="#bfb8a8" stroke-width="${r1(s * .02)}"`) + circ(0, -s * .12, s * .33, '#ff80b3') + line(d, '#fff', r1(s * .06)) },
  cake: s => { const y = -s * .1, band = (a, h, c) => rr(-s * .38, y + s * a, s * .76, s * h, 0, c); return rr(-s * .395, y - s * .015, s * .79, s * .51, s * .06, '#d9b87a') + band(0, .12, '#fffcf5') + band(.12, .14, '#ffdb80') + band(.26, .08, '#fffcf5') + [-.14, 0, .14].map(a => circ(s * a, y + s * .3, s * .03, '#e6334d')).join('') + band(.34, .14, '#ffdb80') + oval(0, -s * .25, s * .13, s * .14, '#e62e47') + oval(0, -s * .38, s * .11, s * .04, LEAF) },
  dango: s => at(0, 0, rr(-s * .03, -s * .48, s * .06, s * .96, s, '#cca870') + ['#ffb3c7', '#fcfaf0', '#94c76b'].map((c, i) => circ(0, s * (-.3 + i * .27), s * .145, c, ` stroke="#b3a899" stroke-width="${r1(s * .02)}"`)).join(''), 1, 30),
}
// しぐさごとの小さな姿
const POSE = {
  grapes: (x, y, s) => bird(x, y, s, { wing: 12, rot: -6, closed: true }), onigiri: (x, y, s) => bird(x, y, s, { closed: true }) , softCream: (x, y, s) => bird(x, y, s, { rot: 5 }), acorn: (x, y, s) => bird(x, y, s, { rot: 14, blush: true }),
  bread: (x, y, s) => bird(x, y, s * 1.2, { closed: true }), lollipop: (x, y, s) => bird(x, y, s, { rot: -18 }), cake: (x, y, s) => bird(x, y, s, { open: true, rot: -6 }), dango: (x, y, s) => bird(x, y, s, { open: true }),
}

// ---- 冒頭の絵: 木の実が落ちてきて、シマエナガが食べにくる
function hero(w, th, stop) {
  const t = T[th], m = new Motion(15, stop), side = w >= 600, H = pick(w, 330, 266, 506, 430), P = pick(w, 44, 30, 30, 22)
  const gy = H - pick(w, 62, 50, 74, 64), s = pick(w, 196, 154, 196, 160), bx = side ? pick(w, 548, 410) : w * .4, by = gy - s * .38, far = pick(w, 118, 84, 110, 72), fx = bx + far + s * .52, fy = gy + s * .02, fs = s * .2
  let b = DEFS + `<defs><linearGradient id="sk" x1="0" y1="0" x2="0" y2="1"><stop stop-color="${t.sky[0]}"/><stop offset="1" stop-color="${t.sky[1]}"/></linearGradient><clipPath id="c"><rect width="${w}" height="${H}" rx="18"/></clipPath></defs><g clip-path="url(#c)">\n` + rr(0, 0, w, H, 0, 'url(#sk)')
  b += oval(w * .22, gy + 78, w * .5, 96, t.hill) + oval(w * .68, gy + 88, w * .72, 104, t.snow)
  // 雪。ループの頭と終わりで同じ場所に戻る
  const n = Math.round(w * H / 15000)
  for (let i = 0; i < n; i++) { const x = (i * 197.3 + 31) % w, y0 = (i * 83.7 + 11) % H, r = 1.6 + i % 3 * .9, t0 = 15 * (1 - y0 / H)
    b += m.g([[0, {}], [t0, { x: 10, y: H - y0 + 8 }], [t0 + .01, { x: 0, y: -y0 - 8 }], [15, {}]], circ(x, y0, r, t.flake, ' opacity=".9"')).replace('class="m', 'style="animation-timing-function:linear" class="m') }
  // 名前
  const nz = pick(w, 60, 45, 52, 40), ny = pick(w, 102, 80, 78, 62), sz = pick(w, 18.5, 14.5, 17.5, 14.5)
  b += text(DATA.name[0], P, ny, nz * .72, t.ink, 9) + text(DATA.name[1], P - nz * .05, ny + nz * 1.08, nz, t.ink, 9)
  DATA.sub.forEach((q, i) => b += text(q, P, ny + nz * 1.08 + sz * (2.1 + i * 1.5), sz, t.sub, 7))
  // 木の実
  b += m.g([[0, { o: 0, y: -fy - 40 }], [3.4, { o: 0, y: -fy - 40 }], [3.45, { y: -fy - 40 }], [4.2, {}], [4.4, { y: -18 }], [4.62, {}], [4.74, { y: -5 }], [4.86, {}], [7, {}], [7.1, { o: 0, s: 1 }], [15, { o: 0 }]], berry(fx, fy - fs * .3, fs), 0, 0, true)
  // 鳥。影・体・顔を分けて動かす
  const hop = (a, x0, x1) => [[a, { x: x0 }], [a + .1, { x: x0, y: 4 }], [a + .32, { x: (x0 + x1) / 2, y: -26 }], [a + .54, { x: x1 }], [a + .62, { x: x1, y: 3 }], [a + .72, { x: x1 }]]
  const path = [[0, {}], [5, {}], ...hop(5, 0, far / 2), ...hop(5.75, far / 2, far), [6.5, { x: far }], [9.2, { x: far }], ...hop(9.2, far, far / 2), ...hop(9.95, far / 2, 0), [15, {}]]
  const shade = m.g(path.map(([a, v]) => [a, { x: v.x ?? 0 }]), oval(bx - s * .02, gy + s * .13, s * .36, s * .045, '#7f9ec7', ' opacity=".35"'))
  const face = m.show([[0, 3], [7.3, 9], [11.6, 15]], cheeks(s), true, .3) + m.show([[0, 7.4], [8.8, 15]], eyes(s, false), true, .05) + m.show([[7.4, 8.8]], eyes(s, true), false, .05) + m.show([[0, 6.85], [7.12, 15]], beak(s, false), true, .04) + m.show([[6.85, 7.12]], beak(s, true), false, .04)
  const tilt = m.g([[0, {}], [6.6, {}], [6.9, { r: 17 }], [7.15, { r: 17 }], [7.4, {}], [7.8, { r: -4 }], [8.2, { r: 4 }], [8.6, {}], [11, {}], [11.5, { s: 1.12 }], [12.6, { s: 1.12 }], [12.9, {}]], at(0, 0, body(s) + face), 0, 0)
  b += shade + m.g(path, at(bx, by, tilt))
  // うれしいハートと、新しいしぐさのきらきら
  ;[[-.2, -.62, .07, 0], [.14, -.74, .09, .25], [.42, -.58, .06, .5]].forEach(([a, c, q, d]) => { const X = bx + s * a, Y = by + s * (side ? c : c * .9 + .02); b += m.g([[0, {}], [2.6, {}], [3, { o: 0 }], [7.4 + d, { o: 0, x: far, y: s * .2, s: .5 }], [7.7 + d, { x: far, s: 1.1 }], [8.7 + d, { x: far, y: -14 }], [9.1 + d * .1, { o: 0, x: far, y: -24 }], [9.3, { o: 0 }], [13.4 + d, { o: 0, y: 14, s: .5 }], [13.8 + d, {}]], heart(X, Y, s * q, PINK), X, Y) })
  ;[[-.66, -.34], [.62, -.38], [-.58, .2], [.7, .1], [.02, -.7]].forEach(([a, c], i) => { const X = bx + s * a, Y = by + s * c; b += m.pop(11.2 + i * .08, 12.6, spark(X, Y, s * .08, GOLD), X, Y) })
  return svg(w, H, m, b + '</g>\n')
}

// ---- なかよくなる 3 つのこと
function how(w, th, stop) {
  const t = T[th], m = new Motion(6, stop)
  const art = [
    (x, y, k) => { const s = 84 * k, X = x - 12 * k; return m.g([[0, {}], [2.4, {}], [2.7, { r: 16 }], [3, { r: 16 }], [3.3, {}]], bird(X, y + 2 * k, s, {}), X, y + s * .4) + m.g([[0, {}], [2.9, {}], [3, { o: 0 }], [4.2, { o: 0, y: -90 * k }], [4.3, { y: -90 * k }], [4.9, {}], [5.05, { y: -8 * k }], [5.2, {}]], berry(x + 52 * k, y + 32 * k, 20 * k)) },
    (x, y, k) => { const s = 84 * k; let b = m.g([[0, {}], [1, { r: -3 }], [2, { r: 3 }], [3, { r: -3 }], [4, { r: 3 }], [5, {}]], bird(x, y + 4 * k, s, { closed: true, blush: true }), x, y + s * .4)
      ;[[-34, -38, 5, 0], [44, -34, 6, 1]].forEach(([a, c, q, d]) => { const X = x + a * k, Y = y + c * k; b += m.g([[0, {}], [d + .8, { y: -8 * k }], [d + 1.3, { o: 0, y: -14 * k }], [d + 1.9, { o: 0, y: 8 * k }], [d + 2.3, {}]], heart(X, Y, q * k, PINK), X, Y) })
      return b + m.g([[0, {}], [1, { x: -34 * k, y: 3 * k }], [2, {}], [3, { x: -34 * k, y: 3 * k }], [4, {}]], circ(x + 20 * k, y - 36 * k, 11 * k, '#ffe3cc', ` stroke="#6b4d3d" stroke-width="${r1(2.4 * k)}"`)) },
    (x, y, k) => { const pg = sgn => shape(`M${r1(x)} ${r1(y - 30 * k)}q${r1(sgn * 26 * k)} ${r1(-14 * k)} ${r1(sgn * 54 * k)} ${r1(-3 * k)}v${r1(64 * k)}q${r1(sgn * -28 * k)} ${r1(-11 * k)} ${r1(sgn * -54 * k)} ${r1(3 * k)}z`, '#fff7ee', ` stroke="#6b4d3d" stroke-width="${r1(3.4 * k)}" stroke-linejoin="round"`)
      return pg(-1) + pg(1) + bird(x - 25 * k, y - 2 * k, 32 * k, { open: true }) + note(x - 10 * k, y - 24 * k, 6 * k, '#3fb5c9') + m.g([[0, {}], [1, {}], [1.2, { o: 0, s: .3 }], [2, { o: 0, s: .3 }], [2.3, { s: 1.2 }], [2.5, {}]], bird(x + 29 * k, y - 2 * k, 38 * k, { closed: true }), x + 29 * k, y) + m.pop(2.3, 3.8, spark(x + 48 * k, y - 27 * k, 9 * k, GOLD) + spark(x + 10 * k, y + 18 * k, 7 * k, GOLD), x + 29 * k, y, true) },
  ]
  const [b, H] = steps(w, m, { text, mid }, DATA.steps.map(([n, d], i) => ({ t: n, d, art: art[i] })), { card: t.card, line: t.line, ink: t.ink, sub: t.sub, w1: 9, w2: 7, r: 24 })
  return svg(w, H, m, DEFS + b)
}

// ---- 図鑑
function book(w, th, stop) {
  const t = T[th], m = new Motion(12, stop), cols = w >= 600 ? 6 : 4, g = pick(w, 14, 11, 12, 9), c = (w - g * (cols - 1)) / cols, rows = 12 / cols, h = c * 1.04, H = rows * h + (rows - 1) * g
  let b = DEFS
  for (let i = 0; i < 12; i++) { const x = (i % cols) * (c + g), y = Math.floor(i / cols) * (h + g), got = i < 8, k = BOOK[i], cx = x + c / 2, cy = y + h / 2
    let q = rr(x, y, c, h, c * .17, got ? t.cell : t.none)
    if (!got) { b += m.g([[0, {}], [8.6 + (i - 8) * .5, {}], [8.8 + (i - 8) * .5, { r: -5 }], [9 + (i - 8) * .5, { r: 5 }], [9.2 + (i - 8) * .5, {}]], q + text('？', cx, cy + c * .15, c * .4, t.q, 9, 'm'), cx, cy); continue }
    const s = c * .56, X = cx + c * .07, Y = cy + c * .03, mk = { onigiri: text('z', x + c * .8, y + c * .22, c * .16, '#7f8cf0', 9) + text('z', x + c * .7, y + c * .31, c * .12, '#7f8cf0', 9), softCream: flake(x + c * .82, y + c * .18, c * .075, '#6ba7e6'), cake: note(x + c * .82, y + c * .2, c * .085, '#2fb7cc'), lollipop: line(`M${r1(x + c * .88)} ${r1(y + c * .17)}a${r1(c * .07)} ${r1(c * .07)} 0 1 1 ${r1(-c * .05)} ${r1(-c * .05)}l${r1(c * .045)} ${r1(c * .01)}`, '#f0904d', r1(c * .025)), dango: at(x + c * .8, y + c * .2, bird(0, 0, c * .2, {})) }[k] ?? ''
    const a = .6 + i * .95, mv = { lollipop: [[a + .1, {}], [a + .7, { r: 360 }]], bread: [[a, {}], [a + .3, { s: 1.12 }], [a + .8, { s: 1.12 }], [a + 1, {}]], grapes: [[a, {}], [a + .2, { r: -7 }], [a + .4, {}], [a + .6, { r: -7 }], [a + .8, {}]] }[k] ?? [[a, {}], [a + .15, { y: -c * .09 }], [a + .35, {}], [a + .5, { y: -c * .05 }], [a + .7, {}]]
    b += q + m.g([[0, {}], ...mv, ...(k === 'lollipop' ? [[11.99, { r: 360 }]] : [])], POSE[k](X, Y, s), X, Y) + mk + at(x + c * .25, y + h * .77, FOOD[k](c * .36)) }
  return svg(w, H, m, b)
}

// ---- 見出し: 枝の上の鳥の数が章の番号
export const heads = [['how', 'なかよくなるには'], ['book', 'しぐさは 12 こ']]
export function head(i, th, stop) {
  const t = T[th], m = new Motion(5, stop), z = 22, s = heads[i][1], n = i + 1, bw = 22 + n * 27
  let b = DEFS + line(`M3 40.5H${bw - 3}`, '#8a6650', 4)
  for (let k = 0; k < n; k++) { const x = 25 + k * 27; b += m.g([[0, {}], [1.6 + k * .5, {}], [1.75 + k * .5, { y: -5 }], [1.95 + k * .5, {}]], (th === 'light' ? circ(x, 23, 14.6, '#9fbcd8') : '') + bird(x, 23, 30, { blush: !k })) }
  return svg(Math.ceil(bw + 8 + W(s, z, 9) + 2), 46, m, b + text(s, bw + 7, 33, z, t.ink, 9))
}
export const store = th => storeButton({ text, W }, 'App Store でシマエナガに会う', th === 'light' ? '#6b4d3d' : '#fff4e4', th === 'light' ? '#ffffff' : '#4a3428', 9)
export const FIGS = { hero: [hero, 15], how: [how, 6], book: [book, 12] }

if (process.argv[1]?.endsWith('gen.mjs')) build({ figs: FIGS, heads, head, store, storeText: 'App Store でふわふわシマエナガを見る',
  alt: { hero: `ふわふわシマエナガ。${DATA.sub.join('')}。木の実が落ちてきて、シマエナガが食べにくる`, how: DATA.steps.map(([n, d], i) => `${i + 1}. ${n}: ${d.join('')}`).join('。'), book: '図鑑の 12 ます。8 つはしぐさと食べ物の絵、4 つはまだ「？」' } })
