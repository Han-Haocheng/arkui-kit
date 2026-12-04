/**
 * AtomsPage —— demo 的 ATOMS 页正文（7 个原子：Text / Button / Icon / Badge / Spinner / Divider / SkeletonBar）。
 *
 * 页面壳在 entry/src/main/ets/pages/Atoms.ets（只有 @Entry），route 名 pages/Atoms。
 * 本文件属 demo 层，import kit 组件用 ../atoms/...（宿主 ets/ 下 kit 目录层级不变）。
 */
import { AppTheme, Md3ColorScheme, Md3Text, Md3TextScale, Md3TextTone, Md3Icon, Md3Badge, Md3Divider, Md3Spinner, Md3SpinnerSize, Md3SkeletonBar, Md3Button, Md3ButtonVariant } from '@arkui-kit/md3';
import { DemoPageHeader } from './shared/DemoPageHeader';

@Component
export struct AtomsPage {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE atoms');
  }

  build() {
    Column() {
      DemoPageHeader({ title: 'Atoms · 7 个' })
      Scroll() {
        Column({ space: AppTheme.spacing.lg }) {
          Md3Text({ content: 'Text · 五档字号', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
          Md3Text({ content: 'HeadlineSmall 24/32', textScale: Md3TextScale.HeadlineSmall, tone: Md3TextTone.OnSurface })
          Md3Text({ content: 'TitleLarge 22/28', textScale: Md3TextScale.TitleLarge, tone: Md3TextTone.OnSurface })
          Md3Text({ content: 'TitleMedium 16/24', textScale: Md3TextScale.TitleMedium, tone: Md3TextTone.OnSurface })
          Md3Text({ content: 'BodyMedium 14/20', textScale: Md3TextScale.BodyMedium, tone: Md3TextTone.OnSurfaceVariant })
          Md3Text({ content: 'LabelSmall 11/16', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.Primary })

          Md3Text({ content: 'Button · 四变体 + loading/disabled', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.sm }) {
            Md3Button({ label: 'Filled', variant: Md3ButtonVariant.Filled })
            Md3Button({ label: 'Tonal', variant: Md3ButtonVariant.Tonal })
          }
          .width('100%')
          Row({ space: AppTheme.spacing.sm }) {
            Md3Button({ label: 'Outlined', variant: Md3ButtonVariant.Outlined })
            Md3Button({ label: 'Text', variant: Md3ButtonVariant.Text })
          }
          .width('100%')
          Md3Button({ label: 'Loading', variant: Md3ButtonVariant.Filled, loading: true, fullWidth: true })
          Md3Button({ label: 'Disabled', variant: Md3ButtonVariant.Filled, isEnabled: false, fullWidth: true })

          Md3Text({ content: 'Icon / Badge / Spinner', textScale: Md3TextScale.LabelSmall, tone: Md3TextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.lg }) {
            Md3Icon({ symbol: $r('sys.symbol.open_sidebar'), iconSize: AppTheme.spacing.xl })
            Md3Icon({ glyph: '★', iconSize: AppTheme.spacing.xl, tone: Md3TextTone.Primary })
            Md3Badge({ dot: true })
            Md3Badge({ count: 3 })
            Md3Badge({ count: 120, maxCount: 99 })
            Md3Spinner({ spinnerSize: Md3SpinnerSize.Small })
            Md3Spinner({ spinnerSize: Md3SpinnerSize.Large })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Md3Divider()
          Row({ space: AppTheme.spacing.md }) {
            Md3SkeletonBar({ widthValue: '40%' })
            Md3SkeletonBar({ widthValue: '30%' })
          }
          .width('100%')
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
