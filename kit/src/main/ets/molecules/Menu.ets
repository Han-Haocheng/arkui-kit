/**
 * KitMenu —— MD3 菜单分子（锚点定位 + item 列表 + 选中态状态层 + KitDivider 分隔线）。
 *
 * 四态：normal / hover / pressed / disabled（逐项）；选中项另有常驻状态层。
 * 选中态口径：选中项 = 叠一层 onSurface@AppTheme.state.hover 的状态层 + 前置系统符号 checkmark（#114），
 * 不引入第二套容器色（不把 selected 做成另一种底色）、不给整节点改 opacity（spec §2.8）。
 * 定位口径：`anchorX` / `anchorY` 由调用方给（宿主从 onAreaChange 取锚点坐标），组件只做
 * `.position()` 落位；显隐由受控 `show` 驱动，点选只上报 onSelect。
 * **已知限制（#110 第 4 项：本轮未做边缘翻转，也不假装做了）**：唯一拿得到的空间信息是
 * `anchorX` / `anchorY` 两个数（相对宿主 Stack 原点）——组件读不到宿主 Stack 的宽高，也读不到锚点
 * 在屏幕上的绝对位置（`onAreaChange` 只回自身盒子）。没有容器尺寸就算不出「右 / 下边缘是否溢出」，
 * 更算不出翻转后的落点。要做真碰撞探测必须新增视口 / 容器尺寸入参（API 变更，且「官方件优先 vs
 * MD3 保真权重」属用户拍板项），故锚点靠近屏幕右 / 下边缘时菜单**会越界**：这是登记在案的已知限制。
 * 尺寸与滚动（#110 第 3 项）：条目列表进 `Scroll`，高度上限 = 8 项 × 行高下限 48vp = 384vp
 * （`MENU_MAX_VISIBLE_ITEMS`）。M3 未给「菜单最大高度」token，该上限按条目数估算，**登记为待补 token**
 * （见 spec §4.17 与 CHANGELOG）；M3 菜单不画滚动条，故 `BarState.Off`。
 * 禁业务耦合：不实现路由 / 页面跳转 / 关闭策略，关闭由调用方把 show 置 false（spec §4.0）；
 * Esc 也只**上报** onClose，不代调用方改 show —— 受控组件不自持关闭状态（与 Drawer / SideSheet 的 onClose 同形）。
 * 键盘语义（#89，对齐 MD3 menu / APG 的 menu 键位）：逐项 .focusable(...)，↑↓ 逐项移动（跳过禁用项、不环绕）、
 * Home / End 跳首末、Enter / Space / 数字键盘 Enter / DPAD 中键触发 onSelect、Esc 退出焦点并上报 onClose。
 * 焦点环 = focus 状态层（state.focus）+ 盒子内 1vp 描边（AppTheme.strokeWidth；md3 的 divider 恒 0，
 * 1vp 控件描边由 AppTheme 的发丝线回落提供），两处都取现有 token，无新增字面色值 / 像素字面量。
 * 约定：颜色、圆角、间距、字号、阴影全部取自 AppTheme，本文件无字面色值 / 裸 opacity / 像素字面量。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';
import { KitDivider } from '../atoms/Divider';
import { KitIcon } from '../atoms/Icon';
import { KitTextTone } from '../atoms/Text';
import { KeyCode } from '@kit.InputKit';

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
 * 焦点 key 的实例序号（#89）：同一页可能挂多个 KitMenu，focusController.requestFocus 按**页内唯一**的 key
 * 定位，故每个实例在 aboutToAppear 取一个号做前缀。用类静态字段而不是模块级可变变量，ArkTS 里更稳。
 */
class MenuFocusSequencer {
  static next: number = 0;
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
  /** 锚点坐标（vp，相对宿主的 Stack 原点）：由调用方给，组件不做边缘探测。 */
  @Prop anchorX: number = 0;
  @Prop anchorY: number = 0;
  /** 菜单最小宽度（vp）；0 = 取 token 组合的默认值。prop 名避开 CustomComponent 的 minWidth 属性。 */
  @Prop minMenuWidth: number = 0;

  onSelect: (index: number) => void = () => {};
  /** Esc 的关闭上报（受控：组件不自行隐藏，调用方收到后把 show 置 false）。 */
  onClose: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressedIndex: number = -1;
  @State hoverIndex: number = -1;
  /** 键盘焦点落在哪一项（-1 = 焦点不在菜单上）：焦点环、focus 状态层与键位语义都读它。 */
  @State focusedIndex: number = -1;
  /** 本实例的焦点 key 前缀；aboutToAppear 取号，见 MenuFocusSequencer。 */
  private focusKeyPrefix: string = '';

  aboutToAppear(): void {
    MenuFocusSequencer.next += 1;
    this.focusKeyPrefix = 'kit-menu-' + MenuFocusSequencer.next;
  }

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

  /** 焦点标识：focusController.requestFocus 按组件 id 定位（.id(...)），前缀保证同页多实例不撞。 */
  private focusKey(index: number): string {
    return this.focusKeyPrefix + '-item-' + index;
  }

  /** 首 / 末个可选中的项（跳过禁用项）；没有可选项时 -1。 */
  private boundaryIndex(fromEnd: boolean): number {
    if (fromEnd) {
      for (let index: number = this.items.length - 1; index >= 0; index--) {
        if (!this.isItemDisabled(index)) {
          return index;
        }
      }
      return -1;
    }
    for (let index: number = 0; index < this.items.length; index++) {
      if (!this.isItemDisabled(index)) {
        return index;
      }
    }
    return -1;
  }

  /**
   * ↑↓ 逐项移动：跳过禁用项，到头**不环绕**（两端交给 Home / End；环绕会让「再按一下 ↓ 回到第一项」，
   * 2in1 上很难判断当前在哪一项）。
   */
  private stepFocus(from: number, delta: number): void {
    let index: number = from;
    for (let guard: number = 0; guard < this.items.length; guard++) {
      index += delta;
      if (index < 0 || index >= this.items.length) {
        return;
      }
      if (!this.isItemDisabled(index)) {
        this.moveFocusTo(index);
        return;
      }
    }
  }

  /** 落焦点：先改状态（焦点环立刻跟着走），再让系统焦点跟上；键位语义不依赖 requestFocus 成功。 */
  private moveFocusTo(index: number): void {
    if (index < 0 || index >= this.items.length || this.isItemDisabled(index)) {
      return;
    }
    this.focusedIndex = index;
    try {
      this.getUIContext().getFocusController().requestFocus(this.focusKey(index));
    } catch (error) {
      // 尚未上树 / 祖先不可聚焦：焦点环已按 focusedIndex 渲染，键位语义照常。
    }
  }

  /** 键位分发：返回 true = 已消费（外层同时 stopPropagation，别让默认焦点遍历再走一遍）。 */
  private dispatchKey(event: KeyEvent, index: number): boolean {
    const key: number = event.keyCode;
    const active: number = this.focusedIndex >= 0 ? this.focusedIndex : index;
    if (key === KeyCode.KEYCODE_DPAD_DOWN) {
      this.stepFocus(active, 1);
      return true;
    }
    if (key === KeyCode.KEYCODE_DPAD_UP) {
      this.stepFocus(active, -1);
      return true;
    }
    if (key === KeyCode.KEYCODE_MOVE_HOME) {
      this.moveFocusTo(this.boundaryIndex(false));
      return true;
    }
    if (key === KeyCode.KEYCODE_MOVE_END) {
      this.moveFocusTo(this.boundaryIndex(true));
      return true;
    }
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (!this.isItemDisabled(active)) {
        this.onSelect(active);
      }
      return true;
    }
    if (key === KeyCode.KEYCODE_ESCAPE) {
      this.focusedIndex = -1;
      this.pressedIndex = -1;
      this.hoverIndex = -1;
      try {
        this.getUIContext().getFocusController().clearFocus();
      } catch (error) {
        // 焦点已不在树上：清态即可。
      }
      this.onClose();
      return true;
    }
    return false;
  }

  /** 键盘语义（#89）：只在按下沿处理，松开沿原样放过。 */
  private handleKey(event: KeyEvent, index: number): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const consumed: boolean = this.dispatchKey(event, index);
    if (consumed) {
      event.stopPropagation();
    }
    return consumed;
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

  build() {
    Stack() {
      if (this.show) {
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
                // 键盘基线（#89）：禁用项不进焦点链；焦点变化回写 focusedIndex，焦点环与 focus 状态层才有得读。
                .focusable(!this.isItemDisabled(index))
                .id(this.focusKey(index))
                .onFocus(() => {
                  this.focusedIndex = index;
                })
                .onBlur(() => {
                  if (this.focusedIndex === index) {
                    this.focusedIndex = -1;
                  }
                })
                .onKeyEvent((event: KeyEvent) => {
                  return this.handleKey(event, index);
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
        .padding({ top: AppTheme.spacing.sm, bottom: AppTheme.spacing.sm })
        .constraintSize({ minWidth: this.menuMinWidth() })
        .backgroundColor(this.colors().surfaceContainer)
        .borderRadius(AppTheme.radius.xs)
        // #49：层级 = 阴影（md3）/ 1vp 分割线（无阴影风格；md3 divider.width=0 不画）
        .border({
          width: AppTheme.levelDividerWidth(AppTheme.elevation.level2),
          color: AppTheme.dividerColorIn(AppTheme.elevation.level2.divider, this.colors())
        })
        .shadow(AppTheme.levelShadow(AppTheme.elevation.level2))
        .clip(true)
        .transition(TransitionEffect.OPACITY.animation({
          duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
          curve: AppTheme.easing('standardDecelerate')
        }))
      }
    }
    .position({ x: this.anchorX, y: this.anchorY })
    .zIndex(1)
    .hitTestBehavior(this.show ? HitTestMode.Default : HitTestMode.None)
  }
}
