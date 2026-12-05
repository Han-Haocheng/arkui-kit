/**
 * Home —— 鸿蒙风格 demo 宿主唯一页面（#151 / 波 3b-1）。
 *
 * 组件只经生成桶 '../kit.generated' 取：该桶由 scripts/select-style.mjs 从
 * contract/index.contract.json 的 packages.harmony.exported 生成（显式具名 re-export，禁 export *），
 * 页面对它的 import 名必须 ⊆ 该导出集，否则 select-style 直接 exit 1。
 *
 * 本页只列本包**确实提供**的组件；notProvided 里的名字（KitTooltip / KitSkeletonBar / KitElevation 等）一个都不引用。
 * 风格名在页面上直接可读（字面量 + AppTheme.style / styleIds 的编译期取值），便于人眼确认装的是哪个包。
 *
 * 不装、不上设备：本页只做编译期可验证的静态面，观感与触控由用户人测。
 */
import {
  AppTheme,
  KitBadge,
  KitButton,
  KitButtonVariant,
  KitCard,
  KitCardVariant,
  KitCardHeader,
  KitChip,
  KitChipVariant,
  KitDivider,
  KitIcon,
  KitListItem,
  KitSwitch,
  KitText,
  KitTextScale,
  KitTextTone,
  KitThemeMode,
  KitTopBar
} from '../kit.generated';

@Entry
@Component
struct Home {
  @State taps: number = 0;
  @State switched: boolean = false;
  @State chipOn: boolean = true;

  aboutToAppear(): void {
    AppTheme.setMode(KitThemeMode.System);
    console.info('harmony-demo style=' + AppTheme.style + ' styleIds=' + AppTheme.styleIds.join(','));
  }

  /** 风格标识卡：风格名 + 编译期常量，人眼与日志都能确认当前装的是哪个包。 */
  @Builder styleCard() {
    Column({ space: 4 }) {
      KitText({ content: '鸿蒙风格 · @arkui-kit/harmony', textScale: KitTextScale.TitleMedium })
      KitText({
        content: 'AppTheme.style=' + AppTheme.style + ' · styleIds=[' + AppTheme.styleIds.join(',') + ']',
        textScale: KitTextScale.BodyMedium,
        tone: KitTextTone.OnSurfaceVariant,
        maxTextLines: 2
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      KitTopBar({ title: 'arkui-kit harmony', showBack: false })
      Scroll() {
        Column({ space: 12 }) {
          KitCard({ variant: KitCardVariant.Filled, accessibilityLabel: '风格标识', content: this.styleCard })
          KitDivider({})
          KitCardHeader({ title: '组件（官方载体）', subtitle: '只列本包确实提供的组件', actionLabel: '' })
          KitListItem({ title: 'KitButton', subtitle: '官方 Button + 样式属性', trailing: '5 变体', onItemTap: () => {} })
          KitListItem({ title: 'KitSwitch', subtitle: '官方 Toggle(ToggleType.Switch)', trailing: '', onItemTap: () => {} })
          KitDivider({})
          KitText({
            content: '按钮 / 开关 / 芯片：事件只上报意图，回写由本页完成',
            textScale: KitTextScale.LabelSmall,
            tone: KitTextTone.OnSurfaceVariant
          })
          Row({ space: 8 }) {
            KitButton({ label: '点我 +1', variant: KitButtonVariant.Filled, onTap: () => { this.taps = this.taps + 1 } })
            KitButton({ label: '清零', variant: KitButtonVariant.Text, onTap: () => { this.taps = 0 } })
            KitBadge({ count: this.taps, maxCount: 99 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row({ space: 8 }) {
            KitText({ content: '开关：', textScale: KitTextScale.BodyMedium })
            KitSwitch({ checked: this.switched, onLabel: '已开', offLabel: '已关', onChange: (v: boolean) => { this.switched = v } })
            KitIcon({ glyph: this.switched ? '✓' : '○', tone: KitTextTone.Primary })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row({ space: 8 }) {
            KitChip({ label: 'filter chip', variant: KitChipVariant.Filter, selected: this.chipOn, onToggle: (v: boolean) => { this.chipOn = v } })
            KitChip({ label: 'assist chip', variant: KitChipVariant.Assist, onTap: () => {} })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          KitText({
            content: '未提供的（contract notProvided）：KitTooltip / KitSkeletonBar / KitElevation 等，本页一个都不引用',
            textScale: KitTextScale.LabelSmall,
            tone: KitTextTone.OnSurfaceVariant,
            maxTextLines: 3
          })
        }
        .width('100%')
        .padding(16)
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
