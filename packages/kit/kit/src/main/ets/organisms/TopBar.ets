/**
 * KitTopBar —— 有机体（ADR 0012 / S5）。载体 = advanced/ComposeTitleBar（两档表统一值：harmony 档 HDS 行降为此）。
 * 已知不承载：HDS 导航视觉（hdsNavStyle）。
 */
import { ComposeTitleBar } from '@kit.ArkUI'
import { kitCarrierSpacing } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

@Component
export struct KitTopBar {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @Prop backEnabled: boolean = true;
  @Prop elevated: boolean = false;
  @Prop busy: boolean = false;
  onBack: () => void = () => {};
  @BuilderParam actions: () => void = this.emptyActions;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16）。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  private interactive(): boolean {
    return this.showBack && this.backEnabled
  }

  @Builder
  emptyActions() {
  }

  build() {
    Column() {
      ComposeTitleBar({ title: this.title })
      if (this.busy) {
        LoadingProgress().width(16).height(16)
      }
      this.actions()
    }
    .width('100%')
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .accessibilityText(this.title)
    // 键盘基线（#89 同口径）：返回可用才进焦点链；Enter / Space / DPAD 中键等同返回。
    .focusable(this.interactive())
    .onKeyEvent((event: KeyEvent) => {
      if (event.type !== KeyType.Down) {
        return
      }
      const key: number = event.keyCode
      if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
        key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
        if (this.interactive()) {
          this.onBack()
        }
        event.stopPropagation()
      }
    })
    .onClick(() => {
      if (this.interactive()) {
        this.onBack()
      }
    })
  }
}
