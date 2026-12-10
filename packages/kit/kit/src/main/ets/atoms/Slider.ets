/**
 * KitSlider —— 原子层（ADR 0012 / S3）。根节点 = 官方 Slider（两档表均登记 arkui/Slider）。
 * 轨道色 / 厚度 / 滑块形状经 CarrierTokens 表查。
 */
import { kitCarrierColor, kitCarrierSpacing } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

@Component
export struct KitSlider {
  @Prop value: number = 0;
  @Prop min: number = 0;
  @Prop max: number = 100;
  @Prop step: number = 1;
  @Prop disabled: boolean = false;
  onChange: (v: number) => void = () => {};
  onChangeEnd: (v: number) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16），取值走 kit token 查表。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  /** 读屏语义（S6b-4a 补齐）：滑块 + 禁用态；当前值与范围走 accessibilityStateDescription。 */
  private a11yText(): string {
    let text: string = '滑块'
    if (this.disabled) {
      text = text + '，已禁用'
    }
    return text
  }

  /** 值语义（common.d.ts:22691，@since 23）：当前值与范围。 */
  private a11yValue(): string {
    return '当前 ' + String(this.value) + '，范围 ' + String(this.min) + ' 到 ' + String(this.max)
  }

  build() {
    Slider({
      value: this.value,
      min: this.min,
      max: this.max,
      step: this.step,
      style: SliderStyle.OutSet
    })
      .selectedColor(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .trackThickness(4)
      .blockColor(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .enabled(!this.disabled)
      .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
      .accessibilityText(this.a11yText())
      // 角色与状态语义（#128 同口径）：accessibilityRole / accessibilityStateDescription
      // （common.d.ts:22099 / 22691），SDK 无 accessibilityValue，值语义用状态描述承载。
      .accessibilityRole(AccessibilityRoleType.SLIDER)
      .accessibilityStateDescription(this.a11yValue())
      // 键盘基线（#89 同口径）：禁用不进焦点链；左右 / 上下方向键按 step 调值（受控：只上报意图）。
      .focusable(!this.disabled)
      .onKeyEvent((event: KeyEvent) => {
        if (event.type !== KeyType.Down || this.disabled) {
          return
        }
        const key: number = event.keyCode
        if (key !== KeyCode.KEYCODE_DPAD_RIGHT && key !== KeyCode.KEYCODE_DPAD_LEFT &&
          key !== KeyCode.KEYCODE_DPAD_UP && key !== KeyCode.KEYCODE_DPAD_DOWN) {
          return
        }
        let next: number = this.value
        if (key === KeyCode.KEYCODE_DPAD_RIGHT || key === KeyCode.KEYCODE_DPAD_UP) {
          next = this.value + this.step
        } else {
          next = this.value - this.step
        }
        next = Math.min(this.max, Math.max(this.min, next))
        this.onChange(next)
        this.onChangeEnd(next)
        event.stopPropagation()
      })
      .onChange((v: number, mode: SliderChangeMode) => {
        this.onChange(v)
        if (mode === SliderChangeMode.End) {
          this.onChangeEnd(v)
        }
      })
  }
}
