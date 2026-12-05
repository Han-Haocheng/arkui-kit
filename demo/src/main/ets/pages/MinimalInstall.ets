/**
 * MinimalInstall —— 最小接入示例页壳（约 20 行）：宿主只经 '@arkui-kit/md3' 包名入口用 kit。
 *
 * route 名 pages/MinimalInstall；正文在 demo/MinimalInstallBody.ets（#119 起与底栏页签共用同一份），
 * 本壳只负责 @Entry 与「一次 AppTheme.setMode 切主题」的演示（页签里不切，避免顶掉全局设置）。
 */
import { AppTheme, Md3ThemeMode } from '@arkui-kit/md3';
import { MinimalInstallPage } from '../MinimalInstallBody';

@Entry
@Component
struct MinimalInstall {
  aboutToAppear(): void {
    AppTheme.setMode(Md3ThemeMode.Light);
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
