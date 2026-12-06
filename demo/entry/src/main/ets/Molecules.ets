/**
 * MoleculesPage —— demo 的 MOLECULES 页正文（8 个分子：ListItem / SearchField /
 * CardHeader / FormField / SegmentedControl / Chip / Snackbar / Menu）。#162 起去掉 Tooltip 段：
 * 鸿蒙包不提供 TipTip（contract notProvided：必须自绘），由适配层 KIT_CAPS.tooltip 表达，本段不渲染。
 *
 * 页面壳在 entry/src/main/ets/pages/Molecules.ets；route 名 pages/Molecules。
 * Snackbar 自绘贴底、Menu 用官方 bindMenu（浮层由系统在页面级渲染），根节点统一用 Stack。
 */
// 类型 / 枚举 / 主题取值仍走适配层；组件与「中性数据接口」经风格门面取（切风格时门面按 installed 分流）。
import { AppTheme, KitButtonVariant, KitChipVariant, KitColorScheme, KitTextScale, KitTextTone } from './adapters/kit.generated';
import { KitButton, KitCardHeader, KitChip, KitFormField, KitListItem, KitMenu, KitMenuItemData, KitSearchField, KitSegmentedControl, KitSnackbar, KitText } from './facade.generated';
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
  /** 已提交的搜索词：onSubmit 写它，列表按它过滤（空串 = 全部显示）。 */
  @State submitted: string = '';

  private items: string[] = ['语音记录 · 12:40', '离线缓存已更新', '发现 3 个待合并条目'];
  private subtitles: string[] = ['已转写 1 分 12 秒', '共 24 MB，可离线使用', '点按合并为一个条目'];
  private segments: string[] = ['全部', '进行中', '已完成'];

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 第 i 条是否命中已提交的搜索词（空串 = 全部命中）。 */
  private matchAt(i: number): boolean {
    const q: string = this.submitted.trim();
    if (q === '') {
      return true;
    }
    return this.items[i].indexOf(q) >= 0 || this.subtitles[i].indexOf(q) >= 0;
  }

  /** 命中条数：搜索读数行与列表判显隐共用同一个判据。 */
  private matchCount(): number {
    let n: number = 0;
    for (let i = 0; i < this.items.length; i++) {
      if (this.matchAt(i)) {
        n += 1;
      }
    }
    return n;
  }

  /**
   * 重播轻提示：show 恒为 true 时组件不会重新计时，所以先落 false 再在下一拍置 true，
   * 用一次真实的状态变化触发重新计时（duration 同时更新）。
   */
  private replaySnack(duration: number): void {
    this.snackDuration = duration;
    if (!this.snackShow) {
      this.snackShow = true;
      return;
    }
    this.snackShow = false;
    setTimeout(() => {
      this.snackShow = true;
    }, 0);
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE molecules');
  }

  /** 菜单项是纯数据（门面投影的 KitMenuItemData 中性接口），选中态由页面 menuChoice 驱动。 */
  private menuItems(): KitMenuItemData[] {
    const copy: KitMenuItemData = { label: '复制', selected: this.menuChoice === 0 };
    const paste: KitMenuItemData = { label: '粘贴', selected: this.menuChoice === 1, divider: true };
    const share: KitMenuItemData = { label: '分享', selected: this.menuChoice === 2, divider: true };
    const remove: KitMenuItemData = { label: '删除（不可用）', disabled: true, divider: true };
    return [copy, paste, share, remove];
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        DemoPageHeader({ title: 'Molecules · 8 个' })
        Scroll() {
          Column({ space: AppTheme.spacing.lg }) {
            KitText({ content: 'ListItem · 双行 + selected', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            Column() {
              // 搜索提交后真的过滤列表：onSubmit 写 submitted，两条按它判显隐（不是空回调）。
              if (this.matchAt(0)) {
                KitListItem({
                  title: this.items[0],
                  subtitle: this.subtitles[0],
                  trailing: '1 项',
                  selected: this.selectedItem === 0,
                  onItemTap: () => {
                    this.selectedItem = 0;
                  }
                })
              }
              if (this.matchAt(1)) {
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
              onSubmit: () => {
                this.submitted = this.query;
              },
              onClear: () => {
                this.query = '';
                this.submitted = '';
              }
            })
            // 提交读数：搜索词真的落到了页面状态并被列表消费，不是点了没反应的按钮。
            if (this.submitted !== '') {
              KitText({
                content: '搜索「' + this.submitted + '」· 命中 ' + String(this.matchCount()) + ' 条（列表已按它过滤）',
                textScale: KitTextScale.LabelSmall,
                tone: KitTextTone.OnSurfaceVariant
              })
            }

            KitText({ content: 'CardHeader', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            KitCardHeader({
              title: '本周回顾',
              subtitle: '12 条语音 · 4 条合并',
              badgeCount: 4,
              actionLabel: '全部',
              onAction: () => {
                // 「全部」= 清掉搜索过滤并取消选中：动作有真实后果（列表回到全量）。
                this.submitted = '';
                this.selectedItem = -1;
              }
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
                  this.replaySnack(4000);
                }
              })
              KitButton({
                label: '常驻',
                variant: KitButtonVariant.Outlined,
                onTap: () => {
                  this.replaySnack(0);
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


            KitText({ content: 'Menu · 4 项（含分隔线与禁用项）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            Stack({ alignContent: Alignment.TopStart }) {
              KitButton({
                label: this.menuShow ? '收起菜单' : '打开菜单',
                variant: KitButtonVariant.Outlined,
                onTap: () => {
                  this.menuShow = !this.menuShow;
                }
              })
              // #130：Menu 换官方 bindMenu 载体——本组件只当 0 尺寸锚点（放在 Stack 左上 = 按钮左上），
              // 位置 / 翻转 / 点外关闭都由系统托管，故不再传 anchorX / anchorY（已废弃，传了不生效）。
              KitMenu({
                show: this.menuShow,
                items: this.menuItems(),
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
