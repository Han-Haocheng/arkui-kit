/**
 * KitNavigationRail —— 竖向导航条有机体（鸿蒙包）：官方 HdsSideBar + HdsSideMenu 承载，零自绘。
 *
 * props 与 md3 的 KitNavigationRail **同名同义**（items / selectedIndex / isExpanded / showLabels /
 * isEnabled / onSelect）。
 * 载体：HdsSideBar（@hms.hds.HdsSideBar.d.ets:19，@ComponentV2；sideBarPanelBuilder / contentPanelBuilder
 * 必填，sideBarWidth / minSideBarWidth / maxSideBarWidth / minContentWidth / sideBarPosition /
 * contentAreaMask / autoHide / swipeEnabled 可选）承载侧栏容器，
 * 侧栏内容用官方 HdsSideMenu（@hms.hds.HdsSideMenu.d.ets:232；items: HdsSideMenuMainItem[] /
 * selectedIndex / $selectedIndex）——菜单项带图标、选中高亮、角标都由 HDS 自己画。
 *
 * 映射：items[i].label→HdsSideMenuMainItemParam.label、items[i].symbol→icon、items[i].badge(>0)→badge.count、
 * selectedIndex→HdsSideMenu.selectedIndex、onSelect←$selectedIndex、isExpanded→sideBarWidth（80 / 256）。
 *
 * 已知差异（不用自绘补回，登记在 contract divergences.harmony-wave2c-b-hds）：
 *   1. HdsSideBar 是「侧栏 + 内容区」两栏容器（contentPanelBuilder 必填），本件内容区传空、
 *      minContentWidth 置 0，并把自己收在 railWidth 内；md3 的独立 80vp 竖条在布局上等价，但结构多了空内容区。
 *   2. **disabled / badgeDot 无 HDS 入口**：HdsSideMenuMainItemParam 只有 label / icon / symbol / badge /
 *      action，没有 disabled；badge 只有 count / value 两个字段，没有圆点形态。两者只保留字段，不渲染
 *      （圆点形态不确定，不塞假角标）。
 *   3. **glyph 不渲染**：菜单项图标只收 ResourceStr / SymbolGlyphModifier，没有文本字形入口（见 NavItem.ets）。
 *   4. **showLabels / isEnabled 无直接入口**：HdsSideMenu 始终显示 label，没有「隐藏 label」或整体禁用参数；
 *      本包只在派发处拦掉禁用态（isEnabled=false 时不派发 onSelect），视觉不降透明度。
 *   5. 侧栏底色 / 模糊 / 悬浮样式由 HdsSideBar 给（sideBarColor 取本库 surfaceContainerLow），
 *      选中高亮色不受本库 token 控制。
 */
import { HdsSideBar, HdsSideMenu, HdsSideMenuMainItem, HdsSideMenuMainItemParam } from '@kit.UIDesignKit';
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitNavItem } from './NavItem';

@Component
export struct KitNavigationRail {
  @Prop items: KitNavItem[] = [];
  @Prop selectedIndex: number = 0;
  /** 展开档（256vp）；false = 折叠档 80vp（宽度取 spacing 组合，与 md3 同口径）。 */
  @Prop isExpanded: boolean = false;
  /** HDS 菜单项没有「隐藏 label」入口，本字段保留（见文件头差异 4）。 */
  @Prop showLabels: boolean = true;
  @Prop isEnabled: boolean = true;

  onSelect: (index: number) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 折叠档 80vp / 展开档 256vp（spacing 组合，与 md3 同口径）。 */
  private railWidth(): number {
    return this.isExpanded ? AppTheme.spacing.xxl * 8 : AppTheme.spacing.xxl * 2 + AppTheme.spacing.lg;
  }

  /** 把 KitNavItem 映射成官方菜单项：label → label，symbol → icon，badge>0 → badge.count。 */
  private menuItems(): HdsSideMenuMainItem[] {
    const list: HdsSideMenuMainItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      const item: KitNavItem = this.items[i];
      const param: HdsSideMenuMainItemParam = { label: item.label };
      if (item.symbol !== undefined) {
        param.icon = item.symbol;
      }
      if (item.badge !== undefined && item.badge > 0) {
        param.badge = { count: item.badge };
      }
      list.push(new HdsSideMenuMainItem(param));
    }
    return list;
  }

  /** 侧栏内容：官方 HdsSideMenu（菜单项自绘由 HDS 承担）。 */
  @Builder
  sideBarPanel() {
    HdsSideMenu({
      items: this.menuItems(),
      selectedIndex: this.selectedIndex,
      $selectedIndex: (index: number) => {
        if (this.isEnabled) {
          this.onSelect(index);
        }
      }
    })
      .width('100%')
  }

  /** 内容区：HdsSideBar 要求必填，本件不承载页面内容（见文件头差异 1）。 */
  @Builder
  emptyContent() {
  }

  build() {
    Column() {
      HdsSideBar({
        isShowSideBar: true,
        contentAreaMask: false,
        autoHide: false,
        swipeEnabled: false,
        sideBarPosition: SideBarPosition.Start,
        sideBarWidth: this.railWidth(),
        minSideBarWidth: this.railWidth(),
        maxSideBarWidth: this.railWidth(),
        minContentWidth: 0,
        sideBarColor: this.colors().surfaceContainerLow,
        // 传闭包而不是 this.sideBarPanel 方法引用：HdsSideBar 是 @ComponentV2，它调 @BuilderParam 时
        // 用的是自己的 this，方法引用里的 this.menuItems() 会变成 undefined（#178，真机 jscrash：
        // TypeError: menuItems is not callable, menuItems is undefined @NavigationRail.ets:75）。
        // 闭包按词法捕获本组件的 this，等价于官方 options 里的 action 回调写法。
        sideBarPanelBuilder: (): void => {
          this.sideBarPanel();
        },
        contentPanelBuilder: this.emptyContent
      })
        .width('100%')
        .height('100%')
    }
    .width(this.railWidth())
    .height('100%')
    // 容器语义（与 md3 同口径；是否与原生语义叠加只能人测）。
    .accessibilityText('导航条，当前第 ' + String(this.selectedIndex + 1) + ' 项，共 ' + String(this.items.length) + ' 项')
  }
}
