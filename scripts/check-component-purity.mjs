#!/usr/bin/env node
/**
 * check-component-purity.mjs —— 第 10 道门禁：组件目录的「纯度」。
 *
 * 为什么需要它：仓规是「组件目录不按风格分支」——组件只读 AppTheme 的语义值，风格差异一律在
 * theme/ 里分发（§2.11 的状态叠法 / 曲线入口就是这一条的落点）。这条约定此前只写在 spec 里，
 * 没有脚本、没有 CI，靠人眼守；样式判断一旦漏进组件，两套风格的差异就会散到 36 个文件里，
 * 再想靠 token 层收口就得回滚组件。本门禁把它变成可机械判定的一条。
 *
 * 判定口径（逐行文本匹配，命中的行连同行号一起报）：
 *   style-id          /harmony-next/        组件不得出现风格 id
 *   style-getter      /AppTheme\.style\b/   不得读当前风格（风格判断只能在 theme/）
 *   style-id-prop     /styleId/             不得读风格 / 色板 id
 *   curves            /curves\./            曲线一律走 AppTheme.easing(name)，不直连 curves
 *   font-family       /fontFamily\(/        字族字段当前恒空串，组件不调用 fontFamily
 *   immersive-style   /ImmersiveStyle\./    材质档位只在 AppMaterial 门面里取
 *   ui-material       /uiMaterial/          不得直连 uiMaterial，走 AppMaterial 门面（#49）
 *   overlay-mode      /overlayMode/         叠法判断在 theme，组件只说档位
 *   style-call        /style\(\)/            不得出现 style() 分支判断
 *
 * 白名单：kit/src/main/ets/theme/ 与 kit/src/main/ets/tokens/ 不扫（分发与数值真源本来就该出现这些词）。
 * 说明：`.style(options)`（如 Progress 的 `.style(this.linearStyle())`）是 ArkUI 的属性方法、不是风格分支，
 * 故 style-call 只匹配空参 `style()`（与 spec 的 `grep 'style()'` 判据同口径）。
 *
 * 用法：node scripts/check-component-purity.mjs [--json]；退出码 0=PASS / 1=FAIL。
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const KIT_ETS = join(ROOT, 'kit/src/main/ets');
const LAYERS = ['atoms', 'molecules', 'organisms'];
const SKIP_DIRS = new Set(['build', 'oh_modules', 'node_modules', '.git', '.hvigor']);

const RULES = [
  { id: 'style-id', re: /harmony-next/g, why: '组件不得出现风格 id（风格判断只能在 theme/）' },
  { id: 'style-getter', re: /AppTheme\.style\b/g, why: '不得读当前风格（用 AppTheme 的语义入口）' },
  { id: 'style-id-prop', re: /styleId/g, why: '不得读风格/色板 id' },
  { id: 'curves', re: /curves\./g, why: '曲线一律走 AppTheme.easing(name)，不直连 curves' },
  { id: 'font-family', re: /fontFamily\(/g, why: '字族字段当前恒空串，组件不调用 fontFamily' },
  { id: 'immersive-style', re: /ImmersiveStyle\./g, why: '材质档位只在 AppMaterial 门面里取' },
  { id: 'ui-material', re: /uiMaterial/g, why: '不得直连 uiMaterial，走 AppMaterial 门面' },
  { id: 'overlay-mode', re: /overlayMode/g, why: '叠法判断在 theme，组件只说档位' },
  { id: 'style-call', re: /style\(\)/g, why: '不得出现 style() 分支判断' }
];

function walk(dir, out) {
  for (const name of readdirSync(dir)) {
    if (SKIP_DIRS.has(name)) continue;
    const p = join(dir, name);
    const st = statSync(p);
    if (st.isDirectory()) walk(p, out);
    else if (name.endsWith('.ets')) out.push(p);
  }
  return out;
}

let result;
try {
  const files = [];
  for (const layer of LAYERS) {
    const dir = join(KIT_ETS, layer);
    walk(dir, files);
  }
  files.sort();
  const offenders = [];
  for (const file of files) {
    const text = readFileSync(file, 'utf8');
    const lines = text.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      for (const rule of RULES) {
        if (!rule.re.test(line)) continue;
        offenders.push({
          file: relative(ROOT, file).split('\\').join('/'),
          line: i + 1,
          rule: rule.id,
          why: rule.why,
          text: line.trim()
        });
      }
    }
  }
  result = {
    ok: offenders.length === 0,
    scanned: files.length,
    layers: LAYERS,
    rules: RULES.map((r) => r.id),
    offenders
  };
  if (!result.ok) {
    result.hint = '组件目录只读 AppTheme 的语义入口：状态层用 AppTheme.stateLayer*，曲线用 AppTheme.easing(name)，'
      + '材质走 AppMaterial，分割线/阴影用 AppTheme.levelDividerWidth / levelShadow / dividerColorIn；'
      + '确需新增例外请写进本脚本的白名单并注明理由，不要放宽匹配。';
  }
} catch (error) {
  result = { ok: false, error: String(error && error.message ? error.message : error) };
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.ok) {
  console.log('PASS check-component-purity scanned=' + result.scanned + ' layers=[' + result.layers.join(',') + '] rules=' + result.rules.length);
} else if (result.error) {
  console.error('FAIL check-component-purity: ' + result.error);
} else {
  console.error('FAIL check-component-purity offenders=' + result.offenders.length);
  for (const o of result.offenders.slice(0, 40)) {
    console.error('  - ' + o.file + ':' + o.line + ' [' + o.rule + '] ' + o.why + ' → ' + o.text);
  }
  if (result.offenders.length > 40) console.error('  … 其余 ' + (result.offenders.length - 40) + ' 处见 --json');
  if (result.hint) console.error('  ' + result.hint);
}
process.exit(result.ok ? 0 : 1);
