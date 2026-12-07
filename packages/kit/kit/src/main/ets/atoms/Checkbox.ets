/**
 * KitCheckbox —— 原子层（ADR 0012 / S3）。根节点 = 官方 Checkbox（两档表均登记 arkui/Checkbox）。
 * 已知不承载：三态（indeterminate）——官方只有选中/未选中，已登记为 KIT_CAPS 能力位。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@Component
export struct KitCheckbox {
  @Prop checked: boolean = false;
  @Prop indeterminate: boolean = false;
  @Prop label: ResourceStr = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Checkbox({ name: 'kit-checkbox', group: 'kit-checkbox' })
      .select(this.checked)
      .selectedColor(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .width(48)
      .height(48)
      .enabled(!this.disabled)
      .onChange((isChecked: boolean) => {
        this.onChange(isChecked)
      })
  }
}
