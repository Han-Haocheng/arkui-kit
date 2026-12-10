/**
 * KitMaterial —— 材质门面（S6b-2）：材质 4 名 + 底栏材质。
 * 全部委托给迁入本包的 AppMaterial（ADR 0005：材质与风格正交）。
 */
import { AppMaterial, MaterialRole } from './AppMaterial'
import { kitStyleId } from './KitModeState'

/** 材质是否开启（应用级总开关）。 */
export function kitMaterialOn(): boolean {
  return AppMaterial.isEnabled()
}

/** 设备是否支持沉浸材质。 */
export function kitMaterialSupported(): boolean {
  return AppMaterial.supported()
}

/** 设置材质总开关。 */
export function kitSetMaterialEnabled(on: boolean): void {
  AppMaterial.setEnabled(on)
}

/** 材质状态文案（供设置面板显示）。 */
export function kitMaterialStateText(): string {
  if (!AppMaterial.supported()) {
    return '不支持'
  }
  return AppMaterial.isEnabled() ? '已开启' : '已关闭'
}

/**
 * 底栏（Tabs 浮动样式）的材质组装；总关 / 不支持时返回 undefined（不设 barFloatingStyle，回到 token 外观）。
 * 返回 FloatingTabBarStyle 对象（SDK tabs.d.ts:915-1004 的 systemMaterial?: UIMaterial.ImmersiveMaterial），
 * 角色固定 Thin（#40：Tabs=Thin / BottomSheet=Thick / Dialog=UltraThick）。
 */
export function kitFloatingTabBarStyle(): FloatingTabBarStyle | undefined {
  const material = AppMaterial.resolveImmersive(MaterialRole.Thin, true)
  return material === undefined ? undefined : { systemMaterial: material }
}
