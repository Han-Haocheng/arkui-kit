/**
 * KitSearchField —— 分子层（ADR 0012 / S4）。载体 = 官方 Search（两档载体策略表均登记 arkui/Search）。
 */
import { kitCarrierColor, kitCarrierRadius } from '../tokens/CarrierTokens'

@Component
export struct KitSearchField {
  @Prop placeholder: string = '搜索';
  @Prop value: string = '';
  @Prop isEnabled: boolean = true;
  onChange: (value: string) => void = () => {};
  onSubmit: () => void = () => {};
  onClear: () => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Search({ value: this.value, placeholder: this.placeholder })
      .height(48)
      .fontColor(kitCarrierColor(this.kitStyle, false, 'onSurface', '#1D1B20'))
      .placeholderColor(kitCarrierColor(this.kitStyle, false, 'onSurfaceVariant', '#49454F'))
      .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceVariant', '#E7E0EC'))
      .borderRadius(kitCarrierRadius(this.kitStyle, 'full', 9999))
      .enabled(this.isEnabled)
      .onChange((v: string) => {
        this.onChange(v)
        if (v.length === 0) {
          this.onClear()
        }
      })
      .onSubmit(() => {
        this.onSubmit()
      })
  }
}
