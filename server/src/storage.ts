import type { RegisteredKey } from './attest/appattest';

// 正式環境用 D1，測試用記憶體版。使用者寫的內容一個字都不存。
export interface Storage {
  putChallenge(challenge: string, expiresAt: number): Promise<void>;
  /** 用掉一個挑戰：存在且沒過期就刪掉並回 true */
  takeChallenge(challenge: string, now: number): Promise<boolean>;
  getKey(keyId: string): Promise<RegisteredKey | null>;
  putKey(key: RegisteredKey, now: number): Promise<void>;
  /** 新計數器比舊的大才更新。回傳有沒有更新（擋重放） */
  bumpCounter(keyId: string, counter: number): Promise<boolean>;
  /** 次數加一，回傳加完的值 */
  incr(bucket: string, expiresAt: number, now: number): Promise<number>;
  decr(bucket: string): Promise<void>;
  /** 現在幾次。沒有或過期是 0 */
  count(bucket: string, now: number): Promise<number>;
  /** 先扣這一句最貴的錢。扣了會超過上限就不扣，回 false。一次做完，同時來的不會一起超過 */
  reserve(month: string, nano: number, cap: number): Promise<boolean>;
  /** 把多扣的退回去 */
  release(month: string, nano: number): Promise<void>;
}

export class D1Storage implements Storage {
  constructor(private db: D1Database) {}

  async putChallenge(challenge: string, expiresAt: number) {
    await this.db.prepare('INSERT INTO challenges (challenge, expires_at) VALUES (?, ?)').bind(challenge, expiresAt).run();
  }

  async takeChallenge(challenge: string, now: number) {
    const r = await this.db.prepare('DELETE FROM challenges WHERE challenge = ? AND expires_at > ?').bind(challenge, now).run();
    // 註冊很少發生，順手清掉過期的
    await this.db.batch([
      this.db.prepare('DELETE FROM challenges WHERE expires_at <= ?').bind(now),
      this.db.prepare('DELETE FROM quota WHERE expires_at <= ?').bind(now),
    ]);
    return (r.meta.changes ?? 0) > 0;
  }

  async getKey(keyId: string) {
    const r = await this.db
      .prepare('SELECT key_id, spki, counter, env FROM devices WHERE key_id = ?')
      .bind(keyId)
      .first<{ key_id: string; spki: string; counter: number; env: string }>();
    return r ? { keyId: r.key_id, spki: r.spki, counter: r.counter, env: r.env as RegisteredKey['env'] } : null;
  }

  async putKey(key: RegisteredKey, now: number) {
    // 同一把同時註冊兩次時留先到的，計數器不歸零
    await this.db
      .prepare('INSERT OR IGNORE INTO devices (key_id, spki, counter, env, created_at) VALUES (?, ?, ?, ?, ?)')
      .bind(key.keyId, key.spki, key.counter, key.env, now)
      .run();
  }

  async bumpCounter(keyId: string, counter: number) {
    const r = await this.db.prepare('UPDATE devices SET counter = ?1 WHERE key_id = ?2 AND counter < ?1').bind(counter, keyId).run();
    return (r.meta.changes ?? 0) > 0;
  }

  async incr(bucket: string, expiresAt: number, now: number) {
    const r = await this.db
      .prepare(
        `INSERT INTO quota (bucket, count, expires_at) VALUES (?1, 1, ?2)
         ON CONFLICT(bucket) DO UPDATE SET
           count = CASE WHEN quota.expires_at <= ?3 THEN 1 ELSE quota.count + 1 END,
           expires_at = CASE WHEN quota.expires_at <= ?3 THEN ?2 ELSE quota.expires_at END
         RETURNING count`,
      )
      .bind(bucket, expiresAt, now)
      .first<{ count: number }>();
    if (!r) throw new Error('次數沒有記到');
    return r.count;
  }

  async decr(bucket: string) {
    await this.db.prepare('UPDATE quota SET count = count - 1 WHERE bucket = ? AND count > 0').bind(bucket).run();
  }

  async count(bucket: string, now: number) {
    const r = await this.db.prepare('SELECT count FROM quota WHERE bucket = ? AND expires_at > ?').bind(bucket, now).first<{ count: number }>();
    return r?.count ?? 0;
  }

  async reserve(month: string, nano: number, cap: number) {
    if (nano > cap) return false;
    const r = await this.db
      .prepare(
        `INSERT INTO spend (month, nano) VALUES (?1, ?2)
         ON CONFLICT(month) DO UPDATE SET nano = spend.nano + ?2 WHERE spend.nano + ?2 <= ?3
         RETURNING nano`,
      )
      .bind(month, nano, cap)
      .first<{ nano: number }>();
    return r !== null;
  }

  async release(month: string, nano: number) {
    await this.db.prepare('UPDATE spend SET nano = MAX(0, nano - ?) WHERE month = ?').bind(nano, month).run();
  }
}

export class MemoryStorage implements Storage {
  challenges = new Map<string, number>();
  keys = new Map<string, RegisteredKey>();
  quota = new Map<string, { count: number; expiresAt: number }>();
  spend = new Map<string, number>();

  async putChallenge(c: string, e: number) {
    this.challenges.set(c, e);
  }
  async takeChallenge(c: string, now: number) {
    const e = this.challenges.get(c);
    this.challenges.delete(c);
    return e !== undefined && e > now;
  }
  async getKey(id: string) {
    const k = this.keys.get(id);
    return k ? { ...k } : null;
  }
  async putKey(k: RegisteredKey) {
    if (!this.keys.has(k.keyId)) this.keys.set(k.keyId, { ...k });
  }
  async bumpCounter(id: string, counter: number) {
    const k = this.keys.get(id);
    if (!k || counter <= k.counter) return false;
    k.counter = counter;
    return true;
  }
  async incr(b: string, e: number, now: number) {
    const q = this.quota.get(b);
    if (!q || q.expiresAt <= now) {
      this.quota.set(b, { count: 1, expiresAt: e });
      return 1;
    }
    return ++q.count;
  }
  async decr(b: string) {
    const q = this.quota.get(b);
    if (q && q.count > 0) q.count -= 1;
  }
  async count(b: string, now: number) {
    const q = this.quota.get(b);
    return q && q.expiresAt > now ? q.count : 0;
  }
  async reserve(m: string, nano: number, cap: number) {
    const next = (this.spend.get(m) ?? 0) + nano;
    if (next > cap) return false;
    this.spend.set(m, next);
    return true;
  }
  async release(m: string, nano: number) {
    this.spend.set(m, Math.max(0, (this.spend.get(m) ?? 0) - nano));
  }
}
