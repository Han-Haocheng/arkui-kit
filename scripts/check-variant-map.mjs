#!/usr/bin/env node
/**
 * check-variant-map.mjs —— 变体映射表（docs/variants.md）与组件枚举的一致性门禁（第 15 道）。
 *
 * 为什么需要这道：本库定位是「通用多风格模板」，但「md3 与 harmony-next 该选哪个、差在哪」此前没有成文答案。
 * docs/variants.md 是这份答案的唯一入口；它一旦与源码脱节（组件删了、改名了、新增了而表没跟上），
 * 读者就会按一张过期的表选风格。这里把「表的行」与 kit/src/main/ets/{atoms,molecules,organisms}
 * 下的 export struct 枚举绑在一起：多一行 / 少一行 / 改名 / 三列留空，都红。
 *
 * 校验项：
 *   1) docs/variants.md 存在，且有一张表头同时含「组件 / MD3 对应 / harmony-next 差异 / 限制或只能人测项」的映射表；
 *   2) 表里以 Kit 开头的行是组件行，组件名允许被反引号包裹；同一组件不得出现两次；
 *   3) 组件行集合必须与源码枚举完全一致（缺的、多的、疑似改名的逐条点名）；
 *   4) 每行的「MD3 对应 / harmony-next 差异 / 限制或只能人测项」三列都要有实义文字——
 *      只写 - — – 或空白视为空。
 *
 * 用法：node scripts/check-variant-map.mjs [--json]；退出码 0=PASS / 1=FAIL。
 */
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const DOC = 'docs/variants.md';
const LAYERS = ['atoms', 'molecules', 'organisms'];
const COMPONENT_COL = '组件';
const REQUIRED_COLUMNS = ['MD3 对应', 'harmony-next 差异', '限制或只能人测项'];
const PLACEHOLDER_CELL = /^[-–—/().、\s]*$/;
const STRUCT_RE = /^export\s+struct\s+([A-Za-z_$][\w$]*)/gm;

/** 源码侧的组件枚举：只扫 atoms / molecules / organisms 三个组件目录（theme/ 与 tokens/ 不是组件）。 */
function sourceComponents() {
  const components = [];
  const tallies = [];
  for (const layer of LAYERS) {
    const dir = join(ROOT, 'kit/src/main/ets', layer);
    if (!existsSync(dir)) continue;
    const files = readdirSync(dir).filter((name) => name.endsWith('.ets')).sort();
    let count = 0;
    for (const name of files) {
      const rel = 'kit/src/main/ets/' + layer + '/' + name;
      const text = readFileSync(join(ROOT, rel), 'utf8');
      STRUCT_RE.lastIndex = 0;
      let hit;
      while ((hit = STRUCT_RE.exec(text)) !== null) {
        components.push({ name: hit[1], file: rel });
        count += 1;
      }
    }
    tallies.push({ layer: layer, files: files.length, components: count });
  }
  return { components: components, tallies: tallies };
}

/** 把竖线分列的行拆成去空白的单元格数组（首尾空串由两端的竖线产生，丢掉）。 */
function splitRow(line) {
  const cells = line.split('|');
  if (cells.length > 0 && cells[0].trim() === '') cells.shift();
  if (cells.length > 0 && cells[cells.length - 1].trim() === '') cells.pop();
  return cells.map((cell) => cell.trim());
}

/**
 * 找映射表：表头行必须同时含四个列名。围栏代码块里的竖线行不算（文档里贴的示例别误判成行）。
 * 找到表头后，后续所有竖线行都收下（组件行由「首列是 Kit*」再筛），这样文档里其他辅助表不受影响。
 */
function parseDoc(text) {
  const lines = text.split(/\r?\n/);
  let inFence = false;
  let header = null;
  const rows = [];
  for (let i = 0; i < lines.length; i += 1) {
    const line = lines[i];
    if (/^\s*(```|~~~)/.test(line)) { inFence = !inFence; continue; }
    if (inFence) continue;
    const trimmed = line.trim();
    if (!trimmed.startsWith('|')) continue;
    const cells = splitRow(trimmed);
    if (header === null) {
      const wanted = [COMPONENT_COL].concat(REQUIRED_COLUMNS);
      if (wanted.every((name) => cells.indexOf(name) >= 0)) header = cells;
      continue;
    }
    if (cells.length > 0 && cells.every((cell) => /^:?-{2,}:?$/.test(cell))) continue;
    rows.push({ no: i + 1, cells: cells });
  }
  return { header: header, rows: rows };
}

/** 行里第 index 列（越界返回空串）。 */
function cellAt(cells, index) {
  return index >= 0 && index < cells.length ? cells[index] : '';
}

function main() {
  const wantJson = process.argv.indexOf('--json') >= 0;
  const problems = [];
  const missing = [];
  const extra = [];

  const source = sourceComponents();
  const srcNames = source.components.map((item) => item.name);
  const srcIndex = new Map(source.components.map((item) => [item.name, item.file]));

  let header = null;
  const docRows = [];
  const seen = new Map();
  if (!existsSync(join(ROOT, DOC))) {
    problems.push('缺少 ' + DOC + '（变体映射表是这道门禁的入口）');
  } else {
    const parsed = parseDoc(readFileSync(join(ROOT, DOC), 'utf8'));
    header = parsed.header;
    if (header === null) {
      problems.push(DOC + ' 里找不到映射表表头：需要一张同时含「组件 / MD3 对应 / harmony-next 差异 / 限制或只能人测项」这四列的表');
    } else {
      const colOf = {};
      for (const name of [COMPONENT_COL].concat(REQUIRED_COLUMNS)) colOf[name] = header.indexOf(name);
      for (const row of parsed.rows) {
        const raw = cellAt(row.cells, colOf[COMPONENT_COL]) || row.cells[0] || '';
        const name = String(raw).replace(/`/g, '').trim();
        if (!/^Kit[A-Za-z0-9_]*$/.test(name)) {
          if (name.startsWith('Kit')) problems.push('第 ' + row.no + ' 行的组件名不合规：' + name);
          continue;
        }
        docRows.push({ no: row.no, name: name, cells: row.cells });
        if (seen.has(name)) {
          problems.push('组件行重复：' + name + '（第 ' + seen.get(name) + ' 行与第 ' + row.no + ' 行）');
        } else {
          seen.set(name, row.no);
        }
        if (row.cells.length !== header.length) {
          problems.push('第 ' + row.no + ' 行（' + name + '）列数 ' + row.cells.length + ' != 表头 ' + header.length);
        }
        for (const col of REQUIRED_COLUMNS) {
          const index = colOf[col];
          if (index < 0) continue;
          const cell = cellAt(row.cells, index);
          if (cell === '' || PLACEHOLDER_CELL.test(cell)) {
            problems.push('第 ' + row.no + ' 行（' + name + '）的「' + col + '」列为空（要写实义内容，只写 - / — 也算空）');
          }
        }
      }
    }
  }

  const docNames = docRows.map((row) => row.name);
  const docSet = new Set(docNames);
  const srcSet = new Set(srcNames);
  for (const name of srcNames) {
    if (!docSet.has(name)) missing.push({ component: name, file: srcIndex.get(name) });
  }
  for (const name of new Set(docNames)) {
    if (!srcSet.has(name)) extra.push(name);
  }
  if (missing.length > 0) {
    problems.push('映射表缺 ' + missing.length + ' 行：' + missing.map((item) => item.component).join(', '));
  }
  if (extra.length > 0) {
    problems.push('映射表多 ' + extra.length + ' 行（源码里没有这些 export struct）：' + extra.join(', '));
  }
  if (missing.length > 0 && extra.length === missing.length && extra.length > 0) {
    problems.push('疑似改名：旧名 ' + extra.join(', ') + ' → 新名 ' + missing.map((item) => item.component).join(', ') + '（换名时两处要一起改）');
  }
  if (docRows.length !== srcNames.length) {
    problems.push('行数 ' + docRows.length + ' != 源码组件数 ' + srcNames.length);
  }

  const ok = problems.length === 0;
  const report = {
    ok: ok,
    doc: DOC,
    source: { count: srcNames.length, layers: source.tallies },
    rows: docRows.length,
    columns: header,
    missing: missing,
    extra: extra,
    problems: problems
  };
  if (wantJson) {
    console.log(JSON.stringify(report, null, 2));
  } else if (ok) {
    const layers = source.tallies.map((item) => item.layer + ' ' + item.components).join(' + ');
    console.log('PASS  variants: rows=' + docRows.length + ' source=' + srcNames.length + '（' + layers + '）三列齐全、组件集合一致');
  } else {
    console.log('FAIL  variants: rows=' + docRows.length + ' source=' + srcNames.length + ' missing=' + missing.length + ' extra=' + extra.length + ' problems=' + problems.length);
    for (const problem of problems) console.log('  - ' + problem);
    for (const item of missing) console.log('  - 缺组件行：' + item.component + '（源码 ' + item.file + '）');
    console.log('修法：按源码枚举逐行补齐或删行；三列写实义内容；改名时把「组件」列一起改。改完重跑 node scripts/check-variant-map.mjs');
  }
  process.exit(ok ? 0 : 1);
}

main();
