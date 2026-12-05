/**
 * KitBadge —— 徽标原子（鸿蒙包）：官方 Badge 承载计数胶囊，零自绘。
 *
 * props 与 md3 的 KitBadge **同名同义**（count / maxCount / dot / tone），枚举 KitBadgeTone 同名同值
 * （Error = 0 / Primary = 1）。
 *
 * 表达渠道只有官方属性：BadgeParamWithNumber 的 count / maxCount / position 与 BadgeStyle 的
 * badgeColor / color / fontSize / badgeSize（badge.d.ts:318 / :77 / :297）。
 *
 * 三条官方缺口（登记为分歧，不用 overlay / 自绘补回）：
 *   1. **无圆点形态**：官方 Badge 没有「不带文本的圆点」入口，也没有关掉计数的入参；dot 仅为接口兼容
 *      保留，dot=true 时仍按 count 显示计数胶囊。
 *   2. **count <= 0 不显示**：官方按 count 与 maxCount 自己决定不显示（badge.d.ts:324），故本组件只在
 *      count > 0 时构建 Badge 节点，与 md3 的 hidden 语义一致。
 *   3. **圆角不可配**：BadgeStyle 没有 borderRadius 字段，胶囊圆角取官方默认，不强行做成 pill。
 *
 * 定位：Badge 是「锚在子组件角上」的容器（badge.d.ts:445 只支持一个子组件）。md3 的 KitBadge 是独立
 * 气泡、没有锚点，故这里用一个 0 尺寸的空 Row 当锚点、外层 Row 给 min 尺寸并把锚点居中：
 * 气泡中心 = 外层 Row 中心，与 md3 的独立气泡观感一致。计数超过 maxCount（如 99+）时文本比
 * badgeSize 宽，会略微溢出外层 min 尺寸 —— 登记为已知限制。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

export enum KitBadgeTone {
  Error = 0,
  Primary = 1
}

@Component
export struct KitBadge {
  @Prop count: number = 0;
  @Prop maxCount: number = 99;
  /** 接口兼容保留（官方 Badge 无圆点形态，见文件头 1）。 */
  @Prop dot: boolean = false;
  @Prop tone: KitBadgeTone = KitBadgeTone.Error;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 计数胶囊的底：与 md3 同口径（errorContainer / primary）。 */
  private containerColor(): string {
    return this.tone === KitBadgeTone.Primary ? this.colors().primary : this.colors().errorContainer;
  }

  /** 计数正文色：与容器成对（onPrimary / onErrorContainer），保证 AA。 */
  private labelColor(): string {
    return this.tone === KitBadgeTone.Primary ? this.colors().onPrimary : this.colors().onErrorContainer;
  }

  build() {
    if (this.count > 0) {
      Row() {
        Badge({
          count: this.count,
          maxCount: this.maxCount,
          position: BadgePosition.RightTop,
          style: {
            badgeColor: this.containerColor(),
            color: this.labelColor(),
            fontSize: AppTheme.typography.labelSmall.size,
            badgeSize: AppTheme.spacing.lg
          }
        }) {
          Row()
        }
      }
      .constraintSize({ minWidth: AppTheme.spacing.lg, minHeight: AppTheme.spacing.lg })
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
    }
  }
}
