/**
 * KitBottomSheet —— 底部弹层有机体：**真 bindSheet 载体**（官方半模态转场，材质在全页面生效）。
 *
 * 为什么换载体：自绘 Stack 面板挂 systemMaterial 官方不生效——生效位只有弹窗类/弹窗接口/
 * Slider·Toggle·Select，以及 Navigation 标题栏与横向 Tabs 底栏（docs/facts/harmony-immersive-constraints.md §1）。
 *
 * 对外 props 契约不变（visible / title / content / onClose；#40 起不再有 material prop）；调用方无需改，
 * 只是遮罩点击与下拉关闭都统一经 onDisappear 回写 onClose。
 * 材质**在生效位自动生效**：组件内固定角色 THICK（需遮挡背景，官方档位建议见
 * docs/facts/harmony-immersive-constraints.md §5），实例由 AppMaterial.resolve() 决定
 * （总关 → Material.empty、设备不支持 → undefined）；**与风格无关**，本目录不许出现风格 id 判断。
 *
 * 四态：hidden / visible / dragging（系统拖拽条）/ disabled（由调用方决定不置 visible）。
 */
import { uiMaterial } from '@kit.ArkUI';
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { AppMaterial, MaterialRole } from '../theme/AppMaterial';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

/** KitBottomSheet 的固定材质角色：半模态是「需遮背景的浮层」，取 THICK。 */
const KIT_BOTTOM_SHEET_MATERIAL_ROLE: MaterialRole = MaterialRole.Thick;

@Component
export struct KitBottomSheet {
  @Prop visible: boolean = false;
  @Prop title: string = '';
  onClose: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  @Builder
  emptyContent() {
  }

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /**
   * 材质只在这个官方载体上设：bindSheet 属「半模态转场」，是官方全页面生效位。
   * 不 gate 在 allows() 上：总关时必须显式传 Material.empty——DEFAULT / ENABLE 下 bindSheet 默认就出材质，
   * 不设该选项（undefined）关不掉（#40 的根因）。设备不支持时 resolve 返回 undefined，等价于不设。
   */
  private materialOrUndefined(): uiMaterial.Material | undefined {
    return AppMaterial.resolve(KIT_BOTTOM_SHEET_MATERIAL_ROLE, false);
  }

  @Builder
  sheetBody() {
    Column({ space: AppTheme.spacing.md }) {
      KitText({ content: this.title, textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      this.content()
    }
    .width('100%')
    .padding({
      left: AppTheme.spacing.lg,
      right: AppTheme.spacing.lg,
      top: AppTheme.spacing.md,
      bottom: AppTheme.spacing.xxl
    })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    // 载体是 bindSheet：宿主只占 0 尺寸——浮层由系统在页面级渲染，不进布局（#33 教训：叠层节点不进布局）。
    Column()
      .width(0)
      .height(0)
      .bindSheet(this.visible, this.sheetBody, {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        // 材质不生效时的回落底色；材质生效后系统会把 backgroundColor 恢复为透明（官方语义）。
        backgroundColor: this.colors().surfaceContainerHigh,
        radius: { topLeft: AppTheme.radius.xl, topRight: AppTheme.radius.xl },
        systemMaterial: this.materialOrUndefined(),
        onDisappear: () => {
          // 遮罩点击 / 下拉关闭都要回写调用方，否则 visible 与真实可见性会分叉。
          this.onClose();
        }
      })
  }
}
