/**
 * KitSlider —— 滑块原子（鸿蒙包）：官方 Slider 承载，零自绘。
 *
 * props 与 md3 的 KitSlider **同名同义**（value / min / max / step / disabled / onChange / onChangeEnd）；
 * 事件口径也一致：onChange 拖动中连续上报，onChangeEnd 松手 / 点击一次上报
 * （官方 SliderChangeMode 的 End / Click 映射到 onChangeEnd，slider.d.ts:91 / :1039）。
 *
 * 表达渠道只有官方属性：blockStyle(SliderBlockStyle) / trackThickness / blockSize /
 * blockColor / trackColor / selectedColor（slider.d.ts:437 / :1021 / :1146 / :828 / :872 / :887）。
 *
 * **丢晕圈（已知让步）**：md3 的滑块按压反馈是 48vp 的 handle 外圈状态层，官方 Slider 没有这个
 * 入口（blockStyle 只给形状 / 图片 / 组件，不给状态层），本包不用 .overlay 自绘补回，按压反馈交给
 * 官方 stateEffect。登记为分歧。
 * 焦点框交官方（不覆写 focusBox）。
 *
 * 几何：轨道 = spacing.xs(4)、滑块 = spacing.xl(24)、热区高 = spacing.xxl + spacing.lg(48)。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitSlider {
  @Prop value: number = 0;
  @Prop min: number = 0;
  @Prop max: number = 100;
  @Prop step: number = 1;
  @Prop disabled: boolean = false;
  onChange: (v: number) => void = () => {};
  onChangeEnd: (v: number) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private a11yText(): string {
    return this.disabled ? '滑块，已禁用' : '滑块';
  }

  /** 值语义：与 md3 同口径（common.d.ts 的 accessibilityStateDescription，@since 23）。 */
  private a11yValue(): string {
    return '当前 ' + String(this.value) + '，范围 ' + String(this.min) + ' 到 ' + String(this.max);
  }

  build() {
    Slider({ value: this.value, min: this.min, max: this.max, step: this.step, style: SliderStyle.OutSet })
      .blockStyle({ type: SliderBlockType.DEFAULT })
      .trackThickness(AppTheme.spacing.xs)
      .blockSize({ width: AppTheme.spacing.xl, height: AppTheme.spacing.xl })
      .blockColor(this.colors().primary)
      .trackColor(this.colors().surfaceVariant)
      .selectedColor(this.colors().primary)
      .width('100%')
      .height(this.touchMin())
      .enabled(!this.disabled)
      .onChange((next: number, mode: SliderChangeMode) => {
        if (this.disabled) {
          return;
        }
        if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
          this.onChangeEnd(next);
        } else {
          this.onChange(next);
        }
      })
      .accessibilityText(this.a11yText())
      .accessibilityRole(AccessibilityRoleType.SLIDER)
      .accessibilityStateDescription(this.a11yValue())
  }
}
