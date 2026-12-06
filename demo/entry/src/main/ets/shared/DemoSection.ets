/**
 * DemoSection —— demo 各页统一的「段」容器（#204 P1-4）。
 *
 * 为什么抽出来：原子 / 分子 / 有机体三页原来是「一屏平铺 10~11 段、段标题各写一遍 KitText」，
 * 字号 / 颜色 / 段间距在三个文件里各维护一份，改一处就漂一处；过载段（例如 Button 一屏 8 个实例）
 * 也没有任何视觉边界。本组件把「段标题样式 + 段容器 + 段内间距」收成一处真源：
 *   - 标题：LabelSmall + Primary（与页面副标题 OnSurfaceVariant 区分开）；
 *   - 提示（可选）：LabelSmall + OnSurfaceVariant，放原来夹在段间的说明文字；
 *   - 容器：surfaceContainerLow + radius.lg + spacing.md 内边距，段与段一眼分得开；
 *   - 内容走 @BuilderParam 尾随闭包（与 KitThemeShell 同一写法），不复制任何组件用法。
 *
 * 颜色/尺寸/字号一律取 AppTheme：本文件不写色值字面量，也不用 $r('app.color…')。
 */
import { AppTheme, KitColorScheme, KitTextScale, KitTextTone } from '../adapters/kit.generated';
import { KitText } from '../facade.generated';

@Component
export struct DemoSection {
  /** 段标题（原来的段内首个 KitText）。 */
  @Prop title: string = '';
  /** 段提示（可选）：原来夹在段间、或段首的说明行。 */
  @Prop hint: string = '';
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @BuilderParam content: () => void = this.emptyContent;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  @Builder
  emptyContent() {
    Column() {
    }
  }

  build() {
    Column({ space: AppTheme.spacing.sm }) {
      Column({ space: AppTheme.spacing.xs }) {
        KitText({ content: this.title, textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })
        if (this.hint !== '') {
          KitText({ content: this.hint, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: AppTheme.spacing.sm }) {
        this.content()
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(AppTheme.spacing.md)
    .borderRadius(AppTheme.radius.lg)
    .backgroundColor(this.colors().surfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
  }
}
