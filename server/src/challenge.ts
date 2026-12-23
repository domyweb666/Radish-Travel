import { b64 } from './attest/appattest';

// 註冊用的挑戰，不寫資料庫：到期時間 8 位元組 ‖ 隨機 16 位元組 ‖ 前面兩段的 HMAC-SHA256，整串 base64url。
// app 不用看懂裡面，原樣簽了送回來就好。

const LIFE = 5 * 60 * 1000;
const HEAD = 24;
const text = new TextEncoder();

/** HMAC 金鑰從 Anthropic 的金鑰導出來，部署時就不用多設一個 */
async function hmacKey(secret: string): Promise<CryptoKey> {
  const base = await crypto.subtle.importKey('raw', text.encode(secret), 'HKDF', false, ['deriveKey']);
  return crypto.subtle.deriveKey(
    { name: 'HKDF', hash: 'SHA-256', salt: new Uint8Array(), info: text.encode('radish-ai challenge v1') },
    base,
    { name: 'HMAC', hash: 'SHA-256', length: 256 },
    false,
    ['sign', 'verify'],
  );
}

const url64 = (b: Uint8Array) => b64.encode(b).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');

export async function makeChallenge(secret: string, now: number): Promise<string> {
  const out = new Uint8Array(HEAD + 32);
  new DataView(out.buffer).setBigUint64(0, BigInt(now + LIFE));
  crypto.getRandomValues(out.subarray(8, HEAD));
  out.set(new Uint8Array(await crypto.subtle.sign('HMAC', await hmacKey(secret), out.slice(0, HEAD))), HEAD);
  return url64(out);
}

/** 是這台發的而且沒過期就回到期時間，其他回 null */
export async function readChallenge(secret: string, challenge: string, now: number): Promise<number | null> {
  if (!/^[A-Za-z0-9_-]{75}$/.test(challenge)) return null;
  const raw = b64.decode(challenge.replace(/-/g, '+').replace(/_/g, '/') + '=');
  // base64 最後一個字有幾個位元用不到，改了也解出同樣內容。只收原本那種寫法，用過的才認得出來
  if (url64(raw) !== challenge) return null;
  if (!(await crypto.subtle.verify('HMAC', await hmacKey(secret), raw.slice(HEAD), raw.slice(0, HEAD)))) return null;
  const expires = Number(new DataView(raw.buffer).getBigUint64(0));
  return expires > now ? expires : null;
}
