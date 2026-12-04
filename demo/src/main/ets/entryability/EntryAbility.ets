import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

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

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    const requested: Object | undefined = want.parameters?.page;
    if (typeof requested === 'string' && requested.length > 0) {
      // 分页后 route 一律以 pages/ 开头，参数原样透传，不再补前缀
      this.pageToLoad = requested;
    }
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    hilog.info(DOMAIN, TAG, 'EntryAbility onCreate page=%{public}s', this.pageToLoad);
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent(this.pageToLoad, (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'loadContent succeeded: %{public}s', this.pageToLoad);
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onBackground');
  }
}
