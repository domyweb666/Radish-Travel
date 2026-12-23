import { createApp } from './app';
import type { AttestEnv } from './attest/appattest';
import { anthropicCaller } from './model';
import { PRICES, usdToNano } from './money';
import { D1Storage } from './storage';

export interface Env {
  DB: D1Database;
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
    if (!env.ANTHROPIC_API_KEY || !env.APP_ID || env.APP_ID.startsWith('TEAMID') || !price || !(usd > 0)) return down('not_ready');
    const app = createApp({
      storage: new D1Storage(env.DB),
      caller: anthropicCaller(env.ANTHROPIC_API_KEY, env.MODEL),
      config: {
        appId: env.APP_ID,
        allowEnvs: env.ATTEST_ENVS.split(',').map((s) => s.trim()).filter(Boolean) as AttestEnv[],
        price,
        monthlyCap: usdToNano(usd),
      },
    });
    const work = app(req).catch((e: unknown) => {
      console.log(JSON.stringify({ ev: 'crash', reason: (e as Error).name }));
      return down('ai_down');
    });
    // 手機中途斷線也把帳記完
    ctx.waitUntil(work);
    return work;
  },
} satisfies ExportedHandler<Env>;
