/**
 * AtomsPage —— demo 的 ATOMS 页正文（11 个原子：Text / Button / Icon / Badge / Spinner / Divider / SkeletonBar
 * + #13 的输入控件 Switch / Checkbox / Radio / Slider）。
 *
 * 页面壳在 entry/src/main/ets/pages/Atoms.ets（只有 @Entry），route 名 pages/Atoms。
 * 本文件属 demo 层，import kit 组件用 ../atoms/...（宿主 ets/ 下 kit 目录层级不变）。
 */
import { AppTheme, KitColorScheme, KitText, KitTextScale, KitTextTone, KitIcon, KitBadge, KitDivider, KitSpinner, KitSpinnerSize, KitSkeletonBar, KitButton, KitButtonVariant, KitSwitch, KitCheckbox, KitRadio, KitSlider } from '@arkui-kit/md3';
import { DemoPageHeader } from './shared/DemoPageHeader';

@Component
export struct AtomsPage {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** #13 输入控件的受控状态（组件只上报意图，状态在这里回写）。 */
  @State switchOn: boolean = true;
  @State checkA: boolean = true;
  @State checkB: boolean = false;
  @State radioValue: string = 'a';
  @State sliderValue: number = 40;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE atoms');
  }

  build() {
    Column() {
      DemoPageHeader({ title: 'Atoms · 11 个' })
      Scroll() {
        Column({ space: AppTheme.spacing.lg }) {
          KitText({ content: 'Text · 五档字号', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitText({ content: 'HeadlineSmall 24/32', textScale: KitTextScale.HeadlineSmall, tone: KitTextTone.OnSurface })
          KitText({ content: 'TitleLarge 22/28', textScale: KitTextScale.TitleLarge, tone: KitTextTone.OnSurface })
          KitText({ content: 'TitleMedium 16/24', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
          KitText({ content: 'BodyMedium 14/20', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
          KitText({ content: 'LabelSmall 11/16', textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })

          KitText({ content: 'Button · 五变体 + loading/disabled', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.sm }) {
            KitButton({ label: 'Filled', variant: KitButtonVariant.Filled })
            KitButton({ label: 'Tonal', variant: KitButtonVariant.Tonal })
          }
          .width('100%')
          Row({ space: AppTheme.spacing.sm }) {
            KitButton({ label: 'Outlined', variant: KitButtonVariant.Outlined })
            KitButton({ label: 'Text', variant: KitButtonVariant.Text })
          }
          .width('100%')
          KitText({ content: 'Elevated · 常驻 1 档阴影，悬停 2 档', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.sm }) {
            KitButton({ label: 'Elevated', variant: KitButtonVariant.Elevated })
            KitButton({ label: 'Elevated disabled', variant: KitButtonVariant.Elevated, isEnabled: false })
          }
          .width('100%')
          KitButton({ label: 'Loading', variant: KitButtonVariant.Filled, loading: true, fullWidth: true })
          KitButton({ label: 'Disabled', variant: KitButtonVariant.Filled, isEnabled: false, fullWidth: true })

          KitText({ content: 'Icon · 符号与字形', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.lg }) {
            KitIcon({ symbol: $r('sys.symbol.open_sidebar'), iconSize: AppTheme.spacing.xl })
            KitIcon({ glyph: '★', iconSize: AppTheme.spacing.xl, tone: KitTextTone.Primary })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          KitText({ content: 'Badge · dot / count / 上限 99+', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.lg }) {
            KitBadge({ dot: true })
            KitBadge({ count: 3 })
            KitBadge({ count: 120, maxCount: 99 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          KitText({ content: 'Spinner · sm / lg', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.lg }) {
            KitSpinner({ spinnerSize: KitSpinnerSize.Small })
            KitSpinner({ spinnerSize: KitSpinnerSize.Large })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          KitDivider()
          Row({ space: AppTheme.spacing.md }) {
            KitSkeletonBar({ widthValue: '40%' })
            KitSkeletonBar({ widthValue: '30%' })
          }
          .width('100%')

          KitText({ content: 'Switch · 输入控件（#13）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.lg }) {
            KitSwitch({
              checked: this.switchOn,
              onLabel: '已开启',
              offLabel: '已关闭',
              onChange: (v: boolean) => {
                this.switchOn = v;
              }
            })
            KitSwitch({
              checked: true,
              disabled: true,
              onChange: (v: boolean) => {
              }
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          KitText({ content: 'Checkbox · 选中 / 未选 / 中间态 / 禁用', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Column({ space: AppTheme.spacing.sm }) {
            KitCheckbox({
              checked: this.checkA,
              label: '已选中',
              onChange: (v: boolean) => {
                this.checkA = v;
              }
            })
            KitCheckbox({
              checked: this.checkB,
              label: '未选中',
              onChange: (v: boolean) => {
                this.checkB = v;
              }
            })
            KitCheckbox({
              checked: false,
              indeterminate: true,
              label: '中间态 indeterminate',
              onChange: (v: boolean) => {
              }
            })
            KitCheckbox({
              checked: true,
              disabled: true,
              label: '禁用',
              onChange: (v: boolean) => {
              }
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          KitText({ content: 'Radio · 三选一 + 禁用', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Column({ space: AppTheme.spacing.sm }) {
            KitRadio({
              value: 'a',
              selectedValue: this.radioValue,
              label: '选项 A',
              onChange: (v: string) => {
                this.radioValue = v;
              }
            })
            KitRadio({
              value: 'b',
              selectedValue: this.radioValue,
              label: '选项 B',
              onChange: (v: string) => {
                this.radioValue = v;
              }
            })
            KitRadio({
              value: 'c',
              selectedValue: this.radioValue,
              label: '选项 C（禁用）',
              disabled: true,
              onChange: (v: string) => {
              }
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          KitText({ content: 'Slider · ' + this.sliderValue + '（min 0 / max 100 / step 1）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitSlider({
            value: this.sliderValue,
            min: 0,
            max: 100,
            step: 1,
            onChange: (v: number) => {
              this.sliderValue = v;
            },
            onChangeEnd: (v: number) => {
              console.info('DEMO_SLIDER ' + v);
            }
          })
          KitSlider({
            value: 30,
            min: 0,
            max: 100,
            step: 1,
            disabled: true,
            onChange: (v: number) => {
            },
            onChangeEnd: (v: number) => {
            }
          })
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
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors().surface)
  }
}
