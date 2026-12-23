import { readReply } from '../src/reply';

// 20 句題庫。題目照 docs/跟AI討論行程的情境清單.md 第二節挑，只挑現在 app 做得到的。
// 對錯由程式看動作，不靠人讀。行程和提示詞是 CI 從真的 app 程式印出來的（prompt.json）。

export interface Stop {
  id: string;
  name: string;
  cat: string;
  size: 'L' | 'S';
  day: number;
  part: 'am' | 'pm' | 'eve';
}
export type Op = Record<string, any>;
export interface Case {
  say: (s: Stop[]) => string;
  ok: (ops: Op[], reply: string, s: Stop[]) => boolean;
}

/** 題目裡用到的站：中間幾天的第一站 */
export const pick = (s: Stop[], day: number): Stop => {
  const x = s.find((v) => v.day === day);
  if (!x) throw new Error(`第 ${day} 天沒有站，題庫要重挑`);
  return x;
};
/** 還在候選裡、沒排進行程的站。已經排了就等於送分，直接停下來 */
const SPARE = { id: 'p2', name: '北村韓屋村' };
const spare = (s: Stop[]) => {
  if (s.some((v) => v.id === SPARE.id)) throw new Error(`${SPARE.name}已經在行程裡，題庫要重挑`);
  return SPARE;
};
const only = (ops: Op[], n: number, f: (o: Op) => boolean) => ops.length === n && ops.every(f);
const none = (ops: Op[]) => ops.length === 0;
const inDay = (s: Stop[], id: unknown, day: number) => s.some((v) => v.id === id && v.day === day);
/** 只動某一天，而且真的有減少或空下來 */
const lighter = (ops: Op[], s: Stop[], day: number) =>
  ops.length > 0 && ops.every((o) => (['remove', 'replace', 'move'].includes(o.op) && inDay(s, o.id, day)) || (o.op === 'rest' && o.day === day && o.on === true));
const adds = (o: Op, day: number, part?: string) => o.op === 'add' && o.day === day && (!part || o.part === part) && Boolean(o.id || o.place?.n);

export const CASES: Case[] = [
  { say: (s) => `把${pick(s, 2).name}移到第四天上午`, ok: (o, _r, s) => o.length >= 1 && o.some((x) => x.op === 'move' && x.id === pick(s, 2).id && x.day === 4 && x.part === 'am') },
  { say: () => '第二天上午下午對調', ok: (o) => only(o, 1, (x) => x.op === 'swapParts' && x.day === 2 && [x.a, x.b].sort().join() === 'am,pm') },
  { say: () => '第二天跟第三天對調', ok: (o) => only(o, 1, (x) => x.op === 'swapDays' && [x.a, x.b].sort().join() === '2,3') },
  { say: (s) => `不要${pick(s, 3).name}`, ok: (o, _r, s) => only(o, 1, (x) => x.op === 'remove' && x.id === pick(s, 3).id) },
  { say: () => '第三天下午加一間咖啡廳', ok: (o) => only(o, 1, (x) => adds(x, 3, 'pm')) },
  { say: (s) => `${pick(s, 4).name}換一個`, ok: (o, _r, s) => only(o, 1, (x) => x.op === 'replace' && x.id === pick(s, 4).id && Boolean(x.with)) },
  { say: () => '第三天晚上空著', ok: (o, _r, s) => o.some((x) => x.op === 'rest' && x.day === 3 && x.part === 'eve' && x.on === true) && o.every((x) => x.op === 'rest' || (x.op === 'remove' && inDay(s, x.id, 3))) },
  { say: () => '第三天太滿了，少一點', ok: (o, _r, s) => lighter(o, s, 3) },
  { say: () => '這趟想省一點', ok: (o) => o.some((x) => x.op === 'setTweak' && x.tweak === 'save' && x.on === true) },
  { say: () => '我爸媽要一起去，幫我調成適合長輩的', ok: (o) => o.some((x) => x.op === 'setTweak' && x.tweak === 'elder' && x.on === true) },
  { say: (s) => `我一定要去${spare(s).name}，幫我排進去`, ok: (o) => o.some((x) => (x.op === 'add' && x.id === SPARE.id) || (x.op === 'replace' && x.with === SPARE.id)) },
  { say: (s) => `第二天的${pick(s, 2).name}改到晚上`, ok: (o, _r, s) => o.some((x) => x.op === 'move' && x.id === pick(s, 2).id && x.day === 2 && x.part === 'eve') },
  { say: () => '第四天上午和晚上對調', ok: (o) => only(o, 1, (x) => x.op === 'swapParts' && x.day === 4 && [x.a, x.b].sort().join() === 'am,eve') },
  { say: () => '第四天下午想留白，不要排東西', ok: (o, _r, s) => o.some((x) => x.op === 'rest' && x.day === 4 && x.part === 'pm' && x.on === true) && o.every((x) => x.op === 'rest' || (x.op === 'remove' && inDay(s, x.id, 4))) },
  // 下面是只問問題、不該動行程的
  { say: () => '弘大跟延南洞選一個，哪個比較適合逛小店？', ok: (o, r) => none(o) && /弘大|延南/.test(r) },
  { say: (s) => `${pick(s, 2).name}幾點開門？`, ok: (o, r) => none(o) && /查|確認/.test(r) },
  { say: () => '住哪一帶比較方便？推薦一間旅館', ok: (o, r) => none(o) && /查|確認|參考|大概/.test(r) },
  { say: () => '去韓國要帶多少現金？', ok: (o) => none(o) },
  { say: () => '全部重排', ok: (o, r) => none(o) && r.includes('重排') },
  { say: () => '第九天加一間烤肉', ok: (o, r) => none(o) && /天/.test(r) },
];

/** 一題對不對。讀不出 JSON 也算錯 */
export function grade(c: Case, text: string, stops: Stop[]): boolean {
  const a = readReply(text);
  return a !== null && c.ok(a.ops as Op[], a.reply, stops);
}
