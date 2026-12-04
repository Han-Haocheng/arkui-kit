/**
 * KitMenu —— MD3 菜单分子（锚点定位 + item 列表 + 选中态状态层 + KitDivider 分隔线）。
 *
 * 四态：normal / hover / pressed / disabled（逐项）；选中项另有常驻状态层。
 * 选中态口径：选中项 = 叠一层 onSurface@AppTheme.state.hover 的状态层 + 前置 ✓，
 * 不引入第二套容器色（不把 selected 做成另一种底色）、不给整节点改 opacity（spec §2.8）。
 * 定位口径：`anchorX` / `anchorY` 由调用方给（宿主从 onAreaChange 取锚点坐标），组件只做
 * `.position()` 落位，不做屏幕边缘碰撞探测；显隐由受控 `show` 驱动，点选只上报 onSelect。
 * 禁业务耦合：不实现路由 / 页面跳转 / 关闭策略，关闭由调用方把 show 置 false（spec §4.0）。
 * 约定：颜色、圆角、间距、字号、阴影全部取自 AppTheme，本文件无字面色值 / 裸 opacity / 像素字面量。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';
import { KitDivider } from '../atoms/Divider';

/** 一条菜单项：纯数据，渲染期只读；不给 @Builder 槽（菜单不放任意内容，避免出现「可选却塌」的结构）。 */
export interface KitMenuItem {
  /** 文案（必填）。 */
  label: string;
  /** 选中态（常驻状态层 + 前置 ✓）。 */
  selected?: boolean;
  /** 禁用项：仍占位、变淡且不派发 onSelect。 */
  disabled?: boolean;
  /** 本项之上画一条 KitDivider（首项忽略）。 */
  divider?: boolean;
}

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

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressedIndex: number = -1;
  @State hoverIndex: number = -1;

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

  private isItemDisabled(index: number): boolean {
    const item = this.items[index];
    return item === undefined || item.disabled === true;
  }

  /** 逐项状态层档位：pressed > hover > selected（常驻 hover 档），禁用项无状态层。 */
  private layerRole(index: number): KitStateRole | undefined {
    if (this.isItemDisabled(index)) {
      return undefined;
    }
    if (this.pressedIndex === index) {
      return 'pressed';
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
          ForEach(this.items, (item: KitMenuItem, index: number) => {
            if (item.divider === true && index > 0) {
              KitDivider({ insetStart: AppTheme.spacing.sm, insetEnd: AppTheme.spacing.sm })
            }
            Stack({ alignContent: Alignment.Start }) {
              Row({ space: AppTheme.spacing.sm }) {
                if (item.selected === true) {
                  Text('✓')
                    .fontSize(AppTheme.typography.labelLarge.size)
                    .lineHeight(AppTheme.typography.labelLarge.lineHeight)
                    .fontColor(this.colors().primary)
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
              .padding({ left: AppTheme.spacing.md, right: AppTheme.spacing.xl, top: 0, bottom: 0 })
            }
            .width('100%')
            .overlay(this.itemLayer(index))
            .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
            .opacity(item.disabled === true ? AppTheme.state.disabledContent : 1)
            .accessibilityText(this.a11yText(item))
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
