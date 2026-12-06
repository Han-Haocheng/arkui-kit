/**
 * MinimalInstallPage —— 最小接入示例正文（#119 从 pages/MinimalInstall.ets 抽出，页壳/页签共用）。
 *
 * 页壳 pages/MinimalInstall.ets 只放 @Entry + AppTheme.setMode（route 演示）；
 * 底栏「最小安装」页签直接放本组件，**不在这里切模式**——否则一进页签就把全局设置顶掉。
 */
import { AppTheme, KitButton, KitButtonVariant, KitColorScheme, KitText, KitTextScale, KitTextTone } from './adapters/kit.generated';

@Component
export struct MinimalInstallPage {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE minimal-install');
  }

  build() {
    Column({ space: AppTheme.spacing.lg }) {
      KitText({ content: '最小接入：oh-package.json5 只加 @arkui-kit/md3', textScale: KitTextScale.TitleMedium })
      KitText({
        content: '主题由 AppTheme.setMode 一处切换，组件用 @StorageProp(md3.revision) 自动重建。',
        textScale: KitTextScale.BodyMedium,
        tone: KitTextTone.OnSurfaceVariant
      })
      KitButton({
        label: 'HAR 依赖可用',
        variant: KitButtonVariant.Filled,
        onTap: () => { console.info('DEMO_TAP minimal-install'); }
      })
    }
    .width('100%')
    .height('100%')
    .padding(AppTheme.spacing.lg)
    .alignItems(HorizontalAlign.Start)
  }
}
