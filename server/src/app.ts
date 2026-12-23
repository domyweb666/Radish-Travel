import { AttestError, b64, verifyAssertion, verifyAttestation, type AttestEnv, type RegisteredKey } from './attest/appattest';
import { makeChallenge, readChallenge } from './challenge';
import { ipKey } from './ip';
import { NotBilled, type ModelCaller, type ModelResult } from './model';
import { MAX_IMAGES, MAX_PROMPT, cost, worst, type Price } from './money';
import { readReply } from './reply';
import { FREE_SAYS, type D1Storage } from './storage';

// 請求處理，不依賴 Cloudflare，測試直接呼叫。
//
// POST /v1/attest/challenge  → { ok, challenge }                 五分鐘，註冊成功就用掉
// POST /v1/attest/register   { keyId, attestation, challenge }   驗 App Attest，存公鑰
// POST /v1/ask               { ts, device, say, prompt, images? }
//      header 帶 x-radish-key、x-radish-assertion，簽的是整個 body 的原始位元組
//      → { ok: true, reply, ops, left }
// 出錯一律 { ok: false, error }。error 是短代號，給人看的字由 app 寫

/** 一支手機一天最多送幾次，沒回好的也算。擋一直送壞的來燒錢 */
export const DAILY_TRIES = 100;

const MAX_BODY = 8 * 1024 * 1024;
const MAX_REGISTER = 32 * 1024;
const TS_SKEW = 5 * 60;
const HOUR = 3600 * 1000;

export interface Config {
  appId: string;
  allowEnvs: AttestEnv[];
  price: Price;
  /** 每月上限，nano 美元 */
  monthlyCap: number;
  /** 挑戰的 HMAC 金鑰從這裡導出 */
  secret: string;
  /** 測試用：換掉 Apple 根憑證 */
  rootPem?: string;
}

export interface Deps {
  storage: D1Storage;
  caller: ModelCaller;
  config: Config;
  /** 短時間送太多就回 false */
  allow: (key: string) => Promise<boolean>;
  now?: () => Date;
  log?: (entry: Record<string, unknown>) => void;
}

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } });
const fail = (status: number, error: string, more: Record<string, unknown> = {}) => json(status, { ok: false, error, ...more });

/** 台灣時間的年月日，2026-12-23 */
const taipei = (now: Date) => new Date(now.getTime() + 8 * HOUR).toISOString().slice(0, 10);

/** 邊讀邊數，超過就停，不先整包收進記憶體 */
async function readBody(req: Request, max: number): Promise<Uint8Array | null> {
  if (Number(req.headers.get('content-length') ?? 0) > max) return null;
  if (!req.body) return new Uint8Array();
  const parts: Uint8Array[] = [];
  let size = 0;
  const reader = req.body.getReader();
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.length;
    if (size > max) {
      await reader.cancel();
      return null;
    }
    parts.push(value);
  }
  const out = new Uint8Array(size);
  let at = 0;
  for (const p of parts) {
    out.set(p, at);
    at += p.length;
  }
  return out;
}

function parse(bytes: Uint8Array): any {
  try {
    return JSON.parse(new TextDecoder().decode(bytes));
  } catch {
    return null;
  }
}

export function createApp({ storage, caller, config, allow, now = () => new Date(), log = (e) => console.log(JSON.stringify(e)) }: Deps) {
  async function challenge(): Promise<Response> {
    return json(200, { ok: true, challenge: await makeChallenge(config.secret, now().getTime()) });
  }

  async function register(req: Request): Promise<Response> {
    const bytes = await readBody(req, MAX_REGISTER);
    const body = bytes && parse(bytes);
    if (typeof body?.keyId !== 'string' || typeof body.attestation !== 'string' || typeof body.challenge !== 'string') return fail(400, 'bad_request');
    const n = now();
    const expires = await readChallenge(config.secret, body.challenge, n.getTime());
    if (expires === null) return fail(401, 'attest_failed');
    // 註冊過的不重寫，不然計數器會歸零
    if (await storage.getKey(body.keyId)) return json(200, { ok: true });
    // try 只包驗證。資料庫出錯要往外丟成 503，回 401 的話 app 會把好的金鑰丟掉
    let key: RegisteredKey;
    try {
      key = await verifyAttestation(body.keyId, body.attestation, body.challenge, {
        appId: config.appId,
        allowEnvs: config.allowEnvs,
        now: n,
        rootPem: config.rootPem,
      });
    } catch (e) {
      log({ ev: 'register_fail', reason: e instanceof AttestError ? e.message : 'unreadable' });
      return fail(401, 'attest_failed');
    }
    return (await storage.register(key, body.challenge, expires, n.getTime())) ? json(200, { ok: true }) : fail(401, 'attest_failed');
  }

  async function authenticate(req: Request, body: Uint8Array): Promise<RegisteredKey | Response> {
    const keyId = req.headers.get('x-radish-key');
    const assertion = req.headers.get('x-radish-assertion');
    if (!keyId || !assertion) return fail(401, 'attest_failed');
    const key = await storage.getKey(keyId);
    if (!key) return fail(401, 'not_registered');
    let counter: number;
    try {
      counter = await verifyAssertion(key, assertion, body, config.appId);
    } catch (e) {
      log({ ev: 'assert_fail', reason: e instanceof AttestError ? e.message : 'unreadable' });
      return fail(401, 'attest_failed');
    }
    if (await storage.bumpCounter(keyId, counter)) return key;
    log({ ev: 'assert_fail', reason: '計數器沒有往前（重放？）' });
    return fail(401, 'attest_failed');
  }

  async function ask(req: Request): Promise<Response> {
    const bytes = await readBody(req, MAX_BODY);
    if (!bytes) return fail(413, 'too_long');
    const key = await authenticate(req, bytes);
    if (key instanceof Response) return key;

    const body = parse(bytes);
    const n = now();
    const ms = n.getTime();
    if (typeof body?.ts !== 'number' || Math.abs(ms / 1000 - body.ts) > TS_SKEW) return fail(400, 'clock');
    const { device, say, prompt } = body;
    const images: unknown = body.images ?? [];
    if (typeof device !== 'string' || !/^[A-Fa-f0-9-]{36}$/.test(device)) return fail(400, 'bad_request');
    if (typeof say !== 'string' || !/^[a-f0-9]{64}$/.test(say)) return fail(400, 'bad_request');
    if (typeof prompt !== 'string' || !prompt) return fail(400, 'bad_request');
    if (!Array.isArray(images) || images.length > MAX_IMAGES || images.some((x) => typeof x !== 'string')) return fail(400, 'bad_request');
    const size = new TextEncoder().encode(prompt).length;
    if (size > MAX_PROMPT) return fail(413, 'too_long');

    // 句數記在 device：app 存在鑰匙圈的代號，刪掉重裝還在
    const id = device.toLowerCase();
    const day = taipei(n);
    const month = day.slice(0, 7);
    // 次數兩邊都記：重裝會換金鑰，改過的 app 會亂填代號
    if ((await storage.addTry(`key:${key.keyId}:${day}`, ms)) > DAILY_TRIES) return fail(429, 'too_many');
    if (!(await storage.bindDevice(key.keyId, id))) {
      log({ ev: 'assert_fail', reason: '金鑰換了手機代號' });
      return fail(401, 'attest_failed');
    }
    if ((await storage.addTry(`device:${id}:${day}`, ms)) > DAILY_TRIES) return fail(429, 'too_many');

    const hold = crypto.randomUUID();
    const got = await storage.holdSay(hold, id, say, ms);
    if (got === 'quota') return fail(402, 'quota', { left: 0 });
    if (got === 'busy') return fail(409, 'busy');

    const held = worst(config.price, size, images.length);
    if (!(await storage.reserve(month, held, config.monthlyCap))) {
      await storage.dropHold(hold);
      log({ ev: 'budget', month });
      return fail(503, 'budget');
    }

    let r: ModelResult;
    try {
      r = await caller(prompt, images as string[]);
    } catch (e) {
      // 確定沒收錢的才退。逾時、斷線、5xx 不知道收了沒，當成收了
      if (e instanceof NotBilled) await storage.release(month, held);
      await storage.dropHold(hold);
      log({ ev: 'model_error', reason: e instanceof NotBilled ? e.message : (e as Error).name });
      return fail(502, 'ai_down');
    }
    const spent = cost(config.price, r.usage);
    await storage.release(month, held - spent);

    const answer = r.stop === 'refusal' || r.stop === 'max_tokens' ? null : readReply(r.text);
    log({ ev: 'ask', stop: r.stop, ok: answer !== null, usage: r.usage, nano: spent });
    if (!answer) {
      await storage.dropHold(hold);
      if (r.stop === 'refusal') return fail(422, 'refused');
      return fail(502, r.stop === 'max_tokens' ? 'cut_off' : 'bad_output');
    }
    const used = await storage.countSay(hold, id, say, now().getTime());
    return json(200, { ok: true, ...answer, left: FREE_SAYS - used });
  }

  const routes: Record<string, (req: Request) => Promise<Response>> = {
    '/v1/attest/challenge': challenge,
    '/v1/attest/register': register,
    '/v1/ask': ask,
  };

  return async function handle(req: Request): Promise<Response> {
    const path = new URL(req.url).pathname;
    if (req.method === 'GET' && path === '/v1/health') return json(200, { ok: true });
    if (req.method !== 'POST') return fail(405, 'bad_request');
    const route = Object.hasOwn(routes, path) ? routes[path] : null;
    if (!route) return fail(404, 'bad_request');
    try {
      // 每條路分開數，讀內容和查資料庫之前就擋。過一分鐘就能再送，所以回 busy，too_many 留給每日上限
      if (!(await allow(`${path} ${ipKey(req.headers.get('cf-connecting-ip') ?? 'unknown')}`))) return fail(429, 'busy');
      return await route(req);
    } catch (e) {
      // 會到這裡的多半是資料庫出錯。只記錯誤種類，訊息裡可能有不該留的東西
      log({ ev: 'crash', reason: (e as Error).name });
      return fail(503, 'ai_down');
    }
  };
}
