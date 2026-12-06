import { appTasks } from '@ohos/hvigor-ohos-plugin';

// 仓根伞工程入口（与 packages/md3、packages/core、packages/harmony、demo 四份 hvigorfile.ts 同构）。
// 只出「工程级 appTasks」：模块任务由 build-profile.json5 的 modules[] 挂载，不在这里逐个登记。
export default {
  system: appTasks,
  plugins: []
}
