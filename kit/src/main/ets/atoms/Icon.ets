/**
 * KitIcon —— 图标原子：SymbolGlyph 包装（可退回文本字形），尺寸/色调走 token。
 *
 * 用法：KitIcon({ symbol: $r('sys.symbol.open_sidebar') })
 *       KitIcon({ glyph: '›' })  —— 不需要系统符号表时用文本字形
 *
 * 优先级（#114，符号优先）：调用方**给了** `symbol` 就走 SymbolGlyph；没给才回退 `glyph` 文本字形；
 * 两者都没给时落 `DEFAULT_SYMBOL`，与改造前 `KitIcon()` 的渲染结果一致（签名默认值从 symbol 挪到常量，
 * 老的 symbol-only / glyph-only 调用方都无需改动）。
 * 符号名一律以 SDK 26 的符号表为准：`<SDK>/openharmony/ets/build-tools/ets-loader/sysResource.js`
 * 里顶层 `symbol: { ... }` 段的键名（如 `checkmark` / `xmark` / `chevron_right` / `arrow_left`）；
 * 写错的名字在编译期解析 `$r('sys.symbol.xxx')` 时就会失败，由 build 直接拦住。
 *
 * 角色配对（#59）：图标是非文本图形（WCAG 1.4.11，3.0 门槛），tone=Error 保留官方 error
 * （4.04 / 4.26 已过 3.0）；正文文本走 KitText，那里 Error 取 onErrorContainer。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitTextTone } from './Text';

/** 缺省符号：SDK 26 符号表里存在的 open_sidebar（改造前 `symbol` 的默认值，行为不变）。 */
const DEFAULT_SYMBOL: Resource = $r('sys.symbol.open_sidebar');

@Component
export struct KitIcon {
  /** 系统符号资源；给出时优先走 SymbolGlyph（#114：符号优先）；undefined = 未给。 */
  @Prop symbol: Resource | undefined = undefined;
  /** 文本字形兜底：仅在未给 `symbol` 时渲染（不依赖系统符号表）。 */
  @Prop glyph: string = '';
  /** 0 表示取 spacing.xl。 */
  @Prop iconSize: number = 0;
  @Prop tone: KitTextTone = KitTextTone.OnSurfaceVariant;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private px(): number {
    return this.iconSize > 0 ? this.iconSize : AppTheme.spacing.xl;
  }

  private colorOf(): string {
    if (this.tone === KitTextTone.OnSurface) {
      return this.colors().onSurface;
    }
    if (this.tone === KitTextTone.Primary) {
      return this.colors().primary;
    }
    if (this.tone === KitTextTone.Error) {
      return this.colors().error;
    }
    if (this.tone === KitTextTone.OnErrorContainer) {
      return this.colors().onErrorContainer;
    }
    return this.colors().onSurfaceVariant;
  }

  build() {
    if (this.symbol !== undefined) {
      SymbolGlyph(this.symbol)
        .fontSize(this.px())
        .fontColor([this.colorOf()])
    } else if (this.glyph !== '') {
      Text(this.glyph)
        .fontSize(this.px())
        .lineHeight(this.px())
        .fontColor(this.colorOf())
    } else {
      SymbolGlyph(DEFAULT_SYMBOL)
        .fontSize(this.px())
        .fontColor([this.colorOf()])
    }
  }
}
