/**
 * KitSideSheet —— MD3 侧板有机体（side sheet）：标准（常驻右侧，无遮罩）+ 模态（scrim + 从右滑入）。
 *
 * 定位：承载「当前页的次要内容」（设置、详情、播放面板一类），与 KitDrawer 的边界是语义与落位：
 * 抽屉属于顶层导航（宽 360 固定），侧板属于当前页次要内容（宽度可按内容调）。同样**不收业务数据、
 * 不实现路由**，内容槽由宿主注入。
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
 * （scrim=state.scrimSheet）/ 模态滑入（transition：motion.duration.medium1 + motion.easing.emphasizedDecelerate，
 * 进入曲线取 M3 emphasized decelerate；减少动效时 duration 归 0）。
 * 圆角：官方 specs 未给 side sheet 圆角（只有 max-width 与内边距），内边取 radius.lg 自行定档。
 * 热区：模态遮罩整块承接点击关闭；内容槽由宿主保证 ≥48vp。无字面色值 / 无裸 opacity / 无裸像素。
 */
import { AppTheme, Md3ColorScheme } from '../theme/AppTheme';
import { KitText, KitTextScale, KitTextTone } from '../atoms/Text';

@Component
export struct KitSideSheet {
  /** 受控开合：@Prop 单向（H3 禁组件持状态；关闭只上报 onClose，由调用方回写）。 */
  @Prop open: boolean = false;
  /** true = 模态（scrim + 从右滑入）；false = 标准（常驻右侧，由宿主放进 Row 布局）。 */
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

  private colors(): Md3ColorScheme {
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

  /** 开合过渡：250ms（motion.duration.medium1）+ emphasizedDecelerate（进入曲线）。 */
  private panelTransition(): TransitionEffect {
    const param: AnimateParam = {
      duration: AppTheme.motionDuration(AppTheme.motion.duration.medium1),
      curve: AppTheme.easing('emphasizedDecelerate')
    };
    if (this.isModal) {
      return TransitionEffect.OPACITY.animation(param).combine(TransitionEffect.translate({
        x: this.panelWidth()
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
    // 模态档 elevation level1（与抽屉同档）；标准档 level0（常驻侧板不投投影，自行定档）。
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
        Stack({ alignContent: Alignment.End }) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor(this.colors().scrim)
            .opacity(AppTheme.state.scrimSheet)
            .transition(TransitionEffect.OPACITY.animation({
              duration: AppTheme.motionDuration(AppTheme.motion.duration.medium1),
              curve: AppTheme.easing('emphasizedDecelerate')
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
