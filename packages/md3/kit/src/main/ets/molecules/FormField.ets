/**
 * KitFormField —— 表单项分子：Label + 输入框 + 帮助/错误文案。
 *
 * 四态：normal / focused / error（error 非空时显示错误文案）/ disabled。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';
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
  /** 键盘焦点（#92）：输入框原生光标之外补一圈可见的聚焦描边。 */
  @State focused: boolean = false;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 最小热区 48（size.touch.min）。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 读屏语义：标签优先，其次占位文案；错误态把错误文案一起播报。 */
  private a11yText(): string {
    let text: string = this.label !== '' ? this.label : this.placeholder;
    if (text === '') {
      text = '输入框';
    }
    if (this.error !== '') {
      text = text + '，错误：' + this.error;
    } else if (!this.isEnabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  build() {
    Column({ space: AppTheme.spacing.xs }) {
      if (this.label !== '') {
        KitText({ content: this.label, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
      }
      TextInput({ text: this.value, placeholder: this.placeholder })
        .width('100%')
        .constraintSize({ minWidth: this.touchMin() })
        .height(AppTheme.spacing.xxl + AppTheme.spacing.lg)
        .padding({ left: AppTheme.spacing.md, right: AppTheme.spacing.md })
        .fontSize(AppTheme.typography.bodyMedium.size)
        .fontColor(this.colors().onSurface)
        .placeholderColor(this.colors().onSurfaceVariant)
        .caretColor(this.colors().primary)
        .backgroundColor(this.colors().surfaceContainerHigh)
        .borderRadius(AppTheme.radius.md)
        // 焦点环（#92）：错误态优先（错误红框不能被焦点覆盖），否则聚焦时内侧 1vp primary 描边。
        .border({
          width: this.error !== '' ? AppTheme.strokeWidth : focusRingWidth(this.focused, 0),
          color: this.error !== ''
            ? this.colors().error
            : focusRingColor(this.focused, this.colors(), this.colors().transparent)
        })
        .enabled(this.isEnabled)
        .accessibilityText(this.a11yText())
        .focusable(this.isEnabled)
        // 键盘基线（#92）：TextInput 原生可获焦，这里显式声明禁用态不可获焦；键位（输入 / 光标）走平台原生，不另造回调。
        .onFocus(() => {
          this.focused = true;
        })
        .onBlur(() => {
          this.focused = false;
        })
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
