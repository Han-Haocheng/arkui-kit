/**
 * KitIcon —— 原子层（ADR 0012 / S3）。根节点 = 官方 SymbolGlyph（两档表均登记 arkui/SymbolGlyph）；
 * 无系统符号时回落官方 Text（与既有实现同口径）。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'
import { KitTextTone, kitTextToneColor } from './Text'

@Component
export struct KitIcon {
  @Prop symbol: Resource | undefined = undefined;
  @Prop glyph: string = '';
  @Prop iconSize: number = 0;
  @Prop tone: KitTextTone = KitTextTone.OnSurfaceVariant;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  private iconPx(): number {
    return this.iconSize > 0 ? this.iconSize : 24;
  }

  build() {
    if (this.symbol !== undefined) {
      SymbolGlyph(this.symbol)
        .fontSize(this.iconPx())
        .fontColor([kitTextToneColor(this.tone, this.kitStyle)])
    } else {
      Text(this.glyph)
        .fontSize(this.iconPx())
        .fontColor(kitTextToneColor(this.tone, this.kitStyle))
    }
  }
}
