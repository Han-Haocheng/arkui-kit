/**
 * KitTooltip —— 分子层（ADR 0012 / S4）。载体 = 官方 bindTips（两档载体策略表均登记 arkui/bindTips）。
 * 宿主张 0 尺寸；提示层由系统渲染。
 */
import { kitCarrierColor, kitCarrierTypeSize } from '../tokens/CarrierTokens'

export enum KitTooltipPosition {
  Above = 0,
  Below = 1,
  Left = 2,
  Right = 3
}

@Component
export struct KitTooltip {
  @Prop text: ResourceStr = '';
  @Prop placement: KitTooltipPosition = KitTooltipPosition.Above;
  @Prop duration: number = 1500;
  @Prop holdDuration: number = 500;
  @Prop isEnabled: boolean = true;
  @BuilderParam content: () => void = this.emptyContent;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  @Builder
  emptyContent() {
  }

  build() {
    Column() {
      this.content()
    }
    .bindTips(this.text, {})
  }
}
