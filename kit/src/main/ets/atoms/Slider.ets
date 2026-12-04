/**
 * KitSlider —— 滑块原子（MD3 Slider，受控）。自绘轨道 + 滑块，不用系统 Slider：
 * 系统 Slider 的轨迹/滑块尺寸与颜色只能按 px 喂，且按键反馈由平台自绘，接不进 state token。
 *
 * 四态：normal / hover / pressed（滑块外圈状态层）/ disabled。
 * MD3 语义：滑块的按压反馈是 handle 外圈状态层（onSurface@state.pressed，直径 48），不是整节点改 opacity。
 * 事件：onChange 拖动中连续上报；onChangeEnd 松手/点击一次上报（持久化只认这个，spec §4.13）。
 * 热区：整条高 48（size.touch.min），轨道视觉高 4，滑块 24。
 * 几何：全部由 spacing 组合（轨道 4 / 滑块 24 / 热区 48），本文件无字面色值、无裸 opacity。
 */
import { AppTheme, KitStateRole, KitColorScheme } from '../theme/AppTheme';

@Component
export struct KitSlider {
  @Prop value: number = 0;
  @Prop min: number = 0;
  @Prop max: number = 100;
  @Prop step: number = 1;
  @Prop disabled: boolean = false;
  onChange: (v: number) => void = () => {};
  onChangeEnd: (v: number) => void = () => {};

  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 拖动中的本地值：受控组件不回写自身 prop，用本地态保证拖动跟手。 */
  @State dragging: boolean = false;
  @State dragValue: number = 0;
  @State hovered: boolean = false;
  /** 轨道实测宽（vp）：由 onAreaChange 写入，用于触摸点 → 值的换算与滑块定位。 */
  @State trackWidth: number = 0;

  private colors(): KitColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private trackHeight(): number {
    return AppTheme.spacing.xs;
  }

  private thumbSize(): number {
    return AppTheme.spacing.xl;
  }

  /** 最小热区 48（size.touch.min），也是滑块按压状态层的直径。 */
  private touchMin(): number {
    return AppTheme.spacing.xxl + AppTheme.spacing.lg;
  }

  /** 轨道垂直居中：(热区 - 轨道) / 2，纯几何折半，不是常量尺寸。 */
  private trackY(): number {
    return (this.touchMin() - this.trackHeight()) / 2;
  }

  private thumbY(): number {
    return (this.touchMin() - this.thumbSize()) / 2;
  }

  private current(): number {
    return this.dragging ? this.dragValue : this.value;
  }

  private ratio(): number {
    const range: number = this.max - this.min;
    if (range <= 0) {
      return 0;
    }
    const r: number = (this.current() - this.min) / range;
    if (r < 0) {
      return 0;
    }
    if (r > 1) {
      return 1;
    }
    return r;
  }

  private fillWidth(): string {
    return (this.ratio() * 100) + '%';
  }

  /** 叠哪一档：拖拽 = pressed，hover = hover（#48 起叠法由 theme 由 theme 分发）。 */
  private layerRole(): KitStateRole {
    return this.dragging ? 'pressed' : 'hover';
  }

  private layerColor(): string {
    return AppTheme.stateLayerColor(this.layerRole(), this.colors().onSurface);
  }

  private layerOpacity(): number {
    if (this.disabled) {
      return 0;
    }
    return this.dragging
      ? AppTheme.stateLayerOpacity('pressed', true)
      : AppTheme.stateLayerOpacity('hover', this.hovered);
  }

  private clampX(x: number, size: number): number {
    const maxX: number = this.trackWidth - size;
    if (maxX <= 0) {
      return 0;
    }
    if (x < 0) {
      return 0;
    }
    return x > maxX ? maxX : x;
  }

  private thumbX(): number {
    return this.clampX(this.ratio() * this.trackWidth - this.thumbSize() / 2, this.thumbSize());
  }

  private ringX(): number {
    return this.clampX(this.ratio() * this.trackWidth - this.touchMin() / 2, this.touchMin());
  }

  /** 触摸点 → 值：先按轨道比例求原值，再按 step 吸附并夹在 [min, max]。 */
  private snap(raw: number): number {
    const range: number = this.max - this.min;
    if (range <= 0) {
      return this.min;
    }
    const step: number = this.step > 0 ? this.step : range;
    const v: number = this.min + Math.round((raw - this.min) / step) * step;
    if (v < this.min) {
      return this.min;
    }
    return v > this.max ? this.max : v;
  }

  private applyTouch(x: number): number {
    const raw: number = this.min + (x / this.trackWidth) * (this.max - this.min);
    return this.snap(raw);
  }

  /** 读屏语义：滑块 + 当前值 + 范围；拖动中用本地值，避免读屏播报滞后。 */
  private a11yText(): string {
    const current: number = this.dragging ? this.dragValue : this.value;
    let text: string = '滑块，当前 ' + String(Math.round(current)) + '，范围 ' + String(this.min) + ' 到 ' + String(this.max);
    if (this.disabled) {
      text = text + '，已禁用';
    }
    return text;
  }

  build() {
    Stack({ alignContent: Alignment.Start }) {
      // 未选轨迹
      Row()
        .width('100%')
        .height(this.trackHeight())
        .backgroundColor(this.colors().surfaceVariant)
        .borderRadius(AppTheme.radius.full)
        .position({ x: 0, y: this.trackY() })
        .hitTestBehavior(HitTestMode.None)

      // 已选轨迹
      Row()
        .width(this.fillWidth())
        .height(this.trackHeight())
        .backgroundColor(this.colors().primary)
        .borderRadius(AppTheme.radius.full)
        .position({ x: 0, y: this.trackY() })
        .hitTestBehavior(HitTestMode.None)

      // 滑块外圈状态层（MD3 handle state layer）
      Circle()
        .width(this.touchMin())
        .height(this.touchMin())
        .fill(this.layerColor())
        .opacity(this.layerOpacity())
        .position({ x: this.ringX(), y: 0 })
        .hitTestBehavior(HitTestMode.None)

      // 滑块
      Circle()
        .width(this.thumbSize())
        .height(this.thumbSize())
        .fill(this.colors().primary)
        .position({ x: this.thumbX(), y: this.thumbY() })
        .hitTestBehavior(HitTestMode.None)
    }
    .width('100%')
    .constraintSize({ minWidth: this.touchMin() })
    .height(this.touchMin())
    .opacity(this.disabled ? AppTheme.state.disabledContent : 1)
    .accessibilityText(this.a11yText())
    .onAreaChange((oldValue: Area, newValue: Area) => {
      this.trackWidth = Number.parseFloat(newValue.width.toString());
    })
    .onHover((isHover: boolean) => {
      if (!this.disabled) {
        this.hovered = isHover;
      }
    })
    .onTouch((event: TouchEvent) => {
      if (this.disabled || this.trackWidth <= 0) {
        return;
      }
      if (event.touches.length === 0) {
        return;
      }
      const x: number = event.touches[0].x;
      if (event.type === TouchType.Down) {
        this.dragging = true;
        this.dragValue = this.applyTouch(x);
        this.onChange(this.dragValue);
      } else if (event.type === TouchType.Move) {
        if (this.dragging) {
          this.dragValue = this.applyTouch(x);
          this.onChange(this.dragValue);
        }
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        if (this.dragging) {
          this.dragging = false;
          this.onChangeEnd(this.dragValue);
        }
      }
    })
  }
}
