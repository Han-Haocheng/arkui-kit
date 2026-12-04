/**
 * KitTopBar —— MD3 顶栏：返回 + 标题 + 动作位（@BuilderParam）。
 *
 * 四态：normal / elevated（滚动后抬升，加 level2 阴影）/ disabled（返回禁用）/ busy（动作位骨架）。
 * 约定：高度、字号、颜色、阴影全部取自 AppTheme。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';

@Component
export struct KitTopBar {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @Prop backEnabled: boolean = true;
  @Prop elevated: boolean = false;
  @Prop busy: boolean = false;

  onBack: () => void = () => {};
  @BuilderParam actions: () => void = this.emptyActions;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  @Builder
  emptyActions() {
  }

  /** #49：elevated 时用该档分割线表达层级（md3 divider.width=0 不画），阴影同档由 theme 给。 */
  private barBorderWidth(): number {
    return this.elevated ? AppTheme.levelDividerWidth(AppTheme.elevation.level2) : 0;
  }

  private barBorderColor(): string {
    return this.elevated
      ? AppTheme.dividerColorIn(AppTheme.elevation.level2.divider, this.colors())
      : this.colors().transparent;
  }

  private barShadow(): ShadowOptions {
    if (this.elevated) {
      return AppTheme.levelShadow(AppTheme.elevation.level2);
    }
    return {
      radius: AppTheme.elevation.level1.radius,
      color: this.colors().transparent,
      offsetY: AppTheme.elevation.level1.offsetY
    };
  }

  /** 最小热区 48（size.touch.min）：返回键原声明是 37×44，按 48 兜住热区（不改视觉字号/颜色）。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 读屏语义：返回键 + 不可用状态。 */
  private a11yText(): string {
    return this.backEnabled ? '返回' : '返回，已不可用';
  }

  build() {
    Column() {
      Row({ space: AppTheme.spacing.md }) {
        if (this.showBack) {
          Text('←')
            .fontSize(AppTheme.typography.titleLarge.size)
            .lineHeight(AppTheme.typography.titleLarge.lineHeight)
            .fontColor(this.backEnabled ? this.colors().onSurface : this.colors().onSurfaceVariant)
            .opacity(this.backEnabled ? 1 : AppTheme.state.disabledContent)
            .padding({
              left: AppTheme.spacing.md,
              right: AppTheme.spacing.md,
              top: AppTheme.spacing.sm,
              bottom: AppTheme.spacing.sm
            })
            .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
            .textAlign(TextAlign.Center)
            .align(Alignment.Center)
            .accessibilityText(this.a11yText())
            .onClick(() => {
              if (this.backEnabled && !this.busy) {
                this.onBack();
              }
            })
        }
        Text(this.title)
          .fontSize(AppTheme.typography.titleLarge.size)
          .lineHeight(AppTheme.typography.titleLarge.lineHeight)
          .fontWeight(AppTheme.typography.titleMedium.weight)
          .fontColor(this.colors().onSurface)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        if (this.busy) {
          LoadingProgress()
            .width(AppTheme.spacing.lg)
            .height(AppTheme.spacing.lg)
            .color(this.colors().primary)
        } else {
          this.actions()
        }
      }
      .width('100%')
      .height(AppTheme.spacing.xxl + AppTheme.spacing.xl)
      .alignItems(VerticalAlign.Center)
      .padding({ left: AppTheme.spacing.xs, right: AppTheme.spacing.lg })
      .backgroundColor(this.colors().surface)
      .border({ width: this.barBorderWidth(), color: this.barBorderColor() })
      .shadow(this.barShadow())
    }
    .width('100%')
  }
}
