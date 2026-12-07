/**
 * KitSegmentedControl —— 分子层（ADR 0012 / S4）。载体 = advanced/CapsuleSegmentButtonV2（两档统一值）。
 * 为什么取 V2 而非 V1 SegmentButton：V1 硬性不支持通用属性与事件（SegmentButton.d.ets:31/:35），
 * V2 同样不支持通用属性（:29/:33）但显式提供 accessibilityText / accessibilityDescription 语义入口。
 * 已知不承载：通用属性、状态层过渡、focus ring（载体策略表 notCarried）。
 */
import { CapsuleSegmentButtonV2, SegmentButtonV2Items, SegmentButtonV2ItemOptions } from '@kit.ArkUI'

@Component
export struct KitSegmentedControl {
  @Prop items: string[] = [];
  @Prop selectedIndex: number = 0;
  @Prop isEnabled: boolean = true;
  onSelect: (index: number) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  private buildItems(): SegmentButtonV2Items {
    const opts: SegmentButtonV2ItemOptions[] = [];
    for (const label of this.items) {
      const one: SegmentButtonV2ItemOptions = { text: label };
      opts.push(one);
    }
    return new SegmentButtonV2Items(opts);
  }

  build() {
    CapsuleSegmentButtonV2({
      items: this.buildItems(),
      selectedIndex: this.selectedIndex,
      // V2 的选中回调是结构体的 @Event 参数（SegmentButtonV2.d.ets:507-508 onItemClicked），
      // 不是可链式调用的通用属性——与 V1 的 .onChange 不同。
      onItemClicked: (index: number) => {
        this.onSelect(index)
      }
    })
      .enabled(this.isEnabled)
  }
}
