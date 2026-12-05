/**
 * KitTopBar —— 顶栏有机体（鸿蒙包）：官方 HdsNavigation 的标题栏位承载，零自绘。
 *
 * props 与 md3 的 KitTopBar **同名同义**（title / showBack / backEnabled / elevated / busy / onBack / actions）。
 * 载体：HdsNavigation（@hms.hds.hdsBaseComponent.d.ets:2509；接口 (pathInfos?, homeDestination?)，
 * 不含 NavPathStack 时就是纯标题栏容器）+ 属性 titleBar(HdsNavigationTitleBarOptions) / hideBackButton /
 * titleMode（:2205 / :2160 / :2215）。
 *   标题 → titleBar.content.title.mainTitle（HdsNavigationTitle，:1684）
 *   返回 → titleBar.content.backIcon（HdsNavigationBackButtonItemOptions = HdsNavigationIconOptions，
 *           action + isEnabled，:1070 / :1503），显隐走 .hideBackButton(!showBack)
 *   elevated → titleBar.content.divider.showType = DividerShowType.ON（:805），否则 OFF；阴影不画
 *   busy → 返回位禁用（不出骨架/loading，见差异 2）
 *
 * 已知差异（不用自绘补回，登记在 contract divergences.harmony-wave2c-b-hds）：
 *   1. **actions 无官方承载位**：HDS 标题栏尾部位只收 IconType 菜单项（HdsNavigationMenuContentOptions.value，
 *      IconType = ResourceStr | SymbolGlyphModifier | PixelMap，:1052），不收 CustomBuilder；md3 的
 *      @BuilderParam actions 在本包**保留 props 但不渲染**（不塞假图标）。
 *   2. **busy 无骨架**：HDS 标题栏没有 loading / 占位形态，本包只把返回位置为禁用；md3 的 actions 骨架不出现。
 *   3. 标题字号 / 颜色 / 高度由 HDS 默认给，本包不覆写 titleStyle，故不受本库 token 完全控制（鸿蒙风格本就用系统件外观）。
 */
import { DividerShowType, HdsNavigation, HdsNavigationTitleBarOptions } from '@kit.UIDesignKit';
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitTopBar {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @Prop backEnabled: boolean = true;
  @Prop elevated: boolean = false;
  @Prop busy: boolean = false;

  onBack: () => void = () => {};
  /** md3 同名字段：HDS 标题栏没有 CustomBuilder 尾部位，保留 props 不渲染（见文件头差异 1）。 */
  @BuilderParam actions: () => void = this.emptyActions;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  @Builder
  emptyActions() {
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 返回键可用性：与 md3 同口径（busy 时返回不可用）。 */
  private backUsable(): boolean {
    return this.backEnabled && !this.busy;
  }

  private titleBarOptions(): HdsNavigationTitleBarOptions {
    return {
      content: {
        title: { mainTitle: this.title },
        backIcon: {
          isEnabled: this.backUsable(),
          action: () => {
            if (this.backUsable()) {
              this.onBack();
            }
          }
        },
        divider: { showType: this.elevated ? DividerShowType.ON : DividerShowType.OFF }
      }
    };
  }

  build() {
    HdsNavigation() {
    }
    .width('100%')
    .height(AppTheme.spacing.xxl + AppTheme.spacing.xl)
    .hideBackButton(!this.showBack)
    .titleBar(this.titleBarOptions())
    // 容器语义（与 md3 同口径；是否与原生语义叠加只能人测）。
    .accessibilityText(this.showBack ? '顶栏，含返回' : '顶栏')
  }
}
