/**
 * KitListItem —— 列表项分子（鸿蒙包）：官方 HdsListItem + HdsListItemCard，零自绘。
 *
 * props 与 md3 的 KitListItem **同名同义**（title / subtitle / trailing / showChevron / showDivider /
 * isEnabled / selected / onItemTap）。载体取自 UI Design Kit：HdsListItem（@hms.hds.HdsStyle.d.ets:400，
 * 参数 customItemBuilder / hdsListItemCard / isSelected / listItemStateStyles）+ HdsListItemCardOptions
 * （@hms.hds.hdsBaseComponent.d.ets:4819：textItem / suffixItem / enable / onClick / accessibilityOptions）。
 *
 * 映射：title→textItem.primaryText、subtitle→textItem.secondaryText、trailing→SuffixText、
 * showChevron→SuffixArrow、isEnabled→card.enable、selected→HdsListItem.isSelected、
 * onItemTap→card.onClick（禁用时本包不派发）。
 *
 * 已知差异（不用自绘补回，登记在 contract divergences.harmony-wave2c-b-hds）：
 *   1. **suffixItem 只有一个槽**：HDS 的 suffixItem 是单一字段（SuffixText | SuffixArrow | … 二选一），
 *      md3 可以「尾部文字 + 箭头」同时出现；本包在 trailing 非空时只给文字、空时才给箭头。
 *   2. **showDivider 无 HDS 入口**：HdsListItemCardOptions 没有分隔线字段，本包用官方 Divider 原子
 *      （KitDivider，仍非自绘）在列表项下方补一条，位置与颜色取本库 token。
 *   3. 按压 / hover 反馈由 HDS 菜单项自己给，md3 的状态层与键盘焦点框在本包不体现（系统默认焦点）。
 */
import { HdsListItem, SuffixArrow, SuffixText } from '@kit.UIDesignKit';
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitDivider } from '../atoms/Divider';

@Component
export struct KitListItem {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop trailing: string = '';
  @Prop showChevron: boolean = true;
  @Prop showDivider: boolean = true;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;

  onItemTap: () => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 读屏语义：标题 + 副标题 + 尾部文案 + 选中 / 禁用状态（AccessibilityOptions.accessibilityText）。 */
  private a11yText(): string {
    let text: string = this.title !== '' ? this.title : '列表项';
    if (this.subtitle !== '') {
      text = text + '，' + this.subtitle;
    }
    if (this.trailing !== '') {
      text = text + '，' + this.trailing;
    }
    if (this.selected) {
      text = text + '，已选中';
    }
    if (!this.isEnabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  /** 尾部位：先文字后箭头（HDS 只有一个 suffixItem 槽，见文件头差异 1）。 */
  private suffix(): SuffixText | SuffixArrow | undefined {
    if (this.trailing !== '') {
      return new SuffixText({ text: this.trailing });
    }
    if (this.showChevron) {
      return new SuffixArrow();
    }
    return undefined;
  }

  build() {
    Column() {
      HdsListItem({
        hdsListItemCard: {
          textItem: {
            primaryText: { text: this.title },
            secondaryText: this.subtitle !== '' ? { text: this.subtitle } : undefined
          },
          suffixItem: this.suffix(),
          enable: this.isEnabled,
          onClick: () => {
            if (this.isEnabled) {
              this.onItemTap();
            }
          },
          accessibilityOptions: { accessibilityText: this.a11yText() }
        },
        isSelected: this.selected
      })
      if (this.showDivider) {
        KitDivider({
          insetStart: AppTheme.spacing.md,
          insetEnd: AppTheme.spacing.md
        })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
