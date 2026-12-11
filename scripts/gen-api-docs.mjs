#!/usr/bin/env node
/**
 * gen-api-docs.mjs —— 公开 API 文档生成器（docs/api/）+ 漂移门禁（第 12 道）。
 *
 * 为什么需要它：组件对外契约（props / slot / 事件）此前只散在 32 个 .ets 的 @Prop 与头注释里，
 * 调用方要读源码才知道能传什么；手写文档必然漂移。这里从源码机械生成，并把「源码改了没重生文档」
 * 变成可判定的红/绿：--check 生成一份内存版本与 docs/api/ 逐字节比对，不一致即 FAIL 并指出文件。
 *
 * 解析口径（纯 node，零依赖，不引 ArkTS 编译器）：
 *   - 只认 kit/src/main/ets/{atoms,molecules,organisms}/*.ets 里的 export struct（@CustomDialog 的
 *     内部面板结构体不是对外契约，不导出也就不生成页）。
 *   - 成员分类：@BuilderParam → slot；函数类型（=>）→ 事件；@Prop/@Link/@ObjectLink/@Param → props；
 *     @State/@StorageProp/@StorageLink/@Provide/@Consume/private → 内部实现，不上表（页尾注明）。
 *   - 注释先「等长掩码」再解析：块注释 / 行注释（含字符串内的 // 不误判）全部换成空格，行号不变。
 *   - 容错优先：任何成员解析不出来（含对象字面量默认值、装饰器嵌套、不平衡括号）就整件跳过，
 *     页面上写 TODO 并在 --json 的 skipped[] 里列出，宁缺不出错表。
 *   - @Link / @ObjectLink 单独计数（links，#74）：这两类 prop 的官方口径是「必须由父组件用状态变量传入、
 *     禁止本地初始化」，所以默认值列一律写「无默认值」，最小示例必须带父级 @State + $x；
 *     文档行漏写装饰器或漏写「无默认值」同样算红（link-decorator / link-default）。
 *     **links=0 是设计决定（by-design，ADR 0008）而不是空证据**：docs/decisions/0008-unidirectional-binding-only.md
 *     首行的 `binding: unidirectional` 是绑定口径的唯一声明源，源码 @Link|@ObjectLink 计数必须同为 0；
 *     二者不一致即 binding-contradicts-adr FAIL，marker 行缺失同样 FAIL（binding-adr-missing）。
 *     --require-links 在 by-design 下直接 FAIL 并提示「先改 ADR」——要求样本等于要求改裁决，工具不替裁决下判断。
 *
 * 多包（波 3a / #149）：本仓有两个包，各有一份「源码 → 文档」投影——
 *   kit      @arkui-kit/md3      kit/src/main/ets/**                → docs/api/
 *   harmony  @arkui-kit/harmony  packages/harmony/kit-harmony/src/main/ets/** → docs/api-harmony/
 * 同一份解析与渲染逻辑跑两遍（不复刻判据），--check 缺省**两包同时**校验，任一包漂移即 FAIL。
 *
 * 用法：
 *   node scripts/gen-api-docs.mjs                    # 生成/覆盖两包的文档目录
 *   node scripts/gen-api-docs.mjs --pkg harmony      # 只处理一个包（kit|harmony）
 *   node scripts/gen-api-docs.mjs --check             # 只比对两包，不写盘；有漂移/计数不符 → exit 1
 *   node scripts/gen-api-docs.mjs --check --pkg kit   # 只比对 md3
 *   node scripts/gen-api-docs.mjs --check --json
 *   node scripts/gen-api-docs.mjs --check --require-links   # 没有 @Link/@ObjectLink 真实样本即 FAIL
 * 退出码：0=PASS / 1=FAIL。
 */
import { existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
/**
 * 包清单（波 3a / #149）：每包一套「源码根 / 桶导出 / 文档目录」。
 * 顺序即输出顺序；第一个是 md3——它的文档页保持历史形态（页首不加包名行），历史 diff 归零。
 */
const PACKAGES = [
  {
    id: "kit",
    name: "@arkui-kit/md3",
    // S6b-1（ADR 0012 / #209 裁定）：组件页只保留一份、收进 docs/api，源码真源改指唯一实现包。
    // componentRoots 是「组件源码根」，etsRel 保留（token/主题文档仍按风格包取）。
    etsRel: "packages/md3/kit/src/main/ets",
    componentRoots: ["packages/kit/kit/src/main/ets"],
    barrelRel: "packages/kit/kit/Index.ets",
    docsRel: "docs/api",
    headerBadge: false
  },
  {
    id: "harmony",
    name: "@arkui-kit/harmony",
    etsRel: "packages/harmony/kit-harmony/src/main/ets",
    barrelRel: "packages/harmony/kit-harmony/Index.ets",
    docsRel: "docs/api-harmony",
    headerBadge: true,
    // 组件面已收进 docs/api（单实现）；本包只留 README 说明 token / 能力位 / 不承载项差异。
    noComponents: true
  }
];
/** 当前正在处理的包（runPackage 逐个设置；各渲染函数据此取源码根 / 桶导出 / 文档目录）。 */
let ACTIVE = PACKAGES[0];
/** 生成/校验命令：md3 保持历史形态，其余包带 --pkg（--check 缺省即两包一起校验）。 */
const regenCommand = (pkg) => "node scripts/gen-api-docs.mjs" + (pkg.id === PACKAGES[0].id ? "" : " --pkg " + pkg.id);
const LAYERS = ["atoms", "molecules", "organisms"];
const LAYER_LABEL = { atoms: "atoms（原子）", molecules: "molecules（分子）", organisms: "organisms（有机体）" };
const PUBLIC_DECORATORS = new Set(["Prop", "Link", "ObjectLink", "Param", "Require", "PropRef"]);
const SLOT_DECORATORS = new Set(["BuilderParam"]);
const INTERNAL_DECORATORS = new Set([
  "State", "Local", "StorageProp", "StorageLink", "Provide", "Consume", "Track", "Watch", "Builder"
]);

/** @Link / @ObjectLink：父组件必传（官方限制条件「禁止本地初始化」），所以「无默认值」是常态。 */
const LINK_DECORATORS = new Set(["Link", "ObjectLink"]);

/** 绑定口径的唯一声明源：ADR 0008 的 `binding: unidirectional` 标记行（#83）。 */
const BINDING_ADR_REL = "docs/decisions/0008-unidirectional-binding-only.md";
const BINDING_ADR = join(ROOT, BINDING_ADR_REL);
const EXPECTED_BINDING = "unidirectional";

/** 读 ADR 0008 的 `binding: <value>` 标记行；返回 { found, value, reason }。缺行 = 口径失源，由调用方判红。 */
function readBindingMarker() {
  if (!existsSync(BINDING_ADR)) return { found: false, value: null, reason: "ADR 文件不存在（" + BINDING_ADR_REL + "）" };
  const lines = readFileSync(BINDING_ADR, "utf8").split("\n");
  for (const raw of lines) {
    const m = /^binding:\s*([A-Za-z][A-Za-z-]*)\s*$/.exec(raw.trim());
    if (m) return { found: true, value: m[1], reason: "" };
  }
  return { found: false, value: null, reason: "缺 `binding: <value>` 标记行" };
}

const json = process.argv.includes("--json");
const checkOnly = process.argv.includes("--check");
/** 要求真实 @Link 样本：by-design（ADR 0008）下这是「要求改裁决」，直接 FAIL 并提示先改 ADR（#83 收窄 #74）。 */
const requireLinks =
  process.argv.includes("--require-links") || /^(1|true|yes)$/i.test(process.env.API_DOCS_REQUIRE_LINKS || "");

/* ---------- 文本工具 ---------- */

/** 注释等长掩码：块注释 / 行注释换成空格，换行保留（行号与偏移不变）。字符串内的 // 不误判。 */
function maskComments(text) {
  let out = "";
  let i = 0;
  let state = "code";
  const TICK = String.fromCharCode(96);
  while (i < text.length) {
    const ch = text[i];
    const nx = text[i + 1];
    if (state === "code") {
      if (ch === "/" && nx === "/") {
        state = "line";
        out += "  ";
        i += 2;
        continue;
      }
      if (ch === "/" && nx === "*") {
        state = "block";
        out += "  ";
        i += 2;
        continue;
      }
      if (ch === TICK) state = "tpl";
      else if (ch === "'") state = "sq";
      else if (ch === '"') state = "dq";
      out += ch;
      i++;
      continue;
    }
    if (state === "line") {
      if (ch === "\n") {
        state = "code";
        out += "\n";
      } else out += " ";
      i++;
      continue;
    }
    if (state === "block") {
      if (ch === "*" && nx === "/") {
        state = "code";
        out += "  ";
        i += 2;
        continue;
      }
      out += ch === "\n" ? "\n" : " ";
      i++;
      continue;
    }
    if (ch === "\\") {
      out += ch + (nx === undefined ? "" : nx);
      i += 2;
      continue;
    }
    if ((state === "sq" && ch === "'") || (state === "dq" && ch === '"') || (state === "tpl" && ch === TICK)) {
      state = "code";
    }
    out += ch;
    i++;
  }
  return out;
}

/** 取 start 之前紧邻的块注释正文（没有则空串）。 */
function docBefore(orig, start) {
  let i = start - 1;
  while (i >= 0 && /\s/.test(orig[i])) i--;
  if (i < 1) return "";
  if (!(orig[i] === "/" && orig[i - 1] === "*")) return "";
  const close = i - 1;
  const open = orig.lastIndexOf("/*", close - 1);
  if (open < 0) return "";
  const body = orig
    .slice(open + 2, close)
    .split(/\r?\n/)
    .map((line) => line.replace(/^\s*\*+\s?/, "").trim())
    .join(" ")
    .replace(/\s+/g, " ")
    .trim();
  return body;
}

/** 注释正文的第一段（空行分段），用于页面导语。 */
function firstParagraph(orig, start) {
  let i = start - 1;
  while (i >= 0 && /\s/.test(orig[i])) i--;
  if (i < 1 || !(orig[i] === "/" && orig[i - 1] === "*")) return "";
  const close = i - 1;
  const open = orig.lastIndexOf("/*", close - 1);
  if (open < 0) return "";
  const lines = orig
    .slice(open + 2, close)
    .split(/\r?\n/)
    .map((line) => line.replace(/^\s*\*+\s?/, ""));
  const para = [];
  for (const line of lines) {
    if (line.trim() === "") {
      if (para.length > 0) break;
      continue;
    }
    para.push(line.trim());
  }
  return para.join(" ").replace(/\s+/g, " ").trim();
}

const collapse = (s) => String(s).replace(/\s+/g, " ").trim();
const cell = (s) => collapse(s).replace(/\|/g, "\\|");
const code = (s) => String.fromCharCode(96) + collapse(s) + String.fromCharCode(96);

/* ---------- 成员解析 ---------- */

/** 消费开头的 @Decorator(...)，返回 { decos, rest }；括号按深度配平。 */
function splitDecorators(chunk) {
  const decos = [];
  let rest = chunk;
  for (;;) {
    const m = /^\s*@([A-Za-z_$][\w$]*)\s*/.exec(rest);
    if (!m) break;
    const name = m[1];
    let after = rest.slice(m[0].length);
    let arg = "";
    if (after.trimStart().startsWith("(")) {
      const lead = after.length - after.trimStart().length;
      let depth = 0;
      let end = -1;
      for (let k = lead; k < after.length; k++) {
        if (after[k] === "(") depth++;
        else if (after[k] === ")") {
          depth--;
          if (depth === 0) {
            end = k;
            break;
          }
        }
      }
      if (end < 0) return { decos, rest, error: "装饰器括号不平衡" };
      arg = after.slice(lead + 1, end).trim();
      after = after.slice(end + 1);
    }
    decos.push({ name, arg });
    rest = after;
  }
  return { decos, rest };
}

/**
 * 拆一条属性声明 → { name, optional, type, defaultText }；拆不出返回 null。
 * 不能用正则的「第一个 = 」分隔：函数类型 (v: string) => void 里的 => 也含 =，
 * 所以按深度扫描，取「最后一个非 => 的顶层 =」当赋值号，第一个顶层 : 当类型分隔。
 */
function parseDecl(text) {
  const rest = text.replace(/;\s*$/, "");
  let depth = 0;
  let colon = -1;
  let lastEq = -1;
  for (let i = 0; i < rest.length; i++) {
    const ch = rest[i];
    if (ch === "(" || ch === "[" || ch === "{") depth++;
    else if (ch === ")" || ch === "]" || ch === "}") depth--;
    else if (ch === ":" && depth === 0 && colon < 0) colon = i;
    else if (ch === "=") {
      if (rest[i + 1] === ">") continue;
      if (rest[i - 1] === "=" || rest[i - 1] === "!" || rest[i - 1] === "<" || rest[i - 1] === ">") continue;
      if (depth === 0) lastEq = i;
    }
  }
  if (colon < 0) return null;
  const head = rest.slice(0, colon);
  const m = /^\s*(?:(?:private|public|protected|readonly|static|declare|abstract)\s+)*([A-Za-z_$][\w$]*)\s*(\??)\s*$/.exec(head);
  if (!m) return null;
  const hasDefault = lastEq > colon;
  const type = collapse(rest.slice(colon + 1, hasDefault ? lastEq : rest.length));
  const def = hasDefault ? collapse(rest.slice(lastEq + 1)) : "";
  if (type === "") return null;
  return { name: m[1], optional: m[2] === "?", type, defaultText: hasDefault && def !== "" ? def : null };
}
const METHOD_RE =
  /^\s*(?:(?:private|public|protected|readonly|static|declare|abstract)\s+)*[A-Za-z_$][\w$]*\s*(?:<[^>]*>)?\s*\(/;

const isFuncType = (type) => type.indexOf("=>") >= 0;

/** 跳过字符串字面量（含转义），返回收尾引号的下标；未闭合返回 -1。 */
function skipString(text, from) {
  const quote = text[from];
  for (let i = from + 1; i < text.length; i++) {
    if (text[i] === "\\") {
      i++;
      continue;
    }
    if (text[i] === quote) return i;
  }
  return -1;
}

/**
 * 把 struct 体切成顶层成员块。三种收尾：
 *   1) 方法 / @Builder / build() 的块体 —— 见到 { 且前文是方法签名时，吞到配平 } 结束；
 *   2) 属性声明 —— 顶层 ; 结束（默认值里的对象字面量 / 箭头函数体都在深度内，不会误切）；
 *   3) 字符串里的 { } ; 全部跳过（否则 确定 之类的中文引号内容会把结构切坏）。
 */
function splitMembers(maskedBody) {
  const chunks = [];
  let depth = 0;
  let start = 0;
  for (let i = 0; i < maskedBody.length; i++) {
    const ch = maskedBody[i];
    if (ch === '"' || ch === "'" || ch === BT) {
      const close = skipString(maskedBody, i);
      if (close < 0) return { error: "字符串未闭合（第 " + i + " 字符）" };
      i = close;
      continue;
    }
    if (depth > 0) {
      if (ch === "{") depth++;
      else if (ch === "}") depth--;
      continue;
    }
    if (ch === "{") {
      const before = splitDecorators(maskedBody.slice(start, i)).rest;
      if (METHOD_RE.test(before)) {
        let d = 1;
        let k = i + 1;
        for (; k < maskedBody.length; k++) {
          if (maskedBody[k] === "{") d++;
          else if (maskedBody[k] === "}") {
            d--;
            if (d === 0) break;
          }
        }
        if (k >= maskedBody.length) return { error: "方法块括号不平衡" };
        chunks.push({ text: maskedBody.slice(start, k + 1), offset: start });
        start = k + 1;
        i = k;
        continue;
      }
      depth = 1;
      continue;
    }
    if (ch === "}") return { error: "struct 体括号不平衡（多余的 }）" };
    if (ch === ";") {
      chunks.push({ text: maskedBody.slice(start, i + 1), offset: start });
      start = i + 1;
    }
  }
  if (depth !== 0) return { error: "struct 体括号不平衡" };
  const tail = maskedBody.slice(start).trim();
  if (tail !== "" && tail.indexOf(":") > 0) chunks.push({ text: maskedBody.slice(start), offset: start });
  return { chunks };
}

/**
 * 解析一个 export struct → { ok, props[], slots[], events[], internal[], reasons[] }。
 * 成员顺序 = 源码声明顺序。
 */
function parseStruct(orig, masked, structStart) {
  const braceIdx = masked.indexOf("{", structStart);
  if (braceIdx < 0) return { ok: false, reasons: ["找不到 struct 体起始 {"] };
  let depth = 0;
  let bodyEnd = -1;
  for (let i = braceIdx; i < masked.length; i++) {
    if (masked[i] === "{") depth++;
    else if (masked[i] === "}") {
      depth--;
      if (depth === 0) {
        bodyEnd = i;
        break;
      }
    }
  }
  if (bodyEnd < 0) return { ok: false, reasons: ["struct 体括号不平衡"] };
  const body = masked.slice(braceIdx + 1, bodyEnd);
  const bodyOffset = braceIdx + 1;
  const lineAt = (offset) => orig.slice(0, offset).split("\n").length;

  const split = splitMembers(body);
  if (split.error) return { ok: false, reasons: [split.error] };

  const props = [];
  const slots = [];
  const events = [];
  const internal = [];
  const reasons = [];

  for (const chunk of split.chunks) {
    const raw = chunk.text;
    if (raw.trim() === "") continue;
    // 掩码后注释全是空格，所以「第一个非空白字符」就是装饰器 / 成员名的位置；
    // 注释要从这个位置往回找，而不是从上一成员的 ; 之后（那里是 ; 本身）。
    const lead = raw.length - raw.replace(/^\s+/, "").length;
    const absStart = bodyOffset + chunk.offset + lead;
    const splitDecos = splitDecorators(raw);
    if (splitDecos.error) {
      reasons.push("第 " + lineAt(absStart) + " 行：" + splitDecos.error);
      continue;
    }
    const decos = splitDecos.decos;
    const rest = splitDecos.rest;
    const decoNames = decos.map((d) => d.name);
    if (METHOD_RE.test(rest)) continue;
    const decl = parseDecl(rest);
    if (!decl) {
      if (rest.trim() !== "") reasons.push("第 " + lineAt(absStart) + " 行：无法解析的成员 " + collapse(rest).slice(0, 48));
      continue;
    }
    const member = {
      name: decl.name,
      optional: decl.optional,
      type: decl.type,
      defaultText: decl.defaultText,
      doc: docBefore(orig, absStart),
      decorators: decoNames,
      link: decoNames.some((d) => LINK_DECORATORS.has(d)),
      line: lineAt(absStart)
    };
    if (decoNames.some((d) => SLOT_DECORATORS.has(d))) slots.push(member);
    else if (isFuncType(member.type)) events.push(member);
    else if (decoNames.some((d) => PUBLIC_DECORATORS.has(d)) || (decoNames.length === 0 && !/^\s*private\b/.test(rest))) {
      props.push(member);
    } else if (decoNames.some((d) => INTERNAL_DECORATORS.has(d)) || /^\s*private\b/.test(rest)) {
      internal.push(member);
    } else {
      reasons.push("第 " + lineAt(absStart) + " 行：装饰器组合无法分类（" + decoNames.join(",") + "）");
    }
  }

  return { ok: reasons.length === 0, reasons, props, slots, events, internal };
}

/* ---------- 组件发现 ---------- */

/** 读桶导出：组件名 → { internal, from }。 */
function readBarrel() {
  const file = join(ROOT, ACTIVE.barrelRel);
  const map = new Map();
  if (!existsSync(file)) return map;
  const text = readFileSync(file, "utf8");
  const re = /export\s*\{([^}]*)\}\s*from\s*'([^']+)'([^\n]*)/g;
  let m;
  while ((m = re.exec(text))) {
    const names = m[1].split(",").map((s) => s.trim()).filter(Boolean);
    const internal = /\/\/\s*internal\b/.test(m[3]);
    for (const name of names) map.set(name, { internal, from: m[2] });
  }
  return map;
}

function findComponents() {
  const barrel = readBarrel();
  const found = [];
  if (ACTIVE.noComponents === true) return found;
  const sourceRoot = (ACTIVE.componentRoots && ACTIVE.componentRoots[0]) || ACTIVE.etsRel;
  for (const layer of LAYERS) {
    const dir = join(ROOT, sourceRoot, layer);
    if (!existsSync(dir)) continue;
    for (const name of readdirSync(dir).sort()) {
      if (!name.endsWith(".ets")) continue;
      const file = join(dir, name);
      const orig = readFileSync(file, "utf8");
      const masked = maskComments(orig);
      const re = /export\s+struct\s+([A-Za-z_$][\w$]*)/g;
      let m;
      while ((m = re.exec(masked))) {
        const structName = m[1];
        const anchor = Math.max(masked.lastIndexOf("@Component", m.index), masked.lastIndexOf("@ComponentV2", m.index));
        const docStart = anchor >= 0 ? anchor : m.index;
        found.push({
          structName,
          layer,
          file,
          fileRel: relative(ROOT, file).split("\\").join("/"),
          orig,
          masked,
          structStart: m.index,
          doc: firstParagraph(orig, docStart),
          barrel: barrel.get(structName) || null
        });
      }
    }
  }
  // S6b-1：按入口导出过滤——入口导出了的 struct 才生成文档页。
  // 反向校验（--check 的「多余文件」段）不因此改动：页面变少后它自然要求删掉多余页。
  return found.filter((c) => c.barrel !== null);
}
/* ---------- Markdown 渲染 ---------- */

const BT = String.fromCharCode(96);
const FENCE = BT + BT + BT;

/** KitTopBar → top-bar；用于文件名。 */
const pageName = (structName) =>
  structName
    .replace(/^Kit/, "")
    .replace(/([a-z0-9])([A-Z])/g, "$1-$2")
    .replace(/([A-Z])([A-Z][a-z])/g, "$1-$2")
    .toLowerCase()
    .replace(/^-/, "");

const docFile = (c) => "kit-" + pageName(c.structName) + ".md";

/** 示例里的取值：优先照抄源码默认值；空串/空数组换成可读的示例。 */
function sampleValue(member) {
  if (isFuncType(member.type)) return null;
  const d = member.defaultText;
  const t = member.type;
  if (d === null) return null;
  if (d === "''" || d === '""') {
    if ((t.indexOf("string") >= 0 || t.indexOf("ResourceStr") >= 0) && t.indexOf("[]") < 0) return "'示例'";
    return d;
  }
  if (d === "[]") {
    if (/^string\[\]$/.test(t)) return "['示例一', '示例二']";
    if (/\[\]$/.test(t)) return "[]";
  }
  if (d.charAt(0) === "{" || d.charAt(0) === "[") return null;
  return d;
}

function table(headers, rows) {
  const out = [];
  out.push("| " + headers.join(" | ") + " |");
  out.push("| " + headers.map(() => "---").join(" | ") + " |");
  for (const row of rows) out.push("| " + row.join(" | ") + " |");
  return out.join("\n");
}

/** @Link/@ObjectLink 的类型 → 父级 @State 的示例初值；造不出安全值时返回 null（宁可留 TODO 也不写错示例）。 */
function linkInitial(member) {
  const t = member.type;
  if (t === "number") return "0";
  if (t === "boolean") return "false";
  if (t === "string" || t === "ResourceStr") return "'示例'";
  if (/\[\]$/.test(t)) return "[]";
  return null;
}

function renderExample(c) {
  const lines = ["@Entry", "@Component", "struct Demo {"];
  if (c.parsed.slots.length > 0) {
    for (const s of c.parsed.slots) {
      lines.push("  @Builder " + s.name + "() {");
      lines.push("    Text('内容')");
      lines.push("  }");
      lines.push("");
    }
  }
  const linkProps = c.parsed.props.filter((p) => p.link);
  if (linkProps.length > 0) {
    lines.push("  // @Link 没有默认值：父组件持有状态，子组件通过 $x 建立双向绑定（官方限制：禁止本地初始化）。");
    for (const p of linkProps) {
      const init = linkInitial(p);
      if (init === null) {
        lines.push("  // TODO " + p.name + "：" + p.type + " 需要调用方自己的状态源，这里造不出安全初值。");
        continue;
      }
      lines.push("  @State " + p.name + ": " + p.type + " = " + init + ";");
    }
    lines.push("");
  }
  const args = [];
  for (const p of c.parsed.props) {
    if (p.link) {
      args.push(linkInitial(p) === null ? "      // " + p.name + ": $" + p.name : "      " + p.name + ": $" + p.name);
      continue;
    }
    const v = sampleValue(p);
    if (v !== null) args.push("      " + p.name + ": " + v);
  }
  for (const s of c.parsed.slots) args.push("      " + s.name + ": this." + s.name);
  for (const e of c.parsed.events) args.push("      " + e.name + ": () => {}");
  lines.push("  build() {");
  lines.push("    " + c.structName + "({");
  lines.push(args.join(",\n"));
  lines.push("    })");
  lines.push("  }");
  lines.push("}");
  return lines.join("\n");
}

function renderPage(c) {
  const L = [];
  L.push("<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->");
  L.push("");
  L.push("# " + c.structName);
  L.push("");
  const kind = c.barrel === null ? "未桶导出" : c.barrel.internal ? "internal（非 §4 契约组件，仅演示与库内复用）" : "契约组件";
  L.push("- 层：" + BT + c.layer + BT + " · " + kind);
  if (ACTIVE.headerBadge) {
    L.push("- 包：" + BT + ACTIVE.name + BT + "（与 " + BT + PACKAGES[0].name + BT + " 互斥，props 同名同义；缺项与理由见 " + BT + "shared/contract/index.contract.json" + BT + "）");
  }
  L.push("- 源码：" + BT + c.fileRel + BT + " · 桶导出：" + BT + ACTIVE.barrelRel + BT);
  L.push("- 重新生成：" + BT + regenCommand(ACTIVE) + BT + " · 校验：" + BT + "node scripts/gen-api-docs.mjs --check" + BT);
  L.push("");
  if (!c.parsed.ok) {
    L.push("> **TODO（本页未生成完整接口表）**：解析器无法可靠读取这个组件的成员，为避免输出错表，这里显式跳过。");
    L.push(">");
    for (const r of c.parsed.reasons) L.push("> - " + r);
    L.push(">");
    L.push("> 修法：把成员写法收敛到解析器支持的形状（" + BT + "@Prop name: T = 默认值;" + BT + "），或扩展 " + BT + "scripts/gen-api-docs.mjs" + BT + " 的解析规则。");
    L.push("");
    L.push("## 最小调用示例");
    L.push("");
    L.push("（待补：解析失败，未生成示例。）");
    L.push("");
    return L.join("\n");
  }
  if (c.doc !== "") {
    L.push(c.doc);
    L.push("");
  }
  L.push("## props");
  L.push("");
  if (c.parsed.props.length === 0) L.push("（无）");
  else {
    L.push(
      table(
        ["名称", "类型", "默认值", "装饰器", "说明"],
        c.parsed.props.map((p) => [
          code(p.name),
          code(p.type),
          p.defaultText !== null ? code(p.defaultText) : p.link ? "**无默认值**（父组件必传）" : "—",
          p.decorators.length === 0 ? "—" : p.decorators.map((d) => code("@" + d)).join(" "),
          cell(p.doc) || "—"
        ])
      )
    );
    const linkProps = c.parsed.props.filter((p) => p.link);
    if (linkProps.length > 0) {
      L.push("");
      L.push(
        "> " + BT + "@Link" + BT + " / " + BT + "@ObjectLink" + BT + " 属性**没有默认值**：必须由父组件用状态变量传入（" +
          code(c.structName + "({ " + linkProps[0].name + ": $" + linkProps[0].name + " })") +
          "），不能省略。官方限制与适用性见 " + code("docs/variants.md") + " §4。"
      );
    }
  }
  L.push("");
  L.push("## slot（" + BT + "@BuilderParam" + BT + "）");
  L.push("");
  if (c.parsed.slots.length === 0) L.push("（无）");
  else {
    L.push(
      table(
        ["名称", "签名", "默认值", "说明"],
        c.parsed.slots.map((s) => [
          code(s.name),
          code(s.type),
          s.defaultText === null ? "—" : code(s.defaultText),
          cell(s.doc) || "—"
        ])
      )
    );
    L.push("");
    L.push("> 单槽组件也可以用尾随闭包：" + BT + c.structName + "({ /* props */ }) { /* 内容 */ }" + BT + "。");
  }
  L.push("");
  L.push("## 事件");
  L.push("");
  if (c.parsed.events.length === 0) L.push("（无）");
  else {
    L.push(
      table(
        ["名称", "签名", "说明"],
        c.parsed.events.map((e) => [code(e.name), code(e.type), cell(e.doc) || "—"])
      )
    );
  }
  L.push("");
  L.push("## 最小调用示例");
  L.push("");
  L.push(FENCE + "ets");
  L.push(renderExample(c));
  L.push(FENCE);
  L.push("");
  L.push("> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。");
  if (c.parsed.internal.length > 0) {
    const names = c.parsed.internal.map((it) => BT + it.name + BT).join(" / ");
    L.push(">");
    L.push("> 内部状态（" + names + "）属实现细节，不是对外 API，故不列入上表。");
  }
  L.push("");
  return L.join("\n");
}

function renderReadme(components) {
  const L = [];
  L.push("<!-- 本文件由 scripts/gen-api-docs.mjs 生成，请勿手改。 -->");
  L.push("");
  L.push("# 公开 API 文档" + (ACTIVE.headerBadge ? "（" + ACTIVE.name + "）" : ""));
  L.push("");
  L.push(
    "本目录由 " + BT + regenCommand(ACTIVE) + BT + " 从组件源码生成，**共 " +
      components.length +
      " 个组件**（atoms / molecules / organisms 三层）。每页三张表：props / slot（" + BT + "@BuilderParam" + BT + "）/ 事件，末附一段最小调用示例。"
  );
  if (ACTIVE.headerBadge) {
    L.push("");
    L.push(
      "本目录是 " + BT + ACTIVE.name + BT + " 的源码投影（源码根 " + BT + ACTIVE.etsRel + BT + "，桶导出 " + BT +
        ACTIVE.barrelRel + BT + "）；" + BT + PACKAGES[0].name + BT + " 的对应文档在 " + BT + PACKAGES[0].docsRel +
        BT + "。两包组件 props 同名同义，本包**不提供**的条目与理由见 " + BT + "shared/contract/index.contract.json" + BT +
        " 的 " + BT + "packages.harmony.notProvided" + BT + "。"
    );
  }
  const links = components.reduce(
    (n, c) => n + (c.parsed && c.parsed.ok ? c.parsed.props.filter((p) => p.link).length : 0),
    0
  );
  L.push("");
  L.push(
    "状态绑定样本：" + BT + "@Link" + BT + " / " + BT + "@ObjectLink" + BT + " 真实用例 **" +
      links +
      " 处**" +
      (links === 0
        ? "（" + BT + "by-design" + BT + " —— " + BT + "docs/decisions/0008-unidirectional-binding-only.md" + BT +
          " 已裁决唯一绑定形状为「父 " + BT + "@State" + BT + " + " + BT + "@Prop" + BT + " + 意图回调」，库内不用 " +
          BT + "@Link" + BT + " / " + BT + "@ObjectLink" + BT + " 是**设计决定**，不是空证据；revisit 触发条件见 " +
          BT + "docs/variants.md" + BT + " §4，门禁口径见 " + BT + "docs/ci.md" + BT + " 门禁 12）"
        : "（每处都由父组件的状态变量传入，props 表「默认值」列写「无默认值」）") +
      "。"
  );
  L.push("");
  L.push("漂移判定：" + BT + "node scripts/gen-api-docs.mjs --check" + BT + " —— 源码改了没重生文档、或文档被手改，都会红并指出文件（第 12 道门禁）。");
  if (!ACTIVE.headerBadge) {
    // 能力位与不提供项（S6b-1）：组件页只覆盖 27 个已实现的 struct；官方件承载不了的组件不实现、
    // 由 KitCaps 能力位登记为 false。规格文档 §0.1 的 not-provided 行引用的就是这张表。
    L.push("");
    L.push("## 能力位与不提供项");
    L.push("");
    L.push("组件经 " + BT + "@arkui-kit/core" + BT + " 消费；实现真源是 " + BT + "packages/kit" + BT + "。下面这些组件**不提供实现**（ADR 0012 决定 6：承载不了就不做假实现），消费方按能力位降级：");
    L.push("");
    L.push("| 能力位 | 组件 | 取值 | 依据 |");
    L.push("| --- | --- | --- | --- |");
    const notProvided = [
      ["skeleton", "KitSkeletonBar"],
      ["snackbar", "KitSnackbar"],
      ["cardHeader", "KitCardHeader"],
      ["card", "KitCard"]
    ];
    for (const row of notProvided) {
      L.push("| " + BT + row[0] + BT + " | " + BT + row[1] + BT + " | " + BT + "false" + BT + " | 载体策略表 pool=none（ADR 0009 §2）+ ADR 0012 决定 6 |");
    }
    // S6b-5（裁定 #7608424136 (c)）：waveProgress 不再是「无此形态」，改为 per-style 真值行。
    L.push("| " + BT + "waveProgress" + BT + " | — | " + BT + "true（md3）/ false（harmony）" + BT + " | MD3 进度条默认形态（S6b-5 裁定 (c)）：md3 自绘例外，harmony 走官方线性 |");
    for (const extra of ["indeterminate（Checkbox 三态）"]) {
      L.push("| " + BT + extra.split("（")[0] + BT + " | — | " + BT + "false" + BT + " | 官方件无此形态（ADR 0009 §2） |");
    }
  }
  L.push("");
  L.push("约束：只覆盖 " + BT + "export struct" + BT + "（对外契约）；" + BT + "@CustomDialog" + BT + " 内部面板、" + BT + "@State" + BT + " 等实现细节不上表；解析不可靠的组件整件跳过并在表里标 " + BT + "TODO" + BT + "，不会输出错表。");
  L.push("");
  for (const layer of LAYERS) {
    const list = components.filter((c) => c.layer === layer);
    if (list.length === 0) continue;
    L.push("## " + LAYER_LABEL[layer]);
    L.push("");
    L.push(
      table(
        ["组件", "契约", "props", "slot", "事件", "文档"],
        list.map((c) => {
          const kind = c.barrel === null ? "未桶导出" : c.barrel.internal ? "internal" : "契约";
          const p = c.parsed.ok ? String(c.parsed.props.length) : "TODO";
          const s = c.parsed.ok ? String(c.parsed.slots.length) : "TODO";
          const e = c.parsed.ok ? String(c.parsed.events.length) : "TODO";
          return [code(c.structName), kind, p, s, e, "[" + docFile(c) + "](" + docFile(c) + ")"];
        })
      )
    );
    L.push("");
  }
  return L.join("\n");
}
/* ---------- 文档行数 / 名字断言 ---------- */

const SLOT_HEADING = "## slot（" + BT + "@BuilderParam" + BT + "）";

/** 数出生成结果里某张表的行数（表头不算，分隔行不算）。 */
function tableRowCount(md, sectionHeading) {
  const lines = md.split("\n");
  const at = lines.findIndex((l) => l.trim() === sectionHeading);
  if (at < 0) return 0;
  let rows = 0;
  let headerSeen = false;
  for (let k = at + 1; k < lines.length; k++) {
    const line = lines[k];
    if (line.indexOf("## ") === 0) break;
    if (line.charAt(0) !== "|") {
      if (headerSeen) break;
      continue;
    }
    if (/^\|\s*---/.test(line)) continue;
    if (!headerSeen) {
      headerSeen = true;
      continue;
    }
    rows++;
  }
  return rows;
}

/** 表的行清单 { first, line }（跳过表头与分隔行）。 */
function rowsInTable(md, sectionHeading) {
  const lines = md.split("\n");
  const at = lines.findIndex((l) => l.trim() === sectionHeading);
  if (at < 0) return [];
  const out = [];
  for (let k = at + 1; k < lines.length; k++) {
    const line = lines[k];
    if (line.indexOf("## ") === 0) break;
    if (line.charAt(0) !== "|") continue;
    if (/^\|\s*---/.test(line)) continue;
    const first = line.split("|")[1].trim().split(BT).join("");
    if (first === "名称" || first === "") continue;
    out.push({ first, line });
  }
  return out;
}

/** 表里第一列的名字清单。 */
const namesInTable = (md, sectionHeading) => rowsInTable(md, sectionHeading).map((r) => r.first);

/**
 * 断言「源码声明数 == 文档表格行数」且名字集合一致（缺失 0）；返回问题清单。
 * 既对生成结果断言（防生成器自身漏行），也对磁盘上的旧文档断言（--check 时能点出少了哪个 prop）。
 */
function assertTables(rel, component, md, parsed) {
  const out = [];
  const checks = [
    { section: "## props", list: parsed.props, label: "props" },
    { section: SLOT_HEADING, list: parsed.slots, label: "slot" },
    { section: "## 事件", list: parsed.events, label: "事件" }
  ];
  for (const it of checks) {
    const rows = tableRowCount(md, it.section);
    if (rows !== it.list.length) {
      out.push({ file: rel, component, kind: it.label + "-row-count", detail: "源码 " + it.list.length + " 条，文档 " + rows + " 行" });
      continue;
    }
    const docNames = namesInTable(md, it.section);
    const srcNames = it.list.map((m) => m.name);
    const missing = srcNames.filter((n) => docNames.indexOf(n) < 0);
    const extra = docNames.filter((n) => srcNames.indexOf(n) < 0);
    if (missing.length > 0 || extra.length > 0) {
      out.push({ file: rel, component, kind: it.label + "-name-drift", detail: "缺失 [" + missing.join(",") + "] 多余 [" + extra.join(",") + "]" });
    }
  }
  // @Link / @ObjectLink 的两条硬断言（#74）：装饰器必须写出来、默认值列必须写「无默认值」。
  const linkMembers = parsed.props.filter((m) => m.link);
  if (linkMembers.length > 0) {
    const rows = rowsInTable(md, "## props");
    for (const m of linkMembers) {
      const row = rows.find((r) => r.first === m.name);
      if (!row) continue;
      const decoText = m.decorators.filter((d) => LINK_DECORATORS.has(d)).map((d) => "@" + d);
      if (!decoText.some((d) => row.line.indexOf(d) >= 0)) {
        out.push({ file: rel, component, kind: "link-decorator", detail: m.name + " 是 " + decoText.join("/") + "，文档行没写该装饰器" });
      }
      if (row.line.indexOf("无默认值") < 0) {
        out.push({ file: rel, component, kind: "link-default", detail: m.name + " 是 " + decoText.join("/") + "（不能有默认值），文档默认值列没写「无默认值」" });
      }
    }
  }
  return out;
}

/* ---------- 主流程 ---------- */

/**
 * 跑一个包：把该包源码投影成文档目录，或在 --check 下逐字节比对。
 * 返回 report（字段与单包版一致：components / files / props / slots / events / internal / links /
 * binding / drifted / problems / skipped / warnings），由外层聚合成一次门禁判定。
 */
function runPackage(pkg, checkMode) {
  ACTIVE = pkg;
  const checkOnly = checkMode;
  const docsRel = pkg.docsRel;
  let report;
  try {
  const components = findComponents();
  components.sort((a, b) => LAYERS.indexOf(a.layer) - LAYERS.indexOf(b.layer) || a.structName.localeCompare(b.structName));
  const pages = new Map();
  const problems = [];
  const skipped = [];
  let propTotal = 0;
  let slotTotal = 0;
  let eventTotal = 0;
  let internalTotal = 0;
  let linkTotal = 0;
  const linkProps = [];

  for (const c of components) {
    c.parsed = parseStruct(c.orig, c.masked, c.structStart);
    if (!c.parsed.ok) skipped.push({ component: c.structName, file: c.fileRel, reasons: c.parsed.reasons });
    else {
      propTotal += c.parsed.props.length;
      slotTotal += c.parsed.slots.length;
      eventTotal += c.parsed.events.length;
      internalTotal += c.parsed.internal.length;
      for (const p of c.parsed.props.filter((m) => m.link)) {
        linkTotal++;
        linkProps.push({
          component: c.structName,
          prop: p.name,
          decorator: p.decorators.filter((d) => LINK_DECORATORS.has(d)).map((d) => "@" + d).join(","),
          file: c.fileRel,
          line: p.line
        });
      }
    }
    const md = renderPage(c);
    const rel = docsRel + "/" + docFile(c);
    pages.set(rel, md);
    if (!c.parsed.ok) continue;

    problems.push(...assertTables(rel, c.structName, md, c.parsed));
  }

  pages.set(docsRel + "/README.md", renderReadme(components));

  const drifted = [];
  if (checkOnly) {
    for (const c of components) {
      const rel = docsRel + "/" + docFile(c);
      const abs = join(ROOT, rel);
      if (!existsSync(abs)) {
        drifted.push({ file: rel, reason: "文件缺失（未生成）" });
        continue;
      }
      const onDisk = readFileSync(abs, "utf8");
      if (onDisk !== pages.get(rel)) drifted.push({ file: rel, reason: "内容与源码不一致（源码改了没重跑，或文档被手改）" });
      if (c.parsed.ok) problems.push(...assertTables(rel, c.structName, onDisk, c.parsed));
    }
    const readmeAbs = join(ROOT, docsRel + "/README.md");
    if (!existsSync(readmeAbs)) drifted.push({ file: docsRel + "/README.md", reason: "文件缺失（未生成）" });
    else if (readFileSync(readmeAbs, "utf8") !== pages.get(docsRel + "/README.md")) {
      drifted.push({ file: docsRel + "/README.md", reason: "内容与源码不一致（组件清单变了没重跑）" });
    }
  }
  if (checkOnly && existsSync(join(ROOT, docsRel))) {
    const known = new Set([...pages.keys()].map((p) => p.split("/").pop()));
    for (const name of readdirSync(join(ROOT, docsRel)).sort()) {
      const st = statSync(join(ROOT, docsRel, name));
      if (!st.isFile() || !name.endsWith(".md") || known.has(name)) continue;
      drifted.push({ file: docsRel + "/" + name, reason: "多余文件（对应组件已不存在，应删除）" });
    }
  }

  if (!checkOnly) {
    mkdirSync(join(ROOT, docsRel), { recursive: true });
    for (const [rel, content] of pages) writeFileSync(join(ROOT, rel), content, "utf8");
  }

  // 绑定不变量（#83）：ADR 0008 的 marker 是唯一声明源，源码计数必须与它一致；不一致即红。
  const binding = readBindingMarker();
  const byDesign = binding.found && binding.value === EXPECTED_BINDING;
  if (!binding.found) {
    problems.push({
      file: BINDING_ADR_REL,
      component: "(全部)",
      kind: "binding-adr-missing",
      detail: "绑定口径的声明源缺失：" + binding.reason + "——补回「binding: " + EXPECTED_BINDING + "」（或按新裁决改 marker）后再跑"
    });
  } else if (binding.value === EXPECTED_BINDING && linkTotal !== 0) {
    problems.push({
      file: BINDING_ADR_REL,
      component: "(全部)",
      kind: "binding-contradicts-adr",
      detail: "ADR 0008 声明 binding: unidirectional，但源码 @Link/@ObjectLink 计数 = " + linkTotal +
        "（期望 0）：要么删掉这些 prop，要么同笔改 ADR（marker 改判或新增 ADR 收窄）再动源码"
    });
  } else if (binding.value !== EXPECTED_BINDING && linkTotal === 0) {
    problems.push({
      file: BINDING_ADR_REL,
      component: "(全部)",
      kind: "binding-contradicts-adr",
      detail: "ADR 0008 声明 binding: " + binding.value + "，但源码 @Link/@ObjectLink 计数 = 0——声明与事实不一致"
    });
  }
  const warnings = [];
  if (byDesign && linkTotal === 0) {
    warnings.push(
      "links=0 (by-design, ADR 0008)：@Link / @ObjectLink 槽位库内 0 处是设计决定，不是空证据——ADR 0008 已裁决唯一绑定形状为「父 @State + @Prop + 意图回调」，官方 @Link 禁止本地初始化与本库 props 记法互斥。"
    );
    warnings.push(
      "要改这条口径：先改 " + BINDING_ADR_REL + " 的 binding marker（改判或新增 ADR 收窄它）并同笔改 docs/arkui-kit-spec.md §4.0，再让源码出现 @Link 样本；源码偷偷加 @Link 会被本门禁记成 binding-contradicts-adr。"
    );
  }
  if (requireLinks && linkTotal === 0) {
    problems.push({
      file: "docs/api",
      component: "(全部)",
      kind: "link-no-sample",
      detail: byDesign
        ? "--require-links 要求真实样本，但 ADR 0008 已把绑定定为 unidirectional（by-design）：先改 ADR 0008（marker 改判或新增 ADR）再补样本，工具不替裁决下判断"
        : "--require-links 要求至少 1 处 @Link/@ObjectLink 真实样本，实际 0 处"
    });
  }
  const ok = drifted.length === 0 && problems.length === 0;
  report = {
    ok,
    mode: checkOnly ? "check" : "write",
    components: components.length,
    files: pages.size,
    props: propTotal,
    slots: slotTotal,
    events: eventTotal,
    internal: internalTotal,
    links: linkTotal,
    linkProps,
    binding: binding.found ? binding.value : null,
    bindingAdr: BINDING_ADR_REL,
    byDesign,
    warnings,
    drifted,
    problems,
    skipped
  };
  } catch (err) {
    report = { ok: false, mode: checkOnly ? "check" : "write", error: err && err.stack ? err.stack : String(err) };
  }
  return report;
}

/* ---------- 包选择与聚合输出（波 3a / #149） ---------- */

/** `--pkg kit|harmony`（也认 `--pkg=kit`）；缺省 = 两包都跑 —— --check 因此同时校验两包无漂移。 */
function selectedPackages() {
  const known = PACKAGES.map((p) => p.id).join("|");
  const flag = process.argv.find((a) => a === "--pkg" || a.startsWith("--pkg="));
  if (flag === undefined) return PACKAGES.slice();
  const wanted = flag.startsWith("--pkg=") ? flag.slice("--pkg=".length) : process.argv[process.argv.indexOf(flag) + 1];
  if (typeof wanted !== "string" || wanted === "") throw new Error("--pkg 需要一个包 id（" + known + "）");
  const hit = PACKAGES.find((p) => p.id === wanted);
  if (hit === undefined) throw new Error("--pkg " + wanted + " 不是已知包（" + known + "）");
  return [hit];
}

let runs;
try {
  runs = selectedPackages().map((pkg) => ({ pkg, report: runPackage(pkg, checkOnly) }));
} catch (err) {
  runs = [{ pkg: null, report: { ok: false, mode: checkOnly ? "check" : "write", error: String(err && err.message ? err.message : err) } }];
}

const reports = runs.map((r) => r.report);
const errors = reports.filter((r) => r.error).map((r) => r.error);
const allDrifted = runs.flatMap(({ pkg, report: r }) => (r.drifted || []).map((d) => Object.assign({ pkg: pkg ? pkg.id : "?" }, d)));
const allProblems = runs.flatMap(({ pkg, report: r }) => (r.problems || []).map((p) => Object.assign({ pkg: pkg ? pkg.id : "?" }, p)));
const allSkipped = runs.flatMap(({ pkg, report: r }) => (r.skipped || []).map((s) => Object.assign({ pkg: pkg ? pkg.id : "?" }, s)));
const warnings = [...new Set(reports.flatMap((r) => r.warnings || []))];
const ok = errors.length === 0 && allDrifted.length === 0 && allProblems.length === 0;

/** 链接口径文本：links=0 在 ADR 0008 下是 by-design（与单包版输出一致）。 */
function linksTextOf(report) {
  if (typeof report.links !== "number") return "";
  const bindingText = typeof report.binding === "string" ? " binding=" + report.binding : " binding=(missing)";
  const zero = report.binding === EXPECTED_BINDING ? " links=0 (by-design, ADR 0008)" : " links=0";
  return (report.links === 0 ? zero : " links=" + report.links) + bindingText;
}

function summaryLine(pkg, report) {
  return (
    "api-docs pkg=" + (pkg ? pkg.id : "?") +
    " docs=" + (pkg ? pkg.docsRel : "?") +
    " components=" + report.components +
    " props=" + report.props +
    " slots=" + report.slots +
    " events=" + report.events +
    " internal=" + report.internal +
    linksTextOf(report) +
    " files=" + report.files +
    " drifted=" + (report.drifted || []).length +
    " problems=" + (report.problems || []).length +
    " skipped=" + (report.skipped || []).length
  );
}

const aggregate = {
  ok,
  mode: checkOnly ? "check" : "write",
  packages: runs.map(({ pkg, report }) =>
    Object.assign({ pkg: pkg ? pkg.id : null, name: pkg ? pkg.name : null, docs: pkg ? pkg.docsRel : null }, report)
  ),
  drifted: allDrifted,
  problems: allProblems,
  skipped: allSkipped,
  errors,
  warnings
};
if (json) {
  console.log(JSON.stringify(aggregate, null, 2));
} else if (errors.length > 0) {
  for (const e of errors) console.log("FAIL api-docs " + e);
} else if (ok) {
  const verb = checkOnly ? "PASS" : "WROTE";
  for (const { pkg, report } of runs) console.log(verb + " " + summaryLine(pkg, report));
  for (const s of allSkipped) {
    console.log("  SKIP " + (s.pkg ? s.pkg + "/" : "") + s.component + " (" + s.file + ")：" + (s.reasons || []).join("；"));
  }
} else {
  console.log("FAIL api-docs drifted=" + allDrifted.length + " problems=" + allProblems.length + " packages=" + runs.length);
  for (const d of allDrifted) console.log("  DRIFT " + d.file + "：" + d.reason);
  for (const p of allProblems) console.log("  COUNT " + p.file + " [" + p.kind + "] " + p.detail);
  for (const s of allSkipped) {
    console.log("  SKIP " + (s.pkg ? s.pkg + "/" : "") + s.component + " (" + s.file + ")：" + (s.reasons || []).join("；"));
  }
}

for (const w of warnings) console.log("WARN api-docs " + w);

process.exit(ok ? 0 : 1);
