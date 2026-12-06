/**
 * KitDrawer —— 抽屉有机体（鸿蒙包）：官方 HdsSideBar 承载，零自绘。
 *
 * props 与 md3 的 KitDrawer **同名同义**（open / isModal / title / content / onClose）。
 * 载体：HdsSideBar（@hms.hds.HdsSideBar.d.ets:19，@ComponentV2）——sideBarPanelBuilder 承载面板，
 * contentPanelBuilder 传空，isShowSideBar 映射 open，$isShowSideBar 回写 onClose，
 * contentAreaMask 映射 isModal（true 时系统给侧栏遮罩），sideBarWidth 取 md3 的 360vp。
 *
 * 已知差异（不用自绘补回，登记在 contract divergences.harmony-wave2c-b-hds）：
 *   1. **遮罩只覆盖组件自身范围**：HdsSideBar 的 contentAreaMask 遮的是它自己的内容区（本件内容区为空），
 *      md3 模态档的整页系统遮罩（bindSheet + SheetType.SIDE）在 HDS 侧栏容器上没有对应入口。
 *   2. HdsSideBar 是「侧栏 + 内容区」两栏容器，本件把宽度收在 360vp；标准档（isModal=false）由宿主放进
 *      Row 布局，与 md3 常驻侧栏等价，但内部多了空内容区。
 *   3. 转场 / 圆角 / 面板层级由 HdsSideBar 默认给，md3 的 0.25s 标准缓动与 0/16 圆角不受本库控制；
 *      标题行用官方 KitText 承载（面板文案，不是自绘容器）。
 */
import { HdsSideBar } from '@kit.UIDesignKit';
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitDrawer {
  /** 受控开合：@Prop 单向（H3 禁组件持状态；关闭只上报 onClose，由调用方回写）。 */
  @Prop open: boolean = false;
  /** true = 模态（侧栏遮罩）；false = 标准（常驻侧栏，由宿主放进 Row 布局）。 */
  @Prop isModal: boolean = false;
  /** 面板标题；空串不出标题行（文案由调用方给，H2）。 */
  @Prop title: string = '';

  onClose: () => void = () => {};

  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  @Builder
  emptyContent() {
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 360vp = xxl×11 + sm（M3 官方 container width，spacing 组合，与 md3 同口径）。 */
  private drawerWidth(): number {
    return AppTheme.spacing.xxl * 11 + AppTheme.spacing.sm;
  }

  /** 侧栏面板：标题行（官方排版原子）+ 宿主内容槽。 */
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

  /** 内容区：HdsSideBar 要求必填，本件不承载页面内容（见文件头差异 2）。 */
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
        sideBarPosition: SideBarPosition.Start,
        sideBarWidth: this.drawerWidth(),
        minSideBarWidth: this.drawerWidth(),
        maxSideBarWidth: this.drawerWidth(),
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
    .width(this.drawerWidth())
    .height('100%')
    .accessibilityText(this.title !== '' ? this.title : '抽屉')
  }
}
