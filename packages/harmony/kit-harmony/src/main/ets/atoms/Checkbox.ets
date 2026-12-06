/**
 * KitCheckbox —— 复选原子（鸿蒙包）：官方 Checkbox 承载，零自绘。
 *
 * props 与 md3 的 KitCheckbox **同名同义**（checked / indeterminate / label / disabled / onChange），
 * 受控语义一致：onChange 只上报意图，checked / indeterminate 由调用方回写。
 *
 * 表达渠道只有官方属性：select / shape / selectedColor / unselectedColor / mark(MarkStyle)
 * （checkbox.d.ts:202 / :268 / :236 / :299 / :333）。
 * **三态是官方缺口**：select 只收 boolean，SDK 没有 indeterminate 的视觉入口；本包不用
 * indicatorBuilder 自绘横杠（ADR 0010 §6 禁自绘），部分选中只由读屏文案「部分选中」表达，
 * 视觉上与未选中相同 —— 登记为分歧（contract divergences）。
 * 状态层与焦点框交官方：不覆写 focusBox、不叠 .overlay、不监听 onFocus 自画焦点环。
 *
 * 几何：方框 = spacing.lg + spacing.xs = 20vp（与 md3 同尺寸），勾是一条 MarkStyle；
 * 热区 = spacing.xxl + spacing.lg = 48vp，由外层 Row 的 constraintSize 承载。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitCheckbox {
  @Prop checked: boolean = false;
  /** md3 的三态中间态：官方 Checkbox 无视觉入口，只参与读屏文案（见文件头）。 */
  @Prop indeterminate: boolean = false;
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private interactive(): boolean {
    return !this.disabled;
  }

  private boxSize(): number {
    return AppTheme.spacing.lg + AppTheme.spacing.xs;
  }

  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : '';
    let state: string = this.indeterminate ? '部分选中' : (this.checked ? '已选中' : '未选中');
    let text: string = name !== '' ? name + '，' + state : state;
    if (this.disabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  build() {
    Row({ space: AppTheme.spacing.sm }) {
      Checkbox()
        .select(this.checked)
        .shape(CheckBoxShape.ROUNDED_SQUARE)
        .selectedColor(this.colors().primary)
        .unselectedColor(this.colors().outline)
        .mark({ strokeColor: this.colors().onPrimary, size: AppTheme.spacing.md, strokeWidth: AppTheme.strokeWidth * 2 })
        .width(this.boxSize())
        .height(this.boxSize())
        .enabled(this.interactive())
        .onChange((isSelected: boolean) => {
          if (this.interactive()) {
            this.onChange(isSelected);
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
    .accessibilityRole(AccessibilityRoleType.CHECKBOX)
    .accessibilityChecked(this.checked)
    .focusable(this.interactive())
  }
}
