-- npx wrangler d1 execute radish-ai --remote --file=schema.sql
-- 只存手機公鑰、次數、花費。使用者打的字、行程、AI 的回答都不存
CREATE TABLE IF NOT EXISTS challenges (challenge TEXT PRIMARY KEY, expires_at INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS devices (key_id TEXT PRIMARY KEY, spki TEXT NOT NULL, counter INTEGER NOT NULL, env TEXT NOT NULL, created_at INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS quota (bucket TEXT PRIMARY KEY, count INTEGER NOT NULL, expires_at INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS quota_expires ON quota (expires_at);
-- nano 是十億分之一美元
CREATE TABLE IF NOT EXISTS spend (month TEXT PRIMARY KEY, nano INTEGER NOT NULL);
