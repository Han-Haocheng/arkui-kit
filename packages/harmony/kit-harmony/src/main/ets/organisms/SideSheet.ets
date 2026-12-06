/**
 * KitSideSheet —— 侧板有机体（鸿蒙包）：官方 HdsSideBar（End）承载，零自绘。
 *
 * props 与 md3 的 KitSideSheet **同名同义**（open / isModal / title / sheetWidth / content / onClose）。
 * 载体：HdsSideBar（@hms.hds.HdsSideBar.d.ets:19，@ComponentV2）——sideBarPosition 取 End（侧板贴右侧，
 * 与 md3 一致），sideBarWidth 取 sheetWidth 夹紧到 [240, 400]（0 = 默认 320），isShowSideBar 映射 open，
 * contentAreaMask 映射 isModal，$isShowSideBar 回写 onClose，sideBarPanelBuilder 装标题 + 内容槽。
 *
 * **载体偏离任务书指派（HdsSideMenu）**：HdsSideMenu（@hms.hds.HdsSideMenu.d.ets:232）只收
 * items / selectedIndex / maxItemTextLines，**没有内容槽**（@BuilderParam），装不下本件的 content，
 * 也做不出侧板的面板/宽度/遮罩；因此改用同为官方 HDS 的 HdsSideBar(End) 作最接近的官方形态。
 * HdsSideMenu 已用于 KitNavigationRail 的菜单项列表。
 *
 * 已知差异（不用自绘补回，登记在 contract divergences.harmony-wave2c-b-hds）：
 *   1. 遮罩只覆盖组件自身范围（contentAreaMask 遮的是 HdsSideBar 自己的内容区，本件为空），
 *      md3 模态档的整页系统遮罩（bindSheet + SheetType.SIDE）在 HDS 侧栏容器上没有对应入口。
 *   2. 侧板圆角由 HdsSideBar 默认给，md3 的 radius.lg 内边圆角不受本库控制；面板底色取本库
 *      surfaceContainerLow（sideBarColor）。
 *   3. 宽度三段档（默认 320 / 下限 240 / 上限 400）沿用 md3 的夹紧规则，HdsSideBar 只收固定宽度，
 *      没有 md3 的拖拽调宽（H4：不放大到任意像素）。
 */
import { HdsSideBar } from '@kit.UIDesignKit';
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitSideSheet {
  /** 受控开合：@Prop 单向（H3 禁组件持状态；关闭只上报 onClose，由调用方回写）。 */
  @Prop open: boolean = false;
  /** true = 模态（侧栏遮罩）；false = 标准（常驻右侧，由宿主放进 Row 布局）。 */
  @Prop isModal: boolean = false;
  /** 面板标题；空串不出标题行（文案由调用方给，H2）。 */
  @Prop title: string = '';
  /** 面板宽度（vp）：0 = 取默认 320；越界夹紧到 [240, 400]（与 md3 同口径）。 */
  @Prop sheetWidth: number = 0;

  onClose: () => void = () => {};

  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  @Builder
  emptyContent() {
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 默认 320（xxl×10）；下限 240（xxl×7 + lg）；上限 400（官方 Max-width，硬夹紧）。 */
  private panelWidth(): number {
    const fallback: number = AppTheme.spacing.xxl * 10;
    const min: number = AppTheme.spacing.xxl * 7 + AppTheme.spacing.lg;
    const max: number = AppTheme.spacing.xxl * 12 + AppTheme.spacing.xl;
    if (this.sheetWidth <= 0) {
      return fallback;
    }
    if (this.sheetWidth < min) {
      return min;
    }
    return this.sheetWidth > max ? max : this.sheetWidth;
  }

  @Builder
  sideBarPanel() {
    Column({ space: AppTheme.spacing.md }) {
      if (this.title !== '') {
        KitText({
          content: this.title,
          textScale: KitTextScale.TitleMedium,
          tone: KitTextTone.OnSurface
        })
      }
      this.content()
    }
    .width('100%')
    .height('100%')
    .padding({
      left: AppTheme.spacing.md,
      right: AppTheme.spacing.md,
      top: AppTheme.spacing.lg,
      bottom: AppTheme.spacing.lg
    })
    .alignItems(HorizontalAlign.Start)
  }

  /** 内容区：HdsSideBar 要求必填，本件不承载页面内容。 */
  @Builder
  emptyPanel() {
  }

  build() {
    Column() {
      HdsSideBar({
        isShowSideBar: this.open,
        contentAreaMask: this.isModal,
        autoHide: false,
        swipeEnabled: this.isModal,
        sideBarPosition: SideBarPosition.End,
        sideBarWidth: this.panelWidth(),
        minSideBarWidth: this.panelWidth(),
        maxSideBarWidth: this.panelWidth(),
        minContentWidth: 0,
        sideBarColor: this.colors().surfaceContainerLow,
        // 传闭包而不是 this.sideBarPanel 方法引用：HdsSideBar 是 @ComponentV2，它调 @BuilderParam 时
        // 用的是自己的 this，方法引用里的 this.menuItems() 会变成 undefined（#178，真机 jscrash：
        // TypeError: menuItems is not callable, menuItems is undefined @NavigationRail.ets:75）。
        // 闭包按词法捕获本组件的 this，等价于官方 options 里的 action 回调写法。
        sideBarPanelBuilder: (): void => {
          this.sideBarPanel();
        },
        contentPanelBuilder: this.emptyPanel,
        $isShowSideBar: (show: boolean) => {
          if (!show) {
            this.onClose();
          }
        }
      })
        .width('100%')
        .height('100%')
    }
    .width(this.panelWidth())
    .height('100%')
    .accessibilityText(this.title !== '' ? this.title : '侧板')
  }
}
