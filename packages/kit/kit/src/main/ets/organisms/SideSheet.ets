/**
 * KitSideSheet —— 有机体（ADR 0012 / S5）。载体 = 官方 bindSheet（两档表统一值）。
 * 已知不承载：HDS 侧板视觉；sheetWidth 由系统按 SIDE 类型决定。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@Component
export struct KitSideSheet {
  @Prop open: boolean = false;
  @Prop isModal: boolean = false;
  @Prop title: string = '';
  @Prop sheetWidth: number = 0;
  onClose: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  @Builder
  emptyContent() {
  }

  @Builder
  sideBody() {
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
      .bindSheet(this.open, this.sideBody, {
        preferType: SheetType.SIDE,
        showClose: false,
        onDisappear: () => {
          this.onClose()
        }
      })
  }
}
