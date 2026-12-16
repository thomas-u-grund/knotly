// A QR code (byte mode, error correction M, versions 1 to 10: up to 213 bytes), enough for the address of a class.
"use strict";
(function (root) {
const BLOCKS = [[16,10,1],[28,16,1],[44,26,1],[64,18,2],[86,24,2],[108,16,4],[124,18,4],[154,22,4],[182,22,5],[216,26,5]];  // data bytes, ecc per block, blocks
const ALIGN = [[],[6,18],[6,22],[6,26],[6,30],[6,34],[6,22,38],[6,24,42],[6,26,46],[6,28,50]];
const EXP = [], LOG = [];
for (let i = 0, x = 1; i < 255; i++) { EXP[i] = x; LOG[x] = i; x = x << 1 ^ (x > 127 ? 0x11d : 0); }
const mul = (a, b) => a && b ? EXP[(LOG[a] + LOG[b]) % 255] : 0;
function ecc(data, n) {                                        // Reed-Solomon remainder
  let gen = [1];
  for (let i = 0; i < n; i++) gen = gen.concat(0).map((c, k) => c ^ (k ? mul(gen[k - 1], EXP[i]) : 0));
  const rest = new Array(n).fill(0);
  data.forEach(d => { const f = d ^ rest.shift(); rest.push(0); for (let i = 0; i < n; i++) rest[i] ^= mul(gen[i + 1], f); });
  return rest;
}
const bch = (value, poly, bits) => { let r = value << bits; for (let i = 31; i >= bits; i--) if (r >>> i & 1) r ^= poly << (i - bits); return value << bits | r; };
const MASKS = [(y, x) => (y + x) % 2 === 0, y => y % 2 === 0, (y, x) => x % 3 === 0, (y, x) => (y + x) % 3 === 0,
  (y, x) => (Math.floor(y / 2) + Math.floor(x / 3)) % 2 === 0, (y, x) => y * x % 2 + y * x % 3 === 0,
  (y, x) => (y * x % 2 + y * x % 3) % 2 === 0, (y, x) => ((y + x) % 2 + y * x % 3) % 2 === 0];

function codewords(bytes) {
  let v = 1;
  while (v <= 10 && bytes.length > BLOCKS[v - 1][0] - (v < 10 ? 2 : 3)) v++;
  if (v > 10) throw new Error("too long for this QR code");
  const [size, n, blocks] = BLOCKS[v - 1], bits = [];
  const put = (x, len) => { for (let i = len - 1; i >= 0; i--) bits.push(x >>> i & 1); };
  put(4, 4); put(bytes.length, v < 10 ? 8 : 16); bytes.forEach(b => put(b, 8));
  put(0, Math.min(4, size * 8 - bits.length));
  while (bits.length % 8) bits.push(0);
  const data = [];
  for (let i = 0; i < bits.length; i += 8) data.push(parseInt(bits.slice(i, i + 8).join(""), 2));
  for (let pad = 236; data.length < size; pad ^= 236 ^ 17) data.push(pad);
  const short = Math.floor(size / blocks), longer = size % blocks, parts = [];
  for (let i = 0, at = 0; i < blocks; i++) { const len = short + (i >= blocks - longer ? 1 : 0); parts.push(data.slice(at, at + len)); at += len; }
  const checks = parts.map(p => ecc(p, n)), out = [];
  for (let i = 0; i <= short; i++) parts.forEach(p => { if (i < p.length) out.push(p[i]); });
  for (let i = 0; i < n; i++) checks.forEach(c => out.push(c[i]));
  return {version: v, words: out};
}

// the modules as rows of true (dark) and false; mask: 0 to 7, or the best one
function matrix(text, mask) {
  const {version, words} = codewords(Array.from(new TextEncoder().encode(text))), n = 17 + 4 * version;
  const grid = () => Array.from({length: n}, () => new Array(n).fill(null));
  const base = grid();
  const square = (y, x, r, ring) => {
    for (let i = -r; i <= r; i++) for (let j = -r; j <= r; j++)
      if (y + i >= 0 && y + i < n && x + j >= 0 && x + j < n) base[y + i][x + j] = ring(Math.max(Math.abs(i), Math.abs(j)));
  };
  [[3, 3], [3, n - 4], [n - 4, 3]].forEach(([y, x]) => square(y, x, 4, d => d !== 2 && d !== 4));
  ALIGN[version - 1].forEach(y => ALIGN[version - 1].forEach(x => { if (base[y][x] === null) square(y, x, 2, d => d !== 1); }));
  for (let i = 8; i < n - 8; i++) { if (base[6][i] === null) base[6][i] = i % 2 === 0; if (base[i][6] === null) base[i][6] = i % 2 === 0; }
  if (version >= 7) {
    const info = bch(version, 0x1f25, 12);
    for (let i = 0; i < 18; i++) { const bit = !!(info >>> i & 1); base[Math.floor(i / 3)][n - 11 + i % 3] = bit; base[n - 11 + i % 3][Math.floor(i / 3)] = bit; }
  }
  const format = (g, m) => {
    const f = bch(m, 0x537, 10) ^ 0x5412;                       // level M is 00
    for (let i = 0; i < 15; i++) {
      const bit = !!(f >>> i & 1);
      if (i < 6) g[i][8] = bit; else if (i < 8) g[i + 1][8] = bit; else g[n - 15 + i][8] = bit;
      if (i < 8) g[8][n - 1 - i] = bit; else if (i < 9) g[8][7] = bit; else g[8][14 - i] = bit;
    }
    g[n - 8][8] = true;
  };
  format(base, 0);                                             // reserve the places
  const free = base.map(row => row.map(v => v === null));
  let k = 0;
  for (let right = n - 1, up = true; right > 0; right -= 2, up = !up) {
    if (right === 6) right = 5;
    for (let i = 0; i < n; i++) {
      const y = up ? n - 1 - i : i;
      for (const x of [right, right - 1]) if (free[y][x]) { base[y][x] = k < words.length * 8 && !!(words[k >> 3] >>> (7 - k % 8) & 1); k++; }
    }
  }
  const masked = m => { const g = base.map((row, y) => row.map((v, x) => free[y][x] ? v !== MASKS[m](y, x) : v)); format(g, m); return g; };
  if (mask !== undefined) return masked(mask);
  const score = g => {
    let s = 0, dark = 0;
    const lines = g.concat(g.map((_, x) => g.map(row => row[x])));
    lines.forEach(line => {
      let run = 1;
      for (let i = 1; i <= n; i++) { if (i < n && line[i] === line[i - 1]) run++; else { if (run >= 5) s += run - 2; run = 1; } }
      const t = line.map(v => v ? "1" : "0").join("");
      for (let i = t.indexOf("10111010000"); i >= 0; i = t.indexOf("10111010000", i + 1)) s += 40;
      for (let i = t.indexOf("00001011101"); i >= 0; i = t.indexOf("00001011101", i + 1)) s += 40;
    });
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
      if (g[y][x]) dark++;
      if (y && x && g[y][x] === g[y - 1][x] && g[y][x] === g[y][x - 1] && g[y][x] === g[y - 1][x - 1]) s += 3;
    }
    return s + 10 * Math.floor(Math.abs(dark * 20 - n * n * 10) / (n * n));
  };
  return MASKS.map((_, m) => masked(m)).map(g => [score(g), g]).sort((a, b) => a[0] - b[0])[0][1];
}

function svg(text) {
  const m = matrix(text), b = 4, side = m.length + 2 * b;
  const d = m.map((row, y) => row.map((v, x) => v ? `M${x + b},${y + b}h1v1h-1z` : "").join("")).join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${side} ${side}" shape-rendering="crispEdges"><rect width="100%" height="100%" fill="#fff"/><path d="${d}" fill="#000"/></svg>`;
}
root.knotlyQR = {matrix: matrix, svg: svg};
if (typeof module !== "undefined") module.exports = root.knotlyQR;
})(typeof globalThis !== "undefined" ? globalThis : this);
