/**
 * KitBottomSheet —— 有机体（ADR 0012 / S5）。载体 = 官方 bindSheet（两档表同值）。
 * 宿主张 0 尺寸：浮层由系统在页面级渲染，不进布局。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@Component
export struct KitBottomSheet {
  @Prop visible: boolean = false;
  @Prop title: string = '';
  onClose: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  @Builder
  emptyContent() {
  }

  @Builder
  sheetBody() {
    Column({ space: 8 }) {
      if (this.title.length > 0) {
        Text(this.title).fontSize(16)
      }
      this.content()
    }
    .width('100%')
    .padding(16)
    .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceContainerLow', '#F7F2FA'))
  }

  build() {
    Column()
      .width(0)
      .height(0)
      .bindSheet(this.visible, this.sheetBody, {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        onDisappear: () => {
          this.onClose()
        }
      })
  }
}
