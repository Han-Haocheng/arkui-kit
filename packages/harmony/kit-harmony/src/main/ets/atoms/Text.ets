/**
 * KitText —— 排版原子（鸿蒙包）：官方 Text + 样式属性，零自绘。
 *
 * props 与 md3 的 KitText **同名同义**（content / textScale / tone / horizontalAlign / maxTextLines），
 * 枚举取值也同名（KitTextScale / KitTextTone）；差异只在 token 数值与 @StorageProp 的键名。
 * 无状态层、无 overlay、无自绘：字号/行高/字重/颜色全部来自 AppTheme（ADR 0010 §6 禁自绘）。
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
  /** 错误容器上的文本（与 md3 同义：surface 上的「错误文本」取 onErrorContainer 保证 AA）。 */
  OnErrorContainer = 6
}

@Component
export struct KitText {
  @Prop content: string = '';
  @Prop textScale: KitTextScale = KitTextScale.BodyMedium;
  @Prop tone: KitTextTone = KitTextTone.OnSurface;
  @Prop horizontalAlign: TextAlign = TextAlign.Start;
  @Prop maxTextLines: number = 0;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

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
