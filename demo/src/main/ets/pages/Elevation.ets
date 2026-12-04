/**
 * Elevation 页壳 —— 只放 @Entry，正文在 demo/ElevationLadder.ets。
 * 约束：pages/ 之间互不 import；共享件只走 demo/shared/。route 名固定 pages/Elevation。
 * 根用 KitTheme 包住：mode / scheme 取全局设置 demo.themeMode / demo.scheme，过渡由 KitTheme 负责，页面内不调 animateTo。
 */
import { AppTheme, KitStyleId, KitTheme, Md3SchemeId, Md3ThemeMode } from '@arkui-kit/md3';
import { ElevationLadder } from '../ElevationLadder';

@Entry
@Component
struct Elevation {
  @StorageLink('demo.themeMode') themeMode: Md3ThemeMode = Md3ThemeMode.System;
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;
  /** 全局设置：色板（页头齿轮面板写入），由 KitTheme({ scheme }) 消费并负责过渡。 */
  @StorageLink('demo.scheme') scheme: Md3SchemeId = 'default';
  /** 全局设置：风格（页头齿轮面板写入），由 KitTheme({ style }) 消费并负责过渡。 */
  @StorageLink('demo.style') demoStyle: KitStyleId = 'md3';

  build() {
    // @Entry 的 build() 根节点必须是容器组件（ArkTS 编译期约束），故外层多包一层 Column；
    // KitTheme 作为唯一子节点负责主题过渡。
    Column() {
      KitTheme({ mode: this.themeMode, scheme: this.scheme, style: this.demoStyle, duration: this.reduceMotion ? 0 : AppTheme.motion.duration.short4 }) {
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

