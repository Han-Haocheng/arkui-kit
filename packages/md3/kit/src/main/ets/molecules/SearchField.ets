/**
 * KitSearchField —— 搜索分子：Icon + TextInput + 清除按钮。
 *
 * 四态：normal / focused（TextInput 原生光标）/ filled（有值显示清除）/ disabled。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';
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
  /** 输入框键盘焦点（#92）：胶囊容器画一圈可见的聚焦描边。 */
  @State inputFocused: boolean = false;
  /** 清除键键盘焦点（#92）：焦点环画在清除键自身上。 */
  @State clearFocused: boolean = false;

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

  /** 键盘基线（#92）：清除键的 Enter / Space / DPAD 中键等同点击，走既有 onClear。 */
  private handleClearKey(event: KeyEvent): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (this.isEnabled) {
        this.onClear();
      }
      event.stopPropagation();
      return true;
    }
    return false;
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
        // 键盘基线（#92）：TextInput 原生可获焦，显式声明禁用态不可获焦；输入 / 光标键位走平台原生。
        .focusable(this.isEnabled)
        .onFocus(() => {
          this.inputFocused = true;
        })
        .onBlur(() => {
          this.inputFocused = false;
        })
        .onChange((next: string) => {
          this.onChange(next);
        })
        .onSubmit(() => {
          this.onSubmit();
        })
      if (this.value !== '') {
        Row() {
          KitIcon({ symbol: $r('sys.symbol.xmark'), iconSize: AppTheme.spacing.md, tone: KitTextTone.OnSurfaceVariant })
        }
        .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
        .justifyContent(FlexAlign.Center)
        .accessibilityText('清除')
        // 键盘基线（#92）：清除键是可点元素，补焦点链与 Enter / Space 触发。
        .focusable(this.isEnabled)
        .onFocus(() => {
          this.clearFocused = true;
        })
        .onBlur(() => {
          this.clearFocused = false;
        })
        .onKeyEvent((event: KeyEvent) => {
          return this.handleClearKey(event);
        })
        // 焦点环（#92）：内侧 1vp primary 描边（圆形，与清除键的胶囊热区一致）。
        .border({
          width: focusRingWidth(this.clearFocused && this.isEnabled, 0),
          color: focusRingColor(this.clearFocused && this.isEnabled, this.colors(), this.colors().transparent)
        })
        .borderRadius(AppTheme.radius.full)
        .onClick(() => {
          this.onClear();
        })
      }
    }
    .width('100%')
    .height(AppTheme.spacing.xxl + AppTheme.spacing.lg)
    .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg })
    .backgroundColor(this.colors().surfaceContainerHigh)
    // 焦点环（#92）：输入框聚焦时整个胶囊画内侧 1vp primary 描边（失焦宽度 0）。
    .border({
      width: focusRingWidth(this.inputFocused && this.isEnabled, 0),
      color: focusRingColor(this.inputFocused && this.isEnabled, this.colors(), this.colors().transparent)
    })
    .borderRadius(AppTheme.radius.full)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
  }
}
