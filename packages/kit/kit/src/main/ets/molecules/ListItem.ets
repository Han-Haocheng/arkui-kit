/**
 * KitListItem —— 分子层（ADR 0012 / S4）。载体 = advanced/ComposeListItem（两档载体策略表统一值）。
 * 已知不承载（载体策略表 notCarried）：通用属性可能不生效（ComposeListItem.d.ets:25-30）、
 * 状态层过渡、HDS 卡片视觉（hdsCardStyle）。
 */
import { ComposeListItem } from '@kit.ArkUI'
import { kitCarrierSpacing } from '../tokens/CarrierTokens'
import { KeyCode } from '@kit.InputKit'

@Component
export struct KitListItem {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop trailing: string = '';
  @Prop showChevron: boolean = true;
  @Prop showDivider: boolean = true;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;
  onItemTap: () => void = () => {};
  @StorageProp('kit.style') kitStyle: string = 'md3';

  /** 最小热区 48vp（HarmonyOS 口径）：与 md3 侧 touchMin() 同值（spacing.xxl 32 + spacing.lg 16），取值走 kit token 查表。 */
  private touchMin(): number {
    return kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16)
  }

  /** 读屏语义（S6b-4a 补齐）：标题 + 状态。已知限制：ComposeListItem 明文声明通用属性可能不生效
   *  （ComposeListItem.d.ets:25-30，载体策略表 notCarried），此处按同口径在源码声明；真实读屏效果须人测。 */
  private a11yState(): string {
    if (this.selected) {
      return '已选中'
    }
    return this.subtitle
  }

  build() {
    Column() {
      ComposeListItem({
        contentItem: { mainText: this.title, secondaryText: this.subtitle } as ESObject,
        operateItem: { text: this.trailing } as ESObject
      })
        .enabled(this.isEnabled)
        .constraintSize({ minWidth: this.touchMin(), minHeight: this.touchMin() })
        .accessibilityText(this.title)
        .accessibilityDescription(this.a11yState())
        // 键盘基线（#89 同口径）：禁用不进焦点链；Enter / Space / DPAD 中键等同点击。
        .focusable(this.isEnabled)
        .onKeyEvent((event: KeyEvent) => {
          if (event.type !== KeyType.Down) {
            return
          }
          const key: number = event.keyCode
          if (key === KeyCode.KEYCODE_ENTER || key === KeyCode.KEYCODE_NUMPAD_ENTER ||
            key === KeyCode.KEYCODE_DPAD_CENTER || key === KeyCode.KEYCODE_SPACE) {
            if (this.isEnabled) {
              this.onItemTap()
            }
            event.stopPropagation()
          }
        })
        .onClick(() => {
          this.onItemTap()
        })
      if (this.showDivider) {
        Divider()
      }
    }
    .width('100%')
  }
}
