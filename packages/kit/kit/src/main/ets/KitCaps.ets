/**
 * KitCaps.ets —— 唯一实现包的能力位登记（ADR 0012 决定 6 / S3 裁定问题二）。
 *
 * 官方件承载不了的能力不实现，登记为 false：消费方据此降级，而不是拿到一个「看起来有」的空实现。
 * 当前登记：
 *   - skeleton：骨架屏。两档载体策略表都是 pool: none（ADR 0009 §2:47 官方无骨架屏组件），
 *     故 KitSkeletonBar 不在实现包内，能力位恒 false。
 *   - indeterminate：Checkbox 三态。官方 Checkbox 只有选中/未选中，恒 false。
 *   - waveProgress：Progress 波浪（官方只有五种 ProgressType）。**md3 = true**（S6b-5：波浪是 MD3 进度条默认形态，
 *     经裁定获批自绘例外——唯一自绘文件 organisms/ProgressWave.ets，门禁 10 文件级白名单仅豁免 draw-primitive）；
 *     harmony = false（鸿蒙风格禁自绘，走官方 Progress 线性）。
 */
const CAPS: Map<string, Map<string, boolean>> = new Map<string, Map<string, boolean>>()

function buildCaps(): Map<string, Map<string, boolean>> {
  const all: Map<string, Map<string, boolean>> = new Map<string, Map<string, boolean>>()

  const md3: Map<string, boolean> = new Map<string, boolean>()
  md3.set('skeleton', false)
  md3.set('indeterminate', false)
  // S6b-5（裁定 #7608424136 (c)）：md3 的波浪是进度条**默认形态**（非可替换样式），能力位翻 true。
  md3.set('waveProgress', true)
  // S4 载体冲突裁定：Snackbar / CardHeader 在两档都无 OpenHarmony 可实现载体 → 不实现、只登记。
  md3.set('snackbar', false)
  md3.set('cardHeader', false)
  // S5：KitCard 两档都无官方载体（ADR 0009 §2 ①组）→ 不实现、登记。
  md3.set('card', false)
  all.set('md3', md3)

  const harmony: Map<string, boolean> = new Map<string, boolean>()
  harmony.set('skeleton', false)
  harmony.set('indeterminate', false)
  harmony.set('waveProgress', false)
  harmony.set('snackbar', false)
  harmony.set('cardHeader', false)
  harmony.set('card', false)
  all.set('harmony', harmony)

  return all
}

const CAPS_ALL: Map<string, Map<string, boolean>> = buildCaps()

/** 风格 id 清单（与 shared/theme/carriers.<style>.json 一一对应）。 */
export const KIT_STYLE_IDS: string[] = ['md3', 'harmony']

/** 取某风格下某个能力位；未登记按 false（缺省即不支持）。 */
export function kitCapability(name: string, style: string): boolean {
  const row: Map<string, boolean> | undefined = CAPS_ALL.get(style)
  if (row === undefined) {
    return false
  }
  const hit: boolean | undefined = row.get(name)
  return hit === undefined ? false : hit
}
