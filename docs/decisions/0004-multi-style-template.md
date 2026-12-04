# 0004 项目定位：多风格模板

## 决定

本仓是**通用多风格组件模板**，不是给某一个程序定制的组件库。MD3 是第一套风格；鸿蒙 NEXT 风格作为第二套，用来验证多风格抽象是否真的成立。
因此 MD3 权威定义的档位按官方**全档补全**，不按某个消费方的需要裁剪。

## 背景

#12 的背景原话是「这是模板，不是给单一程序定制，所以 MD3 权威定义的档位要补全，不按某个消费方的需要裁剪」。
当时的现实是 typescale 只有 5 档、motion 只有 3 档、state layer 是自定值——一旦有第二个消费方要求「补一档」，按需裁剪的路线会反复 breaking。

## 后果

- 补全按官方全档：typescale 5 → 15 档（新增 `tracking`）、motion 3 → 16 duration + 10 easing、state layer 改成官方 4 值 + disabled 两档、elevation 档位按官方 dp、阴影几何按官方 key/ambient。
- 缺口判定基准是官方源（material-web `tokens/versions/v0_192/`），不用第三方博客或 AI 总结；源 404 时标「无法判定」，不编造。
- 新增风格只加 token 表与主题映射，**不改组件对外契约**；组件层不出现十六进制字面量与裸 opacity。
- 本仓现状（组件数、档数）不写进长期文档，用 `scripts/facts-report.mjs --json` 现算。

## 回链

- issue #12（tokens 补全 MD3 权威档位）
- issue #16（第二套风格 harmony-next，token-only 验证多风格抽象）

## 落地（2026-12-04）

- `harmony-next` 以 v0.7.0 落地（issue #16）：只加 token 表 + `AppTheme` 镜像表，`atoms|molecules|organisms` **0 行改动**；
  该风格不声明 `schemes` 段（色板只在 md3 下有效），`gen-schemes --check` 能正常跳过它。
- 结论：多风格抽象成立——换风格 = 换整张 token 表 + theme 分发；剩下的五项差异是「token 表达不了」，需组件级批次。