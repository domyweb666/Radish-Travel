import { DatabaseSync, type StatementSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { DAILY_TRIES, createApp } from '../src/app';
import { makeChallenge, readChallenge } from '../src/challenge';
import worker from '../src/index';
import { ipKey } from '../src/ip';
import { NotBilled, anthropicCaller, type ModelResult } from '../src/model';
import { MAX_PROMPT, PRICES, usdToNano, worst } from '../src/money';
import { readReply } from '../src/reply';
import { D1Storage, FREE_SAYS, HOLD_MS } from '../src/storage';
import { AAGUID_PROD, FakeApple } from './fakeApple';

const APP = 'ABCDE12345.org.domyweb.radish';
const apple = new FakeApple();
const haiku = PRICES['claude-haiku-5-5'];
const PHONE = '11111111-2222-3333-4444-555555555555';
const OTHER = '99999999-2222-3333-4444-555555555555';
const good: ModelResult = { text: '{"reply":"好，換好了。","ops":[]}', stop: 'end_turn', usage: { input: 5000, output: 400 } };

const DAY = 24 * 3600 * 1000;
const read = (name: string) => readFileSync(new URL(`../${name}`, import.meta.url), 'utf8');

/** 用 Node 內建的 SQLite 頂 D1，真的跑一次那些 SQL。gap 在每次查詢前後讓一下，測交錯用 */
function sqlite(gap: () => Promise<void> = async () => {}) {
  const db = new DatabaseSync(':memory:');
  db.exec(read('schema.sql'));
  const seen = new Map<string, StatementSync>();
  const changes = db.prepare('SELECT changes() AS c');
  const d1 = { broken: false };
  const exec = (sql: string, args: any[]) => {
    if (d1.broken) throw new Error('D1_ERROR');
    // 編過的留著用，每次重編會慢很多
    if (!seen.has(sql)) seen.set(sql, db.prepare(sql));
    const results = seen.get(sql)!.all(...args);
    return { results, meta: { changes: Number(changes.get()!.c) } };
  };
  const between = async <T>(f: () => T): Promise<T> => {
    await gap();
    const r = f();
    await gap();
    return r;
  };
  const prepare = (sql: string, args: any[] = []): any => ({
    now: () => exec(sql, args),
    bind: (...a: any[]) => prepare(sql, a),
    run: () => between(() => exec(sql, args)),
    first: () => between(() => exec(sql, args).results[0] ?? null),
  });
  // 跟 D1 一樣，整批是一個交易
  const batch = (list: any[]) =>
    between(() => {
      db.exec('BEGIN');
      try {
        const r = list.map((x) => x.now());
        db.exec('COMMIT');
        return r;
      } catch (e) {
        db.exec('ROLLBACK');
        throw e;
      }
    });
  const binding = { prepare, batch } as unknown as D1Database;
  return { db, d1, seen, binding, storage: new D1Storage(binding) };
}

function setup(usd = 10) {
  const { db, d1, seen, storage } = sqlite();
  const clock = { now: new Date('2026-12-23T06:00:00Z') };
  const model = { next: [] as (ModelResult | Error | Promise<ModelResult>)[], calls: 0 };
  const limiter = { keys: [] as string[], ok: true };
  const logs: unknown[] = [];
  const app = createApp({
    storage,
    caller: async () => {
      model.calls++;
      const r = model.next.shift() ?? good;
      if (r instanceof Error) throw r;
      return r;
    },
    config: { appId: APP, allowEnvs: ['production'], price: haiku, monthlyCap: usdToNano(usd), secret: 'sk-test', rootPem: apple.rootPem },
    allow: async (key) => {
      limiter.keys.push(key);
      return limiter.ok;
    },
    now: () => clock.now,
    log: (e) => logs.push(e),
  });
  const post = (path: string, body: string, headers: Record<string, string> = {}) => app(new Request(`https://x${path}`, { method: 'POST', body, headers }));
  const challenge = async (): Promise<string> => ((await (await post('/v1/attest/challenge', '{}')).json()) as any).challenge;
  const signUp = (d: ReturnType<typeof apple.device>, c: string) =>
    post('/v1/attest/register', JSON.stringify({ keyId: d.keyId, attestation: d.attest(c), challenge: c }));
  const register = async () => {
    const d = apple.device(APP, { aaguid: AAGUID_PROD });
    expect((await signUp(d, await challenge())).status).toBe(200);
    const pack = (n: number, over: object = {}) =>
      JSON.stringify({ ts: clock.now.getTime() / 1000, device: PHONE, say: n.toString(16).padStart(64, '0'), prompt: '第三天太滿了', ...over });
    const send = async (n: number, over: object = {}) => {
      const b = pack(n, over);
      const r = await post('/v1/ask', b, { 'x-radish-key': d.keyId, 'x-radish-assertion': d.assert(new TextEncoder().encode(b)) });
      return { status: r.status, body: (await r.json()) as any };
    };
    return { d, pack, send };
  };
  return { db, d1, seen, storage, clock, model, limiter, logs, post, challenge, signUp, register };
}

/** 讓測試決定 AI 什麼時候回 */
function later() {
  let ok!: (r: ModelResult) => void;
  let bad!: (e: Error) => void;
  const wait = new Promise<ModelResult>((a, b) => ((ok = a), (bad = b)));
  return { wait, ok: () => ok(good), bad: () => bad(new NotBilled('HTTP 529')) };
}

afterEach(() => vi.unstubAllGlobals());

describe('後端', () => {
  it('問一句：回答、動作、剩幾句都有', async () => {
    const s = setup();
    const { send } = await s.register();
    expect(await send(1)).toEqual({ status: 200, body: { ok: true, reply: '好，換好了。', ops: [], left: 19 } });
  });

  it('沒簽章、沒註冊、簽章對不上內容、重放，都不會問 AI', async () => {
    const s = setup();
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
    const s = setup();
    const a = await s.register();
    for (let i = 1; i <= FREE_SAYS; i++) expect((await a.send(i)).status).toBe(200);
    expect(await a.send(99)).toEqual({ status: 402, body: { ok: false, error: 'quota', left: 0 } });
    const again = await s.register();
    expect((await again.send(100)).status).toBe(402);
    expect((await (await s.register()).send(101, { device: OTHER })).status).toBe(200);
    expect(s.model.calls).toBe(FREE_SAYS + 1);
  });

  it('沒回好不算一句：掛掉、逾時、拒答、斷在一半、看不懂', async () => {
    const s = setup();
    const { send } = await s.register();
    const bad = (text: string, stop: string): ModelResult => ({ ...good, text, stop });
    s.model.next = [new NotBilled('HTTP 529'), new Error('timeout'), bad('', 'refusal'), bad('{"reply":"好', 'max_tokens'), bad('我不會寫 JSON', 'end_turn')];
    const got = [];
    for (let i = 1; i <= 5; i++) got.push((await send(i)).body.error);
    expect(got).toEqual(['ai_down', 'ai_down', 'refused', 'cut_off', 'bad_output']);
    expect((await send(1)).body.left).toBe(19);
  });

  it('同一句斷線重送不再算，送太多次才再算', async () => {
    const s = setup();
    const { send } = await s.register();
    const left = [];
    for (let i = 0; i < 4; i++) left.push((await send(7)).body.left);
    expect(left).toEqual([19, 19, 19, 18]);
  });

  it('句數用完之後，剛剛沒收到的那句還是可以重送', async () => {
    const s = setup();
    const { send } = await s.register();
    for (let i = 1; i <= FREE_SAYS; i++) await send(i);
    expect((await send(FREE_SAYS)).status).toBe(200);
  });

  it('花到每月上限就停，不扣句數；下個月一號（台灣時間）再開', async () => {
    const one = worst(haiku, new TextEncoder().encode('第三天太滿了').length, 0);
    const s = setup((one * 1.05) / 1e9);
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
    const store = sqlite().storage;
    const got = await Promise.all(Array.from({ length: 10 }, () => store.reserve('2026-12', one, one * 3)));
    expect(got.filter(Boolean).length).toBe(3);
  });

  it('逾時的當成有收錢，回錯誤碼的退回去', async () => {
    const one = worst(haiku, new TextEncoder().encode('第三天太滿了').length, 0);
    const s = setup((one * 1.5) / 1e9);
    const { send } = await s.register();
    s.model.next = [new NotBilled('HTTP 529'), new Error('timeout')];
    expect((await send(1)).body.error).toBe('ai_down');
    expect((await send(1)).body.error).toBe('ai_down');
    expect((await send(1)).body.error).toBe('budget');
  });

  it('一天試太多次就擋，沒回好的也算', async () => {
    const s = setup();
    const { send } = await s.register();
    s.model.next = [new NotBilled('HTTP 529'), new NotBilled('HTTP 529')];
    await send(1);
    s.db.exec(`UPDATE tries SET count = ${DAILY_TRIES - 1}`);
    expect((await send(1)).body.error).toBe('ai_down');
    expect(await send(1)).toEqual({ status: 429, body: { ok: false, error: 'too_many' } });
    expect(s.model.calls).toBe(2);
  });

  it('格式不對、太長、時間差太多，都不會問 AI', async () => {
    const s = setup();
    const { send } = await s.register();
    expect((await send(1, { ts: 1 })).body.error).toBe('clock');
    expect((await send(1, { device: 'x' })).status).toBe(400);
    expect((await send(1, { say: '景福宮' })).status).toBe(400);
    expect((await send(1, { images: Array(7).fill('a') })).status).toBe(400);
    expect((await send(1, { prompt: '字'.repeat(MAX_PROMPT / 3 + 1) })).status).toBe(413);
    expect(s.model.calls).toBe(0);
  });

  it('註冊過的再註冊一次，計數器不歸零', async () => {
    const s = setup();
    const { d, send } = await s.register();
    await send(1);
    expect((await s.signUp(d, await s.challenge())).status).toBe(200);
    expect((await s.storage.getKey(d.keyId))!.counter).toBe(1);
  });

  it('紀錄檔裡沒有使用者打的字、AI 的回答、手機代號', async () => {
    const s = setup();
    const { send } = await s.register();
    await send(1);
    const text = JSON.stringify(s.logs);
    for (const w of ['第三天', '換好了', PHONE]) expect(text).not.toContain(w);
  });

  it('金鑰綁第一次用的手機代號，換代號就擋，換大小寫不算換', async () => {
    const s = setup();
    const { send } = await s.register();
    expect((await send(1)).status).toBe(200);
    expect(await send(2, { device: OTHER })).toEqual({ status: 401, body: { ok: false, error: 'attest_failed' } });
    expect((await send(3, { device: PHONE.toUpperCase() })).status).toBe(200);
    expect(s.model.calls).toBe(2);
  });

  it('每日次數也跟著金鑰算，亂換代號一樣會用完', async () => {
    const s = setup();
    const { send } = await s.register();
    await send(1);
    await send(1, { device: OTHER });
    // 金鑰這時 2 次、代號 1 次，一起往上推，省得真的送一百次
    s.db.exec(`UPDATE tries SET count = count + ${DAILY_TRIES - 3}`);
    expect((await send(1, { device: OTHER })).body.error).toBe('attest_failed');
    expect((await send(2)).body.error).toBe('too_many');
  });

  it('挑戰只能註冊一把金鑰；同一把重送沒關係', async () => {
    const s = setup();
    const c = await s.challenge();
    const [a, b] = [0, 1].map(() => apple.device(APP, { aaguid: AAGUID_PROD }));
    // 驗證沒過不算用掉
    expect((await s.post('/v1/attest/register', JSON.stringify({ keyId: a.keyId, attestation: b.attest(c), challenge: c }))).status).toBe(401);
    expect((await Promise.all([s.signUp(a, c), s.signUp(a, c)])).map((r) => r.status)).toEqual([200, 200]);
    expect((await s.signUp(b, c)).status).toBe(401);
    expect(await s.storage.getKey(b.keyId)).toBeNull();
  });

  it('發挑戰不寫資料庫，過期或別人發的不收', async () => {
    const s = setup();
    s.d1.broken = true;
    const c = await s.challenge();
    s.d1.broken = false;
    const d = apple.device(APP, { aaguid: AAGUID_PROD });
    expect((await s.signUp(d, await makeChallenge('sk-other', s.clock.now.getTime()))).status).toBe(401);
    s.clock.now = new Date(s.clock.now.getTime() + 5 * 60 * 1000);
    expect((await s.signUp(d, c)).status).toBe(401);
  });

  it('送太快三條路都擋，回 429 busy，而且不碰資料庫', async () => {
    const s = setup();
    s.limiter.ok = false;
    s.d1.broken = true;
    for (const path of ['/v1/attest/challenge', '/v1/attest/register', '/v1/ask']) {
      const r = await s.post(path, '{}', { 'cf-connecting-ip': '203.0.113.9' });
      expect([r.status, await r.json()]).toEqual([429, { ok: false, error: 'busy' }]);
    }
    expect(s.limiter.keys).toEqual(['/v1/attest/challenge 203.0.113.9', '/v1/attest/register 203.0.113.9', '/v1/ask 203.0.113.9']);
  });

  it('資料庫裡沒有 IP、使用者打的字、AI 的回答', async () => {
    const s = setup();
    const { d, pack } = await s.register();
    const b = pack(1);
    const ip = { 'cf-connecting-ip': '203.0.113.9' };
    await s.post('/v1/attest/challenge', '{}', ip);
    expect((await s.post('/v1/ask', b, { ...ip, 'x-radish-key': d.keyId, 'x-radish-assertion': d.assert(new TextEncoder().encode(b)) })).status).toBe(200);
    const tables = s.db.prepare("SELECT name FROM sqlite_master WHERE type = 'table'").all() as { name: string }[];
    const all = JSON.stringify(tables.map((t) => s.db.prepare(`SELECT * FROM ${t.name}`).all()));
    expect(all).toContain(PHONE);
    for (const w of ['203.0.113', '第三天', '換好了']) expect(all).not.toContain(w);
  });

  it('資料庫出錯回 503，不回 401；簽章是亂碼才回 401', async () => {
    const s = setup();
    const { d, send, pack } = await s.register();
    const sent = { status: 503, body: { ok: false, error: 'ai_down' } };
    s.d1.broken = true;
    expect(await send(1)).toEqual(sent);
    const fresh = apple.device(APP, { aaguid: AAGUID_PROD });
    expect((await s.signUp(fresh, await s.challenge())).status).toBe(503);
    s.d1.broken = false;
    // 驗證都過了，寫進去那一下才壞
    for (const write of ['bumpCounter', 'register'] as const) {
      const spy = vi.spyOn(s.storage, write).mockRejectedValueOnce(new Error('D1_ERROR'));
      if (write === 'bumpCounter') expect(await send(1)).toEqual(sent);
      else expect((await s.signUp(fresh, await s.challenge())).status).toBe(503);
      expect(spy).toHaveBeenCalledOnce();
      spy.mockRestore();
    }
    expect((await s.post('/v1/ask', pack(1), { 'x-radish-key': d.keyId, 'x-radish-assertion': '!!' })).status).toBe(401);
    expect((await send(1)).status).toBe(200);
  });

  it.each([
    ['先送的先好', 0, 'ok', 'ok', 19],
    ['後送的先好', 1, 'ok', 'ok', 19],
    ['先送的失敗、後送的成功', 0, 'bad', 'ok', 19],
    ['後送的先成功、先送的失敗', 1, 'bad', 'ok', 19],
    ['先送的成功、後送的失敗', 0, 'ok', 'bad', 19],
    ['兩個都失敗', 0, 'bad', 'bad', 20],
  ] as const)('還沒回就重送：%s', async (_name, first, a, b, left) => {
    const s = setup();
    const { send } = await s.register();
    const reply = [later(), later()];
    s.model.next = reply.map((x) => x.wait);
    const sent = [send(1)];
    await vi.waitFor(() => expect(s.model.calls).toBe(1));
    sent.push(send(1));
    await vi.waitFor(() => expect(s.model.calls).toBe(2));
    for (const i of [first, 1 - first]) {
      reply[i][[a, b][i]]();
      await sent[i];
    }
    expect((await send(2)).body.left).toBe(left - 1);
  });

  it('剩的句子被還沒回的佔住回 409，用完才回 402', async () => {
    const s = setup();
    const { send } = await s.register();
    for (let i = 1; i < FREE_SAYS; i++) await send(i);
    const slow = later();
    s.model.next = [slow.wait];
    const last = send(20);
    await vi.waitFor(() => expect(s.model.calls).toBe(FREE_SAYS));
    expect(await send(21)).toEqual({ status: 409, body: { ok: false, error: 'busy' } });
    slow.ok();
    expect((await last).body.left).toBe(0);
    expect((await send(21)).status).toBe(402);
  });
});

describe('句數', () => {
  const T = Date.UTC(2026, 11, 23);

  it('Worker 半路死掉，佔位五分鐘後放掉', async () => {
    const { storage } = sqlite();
    for (let i = 0; i < FREE_SAYS; i++) expect(await storage.holdSay(`h${i}`, PHONE, `s${i}`, T)).toBe('ok');
    expect(await storage.holdSay('x', PHONE, 'x', T + HOLD_MS - 1)).toBe('busy');
    expect(await storage.holdSay('x', PHONE, 'x', T + HOLD_MS)).toBe('ok');
  });

  it('佔位過期才回好的，也不會記超過 20', async () => {
    const { storage } = sqlite();
    await storage.holdSay('late', PHONE, 'late', T);
    for (let i = 0; i < FREE_SAYS; i++) {
      expect(await storage.holdSay(`h${i}`, PHONE, `s${i}`, T + HOLD_MS)).toBe('ok');
      await storage.countSay(`h${i}`, PHONE, `s${i}`, T + HOLD_MS);
    }
    expect(await storage.countSay('late', PHONE, 'late', T + HOLD_MS)).toBe(FREE_SAYS);
  });

  it('同一句過了 24 小時再問，重新算一句', async () => {
    const { storage } = sqlite();
    const say = async (id: string, now: number) => {
      expect(await storage.holdSay(id, PHONE, 's', now)).toBe('ok');
      return storage.countSay(id, PHONE, 's', now);
    };
    expect(await say('a', T)).toBe(1);
    expect(await say('b', T + DAY - 1)).toBe(1);
    expect(await say('c', T + DAY + HOLD_MS)).toBe(2);
  });

  it('問到一半跨過 24 小時，還是照佔位那時候的算', async () => {
    const { db, storage: st } = sqlite();
    db.prepare('INSERT INTO free VALUES (?, 19)').run(PHONE);
    db.prepare('INSERT INTO says VALUES (?, ?, 1, ?)').run(PHONE, 'old', T + 1000);
    expect(await st.holdSay('again', PHONE, 'old', T)).toBe('ok');
    expect(await st.holdSay('new', PHONE, 'new', T)).toBe('ok');
    expect(await st.countSay('new', PHONE, 'new', T + 2000)).toBe(20);
    await st.countSay('again', PHONE, 'old', T + 2000);
    expect(db.prepare("SELECT done FROM says WHERE say = 'old'").get()!.done).toBe(2);
  });

  it('隨機交錯 100 輪：回好幾次就算幾句，不超過 20，沒有漏放的佔位', async () => {
    // mulberry32，種子固定，壞掉時每次都壞在同一輪
    let seed = 1223;
    const rand = (n: number) => {
      seed = (seed + 0x6d2b79f5) | 0;
      let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) % n;
    };
    const gap = async () => {
      for (let i = rand(6); i > 0; i--) await null;
    };
    const saw = { ok: 0, busy: 0, quota: 0 };
    for (let round = 0; round < 100; round++) {
      const { db, storage } = sqlite(gap);
      const done = new Map<string, number>();
      const kinds = 1 + rand(30);
      const spread = round % 2 ? 60 : 800; // 一半擠在一起，一半拉開，才會真的用完
      const ask = async (i: number) => {
        for (let w = rand(spread); w > 0; w--) await null;
        const say = `s${rand(kinds)}`;
        const got = await storage.holdSay(`h${i}`, PHONE, say, T);
        saw[got]++;
        if (got !== 'ok') return;
        for (let w = rand(40); w > 0; w--) await null;
        if (rand(3) === 0) return storage.dropHold(`h${i}`);
        done.set(say, (done.get(say) ?? 0) + 1);
        expect(await storage.countSay(`h${i}`, PHONE, say, T)).toBeLessThanOrEqual(FREE_SAYS);
      };
      await Promise.all(Array.from({ length: 45 }, (_, i) => ask(i)));
      // 不靠 MIN(20) 蓋住：照回好的次數自己算一遍，本來就不能超過 20
      const want = [...done.values()].reduce((sum, n) => sum + 1 + Math.max(0, n - 3), 0);
      expect(want).toBeLessThanOrEqual(FREE_SAYS);
      expect(db.prepare('SELECT used FROM free').get()?.used ?? 0).toBe(want);
      expect(db.prepare('SELECT COUNT(*) AS n FROM holds').get()!.n).toBe(0);
      db.close();
    }
    expect(Math.min(saw.ok, saw.busy, saw.quota)).toBeGreaterThan(20);
  });
});

describe('挑戰', () => {
  it('只有網址安全的字，改一個字就不收', async () => {
    const c = await makeChallenge('k', 1000);
    expect(c).toMatch(/^[A-Za-z0-9_-]+$/);
    expect(await readChallenge('k', c, 1000)).toBe(1000 + 5 * 60 * 1000);
    const abc = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
    for (const i of [0, 20, 50, c.length - 1]) {
      // 最後一個字只差沒用到的位元，解出來的內容一樣，也不能收
      const other = c.slice(0, i) + abc[abc.indexOf(c[i]) ^ 1] + c.slice(i + 1);
      expect(await readChallenge('k', other, 1000)).toBeNull();
    }
    expect(await readChallenge('k', '景福宮', 1000)).toBeNull();
  });
});

it('限流的鑰匙：IPv4 用整個位址，IPv6 用 /64', () => {
  expect(ipKey('203.0.113.9')).toBe('203.0.113.9');
  expect(ipKey('::ffff:203.0.113.9')).toBe('203.0.113.9');
  expect(ipKey('2001:db8:1:2:aaaa::1')).toBe('2001:db8:1:2');
  expect(ipKey('2001:0DB8:0001:0002:0:0:0:5')).toBe('2001:db8:1:2');
  expect(ipKey('2001:db8::1')).toBe('2001:db8:0:0');
  expect(ipKey('::1')).toBe('0:0:0:0');
});

it.each([
  [400, true],
  [429, true],
  [529, true],
  [500, false],
  [503, false],
  [504, false],
])('Claude 回 %i，可以退錢：%s', async (status, refund) => {
  vi.stubGlobal('fetch', async () => new Response('{"type":"error","error":{"type":"x","message":"x"}}', { status, headers: { 'content-type': 'application/json' } }));
  const e = await anthropicCaller('sk-test', 'claude-haiku-5-5')('x', []).catch((x) => x);
  expect(e).toBeInstanceOf(Error);
  expect(e instanceof NotBilled).toBe(refund);
});

it('排程清掉過期的，沒過期的、句數、金鑰都留著', async () => {
  const { db, binding } = sqlite();
  const now = Date.now();
  for (const [name, t] of [['old', now - 1], ['new', now + 60_000]] as const) {
    db.prepare('INSERT INTO used_challenges VALUES (?, ?, ?)').run(name, 'k', t);
    db.prepare('INSERT INTO tries VALUES (?, 1, ?)').run(name, t);
    db.prepare('INSERT INTO says VALUES (?, ?, 1, ?)').run(PHONE, name, t);
    db.prepare('INSERT INTO holds VALUES (?, ?, ?, ?)').run(name, PHONE, name, t);
  }
  db.prepare('INSERT INTO free VALUES (?, 7)').run(PHONE);
  await worker.scheduled({} as ScheduledController, { DB: binding } as any);
  for (const t of ['used_challenges', 'tries', 'says', 'holds']) expect(db.prepare(`SELECT COUNT(*) AS n FROM ${t}`).get()!.n).toBe(1);
  expect(db.prepare('SELECT used FROM free').get()!.used).toBe(7);
});

it('用到的 SQL 都走索引，沒有整張表掃過去的', async () => {
  const s = setup();
  const { send } = await s.register();
  await send(1);
  s.model.next = [new NotBilled('HTTP 529')];
  await send(2);
  await s.storage.purge(0);
  // 每一句 SQL 都要跑到，漏了就是上面少走一條路
  expect(s.seen.size).toBe(read('src/storage.ts').match(/\.prepare\(/g)!.length + 3 - 1); // 清過期的一行跑四張表；刪佔位有兩處、同一句
  const tables = (s.db.prepare("SELECT name FROM sqlite_master WHERE type = 'table'").all() as { name: string }[]).map((t) => t.name);
  for (const sql of s.seen.keys()) {
    const plan = (s.db.prepare(`EXPLAIN QUERY PLAN ${sql}`).all() as { detail: string }[]).map((r) => r.detail);
    for (const t of tables) expect(plan.filter((d) => d.startsWith(`SCAN ${t}`)), sql).toEqual([]);
  }
});

it('不留請求標頭：wrangler.toml 關掉 invocation_logs', () => {
  expect(read('wrangler.toml')).toMatch(/\[observability\.logs\]\s+enabled = true\s+invocation_logs = false/);
});

it('少了限流就不開門', async () => {
  const env = { DB: sqlite().binding, ANTHROPIC_API_KEY: 'sk-test', APP_ID: APP, ATTEST_ENVS: 'production', MODEL: 'claude-haiku-5-5', MONTHLY_USD: '10' };
  const ctx = { waitUntil: () => {} } as unknown as ExecutionContext;
  const go = (more: object) => worker.fetch(new Request('https://x/v1/attest/challenge', { method: 'POST', body: '{}' }), { ...env, ...more } as any, ctx);
  expect((await go({})).status).toBe(503);
  expect((await go({ LIMITER: { limit: async () => ({ success: true }) } })).status).toBe(200);
  expect((await go({ LIMITER: { limit: async () => ({ success: false }) } })).status).toBe(429);
});

it('讀回答：前後有多的字也讀得到，沒有 reply 不算', () => {
  expect(readReply('```json\n{"reply":" 好 ","ops":[{"op":"rest"}]}\n```')).toEqual({ reply: '好', ops: [{ op: 'rest' }] });
  expect(readReply('{"ops":[]}')).toBeNull();
  expect(readReply('{"reply":"好","ops":"x"}')).toBeNull();
});
