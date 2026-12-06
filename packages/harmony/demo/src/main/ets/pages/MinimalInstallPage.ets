/**
 * MinimalInstallPage —— 鸿蒙风格 demo 的「最小安装」页（#153 / 波 3b-2）。
 *
 * 只讲「怎么把这个包接进宿主」：依赖一行、取件一行、换风格 = 换生成桶。
 * 页面上出现的包名只是文案，不构成 import——取件一律走 '../kit.generated' 生成桶，
 * select-style.mjs 会拦住任何直连包名或深路径的写法。
 */
import {
  AppTheme,
  KitCard,
  KitCardHeader,
  KitCardVariant,
  KitDivider,
  KitSection,
  KitSectionList,
  KitText,
  KitTextScale,
  KitTextTone
} from '../kit.generated';

@Component
export struct MinimalInstallPage {
  /** 步骤说明（列表行）。 */
  private steps: string[] = [
    '① 依赖：宿主 oh-package.json5 的 dependencies 里加 "@arkui-kit/harmony": "file:../kit-harmony"（跨工程消费走预构建 .har）。',
    '② 取件：页面只从生成桶 getComponents，桶由 scripts/select-style.mjs 按 contract 的 packages.harmony.exported 生成（显式具名 re-export，禁 export *）。',
    '③ 换风格：换生成桶来源 = 换一个包；页面组件名不变，编译期定死风格字面量。',
    '④ 主题：宿主在入口调一次 AppTheme.setMode(...)，组件通过 AppStorage harmony.revision 自动刷新。'
  ];

  /** 宿主取件的形状（写在生成桶里，页面不手写）。 */
  private barrelLines: string[] = [
    '// harmony/demo/src/main/ets/kit.generated.ets（由 scripts/select-style.mjs 生成，勿手改）',
    'export {',
    '  KitText, KitDivider, KitIcon, KitButton, KitSwitch, ...',
    '} from \'@arkui-kit/harmony\';'
  ];

  /** 最小可跑页面：只用一个原子，验证包真的接进去了。 */
  private usageLines: string[] = [
    '// 宿主页（唯一取件入口是生成桶，不写包名深路径）',
    'import { AppTheme, KitText, KitTextScale } from \'../kit.generated\';',
    '',
    '@Entry',
    '@Component',
    'struct Index {',
    '  aboutToAppear(): void { AppTheme.setMode(KitThemeMode.System); }',
    '  build() {',
    '    KitText({ content: \'鸿蒙风格 · @arkui-kit/harmony\', textScale: KitTextScale.TitleMedium })',
    '  }',
    '}'
  ];

  private sections: KitSection[] = [
    { title: '包信息', items: ['名称 @arkui-kit/harmony', '入口 harmony/kit-harmony/Index.ets', 'runtimeOS HarmonyOS'] },
    { title: '不是这个包的东西', items: ['KitTooltip（须自绘，不进包）', 'KitSkeletonBar（官方无骨架屏）', 'KitElevation / KitShadow（官方无数值档）'] }
  ];

  @Builder
  codeBlock(title: string, lines: string[]) {
    Column({ space: AppTheme.spacing.xs }) {
      KitText({ content: title, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
      ForEach(lines, (line: string) => {
        KitText({ content: line, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurface, maxTextLines: 2 })
      }, (line: string) => line)
    }
    .width('100%')
    .padding(AppTheme.spacing.md)
    .borderRadius(AppTheme.radius.sm)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: AppTheme.spacing.md }) {
      KitText({ content: '鸿蒙风格 · @arkui-kit/harmony', textScale: KitTextScale.TitleMedium, tone: KitTextTone.Primary })
      KitCardHeader({ title: '最小安装', subtitle: '依赖一行 + 取件一行 + 换风格换生成桶', actionLabel: '' })

      KitCard({ variant: KitCardVariant.Filled, accessibilityLabel: '接入步骤', content: this.stepsBody })
      KitDivider({})

      this.codeBlock('生成桶（宿主唯一取件入口）', this.barrelLines)
      this.codeBlock('最小可跑页面', this.usageLines)

      KitDivider({})
      KitSectionList({ sections: this.sections, selected: '名称 @arkui-kit/harmony', onItemTap: (title: string, sectionTitle: string) => {
        console.info('harmony-demo install tap ' + sectionTitle + ' / ' + title);
      } })

      KitText({
        content: '说明：本 demo 是同一 hvigor 工程内的 file: 源码依赖（两模块 runtimeOS 都是 HarmonyOS）；跨工程/跨 runtimeOS 消费必须走预构建 .har，见 ADR 0010。',
        textScale: KitTextScale.LabelSmall,
        tone: KitTextTone.OnSurfaceVariant,
        maxTextLines: 4
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  stepsBody() {
    Column({ space: AppTheme.spacing.sm }) {
      ForEach(this.steps, (line: string) => {
        KitText({ content: line, textScale: KitTextScale.BodyMedium, tone: KitTextTone.OnSurface, maxTextLines: 3 })
      }, (line: string) => line)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
