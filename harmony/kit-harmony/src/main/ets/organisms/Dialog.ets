/**
 * KitDialog —— 对话框有机体（鸿蒙包）：官方 @CustomDialog 载体，零自绘面板。
 *
 * props 与 md3 的 KitDialog **同名同义**（visible / title / message / confirmLabel / cancelLabel / onConfirm / onCancel），
 * 调用方不用改。面板本体是官方 @CustomDialog 结构，背景 / 圆角 / 遮罩 / 弹出动画全部走
 * CustomDialogControllerOptions 的官方字段（backgroundColor / cornerRadius / autoCancel / cancel）；
 * 内容只用官方 Column / Row / Text（经 KitText / KitButton），不自己画卡片容器。
 *
 * 已知限制（登记为分歧）：官方弹窗容器不提供 shadow / outline 的 token 入口时不设（本包只设 backgroundColor 与
 * cornerRadius 两个官方字段），md3 的 surfaceContainerHigh + radius.xl 与系统容器的叠加效果未人测。
 * 点击遮罩 / 返回键关闭按「取消」语义回写 onCancel（程序化 close() 不触发 cancel）。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitButton, KitButtonVariant } from '../atoms/Button';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

/** 面板本体：官方 @CustomDialog 是弹窗的官方生效位；背景 / 圆角归系统容器（customStyle=false），本面板只管内容。 */
@CustomDialog
struct KitDialogPanel {
  controller?: CustomDialogController;
  title: string = '';
  message: string = '';
  confirmLabel: string = '确定';
  cancelLabel: string = '取消';
  onConfirm: () => void = () => {};
  onCancel: () => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  build() {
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
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(AppTheme.spacing.lg)
  }
}

@Component
export struct KitDialog {
  @Prop @Watch('onVisibleChanged') visible: boolean = false;
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop confirmLabel: string = '确定';
  @Prop cancelLabel: string = '取消';

  onConfirm: () => void = () => {};
  onCancel: () => void = () => {};

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private controller: CustomDialogController | undefined = undefined;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    this.controller = new CustomDialogController({
      builder: KitDialogPanel({
        title: this.title,
        message: this.message,
        confirmLabel: this.confirmLabel,
        cancelLabel: this.cancelLabel,
        onConfirm: () => {
          this.onConfirm();
        },
        onCancel: () => {
          this.onCancel();
        }
      }),
      autoCancel: true,
      // customStyle=false：保留系统弹窗容器；容器背景 / 圆角用 token 覆盖。
      customStyle: false,
      backgroundColor: this.colors().surfaceContainerHigh,
      cornerRadius: AppTheme.radius.xl,
      // 点击遮罩 / 返回键关闭：按「取消」语义回写调用方。
      cancel: () => {
        this.onCancel();
      }
    });
    if (this.visible) {
      this.controller.open();
    }
  }

  private onVisibleChanged(): void {
    if (this.controller === undefined) {
      return;
    }
    if (this.visible) {
      this.controller.open();
    } else {
      this.controller.close();
    }
  }

  build() {
    // 载体是 @CustomDialog：宿主只占 0 尺寸，弹窗由系统在页面级渲染，不进布局。
    Column()
      .width(0)
      .height(0)
  }
}
