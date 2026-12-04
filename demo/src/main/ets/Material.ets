/**
 * MaterialPage —— demo 的 MATERIAL 页正文（#34）。
 *
 * 定位：沉浸光感是**全局能力**，与风格无关——md3 与 harmony-next 两套风格下都能开；
 * 风格只决定底色 / 圆角 / 字阶，材质由系统在官方生效位上渲染，组件侧不做风格判断。
 *
 * 本页只摆官方生效位（docs/facts/harmony-immersive-constraints.md §1）：
 *   1) 横向 Tabs 的底部 TabBar（BarPosition.End + barOverlap(true) + vertical(false) 三条件同时满足）
 *   2) bindSheet 半模态弹层（KitBottomSheet）
 *   3) 官方弹窗（KitDialog → @CustomDialog）
 *   4) Slider / Toggle / Select：应用级开启后系统自动出材质，组件侧不需要 prop
 * 同屏显示 AppMaterial.state() / level() / supported() / isEnabled() 四个真实读数。
 * 不生效位（正文卡片、顶栏、导航条）刻意不提供材质入口——存在却 no-op 的假 prop 比没有更糟（决策 0003）。
 *
 * 页面壳在 demo/src/main/ets/pages/Material.ets；route 名 pages/Material。
 */
import { AppMaterial, AppTheme, KitBottomSheet, KitButton, KitButtonVariant, KitDialog, KitSlider, KitStyleId, KitSwitch, KitTabs, KitText, KitTextScale, KitTextTone, MaterialRole, Md3ColorScheme } from '@arkui-kit/md3';
import { uiMaterial } from '@kit.ArkUI';
import { DemoPageHeader } from './shared/DemoPageHeader';

@Component
export struct MaterialPage {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 全局总开关：与页头齿轮面板共用同一份 AppStorage，任一处改都联动。 */
  @StorageLink('demo.systemMaterial') systemMaterialOn: boolean = true;
  @StorageLink('demo.style') demoStyle: KitStyleId = 'md3';

  @State tabSelected: number = 0;
  @State sheetOpen: boolean = false;
  @State dialogOpen: boolean = false;
  @State sliderValue: number = 40;
  @State toggleOn: boolean = true;
  @State selectIndex: number = 0;
  @State selectValue: string = '标准';

  private tabs: string[] = ['首页', '发现', '我的'];
  private selectOptions: SelectOption[] = [{ value: '标准' }, { value: '紧凑' }, { value: '宽松' }];

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private stateName(): string {
    const state: uiMaterial.MaterialState = AppMaterial.state();
    if (state === uiMaterial.MaterialState.ENABLE) {
      return 'ENABLE';
    }
    if (state === uiMaterial.MaterialState.DISABLE) {
      return 'DISABLE';
    }
    return 'DEFAULT';
  }

  /** 四个读数全部取真实值（不伪造材质展示）。 */
  private readout(): string {
    return 'state=' + this.stateName() + '  level=' + String(AppMaterial.level()) +
      '  supported=' + String(AppMaterial.supported()) + '  isEnabled=' + String(this.systemMaterialOn);
  }

  private styleLabel(): string {
    return this.demoStyle === 'harmony-next' ? 'harmony-next' : 'md3';
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE material');
    // 与全局策略对齐，避免从别的页面带进来一个不一致的静态值。
    AppMaterial.setEnabled(this.systemMaterialOn);
  }

  private setMaterial(on: boolean): void {
    if (!AppMaterial.supported()) {
      return;
    }
    this.systemMaterialOn = on;
    AppMaterial.setEnabled(on);
  }

  @Builder
  sectionTitle(text: string) {
    KitText({ content: text, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
  }

  @Builder
  tabContent() {
    Column({ space: AppTheme.spacing.sm }) {
      KitText({
        content: 'TabContent 不支持设置沉浸光感：材质只在底部 TabBar 背板上（背板悬浮 + 透明背景才看得见）。',
        textScale: KitTextScale.BodyMedium,
        tone: KitTextTone.OnSurfaceVariant
      })
      KitText({
        content: '关掉全局总开关后，背板立即回到 surfaceContainer 实色 + 主色指示条。',
        textScale: KitTextScale.BodyMedium,
        tone: KitTextTone.OnSurfaceVariant
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      DemoPageHeader({ title: 'Material · 全局能力' })
      Scroll() {
        Column({ space: AppTheme.spacing.lg }) {
          Column({ space: AppTheme.spacing.xs }) {
            this.sectionTitle('AppMaterial 读数（真值）')
            KitText({ content: this.readout(), textScale: KitTextScale.BodyMedium, tone: KitTextTone.Primary })
            KitText({
              content: '当前风格：' + this.styleLabel() + '。风格只决定底色 / 圆角 / 字阶，不影响「能不能开材质」——' +
                '在页头齿轮里把风格切到另一套，本页的开关与读数照样成立（#34）。',
              textScale: KitTextScale.BodyMedium,
              tone: KitTextTone.OnSurfaceVariant
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          Row({ space: AppTheme.spacing.md }) {
            KitSwitch({
              checked: this.systemMaterialOn,
              onChange: (v: boolean) => {
                this.setMaterial(v);
              }
            })
            KitText({
              content: AppMaterial.supported() ? '全局材质总开关（AppMaterial.setEnabled）' : '设备不支持沉浸材质，开关无效果',
              textScale: KitTextScale.BodyMedium,
              tone: KitTextTone.OnSurface
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          this.sectionTitle('1 · Tabs 底栏（真 Tabs + barFloatingStyle）')
          KitTabs({
            tabs: this.tabs,
            activeIndex: this.tabSelected,
            material: MaterialRole.Regular,
            onTabChange: (index: number) => {
              this.tabSelected = index;
            },
            content: this.tabContent
          })

          this.sectionTitle('2 · bindSheet 半模态弹层（SheetOptions.systemMaterial）')
          KitButton({
            label: '打开底部弹层',
            variant: KitButtonVariant.Tonal,
            fullWidth: true,
            onTap: () => {
              this.sheetOpen = true;
            }
          })

          this.sectionTitle('3 · 官方弹窗（CustomDialogControllerOptions.systemMaterial）')
          KitButton({
            label: '打开弹窗',
            variant: KitButtonVariant.Outlined,
            fullWidth: true,
            onTap: () => {
              this.dialogOpen = true;
            }
          })

          this.sectionTitle('4 · Slider / Toggle / Select（应用级开启即系统自动出材质，组件侧无 prop）')
          KitSlider({
            value: this.sliderValue,
            onChange: (v: number) => {
              this.sliderValue = v;
            }
          })
          Row({ space: AppTheme.spacing.md }) {
            KitSwitch({
              checked: this.toggleOn,
              onChange: (v: boolean) => {
                this.toggleOn = v;
              }
            })
            Select(this.selectOptions)
              .selected(this.selectIndex)
              .value(this.selectValue)
              .fontColor(this.colors().onSurface)
              .backgroundColor(this.colors().surfaceContainerHigh)
              .onSelect((index: number, value: string) => {
                this.selectIndex = index;
                this.selectValue = value;
              })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding(AppTheme.spacing.lg)
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
      .backgroundColor(this.colors().surface)

      // 两个官方载体都是浮层：宿主 0 尺寸，不进布局。
      KitBottomSheet({
        visible: this.sheetOpen,
        title: '操作',
        material: MaterialRole.Regular,
        onClose: () => {
          this.sheetOpen = false;
        },
        content: this.sheetContent
      })
      KitDialog({
        visible: this.dialogOpen,
        title: '删除这条记录？',
        message: '删除后无法恢复。',
        confirmLabel: '删除',
        cancelLabel: '取消',
        material: MaterialRole.Regular,
        onConfirm: () => {
          this.dialogOpen = false;
        },
        onCancel: () => {
          this.dialogOpen = false;
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors().surface)
  }

  @Builder
  sheetContent() {
    Column({ space: AppTheme.spacing.sm }) {
      KitText({ content: '弹层正文由调用方注入（@BuilderParam content），载体换成 bindSheet 后用法不变。', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
      KitButton({
        label: '关闭',
        variant: KitButtonVariant.Text,
        onTap: () => {
          this.sheetOpen = false;
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
