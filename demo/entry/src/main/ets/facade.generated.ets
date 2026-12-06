/**
 * facade.generated.ets —— 风格门面（**勿手改**）。
 *
 * 由 scripts/select-style.mjs --template dual 生成：每个门面 struct 只把中性 props 原样转交给
 * installed 包里的同名组件，不含实现 / 不自绘 / 不写兜底空实现（ADR 0010 §6）。
 * installed：md3 / harmony（装配面声明在 demo/templates.json，第 17 道判它与依赖集同源）。
 * 为什么门面不放 core：门面要同时引用两包才能 if 分流，放 core 会破坏「只装一个不编入」（ADR 0010 §1）。
 * core 只放风格无关的映射入口（KitMode ⇄ 包内枚举成员名，见 kit-core 的 kitModeToMd3 / kitModeToHarmony）。
 * 本文件只 import installed 里的包：第 17 道 check-contract.mjs 的 C1 / C3 段判这条（多引一个包、或 if 分支写了没装的包，即红）。
 * 覆盖范围（W2c，29 个）：KitText / KitIcon / KitDivider / KitButton / KitBadge / KitSpinner / KitSwitch / KitCheckbox / KitRadio / KitSlider / KitCardHeader / KitFormField / KitSearchField / KitSegmentedControl / KitSnackbar / KitChip / KitCard / KitTopBar / KitTabs / KitBottomSheet / KitDialog / KitProgress / KitListItem / KitDrawer / KitSideSheet / KitMenu / KitSectionList / KitNavigationRail / KitNavigationBar。
 * 异形组件（props 带包内专有数组类型）全部在册：KitMenu / KitSectionList / KitNavigationRail / KitNavigationBar；
 * 它们的 props 用 core 的中性数据接口（本文件已投影），build() 里经 kitMenuItemDataTo<Pkg> 等逐字段转成各包同名类型。
 * 默认值取自包内 export struct 成员上的初值（生成期解析源码，两包一致才采用）：全部字段都有稳定默认值。
 * 重新生成：node scripts/select-style.mjs --template dual；校验：node scripts/select-style.mjs --check --template dual
 */
import { KitText as Md3KitText, KitIcon as Md3KitIcon, KitDivider as Md3KitDivider, KitButton as Md3KitButton, KitBadge as Md3KitBadge, KitSpinner as Md3KitSpinner, KitSwitch as Md3KitSwitch, KitCheckbox as Md3KitCheckbox, KitRadio as Md3KitRadio, KitSlider as Md3KitSlider, KitCardHeader as Md3KitCardHeader, KitFormField as Md3KitFormField, KitSearchField as Md3KitSearchField, KitSegmentedControl as Md3KitSegmentedControl, KitSnackbar as Md3KitSnackbar, KitChip as Md3KitChip, KitCard as Md3KitCard, KitTopBar as Md3KitTopBar, KitTabs as Md3KitTabs, KitBottomSheet as Md3KitBottomSheet, KitDialog as Md3KitDialog, KitProgress as Md3KitProgress, KitListItem as Md3KitListItem, KitDrawer as Md3KitDrawer, KitSideSheet as Md3KitSideSheet, KitMenu as Md3KitMenu, KitSectionList as Md3KitSectionList, KitNavigationRail as Md3KitNavigationRail, KitNavigationBar as Md3KitNavigationBar, KitMenuItem as Md3KitMenuItem, KitSection as Md3KitSection, KitNavItem as Md3KitNavItem, KitTextScale, KitTextTone, KitButtonVariant, KitBadgeTone, KitSpinnerSize, KitChipVariant, KitCardVariant, KitProgressType } from '@arkui-kit/md3';
import { KitText as HarmonyKitText, KitIcon as HarmonyKitIcon, KitDivider as HarmonyKitDivider, KitButton as HarmonyKitButton, KitBadge as HarmonyKitBadge, KitSpinner as HarmonyKitSpinner, KitSwitch as HarmonyKitSwitch, KitCheckbox as HarmonyKitCheckbox, KitRadio as HarmonyKitRadio, KitSlider as HarmonyKitSlider, KitCardHeader as HarmonyKitCardHeader, KitFormField as HarmonyKitFormField, KitSearchField as HarmonyKitSearchField, KitSegmentedControl as HarmonyKitSegmentedControl, KitSnackbar as HarmonyKitSnackbar, KitChip as HarmonyKitChip, KitCard as HarmonyKitCard, KitTopBar as HarmonyKitTopBar, KitTabs as HarmonyKitTabs, KitBottomSheet as HarmonyKitBottomSheet, KitDialog as HarmonyKitDialog, KitProgress as HarmonyKitProgress, KitListItem as HarmonyKitListItem, KitDrawer as HarmonyKitDrawer, KitSideSheet as HarmonyKitSideSheet, KitMenu as HarmonyKitMenu, KitSectionList as HarmonyKitSectionList, KitNavigationRail as HarmonyKitNavigationRail, KitNavigationBar as HarmonyKitNavigationBar, KitMenuItem as HarmonyKitMenuItem, KitSection as HarmonyKitSection, KitNavItem as HarmonyKitNavItem, KitTextScale as HarmonyKitTextScale, KitTextTone as HarmonyKitTextTone, KitButtonVariant as HarmonyKitButtonVariant, KitBadgeTone as HarmonyKitBadgeTone, KitSpinnerSize as HarmonyKitSpinnerSize, KitChipVariant as HarmonyKitChipVariant, KitCardVariant as HarmonyKitCardVariant, KitProgressType as HarmonyKitProgressType } from '@arkui-kit/harmony';

/**
 * 中性数据接口：原样投影自 packages/core/kit-core/Index.ets 的 marker 段（单一真源在 core，勿在此手改）。
 * 为什么是投影而不是 import：门面只许 import installed 里的包（第 17 道 C1），而 @arkui-kit/core 不是
 * demo 的依赖（依赖集必须等于 installed，第 17 道 A）——「同源」由生成器保证，--check 逐字节对账。
 */
// 谁用：props 带「包内专有数组类型」的 4 个组件（KitMenu / KitSectionList / KitNavigationRail / KitNavigationBar）。
// 两包里同名的 KitMenuItem / KitSection / KitNavItem 属各自模块的不同类型，门面不能把一侧的类型当另一侧传，
// 所以在 core 定义这套风格无关的中性数据接口：门面按它声明 props，调用侧再逐字段映射成各包同名类型
// （ADR 0010 §6：门面只做纯数据映射，不猜语义、不自绘）。
// 字段口径：两包同名类型的**公共投影**（两包字段集合逐项一致，见 packages/*/src/main/ets 的 KitMenuItem / KitSection / KitNavItem）。
// 为什么门面不直接 import 本段：demo 的 @arkui-kit/* 依赖集必须等于 templates.json 的 installed（风格包），
// 门面的 @arkui-kit/* import 也必须是 installed 子集（第 17 道 check-contract.mjs 的 A / C1 判据）。
// 故本段是**单一真源**：scripts/select-style.mjs 生成门面时把它原样投影进去，--check 逐字节对账防漂移。
export interface KitMenuItemData {
  label: string
  selected?: boolean
  disabled?: boolean
  divider?: boolean
}

export interface KitSectionData {
  title: string
  items: string[]
}

export interface KitNavItemData {
  label: string
  symbol?: Resource
  glyph?: string
  badge?: number
  badgeDot?: boolean
  disabled?: boolean
}

/** KitMenuItemData（core 的中性数据）→ md3 包的 KitMenuItem[]：逐字段纯数据映射。 */
function kitMenuItemDataToMd3(v: KitMenuItemData[]): Md3KitMenuItem[] {
  const out: Md3KitMenuItem[] = [];
  for (let i = 0; i < v.length; i++) {
    out.push({ label: v[i].label, selected: v[i].selected, disabled: v[i].disabled, divider: v[i].divider });
  }
  return out;
}

/** KitMenuItemData（core 的中性数据）→ harmony 包的 KitMenuItem[]：逐字段纯数据映射。 */
function kitMenuItemDataToHarmony(v: KitMenuItemData[]): HarmonyKitMenuItem[] {
  const out: HarmonyKitMenuItem[] = [];
  for (let i = 0; i < v.length; i++) {
    out.push({ label: v[i].label, selected: v[i].selected, disabled: v[i].disabled, divider: v[i].divider });
  }
  return out;
}

/** KitSectionData（core 的中性数据）→ md3 包的 KitSection[]：逐字段纯数据映射。 */
function kitSectionDataToMd3(v: KitSectionData[]): Md3KitSection[] {
  const out: Md3KitSection[] = [];
  for (let i = 0; i < v.length; i++) {
    out.push({ title: v[i].title, items: v[i].items });
  }
  return out;
}

/** KitSectionData（core 的中性数据）→ harmony 包的 KitSection[]：逐字段纯数据映射。 */
function kitSectionDataToHarmony(v: KitSectionData[]): HarmonyKitSection[] {
  const out: HarmonyKitSection[] = [];
  for (let i = 0; i < v.length; i++) {
    out.push({ title: v[i].title, items: v[i].items });
  }
  return out;
}

/** KitNavItemData（core 的中性数据）→ md3 包的 KitNavItem[]：逐字段纯数据映射。 */
function kitNavItemDataToMd3(v: KitNavItemData[]): Md3KitNavItem[] {
  const out: Md3KitNavItem[] = [];
  for (let i = 0; i < v.length; i++) {
    out.push({ label: v[i].label, symbol: v[i].symbol, glyph: v[i].glyph, badge: v[i].badge, badgeDot: v[i].badgeDot, disabled: v[i].disabled });
  }
  return out;
}

/** KitNavItemData（core 的中性数据）→ harmony 包的 KitNavItem[]：逐字段纯数据映射。 */
function kitNavItemDataToHarmony(v: KitNavItemData[]): HarmonyKitNavItem[] {
  const out: HarmonyKitNavItem[] = [];
  for (let i = 0; i < v.length; i++) {
    out.push({ label: v[i].label, symbol: v[i].symbol, glyph: v[i].glyph, badge: v[i].badge, badgeDot: v[i].badgeDot, disabled: v[i].disabled });
  }
  return out;
}

/** 风格选择不做成模块级变量：每个门面 struct 自己 @StorageProp('kit.style') 订阅（见各 struct 成员），
 * 好处是切风格由状态管理驱动重建，不依赖「谁先去调一个 setter」，也就不存在漏调一处的分支。 */

/** KitTextScale（md3 包的类型）→ harmony 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */
function KitTextScaleToHarmony(v: KitTextScale): HarmonyKitTextScale {
  if (v === KitTextScale.LabelSmall) {
    return HarmonyKitTextScale.LabelSmall;
  }
  if (v === KitTextScale.BodyMedium) {
    return HarmonyKitTextScale.BodyMedium;
  }
  if (v === KitTextScale.TitleMedium) {
    return HarmonyKitTextScale.TitleMedium;
  }
  if (v === KitTextScale.TitleLarge) {
    return HarmonyKitTextScale.TitleLarge;
  }
  if (v === KitTextScale.HeadlineSmall) {
    return HarmonyKitTextScale.HeadlineSmall;
  }
  if (v === KitTextScale.DisplayLarge) {
    return HarmonyKitTextScale.DisplayLarge;
  }
  if (v === KitTextScale.DisplayMedium) {
    return HarmonyKitTextScale.DisplayMedium;
  }
  if (v === KitTextScale.DisplaySmall) {
    return HarmonyKitTextScale.DisplaySmall;
  }
  if (v === KitTextScale.HeadlineLarge) {
    return HarmonyKitTextScale.HeadlineLarge;
  }
  if (v === KitTextScale.HeadlineMedium) {
    return HarmonyKitTextScale.HeadlineMedium;
  }
  if (v === KitTextScale.TitleSmall) {
    return HarmonyKitTextScale.TitleSmall;
  }
  if (v === KitTextScale.BodyLarge) {
    return HarmonyKitTextScale.BodyLarge;
  }
  if (v === KitTextScale.BodySmall) {
    return HarmonyKitTextScale.BodySmall;
  }
  if (v === KitTextScale.LabelLarge) {
    return HarmonyKitTextScale.LabelLarge;
  }
  if (v === KitTextScale.LabelMedium) {
    return HarmonyKitTextScale.LabelMedium;
  }
  return HarmonyKitTextScale.LabelSmall;
}

/** KitTextTone（md3 包的类型）→ harmony 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */
function KitTextToneToHarmony(v: KitTextTone): HarmonyKitTextTone {
  if (v === KitTextTone.OnSurface) {
    return HarmonyKitTextTone.OnSurface;
  }
  if (v === KitTextTone.OnSurfaceVariant) {
    return HarmonyKitTextTone.OnSurfaceVariant;
  }
  if (v === KitTextTone.Primary) {
    return HarmonyKitTextTone.Primary;
  }
  if (v === KitTextTone.Error) {
    return HarmonyKitTextTone.Error;
  }
  if (v === KitTextTone.OnPrimary) {
    return HarmonyKitTextTone.OnPrimary;
  }
  if (v === KitTextTone.OnSecondaryContainer) {
    return HarmonyKitTextTone.OnSecondaryContainer;
  }
  if (v === KitTextTone.OnErrorContainer) {
    return HarmonyKitTextTone.OnErrorContainer;
  }
  return HarmonyKitTextTone.OnSurface;
}

/** KitButtonVariant（md3 包的类型）→ harmony 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */
function KitButtonVariantToHarmony(v: KitButtonVariant): HarmonyKitButtonVariant {
  if (v === KitButtonVariant.Filled) {
    return HarmonyKitButtonVariant.Filled;
  }
  if (v === KitButtonVariant.Tonal) {
    return HarmonyKitButtonVariant.Tonal;
  }
  if (v === KitButtonVariant.Outlined) {
    return HarmonyKitButtonVariant.Outlined;
  }
  if (v === KitButtonVariant.Text) {
    return HarmonyKitButtonVariant.Text;
  }
  if (v === KitButtonVariant.Elevated) {
    return HarmonyKitButtonVariant.Elevated;
  }
  return HarmonyKitButtonVariant.Filled;
}

/** KitBadgeTone（md3 包的类型）→ harmony 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */
function KitBadgeToneToHarmony(v: KitBadgeTone): HarmonyKitBadgeTone {
  if (v === KitBadgeTone.Error) {
    return HarmonyKitBadgeTone.Error;
  }
  if (v === KitBadgeTone.Primary) {
    return HarmonyKitBadgeTone.Primary;
  }
  return HarmonyKitBadgeTone.Error;
}

/** KitSpinnerSize（md3 包的类型）→ harmony 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */
function KitSpinnerSizeToHarmony(v: KitSpinnerSize): HarmonyKitSpinnerSize {
  if (v === KitSpinnerSize.Small) {
    return HarmonyKitSpinnerSize.Small;
  }
  if (v === KitSpinnerSize.Large) {
    return HarmonyKitSpinnerSize.Large;
  }
  return HarmonyKitSpinnerSize.Small;
}

/** KitChipVariant（md3 包的类型）→ harmony 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */
function KitChipVariantToHarmony(v: KitChipVariant): HarmonyKitChipVariant {
  if (v === KitChipVariant.Assist) {
    return HarmonyKitChipVariant.Assist;
  }
  if (v === KitChipVariant.Filter) {
    return HarmonyKitChipVariant.Filter;
  }
  return HarmonyKitChipVariant.Assist;
}

/** KitCardVariant（md3 包的类型）→ harmony 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */
function KitCardVariantToHarmony(v: KitCardVariant): HarmonyKitCardVariant {
  if (v === KitCardVariant.Filled) {
    return HarmonyKitCardVariant.Filled;
  }
  if (v === KitCardVariant.Elevated) {
    return HarmonyKitCardVariant.Elevated;
  }
  if (v === KitCardVariant.Outlined) {
    return HarmonyKitCardVariant.Outlined;
  }
  return HarmonyKitCardVariant.Filled;
}

/** KitProgressType（md3 包的类型）→ harmony 包里的同名枚举；成员逐枚对拍，取不到就回落首档。 */
function KitProgressTypeToHarmony(v: KitProgressType): HarmonyKitProgressType {
  if (v === KitProgressType.Linear) {
    return HarmonyKitProgressType.Linear;
  }
  if (v === KitProgressType.LinearIndeterminate) {
    return HarmonyKitProgressType.LinearIndeterminate;
  }
  if (v === KitProgressType.Ring) {
    return HarmonyKitProgressType.Ring;
  }
  return HarmonyKitProgressType.Linear;
}


/**
 * KitText 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitText {
  @Prop content: string = '';
  @Prop textScale: KitTextScale = KitTextScale.BodyMedium;
  @Prop tone: KitTextTone = KitTextTone.OnSurface;
  @Prop horizontalAlign: TextAlign = TextAlign.Start;
  @Prop maxTextLines: number = 0;

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitText({
        content: this.content,
        textScale: KitTextScaleToHarmony(this.textScale),
        tone: KitTextToneToHarmony(this.tone),
        horizontalAlign: this.horizontalAlign,
        maxTextLines: this.maxTextLines
      })
    } else {
      Md3KitText({
        content: this.content,
        textScale: this.textScale,
        tone: this.tone,
        horizontalAlign: this.horizontalAlign,
        maxTextLines: this.maxTextLines
      })
    }
  }
}

/**
 * KitIcon 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitIcon {
  @Prop symbol: Resource | undefined = undefined;
  @Prop glyph: string = '';
  @Prop iconSize: number = 0;
  @Prop tone: KitTextTone = KitTextTone.OnSurfaceVariant;

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitIcon({
        symbol: this.symbol,
        glyph: this.glyph,
        iconSize: this.iconSize,
        tone: KitTextToneToHarmony(this.tone)
      })
    } else {
      Md3KitIcon({
        symbol: this.symbol,
        glyph: this.glyph,
        iconSize: this.iconSize,
        tone: this.tone
      })
    }
  }
}

/**
 * KitDivider 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitDivider {
  @Prop vertical: boolean = false;
  @Prop insetStart: number = 0;
  @Prop insetEnd: number = 0;

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitDivider({
        vertical: this.vertical,
        insetStart: this.insetStart,
        insetEnd: this.insetEnd
      })
    } else {
      Md3KitDivider({
        vertical: this.vertical,
        insetStart: this.insetStart,
        insetEnd: this.insetEnd
      })
    }
  }
}

/**
 * KitButton 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitButton {
  @Prop label: string = '';
  @Prop variant: KitButtonVariant = KitButtonVariant.Filled;
  @Prop isEnabled: boolean = true;
  @Prop loading: boolean = false;
  @Prop fullWidth: boolean = false;
  onTap: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitButton({
        label: this.label,
        variant: KitButtonVariantToHarmony(this.variant),
        isEnabled: this.isEnabled,
        loading: this.loading,
        fullWidth: this.fullWidth,
        onTap: this.onTap
      })
    } else {
      Md3KitButton({
        label: this.label,
        variant: this.variant,
        isEnabled: this.isEnabled,
        loading: this.loading,
        fullWidth: this.fullWidth,
        onTap: this.onTap
      })
    }
  }
}

/**
 * KitBadge 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitBadge {
  @Prop count: number = 0;
  @Prop maxCount: number = 99;
  @Prop dot: boolean = false;
  @Prop tone: KitBadgeTone = KitBadgeTone.Error;

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitBadge({
        count: this.count,
        maxCount: this.maxCount,
        dot: this.dot,
        tone: KitBadgeToneToHarmony(this.tone)
      })
    } else {
      Md3KitBadge({
        count: this.count,
        maxCount: this.maxCount,
        dot: this.dot,
        tone: this.tone
      })
    }
  }
}

/**
 * KitSpinner 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitSpinner {
  @Prop spinnerSize: KitSpinnerSize = KitSpinnerSize.Small;
  @Prop tone: KitTextTone = KitTextTone.Primary;

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitSpinner({
        spinnerSize: KitSpinnerSizeToHarmony(this.spinnerSize),
        tone: KitTextToneToHarmony(this.tone)
      })
    } else {
      Md3KitSpinner({
        spinnerSize: this.spinnerSize,
        tone: this.tone
      })
    }
  }
}

/**
 * KitSwitch 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitSwitch {
  @Prop checked: boolean = false;
  @Prop onLabel: string = '';
  @Prop offLabel: string = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitSwitch({
        checked: this.checked,
        onLabel: this.onLabel,
        offLabel: this.offLabel,
        disabled: this.disabled,
        onChange: this.onChange
      })
    } else {
      Md3KitSwitch({
        checked: this.checked,
        onLabel: this.onLabel,
        offLabel: this.offLabel,
        disabled: this.disabled,
        onChange: this.onChange
      })
    }
  }
}

/**
 * KitCheckbox 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitCheckbox {
  @Prop checked: boolean = false;
  @Prop indeterminate: boolean = false;
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitCheckbox({
        checked: this.checked,
        indeterminate: this.indeterminate,
        label: this.label,
        disabled: this.disabled,
        onChange: this.onChange
      })
    } else {
      Md3KitCheckbox({
        checked: this.checked,
        indeterminate: this.indeterminate,
        label: this.label,
        disabled: this.disabled,
        onChange: this.onChange
      })
    }
  }
}

/**
 * KitRadio 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitRadio {
  @Prop value: string = '';
  @Prop selectedValue: string = '';
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: string) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitRadio({
        value: this.value,
        selectedValue: this.selectedValue,
        label: this.label,
        disabled: this.disabled,
        onChange: this.onChange
      })
    } else {
      Md3KitRadio({
        value: this.value,
        selectedValue: this.selectedValue,
        label: this.label,
        disabled: this.disabled,
        onChange: this.onChange
      })
    }
  }
}

/**
 * KitSlider 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitSlider {
  @Prop value: number = 0;
  @Prop min: number = 0;
  @Prop max: number = 100;
  @Prop step: number = 1;
  @Prop disabled: boolean = false;
  onChange: (v: number) => void = () => {};
  onChangeEnd: (v: number) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitSlider({
        value: this.value,
        min: this.min,
        max: this.max,
        step: this.step,
        disabled: this.disabled,
        onChange: this.onChange,
        onChangeEnd: this.onChangeEnd
      })
    } else {
      Md3KitSlider({
        value: this.value,
        min: this.min,
        max: this.max,
        step: this.step,
        disabled: this.disabled,
        onChange: this.onChange,
        onChangeEnd: this.onChangeEnd
      })
    }
  }
}

/**
 * KitCardHeader 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitCardHeader {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop badgeCount: number = 0;
  @Prop actionLabel: string = '';
  @Prop isEnabled: boolean = true;
  onAction: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitCardHeader({
        title: this.title,
        subtitle: this.subtitle,
        badgeCount: this.badgeCount,
        actionLabel: this.actionLabel,
        isEnabled: this.isEnabled,
        onAction: this.onAction
      })
    } else {
      Md3KitCardHeader({
        title: this.title,
        subtitle: this.subtitle,
        badgeCount: this.badgeCount,
        actionLabel: this.actionLabel,
        isEnabled: this.isEnabled,
        onAction: this.onAction
      })
    }
  }
}

/**
 * KitFormField 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitFormField {
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop placeholder: string = '';
  @Prop helper: string = '';
  @Prop error: string = '';
  @Prop isEnabled: boolean = true;
  onChange: (value: string) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitFormField({
        label: this.label,
        value: this.value,
        placeholder: this.placeholder,
        helper: this.helper,
        error: this.error,
        isEnabled: this.isEnabled,
        onChange: this.onChange
      })
    } else {
      Md3KitFormField({
        label: this.label,
        value: this.value,
        placeholder: this.placeholder,
        helper: this.helper,
        error: this.error,
        isEnabled: this.isEnabled,
        onChange: this.onChange
      })
    }
  }
}

/**
 * KitSearchField 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitSearchField {
  @Prop placeholder: string = '搜索';
  @Prop value: string = '';
  @Prop isEnabled: boolean = true;
  onChange: (value: string) => void = () => {};
  onSubmit: () => void = () => {};
  onClear: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitSearchField({
        placeholder: this.placeholder,
        value: this.value,
        isEnabled: this.isEnabled,
        onChange: this.onChange,
        onSubmit: this.onSubmit,
        onClear: this.onClear
      })
    } else {
      Md3KitSearchField({
        placeholder: this.placeholder,
        value: this.value,
        isEnabled: this.isEnabled,
        onChange: this.onChange,
        onSubmit: this.onSubmit,
        onClear: this.onClear
      })
    }
  }
}

/**
 * KitSegmentedControl 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitSegmentedControl {
  @Prop items: string[] = [];
  @Prop selectedIndex: number = 0;
  @Prop isEnabled: boolean = true;
  onSelect: (index: number) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitSegmentedControl({
        items: this.items,
        selectedIndex: this.selectedIndex,
        isEnabled: this.isEnabled,
        onSelect: this.onSelect
      })
    } else {
      Md3KitSegmentedControl({
        items: this.items,
        selectedIndex: this.selectedIndex,
        isEnabled: this.isEnabled,
        onSelect: this.onSelect
      })
    }
  }
}

/**
 * KitSnackbar 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitSnackbar {
  @Prop show: boolean = false;
  @Prop message: ResourceStr = '';
  @Prop actionLabel: string = '';
  @Prop duration: number = 4000;
  onAction: () => void = () => {};
  onHide: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitSnackbar({
        show: this.show,
        message: this.message,
        actionLabel: this.actionLabel,
        duration: this.duration,
        onAction: this.onAction,
        onHide: this.onHide
      })
    } else {
      Md3KitSnackbar({
        show: this.show,
        message: this.message,
        actionLabel: this.actionLabel,
        duration: this.duration,
        onAction: this.onAction,
        onHide: this.onHide
      })
    }
  }
}

/**
 * KitChip 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitChip {
  @Prop label: ResourceStr = '';
  @Prop variant: KitChipVariant = KitChipVariant.Assist;
  @Prop selected: boolean = false;
  @Prop isEnabled: boolean = true;
  onTap: () => void = () => {};
  onToggle: (selected: boolean) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitChip({
        label: this.label,
        variant: KitChipVariantToHarmony(this.variant),
        selected: this.selected,
        isEnabled: this.isEnabled,
        onTap: this.onTap,
        onToggle: this.onToggle
      })
    } else {
      Md3KitChip({
        label: this.label,
        variant: this.variant,
        selected: this.selected,
        isEnabled: this.isEnabled,
        onTap: this.onTap,
        onToggle: this.onToggle
      })
    }
  }
}

/**
 * KitCard 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitCard {
  @Prop variant: KitCardVariant = KitCardVariant.Filled;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;
  @Prop accessibilityLabel: string = '';
  @BuilderParam content: () => void = this.emptyContent;
  onTap: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  @Builder
  emptyContent() {
    Column() {
    }
  }

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitCard({
        variant: KitCardVariantToHarmony(this.variant),
        isEnabled: this.isEnabled,
        selected: this.selected,
        accessibilityLabel: this.accessibilityLabel,
        content: this.content,
        onTap: this.onTap
      })
    } else {
      Md3KitCard({
        variant: this.variant,
        isEnabled: this.isEnabled,
        selected: this.selected,
        accessibilityLabel: this.accessibilityLabel,
        content: this.content,
        onTap: this.onTap
      })
    }
  }
}

/**
 * KitTopBar 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitTopBar {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @Prop backEnabled: boolean = true;
  @Prop elevated: boolean = false;
  @Prop busy: boolean = false;
  @BuilderParam actions: () => void = this.emptyActions;
  onBack: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  @Builder
  emptyActions() {
    Column() {
    }
  }

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitTopBar({
        title: this.title,
        showBack: this.showBack,
        backEnabled: this.backEnabled,
        elevated: this.elevated,
        busy: this.busy,
        actions: this.actions,
        onBack: this.onBack
      })
    } else {
      Md3KitTopBar({
        title: this.title,
        showBack: this.showBack,
        backEnabled: this.backEnabled,
        elevated: this.elevated,
        busy: this.busy,
        actions: this.actions,
        onBack: this.onBack
      })
    }
  }
}

/**
 * KitTabs 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitTabs {
  @Prop tabs: string[] = [];
  @Prop activeIndex: number = 0;
  @Prop boxHeight: number = 360;
  @BuilderParam content: () => void = this.emptyContent;
  onTabChange: (index: number) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  @Builder
  emptyContent() {
    Column() {
    }
  }

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitTabs({
        tabs: this.tabs,
        activeIndex: this.activeIndex,
        boxHeight: this.boxHeight,
        content: this.content,
        onTabChange: this.onTabChange
      })
    } else {
      Md3KitTabs({
        tabs: this.tabs,
        activeIndex: this.activeIndex,
        boxHeight: this.boxHeight,
        content: this.content,
        onTabChange: this.onTabChange
      })
    }
  }
}

/**
 * KitBottomSheet 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitBottomSheet {
  @Prop visible: boolean = false;
  @Prop title: string = '';
  @BuilderParam content: () => void = this.emptyContent;
  onClose: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  @Builder
  emptyContent() {
    Column() {
    }
  }

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitBottomSheet({
        visible: this.visible,
        title: this.title,
        content: this.content,
        onClose: this.onClose
      })
    } else {
      Md3KitBottomSheet({
        visible: this.visible,
        title: this.title,
        content: this.content,
        onClose: this.onClose
      })
    }
  }
}

/**
 * KitDialog 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitDialog {
  @Prop visible: boolean = false;
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop confirmLabel: string = '确定';
  @Prop cancelLabel: string = '取消';
  onConfirm: () => void = () => {};
  onCancel: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitDialog({
        visible: this.visible,
        title: this.title,
        message: this.message,
        confirmLabel: this.confirmLabel,
        cancelLabel: this.cancelLabel,
        onConfirm: this.onConfirm,
        onCancel: this.onCancel
      })
    } else {
      Md3KitDialog({
        visible: this.visible,
        title: this.title,
        message: this.message,
        confirmLabel: this.confirmLabel,
        cancelLabel: this.cancelLabel,
        onConfirm: this.onConfirm,
        onCancel: this.onCancel
      })
    }
  }
}

/**
 * KitProgress 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitProgress {
  @Prop value: number = 0;
  @Prop type: KitProgressType = KitProgressType.Linear;
  @Prop strokeWidth: number = 0;
  @Prop boxSize: number = 0;
  @Prop waveAmplitude: number = -1;
  @Prop trackGap: number = -1;
  @Prop barHeight: number = 0;

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitProgress({
        value: this.value,
        type: KitProgressTypeToHarmony(this.type),
        strokeWidth: this.strokeWidth,
        boxSize: this.boxSize
      })
    } else {
      Md3KitProgress({
        value: this.value,
        type: this.type,
        strokeWidth: this.strokeWidth,
        boxSize: this.boxSize,
        waveAmplitude: this.waveAmplitude,
        trackGap: this.trackGap,
        barHeight: this.barHeight
      })
    }
  }
}

/**
 * KitListItem 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitListItem {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop trailing: string = '';
  @Prop showChevron: boolean = true;
  @Prop showDivider: boolean = true;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;
  onItemTap: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitListItem({
        title: this.title,
        subtitle: this.subtitle,
        trailing: this.trailing,
        showChevron: this.showChevron,
        showDivider: this.showDivider,
        isEnabled: this.isEnabled,
        selected: this.selected,
        onItemTap: this.onItemTap
      })
    } else {
      Md3KitListItem({
        title: this.title,
        subtitle: this.subtitle,
        trailing: this.trailing,
        showChevron: this.showChevron,
        showDivider: this.showDivider,
        isEnabled: this.isEnabled,
        selected: this.selected,
        onItemTap: this.onItemTap
      })
    }
  }
}

/**
 * KitDrawer 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitDrawer {
  @Prop open: boolean = false;
  @Prop isModal: boolean = false;
  @Prop title: string = '';
  @BuilderParam content: () => void = this.emptyContent;
  onClose: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  @Builder
  emptyContent() {
    Column() {
    }
  }

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitDrawer({
        open: this.open,
        isModal: this.isModal,
        title: this.title,
        content: this.content,
        onClose: this.onClose
      })
    } else {
      Md3KitDrawer({
        open: this.open,
        isModal: this.isModal,
        title: this.title,
        content: this.content,
        onClose: this.onClose
      })
    }
  }
}

/**
 * KitSideSheet 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitSideSheet {
  @Prop open: boolean = false;
  @Prop isModal: boolean = false;
  @Prop title: string = '';
  @Prop sheetWidth: number = 0;
  @BuilderParam content: () => void = this.emptyContent;
  onClose: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  @Builder
  emptyContent() {
    Column() {
    }
  }

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitSideSheet({
        open: this.open,
        isModal: this.isModal,
        title: this.title,
        sheetWidth: this.sheetWidth,
        content: this.content,
        onClose: this.onClose
      })
    } else {
      Md3KitSideSheet({
        open: this.open,
        isModal: this.isModal,
        title: this.title,
        sheetWidth: this.sheetWidth,
        content: this.content,
        onClose: this.onClose
      })
    }
  }
}

/**
 * KitMenu 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitMenu {
  @Prop show: boolean = false;
  @Prop items: KitMenuItemData[] = [];
  @Prop anchorX: number = 0;
  @Prop anchorY: number = 0;
  @Prop minMenuWidth: number = 0;
  onSelect: (index: number) => void = () => {};
  onClose: () => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitMenu({
        show: this.show,
        items: kitMenuItemDataToHarmony(this.items),
        anchorX: this.anchorX,
        anchorY: this.anchorY,
        minMenuWidth: this.minMenuWidth,
        onSelect: this.onSelect,
        onClose: this.onClose
      })
    } else {
      Md3KitMenu({
        show: this.show,
        items: kitMenuItemDataToMd3(this.items),
        anchorX: this.anchorX,
        anchorY: this.anchorY,
        minMenuWidth: this.minMenuWidth,
        onSelect: this.onSelect,
        onClose: this.onClose
      })
    }
  }
}

/**
 * KitSectionList 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitSectionList {
  @Prop sections: KitSectionData[] = [];
  @Prop selected: string = '';
  onItemTap: (title: string, sectionTitle: string) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitSectionList({
        sections: kitSectionDataToHarmony(this.sections),
        selected: this.selected,
        onItemTap: this.onItemTap
      })
    } else {
      Md3KitSectionList({
        sections: kitSectionDataToMd3(this.sections),
        selected: this.selected,
        onItemTap: this.onItemTap
      })
    }
  }
}

/**
 * KitNavigationRail 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitNavigationRail {
  @Prop items: KitNavItemData[] = [];
  @Prop selectedIndex: number = 0;
  @Prop isExpanded: boolean = false;
  @Prop showLabels: boolean = true;
  @Prop isEnabled: boolean = true;
  onSelect: (index: number) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitNavigationRail({
        items: kitNavItemDataToHarmony(this.items),
        selectedIndex: this.selectedIndex,
        isExpanded: this.isExpanded,
        showLabels: this.showLabels,
        isEnabled: this.isEnabled,
        onSelect: this.onSelect
      })
    } else {
      Md3KitNavigationRail({
        items: kitNavItemDataToMd3(this.items),
        selectedIndex: this.selectedIndex,
        isExpanded: this.isExpanded,
        showLabels: this.showLabels,
        isEnabled: this.isEnabled,
        onSelect: this.onSelect
      })
    }
  }
}

/**
 * KitNavigationBar 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3 / harmony（多装：按 kitFaceStyle 分流，枚举经 <Enum>ToHarmony 转换）
 */
@Component
export struct KitNavigationBar {
  @Prop items: KitNavItemData[] = [];
  @Prop selectedIndex: number = 0;
  @Prop showLabels: boolean = true;
  @Prop isEnabled: boolean = true;
  onSelect: (index: number) => void = () => {};

  /** 运行期风格（双包装配）：'md3' | 'harmony'。订阅 AppStorage 的 kit.style，值一变本 struct 重跑 build()。 */
  @StorageProp('kit.style') kitFaceStyle: string = 'md3';

  build() {
    if (this.kitFaceStyle === 'harmony') {
      HarmonyKitNavigationBar({
        items: kitNavItemDataToHarmony(this.items),
        selectedIndex: this.selectedIndex,
        showLabels: this.showLabels,
        isEnabled: this.isEnabled,
        onSelect: this.onSelect
      })
    } else {
      Md3KitNavigationBar({
        items: kitNavItemDataToMd3(this.items),
        selectedIndex: this.selectedIndex,
        showLabels: this.showLabels,
        isEnabled: this.isEnabled,
        onSelect: this.onSelect
      })
    }
  }
}
