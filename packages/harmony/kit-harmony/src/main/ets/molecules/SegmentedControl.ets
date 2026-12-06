/**
 * KitSegmentedControl —— 单选分段分子（鸿蒙包）：官方 CapsuleSegmentButtonV2 承载，零自绘。
 *
 * props 与 md3 的 KitSegmentedControl **同名同义**（items / selectedIndex / isEnabled / onSelect）。
 * 载体是官方 advanced 组件 @ohos.arkui.advanced.SegmentButtonV2 的 CapsuleSegmentButtonV2
 * （SDK 26.0.1 实测存在：ets/api/@ohos.arkui.advanced.SegmentButtonV2.d.ets:1150，@ComponentV2，API 18 起；
 * 由 @kit.ArkUI 导出）。条目的选中指示器（胶囊滑块）、动效、无障碍语义全部由官方组件给出。
 *
 * 已知限制（登记为分歧）：
 *   1. 指示器形态由官方 Capsule 档决定，md3 的「选中块 = secondaryContainer 满圆角」不再是本包可控的视觉，
 *      本包不传任何颜色参数（SegmentButtonV2 没有逐段颜色入口）。
 *   2. 组件是 @ComponentV2，本包其余组件是 @Component；V1 父组件内使用 V2 子组件属官方支持的混用方向，
 *      但 V1 的 @Prop 变化能否实时下发到 V2 的 @Param **未人测**（实现者禁设备操作）。
 *   3. 逐段禁用只用官方的 item.enabled；整控件禁用用容器 .enabled + 整体降透明度。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { CapsuleSegmentButtonV2, SegmentButtonV2ItemOptions, SegmentButtonV2Items } from '@kit.ArkUI';

@Component
export struct KitSegmentedControl {
  @Prop items: string[] = [];
  @Prop selectedIndex: number = 0;
  @Prop isEnabled: boolean = true;

  onSelect: (index: number) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 条目数据：官方 SegmentButtonV2Items（构造入参是 SegmentButtonV2ItemOptions[]）。 */
  private segmentItems(): SegmentButtonV2Items {
    const options: SegmentButtonV2ItemOptions[] = [];
    for (let i = 0; i < this.items.length; i++) {
      options.push({ text: this.items[i], enabled: this.isEnabled });
    }
    return new SegmentButtonV2Items(options);
  }

  build() {
    Row() {
      CapsuleSegmentButtonV2({
        items: this.segmentItems(),
        selectedIndex: this.selectedIndex,
        onItemClicked: (index: number) => {
          if (this.isEnabled) {
            this.onSelect(index);
          }
        }
      })
    }
    .width('100%')
    .enabled(this.isEnabled)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
  }
}
