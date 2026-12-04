/**
 * KitProgress —— MD3 进度有机体：线性确定 / 线性不确定 / 环形确定（value 0..1 受控）。
 *
 * 与 KitSpinner 的关系（spec §4.18 写明）：KitSpinner 只做「**不确定的圆形**」（系统 LoadingProgress，
 * 承载不了 value）；本件 Ring 档是「**确定的圆形**」（有百分比）、Linear 两档是线性进度。
 * 两者不重叠、不互相替代：不确定的圆形继续用 KitSpinner，别拿 KitProgress 去拼个转圈。
 *
 * 为什么三档合成一个 enum 而不是「type + indeterminate 两个 prop」：环形没有不确定档，
 * 若给 indeterminate 加一个「对 Ring 无效」的分支，就是一个存在却无效的假 prop。
 * 这里用 type 的三档把「线性确定 / 线性不确定 / 环形确定」直接表达完，每个取值都真实生效。
 *
 * 计量（M3 组件级规格，非 md.sys token）：线性轨道高 4vp、环形直径 48vp / 环宽 4vp；
 * 线性不确定片段占轨 1/3、沿轨道匀速循环。material-web 2.5.0 不含该组件 token 文件（实测 404），
 * 故以上为规格值，不声称与上游 token 表对拍。
 *
 * 动效：不确定档用 animateTo(iterations: -1) 匀速平移**片段**（只动 translate，不动 width —— spec §5.2
 * 禁对 width/height 做动画）；AppTheme.reduceMotion 为真时不启动循环，片段停在起始位（退化为静态条）。
 * 事件：无（进度是只读展示，不可交互）；颜色/圆角/线宽/时长全部取 AppTheme，无字面色值。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';

export enum KitProgressType {
  /** 线性确定：吃 value，画到 value 比例。 */
  Linear = 0,
  /** 线性不确定：不吃 value，片段沿轨道循环。 */
  LinearIndeterminate = 1,
  /** 环形确定：吃 value。不确定的圆形请用 KitSpinner。 */
  Ring = 2
}

/** 不确定片段的占轨比例（M3 线性不确定进度的 1/3 片段）。 */
const SEGMENT_RATIO: number = 0.3;

@Component
export struct KitProgress {
  /** 进度值 0..1（越界夹紧）；LinearIndeterminate 档忽略它。 */
  @Prop value: number = 0;
  @Prop type: KitProgressType = KitProgressType.Linear;
  /** 线宽 / 环宽（vp）；0 = token 默认 spacing.xs(4)。 */
  @Prop strokeWidth: number = 0;
  /** 环形直径（vp）；0 = token 默认 48（spacing.xl × 2）。避开内置 .size() 属性方法同名，故不叫 size。 */
  @Prop boxSize: number = 0;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 不确定档的循环相位 0..1（由 animateTo 推进；确定档不读它）。 */
  @State slide: number = 0;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private thickness(): number {
    return this.strokeWidth > 0 ? this.strokeWidth : AppTheme.spacing.xs;
  }

  private ringSize(): number {
    return this.boxSize > 0 ? this.boxSize : AppTheme.spacing.xl * 2;
  }

  /** value 夹到 0..1（不回写 prop：受控组件不自己改调用方的值）。 */
  private ratio(): number {
    if (this.value < 0) {
      return 0;
    }
    return this.value > 1 ? 1 : this.value;
  }

  private segmentWidth(): string {
    return (SEGMENT_RATIO * 100).toFixed(0) + '%';
  }

  /**
   * 片段位移（相对片段自身宽度，%）：-100% 表示完全藏在轨道左外侧，
   * 走满 (1/SEGMENT_RATIO + 1) 个片段宽后到右外侧，正好整段穿过轨道。
   */
  private segmentX(): string {
    if (AppTheme.reduceMotion) {
      return '0%';
    }
    const travel: number = 100 / SEGMENT_RATIO + 100;
    return (this.slide * travel - 100).toFixed(1) + '%';
  }

  private linearStyle(): LinearStyleOptions {
    const opt: LinearStyleOptions = {
      strokeWidth: this.thickness(),
      strokeRadius: AppTheme.radius.full
    };
    return opt;
  }

  private ringStyle(): RingStyleOptions {
    const opt: RingStyleOptions = {
      strokeWidth: this.thickness()
    };
    return opt;
  }

  aboutToAppear(): void {
    if (this.type !== KitProgressType.LinearIndeterminate) {
      return;
    }
    if (AppTheme.reduceMotion) {
      return;
    }
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(AppTheme.motion.duration.long2),
      curve: AppTheme.motion.easing.linear,
      iterations: -1
    }, () => {
      this.slide = 1;
    });
  }

  @Builder
  linearBar() {
    if (this.type === KitProgressType.LinearIndeterminate) {
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(this.thickness())
          .backgroundColor(this.colors().surfaceVariant)
          .borderRadius(AppTheme.radius.full)
        Row()
          .width(this.segmentWidth())
          .height(this.thickness())
          .backgroundColor(this.colors().primary)
          .borderRadius(AppTheme.radius.full)
          .translate({ x: this.segmentX() })
      }
      .width('100%')
      .height(this.thickness())
      .clip(true)
    } else {
      Progress({ value: this.ratio() * 100, total: 100, type: ProgressType.Linear })
        .width('100%')
        .height(this.thickness())
        .color(this.colors().primary)
        .backgroundColor(this.colors().surfaceVariant)
        .style(this.linearStyle())
    }
  }

  @Builder
  ringBar() {
    Progress({ value: this.ratio() * 100, total: 100, type: ProgressType.Ring })
      .width(this.ringSize())
      .height(this.ringSize())
      .color(this.colors().primary)
      .backgroundColor(this.colors().surfaceContainerHighest)
      .style(this.ringStyle())
  }

  build() {
    Column() {
      if (this.type === KitProgressType.Ring) {
        this.ringBar()
      } else {
        this.linearBar()
      }
    }
    .width(this.type === KitProgressType.Ring ? this.ringSize() : '100%')
    .alignItems(HorizontalAlign.Start)
  }
}
