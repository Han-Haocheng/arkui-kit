/**
 * KitRadio —— 单选原子（鸿蒙包）：官方 Radio 承载，零自绘。
 *
 * props 与 md3 的 KitRadio **同名同义**（value / selectedValue / label / disabled / onChange）；
 * 组语义同样是受控：调用方把同一个 selectedValue 传给组内每个 KitRadio 即成组，组件不持跨页状态。
 *
 * 表达渠道只有官方属性：checked / radioStyle(RadioStyle)
 * （radio.d.ts:247 / :311；指标类型走 indicatorType = RadioIndicatorType.DOT，radio.d.ts:29 / :132）。
 * 不用官方默认的 TICK 是因为 MD3 单选的内点语义要圆点而不是勾。
 * 状态层与焦点框交官方（不覆写 focusBox、不叠 .overlay）。
 *
 * 几何：圆点 = spacing.lg + spacing.xs = 20vp；热区 = spacing.xxl + spacing.lg = 48vp。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitRadio {
  /** 本项标识；与 selectedValue 相等即选中。 */
  @Prop value: string = '';
  /** 组内当前选中值（受控）。 */
  @Prop selectedValue: string = '';
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: string) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private interactive(): boolean {
    return !this.disabled;
  }

  private selected(): boolean {
    return this.selectedValue === this.value;
  }

  private outerSize(): number {
    return AppTheme.spacing.lg + AppTheme.spacing.xs;
  }

  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : '';
    const state: string = this.selected() ? '已选中' : '未选中';
    let text: string = name !== '' ? name + '，' + state : state;
    if (this.disabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  build() {
    Row({ space: AppTheme.spacing.sm }) {
      Radio({ group: '', value: this.value, indicatorType: RadioIndicatorType.DOT })
        .checked(this.selected())
        .radioStyle({
          checkedBackgroundColor: this.colors().primary,
          indicatorColor: this.colors().onPrimary,
          uncheckedBorderColor: this.colors().outline
        })
        .width(this.outerSize())
        .height(this.outerSize())
        .enabled(this.interactive())
        .onChange((isChecked: boolean) => {
          if (this.interactive() && isChecked) {
            this.onChange(this.value);
          }
        })
      Text(this.label)
        .fontSize(AppTheme.typography.bodyMedium.size)
        .lineHeight(AppTheme.typography.bodyMedium.lineHeight)
        .fontColor(this.colors().onSurface)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .justifyContent(FlexAlign.Start)
    .opacity(this.disabled ? AppTheme.state.disabledContent : 1)
    .accessibilityText(this.a11yText())
    .accessibilityRole(AccessibilityRoleType.RADIO)
    .accessibilitySelected(this.selected())
    .focusable(this.interactive())
  }
}
