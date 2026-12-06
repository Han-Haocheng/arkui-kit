/**
 * KitChip —— MD3 Chip 分子（assist / filter 两型，filter 支持受控 selected）。
 *
 * 四态：normal / hover（状态层）/ pressed（状态层）/ disabled；filter 另有常驻 selected。
 * 状态层语义（spec §2.8）：hover / pressed 一律「叠一层 onSurface@AppTheme.state.*」，
 * 选中芯片改用 onSecondaryContainer 叠在 secondaryContainer 容器上；不给整节点改 opacity。
 * 禁用态取 state.disabledContent（token），不写字面量。
 * 受控：onToggle 只上报意图，selected 由调用方回写（H3：组件不持跨页状态）。
 * 热区：外层 Row 最小高 size.touch.min(48vp)，chip 视觉高 32（spacing.xxl）可小于热区（spec §4.0 ①）。
 * 几何：全部由 spacing / radius 组合，本文件无字面色值、无裸 opacity、无像素字面量。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';

/** 芯片变体。数值枚举为了清单/快照稳定，与 KitButtonVariant 同口径（spec §4.0）。 */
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

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressed: boolean = false;
  @State hovered: boolean = false;
  /** 键盘焦点（#92）：焦点环与 focus 状态层读它。 */
  @State focused: boolean = false;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** chip 视觉高 32（spacing.xxl）。 */
  private chipHeight(): number {
    return AppTheme.spacing.xxl;
  }

  /** 最小热区 48（size.touch.min）。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private isFilter(): boolean {
    return this.variant === KitChipVariant.Filter;
  }

  /** 选中态只属于 filter：assist 传了 selected 也不生效，避免出现「存在却不一致」的假态。 */
  private isOn(): boolean {
    return this.isFilter() && this.selected;
  }

  private container(): string {
    return this.isOn() ? this.colors().secondaryContainer : this.colors().transparent;
  }

  /** 描边色：选中时不出描边（容器色自带边界）；方法名避开 CustomComponent 的 outline 属性。 */
  private chipOutline(): string {
    return this.isOn() ? this.colors().transparent : this.colors().outline;
  }

  private foreground(): string {
    return this.isOn() ? this.colors().onSecondaryContainer : this.colors().onSurface;
  }

  /** 叠哪一档：按压 > 键盘焦点 > hover（#92 把焦点并入同一档，与 Menu 同优先级）。 */
  private layerRole(): KitStateRole {
    if (this.pressed) {
      return 'pressed';
    }
    return this.focused ? 'focus' : 'hover';
  }

  /** 状态层基色：选中芯片叠在容器色上，未选中叠在透明底上；alpha 叠法下基色不参与（取 token 叠色）。 */
  private layerColor(): string {
    const base: string = this.isOn() ? this.colors().onSecondaryContainer : this.colors().onSurface;
    return AppTheme.stateLayerColor(this.layerRole(), base);
  }

  private layerOpacity(): number {
    if (!this.isEnabled) {
      return 0;
    }
    if (this.pressed) {
      return AppTheme.stateLayerOpacity('pressed', true);
    }
    if (this.focused) {
      return AppTheme.stateLayerOpacity('focus', true);
    }
    return AppTheme.stateLayerOpacity('hover', this.hovered);
  }

  /** 键盘基线（#92）：Enter / Space / DPAD 中键等同点击，走既有 onTap / onToggle。 */
  private handleKey(event: KeyEvent): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (this.isEnabled) {
        if (this.isFilter()) {
          this.onToggle(!this.selected);
        } else {
          this.onTap();
        }
      }
      event.stopPropagation();
      return true;
    }
    return false;
  }

  /**
   * 按压状态层由 `.overlay(pressLayer())` 承担，过渡交给 overlay 节点上的 `.animation()`（#109）：
   * 原来闭包里只有一个 pressed、动画对象是 getter，空转的 animateTo 已删除。
   */
  private pressIn(): void {
    this.pressed = true;
  }

  private pressOut(): void {
    this.pressed = false;
  }

  /** MD3 状态层：恒挂的 overlay，不进布局（spec §2.8；#33 就是把状态层当进了布局的子节点）。 */
  @Builder
  pressLayer() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(this.layerColor())
      .opacity(this.layerOpacity())
      .animation({
        duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
        curve: AppTheme.easing('standard')
      })
      .borderRadius(AppTheme.radius.sm)
      // 焦点环（#92）：内侧 1vp primary 描边；未聚焦宽度 0，不占位、不改行高。
      .border({
        width: focusRingWidth(this.focused && this.isEnabled, 0),
        color: focusRingColor(this.focused && this.isEnabled, this.colors(), this.colors().transparent)
      })
      .hitTestBehavior(HitTestMode.None)
  }

  /** 读屏语义：标签 + 芯片状态（filter 的选中态 / 禁用态）；标签是 ResourceStr 时取字符串形态。 */
  private a11yText(): string {
    const name: string = typeof this.label === 'string' ? this.label : '';
    let text: string = name;
    if (this.isFilter() && this.selected) {
      text = text !== '' ? text + '，已选中' : '已选中';
    }
    if (!this.isEnabled) {
      text = text !== '' ? text + '，已禁用' : '已禁用';
    }
    return text;
  }

  build() {
    Row() {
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
      .borderRadius(AppTheme.radius.sm)
      .backgroundColor(this.container())
      .border({ width: this.isOn() ? 0 : 1, color: this.chipOutline() })
      // 选中填充与描边（#109）：selected 是 @Prop、改值发生在闭包外，把这两个真正变化的颜色属性
      // 交给 `.animation()` 承担（微交互档 100ms + standard），不再留空转的 animateTo。
      .animation({
        duration: AppTheme.motionDuration(AppTheme.motion.duration.short2),
        curve: AppTheme.easing('standard')
      })
      .overlay(this.pressLayer())
    }
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .alignItems(VerticalAlign.Center)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
    .accessibilityText(this.a11yText())
    // 角色与状态语义（#128）：filter 是可切换的（CHECKBOX），assist 只是按钮（BUTTON）；文案仍走上面的 accessibilityText。
    // 已知限制：单条链式修饰无法条件省略，accessibilityChecked 传的是 isOn()（只对 filter 成立）——
    // assist 恒报「未选中」，是噪声但不错报选中；真要省掉得改成 AttributeModifier，本轮不做。
    .accessibilityRole(this.isFilter() ? AccessibilityRoleType.CHECKBOX : AccessibilityRoleType.BUTTON)
    .accessibilityChecked(this.isOn())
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
    .onHover((isHover: boolean) => {
      if (this.isEnabled) {
        this.hovered = isHover;
      }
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
      if (!this.isEnabled) {
        return;
      }
      if (this.isFilter()) {
        this.onToggle(!this.selected);
      } else {
        this.onTap();
      }
    })
  }
}
