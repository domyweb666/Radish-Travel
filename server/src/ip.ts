/** 限流用的鑰匙。IPv6 一戶通常拿到一整段 /64，只看前四節，不然換個位址就繞過去了 */
export function ipKey(ip: string): string {
  if (!ip.includes(':')) return ip;
  const v4 = /^::ffff:(\d+\.\d+\.\d+\.\d+)$/i.exec(ip);
  if (v4) return v4[1];
  const [head, tail] = ip.split('::').map((s) => (s ? s.split(':') : []));
  const all = tail ? [...head, ...Array(Math.max(0, 8 - head.length - tail.length)).fill('0'), ...tail] : head;
  return all.slice(0, 4).map((h) => parseInt(h, 16).toString(16)).join(':');
}
