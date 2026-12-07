/**
 * KitSpinner —— 原子层（ADR 0012 / S3）。根节点 = 官方 LoadingProgress（两档表均登记 arkui/LoadingProgress）。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'
import { KitTextTone, kitTextToneColor } from './Text'

export enum KitSpinnerSize {
  Small = 0,
  Large = 1
}

@Component
export struct KitSpinner {
  @Prop spinnerSize: KitSpinnerSize = KitSpinnerSize.Small;
  @Prop tone: KitTextTone = KitTextTone.Primary;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  private spinnerPx(): number {
    return this.spinnerSize === KitSpinnerSize.Large ? 48 : 24;
  }

  build() {
    LoadingProgress()
      .width(this.spinnerPx())
      .height(this.spinnerPx())
      .color(kitTextToneColor(this.tone, this.kitStyle))
  }
}
