/**
 * KitModeState —— 单实现包的明暗/色板/风格状态源（S6b-2 / ADR 0012 决定 7）。
 *
 * 为什么需要它：组件里的 token 取值需要「当前是深色还是浅色」。双实现时代这件事由每个风格包自己的
 * theme provider 承担；单实现后由本模块统一持有，并负责向各处下发——否则设置模式的函数无处生效，
 * 单实现会丢深色能力。
 *
 * 键名一律以 kit 为前缀（不沿用 md3 前缀），避免与旧包状态串味。
 */
export type KitMode = 'light' | 'dark' | 'system'

const KEY_MODE: string = 'kit.mode'
const KEY_DARK: string = 'kit.dark'
const KEY_SCHEME: string = 'kit.scheme'
const KEY_REVISION: string = 'kit.revision'

/** 系统当前是否深色（由 KitTheme 的 provider 写入；未写入时按浅色处理）。 */
export function kitSystemDark(): boolean {
  const v: boolean | undefined = AppStorage.get<boolean>(KEY_DARK)
  return v === true
}

/** 归一化后的深色判定：mode === 'system' 时跟随系统，否则按 mode 字面量。 */
export function kitIsDark(): boolean {
  const mode: string = kitMode()
  if (mode === 'dark') {
    return true
  }
  if (mode === 'light') {
    return false
  }
  return kitSystemDark()
}

export function kitMode(): string {
  const v: string | undefined = AppStorage.get<string>(KEY_MODE)
  return v === undefined ? 'system' : v
}

/** 当前落地风格（单实现包只有 'md3' 一套值域；保留函数是为了让取值面带一个风格参数）。 */
export function kitStyleId(): string {
  return 'md3'
}

export function kitScheme(): string {
  const v: string | undefined = AppStorage.get<string>(KEY_SCHEME)
  return v === undefined ? 'default' : v
}

/** 每次状态变化都 bump revision，订阅方（@StorageProp('kit.revision')）据此重取颜色。 */
function bump(): void {
  const v: number | undefined = AppStorage.get<number>(KEY_REVISION)
  AppStorage.setOrCreate<number>(KEY_REVISION, (v === undefined ? 0 : v) + 1)
}

export function kitSetMode(mode: KitMode): void {
  AppStorage.setOrCreate<string>(KEY_MODE, mode)
  bump()
}

export function kitSetSystemDark(dark: boolean): void {
  AppStorage.setOrCreate<boolean>(KEY_DARK, dark)
  bump()
}

export function kitSetScheme(scheme: string): void {
  AppStorage.setOrCreate<string>(KEY_SCHEME, scheme)
  bump()
}

/** 初始化（幂等）：没写过时补默认值，保证 @StorageProp 有键可订阅。 */
export function kitInitState(): void {
  if (AppStorage.get<string>(KEY_MODE) === undefined) {
    AppStorage.setOrCreate<string>(KEY_MODE, 'system')
  }
  if (AppStorage.get<boolean>(KEY_DARK) === undefined) {
    AppStorage.setOrCreate<boolean>(KEY_DARK, false)
  }
  if (AppStorage.get<string>(KEY_SCHEME) === undefined) {
    AppStorage.setOrCreate<string>(KEY_SCHEME, 'default')
  }
  if (AppStorage.get<number>(KEY_REVISION) === undefined) {
    AppStorage.setOrCreate<number>(KEY_REVISION, 0)
  }
}
