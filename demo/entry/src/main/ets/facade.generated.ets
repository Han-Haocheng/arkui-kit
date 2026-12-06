/**
 * facade.generated.ets —— 风格门面（**勿手改**）。
 *
 * 由 scripts/select-style.mjs --template md3 生成：每个门面 struct 只把中性 props 原样转交给
 * installed 包里的同名组件，不含实现 / 不自绘 / 不写兜底空实现（ADR 0010 §6）。
 * installed：md3（装配面声明在 demo/templates.json，第 17 道判它与依赖集同源）。
 * 为什么门面不放 core：门面要同时引用两包才能 if 分流，放 core 会破坏「只装一个不编入」（ADR 0010 §1）。
 * 本文件只 import installed 里的包：第 17 道 check-contract.mjs 的 C) 段判这条（多引一个包即红）。
 * 试点范围（W2a，5 个）：KitText / KitIcon / KitButton / KitCard / KitTopBar；其余组件仍直接走适配层。
 * 重新生成：node scripts/select-style.mjs --template md3；校验：node scripts/select-style.mjs --check --template md3
 */
import { KitText as Md3KitText, KitIcon as Md3KitIcon, KitButton as Md3KitButton, KitCard as Md3KitCard, KitTopBar as Md3KitTopBar, KitButtonVariant, KitCardVariant, KitTextScale, KitTextTone } from '@arkui-kit/md3';

/**
 * KitText 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3（单装：无 if 分支，直接落到该包实现）
 */
@Component
export struct KitText {
  @Prop content: string = '';
  @Prop textScale: KitTextScale = KitTextScale.BodyMedium;
  @Prop tone: KitTextTone = KitTextTone.OnSurface;
  @Prop horizontalAlign: TextAlign = TextAlign.Start;
  @Prop maxTextLines: number = 0;

  build() {
    Md3KitText({
      content: this.content,
      textScale: this.textScale,
      tone: this.tone,
      horizontalAlign: this.horizontalAlign,
      maxTextLines: this.maxTextLines
    })
  }
}

/**
 * KitIcon 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3（单装：无 if 分支，直接落到该包实现）
 */
@Component
export struct KitIcon {
  @Prop symbol: Resource | undefined = undefined;
  @Prop glyph: string = '';
  @Prop iconSize: number = 0;
  @Prop tone: KitTextTone = KitTextTone.OnSurfaceVariant;

  build() {
    Md3KitIcon({
      symbol: this.symbol,
      glyph: this.glyph,
      iconSize: this.iconSize,
      tone: this.tone
    })
  }
}

/**
 * KitButton 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3（单装：无 if 分支，直接落到该包实现）
 */
@Component
export struct KitButton {
  @Prop label: string = '';
  @Prop variant: KitButtonVariant = KitButtonVariant.Filled;
  @Prop isEnabled: boolean = true;
  @Prop loading: boolean = false;
  @Prop fullWidth: boolean = false;
  onTap: () => void = () => {};

  build() {
    Md3KitButton({
      label: this.label,
      variant: this.variant,
      isEnabled: this.isEnabled,
      loading: this.loading,
      fullWidth: this.fullWidth,
      onTap: this.onTap
    })
  }
}

/**
 * KitCard 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3（单装：无 if 分支，直接落到该包实现）
 */
@Component
export struct KitCard {
  @Prop variant: KitCardVariant = KitCardVariant.Filled;
  @Prop isEnabled: boolean = true;
  @Prop selected: boolean = false;
  @Prop accessibilityLabel: string = '';
  @BuilderParam content: () => void = this.emptyContent;
  onTap: () => void = () => {};

  @Builder
  emptyContent() {
    Column() {
    }
  }

  build() {
    Md3KitCard({
      variant: this.variant,
      isEnabled: this.isEnabled,
      selected: this.selected,
      accessibilityLabel: this.accessibilityLabel,
      content: this.content,
      onTap: this.onTap
    })
  }
}

/**
 * KitTopBar 门面：props 是中性接口（与两包同名 props 同义），build() 只做转交，不含实现。
 * 装配：md3（单装：无 if 分支，直接落到该包实现）
 */
@Component
export struct KitTopBar {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  @Prop backEnabled: boolean = true;
  @Prop elevated: boolean = false;
  @Prop busy: boolean = false;
  @BuilderParam actions: () => void = this.emptyActions;
  onBack: () => void = () => {};

  @Builder
  emptyActions() {
    Column() {
    }
  }

  build() {
    Md3KitTopBar({
      title: this.title,
      showBack: this.showBack,
      backEnabled: this.backEnabled,
      elevated: this.elevated,
      busy: this.busy,
      actions: this.actions,
      onBack: this.onBack
    })
  }
}
