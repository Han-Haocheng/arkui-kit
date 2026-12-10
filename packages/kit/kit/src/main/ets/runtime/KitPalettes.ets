/**
 * 调色板（S6b-2）：色板 id 与颜色角色集合都来自生成器 E4/E4b，本文件不保留任何色板字面量。
 *
 * 鸿蒙风格档没有多套色板的语义，其 E4 表只有明/暗各一套，故 id 列表只有一项。
 */
import { kitCarrierColorScheme, kitCarrierScheme, kitCarrierSchemeIds, KitColorSchemeMd3 } from '../tokens/CarrierTokens'
import { kitStyleId } from './KitModeState'

/** 颜色角色集合（字段 = E4 表里的角色键，35+ 个；由生成器产出，此处只转出）。 */
export type KitColorScheme = KitColorSchemeMd3

/** 当前风格的调色板 id 列表（md3 四套 / harmony 一项）。 */
export function kitPalettes(style: string): string[] {
  return kitCarrierSchemeIds(style)
}

/** 取某色板某明暗的调色板原始映射。 */
export function kitPalette(style: string, scheme: string, dark: boolean): Map<string, string> {
  return kitCarrierScheme(style, scheme, dark)
}

/** 取某色板某明暗的颜色角色集合。 */
export function kitColorScheme(style: string, scheme: string, dark: boolean): KitColorScheme {
  return kitCarrierColorScheme(style, scheme, dark)
}

/** 兼容旧调用面的常量形态：默认风格的调色板 id 列表。 */
export const KIT_PALETTES: string[] = kitCarrierSchemeIds(kitStyleId())

export const KIT_SCHEME_IDS: string[] = kitCarrierSchemeIds(kitStyleId())
