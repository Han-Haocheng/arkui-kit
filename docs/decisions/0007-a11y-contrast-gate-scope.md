# 0007 对比度门禁只判 token 层静态可算对（能力边界与基线纪律）

## 决定

第 11 道门禁 `scripts/check-a11y-contrast.mjs` 的职责边界**收窄到一句话**：它只判「token 表里
两组语义色值，按 WCAG 2.x 相对亮度算出来的对比度」够不够门槛。凡是要先知道「真实渲染时后面是什么」
才能算的可读性问题，一律不在它能力范围内，登记为**只能人测**，门禁不声称覆盖 WCAG 2.1 AA 全条款。

配套三条纪律（本次一并落地，见 issue #58）：

1. **判定对象按消费点定**。`PAIRS` 表每一对都必须登记 `consumers[{path,line,usage}]`，缺字段即
   FAIL（防新增 pair 静默混入）。`consumers` 为空数组是**显式声明「今天没有消费点」**：该对仍照常
   算（达标就白赚覆盖，不隐藏），但**不达标时降级 `skipped(reason=no-consumer)`**，不进 `known`、
   不进 `fail` —— 没人渲染的缺陷不是可见缺陷，不许拿它当基线。`onTertiary/tertiary`（light 2.39 /
   dark 2.93）即按此移出判定。
2. **`outline/surface` 按消费类拆开**，阈值都还是 3.0，差别在是否豁免 WCAG 1.4.11：
   - `outline/surface#decorative`：outlined Button / Chip 的描边 —— 文本标签已经标识了控件，
     属「有可用标签的装饰边界」，豁免，进 `skipped(reason=decorative-boundary)`；
   - `outline/surface#control`：Checkbox / Radio 未选中框、Switch off track —— 是**唯一**的
     可达性线索，无豁免，2.85 真不达标，保留为 `known`。
   两者合成一个 `outline/surface` 会同时掩盖「装饰豁免」和「控件真红」两种结论，所以必须拆。
3. **基线条目是债，不是免死金牌**。每条必须绑定 `consumers` + `issue` + `expiresAt` + `why`；
   已达标（stale）与已过期（expiresAt 过今天）**都转失败**；比率按 `max(0.05, 2%·ratio)` 相对容差
   防漂移；条目数受 `meta.entriesCeiling` 单调不增约束；季度复审日期 `meta.nextReviewBy` 过期即红。
   合成后仍不达标的条目必须写 `assumption`（按哪个不透明底合成），否则红。

## 不可算的七类（只能人测，门禁不覆盖）

| # | 不可算项 | 为什么 token 层算不出 | 在哪测 |
|---|---|---|---|
| 1 | 真实渲染背景 / 半透明叠层 | 门禁只知道「按本 mode 的 `background` 或黑白合成」；真实一层叠一层时底色由运行时决定（如半透明 Sheet 压在列表上） | 真机逐页看 + 截图比对 |
| 2 | 模糊材质（`backgroundBlurStyle` / 沉浸光感） | 模糊后底色是采样出来的图像均值，随滚动内容变化，静态无解 | 模拟器/真机 |
| 3 | 图片与渐变底 | 对比度取决于任意像素，需整图最坏点采样 | 真机 + 设计审查 |
| 4 | 动态字号放大（系统字体 200%） | 门槛档位会从「正文 4.5」在字号变大后切换语义，且放大后换行/截断都影响可读性 | 真机设系统字号 |
| 5 | TalkBack 语义与朗读顺序 | 与色值无关，属语义树 | 真机开 TalkBack |
| 6 | 色弱模拟（protan/deutan/tritan） | WCAG 亮度公式只算明度差，不建模色相混淆；两条等亮度不同色域的色在色弱眼里可能糊成一片 | 色弱模拟器 + 人工判断 |
| 7 | 2.5.8 触控热区（≥48vp） | 属尺寸而非颜色，另由 `check-layout-stability.mjs` 之外的设备测覆盖 | 真机手指/工具量 |

另：门禁的「半透明合成」本身是**假设**而不是事实 —— `outline=#66000000` 只有在纯色 `surface`
（light `#FFFFFF`）上合成才是 2.85；表面一换叠层、图片或模糊材质，这个数就失真。所以门禁把合成
假设写进输出的 `compositionAssumptions` 与基线条目的 `assumption` 字段，**不把合成结果当成观感结论**。

## 背景

#54 落地这道门禁时用了「28 对 × 2 风格 × 明暗 = 112 项」，把两套风格里所有语义对一视同仁地判。
实测 7 条不达标，其中：

- `onTertiary/tertiary` 在 kit 里**根本没有消费点**（`grep -rn 'tertiary' kit/src/main/ets --include=*.ets`
  在非 `theme/` 目录 0 命中）；把它当 `known` 等于给一个没人能看到的缺陷发免死金牌，还让
  「known=7」这个数字虚高。#58 裁决改为 `skipped(no-consumer)`。
- `outline/surface` light 2.85 被当成一条缺陷，但它其实混了两类消费点：装饰描边（可豁免）与控件
  边界（不可豁免）。混在一起时「要不要修」永远说不清。#58 按消费类拆开。
- 基线的 `stale` 只打印不失败、容差固定 0.05、条目数无上限、条目没绑定 issue 与到期日 —— 这套
  组合会让基线**只涨不消**：token 修好了门禁照样绿，没人被迫删条目。

## 后果

- 默认输出：`pairs=116 fail=0 known=5 skipped=2 excluded=4 composition=22`（2 风格 × 明暗 4 槽位 × 29 对）；
  `--strict` 下 `fail=5` 并 exit 1。`excluded`（本来就不是可读性对）与 `skipped`（口径收窄后
  移出判定）分开计数，避免「豁免变多」被误读成「门禁变松」。
- 基线从 7 条缩到 5 条（`onError/error` × 2、`error/surface`、`onPrimary/primary` dark、
  `outline/surface#control`），全部 `issue: #58`、`expiresAt: 2027-03-31`。下一次复审在季度末，
  到期不审即红。
- 新增 pair 的门槛抬高：必须写清 `consumers`（路径 + 行号 + 一句用途），且注册的行必须真的引用
  该 token 名（行级防腐烂）——「注册了 consumer 但代码早搬走」也会红。
- 这份 ADR 不改变任何 token 数值，也不引入设备依赖；它约束的是**门禁能声称什么**。

## 回链

- issue #58（口径收窄 + 基线加固 + 本 ADR）
- `docs/ci.md` §3「挡不住什么」（本 ADR 的七类不可算项与之同源）
- `docs/decisions/0004-multi-style-template.md`（多风格定位，本门禁的存在理由）
- `scripts/check-a11y-contrast.mjs`（口径的可执行实现，脚本头注释与本 ADR 必须同步）

## 追加（#59，2026-12-05）

#59 换错误语义的消费角色（官方色值一律不动）后，本 ADR 的「默认输出」与「基线条目」两段数字随之收敛。
此处**只追加现状、不改上文的历史记录**：

- 默认输出变为 `pairs=120 fail=0 known=2 skipped=3 excluded=4 composition=22`（30 对 × 2 风格 × 明暗）；
  `--strict` 下 `fail=2`。`error/surface` 按「非文本图形 / 错误文本」拆成 `error/surface#graphic`
  （3.0，图标与 Badge 圆点，4.04 / 4.26 通过）与 `onErrorContainer/surface`（4.5，错误文本，17.15 / 16.24）。
- 基线从 5 条缩到 2 条（`onPrimary/primary` dark 3.99、`outline/surface#control` light 2.85），
  `meta.entriesCeiling` 5 → 2；`onError/error`（4.04 / 4.26）与 `error/surface`（4.04）已无正文消费点，
  按 `skipped(no-consumer)` 移出判定 —— #58 的「无 consumer / stale 必须删除」规则由此兑现。
- 这条追加不改变门禁的能力边界：它仍然只判 token 层静态可算对，真实观感仍只能人测。

## 追加（#63，2026-12-05）

第 13 道门禁 `scripts/check-a11y-touch.mjs` 把「可点元素热区 >= 48vp」与「可点元素要有
`accessibilityText`」落成机械检查。它的边界与第 11 道同构：**只判源码声明，不判渲染**。
上文那张七类不可算项的表继续成立，其中第 7 条（2.5.8 触控热区）由「完全不可算」细化为
「源码声明可算、真实热区不可算」：

| # | 不可算项 | 门禁 13 为什么算不出 | 在哪测 |
|---|---|---|---|
| 1 | 动态字号放大（系统字号 200% / 1.3×） | 字号放大后行高、换行、截断一起变，`spacing` 组合不再等于实际高度 | 真机设系统字号 |
| 2 | TalkBack 语义与朗读顺序 | 门禁只断言 `accessibilityText(...)` 这个调用存在，不校验文案对不对、也不建语义树顺序 | 真机开 TalkBack |
| 3 | 色弱模拟（protan/deutan/tritan） | 与第 11 道同因：亮度公式不建模色相混淆，尺寸门禁更不涉及 | 色弱模拟器 + 人工判断 |
| 4 | 真实渲染热区 | 父级裁剪（`clip(true)`）、叠层遮挡、`scale` 变换、拖拽/长按热区都会改实际可点范围；门禁只看 `.width` / `.height` / `.constraintSize` 的**声明值** | 真机手指量 |

另两条纪律（与第 11 道同一套，不另造）：

- **基线条目是债不是豁免**：stale（缺口补上了）与 `expiresAt` 过期都转失败，`meta.entriesCeiling`
  单调不增；元素或处理器删改即「基线腐烂」转红。缺口补上却还挂在基线上，必须同 PR 删条目。
- **初始 `known=24` 的构成要分开看**：a11y 15 条（18 个可点目标里只有 3 个有 `accessibilityText`，
  即 Switch / NavigationBar / NavigationRail）是真实语义缺口；size 9 条里只有 1 条是**真不达标**
  （SearchField 输入框 32vp），其余 8 条是「源码声明层不可判」（内容撑高 / 下界写在子节点 / `Prop` 驱动）。
  两者用不同的 `reason` 分开记，不混为一谈 —— 把不可判说成不达标是夸大，把不达标说成不可判是掩盖。

## 追加（#69，2026-12-05）

#69 把上面那张表里的缺口全部修掉，门禁输出变成 `targets=18 fail=0 known=0 skipped=11 unjudged=14`，
基线条目清零、`meta.entriesCeiling` 24 → 0。此处只追加现状与一条新边界，不改上文历史记录：

- **15 个可点元素补 `accessibilityText`**：名字来源于组件自己的 props（标签 / 标题 / 当前值 / 动作文案 /
  当前页签），`ResourceStr` 标签取字符串形态；`KitCard` 的内容由 `@BuilderParam` 注入、组件看不到文字，
  新增可选 `accessibilityLabel`，留空退回「卡片」+ 状态 —— **名字的准确性仍由人审**，门禁只断言调用存在。
- **8 条 `unresolved` 改成 `constraintSize` 下界**：这不是「算出一个精确尺寸」，而是**声明一条平台会强制执行的
  下界**（`minWidth / minHeight = 48`）——门禁从此判的不再是「内容大概多高」，而是「有没有写下界」。
- **新增边界（只增不改）**：`design-size-shift`。修热区会真的改视觉尺寸（本例分段项 24 → 48、返回键
  37×44 → 48×48），门禁判不出「改得好不好看」，也判不出「48 是否挤压了别的元素」；这类尺寸位移必须写进
  PR 与 CHANGELOG 由人裁决，**不许拿门禁绿当视觉批准**。
- 顺带修掉第 11 道对比度门禁的 5 处 consumer 行号位移（源码插入行后注册点错位），阈值与口径未动。

