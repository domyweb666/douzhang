// 原型（正式版稀度）的檢查與模擬。用法：node sim.mjs [局數 300] [a 地圖與 20 趟｜b 走到底，不給就全跑]
import fs from "node:fs";
const code = fs.readFileSync(new URL("./logic.js", import.meta.url), "utf8");
const L = new Function(code + ";return {makeWorld,newGame,walk,mix,ready,clue,dice,frontier,question,answer,isFixed,gap,around,xy,THING,MIX,FINDS,HOME,pair,ALL,isOpen}")();
const must = (ok, why) => { if (!ok) throw Error(why); };
const names = Object.values(L.THING).map(t => t[0]);
must(new Set(names).size === names.length, "名字重複");
for (const m of L.MIX) for (const k of [m.a, m.b]) must(L.THING[k], "沒有這樣東西 " + k);
must(new Set(L.MIX.map(m => L.pair(m.a, m.b))).size === L.MIX.length, "配方重複");
for (const f of L.FINDS) must(L.MIX.some(m => m.a === f || m.b === f), "用不到 " + f);
must(L.FINDS.length === 24 && L.FINDS.filter(L.isFixed).length === 10, "應該 24 樣、10 樣固定");

const part = process.argv[3];
if (part !== "b") {
// 一萬張地圖都合規格 2.3
let turns = 0;
for (let s = 1; s <= 10000; s++) {
  const w = L.makeWorld(s), at = k => L.ALL.filter(i => w[i].kind === k), finds = at("find"), camps = at("base");
  turns = Math.max(turns, w.turn + 1);
  must(finds.length === 10 && new Set(finds.map(i => w[i].id)).size === 10 && camps.length === 4, "數量不對 " + s);
  must(finds.every(a => finds.every(b => a === b || L.gap(a, b) >= 2)), "太擠 " + s);
  must(camps.every(a => L.gap(a, L.HOME) >= 3 && camps.every(b => a === b || L.gap(a, b) >= 5)), "平地太近 " + s);
  must(L.around(L.HOME).some(i => w[i].id === "traveler"), "旅人不在家旁邊 " + s);
}
console.log("10,000 張地圖都合格，最多試", turns, "次");
}

const q = (a, p) => [...a].sort((x, y) => x - y)[Math.floor(a.length * p)], mean = a => (a.reduce((x, y) => x + y, 0) / a.length).toFixed(1);
const GAMES = +(process.argv[2] || 300);
function run(label, { long = false, skill = .7, wander = false }, trips) {
  const out = { tiles: [], finds: [], combos: [], can: [], dry: [], events: [], first: [], full: [] };
  for (let s = 1; s <= GAMES; s++) {
    const w = L.makeWorld(s), g = L.newGame(s), r = L.dice(s + 9e5);
    let can = 0, top = 0, first = 0, events = 0, n = 0, full = 0;
    while (n < trips && L.frontier(g).length) {
      n++;
      if (wander || n === 1) { const e = L.frontier(g); g.target = e[Math.floor(r() * e.length)]; } // 第一趟隨便點哪一格都要有收穫
      const loose = L.FINDS.some(id => !L.isFixed(id) && !g.bag.includes(id)), seen = L.walk(g, w, long, r);
      if (n === 1) must(seen.some(x => x.find) && L.ready(g).length, "第一趟撲空或湊不成 " + s);
      if (loose) must(g.dry <= 2, "連續三趟沒發現 " + s);
      if (seen.some(x => x.find || x.base || x.track)) events++;
      if (g.bag.filter(b => L.FINDS.includes(b)).length === 24) full ||= n; else top = Math.max(top, g.dry);
      if (L.question(g)) L.answer(g, r() < .5 ? 0 : 1);
      if (L.ready(g).length) { can++; if (r() < skill) { const m = L.clue(g); must(L.mix(g, w, m.a, m.b).ok, "該成的沒成"); first ||= n; } }
    }
    if (!L.frontier(g).length) must(L.FINDS.every(id => g.bag.includes(id)), `地圖走完了還有拿不到的 ${s}`);
    out.tiles.push(Object.keys(g.open).length - 1); out.finds.push(g.bag.filter(b => L.FINDS.includes(b)).length); out.combos.push(g.done.length);
    out.can.push(can / n * 100); out.dry.push(top); out.events.push(events / n * 100); out.first.push(first || trips); out.full.push(full || trips);
  }
  console.log(`${label}｜${trips} 趟：開 ${mean(out.tiles)} 格、發現 ${mean(out.finds)}、湊成 ${mean(out.combos)}；休息時有東西湊得成 ${mean(out.can)}%；有事發生 ${mean(out.events)}%；最長連續沒發現 中位 ${q(out.dry, .5)}、最差一成 ${q(out.dry, .9)}；第一次湊成在第 ${mean(out.first)} 趟；24 樣到齊 中位第 ${q(out.full, .5)} 趟`);
}
if (part !== "b") {
run("只按開始、25 分", {}, 20);
run("只按開始、25 分、猜中四成", { skill: .4 }, 20);
run("亂點、25 分", { wander: true }, 20);
run("只按開始、50 分", { long: true }, 20);
}
if (part !== "a") {
run("只按開始、25 分", {}, 100);
run("只按開始、50 分", { long: true }, 100);
run("亂點、25 分", { wander: true }, 100);
for (let s = 1; s <= 200; s++) {
  const w = L.makeWorld(s), g = L.newGame(s), r = L.dice(s);
  for (let n = 0; n < 250; n++) { L.walk(g, w, false, r); if (L.question(g)) L.answer(g, 0); const m = L.clue(g); if (m) L.mix(g, w, m.a, m.b); }
  must(g.done.length === L.MIX.length && Object.keys(g.open).length === 121, `走不完 ${s}：${g.done.length} 個配方、${Object.keys(g.open).length} 格、${g.bag.length} 樣`);
}
console.log("整張走完：200 局都拿齊", L.FINDS.length, "樣發現、", L.MIX.length, "個配方");
}
