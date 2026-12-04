/**
 * KitSectionList —— 分组列表有机体：分组标题 + ListItem + 分割线归属。
 *
 * 四态：normal / 有选中项 / 空分组 / disabled（沿用 ListItem 四态）。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';
import { KitListItem } from '../molecules/ListItem';

export interface KitSection {
  title: string;
  items: string[];
}

@Component
export struct KitSectionList {
  @Prop sections: KitSection[] = [];
  @Prop selected: string = '';

  onItemTap: (title: string, sectionTitle: string) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  build() {
    Column({ space: AppTheme.spacing.lg }) {
      ForEach(this.sections, (section: KitSection) => {
        Column({ space: AppTheme.spacing.xs }) {
          KitText({ content: section.title, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Column() {
            ForEach(section.items, (item: string, index: number) => {
              KitListItem({
                title: item,
                showDivider: index < section.items.length - 1,
                selected: this.selected === item,
                onItemTap: () => {
                  this.onItemTap(item, section.title);
                }
              })
            }, (item: string) => section.title + '/' + item)
          }
          .width('100%')
          .backgroundColor(this.colors().surfaceContainer)
          .borderRadius(AppTheme.radius.lg)
          .clip(true)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }, (section: KitSection) => section.title)
    }
    .width('100%')
  }
}
