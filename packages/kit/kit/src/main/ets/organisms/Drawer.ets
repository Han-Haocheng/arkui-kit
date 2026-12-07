/**
 * KitDrawer —— 有机体（ADR 0012 / S5）。载体 = 官方 bindSheet（两档表统一值：harmony 档 HDS 行降为此）。
 * 已知不承载：HDS 侧栏视觉（hdsSideStyle）；模态语义用 preferType SIDE 近似。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@Component
export struct KitDrawer {
  @Prop open: boolean = false;
  @Prop isModal: boolean = false;
  @Prop title: string = '';
  onClose: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  @Builder
  emptyContent() {
  }

  @Builder
  drawerBody() {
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
      .bindSheet(this.open, this.drawerBody, {
        preferType: SheetType.SIDE,
        showClose: false,
        onDisappear: () => {
          this.onClose()
        }
      })
  }
}
