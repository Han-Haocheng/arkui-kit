/**
 * EntryAbility —— 鸿蒙风格 demo 宿主唯一的 UIAbility（stage 模型）。
 *
 * 只做一件事：把窗口内容装到 pages/Home。不申请权限、不注册后台任务、不装、不上设备。
 * 页面里的组件全部来自 '../kit.generated' 生成桶（见 scripts/select-style.mjs）。
 */
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    console.info('harmony-demo EntryAbility.onCreate want=' + want.abilityName + ' launch=' + launchParam.launchReason);
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Home', (err: BusinessError) => {
      if (err.code) {
        console.error('harmony-demo loadContent failed: ' + JSON.stringify(err));
        return;
      }
      console.info('harmony-demo loadContent done (pages/Home)');
    });
  }
}
