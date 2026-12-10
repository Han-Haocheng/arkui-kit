/**
 * KitChip —— 分子层（ADR 0012 / S4）。载体 = 官方 Toggle(ToggleType.Button)（两档载体策略表统一值）。
 * 为什么不用 advanced/Chip：Chip 系组件明文声明通用属性可能不生效（Chip.d.ets:22-26），
 * container 色 / 圆角 / 状态层落不了地；Toggle(Button) 可吃全部通用属性。
 * 已知不承载：MD3 五态 state layer 与 focus ring（载体策略表 notCarried）。
 */
import { kitCarrierColor, kitCarrierRadius, kitCarrierSpacing, kitCarrierTypeSize } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

export enum KitChipVariant {
  Assist = 0,
  Filter = 1,
  Input = 2,
  Suggestion = 3
}

@Component
export struct KitChip {
  @Prop label: ResourceStr = '';
  @Prop variant: KitChipVariant = KitChipVariant.Assist;
  @Prop selected: boolean = false;
  @Prop isEnabled: boolean = true;
  onTap: () => void = () => {};
  onToggle: (selected: boolean) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  private containerColor(): string {
    return this.selected
      ? kitCarrierColor(this.kitStyle, false, 'secondaryContainer', '#E8DEF8')
      : kitCarrierColor(this.kitStyle, false, 'surface', '#FEF7FF')
  }

  private labelColor(): string {
    return this.selected
      ? kitCarrierColor(this.kitStyle, false, 'onSecondaryContainer', '#1D192B')
      : kitCarrierColor(this.kitStyle, false, 'onSurface', '#1D1B20')
  }

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16），取值走 kit token 查表。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  private isFilter(): boolean {
    return this.variant === KitChipVariant.Filter
  }

  /** 读屏语义（S6b-4a 补齐）：可见标签 + 状态词；标签是 ResourceStr 时取字符串形态（$r 资源标签由系统聚合兜底），
   *  状态另走 accessibilityChecked。 */
  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : ''
    const state: string = this.selected ? '已选中' : '未选中'
    let text: string = name !== '' ? name + '，' + state : state
    if (!this.isEnabled) {
      text = text + '，已禁用'
    }
    return text
  }

  build() {
    Toggle({ type: ToggleType.Button, isOn: this.selected }) {
      Text(this.label)
        .fontSize(kitCarrierTypeSize(this.kitStyle, 'labelLarge', 14))
        .fontColor(this.labelColor())
    }
    .height(32)
    .backgroundColor(this.containerColor())
    .borderRadius(kitCarrierRadius(this.kitStyle, 'sm', 8))
    .borderWidth(1)
    .borderColor(kitCarrierColor(this.kitStyle, false, 'outline', '#79747E'))
    .enabled(this.isEnabled)
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .accessibilityText(this.a11yText())
    // 角色与状态语义（#128 同口径）：filter 是可切换的（CHECKBOX），其余只是按钮（BUTTON）；
    // 文案仍走上面的 accessibilityText，角色不替换文案。
    .accessibilityRole(this.isFilter() ? AccessibilityRoleType.CHECKBOX : AccessibilityRoleType.BUTTON)
    .accessibilityChecked(this.selected)
    // 键盘基线（#89 同口径）：禁用不进焦点链；Enter / Space / DPAD 中键等同点击。
    .focusable(this.isEnabled)
    .onKeyEvent((event: KeyEvent) => {
      if (event.type !== KeyType.Down) {
        return
      }
      const key: number = event.keyCode
      if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
        key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
        if (this.isEnabled) {
          this.onToggle(!this.selected)
        this.onTap()
        }
        event.stopPropagation()
      }
    })
    .onChange((isOn: boolean) => {
      this.onToggle(isOn)
      this.onTap()
    })
  }
}
