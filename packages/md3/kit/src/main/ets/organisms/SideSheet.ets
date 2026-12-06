/**
 * KitSideSheet —— MD3 侧板有机体（side sheet）：标准（常驻右侧，无遮罩）+ 模态（系统侧边半模态）。
 *
 * 定位：承载「当前页的次要内容」（设置、详情、播放面板一类），与 KitDrawer 的边界是语义与落位：
 * 抽屉属于顶层导航（宽 360 固定），侧板属于当前页次要内容（宽度可按内容调）。同样**不收业务数据、
 * 不实现路由**，内容槽由宿主注入。
 *
 * 载体（#53）：模态档不再自绘 scrim + 滑入，改官方半模态 `bindSheet` + `preferType: SheetType.SIDE`——
 * 自绘面板挂 systemMaterial 官方不生效，只有「半模态转场」是官方全页面生效位
 * （docs/facts/harmony-immersive-constraints.md §1）。**标准档（isModal=false）仍是常驻自绘面板**：
 * 半模态是瞬态浮层，表达不了「常驻侧板」，标准档也不在官方生效位。
 * 对外 props 契约不变（open / isModal / title / sheetWidth / content / onClose），调用方无需改；
 * 模态的遮罩点击与右滑关闭统一经 `onDisappear` 回写 `onClose`。
 *
 * 材质**在生效位自动生效**：组件内固定角色 THICK（与抽屉同档，需遮挡背景），实例由
 * `AppMaterial.resolve()` 决定（总关 → Material.empty、设备不支持 → undefined → 回落 token 外观）；
 * 与风格无关，本目录不许出现风格 id 判断。
 *
 * 官方侧边半模态的固定行为（SheetType 枚举说明，引用见事实页 §6）：全屏高、无 detents / dragBar、
 * 转场不可自定义、只支持右滑关闭、LTR 下从右向左进入（RTL 镜像）；宽度由 SheetOptions.width 给。
 *
 * 宽度依据（官方行为/尺寸规范，**不是** md.sys token，故不进 tokens 表）：
 * M3 side sheets specs 只给 Max-width 400dp、Margins (when detached) 16dp、Start/end padding 24dp，
 * 未给固定宽度（不像 navigation drawer 的 360dp）；且 material-web v0_192 / @material/web@2.5.0
 * **没有 side sheet 组件与 token 文件**（实测该包内 side-sheet 文件 0 个）。
 * 因此三段宽度按行为规范自行定档：默认 320（xxl×10）、下限 240（xxl×7+lg，扣掉 24vp 内边距后
 * 仍容得下 ≥4 个 48vp 触控行）、上限 400（官方 Max-width，硬夹紧）。
 * 入参 sheetWidth=0 取默认；越界夹紧到 [下限, 上限]，不放大到任意像素（H4 的受控例外）。
 *
 * 四态：hidden（open=false）/ 标准常驻（isModal=false，无遮罩、无投影）/ 模态遮罩
 * （isModal=true，系统半模态接管遮罩）/ 模态进入（系统侧边转场，不可自定义）。
 * 圆角：官方 specs 未给 side sheet 圆角（只有 max-width 与内边距），内边取 radius.lg 自行定档。
 * 热区：标准档模态遮罩整块由系统承接点击关闭；内容槽由宿主保证 ≥48vp。无字面色值 / 无裸 opacity / 无裸像素。
 */
import { AppTheme, KitColorScheme } from '../theme/AppTheme';
import { AppMaterial, MaterialRole } from '../theme/AppMaterial';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

/** KitSideSheet 的固定材质角色：侧边半模态是「需遮挡背景的浮层」，取 THICK（与抽屉同档）。 */
const KIT_SIDE_SHEET_MATERIAL_ROLE: MaterialRole = MaterialRole.Thick;

@Component
export struct KitSideSheet {
  /** 受控开合：@Prop 单向（H3 禁组件持状态；关闭只上报 onClose，由调用方回写）。 */
  @Prop open: boolean = false;
  /** true = 模态（系统侧边半模态，覆盖在内容上）；false = 标准（常驻右侧，由宿主放进 Row 布局）。 */
  @Prop isModal: boolean = false;
  /** 面板标题；空串不出标题行（文案由调用方给，H2）。 */
  @Prop title: string = '';
  /** 面板宽度；0 = 默认 320。越界夹紧到 [240, 400]（上限是 M3 官方 Max-width）。 */
  @Prop sheetWidth: number = 0;

  onClose: () => void = () => {};

  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  @Builder
  emptyContent() {
  }

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 下限 240vp = xxl×7 + lg（自行定档：扣 24vp 双侧内边距后仍容得下 ≥4 个 48vp 触控行）。 */
  private panelMinWidth(): number {
    return AppTheme.spacing.xxl * 7 + AppTheme.spacing.lg;
  }

  /** 上限 400vp = xxl×12 + lg（M3 side sheets specs 的官方 Max-width）。 */
  private panelMaxWidth(): number {
    return AppTheme.spacing.xxl * 12 + AppTheme.spacing.lg;
  }

  /** 默认 320vp = xxl×10（自行定档：次要内容常见宽度）。 */
  private panelDefaultWidth(): number {
    return AppTheme.spacing.xxl * 10;
  }

  /** 受控夹紧：0 取默认，越界夹到 [下限, 上限]（H4 的受控例外，不做任意像素）。 */
  private panelWidth(): number {
    const wanted: number = this.sheetWidth > 0 ? this.sheetWidth : this.panelDefaultWidth();
    if (wanted < this.panelMinWidth()) {
      return this.panelMinWidth();
    }
    if (wanted > this.panelMaxWidth()) {
      return this.panelMaxWidth();
    }
    return wanted;
  }

  /**
   * 材质只在这个官方载体上设：bindSheet 属「半模态转场」，是官方全页面生效位。
   * 总关时必须显式传 Material.empty（DEFAULT / ENABLE 下 bindSheet 默认就出材质）；设备不支持返回 undefined。
   */
  private materialOrUndefined() {
    return AppMaterial.resolve(KIT_SIDE_SHEET_MATERIAL_ROLE, false);
  }

  /** 开合过渡（仅标准档用）：250ms（motion.duration.medium1）+ emphasizedDecelerate（进入曲线）。 */
  private panelTransition(): TransitionEffect {
    const param: AnimateParam = {
      duration: AppTheme.motionDuration(AppTheme.motion.duration.medium1),
      curve: AppTheme.easing('emphasizedDecelerate')
    };
    return TransitionEffect.OPACITY.animation(param);
  }

  /** 模态档内容：不加底色 / 描边 / 阴影——材质生效时由系统合成，未生效时由 SheetOptions 回落。 */
  @Builder
  sheetBody() {
    Column({ space: AppTheme.spacing.md }) {
      if (this.title !== '') {
        KitText({
          content: this.title,
          textScale: KitTextScale.TitleMedium,
          tone: KitTextTone.OnSurface
        })
      }
      this.content()
    }
    .width('100%')
    .height('100%')
    .padding({
      left: AppTheme.spacing.xl,
      right: AppTheme.spacing.xl,
      top: AppTheme.spacing.lg,
      bottom: AppTheme.spacing.lg
    })
    .alignItems(HorizontalAlign.Start)
  }

  /** 标准档面板：常驻自绘（半模态表达不了常驻侧板），保留原有底色 / 圆角 / 层级线 / 无投影。 */
  @Builder
  panel() {
    Column({ space: AppTheme.spacing.md }) {
      if (this.title !== '') {
        KitText({
          content: this.title,
          textScale: KitTextScale.TitleMedium,
          tone: KitTextTone.OnSurface
        })
      }
      this.content()
    }
    .width(this.panelWidth())
    .height('100%')
    .padding({
      left: AppTheme.spacing.xl,
      right: AppTheme.spacing.xl,
      top: AppTheme.spacing.lg,
      bottom: AppTheme.spacing.lg
    })
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(this.colors().surfaceContainerLow)
    .borderRadius({
      topLeft: AppTheme.radius.lg,
      bottomLeft: AppTheme.radius.lg,
      topRight: AppTheme.radius.none,
      bottomRight: AppTheme.radius.none
    })
    // 标准档 elevation level0（常驻侧板不投投影，自行定档）。
    // #49：无阴影风格下层级改由 levelN.divider 表达（md3 divider.width=0 不画，视觉不变）。
    .border({
      width: AppTheme.levelDividerWidth(AppTheme.elevation.level0),
      color: AppTheme.dividerColorIn(AppTheme.elevation.level0.divider, this.colors())
    })
    .shadow(AppTheme.levelShadow(AppTheme.elevation.level0))
    .clip(true)
    .transition(this.panelTransition())
  }

  build() {
    if (this.isModal) {
      // 宿主只占 0 尺寸：浮层由系统在页面级渲染，不进布局（#33：叠层节点不进布局）。
      // 侧边半模态固定右侧落位（官方无左右选择）、全屏高、无 detents / dragBar；转场由系统接管。
      Column()
        .width(0)
        .height(0)
        .bindSheet(this.open, this.sheetBody, {
          preferType: SheetType.SIDE,
          width: this.panelWidth(),
          showClose: false,
          // 材质不生效时的回落底色；材质生效后系统会把 backgroundColor 恢复为透明（官方语义）。
          backgroundColor: this.colors().surfaceContainerLow,
          // 内边圆角：右侧贴屏幕边为直角，朝内容一侧取 radius.lg（自行定档）。
          radius: {
            topLeft: AppTheme.radius.lg,
            topRight: AppTheme.radius.none,
            bottomRight: AppTheme.radius.none,
            bottomLeft: AppTheme.radius.lg
          },
          // 模态档 elevation level1：md3 出 level1 投影；无阴影风格 width=0 不画、改由 1vp 分割线表达（#49）。
          borderWidth: AppTheme.levelDividerWidth(AppTheme.elevation.level1),
          borderColor: AppTheme.dividerColorIn(AppTheme.elevation.level1.divider, this.colors()),
          shadow: AppTheme.levelShadow(AppTheme.elevation.level1),
          systemMaterial: this.materialOrUndefined(),
          onDisappear: () => {
            // 点遮罩 / 右滑关闭都要回写调用方，否则 open 与真实可见性会分叉。
            this.onClose();
          }
        })
    } else if (this.open) {
      this.panel()
    }
  }
}
