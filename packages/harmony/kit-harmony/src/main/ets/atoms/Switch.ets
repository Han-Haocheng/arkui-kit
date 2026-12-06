/**
 * KitSwitch —— 开关原子（鸿蒙包）：官方 Toggle(ToggleType.Switch) 承载，零自绘。
 *
 * props 与 md3 的 KitSwitch **同名同义**（checked / onLabel / offLabel / disabled / onChange）；
 * 受控语义也一致：只上报意图（onChange），checked 由调用方回写，组件不持有业务状态。
 *
 * 样式只用官方属性：switchStyle(pointRadius / trackBorderRadius) + selectedColor / switchPointColor，
 * 尺寸 48×28 走 Track 的 width/height，48vp 热区由外层官方 Row 容器给（不叠状态层、不画滑块）。
 *
 * 已知让步（ADR 0009 已登记）：SwitchStyle 只有 pointRadius / unselectedColor / pointColor /
 * trackBorderRadius 四个字段（toggle.d.ts:116-183），没有「未选中轨道色」与「选中/未选中双滑块色」的
 * 分开表达；官方 Toggle 的滑块位移过渡也不受本包控制。故 MD3 的 tab 两色与 100ms 动效在此丢失，
 * 不尝试用 overlay / 自绘补回（第 10 道门禁第二维禁自绘）。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitSwitch {
  @Prop checked: boolean = false;
  /** 读屏文案：选中取 onLabel、未选中取 offLabel（不渲染，只用于读屏）。 */
  @Prop onLabel: string = '';
  @Prop offLabel: string = '';
  @Prop disabled: boolean = false;
  /** 事件只上报意图，回写由调用方完成。 */
  onChange: (v: boolean) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private interactive(): boolean {
    return !this.disabled;
  }

  /** 轨道 48×28：宽 = xxl+lg（32+16），高 = xxl-xs（32-4），全部由 spacing 组合，无字面量。 */
  private trackWidth(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private trackHeight(): number {
    return AppTheme.spacing.xxl - AppTheme.spacing.xs;
  }

  /** 滑块半径 = (lg+xs)/2 = 10 → 直径 20，两侧内缩 4（与轨道 48×28 同一组 spacing 推出）。 */
  private thumbRadius(): number {
    return (AppTheme.spacing.lg + AppTheme.spacing.xs) / 2;
  }

  /** 最小热区 48（size.touch.min），由外层 Row 承载，轨道视觉尺寸小于热区。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private labelText(): string {
    if (this.checked) {
      return this.onLabel !== '' ? this.onLabel : this.offLabel;
    }
    return this.offLabel !== '' ? this.offLabel : this.onLabel;
  }

  build() {
    Row() {
      Toggle({ type: ToggleType.Switch, isOn: this.checked })
        .width(this.trackWidth())
        .height(this.trackHeight())
        .selectedColor(this.colors().primary)
        .switchPointColor(this.colors().onPrimary)
        // trackBorderRadius 传 radius.full（9999）：toggle.d.ts:166-169 规定超过高度一半时取高度一半，等价胶囊。
        .switchStyle({
          pointRadius: this.thumbRadius(),
          trackBorderRadius: AppTheme.radius.full
        })
        .onChange((isOn: boolean) => {
          if (this.interactive()) {
            this.onChange(isOn);
          }
        })
    }
    .width(this.touchMin())
    .height(this.touchMin())
    .justifyContent(FlexAlign.Center)
    .opacity(this.disabled ? AppTheme.state.disabledContent : 1)
    .accessibilityText(this.labelText())
    .enabled(this.interactive())
  }
}
