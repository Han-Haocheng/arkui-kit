/**
 * packages/core/kit-core/Index.ets —— @arkui-kit/core 的契约骨架（W1a）。
 *
 * 本包只承载「两套模板包共用、且与风格无关」的契约类型：模式、能力表、配置、模板信息。
 * 不写组件，也不 import @arkui-kit/md3 / @arkui-kit/harmony —— 依赖方向必须是
 *   core（契约） ← md3 / harmony（模板包） ← demo（消费方），
 * 一旦 core 反向依赖模板包就成环（ADR 0010 §1 的多包分层）。
 *
 * 现状：只有类型，没有运行时代码与状态管理；AppTheme 的落地方式留给后续波次，本笔不接。
 */

/** 主题模式：与 AppTheme.setMode 的入参同一套取值（light / dark / system 跟随系统）。 */
export type KitMode = 'light' | 'dark' | 'system'

/**
 * 模板能力表：某个模板包实际支持哪些能力（供 demo / 消费方做能力探测，不必硬编码包名）。
 * 每个开关表示「该模板包有对应能力」，不表示实现细节一致。
 */
export interface KitCaps {
  themeMode: boolean
  palettes: boolean
  material: boolean
  elevation: boolean
  skeleton: boolean
  tooltip: boolean
  motion: boolean
}

/** 全局配置：消费方传入的初始设置；全部可选，缺省由模板包自己决定。 */
export interface KitConfig {
  mode?: KitMode
  schemeId?: string
  reduceMotion?: boolean
  fontScale?: number
}

/** 模板信息：id 为模板包标识，version 为该包版本，caps 为其能力表。 */
export interface KitTemplateInfo {
  id: string
  version: string
  caps: KitCaps
}
/**
 * 页面根壳：只渲染 content，不加容器、不改布局（#184 W2a：宿主 / 门面把自己包一层时用）。
 *
 * 为什么放 core：本壳不引用任何风格包的行或组件，是两包与宿主共用的纯壳；
 * 放进任一份模板包都会让「只装另一个包」的宿主被迫引入它（ADR 0010 §1 的依赖方向）。
 */
@Component
export struct KitRoot {
  @BuilderParam content: () => void

  build() {
    this.content()
  }
}

/**
 * 包内明暗模式枚举的**成员名**（两包的 KitThemeMode 成员集合一致：Light / Dark / System）。
 *
 * 为什么 core 只给成员名、不给包内枚举：core 不许 import @arkui-kit/md3 / @arkui-kit/harmony
 * （依赖方向见本文件开头，ADR 0010 §1）。所以映射的落点是「成员名」——core 负责
 * 中性 KitMode ⇄ 成员名，门面（它本来就要同时 import 两包）负责成员名 ⇄ 包内枚举值。
 * 这样 core 保持零依赖，两包同名的枚举也不会被当成同一个类型直传（W2b 的限制）。
 */
export type KitThemeModeName = 'Light' | 'Dark' | 'System'

/** KitMode → md3 包内枚举成员名（门面按成员名取 KitThemeMode 的值）。 */
export function kitModeToMd3(mode: KitMode): KitThemeModeName {
  if (mode === 'light') {
    return 'Light'
  }
  if (mode === 'dark') {
    return 'Dark'
  }
  return 'System'
}

/** md3 包内枚举成员名 → KitMode（反向映射；未知成员名回落 system，与「跟随系统」同义）。 */
export function kitModeFromMd3(name: string): KitMode {
  if (name === 'Light') {
    return 'light'
  }
  if (name === 'Dark') {
    return 'dark'
  }
  return 'system'
}

/** KitMode → 鸿蒙包内枚举成员名（鸿蒙包同用 KitThemeMode，成员名一致；分开成函数是为了让门面按包名取用、不互相冒充）。 */
export function kitModeToHarmony(mode: KitMode): KitThemeModeName {
  if (mode === 'light') {
    return 'Light'
  }
  if (mode === 'dark') {
    return 'Dark'
  }
  return 'System'
}

/** 鸿蒙包内枚举成员名 → KitMode。 */
export function kitModeFromHarmony(name: string): KitMode {
  if (name === 'Light') {
    return 'light'
  }
  if (name === 'Dark') {
    return 'dark'
  }
  return 'system'
}
