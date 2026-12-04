#!/usr/bin/env node
/**
 * check-a11y-contrast.mjs —— 第 11 道门禁：跨风格语义色对比度（WCAG 2.x）。
 *
 * 为什么需要它：两套风格共用同一套组件，只有「跨风格可机械验证的可读性」才能证明「换风格不降级」。
 * 本门禁纯 node 读两套 token 的语义色（kit/src/main/ets/tokens/styles/*.tokens.json，按
 * styles.index.json 枚举），按 WCAG 2.x 相对亮度公式算每对前景/背景的对比度：
 *   正文（常规字号文本）>= 4.5 —— WCAG 2.x 1.4.3 AA；
 *   大字与图形（控件描边、选中标记、图标）>= 3.0 —— 1.4.3 大字条款 / 1.4.11 非文本对比。
 *
 * 色值与合成语义：
 *   token 里的色值是 #RRGGBB 或 #AARRGGBB —— 后者是 ArkUI / HarmonyOS 系的 **alpha 前置**写法，
 *   不是 CSS 的 #RRGGBBAA。harmony-next 用半透明前景表达层级（onSurface=#E5000000 是 90% 黑、
 *   onSurfaceVariant=#99000000 是 60% 黑、outline=#66000000 是 40% 黑），所以必须先合成再算：
 *     fg' = fg.a*fg + (1-fg.a)*bg；若 bg 自身半透明，先合成到该 mode 的不透明底色
 *     （取 background，缺失则 dark=#000000 / light=#FFFFFF），并在结果里标 composited。
 *   半透明不是跳过，是合成后参与判定（跳过会把 harmony-next 的整层文本判成假绿）。
 *
 * 不参与判定的对（每条都在输出与 --json 的 skipped 里给理由，不静默）：
 *   outlineVariant/surface —— 只作装饰性分割线（Divider），WCAG 1.4.11 对纯装饰有豁免；
 *   transparent 作前景 —— 语义是「无底/不绘制」，不是可读性对。
 *
 * 已知缺陷基线（scripts/a11y-contrast-baseline.json，只许缩小的棘轮）：
 *   命中基线条目 = 当前 token 下确实不达标，但已被裁决登记为已知缺陷。这类项**照样逐条打印**
 *   （带 style/mode/pair/ratio/min/色值），只是不计入退出码，输出里记 known=K。
 *   新增不达标 => FAIL；基线条目比率漂移超过容差 => FAIL（防 token 静默变化后基线失真）；
 *   基线条目已达标 => 输出 stale 提示，请在同一 PR 删除该条（不强制红，避免修好反而被门禁挡住）。
 *   --strict：忽略基线，任何不达标都 FAIL。把 token 修好之后，在 scripts/build.sh 与
 *   .github/workflows/ci.yml 给本脚本加 --strict，基线文件即可删除。
 *
 * 用法：node scripts/check-a11y-contrast.mjs [--json] [--strict]
 * 输出：pairs=N fail=0 known=K skipped=S；失败逐条列 style/mode pair ratio<min。
 * 退出码：0 = PASS / 1 = FAIL。实际观感与色弱可读性仍然只能人测（见 docs/ci.md §3）。
 */
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const TOKENS_DIR = join(ROOT, 'kit/src/main/ets/tokens');
const INDEX_PATH = join(TOKENS_DIR, 'styles.index.json');
const BASELINE_PATH = join(ROOT, 'scripts/a11y-contrast-baseline.json');
const RATIO_TOLERANCE = 0.05;

const TEXT = 4.5;
const GRAPHIC = 3.0;

// 语义对：按 token 的实际角色取，而不是按「看起来像一对」。
// why 写的是「这一对在哪被渲染」，改阈值/删对之前先看它。
const PAIRS = [
  // ---- 正文（>= 4.5）----
  { fg: 'onSurface', bg: 'surface', min: TEXT, level: 'text', why: '正文/标题默认前景（Text 默认色落在 surface）' },
  { fg: 'onSurface', bg: 'surfaceContainerLowest', min: TEXT, level: 'text', why: '正文落在最低层容器底' },
  { fg: 'onSurface', bg: 'surfaceContainerLow', min: TEXT, level: 'text', why: '正文落在低层容器底' },
  { fg: 'onSurface', bg: 'surfaceContainer', min: TEXT, level: 'text', why: '卡片/面板正文' },
  { fg: 'onSurface', bg: 'surfaceContainerHigh', min: TEXT, level: 'text', why: '高层容器正文（菜单/对话框底）' },
  { fg: 'onSurface', bg: 'surfaceContainerHighest', min: TEXT, level: 'text', why: '最高层容器正文' },
  { fg: 'onSurfaceVariant', bg: 'surface', min: TEXT, level: 'text', why: '次级文本（Text variant 色）' },
  { fg: 'onSurfaceVariant', bg: 'surfaceVariant', min: TEXT, level: 'text', why: '次级文本落在 variant 容器底' },
  { fg: 'onBackground', bg: 'background', min: TEXT, level: 'text', why: '页面级正文（background 底）' },
  { fg: 'onPrimary', bg: 'primary', min: TEXT, level: 'text', why: 'filled 按钮标签（Button.ets foreground()）' },
  { fg: 'onPrimaryContainer', bg: 'primaryContainer', min: TEXT, level: 'text', why: '主色容器上的文本' },
  { fg: 'onSecondary', bg: 'secondary', min: TEXT, level: 'text', why: '次色填充上的文本' },
  { fg: 'onSecondaryContainer', bg: 'secondaryContainer', min: TEXT, level: 'text', why: 'tonal 按钮标签（Button.ets tonal 前景）' },
  { fg: 'onTertiary', bg: 'tertiary', min: TEXT, level: 'text', why: '第三色填充上的文本' },
  { fg: 'onTertiaryContainer', bg: 'tertiaryContainer', min: TEXT, level: 'text', why: '第三色容器上的文本' },
  { fg: 'onError', bg: 'error', min: TEXT, level: 'text', why: '错误填充上的文本（Badge error 调）' },
  { fg: 'onErrorContainer', bg: 'errorContainer', min: TEXT, level: 'text', why: '错误容器上的文本' },
  { fg: 'error', bg: 'surface', min: TEXT, level: 'text', why: '错误文本色落在 surface（Text/Icon error 色）' },
  { fg: 'inverseOnSurface', bg: 'inverseSurface', min: TEXT, level: 'text', why: '反色面（snackbar 底）上的文本' },
  { fg: 'onPrimaryFixed', bg: 'primaryFixed', min: TEXT, level: 'text', why: '主色 fixed 容器上的文本' },
  { fg: 'onPrimaryFixedVariant', bg: 'primaryFixed', min: TEXT, level: 'text', why: '主色 fixed 容器的 variant 文本' },
  { fg: 'onSecondaryFixed', bg: 'secondaryFixed', min: TEXT, level: 'text', why: '次色 fixed 容器上的文本' },
  { fg: 'onSecondaryFixedVariant', bg: 'secondaryFixed', min: TEXT, level: 'text', why: '次色 fixed 容器的 variant 文本' },
  { fg: 'onTertiaryFixed', bg: 'tertiaryFixed', min: TEXT, level: 'text', why: '第三色 fixed 容器上的文本' },
  { fg: 'onTertiaryFixedVariant', bg: 'tertiaryFixed', min: TEXT, level: 'text', why: '第三色 fixed 容器的 variant 文本' },
  // ---- 大字与图形（>= 3.0）----
  { fg: 'outline', bg: 'surface', min: GRAPHIC, level: 'graphic', why: '控件描边（outlined Button / Checkbox / Radio 未选中态）' },
  { fg: 'primary', bg: 'surface', min: GRAPHIC, level: 'graphic', why: '选中标记与图标（Checkbox 勾选色落在 surface）' },
  { fg: 'inversePrimary', bg: 'inverseSurface', min: GRAPHIC, level: 'graphic', why: '反色面上的主色图形' }
];

// 不参与判定的对：每条都给理由，写进输出，避免「静默忽略」被当成假绿。
const SKIPPED = [
  { fg: 'outlineVariant', bg: 'surface', reason: '只作装饰性分割线（Divider.ets 取 outlineVariant），WCAG 1.4.11 对纯装饰有豁免' },
  { fg: 'transparent', bg: 'surface', reason: 'transparent 的语义是「不绘制」，不是可读性前景' },
  { fg: 'scrim', bg: 'surface', reason: 'scrim 是遮罩底（不是文本/图形前景）' },
  { fg: 'shadow', bg: 'surface', reason: 'shadow 是投影色（不是文本/图形前景）' }
];

function fail(message) {
  throw new Error(message);
}

/** 解析 #RRGGBB / #AARRGGBB（alpha 前置）。 */
function parseColor(raw, where) {
  if (typeof raw !== 'string') fail('色值不是字符串：' + where + ' = ' + JSON.stringify(raw));
  const text = raw.trim();
  const m = /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.exec(text);
  if (!m) fail('色值格式不认识（只认 #RRGGBB / #AARRGGBB）：' + where + ' = ' + text);
  const h = m[1];
  if (h.length === 6) {
    return {
      r: parseInt(h.slice(0, 2), 16),
      g: parseInt(h.slice(2, 4), 16),
      b: parseInt(h.slice(4, 6), 16),
      a: 1,
      raw: text
    };
  }
  return {
    // ArkUI / HarmonyOS 系：前两位是 alpha。
    a: parseInt(h.slice(0, 2), 16) / 255,
    r: parseInt(h.slice(2, 4), 16),
    g: parseInt(h.slice(4, 6), 16),
    b: parseInt(h.slice(6, 8), 16),
    raw: text
  };
}

function compose(fg, bg) {
  return {
    r: fg.a * fg.r + (1 - fg.a) * bg.r,
    g: fg.a * fg.g + (1 - fg.a) * bg.g,
    b: fg.a * fg.b + (1 - fg.a) * bg.b,
    a: 1
  };
}

/** WCAG 2.x 相对亮度（sRGB 分量线性化）。 */
function relativeLuminance(c) {
  const lin = (v) => {
    const s = v / 255;
    return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
  };
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

/** WCAG 对比度：(L1 + 0.05) / (L2 + 0.05)，L1 为较亮者。 */
function contrastRatio(a, b) {
  const l1 = relativeLuminance(a);
  const l2 = relativeLuminance(b);
  const lighter = Math.max(l1, l2);
  const darker = Math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

/** 半透明底色的不透明回退底：优先本 mode 的 background，否则 dark=黑 / light=白。 */
function opaqueBackdrop(mode, colors) {
  if (colors && typeof colors.background === 'string') {
    const bg = parseColor(colors.background, 'color.' + mode + '.background');
    if (bg.a >= 1) return bg;
  }
  return parseColor(mode === 'dark' ? '#000000' : '#FFFFFF', 'fallback');
}

function resolveColors(styleName, mode, colors, fgRole, bgRole) {
  if (typeof colors[fgRole] !== 'string') return { missing: 'color.' + mode + '.' + fgRole };
  if (typeof colors[bgRole] !== 'string') return { missing: 'color.' + mode + '.' + bgRole };
  const fgParsed = parseColor(colors[fgRole], styleName + ' color.' + mode + '.' + fgRole);
  const bgParsed = parseColor(colors[bgRole], styleName + ' color.' + mode + '.' + bgRole);
  let composited = false;
  let bg = bgParsed;
  if (bg.a < 1) {
    bg = compose(bg, opaqueBackdrop(mode, colors));
    composited = true;
  }
  let fg = fgParsed;
  if (fg.a < 1) {
    fg = compose(fg, bg);
    composited = true;
  }
  return { fg, bg, composited };
}

function toHex(c) {
  const two = (v) => Math.round(Math.max(0, Math.min(255, v))).toString(16).padStart(2, '0').toUpperCase();
  return '#' + two(c.r) + two(c.g) + two(c.b);
}

function loadStyles() {
  if (!existsSync(INDEX_PATH)) fail('缺 styles.index.json：' + INDEX_PATH);
  const index = JSON.parse(readFileSync(INDEX_PATH, 'utf8'));
  const styles = Array.isArray(index.styles) ? index.styles : [];
  if (styles.length === 0) fail('styles.index.json 里 styles 为空');
  return { styles, defaultStyle: index.default };
}

function loadBaseline() {
  if (!existsSync(BASELINE_PATH)) return { entries: [] };
  const raw = JSON.parse(readFileSync(BASELINE_PATH, 'utf8'));
  const entries = Array.isArray(raw.entries) ? raw.entries : [];
  for (const entry of entries) {
    if (!entry || !entry.style || !entry.mode || !entry.pair) {
      fail('基线条目不完整（需要 style/mode/pair/ratio）：' + JSON.stringify(entry));
    }
  }
  return { entries, note: raw.note };
}

const strict = process.argv.includes('--strict');
let result;
try {
  const { styles } = loadStyles();
  const baseline = loadBaseline();
  const baselineKey = (style, mode, pair) => style + '|' + mode + '|' + pair;
  const baselineMap = new Map();
  for (const entry of baseline.entries) {
    baselineMap.set(baselineKey(entry.style, entry.mode, entry.pair), entry);
  }

  const checked = [];
  const skipped = [];
  const failures = [];
  const known = [];
  const stale = [];
  const compositedPairs = [];

  for (const styleName of styles) {
    const tokenPath = join(TOKENS_DIR, 'styles', styleName + '.tokens.json');
    if (!existsSync(tokenPath)) fail('缺 token 表：' + tokenPath);
    const tokens = JSON.parse(readFileSync(tokenPath, 'utf8'));
    const colorSet = tokens && tokens.color;
    if (!colorSet || typeof colorSet !== 'object') fail(styleName + ' 的 token 缺 color 段');
    for (const mode of Object.keys(colorSet)) {
      const colors = colorSet[mode];
      for (const pair of PAIRS) {
        const pairId = pair.fg + '/' + pair.bg;
        const resolved = resolveColors(styleName, mode, colors, pair.fg, pair.bg);
        if (resolved.missing) {
          failures.push({
            style: styleName,
            mode,
            pair: pairId,
            ratio: null,
            min: pair.min,
            level: pair.level,
            reason: '缺角色：' + resolved.missing
          });
          continue;
        }
        const ratio = contrastRatio(resolved.fg, resolved.bg);
        const row = {
          style: styleName,
          mode,
          pair: pairId,
          ratio: Number(ratio.toFixed(2)),
          min: pair.min,
          level: pair.level,
          fg: toHex(resolved.fg),
          bg: toHex(resolved.bg),
          fgToken: colors[pair.fg],
          bgToken: colors[pair.bg],
          composited: resolved.composited,
          why: pair.why
        };
        checked.push(row);
        if (resolved.composited) compositedPairs.push(row);
        const key = baselineKey(styleName, mode, pairId);
        const entry = baselineMap.get(key);
        if (ratio + 1e-9 >= pair.min) {
          if (entry) stale.push(row);
          continue;
        }
        // 不达标：要么是新增缺陷（FAIL），要么是已登记（known，不改变退出码）。
        if (!entry) {
          failures.push(row);
          continue;
        }
        const expected = typeof entry.ratio === 'number' ? entry.ratio : null;
        if (strict) {
          failures.push({ ...row, reason: '--strict：忽略已知缺陷基线' });
          continue;
        }
        if (expected === null) {
          failures.push({ ...row, reason: '基线条目缺 ratio（无法防漂移），按新增缺陷处理' });
          continue;
        }
        if (Math.abs(expected - ratio) > RATIO_TOLERANCE) {
          failures.push({
            ...row,
            reason: '基线条目比率漂移 ' + expected.toFixed(2) + ' → ' + Number(ratio.toFixed(2)) +
              '（容差 ' + RATIO_TOLERANCE + '）：token 变了就重新裁决并更新基线，别让它静默失真'
          });
          continue;
        }
        known.push({ ...row, note: entry.why || entry.note || '' });
      }
    }
  }

  const unknownBaseline = [];
  for (const entry of baseline.entries) {
    const key = baselineKey(entry.style, entry.mode, entry.pair);
    const hit = checked.some((row) => baselineKey(row.style, row.mode, row.pair) === key);
    if (!hit) unknownBaseline.push(entry);
  }
  for (const entry of unknownBaseline) {
    failures.push({
      style: entry.style,
      mode: entry.mode,
      pair: entry.pair,
      ratio: null,
      min: null,
      reason: '基线条目在 token / 语义对里已不存在（基线腐烂）'
    });
  }

  for (const item of SKIPPED) {
    skipped.push({ pair: item.fg + '/' + item.bg, reason: item.reason });
  }

  result = {
    ok: failures.length === 0,
    strict,
    styles,
    modes: checked.length > 0 ? [...new Set(checked.map((row) => row.mode))] : [],
    pairs: checked.length,
    fail: failures.length,
    known: known.length,
    skipped: skipped.length,
    composited: compositedPairs.length,
    failures,
    knownPairs: known,
    stale,
    skippedPairs: skipped,
    hint: failures.length === 0 ? undefined :
      '对比度不达标：正文要 >= 4.5、大字/图形要 >= 3.0（WCAG 1.4.3 / 1.4.11）。先看 token 数值是不是选错角色，' +
      '别放宽阈值也别删对；确实是官方色本身的缺陷，就按 scripts/a11y-contrast-baseline.json 登记（只许缩小）并在 issue 里裁决。'
  };
} catch (error) {
  result = { ok: false, error: String(error && error.message ? error.message : error) };
}

function formatRow(row) {
  const ratio = row.ratio === null ? 'n/a' : row.ratio.toFixed(2);
  const min = row.min === null ? 'n/a' : row.min.toFixed(1);
  const fg = row.composited && row.fgToken !== row.fg ? row.fgToken + '→' + row.fg : (row.fgToken || row.fg);
  const bg = row.composited && row.bgToken !== row.bg ? row.bgToken + '→' + row.bg : (row.bgToken || row.bg);
  return row.style + '/' + row.mode + ' ' + row.pair + ' ratio=' + ratio + ' < ' + min +
    ' (' + row.level + ') fg=' + fg + ' bg=' + bg +
    (row.composited ? ' [已合成]' : '') + (row.why ? ' — ' + row.why : '');
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.error) {
  console.error('FAIL check-a11y-contrast: ' + result.error);
} else if (result.ok) {
  console.log('PASS check-a11y-contrast styles=' + result.styles.length + ' pairs=' + result.pairs +
    ' fail=0 known=' + result.known + ' skipped=' + result.skipped +
    ' (composited=' + result.composited + ', strict=' + result.strict + ')');
  for (const row of result.knownPairs) {
    console.log('  known  ' + formatRow(row) + ' — 已知缺陷基线（issue #54 裁决后修 token 或转硬红）');
  }
  for (const row of result.stale) {
    console.log('  stale  ' + formatRow(row) + ' — 已达标，请从 scripts/a11y-contrast-baseline.json 删除该条');
  }
  for (const row of result.skippedPairs) {
    console.log('  skip   ' + row.pair + ' — ' + row.reason);
  }
} else {
  const header = result.pairs === undefined
    ? 'FAIL check-a11y-contrast'
    : 'FAIL check-a11y-contrast pairs=' + result.pairs + ' fail=' + result.fail +
      ' known=' + result.known + ' skipped=' + result.skipped;
  console.error(header);
  for (const row of result.failures || []) {
    console.error('  - ' + formatRow(row) + (row.reason ? ' — ' + row.reason : ''));
  }
  if (result.hint) console.error('  ' + result.hint);
}
process.exit(result.ok ? 0 : 1);
