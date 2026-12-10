/**
 * KitNavigationRail —— 有机体（ADR 0012 / S5）。载体 = 官方 Tabs（vertical，两档表统一值）。
 */
import { kitCarrierColor, kitCarrierSpacing, kitCarrierTypeSize } from '../tokens/CarrierTokens'
import { KitNavItem } from './NavItem'

@Component
export struct KitNavigationRail {
  @Prop items: KitNavItem[] = [];
  @Prop selectedIndex: number = 0;
  @Prop isExpanded: boolean = false;
  @Prop showLabels: boolean = true;
  @Prop isEnabled: boolean = true;
  onSelect: (index: number) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16）。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  /** 读屏语义（S6b-4a 补齐）：处于选中索引的那一项文案；索引越界回落族名。 */
  private a11yText(): string {
    if (this.selectedIndex >= 0 && this.selectedIndex < this.items.length) {
      return this.items[this.selectedIndex].label
    }
    return '侧边导航'
  }

  @Builder
  tabBarItem(item: KitNavItem, index: number) {
    Text(this.showLabels || this.isExpanded ? item.label : '')
      .fontSize(kitCarrierTypeSize(this.kitStyle, 'labelMedium', 12))
      .fontColor(kitCarrierColor(this.kitStyle, false, index === this.selectedIndex ? 'primary' : 'onSurfaceVariant', '#49454F'))
  }

  build() {
    Tabs({ barPosition: BarPosition.Start, index: this.selectedIndex }) {
      ForEach(this.items, (item: KitNavItem, i: number) => {
        TabContent() {
          Column()
        }
        .tabBar(this.tabBarItem(item, i))
      }, (item: KitNavItem, i: number) => String(i) + item.label)
    }
    .vertical(true)
    .height('100%')
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .accessibilityText(this.a11yText())
    .enabled(this.isEnabled)
    // 键盘基线（#89 同口径）：容器级可获焦；逐项方向键导航由官方 Tabs 容器自带，不另造回调。
    .focusable(this.isEnabled)
    .onChange((index: number) => {
      this.onSelect(index)
    })
  }
}
