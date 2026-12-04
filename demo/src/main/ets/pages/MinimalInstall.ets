/**
 * MinimalInstall —— 最小接入示例（约 20 行）：宿主只经 '@arkui-kit/md3' 包名入口用 kit。
 *
 * route 名 pages/MinimalInstall；证明「一条 HAR 依赖 + 一次 AppTheme.setMode」即可渲染，
 * 不需要拷贝 tokens/theme/atoms 源码，也不需要第二套宿主工程。
 */
import { AppTheme, KitButton, KitButtonVariant, KitColorScheme, KitText, KitTextScale, KitTextTone, Md3ThemeMode } from '@arkui-kit/md3';

@Entry
@Component
struct MinimalInstall {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    AppTheme.setMode(Md3ThemeMode.Light);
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
    .backgroundColor(this.colors().surface)
  }
}
