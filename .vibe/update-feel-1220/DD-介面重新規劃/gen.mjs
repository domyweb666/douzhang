// 產生「專注部落 介面重新規劃」畫布的檔案。用法：node gen.mjs <輸出根目錄>
import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const ROOT = process.argv[2];
const OUT = join(ROOT, "project");
mkdirSync(OUT, { recursive: true });

// ---- 素材（上傳後的位址、像素寬高） ----
const IMG = {
  fieldCheer: ["75ffea35fefa7717bbb50cc2cfc1e562", 130, 108],
  fieldIdle: ["103fba8f1288acb862f75fc62fa3ed4c", 130, 108],
  fieldWindow: ["c8bcfe9bba615539a2edb5ba7c0cc7e0", 118, 108],
  nowFocus: ["6f8f2c26d255f7265b584ebf9ac34ca1", 390, 848],
  nowHome: ["10ec711abfa97aa2d99d9dbe5aa09c4f", 390, 848],
  nowMenu: ["68aa3a124c744f269091fd8c06b202f0", 390, 848],
  nowSettings: ["b492481a8e20635629de8406da7e9597", 390, 848],
  axe: ["2025b1ec9d217513d256330f089558c6", 16, 15],
  barn: ["a92ef0b361edff708db80a1029910f03", 16, 13],
  campfire: ["e8a136a2ea038ac6a5b8230a6bd8401a", 12, 11],
  cloud: ["f16938544e0ecdc1e0a448751343675b", 16, 6],
  field: ["9114cf9e8aab0e224d1a9370a4212390", 16, 13],
  market: ["6197960f583c33c552bf43d59c1e5641", 18, 20],
  mill: ["0738bbed6f156903bd16969efe46050b", 18, 17],
  rock: ["b35276a7a02a88670812073491eafba3", 14, 9],
  sun: ["295f8b4d5547df91cd060456c8b5e94d", 10, 10],
  totem: ["40d6dc1f8294ae4349fd271738b7bb8c", 12, 12],
  villager: ["f83d469c331973c4980a87eac56233af", 8, 10],
  well: ["b7188f65a5405f92c5293f93194705ac", 16, 14],
  wheat: ["438438aec176a42c20bcb59266c3a585", 16, 9],
  woodpile: ["c29eb93da3abb3db6c829193264b2d77", 13, 10],
  // 12-24 第二輪：工地、選地、「合」那一頁要的房子、深色那一組（名字後面加 Night，深色畫板自己會換）
  fieldSite: ["580ee89eb60f02b5c5a34da898a4ee77", 130, 108, "field-site.png"],
  fieldPlant: ["381ed42bb68a253dc5013b9e5358046f", 130, 108, "field-plant.png"],
  wellSite: ["10acbc3d5daf772bf2f54d9b866b3eb0", 16, 14, "s-well-site.png"],
  mural: ["78d352d82a9a5ccec03760af1635c27b", 16, 11],
  kiln: ["4e7c9bf08a791015199e530acf63909f", 16, 12],
  knots: ["8cbfd3ca66952454f28add9ee54fba60", 18, 15],
  abacus: ["e52ba83e1a2cd70a2190adf95c6990e7", 16, 14],
  stable: ["7e6caa444acabbfd62c5a91c3892dbb2", 16, 13],
  longhouse: ["59403a7ca4da78292ecb022a7057e332", 18, 11],
  fieldIdleNight: ["1df0c4a0a55b75ca391c27f817325649", 130, 108, "field-idle-dark.png"],
  sunNight: ["9801b3d857c5412d4cc455cbde71c4c0", 10, 10, "d-sun.png"],
  cloudNight: ["975162f087fcc5323ef6c7e45912728f", 16, 6, "d-cloud.png"],
  fieldNight: ["28ea2f217315db351c17ff67b21dc698", 16, 13, "d-field.png"],
  wellNight: ["793e63c4e7cd6be28f145d7a7c25f809", 16, 14, "d-well.png"],
  barnNight: ["b988e94c882f514902971f4623b4bfbd", 16, 13, "d-barn.png"],
  wheatNight: ["c89da5b86bfee491a6282fb0cf799f4d", 16, 9, "d-wheat.png"],
  rockNight: ["052a2c2b510fa0750db7ecc8eb4570cc", 14, 9, "d-rock.png"],
  totemNight: ["be35cb18dabc170f858f79bbb8fdeef0", 12, 12, "d-totem.png"],
  woodpileNight: ["58c29510d63f908c4dcde2ba9ffbce91", 13, 10, "d-woodpile.png"],
};
// 本機預覽：node gen.mjs <輸出> --preview <make_assets.py 的輸出資料夾>，圖改讀本機檔、多寫一份不用畫布也打得開的 html
const LOCAL = process.argv[3] === "--preview" ? process.argv[4].replace(/\\/g, "/") : null;
const OLD_FILES = { fieldCheer: "field-cheer.png", fieldIdle: "field-idle.png", fieldWindow: "field-window.png", nowFocus: "now-focus.jpg", nowHome: "now-home.jpg", nowMenu: "now-menu.jpg", nowSettings: "now-settings.jpg" };
let NIGHT_ON = false;
const pic = (key) => {
  const name = NIGHT_ON && IMG[key + "Night"] ? key + "Night" : key;
  const [id, w, h, file] = IMG[name];
  return [LOCAL ? `file:///${LOCAL}/${file || OLD_FILES[name] || `s-${name}.png`}` : `/_blob/${id}`, w, h];
};
const sp = (key, scale = 3, extra = "") => {
  const [src, w, h] = pic(key);
  return `<img src="${src}" alt="" style="width: ${w * scale}px; height: ${h * scale}px; image-rendering: pixelated; display: block; ${extra}">`;
};
const shot = (key) => {
  const [src, w, h] = pic(key);
  return `<img src="${src}" alt="現在的畫面截圖" style="width: ${w}px; height: ${h}px; display: block">`;
};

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
const PIXF = "font-family: 'Pixelify Sans', 'Courier New', monospace";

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

const doc = (title, body) => `<!doctype html>
<html lang="zh-Hant">
<head>
<meta charset="utf-8">
<title>${title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Noto+Sans+TC:wght@400;500;700;900&family=Pixelify+Sans:wght@500;700&display=swap" rel="stylesheet">
<style>
body{margin:0}
button{font:inherit;color:inherit;border:0;margin:0;padding:0;cursor:pointer}
h1,h2,p{margin:0}
</style>
</helmet>
${body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":390,"height":844}}'>
class Component extends DCLogic {
renderVals() {
return {};
}
}
</script>
</body>
</html>
`;
const phone = (bg, color, inner) =>
  `<div style="width: 390px; height: 844px; position: relative; overflow: hidden; background: ${bg}; color: ${color}; ${TC}">\n${inner}\n</div>`;
const at = (left, top, inner, extra = "") => `<div style="position: absolute; left: ${left}px; top: ${top}px; ${extra}">${inner}</div>`;

// 太陽走的弧線：一分鐘一格
const arc = ({ cx, base, rx, ry, done, size, round, passed, ahead, sunScale }) => {
  let out = "";
  for (let i = 0; i < 25; i++) {
    const t = (Math.PI * (i + 0.5)) / 25;
    const x = Math.round(cx - rx * Math.cos(t) - size / 2);
    const y = Math.round(base - ry * Math.sin(t) - size / 2);
    out += `<span style="position: absolute; left: ${x}px; top: ${y}px; width: ${size}px; height: ${size}px; background: ${i < done ? passed : ahead};${round ? " border-radius: 50%;" : ""}"></span>`;
  }
  const t = (Math.PI * done) / 25;
  const half = (10 * sunScale) / 2;
  out += at(Math.round(cx - rx * Math.cos(t) - half), Math.round(base - ry * Math.sin(t) - half), sp("sun", sunScale));
  return out;
};

// ================= 甲：像素當家 =================
const plate = (inner, extra = "") =>
  `<button style="height: 38px; padding: 0 12px; display: flex; align-items: center; gap: 8px; font-size: 15px; font-weight: 700; ${frame(PARCH)}; ${extra}">${inner}</button>`;
const stockStrip = (top) =>
  `<div style="position: absolute; left: 19px; right: 19px; top: ${top}px; height: 46px; display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); ${frame(PARCH)}">` +
  STOCK.map(
    ([name, n]) =>
      `<div style="display: flex; align-items: center; justify-content: center; gap: 7px">${sq(RES[name])}<div><div style="font-size: 11px; font-weight: 700; line-height: 14px; color: ${SUB}">${name}</div><div style="${PIXF}; font-size: 16px; font-weight: 700; line-height: 16px">${n}</div></div></div>`
  ).join("") +
  `</div>`;
const deck = (inner) =>
  `<div style="position: absolute; left: 0; right: 0; top: 700px; height: 144px; background: ${SOIL}; box-shadow: 0 -3px 0 0 ${INK}, inset 0 3px 0 0 #7C5A44">
<div style="display: flex; gap: 15px; padding: 20px 19px 0; align-items: flex-start">
${inner}
</div>
</div>`;
const bigTime = (text, top) =>
  `<div style="position: absolute; left: 0; right: 0; top: ${top}px; text-align: center; ${PIXF}; font-weight: 700; font-size: 84px; line-height: 88px; letter-spacing: 2px">${text}</div>`;

const aIdle = phone(SKY, INK, [
  at(26, 178, sp("cloud")),
  at(316, 304, sp("cloud")),
  at(326, 172, sp("sun", 4)),
  `<div style="position: absolute; left: 19px; right: 19px; top: 60px; display: flex; justify-content: space-between; align-items: center">
${plate(`農耕時代${pix("right", 16)}`)}
${plate(`${pix("tree", 18)}科技樹<span style="${PIXF}; font-size: 14px; line-height: 20px; min-width: 20px; text-align: center; background: ${INK}; color: ${PARCH}">2</span>`)}
</div>`,
  stockStrip(114),
  `<button style="position: absolute; left: 95px; right: 95px; top: 184px; height: 44px; background: transparent; display: flex; justify-content: center; align-items: center; gap: 8px; font-size: 17px; font-weight: 700; color: ${SUB}">在做什麼${pix("pencil", 18)}</button>`,
  bigTime("25:00", 226),
  `<button aria-label="改這趟的長度" style="position: absolute; left: 316px; top: 248px; width: 44px; height: 44px; background: transparent; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 2px">${pix("up", 16)}${pix("down", 16)}</button>`,
  `<div style="position: absolute; left: 0; right: 0; top: 324px; display: flex; justify-content: center; align-items: center; gap: 8px; font-size: 15px; font-weight: 700">${sq(RES.穀子)}<span>專注 25 分，換穀子 25 份</span></div>`,
  at(0, 382, sp("fieldIdle")),
  deck(`<button style="width: 60px; height: 60px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 4px; font-size: 11px; font-weight: 700; ${frame(PARCH, 3, 5)}">${pix("note", 24)}背景音</button>
<button style="flex: 1; height: 60px; font-size: 24px; font-weight: 900; letter-spacing: 6px; text-indent: 6px; color: #FFFFFF; ${frame(PLUM, 3, 5, `inset 0 3px 0 0 ${PLUM_HI}`)}">開始</button>
<button style="width: 60px; height: 60px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 6px; font-size: 11px; font-weight: 700; ${frame(PARCH, 3, 5)}">${sq(RES.穀子, 18, 3)}專注</button>`),
].join("\n"));

const deckBtn = (icon, label, color = INK) =>
  `<button style="flex: 1; height: 60px; display: flex; align-items: center; justify-content: center; gap: 7px; font-size: 15px; font-weight: 700; color: ${color}; ${frame(PARCH, 3, 5)}">${pix(icon, 20)}${label}</button>`;
const aFocus = phone(DAWN, INK, [
  arc({ cx: 195, base: 372, rx: 168, ry: 236, done: 3, size: 6, round: false, passed: "#E8A23A", ahead: "#8FB3C8", sunScale: 4 }),
  `<div style="position: absolute; left: 19px; top: 60px; display: flex">${plate(`${sq(RES.穀子)}專注 · 25 分`)}</div>`,
  `<div style="position: absolute; left: 0; right: 0; top: 184px; height: 44px; display: flex; justify-content: center; align-items: center; font-size: 17px; font-weight: 700; color: ${SUB}">寫企劃書</div>`,
  bigTime("22:23", 226),
  `<div style="position: absolute; left: 0; right: 0; top: 324px; display: flex; justify-content: center; align-items: center; gap: 8px; font-size: 15px; font-weight: 700">${sq(RES.穀子)}<span>走完換穀子 25 份</span></div>`,
  at(0, 382, sp("fieldIdle")),
  deck(`${deckBtn("note", "背景音")}
${deckBtn("pencil", "記一筆")}
${deckBtn("stop", "結束", "#A8322B")}`),
].join("\n"));

const sheet = (top, inner) =>
  `<div style="position: absolute; left: 0; right: 0; top: ${top}px; bottom: 0; background: ${PARCH}; box-shadow: 0 -3px 0 0 ${INK}, inset 0 3px 0 0 ${PARCH_HI}; padding: 12px 19px 34px; box-sizing: border-box">
${inner}
</div>`;
const aBell = phone(SKY, INK, [
  at(150, 104, sp("cloud")),
  at(326, 62, sp("sun", 4)),
  `<div style="position: absolute; left: 19px; top: 60px; display: flex">${plate(`農耕時代${pix("right", 16)}`)}</div>`,
  at(0, 150, sp("fieldCheer")),
  `<div style="position: absolute; left: 0; right: 0; top: 470px; height: 60px; background: #9CC873"></div>`,
  sheet(516, `<div style="display: flex; justify-content: space-between; align-items: center; height: 44px">
<div style="display: flex; align-items: center; gap: 8px; font-size: 14px; font-weight: 700">${sq(RES.穀子)}專注 · 25 分</div>
<button style="height: 44px; padding: 0 4px; background: transparent; display: flex; align-items: center; gap: 6px; font-size: 14px; font-weight: 700; color: ${SUB}">${pix("pencil", 16)}寫一句給自己</button>
</div>
<h1 style="font-size: 26px; font-weight: 900; line-height: 34px">這趟走完了</h1>
<div style="display: flex; align-items: center; gap: 12px; margin-top: 6px">
<div style="${PIXF}; font-size: 64px; font-weight: 700; line-height: 64px">+25</div>
${sq(RES.穀子, 16, 3)}
<div style="font-size: 22px; font-weight: 900">穀子</div>
</div>
<p style="font-size: 14px; font-weight: 500; line-height: 20px; margin-top: 6px; color: ${SUB}">收下之後倉庫有 150 份。麥田要 50 份，蓋得起。</p>
<button style="width: 100%; height: 56px; margin-top: 18px; font-size: 20px; font-weight: 900; color: #FFFFFF; ${frame(PLUM, 3, 5, `inset 0 3px 0 0 ${PLUM_HI}`)}">收下這趟</button>`),
].join("\n"));

const buildRow = (icon, scale, name, res, text, action) =>
  `<div style="display: flex; align-items: center; gap: 12px; height: 60px; box-shadow: inset 0 -2px 0 0 ${PARCH_LO}">
<div style="flex: none; width: 44px; height: 44px; display: flex; align-items: center; justify-content: center; ${frame(PARCH_HI, 2)}">${sp(icon, scale)}</div>
<div style="flex: 1; min-width: 0">
<div style="font-size: 16px; font-weight: 700; line-height: 22px">${name}</div>
<div style="display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 500; line-height: 18px; color: ${SUB}">${sq(RES[res], 8)}${text}</div>
</div>
${action}
</div>`;
const actBuild = `<button style="flex: none; width: 60px; height: 44px; font-size: 16px; font-weight: 900; color: #FFFFFF; ${frame(PLUM, 2, 3)}">蓋</button>`;
const actTree = `<button style="flex: none; width: 60px; height: 44px; font-size: 15px; font-weight: 700; ${frame(PARCH_HI, 2, 3)}">看樹</button>`;
const actShort = (n) => `<div style="flex: none; height: 44px; display: flex; align-items: center; font-size: 13px; font-weight: 700; color: ${SUB}">還差 ${n} 份</div>`;
const aBuild = phone(SKY, INK, [
  stockStrip(60),
  at(0, 150, sp("fieldIdle")),
  `<div style="position: absolute; left: 141px; top: 264px; width: 51px; height: 45px; box-shadow: 0 -3px 0 0 #FFD95A, 0 3px 0 0 #FFD95A, -3px 0 0 0 #FFD95A, 3px 0 0 0 #FFD95A"></div>`,
  sheet(456, `<div style="display: flex; justify-content: space-between; align-items: center; height: 44px">
<h1 style="font-size: 20px; font-weight: 900">這塊地要蓋什麼</h1>
<button style="height: 44px; padding: 0 4px; background: transparent; font-size: 15px; font-weight: 700; color: ${SUB}">關閉</button>
</div>
${buildRow("wheat", 2, "麥田", "穀子", "穀子 50 份", actBuild)}
${buildRow("well", 2, "水井", "穀子", "要先學會蓋法，穀子 50 份", actTree)}
${buildRow("rock", 2, "石堆", "石頭", "石頭 50 份", actBuild)}
${buildRow("totem", 2, "圖騰", "顏料", "顏料 50 份", actBuild)}
${buildRow("woodpile", 2, "柴堆", "木頭", "木頭 50 份", actShort(5))}`),
].join("\n"));

// ---- 科技樹 ----
const TILE = { done: "#F5A99B", open: "#FFF1C2", next: "#DCCFAF", far: "#DCCFAF" };
const tile = (state, inner, selected = false) => {
  const fill = TILE[state];
  const ring = state === "open" ? `inset 0 0 0 3px #E0A82E` : "";
  const mark = state === "done" ? `<span style="position: absolute; right: -4px; bottom: -4px; width: 16px; height: 16px; background: ${INK}; display: flex; align-items: center; justify-content: center">${pix("check", 12, PARCH)}</span>` : "";
  const pick = selected ? ` outline: 3px solid ${PLUM}; outline-offset: 6px;` : "";
  return `<div style="position: relative; flex: none; width: 48px; height: 48px; display: flex; align-items: center; justify-content: center; font-size: 20px; font-weight: 900; color: ${state === "far" || state === "next" ? "#6E6352" : INK}; ${frame(fill, 3, 0, ring)};${pick}">${inner}${mark}</div>`;
};
const TREE = [
  { tech: ["輪耕", "done", "學會了"], house: ["農田", "field", "done"], rite: ["播種祭", "open", "30 份"], l: "solid", r: "gold", down: "gold" },
  { tech: ["引水", "far", "120 份"], house: ["水井", "well", "open"], rite: ["祈雨", "far", "90 份"], l: "grey", r: "grey", down: "grey" },
  { tech: ["存糧", "far", "220 份"], house: ["倉庫", "barn", "next"], rite: ["豐收祭", "far", "160 份"], l: "grey", r: "grey", down: "grey" },
  { tech: ["磨麵", "far", "320 份"], house: ["水車磨坊", "mill", "far"], rite: ["麵包節", "far", "240 份"], l: "grey", r: "grey", down: "grey" },
  { tech: ["以物易物", "far", "400 份"], house: ["市集", "market", "far"], rite: ["趕集", "far", "300 份"], l: "grey", r: "grey", down: "" },
];
const wire = { solid: `3px solid ${INK}`, gold: `3px dashed #C08A14`, grey: `3px dashed #A39574` };
const treeRows = TREE.map((row, i) => {
  const top = 212 + 84 * i;
  const side = (node, left, align) => {
    const [name, state, sub] = node;
    const glyph = state === "far" ? "?" : name[0];
    const label = `<div style="width: 92px; text-align: ${align}"><div style="font-size: 13px; font-weight: 700; line-height: 18px; color: ${state === "far" ? "#5E5445" : INK}">${name}</div><div style="font-size: 11px; font-weight: 500; line-height: 15px; color: ${SUB}">${sub}</div></div>`;
    const box = tile(state, glyph);
    return `<div style="position: absolute; left: ${left}px; top: ${top}px; width: 148px; height: 48px; display: flex; align-items: center; gap: 8px">${align === "right" ? label + box : box + label}</div>`;
  };
  const [hName, hIcon, hState] = row.house;
  const houseInner = hState === "far" ? "?" : sp(hIcon, 2, hState === "next" ? "filter: grayscale(1); opacity: 0.55;" : "");
  return [
    side(row.tech, 5, "right"),
    `<div style="position: absolute; left: 156px; top: ${top + 22}px; width: 12px; border-top: ${wire[row.l]}"></div>`,
    `<div style="position: absolute; left: 171px; top: ${top}px">${tile(hState, houseInner, i === 1)}</div>`,
    `<div style="position: absolute; left: 150px; top: ${top + 47}px; width: 90px; display: flex; justify-content: center"><span style="padding: 0 6px; font-size: 12px; font-weight: 700; line-height: 18px; color: ${hState === "far" ? "#5E5445" : INK}; ${frame(PARCH_HI, 2)}">${hName}</span></div>`,
    row.down ? `<div style="position: absolute; left: 193px; top: ${top + 68}px; height: 13px; border-left: ${wire[row.down]}"></div>` : "",
    `<div style="position: absolute; left: 222px; top: ${top + 22}px; width: 12px; border-top: ${wire[row.r]}"></div>`,
    side(row.rite, 237, "left"),
  ].join("\n");
}).join("\n");
const TABS = [["專注", "穀子", "2/15", true], ["工作", "石頭", "0/15"], ["閱讀", "顏料", "1/15"], ["學習", "木頭", "0/15"], ["運動", "獸皮", "0/15"], ["合", null, "0/3"]];
const aTree = phone(PARCH, INK, [
  `<div style="position: absolute; left: 12px; right: 19px; top: 58px; height: 44px; display: flex; align-items: center; justify-content: space-between">
<button style="height: 44px; padding: 0 8px 0 0; background: transparent; display: flex; align-items: center; gap: 2px; font-size: 16px; font-weight: 700">${pix("left", 20)}部落</button>
<h1 style="position: absolute; left: 0; right: 0; text-align: center; font-size: 20px; font-weight: 900; pointer-events: none">科技樹</h1>
<div style="display: flex; align-items: center; gap: 7px; height: 32px; padding: 0 10px; font-size: 13px; font-weight: 700; ${frame(PARCH_HI, 2)}">${sq(RES.穀子, 8)}穀子<span style="${PIXF}; font-size: 16px">125</span></div>
</div>`,
  `<div style="position: absolute; left: 19px; right: 19px; top: 112px; display: flex; gap: 8px">` +
    TABS.map(
      ([name, res, count, on]) =>
        `<button style="flex: 1; height: 46px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 1px; ${frame(on ? PARCH_HI : PARCH_LO, on ? 3 : 2)}"><span style="display: flex; align-items: center; gap: 5px; font-size: 13px; font-weight: ${on ? 900 : 700}; line-height: 18px">${res ? sq(RES[res], 7) : ""}${name}</span><span style="${PIXF}; font-size: 12px; line-height: 14px; color: ${SUB}">${count}</span></button>`
    ).join("") +
    `</div>`,
  `<p style="position: absolute; left: 0; right: 0; top: 168px; text-align: center; font-size: 13px; font-weight: 500; line-height: 18px; color: ${SUB}">用「專注」這個標籤換穀子｜大地之神</p>`,
  `<div style="position: absolute; left: 105px; top: 190px; width: 48px; text-align: center; font-size: 12px; font-weight: 700; color: ${SUB}">技術</div>`,
  `<div style="position: absolute; left: 171px; top: 190px; width: 48px; text-align: center; font-size: 12px; font-weight: 700; color: ${SUB}">房子</div>`,
  `<div style="position: absolute; left: 237px; top: 190px; width: 48px; text-align: center; font-size: 12px; font-weight: 700; color: ${SUB}">祭典</div>`,
  treeRows,
  `<div style="position: absolute; left: 19px; right: 19px; top: 630px; padding: 12px 16px 19px; box-sizing: border-box; ${frame(PARCH_HI)}">
<div style="display: flex; align-items: center; justify-content: space-between; height: 26px">
<div style="display: flex; align-items: center; gap: 8px"><h2 style="font-size: 18px; font-weight: 900">水井</h2><span style="padding: 0 6px; font-size: 12px; font-weight: 700; line-height: 20px; background: ${PARCH_LO}">房子</span></div>
<div style="display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 700">${sq(RES.穀子, 8)}穀子 125／50</div>
</div>
<p style="font-size: 14px; font-weight: 500; line-height: 21px; margin-top: 6px; color: ${SUB}">蓋好之後開出：引水、祈雨、倉庫的蓋法。蓋要 300 份穀子。</p>
<button style="width: 100%; height: 48px; margin-top: 12px; font-size: 17px; font-weight: 900; color: #FFFFFF; ${frame(PLUM, 3, 4, `inset 0 3px 0 0 ${PLUM_HI}`)}">學會蓋法（50 份）</button>
</div>`,
].join("\n"));

// ---- 紀錄 ----
const panel = (top, inner, extra = "") =>
  `<div style="position: absolute; left: 19px; right: 19px; top: ${top}px; box-sizing: border-box; ${frame(PARCH_HI)}; ${extra}">${inner}</div>`;
const num = (n, unit) => `<span style="${PIXF}; font-size: 22px; font-weight: 700">${n}</span><span style="font-size: 13px; font-weight: 700"> ${unit}</span>`;
const stat = (label, inner) => `<div><div style="font-size: 12px; font-weight: 700; line-height: 16px; color: ${SUB}">${label}</div><div style="line-height: 28px; white-space: nowrap">${inner}</div></div>`;
const seg = (color, h) => `<div style="width: 30px; height: ${h}px; background: ${color}; box-shadow: 0 0 0 2px ${INK}"></div>`;
const DAYS = [["一", [seg(RES.穀子, 23)]], ["二", [seg(RES.顏料, 27), seg(RES.石頭, 60), seg(RES.穀子, 23)]], ["三", []], ["四", []], ["五", []], ["六", []], ["日", []]];
const tagRow = (tag, res, part, got, time) =>
  `<div style="display: flex; align-items: center; gap: 10px; height: 52px">
${sq(RES[res], 12)}
<div style="width: 34px; font-size: 15px; font-weight: 700">${tag}</div>
<div style="flex: 1; height: 10px; background: ${PARCH_LO}; box-shadow: 0 0 0 2px ${INK}"><div style="width: ${part}%; height: 10px; background: ${RES[res]}"></div></div>
<div style="width: 92px; text-align: right"><div style="font-size: 14px; font-weight: 700; line-height: 18px">${res} ${got} 份</div><div style="font-size: 12px; font-weight: 500; line-height: 16px; color: ${SUB}">${time}</div></div>
</div>`;
const aRecord = phone(PARCH, INK, [
  `<div style="position: absolute; left: 19px; right: 19px; top: 58px; height: 44px; display: flex; align-items: center; justify-content: space-between">
<h1 style="font-size: 28px; font-weight: 900">紀錄</h1>
<button style="height: 38px; padding: 0 12px; display: flex; align-items: center; gap: 6px; font-size: 15px; font-weight: 700; ${frame(PARCH_HI)}">週${pix("down", 14)}</button>
</div>`,
  `<div style="position: absolute; left: 19px; right: 19px; top: 108px; height: 44px; display: flex; align-items: center; justify-content: space-between">
<button aria-label="上一週" style="width: 44px; height: 44px; background: transparent; display: flex; align-items: center; justify-content: center">${pix("left", 20)}</button>
<div style="font-size: 15px; font-weight: 700">這週　12/21–12/27</div>
<button aria-label="下一週" style="width: 44px; height: 44px; background: transparent; display: flex; align-items: center; justify-content: center">${pix("right", 20)}</button>
</div>`,
  panel(164, `${stat("專注", `${num(2, "小時")} ${num(25, "分")}`)}${stat("收下", num(4, "趟"))}${stat("換到", num(145, "份"))}`, "display: flex; justify-content: space-between; padding: 12px 16px"),
  panel(252, `<div style="display: grid; grid-template-columns: repeat(7, minmax(0, 1fr)); height: 124px; align-items: end">` +
    DAYS.map(([, segs]) => `<div style="display: flex; flex-direction: column; align-items: center; gap: 2px">${segs.join("")}</div>`).join("") +
    `</div><div style="display: grid; grid-template-columns: repeat(7, minmax(0, 1fr)); margin-top: 8px; box-shadow: 0 -2px 0 0 ${INK}; padding-top: 6px">` +
    DAYS.map(([d]) => `<div style="text-align: center; font-size: 12px; font-weight: 700; color: ${SUB}">${d}</div>`).join("") +
    `</div>`, "padding: 16px 12px 10px"),
  panel(448, `${tagRow("工作", "石頭", 45, 65, "1 小時 5 分")}${tagRow("專注", "穀子", 34, 50, "50 分")}${tagRow("閱讀", "顏料", 21, 30, "30 分")}`, "padding: 6px 16px"),
  panel(634, `<h2 style="font-size: 15px; font-weight: 900; line-height: 22px">這兩週記了什麼</h2>
<div style="margin-top: 8px; font-size: 13px; font-weight: 700; line-height: 19px">星期二 03:24 · 專注</div>
<div style="font-size: 13px; font-weight: 500; line-height: 19px; color: ${SUB}">作廢，第 7 分鐘 · 有人找：去看留言</div>
<div style="margin-top: 8px; font-size: 13px; font-weight: 700; line-height: 19px">星期二 01:31 · 工作</div>
<div style="font-size: 13px; font-weight: 500; line-height: 19px; color: ${SUB}">念頭：要回信給出版社</div>`, "padding: 12px 16px 14px"),
].join("\n"));

// ---- 設定 ----
const badge = (icon, scale, name, date) =>
  `<div style="flex: 1; height: 122px; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; padding-bottom: 10px; box-sizing: border-box; ${frame("#73523F", 2)}">
<div style="flex: 1; display: flex; align-items: center">${sp(icon, scale)}</div>
<div style="font-size: 12px; font-weight: 700; line-height: 16px; color: ${PARCH}">${name}</div>
<div style="font-size: 11px; font-weight: 500; line-height: 15px; color: #E2D3B0">${date}</div>
</div>`;
const THEMES = ["#49334F", "#96484E", "#2F6F73", "#34478C", "#B24A1C", "#6E5494", "#1F1F1F"];
const tagSet = (tag, res, len, last) =>
  `<button style="width: 100%; height: 56px; display: flex; align-items: center; gap: 12px; background: transparent; text-align: left;${last ? "" : ` box-shadow: inset 0 -2px 0 0 ${PARCH_LO};`}">
${sq(RES[res], 14, 3)}
<span style="font-size: 16px; font-weight: 700">${tag}</span>
<span style="flex: 1; font-size: 13px; font-weight: 500; color: ${SUB}">換${res}</span>
<span style="${PIXF}; font-size: 18px; font-weight: 700">${len}</span><span style="font-size: 13px; font-weight: 700">分</span>
${pix("right", 16)}
</button>`;
const aSettings = phone(PARCH, INK, [
  `<h1 style="position: absolute; left: 19px; top: 58px; font-size: 28px; font-weight: 900; line-height: 44px">設定</h1>`,
  `<div style="position: absolute; left: 19px; right: 19px; top: 114px; padding: 12px 14px 0; box-sizing: border-box; color: ${PARCH}; ${frame(SOIL)}">
<div style="display: flex; justify-content: space-between; align-items: center; height: 24px"><h2 style="font-size: 17px; font-weight: 900">成就</h2><span style="font-size: 13px; font-weight: 700"><span style="${PIXF}; font-size: 16px">3／17</span> 張</span></div>
<div style="display: flex; gap: 12px; margin-top: 12px; padding: 0 2px">
${badge("campfire", 4, "營火點起來了", "12/20 拿到")}
${badge("villager", 4, "草鞋磨薄了", "12/22 拿到")}
${badge("sun", 4, "一輪", "12/22 拿到")}
</div>
<button style="width: 100%; height: 46px; margin-top: 4px; background: transparent; display: flex; align-items: center; justify-content: space-between; font-size: 15px; font-weight: 700; color: ${PARCH}">所有成就${pix("right", 16)}</button>
</div>`,
  panel(346, `<div style="display: flex; justify-content: space-between; align-items: center; height: 24px"><h2 style="font-size: 17px; font-weight: 900">主題</h2><span style="display: flex; align-items: center; gap: 4px; font-size: 14px; font-weight: 700; color: ${SUB}">藕紫${pix("right", 14)}</span></div>
<div style="display: flex; justify-content: space-between; margin-top: 16px; padding: 0 4px">` +
    THEMES.map(
      (c, i) =>
        `<button aria-label="主題 ${i + 1}" style="position: relative; width: 34px; height: 34px; ${frame(c, 2)};${i === 0 ? ` outline: 3px solid ${PLUM}; outline-offset: 5px;` : ""}"><span style="position: absolute; left: 0; top: 0; width: 17px; height: 34px; background: #F6F2EA"></span>${i === 0 ? "" : `<span style="position: absolute; right: -5px; bottom: -5px; width: 16px; height: 16px; background: ${PARCH_HI}; box-shadow: 0 0 0 2px ${INK}; display: flex; align-items: center; justify-content: center">${pix("lock", 12, INK)}</span>`}</button>`
    ).join("") +
    `</div>`, "padding: 14px 16px 22px"),
  `<h2 style="position: absolute; left: 19px; top: 474px; font-size: 17px; font-weight: 900; line-height: 24px">標籤</h2>`,
  panel(510, `${tagSet("專注", "穀子", 25)}${tagSet("工作", "石頭", 50)}${tagSet("閱讀", "顏料", 30)}${tagSet("學習", "木頭", 45, true)}`, "padding: 0 16px"),
].join("\n"));

// ================= 乙：分上下 =================
const cap = (inner, extra = "") =>
  `<button style="height: 36px; padding: 0 14px; border-radius: 18px; background: #FFFFFF; display: flex; align-items: center; gap: 8px; font-size: 15px; font-weight: 700; color: ${SOFT_INK}; ${extra}">${inner}</button>`;
const softStock = (top, bare = false) =>
  `<div style="position: absolute; left: 16px; right: 16px; top: ${top}px; height: 40px; ${bare ? "" : "border-radius: 20px; background: #FFFFFF; "}display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); align-items: center">` +
  STOCK.map(([name, n]) => `<div style="display: flex; align-items: center; justify-content: center; gap: 5px; font-size: 12px; font-weight: 500; color: ${SOFT_SUB}">${dot(RES[name])}${name}<span style="font-size: 14px; font-weight: 700; color: ${SOFT_INK}">${n}</span></div>`).join("") +
  `</div>`;
const softRound = (inner, label) =>
  `<div style="display: flex; flex-direction: column; align-items: center; gap: 6px; font-size: 12px; font-weight: 500; color: ${SOFT_SUB}"><button aria-label="${label}" style="width: 56px; height: 56px; border-radius: 28px; background: #FFFFFF; display: flex; align-items: center; justify-content: center; color: ${SOFT_INK}">${inner}</button>${label}</div>`;
const softStart = `<button style="flex: 1; height: 56px; border-radius: 28px; background: ${PLUM}; color: #FFFFFF; font-size: 21px; font-weight: 900; letter-spacing: 4px; text-indent: 4px">開始</button>`;
const softTime = (t) => `<div style="font-size: 76px; font-weight: 900; line-height: 84px; letter-spacing: -1px">${t}</div>`;
const softCtl = (icon, label, extra = "") =>
  `<button style="flex: 1; height: 52px; border-radius: 26px; background: #FFFFFF; display: flex; align-items: center; justify-content: center; gap: 6px; font-size: 15px; font-weight: 700; ${extra}">${icon ? line(icon, 20) : ""}${label}</button>`;
const softBar = `<div style="width: 220px; height: 8px; border-radius: 4px; background: #E3DDD2"><div style="width: 22px; height: 8px; border-radius: 4px; background: ${PLUM}"></div></div>`;
const softIdleBody = `<button style="height: 44px; padding: 0 8px; background: transparent; display: flex; align-items: center; gap: 8px; font-size: 17px; font-weight: 700; color: ${SOFT_SUB}">在做什麼${line("pencil", 18)}</button>
<div style="display: flex; align-items: center; gap: 4px; padding-left: 40px">${softTime("25:00")}<button aria-label="改這趟的長度" style="width: 36px; height: 44px; background: transparent; display: flex; align-items: center; justify-content: center; color: ${SOFT_SUB}">${line("updown", 22)}</button></div>
<div style="display: flex; align-items: center; gap: 8px; font-size: 15px; font-weight: 500; line-height: 22px; color: ${SOFT_SUB}">${dot(RES.穀子)}專注 25 分，換穀子 25 份</div>`;
const softFocusBody = `<div style="height: 44px; display: flex; align-items: center; font-size: 17px; font-weight: 700; color: ${SOFT_SUB}">寫企劃書</div>
${softTime("22:23")}
${softBar}
<div style="display: flex; align-items: center; gap: 8px; margin-top: 10px; font-size: 15px; font-weight: 500; line-height: 22px; color: ${SOFT_SUB}">${dot(RES.穀子)}走完換穀子 25 份</div>`;
const softIdleRow = `<div style="display: flex; align-items: flex-start; gap: 16px; width: 100%">${softRound(line("note", 22), "背景音")}${softStart}${softRound(dot(RES.穀子, 22), "專注")}</div>`;
const softFocusRow = `<div style="display: flex; gap: 10px; width: 100%">${softCtl("note", "背景音")}${softCtl("pencil", "記一筆")}${softCtl("", "結束", "background: #F6DFDB; color: #A8322B")}</div>`;
const desk = (inner) =>
  `<div style="position: absolute; left: 0; right: 0; top: 470px; bottom: 0; background: ${CREAM}; border-radius: 28px 28px 0 0; padding: 14px 24px 34px; box-sizing: border-box; display: flex; flex-direction: column; align-items: center; color: ${SOFT_INK}">
${inner}
</div>`;
const bIdle = phone(SKY, SOFT_INK, [
  `<div style="position: absolute; left: 16px; right: 16px; top: 60px; display: flex; justify-content: space-between">${cap(`農耕時代${line("chev", 14)}`)}${cap(`科技樹<span style="min-width: 20px; height: 20px; border-radius: 10px; background: ${PLUM}; color: #FFFFFF; font-size: 12px; line-height: 20px; text-align: center">2</span>`)}</div>`,
  softStock(106),
  at(236, 154, sp("sun", 3)),
  at(62, 158, sp("cloud")),
  at(0, 170, sp("fieldIdle")),
  desk(`${softIdleBody}
<div style="flex: 1"></div>
${softIdleRow}`),
].join("\n"));
const bFocus = phone(DAWN, SOFT_INK, [
  arc({ cx: 195, base: 212, rx: 168, ry: 96, done: 3, size: 5, round: true, passed: "#E8A23A", ahead: "#8FB3C8", sunScale: 3 }),
  `<div style="position: absolute; left: 16px; top: 60px; display: flex">${cap(`${dot(RES.穀子, 10)}專注 · 25 分`)}</div>`,
  at(0, 170, sp("fieldIdle")),
  desk(`${softFocusBody}
<div style="flex: 1"></div>
${softFocusRow}`),
].join("\n"));

// ================= 丙：框起來 =================
const windowBox = (bg, inner) =>
  `<div style="position: absolute; left: 18px; top: 108px; width: 354px; height: 372px; border-radius: 24px; overflow: hidden; background: ${bg}">
${inner}
</div>`;
const lower = (top, inner) =>
  `<div style="position: absolute; left: 24px; right: 24px; top: ${top}px; bottom: 34px; display: flex; flex-direction: column; align-items: center">
${inner}
</div>`;
const cIdle = phone(CREAM, SOFT_INK, [
  `<div style="position: absolute; left: 18px; right: 18px; top: 58px; height: 44px; display: flex; justify-content: space-between; align-items: center"><button style="height: 44px; background: transparent; display: flex; align-items: center; gap: 4px; font-size: 20px; font-weight: 900">農耕時代${line("chev", 16)}</button>${cap(`科技樹<span style="min-width: 20px; height: 20px; border-radius: 10px; background: ${PLUM}; color: #FFFFFF; font-size: 12px; line-height: 20px; text-align: center">2</span>`)}</div>`,
  windowBox(SKY, `${at(298, 12, sp("sun", 3))}${at(36, 20, sp("cloud"))}${at(0, 48, sp("fieldWindow"))}`),
  softStock(486, true),
  lower(526, `${softIdleBody}
<div style="flex: 1"></div>
${softIdleRow}`),
].join("\n"));
const cFocus = phone(CREAM, SOFT_INK, [
  `<div style="position: absolute; left: 18px; top: 62px; display: flex">${cap(`${dot(RES.穀子, 10)}專注 · 25 分`)}</div>`,
  windowBox(DAWN, `${arc({ cx: 177, base: 92, rx: 158, ry: 74, done: 3, size: 5, round: true, passed: "#E8A23A", ahead: "#8FB3C8", sunScale: 3 })}${at(0, 48, sp("fieldWindow"))}`),
  lower(492, `${softFocusBody}
<div style="flex: 1"></div>
${softFocusRow}`),
].join("\n"));

// ================= 現況 =================
const nowBoard = (key) => `<div style="width: 390px; height: 844px; overflow: hidden; background: #FFFFFF">${shot(key)}</div>`;

const FILES = {
  "Main.dc.html": ["甲 像素當家：待機", aIdle],
  "A-focus.dc.html": ["甲 像素當家：專注中", aFocus],
  "B-idle.dc.html": ["乙 分上下：待機", bIdle],
  "B-focus.dc.html": ["乙 分上下：專注中", bFocus],
  "C-idle.dc.html": ["丙 框起來：待機", cIdle],
  "C-focus.dc.html": ["丙 框起來：專注中", cFocus],
  "A-bell.dc.html": ["甲 收下這趟", aBell],
  "A-build.dc.html": ["甲 這塊地要蓋什麼", aBuild],
  "A-tree.dc.html": ["甲 科技樹", aTree],
  "A-record.dc.html": ["甲 紀錄", aRecord],
  "A-settings.dc.html": ["甲 設定", aSettings],
  "Now-home.dc.html": ["現在 首頁", nowBoard("nowHome")],
  "Now-focus.dc.html": ["現在 專注中", nowBoard("nowFocus")],
  "Now-menu.dc.html": ["現在 蓋什麼", nowBoard("nowMenu")],
  "Now-settings.dc.html": ["現在 設定", nowBoard("nowSettings")],
};
for (const [name, [title, body]] of Object.entries(FILES)) {
  writeFileSync(join(OUT, name), doc(title, body), "utf8");
  console.log(name, doc(title, body).length);
}

const pos = {
  "Now-home.dc.html": [0, 0], "Now-focus.dc.html": [470, 0], "Now-menu.dc.html": [940, 0], "Now-settings.dc.html": [1410, 0],
  "Main.dc.html": [0, 1300], "A-focus.dc.html": [470, 1300], "B-idle.dc.html": [1020, 1300], "B-focus.dc.html": [1490, 1300], "C-idle.dc.html": [2040, 1300], "C-focus.dc.html": [2510, 1300],
  "A-bell.dc.html": [0, 2600], "A-build.dc.html": [470, 2600], "A-tree.dc.html": [940, 2600], "A-record.dc.html": [1410, 2600], "A-settings.dc.html": [1880, 2600],
};
const boards = {};
for (const name of Object.keys(FILES)) {
  const [x, y] = pos[name];
  boards[name] = { x, y, w: 390, h: 844, title: FILES[name][0] };
}
const index = {
  v: 3,
  createdOnFiles: { v: 1, at: new Date().toISOString() },
  title: "專注部落 介面重新規劃",
  launch: { view: "canvas" },
  pages: [],
  boards,
  order: Object.keys(FILES),
  notes: {
    t1: { x: 0, y: -300, text: "現在：三種畫法疊在同一頁", kind: "title1", maxW: 1800 },
    t2: { x: 0, y: 1000, text: "三個方向：同一頁，三種接法", kind: "title1", maxW: 2900 },
    t3: { x: 0, y: 2300, text: "推薦的甲，走完一輪", kind: "title1", maxW: 2270 },
    s1: {
      x: -520, y: 0, w: 420, fill: "orange",
      text: "不搭在哪\n1. 像素部落、圓滾滾的番茄、iOS 白膠囊，三種畫法擠在同一頁。\n2. 開始鈕和物資膠囊直接蓋在太陽、樹、田上，沒有自己的地。\n3. 顏色兩套：部落是天藍草綠，介面是米白藕紫。\n4. 紀錄和設定看不到部落，一邊算顆、一邊算份。",
    },
    s2: {
      x: -520, y: 1300, w: 420, fill: "green",
      text: "甲 像素當家：介面的線跟像素一樣粗，按鈕落在地面下那一層土。\n乙 分上下：部落留整頁，操作收進下面一張紙。\n丙 框起來：部落變成一扇窗，其他照舊。\n\n三個都拿掉番茄，進度改看太陽走到哪，一分鐘一格。",
    },
    s3: {
      x: -520, y: 2600, w: 420, fill: "blue",
      text: "流程動了什麼\n· 待機、專注中、收下，是同一個場景的三個狀態。\n· 開始前就寫明這趟換什麼、換幾份。\n· 「整頁部落」併回首頁，「用物資」那顆鈕拿掉。\n· 紀錄、設定跟面板用同一種紙，數字補上換到幾份。",
    },
  },
  designSystems: [],
};
writeFileSync(join(OUT, "canvas.json"), JSON.stringify(index, null, 1), "utf8");
console.log("canvas.json ok");
