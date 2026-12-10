/**
 * KIT_CAPS —— 能力位（S6b-2 / ADR 0012 决定 6）。
 *
 * 与 KitCaps.ets 的登记同源（那边登记 false 的项，这里也是 false），其余为 true。
 * 消费方据此降级，而不是拿到一个「看起来有」的空实现。
 */
// 形状与 core 的 KitCaps 接口逐字段一致；这里本地声明，避免 kit 反向依赖 core（core 单向依赖 kit）。
export interface KitCaps {
  material: boolean
  elevation: boolean
  skeleton: boolean
  tooltip: boolean
  palettes: boolean
  themeMode: boolean
  styleSwitch: boolean
  wave: boolean
  fontScale: boolean
}

export const KIT_CAPS: KitCaps = {
  material: true,
  elevation: true,
  skeleton: false,
  tooltip: true,
  palettes: true,
  themeMode: true,
  styleSwitch: false,
  wave: false,
  fontScale: true
}
