// 畫面裡不准寫死色碼、字級、圓角、間距數字，一律用 T 和 C。
// 跑法：node ios/tools/check-hardcoded.mjs
// 真的只用一次的數值，在那一行寫 `// domy-ignore: 原因`。
// 畫面裡也不准只給首爾：Screens、Sheets、Components 用到 hasPack、cityHasPack、placesOf、SEOUL_CITY 的那一行，
// 要寫 `// city-ok: 原因`（只有「有資料就多顯示」、換字才算，擋掉別的城市的功能不算）。
// 不檢查的檔：代號檔、主題色、角色的向量圖、牌面的場景圖（座標和顏色是內容，不是介面）。
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', 'Radish');
const SKIP = new Set(['DomyTokens.swift', 'Theme.swift', 'RadishBuddy.swift', 'RadishShape.swift', 'PullMoment.swift', 'SceneArt.swift']);
// 整包從別款 App 搬來、幾款共用同一份的資料夾：顏色字型由外面傳進去，裡面的檔不改，所以不檢查。
// 支援對話（SupportChat/）的線寬、全螢幕看圖的黑底、圖示字級是那一包自己的，數值見 SupportChatConfig.swift 的 SupportChatMetric
const SKIP_DIRS = new Set(['SupportChat']);

const RULES = [
  [/0x[0-9A-Fa-f]{6}\b/, '色碼'],
  [/Color\(\s*(red|hue|white)\s*:/, '色碼'],
  [/\bColor\.(red|orange|yellow|green|blue|purple|pink|gray|black|white|brown|cyan|mint|teal|indigo)\b/, '系統色（改用 C）'],
  [/\.system\(\s*size\s*:/, '字級（改用 T.TypeScale）'],
  [/\.font\(\s*\.(largeTitle|title|title2|title3|headline|body|callout|subheadline|footnote|caption|caption2)\b/, '字級（改用 T.TypeScale 或 DomyText）'],
  [/cornerRadius\s*:\s*\d/, '圓角（改用 T.Radius）'],
  [/spacing\s*:\s*[1-9]\d*(\.\d+)?\s*[,)]/, '間距（改用 T.Space）'],
  [/\.padding\(\s*(\.\w+\s*,\s*)?[1-9]\d*(\.\d+)?\s*\)/, '間距（改用 T.Space）'],
  [/\.frame\([^)]*\b(width|height|minWidth|minHeight|maxWidth|maxHeight)\s*:\s*[1-9]\d*(\.\d+)?\s*[,)]/, '尺寸（改用 T.Size）'],
  [/lineWidth\s*:\s*\d/, '線寬（改用 T.Size.hairline）'],
  [/\.(easeInOut|easeOut|easeIn|linear)\s*\(/, '動畫曲線（改用 Motion 的代號，見 Kit/Motion.swift）'],
];

const CITY_DIRS = new Set(['Screens', 'Sheets', 'Components']);
const CITY_RULE = /\b(hasPack|cityHasPack|placesOf|SEOUL_CITY)\b/;
const CITY_OK = /\/\/ city-ok: *\S/;

function walk(dir) {
  const out = [];
  for (const name of readdirSync(dir)) {
    const full = join(dir, name);
    if (statSync(full).isDirectory()) {
      if (!SKIP_DIRS.has(name)) out.push(...walk(full));
    }
    else if (name.endsWith('.swift') && !SKIP.has(name)) out.push(full);
  }
  return out;
}

const hits = [];
const cityHits = [];
for (const file of walk(root)) {
  const lines = readFileSync(file, 'utf8').split('\n');
  const onScreen = CITY_DIRS.has(relative(root, file).split(/[\\/]/)[0]);
  lines.forEach((line, i) => {
    const code = line.replace(/\/\/.*$/, '');
    if (onScreen && CITY_RULE.test(code) && !CITY_OK.test(line)) {
      cityHits.push(`${relative(join(root, '..'), file)}:${i + 1} ${line.trim()}`);
    }
    if (line.includes('domy-ignore')) return;
    for (const [re, what] of RULES) {
      if (re.test(code)) hits.push(`${relative(join(root, '..'), file)}:${i + 1} ${what}：${line.trim()}`);
    }
  });
}

if (hits.length) {
  console.error(`[check-hardcoded] 有 ${hits.length} 處寫死的數值：`);
  for (const h of hits) console.error('  ' + h);
}
if (cityHits.length) {
  console.error(`[check-hardcoded] 有 ${cityHits.length} 處看城市有沒有資料，沒寫為什麼（// city-ok: 原因）：`);
  for (const h of cityHits) console.error('  ' + h);
}
if (hits.length || cityHits.length) process.exit(1);
console.log('[check-hardcoded] 沒有寫死的數值，也沒有沒寫原因的城市判斷');
