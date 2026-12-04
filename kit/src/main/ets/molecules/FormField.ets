/**
 * KitFormField —— 表单项分子：Label + 输入框 + 帮助/错误文案。
 *
 * 四态：normal / focused / error（error 非空时显示错误文案）/ disabled。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitFormField {
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop placeholder: string = '';
  @Prop helper: string = '';
  @Prop error: string = '';
  @Prop isEnabled: boolean = true;

  onChange: (value: string) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  build() {
    Column({ space: AppTheme.spacing.xs }) {
      if (this.label !== '') {
        KitText({ content: this.label, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
      }
      TextInput({ text: this.value, placeholder: this.placeholder })
        .width('100%')
        .height(AppTheme.spacing.xxl + AppTheme.spacing.lg)
        .padding({ left: AppTheme.spacing.md, right: AppTheme.spacing.md })
        .fontSize(AppTheme.typography.bodyMedium.size)
        .fontColor(this.colors().onSurface)
        .placeholderColor(this.colors().onSurfaceVariant)
        .caretColor(this.colors().primary)
        .backgroundColor(this.colors().surfaceContainerHigh)
        .borderRadius(AppTheme.radius.md)
        .border(this.error !== ''
          ? { width: AppTheme.strokeWidth, color: this.colors().error }
          : { width: 0, color: this.colors().transparent })
        .enabled(this.isEnabled)
        .onChange((next: string) => {
          this.onChange(next);
        })
      if (this.error !== '') {
        KitText({ content: this.error, textScale: KitTextScale.LabelSmall, tone: KitTextTone.Error })
      } else if (this.helper !== '') {
        KitText({ content: this.helper, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
