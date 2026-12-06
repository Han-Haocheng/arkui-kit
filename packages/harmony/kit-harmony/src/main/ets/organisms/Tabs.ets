/**
 * KitTabs —— 底部页签有机体（鸿蒙包）：官方 HdsTabs 承载，零自绘。
 *
 * props 与 md3 的 KitTabs **同名同义**（tabs / activeIndex / boxHeight / onTabChange / content），
 * 载体是 UI Design Kit 的官方 HdsTabs（@kit.UIDesignKit；SDK @hms.hds.hdsBaseComponent.d.ets
 * 5930 HdsTabsInterface、5892 HdsBarMode），子组件仍是官方 TabContent（官方文档「子组件」节）。
 * 页签栏背景、悬浮、按压反馈由 HDS 自己给；内容仍由调用方经 @BuilderParam 注入，且只渲染当前页。
 *
 * 已知差异（不用自绘补，登记在 contract divergences.harmony-wave2c-hds）：
 *   1. 页签项只有文字：md3 的 tabs 是 string[]，没有图标；HDS 标准底部页签是「图标 + 文字」
 *      （BottomTabBarStyle），本包拿不到图标，页签项用官方 TabContent.tabBar 的 CustomBuilder
 *      只放 KitText —— 不画 md3 的 200ms 指示条，也不做状态层。
 *   2. 页签栏的高度 / 背景 / 悬浮样式由 HDS 默认给；本包不覆写 barBackgroundColor，
 *      故不受本库 token 完全控制（鸿蒙风格本就用系统件外观，见 ADR 0010 §6）。
 *   3. 材质（沉浸光感）不在本组件开：HDS 的 barFloatingStyle 是官方入口，但本包没有
 *      AppMaterial 总开关，默认不开，避免「背板半透明、内容不透明」的中间态。
 */
import { HdsTabs } from '@kit.UIDesignKit';
import { AppTheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitTabs {
  @Prop tabs: string[] = [];
  @Prop activeIndex: number = 0;
  /**
   * 盒子高度（vp）：真 Tabs 必须有界高度，默认 360 按「内容区 + 底部页签栏」估算。
   * 不叫 height：CustomComponent 已继承 height 属性方法，同名 @Prop 会编译报「不可赋值」。
   */
  @Prop boxHeight: number = 360;
  onTabChange: (index: number) => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;

  /** 页签栏高度（vp）：内容区底部留出它，最后一段内容才不会被页签盖住。 */
  private barHeight: number = 64;

  @Builder
  emptyContent() {
  }

  /** 页签项：官方 TabContent.tabBar 的 CustomBuilder，只放排版原子，不画指示条 / 状态层。 */
  @Builder
  tabBar(label: string, index: number) {
    Column({ space: AppTheme.spacing.xs / 2 }) {
      KitText({
        content: label,
        textScale: KitTextScale.LabelSmall,
        tone: index === this.activeIndex ? KitTextTone.Primary : KitTextTone.OnSurfaceVariant
      })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    // 页签状态（与 md3 同口径）：AccessibilityRoleType 没有「单个页签」档，这里只补选中态。
    .accessibilitySelected(index === this.activeIndex)
  }

  /** 读屏语义：当前页签 + 总数（切换走 onChange，不是点某个元素）。 */
  private a11yText(): string {
    const total: number = this.tabs.length;
    if (total === 0) {
      return '标签页';
    }
    const index: number = this.activeIndex >= 0 && this.activeIndex < total ? this.activeIndex : 0;
    return '标签页，当前 ' + this.tabs[index] + '，共 ' + String(total) + ' 个';
  }

  build() {
    HdsTabs({ barPosition: BarPosition.End, index: this.activeIndex }) {
      ForEach(this.tabs, (label: string, index: number) => {
        TabContent() {
          Column() {
            if (index === this.activeIndex) {
              this.content()
            }
          }
          .width('100%')
          .height('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({
            left: AppTheme.spacing.md,
            right: AppTheme.spacing.md,
            top: AppTheme.spacing.md,
            bottom: this.barHeight
          })
        }
        .tabBar(this.tabBar(label, index))
      }, (label: string) => label)
    }
    .width('100%')
    .height(this.boxHeight)
    .barMode(BarMode.Fixed)
    // 与 md3 同口径：只点切换、不能左右滑。
    .scrollable(false)
    .vertical(false)
    .barHeight(this.barHeight)
    // 容器角色（与 md3 同口径；是否与原生语义叠加/被覆盖只能人测）。
    .accessibilityRole(AccessibilityRoleType.TABS)
    .accessibilityText(this.a11yText())
    .focusable(true)
    .onChange((index: number) => {
      this.onTabChange(index);
    })
  }
}
