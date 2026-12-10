/**
 * KitNavigationBar —— 有机体（ADR 0012 / S5）。载体 = 官方 Tabs（两档表统一值：harmony 档 HDS 行降为此）。
 * 底栏位置用 barPosition End 表达；活动指示器为已知不承载项。
 */
import { kitCarrierColor, kitCarrierTypeSize } from '../tokens/CarrierTokens'
import { KitNavItem } from './NavItem'

@Component
export struct KitNavigationBar {
  @Prop items: KitNavItem[] = [];
  @Prop selectedIndex: number = 0;
  @Prop showLabels: boolean = true;
  @Prop isEnabled: boolean = true;
  onSelect: (index: number) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 读屏语义（S6b-4a 补齐）：处于选中索引的那一项文案；索引越界回落族名。 */
  private a11yText(): string {
    if (this.selectedIndex >= 0 && this.selectedIndex < this.items.length) {
      return this.items[this.selectedIndex].label
    }
    return '底部导航'
  }

  @Builder
  tabBarItem(item: KitNavItem, index: number) {
    Text(this.showLabels ? item.label : '')
      .fontSize(kitCarrierTypeSize(this.kitStyle, 'labelMedium', 12))
      .fontColor(kitCarrierColor(this.kitStyle, false, index === this.selectedIndex ? 'primary' : 'onSurfaceVariant', '#49454F'))
  }

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.selectedIndex }) {
      ForEach(this.items, (item: KitNavItem, i: number) => {
        TabContent() {
          Column()
        }
        .tabBar(this.tabBarItem(item, i))
      }, (item: KitNavItem, i: number) => String(i) + item.label)
    }
    .height(64)
    .enabled(this.isEnabled)
    .accessibilityText(this.a11yText())
    // 键盘基线（#89 同口径）：容器级可获焦；逐项方向键导航由官方 Tabs 容器自带，不另造回调。
    .focusable(this.isEnabled)
    .onChange((index: number) => {
      this.onSelect(index)
    })
  }
}
