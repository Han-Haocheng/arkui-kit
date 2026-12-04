/**
 * KitNavigationBar —— MD3 底部导航栏（organisic 层）：3–5 个顶层目的地 + 选中 pill + 可显隐 label + 角标。
 *
 * 与 KitTabs 的边界（本仓最容易混用的一对）：
 *   - KitTabs = 「同一页里切内容」：有内容槽（@BuilderParam）、有页签栏、切换会换内容区；
 *   - KitNavigationBar = 「切顶层目的地」：**不收内容槽**、不切换内容、只回调 onSelect；
 *     目的地页面怎么打开（Navigation 栈 / router / 状态驱动）由调用方决定，组件不实现路由。
 *   把导航栏当 Tabs 用（塞内容槽）会让「当前页」与「当前内容」两份状态打架；把 Tabs 当导航栏用
 *   会让页面壳被内容槽掏空。故本件刻意不提供 content 槽。
 *
 * 计量（M3 组件级规格，非 md.sys token）：容器高 80vp、选中指示 pill 64×32、图标 24vp、label 取 label-small；
 * item 数 3–5（M3 规定），本件不硬校验——数量由调用方给，越界属调用方设计问题，组件不擅自增删。
 * material-web 2.5.0 不含 navigation bar 组件（实测 404），故上述为规格值而非上游 token 值。
 *
 * 四态：normal / pressed（叠一层 onSurface@state.pressed）/ disabled（逐项或整件）/
 * selected（pill=secondaryContainer、图标=onSecondaryContainer、label=onSurface）。
 * 事件：只上报 onSelect(index)，选中态由调用方回写（H3）。热区：item 撑满容器高 80vp（≥48）。
 * 几何全部由 spacing 组合，无字面色值 / 无裸 opacity。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitIcon } from '../atoms/Icon';
import { KitBadge } from '../atoms/Badge';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';
import { KitNavItem } from './NavItem';

@Component
export struct KitNavigationBar {
  @Prop items: KitNavItem[] = [];
  @Prop selectedIndex: number = 0;
  /** label 显隐：false 时 label 只进读屏文案（不留装饰性空白，也不隐藏语义）。 */
  @Prop showLabels: boolean = true;
  /** 整件禁用：变淡且全部 item 不派发 onSelect。 */
  @Prop isEnabled: boolean = true;

  onSelect: (index: number) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 按压中的 item 下标（-1 = 无）：只驱动状态层，不参与选中。 */
  @State pressedIndex: number = -1;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 容器高 80vp（M3 navigation bar），也保证每个 item 热区 ≥ size.touch.min(48)。 */
  private barHeight(): number {
    return AppTheme.spacing.xxl * 2 + AppTheme.spacing.lg;
  }

  /** 触控下限 48（size.touch.min）：容器更高时 item 仍撑满，故这里只做下界声明。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 选中指示 pill 64×32（M3 navigation bar active indicator）。 */
  private indicatorWidth(): number {
    return AppTheme.spacing.xxl * 2;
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

  /** 状态层是否激活：仅按压中，禁用项不叠层（spec §2.8：不给整节点改 opacity）。 */
  private layerActive(item: KitNavItem, index: number): boolean {
    return !this.itemDisabled(item) && this.pressedIndex === index;
  }

  /** 状态层透明度：md3 = 色 × 该档透明度，叠色模式 = 色自带 alpha（#48）。 */
  private layerOpacity(item: KitNavItem, index: number): number {
    return AppTheme.stateLayerOpacity('pressed', this.layerActive(item, index));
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
  itemOf(item: KitNavItem, index: number) {
    Stack({ alignContent: Alignment.Start }) {
      Column({ space: AppTheme.spacing.xs }) {
        Stack({ alignContent: Alignment.Center }) {
          Row()
            .width(this.indicatorWidth())
            .height(this.indicatorHeight())
            .backgroundColor(this.pillColor(index))
            .borderRadius(AppTheme.radius.full)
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

        if (this.showLabels) {
          KitText({
            content: item.label,
            textScale: KitTextScale.LabelSmall,
            tone: this.labelTone(index),
            maxTextLines: 1,
            horizontalAlign: TextAlign.Center
          })
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)

      if (this.layerActive(item, index)) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(AppTheme.stateLayerColor('pressed', this.colors().onSurface))
          .opacity(this.layerOpacity(item, index))
          .hitTestBehavior(HitTestMode.None)
      }
    }
    .layoutWeight(1)
    .height('100%')
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .borderRadius(AppTheme.radius.lg)
    .clip(true)
    .opacity(this.itemDisabled(item) ? AppTheme.state.disabledContent : 1)
    .accessibilityText(this.a11yText(item, index))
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
    Row() {
      ForEach(this.items, (item: KitNavItem, index: number) => {
        this.itemOf(item, index)
      }, (item: KitNavItem, index: number) => index.toString() + ':' + item.label)
    }
    .width('100%')
    .height(this.barHeight())
    .padding({
      left: AppTheme.spacing.xs,
      right: AppTheme.spacing.xs,
      top: AppTheme.spacing.sm,
      bottom: AppTheme.spacing.sm
    })
    .backgroundColor(this.colors().surfaceContainer)
    .alignItems(VerticalAlign.Center)
    .opacity(this.isEnabled ? 1 : AppTheme.state.disabledContent)
  }
}
