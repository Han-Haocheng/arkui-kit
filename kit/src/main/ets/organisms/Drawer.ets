/**
 * KitDrawer —— MD3 抽屉有机体（navigation drawer）：标准（常驻侧栏，无遮罩）+ 模态（系统侧边半模态）。
 *
 * 定位：顶层「去哪」的常驻导航容器，只出面板与开合语义，**不收导航项数据、不实现路由**
 * （内容槽由宿主注入，点选/跳转都在宿主侧完成）。与 KitNavigationRail 的边界：Rail 是窄条图标导航
 * （折叠 80vp / 展开 256vp）；Drawer 是 360vp 宽的抽屉面板，多用于宽屏与平板。
 *
 * 载体（#53）：模态档不再自绘 scrim + 滑入，改官方半模态 `bindSheet` + `preferType: SheetType.SIDE`——
 * 自绘面板挂 systemMaterial 官方不生效，只有「半模态转场」是官方全页面生效位
 * （docs/facts/harmony-immersive-constraints.md §1）。**标准档（isModal=false）仍是常驻自绘面板**：
 * 半模态是瞬态浮层，表达不了「常驻侧栏」，标准档也不在官方生效位。
 * 对外 props 契约不变（open / isModal / title / content / onClose），调用方无需改；模态的遮罩点击与
 * 右滑关闭统一经 `onDisappear` 回写 `onClose`。
 *
 * 材质**在生效位自动生效**：组件内固定角色 THICK（需遮挡背景，官方选档建议见事实页 §5），实例由
 * `AppMaterial.resolve()` 决定（总关 → Material.empty、设备不支持 → undefined → 回落 token 外观）；
 * 与风格无关，本目录不许出现风格 id 判断。
 *
 * 官方侧边半模态的固定行为（SheetType 枚举说明，引用见事实页 §6）：全屏高、无 detents / dragBar、
 * 转场不可自定义、只支持右滑关闭、LTR 下从右向左进入（RTL 镜像）——**系统只给右侧落位，没有左右选择**，
 * 所以模态档在 LTR 下贴右侧，而不是 M3 左抽屉的位置。这是载体带来的已知几何差异，机器测不了，只能人测。
 *
 * 计量依据（官方行为/尺寸规范，**不是** md.sys token，故不进 tokens 表）：
 * M3 navigation drawer specs 给 standard/modal 两态，Container width 360dp、Container shape 0,16,16,0dp；
 * material-web v0_192 的 labs/navigationdrawer/internal/_navigation-drawer.scss 同样写
 * container-width: 360px、container-shape: 0 16px 16px 0、transition 0.25s + standard easing。
 * 本件取 360vp（1:1），故**不提供宽度入参**（H4）；圆角外 0 / 内 16 取 radius.lg。
 * 官方只给一个宽度档，因此不做「宽度档位表」——多一档就是没有出处的假档。
 *
 * 四态：hidden（open=false）/ 标准常驻（isModal=false，无遮罩、由宿主放进 Row 布局）/
 * 模态遮罩（isModal=true，系统半模态接管遮罩）/ 模态进入（系统侧边转场，不可自定义。
 * 减少动效由系统「移除动画」开关接管，组件不设时长）。
 * 热区：标准档本件不画可点控件；模态档系统遮罩与右滑承接关闭（≥48vp，spec §4.0 可访问性①）。
 * 无字面色值 / 无裸 opacity / 无裸像素：底色 surfaceContainerLow、圆角与间距全取 token。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { AppMaterial, MaterialRole } from '../theme/AppMaterial';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

/** KitDrawer 的固定材质角色：侧边半模态是「需遮挡背景的浮层」，取 THICK（与 KitBottomSheet 同档）。 */
const KIT_DRAWER_MATERIAL_ROLE: MaterialRole = MaterialRole.Thick;

@Component
export struct KitDrawer {
  /** 受控开合：@Prop 单向（H3 禁组件持状态；关闭只上报 onClose，由调用方回写）。 */
  @Prop open: boolean = false;
  /** true = 模态（系统侧边半模态，覆盖在内容上）；false = 标准（常驻侧栏，由宿主放进 Row 布局）。 */
  @Prop isModal: boolean = false;
  /** 面板标题；空串不出标题行（文案由调用方给，H2）。 */
  @Prop title: string = '';

  onClose: () => void = () => {};

  @BuilderParam content: () => void = this.emptyContent;

  @StorageProp('md3.revision') kitThemeRevision: number = 0;

  @Builder
  emptyContent() {
  }

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  /** 360vp = xxl×11 + sm（M3 官方 container width，由 spacing 组合，不写裸像素）。 */
  private drawerWidth(): number {
    return AppTheme.spacing.xxl * 11 + AppTheme.spacing.sm;
  }

  /**
   * 材质只在这个官方载体上设：bindSheet 属「半模态转场」，是官方全页面生效位。
   * 不 gate 在 allows() 上：总关时必须显式传 Material.empty——DEFAULT / ENABLE 下 bindSheet 默认就出材质，
   * 不设该选项关不掉（#40 的根因）。设备不支持时 resolve 返回 undefined，等价于不设。
   */
  private materialOrUndefined() {
    return AppMaterial.resolve(KIT_DRAWER_MATERIAL_ROLE, false);
  }

  /** 开合过渡（仅标准档用）：官方 0.25s + standard easing → 取最近 token 档 medium1(250ms)。 */
  private panelTransition(): TransitionEffect {
    const param: AnimateParam = {
      duration: AppTheme.motionDuration(AppTheme.motion.duration.medium1),
      curve: AppTheme.easing('standard')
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
      left: AppTheme.spacing.md,
      right: AppTheme.spacing.md,
      top: AppTheme.spacing.lg,
      bottom: AppTheme.spacing.lg
    })
    .alignItems(HorizontalAlign.Start)
  }

  /** 标准档面板：常驻自绘（半模态表达不了常驻侧栏），保留原有底色 / 圆角 / 层级线 / 投影。 */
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
    .width(this.drawerWidth())
    .height('100%')
    .padding({
      left: AppTheme.spacing.md,
      right: AppTheme.spacing.md,
      top: AppTheme.spacing.lg,
      bottom: AppTheme.spacing.lg
    })
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(this.colors().surfaceContainerLow)
    .borderRadius({
      topLeft: AppTheme.radius.none,
      topRight: AppTheme.radius.lg,
      bottomRight: AppTheme.radius.lg,
      bottomLeft: AppTheme.radius.none
    })
    // 标准档 elevation level0（常驻侧栏不投投影）。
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
          width: this.drawerWidth(),
          showClose: false,
          // 材质不生效时的回落底色；材质生效后系统会把 backgroundColor 恢复为透明（官方语义）。
          backgroundColor: this.colors().surfaceContainerLow,
          // 内边圆角：右侧贴屏幕边为直角，朝内容一侧取 radius.lg（M3 Container shape 的镜像）。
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
