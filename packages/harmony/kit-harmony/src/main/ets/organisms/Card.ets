/**
 * KitCard —— 卡片有机体（鸿蒙包）：官方 Column 容器 + 官方样式属性，零自绘。
 *
 * props 与 md3 的 KitCard **同名同义**（variant / isEnabled / selected / accessibilityLabel / content / onTap），
 * 枚举 KitCardVariant 同名同值（Filled = 0 / Elevated = 1 / Outlined = 2）。
 *
 * 表达渠道只有容器的样式属性：backgroundColor / borderRadius / border / opacity。
 * **阴影**：鸿蒙 tokens 的 elevation 六级 radius / offsetY / opacity 全为 0（shared/theme/harmony/harmony.tokens.json
 * elevation 段），本包不调用 .shadow()；elevated 档的层级改用 1vp outlineVariant 描边表达
 * （与 KitButton 的 elevated 同口径）。md3 的按压 / hover 状态层（.overlay）在鸿蒙包不体现——按压反馈
 * 与键盘焦点框交给系统默认行为，不用 overlay 补（第 10 道门禁第二维亦禁 .overlay）。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

/** 视觉变体。数值与 md3 的 KitCardVariant 一致（契约对拍按名字 + 数值，不按实现）。 */
export enum KitCardVariant {
  Filled = 0,
  Elevated = 1,
  Outlined = 2
}

@Component
export struct KitCard {
  @Prop variant: KitCardVariant = KitCardVariant.Filled;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;
  /** 读屏名字（可选）：内容由 @BuilderParam 注入，组件看不到文字；留空退回「卡片」+ 状态。 */
  @Prop accessibilityLabel: string = '';
  @BuilderParam content: () => void = this.emptyContent;

  onTap: () => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  @Builder
  emptyContent() {
  }

  private containerColor(): string {
    if (this.selected) {
      return this.colors().secondaryContainer;
    }
    if (this.variant === KitCardVariant.Outlined) {
      return this.colors().transparent;
    }
    return this.colors().surfaceContainer;
  }

  /** outlined 画控件描边；elevated 用 elevation 段的 1vp 分割线表达层级（鸿蒙风格零阴影）；filled 不描边。 */
  private frameBorderWidth(): number {
    if (this.variant === KitCardVariant.Outlined || this.variant === KitCardVariant.Elevated) {
      return AppTheme.strokeWidth;
    }
    return 0;
  }

  private frameBorderColor(): string {
    if (this.variant === KitCardVariant.Outlined || this.variant === KitCardVariant.Elevated) {
      return this.colors().outlineVariant;
    }
    return this.colors().transparent;
  }

  private a11yText(): string {
    const name: string = this.accessibilityLabel !== '' ? this.accessibilityLabel : '卡片';
    return this.isEnabled ? name : name + '，已禁用';
  }

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(AppTheme.spacing.md)
    .backgroundColor(this.containerColor())
    .borderRadius(AppTheme.radius.lg)
    .border({ width: this.frameBorderWidth(), color: this.frameBorderColor() })
    .clip(true)
    .enabled(this.isEnabled)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
    .accessibilityText(this.a11yText())
    .focusable(this.isEnabled)
    .onClick(() => {
      if (this.isEnabled) {
        this.onTap();
      }
    })
  }
}
