// 把像素圖與點陣數字塞進 src.html，產出一個檔就能開的 index.html。
// 用法：node build.mjs <像素圖資料夾（每張 png＋sizes.json）>
// 像素圖資料夾怎麼來：見上一層 說明.md 的「重新產生」第 1 點。
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { DIGITS } from "../../DD-介面重新規劃/digits.mjs";

const HERE = dirname(fileURLToPath(import.meta.url));
const ART = process.argv[2];
if (!ART) throw new Error("要給像素圖資料夾");

const WANT = `basket villager villagerStep villagerRaise farmer farmerStep farmerRaise smith smithStep smithRaise
campfire campfireAlt tree field axe mural hut sunstone knots well drum lantern feather sun cloud`.split(/\s+/);

const sizes = JSON.parse(readFileSync(join(ART, "sizes.json"), "utf8"));
const sprites = {};
for (const name of WANT) {
  if (!sizes[name]) throw new Error(`沒有這張圖：${name}`);
  const [w, h] = sizes[name];
  sprites[name] = { w, h, src: "data:image/png;base64," + readFileSync(join(ART, `${name}.png`)).toString("base64") };
}
const two = DIGITS.two;
const glyphs = { gap: two.gap, glyphs: two.glyphs };

const src = readFileSync(join(HERE, "src.html"), "utf8");
if (!src.includes("/*__SPRITES__*/{}") || !src.includes("/*__GLYPHS__*/{}")) throw new Error("src.html 找不到要塞的位置");
const page = src
  .replace("/*__SPRITES__*/{}", JSON.stringify(sprites))
  .replace("/*__GLYPHS__*/{}", JSON.stringify(glyphs));
writeFileSync(join(HERE, "index.html"), page, "utf8");
console.log(WANT.length, "張圖", Math.round(page.length / 1024), "KB");
