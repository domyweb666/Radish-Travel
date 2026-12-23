// 把 seoul.json 和 seoul-checked.json 合成一個資料包，放上 GitHub Pages 給 app 更新用。
// 用法：node ios/tools/build-pack.mjs 輸出檔路徑
// 日期用 seoul-checked.json 的 checked。app 只收比自己打包的那份新的，所以改了資料要先改那個日期。
// 格式和檢查在 RadishCore/SeoulPack.swift。放上去的步驟在 ios/README.md「更新景點資料」。
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const out = process.argv[2];
if (!out) {
  console.error("[build-pack] 要給輸出檔路徑");
  process.exit(1);
}
const dir = join(dirname(fileURLToPath(import.meta.url)), "../RadishCore/Sources/RadishCore/Resources");
const read = (name) => JSON.parse(readFileSync(join(dir, name), "utf8"));
const swift = readFileSync(join(dir, "../SeoulPack.swift"), "utf8");
const schema = Number(/let PACK_SCHEMA: Int = (\d+)/.exec(swift)[1]);
const checked = read("seoul-checked.json");
const pack = { schema, made: checked.checked, seoul: read("seoul.json"), checked };
const text = JSON.stringify(pack);
if (Buffer.byteLength(text) > 2 * 1024 * 1024) {
  console.error("[build-pack] 超過 2 MB，app 不收");
  process.exit(1);
}
writeFileSync(out, text);
console.log(`[build-pack] 第 ${schema} 版格式，${pack.made}，${pack.seoul.places.length} 個地點，${Buffer.byteLength(text)} 位元組`);
