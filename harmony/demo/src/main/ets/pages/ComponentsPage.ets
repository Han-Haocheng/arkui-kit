/**
 * ComponentsPage —— 鸿蒙风格 demo 的「组件」页（#153 / 波 3b-2）。
 *
 * 分段 atoms / molecules / organisms，只展示 contract packages.harmony.exported 里确实存在的
 * 组件；notProvided 的名字（KitTooltip / KitSkeletonBar / KitElevation / KitMaterial* 等）一个都不引用。
 * 组件一律经生成桶 '../kit.generated' 取，不直连 '@arkui-kit/harmony' 深路径（select-style 会拦）。
 *
 * 事件只上报意图：回写一律由本页完成（onChange / onSelect / onTap 都是回调，不是双向绑定）。
 */
import {
  AppTheme,
  KitBadge,
  KitBadgeTone,
  KitBottomSheet,
  KitButton,
  KitButtonVariant,
  KitCard,
  KitCardHeader,
  KitCardVariant,
  KitCheckbox,
  KitChip,
  KitChipVariant,
  KitDialog,
  KitDivider,
  KitDrawer,
  KitFormField,
  KitIcon,
  KitListItem,
  KitMenu,
  KitMenuItem,
  KitNavItem,
  KitNavigationBar,
  KitNavigationRail,
  KitProgress,
  KitProgressType,
  KitRadio,
  KitSearchField,
  KitSection,
  KitSectionList,
  KitSegmentedControl,
  KitSideSheet,
  KitSlider,
  KitSnackbar,
  KitSpinner,
  KitSpinnerSize,
  KitSwitch,
  KitTabs,
  KitText,
  KitTextScale,
  KitTextTone,
  KitTopBar
} from '../kit.generated';

/** 字阶演示行。 */
interface ScaleRow {
  scale: KitTextScale;
  name: string;
}

/** 按钮变体演示行。 */
interface VariantRow {
  variant: KitButtonVariant;
  name: string;
}

@Component
export struct ComponentsPage {
  @State taps: number = 0;
  @State switched: boolean = true;
  @State checked: boolean = true;
  @State radioValue: string = 'b';
  @State sliderValue: number = 40;
  @State chipOn: boolean = true;
  @State searchText: string = '';
  @State segmentIndex: number = 1;
  @State formValue: string = '';
  @State menuShow: boolean = false;
  @State menuChoice: number = -1;
  @State snackShow: boolean = false;
  @State tabActive: number = 0;
  @State railIndex: number = 0;
  @State listIndex: number = 0;
  @State drawerOpen: boolean = false;
  @State sideOpen: boolean = false;
  @State sheetOpen: boolean = false;
  @State dialogOpen: boolean = false;

  private textScales: ScaleRow[] = [
    { scale: KitTextScale.HeadlineSmall, name: 'HeadlineSmall' },
    { scale: KitTextScale.TitleLarge, name: 'TitleLarge' },
    { scale: KitTextScale.TitleMedium, name: 'TitleMedium' },
    { scale: KitTextScale.BodyMedium, name: 'BodyMedium' },
    { scale: KitTextScale.LabelSmall, name: 'LabelSmall' }
  ];

  private buttonVariants: VariantRow[] = [
    { variant: KitButtonVariant.Filled, name: 'Filled' },
    { variant: KitButtonVariant.Tonal, name: 'Tonal' },
    { variant: KitButtonVariant.Outlined, name: 'Outlined' },
    { variant: KitButtonVariant.Text, name: 'Text' },
    { variant: KitButtonVariant.Elevated, name: 'Elevated' }
  ];

  private sections: KitSection[] = [
    { title: '今天', items: ['语音记录 · 12:40', '离线缓存已更新'] },
    { title: '更早', items: ['发现 3 个待合并条目'] }
  ];

  private menuItems: KitMenuItem[] = [
    { label: '重命名' },
    { label: '分享', divider: true },
    { label: '归档' },
    { label: '删除', disabled: true, divider: true }
  ];

  private navItems: KitNavItem[] = [
    { label: '记录', glyph: '◉', badge: 3 },
    { label: '发现', glyph: '◇' },
    { label: '我的', glyph: '◎', badgeDot: true }
  ];

  private tabs: string[] = ['概览', '明细', '设置'];

  @Builder
  sectionHeader(title: string, note: string) {
    Column({ space: AppTheme.spacing.xs / 2 }) {
      KitText({ content: title, textScale: KitTextScale.TitleLarge, tone: KitTextTone.OnSurface })
      KitText({ content: note, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant, maxTextLines: 2 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ top: AppTheme.spacing.sm })
  }

  @Builder
  caption(text: string) {
    KitText({ content: text, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant, maxTextLines: 3 })
  }

  @Builder
  cardBody() {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: '本周回顾', textScale: KitTextScale.TitleMedium, tone: KitTextTone.OnSurface })
      KitText({ content: '你记录了 12 条语音，自动合并 4 条。', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurfaceVariant })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  tabContent() {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: '当前页签 ' + String(this.tabActive), textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
      KitText({ content: 'Tabs 只切内容槽，选中态由调用方回写。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    }
    .width('100%')
    .padding(AppTheme.spacing.md)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  drawerBody() {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: '抽屉正文', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
      KitText({ content: '常驻档 360vp，内容由调用方给。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    }
    .width('100%')
    .padding(AppTheme.spacing.md)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  sideBody() {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: '侧板正文', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
      KitText({ content: '常驻档宽 240–400vp，默认 320vp。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    }
    .width('100%')
    .padding(AppTheme.spacing.md)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  sheetBody() {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: '底部弹层正文', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
      KitText({ content: 'bindSheet 载体，关闭走 onClose 回写。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
    }
    .width('100%')
    .padding(AppTheme.spacing.md)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: AppTheme.spacing.md }) {
      KitText({ content: '鸿蒙风格 · @arkui-kit/harmony', textScale: KitTextScale.TitleMedium, tone: KitTextTone.Primary })
      this.caption('按 atoms / molecules / organisms 分段，只列 contract packages.harmony.exported 里确实存在的组件。')

      // ---------------- atoms ----------------
      this.sectionHeader('atoms · 11 个', '文字 / 分隔线 / 图标 / 按钮 / 开关 / 复选 / 单选 / 滑块 / 加载 / 角标 / 芯片')
      ForEach(this.textScales, (item: ScaleRow) => {
        KitText({ content: item.name + ' · 鸿蒙风格', textScale: item.scale, tone: KitTextTone.OnSurface })
      }, (item: ScaleRow) => item.name)
      KitDivider({})

      Row({ space: AppTheme.spacing.sm }) {
        KitIcon({ glyph: '◉', tone: KitTextTone.Primary })
        KitIcon({ glyph: '◇', tone: KitTextTone.OnSurfaceVariant })
        KitIcon({ glyph: '⚙', tone: KitTextTone.OnSurface })
        KitSpinSmall()
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: AppTheme.spacing.sm }) {
        ForEach(this.buttonVariants, (item: VariantRow) => {
          KitButton({ label: item.name, variant: item.variant, onTap: () => { this.taps = this.taps + 1 } })
        }, (item: VariantRow) => item.name)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: AppTheme.spacing.md }) {
        KitSwitch({ checked: this.switched, onLabel: '开', offLabel: '关', onChange: (v: boolean) => { this.switched = v } })
        KitCheckbox({ checked: this.checked, label: '复选', onChange: (v: boolean) => { this.checked = v } })
        KitBadge({ count: this.taps, maxCount: 99 })
        KitBadge({ count: 1, dot: true, tone: KitBadgeTone.Primary })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Column({ space: AppTheme.spacing.xs }) {
        KitRadio({ value: 'a', selectedValue: this.radioValue, label: '选项 A', onChange: (v: string) => { this.radioValue = v } })
        KitRadio({ value: 'b', selectedValue: this.radioValue, label: '选项 B', onChange: (v: string) => { this.radioValue = v } })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      KitSlider({ value: this.sliderValue, min: 0, max: 100, step: 1, onChange: (v: number) => { this.sliderValue = v } })
      KitText({ content: 'slider=' + String(this.sliderValue), textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })

      Row({ space: AppTheme.spacing.md }) {
        KitSpinner({ spinnerSize: KitSpinnerSize.Small })
        KitSpinner({ spinnerSize: KitSpinnerSize.Large, tone: KitTextTone.Primary })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: AppTheme.spacing.sm }) {
        KitChip({ label: 'filter', variant: KitChipVariant.Filter, selected: this.chipOn, onToggle: (v: boolean) => { this.chipOn = v } })
        KitChip({ label: 'assist', variant: KitChipVariant.Assist, onTap: () => {} })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // ---------------- molecules ----------------
      this.sectionHeader('molecules · 6 个', '卡片头 / 搜索框 / 分段控制 / 表单字段 / 列表行 / 菜单（轻提示见下）')
      KitCardHeader({ title: '卡片头', subtitle: '标题 + 副标题 + 动作', actionLabel: '查看', onAction: () => {} })
      KitSearchField({
        placeholder: '搜索组件',
        value: this.searchText,
        onChange: (v: string) => { this.searchText = v },
        onSubmit: () => {}
      })
      KitSegmentedControl({
        items: ['日', '周', '月'],
        selectedIndex: this.segmentIndex,
        onSelect: (index: number) => { this.segmentIndex = index }
      })
      KitFormField({
        label: '昵称',
        value: this.formValue,
        placeholder: '输入昵称',
        helper: 'helper 文案：输入即回写',
        onChange: (v: string) => { this.formValue = v }
      })
      KitListItem({ title: 'KitListItem', subtitle: '官方 HdsListItem + HdsListItemCard', trailing: '选择', onItemTap: () => {} })
      KitDivider({})
      Stack({ alignContent: Alignment.TopStart }) {
        KitButton({
          label: this.menuShow ? '收起菜单' : '打开菜单',
          variant: KitButtonVariant.Outlined,
          onTap: () => { this.menuShow = !this.menuShow }
        })
        KitMenu({
          show: this.menuShow,
          items: this.menuItems,
          onSelect: (index: number) => {
            this.menuChoice = index;
            this.menuShow = false;
          },
          onClose: () => { this.menuShow = false }
        })
      }
      .width('100%')
      KitText({ content: 'menu 选中：' + (this.menuChoice < 0 ? '无' : String(this.menuChoice)), textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })

      Row({ space: AppTheme.spacing.sm }) {
        KitButton({ label: '弹出轻提示', variant: KitButtonVariant.Tonal, onTap: () => { this.snackShow = true } })
      }
      .width('100%')

      // ---------------- organisms ----------------
      this.sectionHeader('organisms · 11 个', '顶栏 / 卡片 / 分区列表 / 页签 / 进度 / 导航条 / 导航栏 / 抽屉 / 侧板 / 底部弹层 / 对话框')
      KitTopBar({ title: '返回式顶栏', showBack: true, elevated: false, onBack: () => {} })
      KitCard({ variant: KitCardVariant.Elevated, content: this.cardBody })
      KitSectionList({
        sections: this.sections,
        selected: '离线缓存已更新',
        onItemTap: (title: string, sectionTitle: string) => {
          this.listIndex = this.listIndex + 1;
          console.info('harmony-demo section tap ' + sectionTitle + ' / ' + title);
        }
      })
      KitTabs({
        tabs: this.tabs,
        activeIndex: this.tabActive,
        onTabChange: (index: number) => { this.tabActive = index },
        content: this.tabContent
      })
      Column({ space: AppTheme.spacing.md }) {
        KitProgress({ value: 0.4, type: KitProgressType.Linear })
        KitProgress({ type: KitProgressType.LinearIndeterminate })
        Row({ space: AppTheme.spacing.lg }) {
          KitProgress({ value: 0.65, type: KitProgressType.Ring })
          KitSpinner({ spinnerSize: KitSpinnerSize.Large })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Row({ space: AppTheme.spacing.md }) {
        KitNavigationRail({
          items: this.navItems,
          selectedIndex: this.railIndex,
          onSelect: (index: number) => { this.railIndex = index }
        })
        Column({ space: AppTheme.spacing.xs }) {
          KitText({ content: '内容区（由调用方放）', textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface })
          KitText({ content: '导航条只回答「去哪」：不收内容槽，只回调 onSelect。', textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant, maxTextLines: 3 })
        }
        .layoutWeight(1)
        .height('100%')
        .padding(AppTheme.spacing.md)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height(200)

      this.caption('NavigationBar · 本 demo 的底栏就是它（页面底部，5 项）；这里不再重复实例化。')
      this.caption('Dialog · 需 CustomDialogController 承载，挂在页面根 Stack 上（见页尾锚点）。')

      Stack({ alignContent: Alignment.Start }) {
        KitDrawer({ open: true, isModal: false, title: '抽屉（常驻档）', content: this.drawerBody })
      }
      .width('100%')
      .height(200)

      Stack({ alignContent: Alignment.End }) {
        KitSideSheet({ open: true, isModal: false, title: '侧板（常驻档）', content: this.sideBody })
      }
      .width('100%')
      .height(200)

      Row({ space: AppTheme.spacing.sm }) {
        KitButton({ label: '打开抽屉', variant: KitButtonVariant.Tonal, onTap: () => { this.drawerOpen = true } })
        KitButton({ label: '打开侧板', variant: KitButtonVariant.Outlined, onTap: () => { this.sideOpen = true } })
      }
      .width('100%')
      Row({ space: AppTheme.spacing.sm }) {
        KitButton({ label: '打开底部弹层', variant: KitButtonVariant.Tonal, onTap: () => { this.sheetOpen = true } })
        KitButton({ label: '打开对话框', variant: KitButtonVariant.Outlined, onTap: () => { this.dialogOpen = true } })
      }
      .width('100%')

      // ---- 浮层锚点：0 尺寸锚在页面根，位置/点外关闭由系统托管 ----
      KitDrawer({
        open: this.drawerOpen,
        isModal: true,
        title: '模态抽屉',
        content: this.drawerBody,
        onClose: () => { this.drawerOpen = false }
      })
      KitSideSheet({
        open: this.sideOpen,
        isModal: true,
        title: '模态侧板',
        content: this.sideBody,
        onClose: () => { this.sideOpen = false }
      })
      KitBottomSheet({
        visible: this.sheetOpen,
        title: '操作',
        content: this.sheetBody,
        onClose: () => { this.sheetOpen = false }
      })
      KitSnackbar({
        show: this.snackShow,
        message: '已保存',
        actionLabel: '撤销',
        duration: 3000,
        onAction: () => { this.snackShow = false },
        onHide: () => { this.snackShow = false }
      })
      KitDialog({
        visible: this.dialogOpen,
        title: '删除这条记录？',
        message: '删除后无法恢复。',
        confirmLabel: '删除',
        cancelLabel: '取消',
        onConfirm: () => { this.dialogOpen = false },
        onCancel: () => { this.dialogOpen = false }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/** 小号加载指示（官网 Progress 无不确定圆形档，圆形不确定用 KitSpinner）。 */
@Component
struct KitSpinSmall {
  build() {
    KitSpinner({ spinnerSize: KitSpinnerSize.Small, tone: KitTextTone.OnSurfaceVariant })
  }
}
