/**
 * KitRadio —— 原子层（ADR 0012 / S3）。根节点 = 官方 Radio（两档表均登记 arkui/Radio）。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

@Component
export struct KitRadio {
  @Prop value: string = '';
  @Prop selectedValue: string = '';
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: string) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 读屏语义（S6b-4a 补齐）：可见标签 + 选中状态；标签是 ResourceStr 时取字符串形态。
   *  本项选中态另走 accessibilitySelected。 */
  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : ''
    const state: string = this.selected() ? '已选中' : '未选中'
    let text: string = name !== '' ? name + '，' + state : state
    if (this.disabled) {
      text = text + '，已禁用'
    }
    return text
  }

  private selected(): boolean {
    return this.value === this.selectedValue
  }

  build() {
    Radio({ value: this.value, group: 'kit-radio' })
      .checked(this.value === this.selectedValue)
      .width(48)
      .height(48)
      .enabled(!this.disabled)
      .accessibilityText(this.a11yText())
      // 角色与状态语义（#128 同口径）：accessibilityRole / accessibilitySelected（common.d.ts:22099 / 22273）。
      .accessibilityRole(AccessibilityRoleType.RADIO)
      .accessibilitySelected(this.selected())
      // 键盘基线（#89 同口径）：禁用不进焦点链；Enter / Space / DPAD 中键等同点击。
      .focusable(!this.disabled)
      .onKeyEvent((event: KeyEvent) => {
        if (event.type !== KeyType.Down) {
          return
        }
        const key: number = event.keyCode
        if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
          key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
          if (!this.disabled) {
            this.onChange(this.value)
          }
          event.stopPropagation()
        }
      })
      .onChange((isChecked: boolean) => {
        if (isChecked) {
          this.onChange(this.value)
        }
      })
  }
}
