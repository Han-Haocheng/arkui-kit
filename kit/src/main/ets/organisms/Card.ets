/**
 * KitCard —— MD3 卡片（filled / elevated / outlined），内容用 @BuilderParam 注入。
 *
 * 四态：normal / pressed（点击反馈，时长取 motion.duration.short4）/ disabled / selected。
 * 约定：颜色、圆角、阴影全部取自 AppTheme。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { MaterialRole } from '../theme/AppMaterial';

export enum KitCardVariant {
  Filled = 0,
  Elevated = 1,
  Outlined = 2
}

@Component
export struct KitCard {
  @Prop variant: KitCardVariant = KitCardVariant.Filled;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;
  /** 保留仅为 API 兼容：正文组件材质不生效（系统仅支持标题栏 / Tabs barFloatingStyle / 弹窗 / Slider·Toggle·Select），取值不影响外观。 */
  @Prop material: MaterialRole = MaterialRole.Regular;
  @BuilderParam content: () => void = this.emptyContent;

  onTap: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }
  @State pressed: boolean = false;

  @Builder
  emptyContent() {
  }

  private container(): string {
    if (this.selected) {
      return this.colors().secondaryContainer;
    }
    if (this.variant === KitCardVariant.Outlined) {
      return this.colors().transparent;
    }
    return this.colors().surfaceContainer;
  }

  private pressIn(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
      curve: AppTheme.motion.easing.standard
    }, () => {
      this.pressed = true;
    });
  }

  private pressOut(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
      curve: AppTheme.motion.easing.standardDecelerate
    }, () => {
      this.pressed = false;
    });
  }

  /**
   * MD3 状态层：恒挂的 overlay，不进布局。
   *
   * 原来按下只有 `scale(0.99)`（纯绘制缩放），缺状态层（#37）。overlay 的内容按宿主盒子布局、
   * 不参与父级测量，按压只改透明度，卡片尺寸恒定（#33 的教训：不写成进布局的叠层子节点）。
   * 圆角与宿主一致（`.borderRadius(AppTheme.radius.lg)`），颜色与透明度全取 token。
   */
  @Builder
  pressLayer() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(this.colors().onSurface)
      .opacity(this.pressed && this.isEnabled ? AppTheme.state.pressed : 0)
      .borderRadius(AppTheme.radius.lg)
      .hitTestBehavior(HitTestMode.None)
  }

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(AppTheme.spacing.lg)
    .borderRadius(AppTheme.radius.lg)
    .backgroundColor(this.container())
    .border(this.variant === KitCardVariant.Outlined
      ? { width: 1, color: this.colors().outlineVariant }
      : { width: 0, color: this.colors().transparent })
    .shadow(this.variant === KitCardVariant.Elevated
      ? {
        radius: AppTheme.elevation.level2.radius,
        color: AppTheme.elevation.level2.color,
        offsetY: AppTheme.elevation.level2.offsetY
      }
      : {
        radius: AppTheme.elevation.level1.radius,
        color: this.colors().transparent,
        offsetY: AppTheme.elevation.level1.offsetY
      })
    .overlay(this.pressLayer())
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
    .scale(this.pressed ? { x: 0.99, y: 0.99 } : { x: 1, y: 1 })
    .onTouch((event: TouchEvent) => {
      if (!this.isEnabled) {
        return;
      }
      if (event.type === TouchType.Down) {
        this.pressIn();
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressOut();
      }
    })
    .onClick(() => {
      if (this.isEnabled) {
        this.onTap();
      }
    })
  }
}
