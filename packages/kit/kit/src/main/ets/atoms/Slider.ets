/**
 * KitSlider —— 原子层（ADR 0012 / S3）。根节点 = 官方 Slider（两档表均登记 arkui/Slider）。
 * 轨道色 / 厚度 / 滑块形状经 CarrierTokens 表查。
 */
import { kitCarrierColor } from '../tokens/CarrierTokens'

@Component
export struct KitSlider {
  @Prop value: number = 0;
  @Prop min: number = 0;
  @Prop max: number = 100;
  @Prop step: number = 1;
  @Prop disabled: boolean = false;
  onChange: (v: number) => void = () => {};
  onChangeEnd: (v: number) => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Slider({
      value: this.value,
      min: this.min,
      max: this.max,
      step: this.step,
      style: SliderStyle.OutSet
    })
      .selectedColor(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .trackThickness(4)
      .blockColor(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
      .enabled(!this.disabled)
      .onChange((v: number, mode: SliderChangeMode) => {
        this.onChange(v)
        if (mode === SliderChangeMode.End) {
          this.onChangeEnd(v)
        }
      })
  }
}
