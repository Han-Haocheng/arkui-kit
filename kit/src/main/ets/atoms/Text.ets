/**
 * KitText —— 排版原子：五档 type scale（label/body/title/headline），颜色走语义 tone。
 *
 * 四态：normal / tone 变体（onSurface / onSurfaceVariant / primary / error / onPrimary / onSecondaryContainer）。
 * 约定：字号/行高/字重/颜色全部来自 token；调用方不写字面量。
 */
import { AppTheme, Md3ColorScheme, Md3TypeScale } from '../theme/AppTheme';

export enum KitTextScale {
  LabelSmall = 0,
  BodyMedium = 1,
  TitleMedium = 2,
  TitleLarge = 3,
  HeadlineSmall = 4
}

export enum KitTextTone {
  OnSurface = 0,
  OnSurfaceVariant = 1,
  Primary = 2,
  Error = 3,
  OnPrimary = 4,
  OnSecondaryContainer = 5
}

@Component
export struct KitText {
  @Prop content: string = '';
  @Prop textScale: KitTextScale = KitTextScale.BodyMedium;
  @Prop tone: KitTextTone = KitTextTone.OnSurface;
  @Prop horizontalAlign: TextAlign = TextAlign.Start;
  @Prop maxTextLines: number = 0;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private typeOf(): Md3TypeScale {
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
    return AppTheme.typography.bodyMedium;
  }

  private colorOf(): string {
    if (this.tone === KitTextTone.OnSurfaceVariant) {
      return this.colors().onSurfaceVariant;
    }
    if (this.tone === KitTextTone.Primary) {
      return this.colors().primary;
    }
    if (this.tone === KitTextTone.Error) {
      return this.colors().error;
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
