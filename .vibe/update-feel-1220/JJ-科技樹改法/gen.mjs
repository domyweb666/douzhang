// 產生「專注部落：鎖定畫面卡片與科技樹改法」畫布的檔案（JJ，2026-12-27）。
// 用法：node gen.mjs <輸出根目錄> <像素圖資料夾（每張 png＋sizes.json）> [--preview]
//   --preview：圖讀本機檔，另外寫一份不用畫布也打得開的 html 到 <輸出根目錄>/preview/
// 顏色、像素框、點陣數字照 GG-玩法當家/gen.mjs 的寫法（那邊是從 DD 搬來的）。
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { DIGITS } from "../DD-介面重新規劃/digits.mjs";

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = process.argv[2];
const ART = process.argv[3].replace(/\\/g, "/");
const LOCAL = process.argv[4] === "--preview";
const OUT = join(ROOT, "project");
mkdirSync(OUT, { recursive: true });

const SIZES = JSON.parse(readFileSync(join(ART, "sizes.json"), "utf8"));
const IDS = JSON.parse(readFileSync(join(HERE, "ids.json"), "utf8"));
const sp = (key, scale = 3, extra = "") => {
  if (!SIZES[key]) throw new Error(`沒有這張圖：${key}`);
  if (!LOCAL && !IDS[key]) throw new Error(`這張圖還沒上傳：${key}`);
  const [w, h] = SIZES[key];
  const src = LOCAL ? `file:///${ART}/${key}.png` : `/_blob/${IDS[key]}`;
  return `<img src="${src}" alt="" style="width: ${w * scale}px; height: ${h * scale}px; image-rendering: pixelated; display: block; flex: none; ${extra}">`;
};

// ---- 顏色（app 淺色那一組） ----
const INK = "#2B2329", TEXT = "#2B2329", SUB = "#4A4048";
const PLUM = "#49334F", PLUM_HI = "#6A4E72", ON_PLUM = "#FFFFFF";
const PARCH = "#F4E9CF", PARCH_HI = "#FBF4E2", PARCH_LO = "#E6D6AE";
const SKY = "#A9D6EA", GRASS = "#9CC873", GRASS_LO = "#7FB05A", SOIL = "#5B4032", SOIL_HI = "#7C5A44";
const GOLD = "#E0A82E", GOLD_SOFT = "#FFF1C2", WIRE_GOLD = "#C08A14", DIM_LABEL = "#5E5445", FAR = "#DCCFAF";
const TAG = { 工作: "#E99BC2", 閱讀: "#F28C3A" };
const TINT = { 工作: "#F6CFE2", 閱讀: "#FAD2AE" };
const RES = { 穀子: "#F04438", 石頭: "#B9B2C4", 顏料: "#F28C3A", 木頭: "#FFC72E", 獸皮: "#8CC25A", 陶土: "#C08D62" };
const TC = "font-family: 'Noto Sans TC', 'PingFang TC', 'Microsoft JhengHei', system-ui, sans-serif";

const frameC = (fill, color, u = 3, depth = 0, extra = "") =>
  `background: ${fill}; box-shadow: 0 -${u}px 0 0 ${color}, 0 ${u}px 0 0 ${color}, -${u}px 0 0 0 ${color}, ${u}px 0 0 0 ${color}` +
  (depth ? `, 0 ${u + depth}px 0 0 ${color}` : "") + (extra ? `, ${extra}` : "");
const frame = (fill, u = 3, depth = 0, extra = "") => frameC(fill, INK, u, depth, extra);
const sq = (color, size = 10, u = 2, line = INK) =>
  `<span style="display: inline-block; flex: none; width: ${size}px; height: ${size}px; background: ${color}; box-shadow: 0 0 0 ${u}px ${line}"></span>`;

const PIX = {
  tree: [[3, 0, 2, 2], [3, 2, 1, 2], [1, 4, 6, 1], [1, 4, 1, 2], [6, 4, 1, 2], [0, 6, 3, 2], [5, 6, 3, 2]],
  check: [[1, 4, 1, 1], [2, 5, 1, 1], [3, 6, 1, 1], [4, 5, 1, 1], [5, 4, 1, 1], [6, 3, 1, 1], [2, 4, 1, 1], [3, 5, 1, 1], [4, 4, 1, 1], [5, 3, 1, 1], [6, 2, 1, 1]],
  left: [[4, 1, 1, 1], [3, 2, 2, 1], [2, 3, 3, 1], [3, 4, 2, 1], [4, 5, 1, 1]],
  right: [[3, 1, 1, 1], [3, 2, 2, 1], [3, 3, 3, 1], [3, 4, 2, 1], [3, 5, 1, 1]],
  pin: [[2, 0, 4, 1], [2, 1, 4, 3], [1, 4, 6, 1], [3, 5, 2, 3]],
  lock: [[3, 1, 2, 1], [2, 2, 1, 2], [5, 2, 1, 2], [1, 4, 6, 3]],
};
const pix = (name, size = 24, color = "currentColor") =>
  `<svg aria-hidden="true" viewBox="0 0 8 8" width="${size}" height="${size}" shape-rendering="crispEdges" fill="${color}" style="display: block; flex: none">` +
  PIX[name].map((r) => `<rect x="${r[0]}" y="${r[1]}" width="${r[2]}" height="${r[3]}"></rect>`).join("") + `</svg>`;

// 點陣數字（字形二：多米 12-24 選的）與等級的四個字母
const LETTERS = {
  S: [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
  A: [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
  B: ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
  C: [".####", "#....", "#....", "#....", "#....", "#....", ".####"],
};
const bitmap = (list, gap, cell, color, label, style) => {
  let x = 0, rects = "";
  for (const rows of list) {
    rows.forEach((row, y) => { for (const run of row.matchAll(/#+/g)) rects += `<rect x="${x + run.index}" y="${y}" width="${run[0].length}" height="1"></rect>`; });
    x += rows[0].length + gap;
  }
  const cols = x - gap, tall = list[0].length;
  return `<svg role="img" aria-label="${label}" viewBox="0 0 ${cols} ${tall}" width="${cols * cell}" height="${tall * cell}" shape-rendering="crispEdges" fill="${color}" style="${style}">${rects}</svg>`;
};
const F2 = DIGITS.two;
const px = (text, cell = 2, color = TEXT, style = "display: block; flex: none") =>
  bitmap([...String(text)].map((ch) => F2.glyphs[ch]), F2.gap, cell, color, text, style);
const pxi = (text, cell = 2, color = TEXT) => px(text, cell, color, "display: inline-block; vertical-align: baseline");
const letter = (ch, cell = 4, color = TEXT) => bitmap([LETTERS[ch]], 1, cell, color, `${ch} 級`, "display: block; flex: none");

// ================= 一、鎖定畫面那張卡 =================
const lock = (inner, h = 700) =>
  `<div style="width: 390px; height: ${h}px; position: relative; overflow: hidden; background: #1F3B73; ${TC}">
<div aria-hidden="true" style="position: absolute; left: 150px; top: -240px; width: 460px; height: 560px; border-radius: 50%; background: #3F63B8"></div>
<div aria-hidden="true" style="position: absolute; left: -150px; top: ${h - 320}px; width: 520px; height: 520px; border-radius: 50%; background: #2F7570"></div>
<div style="position: relative; padding: 24px 16px; display: flex; flex-direction: column; gap: 10px">
${inner}
</div>
</div>`;
const lockLabel = (text) => `<div style="padding: 8px 6px 0; font-size: 13px; font-weight: 700; line-height: 20px; color: #FFFFFF">${text}</div>`;
const lockNote = (text) => `<p style="margin: 0; padding: 10px 6px 0; font-size: 14px; font-weight: 500; line-height: 22px; color: #FFFFFF">${text}</p>`;
const card = (bg, inner) => `<div style="width: 358px; height: 150px; border-radius: 26px; overflow: hidden; position: relative; background: ${bg}">${inner}</div>`;
const tagRow = (note, c) =>
  `<div style="display: flex; align-items: center; gap: 7px; font-size: 13px; font-weight: 700; line-height: 18px; color: ${c.text}; white-space: nowrap">${sq(TAG.工作, 9, 2, c.line)}工作<span style="color: ${c.sub}; font-weight: 500">${note}</span></div>`;
const pbar = (share, c, w = 150) =>
  `<div style="width: ${w}px; height: 8px; background: ${c.track}; box-shadow: 0 0 0 2px ${c.line}"><div style="width: ${share}%; height: 8px; background: ${c.fill}"></div></div>`;
const head = (text, c, size = 34) => `<div style="font-size: ${size}px; font-weight: 900; line-height: ${size + 6}px; color: ${c.head ?? c.text}; white-space: nowrap">${text}</div>`;
const small = (text, c, size = 13) => `<div style="font-size: ${size}px; font-weight: 700; line-height: 18px; color: ${c.sub}; white-space: nowrap">${text}</div>`;
const startBtn = (fill, color, line, hi) =>
  `<button style="box-sizing: border-box; width: 104px; height: 44px; border: 0; padding: 0; font: inherit; font-size: 17px; font-weight: 900; letter-spacing: 4px; text-indent: 4px; color: ${color}; ${frameC(fill, line, 3, 3, `inset 0 3px 0 0 ${hi}`)}">開始</button>`;
const col = (left, top, inner, gap = 8) => `<div style="position: absolute; left: ${left}px; top: ${top}px; display: flex; flex-direction: column; align-items: flex-start; gap: ${gap}px">${inner}</div>`;

// 現在的（照多米 12-27 的截圖：米色底、白字）
const mkNow = () => lock(`
${lockLabel("現在（你截圖那張）")}
${card("#E3D4AE", `<div style="position: absolute; left: 24px; top: 26px; display: flex; flex-direction: column; gap: 4px; color: #FFFFFF">
<div style="display: flex; align-items: center; gap: 7px; font-size: 15px; font-weight: 600; line-height: 20px">${sq("#FFC72E", 10, 2, "#8A6A2E")}新標籤</div>
<div style="font-size: 34px; font-weight: 800; line-height: 42px">到了</div>
<div style="font-size: 17px; line-height: 22px; color: rgba(255,255,255,0.62)">15 分</div>
</div>`)}
<h1 style="margin: 0; padding: 18px 6px 0; font-size: 20px; font-weight: 900; line-height: 28px; color: #FFFFFF">醜在哪</h1>
${lockNote("1　字是白的，底是米色，幾乎看不到。")}
${lockNote("2　一大片空的。app 裡是像素部落，這張卡上一點都沒有。")}
${lockNote("3　「15 分」沒說是什麼。這趟多長？還是今天做了多久？")}
${lockNote("4　到了以後該做什麼，沒講。")}
`);

// 甲 夜裡的營火：顏色固定是深的，不跟系統換
const N = { text: "#F2E8DA", sub: "#C4B59C", line: "#A8946F", track: "#3D3149", fill: "#F2C94C", head: "#F2C94C" };
const fireScene = (raise, alt) =>
  `<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 24px; background: #2A2233; box-shadow: inset 0 3px 0 0 #3D3149"></div>
<div style="position: absolute; right: 22px; bottom: 17px; display: flex; align-items: flex-end; gap: 6px">${sp(raise ? "villagerRaise" : "villager", 4)}${sp(alt ? "campfireAlt" : "campfire", 5)}${sp(raise ? "farmerRaise" : "farmer", 4)}</div>` +
  (alt ? [[262, 44], [286, 30], [248, 62]].map(([l, t]) => `<span aria-hidden="true" style="position: absolute; left: ${l}px; top: ${t}px; width: 5px; height: 5px; background: #F2C94C"></span>`).join("") : "");
const mkLockA = () => lock(`
${lockLabel("專注中")}
${card("#1C1722", `${fireScene(false, false)}${col(20, 18, `${tagRow("專注中，走完換 45 份", N)}${px("24:59", 5, N.text)}${pbar(45, N)}`, 10)}`)}
${lockLabel("到了")}
${card("#1C1722", `${fireScene(true, true)}${col(20, 18, `${tagRow("45 分", N)}${head("到了", N)}${small("+45 份，打開來收下", { sub: N.text }, 14)}`, 6)}`)}
${lockLabel("休息完")}
${card("#1C1722", `${fireScene(false, false)}${col(20, 12, `${tagRow("休息完了", N)}${head("再來一趟", { text: N.text }, 24)}${startBtn("#F2C94C", "#2B1830", "#A8946F", "#FFE28A")}`, 6)}`)}
${lockNote("底色固定是深的，什麼桌布、深色淺色都看得清楚。營火就是 app 的 logo。")}
`);

// 乙 地平線：首頁縮小版
const D = { text: INK, sub: SUB, line: INK, track: "#DCEBF2", fill: PLUM };
const M = { text: "#F2E8DA", sub: "#C4B59C", line: "#A8946F", track: "#2C4660", fill: "#F2C94C" };
const landScene = (c, grass, lo, raise, sunLeft, sunTop, night) =>
  `<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 40px; background: ${grass}; box-shadow: inset 0 3px 0 0 ${lo}"></div>` +
  (night
    ? [[214, 22], [262, 40], [318, 18], [296, 58], [236, 60]].map(([l, t]) => `<span aria-hidden="true" style="position: absolute; left: ${l}px; top: ${t}px; width: 3px; height: 3px; background: #F2E8DA"></span>`).join("")
    : `<div style="position: absolute; left: ${sunLeft}px; top: ${sunTop}px">${sp("sun", 3)}</div><div style="position: absolute; left: 208px; top: 22px">${sp("cloud", 3)}</div>`) +
  `<div style="position: absolute; right: 12px; bottom: 30px; display: flex; align-items: flex-end; gap: 5px">${sp(raise ? "villagerRaise" : "villager", 3)}${sp("campfire", 3)}${sp("hut", 3)}${sp("tree", 3)}</div>`;
const mkLockB = () => lock(`
${lockLabel("專注中")}
${card(SKY, `${landScene(D, GRASS, GRASS_LO, false, 300, 14)}${col(20, 14, `${tagRow("專注中", D)}${px("24:59", 5, INK)}${pbar(45, D)}`, 8)}`)}
${lockLabel("到了")}
${card(SKY, `${landScene(D, GRASS, GRASS_LO, true, 316, 44)}${col(20, 14, `${tagRow("45 分", D)}${head("到了", D)}${small("+45 份，打開來收下", { sub: INK }, 14)}`, 5)}`)}
${lockLabel("專注中（深色）")}
${card("#22364A", `${landScene(M, "#3E5A34", "#2F4728", false, 0, 0, true)}${col(20, 14, `${tagRow("專注中", M)}${px("24:59", 5, M.text)}${pbar(45, M)}`, 8)}`)}
${lockNote("最像首頁。白天那張在晚上的鎖定畫面會很亮；太陽只有卡片更新時才換位置，不會每秒走。")}
`);

// 丙 木牌：app 裡的羊皮紙牌子
const P = { text: INK, sub: SUB, line: INK, track: PARCH_LO, fill: PLUM };
const signCard = (tileFill, fire, inner) =>
  card(PARCH, `<div style="position: absolute; left: 15px; top: 13px; width: 328px; height: 124px; ${frame(PARCH_HI)}">
<div style="position: absolute; left: 14px; top: 20px; width: 84px; height: 84px; display: flex; align-items: center; justify-content: center; ${frame(tileFill, 3)}">${sp(fire, 5)}</div>
${col(116, 10, inner, 6)}
</div>`);
const mkLockC = () => lock(`
${lockLabel("專注中")}
${signCard(PARCH, "campfire", `${tagRow("專注中", P)}${px("24:59", 5, INK)}${pbar(45, P, 170)}${small("走完換 45 份", P, 12)}`)}
${lockLabel("到了")}
${signCard(GOLD_SOFT, "campfireAlt", `${tagRow("45 分", P)}${head("到了", P)}${small("+45 份，打開來收下", { sub: INK }, 14)}`)}
${lockLabel("休息完")}
${signCard(PARCH, "campfire", `${tagRow("休息完了", P)}${head("再來一趟", P, 22)}${startBtn(PLUM, ON_PLUM, INK, PLUM_HI)}`)}
${lockNote("跟 app 裡的牌子同一種。字固定用深色，不會再白字壓米色；淺色的卡在晚上還是偏亮。")}
`);

// ================= 二、現在的樹卡在哪 =================
const LINES = [
  ["一般", "#F04438", "穀子", [0, 0, 0, 0, 0]],
  ["工作", TAG.工作, "石頭", [3, 3, 2, 0, 0]],
  ["閱讀", TAG.閱讀, "顏料", [3, 1, 0, 0, 0]],
  ["學習", "#FFC72E", "木頭", [0, 0, 0, 0, 0]],
  ["運動", "#8CC25A", "獸皮", [0, 0, 0, 0, 0]],
  ["自訂的", "#7C6BC4", "陶土", [0, 0, 0, 0, 0]],
];
const cell3 = (lit, color) => `<div style="display: flex; gap: 5px">${[0, 1, 2].map((i) => `<span style="width: 26px; height: 22px; background: ${i < lit ? color : FAR}; box-shadow: 0 0 0 2px ${i < lit ? INK : "#B7A987"}"></span>`).join("")}</div>`;
const lineCol = ([name, color, good, rows]) => {
  const lit = rows.reduce((a, b) => a + b, 0);
  return `<div style="display: flex; flex-direction: column; align-items: center; gap: 9px; width: 124px">
<div style="display: flex; align-items: center; gap: 6px; font-size: 15px; font-weight: 900; line-height: 20px">${sq(color, 10)}${name}</div>
<div style="font-size: 12px; font-weight: 500; line-height: 16px; color: ${SUB}">換${good}</div>
${rows.map((n) => cell3(n, color)).join("")}
<div style="display: flex; align-items: baseline; gap: 2px; padding-top: 2px">${px(`${lit}/15`, 2, lit ? INK : DIM_LABEL)}</div>
<div style="font-size: 12px; font-weight: 700; line-height: 16px; color: ${lit ? INK : DIM_LABEL}">${lit ? "有在動" : "不會動"}</div>
</div>`;
};
const fact = (big, text) => `<div style="flex: 1; min-width: 0; box-sizing: border-box; padding: 14px 16px; display: flex; flex-direction: column; gap: 6px; ${frame(PARCH_HI)}">
<div style="font-size: 20px; font-weight: 900; line-height: 26px">${big}</div>
<p style="margin: 0; font-size: 14px; font-weight: 500; line-height: 21px; color: ${SUB}">${text}</p>
</div>`;
const mkTreeNow = () => `<div style="width: 1100px; min-height: 600px; box-sizing: border-box; padding: 36px 40px 40px; display: flex; flex-direction: column; gap: 22px; background: ${PARCH}; color: ${TEXT}; ${TC}">
<div>
<h1 style="margin: 0; font-size: 28px; font-weight: 900; line-height: 36px">現在的樹：一個標籤一條線，各用各的物資</h1>
<p style="margin: 6px 0 0; font-size: 15px; font-weight: 500; line-height: 22px; color: ${SUB}">例子：只用「工作」和「閱讀」的人。每一格是一排的技術、房子、祭典。</p>
</div>
<div style="display: flex; gap: 22px; align-items: flex-start; padding: 20px 22px; ${frame(PARCH_HI)}">
${LINES.map(lineCol).join("\n")}
<div style="display: flex; flex-direction: column; align-items: center; gap: 9px; width: 124px">
<div style="display: flex; align-items: center; gap: 6px; font-size: 15px; font-weight: 900; line-height: 20px">${sq(INK, 10)}合</div>
<div style="font-size: 12px; font-weight: 500; line-height: 16px; color: ${SUB}">兩種各付一半</div>
${["一般＋工作", "閱讀＋學習", "運動＋自訂"].map((t) => `<div style="width: 112px; height: 22px; display: flex; align-items: center; justify-content: center; font-size: 11px; font-weight: 700; color: ${DIM_LABEL}; background: ${FAR}; box-shadow: 0 0 0 2px #B7A987">${t}</div>`).join("")}
<div style="height: 53px"></div>
<div style="display: flex; align-items: baseline; gap: 2px; padding-top: 2px">${px("0/3", 2, DIM_LABEL)}</div>
<div style="font-size: 12px; font-weight: 700; line-height: 16px; color: ${DIM_LABEL}">開不了</div>
</div>
</div>
<div style="display: flex; gap: 18px; align-items: stretch">
${fact("93 顆，分 7 頁", "六條線各 15 顆，再加 3 顆「合」。要一頁一頁翻，才知道自己在哪。")}
${fact("四條線永遠是 0", "物資跟著標籤走。沒用的標籤沒有物資，那一頁就是一整頁灰的。")}
${fact("三顆「合」都開不了", "每一顆都要兩個標籤各蓋到第二棟。只用工作和閱讀，剛好一組都湊不到。")}
${fact("半年點亮 14 顆", "12-23 的試算：一週 8 趟、只用一個標籤的人。中間最長 40 天沒有新東西。")}
</div>
</div>`;

// ================= 三、三個方案 =================
const phone = (bg, inner, h = 844) => `<div style="width: 390px; height: ${h}px; position: relative; overflow: hidden; background: ${bg}; color: ${TEXT}; ${TC}">\n${inner}\n</div>`;
const at = (left, top, inner, extra = "") => `<div style="position: absolute; left: ${left}px; top: ${top}px; ${extra}">${inner}</div>`;
const PLATE = `box-sizing: border-box; height: 38px; padding: 0 12px; display: flex; align-items: center; gap: 8px; font-size: 15px; font-weight: 700; white-space: nowrap`;
const plate = (inner, fill = PARCH) => `<div style="${PLATE}; ${frame(fill)}">${inner}</div>`;
const mainBtn = (label, grey = false) =>
  `<button style="box-sizing: border-box; width: 100%; height: 56px; border: 0; padding: 0; font: inherit; font-size: 20px; font-weight: 900; color: ${grey ? DIM_LABEL : ON_PLUM}; ${grey ? frame(PARCH_LO, 3, 5) : frame(PLUM, 3, 5, `inset 0 3px 0 0 ${PLUM_HI}`)}">${label}</button>`;
const strip = (top, list) =>
  `<div style="position: absolute; left: 19px; right: 19px; top: ${top}px; height: 46px; display: grid; grid-template-columns: repeat(${list.length}, minmax(0, 1fr)); ${frame(PARCH)}">` +
  list.map(([name, n, color]) => `<div style="display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 3px"><div style="display: flex; align-items: center; gap: 5px; font-size: 11px; font-weight: 700; line-height: 14px; color: ${SUB}">${color ? sq(color, 7) : ""}${name}</div>${px(String(n), 2)}</div>`).join("") +
  `</div>`;
const chip = (icon, text) => `<div style="box-sizing: border-box; height: 34px; padding: 0 10px; display: flex; align-items: center; gap: 8px; font-size: 13px; font-weight: 700; white-space: nowrap; ${frame(PARCH_HI, 2)}">${sp(icon, 2)}${text}</div>`;

// 收下那一刻：跟首頁同一個畫面（12-25 選的鈴響丙），中間那一塊各方案不一樣
const bell = ({ right, stock, center, extraFolk = "", built = [], sky = true, top = 180 }) => phone(SKY, `
<div style="position: absolute; left: 19px; right: 19px; top: 58px; display: flex; justify-content: space-between">${plate(`石器時代${pix("right", 16)}`)}${right}</div>
${stock}
${sky ? `${at(318, 176, sp("sun", 3))}${at(26, 184, sp("cloud", 3))}` : ""}
<div style="position: absolute; left: 0; right: 0; top: ${top}px; display: flex; flex-direction: column; align-items: center; gap: 12px">
${center}
</div>
<div style="position: absolute; left: 0; right: 0; top: 446px; height: 254px; background: ${GRASS}; box-shadow: inset 0 3px 0 0 ${GRASS_LO}"></div>
${at(18, 404, sp("tree", 3))}${at(174, 404, sp("tree", 3))}${at(322, 404, sp("tree", 3))}
${[["field", 26, 478], ["axe", 106, 472], ["mural", 190, 484], ["hut", 280, 480], ["sunstone", 44, 548], ["knots", 268, 538], ...built].map(([k, l, t]) => at(l, t, sp(k, 3))).join("")}
${at(136, 612, `<div style="display: flex; align-items: flex-end; gap: 8px">${sp("villagerRaise", 3)}${sp("campfireAlt", 3)}${sp("farmerRaise", 3)}${sp("smithRaise", 3)}</div>`)}
${extraFolk}
<div style="position: absolute; left: 0; right: 0; top: 700px; bottom: 0; background: ${SOIL}; box-shadow: 0 -3px 0 0 ${INK}, inset 0 3px 0 0 ${SOIL_HI}"><div style="padding: 22px 19px 0">${mainBtn("收下")}</div></div>
`);
const treePlate = plate(`${pix("tree", 18)}科技樹`);
const doing = `<div style="display: flex; align-items: center; gap: 7px; font-size: 15px; font-weight: 700; line-height: 20px">${sq(TAG.工作, 10)}工作 45 分，到了</div>`;

const mkA1 = () => bell({
  right: treePlate,
  stock: strip(112, [["物資", 265, null]]),
  center: `${doing}${px("+45", 8)}<div style="font-size: 15px; font-weight: 700; line-height: 20px">物資 +45 份</div>${chip("well", "水井蓋得起了，還要 105 份")}`,
});

const gradeBox = (ch, note, on) =>
  `<div style="flex: 1; min-width: 0; height: 52px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 4px; ${on ? frameC(GOLD_SOFT, INK, 2) : frameC(PARCH, "#B7A987", 2)}">${letter(ch, 2, on ? INK : DIM_LABEL)}<span style="font-size: 10px; font-weight: 700; line-height: 12px; color: ${on ? INK : DIM_LABEL}; white-space: nowrap">${note}</span></div>`;
const gainRow = (color, name, n, note) =>
  `<div style="display: flex; align-items: center; gap: 8px; font-size: 14px; font-weight: 700; line-height: 20px; white-space: nowrap">${sq(color, 9)}${name}<span style="display: inline-flex; align-items: baseline">${px(`+${n}`, 2)}</span><span style="font-size: 12px; font-weight: 500; color: ${SUB}">${note}</span></div>`;
const bundle = (rows) =>
  `<div style="box-sizing: border-box; width: 330px; padding: 14px; display: flex; flex-direction: column; gap: 12px; ${frame(PARCH_HI)}">
<div style="display: flex; align-items: center; gap: 14px">
<div style="width: 64px; height: 64px; flex: none; display: flex; align-items: center; justify-content: center; ${frame(GOLD_SOFT, 3)}">${letter("A", 6)}</div>
<div style="display: flex; flex-direction: column; gap: 5px">
<div style="display: flex; align-items: center; gap: 6px; font-size: 12px; font-weight: 700; line-height: 16px; color: ${SUB}">${sq(TAG.工作, 8)}工作 45 分，村民扛回一包</div>
${rows}
</div>
</div>
<div style="display: flex; gap: 8px">${gradeBox("C", "照實", false)}${gradeBox("B", "多兩成", false)}${gradeBox("A", "多五成", true)}${gradeBox("S", "多一倍＋稀有", false)}</div>
</div>`;
const mkB1 = () => bell({
  right: treePlate,
  stock: strip(112, [["石頭", 245, RES.石頭], ["木頭", 68, RES.木頭], ["穀子", 120, RES.穀子]]),
  center: `${bundle(`${gainRow(RES.木頭, "木頭", 45, "這趟 45 分")}${gainRow(RES.石頭, "石頭", 23, "A 級多帶的")}`)}${chip("well", "水井：木頭還差 32，下一包先帶木頭")}`,
  extraFolk: at(96, 618, sp("basket", 3)),
  sky: false,
});
const didRow = (icon, text) => `<div style="display: flex; align-items: center; gap: 10px; font-size: 14px; font-weight: 700; line-height: 20px; white-space: nowrap"><span style="width: 36px; display: flex; justify-content: center">${sp(icon, 2)}</span>${text}</div>`;
const mkC1 = () => bell({
  right: plate(`部落學到哪${pix("right", 16)}`),
  stock: "",
  top: 124,
  sky: false,
  center: `${doing}
<div style="box-sizing: border-box; width: 330px; padding: 14px; display: flex; flex-direction: column; gap: 10px; ${frame(PARCH_HI)}">
<div style="display: flex; align-items: center; gap: 12px">
<div style="width: 48px; height: 48px; flex: none; display: flex; align-items: center; justify-content: center; ${frame(GOLD_SOFT, 3)}">${letter("A", 4)}</div>
<div style="font-size: 14px; font-weight: 700; line-height: 20px">扛回一包 A 級，一共 68 份。<br>村民拿去做了：</div>
</div>
${didRow("well", "水井蓋好了")}
${didRow("kiln", "窯開始蓋，蓋到 18%")}
</div>
<div style="display: flex; align-items: center; gap: 10px">${chip("abacus", "接下來他們想蓋算數板")}</div>`,
  built: [["well", 196, 548]],
  extraFolk: at(96, 618, sp("basket", 3)),
});

// 一棵樹：五個時代五排，一排六樣
const ROWS = [
  ["石器時代", [["field", "農田", "工作"], ["axe", "石斧", "工作"], ["mural", "壁畫", "閱讀"], ["sunstone", "曆法石", "工作"], ["range", "狩獵場", "open"], ["hut", "小屋", "閱讀"]]],
  ["農耕時代", [["well", "水井", "site"], ["kiln", "窯", "open"], ["knots", "結繩記事", "閱讀"], ["abacus", "算數板", "open"], ["stable", "馬廄", "open"], ["longhouse", "長屋", "open"]]],
  ["青銅時代", [["barn", "倉庫", "next"], ["workshop", "工坊", "next"], ["tablet", "文字石板", "next"], ["observatory", "觀星台", "next"], ["arena", "競技場", "next"], ["stonehouse", "石屋", "next"]]],
  ["鐵器時代", [["mill", "水車磨坊", "far"], ["smithy", "鐵匠鋪", "far"], ["scriptorium", "抄書房", "far"], ["armillary", "渾天儀", "far"], ["armory", "武器庫", "far"], ["tilehouse", "瓦房", "far"]]],
  ["城邦時代", [["market", "市集", "far"], ["foundry", "大熔爐", "far"], ["library", "圖書館", "far"], ["skytower", "天文塔", "far"], ["arch", "凱旋門", "far"], ["tower", "塔樓", "far"]]],
];
const ROW_NOTE = ["蓋好 5 樣", "蓋好 1 樣，再 2 樣開下一排", "上一排蓋好 3 樣就開", "", ""];
const tile = ([key, name, state], pinned) => {
  const built = TINT[state];
  const fill = built ?? (state === "open" ? GOLD_SOFT : state === "site" ? PARCH_HI : FAR);
  const line = built || state === "site" ? INK : state === "open" ? WIRE_GOLD : "#B7A987";
  const dim = state === "next" || state === "far";
  const art = state === "far"
    ? `<span style="font-size: 20px; font-weight: 900; color: ${DIM_LABEL}">?</span>`
    : sp(key, 2, dim ? "opacity: 0.4" : "");
  const mark = built
    ? `<span style="position: absolute; right: -5px; bottom: -5px; width: 16px; height: 16px; display: flex; align-items: center; justify-content: center; background: ${INK}">${pix("check", 12, PARCH_HI)}</span>`
    : state === "site"
      ? `<span style="position: absolute; left: 4px; right: 4px; bottom: 4px; height: 5px; background: ${PARCH_LO}; box-shadow: 0 0 0 1px ${INK}"><span style="display: block; width: 65%; height: 5px; background: ${PLUM}"></span></span>`
      : "";
  const pin = pinned && state === "site" ? `<span style="position: absolute; left: -6px; top: -6px; width: 18px; height: 18px; display: flex; align-items: center; justify-content: center; background: ${GOLD}; box-shadow: 0 0 0 2px ${INK}">${pix("pin", 12, INK)}</span>` : "";
  return `<div style="display: flex; flex-direction: column; align-items: center; gap: 5px; min-width: 0">
<div style="position: relative; width: 48px; height: 48px; display: flex; align-items: center; justify-content: center; ${frameC(fill, line, 2)}">${art}${mark}${pin}</div>
<div style="font-size: 10px; font-weight: 700; line-height: 13px; color: ${dim ? DIM_LABEL : INK}; white-space: nowrap">${name}</div>
</div>`;
};
const eraRow = ([era, tiles], i, pinned) => `<div style="display: flex; flex-direction: column; gap: 7px">
<div style="display: flex; justify-content: space-between; align-items: baseline; font-size: 13px; font-weight: 900; line-height: 18px"><span>${era}</span><span style="font-size: 11px; font-weight: 700; color: ${SUB}">${ROW_NOTE[i]}</span></div>
<div style="display: grid; grid-template-columns: repeat(6, minmax(0, 1fr)); gap: 6px">${tiles.map((t) => tile(t, pinned)).join("")}</div>
</div>`;
const treePage = ({ stockPlate, intro, pinned, shelf, cardInner }) => phone(PARCH, `
<div style="position: absolute; left: 19px; right: 19px; top: 58px; display: flex; justify-content: space-between; align-items: center">${plate(`${pix("left", 16)}部落`)}<h1 style="margin: 0; font-size: 18px; font-weight: 900; line-height: 24px">科技樹</h1>${stockPlate}</div>
<p style="position: absolute; left: 19px; right: 19px; top: 108px; margin: 0; font-size: 12px; font-weight: 700; line-height: 18px; color: ${SUB}">${intro}</p>
<div style="position: absolute; left: 19px; right: 19px; top: 138px; display: flex; flex-direction: column; gap: 11px">
${ROWS.map((r, i) => eraRow(r, i, pinned)).join("\n")}
</div>
${shelf ?? ""}
<div style="position: absolute; left: 0; right: 0; top: 692px; bottom: 0; box-sizing: border-box; padding: 14px 19px 0; display: flex; flex-direction: column; gap: 8px; background: ${PARCH_HI}; box-shadow: 0 -3px 0 0 ${INK}">
${cardInner}
</div>
`);
const cardHead = (name, tag) => `<div style="display: flex; justify-content: space-between; align-items: baseline"><span style="font-size: 17px; font-weight: 900; line-height: 22px">${name}</span><span style="font-size: 12px; font-weight: 700; color: ${SUB}">${tag}</span></div>`;
const cardLine = (text) => `<p style="margin: 0; font-size: 13px; font-weight: 500; line-height: 19px; color: ${SUB}">${text}</p>`;
const smallBtn = (label, grey = false) =>
  `<button style="box-sizing: border-box; width: 100%; height: 46px; border: 0; padding: 0; font: inherit; font-size: 16px; font-weight: 900; color: ${grey ? DIM_LABEL : ON_PLUM}; ${grey ? frame(PARCH_LO, 3, 4) : frame(PLUM, 3, 4, `inset 0 3px 0 0 ${PLUM_HI}`)}">${label}</button>`;
const mkA2 = () => treePage({
  stockPlate: plate(`物資${pxi("265", 2)}`),
  intro: "只有一棵。一排蓋好 3 樣，下一排就開。底色是蓋它的那個標籤。",
  cardInner: `${cardHead("水井", "蓋到 65%")}${cardLine("蓋好之後：後面的房子便宜一成。物資 265，還要 105。")}${smallBtn("送物資（105 份）")}`,
});
const mini = (name, n) => `<span style="display: inline-flex; align-items: center; gap: 4px; font-size: 11px; font-weight: 700; white-space: nowrap">${sq(RES[name], 7)}${name}${pxi(String(n), 1)}</span>`;
const mkB2 = () => treePage({
  stockPlate: plate(`${pix("pin", 16)}水井`, GOLD_SOFT),
  intro: `<span style="display: flex; gap: 12px; align-items: center">${mini("石頭", 245)}${mini("木頭", 68)}${mini("穀子", 120)}${mini("顏料", 30)}</span>`,
  pinned: true,
  shelf: `<div style="position: absolute; left: 19px; right: 19px; top: 644px; height: 36px; display: flex; align-items: center; gap: 10px; font-size: 12px; font-weight: 700; color: ${SUB}; white-space: nowrap">撿到的稀有東西${sp("drum", 2)}${sp("lantern", 2)}${sp("feather", 2)}<span style="margin-left: auto">3／22，S 級的包才有</span></div>`,
  cardInner: `${cardHead("水井", "釘著")}${cardLine("石頭 200／200　木頭 68／100。釘著的這一樣，村民下一包先帶它缺的。")}${smallBtn("還差木頭 32 份", true)}`,
});

// 丙：沒有要點的樹，改成一條「學到哪」的路
const roadRow = (icon, name, note, tag) =>
  `<div style="display: flex; align-items: center; gap: 12px; height: 46px">
<div style="width: 40px; height: 40px; flex: none; display: flex; align-items: center; justify-content: center; ${frameC(TINT[tag], INK, 2)}">${sp(icon, 2)}</div>
<div style="flex: 1; min-width: 0; font-size: 14px; font-weight: 700; line-height: 20px">${name}</div>
<div style="font-size: 12px; font-weight: 500; line-height: 16px; color: ${SUB}; white-space: nowrap">${note}</div>
</div>`;
const nextRow = (icon, name) =>
  `<div style="display: flex; align-items: center; gap: 12px; height: 50px">
<div style="width: 40px; height: 40px; flex: none; display: flex; align-items: center; justify-content: center; ${frameC(FAR, "#B7A987", 2)}">${sp(icon, 2, "opacity: 0.5")}</div>
<div style="flex: 1; min-width: 0; font-size: 14px; font-weight: 700; line-height: 20px; color: ${DIM_LABEL}">${name}</div>
<button style="box-sizing: border-box; height: 44px; padding: 0 12px; border: 0; font: inherit; font-size: 13px; font-weight: 700; color: ${INK}; ${frame(PARCH, 2)}">先做這個</button>
</div>`;
const mkC2 = () => phone(PARCH, `
<div style="position: absolute; left: 19px; right: 19px; top: 58px; display: flex; justify-content: space-between; align-items: center">${plate(`${pix("left", 16)}部落`)}<h1 style="margin: 0; font-size: 18px; font-weight: 900; line-height: 24px">部落學到哪</h1><span style="width: 76px"></span></div>
<div style="position: absolute; left: 19px; right: 19px; top: 114px; display: flex; flex-direction: column; gap: 6px">
<div style="font-size: 12px; font-weight: 900; line-height: 18px; color: ${SUB}">已經有的</div>
${roadRow("field", "農田", "12/20　工作", "工作")}
${roadRow("axe", "石斧", "12/21　工作", "工作")}
${roadRow("mural", "壁畫", "12/22　閱讀", "閱讀")}
${roadRow("hut", "小屋", "12/23　閱讀", "閱讀")}
${roadRow("knots", "結繩記事", "12/25　閱讀", "閱讀")}
${roadRow("well", "水井", "今天　工作", "工作")}
<div style="font-size: 12px; font-weight: 900; line-height: 18px; color: ${SUB}; padding-top: 6px">村民正在蓋</div>
<div style="box-sizing: border-box; padding: 10px 12px; display: flex; align-items: center; gap: 12px; ${frameC(GOLD_SOFT, WIRE_GOLD, 3)}">
<div style="width: 40px; height: 40px; flex: none; display: flex; align-items: center; justify-content: center; ${frameC(PARCH_HI, INK, 2)}">${sp("kiln", 2)}</div>
<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 6px">
<div style="font-size: 15px; font-weight: 900; line-height: 20px">窯　蓋到 18%</div>
<div style="height: 8px; background: ${PARCH_LO}; box-shadow: 0 0 0 2px ${INK}"><div style="width: 18%; height: 8px; background: ${PLUM}"></div></div>
</div>
</div>
<div style="font-size: 12px; font-weight: 900; line-height: 18px; color: ${SUB}; padding-top: 6px">接下來（想先要哪一樣可以指）</div>
${nextRow("abacus", "算數板")}
${nextRow("stable", "馬廄")}
<div style="font-size: 12px; font-weight: 500; line-height: 18px; color: ${DIM_LABEL}">後面還有 21 樣，到了再說。</div>
</div>
<div style="position: absolute; left: 0; right: 0; top: 742px; bottom: 0; box-sizing: border-box; padding: 14px 19px 0; background: ${PARCH_HI}; box-shadow: 0 -3px 0 0 ${INK}">
<p style="margin: 0; font-size: 13px; font-weight: 500; line-height: 20px; color: ${SUB}">你最常用哪個標籤，村民就偏哪一邊：工作多，先蓋打鐵的；閱讀多，先蓋寫字的。不指也沒關係。</p>
</div>
`);

// ================= 四、比較 =================
const TH = `padding: 12px 14px; text-align: left; font-size: 16px; font-weight: 900; line-height: 22px; color: ${ON_PLUM}; background: ${PLUM}; border-bottom: 3px solid ${INK}`;
const TD = `padding: 12px 14px; vertical-align: top; font-size: 15px; font-weight: 500; line-height: 21px; border-bottom: 2px solid ${PARCH_LO}`;
const COMPARE = [
  ["一句話", "專注幾分鐘就幾份物資，樹自己點", "每趟扛回一包，C 到 S 級，包裡帶你缺的", "你只管專注，村民自己學、自己蓋"],
  ["收下那一刻", "+45 份，跟現在一樣", "開包：這次幾級、多帶了什麼", "看村民拿這一包去做了什麼"],
  ["你要決定的", "蓋哪一樣、蓋在哪塊地", "釘一樣想要的、蓋在哪塊地", "可以都不決定；想要可以指一樣"],
  ["只用一兩個標籤", "不卡，物資不分種類", "不卡，包裡的種類跟著你缺的走", "不卡，村民自己排"],
  ["標籤還有什麼用", "房子用蓋它的那個標籤的顏色", "同左", "最常用的標籤決定村民先蓋哪一邊"],
  ["樹的樣子", "一頁 30 樣，五個時代五排", "同左，每樣要兩種物資", "沒有要點的樹，是一條「學到哪」的路"],
  ["要小心", "收下那一刻沒有新鮮感", "要有保底：專注幾分鐘至少幾份，等級只會多給", "沒有「我選的」，久了可能只剩看"],
  ["推翻以前定的", "一個標籤一條線", "一個標籤一條線、不做隨機", "同乙，再加自己選地"],
];
const mkCompare = () => `<div style="width: 1400px; min-height: 580px; box-sizing: border-box; padding: 36px 40px 40px; display: flex; flex-direction: column; gap: 20px; background: ${PARCH}; color: ${TEXT}; ${TC}">
<h1 style="margin: 0; font-size: 28px; font-weight: 900; line-height: 36px">三個方案放在一起看</h1>
<table class="t" style="width: 100%; background: ${PARCH_HI}; border: 3px solid ${INK}">
<thead>
<tr><th scope="col" style="width: 13%; ${TH}"><br></th><th scope="col" style="width: 27%; ${TH}">甲　一種物資，一棵樹</th><th scope="col" style="width: 31%; ${TH}">乙　開包（我選這個）</th><th scope="col" style="width: 29%; ${TH}">丙　村民自己來</th></tr>
</thead>
<tbody>
${COMPARE.map(([k, a, b, c]) => `<tr><th scope="row" style="${TD}; text-align: left; font-weight: 900">${k}</th><td style="${TD}">${a}</td><td style="${TD}; background: ${GOLD_SOFT}; font-weight: 700">${b}</td><td style="${TD}">${c}</td></tr>`).join("\n")}
</tbody>
</table>
</div>`;

// ================= 寫檔 =================
const PHONE = [390, 844];
const FILES = {
  "Main.dc.html": ["鎖定卡片：現在的", mkNow(), [390, 700]],
  "L-fire.dc.html": ["鎖定卡片 甲：夜裡的營火（我選這個）", mkLockA(), [390, 700]],
  "L-land.dc.html": ["鎖定卡片 乙：地平線", mkLockB(), [390, 700]],
  "L-sign.dc.html": ["鎖定卡片 丙：木牌", mkLockC(), [390, 700]],
  "T-now.dc.html": ["現在的樹卡在哪", mkTreeNow(), [1100, 600]],
  "A-bell.dc.html": ["甲　收下這趟", mkA1(), PHONE],
  "A-tree.dc.html": ["甲　一棵樹", mkA2(), PHONE],
  "B-bell.dc.html": ["乙　收下這趟：開包", mkB1(), PHONE],
  "B-tree.dc.html": ["乙　一棵樹＋釘一樣", mkB2(), PHONE],
  "C-bell.dc.html": ["丙　收下這趟：村民拿去做了", mkC1(), PHONE],
  "C-road.dc.html": ["丙　部落學到哪", mkC2(), PHONE],
  "T-compare.dc.html": ["三個方案放在一起看", mkCompare(), [1400, 580]],
};
const HELMET = `<link href="https://fonts.googleapis.com/css2?family=Noto+Sans+TC:wght@400;500;700;900&display=swap" rel="stylesheet">
<style>
body{margin:0}
button{cursor:pointer}
a{color:inherit}a:hover{color:inherit}
.t{border-collapse:separate;border-spacing:0;overflow:clip}
.t tbody tr:last-child td,.t tbody tr:last-child th{border-bottom:0}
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
for (const [name, [title, body, size]] of Object.entries(FILES)) {
  writeFileSync(join(OUT, name), doc(title, body, ...size), "utf8");
  console.log(name, size.join("×"), body.length);
}

const pos = {
  "Main.dc.html": [0, 0], "L-fire.dc.html": [470, 0], "L-land.dc.html": [940, 0], "L-sign.dc.html": [1410, 0],
  "T-now.dc.html": [0, 1300],
  "A-bell.dc.html": [0, 2540], "A-tree.dc.html": [470, 2540],
  "B-bell.dc.html": [1040, 2540], "B-tree.dc.html": [1510, 2540],
  "C-bell.dc.html": [2080, 2540], "C-road.dc.html": [2550, 2540],
  "T-compare.dc.html": [0, 4300],
};
const boards = {};
for (const [name, [title, , size]] of Object.entries(FILES)) {
  const [x, y] = pos[name];
  boards[name] = { x, y, w: size[0], h: size[1], title };
}
const index = {
  v: 3,
  createdOnFiles: { v: 1, at: "2026-12-27T06:20:00.000Z" },
  title: "專注部落：鎖定畫面卡片與科技樹改法",
  launch: { view: "canvas" },
  pages: [],
  boards,
  order: Object.keys(FILES),
  notes: {
    t1: { x: 0, y: -300, text: "一、鎖定畫面那張卡", kind: "title1", maxW: 1800 },
    s1: {
      x: -520, y: 0, w: 420, fill: "blue",
      text: "三款都改了同樣四件事：字固定顏色不會再看不到、放進部落的像素圖、數字換成 app 裡那種點陣數字、講清楚到了之後要做什麼。\n\n我選甲。鎖定畫面的桌布什麼顏色都有，深色的卡放哪裡都清楚；晚上看也不刺眼。\n\n做的時候要知道的：倒數的數字是系統自己跳的，要用點陣數字得包一個只有數字的字型進去。進度條會自己走。圖是靜的，只有換狀態那一刻會換。",
    },
    t2: { x: 0, y: 1000, text: "二、現在的科技樹卡在哪", kind: "title1", maxW: 1100 },
    t3: { x: 0, y: 2240, text: "三、三個方案（每個兩張：收下那一刻、樹）", kind: "title1", maxW: 2940 },
    sA: {
      x: 0, y: 3450, w: 860, fill: "gray",
      text: "甲　一種物資，一棵樹\n· 專注 1 分鐘換 1 份物資，不分種類，跟用哪個標籤沒關係。\n· 樹合成一棵：五個時代五排，一排六樣（就是現在六條線的 30 棟房子）。一排蓋好 3 樣，下一排就開。\n· 技術併進房子（蓋好就有那個效果），祭典改成一排蓋滿的獎勵。93 顆變 30 樣。\n· 標籤不擋路了，只留顏色：房子是用哪個標籤的時間蓋的，就是那個顏色。",
    },
    sB: {
      x: 1040, y: 3450, w: 860, fill: "orange",
      text: "乙　開包（我選這個）\n· 樹跟甲一樣是一棵。物資還是那幾種，可是不看標籤，每樣東西要兩種。\n· 每趟收下，村民扛回一包。保底：專注幾分鐘就有幾份，種類挑你釘著的那一樣還缺的。\n· 等級 C、B、A、S 只會多給：照實、多兩成、多五成、多一倍再加一樣稀有的（祭典的畫面、精怪、裝飾）。\n· 趟越長越容易出好的；連三包 C，下一包至少 B。機率的數字要用模擬定。\n· 物資不賣、沒有付費開包，所以不是抽獎機；同樣的時間最少拿到的一樣多。",
    },
    sC: {
      x: 2080, y: 3450, w: 860, fill: "green",
      text: "丙　村民自己來\n· 包跟乙一樣。差在你不用管：村民自己把物資分一分、自己決定學什麼蓋什麼、自己選地。\n· 收下那一刻看到的是「他們拿這一包做了什麼」。\n· 沒有要點的樹，換成一條「部落學到哪」的路。想先要哪一樣可以指，不指也行。\n· 順序照你最常用的標籤排。\n· 也可以做成乙裡面的一個開關「交給村民」：想玩的自己點，不想管的打開它。",
    },
    t4: { x: 0, y: 4000, text: "四、怎麼選", kind: "title1", maxW: 1400 },
  },
  designSystems: [],
};
writeFileSync(join(OUT, "canvas.json"), JSON.stringify(index, null, 1), "utf8");
console.log("canvas.json ok");
