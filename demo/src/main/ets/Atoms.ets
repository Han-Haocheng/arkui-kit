/**
 * AtomsPage —— demo 的 ATOMS 页正文（7 个原子：Text / Button / Icon / Badge / Spinner / Divider / SkeletonBar）。
 *
 * 页面壳在 entry/src/main/ets/pages/Atoms.ets（只有 @Entry），route 名 pages/Atoms。
 * 本文件属 demo 层，import kit 组件用 ../atoms/...（宿主 ets/ 下 kit 目录层级不变）。
 */
import { AppTheme, Md3ColorScheme, KitText, KitTextScale, KitTextTone, KitIcon, KitBadge, KitDivider, KitSpinner, KitSpinnerSize, KitSkeletonBar, KitButton, KitButtonVariant } from '@arkui-kit/md3';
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
          KitText({ content: 'Text · 五档字号', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          KitText({ content: 'HeadlineSmall 24/32', textScale: KitTextScale.HeadlineSmall, tone: KitTextTone.OnSurface })
          KitText({ content: 'TitleLarge 22/28', textScale: KitTextScale.TitleLarge, tone: KitTextTone.OnSurface })
          KitText({ content: 'TitleMedium 16/24', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
          KitText({ content: 'BodyMedium 14/20', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
          KitText({ content: 'LabelSmall 11/16', textScale: KitTextScale.LabelSmall, tone: KitTextTone.Primary })

          KitText({ content: 'Button · 四变体 + loading/disabled', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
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
          KitButton({ label: 'Loading', variant: KitButtonVariant.Filled, loading: true, fullWidth: true })
          KitButton({ label: 'Disabled', variant: KitButtonVariant.Filled, isEnabled: false, fullWidth: true })

          KitText({ content: 'Icon / Badge / Spinner', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
          Row({ space: AppTheme.spacing.lg }) {
            KitIcon({ symbol: $r('sys.symbol.open_sidebar'), iconSize: AppTheme.spacing.xl })
            KitIcon({ glyph: '★', iconSize: AppTheme.spacing.xl, tone: KitTextTone.Primary })
            KitBadge({ dot: true })
            KitBadge({ count: 3 })
            KitBadge({ count: 120, maxCount: 99 })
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
