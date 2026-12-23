import type { RegisteredKey } from './attest/appattest';

/** 試用句數，每支手機總共一次 */
export const FREE_SAYS = 20;
/** 同一句 24 小時內回好幾次以內只算一句，再多就每次都算 */
export const REPEATS = 3;
/** 佔位多久過期。要比等 AI 的 90 秒長，Worker 半路被砍時才靠它放掉 */
export const HOLD_MS = 5 * 60 * 1000;
const DAY_MS = 24 * 3600 * 1000;

// 使用者寫的內容一個字都不存。D1 沒有互動式交易，要一起成功的就放進 batch，它整批是一個交易
export class D1Storage {
  constructor(private db: D1Database) {}

  async getKey(keyId: string): Promise<RegisteredKey | null> {
    const r = await this.db
      .prepare('SELECT key_id, spki, counter, env FROM keys WHERE key_id = ?')
      .bind(keyId)
      .first<{ key_id: string; spki: string; counter: number; env: string }>();
    return r ? { keyId: r.key_id, spki: r.spki, counter: r.counter, env: r.env as RegisteredKey['env'] } : null;
  }

  /** 用掉挑戰並存下公鑰。挑戰被別把金鑰用過就不存，回 false */
  async register(key: RegisteredKey, challenge: string, expiresAt: number, now: number): Promise<boolean> {
    const [, , r] = await this.db.batch<{ mine: number }>([
      this.db.prepare('INSERT OR IGNORE INTO used_challenges (challenge, key_id, expires_at) VALUES (?, ?, ?)').bind(challenge, key.keyId, expiresAt),
      // 同一把同時註冊兩次時留先到的，計數器不歸零
      this.db
        .prepare(
          `INSERT OR IGNORE INTO keys (key_id, spki, counter, env, created_at)
           SELECT ?1, ?2, ?3, ?4, ?5 WHERE EXISTS (SELECT 1 FROM used_challenges WHERE challenge = ?6 AND key_id = ?1)`,
        )
        .bind(key.keyId, key.spki, key.counter, key.env, now, challenge),
      this.db.prepare('SELECT COUNT(*) AS mine FROM used_challenges WHERE challenge = ? AND key_id = ?').bind(challenge, key.keyId),
    ]);
    return r.results[0].mine > 0;
  }

  /** 新計數器比舊的大才更新。回傳有沒有更新（擋重放） */
  async bumpCounter(keyId: string, counter: number): Promise<boolean> {
    const r = await this.db.prepare('UPDATE keys SET counter = ?1 WHERE key_id = ?2 AND counter < ?1').bind(counter, keyId).run();
    return r.meta.changes > 0;
  }

  /** 金鑰綁第一次用的手機代號。之後換別的代號回 false */
  async bindDevice(keyId: string, device: string): Promise<boolean> {
    const r = await this.db.prepare('UPDATE keys SET device = ?1 WHERE key_id = ?2 AND (device IS NULL OR device = ?1)').bind(device, keyId).run();
    return r.meta.changes > 0;
  }

  /** 送出次數加一，回傳加完的值 */
  async addTry(bucket: string, now: number): Promise<number> {
    const r = await this.db
      .prepare(
        `INSERT INTO tries (bucket, count, expires_at) VALUES (?1, 1, ?2)
         ON CONFLICT(bucket) DO UPDATE SET count = tries.count + 1
         RETURNING count`,
      )
      .bind(bucket, now + DAY_MS)
      .first<{ count: number }>();
    if (!r) throw new Error('次數沒有記到');
    return r.count;
  }

  /**
   * 問 AI 之前先佔位。算法：已經用掉的，加上進行中的全部回好時會多算的，不超過 20 才佔得到。
   * 同一句的幾個請求要合起來算，先失敗的那個放掉位子時，後面的才不會沒位子可算。
   * 'busy' 是別的請求結束後還有機會，'quota' 是真的用完。
   */
  async holdSay(id: string, device: string, say: string, now: number): Promise<'ok' | 'busy' | 'quota'> {
    const until = now + HOLD_MS;
    const [, , r] = await this.db.batch<{ held: number; used: number; done: number }>([
      this.db
        .prepare(
          `WITH asking AS (
             SELECT say FROM holds WHERE device = ?2 AND expires_at > ?5
             UNION ALL SELECT ?3
           ), each_say AS (
             SELECT COUNT(*) AS n,
               COALESCE((SELECT done FROM says WHERE device = ?2 AND say = asking.say AND expires_at > ?5), 0) AS done
             FROM asking GROUP BY asking.say
           )
           INSERT INTO holds (id, device, say, expires_at)
           SELECT ?1, ?2, ?3, ?4
           WHERE COALESCE((SELECT used FROM free WHERE device = ?2), 0)
             + (SELECT SUM((done = 0) + MAX(0, done + n - ?7) - MAX(0, done - ?7)) FROM each_say) <= ?6`,
        )
        .bind(id, device, say, until, now, FREE_SAYS, REPEATS),
      // 這一句的 24 小時快到了就撐到佔位結束，不然問到一半過期，會變成要算一句卻沒佔到位子
      this.db
        .prepare(
          `UPDATE says SET expires_at = MAX(expires_at, ?1)
           WHERE device = ?2 AND say = ?3 AND expires_at > ?4 AND EXISTS (SELECT 1 FROM holds WHERE id = ?5)`,
        )
        .bind(until, device, say, now, id),
      this.db
        .prepare(
          `SELECT EXISTS (SELECT 1 FROM holds WHERE id = ?1) AS held,
             COALESCE((SELECT used FROM free WHERE device = ?2), 0) AS used,
             COALESCE((SELECT done FROM says WHERE device = ?2 AND say = ?3 AND expires_at > ?4), 0) AS done`,
        )
        .bind(id, device, say, now),
    ]);
    const { held, used, done } = r.results[0];
    if (held) return 'ok';
    const price = done === 0 || done >= REPEATS ? 1 : 0;
    return used + price <= FREE_SAYS ? 'busy' : 'quota';
  }

  /** 沒回好：放掉佔位，不算 */
  async dropHold(id: string): Promise<void> {
    await this.db.prepare('DELETE FROM holds WHERE id = ?').bind(id).run();
  }

  /** 回好了：該算就算一句，放掉佔位。回傳總共用掉幾句 */
  async countSay(id: string, device: string, say: string, now: number): Promise<number> {
    const [, , , r] = await this.db.batch<{ used: number }>([
      // 佔位過期之後才回好的話位子可能給別人了，所以最多記到 20
      this.db
        .prepare(
          `INSERT INTO free (device, used) VALUES (?1, 1)
           ON CONFLICT(device) DO UPDATE SET used = MIN(?5, free.used + NOT EXISTS (
             SELECT 1 FROM says WHERE device = ?1 AND say = ?2 AND expires_at > ?3 AND done < ?4))`,
        )
        .bind(device, say, now, REPEATS, FREE_SAYS),
      this.db
        .prepare(
          `INSERT INTO says (device, say, done, expires_at) VALUES (?1, ?2, 1, ?3)
           ON CONFLICT(device, say) DO UPDATE SET
             done = CASE WHEN says.expires_at <= ?4 THEN 1 ELSE says.done + 1 END,
             expires_at = CASE WHEN says.expires_at <= ?4 THEN ?3 ELSE says.expires_at END`,
        )
        .bind(device, say, now + DAY_MS, now),
      this.db.prepare('DELETE FROM holds WHERE id = ?').bind(id),
      this.db.prepare('SELECT used FROM free WHERE device = ?').bind(device),
    ]);
    return r.results[0].used;
  }

  /** 先扣這一句最貴的錢。扣了會超過上限就不扣，回 false。一次做完，同時來的不會一起超過 */
  async reserve(month: string, nano: number, cap: number): Promise<boolean> {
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

  /** 把多扣的退回去 */
  async release(month: string, nano: number): Promise<void> {
    await this.db.prepare('UPDATE spend SET nano = MAX(0, nano - ?) WHERE month = ?').bind(nano, month).run();
  }

  /** 清掉過期的，排程每天叫一次 */
  async purge(now: number): Promise<void> {
    await this.db.batch(['used_challenges', 'tries', 'says', 'holds'].map((t) => this.db.prepare(`DELETE FROM ${t} WHERE expires_at <= ?`).bind(now)));
  }
}
