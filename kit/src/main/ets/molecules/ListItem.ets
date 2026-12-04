/**
 * KitListItem —— MD3 列表项：标题 / 副标题 / 尾部文字 / 可选分隔线 / 点击回调。
 *
 * 四态：normal / pressed / disabled / selected。
 * 约定：颜色、字号、间距全部取自 AppTheme。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';

@Component
export struct KitListItem {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop trailing: string = '';
  @Prop showChevron: boolean = true;
  @Prop showDivider: boolean = true;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;

  onItemTap: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }
  @State pressed: boolean = false;
  /** 键盘焦点（#92）：焦点环读它（列表项没有独立状态层，用描边表达焦点）。 */
  @State focused: boolean = false;

  private titleColor(): string {
    return this.isEnabled ? this.colors().onSurface : this.colors().onSurfaceVariant;
  }

  /** 键盘基线（#92）：Enter / Space / DPAD 中键等同点击，走既有 onItemTap。 */
  private handleKey(event: KeyEvent): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (this.isEnabled) {
        this.onItemTap();
      }
      event.stopPropagation();
      return true;
    }
    return false;
  }

  private pressIn(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
      curve: AppTheme.easing('standard')
    }, () => {
      this.pressed = true;
    });
  }

  private pressOut(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
      curve: AppTheme.easing('standardDecelerate')
    }, () => {
      this.pressed = false;
    });
  }

  /** 最小热区 48（size.touch.min）：列表项高度本来由内容撑开，这里写下界，门禁与人都不用猜。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 读屏语义：标题 + 副标题 + 尾部文案 + 选中 / 禁用状态。 */
  private a11yText(): string {
    let text: string = this.title !== '' ? this.title : '列表项';
    if (this.subtitle !== '') {
      text = text + '，' + this.subtitle;
    }
    if (this.trailing !== '') {
      text = text + '，' + this.trailing;
    }
    if (this.selected) {
      text = text + '，已选中';
    }
    if (!this.isEnabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  build() {
    Column() {
      Row({ space: AppTheme.spacing.md }) {
        Column({ space: AppTheme.spacing.xs }) {
          Text(this.title)
            .fontSize(AppTheme.typography.bodyMedium.size)
            .lineHeight(AppTheme.typography.bodyMedium.lineHeight)
            .fontWeight(AppTheme.typography.titleMedium.weight)
            .fontColor(this.titleColor())
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (this.subtitle !== '') {
            Text(this.subtitle)
              .fontSize(AppTheme.typography.labelSmall.size)
              .lineHeight(AppTheme.typography.labelSmall.lineHeight)
              .fontColor(this.colors().onSurfaceVariant)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (this.trailing !== '') {
          Text(this.trailing)
            .fontSize(AppTheme.typography.labelSmall.size)
            .lineHeight(AppTheme.typography.labelSmall.lineHeight)
            .fontColor(this.colors().onSurfaceVariant)
        }
        if (this.showChevron) {
          Text('›')
            .fontSize(AppTheme.typography.titleLarge.size)
            .lineHeight(AppTheme.typography.titleLarge.lineHeight)
            .fontColor(this.colors().onSurfaceVariant)
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({
        left: AppTheme.spacing.lg,
        right: AppTheme.spacing.lg,
        top: AppTheme.spacing.md,
        bottom: AppTheme.spacing.md
      })
      .backgroundColor(this.selected
        ? this.colors().secondaryContainer
        : (this.pressed ? this.colors().surfaceVariant : this.colors().transparent))
      .borderRadius(AppTheme.radius.lg)
      .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
      .accessibilityText(this.a11yText())
      // 键盘基线（#92）：禁用不进焦点链；焦点变化回写 focused。
      .focusable(this.isEnabled)
      .onFocus(() => {
        this.focused = true;
      })
      .onBlur(() => {
        this.focused = false;
      })
      .onKeyEvent((event: KeyEvent) => {
        return this.handleKey(event);
      })
      // 焦点环（#92）：内侧 1vp primary 描边（圆角与宿主一致）；未聚焦宽度 0，不占位、不改行高。
      .border({
        width: focusRingWidth(this.focused && this.isEnabled, 0),
        color: focusRingColor(this.focused && this.isEnabled, this.colors(), this.colors().transparent)
      })
      .onTouch((event: TouchEvent) => {
        if (!this.isEnabled) {
          return;
        }
        if (event.type === TouchType.Down) {
          this.pressIn();
        } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
          this.pressOut();
        }
      })
      .onClick(() => {
        if (this.isEnabled) {
          this.onItemTap();
        }
      })

      if (this.showDivider) {
        Divider()
          .strokeWidth(AppTheme.strokeWidth)
          .color(this.colors().outlineVariant)
          .margin({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg })
      }
    }
    .width('100%')
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
  }
}
