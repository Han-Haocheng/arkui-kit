/**
 * DemoPageHeader —— demo 分层页面的公共页头：返回 + 标题 + 全局设置（齿轮 → bindSheet 半模态面板）。
 *
 * 设置面板是 demo 唯一的主题/动效入口，状态都落在 AppStorage 的 demo.* key：
 *   demo.themeMode      Light / Dark / System（默认 System）——各页根的 KitTheme 消费，过渡由它负责
 *   demo.reduceMotion   减少动效（默认关）——只把 KitTheme 的 duration 置 0，不改 motion token
 *   demo.systemMaterial 系统材质（默认开）——demo 侧状态记录；正文材质不生效，删掉 Material 页后
 *                       demo 没有材质展示位，面板只显示 getMaterialInfo() 读数，不做假展示
 *   demo.palette        色板（默认 default）——AppTheme.setScheme 还没落地，置灰并标「待 v0.2」
 *
 * 面板本身不调 animateTo：主题过渡统一交给页面根的 KitTheme({ mode })。
 * 为什么齿轮与面板单独成一个子组件（DemoSettingsButton），而不是写在 DemoPageHeader 的 @Builder 里：
 * 页头的 actions 由 Md3TopBar 以 @BuilderParam 调用，生成代码是「this.actions()」（不 bind），
 * 于是 builder 里的 this 指向 TopBar 实例，再取 this.settingsPanel 会抛
 * TypeError: Cannot read property bind of undefined（本机实测两次崩溃）。子组件自持 builder 才安全。
 *
 * 位置约定：本文件属 demo 层公共件（不是 §4 的 15 个基础组件），故不进 atoms/、不受依赖方向守卫约束；
 * 页面壳 pages/*.ets 允许 import 它，pages/ 之间互不 import。
 * 颜色/尺寸/字号一律取 AppTheme：本文件不写色值字面量，也不用 $r('app.color…')。
 */
import { AppTheme, AppMaterial, Md3Button, Md3ButtonVariant, Md3ColorScheme, Md3Icon, Md3Text, Md3TextScale, Md3TextTone, Md3ThemeMode, Md3TopBar } from '@arkui-kit/md3';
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
  @StorageLink('demo.palette') palette: string = 'default';
  @State showSettings: boolean = false;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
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
        Md3Text({ content: '主题模式', textScale: Md3TextScale.TitleMedium, tone: Md3TextTone.OnSurface })
        Md3Text({ content: '默认 System（跟随系统深浅色）；过渡由页面根的 KitTheme 负责', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
        Row({ space: AppTheme.spacing.sm }) {
          ForEach(THEME_OPTIONS, (item: ThemeOption) => {
            Md3Button({
              label: item.label,
              variant: this.themeMode === item.mode ? Md3ButtonVariant.Filled : Md3ButtonVariant.Outlined,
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
          Md3Text({ content: '减少动效', textScale: Md3TextScale.TitleMedium, tone: Md3TextTone.OnSurface })
          Md3Text({ content: '只把 KitTheme 的 duration 置 0，不改 motion token', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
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
          Md3Text({ content: '系统材质', textScale: Md3TextScale.TitleMedium, tone: Md3TextTone.OnSurface })
          Md3Text({
            content: AppMaterial.supported()
              ? '仅记录开关（正文材质不生效，删页后无材质展示位）'
              : '设备不支持沉浸材质，开关置灰',
            textScale: Md3TextScale.LabelSmall,
            tone: Md3TextTone.OnSurfaceVariant
          })
          Md3Text({ content: this.materialStateText(), textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.Primary })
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

      // 4 色板：setScheme 未落地，置灰
      Column({ space: AppTheme.spacing.sm }) {
        Md3Text({ content: '色板', textScale: Md3TextScale.TitleMedium, tone: Md3TextTone.OnSurface })
        Select([{ value: 'default' }, { value: 'blue' }, { value: 'green' }, { value: 'orange' }, { value: 'purple' }])
          .selected(0)
          .value(this.palette)
          .enabled(false)
          .onSelect((index: number, value: string) => {
            this.palette = value;
          })
        Md3Text({ content: '待 v0.2：AppTheme.setScheme 尚未落地，当前置灰', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Md3Button({
        label: '完成',
        variant: Md3ButtonVariant.Tonal,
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
      Md3Icon({ symbol: $r('sys.symbol.gearshape'), tone: Md3TextTone.OnSurfaceVariant })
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
    Md3TopBar({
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

