/**
 * KitBadge —— 徽标原子：圆点（未读数提示）或数字计数。
 *
 * 四态：hidden（0 且非 dot）/ dot / count / overflow（> maxCount 显示 “99+”）。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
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

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private bg(): string {
    return this.tone === KitBadgeTone.Primary ? this.colors().primary : this.colors().error;
  }

  private text(): string {
    return this.count > this.maxCount ? String(this.maxCount) + '+' : String(this.count);
  }

  build() {
    if (this.dot) {
      Circle()
        .width(AppTheme.spacing.sm)
        .height(AppTheme.spacing.sm)
        .fill(this.bg())
    } else if (this.count > 0) {
      Row() {
        KitText({ content: this.text(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnPrimary })
      }
      .constraintSize({ minWidth: AppTheme.spacing.lg })
      .padding({ left: AppTheme.spacing.xs, right: AppTheme.spacing.xs, top: 0, bottom: 0 })
      .height(AppTheme.spacing.lg)
      .justifyContent(FlexAlign.Center)
      .borderRadius(AppTheme.radius.full)
      .backgroundColor(this.bg())
    }
  }
}
