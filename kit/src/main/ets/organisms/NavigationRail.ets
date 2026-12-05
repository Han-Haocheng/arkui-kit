/**
 * KitNavigationRail —— MD3 竖向导航条（organisic 层）：图标 + 可选 label + 选中指示 pill + 角标。
 *
 * 定位：顶层「去哪」的常驻入口（与 KitNavigationBar 二选一，宽屏用本件、窄屏用底部栏）。
 * 与 KitTabs 的边界：Tabs 是「同一页内切内容」（有内容槽、有滚动条、会切换可见区），
 * 本件是「切顶层目的地」（**不收内容槽**、不切换、只回调 onSelect）；两者不能互相替代，见 spec §4.18。
 *
 * 计量（M3 组件级规格，非 md.sys token）：折叠档宽 80vp、展开档 256vp；选中指示 pill 56×32；
 * 图标 24vp；label 取 label-small。material-web 2.5.0 不含 navigation rail 组件（实测 404），
 * 故这四项是 M3 导航条规格值而非上游 token 值，本文件不据此声称与 token 表对拍过。
 *
 * 四态：normal / pressed（叠一层 onSurface@state.pressed 的状态层）/ disabled（逐项或整件）/
 * selected（pill=secondaryContainer、图标=onSecondaryContainer、label=onSurface）。
 * 事件：只上报 onSelect(index)，选中态由调用方回写（H3：组件不持跨页状态）。不实现路由。
 * 热区：每个 item 高 ≥ size.touch.min(48vp)；几何全部由 spacing 组合，无字面色值 / 无裸 opacity。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';
import { KeyCode } from '@kit.InputKit';
import { focusRingColor, focusRingWidth } from '../theme/FocusRing';
import { KitIcon } from '../atoms/Icon';
import { KitBadge } from '../atoms/Badge';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';
import { KitNavItem } from './NavItem';

@Component
export struct KitNavigationRail {
  @Prop items: KitNavItem[] = [];
  @Prop selectedIndex: number = 0;
  /** 展开档（256vp，item 变成「pill + label」横排）；false = 折叠档 80vp（图标在上、label 在下）。 */
  @Prop isExpanded: boolean = false;
  /** 折叠档是否显示 label：false 时 label 只进读屏文案（仍可访问，不留装饰性空白）。 */
  @Prop showLabels: boolean = true;
  /** 整件禁用：变淡且全部 item 不派发 onSelect。 */
  @Prop isEnabled: boolean = true;

  onSelect: (index: number) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 按压中的 item 下标（-1 = 无）：只驱动状态层，不参与选中。 */
  @State pressedIndex: number = -1;
  /** 键盘焦点落在哪个 item（-1 = 不在本件上）：焦点环与 focus 状态层读它。 */
  @State focusedIndex: number = -1;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 触控下限 48（size.touch.min），也是 item 的最小高度。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 折叠档 80vp（spacing 组合，不写裸像素）；展开档 256vp。 */
  private railWidth(): number {
    return this.isExpanded ? AppTheme.spacing.xxl * 8 : AppTheme.spacing.xxl * 2 + AppTheme.spacing.lg;
  }

  /** 选中指示 pill 56×32（M3 navigation rail active indicator）。 */
  private indicatorWidth(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.xl;
  }

  private indicatorHeight(): number {
    return AppTheme.spacing.xxl;
  }

  private itemDisabled(item: KitNavItem): boolean {
    return item.disabled === true || !this.isEnabled;
  }

  private hasBadge(item: KitNavItem): boolean {
    if (item.badgeDot === true) {
      return true;
    }
    return item.badge !== undefined && item.badge > 0;
  }

  private pillColor(index: number): string {
    return index === this.selectedIndex ? this.colors().secondaryContainer : this.colors().transparent;
  }

  private iconTone(index: number): KitTextTone {
    return index === this.selectedIndex ? KitTextTone.OnSecondaryContainer : KitTextTone.OnSurfaceVariant;
  }

  private labelTone(index: number): KitTextTone {
    return index === this.selectedIndex ? KitTextTone.OnSurface : KitTextTone.OnSurfaceVariant;
  }

  /** 状态层档位（#92）：按压 > 键盘焦点 > 无（与 Menu 同优先级）。 */
  private layerRole(item: KitNavItem, index: number): KitStateRole {
    if (this.pressedIndex === index) {
      return 'pressed';
    }
    return this.focusedIndex === index ? 'focus' : 'hover';
  }

  /** 状态层透明度：按压 / 焦点才叠；禁用项不叠层（spec §2.8：不给整节点改 opacity）。 */
  private layerOpacity(item: KitNavItem, index: number): number {
    const active: boolean = !this.itemDisabled(item) &&
      (this.pressedIndex === index || this.focusedIndex === index);
    return AppTheme.stateLayerOpacity(this.layerRole(item, index), active);
  }

  /** 键盘基线（#92）：Enter / Space / DPAD 中键等同点击，走既有 onSelect(index)。 */
  private handleKey(event: KeyEvent, index: number): boolean {
    if (event.type !== KeyType.Down) {
      return false;
    }
    const key: number = event.keyCode;
    if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
      key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
      if (!this.itemDisabled(this.items[index])) {
        this.onSelect(index);
      }
      event.stopPropagation();
      return true;
    }
    return false;
  }

  /** 读屏文案：label + 角标条数 + 选中语义（选中不能只靠颜色表达，spec §4.0 可访问性③）。 */
  private a11yText(item: KitNavItem, index: number): string {
    let text: string = item.label;
    if (item.badgeDot === true) {
      text = text + '，有新内容';
    } else if (item.badge !== undefined && item.badge > 0) {
      text = text + '，' + String(item.badge) + ' 条未读';
    }
    if (this.itemDisabled(item)) {
      return text + '，已禁用';
    }
    return index === this.selectedIndex ? text + '，已选中' : text;
  }

  @Builder
  indicator(item: KitNavItem, index: number) {
    Stack({ alignContent: Alignment.Center }) {
      // 选中指示 pill：选中才填 secondaryContainer，未选 transparent（不留半透明中间态）；
      // 切换过渡 200ms（#109，spec §5.1 短过渡档），时长与曲线全取 token，不新增字面量。
      Row()
        .width(this.indicatorWidth())
        .height(this.indicatorHeight())
        .backgroundColor(this.pillColor(index))
        .borderRadius(AppTheme.radius.full)
        .animation({
          duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
          curve: AppTheme.easing('standard')
        })
      // 图标 + 角标（角标落在图标框右上角，不再叠一层绝对像素偏移）
      Stack({ alignContent: Alignment.TopEnd }) {
        if (item.symbol !== undefined) {
          KitIcon({
            symbol: item.symbol,
            iconSize: AppTheme.spacing.xl,
            tone: this.iconTone(index)
          })
        } else {
          KitIcon({
            glyph: item.glyph !== undefined ? item.glyph : '',
            iconSize: AppTheme.spacing.xl,
            tone: this.iconTone(index)
          })
        }
        if (this.hasBadge(item)) {
          KitBadge({
            count: item.badge !== undefined ? item.badge : 0,
            dot: item.badgeDot === true
          })
        }
      }
    }
    .width(this.indicatorWidth())
    .height(this.indicatorHeight())
  }

  /**
   * MD3 状态层（按压）= 恒挂的 overlay，不进布局（#33，与 KitButton 同缺陷）。
   *
   * item 的 Stack 保留：它同时承 clip(圆角)与两套互斥布局（展开横排 / 收起竖排）；
   * 把 100% 状态层挪到 overlay 后，Stack 不再有按百分比解析的子节点，父子互决的环就断了。
   */
  @Builder
  itemLayer(item: KitNavItem, index: number) {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(AppTheme.stateLayerColor(this.layerRole(item, index), this.colors().onSurface))
      .opacity(this.layerOpacity(item, index))
      // 焦点环（#92）：内侧 1vp primary 描边，由父级圆角 clip 收边；未聚焦宽度 0，不占位。
      .border({
        width: focusRingWidth(this.focusedIndex === index && !this.itemDisabled(item), 0),
        color: focusRingColor(this.focusedIndex === index && !this.itemDisabled(item), this.colors(), this.colors().transparent)
      })
      .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  itemOf(item: KitNavItem, index: number) {
    Stack({ alignContent: Alignment.Start }) {
      if (this.isExpanded) {
        Row({ space: AppTheme.spacing.md }) {
          this.indicator(item, index)
          if (this.showLabels) {
            KitText({
              content: item.label,
              textScale: KitTextScale.LabelSmall,
              tone: this.labelTone(index),
              maxTextLines: 1
            })
          }
        }
        .width('100%')
        .height(this.touchMin())
        .padding({ left: AppTheme.spacing.md, right: AppTheme.spacing.md, top: 0, bottom: 0 })
        .alignItems(VerticalAlign.Center)
      } else {
        Column({ space: AppTheme.spacing.xs }) {
          this.indicator(item, index)
          if (this.showLabels) {
            KitText({
              content: item.label,
              textScale: KitTextScale.LabelSmall,
              tone: this.labelTone(index),
              maxTextLines: 1
            })
          }
        }
        .width('100%')
        .constraintSize({ minHeight: this.touchMin() })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width('100%')
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .overlay(this.itemLayer(item, index))
    .borderRadius(AppTheme.radius.lg)
    .clip(true)
    .opacity(this.itemDisabled(item) ? AppTheme.state.disabledContent : 1)
    .accessibilityText(this.a11yText(item, index))
    // 键盘基线（#92）：禁用项不进焦点链；焦点变化回写 focusedIndex。
    .focusable(!this.itemDisabled(item))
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
    .onTouch((event: TouchEvent) => {
      if (this.itemDisabled(item)) {
        return;
      }
      if (event.type === TouchType.Down) {
        this.pressedIndex = index;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressedIndex = -1;
      }
    })
    .onClick(() => {
      if (this.itemDisabled(item)) {
        return;
      }
      this.onSelect(index);
    })
  }

  build() {
    Column({ space: AppTheme.spacing.xs }) {
      ForEach(this.items, (item: KitNavItem, index: number) => {
        this.itemOf(item, index)
      }, (item: KitNavItem, index: number) => index.toString() + ':' + item.label)
    }
    .width(this.railWidth())
    .height('100%')
    .padding({
      left: AppTheme.spacing.xs,
      right: AppTheme.spacing.xs,
      top: AppTheme.spacing.md,
      bottom: AppTheme.spacing.md
    })
    .backgroundColor(this.colors().surface)
    .alignItems(HorizontalAlign.Center)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
  }
}
