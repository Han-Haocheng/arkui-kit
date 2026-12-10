/**
 * @arkui-kit/harmony 桶导出 —— 已退化为**数据包**（ADR 0012 决定 3 / S6b-4b 终局）：
 * 只导出 token 数值面与类型，**不再导出任何组件**（组件实现唯一面在 @arkui-kit/kit，对外入口是 @arkui-kit/core）。
 *
 * 与 @arkui-kit/md3 的关系（ADR 0010 / 0012）：两包接口一致、只打包不同；风格差异只落 token 数值。
 * v0.20.0（breaking）：29 个组件导出与 DEPRECATIONS.md 到期项 KitStyleId 同笔移除。
 */

export {
  AppTheme,
  KitThemeMode,
  KitColorScheme,
  KitStyleColors,
  KitRadius,
  KitSpacing,
  KitTypography,
  KitTypeScale,
  KitState,
  HARMONY_COLOR
} from './src/main/ets/theme/AppTheme';
