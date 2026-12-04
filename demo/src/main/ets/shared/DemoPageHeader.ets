/**
 * DemoPageHeader —— demo 分层页面的公共页头：返回 + 标题 + 全局设置（齿轮 → bindSheet 半模态面板）。
 *
 * 设置面板是 demo 唯一的主题/动效入口，状态都落在 AppStorage 的 demo.* key：
 *   demo.themeMode      Light / Dark / System（默认 System）——各页根的 KitTheme 消费，过渡由它负责
 *   demo.reduceMotion   减少动效（默认关）——只把 KitTheme 的 duration 置 0，不改 motion token
 *   demo.systemMaterial 系统材质（默认开）——demo 侧状态记录；正文材质不生效，删掉 Material 页后
 *                       demo 没有材质展示位，面板只显示 getMaterialInfo() 读数，不做假展示
 *   demo.scheme         色板（default / green / blue / orange，默认 default）——各页根的 KitTheme({ scheme })
 *                       消费它并负责过渡，与 demo.themeMode 正交
 *   （只读）风格        读数取 AppTheme.style，当前只有 md3；第二套风格未实现（spec TBD-8）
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
import { AppTheme, AppMaterial, KitButton, KitButtonVariant, Md3ColorScheme, Md3SchemeId, KitIcon, KitText, KitTextScale, KitTextTone, Md3ThemeMode, KitTopBar } from '@arkui-kit/md3';
import { uiMaterial } from '@kit.ArkUI';

/** 主题模式三选一（数组顺序即面板顺序）。 */
interface ThemeOption {
  mode: Md3ThemeMode;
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

  /** 当前风格读数（只读展示）；由上面的 @StorageProp('md3.revision') 驱动刷新。 */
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
    return 'state=' + name + '  level=' + String(AppMaterial.level()) + '  supported=' + String(AppMaterial.supported());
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

      // 2 减少动效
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

      // 3 系统材质：只做状态记录 + 真实读数（正文材质不生效，无展示位）
      Row() {
        Column({ space: AppTheme.spacing.xs }) {
          KitText({ content: '系统材质', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
          KitText({
            content: AppMaterial.supported()
              ? '仅记录开关（正文材质不生效，删页后无材质展示位）'
              : '设备不支持沉浸材质，开关置灰',
            textScale: KitTextScale.LabelSmall,
            tone: KitTextTone.OnSurfaceVariant
          })
          KitText({ content: this.materialStateText(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Toggle({ type: ToggleType.Switch, isOn: this.systemMaterialOn })
          .enabled(AppMaterial.supported())
          .selectedColor(this.colors().primary)
          .onChange((isOn: boolean) => {
            this.systemMaterialOn = isOn;
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 4 色板：四套静态色板可选，与明暗正交；过渡交给各页根的 KitTheme({ scheme })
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

      // 5 风格：只读展示（当前只有 md3 一套，第二套风格未实现）
      Column({ space: AppTheme.spacing.sm }) {
        KitText({ content: '风格', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
        KitText({ content: this.styleText(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })
        KitText({ content: '第二套风格未实现（spec TBD-8）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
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
    .padding(AppTheme.spacing.lg)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Row() {
      KitIcon({ symbol: $r('sys.symbol.gearshape'), tone: KitTextTone.OnSurfaceVariant })
    }
    .padding(AppTheme.spacing.xs)
    .borderRadius(AppTheme.radius.full)
    .onClick(() => {
      this.showSettings = true;
    })
    // 单向传值：打开由本组件置 true，关闭由面板「完成」置 false（下拖手势不回写）。
    .bindSheet(this.showSettings, this.settingsPanel, {
      height: SheetSize.MEDIUM,
      dragBar: true,
      title: { title: '全局设置' }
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

