/**
 * KitRadio —— 单选原子（MD3 Radio，受控）。
 *
 * 为什么不做 KitRadioGroup：spec §4.0 H3 规定组件不持有跨页状态，而分组状态本身就是「一组共享的选中值」；
 * 本仓既定口径是受控选中值（§4.14 Segmented 的 selectedKey 同款）。调用方把同一个 selectedValue 传给组内
 * 每个 KitRadio 即成组，且不新增第五个 struct（facts-report 的「一个组件文件一个 export struct」读法不变）。
 * 若以后需要组语义（方向键在组内轮转），再单独加 KitRadioGroup，届时组只做事件转发、仍不持状态。
 *
 * 四态：unselected / selected / hover / pressed（状态层叠 onSurface@state.*）/ disabled。
 * 热区 ≥ size.touch.min（48vp）：圆点 20 是视觉尺寸，晕圈把热区撑到 48。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitRadio {
  /** 本项标识；与 selectedValue 相等即选中。 */
  @Prop value: string = '';
  /** 组内当前选中值（受控）。 */
  @Prop selectedValue: string = '';
  /** 可见标签（ResourceStr，兼容 $r 文案资源）；空串不占位、不参与布局。 */
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  /** 事件只上报被点中的 value，回写由调用方完成。 */
  onChange: (v: string) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressed: boolean = false;
  @State hovered: boolean = false;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 外圈 20（16+4）；内点 = 外圈一半（10），按几何关系取，不写死 10。 */
  private outerSize(): number {
    return AppTheme.spacing.lg + AppTheme.spacing.xs;
  }

  private dotSize(): number {
    return this.outerSize() / 2;
  }

  private strokeWidth(): number {
    return AppTheme.spacing.xs / 2;
  }

  /** 最小热区 48（size.touch.min）。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private interactive(): boolean {
    return !this.disabled;
  }

  private selected(): boolean {
    return this.value === this.selectedValue;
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

  /** 读屏语义：可见标签 + 单选状态；标签是 ResourceStr 时取字符串形态（$r 资源标签由系统聚合兜底）。 */
  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : '';
    const state: string = this.selected() ? '已选中' : '未选中';
    let text: string = name !== '' ? name + '，' + state : state;
    if (this.disabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  build() {
    Row({ space: AppTheme.spacing.sm }) {
      Stack({ alignContent: Alignment.Center }) {
        Circle()
          .width(this.touchMin())
          .height(this.touchMin())
          .fill(this.layerColor())
          .opacity(this.layerOpacity())
          .hitTestBehavior(HitTestMode.None)

        Circle()
          .width(this.outerSize())
          .height(this.outerSize())
          .fill(this.colors().transparent)
          .stroke(this.selected() ? this.colors().primary : this.colors().outline)
          .strokeWidth(this.strokeWidth())

        if (this.selected()) {
          Circle()
            .width(this.dotSize())
            .height(this.dotSize())
            .fill(this.colors().primary)
        }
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
        this.onChange(this.value);
      }
    })
  }
}
