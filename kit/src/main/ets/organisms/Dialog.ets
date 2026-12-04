/**
 * KitDialog —— 对话框有机体：官方 @CustomDialog 载体（CustomDialogControllerOptions.systemMaterial）。
 *
 * 为什么换载体：自绘 Stack 面板挂 systemMaterial 官方不生效；弹窗类（含 CustomDialog）是官方
 * 「全页面」生效位（见 docs/facts/harmony-immersive-constraints.md §1）。
 *
 * 对外 props 契约不变（visible / title / message / confirmLabel / cancelLabel / onConfirm / onCancel；
 * #40 起不再有 material prop）：内部把自绘面板换成 CustomDialogController + @CustomDialog 面板，调用方不用改。
 * 材质只在这个官方载体上设，且**在生效位自动生效**：组件内固定角色 ULTRA_THICK（弹窗需强遮挡背景，官方档位建议见
 * docs/facts/harmony-immersive-constraints.md §5）；总关 → Material.empty（显式关）、设备不支持 → undefined。
 * 不生效时回落 token 外观（surfaceContainerHigh 底 / radius.xl 圆角，走控制器选项的 backgroundColor + cornerRadius）。
 *
 * 四态：hidden / visible / confirm / cancel（按钮各自回调）。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { KitButton, KitButtonVariant } from '../atoms/Button';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';
import { AppMaterial, MaterialRole } from '../theme/AppMaterial';

/** KitDialog 的固定材质角色：弹窗要强遮挡背景，取最厚的 ULTRA_THICK。 */
const KIT_DIALOG_MATERIAL_ROLE: MaterialRole = MaterialRole.UltraThick;

/**
 * 面板本体：@CustomDialog 是官方弹窗生效位，材质只在控制器选项上设（见 KitDialog.aboutToAppear）。
 * 背景 / 圆角 / 材质都归系统容器（customStyle=false），本面板只管内容，避免「面板底色盖住材质」。
 */
@CustomDialog
struct KitDialogPanel {
  controller?: CustomDialogController;
  title: string = '';
  message: string = '';
  confirmLabel: string = '确定';
  cancelLabel: string = '取消';
  onConfirm: () => void = () => {};
  onCancel: () => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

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

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private controller: CustomDialogController | undefined = undefined;

  private colors(): Md3ColorScheme {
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
      // customStyle=false：保留系统弹窗容器——材质正是画在这个容器上；容器背景/圆角用 token 覆盖。
      customStyle: false,
      backgroundColor: this.colors().surfaceContainerHigh,
      cornerRadius: AppTheme.radius.xl,
      // 总关时必须显式传 Material.empty（ENABLE/DEFAULT 下弹窗默认就出材质，不设关不掉）；设备不支持 → undefined。
      systemMaterial: AppMaterial.resolve(KIT_DIALOG_MATERIAL_ROLE, false),
      // 点击遮罩 / 返回键关闭：按「取消」语义回写调用方（程序化 close() 不触发 cancel）。
      cancel: () => {
        this.onCancel();
      }
    });
    if (this.visible) {
      this.controller.open();
    }
  }

  /** visible 单向驱动：true → open()，false → close()。 */
  private onVisibleChanged(): void {
    const active: CustomDialogController | undefined = this.controller;
    if (active === undefined) {
      return;
    }
    if (this.visible) {
      active.open();
    } else {
      active.close();
    }
  }

  build() {
    // 弹窗是浮层：宿主 0 尺寸，不进布局（#33 教训：叠层节点不参与布局）。
    Column()
      .width(0)
      .height(0)
  }
}
