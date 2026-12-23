-- npx wrangler d1 execute radish-ai --remote --file=schema.sql
-- 存的東西：手機公鑰和計數器、app 產生的手機代號、每一句的雜湊、次數、花費。
-- 使用者打的字、行程、AI 的回答、IP 都不存。有 expires_at 的表，過期的每天清一次

-- 註冊用掉的挑戰，過期就清
CREATE TABLE IF NOT EXISTS used_challenges (challenge TEXT PRIMARY KEY, key_id TEXT NOT NULL, expires_at INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS used_challenges_expires ON used_challenges (expires_at);

-- App Attest 金鑰。device 是第一次問 AI 時用的手機代號，之後不能換
CREATE TABLE IF NOT EXISTS keys (key_id TEXT PRIMARY KEY, spki TEXT NOT NULL, counter INTEGER NOT NULL, env TEXT NOT NULL, device TEXT, created_at INTEGER NOT NULL);

-- 每天送了幾次，手機代號和金鑰各記一份
CREATE TABLE IF NOT EXISTS tries (bucket TEXT PRIMARY KEY, count INTEGER NOT NULL, expires_at INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS tries_expires ON tries (expires_at);

-- 每支手機試用用掉幾句，永久
CREATE TABLE IF NOT EXISTS free (device TEXT PRIMARY KEY, used INTEGER NOT NULL);

-- 同一句（say 是雜湊）回好過幾次，記 24 小時
CREATE TABLE IF NOT EXISTS says (device TEXT NOT NULL, say TEXT NOT NULL, done INTEGER NOT NULL, expires_at INTEGER NOT NULL, PRIMARY KEY (device, say));
CREATE INDEX IF NOT EXISTS says_expires ON says (expires_at);

-- 正在問 AI 的請求先佔的位子
CREATE TABLE IF NOT EXISTS holds (id TEXT PRIMARY KEY, device TEXT NOT NULL, say TEXT NOT NULL, expires_at INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS holds_device ON holds (device, expires_at);
CREATE INDEX IF NOT EXISTS holds_expires ON holds (expires_at);

-- nano 是十億分之一美元
CREATE TABLE IF NOT EXISTS spend (month TEXT PRIMARY KEY, nano INTEGER NOT NULL);
