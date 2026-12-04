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

@Component
export struct KitCheckbox {
  @Prop checked: boolean = false;
  /** MD3 三态中间态：为 true 时压过 checked 的勾，改画横杠。 */
  @Prop indeterminate: boolean = false;
  /** 可见标签（ResourceStr，兼容 $r 文案资源）；空串不占位、不参与布局。 */
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressed: boolean = false;
  @State hovered: boolean = false;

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

  /** 叠哪一档：按压 > hover（#48 起叠法由 theme 由 theme 分发）。 */
  private layerRole(): KitStateRole {
    return this.pressed ? 'pressed' : 'hover';
  }

  private layerColor(): string {
    return AppTheme.stateLayerColor(this.layerRole(), this.colors().onSurface);
  }

  private layerOpacity(): number {
    if (!this.interactive()) {
      return 0;
    }
    return this.pressed
      ? AppTheme.stateLayerOpacity('pressed', true)
      : AppTheme.stateLayerOpacity('hover', this.hovered);
  }

  private boxFill(): string {
    return this.marked() ? this.colors().primary : this.colors().transparent;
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
          .hitTestBehavior(HitTestMode.None)

        Stack({ alignContent: Alignment.Center }) {
          if (this.indeterminate) {
            Row()
              .width(AppTheme.spacing.sm)
              .height(this.strokeWidth())
              .backgroundColor(this.colors().onPrimary)
              .borderRadius(AppTheme.radius.full)
          } else if (this.checked) {
            Text('✓')
              .fontSize(AppTheme.typography.labelSmall.size)
              .lineHeight(AppTheme.typography.labelSmall.lineHeight)
              .fontColor(this.colors().onPrimary)
          }
        }
        .width(this.boxSize())
        .height(this.boxSize())
        .backgroundColor(this.boxFill())
        .borderRadius(AppTheme.radius.xs)
        .border({
          width: this.strokeWidth(),
          color: this.marked() ? this.colors().primary : this.colors().outline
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
