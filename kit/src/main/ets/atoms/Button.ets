/**
 * KitButton —— MD3 按钮（filled / tonal / outlined / text / elevated）。
 *
 * 四态：normal / pressed（状态层叠加 + 按压缩放，时长取 motion.duration.short2）/ disabled / loading。
 * 约定：颜色、圆角、字号、间距、动效全部取自 AppTheme，本文件不写字面量颜色/圆角/字号。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';

/** 视觉变体。数值枚举是为了让清单/快照稳定，不要改成字符串。 */
export enum KitButtonVariant {
  Filled = 0,
  Tonal = 1,
  Outlined = 2,
  Text = 3,
  /**
   * 官方 elevated：容器 surfaceContainerLow、文字 primary、无描边、常驻 1 档阴影（hover 抬到 2 档）。
   * 追加在末尾，既有四个成员的数值不动（0.x 的 API 兼容新增，见 CHANGELOG 0.9.0）。
   */
  Elevated = 4
}

@Component
export struct KitButton {
  @Prop label: string = '';
  @Prop variant: KitButtonVariant = KitButtonVariant.Filled;
  @Prop isEnabled: boolean = true;
  @Prop loading: boolean = false;
  @Prop fullWidth: boolean = false;
  /** 事件一律走回调，不在组件里做业务。 */
  onTap: () => void = () => {};

  /** 订阅主题版本号：切主题后重建并重取颜色（只读，勿写）。 */
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }
  @State pressed: boolean = false;
  /**
   * 只有 elevated 需要 hover 档（官方 hover 抬到 2 档）；其余变体无阴影，不做状态跟踪。
   * 官方 focus 与 rest 同为 1 档、pressed 亦为 1 档，故不另挂 focus / pressed 的阴影状态。
   */
  @State hovered: boolean = false;
  /** 键盘焦点（#92）：焦点环与 focus 状态层读它；elevated 的 focus 阴影仍按官方 1 档。 */
  @State focused: boolean = false;

  private container(): string {
    if (this.variant === KitButtonVariant.Filled) {
      return this.colors().primary;
    }
    if (this.variant === KitButtonVariant.Tonal) {
      return this.colors().secondaryContainer;
    }
    if (this.variant === KitButtonVariant.Elevated) {
      return this.colors().surfaceContainerLow;
    }
    return this.colors().transparent;
  }

  private foreground(): string {
    if (this.variant === KitButtonVariant.Filled && this.isEnabled) {
      return this.colors().onPrimary;
    }
    if (this.variant === KitButtonVariant.Tonal && this.isEnabled) {
      return this.colors().onSecondaryContainer;
    }
    if (this.variant === KitButtonVariant.Text && !this.isEnabled) {
      return this.colors().onSurfaceVariant;
    }
    return this.isEnabled ? this.colors().primary : this.colors().onSurfaceVariant;
  }

  /**
   * #49：outlined 画控件描边（线宽取 AppTheme.strokeWidth）；elevated 在无阴影风格下用该档分割线表达层级
   * （md3 divider.width=0 不画）；filled / tonal / text 不描边。
   * 命名避开 ArkUI 内置属性方法：`borderWidth` / `borderColor` 是 CustomComponent 的属性方法，同名会编译报「不可赋值」。
   */
  /** 变体自身的描边宽（未聚焦时用）：outlined 控件描边 / elevated 该档分割线 / 其余不描边。 */
  private baseBorderWidth(): number {
    if (this.variant === KitButtonVariant.Outlined) {
      return AppTheme.strokeWidth;
    }
    if (this.variant === KitButtonVariant.Elevated) {
      return AppTheme.levelDividerWidth(AppTheme.elevation.level1);
    }
    return 0;
  }

  private baseBorderColor(): string {
    if (this.variant === KitButtonVariant.Outlined) {
      return this.colors().outline;
    }
    if (this.variant === KitButtonVariant.Elevated) {
      return AppTheme.dividerColorIn(AppTheme.elevation.level1.divider, this.colors());
    }
    return this.colors().transparent;
  }

  /** 焦点环（#92）：聚焦时内侧 1vp primary 描边，失焦回落到变体自身的描边。 */
  private frameBorderWidth(): number {
    return focusRingWidth(this.focused && this.interactive(), this.baseBorderWidth());
  }

  private frameBorderColor(): string {
    return focusRingColor(this.focused && this.interactive(), this.colors(), this.baseBorderColor());
  }

  private interactive(): boolean {
    return this.isEnabled && !this.loading;
  }

  /** 最小热区 48（size.touch.min）：宽度下界；fullWidth 时该维仍是 100%（跟随父级）。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /**
   * elevated 的交互态阴影（官方 elevated-styles.css 五档：rest 1 / hover 2 / focus 1 / pressed 1 / disabled 0）。
   * 颜色取 `AppTheme.elevation.levelN.color` —— 即 `md-sys-color-shadow` 按官方 elevation-styles.css 的
   * `opacity: .3` 预乘后的值（见 docs/facts/md3-button-elevation-and-outline.md §1），不写裸色值。
   * 非 elevated 与 disabled 一律走 `level0`（radius 0 / offsetY 0 / 全透明色）这个「零阴影」档，不写裸 0。
   */
  private elevationShadow(): ShadowOptions {
    if (this.variant !== KitButtonVariant.Elevated || !this.isEnabled) {
      return AppTheme.levelShadow(AppTheme.elevation.level0);
    }
    const level = this.hovered && !this.pressed
      ? AppTheme.elevation.level2
      : AppTheme.elevation.level1;
    return AppTheme.levelShadow(level);
  }

  private pressIn(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
      curve: AppTheme.easing('standard')
    }, () => {
      this.pressed = true;
    });
  }

  private pressOut(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
      curve: AppTheme.easing('standardDecelerate')
    }, () => {
      this.pressed = false;
    });
  }

  /**
   * MD3 状态层：恒挂的 overlay，不进布局。
   *
   * 旧写法把状态层当 Stack 的第二个子节点：Stack 自己没有确定尺寸、尺寸取最大子节点，
   * 而那个子节点又用 100% 去解析父尺寸——父子互相决定，按压时按钮被撑大、把邻居挤开(#33)。
   * overlay 的内容按宿主盒子布局、不参与父级测量，按压只改透明度，按钮尺寸恒定。
   */
  /** 状态层档位（#92）：按压 > 键盘焦点 > hover（与 Menu 同优先级）。 */
  private layerRole(): KitStateRole {
    if (this.pressed) {
      return 'pressed';
    }
    return this.focused ? 'focus' : 'hover';
  }

  private layerActive(): boolean {
    return this.interactive() && (this.pressed || this.focused || this.hovered);
  }

  @Builder
  pressLayer() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(AppTheme.stateLayerColor(this.layerRole(), this.colors().onSurface))
      .opacity(AppTheme.stateLayerOpacity(this.layerRole(), this.layerActive()))
      .borderRadius(AppTheme.radius.full)
      .hitTestBehavior(HitTestMode.None)
  }

  /**
   * 键盘基线（#92）：Enter / Space / 数字键盘 Enter / DPAD 中键等同点击，走既有 onTap
   * （不改回调契约）；只在按下沿处理，消费后 stopPropagation，别让默认焦点遍历再走一遍。
   */
  private handleKey(event: KeyEvent): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (this.interactive()) {
        this.onTap();
      }
      event.stopPropagation();
      return true;
    }
    return false;
  }

  /** 读屏语义：可见标签 + 状态（禁用 / 加载中）；纯文本按钮也显式给名字，不靠子文本聚合。 */
  private a11yText(): string {
    if (!this.isEnabled) {
      return this.label + '，已禁用';
    }
    if (this.loading) {
      return this.label + '，加载中';
    }
    return this.label;
  }

  build() {
    Row({ space: AppTheme.spacing.sm }) {
      if (this.loading) {
        LoadingProgress()
          .width(AppTheme.spacing.lg)
          .height(AppTheme.spacing.lg)
          .color(this.foreground())
      }
      Text(this.label)
        .fontSize(AppTheme.typography.labelSmall.size)
        .lineHeight(AppTheme.typography.labelSmall.lineHeight)
        .fontWeight(AppTheme.typography.labelSmall.weight)
        .fontColor(this.foreground())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .justifyContent(FlexAlign.Center)
    .padding({
      left: AppTheme.spacing.xl,
      right: AppTheme.spacing.xl,
      top: AppTheme.spacing.md,
      bottom: AppTheme.spacing.md
    })
    .height(AppTheme.spacing.xxl + AppTheme.spacing.lg)
    .constraintSize({ minWidth: this.fullWidth ? '100%' : this.touchMin() })
    .borderRadius(AppTheme.radius.full)
    .backgroundColor(this.container())
    .border({ width: this.frameBorderWidth(), color: this.frameBorderColor() })
    .shadow(this.elevationShadow())
    .overlay(this.pressLayer())
    .scale(this.pressed && this.interactive() ? { x: 0.98, y: 0.98 } : { x: 1, y: 1 })
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
    .accessibilityText(this.a11yText())
    // 键盘基线（#92）：禁用 / 加载中不进焦点链；焦点变化回写 focused，焦点环与 focus 状态层才有得读。
    .focusable(this.interactive())
    .onFocus(() => {
      this.focused = true;
    })
    .onBlur(() => {
      this.focused = false;
    })
    .onKeyEvent((event: KeyEvent) => {
      return this.handleKey(event);
    })
    .onTouch((event: TouchEvent) => {
      if (!this.interactive()) {
        return;
      }
      if (event.type === TouchType.Down) {
        this.pressIn();
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressOut();
      }
    })
    .onClick(() => {
      if (this.interactive()) {
        this.onTap();
      }
    })
    /** 只有 elevated 需要 hover 档；其余变体无阴影，不去改状态免得白重建。 */
    .onHover((isHover: boolean) => {
      if (this.variant === KitButtonVariant.Elevated) {
        this.hovered = isHover;
      }
    })
  }
}
