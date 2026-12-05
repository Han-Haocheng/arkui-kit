/**
 * KitMenu —— 菜单分子（鸿蒙包）：官方 bindMenu 载体 + 官方 Menu / MenuItem，零自绘。
 *
 * props 与 md3 的 KitMenu **同名同义**（show / items / anchorX / anchorY / minMenuWidth / onSelect / onClose），
 * 数据结构 KitMenuItem 也同名同字段（label / selected / disabled / divider），受控语义一致：
 * show 是「要不要显示」的唯一入口，系统点外 / Esc / 选中后的收起经 MenuOptions.onWillDisappear 回写 onClose。
 *
 * 位置 / 边缘翻转 / 避让 / 点外关闭 / 容器阴影全部交给官方菜单（bindMenu）——本组件只提供菜单内容，
 * 不算坐标、不 .position() 落位。anchorX / anchorY 保留**只为不破坏调用方编译**，传了不生效
 * （与 md3 同口径：锚点由绑定件在本组件布局里的位置决定）。
 *
 * 已知限制（登记为分歧）：
 *   1. 容器阴影 / 圆角 / 内边距由系统菜单容器给（MenuOptions 无 shadow 字段），md3 的 elevation.level2 阴影
 *      与逐项 hover / pressed 状态层在本包不体现（不叠 .overlay 补）。
 *   2. **逐项分隔线画不出**：官方 Menu 容器的子组件只允许 Option / MenuItem / MenuItemGroup
 *      （编译器报 10905219），不能塞 Divider；MenuItemGroup 的 divider 只能整组统一、不能逐项，
 *      故 items[].divider 保留为接口兼容，**传了没有视觉**。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

/** 一条菜单项：纯数据，渲染期只读。 */
export interface KitMenuItem {
  /** 文案（必填）。 */
  label: string;
  /** 选中态（官方 MenuItem 的 selected + selectIcon）。 */
  selected?: boolean;
  /** 禁用项：仍占位、官方置灰且不派发 onSelect。 */
  disabled?: boolean;
  /** 本项之上画一条分隔线（首项忽略）。 */
  divider?: boolean;
}

@Component
export struct KitMenu {
  @Prop show: boolean = false;
  @Prop items: KitMenuItem[] = [];
  /** 已废弃：位置改由 bindMenu 的绑定件决定，本 prop 无视觉效果，传任意值都不影响渲染；保留仅为不破坏调用方编译。 */
  @Prop anchorX: number = 0; // @deprecated
  /** 同上：已废弃，锚点由绑定件位置决定，传了不生效。 */
  @Prop anchorY: number = 0; // @deprecated
  /** 菜单最小宽度（vp）；0 = 取 token 组合的默认值。prop 名避开 CustomComponent 的 minWidth 属性。 */
  @Prop minMenuWidth: number = 0;

  onSelect: (index: number) => void = () => {};
  /** 关闭上报：系统点外 / Esc / 选中后的收起都会回调，调用方收到后把 show 置 false。 */
  onClose: () => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 默认最小宽 160（spacing.xxl × 5，8vp 栅格的整数倍）。 */
  private menuMinWidth(): number {
    return this.minMenuWidth > 0 ? this.minMenuWidth : AppTheme.spacing.xxl * 5;
  }

  private a11yText(item: KitMenuItem): string {
    if (item.disabled === true) {
      return item.label + '，已禁用';
    }
    if (item.selected === true) {
      return item.label + '，已选中';
    }
    return item.label;
  }

  /** 菜单内容：官方 Menu 容器 + 官方 MenuItem（内容 / 勾选 / 字体 / 禁用全走官方参数）。 */
  @Builder
  menuBody() {
    Menu() {
      ForEach(this.items, (item: KitMenuItem, index: number) => {
        MenuItem({ content: item.label })
          .selected(item.selected === true)
          .selectIcon(true)
          .contentFont({
            size: AppTheme.typography.labelLarge.size,
            weight: AppTheme.typography.labelLarge.weight
          })
          .enabled(item.disabled !== true)
          .accessibilityText(this.a11yText(item))
          .onClick(() => {
            if (item.disabled === true) {
              return;
            }
            this.onSelect(index);
          })
      }, (item: KitMenuItem, index: number) => index.toString() + ':' + item.label)
    }
    .constraintSize({ minWidth: this.menuMinWidth() })
  }

  build() {
    // 载体是 bindMenu：宿主只占 0 尺寸——菜单由系统在页面级渲染，位置 / 避让 / 翻转 / 点外关闭全托管。
    Column()
      .width(0)
      .height(0)
      .bindMenu(this.show, this.menuBody, {
        // 系统关闭（点外 / Esc / 选中后收起）都要回写调用方，否则 show 与真实可见性会分叉。
        onWillDisappear: () => {
          this.onClose();
        }
      })
  }
}
