/**
 * DemoPageHeader —— demo 分层页面的公共页头：返回 + 标题 + 全局设置（齿轮 → bindSheet 半模态面板）。
 *
 * 设置面板正文已抽到 shared/SettingsPanel.ets（#119）：底栏「设置」页签放同一份组件，
 * 页头齿轮的半模态放「SettingsPanel + 完成按钮」。两处入口读写同一批 AppStorage key
 * （demo.themeMode / demo.style / demo.scheme / demo.reduceMotion / demo.systemMaterial），
 * 保证各页同步、切页不丢、改动立即生效。
 *
 * 为什么齿轮与面板单独成一个子组件（DemoSettingsButton），而不是写在 DemoPageHeader 的 @Builder 里：
 * 页头的 actions 由 KitTopBar 以 @BuilderParam 调用，生成代码是「this.actions()」（不 bind），
 * 于是 builder 里的 this 指向 TopBar 实例，再取 this.sheetContent 会抛
 * TypeError: Cannot read property bind of undefined（本机实测两次崩溃）。子组件自持 builder 才安全。
 *
 * 位置约定：本文件属 demo 层公共件（不是 §4 的 15 个基础组件），故不进 atoms/、不受依赖方向守卫约束；
 * 页面壳 pages/*.ets 允许 import 它，pages/ 之间互不 import。
 * 颜色/尺寸/字号一律取 AppTheme：本文件不写色值字面量，也不用 $r('app.color…')。
 */
// 组件经风格门面取；主题 / 枚举走适配层（门面只承载组件，换风格时按 installed 分流）。
import { AppTheme, KitButtonVariant, KitColorScheme, KitTextTone } from '../adapters/kit.generated';
import { KitButton, KitIcon, KitTopBar } from '../facade.generated';
import { SettingsPanel } from './SettingsPanel';

/** 右上角齿轮 + 全局设置面板（bindSheet 半模态，不占 route）。 */
@Component
export struct DemoSettingsButton {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  @State showSettings: boolean = false;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 半模态内容：设置正文 + 完成（关闭由本组件置 false）。 */
  @Builder
  sheetContent() {
    Column({ space: AppTheme.spacing.lg }) {
      SettingsPanel()
      KitButton({
        label: '完成',
        variant: KitButtonVariant.Tonal,
        fullWidth: true,
        onTap: () => {
          this.showSettings = false;
        }
      })
    }
    .width('100%')
    .padding(AppTheme.spacing.lg)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Row() {
      KitIcon({ symbol: $r('sys.symbol.gearshape'), iconSize: AppTheme.spacing.xl, tone: KitTextTone.OnSurfaceVariant })
    }
    // 命中区按 MD3 触控下限 48vp 给足（原来是 24vp 图标 + 4vp 内边距 = 32vp，小于 48vp）
    .width(48)
    .height(48)
    .justifyContent(FlexAlign.Center)
    .borderRadius(AppTheme.radius.full)
    .onClick(() => {
      this.showSettings = true;
    })
    // 单向传值（不用 $$，$$ 双向绑定曾在真机崩溃）：打开由本组件置 true，「完成」置 false，
    // 其余关闭路径（下拖手势 / 点遮罩 / 右上 X / 系统返回）统一由 onDisappear 回写 false。
    // 不回写时 showSettings 卡在 true，再次赋 true 是同值写入、@State 不触发重建 → 面板再也弹不出来。
    .bindSheet(this.showSettings, this.sheetContent, {
      height: SheetSize.MEDIUM,
      dragBar: true,
      title: { title: '全局设置' },
      backgroundColor: this.colors().surfaceContainer,
      onDisappear: () => {
        this.showSettings = false;
      }
    })
  }
}

/** 页头：标题 + 返回（router.back，由调用页决定是否显示）+ 右上角全局设置齿轮。 */
@Component
export struct DemoPageHeader {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private back(): void {
    this.getUIContext().getRouter().back();
  }

  /** 注意：这里只实例化子组件，不引用 this 成员（actions 被 TopBar 调用时 this 不是本组件）。 */
  @Builder
  settingsAction() {
    DemoSettingsButton()
  }

  build() {
    KitTopBar({
      title: this.title,
      showBack: this.showBack,
      elevated: false,
      onBack: () => {
        this.back();
      },
      actions: this.settingsAction
    })
  }
}
