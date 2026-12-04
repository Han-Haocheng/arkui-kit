/**
 * KitDrawer —— MD3 抽屉有机体（navigation drawer）：标准（常驻侧栏，无遮罩）+ 模态（scrim + 滑入）。
 *
 * 定位：顶层「去哪」的常驻导航容器，只出面板与开合语义，**不收导航项数据、不实现路由**
 * （内容槽由宿主注入，点选/跳转都在宿主侧完成）。与 KitNavigationRail 的边界：Rail 是窄条图标导航
 * （折叠 80vp / 展开 256vp）；Drawer 是 360vp 宽的抽屉面板，多用于宽屏与平板。
 *
 * 计量依据（官方行为/尺寸规范，**不是** md.sys token，故不进 tokens 表）：
 * M3 navigation drawer specs 给 standard/modal 两态，Container width 360dp、Container shape 0,16,16,0dp；
 * material-web v0_192 的 labs/navigationdrawer/internal/_navigation-drawer.scss 同样写
 * container-width: 360px、container-shape: 0 16px 16px 0、transition 0.25s + standard easing。
 * 本件取 360vp（1:1），故**不提供宽度入参**（H4）；圆角外 0 / 内 16 取 radius.lg。
 * 官方只给一个宽度档，因此不做「宽度档位表」——多一档就是没有出处的假档。
 *
 * 四态：hidden（open=false）/ 标准常驻（isModal=false，无遮罩、由宿主放进 Row 布局）/
 * 模态遮罩（isModal=true，scrim=state.scrimSheet）/ 模态滑入（transition：motion.duration.medium1
 * + motion.easing.standard，官方 0.25s 取最近 token 档；减少动效时 duration 归 0）。
 * 热区：本件不画可点控件；模态遮罩整块 100% 面积承接点击关闭（≥48vp，spec §4.0 可访问性①）。
 * 无字面色值 / 无裸 opacity / 无裸像素：底色 surfaceContainerLow、遮罩 scrim，圆角与间距全取 token。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitDrawer {
  /** 受控开合：@Prop 单向（H3 禁组件持状态；关闭只上报 onClose，由调用方回写）。 */
  @Prop open: boolean = false;
  /** true = 模态（scrim + 滑入，覆盖在内容上）；false = 标准（常驻侧栏，由宿主放进 Row 布局）。 */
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

  /** 开合过渡：官方 0.25s + standard easing → 取最近 token 档 medium1(250ms)。 */
  private panelTransition(): TransitionEffect {
    const param: AnimateParam = {
      duration: AppTheme.motionDuration(AppTheme.motion.duration.medium1),
      curve: AppTheme.easing('standard')
    };
    if (this.isModal) {
      return TransitionEffect.OPACITY.animation(param).combine(TransitionEffect.translate({
        x: -this.drawerWidth()
      }));
    }
    return TransitionEffect.OPACITY.animation(param);
  }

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
    // 模态档 elevation level1（官方 modal-container-elevation = 1）；标准档 level0（无投影）。
    // #49：无阴影风格下层级改由 levelN.divider 表达（md3 divider.width=0 不画，视觉不变）。
    .border({
      width: AppTheme.levelDividerWidth(AppTheme.elevation.level1),
      color: AppTheme.dividerColorIn(AppTheme.elevation.level1.divider, this.colors())
    })
    .shadow(AppTheme.levelShadow(this.isModal ? AppTheme.elevation.level1 : AppTheme.elevation.level0))
    .clip(true)
    .transition(this.panelTransition())
  }

  build() {
    if (this.open) {
      if (this.isModal) {
        Stack({ alignContent: Alignment.Start }) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor(this.colors().scrim)
            .opacity(AppTheme.state.scrimSheet)
            .transition(TransitionEffect.OPACITY.animation({
              duration: AppTheme.motionDuration(AppTheme.motion.duration.medium1),
              curve: AppTheme.easing('standard')
            }))
            .onClick(() => {
              this.onClose();
            })
          this.panel()
        }
        .width('100%')
        .height('100%')
      } else {
        this.panel()
      }
    }
  }
}
