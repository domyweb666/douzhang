// CC 科技樹原型的規則。畫面（src.html）與試算（sim.cjs）共用，不碰 DOM。
// 數字都是示意，寫正式規格時再用試算對。
// 價錢是「新價錢」：app 現在的房子是 100／900／2400／4800／9600，試算出來空窗太長（sim.cjs 兩種都跑）
const BUILD = [100, 300, 600, 900, 1200]; // 蓋房子
const LEARN = [0, 50, 80, 120, 150]; // 學會蓋法，第一棟開局就會
const TECH = [40, 120, 220, 320, 400]; // 技術分支
const RITE = [30, 90, 160, 240, 300]; // 祭典分支
const SMALL = 50, POMO = 25, PER_DAY = 2, COLS = 6, ROWS = 6, DISC_CAP = 30, FOLK_MAX = 8;
const ERA_MIN = [0, 1200, 4800, 12000, 30000]; // 0／20／80／200／500 小時
const ERA_ROWS = [2, 3, 4, 5, 6];
const ERA_SHOWN = [4, 4, 5, 6, 6];
const ERA_NAME = ["石器", "農耕", "青銅", "鐵器", "城邦"];

// fx：disc 自己這條線的房子便宜幾成（百分比）、allDisc 所有線、small 自己的小東西價錢、allSmall 所有小東西、
// learnHalf 自己這條線學蓋法半價、allLearnHalf 所有線、per 用這個標籤專注每顆多幾份、daily 每天第一顆多幾份、
// swap 幾份換一份、folk 多幾個村民
const GODS = [
  {
    key: "earth", tag: "一般", god: "大地", res: "穀子", color: "#f04438", small: ["麥田", "wheat"],
    trunk: [["農田", "field"], ["水井", "well"], ["倉庫", "barn"], ["水車磨坊", "mill"], ["市集", "market"]],
    tech: [
      ["輪耕", "麥田只要 30 份", { small: 30 }],
      ["引水", "大地的房子便宜一成", { disc: 10 }],
      ["存糧", "每天第一顆番茄多 10 份", { daily: 10 }],
      ["磨麵", "用「一般」專注，每顆多 3 份", { per: 3 }],
      ["以物易物", "物資 2 份可以換別種 1 份", { swap: 2 }],
    ],
    rite: [
      ["播種祭", "地上長出小花", "flowers"],
      ["祈雨", "部落偶爾下一陣雨", "rain"],
      ["豐收祭", "村民不時舉手歡呼", "cheer"],
      ["麵包節", "大地的房子冒炊煙", "smoke"],
      ["趕集", "多兩個外地人來逛", "visitors"],
    ],
  },
  {
    key: "forge", tag: "工作", god: "鍛造", res: "石頭", color: "#e58bb8", small: ["石堆", "rock"],
    trunk: [["石斧", "axe"], ["窯", "kiln"], ["工坊", "workshop"], ["鐵匠鋪", "smithy"], ["大熔爐", "foundry"]],
    tech: [
      ["磨利", "石堆只要 30 份", { small: 30 }],
      ["燒窯", "鍛造的房子便宜一成", { disc: 10 }],
      ["模具", "鍛造這條線學蓋法半價", { learnHalf: 1 }],
      ["鼓風", "用「工作」專注，每顆多 3 份", { per: 3 }],
      ["精鋼", "所有線的房子再便宜半成", { allDisc: 5 }],
    ],
    rite: [
      ["打火石", "營火燒得更旺", "bonfire"],
      ["開窯", "鍛造的房子冒煙", "smoke"],
      ["打鐵聲", "部落裡不時迸出火星", "sparks"],
      ["鑄鐘", "部落邊掛起一排燈籠", "lanterns"],
      ["熔爐之夜", "鍛造的房子發亮", "glow"],
    ],
  },
  {
    key: "wisdom", tag: "閱讀", god: "智慧", res: "顏料", color: "#f2803a", small: ["圖騰", "totem"],
    trunk: [["壁畫", "mural"], ["結繩記事", "knots"], ["文字石板", "tablet"], ["抄書房", "scriptorium"], ["圖書館", "library"]],
    tech: [
      ["調色", "圖騰只要 30 份", { small: 30 }],
      ["記事", "智慧的房子便宜一成", { disc: 10 }],
      ["講古", "每天第一顆番茄多 10 份", { daily: 10 }],
      ["抄寫", "用「閱讀」專注，每顆多 3 份", { per: 3 }],
      ["藏書", "所有線學蓋法半價", { allLearnHalf: 1 }],
    ],
    rite: [
      ["彩繪", "部落邊插上彩旗", "flags"],
      ["說書夜", "地上飄著螢火", "fireflies"],
      ["放鳥", "天上有鳥飛過", "birds"],
      ["放風箏", "天上多一只風箏", "kite"],
      ["開館", "天邊掛一道彩虹", "rainbow"],
    ],
  },
  {
    key: "stars", tag: "學習", god: "星辰", res: "木頭", color: "#f5b81c", small: ["柴堆", "woodpile"],
    trunk: [["曆法石", "sunstone"], ["算數板", "abacus"], ["觀星台", "observatory"], ["渾天儀", "armillary"], ["天文塔", "skytower"]],
    tech: [
      ["劈柴", "柴堆只要 30 份", { small: 30 }],
      ["曆法", "星辰的房子便宜一成", { disc: 10 }],
      ["晨星", "每天第一顆番茄多 10 份", { daily: 10 }],
      ["算數", "用「學習」專注，每顆多 3 份", { per: 3 }],
      ["天文", "所有線的房子再便宜半成", { allDisc: 5 }],
    ],
    rite: [
      ["數星星", "天上有星星在閃", "stars"],
      ["流星", "不時劃過一顆流星", "meteor"],
      ["觀星夜", "天頂多一道極光", "aurora"],
      ["看雲", "多兩朵雲慢慢飄", "clouds"],
      ["點燈", "星辰的房子發亮", "glow"],
    ],
  },
  {
    key: "strength", tag: "運動", god: "力量", res: "獸皮", color: "#6fae4e", small: ["皮帳", "tent"],
    trunk: [["狩獵場", "range"], ["馬廄", "stable"], ["競技場", "arena"], ["武器庫", "armory"], ["凱旋門", "arch"]],
    tech: [
      ["鞣皮", "皮帳只要 30 份", { small: 30 }],
      ["圍獵", "力量的房子便宜一成", { disc: 10 }],
      ["壯丁", "多一個村民", { folk: 1 }],
      ["操練", "用「運動」專注，每顆多 3 份", { per: 3 }],
      ["凱旋", "再多兩個村民", { folk: 2 }],
    ],
    rite: [
      ["戰舞", "村民不時跳起來", "dance"],
      ["賽跑", "有人在部落裡跑來跑去", "runner"],
      ["競技", "村民不時舉手歡呼", "cheer"],
      ["擊鼓", "部落裡不時迸出火星", "sparks"],
      ["遊行", "部落邊插上彩旗", "flags"],
    ],
  },
  {
    key: "nameless", tag: "自訂", god: "無名", res: "陶土", color: "#8a7fd6", small: ["陶罐", "pot"],
    trunk: [["小屋", "hut"], ["長屋", "longhouse"], ["石屋", "stonehouse"], ["瓦房", "tilehouse"], ["塔樓", "tower"]],
    tech: [
      ["揉土", "陶罐只要 30 份", { small: 30 }],
      ["夯土", "無名的房子便宜一成", { disc: 10 }],
      ["炊煙", "每天第一顆番茄多 10 份", { daily: 10 }],
      ["燒瓦", "用「自訂」專注，每顆多 3 份", { per: 3 }],
      ["巧手", "所有小東西只要 30 份", { allSmall: 30 }],
    ],
    rite: [
      ["種花", "地上長出小花", "flowers"],
      ["喬遷", "天上飄下花瓣", "petals"],
      ["上樑", "蓋好房子時放煙火", "fireworks"],
      ["守夜", "地上飄著螢火", "fireflies"],
      ["塔頂點燈", "部落邊掛起一排燈籠", "lanterns"],
    ],
  },
];
// 「合」的節點：兩條線各蓋到某一棟才出現，兩種物資各付一半
const JOINS = [
  { name: "犁", text: "大地與鍛造的房子再便宜半成", need: [[0, 1], [1, 1]], cost: 200, fx: { pair: 5 } },
  { name: "曆書", text: "每天第一顆番茄再多 10 份", need: [[2, 1], [3, 1]], cost: 200, fx: { daily: 10 } },
  { name: "慶典", text: "多兩個村民，蓋好房子時放煙火", need: [[4, 1], [5, 1]], cost: 200, fx: { folk: 2 }, show: "fireworks" },
];

const flags = () => GODS.map(() => [false, false, false, false, false]);
function fresh() {
  return {
    earned: GODS.map(() => 0), spent: GODS.map(() => 0), swapped: GODS.map(() => 0),
    plots: Array(COLS * ROWS).fill(null),
    learned: GODS.map(() => [true, false, false, false, false]), tech: flags(), rite: flags(),
    joins: JOINS.map(() => false), n: 0, tag: 0,
  };
}
const whole = (x) => Math.ceil(x - 1e-9);
const done = (p) => !!p && p.paid >= p.cost;
const bal = (s, g) => s.earned[g] + s.swapped[g] - s.spent[g] - s.plots.reduce((a, p) => a + (p && p.g === g ? p.paid : 0), 0);
const minutes = (s) => s.n * POMO;
const era = (s) => ERA_MIN.reduce((a, m, i) => (minutes(s) >= m ? i : a), 0);
const day = (s) => Math.floor(s.n / PER_DAY) + 1;
const has = (s, g, t) => s.plots.some((p) => p && p.big && p.g === g && p.tier === t && done(p));
const siteOf = (s, g) => s.plots.find((p) => p && p.big && p.g === g && !done(p));
const standing = (s, g, t) => s.plots.some((p) => p && p.big && p.g === g && p.tier === t);

// 把學會的技術與「合」的效果加起來
function sum(s, key, g) {
  let total = 0;
  GODS.forEach((god, i) => god.tech.forEach((t, r) => {
    if (s.tech[i][r] && t[2][key] && (g === undefined || g === i)) total += t[2][key];
  }));
  if (g === undefined) JOINS.forEach((j, i) => { if (s.joins[i] && j.fx[key]) total += j.fx[key]; });
  return total;
}
function disc(s, g) {
  const pair = JOINS.reduce((a, j, i) => a + (s.joins[i] && j.fx.pair && j.need.some((n) => n[0] === g) ? j.fx.pair : 0), 0);
  return Math.min(DISC_CAP, sum(s, "disc", g) + sum(s, "allDisc") + pair);
}
const buildCost = (s, g, t) => whole(BUILD[t] * (100 - disc(s, g)) / 100);
const learnCost = (s, g, t) => whole(LEARN[t] / (sum(s, "learnHalf", g) || sum(s, "allLearnHalf") ? 2 : 1));
function smallCost(s, g) {
  const own = GODS[g].tech.find((t, r) => s.tech[g][r] && t[2].small);
  return Math.min(SMALL, own ? own[2].small : SMALL, sum(s, "allSmall") ? 30 : SMALL);
}
const swapRate = (s) => { const r = sum(s, "swap"); return r || 0; };
function folkWant(s) {
  return Math.min(FOLK_MAX, 1 + Math.floor(s.plots.filter(done).length / 2) + sum(s, "folk"));
}

// 節點狀態。col：trunk／tech／rite
// trunk：locked（上一棟沒蓋好）→ open（可以學）→ learned（學會、還沒動工）→ site（蓋到一半）→ built
// tech／rite：locked（旁邊那棟沒蓋好）→ open → done
function stateOf(s, g, col, r) {
  if (col === "trunk") {
    if (has(s, g, r)) return "built";
    if (standing(s, g, r)) return "site";
    if (s.learned[g][r]) return "learned";
    return r === 0 || has(s, g, r - 1) ? "open" : "locked";
  }
  if (s[col][g][r]) return "done";
  return has(s, g, r) ? "open" : "locked";
}
const costOf = (s, g, col, r) => (col === "trunk" ? learnCost(s, g, r) : col === "tech" ? TECH[r] : RITE[r]);
function light(s, g, col, r) {
  if (stateOf(s, g, col, r) !== "open") return false;
  const cost = costOf(s, g, col, r);
  if (bal(s, g) < cost) return false;
  s.spent[g] += cost;
  (col === "trunk" ? s.learned : s[col])[g][r] = true;
  return true;
}
const joinOpen = (s, i) => !s.joins[i] && JOINS[i].need.every(([g, t]) => has(s, g, t));
const joinPay = (s, i) => JOINS[i].need.every(([g]) => bal(s, g) >= JOINS[i].cost / 2);
function lightJoin(s, i) {
  if (!joinOpen(s, i) || !joinPay(s, i)) return false;
  JOINS[i].need.forEach(([g]) => { s.spent[g] += JOINS[i].cost / 2; });
  s.joins[i] = true;
  return true;
}
// 這位神點亮幾顆（主幹算蓋好的）
const lit = (s, g) => [0, 1, 2, 3, 4].reduce((a, r) => a + (has(s, g, r) ? 1 : 0) + (s.tech[g][r] ? 1 : 0) + (s.rite[g][r] ? 1 : 0), 0);
// 現在點得起的節點
function ready(s) {
  const out = [];
  GODS.forEach((god, g) => ["trunk", "tech", "rite"].forEach((col) => [0, 1, 2, 3, 4].forEach((r) => {
    if (stateOf(s, g, col, r) === "open" && bal(s, g) >= costOf(s, g, col, r)) out.push({ g, col, r, cost: costOf(s, g, col, r) });
  })));
  JOINS.forEach((j, i) => { if (joinOpen(s, i) && joinPay(s, i)) out.push({ join: i, cost: j.cost }); });
  return out;
}
// 下一棟可以動工的（學會了、還沒有、這條線沒有別的工地）
function nextBuild(s, g) {
  if (siteOf(s, g)) return -1;
  const t = [0, 1, 2, 3, 4].find((r) => !standing(s, g, r));
  return t !== undefined && s.learned[g][t] ? t : -1;
}
// 下一棟還沒學會的（給空地清單寫「要先學會」）
function nextUnlearned(s, g) {
  if (siteOf(s, g)) return -1;
  const t = [0, 1, 2, 3, 4].find((r) => !standing(s, g, r));
  return t !== undefined && !s.learned[g][t] ? t : -1;
}
function place(s, idx, g, big, tier) {
  const cost = big ? buildCost(s, g, tier) : smallCost(s, g);
  const paid = Math.min(bal(s, g), cost);
  if (paid <= 0 || s.plots[idx]) return null;
  s.plots[idx] = { g, big, tier: big ? tier : 0, paid, cost };
  return s.plots[idx];
}
function give(s, idx) {
  const p = s.plots[idx];
  const amount = Math.min(bal(s, p.g), p.cost - p.paid);
  p.paid += amount;
  return amount;
}
const canDrop = (s, idx) => { const p = s.plots[idx]; return !(p.big && done(p) && s.plots.some((q) => q && q.big && q.g === p.g && q.tier > p.tier)); };
function drop(s, idx) { const p = s.plots[idx]; s.plots[idx] = null; return p; }
function earn(s, g) {
  const before = era(s);
  const bonus = sum(s, "per", g) + (s.n % PER_DAY === 0 ? sum(s, "daily") : 0);
  s.earned[g] += POMO + bonus;
  s.n += 1;
  return { gain: POMO + bonus, bonus, eraUp: era(s) > before };
}
function swap(s, from, to, amount) {
  const rate = swapRate(s);
  if (!rate || from === to || bal(s, from) < rate * amount) return false;
  s.swapped[from] -= rate * amount;
  s.swapped[to] += amount;
  return true;
}
function shows(s) {
  const out = {};
  GODS.forEach((god, g) => god.rite.forEach((t, r) => { if (s.rite[g][r]) (out[t[2]] = out[t[2]] || []).push(g); }));
  JOINS.forEach((j, i) => { if (s.joins[i] && j.show) (out[j.show] = out[j.show] || []).push(-1); });
  return out;
}

if (typeof module !== "undefined") {
  module.exports = {
    BUILD, LEARN, TECH, RITE, SMALL, POMO, PER_DAY, COLS, ROWS, ERA_MIN, ERA_ROWS, ERA_NAME, GODS, JOINS,
    fresh, bal, era, day, has, siteOf, stateOf, costOf, light, lightJoin, lit, ready, nextBuild, place, give,
    earn, swap, buildCost, smallCost, folkWant, done, minutes,
  };
}
