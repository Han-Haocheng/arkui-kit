/**
 * MinimalInstallPage —— 最小接入示例正文（#119 从 pages/MinimalInstall.ets 抽出，页壳/页签共用）。
 *
 * 页壳 pages/MinimalInstall.ets 只放 @Entry + AppTheme.setMode（route 演示）；
 * 底栏「最小接入」页签直接放本组件，**不在这里切模式**——否则一进页签就把全局设置顶掉。
 */
// 组件经风格门面取；主题 / 枚举走适配层（门面只承载组件）。
import { AppTheme, KitButtonVariant, KitColorScheme, KitTextScale, KitTextTone } from './adapters/kit.generated';
import { KitButton, KitText } from './facade.generated';

@Component
export struct MinimalInstallPage {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 按钮点击次数：onTap 真的连到页面状态并被人读，本页不留只 console.info 的空回调。 */
  @State tapCount: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE minimal-install');
  }

  build() {
    Column({ space: AppTheme.spacing.lg }) {
      KitText({ content: '最小接入', textScale: KitTextScale.TitleMedium })
      // 首行一句话说清用途（#178）：这页不是「安装教程」，是「消费 HAR 的最少代码」。
      KitText({
        content: '本页演示消费 HAR 的最少代码：oh-package.json5 只加一条 @arkui-kit/md3 依赖，页面根包一层 KitThemeShell 就能直接用组件。',
        textScale: KitTextScale.BodyMedium,
        tone: KitTextTone.OnSurfaceVariant
      })
      KitText({
        content: '主题由 AppTheme.setMode 一处切换，组件用 @StorageProp(md3.revision) 自动重建。',
        textScale: KitTextScale.BodyMedium,
        tone: KitTextTone.OnSurfaceVariant
      })
      KitButton({
        label: 'HAR 依赖可用',
        variant: KitButtonVariant.Filled,
        onTap: () => {
          this.tapCount += 1;
        }
      })
      KitText({
        content: 'onTap 已触发 ' + String(this.tapCount) + ' 次（回调真的回写页面状态，不是空函数）',
        textScale: KitTextScale.LabelSmall,
        tone: KitTextTone.OnSurfaceVariant
      })
    }
    .width('100%')
    .height('100%')
    .padding(AppTheme.spacing.lg)
    .alignItems(HorizontalAlign.Start)
  }
}
