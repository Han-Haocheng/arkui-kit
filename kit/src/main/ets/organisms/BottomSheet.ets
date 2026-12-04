/**
 * KitBottomSheet —— 底部弹层有机体：**真 bindSheet 载体**（官方半模态转场，材质在全页面生效）。
 *
 * 为什么换载体：自绘 Stack 面板挂 systemMaterial 官方不生效——生效位只有弹窗类/弹窗接口/
 * Slider·Toggle·Select，以及 Navigation 标题栏与横向 Tabs 底栏（docs/facts/harmony-immersive-constraints.md §1）。
 *
 * 对外 props 契约不变（visible / title / content / onClose，另加可选 material）；调用方无需改，
 * 只是遮罩点击与下拉关闭都统一经 onDisappear 回写 onClose。
 * 材质生效 = AppMaterial.allows(material)（**与风格无关**：两套风格下都能开；本目录不许出现风格 id 判断）。
 *
 * 四态：hidden / visible / dragging（系统拖拽条）/ disabled（由调用方决定不置 visible）。
 */
import { uiMaterial } from '@kit.ArkUI';
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { AppMaterial, MaterialRole } from '../theme/AppMaterial';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitBottomSheet {
  @Prop visible: boolean = false;
  @Prop title: string = '';
  /** 面板材质档位；默认 None = 纯 token 外观。是否真生效由 AppMaterial.allows() 决定。 */
  @Prop material: MaterialRole = MaterialRole.None;
  onClose: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  @Builder
  emptyContent() {
  }

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 材质只在这个官方载体上设：bindSheet 属「半模态转场」，是官方全页面生效位。 */
  private materialOrUndefined(): uiMaterial.Material | undefined {
    return AppMaterial.allows(this.material) ? AppMaterial.resolve(this.material, false) : undefined;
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
