/**
 * KitTheme —— 主题切换动效 provider（唯一的组件形式主题过渡入口）。
 *
 * 为什么需要它：ArkUI 的 animateTo 只对**闭包内**发生的状态变化做插值过渡，平台没有「主题切换专用动画」：
 *   - WithTheme({ colorMode }) 只切配色域，不产生过渡；
 *   - ThemeControl.setDefaultTheme 只设默认主题，且必须在 build / loadContent 完成前调用；
 * 所以动效的唯一做法是把 AppTheme.setMode(...)（内部写 AppStorage 的 'md3.themeMode' 并 bump
 * 'md3.revision'）包进 animateTo 闭包。
 *
 * 用法：
 *   KitTheme({ mode: this.mode }) {
 *     Column() { ... }   // 订阅了 'md3.revision' 的子树
 *   }
 * 只改 mode：@Watch 触发一次过渡，内容子树靠 @StorageProp('md3.revision') 重取颜色。
 * 改 scheme（色板）同理：只换四套色板之一，与 mode 正交，两者各自触发一次过渡。
 * 改 style（风格）同理：'md3' 是当前唯一实现的风格，换风格 = 换 token 表 + theme 映射表，
 * 组件契约不动；与 mode / scheme 三个维度正交（色板只在 style='md3' 下有效）。
 *
 * V1 / V2：animateTo 与状态管理 V2 有已知不兼容（V2 下动画闭包里「改动前的额外修改」不生效）。
 * kit 目前是 V1（@StorageProp + 模块级常量），这里按 V1 落地；V2 消费方请改用 animateToImmediately，
 * 或在 provider 内自持 @State 只动画自己的状态。
 */
import { AppTheme, KitColorScheme, KitThemeMode, Md3SchemeId } from './AppTheme';

/** 包内私有风格 id（0.20.0 起 AppTheme 不再导出 KitStyleId：风格单一真源在 @arkui-kit/core 的 kit.style）。 */
type KitStyleId = 'md3' | 'harmony-next';

@Component
export struct KitTheme {
  /** 目标主题。变化时由 @Watch 触发一次过渡（首帧对齐不走动画）。 */
  @Prop @Watch('onModeChange') mode: KitThemeMode = KitThemeMode.System;
  /**
   * 目标色板（default / green / blue / orange）。与 mode 正交：只换色板，不动明暗。
   * 变化时由 @Watch 下发 AppTheme.setScheme（包进 animateTo 时与 mode 走同一条过渡路径）。
   */
  @Prop @Watch('onSchemeChange') scheme: Md3SchemeId = 'default';
  /**
   * 目标风格（当前只有 'md3'）。与 scheme / mode 正交：只换 token 表，不动色板与明暗。
   * 变化时由 @Watch 下发 AppTheme.setStyle，与 mode / scheme 走同一条过渡路径。
   */
  @Prop @Watch('onStyleChange') style: KitStyleId = 'md3';
  /** false = 直接 setMode 不包闭包；「减少动效」另有 AppTheme.motionDuration 归零兜底。 */
  @Prop animate: boolean = true;
  /** 过渡时长，缺省取 motion.duration.short4（200ms）；可覆盖，减少动效开启时内部一律归 0。 */
  @Prop duration: number = AppTheme.motion.duration.short4;
  /** 过渡曲线，缺省取 motion.easing.standard（cubic-bezier(0.2, 0, 0, 1)）；可覆盖。 */
  @Prop curve: ICurve = AppTheme.motion.easing.standard;
  /** 兜底「淡出→换色→淡入」（时长 motion.duration.short2）；默认关，只在属性插值不生效的目标组件上才开。 */
  @Prop crossfade: boolean = false;
  @BuilderParam content: () => void = this.emptyContent;

  /** crossfade 兜底用：默认 1，不启用时恒为 1，不产生额外动画。 */
  @State fadeAlpha: number = 1;
  /** 主题版本号：切明暗 / 色板 / 风格都会 +1；下面的页面底画布靠它重取 surface。 */
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  /** 页面底画布用色：与页内组件同源（AppTheme），保证 light / dark 下页面底不会露白。 */
  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    // 首帧对齐：AppStorage 里的当前风格/模式/色板与 prop 不一致时先无动画地对齐，避免首屏播一次过渡。
    if (AppTheme.style !== this.style) {
      AppTheme.setStyle(this.style);
    }
    if (AppTheme.schemeId !== this.scheme) {
      AppTheme.setScheme(this.scheme);
    }
    if (AppTheme.mode !== this.mode) {
      AppTheme.setMode(this.mode);
    }
  }

  private onStyleChange(propName: string): void {
    const next: KitStyleId = this.style;
    if (!this.animate) {
      AppTheme.setStyle(next);
      return;
    }
    // 与 onModeChange 同一套路：状态写入必须发生在闭包内，属性变化才会被本次 animateTo 记为动画起点。
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(this.duration),
      curve: this.curve
    }, () => {
      AppTheme.setStyle(next);
    });
  }

  private onSchemeChange(propName: string): void {
    const next: Md3SchemeId = this.scheme;
    if (!this.animate) {
      AppTheme.setScheme(next);
      return;
    }
    // 与 onModeChange 同一套路：状态写入必须发生在闭包内，属性变化才会被本次 animateTo 记为动画起点。
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(this.duration),
      curve: this.curve
    }, () => {
      AppTheme.setScheme(next);
    });
  }

  private onModeChange(propName: string): void {
    const next: KitThemeMode = this.mode;
    if (!this.animate) {
      AppTheme.setMode(next);
      return;
    }
    if (this.crossfade) {
      this.fadeSwap(next);
      return;
    }
    // 关键：状态写入必须发生在闭包内，属性变化才会被本次 animateTo 记为动画起点。
    this.getUIContext().animateTo({
      duration: AppTheme.motionDuration(this.duration),
      curve: this.curve
    }, () => {
      AppTheme.setMode(next);
    });
  }

  /** 兜底：单棵树做不了真双树交叉淡化，这里把换色那一帧藏在全透明之下。 */
  private fadeSwap(next: KitThemeMode): void {
    const fade: number = AppTheme.motionDuration(AppTheme.motion.duration.short2);
    this.getUIContext().animateTo({ duration: fade, curve: AppTheme.motion.easing.linear }, () => {
      this.fadeAlpha = 0;
      AppTheme.setMode(next);
    });
    this.getUIContext().animateTo({ duration: fade, curve: AppTheme.motion.easing.linear, delay: fade }, () => {
      this.fadeAlpha = 1;
    });
  }

  @Builder
  emptyContent() {
  }

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .height('100%')
    // 页面根画布：KitTheme 包住所有页内容，这一层上底色等于一次性覆盖全部页根（此前页面根无底色）。
    .backgroundColor(this.colors().surface)
    .opacity(this.fadeAlpha)
  }
}
