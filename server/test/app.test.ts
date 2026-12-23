import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { DAILY_TRIES, FREE_SAYS, createApp } from '../src/app';
import { NotBilled, type ModelResult } from '../src/model';
import { MAX_PROMPT, PRICES, usdToNano, worst } from '../src/money';
import { readReply } from '../src/reply';
import { D1Storage, MemoryStorage, type Storage } from '../src/storage';
import { AAGUID_PROD, FakeApple } from './fakeApple';

const APP = 'ABCDE12345.org.domyweb.radish';
const apple = new FakeApple();
const haiku = PRICES['claude-haiku-5-5'];
const PHONE = '11111111-2222-3333-4444-555555555555';
const good: ModelResult = { text: '{"reply":"好，換好了。","ops":[]}', stop: 'end_turn', usage: { input: 5000, output: 400 } };

/** 用 Node 內建的 SQLite 頂 D1，真的跑一次那些 SQL */
function sqlite(): Storage {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  const prepare = (sql: string, args: any[] = []): any => ({
    bind: (...a: any[]) => prepare(sql, a),
    run: async () => ({ meta: { changes: Number(db.prepare(sql).run(...args).changes) } }),
    first: async () => db.prepare(sql).get(...args) ?? null,
  });
  return new D1Storage({ prepare, batch: async (l: any[]) => Promise.all(l.map((s) => s.run())) } as any);
}

function setup(make: () => Storage, usd = 10) {
  const storage = make();
  const clock = { now: new Date('2026-12-23T06:00:00Z') };
  const model = { next: [] as (ModelResult | Error)[], calls: 0 };
  const logs: unknown[] = [];
  const app = createApp({
    storage,
    caller: async () => {
      model.calls++;
      const r = model.next.shift() ?? good;
      if (r instanceof Error) throw r;
      return r;
    },
    config: { appId: APP, allowEnvs: ['production'], price: haiku, monthlyCap: usdToNano(usd), rootPem: apple.rootPem },
    now: () => clock.now,
    log: (e) => logs.push(e),
  });
  const post = (path: string, body: string, headers: Record<string, string> = {}) => app(new Request(`https://x${path}`, { method: 'POST', body, headers }));
  const register = async () => {
    const d = apple.device(APP, { aaguid: AAGUID_PROD });
    const c = ((await (await post('/v1/attest/challenge', '{}')).json()) as any).challenge;
    const body = JSON.stringify({ keyId: d.keyId, attestation: d.attest(c), challenge: c });
    expect((await post('/v1/attest/register', body)).status).toBe(200);
    const pack = (n: number, over: object = {}) =>
      JSON.stringify({ ts: clock.now.getTime() / 1000, device: PHONE, say: n.toString(16).padStart(64, '0'), prompt: '第三天太滿了', ...over });
    const send = async (n: number, over: object = {}) => {
      const b = pack(n, over);
      const r = await post('/v1/ask', b, { 'x-radish-key': d.keyId, 'x-radish-assertion': d.assert(new TextEncoder().encode(b)) });
      return { status: r.status, body: (await r.json()) as any };
    };
    return { d, pack, send };
  };
  return { storage, clock, model, logs, post, register };
}

describe.each([
  ['記憶體', () => new MemoryStorage() as Storage],
  ['SQLite', sqlite],
])('後端（%s）', (_name, make) => {
  it('問一句：回答、動作、剩幾句都有', async () => {
    const s = setup(make);
    const { send } = await s.register();
    expect(await send(1)).toEqual({ status: 200, body: { ok: true, reply: '好，換好了。', ops: [], left: 19 } });
  });

  it('沒簽章、沒註冊、簽章對不上內容、重放，都不會問 AI', async () => {
    const s = setup(make);
    const { d, pack } = await s.register();
    const b = pack(1);
    const sig = d.assert(new TextEncoder().encode(b));
    expect((await s.post('/v1/ask', b)).status).toBe(401);
    const stranger = apple.device(APP, { aaguid: AAGUID_PROD });
    const r = await s.post('/v1/ask', b, { 'x-radish-key': stranger.keyId, 'x-radish-assertion': sig });
    expect(((await r.json()) as any).error).toBe('not_registered');
    expect((await s.post('/v1/ask', pack(2), { 'x-radish-key': d.keyId, 'x-radish-assertion': sig })).status).toBe(401);
    expect(s.model.calls).toBe(0);
    expect((await s.post('/v1/ask', b, { 'x-radish-key': d.keyId, 'x-radish-assertion': sig })).status).toBe(200);
    expect((await s.post('/v1/ask', b, { 'x-radish-key': d.keyId, 'x-radish-assertion': sig })).status).toBe(401);
    expect(s.model.calls).toBe(1);
  });

  it('20 句用完就停。重裝（換一把 key、同一個代號）不會重新算', async () => {
    const s = setup(make);
    const a = await s.register();
    for (let i = 1; i <= FREE_SAYS; i++) expect((await a.send(i)).status).toBe(200);
    expect(await a.send(99)).toEqual({ status: 402, body: { ok: false, error: 'quota', left: 0 } });
    const again = await s.register();
    expect((await again.send(100)).status).toBe(402);
    expect((await again.send(101, { device: PHONE.replace('1', '9') })).status).toBe(200);
    expect(s.model.calls).toBe(FREE_SAYS + 1);
  });

  it('沒回好不算一句：掛掉、逾時、拒答、斷在一半、看不懂', async () => {
    const s = setup(make);
    const { send } = await s.register();
    const bad = (text: string, stop: string): ModelResult => ({ ...good, text, stop });
    s.model.next = [new NotBilled('HTTP 529'), new Error('timeout'), bad('', 'refusal'), bad('{"reply":"好', 'max_tokens'), bad('我不會寫 JSON', 'end_turn')];
    const got = [];
    for (let i = 1; i <= 5; i++) got.push((await send(i)).body.error);
    expect(got).toEqual(['ai_down', 'ai_down', 'refused', 'cut_off', 'bad_output']);
    expect((await send(1)).body.left).toBe(19);
  });

  it('同一句斷線重送不再算，送太多次才再算', async () => {
    const s = setup(make);
    const { send } = await s.register();
    const left = [];
    for (let i = 0; i < 4; i++) left.push((await send(7)).body.left);
    expect(left).toEqual([19, 19, 19, 18]);
  });

  it('句數用完之後，剛剛沒收到的那句還是可以重送', async () => {
    const s = setup(make);
    const { send } = await s.register();
    for (let i = 1; i <= FREE_SAYS; i++) await send(i);
    expect((await send(FREE_SAYS)).status).toBe(200);
  });

  it('花到每月上限就停，不扣句數；下個月一號（台灣時間）再開', async () => {
    const one = worst(haiku, new TextEncoder().encode('第三天太滿了').length, 0);
    const s = setup(make, (one * 1.05) / 1e9);
    const { send } = await s.register();
    expect((await send(1)).status).toBe(200); // 實際花 700,000 nano，剩的不夠再扣一句最貴的
    expect((await send(2)).body.error).toBe('budget');
    s.clock.now = new Date('2026-12-31T15:59:00Z');
    expect((await send(2)).body.error).toBe('budget');
    s.clock.now = new Date('2026-12-31T16:01:00Z');
    expect((await send(2)).body.left).toBe(18);
  });

  it('同時來很多句也不會一起超過上限', async () => {
    const one = worst(haiku, 1, 0);
    const store = make();
    const got = await Promise.all(Array.from({ length: 10 }, () => store.reserve('2026-12', one, one * 3)));
    expect(got.filter(Boolean).length).toBe(3);
  });

  it('逾時的當成有收錢，回錯誤碼的退回去', async () => {
    const one = worst(haiku, new TextEncoder().encode('第三天太滿了').length, 0);
    const s = setup(make, (one * 1.5) / 1e9);
    const { send } = await s.register();
    s.model.next = [new NotBilled('HTTP 500'), new Error('timeout')];
    expect((await send(1)).body.error).toBe('ai_down');
    expect((await send(1)).body.error).toBe('ai_down');
    expect((await send(1)).body.error).toBe('budget');
  });

  it('一天試太多次就擋，沒回好的也算', async () => {
    const s = setup(make);
    const { send } = await s.register();
    s.model.next = Array.from({ length: DAILY_TRIES }, () => new NotBilled('HTTP 500'));
    for (let i = 0; i < DAILY_TRIES; i++) await send(i);
    expect((await send(1)).status).toBe(429);
    expect(s.model.calls).toBe(DAILY_TRIES);
  });

  it('格式不對、太長、時間差太多，都不會問 AI', async () => {
    const s = setup(make);
    const { send } = await s.register();
    expect((await send(1, { ts: 1 })).body.error).toBe('clock');
    expect((await send(1, { device: 'x' })).status).toBe(400);
    expect((await send(1, { say: '景福宮' })).status).toBe(400);
    expect((await send(1, { images: ['a', 'b', 'c', 'd', 'e'] })).status).toBe(400);
    expect((await send(1, { prompt: '字'.repeat(MAX_PROMPT / 3 + 1) })).status).toBe(413);
    expect(s.model.calls).toBe(0);
  });

  it('註冊過的再註冊一次，計數器不歸零', async () => {
    const s = setup(make);
    const { d, send } = await s.register();
    await send(1);
    const c = ((await (await s.post('/v1/attest/challenge', '{}')).json()) as any).challenge;
    await s.post('/v1/attest/register', JSON.stringify({ keyId: d.keyId, attestation: d.attest(c), challenge: c }));
    expect((await s.storage.getKey(d.keyId))!.counter).toBe(1);
  });

  it('紀錄檔裡沒有使用者打的字、AI 的回答、手機代號', async () => {
    const s = setup(make);
    const { send } = await s.register();
    await send(1);
    const text = JSON.stringify(s.logs);
    for (const w of ['第三天', '換好了', PHONE]) expect(text).not.toContain(w);
  });
});

it('讀回答：前後有多的字也讀得到，沒有 reply 不算', () => {
  expect(readReply('```json\n{"reply":" 好 ","ops":[{"op":"rest"}]}\n```')).toEqual({ reply: '好', ops: [{ op: 'rest' }] });
  expect(readReply('{"ops":[]}')).toBeNull();
  expect(readReply('{"reply":"好","ops":"x"}')).toBeNull();
});
