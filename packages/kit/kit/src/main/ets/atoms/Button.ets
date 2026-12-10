/**
 * KitButton —— 原子层（ADR 0012 / S3）。根节点 = 官方 Button（两档表均登记 arkui/Button）。
 * 容器色 / 文字色 / 圆角全部经 CarrierTokens 查表；无风格分支。
 */
import { kitCarrierColor, kitCarrierRadius, kitCarrierSpacing, kitCarrierStyle } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

export enum KitButtonVariant {
  Filled = 0,
  Tonal = 1,
  Outlined = 2,
  Text = 3,
  Elevated = 4
}

@Component
export struct KitButton {
  @Prop label: string = '';
  @Prop variant: KitButtonVariant = KitButtonVariant.Filled;
  @Prop isEnabled: boolean = true;
  @Prop loading: boolean = false;
  @Prop fullWidth: boolean = false;
  onTap: () => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  private containerColor(): string {
    switch (this.variant) {
      case KitButtonVariant.Tonal:
        return kitCarrierColor(this.kitStyle, false, 'secondaryContainer', '#E8DEF8')
      case KitButtonVariant.Outlined:
      case KitButtonVariant.Text:
        return kitCarrierColor(this.kitStyle, false, 'surface', '#FEF7FF')
      default:
        return kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4')
    }
  }

  private labelColor(): string {
    switch (this.variant) {
      case KitButtonVariant.Tonal:
        return kitCarrierColor(this.kitStyle, false, 'onSecondaryContainer', '#1D192B')
      case KitButtonVariant.Outlined:
      case KitButtonVariant.Text:
        return kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4')
      default:
        return kitCarrierColor(this.kitStyle, false, 'onPrimary', '#FFFFFF')
    }
  }

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16），取值改走 kit token 查表。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  private interactive(): boolean {
    return this.isEnabled && !this.loading
  }

  /** 读屏语义（S6b-4a 补齐）：文案 + 状态词；与 md3 侧同口径（accessibilityText 保留）。 */
  private a11yText(): string {
    let text: string = this.label
    if (this.loading) {
      text = text + '，加载中'
    }
    if (!this.isEnabled) {
      text = text + '，已禁用'
    }
    return text
  }

  build() {
    Button({ type: ButtonType.Capsule, stateEffect: true }) {
      if (this.loading) {
        LoadingProgress()
          .width(16)
          .height(16)
          .color(this.labelColor())
      } else {
        Text(this.label)
          .fontSize(14)
          .fontColor(this.labelColor())
      }
    }
    .width(this.fullWidth ? '100%' : 96)
    .height(40)
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .backgroundColor(this.containerColor())
    .borderRadius(kitCarrierRadius(this.kitStyle, 'full', 9999))
    .borderWidth(this.variant === KitButtonVariant.Outlined ? 1 : 0)
    .borderColor(kitCarrierColor(this.kitStyle, false, 'outline', '#79747E'))
    .enabled(this.isEnabled)
    .accessibilityText(this.a11yText())
    // 键盘基线（#92 同口径）：禁用 / 加载中不进焦点链；Enter / Space / DPAD 中键等同点击。
    .focusable(this.interactive())
    .onKeyEvent((event: KeyEvent) => {
      if (event.type !== KeyType.Down) {
        return
      }
      const key: number = event.keyCode
      if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
        key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
        if (this.interactive()) {
          this.onTap()
        }
        event.stopPropagation()
      }
    })
    .onClick(() => {
      this.onTap()
    })
  }
}
