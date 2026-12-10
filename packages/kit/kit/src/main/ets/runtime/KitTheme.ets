/**
 * KitTheme —— 唯一实现的主题提供者（S6b-2）：模式 + 色板 + 动效三个维度。
 *
 * 参数面沿用 demo 既有调用形态（mode / paletteIndex / reduceMotion）：色板用下标而不是 id，
 * 避免调用方持有字符串常量；下标经 AppTheme.schemeIds 解析成 E4 的色板 id。
 * 旧名 `KitThemeShell` 作为兼容转发 struct 保留（见 KitThemeShell.ets，已标弃用）。
 */
import { AppTheme } from './KitAppTheme'
import { kitInitState, kitSetMode, kitSetScheme, KitMode } from './KitModeState'

@Component
export struct KitTheme {
  /** 目标模式；变化时触发一次过渡。 */
  @Prop @Watch('onModeChange') mode: KitMode = 'system'
  /** 目标色板下标（E4 色板表的序号；越界回落 0）。 */
  @Prop @Watch('onPaletteChange') paletteIndex: number = 0
  /** true = 不做过渡（减少动效）。 */
  @Prop reduceMotion: boolean = false

  aboutToAppear(): void {
    kitInitState()
    kitSetMode(this.mode)
    kitSetScheme(this.currentSchemeId())
  }

  onModeChange(): void {
    if (this.reduceMotion) {
      kitSetMode(this.mode)
    } else {
      animateTo({ duration: 200 }, () => {
        kitSetMode(this.mode)
      })
    }
  }

  onPaletteChange(): void {
    if (this.reduceMotion) {
      kitSetScheme(this.currentSchemeId())
    } else {
      animateTo({ duration: 200 }, () => {
        kitSetScheme(this.currentSchemeId())
      })
    }
  }

  private currentSchemeId(): string {
    const ids: string[] = AppTheme.schemeIds
    if (ids.length === 0) {
      return 'default'
    }
    return this.paletteIndex >= 0 && this.paletteIndex < ids.length ? ids[this.paletteIndex] : ids[0]
  }

  @Builder
  contentSlot() {
  }

  @BuilderParam content: () => void = this.contentSlot

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .height('100%')
  }
}
