/**
 * KitListItem —— 分子层（ADR 0012 / S4）。载体 = advanced/ComposeListItem（两档载体策略表统一值）。
 * 已知不承载（载体策略表 notCarried）：通用属性可能不生效（ComposeListItem.d.ets:25-30）、
 * 状态层过渡、HDS 卡片视觉（hdsCardStyle）。
 */
import { ComposeListItem } from '@kit.ArkUI'

@Component
export struct KitListItem {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop trailing: string = '';
  @Prop showChevron: boolean = true;
  @Prop showDivider: boolean = true;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;
  onItemTap: () => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Column() {
      ComposeListItem({
        contentItem: { mainText: this.title, secondaryText: this.subtitle } as ESObject,
        operateItem: { text: this.trailing } as ESObject
      })
        .enabled(this.isEnabled)
        .onClick(() => {
          this.onItemTap()
        })
      if (this.showDivider) {
        Divider()
      }
    }
    .width('100%')
  }
}
