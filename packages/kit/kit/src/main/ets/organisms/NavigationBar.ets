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
    .onChange((index: number) => {
      this.onSelect(index)
    })
  }
}
