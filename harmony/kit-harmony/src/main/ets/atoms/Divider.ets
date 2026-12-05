/**
 * KitDivider —— 分割线原子（鸿蒙包）：官方 Divider + 样式属性，零自绘。
 *
 * props 与 md3 的 KitDivider **同名同义**（vertical / insetStart / insetEnd）；
 * 线宽取 AppTheme.strokeWidth（鸿蒙风格 1vp），颜色取语义色 outlineVariant。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitDivider {
  @Prop vertical: boolean = false;
  @Prop insetStart: number = 0;
  @Prop insetEnd: number = 0;

  @StorageProp('harmony.revision') kitThemeRevision: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  build() {
    Divider()
      .vertical(this.vertical)
      .strokeWidth(AppTheme.strokeWidth)
      .color(this.colors().outlineVariant)
      .margin(this.vertical
        ? { top: this.insetStart, bottom: this.insetEnd }
        : { left: this.insetStart, right: this.insetEnd })
  }
}