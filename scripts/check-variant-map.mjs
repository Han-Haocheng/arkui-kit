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

 *   5) spec 段（#88）：docs/arkui-kit-spec.md 的 §4 每节 props / 事件两行 == 源码的 props / slot / 事件
 *      （源码侧以 docs/api/kit-*.md 为投影，第 12 道门禁保证它与 @Prop / @BuilderParam / 回调逐字节一致）：
 *      已实现必须逐字一致（改错名字 / 多一个 / 少一个都红），未落地的组件或字段必须在 §0.1 登记 planned 并指向 issue；
 *      失败点名「组件、字段、哪一侧（spec / 源码）」。
 *   6) §0.1 登记表 ↔ §4 双向覆盖：§4 有契约行的组件必须登记、登记的组件必须在 §4 有行、planned 必须带 issue。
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

/* ---------- spec 段（#88）：docs/arkui-kit-spec.md §4 的契约与源码对账 ---------- */

const SPEC_DOC = 'docs/arkui-kit-spec.md';
const API_DIR = join(ROOT, 'docs/api');
const SPEC_SECTION_RE = /^###\s+(4\.\d+)\s+(.+)$/;
const SPEC_ALL_CELL = /^(全部.*|整组件|—|-|–|无)$/;
const ISSUE_RE = /#\d+/;
const TICK = String.fromCharCode(96);

/** 把一行拆成单元格（按未转义竖线；首尾竖线产生的空串丢掉）。 */
function rowCells(line) {
  const cells = line.split(/(?<!\\)\|/);
  if (cells.length > 0 && cells[0].trim() === '') cells.shift();
  if (cells.length > 0 && cells[cells.length - 1].trim() === '') cells.pop();
  return cells.map((cell) => cell.trim().replace(/\\\|/g, '|'));
}

/** 从一格文本里抽字段名：反引号包裹的 name: type / name(...) / name = default。 */
function fieldNamesOf(cell) {
  const names = [];
  const re = new RegExp(TICK + '([^' + TICK + ']+)' + TICK, 'g');
  let hit;
  while ((hit = re.exec(String(cell))) !== null) {
    const text = hit[1].replace(/\*\*/g, '').trim();
    const named = /^([A-Za-z_$][\w$]*)\s*[?!]?\s*(?:\([^)]*\))?\s*[:=]/.exec(text);
    if (named) names.push(named[1]);
  }
  return names;
}

/** 源码侧的公开契约投影：docs/api/kit-*.md 的 props / slot / 事件三张表的名称列（第 12 道门禁保证它与源码逐字节一致）。 */
function readApiContracts() {
  const contracts = new Map();
  if (!existsSync(API_DIR)) return contracts;
  for (const name of readdirSync(API_DIR).sort()) {
    if (!/^kit-[a-z0-9-]+\.md$/.test(name)) continue;
    const text = readFileSync(join(API_DIR, name), 'utf8');
    const kitHit = /^#\s+(Kit[A-Za-z0-9_]+)/m.exec(text);
    if (!kitHit) continue;
    const kit = kitHit[1];
    const srcHit = new RegExp('源码：' + TICK + '([^' + TICK + ']+)' + TICK).exec(text);
    const blocks = {};
    const parts = text.split(/^## /m);
    for (let k = 1; k < parts.length; k += 1) {
      blocks[parts[k].split('\n')[0].trim().replace(/（.*$/, '')] = parts[k].split('\n').slice(1).join('\n');
    }
    const fields = new Set();
    for (const head of ['props', 'slot', '事件']) {
      const rows = String(blocks[head] || '').split('\n').filter((l) => l.trim().startsWith('|'));
      for (const row of rows.slice(2)) {
        const cell = rowCells(row.trim())[0] || '';
        const nameOnly = cell.replace(new RegExp(TICK, 'g'), '').trim();
        if (/^[A-Za-z_$][\w$]*$/.test(nameOnly)) fields.add(nameOnly);
      }
    }
    contracts.set(kit, { kit: kit, page: 'docs/api/' + name, src: srcHit ? srcHit[1] : '', fields: fields });
  }
  return contracts;
}

/** §4 的契约行：组件 → 字段集合；§0.1 的登记表：组件/字段 → implemented|planned + issue。 */
function parseSpecContract(text) {
  const lines = text.split(/\r?\n/);
  const components = new Map();
  const registry = [];
  const problems = [];
  let current = null;
  let table = null;
  let inFence = false;
  const tickless = (value) => String(value || '').replace(new RegExp(TICK, 'g'), '').trim();
  const isSeparator = (cells) => cells.length > 0 && cells.every((cell) => /^:?-{2,}:?$/.test(cell));
  for (let i = 0; i < lines.length; i += 1) {
    const raw = lines[i];
    const line = raw.trim();
    if (/^(\x60{3}|~~~)/.test(line)) { inFence = !inFence; continue; }
    if (inFence) continue;
    const head = SPEC_SECTION_RE.exec(raw);
    if (head) {
      const kitHit = /\bKit[A-Za-z0-9_]+/.exec(head[2]);
      current = { no: head[1], kit: kitHit ? kitHit[0] : '' };
      table = null;
      continue;
    }
    if (/^##\s/.test(raw)) { current = null; table = null; continue; }
    if (!line.startsWith('|')) { table = null; continue; }
    const cells = rowCells(line);
    if (cells.length === 0 || isSeparator(cells)) continue;
    if (table && table.kind === 'registry') {
      const kit = tickless(cells[0]);
      if (!/^Kit[A-Za-z0-9_]+$/.test(kit)) { problems.push('第 ' + (i + 1) + ' 行：§0.1 登记表的组件名不合规：' + String(cells[0] || '')); continue; }
      registry.push({ kit: kit, field: tickless(cells[1]), status: String(cells[2] || '').trim(), issue: String(cells[3] || '').trim(), line: i + 1 });
      continue;
    }
    if (table && table.kind === 'row') {
      const kit = tickless(cells[0]);
      if (!/^Kit[A-Za-z0-9_]+$/.test(kit)) continue;
      const fields = fieldNamesOf(cells[table.propsCol] || '');
      for (const field of fieldNamesOf(cells[table.eventCol] || '')) fields.push(field);
      addSpecComponent(components, problems, kit, table.no || (current ? current.no : '4.20'), fields, i + 1);
      continue;
    }
    if (table && table.kind === 'kv') {
      const key = String(cells[0] || '').trim();
      if ((key === 'props' || key === '事件') && current && current.kit) {
        addSpecComponent(components, problems, current.kit, current.no, fieldNamesOf(cells[1] || ''), i + 1);
      }
      continue;
    }
    if (cells.indexOf('组件') >= 0 && cells.indexOf('状态') >= 0 && cells.indexOf('issue') >= 0) { table = { kind: 'registry' }; continue; }
    if (cells.indexOf('props') >= 0 && (cells.indexOf('名称') >= 0 || cells.indexOf('层') >= 0 || cells.indexOf('状态') >= 0 || cells.indexOf('事件') >= 0)) {
      table = { kind: 'row', propsCol: cells.indexOf('props'), eventCol: cells.indexOf('事件'), no: current ? current.no : '' };
      continue;
    }
    if (cells.indexOf('字段') >= 0 && cells.indexOf('值') >= 0) { table = { kind: 'kv' }; continue; }
  }
  return { components: components, registry: registry, problems: problems };
}

function addSpecComponent(map, problems, kit, no, fields, lineNo) {
  if (map.has(kit)) {
    const prev = map.get(kit);
    if (prev.no !== no) problems.push('§4 同一组件出现两次：' + kit + '（§' + no + ' 第 ' + lineNo + ' 行；§' + prev.no + ' 第 ' + prev.lines[0] + ' 行）——同一组件只许有一张契约表');
    for (const field of fields) prev.fields.add(field);
    prev.lines.push(lineNo);
    return;
  }
  map.set(kit, { kit: kit, no: no, fields: new Set(fields), lines: [lineNo] });
}

function checkSpecContract() {
  const problems = [];
  if (!existsSync(join(ROOT, SPEC_DOC))) {
    return { ok: false, components: 0, fields: 0, planned: 0, problems: [SPEC_DOC + ' 不存在（spec 契约是这道门禁的判定对象）'] };
  }
  const parsed = parseSpecContract(readFileSync(join(ROOT, SPEC_DOC), 'utf8'));
  for (const problem of parsed.problems) problems.push(problem);
  const api = readApiContracts();
  const plannedComponents = new Set();
  const plannedFields = new Map();
  let plannedCount = 0;
  for (const row of parsed.registry) {
    if (row.status === 'planned') {
      plannedCount += 1;
      const label = row.kit + (SPEC_ALL_CELL.test(row.field) ? '' : '.' + row.field);
      if (!ISSUE_RE.test(row.issue)) problems.push('§0.1 第 ' + row.line + ' 行：planned 缺 issue（' + label + '）——登记 planned 必须指向一个 issue');
      if (SPEC_ALL_CELL.test(row.field)) plannedComponents.add(row.kit);
      else {
        if (!plannedFields.has(row.kit)) plannedFields.set(row.kit, new Set());
        plannedFields.get(row.kit).add(row.field);
      }
    } else if (row.status !== 'implemented') {
      problems.push('§0.1 第 ' + row.line + ' 行：状态只允许 implemented|planned，实际「' + row.status + '」（' + row.kit + '）');
    }
  }
  for (const kit of parsed.components.keys()) {
    if (!parsed.registry.some((row) => row.kit === kit)) problems.push('§0.1 未登记组件：' + kit + '（§4 有契约行，登记表缺行）');
  }
  for (const row of parsed.registry) {
    if (!parsed.components.has(row.kit)) problems.push('§0.1 第 ' + row.line + ' 行：登记了 ' + row.kit + ' 但 §4 没有它的契约行');
  }
  let fieldTotal = 0;
  for (const entry of parsed.components.values()) {
    const kit = entry.kit;
    const contract = api.get(kit);
    const plannedComp = plannedComponents.has(kit);
    const plannedSet = plannedFields.get(kit) || new Set();
    fieldTotal += entry.fields.size;
    if (plannedComp) {
      if (contract) problems.push('planned 但源码已实现：' + kit + '（源码 ' + contract.page + '；§0.1 请改 implemented）');
      for (const field of plannedSet) {
        if (!entry.fields.has(field)) problems.push('§0.1 planned 字段不在 §4 契约里：' + kit + '.' + field + '（请从 §0.1 删掉或补进 §4）');
      }
      continue;
    }
    if (!contract) {
      problems.push('§4 有组件 ' + kit + '（§' + entry.no + '）但源码无实现，且 §0.1 未标 planned：请实现，或在 §0.1 登记 planned 并指向 issue');
      continue;
    }
    for (const field of entry.fields) {
      if (!contract.fields.has(field) && !plannedSet.has(field)) problems.push('spec 侧多出字段：' + kit + '.' + field + '（§' + entry.no + '；源码 ' + contract.page + ' 无此 props/slot/事件）');
    }
    for (const field of contract.fields) {
      if (!entry.fields.has(field)) problems.push('源码侧多出字段：' + kit + '.' + field + '（源码 ' + contract.page + '；§' + entry.no + ' 未登记）');
    }
    for (const field of plannedSet) {
      if (contract.fields.has(field)) problems.push('planned 但源码已实现：' + kit + '.' + field + '（§0.1 请改 implemented）');
      else if (!entry.fields.has(field)) problems.push('§0.1 planned 字段不在 §4 契约里：' + kit + '.' + field);
    }
  }
  for (const kit of api.keys()) {
    if (!parsed.components.has(kit)) problems.push('§4 缺组件：' + kit + '（源码 ' + api.get(kit).page + ' 有实现，spec 无契约行）');
  }
  return { ok: problems.length === 0, components: parsed.components.size, fields: fieldTotal, planned: plannedCount, problems: problems };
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

  const spec = checkSpecContract();
  const ok = problems.length === 0 && spec.ok;
  const report = {
    ok: ok,
    doc: DOC,
    source: { count: srcNames.length, layers: source.tallies },
    rows: docRows.length,
    columns: header,
    missing: missing,
    extra: extra,
    problems: problems,
    spec: { ok: spec.ok, components: spec.components, fields: spec.fields, planned: spec.planned, problems: spec.problems }
  };
  if (wantJson) {
    console.log(JSON.stringify(report, null, 2));
  } else {
    if (problems.length === 0) {
      const layers = source.tallies.map((item) => item.layer + ' ' + item.components).join(' + ');
      console.log('PASS  variants: rows=' + docRows.length + ' source=' + srcNames.length + '（' + layers + '）三列齐全、组件集合一致');
    } else {
      console.log('FAIL  variants: rows=' + docRows.length + ' source=' + srcNames.length + ' missing=' + missing.length + ' extra=' + extra.length + ' problems=' + problems.length);
      for (const problem of problems) console.log('  - ' + problem);
      for (const item of missing) console.log('  - 缺组件行：' + item.component + '（源码 ' + item.file + '）');
      console.log('修法：按源码枚举逐行补齐或删行；三列写实义内容；改名时把「组件」列一起改。改完重跑 node scripts/check-variant-map.mjs');
    }
    if (spec.ok) {
      console.log('PASS  spec: components=' + spec.components + ' fields=' + spec.fields + ' planned=' + spec.planned + ' fail=0');
    } else {
      console.log('FAIL  spec: components=' + spec.components + ' fields=' + spec.fields + ' planned=' + spec.planned + ' fail=' + spec.problems.length);
      for (const problem of spec.problems) console.log('  - ' + problem);
      console.log('修法：§4 的 props / 事件两行必须与源码逐字一致；未落地的组件/字段先在 §0.1 登记 planned 并指向 issue。改完重跑 node scripts/check-variant-map.mjs');
    }
  }
  process.exit(ok ? 0 : 1);
}

main();
