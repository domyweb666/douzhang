// 部落接上地圖的檢查與模擬。用法：node sim.mjs [局數 200]
import fs from "node:fs";
const code = fs.readFileSync(new URL("./logic.js", import.meta.url), "utf8");
const L = new Function(code + ";return {makeWorld,newGame,walk,mix,ready,clue,dice,frontier,question,answer,FINDS,MIX,BUILD,CAMP,ALL,HOME,isOpen,camps,plans,price,level,build,raise,buyFood,looseLeft,teamEvery}")();
const must = (ok, why) => { if (!ok) throw Error(why); };
must(L.BUILD.every(b => L.MIX.some(m => m.id === b.from)), "有建築沒有來源");
const N = +(process.argv[2] || 200), T = 160, mid = a => [...a].sort((x, y) => x - y)[a.length >> 1];
// 每次休息：會蓋的人挑一樣蓋得起的（隨機），存錢的人什麼都不蓋
function shop(g, w, r) {
  for (;;) {
    const can = [...L.camps(g, w).filter(i => L.CAMP[L.level(g, i) + 1] && g.goods >= L.price(g, L.CAMP[L.level(g, i) + 1][2])).map(i => () => L.raise(g, w, i)),
      ...L.plans(g).filter(b => g.goods >= L.price(g, b.cost)).map(b => () => L.build(g, b.id))];
    if (!can.length) return;
    must(can[Math.floor(r() * can.length)](), "蓋得起卻沒蓋成");
  }
}
function run(label, spend, long) {
  const f = Array(T).fill(0), m = Array(T).fill(0), b = Array(T).fill(0), any = Array(T).fill(0), end = { fog: [], finds: [], mixes: [], built: [], team: [] }, at20 = { tiles: 0, finds: 0, mixes: 0, built: 0 };
  for (let s = 1; s <= N; s++) {
    const w = L.makeWorld(s), g = L.newGame(s), r = L.dice(s + 9e5), t = {};
    const count = () => Object.keys(g.built).length + Object.values(g.camp).reduce((a, x) => a + x, 0);
    for (let n = 0; n < T; n++) {
      if (spend && g.built.stall && !L.plans(g).length) L.buyFood(g);
      const seen = L.walk(g, w, long, r), got = seen.some(x => x.find);
      if (n === 0) must(got && L.ready(g).length, "第一趟撲空 " + s);
      if (L.looseLeft(g).length) must(g.dry <= 2, "連三趟沒發現 " + s);
      if (L.question(g)) L.answer(g, r() < .5 ? 0 : 1);
      let k = false;
      while (g.tries && L.ready(g).length && r() < .85) { const c = L.clue(g); k = L.mix(g, w, c.a, c.b).ok || k; }
      const was = count(); if (spend) shop(g, w, r);
      const up = count() > was;
      must(g.goods >= 0, "物資變負的");
      f[n] += got; m[n] += k; b[n] += up; any[n] += got || k || up;
      if (!t.fog && !L.frontier(g).length) t.fog = n + 1;
      if (!t.finds && L.FINDS.every(id => g.bag.includes(id))) t.finds = n + 1;
      if (!t.mixes && g.done.length === L.MIX.length) t.mixes = n + 1;
      if (!t.built && count() === L.BUILD.length + 10) t.built = n + 1;
      if (!t.team && L.teamEvery(g)) t.team = n + 1;
      if (n === 19) { at20.tiles += Object.keys(g.open).length - 1; at20.finds += g.bag.filter(x => L.FINDS.includes(x)).length; at20.mixes += g.done.length; at20.built += count(); }
    }
    must(L.FINDS.every(id => g.bag.includes(id)) && g.done.length === L.MIX.length || !spend, `走不完 ${s}`);
    for (const k in end) end[k].push(t[k] || 999);
  }
  console.log(`\n${label}\n第 20 趟：開 ${(at20.tiles / N).toFixed(1)} 格、發現 ${(at20.finds / N).toFixed(1)}、湊成 ${(at20.mixes / N).toFixed(1)}、蓋 ${(at20.built / N).toFixed(1)}`);
  console.log(`中位第幾趟（999＝沒到）：第二隊 ${mid(end.team)}、24 樣 ${mid(end.finds)}、28 配方 ${mid(end.mixes)}、霧散光 ${mid(end.fog)}、全蓋完 ${mid(end.built)}`);
  const pc = (a, i) => Math.round(a.slice(i, i + 10).reduce((x, y) => x + y, 0) / N * 10) + "%";
  for (let i = 0; i < T; i += 10) console.log(`${String(i + 1).padStart(3)}–${i + 10}：發現 ${pc(f, i)}、湊成 ${pc(m, i)}、蓋好 ${pc(b, i)}、任一 ${pc(any, i)}`);
}
run("25 分，有蓋", true, false);
run("25 分，都不蓋", false, false);
run("50 分，有蓋", true, true);
