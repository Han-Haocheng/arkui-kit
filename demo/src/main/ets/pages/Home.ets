/**
 * Home —— demo 首页：纯导航入口（不用 Tabs）。
 *
 * route 名 pages/Home，是 main_pages.json 的第 0 项（启动页）。
 * 只 import kit 与 demo/shared/ 公共页头，不 import 其他 pages/*（硬约束 1）。
 * 跳转一律走 this.getUIContext().getRouter().pushUrl({ url: 'pages/Xxx' })，返回由页头负责。
 * 根用 KitTheme 包住：mode / scheme 取全局设置 demo.themeMode / demo.scheme，过渡由 KitTheme 负责，本页不调 animateTo。
 */
import { AppTheme, KitStyleId, KitTheme, Md3ColorScheme, Md3SchemeId, KitText, KitTextScale, KitTextTone, KitButton, KitButtonVariant, Md3ThemeMode } from '@arkui-kit/md3';
import { BusinessError } from '@kit.BasicServicesKit';
import { DemoPageHeader } from '../shared/DemoPageHeader';

interface DemoRoute {
  label: string;
  desc: string;
  url: string;
}

@Entry
@Component
struct Home {
  @StorageProp('md3.revision') kitThemeRevision: number = 0;
  /** 全局设置：主题模式（页头齿轮面板写入），根节点 KitTheme 消费并负责过渡。 */
  @StorageLink('demo.themeMode') themeMode: Md3ThemeMode = Md3ThemeMode.System;
  /** 全局设置：减少动效 —— 只把 KitTheme.duration 置 0，不改 motion token。 */
  @StorageLink('demo.reduceMotion') reduceMotion: boolean = false;
  /** 全局设置：色板（页头齿轮面板写入），根节点 KitTheme({ scheme }) 消费并负责过渡。 */
  @StorageLink('demo.scheme') scheme: Md3SchemeId = 'default';
  /** 全局设置：风格（页头齿轮面板写入），根节点 KitTheme({ style }) 消费并负责过渡。 */
  @StorageLink('demo.style') demoStyle: KitStyleId = 'md3';

  private routes: DemoRoute[] = [
    { label: 'Atoms · 11 个', desc: '文字 / 按钮 / 图标 / 角标 / 加载 / 分隔线 / 骨架 / 开关 / 复选 / 单选 / 滑块', url: 'pages/Atoms' },
    { label: 'Molecules · 10 个', desc: '列表行 / 空态 / 搜索框 / 卡片头 / 表单字段 / 分段控制 / 芯片 / 轻提示 / 气泡 / 菜单', url: 'pages/Molecules' },
    { label: 'Organisms · 11 个', desc: '顶栏 / 卡片 / 分区列表 / 页签 / 导航条 / 导航栏 / 进度 / 抽屉 / 侧板 / 底部弹层 / 对话框', url: 'pages/Organisms' },
    { label: 'Material · 6 生效位', desc: '沉浸光感（全局能力，#34）：Tabs 底栏 / bindSheet / 弹窗 / Slider·Toggle·Select + state·level·supported·enabled 读数', url: 'pages/Material' },
    { label: 'Elevation · 6 档', desc: 'level0-5 阶梯 + TOKEN / ELEVATION 取证日志', url: 'pages/Elevation' }
  ];

  private colors(): Md3ColorScheme {
    return AppTheme.scheme(this.kitThemeRevision);
  }

  private open(url: string): void {
    console.info('DEMO_NAV ' + url);
    this.getUIContext().getRouter().pushUrl({ url: url }).then(() => {
      console.info('DEMO_NAV ok ' + url);
    }).catch((err: BusinessError) => {
      // 失败必须可见：原先只 console.error，pushUrl 失败时界面零反馈（就是「进不去其他页」的观感）。
      const detail: string = 'code=' + String(err.code) + ' ' + err.message;
      console.error('DEMO_NAV fail ' + url + ' ' + detail);
      this.getUIContext().getPromptAction().showToast({
        message: '打开 ' + url + ' 失败：' + detail,
        duration: 3000
      });
    });
  }

  aboutToAppear(): void {
    console.info('DEMO_PAGE home');
  }

  build() {
    // @Entry 的 build() 根节点必须是容器组件（ArkTS 编译期约束），故外层多包一层 Column；
    // KitTheme 作为唯一子节点负责主题过渡与内容布局。
    Column() {
      KitTheme({ mode: this.themeMode, scheme: this.scheme, style: this.demoStyle, duration: this.reduceMotion ? 0 : AppTheme.motion.duration.short4 }) {
        Column() {
        DemoPageHeader({ title: 'ArkUI Kit · MD3', showBack: false })
        Scroll() {
          Column({ space: AppTheme.spacing.md }) {
            KitText({
              content: '按种类分页：每个种类一个 route；页头右上角齿轮打开全局设置（主题 / 减少动效 / 系统材质 / 色板）。',
              textScale: KitTextScale.BodyMedium,
              tone: KitTextTone.OnSurfaceVariant
            })
            ForEach(this.routes, (item: DemoRoute) => {
              Column({ space: AppTheme.spacing.xs }) {
                KitButton({
                  label: item.label,
                  variant: KitButtonVariant.Filled,
                  fullWidth: true,
                  onTap: () => {
                    this.open(item.url);
                  }
                })
                KitText({ content: item.desc, textScale: KitTextScale.LabelSmall, tone: KitTextTone.OnSurfaceVariant })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }, (item: DemoRoute) => item.url)
          }
          .width('100%')
          .padding(AppTheme.spacing.lg)
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
        .backgroundColor(this.colors().surface)
        }
        .width('100%')
        .height('100%')
        .backgroundColor(this.colors().surface)
      }
    }
    .width('100%')
    .height('100%')
  }
}
