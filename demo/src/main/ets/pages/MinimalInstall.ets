/**
 * MinimalInstall —— 最小接入示例页壳（约 20 行）：宿主只经适配层用 kit。
 *
 * route 名 pages/MinimalInstall；正文在 demo/MinimalInstallBody.ets（#119 起与底栏页签共用同一份），
 * 本壳只负责 @Entry 与「一次 kitSetMode 切主题」的演示（页签里不切，避免顶掉全局设置）。
 */
import { KitMode, kitSetMode } from '../adapters/kit.generated';
import { MinimalInstallPage } from '../MinimalInstallBody';

@Entry
@Component
struct MinimalInstall {
  aboutToAppear(): void {
    kitSetMode(KitMode.Light);
    console.info('DEMO_PAGE minimal-install-route');
  }

  build() {
    Column() {
      MinimalInstallPage()
    }
    .width('100%')
    .height('100%')
  }
}