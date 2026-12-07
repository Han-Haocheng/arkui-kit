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
 *   7) spec §1 分层计数（#99）：docs/arkui-kit-spec.md §1 的「N 个基础组件」「§4.1–§4.19 的 a 个 + §4.20 的 b 个」
 *      与三层计数（atoms / molecules / organisms）必须等于源码枚举与 §4 的实际分层；不一致点名 SPEC_DOC:行号。
 *
 *   8) 文档正文计数（#123）：docs/ 下全部 .md 里「components= / rows= / source= / fields= /
 *      「N 个基础组件」/「N 个 export struct」/「N 个 struct」/「N 个受控组件」/「N 行 == 源码」」
 *      与三层计数（atoms / molecules / organisms）必须等于现算值；围栏代码块里的数字不判（示例不是声明）。
 *
 * 用法：node scripts/check-variant-map.mjs [--json]；退出码 0=PASS / 1=FAIL。
 */
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { dirname, join, relative, resolve, sep } from 'node:path';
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
    const dir = join(ROOT, 'packages/md3/kit/src/main/ets', layer);
    if (!existsSync(dir)) continue;
    const files = readdirSync(dir).filter((name) => name.endsWith('.ets')).sort();
    let count = 0;
    for (const name of files) {
      const rel = 'packages/md3/kit/src/main/ets/' + layer + '/' + name;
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

/* ---------- spec §1 分层计数（#99）：§1 的组件数声明 ⇔ 源码枚举 / §4 分层 ---------- */

const SPEC_SECTION1_RE = /^##\s+1\s+\S/;
const SPEC_TOTAL_RE = /(\d+)\s*个基础组件/;
const SPEC_SPLIT_RE = /的\s*(\d+)\s*个\s*\+\s*§?[\d.]+\s*的\s*(\d+)\s*个/;
const SPEC_LAYERS_RE = /atoms\s*(\d+)\s*[\/／]\s*molecules\s*(\d+)\s*[\/／]\s*organisms\s*(\d+)/i;
const SPEC_TOP_SECTION = '4.20';

/**
 * 解析 §1「分层与依赖方向」里的组件计数：总数 / §4.1–§4.19 与 §4.20 的拆分 / 三层计数（写了才判）。
 * 只扫 §1 一节（到下一个二级标题为止），围栏代码块里的行不参与（§1 目前没有围栏，留作防御）。
 */
function parseSpecCounts(text) {
  const lines = text.split(/\r?\n/);
  let start = -1;
  let end = lines.length;
  for (let i = 0; i < lines.length; i += 1) {
    if (start < 0) {
      if (SPEC_SECTION1_RE.test(lines[i])) start = i;
      continue;
    }
    if (/^##\s/.test(lines[i])) {
      end = i;
      break;
    }
  }
  const found = { total: null, totalLine: null, split: null, splitLine: null, layers: null, layersLine: null };
  if (start < 0) return { section: null, found: found };
  for (let i = start; i < end; i += 1) {
    const line = lines[i];
    const total = SPEC_TOTAL_RE.exec(line);
    if (total !== null && found.total === null) {
      found.total = Number(total[1]);
      found.totalLine = i + 1;
    }
    const split = SPEC_SPLIT_RE.exec(line);
    if (split !== null && found.split === null) {
      found.split = [Number(split[1]), Number(split[2])];
      found.splitLine = i + 1;
    }
    const layers = SPEC_LAYERS_RE.exec(line);
    if (layers !== null && found.layers === null) {
      found.layers = { atoms: Number(layers[1]), molecules: Number(layers[2]), organisms: Number(layers[3]) };
      found.layersLine = i + 1;
    }
  }
  return { section: { start: start + 1, end: end }, found: found };
}

/**
 * §1 分层计数 ⇔ 源码枚举（#99）：① 总数 == export struct 数；② 「§4.1–§4.19 的 a 个 + §4.20 的 b 个」== §4 实际分层；
 * ③ 三层计数（atoms / molecules / organisms，写了才判）== 源码目录计数。不一致一律点名 docs/arkui-kit-spec.md 的行号。
 */
function checkSpecCounts(text, source, specComponents) {
  const problems = [];
  const at = (line) => SPEC_DOC + ':' + line;
  const parsed = parseSpecCounts(text);
  const sourceLayers = { atoms: 0, molecules: 0, organisms: 0 };
  for (const tally of source.tallies) if (tally.layer in sourceLayers) sourceLayers[tally.layer] = tally.components;
  const sourceTotal = source.components.length;
  const result = {
    ok: false,
    total: null,
    split: null,
    layers: null,
    source: { total: sourceTotal, atoms: sourceLayers.atoms, molecules: sourceLayers.molecules, organisms: sourceLayers.organisms },
    section: null,
    lines: { total: null, split: null, layers: null },
    problems: problems
  };
  if (parsed.section === null) {
    problems.push(SPEC_DOC + ' 找不到 §1「分层与依赖方向」——§1 的组件计数是这道门禁的判定对象（#99）');
    return result;
  }
  const found = parsed.found;
  result.section = parsed.section;
  result.total = found.total;
  result.split = found.split;
  result.layers = found.layers;
  result.lines = { total: found.totalLine, split: found.splitLine, layers: found.layersLine };

  if (found.total === null) {
    problems.push(at(parsed.section.start) + '：§1 没有「N 个基础组件」的总数声明（#99）');
  } else if (found.total !== sourceTotal) {
    problems.push(at(found.totalLine) + '：§1 声明 ' + found.total + ' 个基础组件，源码枚举 ' + sourceTotal
      + ' 个（atoms ' + sourceLayers.atoms + ' + molecules ' + sourceLayers.molecules + ' + organisms ' + sourceLayers.organisms + '）');
  }

  if (found.split === null) {
    problems.push(at(parsed.section.start) + '：§1 没有「§4.1–§4.19 的 a 个 + §4.20 的 b 个」的拆分声明（#99）');
  } else {
    let top = 0;
    for (const entry of specComponents.values()) if (entry.no === SPEC_TOP_SECTION) top += 1;
    const rest = specComponents.size - top;
    if (found.split[0] !== rest || found.split[1] !== top) {
      problems.push(at(found.splitLine) + '：§1 写 §4.1–§4.19 的 ' + found.split[0] + ' 个 + §4.20 的 ' + found.split[1]
        + ' 个，§4 实际是 ' + rest + ' + ' + top + '（源码共 ' + sourceTotal + ' 个）');
    } else if (found.split[0] + found.split[1] !== sourceTotal) {
      problems.push(at(found.splitLine) + '：§1 的拆分 ' + found.split[0] + ' + ' + found.split[1] + ' = '
        + (found.split[0] + found.split[1]) + '，与源码枚举 ' + sourceTotal + ' 个不一致');
    }
  }

  if (found.layers !== null) {
    for (const layer of LAYERS) {
      if (found.layers[layer] !== sourceLayers[layer]) {
        problems.push(at(found.layersLine) + '：§1 写 ' + layer + ' ' + found.layers[layer] + ' 个，源码枚举 ' + sourceLayers[layer] + ' 个');
      }
    }
  }

  result.ok = problems.length === 0;
  return result;
}

/** 把一行拆成单元格（按未转义竖线；首尾竖线产生的空串丢掉）。 */
const DOC_ROOT = join(ROOT, 'docs');
const DOC_FENCE_RE = /^\s*```/;
const DOC_LAYERS_RE = /atoms\s*(\d+)\s*[\/／]\s*molecules\s*(\d+)\s*[\/／]\s*organisms\s*(\d+)/g;

/**
 * 文档正文计数（#123）：扫 docs/ 下全部 .md 里「有唯一真值」的计数引用，与现算值对拍。
 * 覆盖：组件总数（components= / rows= / source= / 「N 个基础组件」/「N 个 export struct」/
 * 「N 个 struct」/「N 个受控组件」/「N 行 == 源码」）、三层计数（atoms / molecules / organisms）、
 * §4 字段数（fields=）。围栏代码块里的数字不判（那是示例，不是声明）。
 * 能力边界：不判散文里自由措辞的计数（如「31 个组件」），也不判 props= / events= 这类随组件内部
 * 实现变化的读数——它们没有唯一真值来源，仍按 docs/ci.md §6 的逐行对账口径（#100）人工守。
 */
function docFiles(dir) {
  const out = [];
  if (!existsSync(dir)) return out;
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    if (entry.isDirectory() && entry.name === 'decisions') continue; // decisions/ 只增不改：旧 ADR 里的历史计数不回改
    const full = join(dir, entry.name);
    if (entry.isDirectory()) out.push(...docFiles(full));
    else if (entry.name.endsWith('.md')) out.push(full);
  }
  return out.sort();
}

function checkDocNumbers(componentCount, specFieldCount, tallies) {
  const problems = [];
  const files = docFiles(DOC_ROOT);
  const layerWant = new Map(tallies.map((item) => [item.layer, item.components]));
  const rules = [
    { re: /components=(\d+)/g, want: componentCount, unit: '组件总数' },
    { re: /rows=(\d+)/g, want: componentCount, unit: '组件总数' },
    { re: /source=(\d+)/g, want: componentCount, unit: '组件总数' },
    { re: /fields=(\d+)/g, want: specFieldCount, unit: '§4 字段数' },
    { re: /(\d+)\s*个基础组件/g, want: componentCount, unit: '组件总数' },
    { re: /(\d+)\s*个\s*`?export struct`?/g, want: componentCount, unit: '组件总数' },
    { re: /(\d+)\s*个\s*struct(?![\w])/g, want: componentCount, unit: '组件总数' },
    { re: /(\d+)\s*个受控组件/g, want: componentCount, unit: '组件总数' },
    { re: /(\d+)\s*行\s*==\s*源码/g, want: componentCount, unit: '组件总数' }
  ];
  let checked = 0;
  for (const file of files) {
    const rel = relative(ROOT, file).split(sep).join('/');
    const lines = readFileSync(file, 'utf8').split('\n');
    let fenced = false;
    for (let index = 0; index < lines.length; index += 1) {
      if (DOC_FENCE_RE.test(lines[index])) {
        fenced = !fenced;
        continue;
      }
      if (fenced) continue;
      for (const rule of rules) {
        rule.re.lastIndex = 0;
        let hit;
        while ((hit = rule.re.exec(lines[index])) !== null) {
          checked += 1;
          const got = Number(hit[1]);
          if (got !== rule.want) {
            problems.push(rel + ':' + (index + 1) + '「' + hit[0] + '」与现算「' + rule.unit + '」' + rule.want + ' 不一致');
          }
        }
      }
      DOC_LAYERS_RE.lastIndex = 0;
      let triple;
      while ((triple = DOC_LAYERS_RE.exec(lines[index])) !== null) {
        checked += 1;
        const parts = [['atoms', 1], ['molecules', 2], ['organisms', 3]];
        for (const part of parts) {
          const want = layerWant.get(part[0]);
          const got = Number(triple[part[1]]);
          if (want !== undefined && got !== want) {
            problems.push(rel + ':' + (index + 1) + '「' + triple[0] + '」里 ' + part[0] + '=' + got + '，现算 ' + want);
          }
        }
      }
    }
  }
  return { ok: problems.length === 0, files: files.length, checked: checked, problems: problems };
}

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

function checkSpecContract(source) {
  const problems = [];
  if (!existsSync(join(ROOT, SPEC_DOC))) {
    return { ok: false, components: 0, fields: 0, planned: 0, problems: [SPEC_DOC + ' 不存在（spec 契约是这道门禁的判定对象）'], counts: null };
  }
  const specText = readFileSync(join(ROOT, SPEC_DOC), 'utf8');
  const parsed = parseSpecContract(specText);
  for (const problem of parsed.problems) problems.push(problem);
  const counts = checkSpecCounts(specText, source, parsed.components);
  const api = readApiContracts();
  const plannedComponents = new Set();
  // not-provided（S6b-1）：架构裁决不实现的组件，跳过字段对拍但仍要求可追溯。
  const notProvidedComponents = new Set();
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
    } else if (row.status === 'not-provided') {
      // not-provided（S6b-1 / ADR 0012 决定 6）：组件按架构裁决**不实现**，终态是能力位 false。
      // 与 planned 的区别：planned 是「要实现、必须指向 issue」；not-provided 是「已决定不做」——
      // 因此不进 planned 集合、也不该有源码实现；§4 的 props/事件两行保留为历史契约，跳过字段对拍。
      if (!ISSUE_RE.test(row.issue)) problems.push('§0.1 第 ' + row.line + ' 行：not-provided 缺 issue（' + row.kit + '）——不提供的决定必须可追溯');
      notProvidedComponents.add(row.kit);
    } else if (row.status !== 'implemented') {
      problems.push('§0.1 第 ' + row.line + ' 行：状态只允许 implemented|planned|not-provided，实际「' + row.status + '」（' + row.kit + '）');
    }
  }
  for (const kit of parsed.components.keys()) {
    if (!parsed.registry.some((row) => row.kit === kit)) problems.push('§0.1 未登记组件：' + kit + '（§4 有契约行，登记表缺行）');
  }
  // not-provided 的组件不得有源码实现：(1) 源码若已实现，说明它是 implemented，登记写错了；
  for (const kit of notProvidedComponents) {
    if (api.has(kit)) problems.push('not-provided 但源码已实现：' + kit + '（源码 ' + api.get(kit).page + '；要么改 implemented，要么删实现）');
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
    if (notProvidedComponents.has(kit)) {
      // not-provided：架构裁决不实现，跳过「源码实现 ⇄ §4 契约」的字段对拍（历史契约保留）。
      continue;
    }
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
  return { ok: problems.length === 0 && counts.ok, components: parsed.components.size, fields: fieldTotal, planned: plannedCount, problems: problems, counts: counts };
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

  const spec = checkSpecContract(source);
  const docCounts = checkDocNumbers(srcNames.length, spec.fields, source.tallies);
  const ok = problems.length === 0 && spec.ok && docCounts.ok;
  const report = {
    ok: ok,
    doc: DOC,
    source: { count: srcNames.length, layers: source.tallies },
    rows: docRows.length,
    columns: header,
    missing: missing,
    extra: extra,
    problems: problems,
    spec: { ok: spec.ok, components: spec.components, fields: spec.fields, planned: spec.planned, problems: spec.problems },
    specCounts: spec.counts,
    docCounts: { ok: docCounts.ok, files: docCounts.files, checked: docCounts.checked, problems: docCounts.problems }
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
      const countProblems = spec.counts === null ? [] : spec.counts.problems;
      console.log('FAIL  spec: components=' + spec.components + ' fields=' + spec.fields + ' planned=' + spec.planned + ' fail=' + (spec.problems.length + countProblems.length));
      for (const problem of spec.problems) console.log('  - ' + problem);
      for (const problem of countProblems) console.log('  - ' + problem);
      console.log('修法：§4 的 props / 事件两行必须与源码逐字一致；未落地的组件/字段先在 §0.1 登记 planned 并指向 issue；§1 的「N 个基础组件」与「§4.1–§4.19 / §4.20」拆分必须等于源码枚举与 §4 实际分层。改完重跑 node scripts/check-variant-map.mjs');
    }
    if (spec.counts === null) {
      console.log('FAIL  spec-counts: §1 分层计数未解析（' + SPEC_DOC + ' 不存在）');
    } else if (spec.counts.ok) {
      const layerText = spec.counts.layers === null
        ? ''
        : '（atoms ' + spec.counts.layers.atoms + ' + molecules ' + spec.counts.layers.molecules + ' + organisms ' + spec.counts.layers.organisms + '）';
      const splitText = spec.counts.split === null ? '?' : spec.counts.split[0] + ' + ' + spec.counts.split[1];
      console.log('PASS  spec-counts: §1 ' + spec.counts.total + ' 个 = ' + splitText + layerText);
    } else {
      console.log('FAIL  spec-counts: problems=' + spec.counts.problems.length + '（明细见上面的 FAIL spec 段，逐条带 docs/arkui-kit-spec.md:行号）');
    }
    if (docCounts.ok) {
      console.log('PASS  doc-counts files=' + docCounts.files + ' checked=' + docCounts.checked);
    } else {
      console.log('FAIL  doc-counts files=' + docCounts.files + ' checked=' + docCounts.checked + ' mismatches=' + docCounts.problems.length);
      for (const problem of docCounts.problems) console.log('  - ' + problem);
      console.log('修法：把 docs 里引用的计数改成现算值（组件总数 / 三层计数 / §4 字段数），别手抄；围栏代码块里的示例不判。改完重跑 node scripts/check-variant-map.mjs');
    }
  }
  process.exit(ok ? 0 : 1);
}

main();
