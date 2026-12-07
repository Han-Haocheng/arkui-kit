/**
 * KitTopBar —— 有机体（ADR 0012 / S5）。载体 = advanced/ComposeTitleBar（两档表统一值：harmony 档 HDS 行降为此）。
 * 已知不承载：HDS 导航视觉（hdsNavStyle）。
 */
import { ComposeTitleBar } from '@kit.ArkUI'

@Component
export struct KitTopBar {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @Prop backEnabled: boolean = true;
  @Prop elevated: boolean = false;
  @Prop busy: boolean = false;
  onBack: () => void = () => {};
  @BuilderParam actions: () => void = this.emptyActions;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  @Builder
  emptyActions() {
  }

  build() {
    Column() {
      ComposeTitleBar({ title: this.title })
      if (this.busy) {
        LoadingProgress().width(16).height(16)
      }
      this.actions()
    }
    .width('100%')
    .onClick(() => {
      if (this.showBack && this.backEnabled) {
        this.onBack()
      }
    })
  }
}
