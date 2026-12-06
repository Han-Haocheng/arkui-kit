/**
 * KitNavigationBar —— 底部导航栏有机体（鸿蒙包）：官方 HdsTabs 承载（近似），零自绘。
 *
 * props 与 md3 的 KitNavigationBar **同名同义**（items / selectedIndex / showLabels / isEnabled / onSelect）。
 * 载体：HdsTabs（@hms.hds.hdsBaseComponent.d.ets:5046 / 5930，options extends TabsOptions =
 * barPosition / index / controller），底部页签栏（BarPosition.End）+ 官方 TabContent.tabBar 的 CustomBuilder
 * 放图标与文字原子；页签项按 items 逐条生成，内容槽为空（本件「切顶层目的地」，不承载内容）。
 *
 * 已知差异（不用自绘补回，登记在 contract divergences.harmony-wave2c-b-hds）：
 *   1. **载体是页签栏而不是导航栏**：HDS 没有独立的底部导航栏组件（HdsActionBar 是操作条，不是底栏，
 *      不可替代），本包用 HdsTabs 的页签栏近似；md3 的选中 pill、200ms 指示条、hover/pressed 状态层都不出现。
 *   2. **逐项 disabled 无入口**：Tabs 的页签没有 per-item 禁用参数；本包只在 onChange 处拦掉禁用项的
 *      onSelect 派发，回写 selectedIndex 由调用方负责（视觉选中仍会跟手，见 H3）。
 *   3. badge / badgeDot 无入口：页签栏状态由 HDS 自己画，本包不叠角标（不塞假角标）。
 *   4. isEnabled 走容器 .enabled(false)：整件不响应且系统降不透明度；md3 的「变淡 + 不派发」在视觉上等价。
 *   5. 页签栏高度 / 背景 / 悬浮样式由 HDS 默认给，本包只设 barHeight，页签栏底色不受本库 token 控制。
 *   6. glyph 文本字形在页签项里仍是官方 Text（KitIcon 的兜底分支），不是 HDS 图标。
 */
import { HdsTabs } from '@kit.UIDesignKit';
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitIcon } from '../atoms/Icon';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';
import { KitNavItem } from './NavItem';

@Component
export struct KitNavigationBar {
  @Prop items: KitNavItem[] = [];
  @Prop selectedIndex: number = 0;
  /** label 显隐：false 时只画图标；没有图标的项会只剩空位（HDS 页签栏不提供隐藏 label 的语义替代）。 */
  @Prop showLabels: boolean = true;
  /** 整件禁用：系统不响应，且系统降不透明度。 */
  @Prop isEnabled: boolean = true;

  onSelect: (index: number) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 容器高 80vp（M3 navigation bar，spacing 组合，与 md3 同口径）。 */
  private barHeight(): number {
    return AppTheme.spacing.xxl * 2 + AppTheme.spacing.lg;
  }

  private itemDisabled(item: KitNavItem): boolean {
    return item.disabled === true || !this.isEnabled;
  }

  /** 读屏语义：当前项 + 总数（切换走 onChange，不是点某个元素）。 */
  private a11yText(): string {
    const total: number = this.items.length;
    if (total === 0) {
      return '导航栏';
    }
    const index: number = this.selectedIndex >= 0 && this.selectedIndex < total ? this.selectedIndex : 0;
    return '导航栏，当前 ' + this.items[index].label + '，共 ' + String(total) + ' 个';
  }

  /** 页签项：官方 TabContent.tabBar 的 CustomBuilder，只放官方图标原子与排版原子。 */
  @Builder
  tabBar(item: KitNavItem, index: number) {
    Column({ space: AppTheme.spacing.xs / 2 }) {
      KitIcon({
        symbol: item.symbol,
        glyph: item.glyph,
        iconSize: AppTheme.spacing.lg,
        tone: index === this.selectedIndex ? KitTextTone.Primary : KitTextTone.OnSurfaceVariant
      })
      if (this.showLabels) {
        KitText({
          content: item.label,
          textScale: KitTextScale.LabelSmall,
          tone: index === this.selectedIndex ? KitTextTone.Primary : KitTextTone.OnSurfaceVariant
        })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .accessibilitySelected(index === this.selectedIndex)
  }

  build() {
    HdsTabs({ barPosition: BarPosition.End, index: this.selectedIndex }) {
      ForEach(this.items, (item: KitNavItem, index: number) => {
        TabContent() {
          Column()
            .width('100%')
            .height('100%')
        }
        .tabBar(this.tabBar(item, index))
      }, (item: KitNavItem) => item.label)
    }
    .width('100%')
    .height(this.barHeight())
    .barMode(BarMode.Fixed)
    // 与 md3 同口径：只点切换、不能左右滑。
    .scrollable(false)
    .vertical(false)
    .barHeight(this.barHeight())
    .enabled(this.isEnabled)
    .accessibilityRole(AccessibilityRoleType.TABS)
    .accessibilityText(this.a11yText())
    .onChange((index: number) => {
      if (index >= 0 && index < this.items.length && !this.itemDisabled(this.items[index])) {
        this.onSelect(index);
      }
    })
  }
}
