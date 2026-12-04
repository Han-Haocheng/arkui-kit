/**
 * MoleculesPage —— demo 的 MOLECULES 页正文（10 个分子：ListItem / EmptyState / SearchField /
 * CardHeader / FormField / SegmentedControl / Chip / Snackbar / Tooltip / Menu）。
 *
 * 页面壳在 entry/src/main/ets/pages/Molecules.ets；route 名 pages/Molecules。
 * Snackbar / Menu 需要绝对定位，故根节点用 Stack（Snackbar 贴底、Menu 按 anchorY 落位）。
 */
import { AppTheme, KitColorScheme, KitText, KitTextScale, KitTextTone, KitListItem, KitEmptyState, KitSearchField, KitCardHeader, KitFormField, KitSegmentedControl, KitButton, KitButtonVariant, KitChip, KitChipVariant, KitMenu, KitMenuItem, KitSnackbar, KitTooltip, KitTooltipPosition } from '@arkui-kit/md3';
import { DemoPageHeader } from './shared/DemoPageHeader';

@Component
export struct MoleculesPage {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State selectedItem: number = 0;
  @State query: string = '';
  @State formValue: string = '';
  @State segment: number = 0;
  /** filter chip 的选中态由页面持有（组件只上报意图，H3）。 */
  @State filterVoice: boolean = true;
  @State filterOffline: boolean = false;
  /** Snackbar：show + duration 都由页面持有；组件到点只回调 onHide。 */
  @State snackShow: boolean = false;
  @State snackDuration: number = 4000;
  @State menuShow: boolean = false;
  @State menuChoice: number = 0;

  private items: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目'];
  private subtitles: string[] = ['已转写 1 分 12 秒', '共 24 MB，可离线使用', '点按合并为一个条目'];
  private segments: string[] = ['全部', '进行中', '已完成'];

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE molecules');
  }

  /** 菜单项是纯数据（KitMenuItem），选中态由页面 menuChoice 驱动。 */
  private menuItems(): KitMenuItem[] {
    const copy: KitMenuItem = { label: '复制', selected: this.menuChoice === 0 };
    const paste: KitMenuItem = { label: '粘贴', selected: this.menuChoice === 1, divider: true };
    const share: KitMenuItem = { label: '分享', selected: this.menuChoice === 2, divider: true };
    const remove: KitMenuItem = { label: '删除（不可用）', disabled: true, divider: true };
    return [copy, paste, share, remove];
  }

  /** tooltip 的锚点由页面给：组件不自绘触发控件。 */
  @Builder
  tooltipAnchor() {
    KitButton({ label: '长按 / 悬停我', variant: KitButtonVariant.Tonal })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        DemoPageHeader({ title: 'Molecules · 10 个' })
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

            // 双向同步的两侧都在这页：父 → 子走 selectedIndex（下面按钮直接改 segment），
            // 子 → 父走 onSelect 回写。组件本身不持状态（H3），所以不用 @Link。
            KitButton({
              label: '父状态 → 已完成',
              variant: KitButtonVariant.Text,
              onTap: () => {
                this.segment = 2;
              }
            })

            KitText({ content: 'Chip · assist / filter（选中 / 未选）/ disabled', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            Row({ space: AppTheme.spacing.sm }) {
              KitChip({ label: 'Assist', variant: KitChipVariant.Assist })
              KitChip({
                label: '语音',
                variant: KitChipVariant.Filter,
                selected: this.filterVoice,
                onToggle: (next: boolean) => {
                  this.filterVoice = next;
                }
              })
              KitChip({
                label: '离线',
                variant: KitChipVariant.Filter,
                selected: this.filterOffline,
                onToggle: (next: boolean) => {
                  this.filterOffline = next;
                }
              })
              KitChip({ label: 'Disabled', variant: KitChipVariant.Assist, isEnabled: false })
            }
            .width('100%')

            KitText({ content: 'Snackbar · 动作按钮 + 4s 自动消失 / 常驻', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            Row({ space: AppTheme.spacing.sm }) {
              KitButton({
                label: '显示 4s',
                variant: KitButtonVariant.Filled,
                onTap: () => {
                  this.snackDuration = 4000;
                  this.snackShow = true;
                }
              })
              KitButton({
                label: '常驻',
                variant: KitButtonVariant.Outlined,
                onTap: () => {
                  this.snackDuration = 0;
                  this.snackShow = true;
                }
              })
              KitButton({
                label: '关掉',
                variant: KitButtonVariant.Text,
                onTap: () => {
                  this.snackShow = false;
                }
              })
            }
            .width('100%')

            KitText({ content: 'Tooltip · 长按 / 悬停（上方）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            KitTooltip({
              text: '关闭后可在设置里重新打开',
              placement: KitTooltipPosition.Above,
              content: this.tooltipAnchor
            })

            KitText({ content: 'Menu · 4 项（含分隔线与禁用项）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            Stack({ alignContent: Alignment.TopStart }) {
              KitButton({
                label: this.menuShow ? '收起菜单' : '打开菜单',
                variant: KitButtonVariant.Outlined,
                onTap: () => {
                  this.menuShow = !this.menuShow;
                }
              })
              KitMenu({
                show: this.menuShow,
                items: this.menuItems(),
                anchorX: 0,
                anchorY: AppTheme.spacing.xxl + AppTheme.spacing.lg,
                onSelect: (index: number) => {
                  this.menuChoice = index;
                  this.menuShow = false;
                },
                onClose: () => {
                  this.menuShow = false;
                }
              })
            }
            .width('100%')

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

      // 贴底轻提示：show 由页面回写，到点只回调 onHide
      KitSnackbar({
        show: this.snackShow,
        message: '已保存到离线缓存',
        actionLabel: '撤销',
        duration: this.snackDuration,
        onAction: () => {
          this.snackShow = false;
        },
        onHide: () => {
          this.snackShow = false;
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors().surface)
  }
}
