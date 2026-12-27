// 用 Chrome 的遠端除錯介面真的點、真的等，確認原型會自己播完、可以跳過、沒有程式錯誤。
// 用法：node cdp.mjs <index.html 的 file:/// 網址> <截圖輸出資料夾>
import { spawn } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const url = process.argv[2], out = process.argv[3];
mkdirSync(out, { recursive: true });
const PORT = 9347;
const chrome = spawn("C:/Program Files/Google/Chrome/Application/chrome.exe", [
  "--headless=new", "--disable-gpu", "--hide-scrollbars", `--remote-debugging-port=${PORT}`,
  `--user-data-dir=${join(out, "profile")}`, "--window-size=1000,1300", "--force-device-scale-factor=1",
  "--autoplay-policy=user-gesture-required", "about:blank",
], { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

let target = null;
for (let i = 0; i < 40 && !target; i++) {
  await sleep(250);
  try { const list = await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json(); target = list.find((t) => t.type === "page"); } catch {}
}
if (!target) { chrome.kill(); throw new Error("連不上 Chrome"); }
const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener("open", r));
let seq = 0; const waiting = new Map(); const problems = [];
ws.addEventListener("message", (e) => {
  const m = JSON.parse(e.data);
  if (m.id && waiting.has(m.id)) { waiting.get(m.id)(m.result ?? m); waiting.delete(m.id); }
  if (m.method === "Runtime.exceptionThrown") problems.push(m.params.exceptionDetails.exception?.description ?? m.params.exceptionDetails.text);
  if (m.method === "Runtime.consoleAPICalled" && m.params.type === "error") problems.push("console.error " + JSON.stringify(m.params.args.map((a) => a.value)));
});
const send = (method, params = {}) => new Promise((r) => { const id = ++seq; waiting.set(id, r); ws.send(JSON.stringify({ id, method, params })); });
const ev = async (expr) => (await send("Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise: true })).result?.value;
const shot = async (name) => { const r = await send("Page.captureScreenshot", { format: "png", clip: { x: 80, y: 10, width: 420, height: 880, scale: 1 } }); writeFileSync(join(out, name + ".png"), Buffer.from(r.data, "base64")); };
const clickAt = async (x, y) => {
  await send("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button: "left", clickCount: 1 });
  await send("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button: "left", clickCount: 1 });
};
const center = (sel) => ev(`(() => { const r = document.querySelector(${JSON.stringify(sel)}).getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; })()`);
const clickSel = async (sel) => { const [x, y] = await center(sel); await clickAt(x, y); };
const state = () => ev(`JSON.stringify({ t: Math.round(st.t), playing: st.playing, grade: st.grade, end: st.T.end, audio: AC ? AC.state : "none", btn: document.getElementById("btn").textContent })`);

await send("Page.enable"); await send("Runtime.enable");
await send("Page.navigate", { url: url + "?rm=0" });
await sleep(1500);
const log = [];
log.push("開機 " + await state());

// 一、按 S：等它自己播完
await clickSel('[data-grade="S"]');
const t0 = Date.now();
for (const at of [200, 700, 1300, 1750, 2500, 3300, 3900, 4300, 5200]) {
  await sleep(Math.max(0, at - (Date.now() - t0)));
  await shot("S-" + at);
  log.push(`S 過了 ${Date.now() - t0} 毫秒 ` + await state());
}
// 量一段每秒幾格
await clickSel("#again");
const fps = await ev(`new Promise((res) => { let n = 0; const a = performance.now(); const f = () => { n++; if (performance.now() - a < 1000) requestAnimationFrame(f); else res(n); }; requestAnimationFrame(f); })`);
log.push("播放中一秒畫了 " + fps + " 格");
await sleep(4500);

// 二、按「好」回到一開始，再按「收下」，半秒後點畫面跳過
await clickSel("#btn"); await sleep(200);
log.push("按好之後 " + await state());
await clickSel("#btn"); await sleep(500);
log.push("收下半秒 " + await state());
const [px, py] = await center("#phone");
await clickAt(px, py - 200); await sleep(150);
log.push("點畫面跳過 " + await state());
await shot("skip");

// 三、放慢一半，C 級要播多久
await clickSel("#speed");
await clickSel('[data-grade="C"]');
const t1 = Date.now();
while ((await ev("st.playing")) && Date.now() - t1 < 8000) await sleep(50);
log.push(`C 級 0.5× 播了約 ${Date.now() - t1} 毫秒 ` + await state());
await clickSel("#speed");
await clickSel('[data-grade="C"]');
const t2 = Date.now();
while ((await ev("st.playing")) && Date.now() - t2 < 8000) await sleep(20);
log.push(`C 級 1× 播了約 ${Date.now() - t2} 毫秒 ` + await state());

// 四、靜音鈕、照機率抽 200 次的分布
await clickSel("#mute");
log.push("靜音後 master.gain=" + await ev("master ? master.gain.value : 'none'") + " 鈕=" + await ev('document.getElementById("mute").textContent'));
log.push("照機率抽 2000 次 " + await ev(`(() => { const c = { C: 0, B: 0, A: 0, S: 0 }; for (let i = 0; i < 2000; i++) c[draw()]++; return JSON.stringify(c); })()`));
// 五、左右有沒有溢出
log.push("頁面寬 " + await ev("document.documentElement.scrollWidth + '/' + document.documentElement.clientWidth"));

console.log(log.join("\n"));
console.log("程式錯誤：", problems.length ? problems.join(" | ") : "沒有");
ws.close(); chrome.kill();
process.exit(0);
