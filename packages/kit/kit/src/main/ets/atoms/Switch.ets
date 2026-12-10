/**
 * KitSwitch —— 原子层（ADR 0012 / S3）。根节点 = 官方 Toggle(Switch)（两档表均登记 arkui/Toggle）。
 * 已知不承载：两色轨道与按压节奏（载体策略表 notCarried：trackTwoTone / pressTiming）。
 */
import { kitCarrierColor, kitCarrierSpacing } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

@Component
export struct KitSwitch {
  @Prop checked: boolean = false;
  @Prop onLabel: string = '';
  @Prop offLabel: string = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16），取值走 kit token 查表。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  /** 读屏语义（S6b-4a 补齐）：开 / 关文案（缺省用状态词），状态由 accessibilityChecked 表达。 */
  private a11yText(): string {
    if (this.checked) {
      return this.onLabel !== '' ? this.onLabel : '开关，开'
    }
    return this.offLabel !== '' ? this.offLabel : '开关，关'
  }

  build() {
    Toggle({ type: ToggleType.Switch, isOn: this.checked })
      .selectedColor(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .switchPointColor(kitCarrierColor(this.kitStyle, false, 'onPrimary', '#FFFFFF'))
      .width(48)
      .height(28)
      .enabled(!this.disabled)
      .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
      .accessibilityText(this.a11yText())
      // 角色与状态语义（#128 同口径）：accessibilityRole / accessibilityChecked（common.d.ts:22099 / 22260）。
      .accessibilityChecked(this.checked)
      .accessibilityRole(AccessibilityRoleType.SWITCH)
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
      .onChange((isOn: boolean) => {
        this.onChange(isOn)
      })
  }
}
