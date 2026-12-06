/**
 * SettingsPage —— 鸿蒙风格 demo 的「设置」页（#153 / 波 3b-2）。
 *
 * 只留两项：主题模式（Light / Dark / System）、减少动效。
 * - 主题模式：唯一来源是 AppStorage 'harmony.themeMode'，本页写入并调 AppTheme.setMode；
 *   宿主页 Home 只消费（aboutToAppear 读同一 key），所以切页签不丢、两处不会各写一份。
 * - 减少动效：鸿蒙包没有导出 motion token 入口（KitMotion / KitCurves / KitEasing* 全在 contract 的
 *   notProvided 里，理由「官方无对应件」），动效交官方组件默认过渡。本开关**只记录偏好状态**，
 *   不假装能改官方过渡；如实写在页面上，不伪造生效。
 */
import {
  AppTheme,
  KitButton,
  KitButtonVariant,
  KitCard,
  KitCardVariant,
  KitColorScheme,
  KitDivider,
  KitSwitch,
  KitText,
  KitTextScale,
  KitTextTone,
  KitThemeMode
} from '../kit.generated';

/** 主题模式三选一（数组顺序即页面顺序）。 */
interface ThemeOption {
  mode: KitThemeMode;
  label: string;
}

const THEME_OPTIONS: ThemeOption[] = [
  { mode: KitThemeMode.Light, label: 'Light' },
  { mode: KitThemeMode.Dark, label: 'Dark' },
  { mode: KitThemeMode.System, label: 'System' }
];

@Component
export struct SettingsPage {
  @StorageProp('harmony.revision') kitThemeRevision: number = 0;
  /** 面板写入的唯一主题来源。 */
  @StorageLink('harmony.themeMode') themeMode: KitThemeMode = KitThemeMode.System;
  /** 减少动效：只落状态，不改任何 token（原因见文件头）。 */
  @StorageLink('harmony.reduceMotion') reduceMotion: boolean = false;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private modeText(): string {
    if (this.themeMode === KitThemeMode.Light) {
      return 'Light';
    }
    if (this.themeMode === KitThemeMode.Dark) {
      return 'Dark';
    }
    return 'System';
  }

  private readout(): string {
    return 'AppTheme.style=' + AppTheme.style + ' · mode=' + this.modeText() + ' · isDark=' + String(AppTheme.isDark) +
      ' · reduceMotion=' + String(this.reduceMotion);
  }

  aboutToAppear(): void {
    AppTheme.setMode(this.themeMode);
  }

  build() {
    Column({ space: AppTheme.spacing.md }) {
      KitText({ content: '鸿蒙风格 · @arkui-kit/harmony', textScale: KitTextScale.TitleMedium, tone: KitTextTone.Primary })
      KitText({ content: '设置', textScale: KitTextScale.TitleLarge, tone: KitTextTone.OnSurface })

      // 1 主题模式
      Column({ space: AppTheme.spacing.sm }) {
        KitText({ content: '主题模式', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
        KitText({
          content: '默认 System（跟随系统深浅色）；写入 AppStorage harmony.themeMode，宿主首页同一 key 消费。',
          textScale: KitTextScale.LabelSmall,
          tone: KitTextTone.OnSurfaceVariant,
          maxTextLines: 3
        })
        Row({ space: AppTheme.spacing.sm }) {
          ForEach(THEME_OPTIONS, (item: ThemeOption) => {
            KitButton({
              label: item.label,
              variant: this.themeMode === item.mode ? KitButtonVariant.Filled : KitButtonVariant.Outlined,
              onTap: () => {
                this.themeMode = item.mode;
                AppTheme.setMode(item.mode);
                console.info('harmony-demo themeMode=' + item.label);
              }
            })
          }, (item: ThemeOption) => item.label)
        }
        .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      KitDivider({})

      // 2 减少动效
      Column({ space: AppTheme.spacing.sm }) {
        KitText({ content: '减少动效', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
        Row({ space: AppTheme.spacing.sm }) {
          KitSwitch({
            checked: this.reduceMotion,
            onLabel: '已开',
            offLabel: '已关',
            onChange: (v: boolean) => {
              this.reduceMotion = v;
              console.info('harmony-demo reduceMotion=' + String(v));
            }
          })
          KitText({ content: this.reduceMotion ? '已开' : '已关', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        KitText({
          content: '如实说明：鸿蒙包未导出 motion token 入口（KitMotion / KitCurves / KitEasing* 属 notProvided），动效交官方组件默认过渡；本开关只记录偏好，不改变官方过渡。',
          textScale: KitTextScale.LabelSmall,
          tone: KitTextTone.OnSurfaceVariant,
          maxTextLines: 4
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      KitDivider({})

      // 3 当前读数
      KitCard({ variant: KitCardVariant.Filled, accessibilityLabel: '设置读数', content: this.readoutBody })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  readoutBody() {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: '当前读数（取自 AppTheme，不硬编码）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
      KitText({ content: this.readout(), textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface, maxTextLines: 4 })
      KitText({ content: 'surface=' + this.colors().surface + ' · primary=' + this.colors().primary, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant, maxTextLines: 3 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
