import { createApp } from './app';
import type { AttestEnv } from './attest/appattest';
import { anthropicCaller } from './model';
import { PRICES, usdToNano } from './money';
import { D1Storage } from './storage';

export interface Env {
  DB: D1Database;
  LIMITER: RateLimit;
  /** npx wrangler secret put ANTHROPIC_API_KEY */
  ANTHROPIC_API_KEY: string;
  APP_ID: string;
  ATTEST_ENVS: string;
  MODEL: string;
  MONTHLY_USD: string;
}

const down = (error: string) => new Response(JSON.stringify({ ok: false, error }), { status: 503, headers: { 'content-type': 'application/json' } });

export default {
  async fetch(req: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
    const price = PRICES[env.MODEL];
    const usd = Number(env.MONTHLY_USD);
    // 少一樣就關門，不用預設值頂著
    if (!env.ANTHROPIC_API_KEY || !env.APP_ID || env.APP_ID.startsWith('TEAMID') || !price || !(usd > 0) || !env.LIMITER) return down('not_ready');
    const app = createApp({
      storage: new D1Storage(env.DB),
      caller: anthropicCaller(env.ANTHROPIC_API_KEY, env.MODEL),
      config: {
        appId: env.APP_ID,
        allowEnvs: env.ATTEST_ENVS.split(',').map((s) => s.trim()).filter(Boolean) as AttestEnv[],
        price,
        monthlyCap: usdToNano(usd),
        secret: env.ANTHROPIC_API_KEY,
      },
      allow: async (key) => (await env.LIMITER.limit({ key })).success,
    });
    const work = app(req);
    // 手機中途斷線後，waitUntil 最多再讓它跑約 30 秒。
    // 沒跑完就被砍：先扣的錢不退，當月會少花一點，不會超支；佔住的那一句五分鐘後放掉
    ctx.waitUntil(work);
    return work;
  },
  async scheduled(_controller: ScheduledController, env: Env): Promise<void> {
    await new D1Storage(env.DB).purge(Date.now());
  },
} satisfies ExportedHandler<Env>;
