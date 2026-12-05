/**
 * KitButton —— 按钮原子（鸿蒙包）：官方 Button 承载，零自绘。
 *
 * props 与 md3 的 KitButton **同名同义**（label / variant / isEnabled / loading / fullWidth / onTap），
 * 枚举 KitButtonVariant 的成员与数值也同名（Filled=0 / Tonal=1 / Outlined=2 / Text=3 / Elevated=4）。
 *
 * 表达渠道只有官方样式属性：backgroundColor / fontColor（经子 Text 的 fontColor）/
 * borderWidth / borderColor / shadow；**不用 .overlay 状态层**（第 10 道门禁第二维亦禁），
 * 按压反馈交给官方 stateEffect，键盘焦点框交给系统（不画焦点环）。
 * 禁用态降透明度取 AppTheme.state.disabledContent（tokens state 段），本文件无字面色值 / 裸 opacity。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

/** 视觉变体。数值与 md3 的 KitButtonVariant 一致（契约对拍按名字+数值，不按实现）。 */
export enum KitButtonVariant {
  Filled = 0,
  Tonal = 1,
  Outlined = 2,
  Text = 3,
  /** 鸿蒙风格 elevation 段是零阴影（levelN.radius=0），故 elevated 用「该档分割线 1vp outlineVariant」表达层级。 */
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

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private interactive(): boolean {
    return this.isEnabled && !this.loading;
  }

  /** 最小热区 48（size.touch.min）：height 与 minWidth 下界同一个值。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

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
    if (!this.isEnabled) {
      return this.colors().onSurfaceVariant;
    }
    if (this.variant === KitButtonVariant.Filled) {
      return this.colors().onPrimary;
    }
    if (this.variant === KitButtonVariant.Tonal) {
      return this.colors().onSecondaryContainer;
    }
    return this.colors().primary;
  }

  /** outlined 画控件描边；elevated 用 elevation 段的 1vp 分割线表达层级；其余不描边。 */
  private baseBorderWidth(): number {
    if (this.variant === KitButtonVariant.Outlined || this.variant === KitButtonVariant.Elevated) {
      return AppTheme.strokeWidth;
    }
    return 0;
  }

  private baseBorderColor(): string {
    if (this.variant === KitButtonVariant.Outlined || this.variant === KitButtonVariant.Elevated) {
      return this.colors().outlineVariant;
    }
    return this.colors().transparent;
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
    Button({ type: ButtonType.Capsule, stateEffect: this.interactive() }) {
      Row({ space: AppTheme.spacing.sm }) {
        if (this.loading) {
          LoadingProgress()
            .width(AppTheme.spacing.lg)
            .height(AppTheme.spacing.lg)
            .color(this.foreground())
        }
        Text(this.label)
          .fontSize(AppTheme.typography.titleMedium.size)
          .lineHeight(AppTheme.typography.titleMedium.lineHeight)
          .fontWeight(AppTheme.typography.titleMedium.weight)
          .fontColor(this.foreground())
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .justifyContent(FlexAlign.Center)
    }
    .padding({ left: AppTheme.spacing.xl, right: AppTheme.spacing.xl })
    .height(this.touchMin())
    .constraintSize({ minWidth: this.fullWidth ? '100%' : this.touchMin() })
    .backgroundColor(this.container())
    .borderWidth(this.baseBorderWidth())
    .borderColor(this.baseBorderColor())
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
    .accessibilityText(this.a11yText())
    .enabled(this.interactive())
    .onClick(() => {
      if (this.interactive()) {
        this.onTap();
      }
    })
  }
}
