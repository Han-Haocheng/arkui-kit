/**
 * KitText —— 原子层（ADR 0012 / S3）。根节点 = 官方 Text（两档载体策略表均登记 arkui/Text）。
 * 字号取 typography token、颜色取语义色，全部经 CarrierTokens 表查，无风格分支。
 */
import { kitCarrierColor, kitCarrierTypeSize } from '../tokens/CarrierTokens'

export enum KitTextScale {
  LabelSmall = 0,
  BodyMedium = 1,
  TitleMedium = 2,
  TitleLarge = 3,
  HeadlineSmall = 4,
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
  OnErrorContainer = 6
}

function scaleKey(scale: KitTextScale): string {
  switch (scale) {
    case KitTextScale.LabelSmall: return 'labelSmall'
    case KitTextScale.TitleMedium: return 'titleMedium'
    case KitTextScale.TitleLarge: return 'titleLarge'
    case KitTextScale.HeadlineSmall: return 'headlineSmall'
    case KitTextScale.DisplayLarge: return 'displayLarge'
    case KitTextScale.DisplayMedium: return 'displayMedium'
    case KitTextScale.DisplaySmall: return 'displaySmall'
    case KitTextScale.HeadlineLarge: return 'headlineLarge'
    case KitTextScale.HeadlineMedium: return 'headlineMedium'
    case KitTextScale.TitleSmall: return 'titleSmall'
    case KitTextScale.BodyLarge: return 'bodyLarge'
    case KitTextScale.BodySmall: return 'bodySmall'
    case KitTextScale.LabelLarge: return 'labelLarge'
    case KitTextScale.LabelMedium: return 'labelMedium'
    default: return 'bodyMedium'
  }
}

function roleKey(tone: KitTextTone): string {
  switch (tone) {
    case KitTextTone.OnSurfaceVariant: return 'onSurfaceVariant'
    case KitTextTone.Primary: return 'primary'
    case KitTextTone.Error: return 'onErrorContainer'
    case KitTextTone.OnPrimary: return 'onPrimary'
    case KitTextTone.OnSecondaryContainer: return 'onSecondaryContainer'
    case KitTextTone.OnErrorContainer: return 'onErrorContainer'
    default: return 'onSurface'
  }
}

/** 取某风格下的文字色（供其它原子复用，避免语义映射各写一遍）。 */
export function kitTextToneColor(tone: KitTextTone, style: string): string {
  return kitCarrierColor(style, false, roleKey(tone), '#1D1B20')
}

@Component
export struct KitText {
  @Prop content: string = '';
  @Prop textScale: KitTextScale = KitTextScale.BodyMedium;
  @Prop tone: KitTextTone = KitTextTone.OnSurface;
  @Prop horizontalAlign: TextAlign = TextAlign.Start;
  @Prop maxTextLines: number = 0;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  build() {
    Text(this.content)
      .fontSize(kitCarrierTypeSize(this.kitStyle, scaleKey(this.textScale), 14))
      .fontColor(kitTextToneColor(this.tone, this.kitStyle))
      .textAlign(this.horizontalAlign)
      .maxLines(this.maxTextLines > 0 ? this.maxTextLines : 1000)
  }
}
