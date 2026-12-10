/**
 * KitFormField —— 分子层（ADR 0012 / S4）。载体 = 官方 TextInput（两档载体策略表均登记 arkui/TextInput）。
 * 标签 / 帮助 / 错误行用官方 Text；圆角取 radius token；无风格分支。
 */
import { kitCarrierColor, kitCarrierRadius, kitCarrierSpacing, kitCarrierTypeSize } from '../tokens/CarrierTokens'

@Component
export struct KitFormField {
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop placeholder: string = '';
  @Prop helper: string = '';
  @Prop error: string = '';
  @Prop isEnabled: boolean = true;
  onChange: (value: string) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Column({ space: kitCarrierSpacing(this.kitStyle, 'xs', 4) }) {
      if (this.label.length > 0) {
        Text(this.label)
          .fontSize(kitCarrierTypeSize(this.kitStyle, 'labelMedium', 12))
          .fontColor(kitCarrierColor(this.kitStyle, false, 'onSurfaceVariant', '#49454F'))
      }
      TextInput({ text: this.value, placeholder: this.placeholder })
        .height(48)
        .fontSize(kitCarrierTypeSize(this.kitStyle, 'bodyLarge', 16))
        .fontColor(kitCarrierColor(this.kitStyle, false, 'onSurface', '#1D1B20'))
        .placeholderColor(kitCarrierColor(this.kitStyle, false, 'onSurfaceVariant', '#49454F'))
        .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceVariant', '#E7E0EC'))
        .borderRadius(kitCarrierRadius(this.kitStyle, 'md', 12))
        .enabled(this.isEnabled)
        .accessibilityText(this.label)
        .accessibilityDescription(this.error.length > 0 ? this.error : this.helper)
        // 键盘基线（#89 同口径）：TextInput 原生可获焦，这里显式声明禁用态不可获焦；
        // 键位（输入 / 光标）走平台原生，不另造回调。
        .focusable(this.isEnabled)
        .onChange((v: string) => {
          this.onChange(v)
        })
      if (this.error.length > 0 || this.helper.length > 0) {
        Text(this.error.length > 0 ? this.error : this.helper)
          .fontSize(kitCarrierTypeSize(this.kitStyle, 'labelMedium', 12))
          .fontColor(kitCarrierColor(this.kitStyle, false, this.error.length > 0 ? 'onErrorContainer' : 'onSurfaceVariant', '#49454F'))
      }
    }
    .width('100%')
  }
}
