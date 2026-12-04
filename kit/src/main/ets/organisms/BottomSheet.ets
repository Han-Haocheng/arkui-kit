/**
 * KitBottomSheet —— 底部弹层有机体：遮罩 + 拖拽把手 + 面板（自绘 Stack，非 bindSheet，故不挂系统材质）。
 *
 * 四态：hidden / visible / dragging（把手示意）/ disabled（不响应，由调用方不渲染）。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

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

  build() {
    if (this.visible) {
      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.colors().scrim)
          .opacity(AppTheme.state.scrimSheet)
          .onClick(() => {
            this.onClose();
          })
        Column({ space: AppTheme.spacing.md }) {
          Row()
            .width(AppTheme.spacing.xxl)
            .height(AppTheme.spacing.xs)
            .borderRadius(AppTheme.radius.full)
            .backgroundColor(this.colors().outlineVariant)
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
        .backgroundColor(this.colors().surfaceContainerHigh)
        .borderRadius({ topLeft: AppTheme.radius.xl, topRight: AppTheme.radius.xl })
      }
      .width('100%')
      .height('100%')
    }
  }
}
