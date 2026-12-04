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

/** 芯片变体。数值枚举为了清单/快照稳定，与 KitButtonVariant 同口径（spec §4.0）。 */
export enum KitChipVariant {
  Assist = 0,
  Filter = 1
}

@Component
export struct KitChip {
  @Prop label: ResourceStr = '';
  @Prop variant: KitChipVariant = KitChipVariant.Assist;
  /** 仅 filter 生效：选中态（容器 secondaryContainer + 前置 ✓）。 */
  @Prop selected: boolean = false;
  @Prop isEnabled: boolean = true;

  /** assist 点击回调。 */
  onTap: () => void = () => {};
  /** filter 点击回调：上报「点击后的目标值」，回写由调用方完成。 */
  onToggle: (selected: boolean) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State pressed: boolean = false;
  @State hovered: boolean = false;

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

  /** 叠哪一档：按压 > hover（#48 起叠法由 theme 由 theme 分发）。 */
  private layerRole(): KitStateRole {
    return this.pressed ? 'pressed' : 'hover';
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
    return this.pressed
      ? AppTheme.stateLayerOpacity('pressed', true)
      : AppTheme.stateLayerOpacity('hover', this.hovered);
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

  /** MD3 状态层：恒挂的 overlay，不进布局（spec §2.8；#33 就是把状态层当进了布局的子节点）。 */
  @Builder
  pressLayer() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(this.layerColor())
      .opacity(this.layerOpacity())
      .borderRadius(AppTheme.radius.sm)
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
          Text('✓')
            .fontSize(AppTheme.typography.labelLarge.size)
            .lineHeight(AppTheme.typography.labelLarge.lineHeight)
            .fontColor(this.foreground())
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
      .overlay(this.pressLayer())
    }
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .alignItems(VerticalAlign.Center)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
    .accessibilityText(this.a11yText())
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
