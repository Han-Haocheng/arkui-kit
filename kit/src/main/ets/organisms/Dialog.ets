/**
 * KitDialog —— 对话框有机体：遮罩 + 面板 + 标题/正文 + 动作区。
 *
 * 四态：hidden / visible / confirm / cancel（按钮各自回调）。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { KitButton, KitButtonVariant } from '../atoms/Button';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitDialog {
  @Prop visible: boolean = false;
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop confirmLabel: string = '确定';
  @Prop cancelLabel: string = '取消';

  onConfirm: () => void = () => {};
  onCancel: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  build() {
    if (this.visible) {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.colors().scrim)
          .opacity(AppTheme.state.scrimDialog)
        Column({ space: AppTheme.spacing.md }) {
          KitText({ content: this.title, textScale: KitTextScale.TitleLarge, tone: KitTextTone.OnSurface })
          if (this.message !== '') {
            KitText({ content: this.message, textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
          }
          Row({ space: AppTheme.spacing.sm }) {
            KitButton({
              label: this.cancelLabel,
              variant: KitButtonVariant.Text,
              onTap: () => {
                this.onCancel();
              }
            })
            KitButton({
              label: this.confirmLabel,
              variant: KitButtonVariant.Filled,
              onTap: () => {
                this.onConfirm();
              }
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.End)
        }
        .width('86%')
        .padding(AppTheme.spacing.lg)
        .backgroundColor(this.colors().surfaceContainerHigh)
        .borderRadius(AppTheme.radius.xl)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
    }
  }
}
