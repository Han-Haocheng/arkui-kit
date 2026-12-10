/**
 * KitProgress —— 有机体（ADR 0012 / S5）。载体 = 官方 Progress（两档表同值）。
 * 已知不承载（载体策略表 notCarried）：波浪（waveProgress 能力位 false）与停止点。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

export enum KitProgressType {
  Linear = 0,
  /** 线性不确定：不吃 value，由官方 Progress 的扫描动效（enableScanEffect）承载（spec 的「不确定循环」）。 */
  LinearIndeterminate = 1,
  Ring = 2,
  Circular = 3,
  ScaleRing = 4,
  Capsule = 5
}

@Component
export struct KitProgress {
  @Prop value: number = 0;
  @Prop type: KitProgressType = KitProgressType.Linear;
  @Prop strokeWidth: number = 0;
  @Prop boxSize: number = 0;
  @Prop waveAmplitude: number = -1;
  @Prop trackGap: number = -1;
  @Prop barHeight: number = 0;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  private progressType(): ProgressType {
    switch (this.type) {
      case KitProgressType.Circular: return ProgressType.Ring
      case KitProgressType.Ring: return ProgressType.Ring
      case KitProgressType.ScaleRing: return ProgressType.ScaleRing
      case KitProgressType.Capsule: return ProgressType.Capsule
      default: return ProgressType.Linear
    }
  }

  build() {
    if (this.type === KitProgressType.LinearIndeterminate) {
      // 线性不确定：value 置满 + 官方扫描动效（带参 .style(options) 是 ArkUI 属性方法，非风格分支）。
      Progress({ value: 100, total: 100, type: ProgressType.Linear })
        .color(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
        .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceVariant', '#E7E0EC'))
        .width('100%')
        .style({ enableScanEffect: true })
    } else {
      Progress({ value: this.value, total: 100, type: this.progressType() })
        .color(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
        .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceVariant', '#E7E0EC'))
        .width(this.type === KitProgressType.Linear ? '100%' : (this.boxSize > 0 ? this.boxSize : 48))
    }
  }
}
