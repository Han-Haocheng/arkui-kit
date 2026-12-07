/**
 * KitChip —— 分子层（ADR 0012 / S4）。载体 = 官方 Toggle(ToggleType.Button)（两档载体策略表统一值）。
 * 为什么不用 advanced/Chip：Chip 系组件明文声明通用属性可能不生效（Chip.d.ets:22-26），
 * container 色 / 圆角 / 状态层落不了地；Toggle(Button) 可吃全部通用属性。
 * 已知不承载：MD3 五态 state layer 与 focus ring（载体策略表 notCarried）。
 */
import { kitCarrierColor, kitCarrierRadius, kitCarrierTypeSize } from '../tokens/CarrierTokens'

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
    .onChange((isOn: boolean) => {
      this.onToggle(isOn)
      this.onTap()
    })
  }
}
