// 把原型的規則（logic.js）跑出幾組局面，印成 Swift 測試要對的答案。答案只准從這裡來，不手抄。
// 用法：node gen_answers.mjs（改了 logic.js 再跑一次）；node gen_answers.mjs --check 只檢查不寫檔。
import fs from "node:fs";
const code = fs.readFileSync(new URL("./logic.js", import.meta.url), "utf8");
// logic.js 的 module.exports 沒有帶 disc、joinOpen、shows 這幾個，所以整份讀進來自己拿（gen_swift.mjs 的做法）
const L = new Function(code + `;return {BUILD,LEARN,TECH,RITE,SMALL,DISC_CAP,FOLK_MAX,GODS,JOINS,
  fresh,whole,done,bal,has,siteOf,standing,sum,disc,buildCost,smallCost,swapRate,folkWant,stateOf,costOf,
  light,joinOpen,lightJoin,lit,ready,nextBuild,place,give,swap,shows}`)();
const root = new URL("../../../ios-native/DouzhangTests/", import.meta.url);

// 六位神對到 app 的標籤編號：五個預設標籤，加一個自訂標籤（無名之神）
const IDS = ["t1", "t2", "t3", "t4", "t5", "c1"];
const JOIN_IDS = ["plow", "almanac", "feast"];
const COLS = ["trunk", "tech", "rite"], KEY = { trunk: "learn", tech: "tech", rite: "rite" }, ROWS = [0, 1, 2, 3, 4];
const LETTER = { locked: "l", open: "o", learned: "k", site: "s", built: "b", done: "d" };

// ---- 一局：照 logic.js 的動作走，順便記下每一顆付了多少（Swift 那邊要照這個排存檔）
function game(earned) {
  const s = L.fresh();
  earned.forEach((n, g) => { s.earned[g] = n; });
  return { s, nodes: [], swaps: [] };
}
function light(G, g, col, r) {
  const cost = L.costOf(G.s, g, col, r);
  if (!L.light(G.s, g, col, r)) throw Error(`點不了：${IDS[g]} ${col} ${r}`);
  G.nodes.push([`${KEY[col]}:${r}:${IDS[g]}`, { [IDS[g]]: cost }]);
}
function join(G, i) {
  if (!L.lightJoin(G.s, i)) throw Error("合不了：" + JOIN_IDS[i]);
  const parts = {};
  L.JOINS[i].need.forEach(([g]) => { parts[IDS[g]] = L.JOINS[i].cost / 2; });
  G.nodes.push([`join:${JOIN_IDS[i]}`, parts]);
}
// 有工地就送，沒有就動工下一棟
function build(G, g) {
  const s = G.s, site = s.plots.findIndex((p) => p && p.big && p.g === g && !L.done(p));
  if (site >= 0) { if (L.give(s, site) <= 0) throw Error("沒東西可送：" + IDS[g]); return; }
  const t = L.nextBuild(s, g);
  if (t < 0 || !L.place(s, s.plots.findIndex((p) => !p), g, true, t)) throw Error("不能動工：" + IDS[g]);
}
function small(G, g) {
  if (L.bal(G.s, g) < L.smallCost(G.s, g)) throw Error("小東西付不滿：" + IDS[g]);
  L.place(G.s, G.s.plots.findIndex((p) => !p), g, false, 0);
}
function swap(G, from, to, amount) {
  if (!L.swap(G.s, from, to, amount)) throw Error("換不了");
  G.swaps.push([IDS[from], IDS[to], amount]);
}
// 一條線蓋到第 rows 排（0 起），只學蓋法、不點旁邊的
function raise(G, g, rows) {
  for (let r = 0; r <= rows; r++) { if (r > 0) light(G, g, "trunk", r); build(G, g); }
}

// ---- 幾組局面
const SCENES = [];
const scene = (id, name, earned, play) => { const G = game(earned); play(G); SCENES.push({ id, name, earned, ...G }); };

scene("fresh", "全新", [0, 0, 0, 0, 0, 0], () => {});
scene("first", "蓋了第一棟", [150, 0, 0, 0, 0, 0], (G) => { build(G, 0); });
scene("midway", "學了幾顆", [700, 900, 60, 0, 0, 80], (G) => {
  build(G, 0); light(G, 0, "tech", 0); light(G, 0, "rite", 0); light(G, 0, "trunk", 1); build(G, 0);
  light(G, 0, "tech", 1); small(G, 0);
  raise(G, 1, 1); light(G, 1, "tech", 1); light(G, 1, "trunk", 2); build(G, 1);
  build(G, 2);
});
scene("pair", "兩位神都到第二棟", [800, 800, 0, 0, 0, 0], (G) => { raise(G, 0, 1); raise(G, 1, 1); });
scene("joined", "合了三顆", [2000, 2000, 1500, 1500, 800, 800], (G) => {
  IDS.forEach((_, g) => raise(G, g, 1));
  JOIN_IDS.forEach((_, i) => join(G, i));
  light(G, 0, "tech", 1); light(G, 0, "trunk", 2); build(G, 0);
  light(G, 2, "tech", 1);
  light(G, 1, "trunk", 2); build(G, 1); light(G, 1, "tech", 2); light(G, 1, "trunk", 3); build(G, 1);
  light(G, 4, "rite", 0); light(G, 4, "tech", 0); small(G, 4);
  light(G, 5, "rite", 1);
});
scene("full", "全部點完", [6000, 6000, 6000, 6000, 6000, 6000], (G) => {
  IDS.forEach((_, g) => ROWS.forEach((r) => {
    if (r > 0) light(G, g, "trunk", r);
    build(G, g); light(G, g, "tech", r); light(G, g, "rite", r);
  }));
  JOIN_IDS.forEach((_, i) => join(G, i));
  swap(G, 0, 1, 10); swap(G, 3, 5, 10);
  small(G, 0); small(G, 5); small(G, 2);
});

// ---- 印成 Swift
const HEAD = "/// 由 .vibe/update-feel-1220/CC-科技樹/gen_answers.mjs 跑原型的 logic.js 產生，不手改。\n";
// SwiftFormat 的寫法：六位數以上每三位一個底線
const num = (n) => (String(n).length < 6 ? String(n) : String(n).replace(/\B(?=(\d{3})+$)/g, "_"));
const str = (t) => `"${t}"`;
const ints = (a) => `[${a.map(num).join(", ")}]`;
const dict = (o) => (Object.keys(o).length ? `[${Object.entries(o).map(([k, v]) => `${str(k)}: ${num(v)}`).join(", ")}]` : "[:]");
const cap = (t) => t[0].toUpperCase() + t.slice(1);
// 多行的集合：一個一行、結尾帶逗號；空的寫在同一行
const list = (items, pad, empty = "[]") => (items.length ? `[\n${items.map((t) => `${pad}    ${t},`).join("\n")}\n${pad}]` : empty);

function nextOf(s, g) {
  if (L.siteOf(s, g)) return [0, false];
  const t = ROWS.find((r) => !L.standing(s, g, r));
  return t === undefined ? [0, false] : [t + 1, !s.learned[g][t]];
}
function lineOf(s, g) {
  const cells = COLS.map((col) => ROWS.map((r) => LETTER[L.stateOf(s, g, col, r)]).join("")).join(" ");
  const [next, gated] = nextOf(s, g);
  return `${str(IDS[g])}: TreeAnswerLine(
            cells: ${str(cells)},
            learn: ${ints(ROWS.map((r) => L.costOf(s, g, "trunk", r)))},
            build: ${ints(ROWS.map((r) => L.buildCost(s, g, r)))},
            small: ${L.smallCost(s, g)},
            cut: ${L.disc(s, g)},
            balance: ${num(L.bal(s, g))},
            lit: ${L.lit(s, g)},
            next: ${next},
            isGated: ${gated}
        )`;
}
function blocks(S) {
  const s = S.s, used = s.plots.filter(Boolean);
  if (used.some((p) => p.g < 0) || IDS.some((_, g) => L.bal(s, g) < 0)) throw Error(S.id + " 的餘額是負的");
  const plots = used.map((p) => `TreeAnswerPlot(typeId: ${str(IDS[p.g])}, tier: ${p.big ? p.tier + 1 : 0}, paid: ${p.paid}, cost: ${p.cost})`);
  const nodes = S.nodes.map(([k, parts]) => `${str(k)}: ${dict(parts)}`);
  const swaps = S.swaps.map(([from, to, got]) => `TreeAnswerSwap(from: ${str(from)}, into: ${str(to)}, got: ${got})`);
  const joins = JOIN_IDS.map((_, i) => (s.joins[i] ? "d" : L.joinOpen(s, i) ? "o" : "l")).join("");
  return [
    `extension TreeAnswer {\n    /// ${S.name}：地上的東西，照地塊編號 0 起\n    static let ${S.id}Plots: [TreeAnswerPlot] = ${list(plots, "    ")}\n}\n`,
    `extension TreeAnswer {\n    /// ${S.name}：點過的節點，鍵 → 哪個標籤付了幾份\n    static let ${S.id}Nodes: [String: [String: Int]] = ${list(nodes, "    ", "[:]")}\n}\n`,
    `extension TreeAnswer {\n    /// ${S.name}：每條線的答案\n    static let ${S.id}Lines: [String: TreeAnswerLine] = ${list(IDS.map((_, g) => lineOf(s, g)), "    ")}\n}\n`,
    `extension TreeAnswer {
    static let ${S.id} = TreeAnswer(
        name: ${str(S.name)},
        earned: ${dict(Object.fromEntries(IDS.map((id, g) => [id, S.earned[g]]).filter(([, n]) => n > 0)))},
        plots: ${S.id}Plots,
        nodes: ${S.id}Nodes,
        swaps: ${list(swaps, "        ")},
        lines: ${S.id}Lines,
        joins: ${str(joins)},
        ready: ${L.ready(s).length},
        folk: ${L.folkWant(s)},
        swapRate: ${L.swapRate(s)},
        shows: ${list(Object.keys(L.shows(s)).sort().map(str), "        ")}
    )
}\n`,
  ];
}

// 技術給什麼：logic.js 的 fx 換成 Swift 的 TreePerk 寫法
const PERK = { small: "small", allSmall: "allSmall", disc: "cut", allDisc: "allCut", pair: "pairCut", per: "perTrip", daily: "daily", swap: "swap", folk: "folk" };
const perk = (fx) => Object.entries(fx).map(([k, v]) => (k === "learnHalf" || k === "allLearnHalf" ? k : `${PERK[k]}(${v})`));
const CUTS = [0, 5, 10, 15, 20, 25, 30];
const total = [L.BUILD, L.LEARN, L.TECH, L.RITE].flat().reduce((a, b) => a + b, 0);
const table = `@testable import Douzhang

${HEAD}/// 原型的價錢表、每一顆給什麼，與幾組局面的答案。這裡紅了先看是不是規則改了：
/// 要改答案就改 logic.js 再跑一次工具，不准直接改這幾個檔。
enum TreeAnswerTable {
    /// 第 1 到第 5 排：蓋房子、學蓋法、技術、祭典各幾份
    static let build = ${ints(L.BUILD)}
    static let learn = ${ints(L.LEARN)}
    static let tech = ${ints(L.TECH)}
    static let rite = ${ints(L.RITE)}
    static let small = ${L.SMALL}
    static let joinCost = ${L.JOINS[0].cost}
    static let cutMost = ${L.DISC_CAP}
    static let folkMax = ${L.FOLK_MAX}
    /// 一條線全部點完、沒有折扣時一共幾份
    static let lineTotal = ${num(total)}
    /// 學蓋法半價之後各幾份
    static let halves = ${ints(L.LEARN.map((n) => L.whole(n / 2)))}
    /// 房子便宜百分之幾 → 五棟各幾份
    static let cuts: [Int: [Int]] = [
${CUTS.map((d) => `        ${d}: ${ints(L.BUILD.map((n) => L.whole(n * (100 - d) / 100)))},`).join("\n")}
    ]
    /// 每條線五排的技術給什麼（TreePerk 的寫法）
    static let perks: [String: [String]] = [
${L.GODS.map((god, g) => `        ${str(IDS[g])}: ${ints(god.tech.map((t) => str(perk(t[2])[0])))},`).join("\n")}
    ]
    /// 每條線五排的祭典開哪個畫面
    static let shows: [String: [String]] = [
${L.GODS.map((god, g) => `        ${str(IDS[g])}: ${ints(god.rite.map((t) => str(t[2])))},`).join("\n")}
    ]
    /// 「合」的三顆：要哪兩條線、給什麼、開哪個畫面（沒有是空字串）
    static let joinSides: [String: [String]] = [
${L.JOINS.map((j, i) => `        ${str(JOIN_IDS[i])}: ${ints(j.need.map(([g]) => str(IDS[g])))},`).join("\n")}
    ]
    static let joinPerks: [String: [String]] = [
${L.JOINS.map((j, i) => `        ${str(JOIN_IDS[i])}: ${ints(perk(j.fx).map(str))},`).join("\n")}
    ]
    static let joinShows: [String: String] = [
${L.JOINS.map((j, i) => `        ${str(JOIN_IDS[i])}: ${str(j.show || "")},`).join("\n")}
    ]
    /// 「合」要兩條線各蓋好第幾排（0 起）
    static let joinRow = ${L.JOINS[0].need[0][1]}
}

/// 一條線的答案。cells 是主幹、技術、祭典各五個字，一排一個：
/// l 還不能、o 可以點、k 會蓋了、s 在蓋、b 蓋好、d 點過。
struct TreeAnswerLine {
    var cells: String
    /// 學蓋法、蓋房子現在各幾份（已經算進折扣）
    var learn: [Int]
    var build: [Int]
    var small: Int
    /// 這條線的房子便宜百分之幾
    var cut: Int
    var balance: Int
    var lit: Int
    /// 下一棟是第幾棟（1 起）；有工地、五棟都有了是 0
    var next: Int
    /// 下一棟還不會蓋
    var isGated: Bool
}

/// 地上的一樣：tier 0 是小東西；cost 是動工那一刻的價錢。
struct TreeAnswerPlot {
    var typeId: String
    var tier: Int
    var paid: Int
    var cost: Int
}

/// 換一次物資：from 給 got 的兩倍，into 拿 got 份。
struct TreeAnswerSwap {
    var from: String
    var into: String
    var got: Int
}

/// 一組局面：怎麼排出來（earned、plots、nodes、swaps），與原型算出來的答案。
/// 標籤 t1 到 t5 是五個預設標籤，c1 是一個自訂標籤。
struct TreeAnswer {
    var name: String
    var earned: [String: Int]
    var plots: [TreeAnswerPlot]
    var nodes: [String: [String: Int]]
    var swaps: [TreeAnswerSwap]
    var lines: [String: TreeAnswerLine]
    /// 犁、曆書、慶典各一個字：l 還沒開、o 開了、d 點過
    var joins: String
    /// 現在點得起幾顆（含「合」）
    var ready: Int
    var folk: Int
    /// 幾份換一份；還不能換是 0
    var swapRate: Int
    /// 開著的畫面，照字排
    var shows: [String]

    static let all: [TreeAnswer] = [${SCENES.map((S) => S.id).join(", ")}]
}
`;

// 一個檔不能超過 300 行、一個型別不能超過 200 行：一段一個 extension，照順序塞進幾個檔
const out = { "TreeAnswers.swift": table }, LIMIT = 290;
let page = [], pages = [];
for (const block of SCENES.flatMap(blocks)) {
  const size = block.split("\n").length;
  if (size > 200) throw Error("一段超過 200 行，局面要拆小");
  if (page.length && page.join("\n").split("\n").length + size + 4 > LIMIT) { pages.push(page); page = []; }
  page.push(block);
}
if (page.length) pages.push(page);
// 分頁開頭那一行後面沒有接宣告，用一般註解（文件註解懸空會被格式工具改掉）
pages.forEach((p, i) => { out[`TreeAnswers+${i + 1}.swift`] = `@testable import Douzhang\n\n${HEAD.replace("///", "//")}\n${p.join("\n")}`; });

const isCheck = process.argv[2] === "--check";
if (!isCheck) fs.readdirSync(root).filter((f) => /^TreeAnswers\+\d+\.swift$/.test(f) && !out[f]).forEach((f) => fs.unlinkSync(new URL(f, root)));
for (const [name, text] of Object.entries(out)) {
  const lines = text.split("\n"), long = lines.filter((l) => l.length > 100);
  if (long.length) throw Error(name + " 一行太長：" + long[0]);
  if (lines.length > 300) throw Error(name + " 超過 300 行");
  if (isCheck) { if (fs.readFileSync(new URL(name, root), "utf8") !== text) throw Error(name + " 跟工具跑出來的不一樣"); } else fs.writeFileSync(new URL(name, root), text);
  console.log(name, lines.length, "行");
}
