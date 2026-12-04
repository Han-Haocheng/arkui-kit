/**
 * MoleculesPage —— demo 的 MOLECULES 页正文（6 个分子：ListItem / EmptyState / SearchField /
 * CardHeader / FormField / SegmentedControl）。
 *
 * 页面壳在 entry/src/main/ets/pages/Molecules.ets；route 名 pages/Molecules。
 */
import { AppTheme, Md3ColorScheme, KitText, KitTextScale, KitTextTone, KitListItem, KitEmptyState, KitSearchField, KitCardHeader, KitFormField, KitSegmentedControl } from '@arkui-kit/md3';
import { DemoPageHeader } from './shared/DemoPageHeader';

@Component
export struct MoleculesPage {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State selectedItem: number = 0;
  @State query: string = '';
  @State formValue: string = '';
  @State segment: number = 0;

  private items: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目'];
  private subtitles: string[] = ['已转写 1 分 12 秒', '共 24 MB，可离线使用', '点按合并为一个条目'];
  private segments: string[] = ['全部', '进行中', '已完成'];

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE molecules');
  }

  build() {
    Column() {
      DemoPageHeader({ title: 'Molecules · 6 个' })
      Scroll() {
        Column({ space: AppTheme.spacing.lg }) {
          KitText({ content: 'ListItem · 双行 + selected', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Column() {
            KitListItem({
              title: this.items[0],
              subtitle: this.subtitles[0],
              trailing: '1 项',
              selected: this.selectedItem === 0,
              onItemTap: () => {
                this.selectedItem = 0;
              }
            })
            KitListItem({
              title: this.items[1],
              subtitle: this.subtitles[1],
              trailing: '1 项',
              selected: this.selectedItem === 1,
              onItemTap: () => {
                this.selectedItem = 1;
              }
            })
          }
          .width('100%')
          .backgroundColor(this.colors().surfaceContainer)
          .borderRadius(AppTheme.radius.lg)
          .clip(true)

          KitText({ content: 'SearchField', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitSearchField({
            placeholder: '搜索记录',
            value: this.query,
            onChange: (next: string) => {
              this.query = next;
            },
            onSubmit: () => {},
            onClear: () => {
              this.query = '';
            }
          })

          KitText({ content: 'CardHeader', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitCardHeader({
            title: '本周回顾',
            subtitle: '12 条语音 · 4 条合并',
            badgeCount: 4,
            actionLabel: '全部',
            onAction: () => {}
          })

          KitText({ content: 'FormField', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitFormField({
            label: '标题',
            value: this.formValue,
            placeholder: '给这条记录起个名字',
            helper: '最多 30 个字',
            error: this.formValue.length > 30 ? '标题过长' : '',
            onChange: (next: string) => {
              this.formValue = next;
            }
          })

          KitText({ content: 'SegmentedControl · 三段', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitSegmentedControl({
            items: this.segments,
            selectedIndex: this.segment,
            onSelect: (index: number) => {
              this.segment = index;
            }
          })

          KitText({ content: 'EmptyState · compact', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitEmptyState({
            title: '还没有记录',
            description: '长按主界面的麦克风开始第一条语音记录。',
            actionLabel: '开始录制',
            compact: true,
            onAction: () => {
              this.selectedItem = 0;
            }
          })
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
  }
}
