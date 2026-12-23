// 花費用整數算，單位 nano 美元（十億分之一）。每 token 的 nano ＝ 每百萬 token 的美元 × 1000。
// 價目 2026-12 核對。換模型要在這裡補價錢，沒有價錢的模型不准用。
export interface Price {
  input: number;
  output: number;
}

export const PRICES: Record<string, Price> = {
  // Haiku 5.5 的這個價只適用於 10 萬 token 以內的提示，MAX_PROMPT 和 MAX_IMAGES 守著
  'claude-haiku-5-5': { input: 100, output: 500 },
  'claude-sonnet-5-6': { input: 2000, output: 10_000 },
};

/** 提示詞最多幾個位元組。一個 token 至少一個位元組，所以 token 數不會比這個大 */
export const MAX_PROMPT = 60_000;
/** 跟 app 的 PhotoStore.max 一樣 */
export const MAX_IMAGES = 6;
/** 一張圖最多算幾個 token（抓寬） */
export const IMAGE_TOKENS = 5_000;
export const MAX_OUTPUT = 8_000;

export interface Usage {
  input: number;
  output: number;
}

export const cost = (p: Price, u: Usage): number => u.input * p.input + u.output * p.output;

/** 送出去之前先扣的錢：這一句最貴會是多少 */
export const worst = (p: Price, promptBytes: number, images: number): number =>
  cost(p, { input: promptBytes + images * IMAGE_TOKENS + 1_000, output: MAX_OUTPUT });

export const usdToNano = (usd: number): number => Math.round(usd * 1e9);
