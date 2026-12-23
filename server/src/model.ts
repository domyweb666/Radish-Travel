import Anthropic from '@anthropic-ai/sdk';
import { MAX_OUTPUT, type Usage } from './money';

export interface ModelResult {
  text: string;
  stop: string | null;
  usage: Usage;
}

/** Anthropic 明確回了錯誤碼：這一次沒有產出，不收錢 */
export class NotBilled extends Error {}

export type ModelCaller = (prompt: string, images: string[]) => Promise<ModelResult>;

export function anthropicCaller(apiKey: string, model: string): ModelCaller {
  // 不自動重試：重試的花費帳上看不到
  const client = new Anthropic({ apiKey, maxRetries: 0, timeout: 90_000 });
  return async (prompt, images) => {
    try {
      // 不開 fallbacks：自動換的模型價錢不一樣，每月上限會算不準。Haiku 本來也沒有這個選項
      const msg = await client.messages.create({
        model,
        max_tokens: MAX_OUTPUT,
        output_config: { effort: 'low' },
        messages: [
          {
            role: 'user',
            content: [
              ...images.map((data) => ({ type: 'image' as const, source: { type: 'base64' as const, media_type: 'image/jpeg' as const, data } })),
              { type: 'text' as const, text: prompt },
            ],
          },
        ],
      });
      const u = msg.usage;
      return {
        text: msg.content.map((b) => (b.type === 'text' ? b.text : '')).join(''),
        stop: msg.stop_reason,
        usage: { input: u.input_tokens + (u.cache_creation_input_tokens ?? 0) + (u.cache_read_input_tokens ?? 0), output: u.output_tokens },
      };
    } catch (e) {
      if (e instanceof Anthropic.APIError && typeof e.status === 'number') throw new NotBilled(`HTTP ${e.status}`);
      throw e;
    }
  };
}
