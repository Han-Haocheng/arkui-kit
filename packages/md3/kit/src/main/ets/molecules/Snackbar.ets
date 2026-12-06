/**
 * KitSnackbar —— MD3 轻提示（底部、inverseSurface 底 + inverseOnSurface 字、可选动作按钮、按时长自动消失）。
 *
 * 四态：hidden（show=false）/ shown（常驻或计时中）/ pressing（动作按钮按下态）/ disabled（无可用动作时）。
 * 受控口径（H3：组件不持跨页状态）：`show` 用 @Prop 单向受控而不是 @Link —— 组件只上报 onHide /
 * onAction，由调用方回写 show；组件不间接持有页面级可见性，跨页也不会残留。
 * 为什么不走系统 Toast：Toast 的时长、动作按钮、底部安全区内缩都不可控，出不了 M3 的动作按钮形态。
 * 约定：颜色、圆角、字号、间距、阴影、动效全部取自 AppTheme，本文件无字面色值 / 裸 opacity / 像素字面量。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';

@Component
export struct KitSnackbar {
  /** 可见性（受控）。@Watch 同步计时器：show 变 true 起计时，变 false 立即清计时器。 */
  @Prop @Watch('syncTimer') show: boolean = false;
  @Prop message: ResourceStr = '';
  /** 动作按钮文案；空串不出动作按钮（不渲染假按钮）。 */
  @Prop actionLabel: string = '';
  /** 自动消失时长（毫秒）；<= 0 表示常驻，由调用方显式关。 */
  @Prop duration: number = 4000;

  onAction: () => void = () => {};
  /** 计时到点回调：只上报「该关了」，show 由调用方回写。 */
  onHide: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 动作按钮的键盘焦点（#92）：焦点环读它；容器本身不进焦点链。 */
  @State actionFocused: boolean = false;
  private timerId: number = -1;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 最小热区 48（size.touch.min），也是条高下限。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  aboutToAppear(): void {
    if (this.show) {
      this.arm();
    }
  }

  aboutToDisappear(): void {
    this.disarm();
  }

  private syncTimer(): void {
    if (this.show) {
      this.arm();
    } else {
      this.disarm();
    }
  }

  private arm(): void {
    this.disarm();
    if (this.duration <= 0) {
      return;
    }
    this.timerId = setTimeout(() => {
      this.timerId = -1;
      this.onHide();
    }, this.duration);
  }

  private disarm(): void {
    if (this.timerId >= 0) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }
  }

  /** 键盘基线（#92）：动作按钮的 Enter / Space / DPAD 中键等同点击，走既有 onAction。 */
  private handleActionKey(event: KeyEvent): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      this.onAction();
      event.stopPropagation();
      return true;
    }
    return false;
  }

  build() {
    // 底部贴边：本组件自带 Bottom 对齐的 Stack，宿主把它放进页面根 Stack 的最后一个子节点即可。
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.show) {
        Row({ space: AppTheme.spacing.sm }) {
          Text(this.message)
            .fontSize(AppTheme.typography.bodyMedium.size)
            .lineHeight(AppTheme.typography.bodyMedium.lineHeight)
            .fontColor(this.colors().inverseOnSurface)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (this.actionLabel !== '') {
            Row() {
              Text(this.actionLabel)
                .fontSize(AppTheme.typography.labelLarge.size)
                .lineHeight(AppTheme.typography.labelLarge.lineHeight)
                .fontWeight(AppTheme.typography.labelLarge.weight)
                .fontColor(this.colors().inversePrimary)
                .maxLines(1)
            }
            .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
            .padding({ left: AppTheme.spacing.md, right: AppTheme.spacing.md, top: 0, bottom: 0 })
            .justifyContent(FlexAlign.Center)
            .borderRadius(AppTheme.radius.full)
            .accessibilityText(this.actionLabel)
            // 键盘基线（#92）：动作按钮补焦点链（容器 Snackbar 自己不抢焦点）。
            .focusable(true)
            .onFocus(() => {
              this.actionFocused = true;
            })
            .onBlur(() => {
              this.actionFocused = false;
            })
            .onKeyEvent((event: KeyEvent) => {
              return this.handleActionKey(event);
            })
            // 焦点环（#92）：内侧 1vp primary 描边（胶囊）；未聚焦宽度 0，不占位。
            .border({
              width: focusRingWidth(this.actionFocused, 0),
              color: focusRingColor(this.actionFocused, this.colors(), this.colors().transparent)
            })
            .onClick(() => {
              this.onAction();
            })
          }
        }
        .width('100%')
        .constraintSize({ minHeight: this.touchMin() })
        .alignItems(VerticalAlign.Center)
        .padding({
          left: AppTheme.spacing.lg,
          right: AppTheme.spacing.sm,
          top: AppTheme.spacing.xs,
          bottom: AppTheme.spacing.xs
        })
        .backgroundColor(this.colors().inverseSurface)
        .borderRadius(AppTheme.radius.xs)
        // #49：层级 = 阴影（md3）/ 1vp 分割线（无阴影风格；md3 divider.width=0 不画）
        .border({
          width: AppTheme.levelDividerWidth(AppTheme.elevation.level2),
          color: AppTheme.dividerColorIn(AppTheme.elevation.level2.divider, this.colors())
        })
        .shadow(AppTheme.levelShadow(AppTheme.elevation.level2))
        .margin({
          left: AppTheme.spacing.lg,
          right: AppTheme.spacing.lg,
          bottom: AppTheme.spacing.lg
        })
        .transition(TransitionEffect.OPACITY
          .animation({
            duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
            curve: AppTheme.easing('standardDecelerate')
          })
          .combine(TransitionEffect.translate({ y: AppTheme.spacing.sm })))
      }
    }
    .width('100%')
    .hitTestBehavior(this.show ? HitTestMode.Default : HitTestMode.None)
  }
}
