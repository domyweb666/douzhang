// 自動走 20 趟，看會不會連續撲空、休息時有沒有東西可湊。用法：node sim.mjs
import fs from "node:fs";
const code = fs.readFileSync(new URL("./logic.js", import.meta.url), "utf8");
const L = new Function(code + ";return {makeWorld,newGame,walk,mix,ready,clue,dice,frontier,THING,MIX,FINDS,HOME,pair,ALL,isOpen}")();
const names = Object.values(L.THING).map(t => t[0]);
if (new Set(names).size !== names.length) throw Error("名字重複");
for (const m of L.MIX) for (const k of [m.a, m.b]) if (!L.THING[k]) throw Error("沒有這樣東西 " + k);
if (new Set(L.MIX.map(m => L.pair(m.a, m.b))).size !== L.MIX.length) throw Error("配方重複");
for (const f of L.FINDS) if (!L.MIX.some(m => m.a === f || m.b === f)) throw Error("用不到 " + f);
const GAMES = 1000;
function run(label, { long, skill, chase }, trips = 20) {
  let finds = 0, combos = 0, idle = 0, worst = 0, dryRuns = 0, firstMiss = 0, tiles = 0, firstCombo = 0;
  for (let s = 1; s <= GAMES; s++) {
    const w = L.makeWorld(s), g = L.newGame(s), r = L.dice(s + 9e5);
    let dry = 0, top = 0, first = 0;
    for (let n = 1; n <= trips; n++) {
      if (!chase) { const e = L.frontier(g); g.target = e[Math.floor(r() * e.length)]; }
      const got = L.walk(g, w, long, r).filter(x => x.find || x.base).length;
      if (n === 1 && !got) firstMiss++;
      dry = got ? 0 : dry + 1; top = Math.max(top, dry);
      const open = L.ready(g);
      if (!open.length) idle++;
      else if (r() < skill) { const m = L.clue(g); if (!L.mix(g, w, m.a, m.b).ok) throw Error("該成的沒成"); if (!first) first = n; }
    }
    finds += g.bag.filter(b => L.FINDS.includes(b)).length; combos += g.done.length; tiles += Object.keys(g.open).length - 1;
    worst = Math.max(worst, top); if (top >= 4) dryRuns++; firstCombo += first || trips;
  }
  const a = v => (v / GAMES).toFixed(1);
  console.log(`${label}｜${trips} 趟：開 ${a(tiles)} 格、發現 ${a(finds)}、湊成 ${a(combos)}、沒東西可湊的休息 ${a(idle)}、最長連續撲空 ${worst}、連續撲空 4 趟以上 ${(dryRuns / GAMES * 100).toFixed(1)}%、第一趟撲空 ${firstMiss}、第一次湊成在第 ${a(firstCombo)} 趟`);
}
run("照動靜走、25 分、猜中七成", { long: false, skill: .7, chase: true });
run("照動靜走、25 分、猜中四成", { long: false, skill: .4, chase: true });
run("亂走、25 分、猜中四成", { long: false, skill: .4, chase: false });
run("照動靜走、50 分、猜中七成", { long: true, skill: .7, chase: true });
run("照動靜走、25 分、猜中七成", { long: false, skill: .7, chase: true }, 60);
// 整張走完：每樣都拿得到、每個配方都湊得出來
for (let s = 1; s <= 200; s++) { const w = L.makeWorld(s), g = L.newGame(s), r = L.dice(s); for (let n = 0; n < 200; n++) { L.walk(g, w, false, r); const m = L.clue(g); if (m) L.mix(g, w, m.a, m.b); } if (g.done.length !== L.MIX.length || Object.keys(g.open).length !== 121) throw Error("走不完 " + s); }
console.log("整張走完：200 局都拿齊", L.FINDS.length, "樣發現、", L.MIX.length, "個配方");
