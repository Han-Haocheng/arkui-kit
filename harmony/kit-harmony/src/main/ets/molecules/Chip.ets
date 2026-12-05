/**
 * KitChip —— 芯片分子（鸿蒙包）：官方 Toggle(ToggleType.Button) 承载选中态，零自绘。
 *
 * props 与 md3 的 KitChip **同名同义**（label / variant / selected / isEnabled / onTap / onToggle），
 * 枚举 KitChipVariant 同名同值（Assist = 0 / Filter = 1），受控语义一致：onToggle 只上报意图，
 * selected 由调用方回写。
 *
 * 为什么用 Toggle 而不是 Button：选中态是官方 Toggle 的一等属性（selectedColor 只负责「打开时」的
 * 背景色，toggle.d.ts:370），不用 .overlay 叠状态层；按压反馈交给官方 stateEffect。
 * 选中标记仍是官方 SymbolGlyph(sys.symbol.checkmark)（与 md3 同一符号），不是拼装仿造。
 *
 * 已知限制（登记为分歧）：
 *   1. 官方 Toggle 没有 hover / focus 的状态层入口，md3 的 hover / pressed 叠色在鸿蒙包不体现。
 *   2. Button 型 Toggle 的 backgroundColor 与 selectedColor 的先后关系**未实测**（无设备），
 *      本包按「selectedColor 只在打开时生效」的文档口径写，实际叠加顺序待真机确认。
 *   3. assist 芯片的打开态背景也取 transparent，保证点一下不会留下「常亮」底（视觉与未选中一致）。
 *
 * 几何：芯片高 = spacing.xxl(32)、左右内边距 = spacing.md、圆角 = radius.sm、描边 = strokeWidth；
 * 48vp 热区由外层 Row 的 constraintSize 承载（与 md3 同口径：视觉高 32、热区 48）。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

/** 芯片变体。数值枚举与 md3 同口径（清单 / 快照稳定）。 */
export enum KitChipVariant {
  Assist = 0,
  Filter = 1
}

@Component
export struct KitChip {
  @Prop label: ResourceStr = '';
  @Prop variant: KitChipVariant = KitChipVariant.Assist;
  /** 仅 filter 生效：选中态（容器 secondaryContainer + 前置 checkmark 系统符号）。 */
  @Prop selected: boolean = false;
  @Prop isEnabled: boolean = true;

  /** assist 点击回调。 */
  onTap: () => void = () => {};
  /** filter 点击回调：上报「点击后的目标值」，回写由调用方完成。 */
  onToggle: (selected: boolean) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private isFilter(): boolean {
    return this.variant === KitChipVariant.Filter;
  }

  /** 选中态只看 filter 的 selected（assist 恒未选中）。 */
  private isOn(): boolean {
    return this.isFilter() && this.selected;
  }

  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 芯片视觉高 32（spacing.xxl），小于 48 热区。 */
  private chipHeight(): number {
    return AppTheme.spacing.xxl;
  }

  private foreground(): string {
    return this.isOn() ? this.colors().onSecondaryContainer : this.colors().onSurface;
  }

  /** 打开态背景：filter 取 secondaryContainer；assist 取 transparent（不留常亮底）。 */
  private onBackground(): string {
    return this.isFilter() ? this.colors().secondaryContainer : this.colors().transparent;
  }

  /** 未打开态背景：两种变体都是 transparent，层级由描边表达（与 md3 的 outlined 口径一致）。 */
  private baseBackground(): string {
    return this.colors().transparent;
  }

  private chipBorderWidth(): number {
    return this.isOn() ? 0 : AppTheme.strokeWidth;
  }

  private chipBorderColor(): string {
    return this.isOn() ? this.colors().transparent : this.colors().outline;
  }

  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : '';
    let text: string = name;
    if (this.isOn()) {
      text = text !== '' ? text + '，已选中' : '已选中';
    }
    if (!this.isEnabled) {
      text = text !== '' ? text + '，已禁用' : '已禁用';
    }
    return text;
  }

  build() {
    Row() {
      Toggle({ type: ToggleType.Button, isOn: this.isOn() }) {
        Row({ space: AppTheme.spacing.xs }) {
          if (this.isOn()) {
            SymbolGlyph($r('sys.symbol.checkmark'))
              .fontSize(AppTheme.typography.labelLarge.size)
              .fontColor([this.foreground()])
          }
          Text(this.label)
            .fontSize(AppTheme.typography.labelLarge.size)
            .lineHeight(AppTheme.typography.labelLarge.lineHeight)
            .fontWeight(AppTheme.typography.labelLarge.weight)
            .fontColor(this.foreground())
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .padding({ left: AppTheme.spacing.md, right: AppTheme.spacing.md, top: 0, bottom: 0 })
        .height(this.chipHeight())
      }
      .selectedColor(this.onBackground())
      .backgroundColor(this.baseBackground())
      .borderWidth(this.chipBorderWidth())
      .borderColor(this.chipBorderColor())
      .borderRadius(AppTheme.radius.sm)
      .enabled(this.isEnabled)
      .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
      .accessibilityText(this.a11yText())
      .accessibilityRole(this.isFilter() ? AccessibilityRoleType.CHECKBOX : AccessibilityRoleType.BUTTON)
      .accessibilityChecked(this.isOn())
      .onChange((isOn: boolean) => {
        if (!this.isEnabled) {
          return;
        }
        if (this.isFilter()) {
          this.onToggle(isOn);
        } else {
          this.onTap();
        }
      })
    }
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .alignItems(VerticalAlign.Center)
  }
}
