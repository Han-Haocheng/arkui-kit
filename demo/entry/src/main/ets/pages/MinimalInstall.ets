/**
 * MinimalInstall —— 最小接入示例页壳（约 20 行）：宿主只经适配层用 kit。
 *
 * route 名 pages/MinimalInstall；正文在 demo/MinimalInstallBody.ets（#119 起与底栏页签共用同一份）。
 * 本壳只负责 @Entry 与「进本路由演示一次主题切换」：写的是唯一真源 AppStorage 的 demo.themeMode，
 * 再由页面根 KitThemeShell 消费、落到当前生效的包里。不再直接调 kitSetMode——那会绕过真源，
 * 造成「包内已切 Light、设置面板仍显示旧模式」的双真源（#202 P0-5）。
 */
import { KitMode, KitThemeShell } from '../adapters/kit.generated';
import { MinimalInstallPage } from '../MinimalInstallBody';

@Entry
@Component
struct MinimalInstall {
  /** 唯一真源：设置面板写它、各页根 KitThemeShell 读它（不另设第二条写路径）。 */
  @StorageLink('demo.themeMode') themeMode: KitMode = KitMode.System;
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;
  @StorageLink('demo.paletteIndex') paletteIndex: number = 0;

  aboutToAppear(): void {
    // 演示一次主题切换：改真源即可，包内主题由页面根 KitThemeShell 负责落地。
    this.themeMode = KitMode.Light;
    console.info('DEMO_PAGE minimal-install-route');
  }

  build() {
    Column() {
      KitThemeShell({ mode: this.themeMode, paletteIndex: this.paletteIndex, reduceMotion: this.reduceMotion }) {
        Column() {
          MinimalInstallPage()
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
  }
}