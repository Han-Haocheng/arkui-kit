/**
 * Home —— 鸿蒙风格 demo 宿主唯一路由页（#153 / 波 3b-2）。
 *
 * 底栏用本包导出的 KitNavigationBar（官方 HdsTabs 底部页签栏的近似件）承载已实现的 5 页：
 * 首页 / 组件 / Elevation / 设置 / 最小安装。页签只挂确实存在的页；notProvided 里的名字
 * （KitTooltip / KitSkeletonBar / KitElevation 等）一个都不引用。
 *
 * 组件一律经生成桶 '../kit.generated' 取（scripts/select-style.mjs 从 contract 的
 * packages.harmony.exported 生成，显式具名 re-export）；页面不得直接 import
 * '@arkui-kit/harmony'——select-style 会 exit 1。
 *
 * 「鸿蒙风格 · @arkui-kit/harmony」在头部常驻（每个页签首屏都能看到），便于人眼确认装的是鸿蒙包。
 *
 * 不装、不上设备：本页只做编译期可验证的静态面，观感与触控由用户人测。
 */
import {
  AppTheme,
  KitBadge,
  KitButton,
  KitButtonVariant,
  KitCard,
  KitCardVariant,
  KitChip,
  KitChipVariant,
  KitDivider,
  KitIcon,
  KitNavItem,
  KitNavigationBar,
  KitSwitch,
  KitText,
  KitTextScale,
  KitTextTone,
  KitThemeMode,
  KitTopBar
} from '../kit.generated';
import { ComponentsPage } from './ComponentsPage';
import { ElevationPage } from './ElevationPage';
import { MinimalInstallPage } from './MinimalInstallPage';
import { SettingsPage } from './SettingsPage';

@Entry
@Component
struct Home {
  /** 当前页签：底栏读它决定选中态，KitNavigationBar.onSelect 回写。 */
  @State activeTab: number = 0;
  /** 「首页」页签里的演示状态。 */
  @State taps: number = 0;
  @State switched: boolean = false;
  @State chipOn: boolean = true;
  /** 主题模式唯一来源（设置页写入），本页只消费，避免两处各写一份。 */
  @StorageLink('harmony.themeMode') themeMode: KitThemeMode = KitThemeMode.System;

  private navItems: KitNavItem[] = [
    { label: '首页', glyph: '⌂' },
    { label: '组件', glyph: '▦' },
    { label: 'Elevation', glyph: '◧' },
    { label: '设置', glyph: '⚙' },
    { label: '最小安装', glyph: '↓' }
  ];

  aboutToAppear(): void {
    AppTheme.setMode(this.themeMode);
    console.info('harmony-demo style=' + AppTheme.style + ' styleIds=' + AppTheme.styleIds.join(','));
  }

  /** 风格卡正文：风格名 + 编译期常量，人眼与日志双向对证。 */
  @Builder styleBody() {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: '鸿蒙风格 · @arkui-kit/harmony', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      KitText({
        content: 'AppTheme.style=' + AppTheme.style + ' · styleIds=[' + AppTheme.styleIds.join(',') + ']',
        textScale: KitTextScale.BodyMedium,
        tone: KitTextTone.OnSurfaceVariant,
        maxTextLines: 2
      })
      KitText({
        content: '底栏 5 页：首页 / 组件 / Elevation / 设置 / 最小安装。切换由 KitNavigationBar.onSelect 回写本页 activeTab。',
        textScale: KitTextScale.LabelSmall,
        tone: KitTextTone.OnSurfaceVariant,
        maxTextLines: 3
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 首页页签正文（概览 + 最小交互面）。 */
  @Builder homeBody() {
    KitCard({ variant: KitCardVariant.Filled, accessibilityLabel: '风格标识', content: this.styleBody })
    KitDivider({})
    KitText({ content: '交互（事件只上报意图，回写由本页完成）', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    Row({ space: AppTheme.spacing.sm }) {
      KitButton({ label: '点我 +1', variant: KitButtonVariant.Filled, onTap: () => { this.taps = this.taps + 1 } })
      KitButton({ label: '清零', variant: KitButtonVariant.Text, onTap: () => { this.taps = 0 } })
      KitBadge({ count: this.taps, maxCount: 99 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)

    Row({ space: AppTheme.spacing.sm }) {
      KitText({ content: '开关：', textScale: KitTextScale.BodyMedium })
      KitSwitch({ checked: this.switched, onLabel: '已开', offLabel: '已关', onChange: (v: boolean) => { this.switched = v } })
      KitIcon({ glyph: this.switched ? '✓' : '○', tone: KitTextTone.Primary })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)

    Row({ space: AppTheme.spacing.sm }) {
      KitChip({ label: 'filter chip', variant: KitChipVariant.Filter, selected: this.chipOn, onToggle: (v: boolean) => { this.chipOn = v } })
      KitChip({ label: 'assist chip', variant: KitChipVariant.Assist, onTap: () => {} })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)

    KitText({
      content: '未提供的（contract notProvided）：KitTooltip / KitSkeletonBar / KitElevation 等，本 demo 一个都不引用。',
      textScale: KitTextScale.LabelSmall,
      tone: KitTextTone.OnSurfaceVariant,
      maxTextLines: 3
    })
  }

  build() {
    Column() {
      KitTopBar({ title: 'arkui-kit harmony', showBack: false })
      Column({ space: AppTheme.spacing.xs }) {
        KitText({ content: '鸿蒙风格 · @arkui-kit/harmony', textScale: KitTextScale.TitleMedium, tone: KitTextTone.Primary })
        KitText({
          content: 'AppTheme.style=' + AppTheme.style + ' · styleIds=[' + AppTheme.styleIds.join(',') + ']',
          textScale: KitTextScale.LabelSmall,
          tone: KitTextTone.OnSurfaceVariant,
          maxTextLines: 2
        })
      }
      .width('100%')
      .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg, top: AppTheme.spacing.sm, bottom: AppTheme.spacing.sm })
      .alignItems(HorizontalAlign.Start)

      Scroll() {
        Column({ space: AppTheme.spacing.md }) {
          if (this.activeTab === 0) {
            this.homeBody()
          } else if (this.activeTab === 1) {
            ComponentsPage()
          } else if (this.activeTab === 2) {
            ElevationPage()
          } else if (this.activeTab === 3) {
            SettingsPage()
          } else {
            MinimalInstallPage()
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

      KitNavigationBar({
        items: this.navItems,
        selectedIndex: this.activeTab,
        showLabels: true,
        onSelect: (index: number) => {
          this.activeTab = index;
        }
      })
    }
    .width('100%')
    .height('100%')
  }
}
