import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { anthropicCaller } from '../src/model';
import { PRICES, cost } from '../src/money';
import { CASES, grade, type Stop } from './cases';

// 會花錢：npm run eval -- claude-haiku-5-5 claude-sonnet-5-6
// 金鑰從環境變數 ANTHROPIC_API_KEY 讀。改對 18 句以上就用便宜的那個
const PASS = 18;
const here = (name: string) => fileURLToPath(import.meta.resolve(`./${name}`));
const key = process.env.ANTHROPIC_API_KEY;
const models = process.argv.slice(2);
if (!key || !models.length || models.some((m) => !PRICES[m])) {
  console.error(`要設 ANTHROPIC_API_KEY，後面接模型：${Object.keys(PRICES).join('、')}`);
  process.exit(1);
}
const data = JSON.parse(readFileSync(here('prompt.json'), 'utf8')) as { mark: string; prompt: string; stops: Stop[] };
mkdirSync(here('out'), { recursive: true });

for (const model of models) {
  const ask = anthropicCaller(key, model);
  const rows = await Promise.all(
    CASES.map(async (c) => {
      const say = c.say(data.stops);
      const t = Date.now();
      try {
        const r = await ask(data.prompt.replace(data.mark, () => say), []);
        return { say, ok: r.stop === 'end_turn' && grade(c, r.text, data.stops), ms: Date.now() - t, usage: r.usage, text: r.text };
      } catch (e) {
        return { say, ok: false, ms: Date.now() - t, usage: { input: 0, output: 0 }, text: `沒回：${(e as Error).message}` };
      }
    }),
  );
  const right = rows.filter((r) => r.ok).length;
  const usd = rows.reduce((s, r) => s + cost(PRICES[model], r.usage), 0) / 1e9;
  const slow = rows.map((r) => r.ms).sort((a, b) => a - b);
  console.log(`\n${model}：${right}／${rows.length}（要 ${PASS}），共 US$${usd.toFixed(4)}，每 100 句約 US$${((usd / rows.length) * 100).toFixed(3)}，中位數 ${(slow[10] / 1000).toFixed(1)} 秒`);
  for (const r of rows.filter((x) => !x.ok)) console.log(`  錯：${r.say}\n      ${r.text.replace(/\s+/g, ' ').slice(0, 300)}`);
  writeFileSync(here(`out/${model}.json`), JSON.stringify(rows, null, 2));
}
