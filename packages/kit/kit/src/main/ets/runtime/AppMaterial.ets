/**
 * AppMaterial —— HarmonyOS 7（API 26，Stage 模型）系统材质与光感封装。
 *
 * 定位：沉浸光感是**全局能力**，与风格无关——md3 与 harmony-next 两套风格下都能开；
 * 风格只决定底色 / 圆角 / 字阶，材质由系统在生效位上渲染，本仓不按风格分支（#34）。
 *
 * 对外 API：
 *   AppMaterial.supported(): boolean                      // 设备是否支持沉浸材质（false 时挂材质无效果）
 *   AppMaterial.level(): uiMaterial.MaterialLevel         // EXQUISITE(0) / GENTLE(1) / SMOOTH(2)
 *   AppMaterial.state(): uiMaterial.MaterialState         // 系统应用级开关读数（DEFAULT / ENABLE / DISABLE）
 *   AppMaterial.setEnabled(on) / isEnabled(): boolean      // 应用级材质总开关（宿主可为省电/用户偏好整体关闭；默认开）
 *   AppMaterial.allows(role): boolean                      // 唯一生效判定：开 && 支持 && role !== None
 *   AppMaterial.resolve(role, interactive): Material | undefined  // 总关/None 返回 Material.empty；设备不支持返回 undefined
 *
 * 组件用法（不要直接在 build 里 new，也不要自己拼三条件判定）：
 *   组件内固定默认角色（KitTabs=Thin / KitBottomSheet=Thick / KitDialog=UltraThick），调用方**不传材质参数**（#40）：
 *   .systemMaterial(AppMaterial.resolve(KIT_XXX_MATERIAL_ROLE, true))
 *   组件侧一律 `AppMaterial.allows(role)` 判生效位，不出现风格判断。
 *
 * 总关：`setEnabled(false)` 时 resolve() 返回 uiMaterial.Material.empty——这才是真正的关：
 * DEFAULT / ENABLE 下 bindSheet 与弹窗**默认就出材质**，`MaterialRole.None` 只是「不表态」（见
 * @ohos.arkui.uiMaterial.d.ts 的 MaterialState 三态与 Material.empty）。唯一例外是 KitTabs：
 * `barFloatingStyle.systemMaterial` 收不了 Material.empty，改为「不设 barFloatingStyle」。
 *
 * 降级：resolve 返回 undefined 时组件必须回到 token 外观（背景/描边/阴影），见各组件 materialOn()。
 */
import { uiMaterial } from '@kit.ArkUI';
import { kitCarrierMaterial } from './KitCarrierMaterial';

/** 材质角色：与 tokens/styles/md3.tokens.json 的 material.roles 一一对应。 */
export enum MaterialRole {
  /** 组件级关闭材质（uiMaterial.Material.empty）。 */
  None = 0,
  UltraThin = 1,
  Thin = 2,
  Regular = 3,
  Thick = 4,
  UltraThick = 5
}

export class AppMaterial {
  /** resolve 缓存：key = role + 是否 interactive；避免在 build() 里反复 new。 */
  private static materialCache: Map<string, uiMaterial.Material> = new Map<string, uiMaterial.Material>();
  private static supportedCache: boolean | undefined = undefined;
  private static levelCache: uiMaterial.MaterialLevel | undefined = undefined;
  /**
   * 应用级材质总开关。默认 true：生效位组件按各自固定角色出材质（#40 起调用方不再传 prop）。
   * 宿主可为「省电 / 用户关掉透明效果 / 低算力设备」把它整体关掉：关掉后 resolve() 返回 Material.empty
   * （显式关掉生效位上系统默认会出的材质），组件回落 token 外观。
   */
  private static enabled: boolean = true;

  /** 设备是否支持沉浸材质；结果缓存（系统能力在进程内不变）。 */
  static supported(): boolean {
    const cached = AppMaterial.supportedCache;
    if (cached !== undefined) {
      return cached;
    }
    const probed = uiMaterial.isImmersiveMaterialSupported();
    AppMaterial.supportedCache = probed;
    return probed;
  }

  /**
   * 应用级材质开关（不改系统 metadata，只改本库判定）。
   * 关掉后 resolve() 返回 uiMaterial.Material.empty（生效位上的系统默认材质也被显式关掉），
   * resolveImmersive() 返回 undefined（KitTabs 据此不设 barFloatingStyle）。
   */
  static setEnabled(on: boolean): void {
    AppMaterial.enabled = on;
  }

  /** 应用级材质开关当前值；组件的生效条件之一是它（见各组件 materialOn()）。 */
  static isEnabled(): boolean {
    return AppMaterial.enabled;
  }

  /**
   * 全局策略的唯一生效判定：「总开关开 && 设备支持 && 角色非 None」。
   * 所有承载材质的组件都必须走这一个方法，不要各自拼三条件——否则改动会漏。
   * 注意：这里**不出现任何风格判断**；材质与风格无关，风格只决定底色/圆角/字阶。
   */
  static allows(role: MaterialRole): boolean {
    if (role === MaterialRole.None) {
      return false;
    }
    return AppMaterial.isEnabled() && AppMaterial.supported();
  }

  /** 系统应用级开关读数（getMaterialInfo().state）：DISABLE 时连组件级设置也一律无效。 */
  static state(): uiMaterial.MaterialState {
    return uiMaterial.getMaterialInfo().state;
  }

  /** 设备算力档位；供 demo/调试显示，UI 可据此隐藏高算力效果。 */
  static level(): uiMaterial.MaterialLevel {
    const cached = AppMaterial.levelCache;
    if (cached !== undefined) {
      return cached;
    }
    const probed = uiMaterial.getGlobalMaterialLevel();
    AppMaterial.levelCache = probed;
    return probed;
  }

  /** 角色 → ImmersiveStyle；None 无样式。 */
  static styleOf(role: MaterialRole): uiMaterial.ImmersiveStyle | undefined {
    if (role === MaterialRole.UltraThin) {
      return uiMaterial.ImmersiveStyle.ULTRA_THIN;
    }
    if (role === MaterialRole.Thin) {
      return uiMaterial.ImmersiveStyle.THIN;
    }
    if (role === MaterialRole.Regular) {
      return uiMaterial.ImmersiveStyle.REGULAR;
    }
    if (role === MaterialRole.Thick) {
      return uiMaterial.ImmersiveStyle.THICK;
    }
    if (role === MaterialRole.UltraThick) {
      return uiMaterial.ImmersiveStyle.ULTRA_THICK;
    }
    return undefined;
  }

  /**
   * 解析材质实例：
   *   - 总开关关 → uiMaterial.Material.empty（显式关掉生效位上的系统默认材质，这才是真正的总关）
   *   - None → uiMaterial.Material.empty（组件级关闭）
   *   - 设备不支持 → undefined（可设置但无效果，调用方回落 token 外观）
   *   - 其余 → 缓存命中或新建 ImmersiveMaterial
   */
  static resolve(role: MaterialRole, interactive: boolean): uiMaterial.Material | undefined {
    if (!AppMaterial.isEnabled()) {
      return uiMaterial.Material.empty;
    }
    if (role === MaterialRole.None) {
      return uiMaterial.Material.empty;
    }
    if (!AppMaterial.supported()) {
      return undefined;
    }
    const key = String(role) + (interactive ? ':i' : ':s');
    const hit = AppMaterial.materialCache.get(key);
    if (hit !== undefined) {
      return hit;
    }
    const style = AppMaterial.styleOf(role);
    if (style === undefined) {
      return undefined;
    }
    const options: uiMaterial.ImmersiveOptions = {
      style: style,
      interactive: interactive,
      applyShadow: kitCarrierMaterial().applyShadow,
      // 只对 $r('sys.color.*') 生效；我们的 token 是字面色，恒关，避免误导。
      colorInvert: false,
      lightEffect: interactive ? { color: kitCarrierMaterial().lightEffectColor } : null
    };
    const made = new uiMaterial.ImmersiveMaterial(options);
    AppMaterial.materialCache.set(key, made);
    return made;
  }

  /**
   * 同 resolve，但只返回 ImmersiveMaterial：barFloatingStyle.systemMaterial 的字段类型是
   * ImmersiveMaterial（收不了 Material.empty），所以承载在 TabBar 背板上的调用方要用这个入口。
   * 不生效（None / 设备不支持 / 总开关关）时返回 undefined。
   */
  static resolveImmersive(role: MaterialRole, interactive: boolean): uiMaterial.ImmersiveMaterial | undefined {
    const made = AppMaterial.resolve(role, interactive);
    if (made === undefined) {
      return undefined;
    }
    if (made instanceof uiMaterial.ImmersiveMaterial) {
      return made as uiMaterial.ImmersiveMaterial;
    }
    return undefined;
  }

  /** 主题/配置变化后如需要重建材质（本批未用，留给宿主）。 */
  static invalidate(): void {
    AppMaterial.materialCache.clear();
    AppMaterial.supportedCache = undefined;
    AppMaterial.levelCache = undefined;
  }
}
