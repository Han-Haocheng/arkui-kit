/**
 * OrganismsPage —— demo 的 ORGANISMS 页正文（6 个有机体：TopBar / Card / SectionList / Tabs /
 * BottomSheet / Dialog）。
 *
 * 页面壳在 entry/src/main/ets/pages/Organisms.ets；route 名 pages/Organisms。
 * BottomSheet / Dialog 是浮层，挂在页面根部 Stack 上（与切成多页前的结构一致）。
 */
import { AppTheme, Md3ColorScheme, Md3Text, Md3TextScale, Md3TextTone, Md3Button, Md3ButtonVariant, Md3TopBar, Md3Card, Md3CardVariant, Md3SectionList, Md3Section, Md3Tabs, Md3BottomSheet, Md3Dialog } from '@arkui-kit/md3';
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
      Md3Text({ content: '本周回顾', textScale: Md3TextScale.TitleMedium, tone: Md3TextTone.OnSurface })
      Md3Text({ content: '你记录了 12 条语音，自动合并 4 条。', textScale: Md3TextScale.BodyMedium, tone: Md3TextTone.OnSurfaceVariant })
      Md3Button({
        label: '查看明细',
        variant: Md3ButtonVariant.Tonal,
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
  private sections: Md3Section[] = [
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
    Md3Text({ content: '当前标签页内容（用 @BuilderParam 注入）', textScale: Md3TextScale.BodyMedium, tone: Md3TextTone.OnSurfaceVariant })
  }

  @Builder
  sheetContent() {
    Md3Text({ content: '底部弹层内容：这里通常放操作列表或设置项。', textScale: Md3TextScale.BodyMedium, tone: Md3TextTone.OnSurfaceVariant })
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
            Md3Text({ content: 'TopBar · 返回式（页内示例，非页面页头）', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
            Md3TopBar({
              title: '返回式顶栏',
              showBack: true,
              elevated: false,
              onBack: () => {}
            })

            Md3Text({ content: 'Card · elevated', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
            Md3Card({
              variant: Md3CardVariant.Elevated,
              content: this.cardBody
            })

            Md3Text({ content: 'SectionList', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
            Md3SectionList({
              sections: this.sections,
              selected: this.items[this.selectedItem],
              onItemTap: (title: string, sectionTitle: string) => {
                this.selectedItem = title.indexOf('离线') >= 0 ? 1 : 0;
              }
            })

            Md3Text({ content: 'Tabs', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
            Md3Tabs({
              tabs: this.tabs,
              activeIndex: this.tabSelected,
              onTabChange: (index: number) => {
                this.tabSelected = index;
              },
              content: this.tabContent
            })

            Md3Text({ content: 'BottomSheet / Dialog', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
            Row({ space: AppTheme.spacing.md }) {
              Md3Button({
                label: '打开底部弹层',
                variant: Md3ButtonVariant.Tonal,
                onTap: () => {
                  this.sheetOpen = true;
                }
              })
              Md3Button({
                label: '打开对话框',
                variant: Md3ButtonVariant.Outlined,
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

      Md3BottomSheet({
        visible: this.sheetOpen,
        title: '操作',
        content: this.sheetContent,
        onClose: () => {
          this.sheetOpen = false;
        }
      })
      Md3Dialog({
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
