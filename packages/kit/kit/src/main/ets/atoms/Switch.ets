/**
 * KitSwitch —— 原子层（ADR 0012 / S3）。根节点 = 官方 Toggle(Switch)（两档表均登记 arkui/Toggle）。
 * 已知不承载：两色轨道与按压节奏（载体策略表 notCarried：trackTwoTone / pressTiming）。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@Component
export struct KitSwitch {
  @Prop checked: boolean = false;
  @Prop onLabel: string = '';
  @Prop offLabel: string = '';
  @Prop disabled: boolean = false;
  onChange: (v: boolean) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Toggle({ type: ToggleType.Switch, isOn: this.checked })
      .selectedColor(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .switchPointColor(kitCarrierColor(this.kitStyle, false, 'onPrimary', '#FFFFFF'))
      .width(48)
      .height(28)
      .enabled(!this.disabled)
      .onChange((isOn: boolean) => {
        this.onChange(isOn)
      })
  }
}
