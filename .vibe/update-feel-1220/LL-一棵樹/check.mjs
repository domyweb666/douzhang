// 規則參考答案的自查：第 3 版的真存檔讀進來、合併、換物資、重跑。用法：node check.mjs
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
const L = createRequire(import.meta.url)("./logic.js");
const HERE = dirname(fileURLToPath(import.meta.url));
const load = (n) => JSON.parse(readFileSync(join(HERE, "測試存檔", n), "utf8"));
let bad = 0, ran = 0;
const ok = (name, yes, more = "") => { ran++; if (!yes) { bad++; console.log("✗", name, more); } else console.log("✓", name, more); };
const HOUR = 3600e3, NOW = 1798500000000;

// 紀錄 → 趟（開包多帶的不影響這裡要查的事，一律當 0；一天沒有超過 360 分鐘的）
function trips(state) {
  const out = [];
  for (const day of Object.keys(state.days).sort()) {
    let first = true;
    for (const b of [...state.days[day].beans].sort((x, y) => x.t - y.t)) {
      const m = b.len + (b.flow || 0);
      out.push({ key: "r" + b.start, time: b.t, tag: b.typeId, base: Math.floor(m), extra: 0, long: m >= 10, first: first && m >= 10 });
      if (m >= 10) first = false;
    }
  }
  return out;
}
// 現在（第 3 版）的倉庫：一個標籤一份，節點付的要扣；只有學過的技術才多給
function oldBalance(file, list) {
  const sheet = { ...L.empty(), nodes: file.nodes || {} }, sum = {};
  const add = (k, n) => { sum[k] = (sum[k] || 0) + n; };
  for (const t of list) add(t.tag, t.base + L.bonus(sheet, t));
  for (const p of Object.values(file.plots)) add(p.typeId, -p.paid);
  for (const n of Object.values(file.nodes || {})) for (const [k, v] of Object.entries(n.parts)) add(k, -v);
  for (const s of Object.values(file.swaps || {})) { add(s.from, -s.gave); add(s.to, s.got); }
  const goods = {};
  for (const [k, n] of Object.entries(sum)) goods[L.goodOfTag(k)] = (goods[L.goodOfTag(k)] || 0) + Math.max(0, n);
  return goods;
}

const files = {};
for (const name of ["tree-mid", "tree-join", "tree-all"]) {
  const file = load(name + ".tribe.v2.json"), list = trips(load(name + ".douzhang.v1.json"));
  files[name] = { file, list };
  const s = L.read(file), before = oldBalance(file, list), after = L.balance(s, list);
  ok(`${name}：每種物資都不比現在少`, Object.entries(before).every(([g, n]) => after[g] >= n), JSON.stringify(before) + " → " + JSON.stringify(after));
  ok(`${name}：房子一棟都沒少`, Object.keys(s.plots).length === Object.keys(file.plots).length);
  const again = L.read(JSON.parse(JSON.stringify(s)));
  ok(`${name}：存成第 4 版再讀、再讀，一樣`, L.deep(again) === L.deep(s) && L.deep(L.read(again)) === L.deep(s));
  ok(`${name}：跟自己的第 3 版再合一次，一樣（不會退兩次）`, L.deep(L.merge(s, L.read(file))) === L.deep(s) && L.deep(L.merge(L.read(file), s)) === L.deep(s));
  console.log("   開到第", L.openRows(s), "排，蓋好", Object.keys(L.built(s)).length, "樣，下一樣", JSON.stringify(L.pinned(s, list)));
}

// 一新一舊、兩台離線
{
  const { file, list } = files["tree-join"];
  const base = L.read(file), free = [...Array(36).keys()].filter((i) => !base.plots[i]);
  const rich = [...list, ...L.GOODS.map((g, i) => ({ key: "x" + i, time: NOW, tag: ["t1", "t2", "t3", "t4", "t5", "t99"][i], base: 5000, long: true }))];
  const pick = L.choices(base, rich).map((c) => c.item);
  const phone = L.build(base, rich, pick[0], free[0], "t2", NOW + 1);
  const pad = L.build(base, rich, pick[1], free[1], "t3", NOW + 2);
  const both = L.merge(phone, pad);
  ok("兩台離線各蓋一樣：都在", Object.keys(both.plots).length === Object.keys(base.plots).length + 2);
  ok("合併跟先後無關", L.deep(both) === L.deep(L.merge(pad, phone)));
  const twin = L.merge(phone, L.build(base, rich, pick[0], free[1], "t3", NOW + 2));
  ok("兩台各蓋同一樣：留一棟，另一棟的物資回來", L.total(L.raw(twin, rich)) === L.total(L.raw(phone, rich)));
  // 還沒更新的那台在舊版又點了一顆、換了一次、拆了一塊小東西
  const old = JSON.parse(JSON.stringify(file));
  old.nodes["tech:0:t1"] ??= { parts: { t1: 40 }, time: NOW + 3 };
  old.swaps[String(NOW + 4)] = { from: "t1", to: "t3", gave: 20, got: 10 };
  const mixed = L.merge(phone, L.read(old));
  ok("舊的那台點的節點不扣物資、換的照算", L.raw(mixed, rich).pigment === L.raw(phone, rich).pigment + 10);
  ok("新的那台蓋的還在", L.itemOf(mixed.plots[free[0]]) === pick[0]);
  const third = L.setPin(pad, "wisdom:2", NOW + 9), one = L.merge(L.merge(phone, third), L.read(old)), two = L.merge(phone, L.merge(third, L.read(old)));
  ok("三台：怎麼括都一樣", L.deep(one) === L.deep(two));
  ok("比自己新的第 5 版整檔不讀", L.read({ v: 5, plots: {} }) === null);
}
// 同一樣重複：搬走之後碰到舊檔不會兩棟都不見、蓋好的先於工地
{
  const all = [{ key: "x", time: NOW, tag: "t1", base: 5000, long: true }, { key: "y", time: NOW, tag: "t99", base: 5000, long: true }];
  const move = (s, from, to, now) => { const n = JSON.parse(JSON.stringify(s)); n.plots[to] = n.plots[from]; delete n.plots[from]; n.marks[from] = n.marks[to] = now; return n; };
  const one = L.build(L.empty(), all, "earth:1", 0, "t1", NOW), two = L.build(L.empty(), all, "earth:1", 5, "t1", NOW + 10);
  const pad = L.merge(two, one), phone = L.merge(move(one, 0, 7, NOW + 20), two);
  ok("兩台各蓋同一樣、一台搬走、各讀到對方的舊檔：還在", Object.keys(L.merge(phone, pad).plots).join() === "7" && L.deep(L.merge(phone, pad)) === L.deep(L.merge(pad, phone)));
  const late = { ...L.empty(), plots: { 0: one.plots[0] }, marks: { 0: NOW, 5: NOW + 10 } }, mixed = L.merge(pad, late);
  ok("還沒更新的那台留的是另一塊：合起來還有一棟", Object.keys(mixed.plots).join() === "5" && L.deep(mixed) === L.deep(L.merge(late, pad)));
  const gone = JSON.parse(JSON.stringify(two)); delete gone.plots[5]; gone.marks[5]++;
  ok("真的拆掉的（晚 1 毫秒）不會被舊檔蓋回來", !Object.keys(L.merge(gone, two).plots).length && !Object.keys(L.merge(two, gone).plots).length);
  const site = L.read({ v: 3, plots: { 3: { typeId: "t1", tier: 1, paid: 10, startedAt: NOW + 50 } } });
  ok("編號小、時刻晚的工地壓不掉蓋好的", Object.keys(L.merge(site, two).plots).join() === "5" && L.deep(L.merge(site, two)) === L.deep(L.merge(two, site)));
  const off = L.setPin(L.empty(), "", NOW), auto = L.setPin(off, L.AUTO, NOW - 9);
  ok("讓村民挑之後，別台舊的「不釘」蓋不回來", auto.pin.time === NOW + 1 && L.pinned(L.merge(off, auto), []).how === "auto" && L.pinned(off, []).how === "off");
  ok("寫壞的 pin 當沒有", L.read({ v: 4, pin: { item: "earth:0", time: NOW } }).pin === null && L.read({ v: 4, pin: { item: "auto", time: NOW } }).pin.item === "auto");
}
// 一個一個標籤玩到蓋完：總份數不多不少，只用一個標籤也蓋得完
for (const tags of [["t2"], ["t2", "t3"], ["t1", "t2", "t3", "t4", "t5"], ["t170"]]) {
  let s = L.empty(), list = [], spot = 0, n = 0, worst = 0;
  while (n < 5000 && L.pinned(s, list).how !== "done") {
    const time = NOW + n * HOUR, trip = { key: "r" + time, time, tag: tags[n % tags.length], base: 25, extra: [0, 0, 0, 5, 13][n % 5], long: true, first: n % 3 === 0 };
    const carry = L.plan(s, list), was = L.total(L.raw(s, list));
    if (carry) s.carry[trip.key] = carry;
    list.push(trip); n++;
    worst = Math.max(worst, Math.abs(L.total(L.raw(s, list)) - was - L.tripTotal(s, trip)));
    for (let pin = L.pinned(s, list); pin.item && !L.total(L.lacks(s, list, pin.item)); pin = L.pinned(s, list)) {
      if (spot >= 6 * L.landRows(s, 2)) { worst = 999; break; }
      s = L.build(s, list, pin.item, spot++, trip.tag, time);
    }
  }
  ok(`${tags.length} 個標籤（${tags[0]}…）蓋完 30 樣`, L.pinned(s, list).how === "done" && worst === 0, `${n} 趟；分配記了 ${Object.keys(s.carry).length} 筆、${JSON.stringify(s.carry).length} 字`);
}
// 價錢表：每一排六種物資各出現兩次，兩種都不一樣
for (let r = 1; r <= 5; r++) {
  const count = {};
  for (const g of L.GODS) { const p = Object.keys(L.basePrice(g + ":" + r)); if (p.length !== 2) bad++; for (const x of p) count[x] = (count[x] || 0) + 1; }
  ok(`第 ${r} 排六種物資各兩次`, L.GOODS.every((g) => count[g] === 2));
}
console.log(`\n${ran} 條，紅 ${bad} 條`);
process.exit(bad ? 1 : 0);
