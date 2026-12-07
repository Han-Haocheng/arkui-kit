/**
 * KitDivider —— 原子层（ADR 0012 / S3）。根节点 = 官方 Divider（两档表均登记 arkui/Divider）。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@Component
export struct KitDivider {
  @Prop vertical: boolean = false;
  @Prop insetStart: number = 0;
  @Prop insetEnd: number = 0;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Divider()
      .vertical(this.vertical)
      .strokeWidth(1)
      .color(kitCarrierColor(this.kitStyle, false, 'outlineVariant', '#CAC4D0'))
      .margin({ left: this.insetStart, right: this.insetEnd })
  }
}
