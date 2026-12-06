/**
 * Home —— demo 主容器：底栏导航（#119）+ #204 P1 的单一真源收口。
 *
 * 底栏项的唯一真源是 nav.generated.ets 的 KIT_NAV_ENTRIES（select-style 按 demo/pages.manifest.json 裁出的
 * 可用页）。本文件不再自算页签集合、不写死「几项、第几位、叫什么」——旧实现的 tabCount / tabLabelsText /
 * tabPosition 三处二次计算已删（那三处各自维护一份隐含清单，与生成物必然漂移，表现是底栏 4 项而生成物列 6 项）。
 * 判据（#204）：底栏项数 == nav.generated 项数。清单加一页就多一个页签，删一页就少一个。
 *
 * 每个页签直接内联对应页正文（AtomsPage / MoleculesPage / OrganismsPage / ElevationLadder /
 * MinimalInstallPage，Home 页签是概览），不再 push 到 route：页签与 route 共用同一份正文，
 * 原先「Elevation 页签只有一行字 + 一个跳转按钮」的空壳因此消失。route 仍保留（深链 / 单页调试）。
 *
 * 设置只有一个入口：各页页头右上角齿轮（shared/DemoPageHeader 的半模态，正文本体 shared/SettingsPanel）。
 * 旧的底栏「设置」页签已删——理由：判据要求底栏项数 == manifest 可用页数，而「设置」不是页面，
 * 留在底栏等于让两者永远差一项；齿轮在每一页都在，可达性不比页签差，正文仍是一处真源。
 *
 * 能力裁剪（唯一例外，与 manifest 的 essentialCaps 同一判据）：KIT_CAPS.elevation 为 false 的风格
 * （鸿蒙包不提供 elevation 六档）不出现 Elevation 页签。dual 下切到 harmony 风格时该页签随之消失，
 * 故本页订阅 'kit.style'，越界时把 activeTab 归零。
 *
 * 底栏材质（沉浸光感）：官方生效条件是 barPosition(End) + vertical(false) + barOverlap(true) 三条件同时满足；
 * 材质是否真出观感只能人测（本笔未在任何设备上验收）。
 *
 * 已知限制（harmony 单装档）：本文件静态 import 了 demo/ElevationLadder.ets（用 AppTheme.elevation，
 * contract packages.harmony.notProvided）。该正文原来只经 pages/Elevation 可达，鸿蒙单装档靠 manifest 的
 * essentialCaps 把该页移出路由使其不参与编译；内联后它经本页恒可达，故 harmony 单装档 demo 构建不再可编
 * （select-style 头注释已声明「鸿蒙变体只保证生成与门禁、不做 demo 构建」）。md3 / dual 两档不受影响。
 */
import {
  AppTheme,
  KIT_CAPS,
  KIT_PALETTES,
  KitColorScheme,
  KitMode,
  KitTextScale,
  KitTextTone,
  KitThemeShell,
  kitFloatingTabBarStyle,
  kitMaterialOn
} from '../adapters/kit.generated';
// 组件一律经风格门面取（门面是风格无关的中性接口，换装风格只换生成物、不改页面）。
import { KitIcon, KitText } from '../facade.generated';
import { DemoPageHeader } from '../shared/DemoPageHeader';
// 页正文：页壳 pages/*.ets 与底栏页签共用同一份正文，route 只做深链。
import { AtomsPage } from '../Atoms';
import { ElevationLadder } from '../ElevationLadder';
import { MinimalInstallPage } from '../MinimalInstallBody';
import { MoleculesPage } from '../Molecules';
import { OrganismsPage } from '../Organisms';
// 底栏项的唯一真源（生成物，勿手改）。
import { KIT_NAV_ENTRIES, KitNavEntry } from '../nav.generated';

@Entry
@Component
struct Home {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /**
   * 运行期风格订阅（双包装配）：门面各 struct 各自 @StorageProp('kit.style')，Home 订阅同一个键（写法照门面）。
   * 本页必须订阅：页签集合按 KIT_CAPS.elevation 现算，而 KIT_CAPS 不是可观察状态——不订阅就只在别的原因
   * 触发重渲染时才重算，切走 / 切回 md3 后 Elevation 页签会停在旧值。
   */
  @StorageProp('kit.style') @Watch('onStyleChange') kitFaceStyle: string = 'md3';
  /** 全局设置：主题模式（页头齿轮面板写入），根节点 KitThemeShell 消费并负责过渡。 */
  @StorageLink('demo.themeMode') themeMode: KitMode = KitMode.System;
  /** 全局设置：减少动效 —— 只把主题壳的 duration 置 0，不改 motion token。 */
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;
  /** 全局设置：色板下标，根节点 KitThemeShell 消费并负责过渡（KIT_CAPS.palettes 为 false 时恒 0）。 */
  @StorageLink('demo.paletteIndex') paletteIndex: number = 0;
  /** 沉浸光感开关（齿轮面板写的 demo.systemMaterial）：本页订阅它，开关一改就重建底栏。 */
  @StorageProp('demo.systemMaterial') systemMaterialOn: boolean = true;
  /** 当前页签下标：与 this.tabs() 的下标一一对应（底栏自绘项读它决定选中态，Tabs.onChange 回写）。 */
  @State activeTab: number = 0;

  /** barOverlap(true) 下底栏悬浮在内容之上，页签内容末尾留出这个内边距，最后一屏不被盖住。 */
  private barInset: number = 76;

  /** 底栏材质是否生效：先取本页订阅的开关（响应式触发器），再问当前生效风格的真实能力。 */
  private materialOnNow(): boolean {
    return this.systemMaterialOn && kitMaterialOn();
  }

  /**
   * 底栏项 = 生成的可用页清单，按清单顺序一页一项。
   * 唯一的运行时裁剪：本风格不提供 elevation（KIT_CAPS.elevation = false）时 Elevation 页签不出现——
   * 与 manifest 的 essentialCaps=['elevation'] 同一判据，不另立一份页面集合。
   */
  private tabs(): KitNavEntry[] {
    const out: KitNavEntry[] = [];
    for (let i = 0; i < KIT_NAV_ENTRIES.length; i++) {
      const entry: KitNavEntry = KIT_NAV_ENTRIES[i];
      if (entry.route === 'pages/Elevation' && !KIT_CAPS.elevation) {
        continue;
      }
      out.push(entry);
    }
    return out;
  }

  /** 页签下标：按 route 在 this.tabs() 里现查，选中态与内容位置因此永远同源。
   *  注意不能叫 tabIndex——CustomComponent 自带 tabIndex 属性方法（.tabIndex(n)），同名会撞「属性不可赋值给基类」。 */
  private routeIndex(route: string): number {
    const list: KitNavEntry[] = this.tabs();
    for (let i = 0; i < list.length; i++) {
      if (list[i].route === route) {
        return i;
      }
    }
    return -1;
  }

  /** 选中态判据：下标比，不按角色硬编码。 */
  private isTabActive(route: string): boolean {
    return this.activeTab === this.routeIndex(route);
  }

  /** 切风格后页签可能变少（Elevation 消失）：index 越界会让 Tabs 停在不存在的页，回落到第一项。 */
  onStyleChange(): void {
    if (this.activeTab > this.tabs().length - 1) {
      this.activeTab = 0;
    }
  }

  aboutToAppear(): void {
    // 与旧实现同一行日志（facts / 人测对证用）；页签数与生成清单项数一并打出来，便于核对「底栏项数 == nav 项数」。
    console.info('DEMO_PAGE home tabs=' + String(this.tabs().length) + ' nav=' + String(KIT_NAV_ENTRIES.length));
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private paletteLabel(): string {
    if (!KIT_CAPS.palettes || KIT_PALETTES.length === 0) {
      return 'n/a';
    }
    if (this.paletteIndex >= 0 && this.paletteIndex < KIT_PALETTES.length) {
      return KIT_PALETTES[this.paletteIndex];
    }
    return KIT_PALETTES[0];
  }

  private modeLabel(): string {
    if (this.themeMode === KitMode.Light) {
      return 'Light';
    }
    if (this.themeMode === KitMode.Dark) {
      return 'Dark';
    }
    return 'System';
  }

  /**
   * 选中态过渡时长：设置里的「减少动效」开着时归 0（只影响底栏选中态过渡）。
   * 用 demo 侧常量而不是 AppTheme.motion.duration.short4：鸿蒙包的 AppTheme 没有 motion 入口
   * （contract packages.harmony.notProvided），取 token 会让本文件在 harmony 模板下编不过。
   * 200ms = md3 motion.duration.short4（M3 官方 medium1 档）。
   */
  private tabMotionDuration(): number {
    return this.reduceMotion ? 0 : 200;
  }

  /** 页签图标：只用系统符号（逐个在 SDK 的 id_defined.json 里核对过存在性）。 */
  private tabSymbol(route: string): Resource {
    if (route === 'pages/Atoms') {
      return $r('sys.symbol.circle_grid_2x2');
    }
    if (route === 'pages/Molecules') {
      return $r('sys.symbol.square_stack_3d');
    }
    if (route === 'pages/Organisms') {
      return $r('sys.symbol.square_grid_2x2');
    }
    if (route === 'pages/Elevation') {
      return $r('sys.symbol.layer');
    }
    if (route === 'pages/MinimalInstall') {
      return $r('sys.symbol.arrow_down_circle');
    }
    return $r('sys.symbol.house');
  }

  /**
   * 底栏项（M3 navigation bar 的收窄实现）：64×32 选中指示器胶囊 + 符号 + 文字。
   * 指示器用 secondaryContainer + onSecondaryContainer（M3 官方配色位，颜色只取 token）；
   * 选中态过渡走隐式动画（.animation），「减少动效」开着时 duration 归 0 = 直接切。
   * 尺寸全部写死在本节点上：指示器 64×32 自带宽高，不靠父级撑，避免布局测量抖动。
   * 文案单行（maxTextLines: 1）：页签数由清单决定，项多时标签宁可截断也不换行撑高底栏。
   */
  @Builder
  tabBar(route: string, label: string) {
    Column({ space: AppTheme.spacing.xs }) {
      Column() {
        KitIcon({
          symbol: this.tabSymbol(route),
          iconSize: AppTheme.spacing.xl,
          tone: this.isTabActive(route) ? KitTextTone.OnSecondaryContainer : KitTextTone.OnSurfaceVariant
        })
      }
      .width(AppTheme.spacing.xxl * 2)
      .height(AppTheme.spacing.xxl)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(AppTheme.radius.full)
      .backgroundColor(this.isTabActive(route) ? this.colors().secondaryContainer : Color.Transparent)
      .animation({ duration: this.tabMotionDuration(), curve: Curve.FastOutSlowIn })

      KitText({
        content: label,
        textScale: KitTextScale.LabelSmall,
        tone: this.isTabActive(route) ? KitTextTone.OnSurface : KitTextTone.OnSurfaceVariant,
        maxTextLines: 1
      })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  /** 概览页签：不重复导航（其余页签自己就是一页），只给读数、分层说明与入口去向。 */
  @Builder
  overviewTab() {
    Column() {
      DemoPageHeader({ title: 'ArkUI Kit · 多风格组件库', showBack: false })
      Scroll() {
        Column({ space: AppTheme.spacing.md }) {
          KitText({
            content: '模式 ' + this.modeLabel() + ' · 色板 ' + this.paletteLabel() + ' · 能力 material=' +
              String(KIT_CAPS.material) + ' elevation=' + String(KIT_CAPS.elevation) +
              ' skeleton=' + String(KIT_CAPS.skeleton) + ' tooltip=' + String(KIT_CAPS.tooltip),
            textScale: KitTextScale.LabelSmall,
            tone: KitTextTone.Primary
          })
          KitText({
            content: '底栏 ' + String(this.tabs().length) + ' 项 = nav.generated 可用页 ' + String(KIT_NAV_ENTRIES.length) +
              ' 项（唯一例外：本风格不提供 elevation 时 Elevation 页签不出现）。底栏由生成物渲染，页面不再自己数页签。',
            textScale: KitTextScale.BodyMedium,
            tone: KitTextTone.OnSurfaceVariant
          })
          KitText({
            content: '分层：原子 Atoms（10 个）→ 分子 Molecules（8 个）→ 有机体 Organisms（多段）。每页一个页签；' +
              '主题、色板、减少动效与沉浸光感都在每页页头右上角的齿轮里（半模态），切页不丢、改动立即生效。',
            textScale: KitTextScale.BodyMedium,
            tone: KitTextTone.OnSurfaceVariant
          })
          KitText({
            content: 'route 仍是 pages/Home、pages/Atoms、pages/Molecules、pages/Organisms、pages/Elevation、' +
              'pages/MinimalInstall（深链可直接进单页）。',
            textScale: KitTextScale.LabelSmall,
            tone: KitTextTone.OnSurfaceVariant
          })
        }
        .width('100%')
        .padding({
          left: AppTheme.spacing.lg,
          right: AppTheme.spacing.lg,
          top: AppTheme.spacing.lg,
          bottom: AppTheme.spacing.lg
        })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 页签内容：route → 正文。页签与 route 共用同一份正文组件，页签里不显示返回（页头 showBack=false）。
   * 末位分支只是编译期穷尽（route 全部来自生成清单，不会命中），不是隐含的页面集合。
   */
  @Builder
  tabBody(route: string) {
    Column() {
      if (route === 'pages/Home') {
        this.overviewTab()
      } else if (route === 'pages/Atoms') {
        AtomsPage({ showBack: false })
      } else if (route === 'pages/Molecules') {
        MoleculesPage({ showBack: false })
      } else if (route === 'pages/Organisms') {
        OrganismsPage({ showBack: false })
      } else if (route === 'pages/Elevation') {
        ElevationLadder({ showBack: false })
      } else {
        MinimalInstallPage({ showBack: false })
      }
    }
    .width('100%')
    .height('100%')
    // barOverlap(true) 下底栏悬浮：给内容让出这条内边距，最后一屏不被盖住。
    .padding({ bottom: this.barInset })
    .backgroundColor(this.colors().surface)
  }

  build() {
    // @Entry 的 build() 根节点必须是容器组件（ArkTS 编译期约束），故外层多包一层 Column；
    // KitThemeShell 作为唯一子节点负责主题过渡，Tabs 是底栏导航主容器。
    Column() {
      KitThemeShell({ mode: this.themeMode, paletteIndex: this.paletteIndex, reduceMotion: this.reduceMotion }) {
        Tabs({ barPosition: BarPosition.End, index: this.activeTab }) {
          // 页签集合与生成清单同源：一页一项，顺序即清单顺序。
          ForEach(this.tabs(), (tab: KitNavEntry) => {
            TabContent() {
              this.tabBody(tab.route)
            }
            .tabBar(this.tabBar(tab.route, tab.title))
          }, (tab: KitNavEntry) => tab.route)
        }
        .width('100%')
        .height('100%')
        .barMode(BarMode.Fixed)
        // 旧实现只能点切换、不能左右滑，交互口径保持一致；官方底栏材质要求 vertical(false) + barOverlap(true)。
        .scrollable(false)
        .vertical(false)
        .barOverlap(true)
        // 材质开：不设模糊、背景给透明值，避免遮挡材质（官方：悬浮材质下不要再设实色背景 / 模糊）。
        // 材质关：用 token 实色背板，避免 barOverlap 露出内容形成半透明中间态。
        // 两个属性都经本页订阅的 materialOnNow() 取值：开关一改就重建，不再出现「开了材质底栏不变」。
        .barBackgroundColor(this.materialOnNow() ? Color.Transparent : this.colors().surfaceContainer)
        .barFloatingStyle(this.materialOnNow() ? kitFloatingTabBarStyle() : undefined)
        .onChange((index: number) => {
          this.activeTab = index;
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
