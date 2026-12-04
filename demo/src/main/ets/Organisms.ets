/**
 * OrganismsPage —— demo 的 ORGANISMS 页正文（6 个有机体：TopBar / Card / SectionList / Tabs /
 * BottomSheet / Dialog）。
 *
 * 页面壳在 entry/src/main/ets/pages/Organisms.ets；route 名 pages/Organisms。
 * BottomSheet / Dialog 是浮层，挂在页面根部 Stack 上（与切成多页前的结构一致）。
 */
import { AppTheme, Md3ColorScheme, KitText, KitTextScale, KitTextTone, KitButton, KitButtonVariant, KitTopBar, KitCard, KitCardVariant, KitSectionList, KitSection, KitTabs, KitBottomSheet, KitDialog, MaterialRole } from '@arkui-kit/md3';
import { DemoPageHeader } from './shared/DemoPageHeader';

/** 卡片正文：只用原子组合，自带 @StorageProp 保证切主题刷新。 */
@Component
struct KitCardBody {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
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

  private items: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目'];
  private tabs: string[] = ['概览', '明细', '设置'];
  /** 页签内容行：填满内容区，页签栏悬浮在它之上——沉浸光感开着时背板透明才看得出来。 */
  private tabRows: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目', '本周共 12 条记录'];
  private sections: KitSection[] = [
    { title: '今天', items: ['语音记录 · 12:40', '离线缓存已更新'] },
    { title: '更早', items: ['发现 3 个待合并条目'] }
  ];

  private colors(): Md3ColorScheme {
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

  aboutToAppear(): void {
    console.info('DEMO_PAGE organisms');
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        DemoPageHeader({ title: 'Organisms · 6 个' })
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
              // 材质档位：是否真生效由 AppMaterial（supported && isEnabled）决定，关掉即回落 token 外观。
              material: MaterialRole.Regular,
              onTabChange: (index: number) => {
                this.tabSelected = index;
              },
              content: this.tabContent
            })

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
