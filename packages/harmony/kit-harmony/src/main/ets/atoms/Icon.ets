/**
 * KitIcon —— 图标原子（鸿蒙包）：官方 SymbolGlyph 承载，零自绘。
 *
 * props 与 md3 的 KitIcon **同名同义**（symbol / glyph / iconSize / tone），优先级也相同：
 * 给了 symbol 走 SymbolGlyph；没给才回退 glyph 文本字形；都没给落 DEFAULT_SYMBOL。
 * 回退分支用的也是官方 Text 节点（只读 AppTheme 的字号与颜色），不是拼装仿造。
 * 符号名以 SDK 26 符号表为准；写错的名字在编译期解析 $r('sys.symbol.xxx') 时即失败。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitTextTone } from './Text';

/** 缺省符号：SDK 26 符号表里存在的 open_sidebar（与 md3 包同一默认值，行为一致）。 */
const DEFAULT_SYMBOL: Resource = $r('sys.symbol.open_sidebar');

@Component
export struct KitIcon {
  /** 系统符号资源；给出时优先走 SymbolGlyph；undefined = 未给。 */
  @Prop symbol: Resource | undefined = undefined;
  /** 文本字形兜底：仅在未给 symbol 时渲染（不依赖系统符号表）。 */
  @Prop glyph: string = '';
  /** 0 表示取 spacing.xl。 */
  @Prop iconSize: number = 0;
  @Prop tone: KitTextTone = KitTextTone.OnSurfaceVariant;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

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
