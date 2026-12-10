#!/usr/bin/env node
/**
 * select-style.mjs —— 风格选择 + 适配层生成（参数化版：布局 P0 / #158，#162 加适配层）。
 *
 * 仓里有多套风格包（shared/contract/index.contract.json 的 packages.<id>）。本脚本把 --template <id>
 * 选中的风格灌进 demo 宿主，产出三样生成物：
 *   ① <host>/adapters/kit.generated.ets —— 适配层（#162）：两包「交集」的具名重导出 + 风格无关的
 *      适配层自有成员（KitMode / KitThemeShell / KIT_PALETTES / KIT_CAPS / 主题与材质的风格化入口）。
 *      demo 页面只许经它取组件与主题入口，换风格 = 重新生成本文件 + 重新构建（ADR 0010 §2 / §4）。
 *   ② <host>/nav.generated.ets —— 底栏导航项 = demo/pages.manifest.json 里「exports ⊆ 适配层可见名
 *      且 essentialCaps 全满足」的页；
 *   ③ demo/entry/src/main/resources/base/profile/main_pages.json —— 可用页（同 ②），编译不进去的页不写进路由。
 *   ④ 切模板的落盘面（#168 / #182）：demo/entry/oh-package.json5（消费哪个预构建 HAR）、
 *      demo/build-profile.json5（products[0].runtimeOS；compileSdkVersion 只在 OpenHarmony 写）、
 *      demo/entry/oh-package-lock.json5（按所选 HAR 内层 package/oh-package.json5 的 version 重写）、
 *      demo/templates.json（宿主装了哪些风格包：{"installed":["<id>"]}；第 17 道据此判「依赖集 == installed」）。
 *      **四件必须同源**：依赖、runtimeOS、lock、installed 只要与所选模板有一处不符，--check 就点名是哪一件、差在哪。
 * 并断言：manifest 每页「所需导出 ⊆ 适配层可见名」，缺就 exit 1 点名缺哪些名字；
 * 页的 essentialCaps 在当前风格下不全为 true 时该页移出路由（预期裁剪，不判红，见 PASS 行的 trimmed=）。
 *
 * 为什么靠生成物选风格：ADR 0010 §4 把风格切换从运行时改成编译期——KitStyleId 在各包里收窄成单字面量，
 * 宿主页面统一从适配层取组件，换风格 = 换一个生成文件 + 重新构建。
 *
 * 用法：
 *   node scripts/select-style.mjs --template md3           生成（demo 宿主，md3 风格）
 *   node scripts/select-style.mjs --template harmony       生成（demo 宿主，鸿蒙风格）
 *   node scripts/select-style.mjs --check --template md3   只校验不写盘（demo/build.sh / CI 用这一档）；
 *                                                         同时判 ④ 的四件落盘面是否与所选模板同源
 *   node scripts/select-style.mjs --print-adapters --template harmony   只把适配层内容打到 stdout（第 17 道用）
 *   node scripts/select-style.mjs --host demo              只处理仓根 demo 宿主（唯一宿主）
 *   node scripts/select-style.mjs --check                  不给 --template 时按历史口径跑（demo=md3 一支）
 * 退出码：0=PASS / 1=FAIL。
 *
 * 宿主（--host 取 id 或 ETS 目录路径）：
 *   - demo（唯一宿主，单宿主方向）：出 ①②③④。
 *   第二个宿主 harmony-demo（packages/harmony/demo）已随布局 P3 / #170 删除，本脚本不再有旧宿主分支。
 *
 * 已知限制：
 *   - --check 只对「落地风格」（CANONICAL_TEMPLATE = md3）做生成物与磁盘的逐字节对账；其它风格只判
 *     「能无违规生成」。因为适配层与 nav / main_pages 是单文件单风格的，仓里同时只能落一种风格。
 *   - 鸿蒙风格变体本笔只保证生成与门禁，不做 demo 构建验证：demo 宿主工程只按 md3 构建
 *     （runtimeOS / 依赖仍是 @arkui-kit/md3）。ElevationLadder.ets 用 md3 独有的 AppTheme.elevation /
 *     KitShadow（contract packages.harmony.notProvided），是 MD3_ONLY_ALLOW 里的唯一豁免文件，其页面由
 *     pages.manifest.json 的 essentialCaps=["elevation"] 在鸿蒙风格下移出路由。
 *   - 切到 harmony 落地态时，第 2/3 道（消费方只许 from '@arkui-kit/md3'）与第 14 道（读 demo lock 的 md3 条目）
 *     按现有判据会红：判据把 demo 消费方钉在 md3，本笔不改门禁逻辑。故整链门禁只在 md3 落地态判，
 *     切完模板验完必须切回 md3 再跑门禁（docs/ci.md 的「切风格模板」一节）。
 */
import { existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CONTRACT_PATH = 'shared/contract/index.contract.json';
const MANIFEST_PATH = 'demo/pages.manifest.json';
const IDENT_RE = /^[A-Za-z_$][A-Za-z0-9_$]*$/;
const ROUTE_RE = /^pages\/[A-Za-z0-9_]+$/;
const SKIP_DIRS = new Set(['build', 'oh_modules', 'node_modules', '.git', '.hvigor', '.preview']);
// 生成物自己当然会 import 包名 / 互相 import，扫描页面 import 时跳过。
const GENERATED = new Set(['kit.generated.ets', 'nav.generated.ets', 'facade.generated.ets']);
// 一条 import 可能跨行（生成物会被格式化工具拆行），所以按 {([\s\S]*?)} 取名字清单。
const IMPORT_RE = /import\s+(?:type\s+)?\{([\s\S]*?)\}\s*from\s*['"]([^'"]+)['"]/g;

// 落地风格：demo 宿主工程只按它构建（oh-package.json5 依赖 @arkui-kit/md3），故只有它与磁盘逐字节对账。
const CANONICAL_TEMPLATE = 'md3';
/**
 * 双包装配模板（W3，Refs #192）：demo 同时装 md3 与 harmony 两套实现，运行期按 'kit.style' 切风格。
 * 它**不是第三个风格包**（contract.packages 里没有 dual），而是「装配面 = 两包」这一档模板：
 *   - 三件落盘面与单包模板同形，只是依赖有两条、runtimeOS 恒 HarmonyOS（鸿蒙包只在 HarmonyOS runtime 下可编）；
 *   - 适配层 / 门面按 md3（canonical）出，但门面分支与 @StorageProp('kit.style') 让两套实现都在产物里；
 *   - templates.json 的 installed 是 ["md3","harmony"]（第 17 道 A 判依赖集 == installed，两包都对得上）。
 * 为什么不直接把 installed 改成两条：单包模板仍要能一键切回（--template md3|harmony 各自一整套），
 * dual 是把「两包同装」这件事显式化成模板，避免「--template 给一个、installed 给两个」两处真源打架。
 */
const DUAL_TEMPLATE = 'dual';
// 适配层生成物相对宿主 ets 的路径。
const ADAPTER_DIR = 'adapters';
const ADAPTER_FILE = 'kit.generated.ets';
// ── 风格门面（W2a / #184）────────────────────────────────────────────────────
// 门面不能放 core：门面要同时引用两包才能 if 分流（if (kitFaceStyle === '<id>') Md3X(...) else HarmonyX(...)），
// 放进 core 就破坏「只装一个不编入」（ADR 0010 §1）。所以门面是按 installed 集合生成的产物：
// 只装一个包时不生成分支（那个 if 恒真，属死代码），装两个时才按 kitFaceStyle 分流。
// 门面只 import installed 里的包——第 17 道 check-contract.mjs 的 C) 段判「门面的 @arkui-kit/* import 集 ⊆ installed」。
const FACADE_FILE = 'facade.generated.ets';

/**
 * 门面全量表（W2b）：两包 exported 交集的**全部组件** 25 个。
 *
 * props 的类型取自两包的**公开 props 声明**（构建产物的 .d.ets 声明投影），不读组件实现正文：
 * 门面只做原样转交，不猜语义、不补兜底实现。W2b 逐组件对拍过两包的 @Prop / @BuilderParam / on* 回调
 * 三个集合并求差：29 个交集组件的公开 props / slots / 事件**逐个同名同型**（差异只出现在 @State 内部态，
 * 不是 props），所以「中性 props」就是这份交集本身，没有任何组件因类型不兼容而退场。
 *
 * 默认值（W2c / #188）：取自 installed 包 `export struct` 成员上写的初值——生成期解析源码
 * （packages/<pkg>/.../src/main/ets），两包一致才采用；不一致或初值依赖运行期计算的字段回落
 * 「类型零值 / 枚举首档」并在生成物里标 no-stable-default。为什么不能只看 .d.ets：它只有类型没有初值。
 *
 * slots 是 @BuilderParam 槽：门面 struct 自己持有一份默认 @Builder，再把 this.<slot> 下传给实现。
 *
 * 异形组件（W2c / #188 起全部并入）：props 带包内专有数组类型的 4 个（KitMenu / KitSectionList /
 * KitNavigationRail / KitNavigationBar）。两包同名的 KitMenuItem[] / KitSection[] / KitNavItem[] 属各自模块的
 * 不同类型、不能直传，故门面 props 改用 `@arkui-kit/core` 的中性数据接口（KitMenuItemData / KitSectionData /
 * KitNavItemData），调用侧逐字段映射成各包同名类型（生成物里的 kitMenuItemDataTo<Pkg> 等）。
 * 中性接口的**单一真源在 core**；门面不能 import core（demo 依赖集 == installed、门面 import ⊆ installed，
 * 第 17 道 A/C1 判据），故生成器把 core 里那段接口原样投影进门面，--check 逐字节对账防漂移。
 */
const FACADE_COMPONENTS = [
  {
    name: 'KitText',
    props: [
      ['content', 'string'],
      ['textScale', 'KitTextScale'],
      ['tone', 'KitTextTone'],
      ['horizontalAlign', 'TextAlign'],
      ['maxTextLines', 'number']
    ],
    slots: [],
    events: []
  },
  {
    name: 'KitIcon',
    props: [
      ['symbol', 'Resource | undefined'],
      ['glyph', 'string'],
      ['iconSize', 'number'],
      ['tone', 'KitTextTone']
    ],
    slots: [],
    events: []
  },
  {
    name: 'KitDivider',
    props: [
      ['vertical', 'boolean'],
      ['insetStart', 'number'],
      ['insetEnd', 'number']
    ],
    slots: [],
    events: []
  },
  {
    name: 'KitButton',
    props: [
      ['label', 'string'],
      ['variant', 'KitButtonVariant'],
      ['isEnabled', 'boolean'],
      ['loading', 'boolean'],
      ['fullWidth', 'boolean']
    ],
    slots: [],
    events: [['onTap', '() => void']]
  },
  {
    name: 'KitBadge',
    props: [
      ['count', 'number'],
      ['maxCount', 'number'],
      ['dot', 'boolean'],
      ['tone', 'KitBadgeTone']
    ],
    slots: [],
    events: []
  },
  {
    name: 'KitSpinner',
    props: [
      ['spinnerSize', 'KitSpinnerSize'],
      ['tone', 'KitTextTone']
    ],
    slots: [],
    events: []
  },
  {
    name: 'KitSwitch',
    props: [
      ['checked', 'boolean'],
      ['onLabel', 'string'],
      ['offLabel', 'string'],
      ['disabled', 'boolean']
    ],
    slots: [],
    events: [['onChange', '(v: boolean) => void']]
  },
  {
    name: 'KitCheckbox',
    props: [
      ['checked', 'boolean'],
      ['indeterminate', 'boolean'],
      ['label', 'ResourceStr'],
      ['disabled', 'boolean']
    ],
    slots: [],
    events: [['onChange', '(v: boolean) => void']]
  },
  {
    name: 'KitRadio',
    props: [
      ['value', 'string'],
      ['selectedValue', 'string'],
      ['label', 'ResourceStr'],
      ['disabled', 'boolean']
    ],
    slots: [],
    events: [['onChange', '(v: string) => void']]
  },
  {
    name: 'KitSlider',
    props: [
      ['value', 'number'],
      ['min', 'number'],
      ['max', 'number'],
      ['step', 'number'],
      ['disabled', 'boolean']
    ],
    slots: [],
    events: [['onChange', '(v: number) => void'], ['onChangeEnd', '(v: number) => void']]
  },
  {
    name: 'KitCardHeader',
    props: [
      ['title', 'string'],
      ['subtitle', 'string'],
      ['badgeCount', 'number'],
      ['actionLabel', 'string'],
      ['isEnabled', 'boolean']
    ],
    slots: [],
    events: [['onAction', '() => void']]
  },
  {
    name: 'KitFormField',
    props: [
      ['label', 'string'],
      ['value', 'string'],
      ['placeholder', 'string'],
      ['helper', 'string'],
      ['error', 'string'],
      ['isEnabled', 'boolean']
    ],
    slots: [],
    events: [['onChange', '(value: string) => void']]
  },
  {
    name: 'KitSearchField',
    props: [
      ['placeholder', 'string'],
      ['value', 'string'],
      ['isEnabled', 'boolean']
    ],
    slots: [],
    events: [['onChange', '(value: string) => void'], ['onSubmit', '() => void'], ['onClear', '() => void']]
  },
  {
    name: 'KitSegmentedControl',
    props: [
      ['items', 'string[]'],
      ['selectedIndex', 'number'],
      ['isEnabled', 'boolean']
    ],
    slots: [],
    events: [['onSelect', '(index: number) => void']]
  },
  {
    name: 'KitSnackbar',
    props: [
      ['show', 'boolean'],
      ['message', 'ResourceStr'],
      ['actionLabel', 'string'],
      ['duration', 'number']
    ],
    slots: [],
    events: [['onAction', '() => void'], ['onHide', '() => void']]
  },
  {
    name: 'KitChip',
    props: [
      ['label', 'ResourceStr'],
      ['variant', 'KitChipVariant'],
      ['selected', 'boolean'],
      ['isEnabled', 'boolean']
    ],
    slots: [],
    events: [['onTap', '() => void'], ['onToggle', '(selected: boolean) => void']]
  },
  {
    name: 'KitCard',
    props: [
      ['variant', 'KitCardVariant'],
      ['isEnabled', 'boolean'],
      ['selected', 'boolean'],
      ['accessibilityLabel', 'string']
    ],
    slots: ['content'],
    events: [['onTap', '() => void']]
  },
  {
    name: 'KitTopBar',
    props: [
      ['title', 'string'],
      ['showBack', 'boolean'],
      ['backEnabled', 'boolean'],
      ['elevated', 'boolean'],
      ['busy', 'boolean']
    ],
    slots: ['actions'],
    events: [['onBack', '() => void']]
  },
  {
    name: 'KitTabs',
    props: [
      ['tabs', 'string[]'],
      ['activeIndex', 'number'],
      ['boxHeight', 'number']
    ],
    slots: ['content'],
    events: [['onTabChange', '(index: number) => void']]
  },
  {
    name: 'KitBottomSheet',
    props: [
      ['visible', 'boolean'],
      ['title', 'string']
    ],
    slots: ['content'],
    events: [['onClose', '() => void']]
  },
  {
    name: 'KitDialog',
    props: [
      ['visible', 'boolean'],
      ['title', 'string'],
      ['message', 'string'],
      ['confirmLabel', 'string'],
      ['cancelLabel', 'string']
    ],
    slots: [],
    events: [['onConfirm', '() => void'], ['onCancel', '() => void']]
  },
  {
    name: 'KitProgress',
    props: [
      ['value', 'number'],
      ['type', 'KitProgressType'],
      ['strokeWidth', 'number'],
      ['boxSize', 'number'],
      // md3 独有（M3 Expressive 波浪与轨道间隙）：鸿蒙包的 KitProgress 没有这两个 @Prop，
      // 门面按 has() 只把它们转发给 md3（见 makeDefaultResolver.has）；默认值写死中性口径——
      // -1 = 「用包内 token 默认」，0 在 waveAmplitude 上是有语义的「直线」，不能用类型零值兜底。
      ['waveAmplitude', 'number', '-1'],
      ['trackGap', 'number', '-1'],
      ['barHeight', 'number', '0']
    ],
    slots: [],
    events: []
  },
  {
    name: 'KitListItem',
    props: [
      ['title', 'string'],
      ['subtitle', 'string'],
      ['trailing', 'string'],
      ['showChevron', 'boolean'],
      ['showDivider', 'boolean'],
      ['isEnabled', 'boolean'],
      ['selected', 'boolean']
    ],
    slots: [],
    events: [['onItemTap', '() => void']]
  },
  {
    name: 'KitDrawer',
    props: [
      ['open', 'boolean'],
      ['isModal', 'boolean'],
      ['title', 'string']
    ],
    slots: ['content'],
    events: [['onClose', '() => void']]
  },
  {
    name: 'KitSideSheet',
    props: [
      ['open', 'boolean'],
      ['isModal', 'boolean'],
      ['title', 'string'],
      ['sheetWidth', 'number']
    ],
    slots: ['content'],
    events: [['onClose', '() => void']]
  },
  // ── 异形组件（W2c / #188）────────────────────────────────────────────────────
  // 这 4 个的 props 里带包内专有数组类型：门面声明 core 的中性数据接口（*Data[]），调用侧逐字段映射成
  // 各包同名类型。中性接口的字段集合由 core 的同一段接口派生（见 readNeutralDataInterfaces），
  // 生成器据此产出 kitMenuItemDataTo<Pkg> / kitSectionDataTo<Pkg> / kitNavItemDataTo<Pkg> 三个映射器。
  {
    name: 'KitMenu',
    props: [
      ['show', 'boolean'],
      ['items', 'KitMenuItemData[]'],
      ['anchorX', 'number'],
      ['anchorY', 'number'],
      ['minMenuWidth', 'number']
    ],
    slots: [],
    events: [['onSelect', '(index: number) => void'], ['onClose', '() => void']]
  },
  {
    name: 'KitSectionList',
    props: [
      ['sections', 'KitSectionData[]'],
      ['selected', 'string']
    ],
    slots: [],
    events: [['onItemTap', '(title: string, sectionTitle: string) => void']]
  },
  {
    name: 'KitNavigationRail',
    props: [
      ['items', 'KitNavItemData[]'],
      ['selectedIndex', 'number'],
      ['isExpanded', 'boolean'],
      ['showLabels', 'boolean'],
      ['isEnabled', 'boolean']
    ],
    slots: [],
    events: [['onSelect', '(index: number) => void']]
  },
  {
    name: 'KitNavigationBar',
    props: [
      ['items', 'KitNavItemData[]'],
      ['selectedIndex', 'number'],
      ['showLabels', 'boolean'],
      ['isEnabled', 'boolean']
    ],
    slots: [],
    events: [['onSelect', '(index: number) => void']]
  }
];

/**
 * 退场名单：props 里带跨包数据结构数组 = 两包同名但属不同模块类型的数组元素，
 * 门面「原样转交」无法承载（要转就得逐字段写映射，等于在门面里写语义）。
 * 修法二选一：① 在 core 定中性结构（KitMenuItem / KitSection / KitNavItem 的共用形状），两包改为消费 core 类型；
 * ② 门面为这几个件生成字段级转换器（代价：门面不再是纯转交，需要逐字段对拍测试）。
 */
const FACADE_EXCLUDED = new Map([
  // W2c / #188 起清空：4 个异形组件改用 core 的中性数据接口 + 门面字段映射接进门面（见上方注释）。
  // 保留这个常量是为了头部注释与 FACADE_COMPONENTS 的「覆盖范围」仍按同一处真源描述（空表 = 无退场项）。
]);

/**
 * 门面 props 里出现的包内枚举成员表（两包同名枚举成员集合一致，W2b 已逐枚对拍）。
 * 用途二：① 取中性默认值（枚举首档）；② 双包装配时按成员名生成 <Enum>To<Prefix> 转换器。
 */
const ENUM_MEMBERS = {
  KitBadgeTone: ['Error', 'Primary'],
  KitButtonVariant: ['Filled', 'Tonal', 'Outlined', 'Text', 'Elevated'],
  KitSpinnerSize: ['Small', 'Large'],
  KitTextScale: [
    'LabelSmall',
    'BodyMedium',
    'TitleMedium',
    'TitleLarge',
    'HeadlineSmall',
    'DisplayLarge',
    'DisplayMedium',
    'DisplaySmall',
    'HeadlineLarge',
    'HeadlineMedium',
    'TitleSmall',
    'BodyLarge',
    'BodySmall',
    'LabelLarge',
    'LabelMedium'
  ],
  KitTextTone: [
    'OnSurface',
    'OnSurfaceVariant',
    'Primary',
    'Error',
    'OnPrimary',
    'OnSecondaryContainer',
    'OnErrorContainer'
  ],
  KitChipVariant: ['Assist', 'Filter'],
  KitCardVariant: ['Filled', 'Elevated', 'Outlined'],
  KitProgressType: ['Linear', 'LinearIndeterminate', 'Ring']
};

/** 非「首档」的枚举默认值（保持 W2a 试点已有的取值，避免整份生成物无意义 diff）。 */
const ENUM_DEFAULT = { KitTextScale: 'BodyMedium', KitTextTone: 'OnSurface' };

// ── 门面 props 的真实默认值（W2c / #188）─────────────────────────────────────
// 门面恒把每个 prop 传给实现，所以「没显式传值时生效的是门面的默认值」。取「类型零值 / 枚举首档」会与包内真实
// 默认错配（实测：KitButton.isEnabled 包内 true → 门面 false 等于默认禁用；KitBadge.maxCount 包内 99 →
// 门面 0 会把 50 显示成「0+」）。初值只在源码里（.d.ets 只有类型），故这里解析 packages/<pkg> 的源码。
const PACKAGE_SRC_ROOTS = {
  md3: 'packages/md3/kit/src/main/ets',
  harmony: 'packages/harmony/kit-harmony/src/main/ets'
};

/** 成员行可能叠多个装饰器（实测 @Prop @Watch('…')）：逐个剥掉，只记它带没带 @Prop。 */
const MEMBER_DECO_RE =
  /^(?:@(?:Prop|State|Link|ObjectLink|Provide|Consume|BuilderParam|StorageProp|StorageLink|Watch|Require|Track)(?:\([^()]*\))?\s*)+/;

/** 可原样写进门面的初值：字面量、枚举成员、数组字面量。其余（方法调用 / this.* / 常量引用）算不稳定。 */
const STABLE_DEFAULT_RE =
  /^(?:-?\d+(?:\.\d+)?|'(?:[^'\\]|\\.)*'|true|false|undefined|\[[^\]]*\]|[A-Z][A-Za-z0-9_$]*\.[A-Za-z0-9_$]+)$/;

/** 门面中性数据接口 → 包内目标类型：映射器按目标类型名逐包生成（W2c 的 4 个异形组件）。 */
const NEUTRAL_ARRAY_TYPES = {
  'KitMenuItemData[]': { target: 'KitMenuItem', fn: 'kitMenuItemDataTo' },
  'KitSectionData[]': { target: 'KitSection', fn: 'kitSectionDataTo' },
  'KitNavItemData[]': { target: 'KitNavItem', fn: 'kitNavItemDataTo' }
};

/** core 里中性数据接口段的 marker：门面不许 import core，故由生成器把这段原样投影进门面（单一真源仍是 core）。 */
const NEUTRAL_DATA_FILE = 'packages/core/kit-core/Index.ets';
const NEUTRAL_DATA_BEGIN = '// ──────────── 门面中性数据接口（开始）────────────';
const NEUTRAL_DATA_END = '// ──────────── 门面中性数据接口（结束）────────────';

/** 递归收集某包源码树里的 .ets（跳过 build / oh_modules 等，SKIP_DIRS 与页面扫描同源）。 */
function walkEtsFiles(dir, out) {
  if (!existsSync(dir)) return out;
  for (const name of readdirSync(dir)) {
    if (SKIP_DIRS.has(name)) continue;
    const p = join(dir, name);
    if (statSync(p).isDirectory()) walkEtsFiles(p, out);
    else if (name.endsWith('.ets')) out.push(p);
  }
  return out;
}

/**
 * pkgId → Map<structName, Map<propName, { expr, stable }>>。
 * 只读 export struct 的成员声明区（顶格 } 结束），不看方法体：初值必须在成员声明上。
 * 只看 @Prop：@State / @StorageProp / @BuilderParam / plain on* 都不是调用方 prop。
 */
function readPropDefaults(pkgId) {
  const root = PACKAGE_SRC_ROOTS[pkgId];
  const table = new Map();
  if (root === undefined) return table;
  for (const file of walkEtsFiles(join(ROOT, root), [])) {
    const lines = readFileSync(file, 'utf8').split('\n');
    for (let i = 0; i < lines.length; i += 1) {
      const head = lines[i].match(/^\s*export\s+struct\s+([A-Za-z_$][\w$]*)\s*\{/);
      if (head === null) continue;
      const props = new Map();
      for (let j = i + 1; j < lines.length; j += 1) {
        if (/^\}/.test(lines[j])) break;
        let text = lines[j].trim();
        if (text === '' || text.startsWith('//') || text.startsWith('/*') || text.startsWith('*')) continue;
        const deco = text.match(MEMBER_DECO_RE);
        const decorators = deco === null ? '' : deco[0];
        if (decorators !== '') text = text.slice(decorators.length).trim();
        if (decorators.indexOf('@Prop') < 0) continue;
        const member = text.match(/^([A-Za-z_$][\w$]*)\??\s*:\s*(.+)$/);
        if (member === null) continue;
        const eq = member[2].indexOf(' = ');
        if (eq < 0) {
          props.set(member[1], { expr: '<no-initializer>', stable: false });
          continue;
        }
        const expr = member[2].slice(eq + 3).replace(/;.*$/, '').replace(/\s*\/\/.*$/, '').trim();
        props.set(member[1], { expr: expr, stable: STABLE_DEFAULT_RE.test(expr) });
      }
      table.set(head[1], props);
    }
  }
  return table;
}

/** core 的中性数据接口段（原样文本 + 逐接口字段表）：门面投影与映射器都以它为源。 */
function readNeutralData() {
  const text = readTextIfExists(NEUTRAL_DATA_FILE);
  if (text === null) fail([NEUTRAL_DATA_FILE + ' 不存在：门面中性数据接口的投影源没了']);
  const begin = text.indexOf(NEUTRAL_DATA_BEGIN);
  const end = text.indexOf(NEUTRAL_DATA_END);
  if (begin < 0 || end < 0 || end <= begin) {
    fail([NEUTRAL_DATA_FILE + ' 缺少中性数据接口 marker 段（以「' + NEUTRAL_DATA_BEGIN + '」开头、「' + NEUTRAL_DATA_END + '」结尾）']);
  }
  const body = text.slice(begin + NEUTRAL_DATA_BEGIN.length, end).replace(/^\n+/, '').replace(/\s+$/, '');
  const fields = new Map();
  const lines = body.split('\n');
  for (let i = 0; i < lines.length; i += 1) {
    const head = lines[i].match(/^export\s+interface\s+([A-Za-z_$][\w$]*)\s*\{/);
    if (head === null) continue;
    const list = [];
    for (let j = i + 1; j < lines.length; j += 1) {
      const line = lines[j].trim();
      if (line === '}') break;
      if (line === '' || line.startsWith('//')) continue;
      const m = line.match(/^([A-Za-z_$][\w$]*)(\??)\s*:\s*(.+)$/);
      if (m !== null) list.push({ name: m[1], optional: m[2] === '?', type: m[3].trim() });
    }
    fields.set(head[1], list);
  }
  return { text: body, fields: fields };
}

/**
 * 门面某个 prop 的中性默认值：已装各包都稳定且逐字相同时才采用。
 * 返回 { expr } 或 { reason }——reason 会写成生成物里的 no-stable-default 注释，并回落类型零值。
 */
function makeDefaultResolver(installed) {
  const tables = new Map();
  for (const id of installed) tables.set(id, readPropDefaults(id));
  function resolve(componentName, propName) {
    const seen = [];
    for (const id of installed) {
      const structProps = tables.get(id).get(componentName);
      if (structProps === undefined) return { reason: id + ' 包缺 export struct ' + componentName };
      const found = structProps.get(propName);
      if (found === undefined) return { reason: id + ' 包的 ' + componentName + ' 没有 @Prop ' + propName };
      if (!found.stable) return { reason: id + ' 包的初值不是字面量（' + found.expr + '）' };
      seen.push(found.expr);
    }
    for (const expr of seen) if (expr !== seen[0]) return { reason: '两包初值不一致（' + seen.join(' / ') + '）' };
    return { expr: seen[0] };
  }
  /**
   * 某包是否声明了该 prop：门面的中性 props 只在「目标包真的有它」时才转发。
   * 为什么需要：md3 独有的能力（如 KitProgress 的波浪 --waveAmplitude / trackGap）若照旧无脑转发，
   * 鸿蒙包的 KitProgress 没有这些 @Prop，dual/harmony 档生成物会编译不过；而鸿蒙包按 ADR 0010 不补这些能力。
   */
  function has(id, componentName, propName) {
    const structProps = tables.get(id).get(componentName);
    if (structProps === undefined) return false;
    return structProps.has(propName);
  }
  return { resolve: resolve, has: has };
}

/** 两包之外、由 ArkUI 提供的枚举：同一类型，双包装配时不需要转换。 */
const ARKUI_TYPES = new Set(['TextAlign', 'ResourceStr', 'Resource']);

/** 门面里用到的枚举类型（从表里现算，避免和 ENUM_MEMBERS 脱钩）。 */
const FACADE_ENUM_TYPES = (() => {
  const seen = [];
  for (const pilot of FACADE_COMPONENTS) {
    for (const p of pilot.props) {
      const t = p[1];
      if (ENUM_MEMBERS[t] !== undefined && seen.indexOf(t) < 0) seen.push(t);
    }
  }
  return seen;
})();

/** 中性默认值：类型零值 / 枚举首档 / undefined / 空数组 / 空回调。 */
function defaultOfProp(type) {
  if (ENUM_DEFAULT[type] !== undefined) return type + '.' + ENUM_DEFAULT[type];
  if (ENUM_MEMBERS[type] !== undefined) return type + '.' + ENUM_MEMBERS[type][0];
  if (type === 'TextAlign') return 'TextAlign.Start';
  if (type === 'string') return "''";
  if (type === 'ResourceStr') return "''";
  if (type === 'boolean') return 'false';
  if (type === 'number') return '0';
  if (type.endsWith('| undefined')) return 'undefined';
  if (type.endsWith('[]')) return '[]';
  if (type.indexOf('=>') >= 0) return '() => {}';
  fail(['门面 props 里有未知类型 ' + JSON.stringify(type) + '：先在 defaultOfProp 登记中性默认值']);
  return "''";
}

/** 包 id → 引用别名前缀：md3 → Md3 / harmony → Harmony。 */
function facadePrefix(id) {
  return id.charAt(0).toUpperCase() + id.slice(1);
}

/** 首字母大写（slot 名 → 默认 @Builder 名）。 */
function capFirst(name) {
  return name.charAt(0).toUpperCase() + name.slice(1);
}

/**
 * 门面要装配的包集合（#184）：以 demo/templates.json 的 installed 为声明面——
 * --template 已在 installed 里就沿用（多装装配），否则按「切模板」语义收敛成 [--template]。
 * 这条规则让 --template harmony 照旧是整套切换，同时手把 installed 改成两包时能生成双包门面
 * （反向自测：installed 加 harmony → 生成物出现 harmony import；改回 → 消失）。
 * 返回值的第 0 项恒等于 --template（canonical），门面用它当 kitFaceStyle 的缺省值。
 */
function facadeInstalledOf(template) {
  // 装配面完全由模板决定（单一真源），不再读磁盘上的 templates.json：
  // 读磁盘会让「--template md3 在 dual 落地态下也生成双包门面」，两处真源打架（--check 也就无法逐字节对账）。
  if (template === DUAL_TEMPLATE) return [CANONICAL_TEMPLATE, 'harmony'];
  return [template];
}

/**
 * 门面 struct 里的一次转交调用：<Prefix><Name>({ ...this })，参序 = props → slots → events。
 * 枚举 prop 在「非 canonical 分支」里经 <Enum>To<Prefix> 转换器过一手：两包同名枚举属各自模块的类型，
 * 直接传会被 ArkTS 判成不同类型（W2a 留下的限制）。
 */
function facadeCallLines(pilot, id, canonical, indent, hasProp) {
  const args = [];
  for (const p of pilot.props) {
    // hasProp 缺省（旧行为）= 全转发；多包装配时按目标包的实际 @Prop 面过滤（见 makeDefaultResolver.has）。
    if (hasProp !== undefined && !hasProp(id, pilot.name, p[0])) continue;
    args.push(p[0]);
  }
  for (const s of pilot.slots) args.push(s);
  for (const e of pilot.events) args.push(e[0]);
  const exprOf = (name) => {
    for (const p of pilot.props) {
      if (p[0] !== name) continue;
      const t = p[1];
      // 中性数据接口数组 → 该包同名类型：逐字段纯数据映射（两包同名数组元素属不同模块类型，不能直传）。
      if (NEUTRAL_ARRAY_TYPES[t] !== undefined) {
        return NEUTRAL_ARRAY_TYPES[t].fn + facadePrefix(id) + '(this.' + name + ')';
      }
      if (id !== canonical && ENUM_MEMBERS[t] !== undefined) {
        return t + 'To' + facadePrefix(id) + '(this.' + name + ')';
      }
      return 'this.' + name;
    }
    return 'this.' + name;
  };
  const lines = [indent + facadePrefix(id) + pilot.name + '({'];
  for (let i = 0; i < args.length; i += 1) {
    lines.push(indent + '  ' + args[i] + ': ' + exprOf(args[i]) + (i === args.length - 1 ? '' : ','));
  }
  lines.push(indent + '})');
  return lines;
}

/**
 * 一个门面 struct：中性 props + @BuilderParam 槽 + 事件，build() 只做转交。
 * 默认值取 defaultResolve(<组件>.<prop>)（包内 struct 成员初值）；取不到才回落 defaultOfProp，
 * 并在该行尾写 no-stable-default 注释（noStable 收集起来写进文件头，便于一眼看出哪些字段没有稳定默认）。
 */
function renderFacadeStruct(pilot, installed, resolver, noStable) {
  const canonical = installed[0];
  const lines = [];
  lines.push('/**');
  lines.push(' * ' + pilot.name + ' 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。');
  lines.push(' * 装配：' + installed.join(' / ') + (installed.length === 1 ? '（单装：无 if 分支，直接落到该包实现）' : '（多装：按 kitFaceStyle 分流，枚举经 <Enum>To' + facadePrefix(installed[1]) + ' 转换）'));
  lines.push(' */');
  lines.push('@Component');
  lines.push('export struct ' + pilot.name + ' {');
  for (const p of pilot.props) {
    // 显式中性默认（props 表第三列）：两包初值不一致、或只有一侧有该 prop 时，由表里写死中性默认。
    // 为什么不走 resolver：它取不到稳定默认会回落类型零值（number → 0），而 0 在 KitProgress.waveAmplitude
    // 上正好是「直线」这个有语义的取值——回落会把「用包内默认」悄悄翻成「显式关掉波浪」。
    if (p[2] !== undefined) {
      lines.push('  @Prop ' + p[0] + ': ' + p[1] + ' = ' + p[2] + ';');
      continue;
    }
    const real = resolver.resolve(pilot.name, p[0]);
    if (real.expr !== undefined) {
      lines.push('  @Prop ' + p[0] + ': ' + p[1] + ' = ' + real.expr + ';');
    } else {
      noStable.push(pilot.name + '.' + p[0] + '（' + real.reason + '）');
      lines.push('  @Prop ' + p[0] + ': ' + p[1] + ' = ' + defaultOfProp(p[1]) + '; // no-stable-default: ' + real.reason);
    }
  }
  for (const s of pilot.slots) lines.push('  @BuilderParam ' + s + ': () => void = this.empty' + capFirst(s) + ';');
  for (const e of pilot.events) lines.push('  ' + e[0] + ': ' + e[1] + ' = () => {};');
  if (installed.length > 1) {
    // 双包装配：订阅必须下沉到**每个门面 struct**。ArkUI 是局部更新——父组件重渲染不会重建 props 未变的子组件，
    // 所以「只在页面根放一个 @StorageProp 再指望整棵树重建」是行不通的；每个 struct 各自 @StorageProp('kit.style')，
    // 切风格时各自重跑 build() 重新分流，效果等于整棵组件树按新风格重建（Refs #192）。
    lines.push('');
    lines.push("  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */");
    lines.push("  @StorageProp('kit.style') kitFaceStyle: string = '" + canonical + "';");
  }
  for (const s of pilot.slots) {
    lines.push('');
    lines.push('  @Builder');
    lines.push('  empty' + capFirst(s) + '() {');
    lines.push('    Column() {');
    lines.push('    }');
    lines.push('  }');
  }
  lines.push('');
  lines.push('  build() {');
  if (installed.length === 1) {
    for (const line of facadeCallLines(pilot, canonical, canonical, '    ', resolver.has)) lines.push(line);
  } else {
    lines.push("    if (this.kitFaceStyle === '" + installed[1] + "') {");
    for (const line of facadeCallLines(pilot, installed[1], canonical, '      ', resolver.has)) lines.push(line);
    lines.push('    } else {');
    for (const line of facadeCallLines(pilot, canonical, canonical, '      ', resolver.has)) lines.push(line);
    lines.push('    }');
  }
  lines.push('  }');
  lines.push('}');
  return lines;
}

/**
 * 枚举转换器（只在多装装配时生成）：canonical 包的枚举值 → 另一个包的同名枚举值。
 * 按成员名逐枚映射，不假设数值 / 不 cast（ArkTS 不许把 A 包枚举当 B 包枚举用）。
 * 为什么放在门面里而不是 core：转换的落点两侧都是模板包内的枚举，core import 不到它们（依赖方向，ADR 0010 §1）。
 */
function renderFacadeEnumConverters(installed) {
  if (installed.length < 2) return [];
  const canonical = installed[0];
  const other = installed[1];
  const prefix = facadePrefix(other);
  const lines = [];
  for (const t of FACADE_ENUM_TYPES) {
    const members = ENUM_MEMBERS[t];
    lines.push('/** ' + t + '（' + canonical + ' 包的类型）→ ' + other + ' 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */');
    lines.push('function ' + t + 'To' + prefix + '(v: ' + t + '): ' + prefix + t + ' {');
    for (const m of members) {
      lines.push('  if (v === ' + t + '.' + m + ') {');
      lines.push('    return ' + prefix + t + '.' + m + ';');
      lines.push('  }');
    }
    lines.push('  return ' + prefix + t + '.' + members[0] + ';');
    lines.push('}');
    lines.push('');
  }
  return lines;
}

/**
 * 中性数据接口 → 各包同名类型的逐字段映射器（W2c 的 4 个异形组件）。
 * 为什么必须映射：两包的 KitMenuItem[] / KitSection[] / KitNavItem[] 是各自模块里的不同类型，
 * 门面声明的是 core 的中性接口（*Data），直传会被 ArkTS 判成不同类型；映射只搬纯数据、不改语义。
 * 字段表来自 core marker 段（readNeutralData），所以中性接口加字段会自动跟上，不靠手抄。
 */
function renderNeutralConverters(installed, fields) {
  const lines = [];
  for (const key of Object.keys(NEUTRAL_ARRAY_TYPES)) {
    const spec = NEUTRAL_ARRAY_TYPES[key];
    const iface = key.replace('[]', '');
    const list = fields.get(iface);
    if (list === undefined) {
      fail(['core 的中性数据接口段里找不到 ' + iface + '：NEUTRAL_ARRAY_TYPES 与 ' + NEUTRAL_DATA_FILE + ' 必须同源']);
    }
    for (const id of installed) {
      const prefix = facadePrefix(id);
      lines.push('/** ' + iface + '（core 的中性数据）→ ' + id + ' 包的 ' + spec.target + '[]：逐字段纯数据映射。 */');
      lines.push('function ' + spec.fn + prefix + '(v: ' + iface + '[]): ' + prefix + spec.target + '[] {');
      lines.push('  const out: ' + prefix + spec.target + '[] = [];');
      lines.push('  for (let i = 0; i < v.length; i++) {');
      lines.push('    out.push({ ' + list.map((f) => f.name + ': v[i].' + f.name).join(', ') + ' });');
      lines.push('  }');
      lines.push('  return out;');
      lines.push('}');
      lines.push('');
    }
  }
  return lines;
}

/**
 * 字号倍数 / 全局配置段（B 域）：两包装配面同形——同一个 KitConfig 投影 + 同一组 kit* 入口。
 * 为什么放在适配层：demo 只能经适配层取主题入口（第 17 道判它），而「按生效风格转交 setFontScale」
 * 必须同时看到两包（dual）或单个生效包（单装），组件层与 core 都不该知道这件事。
 * core 的 KitConfig.fontScale 由 kitApplyConfig 消费：字段不再是死声明，初始化路径可判（新门禁 check-typography-scale）。
 */
function fontScaleConfigLines(template) {
  const dual = template === DUAL_TEMPLATE;
  const lines = [];
  lines.push('/** 全局配置（对应 @arkui-kit/core 的 KitConfig）：适配层初始化时应用；fontScale 与 core 同键同义。 */');
  lines.push('export interface KitConfig {');
  lines.push('  fontScale?: number;');
  lines.push('}');
  lines.push('');
  if (dual) {
    lines.push('/** 字号倍数（库级）：两包都设一份——切风格后生效的是另一包，读数与外观必须跟手。 */');
    lines.push('export function kitSetFontScale(scale: number): void {');
    lines.push('  Md3AppTheme.setFontScale(scale);');
    lines.push('  HarmonyAppTheme.setFontScale(scale);');
    lines.push('}');
    lines.push('');
    lines.push('/** 当前生效风格的字号倍数读数（设置面板高亮当前档）。 */');
    lines.push('export function kitFontScale(): number {');
    lines.push('  return kitStyleIsMd3() ? Md3AppTheme.fontScale : HarmonyAppTheme.fontScale;');
    lines.push('}');
  } else {
    lines.push('/** 字号倍数（库级）：转交 AppTheme.setFontScale；1 = 恒等，与系统级放大相乘后封顶。 */');
    lines.push('export function kitSetFontScale(scale: number): void {');
    lines.push('  AppTheme.setFontScale(scale);');
    lines.push('}');
    lines.push('');
    lines.push('/** 当前字号倍数读数（设置面板高亮当前档）。 */');
    lines.push('export function kitFontScale(): number {');
    lines.push('  return AppTheme.fontScale;');
    lines.push('}');
  }
  lines.push('');
  lines.push('/** 适配层初始化：把 KitConfig 落到包内主题（core 的 KitConfig.fontScale 由这里消费，不再是死字段）。 */');
  lines.push('export function kitApplyConfig(config: KitConfig): void {');
  lines.push('  if (config.fontScale !== undefined) {');
  lines.push('    kitSetFontScale(config.fontScale);');
  lines.push('  }');
  lines.push('}');
  lines.push('');
  return lines;
}

/** 整份门面生成物：头注释 + 按 installed 的别名 import + 中性接口投影 + 映射器 + 全量门面 struct。 */
function renderFacadeOf(template, installed, inter) {
  if (installed.length > 2) fail(['门面只支持装 1~2 个风格包（当前 installed=' + JSON.stringify(installed) + '）']);
  const specifierOf = (id) => (id === 'md3' ? inter.md3.specifier : inter.harmony.specifier);
  const canonical = installed[0];
  const names = FACADE_COMPONENTS.map((p) => p.name);
  const defaultResolve = makeDefaultResolver(installed);
  const noStable = [];
  const neutral = readNeutralData();
  const neutralTargets = [];
  for (const key of Object.keys(NEUTRAL_ARRAY_TYPES)) {
    const target = NEUTRAL_ARRAY_TYPES[key].target;
    if (neutralTargets.indexOf(target) < 0) neutralTargets.push(target);
  }
  // 先渲染正文：struct 渲染期间才收集得到 noStable，头注释要按它写「哪些字段没有稳定默认值」。
  const body = [];
  body.push('');
  body.push('/**');
  body.push(' * 中性数据接口：原样投影自 ' + NEUTRAL_DATA_FILE + ' 的 marker 段（单一真源在 core，勿在此手改）。');
  body.push(' * 为什么是投影而不是 import：门面只许 import installed 里的包（第 17 道 C1），而 @arkui-kit/core 不是');
  body.push(' * demo 的依赖（依赖集必须等于 installed，第 17 道 A）——「同源」由生成器保证，--check 逐字节对账。');
  body.push(' */');
  for (const line of neutral.text.split('\n')) body.push(line);
  body.push('');
  for (const line of renderNeutralConverters(installed, neutral.fields)) body.push(line);
  if (installed.length > 1) {
    body.push("/** 风格选择不做成模块级变量：每个门面 struct 自己 @StorageProp('kit.style') 订阅（见各 struct 成员），");
    body.push(' * 好处是切风格由状态管理驱动重建，不依赖「谁先去调一个 setter」，也就不存在漏调一处的分支。 */');
    body.push('');
    for (const line of renderFacadeEnumConverters(installed)) body.push(line);
  }
  for (const pilot of FACADE_COMPONENTS) {
    body.push('');
    for (const line of renderFacadeStruct(pilot, installed, defaultResolve, noStable)) body.push(line);
  }

  const lines = [];
  lines.push('/**');
  lines.push(' * facade.generated.ets —— 风格门面（**勿手改**）。');
  lines.push(' *');
  lines.push(' * 由 scripts/select-style.mjs --template ' + template + ' 生成：每个门面 struct 只把中性 props 原样转交给');
  lines.push(' * installed 包里的同名组件，不含实现 / 不自绘 / 不写兜底空实现（ADR 0010 §6）。');
  lines.push(' * installed：' + installed.join(' / ') + '（装配面声明在 ' + DEMO_TEMPLATES + '，第 17 道判它与依赖集同源）。');
  lines.push(' * 为什么门面不放 core：门面要同时引用两包才能 if 分流，放 core 会破坏「只装一个不编入」（ADR 0010 §1）。');
  lines.push(' * core 只放风格无关的映射入口（KitMode ⇄ 包内枚举成员名，见 kit-core 的 kitModeToMd3 / kitModeToHarmony）。');
  lines.push(' * 本文件只 import installed 里的包：第 17 道 check-contract.mjs 的 C1 / C3 段判这条（多引一个包、或 if 分支写了没装的包，即红）。');
  lines.push(' * 覆盖范围（W2c，' + names.length + ' 个）：' + names.join(' / ') + '。');
  if (FACADE_EXCLUDED.size > 0) {
    lines.push(' * 不在门面的 ' + FACADE_EXCLUDED.size + ' 个（props 带跨包数据结构数组，原样转交承载不了）：' + Array.from(FACADE_EXCLUDED.keys()).join(' / ') + '。');
  } else {
    lines.push(' * 异形组件（props 带包内专有数组类型）全部在册：KitMenu / KitSectionList / KitNavigationRail / KitNavigationBar；');
    lines.push(' * 它们的 props 用 core 的中性数据接口（本文件已投影），build() 里经 kitMenuItemDataTo<Pkg> 等逐字段转成各包同名类型。');
  }
  lines.push(' * 默认值取自包内 export struct 成员上的初值（生成期解析源码，两包一致才采用）：' +
    (noStable.length === 0 ? '全部字段都有稳定默认值。' : '下列字段回落类型零值 —— ' + noStable.join('；')));
  lines.push(' * 重新生成：node scripts/select-style.mjs --template ' + template + '；校验：node scripts/select-style.mjs --check --template ' + template);
  lines.push(' */');
  for (const id of installed) {
    const list = [];
    for (const name of names) list.push(name + ' as ' + facadePrefix(id) + name);
    for (const t of neutralTargets) list.push(t + ' as ' + facadePrefix(id) + t);
    if (id === canonical) {
      for (const t of FACADE_ENUM_TYPES) list.push(t);
    } else {
      for (const t of FACADE_ENUM_TYPES) list.push(t + ' as ' + facadePrefix(id) + t);
    }
    lines.push('import { ' + list.join(', ') + " } from '" + specifierOf(id) + "';");
  }
  for (const line of body) lines.push(line);
  return lines.join('\n') + '\n';
}

// ── 切模板的落盘面（#168 / #182）──────────────────────────────────────────────
// demo 消费哪个包、工程的 runtimeOS、entry 的 lock、templates.json 的 installed 必须同源；
// 四件都由本脚本按 --template 重写。
// path  = HAR 在仓根的落位；spec = demo/entry 侧 file: 路径；producer = 缺 HAR 时的产出脚本提示。
const DEMO_SWITCH = {
  md3: {
    deps: [
      {
        id: 'md3',
        pkg: '@arkui-kit/md3',
        path: 'out/har/md3.har',
        spec: '../../out/har/md3.har',
        producer: 'bash packages/md3/build.sh（或 bash scripts/build.sh 的 2/5 段）'
      }
    ]
  },
  harmony: {
    deps: [
      {
        id: 'harmony',
        pkg: '@arkui-kit/harmony',
        path: 'out/har/harmony/harmony.har',
        spec: '../../out/har/harmony/harmony.har',
        producer: 'bash packages/harmony/build.sh（它落 packages/harmony/out/har/harmony.har，demo/build.sh 负责拷到仓根）'
      }
    ]
  },
  // S6b-2 迁移期装配面：core（统一门面）+ kit（唯一实现）。md3/harmony 移出 demo 依赖集。
  s6b2: {
    deps: [
      {
        id: 'core',
        pkg: '@arkui-kit/core',
        path: 'out/har/core.har',
        spec: '../../out/har/core.har',
        producer: 'bash packages/core/build.sh（或 bash scripts/build.sh 的 2/5c 段）'
      },
      {
        id: 'kit',
        pkg: '@arkui-kit/kit',
        path: 'out/har/kit.har',
        spec: '../../out/har/kit.har',
        producer: 'bash packages/kit/build.sh（或 bash scripts/build.sh 的 2/5b 段）'
      }
    ]
  },
  // 双包装配（W3）：两条依赖，md3 那条是**HarmonyOS runtime 版**的 md3 HAR
  // （伞工程 -p product=md3_harmony assembleHar 产出，落 out/har/md3_harmony/md3.har）。
  // 为什么不用 OpenHarmony 版的 md3.har：dual 产物是 HarmonyOS 工程（鸿蒙包只能在此 runtime 下编），
  // 产物内所有模块必须同一 runtimeOS；拿 OpenHarmony 编的 HAR 进来等于跨 runtimeOS 混编。
  dual: {
    deps: [
      {
        id: 'md3',
        pkg: '@arkui-kit/md3',
        path: 'out/har/md3_harmony/md3.har',
        spec: '../../out/har/md3_harmony/md3.har',
        producer: 'bash scripts/build.sh 的 2/5 段（伞工程 -p product=md3_harmony -p module=md3@default assembleHar）'
      },
      {
        id: 'harmony',
        pkg: '@arkui-kit/harmony',
        path: 'out/har/harmony/harmony.har',
        spec: '../../out/har/harmony/harmony.har',
        producer: 'bash packages/harmony/build.sh'
      }
    ]
  }
};
/** demo 工程的 product.runtimeOS 必须与它消费的包一致：OpenHarmony 工程吃 OpenHarmony HAR。 */
// s6b2（S6b-2 迁移期）：demo 仍为 HarmonyOS 落地态（core/kit 是 OpenHarmony HAR，可运行，ADR 0010 §9.1 机制不变）。
const RUNTIME_OS = { md3: 'OpenHarmony', harmony: 'HarmonyOS', dual: 'HarmonyOS', s6b2: 'HarmonyOS' };
/** 模板 → templates.json 的 installed 清单（dual = 两包同装）。第 17 道 A 判「依赖集 == installed」。 */
// S6b-2 迁移期：demo 装配面从「两个风格包」切到「core + kit」。这一条是**数据登记**（不是生成链改动）：
// 让 detectedTemplate 能把磁盘上的 installed=["core","kit"] 反查成一个模板标识，四件同源校验才有对照物。
const S6B2_TEMPLATE = 's6b2';
const INSTALLED_OF = { md3: ['md3'], harmony: ['harmony'], dual: ['md3', 'harmony'], s6b2: ['core', 'kit'] };

/** dual 的 canonical 风格包（适配层 / 页面裁剪 / 门面缺省分支都按它走）。 */
function canonOf(template) {
  return template === DUAL_TEMPLATE ? CANONICAL_TEMPLATE : template;
}

/** 模板 → 依赖清单（单包 1 条、dual 2 条）：落盘面一律按它生成，不再假设「一个模板一个包」。 */
function demoDepsOf(template) {
  const entry = DEMO_SWITCH[template];
  if (entry === undefined) fail(['未知模板 ' + template + '：DEMO_SWITCH 里没有登记']);
  return entry.deps;
}
const VERSION_JSON = 'shared/version.json';
const DEMO_ENTRY_PACKAGE = 'demo/entry/oh-package.json5';
const DEMO_BUILD_PROFILE = 'demo/build-profile.json5';
const DEMO_ENTRY_LOCK = 'demo/entry/oh-package-lock.json5';
// 宿主「已安装的风格包」清单（#182）：由本脚本按 --template 重写，第 17 道门禁据此判依赖集同源。
const DEMO_TEMPLATES = 'demo/templates.json';
const TEMPLATE_PACKAGES = [['md3', '@arkui-kit/md3'], ['harmony', '@arkui-kit/harmony']];

/**
 * 适配层自有成员（不属于任何一包，由本脚本产出）。demo 页面可见名 = 交集名 ∪ 下列成员。
 * 第 17 道门禁（check-contract.mjs）按这份清单 + 交集判「名字集合」，并判行白名单。
 */
const ADAPTER_MEMBERS = [
  'KitMode',
  'KitThemeShell',
  'KitCaps',
  'KIT_PALETTES',
  'KIT_CAPS',
  'kitSetMode',
  'kitSetSystemDark',
  'kitMaterialOn',
  'kitMaterialSupported',
  'kitMaterialEnabled',
  'kitSetMaterialEnabled',
  'kitMaterialStateText',
  'kitFloatingTabBarStyle',
  'KitConfig',
  'kitSetFontScale',
  'kitFontScale',
  'kitApplyConfig'
];

/**
 * 能力表（KIT_CAPS 的字段）：true = 该风格包本笔真的能提供这一项；false = 由适配层给空实现、
 * demo 的对应段落不渲染。判据不是「想不想有」，而是「这个包里有没有」：鸿蒙包的差集见
 * contract 的 packages.harmony.notProvided，凡落在其中的能力一律 false。
 */
const CAPS = {
  material: '沉浸光感 / 底栏悬浮材质（AppMaterial 门面）',
  elevation: '阴影档（AppTheme.elevation / KitShadow）',
  skeleton: '骨架屏（KitSkeletonBar）',
  tooltip: '气泡（KitTooltip）',
  palettes: '多套静态色板（AppTheme.schemeIds）',
  themeMode: '明暗模式切换与过渡（KitTheme）',
  styleSwitch: '运行期切风格（双包装配才有：两套实现同时编入，按 kit.style 分流）',
  wave: '进度条波浪（M3 Expressive：KitProgress 的 waveAmplitude / trackGap / barHeight；鸿蒙包的 KitProgress 无这组能力）',
  fontScale: '字号倍数（AppTheme.setFontScale / 适配层 kitSetFontScale；两包都由 typography getter 唯一收口）'
};
const CAP_KEYS = Object.keys(CAPS);
// styleSwitch 只在 dual（两包同装）为 true：单包装配里产物只有一套实现，「切风格」无从成立，
// 故 md3 / harmony 两行是 false（设置面板据此整段不渲染，不留点了没反应的死开关）。
const CAPS_BY_TEMPLATE = {
  md3: { material: true, elevation: true, skeleton: true, tooltip: true, palettes: true, themeMode: true, styleSwitch: false, wave: true, fontScale: true },
  harmony: { material: false, elevation: false, skeleton: false, tooltip: false, palettes: false, themeMode: true, styleSwitch: false, wave: false, fontScale: true },
  dual: { material: true, elevation: true, skeleton: true, tooltip: true, palettes: true, themeMode: true, styleSwitch: true, wave: true, fontScale: true },
  // S6b-2：单实现包的真值表（与 packages/kit 的 KIT_CAPS 一致）：六个能力位 false，styleSwitch 也 false。
  s6b2: { material: true, elevation: true, skeleton: false, tooltip: true, palettes: true, themeMode: true, styleSwitch: false, wave: false, fontScale: true }
};
/** dual 的两张按包能力表：单装行的能力 + styleSwitch 恒 true（dual 下切回来另一套的入口必须一直在）。 */
const DUAL_PKG_CAPS = {
  md3: Object.assign({}, CAPS_BY_TEMPLATE.md3, { styleSwitch: true }),
  harmony: Object.assign({}, CAPS_BY_TEMPLATE.harmony, { styleSwitch: true })
};

// demo 侧允许直连包名的文件：只有「适配层不提供该名」的 md3 独有页面正文，逐条写明理由。
const MD3_ONLY_ALLOW = new Map([
  [
    'demo/entry/src/main/ets/ElevationLadder.ets',
    '用 AppTheme.elevation / KitShadow（contract packages.harmony.notProvided：鸿蒙包 elevation 六档全为 0、无 shadow 档），' +
      "适配层不提供该名；对应页面 pages/Elevation 在 pages.manifest.json 里 essentialCaps=['elevation']，鸿蒙风格下移出路由"
  ]
]);

// 宿主：ets = ETS 源码根；resources = main_pages.json 所在目录（旧宿主没有）；manifest = 页面清单（旧宿主没有）。
const HOSTS = [
  {
    id: 'demo',
    ets: 'demo/entry/src/main/ets',
    resources: 'demo/entry/src/main/resources/base/profile',
    templates: ['md3', 'harmony', 'dual', 's6b2'],
    manifest: MANIFEST_PATH,
    adapters: true
  }
];
// 不给 --template / --host 时的历史调用口径：demo 用 md3（唯一宿主、唯一落地风格；第二宿主已随 #170 删除）。
const LEGACY_PAIRS = [{ host: 'demo', template: 'md3' }];

const CHECK_ONLY = process.argv.includes('--check');
// 迁移期告警（S6b-1 → S6b-2/3）：只打印、不改变退出码。S6b-2 裁页面、S6b-3 拆生成链时随之清零。
const warns = [];
// 迁移期（S6b-1）：唯一允许放行的缺失集合 = 4 个「不提供」的组件（ADR 0012 决定 6）。
// 它们没有实现，页面里对它们的引用在 S6b-2 裁页面时才真正删除；其余任何缺失都必须照旧报红。
const NOT_PROVIDED = new Set(['KitCard', 'KitCardHeader', 'KitSnackbar', 'KitCardVariant']);
const PRINT_ADAPTERS = process.argv.includes('--print-adapters');

function fail(lines) {
  console.error('FAIL select-style ' + lines[0]);
  for (const line of lines.slice(1)) console.error('  ' + line);
  process.exit(1);
}

function abs(p) {
  return join(ROOT, p);
}

function rel(p) {
  return relative(ROOT, p).split(sep).join('/');
}

function readTextIfExists(p) {
  const file = abs(p);
  return existsSync(file) ? readFileSync(file, 'utf8') : null;
}

/** tar 头部字段：NUL 结尾的定长字符串（不用正则，免得本文件被转义搅坏）。 */
function tarString(buf, start, end) {
  const raw = buf.toString('utf8', start, end);
  const nul = raw.indexOf(String.fromCharCode(0));
  return nul < 0 ? raw : raw.slice(0, nul);
}

/**
 * 读 HAR 内层 package/oh-package.json5 的 version（④ 里 lock 的真值来源）。
 * .har 是 tar（可能 gzip 压缩）：只用 node 自带的 zlib 解，不依赖 tar 命令（本地与 CI 同口径）。
 * 返回 null = HAR 还没构建出来（此时回落 shared/version.json 的登记值）。
 */
function readHarManifest(harPath) {
  const file = abs(harPath);
  if (!existsSync(file)) return null;
  let buf = readFileSync(file);
  if (buf.length > 2 && buf[0] === 0x1f && buf[1] === 0x8b) buf = gunzipSync(buf);
  let off = 0;
  while (off + 512 <= buf.length) {
    const name = tarString(buf, off, off + 100);
    if (name === '') break;
    const sizeField = tarString(buf, off + 124, off + 136).trim();
    const size = parseInt(sizeField === '' ? '0' : sizeField, 8) || 0;
    const dataStart = off + 512;
    if (name === 'package/oh-package.json5' || name === 'package/oh-package.json') {
      try {
        return JSON.parse(buf.toString('utf8', dataStart, dataStart + size));
      } catch (err) {
        return null;
      }
    }
    off = dataStart + Math.ceil(size / 512) * 512;
  }
  return null;
}

/** 内层清单的 version（lock 的真值来源）；HAR 未构建 / 无 version 时 null。 */
function readHarVersion(harPath) {
  const pkg = readHarManifest(harPath);
  return pkg !== null && typeof pkg.version === 'string' ? pkg.version : null;
}

/** lock 里的 version：先取所选 HAR 的内层清单（真值），HAR 未构建时回落 shared/version.json 的登记值。 */
function demoVersionOf(dep) {
  const fromHar = readHarVersion(dep.path);
  if (fromHar !== null) return fromHar;
  const text = readTextIfExists(VERSION_JSON);
  if (text === null) fail(['缺 ' + VERSION_JSON + '：lock 的 version 无从取值（先建 HAR 或补版本登记）']);
  let json;
  try {
    json = JSON.parse(text);
  } catch (err) {
    fail([VERSION_JSON + ' 不是合法 JSON — ' + err.message]);
  }
  const registered = json.packages && json.packages[dep.pkg] ? json.packages[dep.pkg] : json.version;
  if (typeof registered !== 'string') fail([VERSION_JSON + ' 里没有 ' + dep.pkg + ' 的版本：lock 的 version 无从取值']);
  return registered;
}

function renderDemoEntryPackage(template, deps) {
  const pkgs = deps.map((d) => d.pkg).join(' + ');
  const lines = [
    '{',
    '  // demo entry（HAP）模块：跨工程消费 ' + pkgs + ' 的**预构建 HAR**（ADR 0010 §7）。',
    '  // **由 scripts/select-style.mjs --template ' + template + ' 生成，勿手改**：切模板会把它与',
    '  // demo/build-profile.json5（runtimeOS）、demo/entry/oh-package-lock.json5、demo/templates.json 四件一起重写（#168 / #182）。',
    '  // 不写源码 file: 依赖：源码依赖会把包拉进本工程并继承消费工程的 runtimeOS，跨工程必须走 .har。'
  ];
  for (const dep of deps) {
    lines.push('  // 构建顺序：' + dep.producer + ' 出仓根 ' + dep.path + '，再 bash demo/build.sh。');
  }
  lines.push('  "name": "demo",');
  lines.push('  "version": "1.0.0",');
  lines.push('  "description": "arkui-kit demo 宿主 entry 模块，经预构建 HAR 消费 ' + pkgs + '",');
  lines.push('  "main": "",');
  lines.push('  "author": "arkui-kit",');
  lines.push('  "license": "",');
  lines.push('  "dependencies": {');
  for (let i = 0; i < deps.length; i += 1) {
    lines.push('    "' + deps[i].pkg + '": "file:' + deps[i].spec + '"' + (i === deps.length - 1 ? '' : ','));
  }
  lines.push('  }');
  lines.push('}');
  lines.push('');
  return lines.join('\n');
}

function renderDemoBuildProfile(template, deps) {
  const runtimeOS = RUNTIME_OS[template];
  const sdkLines = template === 'md3'
    ? [
        '        // md3 是 OpenHarmony 工程：compileSdkVersion 必须显式写（OpenHarmony SDK 不内置版本）。',
        '        "compileSdkVersion": "26.0.0",'
      ]
    : [
        '        // ' + (template === DUAL_TEMPLATE
          ? '双包装配是 HarmonyOS 工程（产物里同时编入鸿蒙风格包，它只在 HarmonyOS runtime 下可编）：compileSdkVersion **故意不写**'
          : '鸿蒙风格包是 HarmonyOS 工程：compileSdkVersion **故意不写**') + '（IDE 错误码 00303-1：HarmonyOS 工程',
        '        // 默认用 DevEco 内置 SDK；实测显式写 26.0.1 报 00303312、写 "26.0.1(26)" 报 00303313）。'
      ];
  return [
    '{',
    '  // demo 宿主工程的工程级（app）配置 —— 布局 P2a（#165）把 demo 拆成「HAP 工程 + entry 模块」。',
    '  // **由 scripts/select-style.mjs --template ' + template + ' 生成，勿手改**：runtimeOS / compileSdkVersion',
    '  // 随所选风格包切换（#168），与 ' + DEMO_ENTRY_PACKAGE + ' 的依赖、' + DEMO_ENTRY_LOCK + '、' + DEMO_TEMPLATES + ' 四件同源。',
    '  // 为什么必须独立工程：hvigor 报 00306052「Cannot depend on HAP modules outside of this project」——',
    '  // entry HAP 模块必须落在本工程根内；packages/md3/ 是 HAR 工程，不能把工程外的 HAP 目录挂进它的 modules[]。',
    '  // runtimeOS / compileSdkVersion 是 product 级配置，一个工程只能有一套（ADR 0010 §2），故 md3 / harmony / demo',
    '  // 各一个工程。依赖口径：本工程只消费**预构建 HAR**（' + deps.map((d) => 'file:' + d.spec).join(' / ') + '），',
    '  // 不写源码 file: 依赖——源码依赖会继承消费工程的 runtimeOS 并被按本工程 product 重编（ADR 0010 §7）。',
    '  "app": {',
    '    "signingConfigs": [],',
    '    "products": [',
    '      {',
    '        "name": "default",',
    ...sdkLines,
    '        // compatible/target 恒 26.0.0（产物 module.json 的 minAPIVersion 来源；写 26.0.1 会让 hdc install',
    '        // 报 9568297 older sdk version in the device，#157 的教训）。',
    '        "compatibleSdkVersion": "26.0.0",',
    '        "targetSdkVersion": "26.0.0",',
    '        "runtimeOS": "' + runtimeOS + '",',
    '        "buildOption": {',
    '          "strictMode": {',
    '            "caseSensitiveCheck": true,',
    '            "useNormalizedOHMUrl": true',
    '          }',
    '        }',
    '      }',
    '    ],',
    '    "buildModeSet": [',
    '      { "name": "debug" },',
    '      { "name": "release" }',
    '    ]',
    '  },',
    '  "modules": [',
    '    { "name": "demo", "srcPath": "./entry", "targets": [ { "name": "default", "applyToProducts": ["default"] } ] }',
    '  ]',
    '}',
    ''
  ].join('\n');
}

/** ohpm 的 lockfileVersion 3 形状（与 ohpm install --all 现写的一致：specifiers / packages 同一 key）。 */
function renderDemoEntryLock(deps) {
  const json = {
    meta: { stableOrder: true, enableUnifiedLockfile: false },
    lockfileVersion: 3,
    ATTENTION: 'THIS IS AN AUTOGENERATED FILE. DO NOT EDIT THIS FILE DIRECTLY.',
    specifiers: {},
    packages: {}
  };
  // dual 是两条条目（md3 + harmony 各一条）；单包模板仍是一条。key 形状与 ohpm 现写的一致。
  // **顺序必须按 key 字典序**：ohpm install 自己写出来的 lock 是排过序的（实测 dual：
  // @arkui-kit/harmony@… 在 @arkui-kit/md3@… 之前），不排序就会「install 完 --check 就说漂移」。
  const orderedDeps = deps.slice().sort((a, b) => (a.pkg + '@' + a.spec < b.pkg + '@' + b.spec ? -1 : 1));
  for (const dep of orderedDeps) {
    const key = dep.pkg + '@' + dep.spec;
    json.specifiers[key] = key;
    // S6b-2：HAR 内层清单声明了传递依赖时（core → @arkui-kit/kit 版本号），ohpm 会把它原样写进
    // lock 条目（位置固定在 registryType 与 addonSdk 之间）；不抄进来，install 完 --check 就报漂移。
    const entry = {
      name: dep.pkg,
      version: dep.version,
      resolved: dep.spec,
      registryType: 'local'
    };
    const manifest = readHarManifest(dep.path);
    const declared = manifest !== null && manifest.dependencies !== undefined ? manifest.dependencies : undefined;
    if (declared !== undefined && Object.keys(declared).length > 0) {
      entry.dependencies = declared;
    }
    entry.addonSdk = false;
    json.packages[key] = entry;
  }
  // 与 ohpm 的输出逐字节一致：2 空格缩进、无结尾换行（快照格式变了会让 --check 误报漂移）。
  return JSON.stringify(json, null, 2);
}

/**
 * demo/templates.json —— 宿主已安装的风格包清单（#182）。它只是装配面的一份可读快照，
 * 不是新的真源：真源仍是 contract.packages 与 --template；本文件由本脚本按所选模板重写、--check 逐字节对账。
 * 第 17 道据此判两条：① demo/entry 的 @arkui-kit/* 依赖集 == installed；② 适配层的 import 集 ⊆ 依赖集。
 */
function renderTemplatesJson(template) {
  return JSON.stringify({ installed: INSTALLED_OF[template] }, null, 2) + '\n';
}

/** 依赖清单补齐 version（lock 里每条都要写版本；真值取 HAR 内层清单）。 */
function demoDepsWithVersion(template) {
  return demoDepsOf(template).map((dep) => ({ ...dep, version: demoVersionOf(dep) }));
}

/** 切模板的四件落盘面（依赖 / runtimeOS / lock / installed）。四件同源，全部由这里一次算出。 */
function demoHostFiles(template) {
  const deps = demoDepsWithVersion(template);
  return [
    { path: DEMO_ENTRY_PACKAGE, content: renderDemoEntryPackage(template, deps) },
    { path: DEMO_BUILD_PROFILE, content: renderDemoBuildProfile(template, deps) },
    { path: DEMO_ENTRY_LOCK, content: renderDemoEntryLock(deps) },
    { path: DEMO_TEMPLATES, content: renderTemplatesJson(template) }
  ];
}

/**
 * 盘上现在落地的是哪个模板：看 demo/templates.json 的 installed 集合（dual 与两个单包模板的
 * installed 分别是 {md3} / {harmony} / {md3,harmony}，集合一一对应，一处即可判）。
 * 为什么从 templates.json 判而不是从依赖判：dual 与「单包装了 md3」的依赖首项相同，只靠依赖区分不出来。
 */
function detectedTemplate() {
  const text = readTextIfExists(DEMO_TEMPLATES);
  if (text === null) return null;
  let installed = null;
  try {
    const parsed = JSON.parse(text);
    installed = Array.isArray(parsed.installed) ? parsed.installed : null;
  } catch (err) {
    return null;
  }
  if (installed === null) return null;
  const key = installed.slice().sort().join(',');
  for (const template of Object.keys(INSTALLED_OF)) {
    if (INSTALLED_OF[template].slice().sort().join(',') === key) return template;
  }
  return null;
}

/** 取 json5 风格文本里某个键的字符串值（只认第一个，注释里出现的键不认——键名带引号才算）。 */
function fieldValue(text, key) {
  if (text === null) return null;
  const i = text.indexOf('"' + key + '"');
  if (i < 0) return null;
  const colon = text.indexOf(':', i);
  if (colon < 0) return null;
  const open = text.indexOf('"', colon);
  if (open < 0) return null;
  const close = text.indexOf('"', open + 1);
  if (close < 0) return null;
  return text.slice(open + 1, close);
}

/** demo/entry 的 @arkui-kit/* file: 依赖表（pkg → spec），dual 有两项。 */
function dependencyStates() {
  const text = readTextIfExists(DEMO_ENTRY_PACKAGE);
  const found = new Map();
  for (const entry of TEMPLATE_PACKAGES) {
    const spec = fieldValue(text, entry[1]);
    if (spec !== null && spec.startsWith('file:')) found.set(entry[1], spec.slice(5));
  }
  return found;
}

function runtimeState() {
  const text = readTextIfExists(DEMO_BUILD_PROFILE);
  return { runtimeOS: fieldValue(text, 'runtimeOS'), compileSdkVersion: fieldValue(text, 'compileSdkVersion') };
}

function lockEntries() {
  const text = readTextIfExists(DEMO_ENTRY_LOCK);
  if (text === null) return [];
  try {
    const json = JSON.parse(text);
    const packages = json.packages || {};
    return Object.keys(packages).map((k) => ({ name: packages[k].name || k, version: packages[k].version || '' }));
  } catch (err) {
    return [];
  }
}

/** 三件套的「当前值 vs 应为」差异描述：--check 点名用，不写「生成物过期」这种看不出根因的话。 */
function switchMismatch(template, path) {
  const wantInstalled = '[' + INSTALLED_OF[template].join(',') + ']';
  if (path === DEMO_TEMPLATES) {
    const text = readTextIfExists(DEMO_TEMPLATES);
    if (text === null) return '文件不存在（应为 installed=' + wantInstalled + '）';
    let installed = null;
    try {
      const parsed = JSON.parse(text);
      installed = Array.isArray(parsed.installed) ? parsed.installed : null;
    } catch (err) {
      return '不是合法 JSON（应为 installed=' + wantInstalled + '）';
    }
    return '当前 installed=' + JSON.stringify(installed) + '（应为 ' + wantInstalled + '）';
  }
  if (path === DEMO_ENTRY_PACKAGE) {
    const want = demoDepsOf(template);
    const have = dependencyStates();
    const wantPkgs = want.map((d) => d.pkg).sort();
    const havePkgs = [...have.keys()].sort();
    if (wantPkgs.join(',') !== havePkgs.join(',')) {
      return '当前依赖 [' + havePkgs.join(',') + ']（应为 [' + wantPkgs.join(',') + ']）';
    }
    for (const dep of want) {
      if (have.get(dep.pkg) !== dep.spec) {
        return '当前 ' + dep.pkg + ' 的路径 file:' + String(have.get(dep.pkg)) + '（应为 file:' + dep.spec + '）';
      }
    }
    return '注释/格式与生成器不一致';
  }
  if (path === DEMO_BUILD_PROFILE) {
    const rt = runtimeState();
    if (rt.runtimeOS !== RUNTIME_OS[template]) {
      return '当前 runtimeOS=' + String(rt.runtimeOS) + '（应为 ' + RUNTIME_OS[template] + '）';
    }
    const wantCompile = template === 'md3' ? '26.0.0' : null;
    if (rt.compileSdkVersion !== wantCompile) {
      return '当前 compileSdkVersion=' + (rt.compileSdkVersion === null ? '（未写）' : rt.compileSdkVersion)
        + '（' + (wantCompile === null ? 'HarmonyOS 工程不应写' : '应为 ' + wantCompile) + '）';
    }
    return '注释/格式与生成器不一致';
  }
  const entries = lockEntries();
  const want = demoDepsWithVersion(template);
  if (entries.length !== want.length) {
    return '当前 lock 记了 ' + (entries.length === 0 ? '（空）' : entries.map((e) => e.name + '@' + e.version).join(' / '))
      + '（应记 ' + want.map((d) => d.pkg + '@' + d.version).join(' / ') + '）';
  }
  for (const dep of want) {
    const found = entries.filter((e) => e.name === dep.pkg);
    if (found.length !== 1) return 'lock 里 ' + dep.pkg + ' 有 ' + found.length + ' 条（应 1 条）';
    if (found[0].version !== dep.version) {
      return '当前 lock 的 ' + dep.pkg + ' version=' + found[0].version + '（应为 ' + dep.version + '，按所选 HAR 内层清单）';
    }
  }
  return '注释/格式与生成器不一致';
}

function argValue(flag) {
  for (let i = 0; i < process.argv.length; i += 1) {
    const a = process.argv[i];
    if (a === flag) return process.argv[i + 1] === undefined ? null : process.argv[i + 1];
    if (a.startsWith(flag + '=')) return a.slice(flag.length + 1);
  }
  return null;
}

function readContract() {
  const path = abs(CONTRACT_PATH);
  if (!existsSync(path)) fail(['contract 缺失：' + CONTRACT_PATH]);
  try {
    return JSON.parse(readFileSync(path, 'utf8'));
  } catch (e) {
    fail(['contract 不是合法 JSON：' + CONTRACT_PATH + ' — ' + e.message]);
  }
  return null;
}

/** 读 packages.<template>.exported：按 contract 里的分组顺序拼成一份导出集（顺序即生成顺序）。 */
function exportedOf(contract, template) {
  const pkg = contract.packages && contract.packages[template];
  if (!pkg || !pkg.exported) fail(['contract 缺 packages.' + template + '.exported：' + CONTRACT_PATH]);
  const groups = Object.keys(pkg.exported);
  if (groups.length === 0) fail(['packages.' + template + '.exported 是空的：' + CONTRACT_PATH]);
  const names = [];
  const counts = {};
  for (const group of groups) {
    const list = pkg.exported[group];
    if (!Array.isArray(list)) fail(['contract 缺 packages.' + template + '.exported.' + group + '：' + CONTRACT_PATH]);
    counts[group] = list.length;
    for (const name of list) names.push(name);
  }
  const set = new Set();
  const dup = [];
  for (const name of names) {
    if (!IDENT_RE.test(name)) {
      fail(['contract 导出名不是合法标识符：' + JSON.stringify(name) + '（packages.' + template + '.exported）']);
    }
    if (set.has(name)) dup.push(name);
    set.add(name);
  }
  if (dup.length > 0) fail(['contract 导出名重复：' + dup.join(', ') + '（packages.' + template + '.exported）']);
  return { pkg, name: template, specifier: pkg.name, names, counts, groups, set };
}

/**
 * 交集：md3 与 harmony 都导出的名字（按 md3 的分组顺序，稳定可复现）。
 * 适配层只重导出这些名字——「两包都能提供」的才是风格无关的。
 */
function intersectionOf(contract) {
  const md3 = exportedOf(contract, 'md3');
  const harmony = exportedOf(contract, 'harmony');
  // 迁移期（S6b-1 → S6b-3）：两包组件数组已交 core，「md3 ∩ harmony」在单实现下为空集，
  // 适配层的可见组件名应等于 core 契约的组件清单（27 名）+ ADAPTER_MEMBERS，与第 17 道判据 4a 同口径。
  // S6b-3 拆生成链时本分支随适配层一起删除（用 grep '迁移期' 锁定清零）。
  if (contract && contract.packages && contract.packages.core) {
    const core = contract.packages.core.exported || {};
    // 迁移期三部分：core 登记的组件 + core 登记的数据类型 + ADAPTER_MEMBERS；
    // 旧生成物自带的两个类型入口（AppTheme / KitColorScheme）一并计入（KitStyleId 已弃用，不入）。
    const names = [...new Set([
      ...(core.components || []),
      ...(core.dataTypes || []),
      ...ADAPTER_MEMBERS,
      'AppTheme',
      'KitColorScheme'
    ])];
    return { names, set: new Set(names), md3, harmony, migration: true };
  }
  const names = md3.names.filter((name) => harmony.set.has(name));
  const set = new Set(names);
  return { names, set, md3, harmony };
}

/** 读页面清单并校验形状（schemaVersion / route / title / exports 是硬要求；caps / essentialCaps 可选）。 */
function readManifest(path) {
  const file = abs(path);
  if (!existsSync(file)) fail([path + ' 不存在——demo 宿主的页面清单缺失（每页 → 所需导出名集合）']);
  let json;
  try {
    json = JSON.parse(readFileSync(file, 'utf8'));
  } catch (e) {
    fail([path + ' 不是合法 JSON — ' + e.message]);
  }
  if (json.schemaVersion !== 1) fail([path + ' 的 schemaVersion 必须是 1（当前 ' + JSON.stringify(json.schemaVersion) + '）']);
  if (!Array.isArray(json.pages) || json.pages.length === 0) fail([path + ' 的 pages 必须是非空数组']);
  const routes = new Set();
  const problems = [];
  const pages = [];
  for (const page of json.pages) {
    const route = page && page.route;
    const title = page && page.title;
    const exports = page && page.exports;
    const caps = page && page.caps !== undefined ? page.caps : [];
    const essentialCaps = page && page.essentialCaps !== undefined ? page.essentialCaps : [];
    if (typeof route !== 'string' || !ROUTE_RE.test(route)) {
      problems.push(path + ' 页 route 不合法：' + JSON.stringify(route) + '（须形如 pages/Home）');
      continue;
    }
    if (routes.has(route)) problems.push(path + ' 页 route 重复：' + route);
    routes.add(route);
    if (typeof title !== 'string' || title.trim() === '') problems.push(path + ' 页 ' + route + ' 缺 title');
    if (!Array.isArray(exports) || exports.length === 0) {
      problems.push(path + ' 页 ' + route + ' 的 exports 必须是非空数组');
      continue;
    }
    const bad = exports.filter((n) => typeof n !== 'string' || !IDENT_RE.test(n));
    if (bad.length > 0) problems.push(path + ' 页 ' + route + ' 的 exports 有非法标识符：' + bad.join(', '));
    for (const entry of [['caps', caps], ['essentialCaps', essentialCaps]]) {
      const field = entry[0];
      const list = entry[1];
      if (!Array.isArray(list)) {
        problems.push(path + ' 页 ' + route + ' 的 ' + field + ' 必须是数组');
        continue;
      }
      for (const key of list) {
        if (!CAP_KEYS.includes(key)) problems.push(path + ' 页 ' + route + ' 的 ' + field + ' 有未知能力名：' + JSON.stringify(key) + '（可用：' + CAP_KEYS.join(' / ') + '）');
      }
    }
    for (const key of essentialCaps) {
      if (Array.isArray(caps) && !caps.includes(key)) {
        problems.push(path + ' 页 ' + route + ' 的 essentialCaps 里的 ' + key + ' 不在 caps 里（essentialCaps 必须是 caps 的子集）');
      }
    }
    pages.push({ route, title, exports, caps, essentialCaps });
  }
  if (problems.length > 0) fail(problems);
  return pages;
}

/** 旧宿主的生成桶：保持历史文案逐字不变（P3 随目录删）。 */
function renderBarrel(template, exp, legacy) {
  const composition = exp.groups.map((g) => exp.counts[g] + ' ' + g).join(' + ');
  const generated = legacy
    ? '由 scripts/select-style.mjs 从 ' + CONTRACT_PATH + ' 的 packages.' + template + '.exported 生成（' + exp.names.length + ' 个名字）。'
    : '由 scripts/select-style.mjs --template ' + template + ' 从 ' + CONTRACT_PATH + ' 的 packages.' + template + '.exported 生成（' + exp.names.length + ' 个名字：' + composition + '）。';
  const how = legacy ? 'node scripts/select-style.mjs' : 'node scripts/select-style.mjs --template ' + template;
  const check = legacy ? 'node scripts/select-style.mjs --check' : 'node scripts/select-style.mjs --check --template ' + template;
  const head = [
    '/**',
    ' * kit.generated.ets —— 风格宿主的生成桶（**勿手改**）。',
    ' *',
    ' * ' + generated,
    ' * 风格：' + template + '（包 ' + exp.specifier + '）。显式具名 re-export，禁 export *（ADR 0010 §2 / §4）。',
    ' * 重新生成：' + how + '；校验：' + check,
    ' */'
  ];
  const clauses = exp.names.map((name, i) => '  ' + name + (i === exp.names.length - 1 ? '' : ','));
  return head.concat(['export {'], clauses, ["} from '" + exp.specifier + "';", '']).join('\n');
}

/**
 * dual 的适配层主题段（W5 / #196）：两套主题入口同时编进产物，写入口内部按 'kit.style' 分流。
 *
 * 为什么不能只装一套（W3 留下的边界）：装两包时切到 harmony，若主题模式 / 材质 / 色板仍打到 md3，
 * 就是「组件换了、主题没换」。所以写入口按生效风格转发到对应包的 AppTheme；两包状态各存各的
 *（md3.* / harmony.* 键名隔离），切风格只写当前生效的键，不做状态复制。
 * 为什么能力表是 getter 而不是字面量：色板 / 材质只有 md3 有，能力必须跟着**当前生效风格**走；
 * 静态字面量会让设置面板在 harmony 风格下渲染一个点了没反应的开关（假实现禁令，第 17 道 4c 判此形状）。
 */
function dualThemeLines() {
  const lines = [];
  lines.push('/** 色板 id 列表：两包里只有 md3 声明色板子维度（contract 差集：harmony 无 KitSchemeId），故恒取 md3 的表。 */');
  lines.push('export const KIT_PALETTES: string[] = paletteList();');
  lines.push('');
  lines.push('/** 色板表拷成 string[]：demo 只认下标与字符串，不依赖 Md3SchemeId 字面量类型。 */');
  lines.push('function paletteList(): string[] {');
  lines.push('  const out: string[] = [];');
  lines.push('  const ids: Md3SchemeId[] = Md3AppTheme.schemeIds;');
  lines.push('  for (let i = 0; i < ids.length; i += 1) {');
  lines.push('    out.push(ids[i]);');
  lines.push('  }');
  lines.push('  return out;');
  lines.push('}');
  lines.push('');
  lines.push('/** KitMode → md3 包的模式枚举（按成员名映射，不假设数值）。 */');
  lines.push('function toMd3Mode(mode: KitMode): Md3KitThemeMode {');
  lines.push('  if (mode === KitMode.Light) {');
  lines.push('    return Md3KitThemeMode.Light;');
  lines.push('  }');
  lines.push('  if (mode === KitMode.Dark) {');
  lines.push('    return Md3KitThemeMode.Dark;');
  lines.push('  }');
  lines.push('  return Md3KitThemeMode.System;');
  lines.push('}');
  lines.push('');
  lines.push('/** KitMode → 鸿蒙包的模式枚举（两包枚举名相同、取值同序，仍按成员名映射）。 */');
  lines.push('function toHarmonyMode(mode: KitMode): HarmonyKitThemeMode {');
  lines.push('  if (mode === KitMode.Light) {');
  lines.push('    return HarmonyKitThemeMode.Light;');
  lines.push('  }');
  lines.push('  if (mode === KitMode.Dark) {');
  lines.push('    return HarmonyKitThemeMode.Dark;');
  lines.push('  }');
  lines.push('  return HarmonyKitThemeMode.System;');
  lines.push('}');
  lines.push('');
  lines.push('/** 色板下标 → 包内色板 id（越界回落第 0 项；md3 的色板表恒非空）。 */');
  lines.push('function toSchemeId(index: number): Md3SchemeId {');
  lines.push('  const ids: Md3SchemeId[] = Md3AppTheme.schemeIds;');
  lines.push('  if (index >= 0 && index < ids.length) {');
  lines.push('    return ids[index];');
  lines.push('  }');
  lines.push('  return ids[0];');
  lines.push('}');
  lines.push('');
  lines.push("/** 当前生效风格是不是 md3：读 AppStorage 的 'kit.style'（与门面各 struct 同一个键，单一真源，不另设开关）。 */");
  lines.push('function kitStyleIsMd3(): boolean {');
  lines.push("  return (AppStorage.get<string>('kit.style') ?? 'md3') !== 'harmony';");
  lines.push('}');
  lines.push('');
  // 两张按包能力表按 CAPS_BY_TEMPLATE 现算生成（不再手抄一份，避免加能力时漏掉 dual）。
  for (const pkg of ['md3', 'harmony']) {
    const table = DUAL_PKG_CAPS[pkg];
    lines.push('/** 生效风格 = ' + pkg + ' 时的能力（按真值表现算；styleSwitch 在 dual 恒 true = 切回去的入口必须一直在）。' + (pkg === 'harmony'
      ? ' 鸿蒙包无 AppMaterial / elevation / 骨架 / 气泡 / 色板 / 进度波浪，故这些项 false。 */'
      : ' */'));
    lines.push('const KIT_CAPS_' + pkg.toUpperCase() + ': KitCaps = {');
    for (let i = 0; i < CAP_KEYS.length; i += 1) {
      const key = CAP_KEYS[i];
      lines.push('  ' + key + ': ' + (table[key] ? 'true' : 'false') + (i === CAP_KEYS.length - 1 ? '' : ','));
    }
    lines.push('};');
    lines.push('');
  }
  lines.push('/** 能力表（dual）：字段是 getter，在 build() 里读时现算——切风格后设置面板与页签按新风格重判，');
  lines.push(' *  harmony 风格下色板 / 材质 / 减少动效三段整段不渲染，而不是渲染成无效控件。 */');
  lines.push('class StyleCaps implements KitCaps {');
  for (let i = 0; i < CAP_KEYS.length; i += 1) {
    const key = CAP_KEYS[i];
    lines.push('  get ' + key + '(): boolean {');
    lines.push('    return kitStyleIsMd3() ? KIT_CAPS_MD3.' + key + ' : KIT_CAPS_HARMONY.' + key + ';');
    lines.push('  }');
    if (i !== CAP_KEYS.length - 1) lines.push('');
  }
  lines.push('}');
  lines.push('');
  lines.push('/** 当前生效风格的能力表：与单装档同名同形状（KIT_CAPS），但值是现算的。 */');
  lines.push('export const KIT_CAPS: KitCaps = new StyleCaps();');
  lines.push('');
  lines.push("/** demo 宿主的页面与设置面板读 'md3.revision' 作跨风格的主题版本号（@StorageProp 只收字面量）；");
  lines.push(' * 鸿蒙包 bump 的是 harmony.revision，这里给宿主补一次同名 bump，让页面画布 / 文案跟着重建。 */');
  lines.push('function bumpHostRevision(): void {');
  lines.push("  const current: number = AppStorage.get<number>('md3.revision') ?? 0;");
  lines.push("  AppStorage.setOrCreate<number>('md3.revision', current + 1);");
  lines.push('}');
  lines.push('');
  lines.push('/** 页面根主题壳（dual）：md3 侧仍是 KitTheme（负责过渡）；harmony 侧无 provider，靠 setMode + revision bump');
  lines.push(' * 让订阅组件重建取色（与单装鸿蒙档一致，无过渡为已知让步）。 */');
  lines.push('@Component');
  lines.push('export struct KitThemeShell {');
  lines.push("  @StorageProp('kit.style') @Watch('onStyleChange') kitShellStyle: string = 'md3';");
  lines.push("  @Prop @Watch('onModeChange') mode: KitMode = KitMode.System;");
  lines.push('  @Prop paletteIndex: number = 0;');
  lines.push('  @Prop reduceMotion: boolean = false;');
  lines.push('  @BuilderParam content: () => void = this.emptyContent;');
  lines.push('');
  lines.push('  @Builder');
  lines.push('  emptyContent() {');
  lines.push('    Column() {');
  lines.push('    }');
  lines.push('  }');
  lines.push('');
  lines.push('  /** 鸿蒙侧的壳：只给一个满屏容器（本包没有过渡 provider，壳不持状态）。 */');
  lines.push('  @Builder');
  lines.push('  harmonyHost() {');
  lines.push('    Column() {');
  lines.push('      this.content()');
  lines.push('    }');
  lines.push("    .width('100%')");
  lines.push("    .height('100%')");
  lines.push('  }');
  lines.push('');
  lines.push('  /** md3 侧的壳：paletteIndex / reduceMotion 只在 md3 有效（鸿蒙包无色板、无 motion 入口）。 */');
  lines.push('  @Builder');
  lines.push('  md3Host() {');
  lines.push('    KitTheme({ mode: toMd3Mode(this.mode), scheme: toSchemeId(this.paletteIndex), duration: this.reduceMotion ? 0 : Md3AppTheme.motion.duration.short4 }) {');
  lines.push('      this.content()');
  lines.push('    }');
  lines.push('  }');
  lines.push('');
  lines.push('  aboutToAppear(): void {');
  lines.push('    this.syncHarmonyMode();');
  lines.push('  }');
  lines.push('');
  lines.push('  onModeChange(propName: string): void {');
  lines.push('    this.syncHarmonyMode();');
  lines.push('  }');
  lines.push('');
  lines.push('  onStyleChange(propName: string): void {');
  lines.push('    this.syncHarmonyMode();');
  lines.push('  }');
  lines.push('');
  lines.push('  /** 只在 harmony 生效时把面板的中性 mode 写进 harmony.*（不读也不复制 md3.*，两套状态互不覆盖）。 */');
  lines.push('  syncHarmonyMode(): void {');
  lines.push('    if (!kitStyleIsMd3()) {');
  lines.push('      HarmonyAppTheme.setMode(toHarmonyMode(this.mode));');
  lines.push('      bumpHostRevision();');
  lines.push('    }');
  lines.push('  }');
  lines.push('');
  lines.push('  build() {');
  lines.push('    if (kitStyleIsMd3()) {');
  lines.push('      this.md3Host()');
  lines.push('    } else {');
  lines.push('      this.harmonyHost()');
  lines.push('    }');
  lines.push('  }');
  lines.push('}');
  lines.push('');
  lines.push('/** 写入主题模式：只写当前生效包——md3 风格下不碰 harmony.*，反之亦然（两套状态各自保留）。 */');
  lines.push('export function kitSetMode(mode: KitMode): void {');
  lines.push('  if (kitStyleIsMd3()) {');
  lines.push('    Md3AppTheme.setMode(toMd3Mode(mode));');
  lines.push('  } else {');
  lines.push('    HarmonyAppTheme.setMode(toHarmonyMode(mode));');
  lines.push('    bumpHostRevision();');
  lines.push('  }');
  lines.push('}');
  lines.push('');
  lines.push('/** 系统深浅色是宿主事实（不是用户主题选择）：两包都喂，切换风格后各自的 isDark 才算得对；');
  lines.push(' *  用户选择（mode / 色板 / 材质）只写当前生效包，所以这里不等于状态复制。 */');
  lines.push('export function kitSetSystemDark(dark: boolean): void {');
  lines.push('  Md3AppTheme.setSystemDark(dark);');
  lines.push('  HarmonyAppTheme.setSystemDark(dark);');
  lines.push('}');
  lines.push('');
  lines.push('/** 底栏材质是否生效：md3 风格走 AppMaterial 判定，harmony 风格恒 false（本包无材质门面）。 */');
  lines.push('export function kitMaterialOn(): boolean {');
  lines.push('  return kitStyleIsMd3() ? AppMaterial.allows(MaterialRole.Thin) : false;');
  lines.push('}');
  lines.push('');
  lines.push('/** 设备是否支持沉浸光感材质（harmony 风格恒 false，面板据此整段不渲染）。 */');
  lines.push('export function kitMaterialSupported(): boolean {');
  lines.push('  return kitStyleIsMd3() ? AppMaterial.supported() : false;');
  lines.push('}');
  lines.push('');
  lines.push('/** 材质总开关当前值（harmony 风格恒 false）。 */');
  lines.push('export function kitMaterialEnabled(): boolean {');
  lines.push('  return kitStyleIsMd3() ? AppMaterial.isEnabled() : false;');
  lines.push('}');
  lines.push('');
  lines.push('/** 开关材质总开关：只有 md3 风格有可写载体，harmony 风格下不动任何键。 */');
  lines.push('export function kitSetMaterialEnabled(on: boolean): void {');
  lines.push('  if (kitStyleIsMd3()) {');
  lines.push('    AppMaterial.setEnabled(on);');
  lines.push('  }');
  lines.push('}');
  lines.push('');
  lines.push('/** 悬浮底栏样式：harmony 风格或材质不生效返回 undefined = 不设该属性（回落实色背板）。 */');
  lines.push('export function kitFloatingTabBarStyle(): FloatingTabBarStyle | undefined {');
  lines.push('  if (!kitStyleIsMd3() || !kitMaterialOn()) {');
  lines.push('    return undefined;');
  lines.push('  }');
  lines.push('  const made = AppMaterial.resolveImmersive(MaterialRole.Thin, false);');
  lines.push('  if (made === undefined) {');
  lines.push('    return undefined;');
  lines.push('  }');
  lines.push('  const style: FloatingTabBarStyle = {');
  lines.push('    systemMaterial: made');
  lines.push('  };');
  lines.push('  return style;');
  lines.push('}');
  lines.push('');
  lines.push('/** 材质读数（真实值）：harmony 风格无材质门面，返回空串（设置面板该段不渲染）。 */');
  lines.push('export function kitMaterialStateText(): string {');
  lines.push('  if (!kitStyleIsMd3()) {');
  lines.push("    return '';");
  lines.push('  }');
  lines.push('  const state: uiMaterial.MaterialState = uiMaterial.getMaterialInfo().state;');
  lines.push("  let name: string = 'DEFAULT';");
  lines.push('  if (state === uiMaterial.MaterialState.ENABLE) {');
  lines.push("    name = 'ENABLE';");
  lines.push('  } else if (state === uiMaterial.MaterialState.DISABLE) {');
  lines.push("    name = 'DISABLE';");
  lines.push('  }');
  lines.push('  const enabled: boolean = AppMaterial.isEnabled();');
  lines.push('  const effective: boolean = AppMaterial.supported() && enabled;');
  lines.push("  return 'state=' + name + '  level=' + String(AppMaterial.level()) + '  supported=' + String(AppMaterial.supported()) +");
  lines.push("      '  enabled=' + String(enabled) + '  effective=' + String(effective);");
  lines.push('}');
  return lines;
}

/**
 * 适配层（#162）：交集重导出 + 风格无关的适配层自有成员。两套风格各出各的实现：
 * 能力表为 true 的项写真实调用，为 false 的项写空实现并注明「本包未提供」，不假装。
 */
function renderAdaptersOf(template, inter) {
  // dual 的适配层按 canonical（md3）出：主题入口（AppTheme / KitTheme / 色板）只装一套，
  // **风格切换只作用于组件门面**（facade.generated 里每个 struct 按 'kit.style' 分流两套实现）。
  // 这是有意的边界：两套 AppTheme 同时编进来会在适配层出现两套同名入口，等于把「风格」塞进主题层，
  // 与 ADR 0010 §4「风格是编译期装配概念」相悖；组件层才是真差异所在。
  const canon = template === DUAL_TEMPLATE ? CANONICAL_TEMPLATE : template;
  const pkgName = canon === 'md3' ? inter.md3.specifier : inter.harmony.specifier;
  const caps = CAPS_BY_TEMPLATE[template];
  if (!pkgName) fail(['packages.' + canon + '.name 缺失：' + CONTRACT_PATH]);
  if (!caps) fail(['未知风格 ' + template + '：没有登记 KIT_CAPS（见 scripts/select-style.mjs 的 CAPS_BY_TEMPLATE）']);
  const isMd3 = canon === 'md3';
  const names = inter.names;
  const lines = [];
  lines.push('/**');
  lines.push(' * kit.generated.ets —— demo 的**风格适配层**（**勿手改**）。');
  lines.push(' *');
  lines.push(' * 由 scripts/select-style.mjs --template ' + template + ' 从 ' + CONTRACT_PATH + ' 生成。');
  lines.push(' * 风格：' + template + (template === DUAL_TEMPLATE
    ? '（两包同装：' + inter.md3.specifier + ' + ' + inter.harmony.specifier + '；主题段双实现，按 kit.style 分流）。'
    : '（包 ' + pkgName + '）。'));
  lines.push(' * ① 交集重导出：' + names.length + ' 个「两包都导出」的名字（packages.md3.exported ∩ packages.harmony.exported）；');
  lines.push(' * ② KitMode ③ KitThemeShell ④ KIT_PALETTES ⑤ KIT_CAPS ⑥ 主题与材质的风格化入口（共 ' + ADAPTER_MEMBERS.length + ' 个自有成员）。');
  lines.push(' * demo 页面只许经本文件取组件与主题入口；第 17 道门禁判本文件的行白名单、名字集合与 KIT_CAPS。');
  lines.push(' * 重新生成：node scripts/select-style.mjs --template ' + template + '；校验：node scripts/select-style.mjs --check --template ' + template);
  lines.push(' */');
  if (template === DUAL_TEMPLATE) {
    // dual：两包的主题入口同时编进产物。md3 侧一律用别名（AppTheme / KitThemeMode 的重导出名归 md3，
    // 本层要同时拿两包的同类入口，不别名会撞名；别名只在本层可见，demo 侧看到的仍是同名重导出）。
    lines.push("import { AppMaterial, AppTheme as Md3AppTheme, KitTheme, KitThemeMode as Md3KitThemeMode, MaterialRole, Md3SchemeId } from '" + inter.md3.specifier + "';");
    lines.push("import { AppTheme as HarmonyAppTheme, KitThemeMode as HarmonyKitThemeMode } from '" + inter.harmony.specifier + "';");
    lines.push("import { uiMaterial } from '@kit.ArkUI';");
  } else if (isMd3) {
    lines.push("import { AppMaterial, AppTheme, KitTheme, KitThemeMode, MaterialRole, Md3SchemeId } from '" + pkgName + "';");
    lines.push("import { uiMaterial } from '@kit.ArkUI';");
  } else {
    lines.push("import { AppTheme, KitThemeMode } from '" + pkgName + "';");
  }
  lines.push('');
  lines.push('export {');
  for (let i = 0; i < names.length; i += 1) {
    lines.push('  ' + names[i] + (i === names.length - 1 ? '' : ','));
  }
  lines.push("} from '" + pkgName + "';");
  lines.push('');
  lines.push('/** 明暗模式：两包的同名枚举成员一致（KitThemeMode，0.19.0 起为唯一名字），本层给风格无关的同形入口。 */');
  lines.push('export enum KitMode {');
  lines.push('  Light = 0,');
  lines.push('  Dark = 1,');
  lines.push('  System = 2');
  lines.push('}');
  lines.push('');
  lines.push('/** 能力表字段：true = 当前风格包真的提供这一项；false = 本包未提供，demo 的对应段落不渲染。 */');
  lines.push('export interface KitCaps {');
  for (const key of CAP_KEYS) lines.push('  ' + key + ': boolean;');
  lines.push('}');
  lines.push('');
  if (template !== DUAL_TEMPLATE) {
    lines.push('/** 当前风格包的真实能力：' + CAP_KEYS.filter((k) => caps[k]).length + '/' + CAP_KEYS.length + ' 项可用（判据是包里有没有，不是想不想有）。 */');
    lines.push('export const KIT_CAPS: KitCaps = {');
    for (let i = 0; i < CAP_KEYS.length; i += 1) {
      const key = CAP_KEYS[i];
      lines.push('  ' + key + ': ' + (caps[key] ? 'true' : 'false') + (i === CAP_KEYS.length - 1 ? '' : ','));
    }
    lines.push('};');
    lines.push('');
  }
  // 字号倍数 / 全局配置（B 域）：按风格出同一套成员，core 的 KitConfig.fontScale 由 kitApplyConfig 消费。
  for (const line of fontScaleConfigLines(template)) lines.push(line);
  if (template === DUAL_TEMPLATE) {
    for (const line of dualThemeLines()) lines.push(line);
  } else if (isMd3) {
    lines.push('/** 色板 id 列表：md3 取 AppTheme.schemeIds（只读拷贝，demo 侧不持有 Md3SchemeId 类型）。 */');
    lines.push('export const KIT_PALETTES: string[] = paletteList();');
    lines.push('');
    lines.push('/** 色板表拷成 string[]：demo 只认下标与字符串，不依赖 Md3SchemeId 字面量类型。 */');
    lines.push('function paletteList(): string[] {');
    lines.push('  const out: string[] = [];');
    lines.push('  const ids = AppTheme.schemeIds;');
    lines.push('  for (let i = 0; i < ids.length; i += 1) {');
    lines.push('    out.push(ids[i]);');
    lines.push('  }');
    lines.push('  return out;');
    lines.push('}');
    lines.push('');
    lines.push('/** KitMode → 包内模式枚举（按成员名映射，不假设数值）。 */');
    lines.push('function toNativeMode(mode: KitMode): KitThemeMode {');
    lines.push('  if (mode === KitMode.Light) {');
    lines.push('    return KitThemeMode.Light;');
    lines.push('  }');
    lines.push('  if (mode === KitMode.Dark) {');
    lines.push('    return KitThemeMode.Dark;');
    lines.push('  }');
    lines.push('  return KitThemeMode.System;');
    lines.push('}');
    lines.push('');
    lines.push('/** 色板下标 → 包内色板 id（越界回落第 0 项；md3 的色板表恒非空）。 */');
    lines.push('function toSchemeId(index: number): Md3SchemeId {');
    lines.push('  const ids: Md3SchemeId[] = AppTheme.schemeIds;');
    lines.push('  if (index >= 0 && index < ids.length) {');
    lines.push('    return ids[index];');
    lines.push('  }');
    lines.push('  return ids[0];');
    lines.push('}');
    lines.push('');
    lines.push('/** 页面根主题壳：md3 是 KitTheme 组件（负责过渡），鸿蒙包没有对应件，故在适配层统一成同形入口。 */');
    lines.push('@Component');
    lines.push('export struct KitThemeShell {');
    lines.push('  @Prop mode: KitMode = KitMode.System;');
    lines.push('  @Prop paletteIndex: number = 0;');
    lines.push('  @Prop reduceMotion: boolean = false;');
    lines.push('  @BuilderParam content: () => void = this.emptyContent;');
    lines.push('');
    lines.push('  @Builder');
    lines.push('  emptyContent() {');
    lines.push('    Column() {');
    lines.push('    }');
    lines.push('  }');
    lines.push('');
    lines.push('  build() {');
    lines.push('    KitTheme({ mode: toNativeMode(this.mode), scheme: toSchemeId(this.paletteIndex), duration: this.reduceMotion ? 0 : AppTheme.motion.duration.short4 }) {');
    lines.push('      this.content()');
    lines.push('    }');
    lines.push('  }');
    lines.push('}');
    lines.push('');
    lines.push('/** 写入页面根的主题模式（minimal-install 演示用；全局设置走 AppStorage）。 */');
    lines.push('export function kitSetMode(mode: KitMode): void {');
    lines.push('  AppTheme.setMode(toNativeMode(mode));');
    lines.push('}');
    lines.push('');
    lines.push('/** 把系统深浅色喂进包内主题（EntryAbility 启动 / 配置变化时调用）。 */');
    lines.push('export function kitSetSystemDark(dark: boolean): void {');
    lines.push('  AppTheme.setSystemDark(dark);');
    lines.push('}');
    lines.push('');
    lines.push('/** 底栏材质是否生效：与 KitTabs 同一判定（总开关 && 设备支持 && 角色非 None）。 */');
    lines.push('export function kitMaterialOn(): boolean {');
    lines.push('  return AppMaterial.allows(MaterialRole.Thin);');
    lines.push('}');
    lines.push('');
    lines.push('/** 设备是否支持沉浸光感材质（不支持时设置面板把开关置灰）。 */');
    lines.push('export function kitMaterialSupported(): boolean {');
    lines.push('  return AppMaterial.supported();');
    lines.push('}');
    lines.push('');
    lines.push('/** 应用级材质总开关当前值。 */');
    lines.push('export function kitMaterialEnabled(): boolean {');
    lines.push('  return AppMaterial.isEnabled();');
    lines.push('}');
    lines.push('');
    lines.push('/** 开关材质总开关：关掉后各生效位回落 token 外观（Material.empty）。 */');
    lines.push('export function kitSetMaterialEnabled(on: boolean): void {');
    lines.push('  AppMaterial.setEnabled(on);');
    lines.push('}');
    lines.push('');
    lines.push('/** 悬浮底栏样式：材质不生效返回 undefined = 不设该属性（回落实色背板，不留半透明中间态）。 */');
    lines.push('export function kitFloatingTabBarStyle(): FloatingTabBarStyle | undefined {');
    lines.push('  if (!kitMaterialOn()) {');
    lines.push('    return undefined;');
    lines.push('  }');
    lines.push('  const made = AppMaterial.resolveImmersive(MaterialRole.Thin, false);');
    lines.push('  if (made === undefined) {');
    lines.push('    return undefined;');
    lines.push('  }');
    lines.push('  const style: FloatingTabBarStyle = {');
    lines.push('    systemMaterial: made');
    lines.push('  };');
    lines.push('  return style;');
    lines.push('}');
    lines.push('');
    lines.push('/** 材质读数（真实值，不伪造材质展示）：系统材质状态 + 本库总开关。 */');
    lines.push('export function kitMaterialStateText(): string {');
    lines.push('  const state: uiMaterial.MaterialState = uiMaterial.getMaterialInfo().state;');
    lines.push("  let name: string = 'DEFAULT';");
    lines.push('  if (state === uiMaterial.MaterialState.ENABLE) {');
    lines.push("    name = 'ENABLE';");
    lines.push('  } else if (state === uiMaterial.MaterialState.DISABLE) {');
    lines.push("    name = 'DISABLE';");
    lines.push('  }');
    lines.push('  const enabled: boolean = AppMaterial.isEnabled();');
    lines.push('  const effective: boolean = AppMaterial.supported() && enabled;');
    lines.push("  return 'state=' + name + '  level=' + String(AppMaterial.level()) + '  supported=' + String(AppMaterial.supported()) +");
    lines.push("      '  enabled=' + String(enabled) + '  effective=' + String(effective);");
    lines.push('}');
  } else {
    lines.push('/** 鸿蒙包没有色板子维度（contract notProvided：KitSchemeId / Md3SchemeId），故恒为空表。 */');
    lines.push('export const KIT_PALETTES: string[] = [];');
    lines.push('');
    lines.push('/** KitMode → 包内模式枚举（按成员名映射，不假设数值）；鸿蒙包的模式枚举名是 KitThemeMode。 */');
    lines.push('function toNativeMode(mode: KitMode): KitThemeMode {');
    lines.push('  if (mode === KitMode.Light) {');
    lines.push('    return KitThemeMode.Light;');
    lines.push('  }');
    lines.push('  if (mode === KitMode.Dark) {');
    lines.push('    return KitThemeMode.Dark;');
    lines.push('  }');
    lines.push('  return KitThemeMode.System;');
    lines.push('}');
    lines.push('');
    lines.push('/** demo 宿主的页面与设置面板读 \'md3.revision\' 作跨风格的主题版本号（@StorageProp 只收字面量）；');
    lines.push(' * 鸿蒙包 bump 的是 harmony.revision，这里给宿主补一次同名 bump，让页面画布 / 文案跟着重建。 */');
    lines.push('function bumpHostRevision(): void {');
    lines.push("  const current: number = AppStorage.get<number>('md3.revision') ?? 0;");
    lines.push("  AppStorage.setOrCreate<number>('md3.revision', current + 1);");
    lines.push('}');
    lines.push('');
    lines.push('/** 页面根主题壳：鸿蒙包没有 KitTheme provider（contract notProvided），本壳把 mode 下发到 AppTheme.setMode');
    lines.push(' *（写 harmony.themeMode 并 bump harmony.revision），组件靠 @StorageProp(\'harmony.revision\') 重建取色；');
    lines.push(' * 本包 AppTheme 无 motion 入口，切换无过渡动画（已知让步）。 */');
    lines.push('@Component');
    lines.push('export struct KitThemeShell {');
    lines.push("  @Prop @Watch('onModeChange') mode: KitMode = KitMode.System;");
    lines.push('  @Prop paletteIndex: number = 0;');
    lines.push('  @Prop reduceMotion: boolean = false;');
    lines.push('  @BuilderParam content: () => void = this.emptyContent;');
    lines.push('');
    lines.push('  @Builder');
    lines.push('  emptyContent() {');
    lines.push('    Column() {');
    lines.push('    }');
    lines.push('  }');
    lines.push('');
    lines.push('  aboutToAppear(): void {');
    lines.push('    kitSetMode(this.mode);');
    lines.push('  }');
    lines.push('');
    lines.push('  onModeChange(propName: string): void {');
    lines.push('    kitSetMode(this.mode);');
    lines.push('  }');
    lines.push('');
    lines.push('  build() {');
    lines.push('    Column() {');
    lines.push('      this.content()');
    lines.push('    }');
    lines.push("    .width('100%')");
    lines.push("    .height('100%')");
    lines.push('  }');
    lines.push('}');
    lines.push('');
    lines.push('/** 写入主题模式：鸿蒙包的 AppTheme.setMode 写 \'harmony.themeMode\' 并 bump \'harmony.revision\'，');
    lines.push(' * 订阅该键的组件重建并重取明暗两表（KIT_CAPS.themeMode = true）。 */');
    lines.push('export function kitSetMode(mode: KitMode): void {');
    lines.push('  AppTheme.setMode(toNativeMode(mode));');
    lines.push('  bumpHostRevision();');
    lines.push('}');
    lines.push('');
    lines.push('/** 把系统深浅色喂进包内主题（EntryAbility 启动 / 配置变化时调用）。 */');
    lines.push('export function kitSetSystemDark(dark: boolean): void {');
    lines.push('  AppTheme.setSystemDark(dark);');
    lines.push('  bumpHostRevision();');
    lines.push('}');
    lines.push('');
    lines.push('/** 鸿蒙包无 AppMaterial 门面（contract notProvided），材质一律不生效。 */');
    lines.push('export function kitMaterialOn(): boolean {');
    lines.push('  return false;');
    lines.push('}');
    lines.push('');
    lines.push('/** 同上：不支持材质。 */');
    lines.push('export function kitMaterialSupported(): boolean {');
    lines.push('  return false;');
    lines.push('}');
    lines.push('');
    lines.push('/** 同上：材质总开关恒关。 */');
    lines.push('export function kitMaterialEnabled(): boolean {');
    lines.push('  return false;');
    lines.push('}');
    lines.push('');
    lines.push('/** 同上：空实现。 */');
    lines.push('export function kitSetMaterialEnabled(on: boolean): void {');
    lines.push('}');
    lines.push('');
    lines.push('/** 同上：底栏不设悬浮材质，回落 token 实色背板。 */');
    lines.push('export function kitFloatingTabBarStyle(): FloatingTabBarStyle | undefined {');
    lines.push('  return undefined;');
    lines.push('}');
    lines.push('');
    lines.push('/** 同上：无材质读数（设置面板在 KIT_CAPS.material = false 时不渲染该段）。 */');
    lines.push('export function kitMaterialStateText(): string {');
    lines.push("  return '';");
    lines.push('}');
  }
  return lines.join('\n') + '\n';
}

function renderNav(template, exp, pages) {
  const head = [
    '/**',
    ' * nav.generated.ets —— 底栏导航的生成物（**勿手改**）。',
    ' *',
    ' * 由 scripts/select-style.mjs --template ' + template + ' 生成：底栏项 = demo/pages.manifest.json 里',
    ' * 「exports ⊆ 适配层可见名 且 essentialCaps 全满足」的页（' + pages.length + ' 项）。',
    ' * 风格：' + template + '（包 ' + exp.specifier + '）。所需导出被裁掉 / 能力不足的页面不在底栏里，也不进 main_pages.json。',
    ' * 重新生成：node scripts/select-style.mjs --template ' + template + '；校验：node scripts/select-style.mjs --check --template ' + template,
    ' */',
    '',
    '/** 底栏一项：route 与 main_pages.json 的 src 同值（如 pages/Home），title 为底栏文案。 */',
    'export interface KitNavEntry {',
    '  route: string;',
    '  title: string;',
    '}',
    '',
    '/** 当前风格下可用的页面，顺序与 demo/pages.manifest.json 一致。 */',
    'export const KIT_NAV_ENTRIES: KitNavEntry[] = ['
  ];
  const items = pages.map((page, i) => {
    const route = page.route.split("'").join("\\'");
    const title = String(page.title).split("'").join("\\'");
    return "  { route: '" + route + "', title: '" + title + "' }" + (i === pages.length - 1 ? '' : ',');
  });
  return head.concat(items, ['];', '']).join('\n');
}

function renderMainPages(pages) {
  // 与仓里既有的 main_pages.json 逐字节一致（无结尾换行），避免生成器带出无意义 diff。
  return JSON.stringify({ src: pages.map((page) => page.route) });
}

function walkEts(dir, out) {
  for (const name of readdirSync(dir)) {
    if (SKIP_DIRS.has(name)) continue;
    const p = join(dir, name);
    const st = statSync(p);
    if (st.isDirectory()) walkEts(p, out);
    else if (name.endsWith('.ets') || name.endsWith('.ts')) out.push(p);
  }
  return out;
}

/** 断言 1：从适配层 import 的名字 ⊆ 适配层可见名；断言 2：页面不得直接 import 包名（MD3_ONLY_ALLOW 除外）。 */
function scanHostImports(host, exp, adapterVisible, migration) {
  const rootDir = abs(host.ets);
  const result = { files: 0, adapterImports: 0, violations: [] };
  if (!existsSync(rootDir)) return result;
  for (const file of walkEts(rootDir, [])) {
    const base = file.slice(file.lastIndexOf(sep) + 1);
    if (GENERATED.has(base)) continue;
    result.files += 1;
    const text = readFileSync(file, 'utf8');
    IMPORT_RE.lastIndex = 0;
    let m;
    while ((m = IMPORT_RE.exec(text)) !== null) {
      const specifier = m[2];
      const isPackage = specifier === exp.specifier;
      const adapterBase = specifier.slice(specifier.lastIndexOf('/') + 1);
      // 页面 import 时可以不带 .ets 后缀，两种写法都认。
      const isAdapter = adapterBase === ADAPTER_FILE || adapterBase === ADAPTER_FILE.replace(/\.ets$/, '');
      if (isPackage) {
        if (MD3_ONLY_ALLOW.get(rel(file)) === undefined) {
          result.violations.push(
            rel(file) + " 直接 import '" + specifier + "'——页面必须经适配层（" + ADAPTER_DIR + '/' + ADAPTER_FILE + "）取组件与主题入口",
          );
        }
        continue;
      }
      if (!isAdapter) continue;
      // 旧宿主的 kit.generated 是它自己的桶（不是适配层），按包导出集判；demo 宿主按适配层可见名判。
      if (!host.adapters) continue;
      for (const raw of m[1].split(',')) {
        const piece = raw.trim();
        if (piece === '') continue;
        const name = piece.split(/\s+as\s+/)[0].trim().replace(/^type\s+/, '');
        result.adapterImports += 1;
        if (!adapterVisible.has(name)) {
          // 迁移期（S6b-1 → S6b-2）：页面里还留着对「不提供组件」与旧自有类型的引用，
          // 它们在 S6b-2 裁页面时才真正删除。这里降为警告，不改变退出码。
          if (migration) {
            warns.push('迁移期：' + rel(file) + " 从适配层 import 了 '" + name + "'（可见名之外，S6b-2 裁页面后消失）");
          } else {
            result.violations.push(rel(file) + " 从适配层 import 了 '" + name + "'，但它既不在两包交集也不在适配层自有成员里");
          }
        }
      }
    }
  }
  return result;
}

/** 一个 (宿主, 风格) 的全部生成物 + 全部断言结果；不写盘。 */
function evaluate(host, template, contract, inter) {
  // dual 的导出集 / 页面裁剪按 canonical（md3）判：两包同装时可达名字是并集里 md3 也有的部分，
  // 页面所需导出与 essentialCaps 都以 md3 为基线（鸿蒙侧独有能力由 CAPS 表如实标 false）。
  const exp = canonOf(template) === 'md3' ? inter.md3 : inter.harmony;
  const adapterVisible = new Set([...inter.names, ...ADAPTER_MEMBERS]);
  const caps = CAPS_BY_TEMPLATE[template];
  const outputs = [];
  const violations = [];
  const pages = [];
  const trimmedByCaps = [];
  const adapterContent = host.adapters ? renderAdaptersOf(template, inter) : null;
  // 门面（#184）：按 installed 集合生成的产物；installed 只装一个包时不生成 if 分支。
  const facadeContent = host.adapters ? renderFacadeOf(template, facadeInstalledOf(template), inter) : null;
  if (host.manifest) {
    const declared = readManifest(host.manifest);
    const missingExports = [];
    for (const page of declared) {
      const missing = page.exports.filter((name) => !adapterVisible.has(name));
      if (missing.length > 0) {
        missingExports.push({ route: page.route, missing });
        continue;
      }
      const unmet = page.essentialCaps.filter((key) => !caps[key]);
      if (unmet.length > 0) {
        trimmedByCaps.push({ route: page.route, caps: unmet });
        continue;
      }
      pages.push(page);
    }
    if (missingExports.length > 0) {
      // 迁移期（S6b-1 → S6b-2）：只放行「不提供」的 4 个组件（NOT_PROVIDED）——页面里对它们的引用
      // 在 S6b-2 裁页面时删除。其余缺失（数据类型、core 组件等）一律照旧报红，退出码 1。
      if (inter.migration === true) {
        const hardPages = [];
        for (const t of missingExports) {
          const hard = t.missing.filter((name) => !NOT_PROVIDED.has(name));
          const soft = t.missing.filter((name) => NOT_PROVIDED.has(name));
          if (hard.length > 0) hardPages.push({ route: t.route, missing: hard });
          if (soft.length > 0) warns.push('迁移期：' + t.route + ' 引用了不提供的组件 ' + soft.join(', ') + '（S6b-2 裁页面后消失）');
        }
        if (hardPages.length > 0) {
          violations.push(
            '（可见名 = core 契约组件 + 数据类型 + ADAPTER_MEMBERS）packages.' + template + ' 下 ' + hardPages.length + '/' + declared.length +
              ' 页所需导出不在适配层可见名里（需裁剪页面或补交集）：' + hardPages.map((t) => t.route).join(', '),
          );
          for (const t of hardPages) violations.push('' + t.route + ' 适配层缺：' + t.missing.join(', '));
        }
      } else {
        violations.push(
          'packages.' + template + ' 下 ' + missingExports.length + '/' + declared.length + ' 页所需导出不在适配层可见名里（需裁剪页面或补交集）：' +
            missingExports.map((t) => t.route).join(', '),
        );
        for (const t of missingExports) {
          violations.push(t.route + ' 需要 ' + declared.filter((p) => p.route === t.route)[0].exports.length + ' 个导出，适配层缺：' + t.missing.join(', '));
        }
      }
    }
    if (host.resources) {
      if (adapterContent !== null) outputs.push({ path: join(host.ets, ADAPTER_DIR, ADAPTER_FILE), content: adapterContent });
      if (facadeContent !== null) outputs.push({ path: join(host.ets, FACADE_FILE), content: facadeContent });
      outputs.push({ path: join(host.ets, 'nav.generated.ets'), content: renderNav(template, exp, pages) });
      outputs.push({ path: join(host.resources, 'main_pages.json'), content: renderMainPages(pages) });
    }
  }
  if (!host.resources && outputs.length === 0) {
    outputs.push({ path: join(host.ets, 'kit.generated.ets'), content: renderBarrel(template, exp, host.legacy === true) });
  }
  const scan = scanHostImports(host, exp, adapterVisible, inter.migration === true);
  violations.push(...scan.violations);
  return { exp, outputs, violations, pages, scan, trimmedByCaps, adapterContent };
}

function resolveHosts(hostArg) {
  if (!hostArg) return HOSTS;
  const norm = hostArg.split(sep).join('/').replace(/^\.\//, '').replace(/\/$/, '');
  const found = HOSTS.filter((h) => h.id === norm || h.ets === norm);
  if (found.length === 0) fail(['--host ' + hostArg + ' 未登记（可用：' + HOSTS.map((h) => h.id + ' = ' + h.ets).join(' / ') + '）']);
  return found;
}

function resolvePairs(contract, templateArg, hostArg) {
  const hosts = resolveHosts(hostArg);
  const pairs = [];
  if (templateArg) {
    // dual 是**装配档**而不是第三个风格包：contract.packages 里没有它（风格包只有 md3 / harmony），
    // 所以这里放行 dual，其余仍必须是 contract 里登记过的包。
    // S6b-2 迁移期：s6b2 与 dual 一样是**装配档**（不是风格包），contract.packages 里没有它。
    const assemblyTemplates = [DUAL_TEMPLATE, S6B2_TEMPLATE];
    if (!assemblyTemplates.includes(templateArg) && (!contract.packages || !contract.packages[templateArg])) {
      fail(['--template ' + templateArg + ' 不是 contract 里的包（可用：' + Object.keys((contract && contract.packages) || {}).join(' / ') + ' / ' + DUAL_TEMPLATE + '）']);
    }
    for (const host of hosts) {
      // 不支持该风格的宿主直接跳过（--template md3 就只处理 demo）；但显式点名 --host 时算用法错。
      if (!host.templates.includes(templateArg)) {
        if (hostArg) fail(['宿主 ' + host.id + ' 不支持风格 ' + templateArg + '（支持：' + host.templates.join(' / ') + '）']);
        continue;
      }
      if (existsSync(abs(host.ets))) pairs.push({ host, template: templateArg });
    }
  } else if (hostArg) {
    for (const host of hosts) {
      if (existsSync(abs(host.ets))) pairs.push({ host, template: host.templates[0] });
    }
  } else {
    for (const legacy of LEGACY_PAIRS) {
      const host = HOSTS.filter((h) => h.id === legacy.host)[0];
      if (host && existsSync(abs(host.ets))) pairs.push({ host, template: legacy.template });
    }
  }
  if (pairs.length === 0) {
    fail(['没有任何可处理的宿主' + (templateArg ? '（风格 ' + templateArg + ' 无可用宿主' : '（demo 目录不存在？') + '）']);
  }
  const seen = new Set();
  return pairs.filter((p) => {
    const key = p.host.id + ':' + p.template;
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}

const contract = readContract();
const inter = intersectionOf(contract);
const pairs = resolvePairs(contract, argValue('--template'), argValue('--host'));

const violations = [];
const reports = [];
const planned = [];
for (const pair of pairs) {
  const result = evaluate(pair.host, pair.template, contract, inter);
  violations.push(...result.violations);
  reports.push({
    host: pair.host.id,
    template: pair.template,
    exports: result.exp.names.length,
    intersection: inter.names.length,
    pages: result.pages.length,
    trimmed: result.trimmedByCaps.length,
    nav: pair.host.resources ? result.pages.length : 0,
    imports: result.scan.adapterImports
  });
  for (const out of result.outputs) planned.push({ path: rel(out.path), content: out.content });
  if (PRINT_ADAPTERS && result.adapterContent !== null) {
    planned.push({ path: rel(join(pair.host.ets, ADAPTER_DIR, ADAPTER_FILE)), content: result.adapterContent, printOnly: true });
  }
}
// 迁移期告警输出（S6b-1）：stderr、PASS 时也打印，每条带「迁移期」标记，便于在合并门槛上核对并计数。
for (const w of warns) console.error('  ' + w);
if (violations.length > 0) fail(violations);

if (PRINT_ADAPTERS) {
  for (const out of planned) {
    if (out.printOnly) process.stdout.write(out.content);
  }
  process.exit(0);
}

// 生成物与磁盘对账：--check 只报漂移，缺省写盘。只有落地风格（CANONICAL_TEMPLATE）逐字节对账，
// 其它风格只判「能无违规生成」——适配层 / nav / main_pages 是单文件单风格的，仓里同时只能落一种。
const drift = [];
// dual 也走逐字节对账：它同样是「仓里真正落地的一档」（落地模板由 templates.json 的 installed 集合判），
// 只对 md3 放行会让双包装配的适配层 / 门面 / nav 失去「手改即红」的覆盖。
const isCanonicalPass = pairs.every((p) => p.template === CANONICAL_TEMPLATE || p.template === DUAL_TEMPLATE);

// ── 切模板的三件落盘面（#168）────────────────────────────────────────────────
// 写档：按本次 demo 宿主 pair 的 template 写盘（md3 ↔ harmony 各一套）；
// --check 档：对着「盘上已选中的模板」逐字节比，显式 --template 时还要求盘上就是它——
// 「依赖 / runtimeOS / lock 与所选模板不符」必须当场点名，不许只报「生成物过期」。
const switchPairs = pairs.filter((p) => p.host.id === 'demo');
const switchReports = [];
const switchDrift = [];
let switchExpected = null;
if (switchPairs.length > 0) {
  const templateArg = argValue('--template');
  if (CHECK_ONLY) {
    const applied = detectedTemplate();
    switchExpected = templateArg !== null ? templateArg : applied;
    if (switchExpected === null) {
      fail([
        'demo 看不出选中了哪个模板：' + DEMO_ENTRY_PACKAGE + ' 里既没有 @arkui-kit/md3 也没有 @arkui-kit/harmony 依赖',
        '修复：node scripts/select-style.mjs --template md3'
      ]);
    }
    if (templateArg !== null && applied !== templateArg) {
      switchDrift.push('demo 落地的模板是 ' + String(applied) + '，与 --template ' + templateArg
        + ' 不符（先跑 node scripts/select-style.mjs --template ' + templateArg + ' 切换）');
    }
    for (const file of demoHostFiles(switchExpected)) {
      if (readTextIfExists(file.path) === file.content) continue;
      switchDrift.push(file.path + ' 与所选模板 ' + switchExpected + ' 不符：' + switchMismatch(switchExpected, file.path));
    }
    switchReports.push('switch=' + switchExpected);
  } else {
    for (const pair of switchPairs) {
      for (const file of demoHostFiles(pair.template)) {
        if (readTextIfExists(file.path) === file.content) continue;
        mkdirSync(dirname(abs(file.path)), { recursive: true });
        writeFileSync(abs(file.path), file.content, 'utf8');
      }
      switchReports.push('switch=' + pair.template);
    }
  }
}
for (const out of planned) {
  if (out.printOnly) continue;
  if (CHECK_ONLY && !isCanonicalPass) continue;
  const target = abs(out.path);
  const current = existsSync(target) ? readFileSync(target, 'utf8') : null;
  if (current === out.content) continue;
  // 迁移期（S6b-1）：可见名扩成「core 组件 + core 数据类型 + ADAPTER_MEMBERS + 旧自有类型」后，
  // 生成内容必然与磁盘上的旧产物不同——降为警告，S6b-2 重生成 / 删生成物时收口。
  if (CHECK_ONLY && inter.migration === true) {
    warns.push('迁移期：' + out.path + (current === null ? ' 不存在' : ' 与 contract 不一致（生成物过期，S6b-2 处理）'));
    continue;
  }
  drift.push(out.path + (current === null ? ' 不存在' : ' 与 contract 不一致（生成物过期）'));
  if (!CHECK_ONLY) {
    mkdirSync(dirname(target), { recursive: true });
    writeFileSync(target, out.content, 'utf8');
  }
}
if (CHECK_ONLY && drift.length > 0) {
  const hints = pairs.map((p) => 'node scripts/select-style.mjs --template ' + p.template + (p.host.legacy ? ' --host ' + p.host.id : ''));
  fail(['生成物与 contract 不一致（' + drift.length + ' 个文件）—— 重新生成：' + hints.join('；'), ...drift]);
}

if (CHECK_ONLY && switchDrift.length > 0) {
  fail([
    '切模板的三件落盘面与所选模板 ' + String(switchExpected) + ' 不符（' + switchDrift.length + ' 件）—— 重新生成：node scripts/select-style.mjs --template ' + String(switchExpected),
    ...switchDrift
  ]);
}

console.log(
  'PASS select-style ' +
    reports
      .map(
        (r) =>
          'host=' + r.host + ' template=' + r.template + ' exports=' + r.exports + ' intersection=' + r.intersection + ' pages=' + r.pages + ' trimmed=' + r.trimmed + ' nav=' + r.nav + ' imports=' + r.imports,
      )
      .join(' | ') +
    (switchReports.length > 0 ? ' ' + switchReports.join(' ') : '') +
    (CHECK_ONLY ? ' mode=check canonical=' + (isCanonicalPass ? 'yes' : 'no') : ' mode=write'),
);
