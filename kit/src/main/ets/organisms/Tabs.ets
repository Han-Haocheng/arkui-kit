/**
 * KitTabs —— 底部页签有机体：真 Tabs（页签栏在底部、可挂沉浸光感）+ 内容切换（内容用 @BuilderParam 注入）。
 *
 * 为什么内部换成真 Tabs：系统材质（沉浸光感）只认组件自身能力——底部页签必须在
 * barPosition = BarPosition.End、vertical(false)、barOverlap(true) 三条件同时满足时设 barFloatingStyle，
 * 材质才生效（官方原文：应用级 ENABLE 不会让底部页签默认出材质，必须显式设 barFloatingStyle）。
 * 自绘 Tab 栏永远挂不上材质，故只换内部实现；对外 props（tabs / activeIndex / onTabChange / content）不变。
 *
 * 材质**在生效位自动生效**（#40）：组件内固定角色 THIN（轻量浮起，官方档位建议见
 * docs/facts/harmony-immersive-constraints.md §5），调用方**不再传 material prop**；
 * 生效判定 = AppMaterial.allows(KIT_TABS_MATERIAL_ROLE)（总开关 && 设备支持；**与风格无关**，
 * 两套风格下都能开；本目录不许出现风格 id 判断）。任一不满足就整块回落 token 外观
 * （surfaceContainer 实色背板 + 主色指示条），不做「背板半透明、内容不透明」的中间态。
 *
 * 四态：normal / active / inactive / disabled（由调用方决定是否响应）。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { AppMaterial, MaterialRole } from '../theme/AppMaterial';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

/** KitTabs 的固定材质角色：轻量浮起用 THIN（官方档位建议见 docs/facts/harmony-immersive-constraints.md §5）。 */
const KIT_TABS_MATERIAL_ROLE: MaterialRole = MaterialRole.Thin;

@Component
export struct KitTabs {
  @Prop tabs: string[] = [];
  @Prop activeIndex: number = 0;
  /**
   * 盒子高度（vp）：真 Tabs 必须有界高度，旧的自绘 Column 是按内容自适应的。
   * 默认 360 按「内容区 + 底部页签栏」估算，调用方可按需覆盖。
   * 不叫 height：CustomComponent 已继承 height 属性方法，同名 @Prop 会编译报「不可赋值」。
   */
  @Prop boxHeight: number = 360;
  onTabChange: (index: number) => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  /** 页签栏高度（vp）：内容区底部留出它，barOverlap 下最后一段内容才不会被页签盖住。 */
  private barHeight: number = 64;

  @Builder
  emptyContent() {
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /**
   * 材质是否真正生效：交给全局策略 AppMaterial.allows()，角色是组件内固定的 KIT_TABS_MATERIAL_ROLE。
   * 只有 true 才设 barFloatingStyle；false 一律走 token 外观，避免背板留半透明底。
   * 总关时这里必为 false——必须走「不设 barFloatingStyle」而不是 Material.empty：
   * barFloatingStyle.systemMaterial 的类型是 ImmersiveMaterial，收不了 Material.empty。
   */
  private materialOn(): boolean {
    return AppMaterial.allows(KIT_TABS_MATERIAL_ROLE);
  }

  /** 悬浮页签样式：仅在材质生效时带 systemMaterial；否则返回 undefined = 不设该属性（回非悬浮外观）。 */
  private floatingStyle(): FloatingTabBarStyle | undefined {
    if (!this.materialOn()) {
      return undefined;
    }
    const made = AppMaterial.resolveImmersive(KIT_TABS_MATERIAL_ROLE, false);
    if (made === undefined) {
      return undefined;
    }
    // 背板不做 interactive 形变：页签本身是点击目标，背板跟手形变会和滑动切页手势打架。
    const style: FloatingTabBarStyle = {
      systemMaterial: made
    };
    return style;
  }

  @Builder
  tabBar(label: string, index: number) {
    Column({ space: AppTheme.spacing.xs / 2 }) {
      KitText({
        content: label,
        textScale: KitTextScale.LabelSmall,
        tone: index === this.activeIndex ? KitTextTone.Primary : KitTextTone.OnSurfaceVariant
      })
      // 指示条（#109，spec §5.1「Tabs 指示条 200ms」）：主色 / 透明的交叉淡入；
      // 真实位移需要逐页签测量，这里按官方「指示条」语义只做颜色过渡，时长与曲线全取 token。
      Row()
        .width('100%')
        .height(AppTheme.spacing.xs / 2)
        .backgroundColor(index === this.activeIndex ? this.colors().primary : this.colors().transparent)
        .animation({
          duration: AppTheme.motionDuration(AppTheme.motion.duration.short4),
          curve: AppTheme.easing('standard')
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    // 页签状态（#128）：AccessibilityRoleType 没有「单个页签」档（TAB_CONTENT=105 / TAB_BAR=106 / TABS=107
    // 都是容器级），页签自身的角色由原生 Tabs 提供；这里补的是「当前页签」的选中态。
    .accessibilitySelected(index === this.activeIndex)
  }

  /** 最小热区 48（size.touch.min）：容器整体下界，页签栏高度由真 Tabs 自管。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 读屏语义：当前页签 + 总数（切换走 onChange，不是点某个元素）。 */
  private a11yText(): string {
    const total: number = this.tabs.length;
    if (total === 0) {
      return '标签页';
    }
    const index: number = this.activeIndex >= 0 && this.activeIndex < total ? this.activeIndex : 0;
    return '标签页，当前 ' + this.tabs[index] + '，共 ' + String(total) + ' 个';
  }

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.activeIndex }) {
      ForEach(this.tabs, (label: string, index: number) => {
        TabContent() {
          Column() {
            if (index === this.activeIndex) {
              this.content()
            }
          }
          .width('100%')
          .height('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({
            left: AppTheme.spacing.md,
            right: AppTheme.spacing.md,
            top: AppTheme.spacing.md,
            bottom: this.barHeight
          })
        }
        .tabBar(this.tabBar(label, index))
      }, (label: string) => label)
    }
    .width('100%')
    .height(this.boxHeight)
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .barMode(BarMode.Fixed)
    // 旧实现只能点切换、不能左右滑，交互口径保持一致。
    .scrollable(false)
    .vertical(false)
    .barOverlap(true)
    // 材质开：不设模糊、背景给透明值，避免遮挡材质（官方：悬浮材质下不要再设 barBackgroundColor / 模糊）。
    // 材质关：用 token 实色背板，避免 barOverlap 露出内容形成半透明中间态。
    .barBackgroundColor(this.materialOn() ? Color.Transparent : this.colors().surfaceContainer)
    .barFloatingStyle(this.floatingStyle())
    .accessibilityText(this.a11yText())
    // 容器角色（#128）：TABS 挂容器（common.d.ts:22099 since 18；枚举 TABS=107 在 common.d.ts:3046）。
    // 是否与原生 Tabs 自带语义叠加/被覆盖，只能人测——门禁只判源码声明了角色与状态。
    .accessibilityRole(AccessibilityRoleType.TABS)
    // 键盘基线（#92）：Tabs 是容器，真正的焦点目标是原生页签项——官方口径「TabContent 与 TabBar 之间
    // 的走焦只支持方向键」（ts-container-tabcontent），故这里只显式声明容器可获焦，不另造键位、不抢页签的箭头键。
    .focusable(true)
    .onChange((index: number) => {
      this.onTabChange(index);
    })
  }
}
