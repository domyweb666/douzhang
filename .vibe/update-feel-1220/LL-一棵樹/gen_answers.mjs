// 拿 logic.js 跑出隨機的幾局，印成 Swift 測試要對的答案（DouzhangTests/GroveAnswers*.swift）。答案只准從這裡來。
// 用法：node gen_answers.mjs（改了 logic.js 再跑一次）
import { readFileSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
const L = createRequire(import.meta.url)("./logic.js");
const NOW = 1798500000000, MIN = 60000, DAY = 1440 * MIN, TAGS = ["t1", "t2", "t3", "t4", "t5", "t6", "t7"];
const OUT = new URL("../../../ios-native/DouzhangTests/", import.meta.url);
let seed = 20261229;
const rnd = (n) => { seed = (Math.imul(seed, 1103515245) + 12345) >>> 0; return Math.floor((seed / 4294967296) * n); };
const one = (list) => list[rnd(list.length)];

// 開包：照 SackDice、SackRule（JJ-科技樹改法/sim_sack.py）。多帶幾份只跟編號與分鐘有關
function roll(key) {
  let h = 2166136261;
  for (const c of "sack1:" + key) h = Math.imul(h ^ c.charCodeAt(0), 16777619) >>> 0;
  const a = (h + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), a | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) % 10000;
}
const RATE = [[10, 150, 400, 1800], [15, 200, 500, 2000], [25, 300, 700, 2200], [45, 400, 800, 2300], [60, 450, 850, 2350], [90, 500, 900, 2400]];
function sacks(trips) {
  let run = 0;
  for (const t of trips) {
    if (!t.long) continue;
    const [, s, a, b] = RATE.filter((r) => t.base >= r[0]).pop(), n = roll(t.key);
    let more = n < s ? 100 : n < s + a ? 50 : n < s + a + b ? 20 : 0;
    if (more) run = 0; else if (++run % 4 === 0) more = 20;
    t.extra = Math.floor((t.base * more + 99) / 100);
  }
}

function round(k) {
  const s = L.empty(), rows = 1 + (k % 5), trips = [], at = () => NOW + rnd(8) * DAY / 2;
  let plot = 0;
  for (const item of L.ITEMS.filter((it) => L.split(it).tier <= rows && rnd(10) < [0, 3, 6, 9][k % 4])) {
    const time = at(), { g, tier } = L.split(item), base = L.basePrice(item);
    const parts = Object.fromEntries(Object.entries(base).map(([good, n]) => [good, Math.ceil(n * (1 - rnd(4) / 10))]));
    s.plots[plot] = g < 5 && rnd(3) === 0
      ? { typeId: TAGS[g], tier, paid: [100, 300, 600, 900, 1200][tier - 1], startedAt: time, doneAt: time }
      : { typeId: one(TAGS), tier, item, paid: L.total(parts), parts, startedAt: time, doneAt: time };
    s.marks[plot++] = time;
  }
  if (k % 3 === 0) { const time = at(); s.plots[plot] = { typeId: "t6", tier: 1 + rnd(rows), paid: 100, startedAt: time, cost: undefined }; s.marks[plot++] = time; }
  const next = L.ITEMS.find((it) => !L.built(s)[it] && L.split(it).g < 5);
  if (k % 2 && next) { const { g, tier } = L.split(next); s.plots[plot] = { typeId: TAGS[g], tier, paid: 30, startedAt: NOW }; s.marks[plot++] = NOW; }
  for (const key of ["tech:3:t2", "tech:3:t6", "tech:2:t1", "tech:2:t7", "tech:4:t1", "join:almanac", "learn:1:t4", "rite:0:t1"])
    if (rnd(3) === 0) s.nodes[key] = { parts: { t1: 40 }, time: at() };
  for (let i = 0; i < k % 4; i++) s.swaps[String(NOW + i)] = { from: one([...TAGS, ...L.GOODS]), to: one([...TAGS, ...L.GOODS]), gave: 20, got: 10 };
  for (let day = 0; day < 4; day++) for (let i = 0; i < 1 + rnd(4); i++) {
    const start = NOW + day * DAY + i * 90 * MIN + rnd(1000), base = one([5, 9, 10, 25, 25, 45, 60, 90]), key = "r" + start;
    trips.push({ key, time: start + base * MIN, tag: one(TAGS), base, extra: 0, long: base >= 10, first: false, day });
    if (rnd(2)) { const [a, b] = [one(L.GOODS), one(L.GOODS)]; s.carry[key] = a === b ? [[a, 1 + rnd(40)]] : [[a, 1 + rnd(40)], [b, 1 + rnd(40)]]; }
  }
  for (let day = 0; day < 4; day++) { const t = trips.find((x) => x.day === day && x.long); if (t) t.first = true; }
  sacks(trips);
  const pin = [null, "", "auto", one(L.ITEMS)][k % 4];
  if (pin !== null) s.pin = { item: pin, time: NOW };
  const file = JSON.parse(JSON.stringify(s)), sheet = L.read(file), found = L.pinned(sheet, trips);
  const list = (o) => L.GOODS.map((g) => o[g] ?? 0), have = L.built(sheet), top = L.openRows(sheet);
  const state = (it) => have[it] ? "b" : L.siteOf(sheet, it) ? "s" : L.split(it).tier > top ? "l" : L.total(L.lacks(sheet, trips, it)) ? "o" : "r";
  return { file, trips: trips.map((t) => [t.day, +t.key.slice(1), t.tag, t.base]),
    raw: list(L.raw(sheet, trips)), bonus: trips.map((t) => L.bonus(sheet, t)), extra: trips.map((t) => t.extra),
    open: top, land: [2, 3, 4, 5, 6].map((n) => L.landRows(sheet, n)), how: found.how, item: found.item ?? "",
    plan: L.plan(sheet, trips) ?? [], cells: L.ITEMS.map(state).join(""),
    price: [0, 1, 2, 3, 4, 5].flatMap((t) => L.GODS.map((g) => Object.values(L.price(g + ":" + t, have)))) };
}

const HEAD = `/// 由 .vibe/update-feel-1220/LL-一棵樹/gen_answers.mjs 跑 logic.js 產生，不手改。
/// 這裡紅了先看是不是規則改了：要改答案就改 logic.js 再跑一次。一局一筆 JSON：file 是擺法檔，
/// trips 是 [第幾天, 開始, 標籤, 幾分]，price 是六位神的小東西到第 5 棟、主副各幾份，其他是要對上的。
`;
for (let part = 0; part < 4; part++) {
  let text = HEAD + `enum GroveAnswers${part + 1} {\n    static let rounds = [\n`;
  for (let k = part * 2; k < part * 2 + 2; k++)
    text += '        """\n' + JSON.stringify(round(k)).match(/.{1,88}/g).map((x) => "        " + x).join("\\\n") + '\n        """,\n';
  writeFileSync(new URL(`GroveAnswers+${part + 1}.swift`, OUT), text + "    ]\n}\n");
}
