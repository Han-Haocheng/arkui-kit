/**
 * KitRoot —— 应用根容器（S6b-2：从 core 原样迁入，core 改为转出）。
 * 原实现只做一件事：渲染内容槽。行为不变。
 */
@Component
export struct KitRoot {
  @BuilderParam content: () => void = this.emptyContent

  @Builder
  emptyContent() {
  }

  build() {
    this.content()
  }
}
