/**
 * KitMenu —— 分子层（ADR 0012 / S4）。载体 = 官方 bindMenu（两档载体策略表均登记 arkui/bindMenu）。
 * 宿主张 0 尺寸：菜单由系统在页面级渲染，位置 / 避让 / 翻转 / 点外关闭全部交给官方菜单。
 */
import { kitCarrierColor, kitCarrierSpacing, kitCarrierTypeSize } from '../tokens/CarrierTokens'

/** 菜单项的中性数据（与既有实现同名字段）。 */
export interface KitMenuItem {
  label: string;
  selected?: boolean;
  disabled?: boolean;
  divider?: boolean;
}

@Component
export struct KitMenu {
  @Prop show: boolean = false;
  @Prop items: KitMenuItem[] = [];
  /** 已废弃（#130）：位置由 bindMenu 的绑定件决定，传任意值都不影响渲染。 */
  @Prop anchorX: number = 0;
  /** 已废弃（#130）：同上。 */
  @Prop anchorY: number = 0;
  @Prop minMenuWidth: number = 0;
  onSelect: (index: number) => void = () => {};
  onClose: () => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16），取值走 kit token 查表。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  @Builder
  menuContent() {
    Column() {
      ForEach(this.items, (item: KitMenuItem, index: number) => {
        if (item.divider === true) {
          Divider().color(kitCarrierColor(this.kitStyle, false, 'outlineVariant', '#CAC4D0'))
        } else {
          Text(item.label)
            .width('100%')
            .height(40)
            .fontSize(kitCarrierTypeSize(this.kitStyle, 'bodyLarge', 16))
            .fontColor(kitCarrierColor(this.kitStyle, false, item.selected === true ? 'primary' : 'onSurface', '#1D1B20'))
            .opacity(item.disabled === true ? 0.38 : 1)
            .constraintSize({ minHeight: this.touchMin() })
            .accessibilityText(item.label)
            .accessibilityDescription(item.disabled === true ? '已禁用' : (item.selected === true ? '已选中' : ''))
            // 键盘基线（#89 → #130 结论，同口径）：逐项 .focusable() 保留，逐项 onKeyEvent 不另造 ——
            // ↑↓ / Home / End / Enter / Esc 与点外关闭由系统菜单容器自带，两套并存会双处理。
            .focusable(item.disabled !== true)
            .onClick(() => {
              if (item.disabled !== true) {
                this.onSelect(index)
              }
            })
        }
      }, (item: KitMenuItem, index: number) => String(index) + item.label)
    }
    .width(this.minMenuWidth > 0 ? this.minMenuWidth : 180)
    .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceContainer', '#F3EDF7'))
    .borderRadius(4)
  }

  build() {
    Column()
      .width(0)
      .height(0)
      .bindMenu(this.show, this.menuContent)
  }
}
