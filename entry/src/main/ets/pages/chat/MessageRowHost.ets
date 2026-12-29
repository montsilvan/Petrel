import { MessageRowClock, messageRowNeedsClock } from '../../util/messageRowClock';
import { AlbumGroup } from '../../util/collapseAlbums';
import { CHAT_PAGE_REUSE_ID_LEVEL, rowReuseId } from '../../util/rowReuseId';
import { messageReuseScopePrefix } from '../../util/messageReusePool';
import {
  MessageBubbleActions, MessageBubbleRenderData, ReusableMessageBubble
} from './ReusableMessageBubble';

// Repeat 与 @ReusableV2 之间的薄壳，使用已准备的 data 与当前 group 计算复用桶。
//
// 【为什么必须有它】官方《@ReusableV2装饰器》的使用限制原话：
//   「V2 的复用组件当前不支持直接用于 Repeat 的 template 中，
//     但是可以用在 template 中的 V2 自定义组件中。」
// 配套示例给的正确结构是 template → ListItem → Column → **普通 V2 组件** →
// V2 复用组件。而本项目此前是 each → ListItem → … → ReusableMessageBubble
// 直接暴露在 Repeat 之下，正处在文档说"不支持"的形状里——2026-09-10 那一整轮
// "消息重复 / 相册变文本 / 不该有图却有图"很可能就是它（见
// util 侧的排查记录）。
//
// 参数原样透传，不另建准备缓存；复用桶继续调用统一的 rowReuseId 算法。
//
// 【reuseId 挂在这一层里面】内层气泡的复用分档照旧由 rowReuseId 决定，
// 使用调用方已经准备的参数——放在这里而不是外面，是为了让 Repeat 看到的
// 直接子节点是普通 V2 组件。
@ComponentV2
export struct MessageRowHost {
  @Require @Param group: AlbumGroup;
  @Require @Param clock: MessageRowClock;
  @Require @Param data: MessageBubbleRenderData;
  @Require @Param actions: MessageBubbleActions;
  @Require @Param reusePageScope: number;

  // @ReusableV2 用 .reuse({ reuseId }) 传入动态复用桶 id。
  // 底线与 targetSdkVersion 均为 API 26.0.0，非字面量 reuseId 回调原生生效，
  // 不会降级为统一的 'ReusableMessageBubble'。
  //
  // 行的复用桶 id。**必须每次现算，不能跟着 prepared 一起缓存。**
  //
  // 【2026-09-11 回归，1.4.7 已发】用户报「点表情回复要退出重进才显示；已经有
  // 表情行的则不用」。根因就在这里：
  //   · rowReuseId 的中档桶里有 `hasReactionBar(msg) ? 'reactions' : 'no-reactions'`
  //     ——有没有表情行**是结构的一部分**，0→1 必须换桶（1→2 不换，所以那种
  //     情况一直是好的）。
  //   · 而 prepared 的 cacheKey 以 rowKeyOf(g) 打头，它走的是 rowIdentity
  //     （`message_${rowId}`），**不含 mutableSig**。加第一个表情时 cacheKey
  //     一个字不变 ⇒ 命中缓存 ⇒ reuseId 被冻在 'no-reactions' 那一档 ⇒ 框架
  //     发一个没有表情行的壳过来。
  // 当时把 rowReuseId 一起缓存仅省下一次计算，却造成了结构错配。
  // 此处读取当前 group 并现算 reuseId，避免重新调用页面的行准备函数，也不缓存桶 id。
  private bubbleReuseId(): string {
    return messageReuseScopePrefix(this.reusePageScope) +
      rowReuseId(this.data, this.group, CHAT_PAGE_REUSE_ID_LEVEL);
  }

  private rowNowSec(): number {
    // Branch before reading @Trace: ordinary incoming rows must not register
    // a clock dependency just to forward a value that their body never uses.
    return messageRowNeedsClock(this.group.head) ? this.clock.nowSec : 0;
  }

  build() {
    ReusableMessageBubble({
      group: this.group,
      nowSec: this.rowNowSec(),
      data: this.data,
      actions: this.actions
    }).reuse({ reuseId: (): string => this.bubbleReuseId() });
  }
}
