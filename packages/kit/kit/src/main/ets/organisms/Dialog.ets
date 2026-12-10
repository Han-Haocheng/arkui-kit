/**
 * KitDialog —— 有机体（ADR 0012 / S5）。载体 = 官方 @CustomDialog（两档表同值）。
 */
import { kitCarrierColor, kitCarrierSpacing } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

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

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16）。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.tokensStyle, 'xxl', 32) + kitCarrierSpacing(this.tokensStyle, 'lg', 16)
  }

  /** 键盘基线（#92 同口径）：Enter / Space / DPAD 中键等同点击；确认 / 取消由调用方决定。 */
  private handleKey(event: KeyEvent, isCancel: boolean): void {
    if (event.type !== KeyType.Down) {
      return
    }
    const key: number = event.keyCode
    if (key !== KeyCode.KEYCODE_ENTER && key !== KeyCode.KEYCODE_NUMPAD_ENTER &&
      key !== KeyCode.KEYCODE_DPAD_CENTER && key !== KeyCode.KEYCODE_SPACE) {
      return
    }
    if (isCancel) {
      this.onCancelTap()
    } else {
      this.onConfirmTap()
    }
    if (this.controller !== undefined) {
      this.controller.close()
    }
    event.stopPropagation()
  }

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
          .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
          .accessibilityText(this.cancelLabel)
          .focusable(true)
          .onKeyEvent((event: KeyEvent) => {
            this.handleKey(event, true)
          })
          .onClick(() => {
            this.onCancelTap()
            if (this.controller !== undefined) {
              this.controller.close()
            }
          })
        Button(this.confirmLabel)
          .backgroundColor(kitCarrierColor(this.tokensStyle, false, 'primary', '#6750A4'))
          .fontColor(kitCarrierColor(this.tokensStyle, false, 'onPrimary', '#FFFFFF'))
          .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
          .accessibilityText(this.confirmLabel)
          .focusable(true)
          .onKeyEvent((event: KeyEvent) => {
            this.handleKey(event, false)
          })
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
