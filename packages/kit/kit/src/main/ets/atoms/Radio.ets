/**
 * KitRadio —— 原子层（ADR 0012 / S3）。根节点 = 官方 Radio（两档表均登记 arkui/Radio）。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@Component
export struct KitRadio {
  @Prop value: string = '';
  @Prop selectedValue: string = '';
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: string) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Radio({ value: this.value, group: 'kit-radio' })
      .checked(this.value === this.selectedValue)
      .width(48)
      .height(48)
      .enabled(!this.disabled)
      .onChange((isChecked: boolean) => {
        if (isChecked) {
          this.onChange(this.value)
        }
      })
  }
}
