// 節奏試算：照規則（logic.js）跑幾種人，看多久有一顆可以點、有沒有長空窗。用法：node sim.cjs
const L = require("./logic.js");

// 玩法：每收一顆就把點得起的節點由便宜到貴點掉；剩下的物資送去工地，沒有工地就動工下一棟。
function play(name, perWeek, mix, weeks) {
  const s = L.fresh();
  const events = []; // { day, kind: "node" | "house", what }
  const total = mix.reduce((a, b) => a + b, 0);
  let slot = 0;
  const pomos = perWeek * weeks;
  for (let i = 0; i < pomos; i++) {
    // 照比例輪標籤
    slot = (slot + 1) % total;
    let g = 0, acc = 0;
    for (let k = 0; k < mix.length; k++) { acc += mix[k]; if (slot < acc) { g = k; break; } }
    L.earn(s, g);
    const dayNo = Math.floor(i / perWeek) * 7 + Math.floor((i % perWeek) / 2) + 1;
    for (;;) {
      const list = L.ready(s).filter((n) => n.join === undefined).sort((a, b) => a.cost - b.cost);
      if (!list.length) break;
      const n = list[0];
      L.light(s, n.g, n.col, n.r);
      events.push({ day: dayNo, kind: "node", what: n.col === "trunk" ? L.GODS[n.g].trunk[n.r][0] + "的蓋法" : L.GODS[n.g][n.col][n.r][0] });
    }
    L.JOINS.forEach((j, k) => { if (L.lightJoin(s, k)) events.push({ day: dayNo, kind: "node", what: j.name }); });
    L.GODS.forEach((god, gg) => {
      let site = s.plots.findIndex((p) => p && p.big && p.g === gg && !L.done(p));
      if (site < 0) {
        const t = L.nextBuild(s, gg);
        if (t >= 0 && L.bal(s, gg) > 0) {
          site = s.plots.findIndex((p) => !p);
          L.place(s, site, gg, true, t);
        }
      } else if (L.bal(s, gg) > 0) L.give(s, site);
      if (site >= 0 && L.done(s.plots[site]) && !s.plots[site].told) {
        s.plots[site].told = true;
        events.push({ day: dayNo, kind: "house", what: god.trunk[s.plots[site].tier][0] });
      }
    });
  }
  const days = weeks * 7;
  const nodes = events.filter((e) => e.kind === "node");
  const houses = events.filter((e) => e.kind === "house");
  const first14 = events.filter((e) => e.day <= 14).length;
  const all = events.map((e) => e.day).sort((a, b) => a - b);
  let gap = 0, gapAt = 0, prev = 0;
  [...all, days].forEach((d) => { if (d - prev > gap) { gap = d - prev; gapAt = prev; } prev = d; });
  console.log(`\n■ ${name}（一週 ${perWeek} 顆，${weeks} 週）`);
  console.log(`  前 14 天：${first14} 件事（點亮或蓋好）`);
  console.log(`  ${weeks} 週：點亮 ${nodes.length} 顆、蓋好 ${houses.length} 棟`);
  console.log(`  最長的空窗：${gap} 天（從第 ${gapAt} 天起）`);
  console.log(`  蓋好的日子：${houses.map((e) => `第${e.day}天 ${e.what}`).join("、") || "沒有"}`);
  const byWeek = Array.from({ length: Math.min(weeks, 12) }, (_, w) => events.filter((e) => e.day > w * 7 && e.day <= (w + 1) * 7).length);
  console.log(`  前 ${byWeek.length} 週每週幾件：${byWeek.join(" ")}`);
}

const OLD = { BUILD: [100, 900, 2400, 4800, 9600], LEARN: [0, 90, 240, 480, 960], TECH: [40, 300, 900, 1800, 3600], RITE: [30, 250, 800, 1500, 3000] };
if (process.argv[2] === "old") { Object.keys(OLD).forEach((k) => L[k].splice(0, 5, ...OLD[k])); console.log("＝＝ 舊價錢 ＝＝"); } else console.log("＝＝ 新價錢（原型用的） ＝＝");
console.log(`一條線全部點完：${[L.BUILD, L.LEARN, L.TECH, L.RITE].flat().reduce((a, b) => a + b, 0)} 份`);
play("只用一個標籤的人", 8, [1, 0, 0, 0, 0, 0], 26);
play("三個標籤 5:3:2 的人", 8, [5, 3, 2, 0, 0, 0], 26);
play("五個標籤平均的人", 8, [1, 1, 1, 1, 1, 0], 26);
play("重度：一天 2 小時、五個標籤", 34, [3, 3, 2, 1, 1, 0], 26);
