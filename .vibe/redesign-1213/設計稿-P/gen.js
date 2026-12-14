// 產生配色第二版比較稿：現在＋A／B／C 四排，每排三張（番茄五色、番茄架月曆、分析頁）
// 用法：node gen.js            → 寫 project/ 底下的畫板與 canvas.json
//       node gen.js <檔案路徑>  → 另外寫一份可以直接用瀏覽器開的總覽（檢查用）
const fs = require('fs');
const path = require('path');
const out = path.join(__dirname, 'project');
fs.mkdirSync(out, { recursive: true });

// 介面色：12-15 的藕紫那套，這份比較稿四排都不動
const INK = '#2B2329', LEAF = '#6FAE52', PLUM = '#49334F', SOFT = '#ECE4EE', BG = '#F6F3ED', CARD = '#FFFFFF';
const TEXT = '#262426', SEC = '#6F6C74', LINE = '#E8E3DB', TRACK = '#EEEAE2';
const FONT = "-apple-system, 'PingFang TC', 'Noto Sans TC', system-ui, sans-serif";

// 主頁的番茄：鮮豔那組，四排都一樣
const VIVID = { red: '#F04438', yellow: '#FFC928', orange: '#F28B45', green: '#83B95A', pink: '#E99BC0' };
const TONES = ['red', 'yellow', 'orange', 'green', 'pink'];
const TONE_NAME = { red: '紅', yellow: '黃', orange: '橘', green: '綠', pink: '粉' };
// 五個預設標籤各一色
const TAG = { red: '一般', pink: '工作', green: '閱讀', yellow: '學習', orange: '運動' };

const OPTIONS = [
  { key: 'Now', name: '現在', line: '12-15 色票的大地色', muted: { red: '#A96857', yellow: '#B49A5C', orange: '#A97960', green: '#829078', pink: '#B58C9C' } },
  { key: 'A', name: 'A 深色白字', line: '蒜日子淺色模式那個深度', muted: { red: '#A54139', yellow: '#8A6D26', orange: '#AC6230', green: '#557343', pink: '#A4587D' } },
  { key: 'B', name: 'B 霧面深字', line: '蒜日子深色模式那個亮度', muted: { red: '#DF8B7E', yellow: '#D6BB79', orange: '#DEA279', green: '#9BB88C', pink: '#D49FB7' } },
  { key: 'C', name: 'C 番茄色降一階', line: '彩度留六七成', muted: { red: '#E16758', yellow: '#EEC55E', orange: '#EC9660', green: '#8EB671', pink: '#E19DBC' } },
];

// 方塊上的字：照 app 的規則挑（TagShades.swift 的 onBody）
const lin = (c) => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
const lum = (hex) => { const v = [1, 3, 5].map((i) => lin(parseInt(hex.slice(i, i + 2), 16) / 255)); return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]; };
const contrast = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); };
const onBody = (fill) => {
  const usual = contrast(fill, '#FFFFFF') >= contrast(fill, '#1D1D1F') ? '#FFFFFF' : '#1D1D1F';
  if (contrast(fill, usual) >= 4.5) return usual;
  return contrast(fill, '#FFFFFF') >= contrast(fill, '#000000') ? '#FFFFFF' : '#000000';
};

// ---------- 零件 ----------
const tom = (s, c, extra = '') => `<svg width="${s}" height="${s}" viewBox="0 0 48 48" aria-hidden="true" style="flex: none; ${extra}"><circle cx="24" cy="27" r="18" fill="${c}" stroke="${INK}" stroke-width="2.4"></circle><path d="M11.5 24a13 13 0 0 1 7.5-10" fill="none" stroke="#FFFFFF" stroke-opacity="0.5" stroke-width="2.6" stroke-linecap="round"></path><path d="M24 11.5c-4.5-4.5-10-3.5-11.5-1 4 .2 7.5 1.2 11.5 4 4-2.8 7.5-3.8 11.5-4-1.5-2.5-7-3.5-11.5 1z" fill="${LEAF}" stroke="${INK}" stroke-width="1.8" stroke-linejoin="round"></path><ellipse cx="14.5" cy="33" rx="2.8" ry="1.6" fill="#FFFFFF" fill-opacity="0.38"></ellipse><ellipse cx="33.5" cy="33" rx="2.8" ry="1.6" fill="#FFFFFF" fill-opacity="0.38"></ellipse><circle cx="19" cy="29" r="1.9" fill="${INK}"></circle><circle cx="29" cy="29" r="1.9" fill="${INK}"></circle><path d="M21 32.5q3 2.6 6 0" fill="none" stroke="${INK}" stroke-width="1.8" stroke-linecap="round"></path></svg>`;
const menuBtn = `<button aria-label="選單" style="all: unset; box-sizing: border-box; width: 44px; height: 44px; border-radius: 50%; background: ${CARD}; display: flex; align-items: center; justify-content: center; flex: none"><svg width="18" height="14" viewBox="0 0 18 14" aria-hidden="true"><path d="M1 2h16M1 7h16M1 12h16" fill="none" stroke="${PLUM}" stroke-width="2" stroke-linecap="round"></path></svg></button>`;
const arrow = `<svg width="16" height="12" viewBox="0 0 16 12" aria-hidden="true" style="flex: none"><path d="M1 6h12M9 2l4 4-4 4" fill="none" stroke="${SEC}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"></path></svg>`;
const card = (inner, extra = '') => `<div style="background: ${CARD}; border-radius: 20px; padding: 16px; ${extra}">${inner}</div>`;
const chip = (text, fill, w = '100%') => `<span style="width: ${w}; height: 24px; border-radius: 8px; box-sizing: border-box; background: ${fill}; color: ${onBody(fill)}; font-size: 13px; font-weight: 700; display: flex; align-items: center; justify-content: center; white-space: nowrap; flex: none">${text}</span>`;
const voidChip = (text, tone) => `<span style="width: 100%; height: 24px; border-radius: 8px; box-sizing: border-box; border: 1.5px dashed ${tone}; color: ${SEC}; font-size: 13px; display: flex; align-items: center; justify-content: center; white-space: nowrap; flex: none">${text}</span>`;
const screen = (inner) => `<div style="width: 390px; height: 844px; box-sizing: border-box; padding: 56px 16px 0; background: ${BG}; display: flex; flex-direction: column; gap: 12px; font-family: ${FONT}; color: ${TEXT}; position: relative; overflow: hidden">${inner}</div>`;
const fmt = (min) => (min >= 60 ? `${Math.floor(min / 60)} 小時${min % 60 ? ` ${min % 60} 分` : ''}` : `${min} 分`);

// 這週的假資料：每天做了哪些番茄（色、分鐘）。今天是星期五
const WEEK = [
  [['red', 25], ['pink', 25], ['pink', 40], ['green', 30]],
  [['yellow', 50], ['orange', 25], ['pink', 25]],
  [['pink', 50], ['green', 25], ['yellow', 25], ['red', 25]],
  [['orange', 30], ['red', 25]],
  [['red', 25], ['yellow', 25], ['pink', 50]],
  [],
  [],
];
const LAST_WEEK = [['red', 'pink'], ['green'], ['pink', 'pink', 'yellow'], [], ['orange', 'red'], ['green', 'yellow', 'pink', 'red'], ['orange']];

// ---------- 第 1 張：番茄五色 ----------
const tomatoBoard = (o) => {
  const top = TONES.map((t) => `<span style="display: flex; flex-direction: column; align-items: center; gap: 4px">${tom(54, VIVID[t])}<span style="font-size: 12px; color: ${SEC}">${TONE_NAME[t]}</span></span>`).join('');
  const colHead = `<div style="display: flex; align-items: center; gap: 8px; font-size: 11px; color: ${SEC}"><span style="width: 40px; text-align: center">主頁</span><span style="width: 16px"></span><span style="width: 64px; text-align: center">番茄架</span><span style="width: 30px; text-align: center">分析</span><span style="flex: 1; text-align: right">色碼</span></div>`;
  const rows = ['red', 'pink', 'green', 'yellow', 'orange'].map((t) => `<div style="display: flex; align-items: center; gap: 8px; height: 54px">${tom(40, VIVID[t])}${arrow}${chip(TAG[t], o.muted[t], '64px')}${tom(30, o.muted[t])}<span style="flex: 1; text-align: right; font-size: 12px; color: ${SEC}; font-family: ui-monospace, Menlo, Consolas, monospace">${o.muted[t]}</span></div>`).join('');
  const pile = [[-14, 6, 96, 'red'], [64, -8, 78, 'yellow'], [128, 10, 104, 'pink'], [214, -6, 84, 'green'], [282, 8, 112, 'orange'], [96, 70, 70, 'orange'], [186, 76, 66, 'red']]
    .map(([x, b, s, t]) => tom(s, VIVID[t], `position: absolute; left: ${x}px; bottom: ${b}px`)).join('');
  return screen(`<h1 style="margin: 0; height: 44px; display: flex; align-items: center; font-size: 28px; font-weight: 800">番茄五色</h1>
<div style="font-size: 13px; color: ${SEC}; padding: 0 4px">主頁的番茄（鮮豔，四組都一樣）</div>
${card(`<div style="display: flex; justify-content: space-between">${top}</div>`)}
<div style="font-size: 13px; color: ${SEC}; padding: 4px 4px 0">同一個標籤，到番茄架和分析頁的顏色</div>
${card(colHead + rows, 'display: flex; flex-direction: column; gap: 2px; padding: 12px 16px')}
<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 200px">${pile}</div>`);
};

// ---------- 第 2 張：番茄架月曆 ----------
const rackBoard = (o) => {
  const week = ['一', '二', '三', '四', '五', '六', '日'].map((d) => `<span style="flex: 1; text-align: center; font-size: 13px; color: ${SEC}">${d}</span>`).join('');
  const dayNum = (n, today) => `<span style="width: 36px; height: 36px; border-radius: 50%; display: flex; align-items: center; justify-content: center; font-size: 19px; font-weight: 600; ${today ? `background: ${PLUM}; color: #FFFFFF` : `color: ${TEXT}`}">${n}</span>`;
  const plainRow = (nums, dots) => `<div style="display: flex; height: 62px">${nums.map((n, i) => `<span style="flex: 1; display: flex; flex-direction: column; align-items: center; gap: 4px">${dayNum(n, false)}<span style="display: flex; gap: 3px; height: 7px">${dots ? dots[i].map((t) => `<span style="width: 7px; height: 7px; border-radius: 50%; background: ${o.muted[t]}"></span>`).join('') : ''}</span></span>`).join('')}</div>`;
  const open = WEEK.map((items, i) => {
    const chips = items.map(([t]) => chip(TAG[t], o.muted[t])).join('') + (i === 0 ? voidChip('一般', o.muted.red) : '');
    return `<span style="flex: 1; min-width: 0; display: flex; flex-direction: column; align-items: center; gap: 4px; padding: 0 2px">${dayNum(14 + i, i === 4)}${chips}</span>`;
  }).join('');
  const rest = [[21, 22, 23, 24, 25, 26, 27], [28, 29, 30, 31, '1/1', 2, 3], [4, 5, 6, 7, 8, 9, 10], [11, 12, 13, 14, 15, 16, 17], [18, 19, 20, 21, 22, 23, 24], [25, 26, 27, 28, 29, 30, 31]];
  return screen(`<div style="display: flex; align-items: center; gap: 12px; height: 44px">${menuBtn}<h1 style="margin: 0; font-size: 32px; font-weight: 800">12月</h1><span style="font-size: 17px; color: ${SEC}; align-self: flex-end; padding-bottom: 5px">2026</span></div>
<div style="display: flex">${week}</div>
<div style="display: flex; flex-direction: column; gap: 4px; margin: 0 -8px">
<div style="padding: 0 8px">${plainRow([7, 8, 9, 10, 11, 12, 13], LAST_WEEK)}</div>
<div style="background: ${CARD}; border-radius: 20px; padding: 8px 8px 14px; display: flex; min-height: 190px; box-sizing: border-box">${open}</div>
<div style="padding: 6px 8px 0; display: flex; flex-direction: column">${rest.map((r) => plainRow(r)).join('')}</div>
</div>`);
};

// ---------- 第 3 張：分析頁 ----------
const statsBoard = (o, fills = o.muted) => {
  const total = {};
  WEEK.forEach((d) => d.forEach(([t, m]) => { total[t] = (total[t] || 0) + m; }));
  const sum = Object.values(total).reduce((a, b) => a + b, 0);
  const count = WEEK.reduce((a, d) => a + d.length, 0);
  const dayMax = Math.max(...WEEK.map((d) => d.reduce((a, x) => a + x[1], 0)));
  const bars = WEEK.map((d, i) => {
    const merged = TONES.map((t) => [t, d.filter((x) => x[0] === t).reduce((a, x) => a + x[1], 0)]).filter((x) => x[1] > 0);
    const segs = merged.map(([t, m]) => `<span style="height: ${Math.round((m / dayMax) * 130)}px; background: ${fills[t]}"></span>`).join('');
    return `<span style="flex: 1; display: flex; flex-direction: column; align-items: center; gap: 8px"><span style="height: 130px; display: flex; align-items: flex-end"><span style="width: 34px; border-radius: 7px; overflow: hidden; display: flex; flex-direction: column-reverse">${segs}</span></span><span style="font-size: 12px; color: ${SEC}">${'一二三四五六日'[i]}</span></span>`;
  }).join('');
  const maxTag = Math.max(...Object.values(total));
  const list = Object.entries(total).sort((a, b) => b[1] - a[1]).map(([t, m]) => `<div style="display: flex; align-items: center; gap: 10px; height: 40px">${tom(28, fills[t])}<span style="width: 40px; font-size: 16px">${TAG[t]}</span><span style="flex: 1; height: 6px; border-radius: 3px; background: ${TRACK}; display: flex"><span style="width: ${Math.round((m / maxTag) * 100)}%; border-radius: 3px; background: ${fills[t]}"></span></span><span style="width: 84px; text-align: right; font-size: 14px; color: ${SEC}; white-space: nowrap">${fmt(m)}</span></div>`).join('');
  const seg = (text, on) => `<span style="height: 44px; padding: 0 28px; border-radius: 22px; display: flex; align-items: center; font-size: 16px; ${on ? `background: ${SOFT}; color: ${PLUM}; font-weight: 600` : `background: ${TRACK}; color: ${TEXT}`}">${text}</span>`;
  return screen(`<div style="display: flex; align-items: center; gap: 12px; height: 44px">${menuBtn}<h1 style="margin: 0; font-size: 32px; font-weight: 800">分析</h1></div>
<div style="display: flex; gap: 8px">${seg('週', true)}${seg('月', false)}</div>
<div style="display: flex; align-items: center; height: 32px; position: relative; padding: 0 12px"><svg width="8" height="14" viewBox="0 0 8 14" aria-hidden="true"><path d="M7 1L1 7l6 6" fill="none" stroke="${TEXT}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"></path></svg><span style="position: absolute; left: 0; right: 0; text-align: center; font-size: 16px; font-weight: 600">這週</span></div>
${card(`<div style="display: flex"><span style="flex: 1; display: flex; flex-direction: column; gap: 2px"><span style="font-size: 13px; color: ${SEC}">專注</span><span style="font-size: 20px; font-weight: 700">${fmt(sum)}</span></span><span style="flex: 1; display: flex; flex-direction: column; gap: 2px"><span style="font-size: 13px; color: ${SEC}">收下</span><span style="font-size: 20px; font-weight: 700">${count} 顆</span></span></div>`)}
${card(`<div style="display: flex">${bars}</div>`, 'padding: 16px 8px 12px')}
${card(list, 'padding: 8px 16px')}
${card(`<div style="font-size: 17px; font-weight: 700">這兩週記了什麼、作廢的原因</div><div style="font-size: 15px; margin-top: 8px">這兩週記了 3 筆。</div>`)}`);
};

const page = (title, body) => `<!doctype html>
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

const KINDS = [['tomato', '番茄五色', tomatoBoard], ['rack', '番茄架月曆', rackBoard], ['stats', '分析頁', statsBoard]];
const ROW = 964;
const index = { v: 3, createdOnFiles: { v: 1, at: new Date().toISOString() }, title: '番茄小丸子配色第二版比較稿', launch: { view: 'canvas' }, pages: [], boards: {}, order: [], notes: {
  t: { x: 0, y: -330, text: '番茄架與分析頁的顏色：現在＋三組', kind: 'title1', maxW: 1330 },
  how: { x: 1420, y: 0, w: 360, fill: 'purple', text: '怎麼看：一排是一組，由左到右是番茄五色、番茄架月曆、分析頁。\n\n四組的主頁番茄都是同一組鮮豔色，只換番茄架和分析頁那五個色。色相跟番茄對齊，所以紅還是紅、粉還是粉。\n\n介面色（深藕紫、奶油白底）這份都沒動。\n\n月曆和分析頁的資料是假的，排成五個標籤都出現。' },
} };
const NOTE = {
  Now: '現在（對照）\n\n12-15 色票的大地色。五個色的亮度差不多、彩度很低，紅和橘幾乎分不出來，整片偏灰。\n\n字色紅、橘用全黑，其他用深字。',
  A: 'A 深色白字\n\n照蒜日子淺色模式那個深度：亮度壓到跟蒜日子的類別色一樣，五個都配白字。\n\n紅是磚紅、黃變芥末、橘是陶土、綠是橄欖綠、粉是深莓粉。在奶油白底上最清楚。\n\n黃番茄到這邊會變芥末色，是五個裡離番茄最遠的。\n\n12-15 選了這組。最右邊多一張：分析頁的長條、標籤列改用主頁的番茄色。',
  B: 'B 霧面深字\n\n照蒜日子深色模式那個亮度：比番茄淡一點、灰一點，五個都配深字。\n\n跟番茄的亮度接近，一眼就對得上。整片比較柔。',
  C: 'C 番茄色降一階\n\n番茄的顏色留六七成彩度，五個都配深字。\n\n最好認，也最熱鬧。離「低彩度」最遠。',
};
const preview = [];
OPTIONS.forEach((o, r) => {
  KINDS.forEach(([kind, kindName, make], c) => {
    const file = r === 0 && c === 0 ? 'Main.dc.html' : `${o.key}-${kind}.dc.html`;
    const title = `${o.name}｜${kindName}`;
    const body = make(o);
    fs.writeFileSync(path.join(out, file), page(title, body));
    index.boards[file] = { x: c * 470, y: r * ROW, w: 390, h: 844, title };
    index.order.push(file);
    preview.push(`<div style="position: absolute; left: ${c * 410}px; top: ${r * 864}px">${body}</div>`);
  });
  if (o.key === 'A') {
    // 12-15 多米選 A，分析頁改用主頁那組鮮豔色：補在 A 那排最右邊
    const file = 'A-stats-vivid.dc.html';
    const title = 'A｜分析頁改用番茄色';
    const body = statsBoard(o, VIVID);
    fs.writeFileSync(path.join(out, file), page(title, body));
    index.boards[file] = { x: 3 * 470, y: r * ROW, w: 390, h: 844, title };
    index.order.push(file);
    preview.push(`<div style="position: absolute; left: ${3 * 410}px; top: ${r * 864}px">${body}</div>`);
  }
  index.notes[`row${o.key}`] = { x: -440, y: r * ROW, w: 360, text: NOTE[o.key], fill: r === 0 ? 'gray' : 'orange' };
});
fs.writeFileSync(path.join(out, 'canvas.json'), JSON.stringify(index, null, 1));
if (process.argv[2]) {
  fs.writeFileSync(process.argv[2], `<!doctype html><html lang="zh-Hant"><head><meta charset="utf-8"><title>總覽</title><style>body{margin:0;background:#888}</style></head><body><div style="position: relative; width: 1620px; height: ${OPTIONS.length * 864}px">${preview.join('')}</div></body></html>`);
}
console.log(index.order.map((f) => f + ' ' + fs.statSync(path.join(out, f)).size).join('\n'));
