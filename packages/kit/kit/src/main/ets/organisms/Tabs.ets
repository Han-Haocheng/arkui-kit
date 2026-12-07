/**
 * KitTabs —— 有机体（ADR 0012 / S5）。载体 = 官方 Tabs（两档表统一值：harmony 档原 HDS 行降为 Tabs）。
 */
import { kitCarrierColor, kitCarrierTypeSize } from '../tokens/CarrierTokens'

@Component
export struct KitTabs {
  @Prop tabs: string[] = [];
  @Prop activeIndex: number = 0;
  @Prop boxHeight: number = 360;
  onTabChange: (index: number) => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  @Builder
  emptyContent() {
  }

  @Builder
  tabBarItem(label: string) {
    Text(label)
      .fontSize(kitCarrierTypeSize(this.kitStyle, 'labelLarge', 14))
      .fontColor(kitCarrierColor(this.kitStyle, false, 'onSurfaceVariant', '#49454F'))
  }

  build() {
    Tabs({ barPosition: BarPosition.Start, index: this.activeIndex }) {
      ForEach(this.tabs, (tab: string, i: number) => {
        TabContent() {
          Column() {
            this.content()
          }
          .width('100%')
          .height('100%')
        }
        .tabBar(this.tabBarItem(tab))
      }, (tab: string, i: number) => String(i) + tab)
    }
    .height(this.boxHeight)
    .onChange((index: number) => {
      this.onTabChange(index)
    })
  }
}
