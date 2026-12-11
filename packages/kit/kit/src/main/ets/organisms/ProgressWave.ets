/**
 * KitProgressWave —— 波浪轨道自绘（S6b-5；裁定 #7608424136 (e)）。
 *
 * 形态是**全局 @Builder + 纯函数**，不是组件：波浪是 KitProgress 的渲染细节，
 * 不新增对外契约组件（门禁 15 的组件枚举仍 27；对外契约面不变）。
 *
 * 门禁 10 文件级白名单唯一被放行的文件（仅豁免 draw-primitive 一条规则，
 * overlay / contentModifier / drawModifier 三条仍判；白名单只许经裁决增删）。
 *
 * 口径：
 *   - 零字面参数：振幅 / 波长 / 容器高 / 周期全部经 kitCarrierWave（E6 通道，真源 = tokens.progress 波形组）；
 *     颜色走 kitCarrierColor、圆角走 kitCarrierRadius、缓动走 kitCarrierEasing。
 *   - 相位：整条波带 translate 一个波长（**不插值 d**），由宿主 animateTo(iterations:-1, linear) 推相位；
 *     平移一个波长后与原图重合，循环无跳变（与旧 md3 参考实现同构）。
 *   - 逃生口：waveAmplitude=0（或官方包络把振幅收平）→ 画平轨，连 Path 都不进。
 *   - 官方包络（WavyProgressIndicator.kt:493-500）：确定档 value ≤10% 或 ≥95% 时归 0。
 */
import { kitCarrierColor, kitCarrierRadius, kitCarrierStyle, kitCarrierWave, kitCarrierEasing } from '../tokens/CarrierTokens'

/** 每波长折线段数（正弦折线逼近；绘制精度而非设计参数，不进 token）。 */
const WAVE_SAMPLES: number = 12
/** 未量到宿主宽度前的兜底宽度（vp）。 */
export const WAVE_FALLBACK_WIDTH: number = 240

/** 该风格 / 该档是否该画波浪：读载体策略表的 KitProgress.waveEnabled 槽位（与 KitCaps 登记同值，门禁 17 对拍）。 */
export function kitWaveEnabled(style: string, isLinear: boolean): boolean {
  return isLinear && kitCarrierStyle('KitProgress', style, 'waveEnabled', 'false') === 'true'
}

/** value 夹到 0..1（不回写 prop：受控组件不自己改调用方的值）。 */
export function kitWaveRatio(value: number): number {
  if (value < 0) {
    return 0
  }
  return value > 1 ? 1 : value
}

/** 振幅请求值：-1 = token，0 = 平轨，>0 覆盖；再乘官方包络。 */
export function kitWaveAmplitude(style: string, waveAmplitude: number, value: number): number {
  const req: number = waveAmplitude < 0 ? kitCarrierWave(style, 'waveAmplitude', 3) : waveAmplitude
  const p: number = kitWaveRatio(value)
  return (p <= 0.1 || p >= 0.95) ? 0 : req
}

/** 容器高（vp）：0 = 自动 = token waveHeight。 */
export function kitWaveBarH(style: string, barHeight: number): number {
  return barHeight > 0 ? barHeight : kitCarrierWave(style, 'waveHeight', 10)
}

/** 轨道厚（vp）：0 = 自动 = 容器高 - 2×请求振幅（官方 10 - 2×3 = 4）。 */
export function kitWaveThickness(style: string, barHeight: number, strokeWidth: number, waveAmplitude: number): number {
  if (strokeWidth > 0) {
    return strokeWidth
  }
  const req: number = waveAmplitude < 0 ? kitCarrierWave(style, 'waveAmplitude', 3) : waveAmplitude
  return kitWaveBarH(style, barHeight) - 2 * req
}

/** 指示条与剩余轨道之间的间隙（vp）：-1 = token，0 = 贴合。 */
export function kitWaveGap(style: string, trackGap: number): number {
  return trackGap < 0 ? kitCarrierWave(style, 'trackGap', 4) : trackGap
}

/** 相位周期（ms）：token waveCycleDuration。 */
export function kitWaveCycle(style: string): number {
  return kitCarrierWave(style, 'waveCycleDuration', 1000)
}

/** 相位缓动：官方平移无缓动，取 linear。 */
export function kitWaveEasing(style: string): string {
  return kitCarrierEasing(style, 'linear', 'linear')
}

/** 波长（vp）：token waveWavelength。 */
export function kitWaveWavelength(style: string): number {
  return kitCarrierWave(style, 'waveWavelength', 40)
}

/** 宿主宽度（未量到用兜底）。 */
export function kitWaveHostWidth(hostWidth: number): number {
  return hostWidth > 0 ? hostWidth : WAVE_FALLBACK_WIDTH
}

/** 波带宽度：宿主宽 + 1 个波长（平移一个波长后仍盖满容器）。 */
export function kitWaveSpan(style: string, hostWidth: number): number {
  return kitWaveHostWidth(hostWidth) + kitWaveWavelength(style)
}

/** 波带位移：相位 × 波长。 */
export function kitWaveShift(style: string, phase: number): number {
  return phase * kitWaveWavelength(style)
}

/** 指示条颜色。 */
export function kitWavePrimary(style: string): string {
  return kitCarrierColor(style, false, 'primary', '#6750A4')
}

/** 剩余轨道颜色（v0_192 track-color = surface-container-highest）。 */
export function kitWaveTrack(style: string): string {
  return kitCarrierColor(style, false, 'surfaceContainerHighest', '#E6E0E9')
}

/**
 * 正弦波路径（命令串）：y = 中轴 + A·sin(2πx/λ)，按 12 段/波长折线逼近；
 * 相位不进命令串——整条波带 translate 推进。
 */
export function kitWaveCommands(style: string, value: number, waveAmplitude: number, barHeight: number, hostWidth: number): string {
  const mid: number = kitWaveBarH(style, barHeight) / 2
  const amp: number = kitWaveAmplitude(style, waveAmplitude, value)
  const lam: number = kitWaveWavelength(style)
  const span: number = kitWaveSpan(style, hostWidth)
  if (amp <= 0 || lam <= 0) {
    return 'M0 ' + mid.toFixed(2) + ' L' + span.toFixed(2) + ' ' + mid.toFixed(2)
  }
  const step: number = lam / WAVE_SAMPLES
  const count: number = Math.ceil(span / step)
  let cmd: string = 'M0 ' + mid.toFixed(2)
  for (let i = 1; i <= count; i++) {
    const x: number = i * step
    const y: number = mid + amp * Math.sin((2 * Math.PI * x) / lam)
    cmd = cmd + ' L' + x.toFixed(2) + ' ' + y.toFixed(2)
  }
  return cmd
}

/** 波浪条：按波长叠满容器的正弦折线 + 圆头笔画；相位靠整条 translate。 */
@Builder
export function kitProgressWaveTrack(style: string, value: number, waveAmplitude: number, barHeight: number, strokeWidth: number, phase: number, hostWidth: number) {
  Row() {
    Path()
      .commands(kitWaveCommands(style, value, waveAmplitude, barHeight, hostWidth))
      .fill('#00000000')
      .stroke(kitWavePrimary(style))
      .strokeWidth(kitWaveThickness(style, barHeight, strokeWidth, waveAmplitude))
      .strokeLineCap(LineCapStyle.Round)
      .width(kitWaveSpan(style, hostWidth))
      .height(kitWaveBarH(style, barHeight))
  }
  .width(kitWaveSpan(style, hostWidth))
  .height(kitWaveBarH(style, barHeight))
  .translate({ x: -kitWaveShift(style, phase) })
}

/** 平轨（waveAmplitude=0 / 包络归 0）：不进 Path。 */
@Builder
export function kitProgressStraightBar(style: string, barHeight: number, strokeWidth: number, waveAmplitude: number) {
  Row()
    .width('100%')
    .height(kitWaveThickness(style, barHeight, strokeWidth, waveAmplitude))
    .backgroundColor(kitWavePrimary(style))
    .borderRadius(kitCarrierRadius(style, 'full', 999))
}
