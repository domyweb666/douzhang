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

