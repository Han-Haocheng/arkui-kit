/**
 * KitMenu —— MD3 菜单分子（官方 `bindMenu` 载体 + item 列表 + 选中态状态层 + KitDivider 分隔线）。
 *
 * 四态：normal / hover / pressed / disabled（逐项）；选中项另有常驻状态层。
 * 选中态口径：选中项 = 叠一层 onSurface@AppTheme.state.hover 的状态层 + 前置系统符号 checkmark（#114），
 * 不引入第二套容器色（不把 selected 做成另一种底色）、不给整节点改 opacity（spec §2.8）。
 * 载体（#130）：位置 / 边缘翻转 / 避让 / 点外关闭全部交给官方菜单（`bindMenu`）——本组件只提供菜单内容，
 * 不再自己算坐标、也不再 `.position()` 落位。`anchorX` / `anchorY` 保留**只为不破坏调用方编译**，传了不生效；
 * 锚点改由绑定件（本组件那 0 尺寸宿主）在布局里的位置决定（用户口径：能自动就别手写坐标）。
 * **阴影来源变更（#130）**：容器阴影由系统菜单容器提供，不再叠 `elevation.level2` 的 `.shadow()` 与层级线
 * （`MenuOptions` 无 shadow 字段，MD3 level2 表达不了）；「无阴影」那一套风格在菜单浮层上同样退化为系统默认
 * ——两套风格在菜单上的层级表达统一到系统件，属登记在案的能力退化（spec §4.17 与 docs/api 同口径）。
 * 键盘（#89 → #130 结论）：逐项 `onKeyEvent`（↑↓ / Home / End / Enter / Esc 自实现）**已移除**——系统菜单容器
 * 自带菜单键盘导航与 Esc / 点外关闭，两套并存会双处理。逐项 `.focusable()` + `onFocus` / `onBlur` 保留
 * （焦点环与 focus 状态层读它）。↑↓ 实际顺序、焦点环可见性、Enter 触发、Esc 收起**未人测**（实现者禁设备操作）。
 * 受控口径（#130 变更）：`show` 仍是「要不要显示」的唯一入口，但**关闭不再只由调用方决定**——系统点外 / Esc /
 * 选中后的收起由系统直接执行，并经 `onWillDisappear` 回写 `onClose`；调用方收到后把 `show` 置 false 保持同步。
 * 尺寸与滚动（#110 第 3 项）：条目列表进 `Scroll`，高度上限 = 8 项 × 行高下限 48vp = 384vp
 * （`MENU_MAX_VISIBLE_ITEMS`）。M3 未给「菜单最大高度」token，该上限按条目数估算，**登记为待补 token**
 * （见 spec §4.17 与 CHANGELOG）；M3 菜单不画滚动条，故 `BarState.Off`。
 * 禁业务耦合：不实现路由 / 页面跳转 / 关闭策略（spec §4.0）。
 * 焦点环 = focus 状态层（state.focus）+ 盒子内 1vp 描边（AppTheme.strokeWidth；md3 的 divider 恒 0，
 * 1vp 控件描边由 AppTheme 的发丝线回落提供），两处都取现有 token，无新增字面色值 / 像素字面量。
 * 约定：颜色、圆角、间距、字号全部取自 AppTheme，本文件无字面色值 / 裸 opacity / 像素字面量。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';
import { KitDivider } from '../atoms/Divider';
import { KitIcon } from '../atoms/Icon';
import { KitTextTone } from '../atoms/Text';

/** 一条菜单项：纯数据，渲染期只读；不给 @Builder 槽（菜单不放任意内容，避免出现「可选却塌」的结构）。 */
export interface KitMenuItem {
  /** 文案（必填）。 */
  label: string;
  /** 选中态（常驻状态层 + 前置 checkmark）。 */
  selected?: boolean;
  /** 禁用项：仍占位、变淡且不派发 onSelect。 */
  disabled?: boolean;
  /** 本项之上画一条 KitDivider（首项忽略）。 */
  divider?: boolean;
}

/**
 * 菜单最多同时显示的条目数（#110 第 3 项）：8 项 × 行高下限 48vp = 384vp 的高度上限。
 * M3 / v0_192 都没有「菜单最大高度」这个 token（上游 menu 只给 list-item 行高与 padding），
 * 故此值是**按条目数估算的规格值**，已登记为待补 token，不写成字面像素。
 */
const MENU_MAX_VISIBLE_ITEMS: number = 8;

@Component
export struct KitMenu {
  @Prop show: boolean = false;
  @Prop items: KitMenuItem[] = [];
  /**
   * 已废弃（#130）：位置改由 `bindMenu` 的绑定件决定，本 prop 已无任何视觉效果，传任意值都不影响渲染；
   * 保留仅为不破坏调用方编译（计划在下一破坏性版本随调用方迁移一并移除）。
   */
  @Prop anchorX: number = 0; // @deprecated #130
  /** 同上：已废弃（#130），锚点由绑定件位置决定，传了不生效。 */
  @Prop anchorY: number = 0; // @deprecated #130
  /** 菜单最小宽度（vp）；0 = 取 token 组合的默认值。prop 名避开 CustomComponent 的 minWidth 属性。 */
  @Prop minMenuWidth: number = 0;

  onSelect: (index: number) => void = () => {};
  /** 关闭上报：系统点外 / Esc / 选中后的收起都会回调，调用方收到后把 show 置 false（受控回写）。 */
  onClose: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressedIndex: number = -1;
  @State hoverIndex: number = -1;
  /** 键盘焦点落在哪一项（-1 = 焦点不在菜单上）：焦点环与 focus 状态层都读它（焦点由系统菜单容器驱动）。 */
  @State focusedIndex: number = -1;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 最小热区 48（size.touch.min），也是 item 行高下限。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 默认最小宽 160（spacing.xxl × 5，8vp 栅格的整数倍），不用任意像素入参。 */
  private menuMinWidth(): number {
    return this.minMenuWidth > 0 ? this.minMenuWidth : AppTheme.spacing.xxl * 5;
  }

  /** 高度上限：8 项 × 行高下限（48vp）= 384vp；取值理由见 MENU_MAX_VISIBLE_ITEMS 的待补 token 说明。 */
  private menuMaxHeight(): number {
    return this.touchMin() * MENU_MAX_VISIBLE_ITEMS;
  }

  private isItemDisabled(index: number): boolean {
    const item = this.items[index];
    return item === undefined || item.disabled === true;
  }

  /** 逐项状态层档位：pressed > focus > hover > selected（常驻 hover 档），禁用项无状态层。 */
  private layerRole(index: number): KitStateRole | undefined {
    if (this.isItemDisabled(index)) {
      return undefined;
    }
    if (this.pressedIndex === index) {
      return 'pressed';
    }
    if (this.focusedIndex === index) {
      return 'focus';
    }
    if (this.hoverIndex === index) {
      return 'hover';
    }
    const item = this.items[index];
    return item !== undefined && item.selected === true ? 'hover' : undefined;
  }

  /** 状态层叠色：md3 走「onSurface × 透明度」，叠色模式走 token 叠色（#48）。 */
  private layerColor(index: number): string {
    const role: KitStateRole | undefined = this.layerRole(index);
    if (role === undefined) {
      return this.colors().onSurface;
    }
    return AppTheme.stateLayerColor(role, this.colors().onSurface);
  }

  private layerOpacity(index: number): number {
    const role: KitStateRole | undefined = this.layerRole(index);
    return role === undefined ? 0 : AppTheme.stateLayerOpacity(role, true);
  }

  /**
   * MD3 状态层（hover / pressed / 选中）= 恒挂的 overlay，不进布局。
   *
   * 旧写法把它当 Stack 的第二个子节点、用 100% 撑满：Stack 无确定高度（取最大子节点）、
   * 子节点又按父尺寸解析百分比，父子互相决定，按压时菜单行被撑高（#33，与 KitButton 同缺陷）。
   * overlay 不参与父级测量，只按宿主盒子绘制，行高恒定。
   */
  @Builder
  itemLayer(index: number) {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(this.layerColor(index))
      .opacity(this.layerOpacity(index))
      // 焦点环（#89）：画在盒子**内**的 1vp 描边 —— 父级 Column 是 clip(true)，外描边会在左右被裁掉；
      // 未聚焦时宽度取 0，不占位、不改行高，也不进布局测量。
      .border({
        width: this.focusedIndex === index ? AppTheme.strokeWidth : 0,
        color: this.colors().primary
      })
      .hitTestBehavior(HitTestMode.None)
  }

  /** 读屏语义：菜单项标签 + 选中 / 禁用状态。 */
  private a11yText(item: KitMenuItem): string {
    if (item.disabled === true) {
      return item.label + '，已禁用';
    }
    if (item.selected === true) {
      return item.label + '，已选中';
    }
    return item.label;
  }

  /**
   * 菜单内容（#130）：原来的 build 主干原样搬进 @Builder，由 `bindMenu` 交给系统菜单容器渲染。
   * 这里只留「画什么」，不再管「画在哪」——位置 / 翻转 / 避让 / 阴影 / 关闭时机都是系统件的事。
   */
  @Builder
  menuBody() {
    Column() {
      // #110：条目列表进 Scroll 并给高度上限（此前 Column 无墙，长菜单直接顶出屏幕）。
      Scroll() {
        Column() {
          ForEach(this.items, (item: KitMenuItem, index: number) => {
            if (item.divider === true && index > 0) {
              // #110：上游 menu/internal/_menu.scss:133-135 给分隔线写的是 `margin: 8px 0` —— 上下各 8vp、左右 0；
              // 此前只给了左右 8vp inset、上下 0，分隔线紧贴相邻项。`KitDivider` 的 inset 只作用在主轴两端，
              // 纵向留白改由外层 Column 的 padding 给，不为一个用例扩原子 props。
              Column() {
                KitDivider()
              }
              .width('100%')
              .padding({ top: AppTheme.spacing.sm, bottom: AppTheme.spacing.sm })
            }
            Stack({ alignContent: Alignment.Start }) {
              Row({ space: AppTheme.spacing.sm }) {
                if (item.selected === true) {
                  KitIcon({
                    symbol: $r('sys.symbol.checkmark'),
                    iconSize: AppTheme.typography.labelLarge.size,
                    tone: KitTextTone.Primary
                  })
                }
                Text(item.label)
                  .fontSize(AppTheme.typography.labelLarge.size)
                  .lineHeight(AppTheme.typography.labelLarge.lineHeight)
                  .fontWeight(AppTheme.typography.labelLarge.weight)
                  .fontColor(this.colors().onSurface)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
              }
              .width('100%')
              .constraintSize({ minHeight: this.touchMin() })
              .alignItems(VerticalAlign.Center)
              // #110：上游 v0_192 的 list-item-leading-space / trailing-space 都是 16px
              //（tokens/versions/v0_192/_md-comp-list.scss:152 / :225），此前是 12 / 24。
              .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg, top: 0, bottom: 0 })
            }
            .width('100%')
            .overlay(this.itemLayer(index))
            .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
            .opacity(item.disabled === true ? AppTheme.state.disabledContent : 1)
            .accessibilityText(this.a11yText(item))
            // 键盘基线（#89 → #130）：禁用项不进焦点链；焦点变化回写 focusedIndex，焦点环与 focus 状态层才有得读。
            // 逐项 onKeyEvent 已移除 —— ↑↓ / Home / End / Enter / Esc 交给系统菜单容器，两套不并存。
            .focusable(!this.isItemDisabled(index))
            .onFocus(() => {
              this.focusedIndex = index;
            })
            .onBlur(() => {
              if (this.focusedIndex === index) {
                this.focusedIndex = -1;
              }
            })
            .onHover((isHover: boolean) => {
              this.hoverIndex = isHover ? index : -1;
            })
            .onTouch((event: TouchEvent) => {
              if (this.isItemDisabled(index)) {
                return;
              }
              if (event.type === TouchType.Down) {
                this.pressedIndex = index;
              } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                this.pressedIndex = -1;
              }
            })
            .onClick(() => {
              if (this.isItemDisabled(index)) {
                return;
              }
              this.onSelect(index);
            })
          }, (item: KitMenuItem, index: number) => index.toString() + ':' + item.label)
        }
        .width('100%')
      }
      .width('100%')
      .constraintSize({ maxHeight: this.menuMaxHeight() })
      .scrollBar(BarState.Off)
    }
    // 阴影 / 层级线不再由本组件给（#130）：系统菜单容器自带阴影，`MenuOptions` 也没有 shadow 字段。
    .padding({ top: AppTheme.spacing.sm, bottom: AppTheme.spacing.sm })
    .constraintSize({ minWidth: this.menuMinWidth() })
    .backgroundColor(this.colors().surfaceContainer)
    .borderRadius(AppTheme.radius.xs)
    .clip(true)
  }

  build() {
    // 载体是 bindMenu（#130）：宿主只占 0 尺寸——菜单由系统在页面级渲染，位置 / 避让 / 翻转 / 点外关闭
    // 全托管（与 KitBottomSheet 的 0 尺寸宿主同一写法；#33 教训：叠层节点不进布局）。
    Column()
      .width(0)
      .height(0)
      .bindMenu(this.show, this.menuBody, {
        // 系统关闭（点外 / Esc / 选中后收起）都要回写调用方，否则 show 与真实可见性会分叉（与 bindSheet 的 onDisappear 同形）。
        onWillDisappear: () => {
          this.onClose();
        }
      })
  }
}
