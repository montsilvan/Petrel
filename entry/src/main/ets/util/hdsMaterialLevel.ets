// 「用户的光感档位」→「HDS 的 MaterialLevel 枚举」的唯一转换点。
//
// 拆成单独一个文件，供标题栏（HdsNavigation 的 TitleBarStyleOptions）和
// 底栏（HdsTabs 的 barFloatingStyle）共用；数值下标由纯文件 materialTuning 计算。

import { hdsMaterial, SystemMaterialParams } from '@kit.UIDesignKit';
import {
  HDS_LEVEL_EXQUISITE, HDS_LEVEL_GENTLE, HDS_LEVEL_SMOOTH
} from './materialTuning';

export function hdsLevelEnum(index: number): hdsMaterial.MaterialLevel {
  if (index === HDS_LEVEL_EXQUISITE) {
    return hdsMaterial.MaterialLevel.EXQUISITE;
  }
  if (index === HDS_LEVEL_GENTLE) {
    return hdsMaterial.MaterialLevel.GENTLE;
  }
  if (index === HDS_LEVEL_SMOOTH) {
    return hdsMaterial.MaterialLevel.SMOOTH;
  }
  return hdsMaterial.MaterialLevel.ADAPTIVE;
}

// materialType 按栏动不动分：官方样例里**滚动模糊开着的栏用 ADAPTIVE(100)、
// enableScrollEffect:false 的静态栏用 IMMERSIVE(101)**（Spatialization 样例的
// MainPage/AdaptiveTabView 是前者，DetailView/ToolBarListView 是后者）。
export function hdsMaterialEffect(levelIndex: number, immersive: boolean = false): SystemMaterialParams {
  return {
    materialType: immersive ? hdsMaterial.MaterialType.IMMERSIVE : hdsMaterial.MaterialType.ADAPTIVE,
    materialLevel: hdsLevelEnum(levelIndex)
  };
}
