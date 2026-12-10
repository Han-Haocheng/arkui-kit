/**
 * KitConfigRuntime —— 配置与模式的运行时入口（S6b-2）。
 * 类型复用 core 的 KitConfig/KitMode；取值与下发由 KitModeState 承担，本模块只做函数面。
 */
import { kitIsDark, kitMode, kitScheme, kitSetMode, kitSetScheme, kitSetSystemDark, KitMode } from './KitModeState'

export class KitConfig {
  mode: KitMode = 'system'
  scheme: string = 'default'
  fontScale: number = 1
}

/** 一次性应用配置。 */
export function kitApplyConfig(config: KitConfig): void {
  kitSetMode(config.mode)
  kitSetScheme(config.scheme)
  kitSetFontScale(config.fontScale)
}

export function kitSetFontScale(scale: number): void {
  AppStorage.setOrCreate<number>('kit.fontScale', scale)
}

export function kitFontScale(): number {
  const v: number | undefined = AppStorage.get<number>('kit.fontScale')
  return v === undefined ? 1 : v
}

/** 当前模式/色板/明暗读数。 */
export function kitCurrentMode(): KitMode {
  return kitMode() as KitMode
}

export function kitCurrentScheme(): string {
  return kitScheme()
}

export function kitCurrentDark(): boolean {
  return kitIsDark()
}

export { kitSetMode, kitSetScheme, kitSetSystemDark }
