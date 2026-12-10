/**
 * KitThemeShell —— 兼容转发 struct（S6b-2）。
 *
 * 为什么是转发 struct 而不是别名：ArkTS 里把组件 struct 起别名唯一的合法写法是再声明一个 struct
 * 并原样转发属性。本组件已弃用，只为不破既有调用面；新代码请直接用 KitTheme。
 */
import { KitMode } from './KitModeState'
import { KitTheme } from './KitTheme'

/**
 * @deprecated 计划在 0.21.0 移除，改用 KitTheme（ADR 0012 / issue #209）。
 */
@Component
export struct KitThemeShell {
  @Prop mode: KitMode = 'system'
  @Prop paletteIndex: number = 0
  @Prop reduceMotion: boolean = false

  @Builder
  emptyContent() {
  }

  @BuilderParam content: () => void = this.emptyContent

  build() {
    KitTheme({ mode: this.mode, paletteIndex: this.paletteIndex, reduceMotion: this.reduceMotion }) {
      this.content()
    }
  }
}
