/**
 * Home —— demo 主容器：底栏 Tabs 导航（#119），#162 起全部经适配层。
 *
 * route 名 pages/Home，是 main_pages.json 的第 0 项（启动页）。底栏 4 项，用 TabContent.tabBar(builder)
 * 自绘（系统符号 + 文字，选中态取 primary），不塞满（3–5 个）。
 *
 * 底栏材质（沉浸光感）：能力与实现在适配层的 kitMaterialOn / kitFloatingTabBarStyle（md3 走 AppMaterial
 * 门面，鸿蒙包无 AppMaterial → 恒 false，回落 token 实色背板）。官方生效条件是 barPosition(End) +
 * vertical(false) + barOverlap(true) 三条件同时满足；**材质是否真的出观感只能人测**（本笔未在任何设备上验收）。
 *
 * 裁剪（#162）：Elevation 页签按 KIT_CAPS.elevation 渲染——鸿蒙包不提供 elevation（contract notProvided），
 * 该页签与 pages/Elevation 在鸿蒙风格下都不出现（后者由 pages.manifest.json 的 essentialCaps 移出路由）。
 * 主容器**不 import** Elevation 正文（demo/ElevationLadder.ets）：正文只在 pages/Elevation 里渲染，本页签只留
 * 一行提示 + 复用页内已有的路由入口 this.open。静态 import 会把那份正文拉进每个风格的编译图，缺其依赖的风格编不过。
 *
 * 设置自成一页：正文是 shared/SettingsPanel.ets（与页头齿轮半模态同一份），状态落在 AppStorage 的 demo.*，
 * 各页根 KitThemeShell 消费它，切页不丢、改动立即生效。
 */
import {
  AppTheme,
  KIT_CAPS,
  KIT_PALETTES,
  KitButtonVariant,
  KitColorScheme,
  KitMode,
  KitTextScale,
  KitTextTone,
  KitThemeShell,
  kitFloatingTabBarStyle,
  kitMaterialOn
} from '../adapters/kit.generated';
// 组件改从门面取（W2b）：门面是风格无关的中性接口，换装风格只换生成物、不改页面。
// 类型 / 枚举 / 适配层自有成员仍从适配层取——枚举的两包映射由 core 的 kitModeTo* 与门面的 <Enum>To<Prefix> 承担。
import { KitButton, KitIcon, KitText } from '../facade.generated';
import { BusinessError } from '@kit.BasicServicesKit';
import { DemoPageHeader } from '../shared/DemoPageHeader';
import { SettingsPanel } from '../shared/SettingsPanel';
import { MinimalInstallPage } from '../MinimalInstallBody';

interface DemoRoute {
  label: string;
  desc: string;
  url: string;
}

@Entry
@Component
struct Home {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 全局设置：主题模式（设置页 / 页头半模态写入），根节点 KitThemeShell 消费并负责过渡。 */
  @StorageLink('demo.themeMode') themeMode: KitMode = KitMode.System;
  /** 全局设置：减少动效 —— 只把主题壳的 duration 置 0，不改 motion token。 */
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;
  /** 全局设置：色板下标，根节点 KitThemeShell 消费并负责过渡（KIT_CAPS.palettes 为 false 时恒 0）。 */
  @StorageLink('demo.paletteIndex') paletteIndex: number = 0;
  /** 当前页签：底栏自绘项读它决定选中态，点页签由 Tabs.onChange 回写。 */
  @State activeTab: number = 0;

  /** barOverlap(true) 下底栏悬浮在内容之上，TabContent 末尾留出这个内边距，最后一屏不被盖住。 */
  private barInset: number = 76;

  private routes: DemoRoute[] = [
    { label: 'Atoms · 10 个', desc: '文字 / 按钮 / 图标 / 角标 / 加载 / 分隔线 / 开关 / 复选 / 单选 / 滑块', url: 'pages/Atoms' },
    { label: 'Molecules · 8 个', desc: '列表行 / 搜索框 / 卡片头 / 表单字段 / 分段控制 / 芯片 / 轻提示 / 菜单', url: 'pages/Molecules' },
    { label: 'Organisms · 11 个', desc: '顶栏 / 卡片 / 分区列表 / 页签 / 导航条 / 导航栏 / 进度 / 抽屉 / 侧板 / 底部弹层 / 对话框', url: 'pages/Organisms' }
  ];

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
   * 页签的「内容位置」：必须与 build() 里 TabContent 的实际顺序同源。
   * Elevation 页签按 KIT_CAPS.elevation 裁剪（鸿蒙风格不提供 elevation），裁掉后后面两项的位置整体前移一位。
   * 旧实现把位置写死成 0/1/2/3，鸿蒙下「设置 / 最小接入」两项的内容位置与栏项编号错开一位，
   * 表现是点开设置页后底栏没有任何一项显示选中（选中态错位，不是延迟）。本函数是唯一真源。
   */
  private tabPosition(role: string): number {
    if (role === 'elevation') {
      return 1;
    }
    if (role === 'settings') {
      return KIT_CAPS.elevation ? 2 : 1;
    }
    if (role === 'minimal') {
      return KIT_CAPS.elevation ? 3 : 2;
    }
    return 0;
  }

  /** 选中态判据：按内容位置比，不按角色硬编码。 */
  private isTabActive(role: string): boolean {
    return this.activeTab === this.tabPosition(role);
  }

  /**
   * 选中态过渡时长：设置页的「减少动效」开着时归 0（只影响底栏选中态过渡）。
   * 用 demo 侧常量而不是 AppTheme.motion.duration.short4：鸿蒙包的 AppTheme 没有 motion 入口
   * （contract packages.harmony.notProvided），取 token 会让本文件在 harmony 模板下编不过。
   * 200ms = md3 motion.duration.short4（M3 官方 medium1 档）。
   */
  private tabMotionDuration(): number {
    return this.reduceMotion ? 0 : 200;
  }

  /** 页签图标：只用系统符号（逐个在 SDK 的 id_defined.json 里核对过存在性）。 */
  private tabSymbol(role: string): Resource {
    if (role === 'elevation') {
      return $r('sys.symbol.layer');
    }
    if (role === 'settings') {
      return $r('sys.symbol.gearshape');
    }
    if (role === 'minimal') {
      return $r('sys.symbol.arrow_down_circle');
    }
    return $r('sys.symbol.square_grid_2x2');
  }

  private open(url: string): void {
    console.info('DEMO_NAV ' + url);
    this.getUIContext().getRouter().pushUrl({ url: url }).then(() => {
      console.info('DEMO_NAV ok ' + url);
    }).catch((err: BusinessError) => {
      // 失败必须可见：pushUrl 失败时界面零反馈（就是「进不去其他页」的观感）。
      const detail: string = 'code=' + String(err.code) + ' ' + err.message;
      console.error('DEMO_NAV fail ' + url + ' ' + detail);
      this.getUIContext().getPromptAction().showToast({
        message: '打开 ' + url + ' 失败：' + detail,
        duration: 3000
      });
    });
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE home tabs');
  }

  /**
   * 底栏项（M3 navigation bar 的收窄实现）：64×32 选中指示器胶囊 + 符号 + 文字。
   * 指示器用 secondaryContainer + onSecondaryContainer（M3 官方配色位，颜色只取 token）；
   * 选中态过渡走隐式动画（.animation），「减少动效」开着时 duration 归 0 = 直接切。
   * 尺寸全部写死在本节点上：指示器 64×32 自带宽高，不靠父级撑，避免布局测量抖动。
   */
  @Builder
  tabBar(role: string, label: string) {
    Column({ space: AppTheme.spacing.xs }) {
      Column() {
        KitIcon({
          symbol: this.tabSymbol(role),
          iconSize: AppTheme.spacing.xl,
          tone: this.isTabActive(role) ? KitTextTone.OnSecondaryContainer : KitTextTone.OnSurfaceVariant
        })
      }
      .width(AppTheme.spacing.xxl * 2)
      .height(AppTheme.spacing.xxl)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(AppTheme.radius.full)
      .backgroundColor(this.isTabActive(role) ? this.colors().secondaryContainer : Color.Transparent)
      .animation({ duration: this.tabMotionDuration(), curve: Curve.FastOutSlowIn })

      KitText({
        content: label,
        textScale: KitTextScale.LabelSmall,
        tone: this.isTabActive(role) ? KitTextTone.OnSurface : KitTextTone.OnSurfaceVariant
      })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  /** 页签 0：组件分组（按种类分页，各页仍是 route）。 */
  @Builder
  groupList() {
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
            content: '底栏四页：组件分组 / Elevation / 设置 / 最小接入。色板、模式、减少动效与沉浸光感都在「设置」里，切页不丢；风格由构建期的适配层决定，不在运行时切换。',
            textScale: KitTextScale.BodyMedium,
            tone: KitTextTone.OnSurfaceVariant
          })
          ForEach(this.routes, (item: DemoRoute) => {
            Column({ space: AppTheme.spacing.xs }) {
              KitButton({
                label: item.label,
                variant: KitButtonVariant.Filled,
                fullWidth: true,
                onTap: () => {
                  this.open(item.url);
                }
              })
              KitText({ content: item.desc, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          }, (item: DemoRoute) => item.url)
        }
        .width('100%')
        .padding({
          left: AppTheme.spacing.lg,
          right: AppTheme.spacing.lg,
          top: AppTheme.spacing.lg,
          bottom: this.barInset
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
    .backgroundColor(this.colors().surface)
  }

  /** 页签 1：Elevation 六档的正文在 pages/Elevation 页里（demo/ElevationLadder.ets），本页签只留一行提示 +
   *  一个跳转（复用页内已有的 this.open，不新增依赖）：主容器若静态 import 那份正文，就会把它「只有 md3 包
   *  提供」的依赖拉进每个风格的编译图，缺它的风格直接编不过（routes 裁剪救不了，ArkTS 按可达源集编译）。
   *  鸿蒙风格不提供 elevation（KIT_CAPS.elevation = false），该页签不渲染。 */
  @Builder
  elevationTab() {
    Column() {
      DemoPageHeader({ title: 'Elevation', showBack: false })
      Scroll() {
        Column({ space: AppTheme.spacing.md }) {
          KitText({
            content: 'Elevation 六档见 Elevation 页。',
            textScale: KitTextScale.BodyMedium,
            tone: KitTextTone.OnSurfaceVariant
          })
          KitButton({
            label: '打开 Elevation 页',
            variant: KitButtonVariant.Filled,
            fullWidth: true,
            onTap: () => {
              this.open('pages/Elevation');
            }
          })
        }
        .width('100%')
        .padding({
          left: AppTheme.spacing.lg,
          right: AppTheme.spacing.lg,
          top: AppTheme.spacing.lg,
          bottom: this.barInset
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
    .backgroundColor(this.colors().surface)
  }

  /** 页签 2：设置自成一页（与页头齿轮半模态同一份 SettingsPanel）。 */
  @Builder
  settingsTab() {
    Column() {
      DemoPageHeader({ title: '设置', showBack: false })
      Scroll() {
        Column() {
          SettingsPanel()
        }
        .width('100%')
        .padding({
          left: AppTheme.spacing.lg,
          right: AppTheme.spacing.lg,
          top: AppTheme.spacing.lg,
          bottom: this.barInset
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
    .backgroundColor(this.colors().surface)
  }

  /** 末位页签：最小接入 —— 顶栏沿用 KitTopBar（标题 + 设置入口），正文复用 MinimalInstallPage，页签里不切模式。 */
  @Builder
  minimalTab() {
    Column() {
      DemoPageHeader({ title: '最小接入', showBack: false })
      MinimalInstallPage()
    }
    .width('100%')
    .height('100%')
    .padding({ bottom: this.barInset })
    .backgroundColor(this.colors().surface)
  }

  build() {
    // @Entry 的 build() 根节点必须是容器组件（ArkTS 编译期约束），故外层多包一层 Column；
    // KitThemeShell 作为唯一子节点负责主题过渡，Tabs 是底栏导航主容器。
    Column() {
      KitThemeShell({ mode: this.themeMode, paletteIndex: this.paletteIndex, reduceMotion: this.reduceMotion }) {
        Tabs({ barPosition: BarPosition.End, index: this.activeTab }) {
          TabContent() {
            this.groupList()
          }
          .tabBar(this.tabBar('group', '组件'))

          if (KIT_CAPS.elevation) {
            TabContent() {
              this.elevationTab()
            }
            .tabBar(this.tabBar('elevation', 'Elevation'))
          }

          TabContent() {
            this.settingsTab()
          }
          .tabBar(this.tabBar('settings', '设置'))

          TabContent() {
            this.minimalTab()
          }
          .tabBar(this.tabBar('minimal', '最小接入'))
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
        .barBackgroundColor(kitMaterialOn() ? Color.Transparent : this.colors().surfaceContainer)
        .barFloatingStyle(kitFloatingTabBarStyle())
        .onChange((index: number) => {
          this.activeTab = index;
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
