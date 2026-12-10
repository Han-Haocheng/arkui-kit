/**
 * KitAppTheme —— 主题取值面（S6b-2 / ADR 0012 决定 7）。
 *
 * 范围限定在 demo 实际调用的 12 个成员（裁定 7476809737）：spacing / scheme / schemeIds / radius /
 * elevation / typography / motion / color / fontScale / setMode / setSystemDark / setFontScale。
 *
 * 本文件不保留任何 token 字面数据：取值全部来自生成器 E1–E5 的 CarrierTokens 取值函数。
 * 返回类型一律是**显式字段的 class**：ArkTS 对 `Record<string, X>` 的点号索引会退化成 any
 * （arkts-no-any-unknown，demo 编译实测），所以不用 Record / 索引签名。
 */
import {
  kitCarrierColor,
  kitCarrierDuration,
  kitCarrierElevation,
  KitElevationMd3,
  kitCarrierRadius,
  kitCarrierScheme,
  kitCarrierSchemeIds,
  kitCarrierSpacing,
  kitCarrierTypeStyle,
  KitTypeStyleMd3
} from '../tokens/CarrierTokens'
import { kitIsDark, kitScheme, kitSetMode, kitSetSystemDark, kitStyleId, KitMode } from './KitModeState'
import { KitColorScheme, kitColorScheme } from './KitPalettes'

/** 间距（六档）。 */
export class KitSpacingSet {
  xs: number = 0
  sm: number = 0
  md: number = 0
  lg: number = 0
  xl: number = 0
  xxl: number = 0
}

/** 圆角（七档）。 */
export class KitRadiusSet {
  none: number = 0
  xs: number = 0
  sm: number = 0
  md: number = 0
  lg: number = 0
  xl: number = 0
  full: number = 0
}

/** 阴影档（与 AppTheme.elevation.levelN 的字段面一致）。 */
export class KitElevationLevel {
  radius: number = 0
  offsetY: number = 0
  opacity: number = 0
  color: string = '#00000000'

  constructor(radius: number, offsetY: number, opacity: number, color: string) {
    this.radius = radius
    this.offsetY = offsetY
    this.opacity = opacity
    this.color = color
  }
}

/** 六档阴影（level0..level5），字段面沿用旧 AppTheme.elevation。 */
export class KitElevationSet {
  level0: KitElevationLevel = new KitElevationLevel(0, 0, 0, '#00000000')
  level1: KitElevationLevel = new KitElevationLevel(0, 0, 0, '#00000000')
  level2: KitElevationLevel = new KitElevationLevel(0, 0, 0, '#00000000')
  level3: KitElevationLevel = new KitElevationLevel(0, 0, 0, '#00000000')
  level4: KitElevationLevel = new KitElevationLevel(0, 0, 0, '#00000000')
  level5: KitElevationLevel = new KitElevationLevel(0, 0, 0, '#00000000')
}

/** 排版对象（size / lineHeight / tracking / weight）。 */
export class KitTypeStyle {
  size: number = 0
  lineHeight: number = 0
  tracking: number = 0
  weight: number = 400

  constructor(size: number, lineHeight: number, tracking: number, weight: number) {
    this.size = size
    this.lineHeight = lineHeight
    this.tracking = tracking
    this.weight = weight
  }
}

/** 排版字阶集合（demo 用到的六个字阶）。 */
export class KitTypographySet {
  labelSmall: KitTypeStyle = new KitTypeStyle(0, 0, 0, 400)
  titleMedium: KitTypeStyle = new KitTypeStyle(0, 0, 0, 400)
  bodyLarge: KitTypeStyle = new KitTypeStyle(0, 0, 0, 400)
  bodyMedium: KitTypeStyle = new KitTypeStyle(0, 0, 0, 400)
  headlineSmall: KitTypeStyle = new KitTypeStyle(0, 0, 0, 400)
  displaySmall: KitTypeStyle = new KitTypeStyle(0, 0, 0, 400)
}

/** 动效时长集合（毫秒）。 */
export class KitMotionSet {
  short1: number = 0
  short2: number = 0
  short3: number = 0
  short4: number = 0
  medium1: number = 0
  medium2: number = 0
}

// 颜色角色集合用生成器 E4b 的 KitColorScheme（字段 = E4 表的角色键），不再本地定义一份。

function toElevationLevel(e: KitElevationMd3): KitElevationLevel {
  return new KitElevationLevel(e.radius, e.offsetY, e.opacity, e.color)
}

function toTypeStyle(t: KitTypeStyleMd3): KitTypeStyle {
  return new KitTypeStyle(t.size, t.lineHeight, t.tracking, t.weight)
}

export class AppTheme {
  /** 间距（xs/sm/md/lg/xl/xxl）。 */
  static get spacing(): KitSpacingSet {
    const style: string = kitStyleId()
    const s: KitSpacingSet = new KitSpacingSet()
    s.xs = kitCarrierSpacing(style, 'xs', 4)
    s.sm = kitCarrierSpacing(style, 'sm', 8)
    s.md = kitCarrierSpacing(style, 'md', 12)
    s.lg = kitCarrierSpacing(style, 'lg', 16)
    s.xl = kitCarrierSpacing(style, 'xl', 24)
    s.xxl = kitCarrierSpacing(style, 'xxl', 32)
    return s
  }

  /** 圆角。 */
  static get radius(): KitRadiusSet {
    const style: string = kitStyleId()
    const r: KitRadiusSet = new KitRadiusSet()
    r.none = kitCarrierRadius(style, 'none', 0)
    r.xs = kitCarrierRadius(style, 'xs', 4)
    r.sm = kitCarrierRadius(style, 'sm', 8)
    r.md = kitCarrierRadius(style, 'md', 12)
    r.lg = kitCarrierRadius(style, 'lg', 16)
    r.xl = kitCarrierRadius(style, 'xl', 28)
    r.full = kitCarrierRadius(style, 'full', 9999)
    return r
  }

  /** 六档阴影（E1）。 */
  static get elevation(): KitElevationSet {
    const style: string = kitStyleId()
    const s: KitElevationSet = new KitElevationSet()
    s.level0 = toElevationLevel(kitCarrierElevation(style, 'level0'))
    s.level1 = toElevationLevel(kitCarrierElevation(style, 'level1'))
    s.level2 = toElevationLevel(kitCarrierElevation(style, 'level2'))
    s.level3 = toElevationLevel(kitCarrierElevation(style, 'level3'))
    s.level4 = toElevationLevel(kitCarrierElevation(style, 'level4'))
    s.level5 = toElevationLevel(kitCarrierElevation(style, 'level5'))
    return s
  }

  /** 排版（E3）。 */
  static get typography(): KitTypographySet {
    const style: string = kitStyleId()
    const t: KitTypographySet = new KitTypographySet()
    t.labelSmall = toTypeStyle(kitCarrierTypeStyle(style, 'labelSmall'))
    t.titleMedium = toTypeStyle(kitCarrierTypeStyle(style, 'titleMedium'))
    t.bodyLarge = toTypeStyle(kitCarrierTypeStyle(style, 'bodyLarge'))
    t.bodyMedium = toTypeStyle(kitCarrierTypeStyle(style, 'bodyMedium'))
    t.headlineSmall = toTypeStyle(kitCarrierTypeStyle(style, 'headlineSmall'))
    t.displaySmall = toTypeStyle(kitCarrierTypeStyle(style, 'displaySmall'))
    return t
  }

  /** 动效（E2）：时长毫秒。 */
  static get motion(): KitMotionSet {
    const style: string = kitStyleId()
    const m: KitMotionSet = new KitMotionSet()
    m.short1 = kitCarrierDuration(style, 'short1', 50)
    m.short2 = kitCarrierDuration(style, 'short2', 100)
    m.short3 = kitCarrierDuration(style, 'short3', 150)
    m.short4 = kitCarrierDuration(style, 'short4', 200)
    m.medium1 = kitCarrierDuration(style, 'medium1', 250)
    m.medium2 = kitCarrierDuration(style, 'medium2', 300)
    return m
  }

  /** 语义色角色（按当前色板与明暗取值；深色维度由运行时统一裁决）。 */
  static get color(): KitColorScheme {
    return kitColorScheme(kitStyleId(), kitScheme(), kitIsDark())
  }

  /** 字体缩放（运行期设置）。 */
  static get fontScale(): number {
    const v: number | undefined = AppStorage.get<number>('kit.fontScale')
    return v === undefined ? 1 : v
  }

  /** 当前色板 id 列表（E4；harmony 只有一项）。 */
  static get schemeIds(): string[] {
    return kitCarrierSchemeIds(kitStyleId())
  }

  /** 取当前色板的颜色角色集合（E4b）。参数为 revision，用于让调用方在状态变化时重取。 */
  static scheme(revision: number): KitColorScheme {
    return kitColorScheme(kitStyleId(), kitScheme(), kitIsDark())
  }

  static setMode(mode: KitMode): void {
    kitSetMode(mode)
  }

  static setSystemDark(dark: boolean): void {
    kitSetSystemDark(dark)
  }

  static setFontScale(scale: number): void {
    AppStorage.setOrCreate<number>('kit.fontScale', scale)
  }
}
