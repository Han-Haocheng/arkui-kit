/**
 * ElevationLadder —— elevation 六档（level0..level5）同屏阶梯实测页正文。
 *
 * 页面壳在 entry/src/main/ets/pages/Elevation.ets（只有 @Entry），route 名 pages/Elevation；
 * §8.1 的快照点 elevation-ladder 仍指这一页（正文未变，只是 @Entry 移到了页壳）。
 *
 * 用途：一屏放六块同尺寸卡片，每块真的挂上 AppTheme.elevation.levelN 的
 *       radius / offsetY / color（走 .shadow），并在 aboutToAppear 打印六行
 *       机器可读 JSON：ELEVATION levelN {radius:X,offsetY:Y,color:"#..."}。
 * 数值一律取 AppTheme.elevation，本文件不写死阴影数值；底部件用 AppTheme.radius/spacing。
 * 主题切换走公共页头（DemoPageHeader → AppTheme.setMode + @StorageProp('md3.revision')）。
 */
import { AppTheme, KitColorScheme, KitShadow } from '@arkui-kit/md3';
import { DemoPageHeader } from './shared/DemoPageHeader';

interface ElevationRow {
  name: string;
  shadow: KitShadow;
}

/** 一块卡片：把该档 elevation 的三元组真的用到 .shadow 上。 */
@Component
struct ElevationCard {
  @Prop label: string = '';
  @Prop shadowRadius: number = 0;
  @Prop shadowOffsetY: number = 0;
  @Prop shadowColor: string = AppTheme.elevation.level0.color;
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  build() {
    Column() {
      Text(this.label)
        .fontSize(AppTheme.typography.titleMedium.size)
        .fontWeight(AppTheme.typography.titleMedium.weight)
        .fontColor(this.colors().onSurfaceVariant)
    }
    .width('100%')
    .height(72)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Start)
    .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg })
    .borderRadius(AppTheme.radius.lg)
    .backgroundColor(this.colors().surfaceContainer)
    .shadow({
      radius: this.shadowRadius,
      color: this.shadowColor,
      offsetX: 0,
      offsetY: this.shadowOffsetY
    })
  }
}

@Component
export struct ElevationLadder {
  /** 页头是否显示返回：#119 起本正文也被底栏页签复用，页签里不显示返回。 */
  @Prop showBack: boolean = true;
  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 主题读数：面板上显示 + 日志各打一行，供截图与 hilog 双向对证（值取 AppTheme.color，不硬编码）。 */
  private tokenLine(): string {
    const c: KitColorScheme = AppTheme.color;
    return 'TOKEN surface=' + c.surface + ' primary=' + c.primary + ' surfaceTint=' + c.surfaceTint;
  }

  private rows(): ElevationRow[] {
    const e = AppTheme.elevation;
    return [
      { name: 'level0', shadow: e.level0 },
      { name: 'level1', shadow: e.level1 },
      { name: 'level2', shadow: e.level2 },
      { name: 'level3', shadow: e.level3 },
      { name: 'level4', shadow: e.level4 },
      { name: 'level5', shadow: e.level5 }
    ];
  }

  /** 六行取证日志：值取自 AppTheme.elevation，不硬编码。 */
  private logElevation(): void {
    const e = AppTheme.elevation;
    const levels: KitShadow[] = [e.level0, e.level1, e.level2, e.level3, e.level4, e.level5];
    for (let i = 0; i < levels.length; i++) {
      const s: KitShadow = levels[i];
      console.info('ELEVATION level' + i + ' {radius:' + s.radius + ',offsetY:' + s.offsetY + ',opacity:' + s.opacity +
        ',color:"' + s.color + '"}');
    }
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE elevation');
    console.info(this.tokenLine());
    this.logElevation();
  }

  build() {
    Column() {
      DemoPageHeader({ title: 'Elevation · 6 档', showBack: this.showBack })

      Text(this.tokenLine())
        .fontSize(AppTheme.typography.labelSmall.size)
        .fontColor(this.colors().onSurfaceVariant)
        .width('100%')
        .padding({ left: AppTheme.spacing.lg, right: AppTheme.spacing.lg, top: AppTheme.spacing.xs, bottom: AppTheme.spacing.xs })

      Scroll() {
        Column() {
          ForEach(this.rows(), (item: ElevationRow) => {
            ElevationCard({
              label: item.name + '  r=' + item.shadow.radius + ' dy=' + item.shadow.offsetY + ' op=' + item.shadow.opacity,
              shadowRadius: item.shadow.radius,
              shadowOffsetY: item.shadow.offsetY,
              shadowColor: item.shadow.color
            })
            .margin({ bottom: AppTheme.spacing.lg })
          })
        }
        .width('100%')
        .padding(AppTheme.spacing.lg)
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors().surface)
  }
}
