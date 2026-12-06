/**
 * KitSpinner —— 圆形加载原子（鸿蒙包）：官方 LoadingProgress 承载，零自绘。
 *
 * props 与 md3 的 KitSpinner **同名同义**（spinnerSize / tone），枚举 KitSpinnerSize 也同名同值
 * （Small = 0 / Large = 1）。
 * 表达渠道只有官方属性：color / width / height（loading_progress.d.ts:123）。
 * 环径取 spacing：Small = lg(16)、Large = xxl(32)，与 md3 同名档位同一组 token。
 * 无状态层、无 overlay、无自绘：颜色取语义色 primary / onSurfaceVariant。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitTextTone } from './Text';

export enum KitSpinnerSize {
  Small = 0,
  Large = 1
}

@Component
export struct KitSpinner {
  @Prop spinnerSize: KitSpinnerSize = KitSpinnerSize.Small;
  @Prop tone: KitTextTone = KitTextTone.Primary;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private px(): number {
    return this.spinnerSize === KitSpinnerSize.Large ? AppTheme.spacing.xxl : AppTheme.spacing.lg;
  }

  private colorOf(): string {
    return this.tone === KitTextTone.OnSurfaceVariant ? this.colors().onSurfaceVariant : this.colors().primary;
  }

  build() {
    LoadingProgress()
      .width(this.px())
      .height(this.px())
      .color(this.colorOf())
      .accessibilityRole(AccessibilityRoleType.PROGRESS)
  }
}
