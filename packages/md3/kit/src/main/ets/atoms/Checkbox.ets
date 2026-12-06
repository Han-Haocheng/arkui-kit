/**
 * KitCheckbox —— 复选原子（MD3 Checkbox，受控）。
 *
 * 四种视觉：unchecked / checked / indeterminate（三态中间态）/ disabled。
 * 状态层语义（spec §2.8）：hover / pressed 在热区上叠一层 onSurface@AppTheme.state.*（圆形晕圈），
 * 不给整节点改 opacity；禁用态取 state.disabledContent。
 * 受控：onChange 只上报意图，checked / indeterminate 由调用方回写。
 * 热区 ≥ size.touch.min（48vp）：方框 20 是视觉尺寸，晕圈把热区撑到 48。
 * 几何：由 spacing 组合（16+4=20）；方框圆角取 radius.xs，与 MD3 的 2dp 圆角口径同档。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';

@Component
export struct KitCheckbox {
  @Prop @Watch('onMarkChange') checked: boolean = false;
  /** MD3 三态中间态：为 true 时压过 checked 的勾，改画横杠。 */
  @Prop @Watch('onMarkChange') indeterminate: boolean = false;
  /** 可见标签（ResourceStr，兼容 $r 文案资源）；空串不占位、不参与布局。 */
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressed: boolean = false;
  @State hovered: boolean = false;
  /** 键盘焦点（#92）：焦点环与 focus 状态层读它。 */
  @State focused: boolean = false;
  /**
   * 勾选标记的过渡进度（#109）：checked / indeterminate 是 @Prop（父级回写），改值发生在
   * animateTo 闭包之外；闭包里只剩 pressed 时标记就是直切。改用本地镜像态承载 —— 由 @Watch 在
   * 闭包内改 markProgress，驱动勾（系统符号 checkmark）的淡入 / 淡出。
   */
  @State markProgress: number = 0;

  aboutToAppear(): void {
    this.markProgress = this.marked() ? 1 : 0;
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 方框 20：MD3 官方 18dp 的最近 token 组合（16+4），偏差 2vp 登记在此，不写像素字面量。 */
  private boxSize(): number {
    return AppTheme.spacing.lg + AppTheme.spacing.xs;
  }

  /** 最小热区 48（size.touch.min）。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 描边宽 2vp 属控件固有几何（与 Button 的 1 同口径：描边宽不进 token）。 */
  private strokeWidth(): number {
    return AppTheme.spacing.xs / 2;
  }

  private interactive(): boolean {
    return !this.disabled;
  }

  private marked(): boolean {
    return this.checked || this.indeterminate;
  }

  /** 叠哪一档：按压 > 键盘焦点 > hover（#92 把焦点并入同一档，与 Menu 同优先级）。 */
  private layerRole(): KitStateRole {
    if (this.pressed) {
      return 'pressed';
    }
    return this.focused ? 'focus' : 'hover';
  }

  private layerColor(): string {
    return AppTheme.stateLayerColor(this.layerRole(), this.colors().onSurface);
  }

  private layerOpacity(): number {
    if (!this.interactive()) {
      return 0;
    }
    if (this.pressed) {
      return AppTheme.stateLayerOpacity('pressed', true);
    }
    if (this.focused) {
      return AppTheme.stateLayerOpacity('focus', true);
    }
    return AppTheme.stateLayerOpacity('hover', this.hovered);
  }

  private boxFill(): string {
    return this.marked() ? this.colors().primary : this.colors().transparent;
  }

  /** 勾选态过渡（#109）：闭包里改的是 markProgress（标记真正读的渲染属性），时长 / 曲线全取 token。 */
  private onMarkChange(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
      curve: AppTheme.easing('standard')
    }, () => {
      this.markProgress = this.marked() ? 1 : 0;
    });
  }

  /**
   * 按压状态层由晕圈 Circle 承担（spec §2.8），过渡交给该节点上的 `.animation()`（#109）：
   * 原来闭包里只有一个 pressed、动画对象是 getter，空转的 animateTo 已删除。
   */
  private pressIn(): void {
    this.pressed = true;
  }

  private pressOut(): void {
    this.pressed = false;
  }

  /** 键盘基线（#92）：Enter / Space / DPAD 中键等同点击，走既有 onChange（语义与触摸一致）。 */
  private handleKey(event: KeyEvent): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (this.interactive()) {
        this.onChange(this.indeterminate ? true : !this.checked);
      }
      event.stopPropagation();
      return true;
    }
    return false;
  }

  /** 读屏语义：可见标签 + 复选状态；标签是 ResourceStr 时取字符串形态（$r 资源标签由系统聚合兜底）。 */
  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : '';
    let state: string = this.indeterminate ? '部分选中' : (this.checked ? '已选中' : '未选中');
    let text: string = name !== '' ? name + '，' + state : state;
    if (this.disabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  build() {
    Row({ space: AppTheme.spacing.sm }) {
      Stack({ alignContent: Alignment.Center }) {
        // 状态层晕圈：叠一层 onSurface@state.*，不做整节点透明度
        Circle()
          .width(this.touchMin())
          .height(this.touchMin())
          .fill(this.layerColor())
          .opacity(this.layerOpacity())
          .animation({
            duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
            curve: AppTheme.easing('standard')
          })
          .hitTestBehavior(HitTestMode.None)

        Stack({ alignContent: Alignment.Center }) {
          // 勾选标记（#109）：两个标记节点恒挂、靠 markProgress 淡出 / 淡入。
          // `if` 增删节点没有前值可插值，只能直切；节点恒挂则尺寸不变（同一 Stack 居中叠放）。
          Row()
            .width(AppTheme.spacing.sm)
            .height(this.strokeWidth())
            .backgroundColor(this.colors().onPrimary)
            .borderRadius(AppTheme.radius.full)
            .opacity(this.indeterminate ? this.markProgress : 0)
          SymbolGlyph($r('sys.symbol.checkmark'))
            .fontSize(AppTheme.typography.labelSmall.size)
            .fontColor([this.colors().onPrimary])
            .opacity(this.checked && !this.indeterminate ? this.markProgress : 0)
        }
        .width(this.boxSize())
        .height(this.boxSize())
        .backgroundColor(this.boxFill())
        .borderRadius(AppTheme.radius.xs)
        .border({
          width: this.strokeWidth(),
          color: this.marked() ? this.colors().primary : this.colors().outline
        })
        .animation({
          duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
          curve: AppTheme.easing('standard')
        })
      }
      .width(this.touchMin())
      .height(this.touchMin())

      Text(this.label)
        .fontSize(AppTheme.typography.bodyMedium.size)
        .lineHeight(AppTheme.typography.bodyMedium.lineHeight)
        .fontColor(this.colors().onSurface)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .justifyContent(FlexAlign.Start)
    .opacity(this.disabled ? AppTheme.state.disabledContent : 1)
    .accessibilityText(this.a11yText())
    // 角色与状态语义（#128）：accessibilityRole / accessibilityChecked 都是**通用属性**（common.d.ts:22099 / 22260），
    // 读屏据此知道「这是复选框」并读出勾选态。三态无法表达：accessibilityChecked 只收 boolean（common.d.ts:22260），indeterminate 的部分选中仍由上句文案「部分选中」承载；文案仍走上面的 accessibilityText，角色不替换文案。
    .accessibilityRole(AccessibilityRoleType.CHECKBOX)
    .accessibilityChecked(this.checked)
    // 键盘基线（#92）：禁用不进焦点链；焦点变化回写 focused。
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
    // 焦点环（#92）：内侧 1vp primary 描边；未聚焦宽度 0，不占位、不改行高。
    .border({
      width: focusRingWidth(this.focused && this.interactive(), 0),
      color: focusRingColor(this.focused && this.interactive(), this.colors(), this.colors().transparent)
    })
    .onHover((isHover: boolean) => {
      if (this.interactive()) {
        this.hovered = isHover;
      }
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
        this.onChange(this.indeterminate ? true : !this.checked);
      }
    })
  }
}
