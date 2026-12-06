/**
 * Elevation 页壳 —— 只放 @Entry，正文在 demo/ElevationLadder.ets。
 * 约束：pages/ 之间互不 import；共享件只走 demo/shared/。route 名固定 pages/Elevation。
 * 根用适配层的 KitThemeShell 包住：mode / 色板下标取全局设置 demo.themeMode / demo.paletteIndex，
 * 过渡由适配层按风格分发（md3 → KitTheme；鸿蒙包无对应件时只做透传），页面内不调 animateTo。
 */
import { KitMode, KitThemeShell } from '../adapters/kit.generated';
import { ElevationLadder } from '../ElevationLadder';

@Entry
@Component
struct Elevation {
  @StorageLink('demo.themeMode') themeMode: KitMode = KitMode.System;
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;
  /** 全局设置：色板下标（页头齿轮面板写入），由适配层的 KitThemeShell 消费并负责过渡。 */
  @StorageLink('demo.paletteIndex') paletteIndex: number = 0;

  build() {
    // @Entry 的 build() 根节点必须是容器组件（ArkTS 编译期约束），故外层多包一层 Column。
    Column() {
      KitThemeShell({ mode: this.themeMode, paletteIndex: this.paletteIndex, reduceMotion: this.reduceMotion }) {
        Column() {
          ElevationLadder()
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
  }
}
