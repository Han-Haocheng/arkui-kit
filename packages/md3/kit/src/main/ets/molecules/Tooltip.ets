/**
 * KitTooltip —— MD3 plain tooltip 分子（悬停 / 长按触发，贴锚点上方或下方）。
 *
 * 状态：hidden / shown（悬停常驻、长按松手即收，硬性上限由 duration 兜底）/ disabled。
 * 触发口径：桌面端 onHover 进即显、出即收；触摸端长按 holdDuration 后显，松手即收，不抢 onClick。
 * 定位口径（H4：不给任意像素入参）：placement 只两档 Above / Below，由调用方按「不与屏幕边缘打架」选；
 * 组件自己不做碰撞检测、不做跟手位移。
 * 文案走 ResourceStr；不自带动画库（只用 TransitionEffect + motion token 的淡入淡出）。
 * 约定：颜色、圆角、字号、间距全部取自 AppTheme，本文件无字面色值 / 裸 opacity / 像素字面量。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

/** tooltip 相对锚点的位置。只有两档，不做四象限（H4：不提供任意像素定位）。 */
export enum KitTooltipPosition {
  Above = 0,
  Below = 1
}

@Component
export struct KitTooltip {
  @Prop text: ResourceStr = '';
  /** 相对锚点的位置：prop 名用 placement，避开 CustomComponent 的 position 属性（同名会编译失败）。 */
  @Prop placement: KitTooltipPosition = KitTooltipPosition.Above;
  /** 显示后自动收起（毫秒）；<= 0 表示只要悬停 / 按住就一直在。 */
  @Prop duration: number = 1500;
  /** 触摸端长按判定时长（毫秒）。 */
  @Prop holdDuration: number = 500;
  @Prop isEnabled: boolean = true;
  /** 锚点内容：调用方用尾随 / 显式 @Builder 传入（本组件不自绘触发控件）。 */
  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State visible: boolean = false;
  private timerId: number = -1;

  @Builder
  emptyContent() {
  }

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToDisappear(): void {
    this.disarm();
  }

  private arm(): void {
    this.disarm();
    if (this.duration <= 0) {
      return;
    }
    this.timerId = setTimeout(() => {
      this.timerId = -1;
      this.visible = false;
    }, this.duration);
  }

  private disarm(): void {
    if (this.timerId >= 0) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }
  }

  private peek(): void {
    if (!this.isEnabled) {
      return;
    }
    this.visible = true;
    this.arm();
  }

  private hide(): void {
    this.disarm();
    this.visible = false;
  }

  /** 气泡只收颜色 / 阴影等取值参数：@Builder 内不调 this.colors()（真机踩坑，见 README §8 补充）。 */
  @Builder
  bubble(bg: string, fg: string, shadowRadius: number, shadowColor: string, shadowOffsetY: number, radius: number,
    borderWidth: number, borderColor: string) {
    Text(this.text)
      .fontSize(AppTheme.typography.bodySmall.size)
      .lineHeight(AppTheme.typography.bodySmall.lineHeight)
      .fontColor(fg)
      .maxLines(4)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .padding({
        left: AppTheme.spacing.sm,
        right: AppTheme.spacing.sm,
        top: AppTheme.spacing.xs,
        bottom: AppTheme.spacing.xs
      })
      .backgroundColor(bg)
      .borderRadius(radius)
      // #49：无阴影风格用 1vp 分割线表达层级（md3 divider.width=0 不画）
      .border({ width: borderWidth, color: borderColor })
      .shadow({ radius: shadowRadius, color: shadowColor, offsetY: shadowOffsetY })
  }

  build() {
    Column({ space: AppTheme.spacing.xs }) {
      if (this.visible && this.placement === KitTooltipPosition.Above) {
        this.bubble(
          this.colors().inverseSurface,
          this.colors().inverseOnSurface,
          AppTheme.elevation.level2.radius,
          AppTheme.elevation.level2.color,
          AppTheme.elevation.level2.offsetY,
          AppTheme.radius.xs,
          AppTheme.levelDividerWidth(AppTheme.elevation.level2),
          AppTheme.dividerColorIn(AppTheme.elevation.level2.divider, this.colors())
        )
      }
      Row() {
        this.content()
      }
      .onHover((isHover: boolean) => {
        if (isHover) {
          this.peek();
        } else {
          this.hide();
        }
      })
      .gesture(
        LongPressGesture({ repeat: false, duration: this.holdDuration })
          .onAction(() => {
            this.peek();
          })
          .onActionEnd(() => {
            this.hide();
          })
      )
      if (this.visible && this.placement === KitTooltipPosition.Below) {
        this.bubble(
          this.colors().inverseSurface,
          this.colors().inverseOnSurface,
          AppTheme.elevation.level2.radius,
          AppTheme.elevation.level2.color,
          AppTheme.elevation.level2.offsetY,
          AppTheme.radius.xs,
          AppTheme.levelDividerWidth(AppTheme.elevation.level2),
          AppTheme.dividerColorIn(AppTheme.elevation.level2.divider, this.colors())
        )
      }
    }
    .alignItems(HorizontalAlign.Center)
  }
}
