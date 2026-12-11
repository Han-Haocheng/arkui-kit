/**
 * KitProgress —— 有机体（ADR 0012 / S5）。载体 = 官方 Progress（两档表同值）。
 * 已知不承载（载体策略表 notCarried）：停止点（stopIndicator）。
 * 波浪（waveProgress）在 md3 风格下为**默认形态**（自绘例外经 S6b-5 裁决），harmony 风格走官方线性。
 */
import { kitCarrierColor, kitCarrierRadius } from '../tokens/CarrierTokens'
import {
  kitWaveEnabled, kitWaveRatio, kitWaveAmplitude, kitWaveBarH, kitWaveThickness, kitWaveGap,
  kitWaveCycle, kitWaveEasing, kitWaveTrack, kitProgressWaveTrack, kitProgressStraightBar
} from './ProgressWave'

export enum KitProgressType {
  Linear = 0,
  /** 线性不确定：不吃 value，由官方 Progress 的扫描动效（enableScanEffect）承载（spec 的「不确定循环」）。 */
  LinearIndeterminate = 1,
  Ring = 2,
  Circular = 3,
  ScaleRing = 4,
  Capsule = 5
}

@Component
export struct KitProgress {
  @Prop value: number = 0;
  @Prop type: KitProgressType = KitProgressType.Linear;
  @Prop strokeWidth: number = 0;
  @Prop boxSize: number = 0;
  @Prop waveAmplitude: number = -1;
  @Prop trackGap: number = -1;
  @Prop barHeight: number = 0;
  @StorageProp('kit.style') kitStyle: string = 'md3';
  /** 波浪相位 0..1 = 走完一个波长（由 animateTo 推进；只平移波带）。 */
  @State wavePhase: number = 0;
  /** 宿主量到的线性档宽度（vp）：只用于算波数，不参与布局。 */
  @State barWidth: number = 0;

  private progressType(): ProgressType {
    switch (this.type) {
      case KitProgressType.Circular: return ProgressType.Ring
      case KitProgressType.Ring: return ProgressType.Ring
      case KitProgressType.ScaleRing: return ProgressType.ScaleRing
      case KitProgressType.Capsule: return ProgressType.Capsule
      default: return ProgressType.Linear
    }
  }

  /**
   * 波浪档：线性确定 + 本风格的波浪能力，查表分派（不写风格字面分支）。
   * 读的是**载体策略表**的 KitProgress.waveEnabled 槽位：层级门禁禁 organisms → kit-root（向上依赖），
   * 组件不能直接 import KitCaps；两侧同值由门禁 17 的 4c' 真值表对拍（KitCaps 是登记面，策略表是运行面）。
   */
  private waveEnabled(): boolean {
    return kitWaveEnabled(this.kitStyle, this.type === KitProgressType.Linear)
  }

  private measureWidth(area: Area): void {
    const w: number = Number.parseFloat(area.width.toString())
    if (w > 0 && w !== this.barWidth) {
      this.barWidth = w
    }
  }

  aboutToAppear(): void {
    if (!this.waveEnabled() || kitWaveAmplitude(this.kitStyle, this.waveAmplitude, this.value) <= 0) {
      return
    }
    // 1 个波长 / token waveCycleDuration（官方 waveSpeed 缺省 = 1 波长/秒），线性曲线（官方平移无缓动）。
    this.getUIContext().animateTo({
      duration: kitWaveCycle(this.kitStyle),
      curve: kitWaveEasing(this.kitStyle),
      iterations: -1
    }, () => {
      this.wavePhase = 1
    })
  }

  /** md3 默认形态：波浪轨道自绘（S6b-5；自绘例外经裁决，绘制代码全在 ProgressWave.ets）。 */
  @Builder
  waveTrack() {
    Row() {
      Row() {
        if (kitWaveAmplitude(this.kitStyle, this.waveAmplitude, this.value) > 0) {
          kitProgressWaveTrack(this.kitStyle, this.value, this.waveAmplitude, this.barHeight, this.strokeWidth, this.wavePhase, this.barWidth)
        } else {
          kitProgressStraightBar(this.kitStyle, this.barHeight, this.strokeWidth, this.waveAmplitude)
        }
      }
      .width((kitWaveRatio(this.value) * 100).toFixed(2) + '%')
      .height(kitWaveBarH(this.kitStyle, this.barHeight))
      .clip(true)
      Row()
        .width(kitWaveGap(this.kitStyle, this.trackGap))
        .height(kitWaveThickness(this.kitStyle, this.barHeight, this.strokeWidth, this.waveAmplitude))
      Row()
        .layoutWeight(1)
        .height(kitWaveThickness(this.kitStyle, this.barHeight, this.strokeWidth, this.waveAmplitude))
        .backgroundColor(kitWaveTrack(this.kitStyle))
        .borderRadius(kitCarrierRadius(this.kitStyle, 'full', 999))
    }
    .width('100%')
    .height(kitWaveBarH(this.kitStyle, this.barHeight))
    .alignItems(VerticalAlign.Center)
    .clip(true)
    .onAreaChange((oldArea: Area, newArea: Area) => {
      this.measureWidth(newArea)
    })
  }

  build() {
    if (this.waveEnabled()) {
      // md3 默认形态：波浪轨道自绘（S6b-5；载体策略表 notCarried 的 waveProgress 已移除）。
      this.waveTrack()
    } else if (this.type === KitProgressType.LinearIndeterminate) {
      // 线性不确定：value 置满 + 官方扫描动效（带参 .style(options) 是 ArkUI 属性方法，非风格分支）。
      Progress({ value: 100, total: 100, type: ProgressType.Linear })
        .color(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
        .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceVariant', '#E7E0EC'))
        .width('100%')
        .style({ enableScanEffect: true })
    } else {
      Progress({ value: this.value, total: 100, type: this.progressType() })
        .color(kitCarrierColor(this.kitStyle, false, 'primary', '#6750A4'))
        .backgroundColor(kitCarrierColor(this.kitStyle, false, 'surfaceVariant', '#E7E0EC'))
        .width(this.type === KitProgressType.Linear ? '100%' : (this.boxSize > 0 ? this.boxSize : 48))
    }
  }
}