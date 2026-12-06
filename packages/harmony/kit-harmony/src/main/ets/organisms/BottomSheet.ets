/**
 * KitBottomSheet —— 底部弹层有机体（鸿蒙包）：官方 bindSheet 载体（半模态转场），零自绘面板。
 *
 * props 与 md3 的 KitBottomSheet **同名同义**（visible / title / content / onClose），调用方无需改；
 * 遮罩点击与下拉关闭都经 SheetOptions.onDisappear 回写 onClose。高度 / 拖拽条 / 关闭键 / 圆角 / 底色
 * 全部是官方 SheetOptions 字段，不自己画浮层容器。
 *
 * 已知限制（登记为分歧）：官方半模态的高度档位用 SheetSize（FIT_CONTENT），md3 的「内容自适应 + 顶部圆角
 * radius.xl」由官方 radius 字段表达；材质（systemMaterial）本包不设——鸿蒙风格包不带材质入口，
 * 底栏 / 浮层的材质能力留在 md3 包（见 ADR 0010）。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitBottomSheet {
  @Prop visible: boolean = false;
  @Prop title: string = '';
  onClose: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  @Builder
  emptyContent() {
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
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
    // 载体是 bindSheet：宿主只占 0 尺寸——浮层由系统在页面级渲染，不进布局。
    Column()
      .width(0)
      .height(0)
      .bindSheet(this.visible, this.sheetBody, {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        // 系统半模态的底色与圆角用 token 覆盖（官方字段）。
        backgroundColor: this.colors().surfaceContainerHigh,
        radius: { topLeft: AppTheme.radius.xl, topRight: AppTheme.radius.xl },
        onDisappear: () => {
          // 遮罩点击 / 下拉关闭都要回写调用方，否则 visible 与真实可见性会分叉。
          this.onClose();
        }
      })
  }
}
