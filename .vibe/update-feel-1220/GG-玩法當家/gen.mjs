// 產生「專注部落 介面以玩法重排」畫布的檔案（GG，2026-12-25）。
// 這個檔是 build.sh 拼出來的：head.part.mjs ＋ DD gen.mjs 的顏色、像素框、點陣數字那一段 ＋ body.part.mjs。改的時候改 part，不要改 gen.mjs。
// 用法：node gen.mjs <輸出根目錄> <像素圖資料夾（assets.py 的輸出）> [--preview]
//   --preview：圖讀本機檔，另外寫一份不用畫布也打得開的 html 到 <輸出根目錄>/preview/
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { DIGITS } from "../DD-介面重新規劃/digits.mjs";

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = process.argv[2];
const ART = process.argv[3].replace(/\\/g, "/");
const LOCAL = process.argv[4] === "--preview";
const OUT = join(ROOT, "project");
mkdirSync(OUT, { recursive: true });

// ---- 素材：尺寸來自 assets.py，上傳後的位址記在 ids.json（名字 → blob 編號） ----
const SIZES = JSON.parse(readFileSync(join(ART, "sizes.json"), "utf8"));
const IDS = existsSync(join(HERE, "ids.json")) ? JSON.parse(readFileSync(join(HERE, "ids.json"), "utf8")) : {};
const USED = new Set();
const sp = (key, scale = 3, extra = "") => {
  if (!SIZES[key]) throw new Error(`沒有這張圖：${key}`);
  USED.add(key);
  const [w, h] = SIZES[key];
  const src = LOCAL ? `file:///${ART}/${key}.png` : `/_blob/${IDS[key] ?? "MISSING"}`;
  return `<img src="${src}" alt="" style="width: ${w * scale}px; height: ${h * scale}px; image-rendering: pixelated; display: block; flex: none; ${extra}">`;
};
let NIGHT_ON = false;

// ---- 顏色 ----
// 甲的顏色：淺色、深色各一組。INK 是線，TEXT 是字（淺色兩個一樣；深色的線改淺褐，黑線在深色的紙上看不到）
const DAY = {
  INK: "#2B2329", TEXT: "#2B2329", SUB: "#4A4048",
  PLUM: "#49334F", PLUM_HI: "#6A4E72", ON_PLUM: "#FFFFFF",
  PARCH: "#F4E9CF", PARCH_HI: "#FBF4E2", PARCH_LO: "#E6D6AE",
  SKY: "#A9D6EA", DAWN: "#C6DDEC", GRASS: "#9CC873", SOIL: "#5B4032", SOIL_HI: "#7C5A44",
  DANGER: "#A8322B", ARC_AHEAD: "#8FB3C8",
  GOLD: "#E0A82E", GOLD_SOFT: "#FFF1C2", WIRE_GOLD: "#C08A14", WIRE_GREY: "#A39574", DIM_GLYPH: "#6E6352", DIM_LABEL: "#5E5445",
  TILE: { done: "#F5A99B", open: "#FFF1C2", next: "#DCCFAF", far: "#DCCFAF" },
};
const NIGHT = {
  INK: "#A8946F", TEXT: "#F2E8DA", SUB: "#C4B59C",
  PLUM: "#CDB5D6", PLUM_HI: "#E6D6EC", ON_PLUM: "#2B1830",
  PARCH: "#2B241D", PARCH_HI: "#3A3128", PARCH_LO: "#1F1A15",
  SKY: "#22364A", DAWN: "#2C4660", GRASS: "#3E5A34", SOIL: "#241A14", SOIL_HI: "#3A2A20",
  DANGER: "#FF8A7E", ARC_AHEAD: "#41607C",
  GOLD: "#F2C94C", GOLD_SOFT: "#3D3113", WIRE_GOLD: "#F2C94C", WIRE_GREY: "#6B5F4B", DIM_GLYPH: "#8F8473", DIM_LABEL: "#A39884",
  TILE: { done: "#7E3B35", open: "#3D3113", next: "#1F1A15", far: "#1F1A15" },
};
let INK, TEXT, SUB, PLUM, PLUM_HI, ON_PLUM, PARCH, PARCH_HI, PARCH_LO, SKY, DAWN, GRASS, SOIL, SOIL_HI, DANGER, ARC_AHEAD, GOLD, GOLD_SOFT, WIRE_GOLD, WIRE_GREY, DIM_GLYPH, DIM_LABEL, TILE;
const setTheme = (t) => {
  ({ INK, TEXT, SUB, PLUM, PLUM_HI, ON_PLUM, PARCH, PARCH_HI, PARCH_LO, SKY, DAWN, GRASS, SOIL, SOIL_HI, DANGER, ARC_AHEAD, GOLD, GOLD_SOFT, WIRE_GOLD, WIRE_GREY, DIM_GLYPH, DIM_LABEL, TILE } = t);
  NIGHT_ON = t === NIGHT;
};
setTheme(DAY);
/** 同一張畫板換成深色那一組再畫一次。 */
const night = (make) => {
  setTheme(NIGHT);
  const out = make();
  setTheme(DAY);
  return out;
};
const CREAM = "#F6F2EA";
const SOFT_INK = "#262228";
const SOFT_SUB = "#6A6368";
const RES = { 穀子: "#F04438", 石頭: "#E99BC2", 顏料: "#F28C3A", 木頭: "#FFC72E", 獸皮: "#8CC25A" };
const STOCK = [["穀子", 125], ["石頭", 695], ["顏料", 370], ["木頭", 45], ["獸皮", 10]];

const TC = "font-family: 'Noto Sans TC', 'PingFang TC', 'Microsoft JhengHei', system-ui, sans-serif";

// 像素框：四個方向各推一格，角落自然缺一格
const frame = (fill, u = 3, depth = 0, extra = "") =>
  `background: ${fill}; box-shadow: 0 -${u}px 0 0 ${INK}, 0 ${u}px 0 0 ${INK}, -${u}px 0 0 0 ${INK}, ${u}px 0 0 0 ${INK}` +
  (depth ? `, 0 ${u + depth}px 0 0 ${INK}` : "") +
  (extra ? `, ${extra}` : "");
const sq = (color, size = 10, u = 2) =>
  `<span style="display: inline-block; flex: none; width: ${size}px; height: ${size}px; background: ${color}; box-shadow: 0 0 0 ${u}px ${INK}"></span>`;
const dot = (color, size = 8) =>
  `<span style="display: inline-block; flex: none; width: ${size}px; height: ${size}px; border-radius: 50%; background: ${color}"></span>`;

// 像素小圖示（8×8 格）
const PIX = {
  note: [[3, 1, 4, 1], [3, 1, 1, 5], [6, 1, 1, 4], [1, 5, 3, 2], [4, 4, 3, 2]],
  pencil: [[5, 1, 2, 1], [4, 2, 3, 1], [3, 3, 3, 1], [2, 4, 3, 1], [1, 5, 3, 1], [1, 6, 2, 1]],
  stop: [[2, 2, 4, 4]],
  lock: [[3, 1, 2, 1], [2, 2, 1, 2], [5, 2, 1, 2], [1, 4, 6, 3]],
  tree: [[3, 0, 2, 2], [3, 2, 1, 2], [1, 4, 6, 1], [1, 4, 1, 2], [6, 4, 1, 2], [0, 6, 3, 2], [5, 6, 3, 2]],
  up: [[3, 2, 2, 1], [2, 3, 4, 1], [1, 4, 6, 1]],
  down: [[1, 3, 6, 1], [2, 4, 4, 1], [3, 5, 2, 1]],
  check: [[1, 4, 1, 1], [2, 5, 1, 1], [3, 6, 1, 1], [4, 5, 1, 1], [5, 4, 1, 1], [6, 3, 1, 1], [2, 4, 1, 1], [3, 5, 1, 1], [4, 4, 1, 1], [5, 3, 1, 1], [6, 2, 1, 1]],
  left: [[4, 1, 1, 1], [3, 2, 2, 1], [2, 3, 3, 1], [3, 4, 2, 1], [4, 5, 1, 1]],
  right: [[3, 1, 1, 1], [3, 2, 2, 1], [3, 3, 3, 1], [3, 4, 2, 1], [3, 5, 1, 1]],
};
const pix = (name, size = 24, color = "currentColor") =>
  `<svg aria-hidden="true" viewBox="0 0 8 8" width="${size}" height="${size}" shape-rendering="crispEdges" fill="${color}" style="display: block; flex: none">` +
  PIX[name].map((r) => `<rect x="${r[0]}" y="${r[1]}" width="${r[2]}" height="${r[3]}"></rect>`).join("") +
  `</svg>`;
// 圓角線條圖示（乙、丙用）
const LINE = {
  note: `<path d="M9 18V6l10-2v12"></path><circle cx="6.5" cy="18" r="2.5"></circle><circle cx="16.5" cy="16" r="2.5"></circle>`,
  pencil: `<path d="M4 20l1-4L16 5l3 3L8 19z"></path>`,
  updown: `<path d="M8 9l4-4 4 4"></path><path d="M8 15l4 4 4-4"></path>`,
  chev: `<path d="M9 5l7 7-7 7"></path>`,
};
const line = (name, size = 22, color = "currentColor") =>
  `<svg aria-hidden="true" viewBox="0 0 24 24" width="${size}" height="${size}" fill="none" stroke="${color}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="display: block; flex: none">${LINE[name]}</svg>`;

// ---- 點陣數字（字形的資料在 digits.mjs） ----
for (const [key, f] of Object.entries(DIGITS)) {
  for (const [ch, rows] of Object.entries(f.glyphs)) {
    const wide = ch === ":" ? rows[0].length : f.cols;
    if (rows.length !== f.rows || rows.some((r) => r.length !== wide || /[^#.]/.test(r))) throw new Error(`digits.mjs：${key} 的「${ch}」格數不對`);
  }
}
const glyphOf = (key, ch) => DIGITS[key].glyphs[ch === "／" ? "/" : ch];
/** 一串字佔幾格寬。 */
const digCols = (text, key) => [...text].reduce((sum, ch) => sum + glyphOf(key, ch)[0].length, 0) + DIGITS[key].gap * ([...text].length - 1);
/** 點陣數字：一個 svg，一格 cell 點。等寬，計時在跳的時候不會左右晃。 */
const dig = (text, key, cell = DIGITS[key].cell, color = TEXT, style = "display: block; flex: none") => {
  const f = DIGITS[key];
  let x = 0;
  let rects = "";
  for (const ch of String(text)) {
    const rows = glyphOf(key, ch);
    rows.forEach((row, y) => {
      for (const run of row.matchAll(/#+/g)) rects += `<rect x="${x + run.index}" y="${y}" width="${run[0].length}" height="1"></rect>`;
    });
    x += rows[0].length + f.gap;
  }
  const cols = x - f.gap;
  return `<svg role="img" aria-label="${text}" viewBox="0 0 ${cols} ${f.rows}" width="${cols * cell}" height="${f.rows * cell}" shape-rendering="crispEdges" fill="${color}" style="${style}">${rects}</svg>`;
};
// 多米 12-24 選了字形二，甲的畫板上的數字都用它。只有 0 到 9、冒號、加號、斜線；其他字（NT$、中文）用一般的字
const DIGIT_PICK = "two";
/** 字形二的數字。cell 是一格幾點：大時間 6，原本 22 到 26px 的用 3，11 到 16px 的用 2，放不下才用 1。 */
const px = (text, cell = 2, color = TEXT) => dig(text, DIGIT_PICK, cell, color);
/** 夾在一行字裡面的：數字的底邊對齊那一行字的底線。 */
const pxi = (text, cell = 2, color = TEXT) => dig(text, DIGIT_PICK, cell, color, "display: inline-block; vertical-align: baseline");


// ================= GG：以玩法重排（2026-12-25） =================
// 例子用多米 12-25 截圖上的資料：工作換穀子、休閒換陶土，這週 3 趟、135 份。
const TAG = { 工作: "#E99BC2", 休閒: "#8CC25A", 閱讀: "#F28C3A" };
const GOODS = { 工作: "穀子", 休閒: "陶土", 閱讀: "顏料" };
const F = {
  home: "A-home.dc.html", gods: "A-gods.dc.html", bell: "A-bell.dc.html", store: "A-store.dc.html",
  diary: "A-diary.dc.html", month: "A-month.dc.html", pack: "A-pack.dc.html",
};
PIX.bag = [[3, 0, 2, 1], [2, 1, 1, 1], [5, 1, 1, 1], [1, 2, 6, 5], [2, 7, 4, 1]];
PIX.plus = [[3, 1, 2, 6], [1, 3, 6, 2]];

const href = (file) => (LOCAL ? file.replace(".dc.html", ".html") : file);
/** 可以點的東西：有目的地就是連結（播放時會跳到那張畫板），沒有就是按鈕。 */
const tap = (to, style, inner, label = "") => {
  const aria = label ? ` aria-label="${label}"` : "";
  return to
    ? `<a href="${href(to)}"${aria} style="box-sizing: border-box; text-decoration: none; color: inherit; ${style}">${inner}</a>`
    : `<button${aria} style="box-sizing: border-box; ${style}">${inner}</button>`;
};
const frameC = (fill, color, u = 3) =>
  `background: ${fill}; box-shadow: 0 -${u}px 0 0 ${color}, 0 ${u}px 0 0 ${color}, -${u}px 0 0 0 ${color}, ${u}px 0 0 0 ${color}`;
const phone = (bg, inner, h = 844) =>
  `<div style="width: 390px; height: ${h}px; position: relative; overflow: hidden; background: ${bg}; color: ${TEXT}; ${TC}">\n${inner}\n</div>`;
const at = (left, top, inner, extra = "") => `<div style="position: absolute; left: ${left}px; top: ${top}px; ${extra}">${inner}</div>`;
const PLATE = `height: 38px; padding: 0 12px; display: flex; align-items: center; gap: 8px; font-size: 15px; font-weight: 700; white-space: nowrap`;
const plate = (to, inner, label = "") => tap(to, `${PLATE}; ${frame(PARCH)}`, inner, label);
const iconPlate = (to, icon, label) => tap(to, `width: 38px; height: 38px; display: flex; align-items: center; justify-content: center; ${frame(PARCH)}`, icon, label);
const count = (n) => `<span style="padding: 2px 4px; background: ${INK}">${px(n, 2, PARCH)}</span>`;
const pan = (inner, pad = "14px", fill = PARCH_HI) => `<div style="box-sizing: border-box; padding: ${pad}; ${frame(fill)}">${inner}</div>`;
const num = (n, unit, cell = 3) => `<span style="display: flex; align-items: baseline; gap: 3px">${px(n, cell)}<span style="font-size: 13px; font-weight: 700">${unit}</span></span>`;
const stat = (label, inner) => `<div><div style="font-size: 12px; font-weight: 700; line-height: 16px; color: ${SUB}">${label}</div><div style="height: 32px; display: flex; align-items: flex-end; gap: 6px; white-space: nowrap">${inner}</div></div>`;
const mainBtn = (to, label) => tap(to, `width: 100%; height: 56px; display: flex; align-items: center; justify-content: center; font-size: 20px; font-weight: 900; color: ${ON_PLUM}; ${frame(PLUM, 3, 5, `inset 0 3px 0 0 ${PLUM_HI}`)}`, label);
const paperBtn = (to, label) => tap(to, `flex: 1; height: 46px; display: flex; align-items: center; justify-content: center; font-size: 14px; font-weight: 700; ${frame(PARCH_HI, 3, 4)}`, label);
const bar = (color, share) => `<div style="flex: 1; height: 10px; background: ${PARCH_LO}; box-shadow: 0 0 0 2px ${INK}"><div style="width: ${Math.round(share * 100)}%; height: 10px; background: ${color}"></div></div>`;

// ---- 首頁（待機）：shell 是骨架。A 地層、B 部落當選單、C 三頁 ----
const stockStrip = (top) => {
  const list = [["工作", 100], ["休閒", 90], ["閱讀", 30]];
  return `<div style="position: absolute; left: 19px; right: 19px; top: ${top}px; height: 46px; display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); ${frame(PARCH)}">` +
    list.map(([tag, n]) => `<div style="display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 3px"><div style="display: flex; align-items: center; gap: 5px; font-size: 11px; font-weight: 700; line-height: 14px; color: ${SUB}">${sq(TAG[tag], 7)}${GOODS[tag]}</div>${px(String(n), 2)}</div>`).join("") +
    `</div>`;
};
const deckSq = (to, icon, label) => tap(to, `width: 60px; height: 60px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 4px; font-size: 11px; font-weight: 700; ${frame(PARCH, 3, 5)}`, `${icon}${label}`);
const startBtn = (to) => tap(to, `flex: 1; height: 60px; display: flex; align-items: center; justify-content: center; font-size: 24px; font-weight: 900; letter-spacing: 6px; text-indent: 6px; color: ${ON_PLUM}; ${frame(PLUM, 3, 5, `inset 0 3px 0 0 ${PLUM_HI}`)}`, "開始");
const deck = (inner, top = 700) =>
  `<div style="position: absolute; left: 0; right: 0; top: ${top}px; bottom: 0; background: ${SOIL}; box-shadow: 0 -3px 0 0 ${INK}, inset 0 3px 0 0 ${SOIL_HI}">
<div style="display: flex; gap: 15px; padding: 20px 19px 0; align-items: flex-start">
${inner}
</div>
</div>`;
const bigTime = (text, top) => `<div style="position: absolute; left: 0; right: 0; top: ${top}px; height: 88px; display: flex; justify-content: center; align-items: center">${px(text, 6)}</div>`;
const goalChip = (top, text) => `<div style="position: absolute; left: 0; right: 0; top: ${top}px; display: flex; justify-content: center"><div style="height: 34px; padding: 0 10px; display: flex; align-items: center; gap: 8px; font-size: 13px; font-weight: 700; ${frame(PARCH_HI, 2)}">${sp("well", 2)}${text}</div></div>`;
const LANDMARKS = [["barn", "倉庫", 21], ["knots", "日記", 96], ["totem", "貼紙", 180], ["tree", "科技樹", 252], ["basket", "行囊", 327]];
const homeInner = (shell, live = true) => {
  const go = (file) => (live ? file : null);
  const isB = shell === "B";
  const y = isB ? { doing: 160, time: 190, line: 278, field: 300 } : { doing: 172, time: 208, line: 302, field: 382 };
  const top = shell === "A"
    ? `${plate(go(F.diary), `石器時代${pix("right", 16)}`)}<div style="display: flex; gap: 12px">${iconPlate(null, pix("note", 20), "背景音")}${plate(null, `${pix("tree", 18)}科技樹${count("2")}`)}</div>`
    : isB
      ? `<div style="${PLATE}; ${frame(PARCH)}">石器時代</div>`
      : `${plate(null, `石器時代${pix("right", 16)}`)}${plate(null, `${pix("tree", 18)}科技樹${count("2")}`)}`;
  const buttons = shell === "A"
    ? `${deckSq(go(F.store), pix("down", 24), "地窖")}${startBtn(go(F.bell))}${deckSq(go(F.gods), sq(TAG.工作, 18, 3), "工作")}`
    : `${deckSq(null, pix("note", 24), "背景音")}${startBtn(null)}${deckSq(shell === "C" && live ? F.gods : null, sq(TAG.工作, 18, 3), "工作")}`;
  return [
    at(26, y.doing + 6, sp("cloud")),
    at(326, y.doing, sp("sun", 4)),
    `<div style="position: absolute; left: 19px; right: 19px; top: 60px; display: flex; justify-content: space-between; align-items: center">${top}</div>`,
    stockStrip(isB ? 110 : 114),
    `<button style="position: absolute; left: 95px; right: 95px; top: ${y.doing}px; height: ${isB ? 36 : 44}px; background: transparent; display: flex; justify-content: center; align-items: center; gap: 8px; font-size: 17px; font-weight: 700; color: ${SUB}">在做什麼${pix("pencil", 18)}</button>`,
    bigTime("45:00", y.time),
    `<div style="position: absolute; left: 0; right: 0; top: ${y.line}px; display: flex; justify-content: center; align-items: center; gap: 8px; font-size: 15px; font-weight: 700">${sq(TAG.工作)}<span>專注 45 分，換穀子 45 份</span></div>`,
    isB ? "" : goalChip(334, "水井還差 200 份，這趟走完剩 155"),
    at(0, y.field, sp("fieldIdle")),
    isB ? `<div style="position: absolute; left: 0; right: 0; top: 624px; height: 76px; background: ${GRASS}; box-shadow: inset 0 3px 0 0 #8BBA66"></div>` +
      LANDMARKS.map(([icon, name, left]) => `<button style="position: absolute; left: ${left}px; top: 628px; width: 60px; height: 70px; background: transparent; display: flex; flex-direction: column; align-items: center; justify-content: space-between"><span style="padding: 1px 5px; font-size: 11px; font-weight: 700; line-height: 15px; ${frame(PARCH_HI, 2)}">${name}</span>${sp(icon, icon === "tree" || icon === "basket" || icon === "totem" ? 3 : 2)}</button>`).join("") : "",
    deck(buttons),
  ].join("\n");
};
const mkHome = (shell) => phone(SKY, homeInner(shell));

// ---- 這趟為誰專注（原本設定裡的標籤） ----
const sheet = (top, inner) =>
  `<div style="position: absolute; left: 0; right: 0; top: ${top}px; bottom: 0; background: ${PARCH}; box-shadow: 0 -3px 0 0 ${INK}, inset 0 3px 0 0 ${PARCH_HI}; padding: 12px 19px 34px; box-sizing: border-box">
${inner}
</div>`;
const godRow = (tag, god, len, icon, next, picked) =>
  `<div style="display: flex; align-items: center; gap: 12px; padding: 10px 12px; ${picked ? frameC(PARCH_HI, PLUM) : frame(PARCH_HI, 2)}">
${tap(F.home, "flex: 1; min-width: 0; display: flex; align-items: center; gap: 12px; background: transparent; text-align: left", `${sq(TAG[tag], 18, 3)}<span style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 3px">
<span style="display: flex; align-items: baseline; gap: 8px"><span style="font-size: 17px; font-weight: 900">${tag}</span><span style="font-size: 12px; font-weight: 700; color: ${SUB}">${god}</span></span>
<span style="font-size: 13px; font-weight: 700">一趟 ${len} 分，換${GOODS[tag]} ${len} 份</span>
<span style="display: flex; align-items: center; gap: 6px; font-size: 12px; font-weight: 500; color: ${SUB}">${sp(icon, 1)}${next}</span>
</span>`)}
<button aria-label="改${tag}的名字、顏色、長度" style="width: 44px; height: 44px; background: transparent; display: flex; align-items: center; justify-content: center">${pix("pencil", 20)}</button>
</div>`;
const mkGods = () => phone(SKY, [
  homeInner("A", false),
  `<div style="position: absolute; inset: 0; background: rgba(43, 35, 41, 0.4)"></div>`,
  sheet(392, `<div style="display: flex; justify-content: space-between; align-items: center; height: 44px">
<h1 style="font-size: 20px; font-weight: 900">這趟為誰專注</h1>
${tap(F.home, `height: 44px; padding: 0 4px; display: flex; align-items: center; font-size: 15px; font-weight: 700; color: ${SUB}`, "關閉")}
</div>
<div style="display: flex; flex-direction: column; gap: 12px; margin-top: 6px">
${godRow("工作", "大地之神", 45, "well", "下一樣：水井，還差 200 份", true)}
${godRow("休閒", "無名之神", 45, "hut", "下一樣：小屋，還差 10 份", false)}
${godRow("閱讀", "智慧之神", 30, "mural", "下一樣：壁畫，還差 70 份", false)}
</div>
<button style="width: 100%; height: 46px; margin-top: 16px; display: flex; align-items: center; justify-content: center; gap: 8px; font-size: 14px; font-weight: 700; ${frame(PARCH_HI, 3, 4)}">${pix("plus", 16)}多拜一位神（新增標籤）</button>`),
].join("\n"));

// ---- 收下這趟：多米 12-25 在另一個對話選了「跟首頁同一個畫面」（FF-新手與鈴響 題二的丙）。這張照那一版擺，
//      倒數原地變成 +N；多加的只有「水井還差幾份」那一顆。旗子不用了，今天的紀錄用標籤色塊 ----
const bellSide = (label) => `<button style="box-sizing: border-box; width: 78px; height: 60px; font-size: 13px; font-weight: 700; ${frame(PARCH, 3, 5)}">${label}</button>`;
const mkBell = () => phone(SKY, [
  at(26, 178, sp("cloud")),
  at(326, 172, sp("sun", 4)),
  `<div style="position: absolute; left: 19px; right: 19px; top: 60px; display: flex; justify-content: space-between; align-items: center"><div style="${PLATE}; ${frame(PARCH)}">${sq(TAG.工作)}工作 · 45 分</div>${plate(null, `${pix("pencil", 16)}專注筆記`)}</div>`,
  `<div style="position: absolute; left: 0; right: 0; top: 156px; height: 48px; display: flex; flex-direction: column; justify-content: center; align-items: center; gap: 2px; color: ${SUB}"><span style="font-size: 17px; font-weight: 700">看 yt，走完了</span><span style="font-size: 12px; font-weight: 500">響了 2 分鐘前</span></div>`,
  `<div style="position: absolute; left: 0; right: 0; top: 208px; height: 88px; display: flex; justify-content: center; align-items: center; gap: 14px">${px("+45", 6)}<span style="display: flex; align-items: center; gap: 8px; font-size: 22px; font-weight: 900">${sq(TAG.工作, 16, 3)}穀子</span></div>`,
  `<div style="position: absolute; left: 0; right: 0; top: 302px; display: flex; justify-content: center; font-size: 15px; font-weight: 700">收下之後倉庫有 145 份</div>`,
  goalChip(334, "水井還差 155 份"),
  at(0, 382, sp("fieldCheer")),
  `<div style="position: absolute; left: 19px; right: 19px; top: 590px; height: 34px; padding: 0 10px; box-sizing: border-box; display: flex; align-items: center; gap: 8px; font-size: 13px; font-weight: 700; ${frame(PARCH_HI, 2)}"><span>今天</span>${sq(TAG.休閒, 10)}${sq(TAG.工作, 10)}<span style="flex: 1"></span>${px("16:46", 2, SUB)}<span style="color: ${SUB}">到</span>${px("17:31", 2, SUB)}</div>`,
  deck(`${bellSide("再做 15 分")}${tap(F.home, `flex: 1; height: 60px; display: flex; align-items: center; justify-content: center; font-size: 20px; font-weight: 900; color: ${ON_PLUM}; ${frame(PLUM, 3, 5, `inset 0 3px 0 0 ${PLUM_HI}`)}`, "收下這趟")}${bellSide("再做 30 分")}`),
].join("\n"));

// ---- 地窖的外框（A）與一般頁的外框（C） ----
const tabs = (cur) => `<div style="display: flex; gap: 9px">` + [["倉庫", F.store], ["日記", F.diary]].map(([name, file]) =>
  name === cur
    ? `<div aria-current="page" style="height: 38px; padding: 0 16px; display: flex; align-items: center; font-size: 15px; font-weight: 900; color: ${ON_PLUM}; ${frame(PLUM)}">${name}</div>`
    : tap(file, `height: 38px; padding: 0 16px; display: flex; align-items: center; font-size: 15px; font-weight: 700; ${frame(PARCH)}`, name)).join("") + `</div>`;
const cellar = (cur, h, inner) =>
  `<div style="width: 390px; height: ${h}px; position: relative; overflow: hidden; background: ${SOIL}; color: ${TEXT}; ${TC}">
<div style="position: absolute; left: 0; right: 0; top: 0; height: 54px; background: ${GRASS}; box-shadow: 0 3px 0 0 ${INK}, 0 6px 0 0 ${SOIL_HI}"></div>
<div style="position: absolute; left: 19px; right: 19px; top: 74px; display: flex; justify-content: space-between; align-items: center">
${plate(F.home, `${pix("up", 16)}地面`)}
${cur ? tabs(cur) : ""}
${iconPlate(F.pack, pix("bag", 20), "行囊")}
</div>
<div style="position: absolute; left: 19px; right: 19px; top: 132px; display: flex; flex-direction: column; gap: 14px">
${inner}
</div>
</div>`;
const paper = (cur, h, inner) =>
  `<div style="width: 390px; height: ${h}px; position: relative; overflow: hidden; background: ${PARCH}; color: ${TEXT}; ${TC}">
<div style="position: absolute; left: 19px; right: 19px; top: 58px; height: 44px; display: flex; align-items: center; justify-content: space-between"><h1 style="font-size: 30px; font-weight: 900">${cur}</h1>${iconPlate(null, pix("bag", 20), "行囊")}</div>
<div style="position: absolute; left: 19px; right: 19px; top: 118px; display: flex; flex-direction: column; gap: 14px">
${inner}
</div>
</div>`;
const capOf = (shell) => (shell === "A" ? PARCH : TEXT);

// ---- 倉庫（原本的分析） ----
const weekBars = () => {
  const data = [[], [], [["休閒", 45]], [], [["休閒", 45], ["工作", 45]], [], []];
  return `<div style="display: grid; grid-template-columns: repeat(7, minmax(0, 1fr)); align-items: end; height: 92px; margin-top: 12px; box-shadow: inset 0 -2px 0 0 ${INK}">` +
    data.map((day) => `<div style="display: flex; flex-direction: column-reverse; align-items: center; gap: 2px; padding-bottom: 2px">${day.map(([tag, n]) => `<div style="width: 26px; height: ${Math.round(n * 0.8)}px; background: ${TAG[tag]}; box-shadow: 0 0 0 2px ${INK}"></div>`).join("")}</div>`).join("") +
    `</div><div style="display: grid; grid-template-columns: repeat(7, minmax(0, 1fr)); margin-top: 6px">${["一", "二", "三", "四", "五", "六", "日"].map((d) => `<div style="text-align: center; font-size: 12px; font-weight: 700; color: ${SUB}">${d}</div>`).join("")}</div>`;
};
const goodsRow = (tag, have, week, spent, icon, name, cost, last = false) =>
  `<div style="padding: 12px 0;${last ? "" : ` box-shadow: inset 0 -2px 0 0 ${PARCH_LO};`}">
<div style="display: flex; align-items: center; gap: 8px">${sq(TAG[tag], 12)}<span style="font-size: 16px; font-weight: 900">${GOODS[tag]}</span><span style="font-size: 12px; font-weight: 700; color: ${SUB}">${tag}</span><span style="flex: 1"></span><span style="font-size: 12px; font-weight: 700; color: ${SUB}">現有</span>${px(String(have), 3)}</div>
<div style="font-size: 12px; font-weight: 500; line-height: 16px; color: ${SUB}; margin-top: 4px">這週進 ${week} 份，花掉 ${spent} 份</div>
<div style="display: flex; align-items: center; gap: 8px; margin-top: 8px">${sp(icon, 2)}<span style="width: 40px; font-size: 13px; font-weight: 700">${name}</span>${bar(TAG[tag], have / cost)}<span style="font-size: 12px; font-weight: 700; white-space: nowrap">還差 ${cost - have} 份</span></div>
</div>`;
const storeHead = (shell) =>
  `<div style="display: flex; align-items: center; justify-content: space-between; height: 38px; color: ${capOf(shell)}">
<div style="display: flex; align-items: center; gap: 4px"><button aria-label="上一週" style="width: 44px; height: 38px; background: transparent; display: flex; align-items: center; justify-content: center">${pix("left", 16)}</button><span style="font-size: 15px; font-weight: 900">這週</span><button aria-label="下一週" style="width: 44px; height: 38px; background: transparent; display: flex; align-items: center; justify-content: center; opacity: 0.4">${pix("right", 16)}</button></div>
<div style="display: flex; gap: 6px; color: ${TEXT}"><div aria-current="true" style="height: 32px; padding: 0 14px; display: flex; align-items: center; font-size: 13px; font-weight: 900; color: ${ON_PLUM}; ${frame(PLUM, 2)}">週</div><button style="height: 32px; padding: 0 14px; font-size: 13px; font-weight: 700; ${frame(PARCH_LO, 2)}">月</button></div>
</div>`;
const storeBody = (shell) => [
  storeHead(shell),
  pan(`<div style="font-size: 14px; font-weight: 900; margin-bottom: 8px">這週進倉</div>
<div style="display: flex; justify-content: space-between">${stat("專注", `${px("2", 3)}<span style="font-size: 13px; font-weight: 700">小時</span>${px("15", 3)}<span style="font-size: 13px; font-weight: 700">分</span>`)}${stat("收下", num("3", "趟"))}${stat("換到", num("135", "份"))}</div>
${weekBars()}`),
  pan(`<div style="font-size: 14px; font-weight: 900">每一種物資，離下一樣多遠</div>
${goodsRow("工作", 145, 45, 0, "well", "水井", 300)}
${goodsRow("休閒", 90, 90, 0, "hut", "小屋", 100)}
${goodsRow("閱讀", 30, 0, 0, "mural", "壁畫", 100, true)}`, "14px 14px 2px"),
  pan(`<div style="font-size: 14px; font-weight: 900">這週的神諭</div>
<p style="font-size: 14px; font-weight: 500; line-height: 21px; margin-top: 6px">穀子都是傍晚進來的，陶土都在深夜。</p>
<div style="display: flex; align-items: center; justify-content: space-between; height: 44px; margin-top: 8px; box-shadow: inset 0 2px 0 0 ${PARCH_LO}; font-size: 14px; font-weight: 700"><span>完整的週報、月報</span><span style="display: flex; align-items: center; gap: 6px; color: ${SUB}">完整版${pix("right", 14)}</span></div>`, "14px 14px 4px"),
].join("\n");
const mkStore = (shell = "A") => (shell === "A" ? cellar("倉庫", 950, storeBody(shell)) : paper("倉庫", 844, storeBody(shell)));

// ---- 倉庫四張與神諭卡（12-25 分析流程定案，等多米看版面）。字串編號 S-、W- 在 .analytics/07-圖表與文案.md 最後一節 ----
const STORE4_H = 1284;
const ORACLE_SIZE = [1584, 552];
/** 卡片裡的分隔線：跟 storeBody「完整版」那一列上面那條同一種。 */
const rule = () => `box-shadow: inset 0 2px 0 0 ${PARCH_LO}`;
const LINE14 = "font-size: 14px; font-weight: 500; line-height: 21px";
const SMALL = () => `font-size: 12px; font-weight: 700; line-height: 16px; color: ${SUB}`;
// ① 這週進倉：三格與長條照舊，「你平常一天」收在最下面一列（S-1 到 S-3）
const weekCard = () => pan(`<div style="font-size: 14px; font-weight: 900; margin-bottom: 8px">這週進倉</div>
<div style="display: flex; justify-content: space-between">${stat("專注", `${px("2", 3)}<span style="font-size: 13px; font-weight: 700">小時</span>${px("15", 3)}<span style="font-size: 13px; font-weight: 700">分</span>`)}${stat("收下", num("3", "趟"))}${stat("換到", num("135", "份"))}</div>
${weekBars()}
<div style="display: flex; align-items: center; justify-content: space-between; height: 40px; margin-top: 10px; ${rule()}"><span style="${SMALL()}">你平常一天</span><span style="display: flex; align-items: baseline; gap: 4px; font-size: 13px; font-weight: 700">${px("3", 2)}到${px("4", 2)}趟</span></div>`, "14px 14px 2px");
// ② 每一種物資：小字多一句這週的時間；這週沒進的那種不寫進幾份（S-4 到 S-7）
const goodsRow4 = (tag, have, note, icon, name, cost, last = false) =>
  `<div style="padding: 12px 0;${last ? "" : ` box-shadow: inset 0 -2px 0 0 ${PARCH_LO};`}">
<div style="display: flex; align-items: center; gap: 8px">${sq(TAG[tag], 12)}<span style="font-size: 16px; font-weight: 900">${GOODS[tag]}</span><span style="font-size: 12px; font-weight: 700; color: ${SUB}">${tag}</span><span style="flex: 1"></span><span style="font-size: 12px; font-weight: 700; color: ${SUB}">現有</span>${px(String(have), 3)}</div>
<div style="font-size: 12px; font-weight: 500; line-height: 16px; color: ${SUB}; margin-top: 4px">${note}</div>
<div style="display: flex; align-items: center; gap: 8px; margin-top: 8px">${sp(icon, 2)}<span style="width: 40px; font-size: 13px; font-weight: 700">${name}</span>${bar(TAG[tag], have / cost)}<span style="font-size: 12px; font-weight: 700; white-space: nowrap">還差 ${cost - have} 份</span></div>
</div>`;
const goodsCard = () => pan(`<div style="font-size: 14px; font-weight: 900">每一種物資，離下一樣多遠</div>
${goodsRow4("工作", 145, "這週進 45 份，45 分。一共花掉 60 份", "well", "水井", 300)}
${goodsRow4("休閒", 90, "這週進 90 份，1 小時 30 分。一共花掉 100 份", "hut", "小屋", 100)}
${goodsRow4("閱讀", 30, "一共花掉 70 份", "mural", "壁畫", 100, true)}`, "14px 14px 2px");
// ③ 神諭：more 是事實下面接的東西（完整版的觀察、沒買的人的入口），這一輪的倉庫不接（W-1 到 W-9）
const ORACLE_USUAL = ["你專注了 3 小時 45 分，最常在晚上。", "工作花的時間最多。"];
const oracleCard = (lines, more = "", pad = "14px") => pan(`<div style="display: flex; align-items: center; justify-content: space-between; font-size: 14px; font-weight: 900"><span>神諭</span><span style="padding: 1px 6px; font-size: 11px; font-weight: 700; line-height: 15px; ${frame(GOLD_SOFT, 2)}">新的</span></div>
<div style="${SMALL()}; margin-top: 4px">12月14日 那週</div>
${lines.map((text, i) => `<p style="${LINE14};${i ? "" : " margin-top: 6px"}">${text}</p>`).join("\n")}${more}`, pad);
// ④ 這兩週記了什麼：精怪併在上面。精怪的小圖還沒上傳，先放灰色方塊（動工時用 chatter、doorChild 那兩張）
const spiritRow = (name, what) => `<div style="display: flex; align-items: center; gap: 10px; height: 36px">${sq(WIRE_GREY, 18)}<span style="font-size: 14px; font-weight: 900">${name}</span><span style="font-size: 12px; font-weight: 700; color: ${SUB}">${what}</span></div>`;
const jotRow = (head, text) => `<div style="padding: 6px 0"><div style="font-size: 13px; font-weight: 700; line-height: 18px">${head}</div><div style="font-size: 12px; font-weight: 500; line-height: 17px; color: ${SUB}">${text}</div></div>`;
const jotCard = () => pan(`<div style="font-size: 14px; font-weight: 900">這兩週記了什麼、作廢的原因</div>
<div style="margin-top: 6px">${spiritRow("嘰喳鳥", "冒出念頭・撐過 3／10 次")}${spiritRow("敲門小鬼", "有人找・撐過 1／10 次")}</div>
<div style="margin-top: 8px; padding-top: 12px; ${rule()}"><p style="${LINE14}">這兩週記了 4 筆。</p><p style="${LINE14}">作廢 1 趟。</p></div>
<div style="margin-top: 6px">${jotRow("星期五 16:46・工作", "念頭 2 次")}${jotRow("星期六 01:34・休閒", "作廢，第 6 分鐘・其他：突然要用 app")}</div>`, "14px 14px 8px");
const mkStore4 = () => cellar("倉庫", STORE4_H, [storeHead("A"), weekCard(), goodsCard(), oracleCard(ORACLE_USUAL), jotCard()].join("\n"));
// 神諭卡的四種樣子：前兩張這一輪做，後兩張是之後做週報才有的
const mkOracle = () => {
  const col = (label, card) => `<div style="width: 352px; flex: none"><div style="font-size: 13px; font-weight: 700; line-height: 18px; color: ${SUB}; margin-bottom: 14px">${label}</div>${card}</div>`;
  const paid = `<div style="margin-top: 12px; padding-top: 12px; ${rule()}"><p style="${LINE14}">工作 45 分，最近 14 趟：響了就收 9、延長 2、提早做完 1、作廢 2。</p>
<button style="height: 32px; padding: 0 12px; margin-top: 10px; font-size: 13px; font-weight: 700; ${frame(PARCH, 2)}">改長度</button></div>
<div style="margin-top: 14px; padding-top: 12px; ${rule()}"><div style="${SMALL()}">這週部落</div><p style="${LINE14}; margin-top: 4px">農田蓋好了。</p><p style="${LINE14}">學會「揉土」。</p></div>
<div style="display: flex; align-items: center; height: 44px; margin-top: 12px; ${rule()}"><button style="height: 44px; background: transparent; display: flex; align-items: center; gap: 6px; font-size: 14px; font-weight: 700">${pix("left", 14)}上一週</button></div>`;
  const free = `<div style="display: flex; align-items: center; justify-content: space-between; height: 44px; margin-top: 8px; ${rule()}; font-size: 14px; font-weight: 700"><span>一則觀察、這週部落長了什麼</span><span style="display: flex; align-items: center; gap: 6px; color: ${SUB}">完整版${pix("right", 14)}</span></div>`;
  return `<div style="width: ${ORACLE_SIZE[0]}px; height: ${ORACLE_SIZE[1]}px; box-sizing: border-box; padding: 36px 40px; background: ${PARCH}; color: ${TEXT}; ${TC}">
<h1 style="font-size: 28px; font-weight: 900; line-height: 38px">神諭卡的四種樣子</h1>
<p style="font-size: 15px; font-weight: 500; line-height: 22px; color: ${SUB}; margin-top: 4px">同一張卡。左邊兩張這一輪做，右邊兩張等之後做週報再做。</p>
<div style="display: flex; align-items: flex-start; gap: 32px; margin-top: 24px">
${col("上週不到 5 趟", oracleCard(["你專注了 1 小時 30 分。"]))}
${col("平常（這一輪做這張）", oracleCard(ORACLE_USUAL))}
${col("之後做了週報，完整版的人（這一輪不做）", oracleCard(ORACLE_USUAL, paid, "14px 14px 0"))}
${col("之後做了週報，沒買的人（這一輪不做）", oracleCard(ORACLE_USUAL, free, "14px 14px 4px"))}
</div>
</div>`;
};

// ---- 日記（原本的紀錄，加上部落日記的「發生過的事」） ----
const knot = (color, hollow = false) => `<span style="position: absolute; left: -24px; top: 50%; margin-top: -6px; width: 12px; height: 12px; background: ${hollow ? PARCH_HI : color}; box-shadow: 0 0 0 2px ${INK}"></span>`;
const trip = (time, tag, what, n) =>
  `<div style="position: relative; display: flex; align-items: center; gap: 8px; min-height: 44px">${knot(TAG[tag])}${px(time, 2, SUB)}<span style="font-size: 14px; font-weight: 700">${tag}</span><span style="flex: 1; min-width: 0; font-size: 13px; font-weight: 500; color: ${SUB}; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">${what}</span><span style="display: flex; align-items: baseline; gap: 4px; font-size: 12px; font-weight: 700; white-space: nowrap">${px(`+${n}`, 2)}${GOODS[tag]}</span></div>`;
const deed = (icon, text, scale = 2) =>
  `<div style="display: flex; align-items: center; gap: 10px; min-height: 40px; margin: 2px 0 6px; padding: 4px 10px; background: ${PARCH}; box-shadow: 0 0 0 2px ${PARCH_LO}">${sp(icon, scale)}<span style="font-size: 13px; font-weight: 700; line-height: 18px">${text}</span></div>`;
const voided = (time, tag, text) =>
  `<div style="position: relative; display: flex; align-items: center; gap: 8px; min-height: 44px">${knot("", true)}${px(time, 2, SUB)}<span style="font-size: 14px; font-weight: 700; color: ${SUB}">${tag}</span><span style="flex: 1; font-size: 13px; font-weight: 500; color: ${SUB}">${text}</span></div>`;
const dayHead = (shell, date, name, sum) =>
  `<div style="display: flex; align-items: baseline; justify-content: space-between; margin-top: 4px; color: ${capOf(shell)}"><span style="display: flex; align-items: baseline; gap: 8px; font-size: 14px; font-weight: 900">${px(date, 2, capOf(shell))}${name}</span><span style="font-size: 12px; font-weight: 700">${sum}</span></div>`;
const rope = (inner) => pan(`<div style="position: relative; padding-left: 24px"><div style="position: absolute; left: 4px; top: 0; bottom: 0; width: 3px; background: ${SUB}"></div>${inner}</div>`, "6px 14px");
const weekCell = (day, date, blocks, today = false) =>
  `<div style="display: flex; flex-direction: column; align-items: center; gap: 4px; padding: 6px 0; ${today ? frameC(PARCH, PLUM, 2) : ""}"><span style="font-size: 12px; font-weight: 700; color: ${SUB}">${day}</span>${px(date, 2)}<div style="height: 26px; display: flex; flex-direction: column-reverse; gap: 2px">${blocks.map((tag) => `<span style="width: 22px; height: 10px; background: ${TAG[tag]}; box-shadow: 0 0 0 2px ${INK}"></span>`).join("")}</div></div>`;
const diaryBody = (shell) => [
  pan(`<div style="display: flex; align-items: center; gap: 10px">${sp("campfire", 2)}<span style="flex: 1; font-size: 14px; font-weight: 900">部落第 14 天</span><button style="height: 44px; padding: 0 2px; background: transparent; display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 700">${sp("totem", 1)}貼紙 ${pxi("8/17", 2)}${pix("right", 14)}</button></div>`, "2px 12px"),
  pan(`<div style="display: flex; align-items: center; justify-content: space-between; height: 32px"><span style="font-size: 14px; font-weight: 900">12 月，這一週</span>${tap(shell === "A" ? F.month : null, `height: 32px; padding: 0 12px; display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 700; ${frame(PARCH, 2)}`, `整個月${pix("right", 14)}`)}</div>
<div style="display: grid; grid-template-columns: repeat(7, minmax(0, 1fr)); gap: 4px; margin-top: 8px">${weekCell("一", "21", [])}${weekCell("二", "22", [])}${weekCell("三", "23", ["休閒"])}${weekCell("四", "24", [])}${weekCell("五", "25", ["休閒", "工作"], true)}${weekCell("六", "26", [])}${weekCell("日", "27", [])}</div>`, "10px 12px"),
  dayHead(shell, "12/25", "星期五，今天", "2 趟，換到 90 份"),
  rope(`${trip("14:10", "休閒", "", 45)}
${deed("pot", "學會「揉土」，陶罐只要 30 份")}
${trip("16:46", "工作", "看 yt", 45)}
${deed("well", "穀子 145 份，水井還差 155 份")}`),
  dayHead(shell, "12/23", "星期三", "1 趟，換到 45 份"),
  rope(`${trip("20:05", "休閒", "", 45)}`),
  dayHead(shell, "12/19", "星期六", "沒有收下的"),
  rope(`${voided("01:34", "休閒", "作廢，第 6 分鐘：突然要用 app")}`),
  dayHead(shell, "12/16", "星期三", "2 趟，換到 90 份"),
  rope(`${trip("09:20", "工作", "寫企劃", 45)}
${trip("10:15", "工作", "寫企劃", 45)}
${deed("field", "農田蓋好了，村民多一個")}`),
].join("\n");
const mkDiary = (shell = "A") => (shell === "A" ? cellar("日記", 1060, diaryBody(shell)) : paper("日記", 844, diaryBody(shell)));

// ---- 日記：整個月 ----
const MONTH = { 12: { blocks: ["工作"], mark: "campfire" }, 13: { blocks: ["工作", "休閒"] }, 15: { blocks: ["工作"] }, 16: { blocks: ["工作", "工作"], mark: "field" }, 18: { blocks: ["休閒"] }, 19: { hollow: true }, 23: { blocks: ["休閒"] }, 25: { blocks: ["休閒", "工作"], today: true } };
const monthCell = (label, info = {}, dim = false) =>
  `<div style="height: 92px; display: flex; flex-direction: column; align-items: center; gap: 4px; padding-top: 6px; box-sizing: border-box; ${info.today ? frameC(PARCH, PLUM, 2) : ""}${dim ? " opacity: 0.35;" : ""}">${px(label, 2)}<div style="display: flex; flex-direction: column-reverse; gap: 2px">${(info.blocks ?? []).map((tag) => `<span style="width: 26px; height: 9px; background: ${TAG[tag]}; box-shadow: 0 0 0 2px ${INK}"></span>`).join("")}${info.hollow ? `<span style="width: 26px; height: 9px; background: ${PARCH_HI}; box-shadow: 0 0 0 2px ${INK}"></span>` : ""}</div>${info.mark ? sp(info.mark, 2, "margin-top: 2px") : ""}</div>`;
const mkMonth = () => {
  const cells = [monthCell("30", {}, true)];
  for (let d = 1; d <= 31; d++) cells.push(monthCell(String(d), MONTH[d]));
  for (let d = 1; d <= 3; d++) cells.push(monthCell(String(d), {}, true));
  return cellar("", 844, [
    `<div style="display: flex; align-items: center; justify-content: space-between; height: 38px; color: ${PARCH}">
<div style="display: flex; align-items: center; gap: 4px"><button aria-label="上個月" style="width: 44px; height: 38px; background: transparent; display: flex; align-items: center; justify-content: center">${pix("left", 16)}</button><span style="display: flex; align-items: baseline; gap: 6px; font-size: 17px; font-weight: 900">${px("12", 3, PARCH)}月</span><button aria-label="下個月" style="width: 44px; height: 38px; background: transparent; display: flex; align-items: center; justify-content: center; opacity: 0.4">${pix("right", 16)}</button></div>
${tap(F.diary, `height: 32px; padding: 0 12px; display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 700; color: ${TEXT}; ${frame(PARCH, 2)}`, `${pix("left", 14)}回這一週`)}
</div>`,
    pan(`<div style="display: grid; grid-template-columns: repeat(7, minmax(0, 1fr))">${["一", "二", "三", "四", "五", "六", "日"].map((d) => `<div style="text-align: center; font-size: 12px; font-weight: 700; color: ${SUB}; height: 20px">${d}</div>`).join("")}${cells.join("")}</div>`, "10px 8px 6px"),
    pan(`<div style="font-size: 14px; font-weight: 900">這個月</div>
<p style="font-size: 13px; font-weight: 500; line-height: 20px; margin-top: 4px">專注 9 小時，收下 12 趟，換到 540 份。<br>蓋好農田，學會 2 樣，拿到 2 張貼紙。</p>
<div style="display: flex; flex-wrap: wrap; gap: 6px 14px; margin-top: 8px; font-size: 12px; font-weight: 700; color: ${SUB}"><span style="display: flex; align-items: center; gap: 6px">${sq(TAG.工作, 8)}工作換穀子</span><span style="display: flex; align-items: center; gap: 6px">${sq(TAG.休閒, 8)}休閒換陶土</span><span style="display: flex; align-items: center; gap: 6px">${sp("field", 1)}那天蓋好了東西</span></div>`),
  ].join("\n"));
};

// ---- 行囊（原本的設定，拿掉標籤與成就之後剩下的） ----
const setRow = (label, value = "", last = false, danger = false) =>
  `<div style="display: flex; align-items: center; justify-content: space-between; height: 50px; font-size: 15px; font-weight: 700;${danger ? ` color: ${DANGER};` : ""}${last ? "" : ` box-shadow: inset 0 -2px 0 0 ${PARCH_LO};`}"><span>${label}</span><span style="display: flex; align-items: center; gap: 8px; font-size: 14px; font-weight: 500; color: ${SUB}">${value}${danger ? "" : pix("right", 14)}</span></div>`;
const cap = (text) => `<div style="font-size: 14px; font-weight: 900; color: ${PARCH}; margin-top: 2px">${text}</div>`;
const mkPack = () => cellar("", 980, [
  `<h1 style="font-size: 26px; font-weight: 900; line-height: 34px; color: ${PARCH}">行囊</h1>`,
  pan(`<div style="display: flex; align-items: center; justify-content: space-between; font-size: 15px; font-weight: 900"><span>主題</span><span style="font-size: 14px; font-weight: 500; color: ${SUB}">藕紫</span></div>
<div style="display: flex; gap: 12px; margin-top: 12px">${[["#F4E9CF", "#49334F"], ["#F6E4E1", "#96464F"], ["#E3EFEA", "#2B6E6E"], ["#E4EAF6", "#2E4590"], ["#F6E8DC", "#B4491C"], ["#EEE8F6", "#6B4E9B"], ["#EEEEEE", "#222222"]].map(([a, b], i) => `<button aria-label="主題 ${i + 1}" style="width: 36px; height: 36px; padding: 0; display: flex; ${i === 0 ? frameC(a, PLUM, 3) : frame(a, 2)}"><span style="flex: 1"></span><span style="flex: 1; background: ${b}"></span></button>`).join("")}</div>`),
  cap("專注"),
  pan(`${setRow("專注節奏", "45 分，休息 5 分")}${setRow("計時中擋 app", "完整版")}${setRow("聚焦模式", "完整版", true)}`, "0 14px"),
  cap("資料"),
  pan(`${setRow("iCloud 同步", "開著")}${setRow("備份與匯入")}${setRow("清除所有資料", "", true, true)}`, "0 14px"),
  cap("其他"),
  pan(`${setRow("一般", "聲音、震動")}${setRow("完整版", "NT$290")}${setRow("支援對話")}${setRow("關於", "", true)}`, "0 14px"),
].join("\n"));

// ================= 骨架三選一 =================
// 甲 地層：一張剖面圖，從天上看到地底
const layerTag = (top, title, note) => `<div style="position: absolute; left: 20px; top: ${top}px; width: 170px"><div style="font-size: 17px; font-weight: 900; line-height: 24px">${title}</div><div style="font-size: 13px; font-weight: 500; line-height: 19px; color: ${SUB}; margin-top: 2px">${note}</div></div>`;
const miniTrip = (time, tag, n) => `<div style="display: flex; align-items: center; gap: 8px; height: 30px">${sq(TAG[tag], 10)}${px(time, 2, SUB)}<span style="flex: 1; font-size: 13px; font-weight: 700">${tag}</span>${px(`+${n}`, 2)}</div>`;
const mkStrata = () => {
  const strip = [
    `<div style="position: absolute; left: 0; right: 0; top: 0; height: 240px; background: ${SKY}"></div>`,
    at(40, 70, sp("cloud")),
    at(300, 40, sp("sun", 4)),
    `<div style="position: absolute; left: 0; right: 0; top: 96px; display: flex; justify-content: center">${px("45:00", 5)}</div>`,
    at(0, 176, sp("fieldIdle")),
    `<div style="position: absolute; left: 0; right: 0; top: 494px; height: 96px; background: ${SOIL}; box-shadow: 0 -3px 0 0 ${INK}, inset 0 3px 0 0 ${SOIL_HI}"><div style="display: flex; gap: 15px; padding: 18px 19px 0">${deckSq(null, pix("down", 24), "地窖")}${startBtn(null)}${deckSq(null, sq(TAG.工作, 18, 3), "工作")}</div></div>`,
    `<div style="position: absolute; left: 0; right: 0; top: 590px; bottom: 0; background: ${SOIL}"></div>`,
    `<div style="position: absolute; left: 19px; right: 19px; top: 616px; display: flex; flex-direction: column; gap: 14px">
${pan(`<div style="font-size: 14px; font-weight: 900">倉庫</div><div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); margin-top: 8px">${[["工作", 145], ["休閒", 90], ["閱讀", 30]].map(([tag, n]) => `<div style="display: flex; flex-direction: column; align-items: center; gap: 4px"><div style="display: flex; align-items: center; gap: 5px; font-size: 12px; font-weight: 700; color: ${SUB}">${sq(TAG[tag], 8)}${GOODS[tag]}</div>${px(String(n), 3)}</div>`).join("")}</div>
<div style="display: flex; align-items: center; gap: 8px; margin-top: 12px">${sp("well", 2)}<span style="font-size: 13px; font-weight: 700">水井</span>${bar(TAG.工作, 145 / 300)}<span style="font-size: 12px; font-weight: 700; white-space: nowrap">還差 155 份</span></div>`)}
<div style="font-size: 14px; font-weight: 900; color: ${PARCH}">今天</div>
${pan(`${miniTrip("14:10", "休閒", 45)}${miniTrip("16:46", "工作", 45)}`, "6px 14px")}
<div style="font-size: 14px; font-weight: 900; color: ${PARCH}">這一週</div>
${pan(`${miniTrip("20:05", "休閒", 45)}<div style="font-size: 12px; font-weight: 500; color: ${SUB}; height: 24px; display: flex; align-items: center">星期三</div>`, "6px 14px")}
<div style="font-size: 14px; font-weight: 900; color: ${PARCH}">更早</div>
${pan(`<div style="display: flex; align-items: center; gap: 10px; height: 40px">${sp("field", 2)}<span style="font-size: 13px; font-weight: 700">12/16 農田蓋好了</span></div>`, "4px 14px")}
${pan(`<div style="display: flex; align-items: center; gap: 10px; height: 40px">${sp("campfire", 2)}<span style="font-size: 13px; font-weight: 700">12/12 營火點起來了，第一天</span></div>`, "4px 14px", PARCH_LO)}
</div>`,
  ].join("\n");
  return `<div style="width: 600px; height: 1200px; position: relative; overflow: hidden; background: ${PARCH}; color: ${TEXT}; ${TC}">
${layerTag(60, "天上", "時間與太陽。右上是科技樹，還沒學的都在那裡。")}
${layerTag(280, "地面", "部落。蓋什麼、送物資，都在這裡點。")}
${layerTag(510, "土層", "開始鈕站在土上。左邊那顆往下挖。")}
${layerTag(630, "地窖第一層", "倉庫：物資有多少、離下一樣多遠。")}
${layerTag(810, "再往下", "日記。越往下捲越早，哪天專注了什麼、部落長了什麼，寫在同一條繩上。")}
${layerTag(1112, "最底下", "第一天。")}
<div style="position: absolute; left: 196px; top: 20px; bottom: 20px; width: 3px; background: ${PARCH_LO}"></div>
<div style="position: absolute; left: 210px; top: 0; width: 390px; height: 1200px; overflow: hidden; box-shadow: -3px 0 0 0 ${INK}">${strip}</div>
</div>`;
};
// 丙 三頁：左右滑照舊，三頁的內容換掉
const mkPager = () => {
  const gap = `<div style="width: 40px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 6px; font-size: 12px; font-weight: 700; color: ${SUB}; ${TC}">${pix("left", 16)}滑${pix("right", 16)}</div>`;
  const cut = (inner) => `<div style="width: 390px; height: 844px; overflow: hidden; box-shadow: 0 0 0 3px ${INK}">${inner}</div>`;
  return `<div style="width: 1262px; height: 856px; box-sizing: border-box; padding: 6px; display: flex; background: ${PARCH_LO}; color: ${TEXT}">${cut(mkDiary("C"))}${gap}${cut(phone(SKY, homeInner("C", false)))}${gap}${cut(mkStore("C"))}</div>`;
};

// ================= 對照表：同一件事現在有兩份 =================
const box = (title, note, fill = PARCH_HI, w = 232) => `<div style="width: ${w}px; box-sizing: border-box; padding: 10px 14px; ${frame(fill)}"><div style="font-size: 16px; font-weight: 900; line-height: 22px">${title}</div><div style="font-size: 13px; font-weight: 500; line-height: 19px; color: ${SUB}; margin-top: 2px">${note}</div></div>`;
const mapRow = (a, b, c) => `<div style="display: flex; align-items: center; gap: 16px">${box(...a)}<span style="width: 16px; display: flex; justify-content: center; font-size: 18px; font-weight: 900">${b ? pix("plus", 16) : ""}</span>${b ? box(...b) : `<div style="width: 232px"></div>`}${pix("right", 22)}${box(c[0], c[1], GOLD_SOFT, 420)}</div>`;
const mkMap = () => `<div style="width: 1100px; height: 570px; box-sizing: border-box; padding: 36px 40px; background: ${PARCH}; color: ${TEXT}; ${TC}">
<h1 style="font-size: 28px; font-weight: 900; line-height: 38px">同一件事，現在有兩份</h1>
<p style="font-size: 15px; font-weight: 500; line-height: 22px; color: ${SUB}; margin-top: 4px">左邊是舊介面留下來的，中間是新玩法後來加的。兩邊講同一件事，所以看起來像混搭。右邊是合起來之後的家。</p>
<div style="display: flex; flex-direction: column; gap: 18px; margin-top: 24px">
${mapRow(["紀錄的天、週、月", "只記專注了多久"], ["部落日記", "只記蓋了什麼"], ["日記", "哪天專注了什麼，部落因此長了什麼，寫在同一條繩上"])}
${mapRow(["分析", "時數、趟數、比例"], ["神諭與物資", "藏在日記半頁與首頁"], ["倉庫", "物資怎麼進來、花去哪、離下一樣還差多少"])}
${mapRow(["設定裡的標籤", "名字、顏色、一趟多長"], ["科技樹的分頁", "一個標籤就是一位神"], ["這趟為誰專注", "開始前選，順便看那條線的下一樣；要改就在這裡改"])}
${mapRow(["設定裡的成就", "17 張貼紙"], ["日記裡的大事", "進了哪個時代、蓋好什麼"], ["貼紙", "收在日記最上面，拿到那天也寫進日記"])}
${mapRow(["設定剩下的", "主題、節奏、資料、購買、支援"], null, ["行囊", "只剩跟玩法無關的，收在地窖右上角"])}
</div>
</div>`;

// ================= 輸出 =================
const PHONE = [390, 844];
const FILES = {
  "Main.dc.html": ["對照表", mkMap(), [1100, 570]],
  "S-strata.dc.html": ["甲 地層：從天上到地底", mkStrata(), [600, 1200]],
  "S-village.dc.html": ["乙 部落當選單", mkHome("B")],
  "S-pager.dc.html": ["丙 三頁照舊，內容換掉", mkPager(), [1262, 856]],
  "A-home.dc.html": ["首頁", mkHome("A"), PHONE, true],
  "A-gods.dc.html": ["這趟為誰專注", mkGods(), PHONE, true],
  "A-bell.dc.html": ["收下這趟", mkBell(), PHONE, true],
  "A-store.dc.html": ["倉庫", mkStore("A"), [390, 950], true],
  "A-diary.dc.html": ["日記", mkDiary("A"), [390, 1060], true],
  "A-month.dc.html": ["日記：整個月", mkMonth(), PHONE, true],
  "A-pack.dc.html": ["行囊", mkPack(), [390, 980], true],
  "B-store.dc.html": ["倉庫：四張", mkStore4(), [390, STORE4_H], true],
  "B-oracle.dc.html": ["神諭卡的四種樣子", mkOracle(), ORACLE_SIZE],
};
const HELMET = `<link href="https://fonts.googleapis.com/css2?family=Noto+Sans+TC:wght@400;500;700;900&display=swap" rel="stylesheet">
<style>
body{margin:0}
button{font:inherit;color:inherit;border:0;margin:0;padding:0;cursor:pointer}
a{color:inherit;cursor:pointer}a:hover{color:inherit}
h1,h2,p{margin:0}
</style>`;
const doc = (title, body, width, height) => `<!doctype html>
<html lang="zh-Hant">
<head>
<meta charset="utf-8">
<title>${title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
${HELMET}
</helmet>
${body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":${width},"height":${height}}}'>
class Component extends DCLogic {
renderVals() {
return {};
}
}
</script>
</body>
</html>
`;
if (LOCAL) {
  const dir = join(ROOT, "preview");
  mkdirSync(dir, { recursive: true });
  for (const [name, [title, body]] of Object.entries(FILES)) {
    writeFileSync(join(dir, name.replace(".dc.html", ".html")), `<!doctype html><html lang="zh-Hant"><head><meta charset="utf-8"><title>${title}</title>${HELMET}</head><body>${body}</body></html>`, "utf8");
  }
}
for (const [name, [title, body, size = PHONE]] of Object.entries(FILES)) {
  writeFileSync(join(OUT, name), doc(title, body, ...size), "utf8");
  console.log(name, size.join("×"), body.length);
}
writeFileSync(join(ROOT, "used.json"), JSON.stringify([...USED].sort()), "utf8");

const pos = {
  "Main.dc.html": [0, 0],
  "S-strata.dc.html": [0, 1000], "S-village.dc.html": [680, 1000], "S-pager.dc.html": [1150, 1000],
  "A-home.dc.html": [0, 2700], "A-gods.dc.html": [470, 2700], "A-bell.dc.html": [940, 2700], "A-store.dc.html": [1410, 2700],
  "A-diary.dc.html": [1880, 2700], "A-month.dc.html": [2350, 2700], "A-pack.dc.html": [2820, 2700],
  "B-store.dc.html": [0, 4200], "B-oracle.dc.html": [470, 4200],
};
const boards = {};
for (const [name, [title, , size = PHONE, live]] of Object.entries(FILES)) {
  const [x, y] = pos[name];
  boards[name] = { x, y, w: size[0], h: size[1], title, ...(live ? { is_interactive: true } : {}) };
}
const index = {
  v: 3,
  createdOnFiles: { v: 1, at: "2026-12-25T12:40:00.000Z" },
  title: "專注部落 介面以玩法重排",
  launch: { view: "canvas" },
  pages: [],
  boards,
  order: Object.keys(FILES),
  notes: {
    t1: { x: 0, y: -300, text: "為什麼像混搭", kind: "title1", maxW: 1100 },
    t2: { x: 0, y: 700, text: "骨架三選一：這些東西怎麼連起來", kind: "title1", maxW: 2400 },
    t3: { x: 0, y: 2400, text: "每一頁重做（用甲的外框畫，可以播放點著走）", kind: "title1", maxW: 3200 },
    s2: {
      x: -520, y: 1000, w: 420, fill: "green",
      text: "甲 地層（推薦）：整個 app 是一個上下的世界。天上是還沒學的，地面是現在，往下挖是倉庫與以前的日子。左右滑的三頁拿掉。\n\n乙 部落當選單：倉庫、日記、貼紙、科技樹、行囊都是部落裡的東西，點它就打開。最像遊戲，但第一次要靠小字牌才知道能點。\n\n丙 三頁照舊：左右滑不變，左邊換成日記、右邊換成倉庫。改最少，但還是三頁各過各的。",
    },
    s3: {
      x: -520, y: 2700, w: 420, fill: "blue",
      text: "每一頁改了什麼\n· 首頁：多一行「水井還差幾份」，這趟走完會剩多少先講。\n· 這趟為誰專注：標籤從設定搬過來。一個標籤一位神，選的時候就看得到那條線的下一樣。\n· 收下這趟：跟首頁同一個畫面，部落不會再被推上去遮住。換到的物資下面接著寫離下一樣多遠。\n· 倉庫：原本的分析。同樣的時數與趟數，多了每種物資離下一樣多遠。\n· 日記：原本的紀錄加上部落日記。專注和部落的事寫在同一條繩上。\n· 行囊：設定拿掉標籤與成就之後剩下的。",
    },
    s4: {
      x: 940, y: 3640, w: 390, fill: "orange",
      text: "收下這趟照多米在另一個對話選的那一版擺：跟首頁同一個畫面，倒數原地變成加幾份。這裡多加的只有「水井還差幾份」那一顆。",
    },
    t4: { x: 0, y: 3900, text: "倉庫四張與神諭卡（12-25 分析流程定案，等多米看版面）", kind: "title1", maxW: 2054 },
    s5: {
      x: -520, y: 4200, w: 420, fill: "teal",
      text: "倉庫：四張（左）\n· 原本六、七張卡，收成四張。上一排那張「倉庫」是舊的，留著對照。\n· 第一張：「你平常一天」收在最下面一列。\n· 第二張：每種物資多一句這週花的時間，標籤占幾成那張拿掉。這週沒進的那種，小字就不寫進幾份。\n· 第三張：神諭旁邊標「新的」。完整版那一列這一輪不畫。\n· 第四張：精怪併在「這兩週記了什麼」上面。精怪先放灰色方塊，動工時換成現成的小圖。\n\n神諭卡的四種樣子（右）\n· 左邊兩張這一輪做。上週不到 5 趟，就留專注多久那一句。\n· 右邊兩張等之後做週報再做，這一輪不做，先看方向。\n\n多米看過版面再動畫面。",
    },
  },
  designSystems: [],
};
writeFileSync(join(OUT, "canvas.json"), JSON.stringify(index, null, 1), "utf8");
console.log("canvas.json ok，用到的圖：", [...USED].sort().join(" "));
