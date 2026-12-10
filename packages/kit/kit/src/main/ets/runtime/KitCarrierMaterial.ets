/**
 * kitCarrierMaterial —— 材质取值面（S6b-2 / ADR 0005）。
 *
 * 材质与风格正交：两份风格档的 material 配置逐字节相同（生成器 E5 写入，T13 对拍）。
 * 本文件不保留任何字面量，取值一律来自生成器输出（T13d）。
 */
import { kitCarrierMaterialConfig, KitMaterialConfigMd3 } from '../tokens/CarrierTokens'
import { kitStyleId } from './KitModeState'

/** 供组件使用的材质取值（结构等价于生成器输出的材质配置）。 */
export class KitMaterialTokens {
  lightEffectColor: string = '#66FFFFFF'
  applyShadow: boolean = true

  constructor(lightEffectColor: string, applyShadow: boolean) {
    this.lightEffectColor = lightEffectColor
    this.applyShadow = applyShadow
  }
}

/** 取当前风格的材质配置（两档相同）。 */
export function kitCarrierMaterial(): KitMaterialTokens {
  const cfg: KitMaterialConfigMd3 = kitCarrierMaterialConfig(kitStyleId())
  return new KitMaterialTokens(cfg.lightEffectColor, cfg.applyShadow)
}
