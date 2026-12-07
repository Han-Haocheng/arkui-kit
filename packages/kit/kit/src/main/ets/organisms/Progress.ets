/**
 * KitProgress —— 有机体（ADR 0012 / S5）。载体 = 官方 Progress（两档表同值）。
 * 已知不承载（载体策略表 notCarried）：波浪（waveProgress 能力位 false）与停止点。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

export enum KitProgressType {
  Linear = 0,
  Circular = 1,
  Ring = 2,
  ScaleRing = 3,
  Capsule = 4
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
    Progress({ value: this.value, total: 100, type: this.progressType() })
      .color(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceVariant', '#E7E0EC'))
      .width(this.type === KitProgressType.Linear ? '100%' : (this.boxSize > 0 ? this.boxSize : 48))
  }
}
