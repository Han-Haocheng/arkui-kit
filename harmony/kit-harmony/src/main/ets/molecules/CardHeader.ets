/**
 * KitCardHeader —— 卡片头分子（鸿蒙包）：官方 Row / Column / Text 被动布局，零自绘。
 *
 * props 与 md3 的 KitCardHeader **同名同义**（title / subtitle / badgeCount / actionLabel / isEnabled / onAction）。
 * 表达渠道只有官方容器的布局参数与官方组件（Row / Column / Text / KitBadge / KitButton），
 * 不叠 overlay 状态层、不画焦点环（按压与键盘焦点交给官方件）。
 */
import { AppTheme } from '../theme/AppTheme';
import { KitBadge } from '../atoms/Badge';
import { KitButton, KitButtonVariant } from '../atoms/Button';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitCardHeader {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop badgeCount: number = 0;
  @Prop actionLabel: string = '';
  @Prop isEnabled: boolean = true;

  onAction: () => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  build() {
    Row({ space: AppTheme.spacing.sm }) {
      Column({ space: AppTheme.spacing.xs }) {
        KitText({ content: this.title, textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
        if (this.subtitle !== '') {
          KitText({ content: this.subtitle, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.badgeCount > 0) {
        KitBadge({ count: this.badgeCount })
      }
      if (this.actionLabel !== '') {
        KitButton({
          label: this.actionLabel,
          variant: KitButtonVariant.Text,
          isEnabled: this.isEnabled,
          onTap: () => {
            this.onAction();
          }
        })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg, top: 0, bottom: 0 })
  }
}
