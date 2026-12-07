/**
 * KitButton —— 原子层（ADR 0012 / S3）。根节点 = 官方 Button（两档表均登记 arkui/Button）。
 * 容器色 / 文字色 / 圆角全部经 CarrierTokens 查表；无风格分支。
 */
import { kitCarrierColor, kitCarrierRadius, kitCarrierStyle } from '../tokens/CarrierTokens'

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
    .backgroundColor(this.containerColor())
    .borderRadius(kitCarrierRadius(this.kitStyle, 'full', 9999))
    .borderWidth(this.variant === KitButtonVariant.Outlined ? 1 : 0)
    .borderColor(kitCarrierColor(this.kitStyle, false, 'outline', '#79747E'))
    .enabled(this.isEnabled)
    .onClick(() => {
      this.onTap()
    })
  }
}
