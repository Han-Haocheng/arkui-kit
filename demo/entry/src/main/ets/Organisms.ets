/**
 * OrganismsPage —— demo 的 ORGANISMS 页正文（11 个有机体：TopBar / Card / SectionList / Tabs /
 * NavigationRail / NavigationBar / Progress / Drawer / SideSheet / BottomSheet / Dialog）。
 *
 * 页面壳在 entry/src/main/ets/pages/Organisms.ets；route 名 pages/Organisms。
 * BottomSheet / Dialog 是浮层，挂在页面根部 Stack 上（与切成多页前的结构一致）。
 */
import { AppTheme, KitColorScheme, KitTextScale, KitTextTone, KitButtonVariant, KitCardVariant, KitSectionList, KitSection, KitTabs, KitBottomSheet, KitDialog, KitDrawer, KitSideSheet, KitNavigationRail, KitNavigationBar, KitProgressType, KitSpinner, KitSpinnerSize } from './adapters/kit.generated';
// W2a 试点（Refs #184）：这 4 个组件改经风格门面取（门面按 installed 生成、只做转交）。
// KitCard / KitTopBar 的 @BuilderParam 由门面 struct 持有并下传（cardBody / actions）。
// #200：KitProgress 改经门面取——波浪参数（waveAmplitude / trackGap / barHeight）是 md3 独有能力，
// 由门面按目标包的实际 @Prop 面转发（鸿蒙包的 KitProgress 没有这组 prop，不转发即不会编译不过）。
import { KitText, KitButton, KitTopBar, KitCard, KitProgress } from './facade.generated';
import { KIT_CAPS, KitNavItem } from './adapters/kit.generated';
import { DemoPageHeader } from './shared/DemoPageHeader';

/** 卡片正文：只用原子组合，自带 @StorageProp 保证切主题刷新。 */
@Component
struct KitCardBody {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  build() {
    Column({ space: AppTheme.spacing.sm }) {
      KitText({ content: '本周回顾', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      KitText({ content: '你记录了 12 条语音，自动合并 4 条。', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
      KitButton({
        label: '查看明细',
        variant: KitButtonVariant.Tonal,
        onTap: () => {
          const opened: boolean = AppStorage.get<boolean>('demo.detailOpen') ?? false;
          AppStorage.setOrCreate<boolean>('demo.detailOpen', !opened);
        }
      })
    }
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
export struct OrganismsPage {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State selectedItem: number = 0;
  @State tabSelected: number = 0;
  @State sheetOpen: boolean = false;
  @State dialogOpen: boolean = false;
  @State drawerModalOpen: boolean = false;
  @State sideSheetModalOpen: boolean = false;

  private items: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目'];
  private tabs: string[] = ['概览', '明细', '设置'];
  /** 页签内容行：填满内容区，页签栏悬浮在它之上——沉浸光感开着时背板透明才看得出来。 */
  private tabRows: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目', '本周共 12 条记录'];
  private sections: KitSection[] = [
    { title: '今天', items: ['语音记录 · 12:40', '离线缓存已更新'] },
    { title: '更早', items: ['发现 3 个待合并条目'] }
  ];
  /** 导航条 / 导航栏共用的一份目标数据（glyph 演示避开系统符号表依赖；真实宿主给 symbol）。 */
  private navItems: KitNavItem[] = [
    { label: '记录', glyph: '◉', badge: 3 },
    { label: '发现', glyph: '✦', badgeDot: true },
    { label: '我的', glyph: '☺' }
  ];
  @State railIndex: number = 0;
  @State barIndex: number = 1;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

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
        DemoPageHeader({ title: 'Organisms · 11 个' })
        Scroll() {
          Column({ space: AppTheme.spacing.lg }) {
            KitText({ content: 'TopBar · 返回式（页内示例，非页面页头）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            KitTopBar({
              title: '返回式顶栏',
              showBack: true,
              elevated: false,
              onBack: () => {}
            })

            KitText({ content: 'Card · elevated', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            KitCard({
              variant: KitCardVariant.Elevated,
              content: this.cardBody
            })

            KitText({ content: 'SectionList', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            KitSectionList({
              sections: this.sections,
              selected: this.items[this.selectedItem],
              onItemTap: (title: string, sectionTitle: string) => {
                this.selectedItem = title.indexOf('离线') >= 0 ? 1 : 0;
              }
            })

            KitText({ content: 'Tabs', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            KitTabs({
              tabs: this.tabs,
              activeIndex: this.tabSelected,
              onTabChange: (index: number) => {
                this.tabSelected = index;
              },
              content: this.tabContent
            })

            KitText({ content: 'NavigationRail · 折叠档 80vp（isExpanded=true → M3 展开档 256vp）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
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
                KitText({ content: '导航条只回答「去哪」：不收内容槽、不切内容、只回调 onSelect。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
              }
              .layoutWeight(1)
              .height('100%')
              .padding(AppTheme.spacing.md)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .height(200)
            .borderRadius(AppTheme.radius.lg)
            .backgroundColor(this.colors().surfaceContainerLowest)

            KitText({ content: 'NavigationBar · 底部导航（3–5 项；与 KitTabs 的差别：Tabs 切内容、这里切顶层目的地）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            KitNavigationBar({
              items: this.navItems,
              selectedIndex: this.barIndex,
              onSelect: (index: number) => {
                this.barIndex = index;
              }
            })

            KitText({ content: 'Progress · 线性确定（默认波幅 / waveAmplitude=0 直线）/ 线性不确定 / 环形确定（不确定的圆形仍用 KitSpinner）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            Column({ space: AppTheme.spacing.md }) {
              // 默认振幅：md3 = 官方 ActiveWaveAmplitude 3vp（容器高自动取 4+2x3 = 10vp）；
              // 鸿蒙包的 KitProgress 无波浪能力（KIT_CAPS.wave=false），同一调用落到官方 Progress 即直线。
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
            .width('100%')
            .alignItems(HorizontalAlign.Start)

            KitText({ content: 'Drawer · 标准 360vp 常驻（isModal=false）/ 模态（系统侧边半模态 + 材质）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            Stack({ alignContent: Alignment.Start }) {
              KitDrawer({
                open: true,
                isModal: false,
                title: '抽屉（标准档常驻）',
                content: this.drawerBody
              })
            }
            .width('100%')
            .height(220)
            .borderRadius(AppTheme.radius.lg)
            .backgroundColor(this.colors().surfaceContainerLowest)

            KitText({ content: 'SideSheet · 标准常驻右侧 / 模态（系统侧边半模态 + 材质；宽度 240~400，默认 320）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            Stack({ alignContent: Alignment.End }) {
              KitSideSheet({
                open: true,
                isModal: false,
                title: '侧板（标准档常驻）',
                content: this.sideSheetBody
              })
            }
            .width('100%')
            .height(220)
            .borderRadius(AppTheme.radius.lg)
            .backgroundColor(this.colors().surfaceContainerLowest)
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

            KitText({ content: 'BottomSheet / Dialog', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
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
