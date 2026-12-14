// 產生番茄工作法頁示意圖比較稿的三張畫板（A 時間條、B 番茄串、C 對照表）
const fs = require('fs');
const path = require('path');
const out = path.join(__dirname, 'project');
fs.mkdirSync(out, { recursive: true });

const INK = '#2B2329', RED = '#F04438', PLUM = '#49334F', SOFT = '#ECE4EE', SEC = '#85828A', TEXT = '#262426', LINE = '#E8E3DB';

const tom = (s, c = RED) => `<svg width="${s}" height="${s}" viewBox="0 0 40 40" aria-hidden="true" style="flex: none"><circle cx="20" cy="23" r="14.5" fill="${c}" stroke="${INK}" stroke-width="2"></circle><path d="M20 10c-3-4-7-3-8-1 3 0 5 1 8 3 3-2 5-3 8-3-1-2-5-3-8 1z" fill="#6FAE52" stroke="${INK}" stroke-width="1.5" stroke-linejoin="round"></path><circle cx="15.5" cy="23" r="1.6" fill="${INK}"></circle><circle cx="24.5" cy="23" r="1.6" fill="${INK}"></circle><path d="M17 28q3 2.4 6 0" fill="none" stroke="${INK}" stroke-width="1.5" stroke-linecap="round"></path></svg>`;
const arrow = `<svg width="18" height="12" viewBox="0 0 18 12" aria-hidden="true" style="flex: none"><path d="M1 6h14M11 2l4 4-4 4" fill="none" stroke="${SEC}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"></path></svg>`;
const play = `<svg width="12" height="12" viewBox="0 0 12 12" aria-hidden="true" style="flex: none"><path d="M3 1.5v9l7.5-4.5z" fill="${PLUM}"></path></svg>`;
const head = (t) => `<div style="font-size: 13px; color: ${SEC}">${t}</div>`;
const legend = (items) => `<div style="display: flex; gap: 14px; font-size: 12px; color: ${SEC}">${items.map(([c, t, dashed]) => `<span style="display: flex; align-items: center; gap: 5px"><span style="width: 10px; height: 10px; border-radius: 3px; box-sizing: border-box; ${dashed ? `border: 1.5px dashed ${PLUM}` : `background: ${c}`}"></span>${t}</span>`).join('')}</div>`;

// ---------- A 時間條：寬度照分鐘比例 ----------
const seg = (min, kind) => {
  const style = kind === 'focus' ? `background: ${RED}` : kind === 'long' ? `background: ${PLUM}` : kind === 'open' ? `border: 1.5px dashed ${PLUM}; box-sizing: border-box` : `background: #CDB5D6`;
  return `<div style="flex: ${min} 0 0; min-width: 0; height: 30px; border-radius: 7px; ${style}"></div>`;
};
const lab = (min, text, strong) => `<div style="flex: ${min} 0 0; min-width: 0; text-align: center; white-space: nowrap; font-size: 11px; font-weight: ${strong ? 700 : 400}; color: ${strong ? PLUM : SEC}">${text}</div>`;
const bar = (parts) => `<div style="display: flex; flex-direction: column; gap: 6px"><div style="display: flex; gap: 3px">${parts.map((p) => seg(p[0], p[1])).join('')}</div><div style="display: flex; gap: 3px">${parts.map((p) => lab(p[0], p[2], p[1] !== 'focus')).join('')}</div></div>`;
const A = {
  auto: head('四顆番茄走一輪') + bar([[25, 'focus', '25 分'], [5, 'rest', '5'], [25, 'focus', '25 分'], [5, 'rest', '5'], [25, 'focus', '25 分'], [5, 'rest', '5'], [25, 'focus', '25 分'], [15, 'long', '15']]) + legend([[RED, '專注'], ['#CDB5D6', '短休息'], [PLUM, '長休息']]),
  smart: head('每顆長度不一樣時') + bar([[25, 'focus', '25 分'], [5, 'rest', '5'], [50, 'focus', '50 分'], [10, 'rest', '10'], [25, 'focus', '25 分'], [15, 'long', '15']]) + legend([[RED, '專注'], ['#CDB5D6', '休息跟著變'], [PLUM, '做滿 100 分多休']]),
  own: head('休多久自己決定') + bar([[25, 'focus', '25 分'], [14, 'open', '不限'], [25, 'focus', '25 分'], [14, 'open', '不限'], [25, 'focus', '25 分'], [14, 'open', '不限']]) + legend([[RED, '專注'], [null, '休息不倒數，按開始才接下一顆', true]]),
};

// ---------- B 番茄串：番茄角色中間夾休息 ----------
const pill = (text, kind) => {
  const style = kind === 'long' ? `background: ${PLUM}; color: #FFFFFF` : kind === 'open' ? `border: 1.5px dashed ${PLUM}; color: ${PLUM}` : `background: ${SOFT}; color: ${PLUM}`;
  return `<span style="display: flex; align-items: center; gap: 3px; padding: 4px 8px; border-radius: 999px; font-size: 12px; font-weight: 600; white-space: nowrap; box-sizing: border-box; ${style}">${text}</span>`;
};
const bean = (size, label) => `<span style="display: flex; flex-direction: column; align-items: center; gap: 2px">${tom(size)}<span style="font-size: 11px; color: ${SEC}; white-space: nowrap">${label}</span></span>`;
const chain = (items) => `<div style="display: flex; align-items: center; justify-content: space-between; gap: 2px; min-height: 64px">${items.join('')}</div>`;
const B = {
  auto: head('四顆番茄走一輪') + chain([bean(30, '25 分'), pill('休 5'), bean(30, '25 分'), pill('休 5'), bean(30, '25 分'), pill('休 5'), bean(30, '25 分'), pill('長休 15', 'long')]),
  smart: head('做越久，休越久') + chain([bean(28, '25 分'), pill('休 5'), bean(42, '50 分'), pill('休 10'), bean(28, '25 分'), pill('休 15', 'long')]) + `<div style="font-size: 12px; color: ${SEC}">今天做滿 100 分的那次，多休 10 分。</div>`,
  own: head('休多久自己決定') + chain([bean(30, '25 分'), pill(`${play}按開始`, 'open'), bean(30, '25 分'), pill(`${play}按開始`, 'open'), bean(30, '25 分')]) + `<div style="font-size: 12px; color: ${SEC}">休息不倒數、不會響。</div>`,
};

// ---------- C 對照表：做多久 → 休多久 ----------
const row = (size, did, restMin, restText, kind) => {
  const fill = kind === 'long' ? `background: ${PLUM}` : kind === 'open' ? `border: 1.5px dashed ${PLUM}; box-sizing: border-box` : `background: #CDB5D6`;
  return `<div style="display: flex; align-items: center; gap: 10px; min-height: 40px"><span style="width: 40px; display: flex; justify-content: center">${tom(size)}</span><span style="width: 76px; font-size: 14px; color: ${TEXT}; white-space: nowrap">${did}</span>${arrow}<span style="flex: 1; display: flex; align-items: center; gap: 8px; min-width: 0"><span style="width: ${restMin * 5}px; height: 14px; border-radius: 5px; flex: none; ${fill}"></span><span style="font-size: 14px; font-weight: 600; color: ${PLUM}; white-space: nowrap">${restText}</span></span></div>`;
};
const C = {
  auto: head('做完一顆，休多久') + row(28, '第 1–3 顆', 5, '休 5 分') + row(28, '第 4 顆', 15, '休 15 分', 'long'),
  smart: head('做完一顆，休多久') + row(22, '做 15 分', 3, '休 3 分') + row(28, '做 25 分', 5, '休 5 分') + row(38, '做 50 分', 10, '休 10 分'),
  own: head('做完一顆，休多久') + row(28, '每一顆', 8, '不倒數', 'open') + `<div style="font-size: 12px; color: ${SEC}">想回來再按開始，才接下一顆。</div>`,
};

const check = `<svg width="20" height="20" viewBox="0 0 20 20" aria-hidden="true" style="flex: none"><path d="M4 10.5l4 4 8-9" fill="none" stroke="${PLUM}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"></path></svg>`;
const chev = `<svg width="8" height="14" viewBox="0 0 8 14" aria-hidden="true" style="flex: none"><path d="M1 1l6 6-6 6" fill="none" stroke="#A5A1A9" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"></path></svg>`;
const modeRow = (key, title, line) => `<button onClick="{{ pick${key} }}" style="all: unset; box-sizing: border-box; display: flex; align-items: center; gap: 12px; width: 100%; min-height: 60px; padding: 10px 0; cursor: pointer">
<span style="flex: 1; display: flex; flex-direction: column; gap: 3px"><span style="font-size: 17px; font-weight: {{ w${key} }}; color: ${TEXT}">${title}</span><span style="font-size: 13px; color: ${SEC}">${line}</span></span>
<sc-if value="{{ is${key} }}" hint-placeholder-val="{{ false }}">${check}</sc-if>
</button>`;
const setRow = (label, value) => `<div style="display: flex; align-items: center; gap: 10px; min-height: 48px"><span style="flex: 1; font-size: 17px; color: ${TEXT}">${label}</span><span style="font-size: 17px; color: ${SEC}">${value}</span>${chev}</div>`;
const hr = `<div style="height: 1px; background: ${LINE}"></div>`;
const card = (inner, extra = '') => `<div style="background: #FFFFFF; border-radius: 20px; padding: 4px 16px; ${extra}">${inner}</div>`;

const page = (name, title, V) => `<!doctype html>
<html lang="zh-Hant">
<head>
<meta charset="utf-8">
<title>${title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
body{margin:0}
button:focus-visible{outline:2px solid ${PLUM};outline-offset:2px;border-radius:8px}
</style>
</helmet>
<div style="width: 390px; height: 844px; box-sizing: border-box; padding: 56px 16px 24px; background: #F6F3ED; display: flex; flex-direction: column; gap: 12px; font-family: -apple-system, 'PingFang TC', 'Noto Sans TC', system-ui, sans-serif; color: ${TEXT}">
<div style="display: flex; align-items: center; height: 44px; position: relative">
<span style="width: 44px; height: 44px; border-radius: 50%; background: #FFFFFF; display: flex; align-items: center; justify-content: center"><svg width="10" height="18" viewBox="0 0 10 18" aria-hidden="true"><path d="M8.5 1.5L1.5 9l7 7.5" fill="none" stroke="${TEXT}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"></path></svg></span>
<h1 style="margin: 0; position: absolute; left: 0; right: 0; text-align: center; font-size: 17px; font-weight: 600; pointer-events: none">番茄工作法</h1>
</div>
<div style="display: flex; flex-direction: column; gap: 4px">
<div style="background: #FFFFFF; border-radius: 20px; padding: 16px; height: ${V.h}px; box-sizing: border-box; display: flex; flex-direction: column; justify-content: space-between">
<sc-if value="{{ isAuto }}" hint-placeholder-val="{{ true }}">${V.auto}</sc-if>
<sc-if value="{{ isSmart }}" hint-placeholder-val="{{ false }}">${V.smart}</sc-if>
<sc-if value="{{ isOwn }}" hint-placeholder-val="{{ false }}">${V.own}</sc-if>
</div>
<div style="text-align: right; font-size: 12px; color: ${SEC}; padding: 0 4px">範例：一顆 25 分</div>
</div>
${card(modeRow('Auto', '照我設的', '每顆休一樣久，幾顆換一次長休息。') + hr + modeRow('Smart', '智能計時', '這顆做越久，休越久。') + hr + modeRow('Own', '不計時', '休息不倒數，想回來再按開始。'))}
<sc-if value="{{ isAuto }}" hint-placeholder-val="{{ true }}">
<div style="display: flex; flex-direction: column; gap: 8px">
<div style="font-size: 13px; color: ${SEC}; padding: 4px 16px 0">休息怎麼算</div>
${card(setRow('短休息', '5 分') + hr + setRow('長休息', '每 4 顆・15 分'))}
<div style="font-size: 13px; color: ${SEC}; padding: 0 16px">到點會響。第 4 顆做完那次休 15 分，再從頭數。</div>
</div>
</sc-if>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":390,"height":844}}'>
class Component extends DCLogic {
renderVals() {
const mode = (this.state && this.state.mode) || 'auto';
const set = (m) => () => this.setState({ mode: m });
const w = (m) => (mode === m ? '600' : '400');
return {
isAuto: mode === 'auto', isSmart: mode === 'smart', isOwn: mode === 'own',
pickAuto: set('auto'), pickSmart: set('smart'), pickOwn: set('own'),
wAuto: w('auto'), wSmart: w('smart'), wOwn: w('own'),
};
}
}
</script>
</body>
</html>
`;

const boards = [
  ['Main.dc.html', 'A 時間條', { ...A, h: 132 }],
  ['B-chain.dc.html', 'B 番茄串', { ...B, h: 150 }],
  ['C-table.dc.html', 'C 對照表', { ...C, h: 176 }],
];
const index = { v: 3, createdOnFiles: { v: 1, at: new Date().toISOString() }, title: '番茄工作法頁示意圖比較稿', launch: { view: 'canvas' }, pages: [], boards: {}, order: [], notes: {
  t: { x: 0, y: -330, text: '番茄工作法頁上面的示意圖：三個做法', kind: 'title1', maxW: 1330 },
  n: { x: 1420, y: 0, w: 360, text: '每張都可以按 ▶ 玩：點「照我設的／智能計時／不計時」，上面的圖會跟著換。\n\nA 時間條：寬度照分鐘比例，一眼看出休息占多少。\nB 番茄串：用番茄角色排一輪，最像這個 app。\nC 對照表：做多久→休多久，智能計時講得最清楚。\n\n顏色是 12-15 新色票（奶油白底、深藕紫、紅番茄）。實作時數字會跟著你設的短休息、長休息走。', fill: 'purple' },
} };
boards.forEach(([file, title, V], i) => {
  fs.writeFileSync(path.join(out, file), page(file, title, V));
  index.boards[file] = { x: i * 470, y: 0, w: 390, h: 844, title, is_interactive: true };
  index.order.push(file);
});
fs.writeFileSync(path.join(out, 'canvas.json'), JSON.stringify(index, null, 1));
console.log(boards.map(([f]) => f + ' ' + fs.statSync(path.join(out, f)).size).join('\n'));
