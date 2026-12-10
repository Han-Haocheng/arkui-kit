/**
 * KitSearchField —— 分子层（ADR 0012 / S4）。载体 = 官方 Search（两档载体策略表均登记 arkui/Search）。
 */
import { kitCarrierColor, kitCarrierRadius } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

@Component
export struct KitSearchField {
  @Prop placeholder: string = '搜索';
  @Prop value: string = '';
  @Prop isEnabled: boolean = true;
  onChange: (value: string) => void = () => {};
  onSubmit: () => void = () => {};
  onClear: () => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Search({ value: this.value, placeholder: this.placeholder })
      .height(48)
      .fontColor(kitCarrierColor(this.kitStyle, false, 'onSurface', '#1D1B20'))
      .placeholderColor(kitCarrierColor(this.kitStyle, false, 'onSurfaceVariant', '#49454F'))
      .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceVariant', '#E7E0EC'))
      .borderRadius(kitCarrierRadius(this.kitStyle, 'full', 9999))
      .enabled(this.isEnabled)
      .accessibilityText(this.placeholder)
      .accessibilityDescription(this.value.length > 0 ? this.value : '')
      // 键盘基线（#89 同口径）：禁用不进焦点链；Enter / DPAD 中键等同提交。
      .focusable(this.isEnabled)
      .onKeyEvent((event: KeyEvent) => {
        if (event.type !== KeyType.Down) {
          return
        }
        const key: number = event.keyCode
        if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
          key === KeyCode.KEYCODE_DPAD_CENTER) {
          this.onSubmit()
          event.stopPropagation()
        }
      })
      .onChange((v: string) => {
        this.onChange(v)
        if (v.length === 0) {
          this.onClear()
        }
      })
      .onSubmit(() => {
        this.onSubmit()
      })
  }
}
