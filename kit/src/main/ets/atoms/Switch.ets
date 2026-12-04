/**
 * KitSwitch —— 开关原子（MD3 Switch，受控）。
 *
 * 四态：normal / hover / pressed / disabled。
 * 状态层语义（spec §2.8）：hover / pressed 一律「叠一层 onSurface@AppTheme.state.*」，不给整节点改 opacity；
 * 禁用态取 state.disabledContent（token），不是裸字面量。
 * 受控：只上报意图（onChange），checked 由调用方回写，组件不持有业务状态（spec §4.12）。
 * 热区：外层容器宽高都取 size.touch.min（48vp），轨道视觉尺寸 48×28 可小于热区（spec §4.0 可访问性①）。
 * 几何：全部由 spacing（4vp 栅格）组合而成，本文件无字面色值、无裸 opacity、无像素字面量。
 */
import { AppTheme, KitStateRole, Md3ColorScheme } from '../theme/AppTheme';

@Component
export struct KitSwitch {
  @Prop @Watch('syncThumb') checked: boolean = false;
  /** 读屏文案：选中取 onLabel、未选中取 offLabel（不渲染，spec §4.12 的 label 只用于读屏）。 */
  @Prop onLabel: string = '';
  @Prop offLabel: string = '';
  @Prop disabled: boolean = false;
  /** 事件只上报意图，回写由调用方完成。 */
  onChange: (v: boolean) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressed: boolean = false;
  @State hovered: boolean = false;
  /** 滑块位移量（vp）：checked 是 prop，父级改值时进不了 animateTo 闭包，故用本地镜像态承载过渡。 */
  @State thumbOffset: number = 0;

  aboutToAppear(): void {
    this.thumbOffset = this.checked ? this.travel() : 0;
  }

  /** checked 变化 → 按 motion.duration.short2 / easing.standard 过渡滑块位移（spec §5.1 的「Switch 滑块位移」档）。 */
  private syncThumb(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
      curve: AppTheme.easing('standard')
    }, () => {
      this.thumbOffset = this.checked ? this.travel() : 0;
    });
  }

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 轨道 48×28、滑块 20、内缩 4 —— 全部由 spacing 组合（32+16=48 / 32-4=28 / 16+4=20）。 */
  private trackWidth(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private trackHeight(): number {
    return AppTheme.spacing.xxl - AppTheme.spacing.xs;
  }

  private thumbSize(): number {
    return AppTheme.spacing.lg + AppTheme.spacing.xs;
  }

  private inset(): number {
    return AppTheme.spacing.xs;
  }

  /** 滑块可滑行程 = 轨道宽 - 滑块 - 两侧内缩（48-20-8=20）。 */
  private travel(): number {
    return this.trackWidth() - this.thumbSize() - this.inset() * 2;
  }

  /** 最小热区 48（size.touch.min）。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private interactive(): boolean {
    return !this.disabled;
  }

  /** 叠哪一档：按压 > hover（#48 起叠法由 theme 按 overlayMode 分发）。 */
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

  private trackColor(): string {
    return this.checked ? this.colors().primary : this.colors().surfaceContainerHighest;
  }

  private thumbColor(): string {
    return this.checked ? this.colors().onPrimary : this.colors().outline;
  }

  private labelText(): string {
    if (this.checked) {
      return this.onLabel !== '' ? this.onLabel : this.offLabel;
    }
    return this.offLabel !== '' ? this.offLabel : this.onLabel;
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

  build() {
    Row() {
      Stack({ alignContent: Alignment.Center }) {
        Row() {
          Circle()
            .width(this.thumbSize())
            .height(this.thumbSize())
            .fill(this.thumbColor())
            .translate({ x: this.thumbOffset })
        }
        .width(this.trackWidth())
        .height(this.trackHeight())
        .padding({ left: this.inset(), right: this.inset(), top: 0, bottom: 0 })
        .justifyContent(FlexAlign.Start)
        .backgroundColor(this.trackColor())
        .borderRadius(AppTheme.radius.full)

        // MD3 状态层：叠一层 onSurface@state.hover / state.pressed，避免整节点降透明度
        Column()
          .width(this.trackWidth())
          .height(this.trackHeight())
          .backgroundColor(this.layerColor())
          .opacity(this.layerOpacity())
          .borderRadius(AppTheme.radius.full)
          .hitTestBehavior(HitTestMode.None)
      }
      .width(this.trackWidth())
      .height(this.trackHeight())
    }
    .width(this.touchMin())
    .height(this.touchMin())
    .justifyContent(FlexAlign.Center)
    .opacity(this.disabled ? AppTheme.state.disabledContent : 1)
    .accessibilityText(this.labelText())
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
        this.onChange(!this.checked);
      }
    })
  }
}
