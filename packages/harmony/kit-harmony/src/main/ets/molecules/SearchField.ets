/**
 * KitSearchField —— 搜索分子（鸿蒙包）：官方 Search 组件承载，零自绘。
 *
 * props 与 md3 的 KitSearchField **同名同义**（placeholder / value / isEnabled / onChange / onSubmit / onClear）。
 * 搜索图标、占位文案、清除键（Search 的 cancelButton，有值时官方自动出现）全部是官方 Search 的内建能力，
 * 不自己拼 Icon + TextInput + 清除键。
 *
 * 官方缺口（登记为分歧）：Search 没有「清除键被点」的独立回调，onClear 只能在 onChange 收到空串且原值非空时
 * 上报，语义等价于「清空动作」，但与 md3 的「精确清除键点击」不完全一致；输入框的键盘焦点框交给系统默认。
 * 热区：控件自身高度撑到 48vp（size.touch.min），不额外加叠层。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitSearchField {
  @Prop placeholder: string = '搜索';
  @Prop value: string = '';
  @Prop isEnabled: boolean = true;

  onChange: (value: string) => void = () => {};
  onSubmit: () => void = () => {};
  onClear: () => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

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
    Search({ value: this.value, placeholder: this.placeholder })
      .width('100%')
      .height(this.touchMin())
      .backgroundColor(this.colors().surfaceContainer)
      .borderRadius(AppTheme.radius.full)
      .fontColor(this.colors().onSurface)
      .placeholderColor(this.colors().onSurfaceVariant)
      .placeholderFont({
        size: AppTheme.typography.bodyMedium.size,
        weight: AppTheme.typography.bodyMedium.weight
      })
      .textFont({
        size: AppTheme.typography.bodyMedium.size,
        weight: AppTheme.typography.bodyMedium.weight
      })
      .caretStyle({ color: this.colors().primary })
      .enabled(this.isEnabled)
      .accessibilityText(this.a11yText())
      .onChange((next: string) => {
        this.onChange(next);
        // 清空动作：官方 Search 的清除键只触发 onChange('')，没有独立回调。
        if (next === '' && this.value !== '') {
          this.onClear();
        }
      })
      .onSubmit(() => {
        this.onSubmit();
      })
  }
}
