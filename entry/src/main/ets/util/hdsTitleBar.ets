// HDS 导航标题栏的滚动模糊档位与材质配置（底线 API 26.0.0，直接使用 IMMERSIVE_GRADIENT_BLUR）。

import { LengthMetrics } from '@kit.ArkUI';
import {
  BlurStrategy, HdsNavigationTitleBarStyle, ScrollEffectType, SystemMaterialParams,
  TitleBarStyleOptions
} from '@kit.UIDesignKit';
import { hdsMaterialEffect } from './hdsMaterialLevel';
import { hdsMaterialLevelIndex, materialOff } from './overlayMaterial';

export function titleScrollEffectType(): ScrollEffectType {
  return ScrollEffectType.IMMERSIVE_GRADIENT_BLUR;
}

// 模糊从滚动多少距离开始生效、到多少距离完全生效。官方示例用的是 0 → 20vp，
// 抽成常量是为了各页面口径一致：同一个应用里两个页面的标题栏在不同滚动距离上
// 变实，看着像 bug。
export const TITLE_BLUR_START_VP: number = 0;
export const TITLE_BLUR_END_VP: number = 20;

// 标题栏的沉浸光感（官方《沉浸光感》「整体框架适配」：HDS 组件通过
// systemMaterialEffect 一个属性即可，且始终跟随最新规范）。
// 用户把材质厚度调到「关闭」时不给：那个开关的语义是"所有面都不要材质"。
function titleMaterialEffect(immersive: boolean): SystemMaterialParams | undefined {
  if (materialOff()) {
    return undefined;
  }
  return hdsMaterialEffect(hdsMaterialLevelIndex(), immersive);
}

// material：这条栏有没有配 systemMaterialEffect。**菜单/返回按钮的底色要看它**：
// 材质的视觉层级在 backgroundColor **之下**（官方《沉浸光感常见问题》），铺一层
// 不透明的 surface_alt 就等于把系统那层玻璃整个盖死，只剩一颗实色圆胶囊——
// overlayMaterial.overlayGlassFill 里记着同一条，这里同一个道理。材质不在（API 23
// 以下、设备不支持、用户把厚度关掉）时仍然是原来的实底胶囊。
function barStyle(background: ResourceColor, mainTitleColor: ResourceColor,
  material: boolean): HdsNavigationTitleBarStyle {
  const chipFill: ResourceColor = material ? Color.Transparent : $r('app.color.surface_alt');
  return {
    backgroundStyle: { backgroundColor: background },
    contentStyle: {
      titleStyle: {
        mainTitleColor: mainTitleColor,
        subTitleColor: $r('app.color.text_secondary')
      },
      menuStyle: {
        backgroundColor: chipFill,
        iconColor: $r('app.color.text_primary')
      },
      backIconStyle: {
        backgroundColor: chipFill,
        iconColor: $r('app.color.text_primary')
      }
    }
  };
}

// mainTitleColor：首页把应用名染成强调色，其它页默认正文色。
// scrollEffect=false：**滑动时整条栏一动不动**——不随滚动量爬升模糊、也不换
// 背板。观感全部由材质提供（因此 materialType 换成 IMMERSIVE，见
// hdsMaterialEffect 的注释）。会话页用的是这一档：那一页的列表是贴底锚定的，
// 用户往上滑是在翻历史，栏跟着变反而碍事。
export function titleBarStyle(background: ResourceColor,
  mainTitleColor: ResourceColor = $r('app.color.text_primary'),
  scrollEffect: boolean = true,
  glass: boolean = true): TitleBarStyleOptions {
  // 只算一次：它同时决定 systemMaterialEffect 和按钮底色要不要让位。
  // glass=false：整条栏不要任何玻璃——不挂 systemMaterialEffect、blurStrategy 钉
  // DISABLE、图标/按钮回到实底胶囊。首页会话列表用这一档：那条列表自己在顶部做
  // linearGradientBlur，栏再叠一层系统材质就会变成「两条模糊带上下串着」。
  const material: SystemMaterialParams | undefined =
    glass ? titleMaterialEffect(!scrollEffect) : undefined;
  return {
    scrollEffectOpts: {
      enableScrollEffect: scrollEffect,
      // 有 IMMERSIVE_GRADIENT_BLUR（API 23+）就用，没有退到 GRADIENT_BLUR。
      scrollEffectType: titleScrollEffectType(),
      blurEffectiveStartOffset: LengthMetrics.vp(TITLE_BLUR_START_VP),
      blurEffectiveEndOffset: LengthMetrics.vp(TITLE_BLUR_END_VP)
    },
    // **静止时不透明，滚过阈值后才变玻璃——这是 HDS 的既定模型，不是 bug。**
    //
    // 官方示例里 originalStyle 的背景就是不透明的 ohos_id_color_background，
    // 只有 scrollEffectStyle 才是 ..._transparent。模糊是"内容滑到标题栏底下"
    // 这件事的表现，内容还没滑上来的时候没有东西可透，自然也就不该透。
    //
    // 曾经把静止态也改成透明、并额外加了 systemMaterialEffect 与 blurStrategy
    // ——那两项官方示例里根本没有。结果是两套机制打架：材质要自己的背板，
    // scrollEffect 要按滚动量换背板，最后整块发实，反而比不加还糟。剥回官方
    // 形状之后，滚动时的渐变模糊才是干净的。
    originalStyle: barStyle(background, mainTitleColor, material !== undefined),
    scrollEffectStyle: barStyle(Color.Transparent, mainTitleColor, material !== undefined),
    // **这次只加这一项，背板一个字没动。** 上一次失败是三改齐上（originalStyle
    // 改透明 + systemMaterialEffect + blurStrategy），分不清是谁的锅。官方样例
    // 里连 originalStyle / scrollEffectStyle 都不设、背板整个交给材质——那是
    // 下一步要单独试的，先看这一刀本身够不够。
    systemMaterialEffect: material,
    // **模糊恒定，不随滑动变弱。**
    //
    // BlurStrategy 三档 ENABLE(0) / DISABLE(1) / ADAPTIVE(2)，不给时走的是
    // 自适应——系统按性能/滚动状态自己把模糊调弱，用户报的「滑动的时候会变弱」
    // 就是它。ENABLE 是钉死。
    //
    // 这个枚举和字段都是 6.0.0(20)，**不需要版本闸**（和 systemMaterialEffect
    // 那两个 23+ 的枚举不同）。
    //
    // 历史注记：blurStrategy 在上一次失败的尝试里出现过，但那次是三改齐上
    // （originalStyle 改透明 + 材质 + 它），分不清是谁的锅。这次背板没动，
    // 只加这一项。
    //
    // 静态栏（scrollEffect=false，会话页）同样钉死，**别再给它开特判**（2026-09-15 回退）：ENABLE 不是
    // 「叠在材质上的第二层模糊」，它就是这条栏的毛玻璃本身。不给 = 走默认的 ADAPTIVE，系统会判成不模糊
    // （87778879 实测过）；systemMaterialEffect 只有 materialType / materialLevel，自己画不出可读的玻璃，
    // 结果整条栏只剩 ChatHeader 胶囊的自绘玻璃。静态栏若再「发实」，该调的是 materialType
    // （hdsMaterialLevel 的 IMMERSIVE / ADAPTIVE）或按官方样例撤掉 originalStyle / scrollEffectStyle，不是这一项。
    // glass=false 时这一项也要关掉：ENABLE 就是这条栏的毛玻璃本身，留着它
    // 一样会在标题区糊出一条带子。
    blurStrategy: glass ? BlurStrategy.ENABLE : BlurStrategy.DISABLE
  };
}
