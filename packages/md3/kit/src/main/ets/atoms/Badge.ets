/**
 * KitBadge —— 徽标原子：圆点（未读数提示）或数字计数。
 *
 * 四态：hidden（0 且非 dot）/ dot / count / overflow（> maxCount 显示 “99+”）。
 *
 * 角色配对（#59）：count 是 LabelSmall 正文，底改 errorContainer、字走 onErrorContainer。
 * 原实现是 error 底 + 硬绑 KitTextTone.OnPrimary 字（白色，与 onError 同值），量得 4.04 / 4.26 < 4.5，
 * 且语义上正文就不该用 onPrimary；改后 13.25 / 7.25。
 * dot 是非文本图形（1.4.11，3.0 门槛），保留官方 error —— errorContainer 落在 surface 上只有
 * 1.2 左右，圆点会看不见。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from './Text';

export enum KitBadgeTone {
  Error = 0,
  Primary = 1
}

@Component
export struct KitBadge {
  @Prop count: number = 0;
  @Prop maxCount: number = 99;
  @Prop dot: boolean = false;
  @Prop tone: KitBadgeTone = KitBadgeTone.Error;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 计数胶囊的底：错误调取 errorContainer（#59；官方 error 底 + onError 字 4.04/4.26 不达 AA）。 */
  private containerColor(): string {
    return this.tone === KitBadgeTone.Primary ? this.colors().primary : this.colors().errorContainer;
  }

  /** 圆点是非文本图形（1.4.11，3.0）：保留官方 error，四槽 4.04~4.93 全过。 */
  private dotColor(): string {
    return this.tone === KitBadgeTone.Primary ? this.colors().primary : this.colors().error;
  }

  /** 计数文本的 tone：与容器底成对（primary/onPrimary、errorContainer/onErrorContainer）。 */
  private labelTone(): KitTextTone {
    return this.tone === KitBadgeTone.Primary ? KitTextTone.OnPrimary : KitTextTone.OnErrorContainer;
  }

  private text(): string {
    return this.count > this.maxCount ? String(this.maxCount) + '+' : String(this.count);
  }

  /**
   * 出现 / 消失过渡（#109，spec §5.1「Badge 出现/消失」= 短过渡 short4）：
   * 与 KitSnackbar 同口径用组件级 TransitionEffect 承载；每次构建现取，`motionPolicy()` 的
   * 「减少动效」才降得下来（写成模块级常量会把降级判定冻在首次加载）。
   */
  private appearTransition(): TransitionEffect {
    return TransitionEffect.OPACITY.animation({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
      curve: AppTheme.easing('standardDecelerate')
    });
  }

  build() {
    if (this.dot) {
      Circle()
        .width(AppTheme.spacing.sm)
        .height(AppTheme.spacing.sm)
        .fill(this.dotColor())
        .transition(this.appearTransition())
    } else if (this.count > 0) {
      Row() {
        KitText({ content: this.text(), textScale: KitTextScale.LabelSmall, tone: this.labelTone() })
      }
      .constraintSize({ minWidth: AppTheme.spacing.lg })
      .padding({ left: AppTheme.spacing.xs, right: AppTheme.spacing.xs, top: 0, bottom: 0 })
      .height(AppTheme.spacing.lg)
      .justifyContent(FlexAlign.Center)
      .borderRadius(AppTheme.radius.full)
      .backgroundColor(this.containerColor())
      .transition(this.appearTransition())
    }
  }
}
