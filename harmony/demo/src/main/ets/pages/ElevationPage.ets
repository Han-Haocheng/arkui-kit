/**
 * ElevationPage —— 鸿蒙风格 demo 的「Elevation」页（#153 / 波 3b-2）。
 *
 * 鸿蒙风格没有 elevation 数值阶梯：token 的 elevation 六级 radius / offsetY / opacity 全为 0
 * （见 contract 的 divergences.harmony-theme-state-and-elevation，与 KitElevation 进 notProvided 的理由同源）。
 * 所以本页不伪造阴影，而是用**确实存在的两个手段**表达层级差异：
 *   ① 底色差（surface / surfaceContainer* 系列，经 KitCard 的 variant 取）；
 *   ② 1vp 描边（KitDivider + KitCard 的官方描边档），官方口径就是「层级用分割线表达」。
 *
 * 组件一律经生成桶 '../kit.generated' 取；本页不写色值字面量，颜色只从 AppTheme 取。
 */
import {
  AppTheme,
  KitCard,
  KitCardVariant,
  KitColorScheme,
  KitDivider,
  KitText,
  KitTextScale,
  KitTextTone
} from '../kit.generated';

/** 六档阶梯的一行：level 名 + 用哪个官方档表达 + 说明。 */
interface ElevationRow {
  level: string;
  variant: KitCardVariant;
  detail: string;
}

/** 单档卡片：正文用 @Builder 读自身 @Prop，避免把参数塞进 content 回调。 */
@Component
struct LevelCard {
  @Prop level: string = '';
  @Prop detail: string = '';
  @Prop variant: KitCardVariant = KitCardVariant.Filled;
  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  @Builder
  body() {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: this.level, textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      KitText({ content: this.detail, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant, maxTextLines: 3 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      KitCard({ variant: this.variant, accessibilityLabel: this.level, content: this.body })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
export struct ElevationPage {
  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private rows: ElevationRow[] = [
    { level: 'level0', variant: KitCardVariant.Outlined, detail: '平铺内容：底色 surface，1vp outlineVariant 描边，无阴影' },
    { level: 'level1', variant: KitCardVariant.Filled, detail: '底色 surfaceContainerLowest + 1vp 描边' },
    { level: 'level2', variant: KitCardVariant.Filled, detail: '底色 surfaceContainerLow + 1vp 描边' },
    { level: 'level3', variant: KitCardVariant.Elevated, detail: '底色 surfaceContainer + 1vp 描边（官方 elevated 档无阴影，退回描边）' },
    { level: 'level4', variant: KitCardVariant.Elevated, detail: '底色 surfaceContainerHigh + 1vp 描边' },
    { level: 'level5', variant: KitCardVariant.Outlined, detail: '底色 surfaceContainerHighest + 1vp 描边（最上一层）' }
  ];

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** token 读数：与 contract 登记的 divergence 同一口径，值是文档事实不是本页编的。 */
  private tokenLine(): string {
    return 'elevation.level0..5 = {radius:0, offsetY:0, opacity:0} · 层级改用 1vp outlineVariant 描边 + 底色差';
  }

  build() {
    Column({ space: AppTheme.spacing.md }) {
      KitText({ content: '鸿蒙风格 · @arkui-kit/harmony', textScale: KitTextScale.TitleMedium, tone: KitTextTone.Primary })
      KitText({ content: 'Elevation · 没有数值阶梯，用描边与底色表达层级', textScale: KitTextScale.TitleLarge, tone: KitTextTone.OnSurface })
      KitText({ content: this.tokenLine(), textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant, maxTextLines: 3 })

      KitText({ content: '手段 ① 底色差：三档 surface 容器', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      Row({ space: AppTheme.spacing.sm }) {
        Column() {
          KitText({ content: 'surface', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
        }
        .layoutWeight(1)
        .height(56)
        .padding(AppTheme.spacing.sm)
        .borderRadius(AppTheme.radius.sm)
        .backgroundColor(this.colors().surface)
        .borderWidth(1)
        .borderColor(this.colors().outlineVariant)
        .justifyContent(FlexAlign.Center)

        Column() {
          KitText({ content: 'surfaceContainer', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
        }
        .layoutWeight(1)
        .height(56)
        .padding(AppTheme.spacing.sm)
        .borderRadius(AppTheme.radius.sm)
        .backgroundColor(this.colors().surfaceContainer)
        .borderWidth(1)
        .borderColor(this.colors().outlineVariant)
        .justifyContent(FlexAlign.Center)

        Column() {
          KitText({ content: 'surfaceContainerHigh', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
        }
        .layoutWeight(1)
        .height(56)
        .padding(AppTheme.spacing.sm)
        .borderRadius(AppTheme.radius.sm)
        .backgroundColor(this.colors().surfaceContainerHigh)
        .borderWidth(1)
        .borderColor(this.colors().outlineVariant)
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      KitText({ content: '手段 ② 1vp 描边：官方口径里层级就靠它', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      KitDivider({})
      KitText({ content: '上面这条就是 1vp outlineVariant 分割线；下卡片的描边来自 KitCard 的官方档。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant, maxTextLines: 2 })
      KitDivider({})

      KitText({ content: '六档阶梯（等价表达，不是阴影档）', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      ForEach(this.rows, (item: ElevationRow) => {
        LevelCard({ level: item.level, detail: item.detail, variant: item.variant })
      }, (item: ElevationRow) => item.level)

      KitText({
        content: '说明：本页不画阴影是因为 harmony token 的六级 elevation 全零（官方无 shadow 数值档，KitShadow / KitElevation 均未进包）。要阴影只能自绘，撞「鸿蒙包禁自绘」约束。',
        textScale: KitTextScale.LabelSmall,
        tone: KitTextTone.OnSurfaceVariant,
        maxTextLines: 4
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
