/**
 * KitTabs —— 有机体（ADR 0012 / S5）。载体 = 官方 Tabs（两档表统一值：harmony 档原 HDS 行降为 Tabs）。
 */
import { kitCarrierColor, kitCarrierSpacing, kitCarrierTypeSize } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

@Component
export struct KitTabs {
  @Prop tabs: string[] = [];
  @Prop activeIndex: number = 0;
  @Prop boxHeight: number = 360;
  onTabChange: (index: number) => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16）。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  /** 读屏语义（S6b-4a 补齐）：当前选中页签文案。 */
  private a11yText(): string {
    if (this.activeIndex >= 0 && this.activeIndex < this.tabs.length) {
      return '页签：' + this.tabs[this.activeIndex]
    }
    return '页签'
  }

  @Builder
  emptyContent() {
  }

  @Builder
  tabBarItem(label: string, index: number) {
    Text(label)
      .fontSize(kitCarrierTypeSize(this.kitStyle, 'labelLarge', 14))
      .fontColor(kitCarrierColor(this.kitStyle, false, 'onSurfaceVariant', '#49454F'))
      // 角色与状态语义（#128 同口径）：逐项页签（选中态挂在页签项上，与 md3 侧一致）。
      .accessibilityText(label)
      .accessibilityRole(AccessibilityRoleType.TABS)
      .accessibilitySelected(index === this.activeIndex)
  }

  build() {
    Tabs({ barPosition: BarPosition.Start, index: this.activeIndex }) {
      ForEach(this.tabs, (tab: string, i: number) => {
        TabContent() {
          Column() {
            this.content()
          }
          .width('100%')
          .height('100%')
        }
        .tabBar(this.tabBarItem(tab, i))
      }, (tab: string, i: number) => String(i) + tab)
    }
    .height(this.boxHeight)
    .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
    .accessibilityText(this.a11yText())
    // 键盘基线（#89 同口径）：容器级可获焦；左右方向键切页签（受控：只上报意图）。
    .focusable(true)
    .onKeyEvent((event: KeyEvent) => {
      if (event.type !== KeyType.Down) {
        return
      }
      const key: number = event.keyCode
      if (key !== KeyCode.KEYCODE_DPAD_LEFT && key !== KeyCode.KEYCODE_DPAD_RIGHT) {
        return
      }
      let next: number = this.activeIndex
      if (key === KeyCode.KEYCODE_DPAD_RIGHT) {
        next = this.activeIndex + 1
      } else {
        next = this.activeIndex - 1
      }
      if (next < 0 || next >= this.tabs.length) {
        return
      }
      this.onTabChange(next)
      event.stopPropagation()
    })
    .onChange((index: number) => {
      this.onTabChange(index)
    })
  }
}
