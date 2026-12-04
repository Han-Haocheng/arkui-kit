/**
 * KitSegmentedControl —— 单选分段分子：一排可点 chip，单选用 secondaryContainer。
 *
 * 四态：normal / selected / unselected / disabled。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitSegmentedControl {
  @Prop items: string[] = [];
  @Prop selectedIndex: number = 0;
  @Prop isEnabled: boolean = true;

  onSelect: (index: number) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 最小热区 48（size.touch.min）：分段项的可点区域下界，容器内边距 xs 另算。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 读屏语义：分段标签 + 选中 / 禁用状态。 */
  private a11yText(item: string, index: number): string {
    if (!this.isEnabled) {
      return item + '，已禁用';
    }
    return index === this.selectedIndex ? item + '，已选中' : item;
  }

  build() {
    Row({ space: AppTheme.spacing.xs }) {
      ForEach(this.items, (item: string, index: number) => {
        Row() {
          KitText({
            content: item,
            textScale: KitTextScale.LabelSmall,
            tone: index === this.selectedIndex ? KitTextTone.OnSecondaryContainer : KitTextTone.OnSurfaceVariant
          })
        }
        .padding({
          left: AppTheme.spacing.md,
          right: AppTheme.spacing.md,
          top: AppTheme.spacing.xs,
          bottom: AppTheme.spacing.xs
        })
        .backgroundColor(index === this.selectedIndex ? this.colors().secondaryContainer : this.colors().transparent)
        .borderRadius(AppTheme.radius.full)
        .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
        .justifyContent(FlexAlign.Center)
        .accessibilityText(this.a11yText(item, index))
        .onClick(() => {
          if (this.isEnabled) {
            this.onSelect(index);
          }
        })
      }, (item: string) => item)
    }
    .width('100%')
    .padding(AppTheme.spacing.xs)
    .backgroundColor(this.colors().surfaceContainer)
    .borderRadius(AppTheme.radius.full)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
  }
}
