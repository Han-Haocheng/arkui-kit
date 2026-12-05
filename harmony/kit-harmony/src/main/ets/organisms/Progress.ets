/**
 * KitProgress —— 进度有机体（鸿蒙包）：官方 Progress 承载，零自绘。
 *
 * props 与 md3 的 KitProgress **同名同义**（value / type / strokeWidth / boxSize），
 * 枚举 KitProgressType 同名同值（Linear = 0 / LinearIndeterminate = 1 / Ring = 2）。
 * 载体是官方 Progress（ProgressType.Linear / ProgressType.Ring），轨道、指示条、圆角、线宽、动效
 * 全部走官方字段（value / total / color / style 的 LinearStyleOptions 与 RingStyleOptions）。
 *
 * 官方缺口（登记为分歧，不用自绘补）：
 *   1. **不确定线性档没有官方表达**：官方 ProgressType 只有 Linear / Ring / Eclipse / ScaleRing / Capsule
 *      （SDK progress.d.ts 的 ProgressType 枚举），都是**确定**档，没有 indeterminate 取值。
 *      本档退回官方 LinearStyleOptions.enableScanEffect（官方线性进度条的扫光效果）做近似，
 *      **未人测**；要真不确定请改用 KitSpinner（官方 LoadingProgress）。
 *   2. md3 的「停止点 + 轨道与指示条之间的 gap」官方 Progress 没有入口（LinearStyleOptions 只有
 *      strokeWidth / strokeRadius / enableScanEffect），本包不画。
 *   3. md3 的波浪（M3 Expressive）形态官方 Progress 无入口，不进本包。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

/** 进度形态。数值与 md3 的 KitProgressType 一致（契约对拍按名字 + 数值，不按实现）。 */
export enum KitProgressType {
  /** 线性确定：吃 value，画到 value 比例。 */
  Linear = 0,
  /** 线性不确定：官方 Progress 无不确定档，退回官方扫光效果（未人测）。 */
  LinearIndeterminate = 1,
  /** 环形确定：吃 value。不确定的圆形请用 KitSpinner。 */
  Ring = 2
}

@Component
export struct KitProgress {
  /** 进度值 0..1（越界夹紧）；LinearIndeterminate 档忽略它。 */
  @Prop value: number = 0;
  @Prop type: KitProgressType = KitProgressType.Linear;
  /** 线宽 / 环宽（vp）；0 = token 默认 spacing.xs(4)。 */
  @Prop strokeWidth: number = 0;
  /** 环形直径（vp）；0 = token 默认 spacing.xl × 2（避开内置 .size() 属性方法同名，故不叫 size）。 */
  @Prop boxSize: number = 0;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private thickness(): number {
    return this.strokeWidth > 0 ? this.strokeWidth : AppTheme.spacing.xs;
  }

  private ringSize(): number {
    return this.boxSize > 0 ? this.boxSize : AppTheme.spacing.xl * 2;
  }

  /** value 夹到 0..1 后换算成百分数（官方 Progress 的 value/total 是数值比例）。 */
  private percent(): number {
    let ratio: number = this.value;
    if (ratio < 0) {
      ratio = 0;
    }
    if (ratio > 1) {
      ratio = 1;
    }
    return ratio * 100;
  }

  private a11yText(): string {
    if (this.type === KitProgressType.LinearIndeterminate) {
      return '加载中';
    }
    return '进度 ' + Math.round(this.percent()).toString() + '%';
  }

  build() {
    Column() {
      if (this.type === KitProgressType.Ring) {
        Progress({ value: this.percent(), total: 100, type: ProgressType.Ring })
          .width(this.ringSize())
          .height(this.ringSize())
          .color(this.colors().primary)
          .style({ strokeWidth: this.thickness() } as RingStyleOptions)
          .accessibilityText(this.a11yText())
      } else {
        Progress({
          value: this.type === KitProgressType.LinearIndeterminate ? 100 : this.percent(),
          total: 100,
          type: ProgressType.Linear
        })
          .width('100%')
          .color(this.colors().primary)
          .style({
            strokeWidth: this.thickness(),
            strokeRadius: AppTheme.radius.full,
            enableScanEffect: this.type === KitProgressType.LinearIndeterminate
          } as LinearStyleOptions)
          .accessibilityText(this.a11yText())
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
