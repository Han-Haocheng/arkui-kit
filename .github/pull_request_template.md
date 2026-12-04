## 改了什么

<!-- 一句话说清动机与范围；关联 issue 写 Closes #123 -->

## 检查项（逐条勾，别整段删）

- [ ] **token**：改了 `kit/src/main/ets/tokens/styles/<id>.tokens.json`（并按需登记 `kit/src/main/ets/tokens/styles.index.json`）→ 已 bump `kit/oh-package.json5` 的 version、已按风格更新 `tokens.hash`、已写 CHANGELOG；`node scripts/check-kit-tokens.mjs --json` 本地为绿
- [ ] **导入**：只从 `@arkui-kit/md3` 导入，没有 `@arkui-kit/md3/atoms/...` 这类深路径，也没有相对路径引用 kit 源码；`node scripts/check-kit-imports.mjs --json` 本地为绿
- [ ] **文档路径**：改了文件名 / 目录后，README、docs、ATOMIC 里引用的仓内路径已同步存在；`node .github/scripts/check-doc-paths.mjs --json` 本地为绿
- [ ] **构建**：已跑过 `scripts/build.sh`，构建通过且 ArkTS:ERROR 为 0（CI 不构建，这一步只能自己跑）
- [ ] **视觉**：涉及材质 / 动效 / 色板观感的，已附真机或模拟器的浅色 + 深色截图（CI 挡不住观感）
- [ ] **JSON**：新增或改动的 `*.json` / `*.json5` 能被解析；`node .github/scripts/check-json-validity.mjs --json` 本地为绿

## 未验证 / 风险

<!-- 没跑真机？HAR 还没接进宿主？写在这里，别留空装作都验过 -->

## 截图（可选）

<!-- 浅色 / 深色对照，或 200% 大字模式的下不截断证明 -->
