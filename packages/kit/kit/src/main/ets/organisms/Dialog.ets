/**
 * KitDialog —— 有机体（ADR 0012 / S5）。载体 = 官方 @CustomDialog（两档表同值）。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@CustomDialog
struct KitDialogPanel {
  controller?: CustomDialogController;
  title: string = '';
  message: string = '';
  confirmLabel: string = '确定';
  cancelLabel: string = '取消';
  tokensStyle: string = 'md3';
  onConfirmTap: () => void = () => {};
  onCancelTap: () => void = () => {};

  build() {
    Column({ space: 12 }) {
      if (this.title.length > 0) {
        Text(this.title).fontSize(20)
      }
      if (this.message.length > 0) {
        Text(this.message).fontSize(14)
      }
      Row({ space: 8 }) {
        Button(this.cancelLabel)
          .backgroundColor(kitCarrierColor(this.tokensStyle, false, 'surface', '#FEF7FF'))
          .fontColor(kitCarrierColor(this.tokensStyle, false, 'primary', '#6750A4'))
          .onClick(() => {
            this.onCancelTap()
            if (this.controller !== undefined) {
              this.controller.close()
            }
          })
        Button(this.confirmLabel)
          .backgroundColor(kitCarrierColor(this.tokensStyle, false, 'primary', '#6750A4'))
          .fontColor(kitCarrierColor(this.tokensStyle, false, 'onPrimary', '#FFFFFF'))
          .onClick(() => {
            this.onConfirmTap()
            if (this.controller !== undefined) {
              this.controller.close()
            }
          })
      }
    }
    .padding(24)
    .width('100%')
  }
}

@Component
export struct KitDialog {
  @Prop @Watch('onVisibleChanged') visible: boolean = false;
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop confirmLabel: string = '确定';
  @Prop cancelLabel: string = '取消';
  onConfirm: () => void = () => {};
  onCancel: () => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  private controller: CustomDialogController | undefined = undefined;

  aboutToAppear(): void {
    this.controller = new CustomDialogController({
      builder: KitDialogPanel({
        title: this.title,
        message: this.message,
        confirmLabel: this.confirmLabel,
        cancelLabel: this.cancelLabel,
        tokensStyle: this.kitStyle,
        onConfirmTap: this.onConfirm,
        onCancelTap: this.onCancel
      }),
      autoCancel: true
    })
  }

  onVisibleChanged(): void {
    if (this.controller === undefined) {
      return
    }
    if (this.visible) {
      this.controller.open()
    } else {
      this.controller.close()
    }
  }

  build() {
    Column()
      .width(0)
      .height(0)
  }
}
