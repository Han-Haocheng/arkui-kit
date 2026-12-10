import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { resourceManager } from '@kit.LocalizationKit';
import { AppTheme, KitConfig, kitApplyConfig, kitSetSystemDark } from '@arkui-kit/kit';

const DOMAIN: number = 0x0000;
const TAG: string = 'KitHarness';
/** 默认首页：demo 首页页壳（main_pages.json 第 0 项，route 名 pages/Home）。 */
const DEFAULT_PAGE: string = 'pages/Home';

/**
 * 最小 EntryAbility。
 *
 * 页面选择：`hdc shell aa start -a EntryAbility -b <bundle> --ps page pages/Elevation`
 * 可指定 launch 页（默认 pages/Home），取值必须是 main_pages.json 里的 route 全名；不传参即启动页。
 * 用于在模拟器上一页一页取证（如 ELEVATION 六行）。
 */
export default class EntryAbility extends UIAbility {
  private pageToLoad: string = DEFAULT_PAGE;
  private windowStage?: window.WindowStage;

  /** 系统当前是否深色：resourceManager 同步读（取不到时按浅色处理，不阻塞启动）。 */
  private systemIsDark(): boolean {
    try {
      return this.context.resourceManager.getConfigurationSync().colorMode === resourceManager.ColorMode.DARK;
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'getConfigurationSync failed: %{public}s', JSON.stringify(err));
      return false;
    }
  }

  /**
   * 平台那层底：窗口背景按 AppTheme 当前 surface 上色。
   * 页面根只覆盖内容区，窗口 / 系统层（启动帧、弹层之外的背景）默认恒为浅色，深色下会露白。
   */
  private applyWindowBackground(): void {
    if (this.windowStage === undefined) {
      return;
    }
    try {
      this.windowStage.getMainWindowSync().setWindowBackgroundColor(AppTheme.color.surface);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'setWindowBackgroundColor failed: %{public}s', JSON.stringify(err));
    }
  }

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    const requested: Object | undefined = want.parameters?.page;
    if (typeof requested === 'string' && requested.length > 0) {
      // 分页后 route 一律以 pages/ 开头，参数原样透传，不再补前缀
      this.pageToLoad = requested;
    }
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    // 系统深浅色喂进 AppTheme：System 模式据此取表；面板选了 Light / Dark 时覆盖它。
    kitSetSystemDark(this.systemIsDark());
    // 字号倍数（B 域）：core 的 KitConfig.fontScale 由适配层 kitApplyConfig 消费（不再是死字段）；
    // 缺省 1 = 恒等，面板里改过的值存在 'demo.fontScale'。
    const storedScale: number = AppStorage.get<number>('demo.fontScale') ?? 1;
    const config: KitConfig = new KitConfig();
    config.fontScale = storedScale;
    kitApplyConfig(config);
    hilog.info(DOMAIN, TAG, 'EntryAbility onCreate page=%{public}s', this.pageToLoad);
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    this.windowStage = windowStage;
    // 先给平台窗口底上色，避免首帧按系统默认浅色刷一次
    this.applyWindowBackground();
    windowStage.loadContent(this.pageToLoad, (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'loadContent succeeded: %{public}s', this.pageToLoad);
      // 内容挂载后再对齐一次（此时 AppStorage 的 demo.* 已就位）
      this.applyWindowBackground();
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onWindowStageDestroy');
  }

  /**
   * 系统深浅色 / 配置变化：同步 AppTheme 的系统色与平台窗口底。
   * 应用内切主题由页面根画布 + 面板底色覆盖（窗口底只剩启动帧可见）；ArkTS V1 AppStorage 没有变更
   * 订阅 API，宿主侧不轮询，回前台时再对齐一次。
   */
  onConfigurationUpdate(newConfig: Configuration): void {
    if (newConfig.colorMode !== undefined) {
      kitSetSystemDark(newConfig.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    }
    this.applyWindowBackground();
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onForeground');
    this.applyWindowBackground();
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onBackground');
  }
}
