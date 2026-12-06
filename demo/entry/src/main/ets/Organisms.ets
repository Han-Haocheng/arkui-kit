/**
 * OrganismsPage —— demo 的 ORGANISMS 页正文（TopBar / Card / SectionList / Tabs /
 * NavigationRail / NavigationBar / Progress / Drawer / SideSheet / BottomSheet / Dialog）。
 *
 * #204 P1-4（分段统一 / 去过载）：
 * - 11 段原来全平铺、无分段容器 → 每段改用 shared/DemoSection（统一段标题样式 + 段容器 + 段间距），
 *   浮层类统一收到「模态浮层」一段（原来抽屉 / 侧板 / 底部弹层 / 对话框的按钮散在两处）；
 * - 三块固定高（rail 200vp、抽屉台 220vp、侧板台 220vp）改为 constraintSize({ minHeight }):
 *   有界舞台的下限保留（抽屉 / 侧板本体按 100% 高铺满父容器，父容器必须有界，否则退化成 0 高），
 *   但内容高于下限时舞台跟着长高，不再裁切——即「固定高 → 自适应 + 下限」；
 * - 单段实例数 ≤4。
 *
 * 页面壳在 entry/src/main/ets/pages/Organisms.ets；route 名 pages/Organisms。
 * BottomSheet / Dialog 是浮层，挂在页面根部 Stack 上（与切成多页前的结构一致）。
 */
// 主题 / 枚举 / 能力表仍走适配层；组件与「中性数据接口」经风格门面取。
import { AppTheme, KIT_CAPS, KitButtonVariant, KitCardVariant, KitColorScheme, KitProgressType, KitSpinnerSize, KitTextScale, KitTextTone } from './adapters/kit.generated';
// 门面按 installed 生成、只做转交：@BuilderParam（cardBody / actions / content）由门面 struct 持有并下传；
// 异形组件的 props 用 core 的中性数据接口（KitSectionData / KitNavItemData），不再依赖某一包的数组类型；
// #200 的波浪参数（waveAmplitude / trackGap / barHeight）由门面按目标包实际 @Prop 面转发。
import { KitBottomSheet, KitButton, KitCard, KitDialog, KitDrawer, KitNavigationBar, KitNavigationRail, KitProgress, KitSectionList, KitSideSheet, KitSpinner, KitTabs, KitText, KitTopBar, KitNavItemData, KitSectionData } from './facade.generated';
import { DemoPageHeader } from './shared/DemoPageHeader';
import { DemoSection } from './shared/DemoSection';

/** 卡片正文：只用原子组合，自带 @StorageProp 保证切主题刷新。 */
@Component
struct KitCardBody {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 明细开关：用 @StorageLink 写回 AppStorage，页面侧读同一个键决定明细块显隐（不是只写不读的假开关）。 */
  @StorageLink('demo.detailOpen') detailOpen: boolean = false;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  build() {
    Column({ space: AppTheme.spacing.sm }) {
      KitText({ content: '本周回顾', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      KitText({ content: '你记录了 12 条语音，自动合并 4 条。', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
      KitButton({
        label: this.detailOpen ? '收起明细' : '查看明细',
        variant: KitButtonVariant.Tonal,
        onTap: () => {
          this.detailOpen = !this.detailOpen;
        }
      })
    }
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
export struct OrganismsPage {
  /** 页头是否显示返回：本正文也被底栏页签复用，页签里不显示返回。 */
  @Prop showBack: boolean = true;
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State selectedItem: number = 0;
  @State tabSelected: number = 0;
  @State sheetOpen: boolean = false;
  @State dialogOpen: boolean = false;
  @State drawerModalOpen: boolean = false;
  @State sideSheetModalOpen: boolean = false;
  /** 卡片里「查看明细」写的键：本页真的读它决定明细块显隐（原来只写不读 = 假开关）。 */
  @StorageProp('demo.detailOpen') detailOpen: boolean = false;

  private items: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目'];
  private tabs: string[] = ['概览', '明细', '设置'];
  /** 页签内容行：填满内容区，页签栏悬浮在它之上——沉浸光感开着时背板透明才看得出来。 */
  private tabRows: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目', '本周共 12 条记录'];
  private sections: KitSectionData[] = [
    { title: '今天', items: ['语音记录 · 12:40', '离线缓存已更新'] },
    { title: '更早', items: ['发现 3 个待合并条目'] }
  ];
  /** 导航条 / 导航栏共用的一份目标数据（glyph 演示避开系统符号表依赖；真实宿主给 symbol）。 */
  private navItems: KitNavItemData[] = [
    { label: '记录', glyph: '◉', badge: 3 },
    { label: '发现', glyph: '✦', badgeDot: true },
    { label: '我的', glyph: '☺' }
  ];
  @State railIndex: number = 0;
  @State barIndex: number = 1;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 面板舞台的最小高：抽屉 / 侧板本体按 100% 高铺满父容器，父容器必须有界（下限即演示观感的下限）。 */
  private panelStageMinHeight: number = 220;
  /** rail 演示区下限：内容（导航栏 + 说明列）高于它时跟着长高。 */
  private railStageMinHeight: number = 200;

  @Builder
  cardBody() {
    KitCardBody()
  }

  @Builder
  tabContent() {
    Column({ space: AppTheme.spacing.sm }) {
      KitText({ content: '当前标签页内容（用 @BuilderParam 注入）', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
      ForEach(this.tabRows, (row: string) => {
        Row() {
          KitText({ content: row, textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
        }
        .width('100%')
        .height(48)
        .constraintSize({ minHeight: 48 })
        .padding({ left: AppTheme.spacing.md, right: AppTheme.spacing.md })
        .borderRadius(AppTheme.radius.md)
        .backgroundColor(this.colors().secondaryContainer)
        .alignItems(VerticalAlign.Center)
      }, (row: string) => row)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  sheetContent() {
    KitText({ content: '底部弹层内容：这里通常放操作列表或设置项。', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
  }

  @Builder
  drawerBody() {
    Column({ space: AppTheme.spacing.sm }) {
      KitText({ content: '抽屉内容槽：导航项由宿主自己放，组件不收导航数据、不实现路由。', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
      KitText({ content: '标准档常驻侧栏（无遮罩）；模态档 scrim + 滑入。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    }
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  sideSheetBody() {
    Column({ space: AppTheme.spacing.sm }) {
      KitText({ content: '侧板内容槽：放当前页的次要内容（设置 / 详情）。', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
      KitText({ content: '宽度可在 240~400 之间配，默认 320；上限是 M3 官方 Max-width。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    }
    .alignItems(HorizontalAlign.Start)
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE organisms');
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        DemoPageHeader({ title: 'Organisms · 11 个', showBack: this.showBack })
        Scroll() {
          Column({ space: AppTheme.spacing.md }) {
            DemoSection({ title: 'TopBar · 标题式', hint: '页签内没有可退的页面栈，故不显示返回。' }) {
              KitTopBar({
                title: '标题式顶栏',
                showBack: false,
                elevated: false
              })
            }

            DemoSection({ title: 'Card · elevated' }) {
              KitCard({
                variant: KitCardVariant.Elevated,
                content: this.cardBody
              })
            }

            DemoSection({ title: 'SectionList' }) {
              KitSectionList({
                sections: this.sections,
                selected: this.items[this.selectedItem],
                onItemTap: (title: string, sectionTitle: string) => {
                  this.selectedItem = title.indexOf('离线') >= 0 ? 1 : 0;
                }
              })
              // 「查看明细」开关的读取方：demo.detailOpen 为 true 时真的多出一块明细（不是只写不读的假开关）。
              if (this.detailOpen) {
                Column({ space: AppTheme.spacing.xs }) {
                  KitText({ content: '明细 · 3 条（demo.detailOpen = true）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
                  ForEach(this.items, (row: string) => {
                    KitText({ content: '· ' + row, textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
                  }, (row: string) => row)
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
              }
            }

            DemoSection({ title: 'Tabs' }) {
              KitTabs({
                tabs: this.tabs,
                activeIndex: this.tabSelected,
                onTabChange: (index: number) => {
                  this.tabSelected = index;
                },
                content: this.tabContent
              })
            }

            DemoSection({
              title: 'NavigationRail · 折叠档 80vp',
              hint: 'isExpanded=true → M3 展开档 256vp；导航只回答「去哪」，不收内容槽、不切内容、只回调 onSelect。'
            }) {
              Row({ space: AppTheme.spacing.md }) {
                KitNavigationRail({
                  items: this.navItems,
                  selectedIndex: this.railIndex,
                  onSelect: (index: number) => {
                    this.railIndex = index;
                  }
                })
                Column({ space: AppTheme.spacing.xs }) {
                  KitText({ content: '内容区（由调用方放）', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
                  KitText({ content: '下方演示台高度随内容自适应，下限 200vp。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
                }
                .layoutWeight(1)
                .padding(AppTheme.spacing.md)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .constraintSize({ minHeight: this.railStageMinHeight })
              .borderRadius(AppTheme.radius.lg)
              .backgroundColor(this.colors().surfaceContainerLowest)
            }

            DemoSection({ title: 'NavigationBar · 底部导航', hint: '3–5 项；与 KitTabs 的差别：Tabs 切内容、这里切顶层目的地。' }) {
              KitNavigationBar({
                items: this.navItems,
                selectedIndex: this.barIndex,
                onSelect: (index: number) => {
                  this.barIndex = index;
                }
              })
            }

            DemoSection({
              title: 'Progress · 线性确定 / 波浪 / 直线 / 不确定 / 环形',
              hint: '默认波幅：md3 = 官方 ActiveWaveAmplitude 3vp（容器高自动取 4+2x3 = 10vp）；鸿蒙包的 KitProgress 无波浪能力（KIT_CAPS.wave=false），同一调用落到官方 Progress 即直线。'
            }) {
              KitProgress({ value: 0.4, type: KitProgressType.Linear })
              if (KIT_CAPS.wave) {
                KitText({ content: '↓ waveAmplitude = 0（直线，与波浪同一 value 便于人眼对比）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
              }
              // amplitude=0：显式关掉波浪，容器高自动回到轨道厚 4vp（与加波浪前逐像素一致）。
              KitProgress({ value: 0.4, type: KitProgressType.Linear, waveAmplitude: 0 })
              KitProgress({ type: KitProgressType.LinearIndeterminate })
              Row({ space: AppTheme.spacing.lg }) {
                KitProgress({ value: 0.65, type: KitProgressType.Ring })
                KitSpinner({ spinnerSize: KitSpinnerSize.Large })
              }
              .alignItems(VerticalAlign.Center)
            }

            DemoSection({ title: 'Drawer · 标准 360vp 常驻（isModal=false）' }) {
              Stack({ alignContent: Alignment.Start }) {
                KitDrawer({
                  open: true,
                  isModal: false,
                  title: '抽屉（标准档常驻）',
                  content: this.drawerBody
                })
              }
              .width('100%')
              .constraintSize({ minHeight: this.panelStageMinHeight })
              .borderRadius(AppTheme.radius.lg)
              .backgroundColor(this.colors().surfaceContainerLowest)
            }

            DemoSection({ title: 'SideSheet · 标准常驻右侧', hint: '宽度 240~400，默认 320；模态档由系统侧边半模态 + 材质承载。' }) {
              Stack({ alignContent: Alignment.End }) {
                KitSideSheet({
                  open: true,
                  isModal: false,
                  title: '侧板（标准档常驻）',
                  content: this.sideSheetBody
                })
              }
              .width('100%')
              .constraintSize({ minHeight: this.panelStageMinHeight })
              .borderRadius(AppTheme.radius.lg)
              .backgroundColor(this.colors().surfaceContainerLowest)
            }

            DemoSection({
              title: '模态浮层 · 抽屉 / 侧板 / 底部弹层 / 对话框',
              hint: '四者都由组件自己接管遮罩、滑入与关闭，宿主只翻布尔开关。'
            }) {
              Row({ space: AppTheme.spacing.md }) {
                KitButton({
                  label: '打开抽屉（模态）',
                  variant: KitButtonVariant.Tonal,
                  onTap: () => {
                    this.drawerModalOpen = true;
                  }
                })
                KitButton({
                  label: '打开侧板（模态）',
                  variant: KitButtonVariant.Outlined,
                  onTap: () => {
                    this.sideSheetModalOpen = true;
                  }
                })
              }
              .width('100%')
              Row({ space: AppTheme.spacing.md }) {
                KitButton({
                  label: '打开底部弹层',
                  variant: KitButtonVariant.Tonal,
                  onTap: () => {
                    this.sheetOpen = true;
                  }
                })
                KitButton({
                  label: '打开对话框',
                  variant: KitButtonVariant.Outlined,
                  onTap: () => {
                    this.dialogOpen = true;
                  }
                })
              }
              .width('100%')
            }
          }
          .width('100%')
          .padding(AppTheme.spacing.lg)
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
        .backgroundColor(this.colors().surface)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.colors().surface)

      KitDrawer({
        open: this.drawerModalOpen,
        isModal: true,
        title: '模态抽屉',
        content: this.drawerBody,
        onClose: () => {
          this.drawerModalOpen = false;
        }
      })
      KitSideSheet({
        open: this.sideSheetModalOpen,
        isModal: true,
        title: '模态侧板',
        content: this.sideSheetBody,
        onClose: () => {
          this.sideSheetModalOpen = false;
        }
      })
      KitBottomSheet({
        visible: this.sheetOpen,
        title: '操作',
        content: this.sheetContent,
        onClose: () => {
          this.sheetOpen = false;
        }
      })
      KitDialog({
        visible: this.dialogOpen,
        title: '删除这条记录？',
        message: '删除后无法恢复。',
        confirmLabel: '删除',
        cancelLabel: '取消',
        onConfirm: () => {
          this.dialogOpen = false;
        },
        onCancel: () => {
          this.dialogOpen = false;
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors().surface)
  }
}
