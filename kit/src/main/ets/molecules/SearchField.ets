/**
 * KitSearchField —— 搜索分子：Icon + TextInput + 清除按钮。
 *
 * 四态：normal / focused（TextInput 原生光标）/ filled（有值显示清除）/ disabled。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitIcon } from '../atoms/Icon';
import { KitTextTone } from '../atoms/Text';

@Component
export struct KitSearchField {
  @Prop placeholder: string = '搜索';
  @Prop value: string = '';
  @Prop isEnabled: boolean = true;

  onChange: (value: string) => void = () => {};
  onSubmit: () => void = () => {};
  onClear: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 最小热区 48（size.touch.min）。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 读屏语义：占位文案即搜索框名字；禁用态补播报。 */
  private a11yText(): string {
    let text: string = this.placeholder !== '' ? this.placeholder : '搜索框';
    if (!this.isEnabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  build() {
    Row({ space: AppTheme.spacing.sm }) {
      KitIcon({ glyph: '⌕', iconSize: AppTheme.spacing.lg, tone: KitTextTone.OnSurfaceVariant })
      TextInput({ text: this.value, placeholder: this.placeholder })
        .layoutWeight(1)
        // #69 / #72：输入框自身热区撑到 48vp（宽 + 高）；外层 48vp 胶囊高度、文本位置与配色一律不动（输入框背景透明，不新增视觉高度）。
        .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
        .fontSize(AppTheme.typography.bodyMedium.size)
        .fontColor(this.colors().onSurface)
        .placeholderColor(this.colors().onSurfaceVariant)
        .caretColor(this.colors().primary)
        .backgroundColor(this.colors().transparent)
        .enabled(this.isEnabled)
        .accessibilityText(this.a11yText())
        .onChange((next: string) => {
          this.onChange(next);
        })
        .onSubmit(() => {
          this.onSubmit();
        })
      if (this.value !== '') {
        Row() {
          KitIcon({ glyph: '✕', iconSize: AppTheme.spacing.md, tone: KitTextTone.OnSurfaceVariant })
        }
        .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
        .justifyContent(FlexAlign.Center)
        .accessibilityText('清除')
        .onClick(() => {
          this.onClear();
        })
      }
    }
    .width('100%')
    .height(AppTheme.spacing.xxl + AppTheme.spacing.lg)
    .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg })
    .backgroundColor(this.colors().surfaceContainerHigh)
    .borderRadius(AppTheme.radius.full)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
  }
}
