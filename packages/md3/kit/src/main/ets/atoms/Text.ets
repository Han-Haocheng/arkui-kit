/**
 * KitText —— 排版原子：五档 type scale（label/body/title/headline），颜色走语义 tone。
 *
 * 四态：normal / tone 变体（onSurface / onSurfaceVariant / primary / error / onPrimary / onSecondaryContainer / onErrorContainer）。
 * 约定：字号/行高/字重/颜色全部来自 token；调用方不写字面量。
 * 角色配对（#59）：tone=Error 是「错误文本」，取 onErrorContainer —— 官方 error 当正文色时只有
 * 4.04（light）/ 4.26（dark），AA 差 0.46 / 0.24；官方色值不动，换的是「哪个角色配哪个底」。
 * 非文本图形（图标、圆点）仍用官方 error，按 1.4.11 的 3.0 门槛判，见 KitIcon。
 */
import { AppTheme, KitColorScheme, KitTypeScale } from '../theme/AppTheme';

export enum KitTextScale {
  /** 0–4：v0.9.0 起的五档（数值与顺序保持不变，既有调用方零改动）。 */
  LabelSmall = 0,
  BodyMedium = 1,
  TitleMedium = 2,
  TitleLarge = 3,
  HeadlineSmall = 4,
  /** 5–14：补全 M3 的 15 档 typescale（非 breaking 的新增；每档直连 AppTheme.typography 的同名 token 档位）。 */
  DisplayLarge = 5,
  DisplayMedium = 6,
  DisplaySmall = 7,
  HeadlineLarge = 8,
  HeadlineMedium = 9,
  TitleSmall = 10,
  BodyLarge = 11,
  BodySmall = 12,
  LabelLarge = 13,
  LabelMedium = 14
}

export enum KitTextTone {
  OnSurface = 0,
  OnSurfaceVariant = 1,
  Primary = 2,
  Error = 3,
  OnPrimary = 4,
  OnSecondaryContainer = 5,
  /** 错误容器上的文本（#59 起也是「错误文本」在 surface 上的可读角色）。 */
  OnErrorContainer = 6
}

@Component
export struct KitText {
  @Prop content: string = '';
  @Prop textScale: KitTextScale = KitTextScale.BodyMedium;
  @Prop tone: KitTextTone = KitTextTone.OnSurface;
  @Prop horizontalAlign: TextAlign = TextAlign.Start;
  @Prop maxTextLines: number = 0;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private typeOf(): KitTypeScale {
    if (this.textScale === KitTextScale.LabelSmall) {
      return AppTheme.typography.labelSmall;
    }
    if (this.textScale === KitTextScale.TitleMedium) {
      return AppTheme.typography.titleMedium;
    }
    if (this.textScale === KitTextScale.TitleLarge) {
      return AppTheme.typography.titleLarge;
    }
    if (this.textScale === KitTextScale.HeadlineSmall) {
      return AppTheme.typography.headlineSmall;
    }
    if (this.textScale === KitTextScale.DisplayLarge) {
      return AppTheme.typography.displayLarge;
    }
    if (this.textScale === KitTextScale.DisplayMedium) {
      return AppTheme.typography.displayMedium;
    }
    if (this.textScale === KitTextScale.DisplaySmall) {
      return AppTheme.typography.displaySmall;
    }
    if (this.textScale === KitTextScale.HeadlineLarge) {
      return AppTheme.typography.headlineLarge;
    }
    if (this.textScale === KitTextScale.HeadlineMedium) {
      return AppTheme.typography.headlineMedium;
    }
    if (this.textScale === KitTextScale.TitleSmall) {
      return AppTheme.typography.titleSmall;
    }
    if (this.textScale === KitTextScale.BodyLarge) {
      return AppTheme.typography.bodyLarge;
    }
    if (this.textScale === KitTextScale.BodySmall) {
      return AppTheme.typography.bodySmall;
    }
    if (this.textScale === KitTextScale.LabelLarge) {
      return AppTheme.typography.labelLarge;
    }
    if (this.textScale === KitTextScale.LabelMedium) {
      return AppTheme.typography.labelMedium;
    }
    return AppTheme.typography.bodyMedium;
  }

  private colorOf(): string {
    if (this.tone === KitTextTone.OnSurfaceVariant) {
      return this.colors().onSurfaceVariant;
    }
    if (this.tone === KitTextTone.Primary) {
      return this.colors().primary;
    }
    if (this.tone === KitTextTone.Error || this.tone === KitTextTone.OnErrorContainer) {
      return this.colors().onErrorContainer;
    }
    if (this.tone === KitTextTone.OnPrimary) {
      return this.colors().onPrimary;
    }
    if (this.tone === KitTextTone.OnSecondaryContainer) {
      return this.colors().onSecondaryContainer;
    }
    return this.colors().onSurface;
  }

  build() {
    Text(this.content)
      .fontSize(this.typeOf().size)
      .lineHeight(this.typeOf().lineHeight)
      .fontWeight(this.typeOf().weight)
      .fontColor(this.colorOf())
      .textAlign(this.horizontalAlign)
      .maxLines(this.maxTextLines === 0 ? 999 : this.maxTextLines)
  }
}
