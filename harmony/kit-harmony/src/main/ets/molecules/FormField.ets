/**
 * KitFormField —— 表单项分子（鸿蒙包）：官方 TextInput 承载，零自绘。
 *
 * props 与 md3 的 KitFormField **同名同义**（label / value / placeholder / helper / error / isEnabled /
 * onChange）。label / helper / error 都是官方 Text 节点，不是自绘批注。
 *
 * 表达渠道只有官方属性：TextInput 的 fontColor / fontSize / placeholderColor / caretColor /
 * backgroundColor / borderRadius（text_input.d.ts:1274 / :1287 / :1070 / :1144）+ 通用 .border。
 * 错误态与 md3 同口径：error 非空时描边取 error 色并显示错误文案（错误红框优先于聚焦态）。
 *
 * 焦点环交官方：不监听 onFocus 自画内外描边，也不覆写 focusBox —— 系统默认焦点框负责聚焦可见性。
 * 无状态层、无 overlay、无自绘。
 *
 * 几何：输入框高 = spacing.xxl + spacing.lg(48)、左右内边距 = spacing.md、圆角 = radius.md；
 * 行间 = spacing.xs。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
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

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 错误态描边宽：0 表示不画（不占位），错误态取 strokeWidth。 */
  private fieldBorderWidth(): number {
    return this.error !== '' ? AppTheme.strokeWidth : 0;
  }

  private fieldBorderColor(): string {
    return this.error !== '' ? this.colors().error : this.colors().transparent;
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
        .height(this.touchMin())
        .padding({ left: AppTheme.spacing.md, right: AppTheme.spacing.md })
        .fontSize(AppTheme.typography.bodyMedium.size)
        .fontColor(this.colors().onSurface)
        .placeholderColor(this.colors().onSurfaceVariant)
        .caretColor(this.colors().primary)
        .backgroundColor(this.colors().surfaceContainerHigh)
        .borderRadius(AppTheme.radius.md)
        .border({ width: this.fieldBorderWidth(), color: this.fieldBorderColor() })
        .enabled(this.isEnabled)
        .accessibilityText(this.a11yText())
        .focusable(this.isEnabled)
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
