/** 從 AI 回的字裡拿出 {reply, ops}。跟 app 的 brainFromText 同一套規則：看不懂回 null，那一句就不算 */
export function readReply(text: string): { reply: string; ops: unknown[] } | null {
  const a = text.indexOf('{');
  const b = text.lastIndexOf('}');
  if (a < 0 || b < a) return null;
  let o: any;
  try {
    o = JSON.parse(text.slice(a, b + 1));
  } catch {
    return null;
  }
  if (typeof o?.reply !== 'string' || !o.reply.trim()) return null;
  const ops = o.ops ?? [];
  return Array.isArray(ops) ? { reply: o.reply.trim(), ops } : null;
}
