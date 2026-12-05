/**
 * KitSegmentedControl —— 单选分段分子：一排可点 chip，单选用 secondaryContainer。
 *
 * 四态：normal / selected / unselected / disabled。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitSegmentedControl {
  @Prop items: string[] = [];
  @Prop selectedIndex: number = 0;
  @Prop isEnabled: boolean = true;

  onSelect: (index: number) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 键盘焦点落在哪一段（-1 = 不在本控件上）：焦点环读它。 */
  @State focusedIndex: number = -1;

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

  /** 键盘基线（#92）：Enter / Space / DPAD 中键等同点击，走既有 onSelect(index)。 */
  private handleKey(event: KeyEvent, index: number): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (this.isEnabled) {
        this.onSelect(index);
      }
      event.stopPropagation();
      return true;
    }
    return false;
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
        // 选中块（#109，spec §5.1「Segmented 选中块 200ms」）：段宽随文案、不做位移测量，
        // 用选中段底色与描边的 200ms 交叉淡入表达，时长与曲线全取 token。
        .backgroundColor(index === this.selectedIndex ? this.colors().secondaryContainer : this.colors().transparent)
        .borderRadius(AppTheme.radius.full)
        .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
        .justifyContent(FlexAlign.Center)
        .accessibilityText(this.a11yText(item, index))
        // 角色与状态语义（#128）：MD3 分段控件是**单选**，故 role=RADIO、状态用 accessibilitySelected；
        // 文案仍走上面的 accessibilityText，角色不替换文案。
        .accessibilityRole(AccessibilityRoleType.RADIO)
        .accessibilitySelected(index === this.selectedIndex)
        // 键盘基线（#92）：禁用不进焦点链；焦点变化回写 focusedIndex。
        .focusable(this.isEnabled)
        .onFocus(() => {
          this.focusedIndex = index;
        })
        .onBlur(() => {
          if (this.focusedIndex === index) {
            this.focusedIndex = -1;
          }
        })
        .onKeyEvent((event: KeyEvent) => {
          return this.handleKey(event, index);
        })
        // 焦点环（#92）：内侧 1vp primary 描边（胶囊段）；未聚焦宽度 0，不占位。
        .border({
          width: focusRingWidth(this.focusedIndex === index && this.isEnabled, 0),
          color: focusRingColor(this.focusedIndex === index && this.isEnabled, this.colors(), this.colors().transparent)
        })
        .animation({
          duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
          curve: AppTheme.easing('standard')
        })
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
