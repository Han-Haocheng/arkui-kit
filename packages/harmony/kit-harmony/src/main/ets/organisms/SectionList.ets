/**
 * KitSectionList —— 分组列表有机体（鸿蒙包）：官方 List + ListItemGroup + ListItem，零自绘。
 *
 * props 与 md3 的 KitSectionList **同名同义**（sections / selected / onItemTap），
 * 数据结构 KitSection 也同名同字段（title / items）。
 *
 * 分组标题走 ListItemGroup 的 header（官方分组头位），分组底色 / 圆角 / 分割线全部是官方容器与
 * List.divider 的样式参数（ListDividerOptions），不手画分隔线。
 * 宿主约束：List 必须有确定高度（宿主给 height 或 layoutWeight），本组件按 height('100%') 撑满父级。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

/** 一个分组：纯数据，渲染期只读。 */
export interface KitSection {
  title: string;
  items: string[];
}

@Component
export struct KitSectionList {
  @Prop sections: KitSection[] = [];
  @Prop selected: string = '';

  onItemTap: (title: string, sectionTitle: string) => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 最小热区 48（size.touch.min）：列表行高下限。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  private a11yText(item: string): string {
    return this.selected === item ? item + '，已选中' : item;
  }

  @Builder
  sectionHeader(title: string) {
    Row() {
      KitText({ content: title, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    }
    .width('100%')
    .padding({
      left: AppTheme.spacing.lg,
      right: AppTheme.spacing.lg,
      top: AppTheme.spacing.sm,
      bottom: AppTheme.spacing.sm
    })
  }

  /** 单行：选中项用 secondaryContainer 底色（官方 backgroundColor），不画勾选标记。 */
  @Builder
  itemRow(item: string, sectionTitle: string) {
    Row() {
      KitText({ content: item, textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
    }
    .width('100%')
    .constraintSize({ minHeight: this.touchMin() })
    .alignItems(VerticalAlign.Center)
    .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg })
    .backgroundColor(this.selected === item ? this.colors().secondaryContainer : this.colors().transparent)
    .accessibilityText(this.a11yText(item))
    .onClick(() => {
      this.onItemTap(item, sectionTitle);
    })
  }

  build() {
    Column() {
      List({ space: 0 }) {
        ForEach(this.sections, (section: KitSection) => {
          ListItemGroup({ header: this.sectionHeader(section.title) }) {
            ForEach(section.items, (item: string) => {
              ListItem() {
                this.itemRow(item, section.title)
              }
            }, (item: string) => section.title + '/' + item)
          }
          .divider({
            strokeWidth: AppTheme.strokeWidth,
            color: this.colors().outlineVariant,
            startMargin: AppTheme.spacing.lg,
            endMargin: AppTheme.spacing.lg
          })
          .backgroundColor(this.colors().surfaceContainer)
          .borderRadius(AppTheme.radius.lg)
          .clip(true)
          .margin({ bottom: AppTheme.spacing.sm })
        }, (section: KitSection) => section.title)
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
