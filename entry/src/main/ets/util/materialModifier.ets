import { MATERIAL_EPOCH, OverlaySurface, immersiveMaterialAvailable, overlayMaterial } from './overlayMaterial';

// systemMaterial 属性的统一出口（底线 API 26.0.0，instance.systemMaterial 始终可用）。
// 没有材质（厚度调到「关闭」、省电、面不参与材质）时传 undefined 清除上一次挂载。
export class SurfaceMaterialModifier implements AttributeModifier<CommonAttribute> {
  private readonly surface: OverlaySurface;
  private readonly enabled: boolean;
  // flat：材质只留滤镜/底色/圆角，去掉外投阴影（输入栏那种「贴在内容底下」的画布用）。
  private readonly flat: boolean;

  constructor(surface: OverlaySurface, enabled: boolean = true, flat: boolean = false) {
    this.surface = surface;
    this.enabled = enabled;
    this.flat = flat;
  }

  applyNormalAttribute(instance: CommonAttribute): void {
    if (!immersiveMaterialAvailable()) {
      return;
    }
    if (!this.enabled) {
      instance.systemMaterial(undefined); // 从开到关也要清，不然气泡离屏后材质还挂着
      return;
    }
    // 没有材质（厚度调到「关闭」、省电、这个面不参与材质）时必须显式清掉：
    // 修饰器会在同一个节点上反复跑，不清的话上一次挂上的材质就一直留在那儿
    // ——用户把厚度关掉后 dock 还是玻璃，就是这个原因。
    instance.systemMaterial(overlayMaterial(this.surface, this.flat));
  }
}

const cache: Map<string, SurfaceMaterialModifier> = new Map<string, SurfaceMaterialModifier>();

export function materialModifier(surface: OverlaySurface): SurfaceMaterialModifier {
  return materialModifierWhen(surface, true);
}

// Transition-heavy destinations can build a flat first frame and enable the
// material after onShown. Keep both variants cached so a state-driven rebuild
// does not allocate another modifier for every surface.
// 缓存按 MATERIAL_EPOCH 分代：epoch 一变就换一批新实例。ArkUI 对同一个修饰器
// 实例不一定重新 apply，用户改了厚度/关闭材质时 dock 就是这样卡在旧材质上的。
let cachedEpoch: number = -1;

export function materialModifierWhen(surface: OverlaySurface, enabled: boolean, flat: boolean = false): SurfaceMaterialModifier {
  const epoch: number = AppStorage.get<number>(MATERIAL_EPOCH) ?? 0;
  if (epoch !== cachedEpoch) {
    cache.clear();
    cachedEpoch = epoch;
  }
  const key: string = `${surface}:${enabled ? 'on' : 'off'}:${flat ? 'flat' : 'full'}`;
  const hit = cache.get(key);
  if (hit !== undefined) {
    return hit;
  }
  const built = new SurfaceMaterialModifier(surface, enabled, flat);
  cache.set(key, built);
  return built;
}
