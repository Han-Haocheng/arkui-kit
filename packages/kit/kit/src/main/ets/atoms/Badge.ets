/**
 * KitBadge —— 原子层（ADR 0012 / S3）。根节点 = 官方 Badge（badge.d.ts:453，两档表均登记 arkui/Badge）。
 * 已知不承载：maxCount 折叠差异已登记在载体策略表的 notCarried（maxCountFolding）。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

export enum KitBadgeTone {
  Error = 0,
  Primary = 1
}

@Component
export struct KitBadge {
  @Prop count: number = 0;
  @Prop maxCount: number = 99;
  @Prop dot: boolean = false;
  @Prop tone: KitBadgeTone = KitBadgeTone.Error;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  private badgeColor(): string {
    return this.tone === KitBadgeTone.Primary
      ? kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4')
      : kitCarrierColor(this.kitStyle, false, 'error', '#B3261E')
  }

  build() {
    Badge({
      count: this.dot ? 0 : this.count,
      maxCount: this.maxCount,
      position: BadgePosition.RightTop,
      style: {
        badgeSize: this.dot ? 6 : 16,
        badgeColor: this.badgeColor(),
        color: kitCarrierColor(this.kitStyle, false, 'onError', '#FFFFFF'),
        fontSize: 11
      }
    }) {
      Text('').width(0).height(0)
    }
  }
}
