/**
 * KitCard —— MD3 卡片（filled / elevated / outlined），内容用 @BuilderParam 注入。
 *
 * 四态：normal / pressed（点击反馈，时长取 motion.duration.short4）/ disabled / selected。
 * 约定：颜色、圆角、阴影全部取自 AppTheme。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';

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
  /**
   * 读屏名字（可选）：卡片内容由 @BuilderParam 注入，组件看不到文字，名字只能由调用方给；
   * 留空退回「卡片」+ 状态，保证可点区域不是无名节点（#69）。
   */
  @Prop accessibilityLabel: string = '';
  @BuilderParam content: () => void = this.emptyContent;

  onTap: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }
  @State pressed: boolean = false;
  /** 键盘焦点（#92）：焦点环与 focus 状态层读它。 */
  @State focused: boolean = false;

  @Builder
  emptyContent() {
  }

  private container(): string {
    if (this.selected) {
      return this.colors().secondaryContainer;
    }
    if (this.variant === KitCardVariant.Outlined) {
      return this.colors().transparent;
    }
    return this.colors().surfaceContainer;
  }

  private pressIn(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
      curve: AppTheme.easing('standard')
    }, () => {
      this.pressed = true;
    });
  }

  private pressOut(): void {
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
      curve: AppTheme.easing('standardDecelerate')
    }, () => {
      this.pressed = false;
    });
  }

  /**
   * MD3 状态层：恒挂的 overlay，不进布局。
   *
   * 原来按下只有 `scale(0.99)`（纯绘制缩放），缺状态层（#37）。overlay 的内容按宿主盒子布局、
   * 不参与父级测量，按压只改透明度，卡片尺寸恒定（#33 的教训：不写成进布局的叠层子节点）。
   * 圆角与宿主一致（`.borderRadius(AppTheme.radius.lg)`），颜色与透明度全取 token。
   */
  /** 状态层档位（#92）：按压 > 键盘焦点 > 无（与 Menu 同优先级）。 */
  private layerRole(): KitStateRole {
    if (this.pressed) {
      return 'pressed';
    }
    return this.focused ? 'focus' : 'hover';
  }

  private layerActive(): boolean {
    return this.isEnabled && (this.pressed || this.focused);
  }

  @Builder
  pressLayer() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(AppTheme.stateLayerColor(this.layerRole(), this.colors().onSurface))
      .opacity(AppTheme.stateLayerOpacity(this.layerRole(), this.layerActive()))
      .borderRadius(AppTheme.radius.lg)
      // 焦点环（#92）：内侧 1vp primary 描边；未聚焦宽度 0，不占位、不改行高。
      .border({
        width: focusRingWidth(this.focused && this.isEnabled, 0),
        color: focusRingColor(this.focused && this.isEnabled, this.colors(), this.colors().transparent)
      })
      .hitTestBehavior(HitTestMode.None)
  }

  /**
   * #49：描边。outlined = 控件描边（线宽取 AppTheme.strokeWidth，不再写 `width: 1`）；
   * elevated = 该档分割线（md3 divider.width=0 不画；无阴影风格用它代替阴影表达层级）；filled 不描边。
   * 命名避开 ArkUI 内置属性方法：`borderWidth` / `borderColor` 是 CustomComponent 的属性方法，同名会编译报「不可赋值」。
   */
  private frameBorderWidth(): number {
    if (this.variant === KitCardVariant.Outlined) {
      return AppTheme.strokeWidth;
    }
    if (this.variant === KitCardVariant.Elevated) {
      return AppTheme.levelDividerWidth(AppTheme.elevation.level2);
    }
    return 0;
  }

  private frameBorderColor(): string {
    if (this.variant === KitCardVariant.Outlined) {
      return this.colors().outlineVariant;
    }
    if (this.variant === KitCardVariant.Elevated) {
      return AppTheme.dividerColorIn(AppTheme.elevation.level2.divider, this.colors());
    }
    return this.colors().transparent;
  }

  /** #49：阴影走 theme 的该档取值；无阴影风格 radius=0，层级由上面的分割线表达。 */
  private cardShadow(): ShadowOptions {
    if (this.variant === KitCardVariant.Elevated) {
      return AppTheme.levelShadow(AppTheme.elevation.level2);
    }
    return {
      radius: AppTheme.elevation.level1.radius,
      color: this.colors().transparent,
      offsetY: AppTheme.elevation.level1.offsetY
    };
  }

  /** 最小热区 48（size.touch.min）：卡片高度由注入内容撑开，这里写下界。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 键盘基线（#92）：Enter / Space / DPAD 中键等同点击，走既有 onTap；可点卡片本身就是焦点目标。 */
  private handleKey(event: KeyEvent): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (this.isEnabled) {
        this.onTap();
      }
      event.stopPropagation();
      return true;
    }
    return false;
  }

  /** 读屏语义：调用方给的名字（缺省「卡片」）+ 选中 / 禁用状态。 */
  private a11yText(): string {
    let text: string = this.accessibilityLabel !== '' ? this.accessibilityLabel : '卡片';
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
      this.content()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(AppTheme.spacing.lg)
    .borderRadius(AppTheme.radius.lg)
    .backgroundColor(this.container())
    .border({ width: this.frameBorderWidth(), color: this.frameBorderColor() })
    .shadow(this.cardShadow())
    .overlay(this.pressLayer())
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
    .scale(this.pressed ? { x: 0.99, y: 0.99 } : { x: 1, y: 1 })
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
        this.onTap();
      }
    })
  }
}
