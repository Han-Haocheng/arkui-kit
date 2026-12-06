/**
 * SettingsPanel —— demo 全局设置面板正文（#119 从页头半模态里抽出；#162 改由适配层能力驱动）。
 *
 * 入口：只有页头齿轮的半模态面板（SettingsPanel + 完成按钮）。底栏「设置」页签已随 #204 P1-3 删除——
 * 「设置」不是 demo/pages.manifest.json 里的页面，留在底栏会让「底栏项数 == nav.generated 项数」永远差一项；
 * 齿轮在每一页的页头都在，可达性不比页签差，两处入口并存反而成了两份状态入口。
 * 状态全部落在 AppStorage 的 demo.* key（themeMode / paletteIndex / reduceMotion / systemMaterial），
 * 两处入口读写同一批 key，保证各页同步、切页不丢、改动立即生效。
 *
 * #162 起每段都由适配层的 KIT_CAPS 决定渲不渲染：能力 false 的段整段不画（不画一个点了没反应的开关）。
 * 风格段（W3 / #192）：单包装配下仍是编译期决定（ADR 0010 §4：换风格 = 重新生成 + 重新构建），
 * 故 KIT_CAPS.styleSwitch = false、整段不渲染；**双包装配**（templates.json installed = md3 + harmony）
 * 才把两套实现同时编进产物，此时 styleSwitch = true，本段出现、切的是门面分流（AppStorage 的 'kit.style'）。
 *
 * #188 W2c：组件（KitText / KitButton）改由风格门面 facade.generated 提供，caps 判据与状态 key 一行未动。
 *
 * 面板本身不调 animateTo：主题过渡统一交给页面根的 KitThemeShell。
 * 颜色/尺寸/字号一律取 AppTheme：本文件不写色值字面量，也不用 $r('app.color…')。
 */
// 组件经**风格门面**取（facade.generated.ets：#188 W2c 起 demo 的组件消费面统一走门面）；
// 能力表 / 色板 / 主题入口仍走适配层（门面只承载组件，caps 与主题不是组件）。
import { KitButton, KitText } from '../facade.generated';
import {
  AppTheme,
  KIT_CAPS,
  KIT_PALETTES,
  KitButtonVariant,
  KitColorScheme,
  KitMode,
  KitTextScale,
  KitTextTone,
  kitMaterialStateText,
  kitMaterialSupported,
  kitSetFontScale,
  kitSetMaterialEnabled
} from '../adapters/kit.generated';

/** 主题模式三选一（数组顺序即面板顺序）。 */
interface ThemeOption {
  mode: KitMode;
  label: string;
}

const THEME_OPTIONS: ThemeOption[] = [
  { mode: KitMode.Light, label: 'Light' },
  { mode: KitMode.Dark, label: 'Dark' },
  { mode: KitMode.System, label: 'System' }
];

/** 字号倍数三档（库级；与系统级放大相乘后封顶，见 AppTheme.fontScale）。 */
interface FontScaleOption {
  value: number;
  label: string;
}

const FONT_SCALE_OPTIONS: FontScaleOption[] = [
  { value: 1.0, label: '1.0' },
  { value: 1.15, label: '1.15' },
  { value: 1.3, label: '1.3' }
];

/** 运行期风格二选一（只有双包装配才渲染这一段；id 即门面 if 分支比对的值）。 */
interface StyleOption {
  id: string;
  label: string;
}

const STYLE_OPTIONS: StyleOption[] = [
  { id: 'md3', label: 'MD3' },
  { id: 'harmony', label: 'Harmony' }
];

@Component
export struct SettingsPanel {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 面板写入的唯一主题来源；页面根的 KitThemeShell 消费它并负责过渡。 */
  @StorageLink('demo.themeMode') themeMode: KitMode = KitMode.System;
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;
  @StorageLink('demo.systemMaterial') systemMaterialOn: boolean = true;
  /** 面板写入的唯一色板来源（下标）；各页根的 KitThemeShell 消费它并负责过渡。 */
  @StorageLink('demo.paletteIndex') paletteIndex: number = 0;
  /** 字号倍数（库级）：KIT_CAPS.fontScale 为 true 的包才渲染这一段；启动时由 EntryAbility 经 kitApplyConfig 落盘。 */
  @StorageLink('demo.fontScale') fontScale: number = 1;
  /**
   * 运行期风格（双包装配）：门面里每个 struct 各自 @StorageProp('kit.style') 订阅这个键，
   * 因此写它 = 所有经门面取的组件按新风格重跑 build()（等价于整棵组件树按新风格重建）。
   * 单包装配下本变量无非就是缺省值 md3，且 KIT_CAPS.styleSwitch=false 让整段不渲染。
   */
  @StorageLink('kit.style') styleId: string = 'md3';
  /** 风格版本号：切风格时 +1，供本面板的读数行跟随刷新（页面级读数，不是重建开关）。 */
  @StorageProp('kit.style.revision') styleRevision: number = 0;

  aboutToAppear(): void {
    // 进面板先把已存倍数落回包内主题（@StorageLink 的初值可能与包内状态不同步）。
    kitSetFontScale(this.fontScale);
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 色板下拉选项：与 KIT_PALETTES 同源同序，面板不手写第二份列表。 */
  private schemeOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let i = 0; i < KIT_PALETTES.length; i++) {
      options.push({ value: KIT_PALETTES[i] });
    }
    return options;
  }

  /** 当前色板下标（越界回落 0，与适配层的归一化口径一致）。 */
  private paletteIndexSafe(): number {
    if (this.paletteIndex >= 0 && this.paletteIndex < KIT_PALETTES.length) {
      return this.paletteIndex;
    }
    return 0;
  }

  /**
   * 本风格是否有「主题过渡」——「减少动效」只有把过渡时长置 0 才有效，没有过渡就没有可减的东西。
   * KIT_CAPS 目前没有独立的 reduceMotion 键（CAPS 表在 scripts/select-style.mjs，超出本笔写域），
   * 现有六项里 material 是 md3 独有，而鸿蒙包 KitThemeShell 无 duration 入口（生成物里 reduceMotion 收下不用），
   * 故用「本风格是否提供沉浸光感（material）」判「有没有过渡」：md3 true / harmony false。
   * 根治 = 给 CAPS 加 reduceMotion 键（脚本 + 两模板生成 + 第 17 道同步），已登记在 #178 回报里。
   */
  private hasMotionReduction(): boolean {
    return KIT_CAPS.material;
  }

  /**
   * 切风格：写 'kit.style'（@StorageLink 双写 AppStorage）并 bump 'kit.style.revision'。
   * 为什么要显式 bump：门面 struct 是各自订阅 'kit.style' 重建的，本面板还需要一个能看见的读数，
   * 让「切换确实生效」可观察（否则只能靠肉眼比组件外观）。
   */
  private applyStyle(id: string): void {
    this.styleId = id;
    const current: number = AppStorage.get<number>('kit.style.revision') ?? 0;
    AppStorage.setOrCreate<number>('kit.style.revision', current + 1);
  }

  /** 风格段读数：当前风格 id + revision（跟手可核对切换真的落到了 AppStorage）。 */
  private styleReadout(): string {
    return '当前风格：' + this.styleId + '（kit.style.revision=' + String(this.styleRevision) + '）';
  }

  /** 能力表读数：把本风格到底有哪些能力如实摆出来（false 的段不渲染，这里说明原因）。 */
  private capsReadout(): string {
    const mark = (on: boolean): string => (on ? '✓' : '✗');
    return '能力表：主题模式 ' + mark(KIT_CAPS.themeMode) + ' / 色板 ' + mark(KIT_CAPS.palettes) +
      ' / 沉浸光感 ' + mark(KIT_CAPS.material) + ' / 减少动效 ' + mark(this.hasMotionReduction()) +
      ' / 阴影 ' + mark(KIT_CAPS.elevation) + ' / 骨架 ' + mark(KIT_CAPS.skeleton) + ' / 气泡 ' + mark(KIT_CAPS.tooltip) +
      ' / 字号倍数 ' + mark(KIT_CAPS.fontScale) +
      '（✗ 的段整段不渲染）';
  }

  /** 本风格下是否有任何可调项；全 false 时给一行说明，不留空白面板。 */
  private hasAnySection(): boolean {
    return KIT_CAPS.themeMode || KIT_CAPS.palettes || KIT_CAPS.fontScale || this.hasMotionReduction() ||
      KIT_CAPS.material || KIT_CAPS.styleSwitch;
  }

  build() {
    Column({ space: AppTheme.spacing.lg }) {
      // 1 主题模式：三段。KIT_CAPS.themeMode 为 false 的包没有主题切换入口，整段不渲染。
      if (KIT_CAPS.themeMode) {
        Column({ space: AppTheme.spacing.sm }) {
          KitText({ content: '主题模式', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
          KitText({ content: '默认 System（跟随系统深浅色）；过渡由页面根的 KitThemeShell 负责', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.sm }) {
            ForEach(THEME_OPTIONS, (item: ThemeOption) => {
              KitButton({
                label: item.label,
                variant: this.themeMode === item.mode ? KitButtonVariant.Filled : KitButtonVariant.Outlined,
                onTap: () => {
                  this.themeMode = item.mode;
                }
              })
            }, (item: ThemeOption) => item.label)
          }
          .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      // 2 色板：四套静态色板可选，与明暗正交；KIT_PALETTES 为空（本风格不声明色板子维度）时整段不渲染。
      if (KIT_CAPS.palettes && KIT_PALETTES.length > 0) {
        Column({ space: AppTheme.spacing.sm }) {
          KitText({ content: '色板', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
          Select(this.schemeOptions())
            .selected(this.paletteIndexSafe())
            .value(KIT_PALETTES[this.paletteIndexSafe()])
            .onSelect((index: number) => {
              if (index >= 0 && index < KIT_PALETTES.length) {
                this.paletteIndex = index;
              }
            })
          KitText({ content: '色板来自 tokens.schemes，与明暗正交；过渡由页面根的 KitThemeShell 负责', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      // 3 字号倍数（库级）：唯一收口在 AppTheme.typography getter，组件一行不改；与系统级放大相乘后封顶，
      //    故不替代系统设置。KIT_CAPS.fontScale 两包都为 true，这段一定渲染（不是点了没反应的开关）。
      if (KIT_CAPS.fontScale) {
        Column({ space: AppTheme.spacing.sm }) {
          KitText({ content: '字号倍数', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
          KitText({
            content: '库级倍数，乘在 typography 的 size / lineHeight 上；与系统字号放大相乘后封顶 2.0，不替代系统设置',
            textScale: KitTextScale.LabelSmall,
            tone: KitTextTone.OnSurfaceVariant
          })
          Row({ space: AppTheme.spacing.sm }) {
            ForEach(FONT_SCALE_OPTIONS, (item: FontScaleOption) => {
              KitButton({
                label: item.label,
                variant: this.fontScale === item.value ? KitButtonVariant.Filled : KitButtonVariant.Outlined,
                onTap: () => {
                  this.fontScale = item.value;
                  kitSetFontScale(item.value);
                }
              })
            }, (item: FontScaleOption) => item.label)
          }
          .width('100%')

          KitText({ content: '读数：' + String(this.fontScale), textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      // 4 减少动效：只把主题壳的 duration 置 0，不改 motion token。没有主题过渡（鸿蒙包）就不渲染——
      //    否则是一个点了没反应的死开关（假实现禁令）。
      if (this.hasMotionReduction()) {
        Row() {
          Column({ space: AppTheme.spacing.xs }) {
            KitText({ content: '减少动效', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
            KitText({ content: '只把 KitThemeShell 的 duration 置 0，不改 motion token', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Toggle({ type: ToggleType.Switch, isOn: this.reduceMotion })
            .selectedColor(this.colors().primary)
            .onChange((isOn: boolean) => {
              this.reduceMotion = isOn;
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }

      // 4 沉浸光感（全局）：本开关即适配层的 kitSetMaterialEnabled()，默认开。库内组件没有任何材质参数，
      //   官方生效位按组件内的固定角色自动生效；关掉后各生效位回落 token 外观（Material.empty）。
      //   鸿蒙包无 AppMaterial 门面（KIT_CAPS.material = false），整段不渲染。
      if (KIT_CAPS.material) {
        Column({ space: AppTheme.spacing.sm }) {
          Row() {
            Column({ space: AppTheme.spacing.xs }) {
              KitText({ content: '沉浸光感（全局）', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
              KitText({ content: '生效位自动生效，库内无组件开关', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            Toggle({ type: ToggleType.Switch, isOn: this.systemMaterialOn })
              .enabled(kitMaterialSupported())
              .selectedColor(this.colors().primary)
              .onChange((isOn: boolean) => {
                this.systemMaterialOn = isOn;
                // 真驱动组件：关掉后材质总开关为 false，各生效位回落 token 外观。
                kitSetMaterialEnabled(isOn);
              })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          KitText({
            content: kitMaterialSupported()
              ? '关 = 各生效位回落 token 外观（Material.empty）'
              : '设备不支持沉浸材质，开关置灰',
            textScale: KitTextScale.LabelSmall,
            tone: KitTextTone.OnSurfaceVariant
          })
          // 静态清单：库不暴露「哪个组件已生效」，动态列表只能造假，所以只列官方生效位（docs/facts §1）
          KitText({ content: '生效位：Tabs 底栏 / 半模态 / 弹窗 / Slider·Toggle·Select', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitText({ content: '读数：' + kitMaterialStateText(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      // 5 风格（仅双包装配）：两套实现都已编入本产物，切的是门面分流，不重新构建。
      //    单包装配下 KIT_CAPS.styleSwitch = false，整段不渲染（那时换风格只能重新生成 + 重新构建，ADR 0010 §4）。
      if (KIT_CAPS.styleSwitch) {
        Column({ space: AppTheme.spacing.sm }) {
          KitText({ content: '风格（运行期切换）', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
          KitText({ content: '两套实现都已编进本产物：切换只改门面分流（AppStorage 的 kit.style），不重新生成、不重新构建', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.sm }) {
            ForEach(STYLE_OPTIONS, (item: StyleOption) => {
              KitButton({
                label: item.label,
                variant: this.styleId === item.id ? KitButtonVariant.Filled : KitButtonVariant.Outlined,
                onTap: () => {
                  this.applyStyle(item.id);
                }
              })
            }, (item: StyleOption) => item.id)
          }
          .width('100%')
          KitText({ content: this.styleReadout(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })
          // 如实说明边界（W5b 更新）：写入口与页面根主题壳在 dual 下按生效风格分流，两包主题状态各存各的；
          // 颜色读取 AppTheme 仍是 md3 那一套（适配层按 canonical 重导出），不假装两包都有。
          KitText({ content: '双包装配下：主题状态按生效风格各存各的（模式只写当前包、页面根主题壳按风格分流），颜色读取 AppTheme 仍是 md3 那一套；色板 / 沉浸光感 / 减少动效只在 md3 风格出现', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      // 全 false（鸿蒙包本笔还没有可调项）时不留空白面板，如实说明。
      if (!this.hasAnySection()) {
        KitText({ content: '本风格包在本笔没有可调项（KIT_CAPS 全 false）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
      }
      // 能力表读数放最后：本风格到底能控什么、哪几段因能力为 false 整段不渲染，都在这一行里。
      KitText({ content: this.capsReadout(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
