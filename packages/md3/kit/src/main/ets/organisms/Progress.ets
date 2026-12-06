/**
 * KitProgress —— MD3 进度有机体：线性确定（直 / 波浪）/ 线性不确定 / 环形确定（value 0..1 受控）。
 *
 * 与 KitSpinner 的关系（spec §4.18）：KitSpinner 只做「**不确定的圆形**」（系统 LoadingProgress，承载不了 value）；
 * 本件 Ring 档是「**确定的圆形**」（有百分比）、Linear 两档是线性进度。两者不重叠：不确定的圆形继续用 KitSpinner。
 *
 * 三档合成一个 enum 而不是「type + indeterminate 两个 prop」：环形没有不确定档，给 indeterminate 加一个
 * 「对 Ring 无效」的分支就是一个存在却无效的假 prop。这里每个取值都真实生效。
 *
 * ── 几何基线（#113 / #200）：钉 material-web@v0_192 ──
 *   `tokens/versions/v0_192/_md-comp-linear-progress-indicator.scss`：track 4px / active 4px / shape corner-none /
 *     track-color = surface-container-highest；
 *   `tokens/versions/v0_192/_md-comp-circular-progress-indicator.scss`：size **48px** / active-width 4px。
 * 故本仓：轨道高 4vp、环宽 4vp、环形直径 48vp（= `progress.circularSize`）。环径是**故意的版本钉**：现行 Compose
 * 的 `CircularProgressIndicatorTokens.Size` 已改 40dp，那是另一条 token 基线，要改等于换基线（见
 * docs/facts/md3-progress-indicator.md）。
 *
 * ── 波浪（M3 Expressive，官方有：Compose `LinearWavyProgressIndicator` / `CircularWavyProgressIndicator`）──
 * 取证件（androidx-main 直读原文，**2026-12-06** 抓取）与逐条依据：
 *   https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/LinearProgressIndicatorTokens.kt
 *     （文件头 `// VERSION: 41.1.19`）`ActiveWaveAmplitude` = 3.0.dp、`ActiveWaveWavelength` = 40.0.dp、
 *     `IndeterminateActiveWaveWavelength` = 20.0.dp、`LargeHeight` = 10.0.dp（= 波浪容器高）、
 *     `TrackActiveSpace` = `MeasurementTokens.Space50`（该文件 `Space50` = 4.0.dp）、`StopSize` = 4.0.dp；
 *   https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/CircularProgressIndicatorTokens.kt
 *     `Size` = 40.0.dp、`LargeSize` = 48.0.dp、`ActiveWaveAmplitude` = 1.6.dp、`ActiveWaveWavelength` = 15.0.dp；
 *   https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/WavyProgressIndicator.kt
 *     `WavyProgressIndicatorDefaults`：`LinearDeterminateWavelength` = 40dp / `LinearIndeterminateWavelength` = 20dp /
 *     `LinearContainerHeight` = 10dp（:466）/ `LinearIndicatorTrackGapSize` = TrackActiveSpace（:484）/
 *     `CircularContainerSize` = LargeSize 48dp（:475）/ `CircularWavelength` = 15dp（:478）；
 *     `indicatorAmplitude` = `progress <= 0.1f || progress >= 0.95f ? 0f : 1f`（:493-500，振幅是**分量**，不是 dp）；
 *     `waveSpeed` 缺省 = `wavelength`（1 波长/秒，:130）；不确定档 `amplitude` 缺省 1f（:201）——**官方不确定档也波浪**。
 * 本件落法：
 *   - `waveAmplitude`（vp）：-1 = 取 token（官方 3vp）、0 = **直线**、>0 = 覆盖；真正绘制的振幅 = waveAmplitude ×
 *     官方包络（≤10% / ≥95% 归 0），故接近 0% 与 100% 时波浪自动收平——这是官方行为，不是本仓简化。
 *   - 波长：确定档 40vp、不确定档 20vp（`progress.waveWavelength*`）；环形 15vp **本笔不做**（见已知限制）。
 *   - 容器高：`barHeight` 0 = 自动 = 轨道厚 + 2×振幅（默认 4 + 2×3 = **10vp**，正是官方 `LinearContainerHeight`
 *     10dp 的构成：4dp 轨道 + 上下各 3dp 振幅）。这就是「默认取能容纳波浪的值」的理由。
 *   - 相位：不逐帧重算路径，而是**整条波带平移到 -1 个波长**——平移一个波长后波形与原图重合，循环无跳变；
 *     时长取 token `progress.waveCycleDuration`（1000ms = 官方 1 波长/秒），曲线取 `AppTheme.easing('linear')`
 *     （官方 `waveSpeed` 平移无缓动），不引新曲线。
 *   - 采样：12 段/波长折线逼近正弦（误差 < 0.05vp）。
 *
 * ── 轨道间隙 gap（官方**有**这个参数）──
 *   Compose `gapSize: Dp = ProgressIndicatorDefaults.LinearIndicatorTrackGapSize`（`ProgressIndicator.kt:145` 确定档、
 *   `:252` 不确定档、`:524/:626` 环形两档），默认值 = `LinearProgressIndicatorTokens.TrackActiveSpace` = 4dp；
 *   绘制次序 `ProgressIndicator.kt:167-178`：轨道从 `progress + min(progress, gapFraction)` 起画到 1，指示条 0→progress，
 *   停止点落在轨道末端。本件 `trackGap`（-1 = token 4vp / 0 = 贴合）按同一次序落，**只作用于线性确定档**：
 *   本仓的不确定档是「单片段 30% 匀速平移」的简化实现（见下），没有「剩余轨道段」可间隙；环形档载体是官方
 *   `Progress(Ring)`，它的 `RingStyleOptions` 无 gap 入口（SDK `progress.d.ts:370` 起，只有 strokeWidth / shadow /
 *   status / enableSmoothEffect）。这两处**不假装做了**，登记为已知限制。
 *
 * 已知简化 / 缺口（如实登记，不假装做了）：
 *   1) 线性不确定档是**本仓简化**：单片段占轨 30% 匀速平移；上游是两条 bar 各自 `scaleX` + `translate`
 *      （`progress/internal/_linear-progress.scss:124-170`）。波浪按官方 20vp 波长叠在该片段内。
 *   2) 环形**波浪与 gap 未做**：官方 `CircularWavyProgressIndicator`（振幅 1.6dp / 波长 15dp）与 circular gapSize
 *      存在，但环形要用它就得把整环改成自绘正弦弧，与「官方组件优先」冲突；本笔保留官方 `Progress(Ring)` 载体。
 *   3) 线性确定档不再用官方 `Progress` 载体：官方 `LinearStyleOptions` 只有 strokeWidth / strokeRadius / scanEffect
 *      （SDK `progress.d.ts:424`），承载不了波浪与 gap，故改用 Row + Path 组合（`Path.commands` 见 SDK
 *      `path.d.ts:148`，`strokeLineCap` 见 `shape.d.ts:278`）。颜色/圆角/线宽仍全部取 AppTheme，无字面色值。
 *   4) 宿主宽度用 `.onAreaChange` 量（只用于算波数，不参与布局，故不引入第 9 道门禁关心的测量抖动）；
 *      首帧用官方 `LinearContainerWidth` 240vp 兜底，量到后按实际宽度重算。
 *
 * 动效：不确定档用 animateTo(iterations: -1) 匀速平移**片段**（只动 translate，不动 width —— spec §5.2
 * 禁对 width/height 做动画）；AppTheme.reduceMotion 为真时两类循环都不启动（退化为静态条）。
 * 事件：无（进度是只读展示，不可交互）。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

export enum KitProgressType {
  /** 线性确定：吃 value，画到 value 比例；波浪按官方包络。 */
  Linear = 0,
  /** 线性不确定：不吃 value，片段沿轨道循环。 */
  LinearIndeterminate = 1,
  /** 环形确定：吃 value。不确定的圆形请用 KitSpinner。 */
  Ring = 2
}

/** 不确定片段的占轨比例：**30%**（上游是两段 scaleX+translate，本仓是单片段匀速平移的简化实现）。 */
const SEGMENT_RATIO: number = 0.3;
/** 正弦折线采样：每波长 12 段（3vp 振幅下与真正弦的最大偏差 < 0.05vp）。 */
const WAVE_SAMPLES: number = 12;
/** 未量到宿主宽度前的兜底宽度（vp）= 官方 `WavyProgressIndicatorDefaults.LinearContainerWidth` 240dp。 */
const WAVE_FALLBACK_WIDTH: number = 240;

@Component
export struct KitProgress {
  /** 进度值 0..1（越界夹紧）；LinearIndeterminate 档忽略它。 */
  @Prop value: number = 0;
  @Prop type: KitProgressType = KitProgressType.Linear;
  /** 线宽 / 环宽（vp）；0 = token 默认 spacing.xs(4)。 */
  @Prop strokeWidth: number = 0;
  /** 环形直径（vp）；0 = token 默认 `progress.circularSize`（48vp，= v0_192 的
   *  `md.comp.circular-progress-indicator.size` 48px；现行 M3 的 40dp 是另一条基线，见 docs/facts/md3-progress-indicator.md）。
   *  避开内置 .size() 属性方法同名，故不叫 size。 */
  @Prop boxSize: number = 0;
  /** 波浪振幅（vp）：-1 = 取 token（官方 `ActiveWaveAmplitude` 3vp）；**0 = 直线**；>0 = 覆盖。
   *  真正的振幅还要乘官方包络（value ≤10% 或 ≥95% 时归 0），见 `waveAmp()`。环形档不参与（已知限制 2）。 */
  @Prop waveAmplitude: number = -1;
  /** 轨道与指示条之间的间隙（vp）：-1 = 取 token（官方 `TrackActiveSpace` 4vp）；0 = 贴合。
   *  只作用于线性确定档（官方入口见头注释；不确定档与环形档的缺口见已知限制 1/2）。 */
  @Prop trackGap: number = -1;
  /** 线性档容器高（vp）：0 = 自动 = 轨道厚 + 2×振幅（默认 4+2×3 = 10vp = 官方 `LinearContainerHeight`）。 */
  @Prop barHeight: number = 0;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 不确定档的循环相位 0..1（由 animateTo 推进；确定档不读它）。 */
  @State slide: number = 0;
  /** 波浪相位 0..1 = 走完一个波长（由 animateTo 推进；不平移波形，只平移波带）。 */
  @State wavePhase: number = 0;
  /** 宿主量到的线性档宽度（vp）：只用于算波数与 gap 比例，不参与布局。 */
  @State barWidth: number = 0;

  /** 读版本号建立 UI 依赖：ArkUI 只重建读过状态变量的元素，光靠静态 getter 切主题不会刷新。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private thickness(): number {
    return this.strokeWidth > 0 ? this.strokeWidth : AppTheme.spacing.xs;
  }

  private ringSize(): number {
    return this.boxSize > 0 ? this.boxSize : AppTheme.progress.circularSize;
  }

  /** value 夹到 0..1（不回写 prop：受控组件不自己改调用方的值）。 */
  private ratio(): number {
    if (this.value < 0) {
      return 0;
    }
    return this.value > 1 ? 1 : this.value;
  }

  /** 振幅请求值：-1 = token，0 = 直线，>0 覆盖。 */
  private amplitude(): number {
    return this.waveAmplitude < 0 ? AppTheme.progress.waveAmplitude : this.waveAmplitude;
  }

  /** 官方振幅包络（`WavyProgressIndicator.kt:493-500`）：确定档 ≤10% / ≥95% 归 0，其余满幅；不确定档恒 1（:201）。 */
  private amplitudeFactor(): number {
    if (this.type === KitProgressType.LinearIndeterminate) {
      return 1;
    }
    const p: number = this.ratio();
    return p <= 0.1 || p >= 0.95 ? 0 : 1;
  }

  /** 实际绘制的振幅（vp）= 请求值 × 包络；0 即「画直线」，与官方 amplitude=0 同义。 */
  private waveAmp(): number {
    return this.amplitude() * this.amplitudeFactor();
  }

  private wavy(): boolean {
    return this.type !== KitProgressType.Ring && this.waveAmp() > 0;
  }

  /** 线性档容器高：0 = 自动（轨道厚 + 2×振幅）；这正是官方 10dp = 4dp + 2×3dp 的来路。 */
  private barH(): number {
    if (this.barHeight > 0) {
      return this.barHeight;
    }
    return this.thickness() + 2 * this.amplitude();
  }

  /** 波长（vp）：确定档 40 / 不确定档 20（官方两个不同的波长档）。 */
  private wavelength(): number {
    return this.type === KitProgressType.LinearIndeterminate
      ? AppTheme.progress.waveWavelengthIndeterminate
      : AppTheme.progress.waveWavelength;
  }

  private gap(): number {
    return this.trackGap < 0 ? AppTheme.progress.trackGap : this.trackGap;
  }

  /** 用于算波数的宽度：未量到宿主宽度前用官方 240vp 兜底。 */
  private barW(): number {
    return this.barWidth > 0 ? this.barWidth : WAVE_FALLBACK_WIDTH;
  }

  /** 波带宽度：宿主宽 + 1 个波长（平移一个波长后仍盖满容器）。 */
  private waveSpan(): number {
    return this.barW() + this.wavelength();
  }

  /** 波带位移：0..-1 个波长，循环回到原位。 */
  private waveShift(): number {
    return this.wavePhase * this.wavelength();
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

  /** 指示条（active）宽度百分比；0% 时不画。 */
  private activeWidth(): string {
    return (this.ratio() * 100).toFixed(2) + '%';
  }

  /**
   * gap 的百分比宽度（官方 gapSize 是绝对 dp，这里换算成容器百分比，并按剩余空间夹紧：
   * 官方 `min(progress, gapFraction)` 的同一口径）。未量到宽度时先不给 gap（首帧），量到后即生效。
   */
  private gapWidth(): string {
    const g: number = this.gap();
    const p: number = this.ratio();
    if (g <= 0 || p <= 0 || p >= 1 || this.barWidth <= 0) {
      return '0%';
    }
    const rest: number = (1 - p) * 100;
    const gapOfWidth: number = (g / this.barWidth) * 100;
    return (gapOfWidth > rest ? rest : gapOfWidth).toFixed(2) + '%';
  }

  /**
   * 正弦波路径（命令串）：y = 容器中轴 + A·sin(2*pi*x/lambda)，按 12 段/波长折线逼近；
   * 相位不进命令串——整条波带 `translate(-相位*波长)` 推进，平移一个波长后与原图重合，循环无跳变。
   */
  private waveCommands(): string {
    const mid: number = this.barH() / 2;
    const amp: number = this.waveAmp();
    const lam: number = this.wavelength();
    const span: number = this.waveSpan();
    if (amp <= 0 || lam <= 0) {
      return 'M0 ' + mid.toFixed(2) + ' L' + span.toFixed(2) + ' ' + mid.toFixed(2);
    }
    const step: number = lam / WAVE_SAMPLES;
    const count: number = Math.ceil(span / step);
    let cmd: string = 'M0 ' + mid.toFixed(2);
    for (let i = 1; i <= count; i++) {
      const x: number = i * step;
      const y: number = mid + amp * Math.sin((2 * Math.PI * x) / lam);
      cmd = cmd + ' L' + x.toFixed(2) + ' ' + y.toFixed(2);
    }
    return cmd;
  }


  private ringStyle(): RingStyleOptions {
    const opt: RingStyleOptions = {
      strokeWidth: this.thickness()
    };
    return opt;
  }

  aboutToAppear(): void {
    if (AppTheme.reduceMotion) {
      return;
    }
    if (this.type === KitProgressType.LinearIndeterminate) {
      this.getUIContext().animateTo({
        duration: AppTheme.motionDuration(AppTheme.motion.duration.long2),
        curve: AppTheme.easing('linear'),
        iterations: -1
      }, () => {
        this.slide = 1;
      });
    }
    if (this.type !== KitProgressType.Ring && this.amplitude() > 0) {
      // 波浪相位：1 个波长 / progress.waveCycleDuration（官方 waveSpeed 缺省 = 1 波长/秒），线性曲线（官方平移无缓动）。
      this.getUIContext().animateTo({
        duration: AppTheme.motionDuration(AppTheme.progress.waveCycleDuration),
        curve: AppTheme.easing('linear'),
        iterations: -1
      }, () => {
        this.wavePhase = 1;
      });
    }
  }

  /** 记录宿主宽度（只驱动波数 / gap 比例，不改变任何布局尺寸）。 */
  private measure(area: Area): void {
    // 与 KitSlider 同一写法（Area.width 是 Length：toString + parseFloat，不假设它一定是 number）。
    const w: number = Number.parseFloat(area.width.toString());
    if (w > 0 && w !== this.barWidth) {
      this.barWidth = w;
    }
  }

  /**
   * 确定档的停止点（#113 第 1 项）：轨道末端的 4vp 圆点，取 `spacing.xs`(4vp) + `primary`
   * （Compose `drawStopIndicator` 与 active indicator 同色）。挂在 `.overlay()` 里：不进布局，
   * 宿主盒子高度仍是容器高，不会把进度条撑高（与 KitMenu 的状态层同一写法，门禁 9 的回归面）。
   */
  @Builder
  stopIndicator() {
    Column() {
      Column()
        .width(AppTheme.spacing.xs)
        .height(AppTheme.spacing.xs)
        .backgroundColor(this.colors().primary)
        .borderRadius(AppTheme.radius.full)
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.End)
    .justifyContent(FlexAlign.Center)
    .hitTestBehavior(HitTestMode.None)
  }

  /** 波浪条：一条按波长叠满容器的正弦折线 + 圆头笔画；相位靠整条 translate。 */
  @Builder
  waveStrip() {
    Row() {
      Path()
        .commands(this.waveCommands())
        .fill(this.colors().transparent)
        .stroke(this.colors().primary)
        .strokeWidth(this.thickness())
        .strokeLineCap(LineCapStyle.Round)
        .width(this.waveSpan())
        .height(this.barH())
    }
    .width(this.waveSpan())
    .height(this.barH())
    .translate({ x: -this.waveShift() })
  }

  /** 直线指示条（waveAmplitude=0 或包络归 0 时的形态）：与波浪前逐像素一致。 */
  @Builder
  straightBar() {
    Row()
      .width('100%')
      .height(this.thickness())
      .backgroundColor(this.colors().primary)
      .borderRadius(AppTheme.radius.full)
  }

  @Builder
  linearBar() {
    if (this.type === KitProgressType.LinearIndeterminate) {
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(this.thickness())
          // #113 第 3 项：v0_192 的 track-color = surface-container-highest。
          .backgroundColor(this.colors().surfaceContainerHighest)
          .borderRadius(AppTheme.radius.full)
        Row() {
          if (this.wavy()) {
            this.waveStrip()
          } else {
            this.straightBar()
          }
        }
        .width(this.segmentWidth())
        .height(this.barH())
        .clip(true)
        .translate({ x: this.segmentX() })
      }
      .width('100%')
      .height(this.barH())
      .clip(true)
      .onAreaChange((oldArea: Area, newArea: Area) => {
        this.measure(newArea);
      })
    } else {
      Row() {
        // ① 指示条（直 / 波浪）：0..progress，裁到自身宽度。
        Row() {
          if (this.wavy()) {
            this.waveStrip()
          } else {
            this.straightBar()
          }
        }
        .width(this.activeWidth())
        .height(this.barH())
        .clip(true)
        // ② 官方 gapSize：指示条与剩余轨道之间的空隙（不含底色，露出宿主背景）。
        Row()
          .width(this.gapWidth())
          .height(this.thickness())
        // ③ 剩余轨道：从 progress + gap 画到末端（官方同一次序）。
        Row()
          .layoutWeight(1)
          .height(this.thickness())
          .backgroundColor(this.colors().surfaceContainerHighest)
          .borderRadius(AppTheme.radius.full)
      }
      .width('100%')
      .height(this.barH())
      .alignItems(VerticalAlign.Center)
      .clip(true)
      .overlay(this.stopIndicator())
      .onAreaChange((oldArea: Area, newArea: Area) => {
        this.measure(newArea);
      })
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