#!/usr/bin/env node
/**
 * check-kit-tokens.mjs —— 构建前门禁：token 数值真源的 sha256 必须与仓内 tokens.hash 一致。
 *
 * tokens.hash 记录已确认的 kit/src/main/ets/tokens/md3.tokens.json；不一致说明数值源变了，
 * 必须（1）bump kit/oh-package.json5 的 version，（2）在 CHANGELOG 写清改了什么，
 * （3）确认后再更新 tokens.hash —— 避免「token 改了、包版本没动」的静默分叉。
 * 用法：node scripts/check-kit-tokens.mjs [--json]；退出码 0=PASS / 1=FAIL。
 */
import { createHash } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const TOKENS = join(ROOT, 'kit/src/main/ets/tokens/md3.tokens.json');
const HASH_FILE = join(ROOT, 'tokens.hash');
const KIT_PKG = join(ROOT, 'kit/oh-package.json5');

function sha256(p) {
  return createHash('sha256').update(readFileSync(p)).digest('hex');
}

let result;
try {
  if (!existsSync(TOKENS)) throw new Error('missing ' + TOKENS);
  if (!existsSync(HASH_FILE)) throw new Error('missing tokens.hash（先确认 token 后写入 sha256）');
  const actual = sha256(TOKENS);
  const recorded = readFileSync(HASH_FILE, 'utf8').trim().split(/\s+/)[0];
  const versionMatch = readFileSync(KIT_PKG, 'utf8').match(/"version"\s*:\s*"([^"]+)"/);
  const version = versionMatch ? versionMatch[1] : 'unknown';
  const ok = actual === recorded;
  result = { ok, tokens: 'kit/src/main/ets/tokens/md3.tokens.json', actual, recorded, version };
  if (!ok) {
    result.hint = 'token 数值已变：先 bump kit/oh-package.json5 的 version（当前 ' + version + '）并在 CHANGELOG 登记，确认后更新 tokens.hash';
  }
} catch (error) {
  result = { ok: false, error: String(error && error.message ? error.message : error) };
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.ok) {
  console.log('PASS check-kit-tokens sha256=' + result.actual + ' version=' + result.version);
} else if (result.error) {
  console.error('FAIL check-kit-tokens: ' + result.error);
} else {
  console.error('FAIL check-kit-tokens sha256 不一致 actual=' + result.actual + ' recorded=' + result.recorded);
  console.error('  ' + result.hint);
}
process.exit(result.ok ? 0 : 1);
