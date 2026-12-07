/**
 * KitNavigationRail —— 有机体（ADR 0012 / S5）。载体 = 官方 Tabs（vertical，两档表统一值）。
 */
import { kitCarrierColor, kitCarrierTypeSize } from '../tokens/CarrierTokens'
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
    .enabled(this.isEnabled)
    .onChange((index: number) => {
      this.onSelect(index)
    })
  }
}
