/**
 * KitCheckbox —— 原子层（ADR 0012 / S3）。根节点 = 官方 Checkbox（两档表均登记 arkui/Checkbox）。
 * 已知不承载：三态（indeterminate）——官方只有选中/未选中，已登记为 KIT_CAPS 能力位。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

@Component
export struct KitCheckbox {
  @Prop checked: boolean = false;
  @Prop indeterminate: boolean = false;
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 读屏语义（S6b-4a 补齐）：可见标签 + 状态词；标签是 ResourceStr 时取字符串形态（$r 资源标签由系统聚合兜底），
   *  三态里只有选中 / 未选中能被 accessibilityChecked 表达，部分选中由文案承载。 */
  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : ''
    let state: string = this.indeterminate ? '部分选中' : (this.checked ? '已选中' : '未选中')
    let text: string = name !== '' ? name + '，' + state : state
    if (this.disabled) {
      text = text + '，已禁用'
    }
    return text
  }

  build() {
    Checkbox({ name: 'kit-checkbox', group: 'kit-checkbox' })
      .select(this.checked)
      .selectedColor(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .width(48)
      .height(48)
      .enabled(!this.disabled)
      .accessibilityText(this.a11yText())
      // 角色与状态语义（#128 同口径）：accessibilityRole / accessibilityChecked 都是通用属性
      // （common.d.ts:22099 / 22260），读屏据此知道「这是复选框」并读出勾选态。
      .accessibilityRole(AccessibilityRoleType.CHECKBOX)
      .accessibilityChecked(this.checked)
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
            this.onChange(!this.checked)
          }
          event.stopPropagation()
        }
      })
      .onChange((isChecked: boolean) => {
        this.onChange(isChecked)
      })
  }
}
