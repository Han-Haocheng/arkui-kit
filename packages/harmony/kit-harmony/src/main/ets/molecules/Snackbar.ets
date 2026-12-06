/**
 * KitSnackbar —— MD3 轻提示（鸿蒙包）：官方 HdsSnackBar 承载，零自绘。
 *
 * props 与 md3 的 KitSnackbar **同名同义**（show / message / actionLabel / duration / onAction / onHide），
 * 受控口径不变：show 是 @Prop 单向受控，组件只上报 onAction / onHide，由调用方回写 show。
 *
 * 载体差异（HdsSnackBar 是**命令式**类，不是声明式组件；SDK @hms.hds.HdsSnackBar.d.ets:
 * 23 constructor(uiContext) / 35 show(icon, message, operation, style?) / 47 dismiss()）：
 *   1. 本组件把 show 的布尔态映射到 bar.show() / bar.dismiss()，宿主布局为 0 尺寸空 Row，
 *      浮层位置、背板、安全区避让由 HDS 自己给，不再像 md3 那样把 Stack 贴到宿主页面底部。
 *   2. HDS 的 icon 参数必填但字段全可选，本包没有图标 prop，传空对象 = 不显示图标。
 *   3. HDS 的 operation 参数必填：有 actionLabel 时用官方 TEXT_ONLY 文字按钮接 onContentClick；
 *      没有 actionLabel 时给官方关闭按钮（CLOSE_BUTTON_ONLY），点它上报 onHide —— md3 此时
 *      完全没有操作区，这是官方件强制的形态差异。
 *   4. 自动消失由 HDS 的 duration 管；HDS 没有「已消失」回调，本包另起一个同 duration 的计时器
 *      只用来上报 onHide（把 show 回写成 false），不参与视觉。
 */
import {
  HdsSnackBar,
  SnackBarIconOptions,
  SnackBarMessageOptions,
  SnackBarOperationOptions,
  SnackBarOperationType,
  SnackBarStyleOptions
} from '@kit.UIDesignKit';

@Component
export struct KitSnackbar {
  /** 可见性（受控）。@Watch 同步到 HDS：true → show()，false → dismiss()。 */
  @Prop @Watch('syncVisibility') show: boolean = false;
  @Prop message: ResourceStr = '';
  /** 动作按钮文案；空串不出文字按钮（官方操作区改给关闭按钮，见文件头）。 */
  @Prop actionLabel: string = '';
  /** 自动消失时长（毫秒）；<= 0 表示常驻（HDS 的 duration 同为 <= 0 常驻）。 */
  @Prop duration: number = 4000;

  onAction: () => void = () => {};
  /** 计时到点回调：只上报「该关了」，show 由调用方回写。 */
  onHide: () => void = () => {};

  private bar: HdsSnackBar | null = null;
  private timerId: number = -1;

  aboutToAppear(): void {
    this.bar = new HdsSnackBar(this.getUIContext());
    if (this.show) {
      this.present();
    }
  }

  aboutToDisappear(): void {
    this.clearTimer();
    if (this.bar !== null) {
      this.bar.dismiss();
    }
  }

  private syncVisibility(): void {
    if (this.show) {
      this.present();
    } else {
      this.dismissBar();
    }
  }

  private present(): void {
    if (this.bar === null) {
      return;
    }
    const icon: SnackBarIconOptions = {};
    const message: SnackBarMessageOptions = { content: this.message };
    this.bar.show(icon, message, this.operationOptions(), this.styleOptions());
    this.armTimer();
  }

  private dismissBar(): void {
    this.clearTimer();
    if (this.bar !== null) {
      this.bar.dismiss();
    }
  }

  private operationOptions(): SnackBarOperationOptions {
    if (this.actionLabel !== '') {
      const text: SnackBarOperationOptions = {
        operationType: SnackBarOperationType.TEXT_ONLY,
        content: this.actionLabel,
        contentAccessibilityText: this.actionLabel,
        onContentClick: () => {
          this.onAction();
        }
      };
      return text;
    }
    const close: SnackBarOperationOptions = {
      operationType: SnackBarOperationType.CLOSE_BUTTON_ONLY,
      closeButtonAccessibilityText: '关闭',
      onCloseButtonClick: () => {
        this.onHide();
      }
    };
    return close;
  }

  private styleOptions(): SnackBarStyleOptions {
    const style: SnackBarStyleOptions = { duration: this.duration };
    return style;
  }

  private armTimer(): void {
    this.clearTimer();
    if (this.duration <= 0) {
      return;
    }
    this.timerId = setTimeout(() => {
      this.timerId = -1;
      this.onHide();
    }, this.duration);
  }

  private clearTimer(): void {
    if (this.timerId >= 0) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }
  }

  build() {
    // 0 尺寸宿主：浮层本身由 HDS 挂到 UIContext 上，本组件不进布局、不参与命中测试、不读屏。
    Row()
      .width(0)
      .height(0)
      .hitTestBehavior(HitTestMode.None)
      .accessibilityLevel('no')
  }
}
