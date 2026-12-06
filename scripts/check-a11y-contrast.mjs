#!/usr/bin/env node
/**
 * check-a11y-contrast.mjs —— 第 11 道门禁：跨风格语义色对比度（WCAG 2.x）。
 *
 * 为什么需要它：两套风格共用同一套组件，只有「跨风格可机械验证的可读性」才能证明「换风格不降级」。
 * 本门禁纯 node 读两套 token 的语义色（kit/src/main/ets/tokens/styles/*.tokens.json，按
 * styles.index.json 枚举），按 WCAG 2.x 相对亮度公式算每对前景/背景的对比度：
 *   正文（常规字号文本）>= 4.5 —— WCAG 2.x 1.4.3 AA；
 *   大字与图形（控件描边、选中标记、图标）>= 3.0 —— 1.4.3 大字条款 / 1.4.11 非文本对比。
 * 它只判「token 层静态可算对」；真实渲染背景、模糊材质、图片/渐变底、动态字号、TalkBack 语义、
 * 色弱与触控热区都不可算，登记为「只能人测」，见 docs/decisions/0007-a11y-contrast-gate-scope.md。
 *
 * 色值与合成语义：
 *   token 里的色值是 #RRGGBB 或 #AARRGGBB —— 后者是 ArkUI / HarmonyOS 系的 **alpha 前置**写法，
 *   不是 CSS 的 #RRGGBBAA。harmony-next 用半透明前景表达层级（onSurface=#E5000000 是 90% 黑、
 *   onSurfaceVariant=#99000000 是 60% 黑、outline=#66000000 是 40% 黑），所以必须先合成再算：
 *     fg' = fg.a*fg + (1-fg.a)*bg；若 bg 自身半透明，先合成到该 mode 的不透明底色
 *     （取 background，缺失则 dark=#000000 / light=#FFFFFF），并在结果里标 composited。
 *   半透明不是跳过，是合成后参与判定（跳过会把 harmony-next 的整层文本判成假绿）。
 *   **合成假设本身就是门禁的边界**：outline=#66000000 只有按 #FFFFFF 底合成才是 2.85；
 *   真实表面一旦换成叠层/图片/模糊材质，这个数就不再成立（只能人测）。所以每条「合成后仍不达标」的
 *   基线条目**必须**带 assumption 字段写明按什么底合成，否则门禁红。
 *
 * consumer 注册（口径收窄，见 issue #58）：
 *   PAIRS 表每一对都必须登记 consumers[{path,line,usage}]，缺字段 = FAIL（防止新增 pair 静默混入）。
 *   consumers 为空数组是**显式声明「今天没有任何消费点」**，该对仍照常算（达标就白算，不隐藏覆盖），
 *   但**不达标时降级为 skipped(reason=no-consumer)**、不计 known、不进 fail —— 没人渲染的缺陷不是
 *   可见缺陷，不许拿它当基线。一旦注册 consumer，同一对立刻转为硬判。
 *   另可用 skip:'decorative-boundary' 主动豁免（WCAG 1.4.11 对「文本标签已标识」的装饰边界有豁免）。
 *
 * 不参与判定的对（EXCLUDED，逐条给 code + 理由，不静默）：
 *   outlineVariant/surface —— 只作装饰性分割线（Divider），1.4.11 豁免（decorative-boundary）；
 *   transparent / scrim / shadow 作前景 —— 语义不是可读性前景（not-a-foreground）。
 *   EXCLUDED 与 skipped 分开计数：excluded 是「本来就不是可读性对」，skipped 是「曾经判过、
 *   本次口径收窄后移出判定」，混在一起会让人误以为豁免变多。
 *
 * 已知缺陷基线（scripts/a11y-contrast-baseline.json，只许缩小的棘轮）：
 *   命中基线条目 = 当前 token 下确实不达标，但已被裁决登记为已知缺陷。这类项**照样逐条打印**
 *   （带 style/mode/pair/ratio/min/色值），只是不计入退出码，输出里记 known=K。
 *   加固项：
 *     - 每条 entry 必须绑定 consumers[{path,line,usage}] + issue + expiresAt + why；
 *     - **stale 转失败**：基线条目已达标（token 修好了）→ FAIL，强制同 PR 删条目，不许留假账；
 *     - **expiresAt 过期转失败**：到期没复审/没修完 → FAIL；
 *     - **相对容差 max(0.05, 2%·ratio)**：绝对 0.05 在 4.5 档只有 1.1%，token 静默漂移看不出来；
 *     - **meta.entriesCeiling 单调不增**：当前条目数不得超过上限，缩了就必须把上限一起下调；
 *     - **meta.nextReviewBy 过期转失败**：季度复审节奏落成机器可判的日期，不靠记性；
 *     - 合成后不达标的条目必须带 assumption（记录按哪个不透明底合成）。
 *   新增不达标 => FAIL；基线条目比率漂移超容差 => FAIL；基线条目指向无 consumer / 已豁免的对 => FAIL；
 *   基线条目在 token 或 PAIRS 里已不存在 => FAIL（基线腐烂）。
 *   --strict：忽略基线，任何不达标都 FAIL。把 token 修好之后，在 scripts/build.sh 与
 *   .github/workflows/ci.yml 给本脚本加 --strict，基线文件即可删除。
 *
 * 用法：node scripts/check-a11y-contrast.mjs [--json] [--strict]
 * 输出：pairs=N fail=0 known=K skipped=S excluded=E composition=C；失败逐条列 style/mode pair ratio<min。
 * 退出码：0 = PASS / 1 = FAIL。实际观感与色弱可读性仍然只能人测（见 docs/ci.md §3、ADR 0007）。
 */
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const TOKENS_DIR = join(ROOT, 'packages/md3/kit/src/main/ets/tokens');
/** 风格 id → 真源路径（index.sources 声明的外部真源，如 shared/theme/harmony/；由 loadStyles 填充）。 */
let styleSources = {};
const INDEX_PATH = join(TOKENS_DIR, 'styles.index.json');
const BASELINE_PATH = join(ROOT, 'scripts/a11y-contrast-baseline.json');

// 容差：max(0.05, 2% * 基线比率)。4.5 档 => 0.09，3.0 档 => 0.06，比原来的固定 0.05 更紧。
const TOLERANCE_MIN = 0.05;
const TOLERANCE_PCT = 0.02;

const TEXT = 4.5;
const GRAPHIC = 3.0;

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;
const ISSUE_RE = /^#\d+$/;

function localToday() {
  const d = new Date();
  const two = (v) => String(v).padStart(2, '0');
  return d.getFullYear() + '-' + two(d.getMonth() + 1) + '-' + two(d.getDate());
}
const TODAY = localToday();

// 语义对：按 token 的实际角色取，而不是按「看起来像一对」。
// why 写的是「这一对在哪被渲染」，改阈值/删对之前先看它。
// consumers 必填（可为空数组 = 显式声明无消费点）；path 相对仓库根，line 必须落在文件内且该行真的
// 引用了 fg 或 bg 的 token 名（防「注册了 consumer 但代码早搬走」的假注册）。
const PAIRS = [
  // ---- 正文（>= 4.5）----
  {
    fg: 'onSurface', bg: 'surface', min: TEXT, level: 'text', why: '正文/标题默认前景（Text 默认色落在 surface）',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/atoms/Text.ets', line: 119, usage: 'KitText 默认前景 onSurface' }]
  },
  {
    fg: 'onSurface', bg: 'surfaceContainerLowest', min: TEXT, level: 'text', why: '正文落在最低层容器底',
    consumers: []
  },
  {
    fg: 'onSurface', bg: 'surfaceContainerLow', min: TEXT, level: 'text', why: '正文落在低层容器底',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/organisms/Drawer.ets', line: 135, usage: 'Drawer 面板底 surfaceContainerLow' }]
  },
  {
    fg: 'onSurface', bg: 'surfaceContainer', min: TEXT, level: 'text', why: '卡片/面板正文',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/organisms/Card.ets', line: 52, usage: 'Card filled 容器底 surfaceContainer' }]
  },
  {
    fg: 'onSurface', bg: 'surfaceContainerHigh', min: TEXT, level: 'text', why: '高层容器正文（菜单/对话框底）',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/molecules/FormField.ets', line: 62, usage: '输入框底 surfaceContainerHigh' }]
  },
  {
    fg: 'onSurface', bg: 'surfaceContainerHighest', min: TEXT, level: 'text', why: '最高层容器正文',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/atoms/Switch.ets', line: 108, usage: 'Switch off track 底 surfaceContainerHighest' }]
  },
  {
    fg: 'onSurfaceVariant', bg: 'surface', min: TEXT, level: 'text', why: '次级文本（Text variant 色）',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/molecules/ListItem.ets', line: 128, usage: 'ListItem 副标题 onSurfaceVariant' }]
  },
  {
    fg: 'onSurfaceVariant', bg: 'surfaceVariant', min: TEXT, level: 'text', why: '次级文本落在 variant 容器底',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/atoms/SkeletonBar.ets', line: 27, usage: '骨架条底 surfaceVariant' }]
  },
  {
    fg: 'onBackground', bg: 'background', min: TEXT, level: 'text', why: '页面级正文（background 底）',
    consumers: []
  },
  {
    fg: 'onPrimary', bg: 'primary', min: TEXT, level: 'text', why: 'filled 按钮标签（Button.ets foreground()）',
    consumers: [
      { path: 'packages/md3/kit/src/main/ets/atoms/Button.ets', line: 65, usage: 'filled Button 标签 onPrimary' },
      { path: 'packages/md3/kit/src/main/ets/atoms/Badge.ets', line: 33, usage: 'Badge primary 调容器底 primary' }
    ]
  },
  {
    fg: 'onPrimaryContainer', bg: 'primaryContainer', min: TEXT, level: 'text', why: '主色容器上的文本',
    consumers: []
  },
  {
    fg: 'onSecondary', bg: 'secondary', min: TEXT, level: 'text', why: '次色填充上的文本',
    consumers: []
  },
  {
    fg: 'onSecondaryContainer', bg: 'secondaryContainer', min: TEXT, level: 'text', why: 'tonal 按钮标签（Button.ets tonal 前景）',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/molecules/Chip.ets', line: 75, usage: 'Chip 选中态标签 onSecondaryContainer' }]
  },
  {
    // #58 口径收窄：kit 内 grep 'tertiary' 在非 theme 目录 0 命中，没有消费点。
    // 保留在表里是为了（a）继续算它的比率给裁决留证据，（b）一旦有人注册 consumer 就自动转硬判。
    fg: 'onTertiary', bg: 'tertiary', min: TEXT, level: 'text', why: '第三色填充上的文本（当前无 consumer，见 issue #58）',
    consumers: []
  },
  {
    fg: 'onTertiaryContainer', bg: 'tertiaryContainer', min: TEXT, level: 'text', why: '第三色容器上的文本',
    consumers: []
  },
  {
    // #59：Badge 错误调已改 errorContainer/onErrorContainer（见下一对），这一对在 kit 内不再有消费点。
    // 保留在表里继续算比率（4.04 / 4.26）给裁决留证据；官方 error 值不动，改的是「哪个角色配哪个底」。
    fg: 'onError', bg: 'error', min: TEXT, level: 'text', why: '错误填充上的文本（#59 起无 consumer：Badge 改 errorContainer/onErrorContainer）',
    consumers: []
  },
  {
    fg: 'onErrorContainer', bg: 'errorContainer', min: TEXT, level: 'text', why: '错误容器底上的文本（Badge 错误调计数，LabelSmall）',
    consumers: [
      { path: 'packages/md3/kit/src/main/ets/atoms/Badge.ets', line: 33, usage: 'Badge 错误调计数胶囊底 errorContainer' },
      { path: 'packages/md3/kit/src/main/ets/atoms/Badge.ets', line: 43, usage: 'Badge 错误调计数文本 tone=OnErrorContainer' }
    ]
  },
  {
    // #59：错误文本改用深层错误文本角色 onErrorContainer（官方 error 当正文 4.04 < 4.5）。
    // 官方 error 只留给非文本图形，见「大字与图形」段的 error/surface#graphic。
    fg: 'onErrorContainer', bg: 'surface', min: TEXT, level: 'text',
    why: '错误文本色落在 surface（KitText tone=error / FormField 错误文案）：#59 起取 onErrorContainer',
    consumers: [
      { path: 'packages/md3/kit/src/main/ets/atoms/Text.ets', line: 111, usage: 'KitText tone=error 前景色' },
      { path: 'packages/md3/kit/src/main/ets/molecules/FormField.ets', line: 85, usage: 'FormField 错误文案 LabelSmall' }
    ]
  },
  {
    fg: 'inverseOnSurface', bg: 'inverseSurface', min: TEXT, level: 'text', why: '反色面（snackbar 底）上的文本',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/molecules/Snackbar.ets', line: 102, usage: 'Snackbar 文案 inverseOnSurface' }]
  },
  {
    fg: 'onPrimaryFixed', bg: 'primaryFixed', min: TEXT, level: 'text', why: '主色 fixed 容器上的文本',
    consumers: []
  },
  {
    fg: 'onPrimaryFixedVariant', bg: 'primaryFixed', min: TEXT, level: 'text', why: '主色 fixed 容器的 variant 文本',
    consumers: []
  },
  {
    fg: 'onSecondaryFixed', bg: 'secondaryFixed', min: TEXT, level: 'text', why: '次色 fixed 容器上的文本',
    consumers: []
  },
  {
    fg: 'onSecondaryFixedVariant', bg: 'secondaryFixed', min: TEXT, level: 'text', why: '次色 fixed 容器的 variant 文本',
    consumers: []
  },
  {
    fg: 'onTertiaryFixed', bg: 'tertiaryFixed', min: TEXT, level: 'text', why: '第三色 fixed 容器上的文本',
    consumers: []
  },
  {
    fg: 'onTertiaryFixedVariant', bg: 'tertiaryFixed', min: TEXT, level: 'text', why: '第三色 fixed 容器的 variant 文本',
    consumers: []
  },
  // ---- 大字与图形（>= 3.0）----
  // #58：outline/surface 按「消费类」拆成两条，阈值都是 3.0，差别是判定归属：
  //   装饰边界（outlined Button / Chip 的描边）——文本标签已经标识了控件，1.4.11 豁免 => skipped；
  //   控件边界（Checkbox / Radio 未选中框、Switch off track）——是唯一可达性线索 => 硬判、进 known。
  {
    id: 'outline/surface#decorative', fg: 'outline', bg: 'surface', min: GRAPHIC, level: 'graphic',
    why: '装饰性控件描边（outlined Button / Chip），文本标签已标识，1.4.11 豁免',
    skip: 'decorative-boundary',
    consumers: [
      { path: 'packages/md3/kit/src/main/ets/atoms/Button.ets', line: 94, usage: 'outlined Button 描边色' },
      { path: 'packages/md3/kit/src/main/ets/molecules/Chip.ets', line: 71, usage: 'Chip outlined 描边色' }
    ]
  },
  {
    id: 'outline/surface#control', fg: 'outline', bg: 'surface', min: GRAPHIC, level: 'graphic',
    why: '控件边界（Checkbox / Radio 未选中框、Switch off track）：唯一可达性线索，按 1.4.11 硬判',
    consumers: [
      { path: 'packages/md3/kit/src/main/ets/atoms/Checkbox.ets', line: 183, usage: 'Checkbox 未选中边框' },
      { path: 'packages/md3/kit/src/main/ets/atoms/Radio.ets', line: 166, usage: 'Radio 未选中边框' },
      { path: 'packages/md3/kit/src/main/ets/atoms/Switch.ets', line: 112, usage: 'Switch off track' }
    ]
  },
  {
    // #59：错误语义按「文本 / 图形」拆对（同 #58 的 outline 拆法）：图形（图标、Badge 圆点）保留官方 error，
    // 3.0 门槛下 4.04 / 4.26 均达标；文本已在正文段改走 onErrorContainer/surface。
    id: 'error/surface#graphic', fg: 'error', bg: 'surface', min: GRAPHIC, level: 'graphic',
    why: '错误语义的非文本图形（KitIcon tone=error、Badge dot 落在 surface）：WCAG 1.4.11 按 3.0 硬判',
    consumers: [
      { path: 'packages/md3/kit/src/main/ets/atoms/Icon.ets', line: 41, usage: 'KitIcon tone=error 图标色' },
      { path: 'packages/md3/kit/src/main/ets/atoms/Badge.ets', line: 38, usage: 'Badge 错误调圆点色' }
    ]
  },
  {
    fg: 'primary', bg: 'surface', min: GRAPHIC, level: 'graphic', why: '选中标记与图标（Checkbox 勾选色落在 surface）',
    consumers: [
      { path: 'packages/md3/kit/src/main/ets/atoms/Checkbox.ets', line: 94, usage: 'Checkbox 勾选框填充' },
      { path: 'packages/md3/kit/src/main/ets/atoms/Slider.ets', line: 227, usage: 'Slider 已选轨道' }
    ]
  },
  {
    fg: 'inversePrimary', bg: 'inverseSurface', min: GRAPHIC, level: 'graphic', why: '反色面上的主色图形',
    consumers: [{ path: 'packages/md3/kit/src/main/ets/molecules/Snackbar.ets', line: 112, usage: 'Snackbar 动作按钮色' }]
  }
];

// 不参与判定的对：本来就不是可读性对（与 skipped 分开计数，避免「豁免变多」被误读）。
const EXCLUDED = [
  {
    fg: 'outlineVariant', bg: 'surface', code: 'decorative-boundary',
    reason: '只作装饰性分割线（Divider.ets 取 outlineVariant），WCAG 1.4.11 对纯装饰有豁免'
  },
  { fg: 'transparent', bg: 'surface', code: 'not-a-foreground', reason: 'transparent 的语义是「不绘制」，不是可读性前景' },
  { fg: 'scrim', bg: 'surface', code: 'not-a-foreground', reason: 'scrim 是遮罩底（不是文本/图形前景）' },
  { fg: 'shadow', bg: 'surface', code: 'not-a-foreground', reason: 'shadow 是投影色（不是文本/图形前景）' }
];

function fail(message) {
  throw new Error(message);
}

function pairIdOf(pair) {
  return pair.id || (pair.fg + '/' + pair.bg);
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
  let backdrop = null;
  let bg = bgParsed;
  if (bg.a < 1) {
    backdrop = opaqueBackdrop(mode, colors);
    bg = compose(bg, backdrop);
    composited = true;
  }
  let fg = fgParsed;
  if (fg.a < 1) {
    if (!backdrop) backdrop = bg;
    fg = compose(fg, bg);
    composited = true;
  }
  return { fg, bg, composited, backdrop };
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
  styleSources = (index && index.sources) || {};
  return { styles, defaultStyle: index.default };
}

// ---- consumer 注册校验 ----------------------------------------------------

const lineCache = new Map();
function fileLines(relPath) {
  if (!lineCache.has(relPath)) {
    const abs = join(ROOT, relPath);
    if (!existsSync(abs)) fail('consumer 路径不存在：' + relPath);
    lineCache.set(relPath, readFileSync(abs, 'utf8').split('\n'));
  }
  return lineCache.get(relPath);
}

function hasRole(text, role) {
  return new RegExp('(^|[^A-Za-z0-9_])' + role + '([^A-Za-z0-9_]|$)').test(text);
}

/**
 * 校验 consumers 数组本身（schema + 路径存在 + 行号在文件内）。
 * 缺字段 = FAIL：新增 pair / 新增基线条目都必须显式登记消费点，哪怕是空数组。
 */
function validateConsumers(list, where) {
  if (list === undefined) {
    fail(where + ' 缺 consumers 字段：每个 pair 与基线条目都必须显式登记 consumer（无消费点写空数组）');
  }
  if (!Array.isArray(list)) fail(where + ' 的 consumers 不是数组');
  for (let i = 0; i < list.length; i++) {
    const c = list[i];
    const at = where + ' consumers[' + i + ']';
    if (!c || typeof c !== 'object') fail(at + ' 不是对象');
    if (typeof c.path !== 'string' || c.path.length === 0) fail(at + ' 缺 path');
    if (!Number.isInteger(c.line) || c.line < 1) fail(at + ' 的 line 必须是 >=1 的整数');
    if (typeof c.usage !== 'string' || c.usage.length === 0) fail(at + ' 缺 usage（一句话说清这一行渲染了什么）');
    const lines = fileLines(c.path);
    if (c.line > lines.length) {
      fail(at + ' 行号越界：' + c.path + ':' + c.line + '（文件只有 ' + lines.length + ' 行）');
    }
  }
}

/**
 * 行级防腐烂：注册的 consumer 行必须真的引用该对的 fg 或 bg token 名。
 * 只要求「至少一条命中」——一对前景/背景通常分散在同文件的两行（容器色一行、文字色一行）。
 */
function assertConsumersReferencePair(pair, where) {
  if (pair.consumers.length === 0) return;
  const hit = pair.consumers.some((c) => {
    const text = fileLines(c.path)[c.line - 1] || '';
    return hasRole(text, pair.fg) || hasRole(text, pair.bg);
  });
  if (!hit) {
    fail(where + ' 的 consumers 没有任何一行引用 ' + pair.fg + ' 或 ' + pair.bg +
      '：注册的消费点疑似已搬走，别让 consumer 变成假账');
  }
}

// ---- 基线加载与加固校验 --------------------------------------------------

function parseDate(value, where) {
  if (typeof value !== 'string' || !DATE_RE.test(value)) fail(where + ' 必须是 YYYY-MM-DD：' + JSON.stringify(value));
  const d = new Date(value + 'T00:00:00');
  if (Number.isNaN(d.getTime())) fail(where + ' 不是合法日期：' + value);
  return value;
}

function loadBaseline() {
  if (!existsSync(BASELINE_PATH)) return { entries: [], meta: null, note: undefined };
  const raw = JSON.parse(readFileSync(BASELINE_PATH, 'utf8'));
  const entries = Array.isArray(raw.entries) ? raw.entries : [];
  const meta = raw.meta;
  if (!meta || typeof meta !== 'object') {
    fail('基线缺 meta 段：需要 entriesCeiling / lastReviewed / reviewCadence / nextReviewBy');
  }
  if (!Number.isInteger(meta.entriesCeiling) || meta.entriesCeiling < 0) {
    fail('基线 meta.entriesCeiling 必须是 >=0 的整数（单调不增的上限）');
  }
  if (entries.length > meta.entriesCeiling) {
    fail('基线条目数 ' + entries.length + ' 超过 meta.entriesCeiling=' + meta.entriesCeiling +
      '：棘轮只许缩小，要新增已知缺陷先把 issue 裁决写清楚并显式上调上限（review 会看到）');
  }
  parseDate(meta.lastReviewed, '基线 meta.lastReviewed');
  if (typeof meta.reviewCadence !== 'string' || meta.reviewCadence.length === 0) {
    fail('基线 meta.reviewCadence 必填（季度复审节奏要与 docs/ci.md §3 一致）');
  }
  const nextReviewBy = parseDate(meta.nextReviewBy, '基线 meta.nextReviewBy');
  if (nextReviewBy < TODAY) {
    fail('基线 meta.nextReviewBy=' + nextReviewBy + ' 已过期（今天 ' + TODAY +
      '）：按季度复审节奏重新裁决，更新记录与每条 expiresAt');
  }
  for (let i = 0; i < entries.length; i++) {
    const entry = entries[i];
    const at = '基线条目[' + i + ']';
    if (!entry || typeof entry !== 'object') fail(at + ' 不是对象');
    if (!entry.style) fail(at + ' 缺 style');
    if (!entry.mode) fail(at + ' 缺 mode');
    if (!entry.pair) fail(at + ' 缺 pair');
    if (typeof entry.ratio !== 'number') fail(at + ' 缺 ratio（防漂移，必须是数字）');
    if (typeof entry.min !== 'number') fail(at + ' 缺 min');
    if (!ISSUE_RE.test(String(entry.issue || ''))) fail(at + ' 缺 issue（形如 #58）');
    if (typeof entry.why !== 'string' || entry.why.length === 0) fail(at + ' 缺 why（写清为什么不修 token）');
    const expiresAt = parseDate(entry.expiresAt, at + '.expiresAt');
    if (expiresAt < TODAY) {
      fail(at + '（' + entry.style + '/' + entry.mode + ' ' + entry.pair + '）的 expiresAt=' + expiresAt +
        ' 已过期（今天 ' + TODAY + '）：到期必须重新裁决 —— 要么修 token 删条目，要么续期并写理由');
    }
    validateConsumers(entry.consumers, at);
    if (entry.consumers.length === 0) {
      fail(at + ' 的 consumers 为空：没有消费点的缺陷不许进基线（该对按 no-consumer 处理，不进 known）');
    }
  }
  return { entries, meta, note: raw.note };
}

const strict = process.argv.includes('--strict');
let result;
try {
  const { styles } = loadStyles();
  const baseline = loadBaseline();

  // PAIRS 表自身的注册校验（每条都要跑，哪怕基线为空）。
  const seenIds = new Set();
  for (const pair of PAIRS) {
    const id = pairIdOf(pair);
    const where = 'PAIRS[' + id + ']';
    if (seenIds.has(id)) fail('PAIRS 里出现重复的 pair id：' + id);
    seenIds.add(id);
    if (typeof pair.skip !== 'undefined' && pair.skip !== 'decorative-boundary') {
      fail(where + ' 的 skip 只能是 decorative-boundary（no-consumer 由空 consumers 表达，不要手写）');
    }
    validateConsumers(pair.consumers, where);
    assertConsumersReferencePair(pair, where);
  }

  const baselineKey = (style, mode, pair) => style + '|' + mode + '|' + pair;
  const baselineMap = new Map();
  for (const entry of baseline.entries) {
    baselineMap.set(baselineKey(entry.style, entry.mode, entry.pair), entry);
  }

  const checked = [];
  const skippedMap = new Map(); // pairId -> { pair, reason, rows[] }
  const failures = [];
  const known = [];
  const stale = [];
  const compositedRows = [];

  for (const styleName of styles) {
    const declaredSource = styleSources[styleName];
    const tokenPath = join(ROOT, typeof declaredSource === 'string' && declaredSource !== ''
      ? declaredSource
      : 'packages/md3/kit/src/main/ets/tokens/styles/' + styleName + '.tokens.json');
    if (!existsSync(tokenPath)) fail('缺 token 表：' + tokenPath);
    const tokens = JSON.parse(readFileSync(tokenPath, 'utf8'));
    const colorSet = tokens && tokens.color;
    if (!colorSet || typeof colorSet !== 'object') fail(styleName + ' 的 token 缺 color 段');
    for (const mode of Object.keys(colorSet)) {
      const colors = colorSet[mode];
      for (const pair of PAIRS) {
        const pairId = pairIdOf(pair);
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
          backdrop: resolved.backdrop ? toHex(resolved.backdrop) : null,
          why: pair.why
        };
        checked.push(row);
        if (resolved.composited) compositedRows.push(row);

        const skipReason = pair.skip || (pair.consumers.length === 0 ? 'no-consumer' : null);
        const passes = ratio + 1e-9 >= pair.min;
        const entry = baselineMap.get(baselineKey(styleName, mode, pairId));

        if (passes) {
          // stale 转失败（#58）：token 修好了，基线里的条目必须同 PR 删掉，不许留假账。
          if (entry) stale.push(row);
          continue;
        }

        // 不达标：先按口径定归属，再看基线。
        if (skipReason) {
          if (!skippedMap.has(pairId)) {
            skippedMap.set(pairId, {
              pair: pairId,
              reason: skipReason,
              fg: pair.fg,
              bg: pair.bg,
              min: pair.min,
              consumers: pair.consumers.map((c) => c.path + ':' + c.line),
              rows: []
            });
          }
          skippedMap.get(pairId).rows.push({
            style: styleName, mode, ratio: Number(ratio.toFixed(2)), fg: row.fg, bg: row.bg, composited: row.composited
          });
          if (entry) {
            failures.push({
              style: styleName,
              mode,
              pair: pairId,
              ratio: row.ratio,
              min: pair.min,
              level: pair.level,
              reason: '基线条目指向已移出判定的对（' + skipReason + '）：把该条从基线里删掉'
            });
          }
          continue;
        }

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
        const tolerance = Math.max(TOLERANCE_MIN, TOLERANCE_PCT * expected);
        if (Math.abs(expected - ratio) > tolerance) {
          failures.push({
            ...row,
            reason: '基线条目比率漂移 ' + expected.toFixed(2) + ' → ' + Number(ratio.toFixed(2)) +
              '（相对容差 ' + tolerance.toFixed(3) + ' = max(' + TOLERANCE_MIN + ', ' +
              (TOLERANCE_PCT * 100) + '%×' + expected.toFixed(2) + ')）：token 变了就重新裁决并更新基线，别让它静默失真'
          });
          continue;
        }
        if (row.composited && typeof entry.assumption !== 'string') {
          failures.push({
            ...row,
            reason: '该对按半透明合成后仍不达标，基线条目必须带 assumption 写明按哪个不透明底合成' +
              '（例：outline=#66000000 按底 surface=#FFFFFF 合成）；表面一换叠层结论就失效'
          });
          continue;
        }
        known.push({ ...row, issue: entry.issue, expiresAt: entry.expiresAt, assumption: entry.assumption, note: entry.why || entry.note || '' });
      }
    }
  }

  // 基线腐烂：条目指向 PAIRS 里已不存在的 pair（含只存在于旧 echo 的 pair id）。
  const pairById = new Map(PAIRS.map((p) => [pairIdOf(p), p]));
  for (const entry of baseline.entries) {
    const pair = pairById.get(entry.pair);
    if (!pair) {
      failures.push({
        style: entry.style,
        mode: entry.mode,
        pair: entry.pair,
        ratio: null,
        min: null,
        reason: '基线条目在 token / 语义对里已不存在（基线腐烂）'
      });
      continue;
    }
    if (pair.consumers.length === 0 && !pair.skip) {
      failures.push({
        style: entry.style,
        mode: entry.mode,
        pair: entry.pair,
        ratio: null,
        min: null,
        reason: '基线条目指向无 consumer 的对（no-consumer），不许进 known'
      });
    }
  }

  // stale 转失败：已达标却还挂在基线上。
  for (const row of stale) {
    failures.push({
      ...row,
      reason: 'stale：该对在当前 token 下已达标，基线条目必须删除（scripts/a11y-contrast-baseline.json）'
    });
  }

  const skippedPairs = [...skippedMap.values()];
  const unconsumedPairs = PAIRS.filter((p) => p.consumers.length === 0).map(pairIdOf);
  const excludedPairs = EXCLUDED.map((item) => ({
    pair: item.fg + '/' + item.bg,
    code: item.code,
    reason: item.reason
  }));

  const ceilingNotice = baseline.meta && baseline.entries.length < baseline.meta.entriesCeiling
    ? '基线条目已缩到 ' + baseline.entries.length + ' 条，请把 meta.entriesCeiling 从 ' +
      baseline.meta.entriesCeiling + ' 一起下调（棘轮只许缩小）'
    : null;

  result = {
    ok: failures.length === 0,
    strict,
    today: TODAY,
    styles,
    modes: checked.length > 0 ? [...new Set(checked.map((row) => row.mode))] : [],
    pairs: checked.length,
    fail: failures.length,
    known: known.length,
    skipped: skippedPairs.length,
    excluded: excludedPairs.length,
    composition: compositedRows.length,
    tolerance: { min: TOLERANCE_MIN, pct: TOLERANCE_PCT },
    baselineCeiling: baseline.meta ? baseline.meta.entriesCeiling : null,
    baselineEntries: baseline.entries.length,
    nextReviewBy: baseline.meta ? baseline.meta.nextReviewBy : null,
    failures,
    knownPairs: known,
    stale,
    skippedPairs,
    excludedPairs,
    unconsumedPairs,
    compositionAssumptions: compositedRows.map((row) => ({
      style: row.style,
      mode: row.mode,
      pair: row.pair,
      fgToken: row.fgToken,
      bgToken: row.bgToken,
      fg: row.fg,
      bg: row.bg,
      backdrop: row.backdrop
    })),
    metaNotice: ceilingNotice || undefined,
    hint: failures.length === 0 ? undefined :
      '对比度不达标：正文要 >= 4.5、大字/图形要 >= 3.0（WCAG 1.4.3 / 1.4.11）。先看 token 数值是不是选错角色，' +
      '别放宽阈值也别删对；确实是官方色本身的缺陷，就按 scripts/a11y-contrast-baseline.json 登记' +
      '（consumers + issue + expiresAt + why，只许缩小）并在 issue 里裁决。'
  };
} catch (error) {
  result = { ok: false, error: String(error && error.message ? error.message : error) };
}

function formatRow(row) {
  const ratio = row.ratio === null || row.ratio === undefined ? 'n/a' : row.ratio.toFixed(2);
  const min = row.min === null || row.min === undefined ? 'n/a' : row.min.toFixed(1);
  const fg = row.composited && row.fgToken !== row.fg ? row.fgToken + '→' + row.fg : (row.fgToken || row.fg);
  const bg = row.composited && row.bgToken !== row.bg ? row.bgToken + '→' + row.bg : (row.bgToken || row.bg);
  return row.style + '/' + row.mode + ' ' + row.pair + ' ratio=' + ratio + ' < ' + min +
    ' (' + row.level + ') fg=' + fg + ' bg=' + bg +
    (row.composited ? ' [已合成底=' + (row.backdrop || '?') + ']' : '') + (row.why ? ' — ' + row.why : '');
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.error) {
  console.error('FAIL check-a11y-contrast: ' + result.error);
} else if (result.ok) {
  console.log('PASS check-a11y-contrast styles=' + result.styles.length + ' pairs=' + result.pairs +
    ' fail=0 known=' + result.known + ' skipped=' + result.skipped + ' excluded=' + result.excluded +
    ' composition=' + result.composition + ' (strict=' + result.strict + ', baseline=' +
    result.baselineEntries + '/' + result.baselineCeiling + ', nextReviewBy=' + result.nextReviewBy + ')');
  for (const row of result.knownPairs) {
    console.log('  known  ' + formatRow(row) + ' — ' + row.issue + ' 裁决，expiresAt=' + row.expiresAt +
      (row.assumption ? '（' + row.assumption + '）' : ''));
  }
  for (const item of result.skippedPairs) {
    const rows = item.rows.map((r) => r.style + '/' + r.mode + '=' + r.ratio.toFixed(2)).join(', ');
    console.log('  skip   ' + item.pair + ' reason=' + item.reason + ' 比率 ' + rows +
      (item.consumers.length ? ' consumers=' + item.consumers.join(' ') : '（无 consumer）'));
  }
  for (const item of result.excludedPairs) {
    console.log('  exclude ' + item.pair + ' code=' + item.code + ' — ' + item.reason);
  }
  if (result.unconsumedPairs.length > 0) {
    console.log('  note   无 consumer 的对 ' + result.unconsumedPairs.length + ' 组：' +
      result.unconsumedPairs.join(', ') + '（达标照常计数；一旦不达标即降级 skipped(no-consumer)）');
  }
  if (result.composition > 0) {
    const sample = result.compositionAssumptions.find((a) => a.pair.indexOf('outline/') === 0) || result.compositionAssumptions[0];
    console.log('  note   合成 ' + result.composition + ' 行按不透明底合成（例：' + sample.pair + ' ' +
      sample.fgToken + '→' + sample.fg + ' 按底 ' + sample.backdrop + '）；表面变叠层/图片/模糊材质即失真，只能人测');
  }
  if (result.metaNotice) console.log('  note   ' + result.metaNotice);
} else {
  const header = result.pairs === undefined
    ? 'FAIL check-a11y-contrast'
    : 'FAIL check-a11y-contrast pairs=' + result.pairs + ' fail=' + result.fail +
      ' known=' + result.known + ' skipped=' + result.skipped + ' excluded=' + result.excluded;
  console.error(header);
  for (const row of result.failures || []) {
    console.error('  - ' + formatRow(row) + (row.reason ? ' — ' + row.reason : ''));
  }
  if (result.metaNotice) console.error('  ' + result.metaNotice);
  if (result.hint) console.error('  ' + result.hint);
}
process.exit(result.ok ? 0 : 1);
