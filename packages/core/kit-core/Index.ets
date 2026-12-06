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
