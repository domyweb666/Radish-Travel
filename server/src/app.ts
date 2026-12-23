import { AttestError, b64, verifyAssertion, verifyAttestation, type AttestEnv } from './attest/appattest';
import { NotBilled, type ModelCaller, type ModelResult } from './model';
import { MAX_IMAGES, MAX_PROMPT, cost, worst, type Price } from './money';
import { readReply } from './reply';
import type { Storage } from './storage';

// 請求處理，不依賴 Cloudflare，測試直接呼叫。
//
// POST /v1/attest/challenge  → { ok, challenge }                 一次性，五分鐘
// POST /v1/attest/register   { keyId, attestation, challenge }   驗 App Attest，存公鑰
// POST /v1/ask               { ts, device, say, prompt, images? }
//      header 帶 x-radish-key、x-radish-assertion，簽的是整個 body 的原始位元組
//      → { ok: true, reply, ops, left }
// 出錯一律 { ok: false, error }。error 是短代號，給人看的字由 app 寫

/** 試用句數，每支手機總共一次 */
export const FREE_SAYS = 20;
/** 一支手機一天最多送幾次，沒回好的也算。擋一直送壞的來燒錢 */
export const DAILY_TRIES = 100;
/** 同一句斷線重送，幾次以內不再算一句 */
export const REPEATS = 3;

const MAX_BODY = 8 * 1024 * 1024;
const MAX_REGISTER = 32 * 1024;
const TS_SKEW = 5 * 60;
const HOUR = 3600 * 1000;
const FOREVER = Date.UTC(9999, 11, 31);

export interface Config {
  appId: string;
  allowEnvs: AttestEnv[];
  price: Price;
  /** 每月上限，nano 美元 */
  monthlyCap: number;
  /** 測試用：換掉 Apple 根憑證 */
  rootPem?: string;
}

export interface Deps {
  storage: Storage;
  caller: ModelCaller;
  config: Config;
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

export function createApp({ storage, caller, config, now = () => new Date(), log = (e) => console.log(JSON.stringify(e)) }: Deps) {
  async function challenge(req: Request): Promise<Response> {
    const n = now();
    const ip = req.headers.get('cf-connecting-ip') ?? 'unknown';
    if ((await storage.incr(`ch:${ip}:${taipei(n)}`, n.getTime() + 24 * HOUR, n.getTime())) > 200) return fail(429, 'too_many');
    const raw = crypto.getRandomValues(new Uint8Array(32));
    const c = b64.encode(raw).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
    await storage.putChallenge(c, n.getTime() + 5 * 60 * 1000);
    return json(200, { ok: true, challenge: c });
  }

  async function register(req: Request): Promise<Response> {
    const bytes = await readBody(req, MAX_REGISTER);
    const body = bytes && parse(bytes);
    if (typeof body?.keyId !== 'string' || typeof body.attestation !== 'string' || typeof body.challenge !== 'string') return fail(400, 'bad_request');
    const n = now();
    if (!(await storage.takeChallenge(body.challenge, n.getTime()))) return fail(401, 'attest_failed');
    // 註冊過的不重寫，不然計數器會歸零
    if (await storage.getKey(body.keyId)) return json(200, { ok: true });
    try {
      const key = await verifyAttestation(body.keyId, body.attestation, body.challenge, {
        appId: config.appId,
        allowEnvs: config.allowEnvs,
        now: n,
        rootPem: config.rootPem,
      });
      await storage.putKey(key, n.getTime());
      return json(200, { ok: true });
    } catch (e) {
      log({ ev: 'register_fail', reason: e instanceof AttestError ? e.message : 'unreadable' });
      return fail(401, 'attest_failed');
    }
  }

  async function authenticate(req: Request, body: Uint8Array): Promise<Response | null> {
    const keyId = req.headers.get('x-radish-key');
    const assertion = req.headers.get('x-radish-assertion');
    if (!keyId || !assertion) return fail(401, 'attest_failed');
    const key = await storage.getKey(keyId);
    if (!key) return fail(401, 'not_registered');
    try {
      const counter = await verifyAssertion(key, assertion, body, config.appId);
      if (!(await storage.bumpCounter(keyId, counter))) throw new AttestError('計數器沒有往前（重放？）');
      return null;
    } catch (e) {
      log({ ev: 'assert_fail', reason: e instanceof AttestError ? e.message : 'unreadable' });
      return fail(401, 'attest_failed');
    }
  }

  async function ask(req: Request): Promise<Response> {
    const bytes = await readBody(req, MAX_BODY);
    if (!bytes) return fail(413, 'too_long');
    const denied = await authenticate(req, bytes);
    if (denied) return denied;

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

    // 句數記在 device：app 存在鑰匙圈的代號，刪掉重裝還在。請求有 App Attest 簽章，代號不是外面亂填的
    const id = device.toLowerCase();
    const day = taipei(n);
    const month = day.slice(0, 7);
    if ((await storage.incr(`try:${id}:${day}`, ms + 24 * HOUR, ms)) > DAILY_TRIES) return fail(429, 'too_many');

    // 同一句斷線重送：第一次已經算過，前幾次重送不再算
    const freeKey = `free:${id}`;
    const sayKey = `say:${id}:${say}`;
    const times = await storage.incr(sayKey, ms + 24 * HOUR, ms);
    const charged = times === 1 || times > REPEATS;
    const giveBack = async () => {
      if (!charged) return;
      await storage.decr(freeKey);
      await storage.decr(sayKey);
    };
    if (charged && (await storage.incr(freeKey, FOREVER, ms)) > FREE_SAYS) {
      await giveBack();
      return fail(402, 'quota', { left: 0 });
    }

    const held = worst(config.price, size, images.length);
    if (!(await storage.reserve(month, held, config.monthlyCap))) {
      await giveBack();
      log({ ev: 'budget', month });
      return fail(503, 'budget');
    }

    let r: ModelResult;
    try {
      r = await caller(prompt, images as string[]);
    } catch (e) {
      // 有回錯誤碼的不收錢，退回去。逾時、斷線不知道收了沒，當成收了
      if (e instanceof NotBilled) await storage.release(month, held);
      await giveBack();
      log({ ev: 'model_error', reason: e instanceof NotBilled ? e.message : (e as Error).name });
      return fail(502, 'ai_down');
    }
    const spent = cost(config.price, r.usage);
    await storage.release(month, held - spent);

    const answer = r.stop === 'refusal' || r.stop === 'max_tokens' ? null : readReply(r.text);
    log({ ev: 'ask', stop: r.stop, ok: answer !== null, usage: r.usage, nano: spent });
    if (!answer) {
      await giveBack();
      if (r.stop === 'refusal') return fail(422, 'refused');
      return fail(502, r.stop === 'max_tokens' ? 'cut_off' : 'bad_output');
    }
    const used = await storage.count(freeKey, ms);
    return json(200, { ok: true, ...answer, left: Math.max(0, FREE_SAYS - used) });
  }

  return async function handle(req: Request): Promise<Response> {
    const path = new URL(req.url).pathname;
    if (req.method === 'GET' && path === '/v1/health') return json(200, { ok: true });
    if (req.method !== 'POST') return fail(405, 'bad_request');
    if (path === '/v1/attest/challenge') return challenge(req);
    if (path === '/v1/attest/register') return register(req);
    if (path === '/v1/ask') return ask(req);
    return fail(404, 'bad_request');
  };
}
