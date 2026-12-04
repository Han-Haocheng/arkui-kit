/**
 * KitIcon —— 图标原子：SymbolGlyph 包装（可退回文本字形），尺寸/色调走 token。
 *
 * 用法：KitIcon({ symbol: $r('sys.symbol.open_sidebar') })
 *       KitIcon({ glyph: '›' })  —— 不需要系统符号表时用文本字形
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { KitTextTone } from './Text';

@Component
export struct KitIcon {
  /** 系统符号资源；默认给出一个 SDK 26 存在的符号。 */
  @Prop symbol: Resource = $r('sys.symbol.open_sidebar');
  /** 非空时优先用文本字形渲染（不依赖系统符号表）。 */
  @Prop glyph: string = '';
  /** 0 表示取 spacing.xl。 */
  @Prop iconSize: number = 0;
  @Prop tone: KitTextTone = KitTextTone.OnSurfaceVariant;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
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
    return this.colors().onSurfaceVariant;
  }

  build() {
    if (this.glyph !== '') {
      Text(this.glyph)
        .fontSize(this.px())
        .lineHeight(this.px())
        .fontColor(this.colorOf())
    } else {
      SymbolGlyph(this.symbol)
        .fontSize(this.px())
        .fontColor([this.colorOf()])
    }
  }
}
