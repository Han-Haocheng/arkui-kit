/**
 * KitButton —— MD3 按钮（filled / tonal / outlined / text）。
 *
 * 四态：normal / pressed（状态层叠加 + 按压缩放，时长取 motion.duration.short2）/ disabled / loading。
 * 约定：颜色、圆角、字号、间距、动效全部取自 AppTheme，本文件不写字面量颜色/圆角/字号。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';

/** 视觉变体。数值枚举是为了让清单/快照稳定，不要改成字符串。 */
export enum KitButtonVariant {
  Filled = 0,
  Tonal = 1,
  Outlined = 2,
  Text = 3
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
  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }
  @State pressed: boolean = false;

  private container(): string {
    if (this.variant === KitButtonVariant.Filled) {
      return this.colors().primary;
    }
    if (this.variant === KitButtonVariant.Tonal) {
      return this.colors().secondaryContainer;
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

  private showBorder(): boolean {
    return this.variant === KitButtonVariant.Outlined;
  }

  private interactive(): boolean {
    return this.isEnabled && !this.loading;
  }

  private pressIn(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
      curve: AppTheme.motion.easing.standard
    }, () => {
      this.pressed = true;
    });
  }

  private pressOut(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
      curve: AppTheme.motion.easing.standardDecelerate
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
  @Builder
  pressLayer() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(this.colors().onSurface)
      .opacity(this.pressed && this.interactive() ? AppTheme.state.pressed : 0)
      .borderRadius(AppTheme.radius.full)
      .hitTestBehavior(HitTestMode.None)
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
    .constraintSize({ minWidth: this.fullWidth ? '100%' : 0 })
    .borderRadius(AppTheme.radius.full)
    .backgroundColor(this.container())
    .border(this.showBorder()
      ? { width: 1, color: this.colors().outline }
      : { width: 0, color: this.colors().transparent })
    .overlay(this.pressLayer())
    .scale(this.pressed && this.interactive() ? { x: 0.98, y: 0.98 } : { x: 1, y: 1 })
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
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
  }
}
