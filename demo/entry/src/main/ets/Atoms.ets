/**
 * AtomsPage —— demo 的 ATOMS 页正文（10 个原子：Text / Button / Icon / Badge / Spinner / Divider
 * + #13 的输入控件 Switch / Checkbox / Radio / Slider）。
 *
 * #204 P1-4（分段统一 / 去过载）：
 * - 每段改用 shared/DemoSection（统一段标题样式 + 段容器 + 段间距），不再各自写一行裸 KitText 当标题；
 * - Button 原来一屏 8 个实例 → 拆成「五变体」5 个 + 「状态」3 个（disabled / loading / Elevated 悬停）；
 * - 原来夹在 Icon 与 Switch 之间的无标题裸 KitDivider → 独立成「Divider · 分隔线」段（标题不再缺失）；
 * - 单段实例数一律 ≤6（Text 段 5 个，最大）。
 *
 * #162 起没有 SkeletonBar 段：鸿蒙包不提供骨架屏（contract notProvided：只能自绘，撞 ADR 0010 §6 的禁自绘），
 * 由适配层 KIT_CAPS.skeleton 表达，本页不渲染，manifest 的 caps 也不再登记 skeleton。
 *
 * 页面壳在 entry/src/main/ets/pages/Atoms.ets（只有 @Entry），route 名 pages/Atoms。
 * 本文件属 demo 层，import kit 组件用 ../atoms/...（宿主 ets/ 下 kit 目录层级不变）。
 */
// 类型 / 枚举 / 主题取值仍走适配层（门面只承载组件，主题与枚举不是组件）。
import { AppTheme, KitButtonVariant, KitColorScheme, KitSpinnerSize, KitTextScale, KitTextTone } from './adapters/kit.generated';
// 组件一律经风格门面取：切风格时门面按 installed 分流，门面只转交同形 props，不含实现 / 不自绘。
import { KitBadge, KitButton, KitCheckbox, KitDivider, KitIcon, KitRadio, KitSlider, KitSpinner, KitSwitch, KitText } from './facade.generated';
import { DemoPageHeader } from './shared/DemoPageHeader';
import { DemoSection } from './shared/DemoSection';

@Component
export struct AtomsPage {
  /** 页头是否显示返回：本正文也被底栏页签复用，页签里不显示返回。 */
  @Prop showBack: boolean = true;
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
      DemoPageHeader({ title: 'Atoms · 10 个', showBack: this.showBack })
      Scroll() {
        Column({ space: AppTheme.spacing.md }) {
          DemoSection({
            title: 'Text · 十五档字号',
            hint: '一档一行，行文是该档枚举名；字号 / 行高取自当前风格的 typography token（设置面板的「字号倍数」会整体放大）'
          }) {
            KitText({ content: 'DisplayLarge', textScale: KitTextScale.DisplayLarge, tone: KitTextTone.OnSurface })
            KitText({ content: 'DisplayMedium', textScale: KitTextScale.DisplayMedium, tone: KitTextTone.OnSurface })
            KitText({ content: 'DisplaySmall', textScale: KitTextScale.DisplaySmall, tone: KitTextTone.OnSurface })
            KitText({ content: 'HeadlineLarge', textScale: KitTextScale.HeadlineLarge, tone: KitTextTone.OnSurface })
            KitText({ content: 'HeadlineMedium', textScale: KitTextScale.HeadlineMedium, tone: KitTextTone.OnSurface })
            KitText({ content: 'HeadlineSmall', textScale: KitTextScale.HeadlineSmall, tone: KitTextTone.OnSurface })
            KitText({ content: 'TitleLarge', textScale: KitTextScale.TitleLarge, tone: KitTextTone.OnSurface })
            KitText({ content: 'TitleMedium', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
            KitText({ content: 'TitleSmall', textScale: KitTextScale.TitleSmall, tone: KitTextTone.OnSurface })
            KitText({ content: 'BodyLarge', textScale: KitTextScale.BodyLarge, tone: KitTextTone.OnSurface })
            KitText({ content: 'BodyMedium', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
            KitText({ content: 'BodySmall', textScale: KitTextScale.BodySmall, tone: KitTextTone.OnSurface })
            KitText({ content: 'LabelLarge', textScale: KitTextScale.LabelLarge, tone: KitTextTone.OnSurface })
            KitText({ content: 'LabelMedium', textScale: KitTextScale.LabelMedium, tone: KitTextTone.OnSurface })
            KitText({ content: 'LabelSmall', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurface })
          }

          DemoSection({ title: 'Button · 五变体（Filled / Tonal / Outlined / Text / Elevated）' }) {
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
            Row({ space: AppTheme.spacing.sm }) {
              KitButton({ label: 'Elevated', variant: KitButtonVariant.Elevated })
            }
            .width('100%')
          }

          DemoSection({
            title: 'Button · 状态（disabled / loading）',
            hint: 'Elevated 常驻 1 档阴影，悬停升到 2 档；disabled 档不响应点击。'
          }) {
            Row({ space: AppTheme.spacing.sm }) {
              KitButton({ label: 'Elevated disabled', variant: KitButtonVariant.Elevated, isEnabled: false })
            }
            .width('100%')
            KitButton({ label: 'Loading', variant: KitButtonVariant.Filled, loading: true, fullWidth: true })
            KitButton({ label: 'Disabled', variant: KitButtonVariant.Filled, isEnabled: false, fullWidth: true })
          }

          DemoSection({ title: 'Icon · 符号与字形' }) {
            Row({ space: AppTheme.spacing.lg }) {
              KitIcon({ symbol: $r('sys.symbol.open_sidebar'), iconSize: AppTheme.spacing.xl })
              KitIcon({ glyph: '★', iconSize: AppTheme.spacing.xl, tone: KitTextTone.Primary })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }

          DemoSection({ title: 'Badge · dot / count / 上限 99+' }) {
            Row({ space: AppTheme.spacing.lg }) {
              KitBadge({ dot: true })
              KitBadge({ count: 3 })
              KitBadge({ count: 120, maxCount: 99 })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }

          DemoSection({ title: 'Spinner · sm / lg' }) {
            Row({ space: AppTheme.spacing.lg }) {
              KitSpinner({ spinnerSize: KitSpinnerSize.Small })
              KitSpinner({ spinnerSize: KitSpinnerSize.Large })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }

          DemoSection({ title: 'Divider · 分隔线' }) {
            KitDivider()
          }

          DemoSection({ title: 'Switch · 输入控件（#13）' }) {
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
          }

          DemoSection({ title: 'Checkbox · 选中 / 未选 / 中间态 / 禁用' }) {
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

          DemoSection({ title: 'Radio · 三选一 + 禁用' }) {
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

          DemoSection({ title: 'Slider · ' + String(this.sliderValue) + '（min 0 / max 100 / step 1）' }) {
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
