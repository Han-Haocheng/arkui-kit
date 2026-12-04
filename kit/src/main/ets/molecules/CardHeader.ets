/**
 * KitCardHeader —— 卡片头分子：标题（+ 副标题）+ Badge + 可选尾部动作。
 *
 * 四态：normal / withBadge / withAction / disabled（动作禁用）。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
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

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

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
    .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg })
  }
}
