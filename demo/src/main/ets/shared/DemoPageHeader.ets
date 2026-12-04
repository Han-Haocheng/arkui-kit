/**
 * DemoPageHeader —— demo 分层页面的公共页头：返回 + 标题 + 全局设置（齿轮 → bindSheet 半模态面板）。
 *
 * 设置面板是 demo 唯一的主题/动效入口，状态都落在 AppStorage 的 demo.* key：
 *   demo.themeMode      Light / Dark / System（默认 System）——各页根的 KitTheme 消费，过渡由它负责
 *   demo.reduceMotion   减少动效（默认关）——只把 KitTheme 的 duration 置 0，不改 motion token
 *   demo.systemMaterial 沉浸光感（默认开）——全局策略，落到 AppMaterial.setEnabled()；官方生效位（Tabs 底栏 /
 *                       半模态 / 弹窗 / Slider·Toggle·Select）自动生效，库内组件没有材质参数；面板显示四个真实读数
 *   demo.scheme         色板（default / green / blue / orange，默认 default）——各页根的 KitTheme({ scheme })
 *                       消费它并负责过渡，与 demo.themeMode 正交
 *   demo.style          风格（md3 / harmony-next，默认 md3）——各页根的 KitTheme({ style }) 消费它；
 *                       换风格 = 换整张 token 表，组件契约不动（第二套 = 鸿蒙 NEXT，数值对齐官方档）
 *
 * 面板区块顺序：① 主题模式 → ② 风格 → ③ 色板（仅 md3）→ ④ 减少动效 → ⑤ 沉浸光感（全局）→ 完成。
 *
 * 面板本身不调 animateTo：主题过渡统一交给页面根的 KitTheme({ mode })。
 * 为什么齿轮与面板单独成一个子组件（DemoSettingsButton），而不是写在 DemoPageHeader 的 @Builder 里：
 * 页头的 actions 由 KitTopBar 以 @BuilderParam 调用，生成代码是「this.actions()」（不 bind），
 * 于是 builder 里的 this 指向 TopBar 实例，再取 this.settingsPanel 会抛
 * TypeError: Cannot read property bind of undefined（本机实测两次崩溃）。子组件自持 builder 才安全。
 *
 * 位置约定：本文件属 demo 层公共件（不是 §4 的 15 个基础组件），故不进 atoms/、不受依赖方向守卫约束；
 * 页面壳 pages/*.ets 允许 import 它，pages/ 之间互不 import。
 * 颜色/尺寸/字号一律取 AppTheme：本文件不写色值字面量，也不用 $r('app.color…')。
 */
import { AppTheme, AppMaterial, KitButton, KitButtonVariant, Md3ColorScheme, Md3SchemeId, KitStyleId, KitIcon, KitText, KitTextScale, KitTextTone, Md3ThemeMode, KitTopBar } from '@arkui-kit/md3';
import { uiMaterial } from '@kit.ArkUI';

/** 主题模式三选一（数组顺序即面板顺序）。 */
interface ThemeOption {
  mode: Md3ThemeMode;
  label: string;
}

/** 风格选项（面板展示用）：id 与 label 同值，顺序取 AppTheme.styleIds。 */
interface StyleOption {
  id: KitStyleId;
  label: string;
}

const THEME_OPTIONS: ThemeOption[] = [
  { mode: Md3ThemeMode.Light, label: 'Light' },
  { mode: Md3ThemeMode.Dark, label: 'Dark' },
  { mode: Md3ThemeMode.System, label: 'System' }
];

/** 右上角齿轮 + 全局设置面板（bindSheet 半模态，不占 route）。 */
@Component
export struct DemoSettingsButton {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 面板写入的唯一主题来源；页面根的 KitTheme({ mode }) 消费它并负责过渡。 */
  @StorageLink('demo.themeMode') themeMode: Md3ThemeMode = Md3ThemeMode.System;
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;
  @StorageLink('demo.systemMaterial') systemMaterialOn: boolean = true;
  /** 面板写入的唯一色板来源；各页根的 KitTheme({ scheme }) 消费它并负责过渡。 */
  @StorageLink('demo.scheme') scheme: Md3SchemeId = 'default';
  /** 面板写入的唯一风格来源；各页根的 KitTheme({ style }) 消费它并负责过渡。 */
  @StorageLink('demo.style') demoStyle: KitStyleId = 'md3';
  @State showSettings: boolean = false;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 色板下拉选项：与 AppTheme.schemeIds 同源同序，面板不手写第二份列表。 */
  private schemeOptions(): SelectOption[] {
    const ids: Md3SchemeId[] = AppTheme.schemeIds;
    const options: SelectOption[] = [];
    for (let i = 0; i < ids.length; i++) {
      options.push({ value: ids[i] });
    }
    return options;
  }

  /** 当前色板的选项下标（非法值回落 0，与 AppTheme 的归一化口径一致）。 */
  private schemeIndex(): number {
    const ids: Md3SchemeId[] = AppTheme.schemeIds;
    for (let i = 0; i < ids.length; i++) {
      if (ids[i] === this.scheme) {
        return i;
      }
    }
    return 0;
  }

  /** 风格选项：与 AppTheme.styleIds 同源同序，面板不手写第二份列表。 */
  private styleOptions(): StyleOption[] {
    const ids: KitStyleId[] = AppTheme.styleIds;
    const options: StyleOption[] = [];
    for (let i = 0; i < ids.length; i++) {
      options.push({ id: ids[i], label: ids[i] });
    }
    return options;
  }

  /** 当前风格读数；由上面的 @StorageProp('md3.revision') 驱动刷新。 */
  private styleText(): string {
    return 'style=' + AppTheme.style + '  available=' + AppTheme.styleIds.join('/');
  }

  /** 应用级材质开关读数（真实值，不伪造材质展示）。 */
  private materialStateText(): string {
    const state: uiMaterial.MaterialState = uiMaterial.getMaterialInfo().state;
    let name: string = 'DEFAULT';
    if (state === uiMaterial.MaterialState.ENABLE) {
      name = 'ENABLE';
    } else if (state === uiMaterial.MaterialState.DISABLE) {
      name = 'DISABLE';
    }
    const enabled: boolean = AppMaterial.isEnabled();
    // 删掉组件 prop 之后没有「哪个组件单独挂材质」这回事，读数只能叫 effective（原先叫 tabs，是假话）
    const effective: boolean = AppMaterial.supported() && enabled;
    return 'state=' + name + '  level=' + String(AppMaterial.level()) + '  supported=' + String(AppMaterial.supported()) +
      '  enabled=' + String(enabled) + '  effective=' + String(effective);
  }

  @Builder
  settingsPanel() {
    Column({ space: AppTheme.spacing.lg }) {
      // 1 主题模式：三段
      Column({ space: AppTheme.spacing.sm }) {
        KitText({ content: '主题模式', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
        KitText({ content: '默认 System（跟随系统深浅色）；过渡由页面根的 KitTheme 负责', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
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

      // 2 风格：两套可切（md3 / harmony-next）；换风格 = 换整张 token 表，组件契约不动
      Column({ space: AppTheme.spacing.sm }) {
        KitText({ content: '风格', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
        Row({ space: AppTheme.spacing.sm }) {
          ForEach(this.styleOptions(), (item: StyleOption) => {
            KitButton({
              label: item.label,
              variant: this.demoStyle === item.id ? KitButtonVariant.Filled : KitButtonVariant.Outlined,
              onTap: () => {
                this.demoStyle = item.id;
              }
            })
          }, (item: StyleOption) => item.id)
        }
        .width('100%')
        KitText({ content: this.styleText(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })
        KitText({ content: '只换 token 表（色 / 圆角 / 字阶 / 间距 / 动效），atoms|molecules|organisms 零改动', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      // 3 色板：四套静态色板可选，与明暗正交；只在 md3 风格下有效（harmony-next 不声明色板子维度）
      if (this.demoStyle === 'md3') {
      Column({ space: AppTheme.spacing.sm }) {
        KitText({ content: '色板', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
        Select(this.schemeOptions())
          .selected(this.schemeIndex())
          .value(this.scheme)
          .onSelect((index: number) => {
            const ids: Md3SchemeId[] = AppTheme.schemeIds;
            if (index >= 0 && index < ids.length) {
              this.scheme = ids[index];
            }
          })
        KitText({ content: '四套色板来自 tokens.schemes，与明暗正交；过渡由页面根的 KitTheme 负责', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      }

      // 4 减少动效
      Row() {
        Column({ space: AppTheme.spacing.xs }) {
          KitText({ content: '减少动效', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
          KitText({ content: '只把 KitTheme 的 duration 置 0，不改 motion token', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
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

      // 5 沉浸光感（全局）：本开关即 AppMaterial.setEnabled()，默认开。库内组件没有任何材质参数，
      //   官方生效位按组件内的固定角色自动生效；关掉后各生效位回落 token 外观（Material.empty）。
      Column({ space: AppTheme.spacing.sm }) {
        Row() {
          Column({ space: AppTheme.spacing.xs }) {
            KitText({ content: '沉浸光感（全局）', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
            KitText({ content: '生效位自动生效，库内无组件开关', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Toggle({ type: ToggleType.Switch, isOn: this.systemMaterialOn })
            .enabled(AppMaterial.supported())
            .selectedColor(this.colors().primary)
            .onChange((isOn: boolean) => {
              this.systemMaterialOn = isOn;
              // 真驱动组件：关掉后 AppMaterial.isEnabled() = false，各生效位回落 token 外观。
              AppMaterial.setEnabled(isOn);
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        KitText({
          content: AppMaterial.supported()
            ? '关 = 各生效位回落 token 外观（Material.empty）'
            : '设备不支持沉浸材质，开关置灰',
          textScale: KitTextScale.LabelSmall,
          tone: KitTextTone.OnSurfaceVariant
        })
        // 静态清单：库不暴露「哪个组件已生效」，动态列表只能造假，所以只列官方生效位（docs/facts §1）
        KitText({ content: '生效位：Tabs 底栏 / 半模态 / 弹窗 / Slider·Toggle·Select', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
        KitText({ content: '读数：' + this.materialStateText(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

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
    // 面板底：bindSheet 的平台默认底是浅色，必须显式给（否则深色下面板仍是白的）
    .backgroundColor(this.colors().surfaceContainer)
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
    .bindSheet(this.showSettings, this.settingsPanel, {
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

