/**
 * CarrierTokens.ets —— **生成物，勿手改**。
 *
 * 生成器：scripts/gen-carrier-tokens.mjs（--check 挂在 scripts/build.sh）
 * 真源：shared/theme/carriers.<style>.json（载体选型 + 样式位映射）
 *       + md3 / harmony 的 token 数值 JSON（styleMap 里 <token>.<role> 的解析值）
 *
 * 取值口径：只读常量 + 表查，不写风格分支（ADR 0012 决定 2）。
 * 风格 id 来自 AppStorage('kit.style')，由宿主写入；缺省回落 md3。
 */

/** 一条载体登记：官方件名 + 已解析的样式位（键 = 中性样式位，值 = 官方属性:解析值）。 */
export class KitCarrierRow {
  readonly carrier: string
  readonly style: Map<string, string>

  constructor(carrier: string, style: Map<string, string>) {
    this.carrier = carrier
    this.style = style
  }
}

/** 一套风格的语义色：明暗两组，角色 → 颜色值。 */
export class KitCarrierPalette {
  readonly light: Map<string, string>
  readonly dark: Map<string, string>

  constructor(light: Map<string, string>, dark: Map<string, string>) {
    this.light = light
    this.dark = dark
  }
}

const EMPTY_ROW: KitCarrierRow = new KitCarrierRow('', new Map<string, string>())

const KIT_TYPE_MD3: Map<string, number> = new Map<string, number>()
KIT_TYPE_MD3.set('displayLarge', 57)
KIT_TYPE_MD3.set('displayMedium', 45)
KIT_TYPE_MD3.set('displaySmall', 36)
KIT_TYPE_MD3.set('headlineLarge', 32)
KIT_TYPE_MD3.set('headlineMedium', 28)
KIT_TYPE_MD3.set('headlineSmall', 24)
KIT_TYPE_MD3.set('titleLarge', 22)
KIT_TYPE_MD3.set('titleMedium', 16)
KIT_TYPE_MD3.set('titleSmall', 14)
KIT_TYPE_MD3.set('bodyLarge', 16)
KIT_TYPE_MD3.set('bodyMedium', 14)
KIT_TYPE_MD3.set('bodySmall', 12)
KIT_TYPE_MD3.set('labelLarge', 14)
KIT_TYPE_MD3.set('labelMedium', 12)
KIT_TYPE_MD3.set('labelSmall', 11)
const KIT_RADIUS_MD3: Map<string, number> = new Map<string, number>()
KIT_RADIUS_MD3.set('none', 0)
KIT_RADIUS_MD3.set('xs', 4)
KIT_RADIUS_MD3.set('sm', 8)
KIT_RADIUS_MD3.set('md', 12)
KIT_RADIUS_MD3.set('lg', 16)
KIT_RADIUS_MD3.set('xl', 28)
KIT_RADIUS_MD3.set('full', 9999)
const KIT_SPACING_MD3: Map<string, number> = new Map<string, number>()
KIT_SPACING_MD3.set('xs', 4)
KIT_SPACING_MD3.set('sm', 8)
KIT_SPACING_MD3.set('md', 12)
KIT_SPACING_MD3.set('lg', 16)
KIT_SPACING_MD3.set('xl', 24)
KIT_SPACING_MD3.set('xxl', 32)

const KIT_TYPE_HARMONY: Map<string, number> = new Map<string, number>()
KIT_TYPE_HARMONY.set('displayLarge', 56)
KIT_TYPE_HARMONY.set('displayMedium', 48)
KIT_TYPE_HARMONY.set('displaySmall', 38)
KIT_TYPE_HARMONY.set('headlineLarge', 30)
KIT_TYPE_HARMONY.set('headlineMedium', 24)
KIT_TYPE_HARMONY.set('headlineSmall', 20)
KIT_TYPE_HARMONY.set('titleLarge', 18)
KIT_TYPE_HARMONY.set('titleMedium', 16)
KIT_TYPE_HARMONY.set('titleSmall', 14)
KIT_TYPE_HARMONY.set('bodyLarge', 16)
KIT_TYPE_HARMONY.set('bodyMedium', 14)
KIT_TYPE_HARMONY.set('bodySmall', 12)
KIT_TYPE_HARMONY.set('labelLarge', 12)
KIT_TYPE_HARMONY.set('labelMedium', 10)
KIT_TYPE_HARMONY.set('labelSmall', 10)
const KIT_RADIUS_HARMONY: Map<string, number> = new Map<string, number>()
KIT_RADIUS_HARMONY.set('none', 0)
KIT_RADIUS_HARMONY.set('xs', 4)
KIT_RADIUS_HARMONY.set('sm', 8)
KIT_RADIUS_HARMONY.set('md', 16)
KIT_RADIUS_HARMONY.set('lg', 20)
KIT_RADIUS_HARMONY.set('xl', 32)
KIT_RADIUS_HARMONY.set('full', 9999)
const KIT_SPACING_HARMONY: Map<string, number> = new Map<string, number>()
KIT_SPACING_HARMONY.set('xs', 4)
KIT_SPACING_HARMONY.set('sm', 8)
KIT_SPACING_HARMONY.set('md', 12)
KIT_SPACING_HARMONY.set('lg', 16)
KIT_SPACING_HARMONY.set('xl', 24)
KIT_SPACING_HARMONY.set('xxl', 32)
function md3Rows(): Map<string, KitCarrierRow> {
  const rows: Map<string, KitCarrierRow> = new Map<string, KitCarrierRow>()
  const r0Map: Map<string, string> = new Map<string, string>()
  r0Map.set('container', 'backgroundColor:#B3261E')
  r0Map.set('label', 'fontColor:#FFFFFF')
  r0Map.set('shape', 'borderRadius:9999')
  const r0: KitCarrierRow = new KitCarrierRow('Badge', r0Map)
  rows.set('KitBadge', r0)
  const r1Map: Map<string, string> = new Map<string, string>()
  r1Map.set('container', 'backgroundColor:#000000')
  r1Map.set('dragBar', 'backgroundColor:#49454F')
  const r1: KitCarrierRow = new KitCarrierRow('bindSheet', r1Map)
  rows.set('KitBottomSheet', r1)
  const r2Map: Map<string, string> = new Map<string, string>()
  r2Map.set('container', 'backgroundColor:#6750A4')
  r2Map.set('label', 'fontColor:#FFFFFF')
  r2Map.set('shape', 'borderRadius:9999')
  r2Map.set('stateEffect', 'stateEffect:true')
  const r2: KitCarrierRow = new KitCarrierRow('Button', r2Map)
  rows.set('KitButton', r2)
  const r3Map: Map<string, string> = new Map<string, string>()
  const r3: KitCarrierRow = new KitCarrierRow('', r3Map)
  rows.set('KitCard', r3)
  const r4Map: Map<string, string> = new Map<string, string>()
  const r4: KitCarrierRow = new KitCarrierRow('', r4Map)
  rows.set('KitCardHeader', r4)
  const r5Map: Map<string, string> = new Map<string, string>()
  r5Map.set('box', 'selectedColor:#6750A4')
  r5Map.set('shape', 'shape:Rounded')
  r5Map.set('hotArea', 'width:48,height:48')
  const r5: KitCarrierRow = new KitCarrierRow('Checkbox', r5Map)
  rows.set('KitCheckbox', r5)
  const r6Map: Map<string, string> = new Map<string, string>()
  r6Map.set('container', 'backgroundColor:#000000')
  r6Map.set('label', 'fontColor:#1D1B20')
  const r6: KitCarrierRow = new KitCarrierRow('Toggle', r6Map)
  rows.set('KitChip', r6)
  const r7Map: Map<string, string> = new Map<string, string>()
  r7Map.set('container', 'backgroundColor:#000000')
  r7Map.set('title', 'fontColor:#1D1B20')
  const r7: KitCarrierRow = new KitCarrierRow('CustomDialog', r7Map)
  rows.set('KitDialog', r7)
  const r8Map: Map<string, string> = new Map<string, string>()
  r8Map.set('color', 'color:#CAC4D0')
  r8Map.set('thickness', 'strokeWidth:1vp')
  const r8: KitCarrierRow = new KitCarrierRow('Divider', r8Map)
  rows.set('KitDivider', r8)
  const r9Map: Map<string, string> = new Map<string, string>()
  r9Map.set('container', 'backgroundColor:#000000')
  r9Map.set('dragBar', 'backgroundColor:#49454F')
  const r9: KitCarrierRow = new KitCarrierRow('bindSheet', r9Map)
  rows.set('KitDrawer', r9)
  const r10Map: Map<string, string> = new Map<string, string>()
  r10Map.set('input', 'backgroundColor:#000000')
  r10Map.set('text', 'fontColor:#1D1B20')
  r10Map.set('shape', 'borderRadius:12')
  const r10: KitCarrierRow = new KitCarrierRow('TextInput', r10Map)
  rows.set('KitFormField', r10)
  const r11Map: Map<string, string> = new Map<string, string>()
  r11Map.set('color', 'fontColor:#49454F')
  r11Map.set('size', 'fontSize:28')
  const r11: KitCarrierRow = new KitCarrierRow('SymbolGlyph', r11Map)
  rows.set('KitIcon', r11)
  const r12Map: Map<string, string> = new Map<string, string>()
  r12Map.set('container', 'backgroundColor:#FEF7FF')
  r12Map.set('title', 'fontColor:#1D1B20')
  const r12: KitCarrierRow = new KitCarrierRow('ComposeListItem', r12Map)
  rows.set('KitListItem', r12)
  const r13Map: Map<string, string> = new Map<string, string>()
  r13Map.set('container', 'backgroundColor:#000000')
  r13Map.set('label', 'fontColor:#1D1B20')
  const r13: KitCarrierRow = new KitCarrierRow('bindMenu', r13Map)
  rows.set('KitMenu', r13)
  const r14Map: Map<string, string> = new Map<string, string>()
  r14Map.set('bar', 'barPosition:End')
  r14Map.set('label', 'fontColor:#49454F')
  const r14: KitCarrierRow = new KitCarrierRow('Tabs', r14Map)
  rows.set('KitNavigationBar', r14)
  const r15Map: Map<string, string> = new Map<string, string>()
  r15Map.set('rail', 'vertical:true')
  r15Map.set('label', 'fontColor:#49454F')
  const r15: KitCarrierRow = new KitCarrierRow('Tabs', r15Map)
  rows.set('KitNavigationRail', r15)
  const r16Map: Map<string, string> = new Map<string, string>()
  r16Map.set('track', 'backgroundColor:#E7E0EC')
  r16Map.set('value', 'color:#6750A4')
  r16Map.set('waveEnabled', 'true')
  const r16: KitCarrierRow = new KitCarrierRow('Progress', r16Map)
  rows.set('KitProgress', r16)
  const r17Map: Map<string, string> = new Map<string, string>()
  r17Map.set('dot', 'radioStyle:#6750A4')
  r17Map.set('hotArea', 'width:48,height:48')
  const r17: KitCarrierRow = new KitCarrierRow('Radio', r17Map)
  rows.set('KitRadio', r17)
  const r18Map: Map<string, string> = new Map<string, string>()
  r18Map.set('input', 'backgroundColor:#000000')
  r18Map.set('placeholder', 'fontColor:#49454F')
  const r18: KitCarrierRow = new KitCarrierRow('Search', r18Map)
  rows.set('KitSearchField', r18)
  const r19Map: Map<string, string> = new Map<string, string>()
  r19Map.set('container', 'backgroundColor:#FEF7FF')
  r19Map.set('header', 'fontColor:#49454F')
  const r19: KitCarrierRow = new KitCarrierRow('List', r19Map)
  rows.set('KitSectionList', r19)
  const r20Map: Map<string, string> = new Map<string, string>()
  r20Map.set('container', 'backgroundColor:#E8DEF8')
  r20Map.set('label', 'fontColor:#1D192B')
  const r20: KitCarrierRow = new KitCarrierRow('CapsuleSegmentButtonV2', r20Map)
  rows.set('KitSegmentedControl', r20)
  const r21Map: Map<string, string> = new Map<string, string>()
  r21Map.set('container', 'backgroundColor:#000000')
  r21Map.set('dragBar', 'backgroundColor:#49454F')
  const r21: KitCarrierRow = new KitCarrierRow('bindSheet', r21Map)
  rows.set('KitSideSheet', r21)
  const r22Map: Map<string, string> = new Map<string, string>()
  const r22: KitCarrierRow = new KitCarrierRow('', r22Map)
  rows.set('KitSkeletonBar', r22)
  const r23Map: Map<string, string> = new Map<string, string>()
  r23Map.set('track', 'selectedColor:#6750A4')
  r23Map.set('thickness', 'trackThickness:4vp')
  r23Map.set('thumb', 'blockStyle:Round')
  const r23: KitCarrierRow = new KitCarrierRow('Slider', r23Map)
  rows.set('KitSlider', r23)
  const r24Map: Map<string, string> = new Map<string, string>()
  const r24: KitCarrierRow = new KitCarrierRow('', r24Map)
  rows.set('KitSnackbar', r24)
  const r25Map: Map<string, string> = new Map<string, string>()
  r25Map.set('color', 'color:#6750A4')
  r25Map.set('size', 'width:16')
  const r25: KitCarrierRow = new KitCarrierRow('LoadingProgress', r25Map)
  rows.set('KitSpinner', r25)
  const r26Map: Map<string, string> = new Map<string, string>()
  r26Map.set('track', 'selectedColor:#6750A4')
  r26Map.set('thumb', 'switchPointColor:#FFFFFF')
  r26Map.set('size', 'width:48,height:28')
  const r26: KitCarrierRow = new KitCarrierRow('Toggle', r26Map)
  rows.set('KitSwitch', r26)
  const r27Map: Map<string, string> = new Map<string, string>()
  r27Map.set('bar', 'barMode:Fixed')
  r27Map.set('label', 'fontColor:#49454F')
  const r27: KitCarrierRow = new KitCarrierRow('Tabs', r27Map)
  rows.set('KitTabs', r27)
  const r28Map: Map<string, string> = new Map<string, string>()
  r28Map.set('color', 'fontColor:#1D1B20')
  r28Map.set('type', 'fontSize:14')
  const r28: KitCarrierRow = new KitCarrierRow('Text', r28Map)
  rows.set('KitText', r28)
  const r29Map: Map<string, string> = new Map<string, string>()
  r29Map.set('container', 'backgroundColor:#000000')
  r29Map.set('label', 'fontColor:#1D1B20')
  const r29: KitCarrierRow = new KitCarrierRow('bindTips', r29Map)
  rows.set('KitTooltip', r29)
  const r30Map: Map<string, string> = new Map<string, string>()
  r30Map.set('container', 'backgroundColor:#FEF7FF')
  r30Map.set('title', 'fontColor:#1D1B20')
  const r30: KitCarrierRow = new KitCarrierRow('ComposeTitleBar', r30Map)
  rows.set('KitTopBar', r30)
  return rows
}
function md3Palette(): KitCarrierPalette {
  const light: Map<string, string> = new Map<string, string>()
  light.set('primary', '#6750A4')
  light.set('onPrimary', '#FFFFFF')
  light.set('primaryContainer', '#EADDFF')
  light.set('onPrimaryContainer', '#21005D')
  light.set('secondaryContainer', '#E8DEF8')
  light.set('onSecondaryContainer', '#1D192B')
  light.set('surface', '#FEF7FF')
  light.set('onSurface', '#1D1B20')
  light.set('surfaceVariant', '#E7E0EC')
  light.set('onSurfaceVariant', '#49454F')
  light.set('outline', '#79747E')
  light.set('outlineVariant', '#CAC4D0')
  light.set('error', '#B3261E')
  light.set('onError', '#FFFFFF')
  light.set('inverseSurface', '#322F35')
  light.set('onInverseSurface', '#000000')
  light.set('background', '#FEF7FF')
  light.set('onBackground', '#1D1B20')
  const dark: Map<string, string> = new Map<string, string>()
    dark.set('primary', '#D0BCFF')
    dark.set('onPrimary', '#381E72')
    dark.set('primaryContainer', '#4F378B')
    dark.set('onPrimaryContainer', '#EADDFF')
    dark.set('secondaryContainer', '#4A4458')
    dark.set('onSecondaryContainer', '#E8DEF8')
    dark.set('surface', '#141218')
    dark.set('onSurface', '#E6E0E9')
    dark.set('surfaceVariant', '#49454F')
    dark.set('onSurfaceVariant', '#CAC4D0')
    dark.set('outline', '#938F99')
    dark.set('outlineVariant', '#49454F')
    dark.set('error', '#F2B8B5')
    dark.set('onError', '#601410')
    dark.set('inverseSurface', '#E6E0E9')
    dark.set('onInverseSurface', '#000000')
    dark.set('background', '#141218')
    dark.set('onBackground', '#E6E0E9')
  return new KitCarrierPalette(light, dark)
}

function harmonyRows(): Map<string, KitCarrierRow> {
  const rows: Map<string, KitCarrierRow> = new Map<string, KitCarrierRow>()
  const r0Map: Map<string, string> = new Map<string, string>()
  r0Map.set('container', 'backgroundColor:#E84026')
  r0Map.set('label', 'fontColor:#FFFFFF')
  r0Map.set('shape', 'borderRadius:9999')
  const r0: KitCarrierRow = new KitCarrierRow('Badge', r0Map)
  rows.set('KitBadge', r0)
  const r1Map: Map<string, string> = new Map<string, string>()
  r1Map.set('container', 'backgroundColor:#000000')
  r1Map.set('dragBar', 'backgroundColor:#99000000')
  const r1: KitCarrierRow = new KitCarrierRow('bindSheet', r1Map)
  rows.set('KitBottomSheet', r1)
  const r2Map: Map<string, string> = new Map<string, string>()
  r2Map.set('container', 'backgroundColor:#0A59F7')
  r2Map.set('label', 'fontColor:#FFFFFF')
  r2Map.set('shape', 'borderRadius:9999')
  r2Map.set('stateEffect', 'stateEffect:true')
  const r2: KitCarrierRow = new KitCarrierRow('Button', r2Map)
  rows.set('KitButton', r2)
  const r3Map: Map<string, string> = new Map<string, string>()
  const r3: KitCarrierRow = new KitCarrierRow('', r3Map)
  rows.set('KitCard', r3)
  const r4Map: Map<string, string> = new Map<string, string>()
  const r4: KitCarrierRow = new KitCarrierRow('', r4Map)
  rows.set('KitCardHeader', r4)
  const r5Map: Map<string, string> = new Map<string, string>()
  r5Map.set('box', 'selectedColor:#0A59F7')
  r5Map.set('shape', 'shape:Rounded')
  r5Map.set('hotArea', 'width:48,height:48')
  const r5: KitCarrierRow = new KitCarrierRow('Checkbox', r5Map)
  rows.set('KitCheckbox', r5)
  const r6Map: Map<string, string> = new Map<string, string>()
  r6Map.set('container', 'backgroundColor:#000000')
  r6Map.set('label', 'fontColor:#E5000000')
  const r6: KitCarrierRow = new KitCarrierRow('Toggle', r6Map)
  rows.set('KitChip', r6)
  const r7Map: Map<string, string> = new Map<string, string>()
  r7Map.set('container', 'backgroundColor:#000000')
  r7Map.set('title', 'fontColor:#E5000000')
  const r7: KitCarrierRow = new KitCarrierRow('CustomDialog', r7Map)
  rows.set('KitDialog', r7)
  const r8Map: Map<string, string> = new Map<string, string>()
  r8Map.set('color', 'color:#33000000')
  r8Map.set('thickness', 'strokeWidth:1vp')
  const r8: KitCarrierRow = new KitCarrierRow('Divider', r8Map)
  rows.set('KitDivider', r8)
  const r9Map: Map<string, string> = new Map<string, string>()
  r9Map.set('container', 'backgroundColor:#000000')
  const r9: KitCarrierRow = new KitCarrierRow('bindSheet', r9Map)
  rows.set('KitDrawer', r9)
  const r10Map: Map<string, string> = new Map<string, string>()
  r10Map.set('input', 'backgroundColor:#000000')
  r10Map.set('text', 'fontColor:#E5000000')
  r10Map.set('shape', 'borderRadius:16')
  const r10: KitCarrierRow = new KitCarrierRow('TextInput', r10Map)
  rows.set('KitFormField', r10)
  const r11Map: Map<string, string> = new Map<string, string>()
  r11Map.set('color', 'fontColor:#99000000')
  r11Map.set('size', 'fontSize:32')
  const r11: KitCarrierRow = new KitCarrierRow('SymbolGlyph', r11Map)
  rows.set('KitIcon', r11)
  const r12Map: Map<string, string> = new Map<string, string>()
  r12Map.set('container', 'backgroundColor:#FFFFFF')
  r12Map.set('title', 'fontColor:#E5000000')
  const r12: KitCarrierRow = new KitCarrierRow('ComposeListItem', r12Map)
  rows.set('KitListItem', r12)
  const r13Map: Map<string, string> = new Map<string, string>()
  r13Map.set('container', 'backgroundColor:#000000')
  r13Map.set('label', 'fontColor:#E5000000')
  const r13: KitCarrierRow = new KitCarrierRow('bindMenu', r13Map)
  rows.set('KitMenu', r13)
  const r14Map: Map<string, string> = new Map<string, string>()
  r14Map.set('bar', 'barPosition:End')
  r14Map.set('label', 'fontColor:#99000000')
  const r14: KitCarrierRow = new KitCarrierRow('Tabs', r14Map)
  rows.set('KitNavigationBar', r14)
  const r15Map: Map<string, string> = new Map<string, string>()
  r15Map.set('rail', 'alignment:Start')
  r15Map.set('label', 'fontColor:#99000000')
  const r15: KitCarrierRow = new KitCarrierRow('Tabs', r15Map)
  rows.set('KitNavigationRail', r15)
  const r16Map: Map<string, string> = new Map<string, string>()
  r16Map.set('track', 'backgroundColor:#E5E5EA')
  r16Map.set('value', 'color:#0A59F7')
  r16Map.set('waveEnabled', 'false')
  const r16: KitCarrierRow = new KitCarrierRow('Progress', r16Map)
  rows.set('KitProgress', r16)
  const r17Map: Map<string, string> = new Map<string, string>()
  r17Map.set('dot', 'radioStyle:#0A59F7')
  r17Map.set('hotArea', 'width:48,height:48')
  const r17: KitCarrierRow = new KitCarrierRow('Radio', r17Map)
  rows.set('KitRadio', r17)
  const r18Map: Map<string, string> = new Map<string, string>()
  r18Map.set('input', 'backgroundColor:#000000')
  r18Map.set('placeholder', 'fontColor:#99000000')
  const r18: KitCarrierRow = new KitCarrierRow('Search', r18Map)
  rows.set('KitSearchField', r18)
  const r19Map: Map<string, string> = new Map<string, string>()
  r19Map.set('container', 'backgroundColor:#FFFFFF')
  r19Map.set('header', 'fontColor:#99000000')
  const r19: KitCarrierRow = new KitCarrierRow('List', r19Map)
  rows.set('KitSectionList', r19)
  const r20Map: Map<string, string> = new Map<string, string>()
  r20Map.set('container', 'backgroundColor:#DEE1F9')
  r20Map.set('label', 'fontColor:#161B2C')
  const r20: KitCarrierRow = new KitCarrierRow('CapsuleSegmentButtonV2', r20Map)
  rows.set('KitSegmentedControl', r20)
  const r21Map: Map<string, string> = new Map<string, string>()
  r21Map.set('container', 'backgroundColor:#000000')
  const r21: KitCarrierRow = new KitCarrierRow('bindSheet', r21Map)
  rows.set('KitSideSheet', r21)
  const r22Map: Map<string, string> = new Map<string, string>()
  const r22: KitCarrierRow = new KitCarrierRow('', r22Map)
  rows.set('KitSkeletonBar', r22)
  const r23Map: Map<string, string> = new Map<string, string>()
  r23Map.set('track', 'selectedColor:#0A59F7')
  r23Map.set('thickness', 'trackThickness:4vp')
  r23Map.set('thumb', 'blockStyle:Round')
  const r23: KitCarrierRow = new KitCarrierRow('Slider', r23Map)
  rows.set('KitSlider', r23)
  const r24Map: Map<string, string> = new Map<string, string>()
  const r24: KitCarrierRow = new KitCarrierRow('', r24Map)
  rows.set('KitSnackbar', r24)
  const r25Map: Map<string, string> = new Map<string, string>()
  r25Map.set('color', 'color:#0A59F7')
  r25Map.set('size', 'width:20')
  const r25: KitCarrierRow = new KitCarrierRow('LoadingProgress', r25Map)
  rows.set('KitSpinner', r25)
  const r26Map: Map<string, string> = new Map<string, string>()
  r26Map.set('track', 'selectedColor:#0A59F7')
  r26Map.set('thumb', 'switchPointColor:#FFFFFF')
  r26Map.set('size', 'width:48,height:28')
  const r26: KitCarrierRow = new KitCarrierRow('Toggle', r26Map)
  rows.set('KitSwitch', r26)
  const r27Map: Map<string, string> = new Map<string, string>()
  r27Map.set('bar', 'barMode:Fixed')
  r27Map.set('label', 'fontColor:#99000000')
  const r27: KitCarrierRow = new KitCarrierRow('Tabs', r27Map)
  rows.set('KitTabs', r27)
  const r28Map: Map<string, string> = new Map<string, string>()
  r28Map.set('color', 'fontColor:#E5000000')
  r28Map.set('type', 'fontSize:14')
  const r28: KitCarrierRow = new KitCarrierRow('Text', r28Map)
  rows.set('KitText', r28)
  const r29Map: Map<string, string> = new Map<string, string>()
  r29Map.set('container', 'backgroundColor:#000000')
  r29Map.set('label', 'fontColor:#E5000000')
  const r29: KitCarrierRow = new KitCarrierRow('bindTips', r29Map)
  rows.set('KitTooltip', r29)
  const r30Map: Map<string, string> = new Map<string, string>()
  r30Map.set('container', 'backgroundColor:#FFFFFF')
  r30Map.set('title', 'fontColor:#E5000000')
  const r30: KitCarrierRow = new KitCarrierRow('ComposeTitleBar', r30Map)
  rows.set('KitTopBar', r30)
  return rows
}
function harmonyPalette(): KitCarrierPalette {
  const light: Map<string, string> = new Map<string, string>()
  light.set('primary', '#0A59F7')
  light.set('onPrimary', '#FFFFFF')
  light.set('primaryContainer', '#DCE1FF')
  light.set('onPrimaryContainer', '#00164E')
  light.set('secondaryContainer', '#DEE1F9')
  light.set('onSecondaryContainer', '#161B2C')
  light.set('surface', '#FFFFFF')
  light.set('onSurface', '#E5000000')
  light.set('surfaceVariant', '#E5E5EA')
  light.set('onSurfaceVariant', '#99000000')
  light.set('outline', '#66000000')
  light.set('outlineVariant', '#33000000')
  light.set('error', '#E84026')
  light.set('onError', '#FFFFFF')
  light.set('inverseSurface', '#2F3036')
  light.set('onInverseSurface', '#000000')
  light.set('background', '#FFFFFF')
  light.set('onBackground', '#E5000000')
  const dark: Map<string, string> = new Map<string, string>()
    dark.set('primary', '#317AF7')
    dark.set('onPrimary', '#FFFFFF')
    dark.set('primaryContainer', '#17448F')
    dark.set('onPrimaryContainer', '#D9E2FF')
    dark.set('secondaryContainer', '#404659')
    dark.set('onSecondaryContainer', '#DBE2F9')
    dark.set('surface', '#000000')
    dark.set('onSurface', '#E5FFFFFF')
    dark.set('surfaceVariant', '#202224')
    dark.set('onSurfaceVariant', '#99FFFFFF')
    dark.set('outline', '#66FFFFFF')
    dark.set('outlineVariant', '#33FFFFFF')
    dark.set('error', '#D94838')
    dark.set('onError', '#FFFFFF')
    dark.set('inverseSurface', '#E2E2E9')
    dark.set('onInverseSurface', '#000000')
    dark.set('background', '#000000')
    dark.set('onBackground', '#E5FFFFFF')
  return new KitCarrierPalette(light, dark)
}

function buildRows(): Map<string, Map<string, KitCarrierRow>> {
  const all: Map<string, Map<string, KitCarrierRow>> = new Map<string, Map<string, KitCarrierRow>>()
  all.set('md3', md3Rows())
  all.set('harmony', harmonyRows())
  return all
}

function buildPalettes(): Map<string, KitCarrierPalette> {
  const all: Map<string, KitCarrierPalette> = new Map<string, KitCarrierPalette>()
  all.set('md3', md3Palette())
  all.set('harmony', harmonyPalette())
  return all
}

const ROWS_ALL: Map<string, Map<string, KitCarrierRow>> = buildRows()
const PALETTES_ALL: Map<string, KitCarrierPalette> = buildPalettes()

const TYPE_ALL: Map<string, Map<string, number>> = new Map<string, Map<string, number>>()
TYPE_ALL.set('md3', KIT_TYPE_MD3)
TYPE_ALL.set('harmony', KIT_TYPE_HARMONY)

const RADIUS_ALL: Map<string, Map<string, number>> = new Map<string, Map<string, number>>()
RADIUS_ALL.set('md3', KIT_RADIUS_MD3)
RADIUS_ALL.set('harmony', KIT_RADIUS_HARMONY)

const SPACING_ALL: Map<string, Map<string, number>> = new Map<string, Map<string, number>>()
SPACING_ALL.set('md3', KIT_SPACING_MD3)
SPACING_ALL.set('harmony', KIT_SPACING_HARMONY)

/** 取字号（typography 的 size，单位 vp）。 */
export function kitCarrierTypeSize(style: string, scale: string, fallback: number): number {
  const m: Map<string, number> | undefined = TYPE_ALL.get(style)
  if (m === undefined) {
    return fallback
  }
  const hit: number | undefined = m.get(scale)
  return hit === undefined ? fallback : hit
}

/** 取圆角（radius 的数值，单位 vp）。 */
export function kitCarrierRadius(style: string, shape: string, fallback: number): number {
  const m: Map<string, number> | undefined = RADIUS_ALL.get(style)
  if (m === undefined) {
    return fallback
  }
  const hit: number | undefined = m.get(shape)
  return hit === undefined ? fallback : hit
}

/** 取间距（spacing 的数值，单位 vp）。 */
export function kitCarrierSpacing(style: string, step: string, fallback: number): number {
  const m: Map<string, number> | undefined = SPACING_ALL.get(style)
  if (m === undefined) {
    return fallback
  }
  const hit: number | undefined = m.get(step)
  return hit === undefined ? fallback : hit
}

/** 取某风格下某组件的载体登记；未登记回落空行（调用方负责兜底）。 */
export function kitCarrierRow(component: string, style: string): KitCarrierRow {
  const rows: Map<string, KitCarrierRow> | undefined = ROWS_ALL.get(style)
  if (rows === undefined) {
    return EMPTY_ROW
  }
  const row: KitCarrierRow | undefined = rows.get(component)
  return row === undefined ? EMPTY_ROW : row
}

/** 取某风格下某组件的某个样式位（未登记时用调用方给的兜底色）。 */
export function kitCarrierStyle(component: string, style: string, key: string, fallback: string): string {
  const row: KitCarrierRow = kitCarrierRow(component, style)
  const hit: string | undefined = row.style.get(key)
  return hit === undefined ? fallback : hit
}

/** 取某风格某明暗的语义色（未登记时用调用方给的兜底色）。 */
export function kitCarrierColor(style: string, dark: boolean, role: string, fallback: string): string {
  const pal: KitCarrierPalette | undefined = PALETTES_ALL.get(style)
  if (pal === undefined) {
    return fallback
  }
  const group: Map<string, string> = dark ? pal.dark : pal.light
  const hit: string | undefined = group.get(role)
  return hit === undefined ? fallback : hit
}

/** E1 阴影档位（Md3）。 */
export class KitElevationMd3 {
  level: string = ''
  radius: number = 0
  offsetY: number = 0
  opacity: number = 0
  color: string = '#00000000'
  dividerWidth: number = 0
  dividerColor: string = 'outlineVariant'
  constructor(level: string, radius: number, offsetY: number, opacity: number, color: string, dividerWidth: number, dividerColor: string) {
    this.level = level
    this.radius = radius
    this.offsetY = offsetY
    this.opacity = opacity
    this.color = color
    this.dividerWidth = dividerWidth
    this.dividerColor = dividerColor
  }
}
function elevationsMd3(): Map<string, KitElevationMd3> {
  const m: Map<string, KitElevationMd3> = new Map<string, KitElevationMd3>()
  m.set('level0', new KitElevationMd3('level0', 0, 0, 0, '#00000000', 0, 'outlineVariant'))
  m.set('level1', new KitElevationMd3('level1', 2, 1, 0.3, '#4D000000', 0, 'outlineVariant'))
  m.set('level2', new KitElevationMd3('level2', 2, 1, 0.3, '#4D000000', 0, 'outlineVariant'))
  m.set('level3', new KitElevationMd3('level3', 3, 1, 0.3, '#4D000000', 0, 'outlineVariant'))
  m.set('level4', new KitElevationMd3('level4', 3, 2, 0.3, '#4D000000', 0, 'outlineVariant'))
  m.set('level5', new KitElevationMd3('level5', 4, 4, 0.3, '#4D000000', 0, 'outlineVariant'))
  return m
}
/** E1 阴影档位（Harmony）。 */
export class KitElevationHarmony {
  level: string = ''
  radius: number = 0
  offsetY: number = 0
  opacity: number = 0
  color: string = '#00000000'
  dividerWidth: number = 0
  dividerColor: string = 'outlineVariant'
  constructor(level: string, radius: number, offsetY: number, opacity: number, color: string, dividerWidth: number, dividerColor: string) {
    this.level = level
    this.radius = radius
    this.offsetY = offsetY
    this.opacity = opacity
    this.color = color
    this.dividerWidth = dividerWidth
    this.dividerColor = dividerColor
  }
}
function elevationsHarmony(): Map<string, KitElevationHarmony> {
  const m: Map<string, KitElevationHarmony> = new Map<string, KitElevationHarmony>()
  m.set('level0', new KitElevationHarmony('level0', 0, 0, 0, '#00000000', 1, 'outlineVariant'))
  m.set('level1', new KitElevationHarmony('level1', 0, 0, 0, '#00000000', 1, 'outlineVariant'))
  m.set('level2', new KitElevationHarmony('level2', 0, 0, 0, '#00000000', 1, 'outlineVariant'))
  m.set('level3', new KitElevationHarmony('level3', 0, 0, 0, '#00000000', 1, 'outlineVariant'))
  m.set('level4', new KitElevationHarmony('level4', 0, 0, 0, '#00000000', 1, 'outlineVariant'))
  m.set('level5', new KitElevationHarmony('level5', 0, 0, 0, '#00000000', 1, 'outlineVariant'))
  return m
}
/** E2 动效时长（Md3）。 */
function durationsMd3(): Map<string, number> {
  const m: Map<string, number> = new Map<string, number>()
  m.set('extraLong1', 700)
  m.set('extraLong2', 800)
  m.set('extraLong3', 900)
  m.set('extraLong4', 1000)
  m.set('long1', 450)
  m.set('long2', 500)
  m.set('long3', 550)
  m.set('long4', 600)
  m.set('medium1', 250)
  m.set('medium2', 300)
  m.set('medium3', 350)
  m.set('medium4', 400)
  m.set('short1', 50)
  m.set('short2', 100)
  m.set('short3', 150)
  m.set('short4', 200)
  return m
}
/** E2 缓动曲线（Md3）。 */
function easingsMd3(): Map<string, string> {
  const m: Map<string, string> = new Map<string, string>()
  m.set('emphasized', 'cubic-bezier(0.2, 0, 0, 1)')
  m.set('emphasizedAccelerate', 'cubic-bezier(0.3, 0, 0.8, 0.15)')
  m.set('emphasizedDecelerate', 'cubic-bezier(0.05, 0.7, 0.1, 1)')
  m.set('legacy', 'cubic-bezier(0.4, 0, 0.2, 1)')
  m.set('legacyAccelerate', 'cubic-bezier(0.4, 0, 1, 1)')
  m.set('legacyDecelerate', 'cubic-bezier(0, 0, 0.2, 1)')
  m.set('linear', 'cubic-bezier(0, 0, 1, 1)')
  m.set('standard', 'cubic-bezier(0.2, 0, 0, 1)')
  m.set('standardAccelerate', 'cubic-bezier(0.3, 0, 1, 1)')
  m.set('standardDecelerate', 'cubic-bezier(0, 0, 0, 1)')
  return m
}
/** E2 动效时长（Harmony）。 */
function durationsHarmony(): Map<string, number> {
  const m: Map<string, number> = new Map<string, number>()
  m.set('extraLong1', 350)
  m.set('extraLong2', 350)
  m.set('extraLong3', 350)
  m.set('extraLong4', 350)
  m.set('long1', 350)
  m.set('long2', 350)
  m.set('long3', 350)
  m.set('long4', 350)
  m.set('medium1', 200)
  m.set('medium2', 300)
  m.set('medium3', 350)
  m.set('medium4', 350)
  m.set('short1', 100)
  m.set('short2', 100)
  m.set('short3', 150)
  m.set('short4', 200)
  return m
}
/** E2 缓动曲线（Harmony）。 */
function easingsHarmony(): Map<string, string> {
  const m: Map<string, string> = new Map<string, string>()
  m.set('emphasized', '[object Object]')
  m.set('emphasizedAccelerate', '[object Object]')
  m.set('emphasizedDecelerate', '[object Object]')
  m.set('legacy', '[object Object]')
  m.set('legacyAccelerate', '[object Object]')
  m.set('legacyDecelerate', '[object Object]')
  m.set('linear', '[object Object]')
  m.set('standard', '[object Object]')
  m.set('standardAccelerate', '[object Object]')
  m.set('standardDecelerate', '[object Object]')
  return m
}
/** E3 排版对象（Md3）。 */
export class KitTypeStyleMd3 {
  scale: string = ''
  size: number = 0
  lineHeight: number = 0
  tracking: number = 0
  weight: number = 400
  fontFamily: string = ''
  constructor(scale: string, size: number, lineHeight: number, tracking: number, weight: number, fontFamily: string) {
    this.scale = scale
    this.size = size
    this.lineHeight = lineHeight
    this.tracking = tracking
    this.weight = weight
    this.fontFamily = fontFamily
  }
}
function typeStylesMd3(): Map<string, KitTypeStyleMd3> {
  const m: Map<string, KitTypeStyleMd3> = new Map<string, KitTypeStyleMd3>()
  m.set('bodyLarge', new KitTypeStyleMd3('bodyLarge', 16, 24, 0.5, 400, ''))
  m.set('bodyMedium', new KitTypeStyleMd3('bodyMedium', 14, 20, 0.25, 400, ''))
  m.set('bodySmall', new KitTypeStyleMd3('bodySmall', 12, 16, 0.4, 400, ''))
  m.set('displayLarge', new KitTypeStyleMd3('displayLarge', 57, 64, -0.25, 400, ''))
  m.set('displayMedium', new KitTypeStyleMd3('displayMedium', 45, 52, 0, 400, ''))
  m.set('displaySmall', new KitTypeStyleMd3('displaySmall', 36, 44, 0, 400, ''))
  m.set('headlineLarge', new KitTypeStyleMd3('headlineLarge', 32, 40, 0, 400, ''))
  m.set('headlineMedium', new KitTypeStyleMd3('headlineMedium', 28, 36, 0, 400, ''))
  m.set('headlineSmall', new KitTypeStyleMd3('headlineSmall', 24, 32, 0, 400, ''))
  m.set('labelLarge', new KitTypeStyleMd3('labelLarge', 14, 20, 0.1, 500, ''))
  m.set('labelMedium', new KitTypeStyleMd3('labelMedium', 12, 16, 0.5, 500, ''))
  m.set('labelSmall', new KitTypeStyleMd3('labelSmall', 11, 16, 0.5, 500, ''))
  m.set('titleLarge', new KitTypeStyleMd3('titleLarge', 22, 28, 0, 400, ''))
  m.set('titleMedium', new KitTypeStyleMd3('titleMedium', 16, 24, 0.15, 500, ''))
  m.set('titleSmall', new KitTypeStyleMd3('titleSmall', 14, 20, 0.1, 500, ''))
  return m
}
/** E3 排版对象（Harmony）。 */
export class KitTypeStyleHarmony {
  scale: string = ''
  size: number = 0
  lineHeight: number = 0
  tracking: number = 0
  weight: number = 400
  fontFamily: string = ''
  constructor(scale: string, size: number, lineHeight: number, tracking: number, weight: number, fontFamily: string) {
    this.scale = scale
    this.size = size
    this.lineHeight = lineHeight
    this.tracking = tracking
    this.weight = weight
    this.fontFamily = fontFamily
  }
}
function typeStylesHarmony(): Map<string, KitTypeStyleHarmony> {
  const m: Map<string, KitTypeStyleHarmony> = new Map<string, KitTypeStyleHarmony>()
  m.set('bodyLarge', new KitTypeStyleHarmony('bodyLarge', 16, 24, 0, 400, ''))
  m.set('bodyMedium', new KitTypeStyleHarmony('bodyMedium', 14, 22, 0, 400, ''))
  m.set('bodySmall', new KitTypeStyleHarmony('bodySmall', 12, 20, 0, 400, ''))
  m.set('displayLarge', new KitTypeStyleHarmony('displayLarge', 56, 64, 0, 300, ''))
  m.set('displayMedium', new KitTypeStyleHarmony('displayMedium', 48, 56, 0, 300, ''))
  m.set('displaySmall', new KitTypeStyleHarmony('displaySmall', 38, 46, 0, 300, ''))
  m.set('headlineLarge', new KitTypeStyleHarmony('headlineLarge', 30, 38, 0, 700, ''))
  m.set('headlineMedium', new KitTypeStyleHarmony('headlineMedium', 24, 32, 0, 700, ''))
  m.set('headlineSmall', new KitTypeStyleHarmony('headlineSmall', 20, 28, 0, 700, ''))
  m.set('labelLarge', new KitTypeStyleHarmony('labelLarge', 12, 18, 0, 500, ''))
  m.set('labelMedium', new KitTypeStyleHarmony('labelMedium', 10, 16, 0, 500, ''))
  m.set('labelSmall', new KitTypeStyleHarmony('labelSmall', 10, 16, 0, 500, ''))
  m.set('titleLarge', new KitTypeStyleHarmony('titleLarge', 18, 26, 0, 500, ''))
  m.set('titleMedium', new KitTypeStyleHarmony('titleMedium', 16, 24, 0, 500, ''))
  m.set('titleSmall', new KitTypeStyleHarmony('titleSmall', 14, 22, 0, 500, ''))
  return m
}
/** E4 色板（Md3）：键 = 色板 id，值 = {light, dark}。 */
function schemesMd3(): Map<string, KitCarrierPalette> {
  const m: Map<string, KitCarrierPalette> = new Map<string, KitCarrierPalette>()
  {
    const light: Map<string, string> = new Map<string, string>()
    light.set('background', '#FEF7FF')
    light.set('error', '#B3261E')
    light.set('errorContainer', '#F9DEDC')
    light.set('inverseOnSurface', '#F5EFF7')
    light.set('inversePrimary', '#D0BCFF')
    light.set('inverseSurface', '#322F35')
    light.set('onBackground', '#1D1B20')
    light.set('onError', '#FFFFFF')
    light.set('onErrorContainer', '#410E0B')
    light.set('onPrimary', '#FFFFFF')
    light.set('onPrimaryContainer', '#21005D')
    light.set('onPrimaryFixed', '#21005D')
    light.set('onPrimaryFixedVariant', '#4F378B')
    light.set('onSecondary', '#FFFFFF')
    light.set('onSecondaryContainer', '#1D192B')
    light.set('onSecondaryFixed', '#1D192B')
    light.set('onSecondaryFixedVariant', '#4A4458')
    light.set('onSurface', '#1D1B20')
    light.set('onSurfaceVariant', '#49454F')
    light.set('onTertiary', '#FFFFFF')
    light.set('onTertiaryContainer', '#31111D')
    light.set('onTertiaryFixed', '#31111D')
    light.set('onTertiaryFixedVariant', '#633B48')
    light.set('outline', '#79747E')
    light.set('outlineVariant', '#CAC4D0')
    light.set('primary', '#6750A4')
    light.set('primaryContainer', '#EADDFF')
    light.set('primaryFixed', '#EADDFF')
    light.set('primaryFixedDim', '#D0BCFF')
    light.set('scrim', '#000000')
    light.set('secondary', '#625B71')
    light.set('secondaryContainer', '#E8DEF8')
    light.set('secondaryFixed', '#E8DEF8')
    light.set('secondaryFixedDim', '#CCC2DC')
    light.set('shadow', '#000000')
    light.set('surface', '#FEF7FF')
    light.set('surfaceBright', '#FEF7FF')
    light.set('surfaceContainer', '#F3EDF7')
    light.set('surfaceContainerHigh', '#ECE6F0')
    light.set('surfaceContainerHighest', '#E6E0E9')
    light.set('surfaceContainerLow', '#F7F2FA')
    light.set('surfaceContainerLowest', '#FFFFFF')
    light.set('surfaceDim', '#DED8E1')
    light.set('surfaceTint', '#6750A4')
    light.set('surfaceVariant', '#E7E0EC')
    light.set('tertiary', '#7D5260')
    light.set('tertiaryContainer', '#FFD8E4')
    light.set('tertiaryFixed', '#FFD8E4')
    light.set('tertiaryFixedDim', '#EFB8C8')
    light.set('transparent', '#00000000')
    const dark: Map<string, string> = new Map<string, string>()
    dark.set('background', '#141218')
    dark.set('error', '#F2B8B5')
    dark.set('errorContainer', '#8C1D18')
    dark.set('inverseOnSurface', '#322F35')
    dark.set('inversePrimary', '#6750A4')
    dark.set('inverseSurface', '#E6E0E9')
    dark.set('onBackground', '#E6E0E9')
    dark.set('onError', '#601410')
    dark.set('onErrorContainer', '#F9DEDC')
    dark.set('onPrimary', '#381E72')
    dark.set('onPrimaryContainer', '#EADDFF')
    dark.set('onPrimaryFixed', '#21005D')
    dark.set('onPrimaryFixedVariant', '#4F378B')
    dark.set('onSecondary', '#332D41')
    dark.set('onSecondaryContainer', '#E8DEF8')
    dark.set('onSecondaryFixed', '#1D192B')
    dark.set('onSecondaryFixedVariant', '#4A4458')
    dark.set('onSurface', '#E6E0E9')
    dark.set('onSurfaceVariant', '#CAC4D0')
    dark.set('onTertiary', '#492532')
    dark.set('onTertiaryContainer', '#FFD8E4')
    dark.set('onTertiaryFixed', '#31111D')
    dark.set('onTertiaryFixedVariant', '#633B48')
    dark.set('outline', '#938F99')
    dark.set('outlineVariant', '#49454F')
    dark.set('primary', '#D0BCFF')
    dark.set('primaryContainer', '#4F378B')
    dark.set('primaryFixed', '#EADDFF')
    dark.set('primaryFixedDim', '#D0BCFF')
    dark.set('scrim', '#000000')
    dark.set('secondary', '#CCC2DC')
    dark.set('secondaryContainer', '#4A4458')
    dark.set('secondaryFixed', '#E8DEF8')
    dark.set('secondaryFixedDim', '#CCC2DC')
    dark.set('shadow', '#000000')
    dark.set('surface', '#141218')
    dark.set('surfaceBright', '#3B383E')
    dark.set('surfaceContainer', '#211F26')
    dark.set('surfaceContainerHigh', '#2B2930')
    dark.set('surfaceContainerHighest', '#36343B')
    dark.set('surfaceContainerLow', '#1D1B20')
    dark.set('surfaceContainerLowest', '#0F0D13')
    dark.set('surfaceDim', '#141218')
    dark.set('surfaceTint', '#D0BCFF')
    dark.set('surfaceVariant', '#49454F')
    dark.set('tertiary', '#EFB8C8')
    dark.set('tertiaryContainer', '#633B48')
    dark.set('tertiaryFixed', '#FFD8E4')
    dark.set('tertiaryFixedDim', '#EFB8C8')
    dark.set('transparent', '#00000000')
    m.set('default', new KitCarrierPalette(light, dark))
  }
  return m
}
/** E4 色板（Harmony）：键 = 色板 id，值 = {light, dark}。 */
function schemesHarmony(): Map<string, KitCarrierPalette> {
  const m: Map<string, KitCarrierPalette> = new Map<string, KitCarrierPalette>()
  {
    const light: Map<string, string> = new Map<string, string>()
    light.set('background', '#FFFFFF')
    light.set('error', '#E84026')
    light.set('errorContainer', '#FFDAD3')
    light.set('inverseOnSurface', '#F1F0F7')
    light.set('inversePrimary', '#B5C4FF')
    light.set('inverseSurface', '#2F3036')
    light.set('onBackground', '#E5000000')
    light.set('onError', '#FFFFFF')
    light.set('onErrorContainer', '#3F0300')
    light.set('onPrimary', '#FFFFFF')
    light.set('onPrimaryContainer', '#00164E')
    light.set('onPrimaryFixed', '#00164E')
    light.set('onPrimaryFixedVariant', '#274190')
    light.set('onSecondary', '#FFFFFF')
    light.set('onSecondaryContainer', '#161B2C')
    light.set('onSecondaryFixed', '#161B2C')
    light.set('onSecondaryFixedVariant', '#414659')
    light.set('onSurface', '#E5000000')
    light.set('onSurfaceVariant', '#99000000')
    light.set('onTertiary', '#FFFFFF')
    light.set('onTertiaryContainer', '#002202')
    light.set('onTertiaryFixed', '#002202')
    light.set('onTertiaryFixedVariant', '#0F5212')
    light.set('outline', '#66000000')
    light.set('outlineVariant', '#33000000')
    light.set('primary', '#0A59F7')
    light.set('primaryContainer', '#DCE1FF')
    light.set('primaryFixed', '#DCE1FF')
    light.set('primaryFixedDim', '#B5C4FF')
    light.set('scrim', '#000000')
    light.set('secondary', '#595E72')
    light.set('secondaryContainer', '#DEE1F9')
    light.set('secondaryFixed', '#DEE1F9')
    light.set('secondaryFixedDim', '#C2C5DD')
    light.set('shadow', '#000000')
    light.set('surface', '#FFFFFF')
    light.set('surfaceBright', '#FFFFFF')
    light.set('surfaceContainer', '#F1F3F5')
    light.set('surfaceContainerHigh', '#E5E5EA')
    light.set('surfaceContainerHighest', '#D1D1D6')
    light.set('surfaceContainerLow', '#F1F3F5')
    light.set('surfaceContainerLowest', '#FFFFFF')
    light.set('surfaceDim', '#F1F3F5')
    light.set('surfaceTint', '#0A59F7')
    light.set('surfaceVariant', '#E5E5EA')
    light.set('tertiary', '#64BB5C')
    light.set('tertiaryContainer', '#ADF4A0')
    light.set('tertiaryFixed', '#ADF4A0')
    light.set('tertiaryFixedDim', '#92D787')
    light.set('transparent', '#00000000')
    const dark: Map<string, string> = new Map<string, string>()
    dark.set('background', '#000000')
    dark.set('error', '#D94838')
    dark.set('errorContainer', '#7D2B21')
    dark.set('inverseOnSurface', '#2F3036')
    dark.set('inversePrimary', '#355CA8')
    dark.set('inverseSurface', '#E2E2E9')
    dark.set('onBackground', '#E5FFFFFF')
    dark.set('onError', '#FFFFFF')
    dark.set('onErrorContainer', '#FFDAD5')
    dark.set('onPrimary', '#FFFFFF')
    dark.set('onPrimaryContainer', '#D9E2FF')
    dark.set('onPrimaryFixed', '#001944')
    dark.set('onPrimaryFixedVariant', '#17448F')
    dark.set('onSecondary', '#293042')
    dark.set('onSecondaryContainer', '#DBE2F9')
    dark.set('onSecondaryFixed', '#141B2C')
    dark.set('onSecondaryFixedVariant', '#404659')
    dark.set('onSurface', '#E5FFFFFF')
    dark.set('onSurfaceVariant', '#99FFFFFF')
    dark.set('onTertiary', '#FFFFFF')
    dark.set('onTertiaryContainer', '#ADF4A1')
    dark.set('onTertiaryFixed', '#002202')
    dark.set('onTertiaryFixedVariant', '#0E5212')
    dark.set('outline', '#66FFFFFF')
    dark.set('outlineVariant', '#33FFFFFF')
    dark.set('primary', '#317AF7')
    dark.set('primaryContainer', '#17448F')
    dark.set('primaryFixed', '#D9E2FF')
    dark.set('primaryFixedDim', '#AFC6FF')
    dark.set('scrim', '#000000')
    dark.set('secondary', '#BFC6DC')
    dark.set('secondaryContainer', '#404659')
    dark.set('secondaryFixed', '#DBE2F9')
    dark.set('secondaryFixedDim', '#BFC6DC')
    dark.set('shadow', '#000000')
    dark.set('surface', '#000000')
    dark.set('surfaceBright', '#2E3033')
    dark.set('surfaceContainer', '#191A1C')
    dark.set('surfaceContainerHigh', '#202224')
    dark.set('surfaceContainerHighest', '#2E3033')
    dark.set('surfaceContainerLow', '#191A1C')
    dark.set('surfaceContainerLowest', '#000000')
    dark.set('surfaceDim', '#191A1C')
    dark.set('surfaceTint', '#317AF7')
    dark.set('surfaceVariant', '#202224')
    dark.set('tertiary', '#5BA854')
    dark.set('tertiaryContainer', '#0E5212')
    dark.set('tertiaryFixed', '#ADF4A1')
    dark.set('tertiaryFixedDim', '#92D787')
    dark.set('transparent', '#00000000')
    m.set('default', new KitCarrierPalette(light, dark))
  }
  return m
}
/** E5 材质配置（Md3）。 */
export class KitMaterialConfigMd3 {
  lightEffectColor: string = '#66FFFFFF'
  applyShadow: boolean = true
  constructor(lightEffectColor: string, applyShadow: boolean) {
    this.lightEffectColor = lightEffectColor
    this.applyShadow = applyShadow
  }
}
function materialMd3(): KitMaterialConfigMd3 {
  return new KitMaterialConfigMd3('#66FFFFFF', true)
}
/** E5 材质配置（Harmony）。 */
export class KitMaterialConfigHarmony {
  lightEffectColor: string = '#66FFFFFF'
  applyShadow: boolean = true
  constructor(lightEffectColor: string, applyShadow: boolean) {
    this.lightEffectColor = lightEffectColor
    this.applyShadow = applyShadow
  }
}
function materialHarmony(): KitMaterialConfigHarmony {
  return new KitMaterialConfigHarmony('#66FFFFFF', true)
}
/** E4b 颜色角色（Md3）：字段 = E4 色板里的实际角色键。 */
export class KitColorSchemeMd3 {
  background: string = '#00000000'
  error: string = '#00000000'
  errorContainer: string = '#00000000'
  inverseOnSurface: string = '#00000000'
  inversePrimary: string = '#00000000'
  inverseSurface: string = '#00000000'
  onBackground: string = '#00000000'
  onError: string = '#00000000'
  onErrorContainer: string = '#00000000'
  onPrimary: string = '#00000000'
  onPrimaryContainer: string = '#00000000'
  onPrimaryFixed: string = '#00000000'
  onPrimaryFixedVariant: string = '#00000000'
  onSecondary: string = '#00000000'
  onSecondaryContainer: string = '#00000000'
  onSecondaryFixed: string = '#00000000'
  onSecondaryFixedVariant: string = '#00000000'
  onSurface: string = '#00000000'
  onSurfaceVariant: string = '#00000000'
  onTertiary: string = '#00000000'
  onTertiaryContainer: string = '#00000000'
  onTertiaryFixed: string = '#00000000'
  onTertiaryFixedVariant: string = '#00000000'
  outline: string = '#00000000'
  outlineVariant: string = '#00000000'
  primary: string = '#00000000'
  primaryContainer: string = '#00000000'
  primaryFixed: string = '#00000000'
  primaryFixedDim: string = '#00000000'
  scrim: string = '#00000000'
  secondary: string = '#00000000'
  secondaryContainer: string = '#00000000'
  secondaryFixed: string = '#00000000'
  secondaryFixedDim: string = '#00000000'
  shadow: string = '#00000000'
  surface: string = '#00000000'
  surfaceBright: string = '#00000000'
  surfaceContainer: string = '#00000000'
  surfaceContainerHigh: string = '#00000000'
  surfaceContainerHighest: string = '#00000000'
  surfaceContainerLow: string = '#00000000'
  surfaceContainerLowest: string = '#00000000'
  surfaceDim: string = '#00000000'
  surfaceTint: string = '#00000000'
  surfaceVariant: string = '#00000000'
  tertiary: string = '#00000000'
  tertiaryContainer: string = '#00000000'
  tertiaryFixed: string = '#00000000'
  tertiaryFixedDim: string = '#00000000'
  transparent: string = '#00000000'
}
/** 按风格/色板/明暗装配一个颜色角色集合（未知角色留透明，不抛）。 */
function colorSchemeMd3(): Map<string, KitColorSchemeMd3> {
  const out: Map<string, KitColorSchemeMd3> = new Map<string, KitColorSchemeMd3>()
  const tables: Map<string, KitCarrierPalette> = schemesMd3()
  tables.forEach((pal: KitCarrierPalette, id: string) => {
    for (const dark of [false, true]) {
      const src: Map<string, string> = dark ? pal.dark : pal.light
      const one: KitColorSchemeMd3 = new KitColorSchemeMd3()
      one.background = src.get('background') === undefined ? '#00000000' : (src.get('background') as string)
      one.error = src.get('error') === undefined ? '#00000000' : (src.get('error') as string)
      one.errorContainer = src.get('errorContainer') === undefined ? '#00000000' : (src.get('errorContainer') as string)
      one.inverseOnSurface = src.get('inverseOnSurface') === undefined ? '#00000000' : (src.get('inverseOnSurface') as string)
      one.inversePrimary = src.get('inversePrimary') === undefined ? '#00000000' : (src.get('inversePrimary') as string)
      one.inverseSurface = src.get('inverseSurface') === undefined ? '#00000000' : (src.get('inverseSurface') as string)
      one.onBackground = src.get('onBackground') === undefined ? '#00000000' : (src.get('onBackground') as string)
      one.onError = src.get('onError') === undefined ? '#00000000' : (src.get('onError') as string)
      one.onErrorContainer = src.get('onErrorContainer') === undefined ? '#00000000' : (src.get('onErrorContainer') as string)
      one.onPrimary = src.get('onPrimary') === undefined ? '#00000000' : (src.get('onPrimary') as string)
      one.onPrimaryContainer = src.get('onPrimaryContainer') === undefined ? '#00000000' : (src.get('onPrimaryContainer') as string)
      one.onPrimaryFixed = src.get('onPrimaryFixed') === undefined ? '#00000000' : (src.get('onPrimaryFixed') as string)
      one.onPrimaryFixedVariant = src.get('onPrimaryFixedVariant') === undefined ? '#00000000' : (src.get('onPrimaryFixedVariant') as string)
      one.onSecondary = src.get('onSecondary') === undefined ? '#00000000' : (src.get('onSecondary') as string)
      one.onSecondaryContainer = src.get('onSecondaryContainer') === undefined ? '#00000000' : (src.get('onSecondaryContainer') as string)
      one.onSecondaryFixed = src.get('onSecondaryFixed') === undefined ? '#00000000' : (src.get('onSecondaryFixed') as string)
      one.onSecondaryFixedVariant = src.get('onSecondaryFixedVariant') === undefined ? '#00000000' : (src.get('onSecondaryFixedVariant') as string)
      one.onSurface = src.get('onSurface') === undefined ? '#00000000' : (src.get('onSurface') as string)
      one.onSurfaceVariant = src.get('onSurfaceVariant') === undefined ? '#00000000' : (src.get('onSurfaceVariant') as string)
      one.onTertiary = src.get('onTertiary') === undefined ? '#00000000' : (src.get('onTertiary') as string)
      one.onTertiaryContainer = src.get('onTertiaryContainer') === undefined ? '#00000000' : (src.get('onTertiaryContainer') as string)
      one.onTertiaryFixed = src.get('onTertiaryFixed') === undefined ? '#00000000' : (src.get('onTertiaryFixed') as string)
      one.onTertiaryFixedVariant = src.get('onTertiaryFixedVariant') === undefined ? '#00000000' : (src.get('onTertiaryFixedVariant') as string)
      one.outline = src.get('outline') === undefined ? '#00000000' : (src.get('outline') as string)
      one.outlineVariant = src.get('outlineVariant') === undefined ? '#00000000' : (src.get('outlineVariant') as string)
      one.primary = src.get('primary') === undefined ? '#00000000' : (src.get('primary') as string)
      one.primaryContainer = src.get('primaryContainer') === undefined ? '#00000000' : (src.get('primaryContainer') as string)
      one.primaryFixed = src.get('primaryFixed') === undefined ? '#00000000' : (src.get('primaryFixed') as string)
      one.primaryFixedDim = src.get('primaryFixedDim') === undefined ? '#00000000' : (src.get('primaryFixedDim') as string)
      one.scrim = src.get('scrim') === undefined ? '#00000000' : (src.get('scrim') as string)
      one.secondary = src.get('secondary') === undefined ? '#00000000' : (src.get('secondary') as string)
      one.secondaryContainer = src.get('secondaryContainer') === undefined ? '#00000000' : (src.get('secondaryContainer') as string)
      one.secondaryFixed = src.get('secondaryFixed') === undefined ? '#00000000' : (src.get('secondaryFixed') as string)
      one.secondaryFixedDim = src.get('secondaryFixedDim') === undefined ? '#00000000' : (src.get('secondaryFixedDim') as string)
      one.shadow = src.get('shadow') === undefined ? '#00000000' : (src.get('shadow') as string)
      one.surface = src.get('surface') === undefined ? '#00000000' : (src.get('surface') as string)
      one.surfaceBright = src.get('surfaceBright') === undefined ? '#00000000' : (src.get('surfaceBright') as string)
      one.surfaceContainer = src.get('surfaceContainer') === undefined ? '#00000000' : (src.get('surfaceContainer') as string)
      one.surfaceContainerHigh = src.get('surfaceContainerHigh') === undefined ? '#00000000' : (src.get('surfaceContainerHigh') as string)
      one.surfaceContainerHighest = src.get('surfaceContainerHighest') === undefined ? '#00000000' : (src.get('surfaceContainerHighest') as string)
      one.surfaceContainerLow = src.get('surfaceContainerLow') === undefined ? '#00000000' : (src.get('surfaceContainerLow') as string)
      one.surfaceContainerLowest = src.get('surfaceContainerLowest') === undefined ? '#00000000' : (src.get('surfaceContainerLowest') as string)
      one.surfaceDim = src.get('surfaceDim') === undefined ? '#00000000' : (src.get('surfaceDim') as string)
      one.surfaceTint = src.get('surfaceTint') === undefined ? '#00000000' : (src.get('surfaceTint') as string)
      one.surfaceVariant = src.get('surfaceVariant') === undefined ? '#00000000' : (src.get('surfaceVariant') as string)
      one.tertiary = src.get('tertiary') === undefined ? '#00000000' : (src.get('tertiary') as string)
      one.tertiaryContainer = src.get('tertiaryContainer') === undefined ? '#00000000' : (src.get('tertiaryContainer') as string)
      one.tertiaryFixed = src.get('tertiaryFixed') === undefined ? '#00000000' : (src.get('tertiaryFixed') as string)
      one.tertiaryFixedDim = src.get('tertiaryFixedDim') === undefined ? '#00000000' : (src.get('tertiaryFixedDim') as string)
      one.transparent = src.get('transparent') === undefined ? '#00000000' : (src.get('transparent') as string)
      out.set(id + (dark ? ':dark' : ':light'), one)
    }
  })
  return out
}
/** E4b 颜色角色（Harmony）：字段 = E4 色板里的实际角色键。 */
export class KitColorSchemeHarmony {
  background: string = '#00000000'
  error: string = '#00000000'
  errorContainer: string = '#00000000'
  inverseOnSurface: string = '#00000000'
  inversePrimary: string = '#00000000'
  inverseSurface: string = '#00000000'
  onBackground: string = '#00000000'
  onError: string = '#00000000'
  onErrorContainer: string = '#00000000'
  onPrimary: string = '#00000000'
  onPrimaryContainer: string = '#00000000'
  onPrimaryFixed: string = '#00000000'
  onPrimaryFixedVariant: string = '#00000000'
  onSecondary: string = '#00000000'
  onSecondaryContainer: string = '#00000000'
  onSecondaryFixed: string = '#00000000'
  onSecondaryFixedVariant: string = '#00000000'
  onSurface: string = '#00000000'
  onSurfaceVariant: string = '#00000000'
  onTertiary: string = '#00000000'
  onTertiaryContainer: string = '#00000000'
  onTertiaryFixed: string = '#00000000'
  onTertiaryFixedVariant: string = '#00000000'
  outline: string = '#00000000'
  outlineVariant: string = '#00000000'
  primary: string = '#00000000'
  primaryContainer: string = '#00000000'
  primaryFixed: string = '#00000000'
  primaryFixedDim: string = '#00000000'
  scrim: string = '#00000000'
  secondary: string = '#00000000'
  secondaryContainer: string = '#00000000'
  secondaryFixed: string = '#00000000'
  secondaryFixedDim: string = '#00000000'
  shadow: string = '#00000000'
  surface: string = '#00000000'
  surfaceBright: string = '#00000000'
  surfaceContainer: string = '#00000000'
  surfaceContainerHigh: string = '#00000000'
  surfaceContainerHighest: string = '#00000000'
  surfaceContainerLow: string = '#00000000'
  surfaceContainerLowest: string = '#00000000'
  surfaceDim: string = '#00000000'
  surfaceTint: string = '#00000000'
  surfaceVariant: string = '#00000000'
  tertiary: string = '#00000000'
  tertiaryContainer: string = '#00000000'
  tertiaryFixed: string = '#00000000'
  tertiaryFixedDim: string = '#00000000'
  transparent: string = '#00000000'
}
/** 按风格/色板/明暗装配一个颜色角色集合（未知角色留透明，不抛）。 */
function colorSchemeHarmony(): Map<string, KitColorSchemeHarmony> {
  const out: Map<string, KitColorSchemeHarmony> = new Map<string, KitColorSchemeHarmony>()
  const tables: Map<string, KitCarrierPalette> = schemesHarmony()
  tables.forEach((pal: KitCarrierPalette, id: string) => {
    for (const dark of [false, true]) {
      const src: Map<string, string> = dark ? pal.dark : pal.light
      const one: KitColorSchemeHarmony = new KitColorSchemeHarmony()
      one.background = src.get('background') === undefined ? '#00000000' : (src.get('background') as string)
      one.error = src.get('error') === undefined ? '#00000000' : (src.get('error') as string)
      one.errorContainer = src.get('errorContainer') === undefined ? '#00000000' : (src.get('errorContainer') as string)
      one.inverseOnSurface = src.get('inverseOnSurface') === undefined ? '#00000000' : (src.get('inverseOnSurface') as string)
      one.inversePrimary = src.get('inversePrimary') === undefined ? '#00000000' : (src.get('inversePrimary') as string)
      one.inverseSurface = src.get('inverseSurface') === undefined ? '#00000000' : (src.get('inverseSurface') as string)
      one.onBackground = src.get('onBackground') === undefined ? '#00000000' : (src.get('onBackground') as string)
      one.onError = src.get('onError') === undefined ? '#00000000' : (src.get('onError') as string)
      one.onErrorContainer = src.get('onErrorContainer') === undefined ? '#00000000' : (src.get('onErrorContainer') as string)
      one.onPrimary = src.get('onPrimary') === undefined ? '#00000000' : (src.get('onPrimary') as string)
      one.onPrimaryContainer = src.get('onPrimaryContainer') === undefined ? '#00000000' : (src.get('onPrimaryContainer') as string)
      one.onPrimaryFixed = src.get('onPrimaryFixed') === undefined ? '#00000000' : (src.get('onPrimaryFixed') as string)
      one.onPrimaryFixedVariant = src.get('onPrimaryFixedVariant') === undefined ? '#00000000' : (src.get('onPrimaryFixedVariant') as string)
      one.onSecondary = src.get('onSecondary') === undefined ? '#00000000' : (src.get('onSecondary') as string)
      one.onSecondaryContainer = src.get('onSecondaryContainer') === undefined ? '#00000000' : (src.get('onSecondaryContainer') as string)
      one.onSecondaryFixed = src.get('onSecondaryFixed') === undefined ? '#00000000' : (src.get('onSecondaryFixed') as string)
      one.onSecondaryFixedVariant = src.get('onSecondaryFixedVariant') === undefined ? '#00000000' : (src.get('onSecondaryFixedVariant') as string)
      one.onSurface = src.get('onSurface') === undefined ? '#00000000' : (src.get('onSurface') as string)
      one.onSurfaceVariant = src.get('onSurfaceVariant') === undefined ? '#00000000' : (src.get('onSurfaceVariant') as string)
      one.onTertiary = src.get('onTertiary') === undefined ? '#00000000' : (src.get('onTertiary') as string)
      one.onTertiaryContainer = src.get('onTertiaryContainer') === undefined ? '#00000000' : (src.get('onTertiaryContainer') as string)
      one.onTertiaryFixed = src.get('onTertiaryFixed') === undefined ? '#00000000' : (src.get('onTertiaryFixed') as string)
      one.onTertiaryFixedVariant = src.get('onTertiaryFixedVariant') === undefined ? '#00000000' : (src.get('onTertiaryFixedVariant') as string)
      one.outline = src.get('outline') === undefined ? '#00000000' : (src.get('outline') as string)
      one.outlineVariant = src.get('outlineVariant') === undefined ? '#00000000' : (src.get('outlineVariant') as string)
      one.primary = src.get('primary') === undefined ? '#00000000' : (src.get('primary') as string)
      one.primaryContainer = src.get('primaryContainer') === undefined ? '#00000000' : (src.get('primaryContainer') as string)
      one.primaryFixed = src.get('primaryFixed') === undefined ? '#00000000' : (src.get('primaryFixed') as string)
      one.primaryFixedDim = src.get('primaryFixedDim') === undefined ? '#00000000' : (src.get('primaryFixedDim') as string)
      one.scrim = src.get('scrim') === undefined ? '#00000000' : (src.get('scrim') as string)
      one.secondary = src.get('secondary') === undefined ? '#00000000' : (src.get('secondary') as string)
      one.secondaryContainer = src.get('secondaryContainer') === undefined ? '#00000000' : (src.get('secondaryContainer') as string)
      one.secondaryFixed = src.get('secondaryFixed') === undefined ? '#00000000' : (src.get('secondaryFixed') as string)
      one.secondaryFixedDim = src.get('secondaryFixedDim') === undefined ? '#00000000' : (src.get('secondaryFixedDim') as string)
      one.shadow = src.get('shadow') === undefined ? '#00000000' : (src.get('shadow') as string)
      one.surface = src.get('surface') === undefined ? '#00000000' : (src.get('surface') as string)
      one.surfaceBright = src.get('surfaceBright') === undefined ? '#00000000' : (src.get('surfaceBright') as string)
      one.surfaceContainer = src.get('surfaceContainer') === undefined ? '#00000000' : (src.get('surfaceContainer') as string)
      one.surfaceContainerHigh = src.get('surfaceContainerHigh') === undefined ? '#00000000' : (src.get('surfaceContainerHigh') as string)
      one.surfaceContainerHighest = src.get('surfaceContainerHighest') === undefined ? '#00000000' : (src.get('surfaceContainerHighest') as string)
      one.surfaceContainerLow = src.get('surfaceContainerLow') === undefined ? '#00000000' : (src.get('surfaceContainerLow') as string)
      one.surfaceContainerLowest = src.get('surfaceContainerLowest') === undefined ? '#00000000' : (src.get('surfaceContainerLowest') as string)
      one.surfaceDim = src.get('surfaceDim') === undefined ? '#00000000' : (src.get('surfaceDim') as string)
      one.surfaceTint = src.get('surfaceTint') === undefined ? '#00000000' : (src.get('surfaceTint') as string)
      one.surfaceVariant = src.get('surfaceVariant') === undefined ? '#00000000' : (src.get('surfaceVariant') as string)
      one.tertiary = src.get('tertiary') === undefined ? '#00000000' : (src.get('tertiary') as string)
      one.tertiaryContainer = src.get('tertiaryContainer') === undefined ? '#00000000' : (src.get('tertiaryContainer') as string)
      one.tertiaryFixed = src.get('tertiaryFixed') === undefined ? '#00000000' : (src.get('tertiaryFixed') as string)
      one.tertiaryFixedDim = src.get('tertiaryFixedDim') === undefined ? '#00000000' : (src.get('tertiaryFixedDim') as string)
      one.transparent = src.get('transparent') === undefined ? '#00000000' : (src.get('transparent') as string)
      out.set(id + (dark ? ':dark' : ':light'), one)
    }
  })
  return out
}
/** E6 波形参数（Md3）：键 = token 名，值 = vp / ms。 */
function wavesMd3(): Map<string, number> {
  const m: Map<string, number> = new Map<string, number>()
  m.set('waveAmplitude', 3)
  m.set('waveWavelength', 40)
  m.set('waveWavelengthIndeterminate', 20)
  m.set('waveHeight', 10)
  m.set('trackGap', 4)
  m.set('waveCycleDuration', 1000)
  return m
}
/** E6 波形参数（Harmony）：键 = token 名，值 = vp / ms。 */
function wavesHarmony(): Map<string, number> {
  const m: Map<string, number> = new Map<string, number>()
  m.set('waveAmplitude', 3)
  m.set('waveWavelength', 40)
  m.set('waveWavelengthIndeterminate', 20)
  m.set('waveHeight', 10)
  m.set('trackGap', 4)
  m.set('waveCycleDuration', 1000)
  return m
}

const ELEVATIONS_MD3: Map<string, KitElevationMd3> = elevationsMd3()
const ELEVATIONS_HARMONY: Map<string, KitElevationHarmony> = elevationsHarmony()
const DURATIONS_MD3: Map<string, number> = durationsMd3()
const DURATIONS_HARMONY: Map<string, number> = durationsHarmony()
const EASINGS_MD3: Map<string, string> = easingsMd3()
const EASINGS_HARMONY: Map<string, string> = easingsHarmony()
const WAVES_MD3: Map<string, number> = wavesMd3()
const WAVES_HARMONY: Map<string, number> = wavesHarmony()
const TYPESTYLES_MD3: Map<string, KitTypeStyleMd3> = typeStylesMd3()
const TYPESTYLES_HARMONY: Map<string, KitTypeStyleHarmony> = typeStylesHarmony()
const SCHEMES_MD3: Map<string, KitCarrierPalette> = schemesMd3()
const SCHEMES_HARMONY: Map<string, KitCarrierPalette> = schemesHarmony()
const MATERIAL_MD3: KitMaterialConfigMd3 = materialMd3()
const MATERIAL_HARMONY: KitMaterialConfigHarmony = materialHarmony()
const COLORSCHEMES_MD3: Map<string, KitColorSchemeMd3> = colorSchemeMd3()
const COLORSCHEMES_HARMONY: Map<string, KitColorSchemeHarmony> = colorSchemeHarmony()

/** E1：取阴影档（未登记回落到零阴影）。 */
export function kitCarrierElevation(style: string, level: string): KitElevationMd3 {
  const table: Map<string, KitElevationMd3> = style === 'harmony' ? elevationsHarmony() : ELEVATIONS_MD3
  const hit: KitElevationMd3 | undefined = table.get(level)
  if (hit !== undefined) {
    return hit
  }
  return new KitElevationMd3(level, 0, 0, 0, '#00000000', 0, 'outlineVariant')
}

/** E2：取动效时长（毫秒）。 */
export function kitCarrierDuration(style: string, key: string, fallback: number): number {
  const table: Map<string, number> = style === 'harmony' ? DURATIONS_HARMONY : DURATIONS_MD3
  const hit: number | undefined = table.get(key)
  return hit === undefined ? fallback : hit
}

/** E2：取缓动曲线。 */
export function kitCarrierEasing(style: string, key: string, fallback: string): string {
  const table: Map<string, string> = style === 'harmony' ? EASINGS_HARMONY : EASINGS_MD3
  const hit: string | undefined = table.get(key)
  return hit === undefined ? fallback : hit
}

/** E6：取波形参数（键 = progress.waveAmplitude | waveWavelength | waveWavelengthIndeterminate | waveHeight | trackGap | waveCycleDuration）。 */
export function kitCarrierWave(style: string, key: string, fallback: number): number {
  const table: Map<string, number> = style === 'harmony' ? WAVES_HARMONY : WAVES_MD3
  const hit: number | undefined = table.get(key)
  return hit === undefined ? fallback : hit
}

/** E3：取完整排版对象。 */
export function kitCarrierTypeStyle(style: string, scale: string): KitTypeStyleMd3 {
  const table: Map<string, KitTypeStyleMd3> = style === 'harmony' ? typeStylesHarmony() : TYPESTYLES_MD3
  const hit: KitTypeStyleMd3 | undefined = table.get(scale)
  if (hit !== undefined) {
    return hit
  }
  return new KitTypeStyleMd3(scale, 14, 20, 0, 400, '')
}

/** E4：取某风格的色板 id 列表。 */
export function kitCarrierSchemeIds(style: string): string[] {
  const table: Map<string, KitCarrierPalette> = style === 'harmony' ? SCHEMES_HARMONY : SCHEMES_MD3
  return Array.from(table.keys())
}

/** E4：取某风格某色板某明暗的调色板。 */
export function kitCarrierScheme(style: string, scheme: string, dark: boolean): Map<string, string> {
  const table: Map<string, KitCarrierPalette> = style === 'harmony' ? SCHEMES_HARMONY : SCHEMES_MD3
  const pal: KitCarrierPalette | undefined = table.get(scheme)
  if (pal === undefined) {
    return new Map<string, string>()
  }
  return dark ? pal.dark : pal.light
}

/** E4b：取某风格某色板某明暗的颜色角色集合（字段 = 角色键）。 */
export function kitCarrierColorScheme(style: string, scheme: string, dark: boolean): KitColorSchemeMd3 {
  const table: Map<string, KitColorSchemeMd3> = style === 'harmony' ? COLORSCHEMES_HARMONY : COLORSCHEMES_MD3
  const key: string = scheme + (dark ? ':dark' : ':light')
  const hit: KitColorSchemeMd3 | undefined = table.get(key)
  if (hit !== undefined) {
    return hit
  }
  const first: string[] = Array.from(table.keys())
  return first.length > 0 ? (table.get(first[0]) as KitColorSchemeMd3) : new KitColorSchemeMd3()
}

/** E5：取材质配置（两档逐字节相同）。 */
export function kitCarrierMaterialConfig(style: string): KitMaterialConfigMd3 {
  return style === 'harmony' ? materialHarmony() : MATERIAL_MD3
}
