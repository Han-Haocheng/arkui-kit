/**
 * KitSectionList —— 有机体（ADR 0012 / S5）。载体 = 官方 List（两档表同值）。
 */
import { kitCarrierColor, kitCarrierTypeSize } from '../tokens/CarrierTokens'

export interface KitSection {
  title: string;
  items: string[];
}

@Component
export struct KitSectionList {
  @Prop sections: KitSection[] = [];
  @Prop selected: string = '';
  onItemTap: (title: string, sectionTitle: string) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    List() {
      ForEach(this.sections, (section: KitSection) => {
        ListItemGroup({ header: this.sectionHeader(section.title) }) {
          ForEach(section.items, (item: string) => {
            ListItem() {
              Text(item)
                .width('100%')
                .height(48)
                .fontSize(kitCarrierTypeSize(this.kitStyle, 'bodyLarge', 16))
                .fontColor(kitCarrierColor(this.kitStyle, false, item === this.selected ? 'primary' : 'onSurface', '#1D1B20'))
                .onClick(() => {
                  this.onItemTap(item, section.title)
                })
            }
          }, (item: string) => item)
        }
      }, (section: KitSection) => section.title)
    }
    .width('100%')
  }

  @Builder
  sectionHeader(title: string) {
    Text(title)
      .fontSize(kitCarrierTypeSize(this.kitStyle, 'labelLarge', 14))
      .fontColor(kitCarrierColor(this.kitStyle, false, 'onSurfaceVariant', '#49454F'))
      .padding({ left: 16, top: 8, bottom: 8 })
  }
}
