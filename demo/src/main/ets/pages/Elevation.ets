/**
 * Elevation 页壳 —— 只放 @Entry，正文在 demo/ElevationLadder.ets。
 * 约束：pages/ 之间互不 import；共享件只走 demo/shared/。route 名固定 pages/Elevation。
 * 根用 KitTheme 包住：mode 取全局设置 demo.themeMode，过渡由 KitTheme 负责，页面内不调 animateTo。
 */
import { AppTheme, KitTheme, Md3ThemeMode } from '@arkui-kit/md3';
import { ElevationLadder } from '../ElevationLadder';

@Entry
@Component
struct Elevation {
  @StorageLink('demo.themeMode') themeMode: Md3ThemeMode = Md3ThemeMode.System;
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;

  build() {
    // @Entry 的 build() 根节点必须是容器组件（ArkTS 编译期约束），故外层多包一层 Column；
    // KitTheme 作为唯一子节点负责主题过渡。
    Column() {
      KitTheme({ mode: this.themeMode, duration: this.reduceMotion ? 0 : AppTheme.motion.short }) {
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

