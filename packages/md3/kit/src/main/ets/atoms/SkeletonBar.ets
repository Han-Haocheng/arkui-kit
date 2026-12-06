/**
 * KitSkeletonBar —— 骨架条原子：一条 surfaceVariant 占位条。
 *
 * 用法：KitSkeletonBar({ width: '72%' })；宽度可以传百分比或数值。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitSkeletonBar {
  @Prop widthValue: string = '100%';
  /** 0 表示取 spacing.md。 */
  @Prop barHeight: number = 0;
  /** 0 表示取 radius.sm。 */
  @Prop barRadius: number = 0;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  build() {
    Rect()
      .width(this.widthValue)
      .height(this.barHeight > 0 ? this.barHeight : AppTheme.spacing.md)
      .radius(this.barRadius > 0 ? this.barRadius : AppTheme.radius.sm)
      .fill(this.colors().surfaceVariant)
  }
}
