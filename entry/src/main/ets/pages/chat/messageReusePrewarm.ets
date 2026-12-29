import { IReusePool } from '@kit.ArkUI';
import { MessageEntry } from '../../store/MessageEntry';
import { AlbumGroup } from '../../util/collapseAlbums';
import { messageReuseScopePrefix } from '../../util/messageReusePool';
import { CHAT_PAGE_REUSE_ID_LEVEL, peekNextChatPageReuseScope, rowReuseId } from '../../util/rowReuseId';
import { stackOf } from '../../util/navStacks';
import { logW } from '../../util/log';
import { MessageBubbleRenderData, ReusableMessageBubble } from './ReusableMessageBubble';

// 避开冷启动首屏与 DrawnHomeWarmup（1000ms + 6×120ms ≈ 1720ms）的画笔预热窗口。
const PREWARM_DELAY_MS: number = 2400;
const PREWARM_REPEAT_TIMES: number = 2;

function createPrewarmMessage(id: number, outgoing: boolean, senderName: string): MessageEntry {
  return {
    id,
    rowId: id,
    isOutgoing: outgoing,
    senderName,
    senderTag: '',
    senderId: outgoing ? 1 : 2,
    senderIsUser: true,
    senderInitials: senderName !== '' ? 'A' : '',
    senderAvatarPath: '',
    date: 0,
    editDate: 0,
    contentType: 'text',
    text: ' ',
    photoFileId: 0,
    photoPath: '',
    photoProgress: 0,
    photoFailed: false,
    photoWidth: 0,
    photoHeight: 0,
    placeholderLabel: '',
    systemKind: '',
    systemType: '',
    systemUserIds: [],
    systemLinks: [],
    isUnsupportedMessage: false,
    isVideoChatStarted: false,
    replyToMessageId: 0,
    replySenderName: '',
    replyText: '',
    replyThumbPath: '',
    replyThumbSticker: false,
    replyDiceLayers: [],
    sendState: '',
    albumId: '',
    textEntities: [],
    inlineCustomEmojiIds: [],
    inlineCustomEmojiPaths: [],
    inlineCustomEmojiRepaint: [],
    forwardFrom: '',
    forwardChatId: 0,
    forwardOriginChatId: 0,
    forwardOriginMsgId: 0,
    forwardOriginUserId: 0,
    commentCount: 0,
    commentReplierIds: [],
    commentReplierAvatarPaths: [],
    linkSiteName: '',
    linkTitle: '',
    linkDescription: '',
    linkDescriptionEntities: [],
    linkPhotoFileId: 0,
    linkPhotoPath: '',
    linkPhotoWidth: 0,
    linkPhotoHeight: 0,
    linkPhotoProgress: 0,
    linkPhotoFailed: false,
    linkPhotoDownloadActive: false,
    linkPreviewType: '',
    linkUrl: '',
    reactions: [],
    inlineButtons: [],
    photoFullFileId: 0,
    photoFullPath: '',
    photoFullProgress: 0,
    photoFullFailed: false,
    videoFileId: 0,
    videoFileSize: 0,
    videoVariants: [],
    videoMimeType: '',
    videoFileName: '',
    videoDuration: 0,
    isAnimation: false,
    videoPath: '',
    videoProgress: 0,
    videoFailed: false,
    mediaDownloadActive: false,
    voiceWaveform: '',
    voiceListened: false,
    speechState: '',
    speechText: '',
    translatedText: '',
    translatedEntities: [],
    translatedLang: '',
    translationHidden: false,
    audioTitle: '',
    audioPerformer: '',
    photoMini: '',
    audioCoverMini: '',
    stickerFileId: 0,
    customEmojiId: '',
    stickerFormat: '',
    stickerUniqueId: '',
    stickerSetId: '',
    isEmojiSticker: false,
    stickerPath: '',
    stickerProgress: 0,
    stickerFailed: false,
    stickerDownloadActive: false,
    contactPhone: '',
    contactFirstName: '',
    contactLastName: '',
    contactVcard: '',
    contactUserId: 0,
    contactAvatarPath: '',
    locationLatitude: 0,
    locationLongitude: 0,
    locationAccuracy: 0,
    locationValid: false,
    locationLivePeriod: 0,
    locationExpiresIn: 0,
    locationHeading: 0,
    locationProximityRadius: 0,
    venueTitle: '',
    venueAddress: '',
    venueProvider: '',
    venueId: '',
    venueType: '',
    pollId: '',
    pollQuestion: '',
    pollDescription: '',
    pollOptions: [],
    pollTotalVoterCount: 0,
    pollIsAnonymous: false,
    pollIsQuiz: false,
    pollAllowMultiple: false,
    pollCorrectOptionId: -1,
    pollExplanation: '',
    pollOpenPeriod: 0,
    pollCloseDate: 0,
    pollIsClosed: false,
    pollVotePending: false,
    pollVoteError: '',
    diceEmoji: '',
    diceValue: 0,
    diceSuccessFrame: 0,
    diceHasFinalState: false,
    diceLayerFileIds: [],
    diceLayerPaths: [],
    gameId: '',
    gameShortName: '',
    gameTitle: '',
    gameDescription: '',
    gameText: '',
    paidMediaLocked: false,
    paidMediaStarCount: 0,
    paidMediaCount: 0,
    paidMediaKind: '',
    giftKind: '',
    giftTitle: '',
    giftValue: '',
    giftStatus: '',
    giftCode: '',
    giftRefunded: false,
    giveawayState: '',
    giveawayWinnerCount: 0,
    giveawayPrize: '',
    giveawayDescription: '',
    giveawaySelectionDate: 0,
    giveawayUnclaimedCount: 0,
    giveawayMessageId: 0,
    giveawayBoostedChatId: 0,
    giveawayRefunded: false,
    giveawayOnlyNewMembers: false
  };
}

function createPrewarmGroup(
  id: number,
  outgoing: boolean,
  showAvatar: boolean,
  showSenderName: boolean,
  senderName: string
): AlbumGroup {
  const head: MessageEntry = createPrewarmMessage(id, outgoing, senderName);
  return {
    key: `prewarm_${id}`,
    head,
    memberIds: [id],
    rowMemberIds: [id],
    photoPaths: [],
    photoMinis: [],
    photoFileIds: [],
    photoRatios: [],
    photoIsVideo: [],
    photoIsLive: [],
    photoProgress: [],
    photoFailed: [],
    videoFileIds: [],
    videoFileSizes: [],
    videoDurations: [],
    videoMimeTypes: [],
    inlineFileIds: [],
    inlineFileSizes: [],
    caption: '',
    captionEntities: [],
    dateLabel: '',
    showAvatar,
    showSenderName
  };
}

function createPrewarmRenderData(isGroup: boolean): MessageBubbleRenderData {
  return {
    contentWidth: 360,
    isGroup,
    isChannel: false,
    canReply: true,
    canReport: true,
    selectionActive: false,
    selectedMemberIds: [],
    chatId: 0,
    liveSharingId: 0,
    themeBubbleOut: '',
    showUnreadDivider: false,
    paidMediaPending: false,
    audioQueuePosition: 0,
    audioQueueLength: 0,
    audioHasPrevious: false,
    audioHasNext: false,
    playSlotKey: '',
    autoplayMuted: false,
    playSlotStartMs: 0,
    animationPaused: false,
    animationForcePlay: false,
    animationPlaybackFailed: false,
    editingActive: false,
    isPinnedMsg: false,
    liveGroupCallId: 0,
    animateIn: false,
    lightweightPlainText: true
  };
}

const PREWARM_IN_GROUP: AlbumGroup = createPrewarmGroup(1, false, false, false, '');
const PREWARM_OUT_GROUP: AlbumGroup = createPrewarmGroup(2, true, false, false, '');
const PREWARM_GROUP_IN_GROUP: AlbumGroup = createPrewarmGroup(3, false, true, true, 'A');

const PREWARM_PRIVATE_DATA: MessageBubbleRenderData = createPrewarmRenderData(false);
const PREWARM_GROUP_DATA: MessageBubbleRenderData = createPrewarmRenderData(true);

let activePrewarmScope: number = 0;
let lastPrewarmedScope: number = 0;

function prewarmReuseId(data: MessageBubbleRenderData, group: AlbumGroup): string {
  return messageReuseScopePrefix(activePrewarmScope) + rowReuseId(data, group, CHAT_PAGE_REUSE_ID_LEVEL);
}

@Builder
function prewarmCommonChatBubbles(): void {
  if (peekNextChatPageReuseScope() === activePrewarmScope && (stackOf('chat')?.size() ?? 0) === 0) {
    ReusableMessageBubble({
      group: PREWARM_IN_GROUP,
      data: PREWARM_PRIVATE_DATA
    }).reuse({ reuseId: (): string => prewarmReuseId(PREWARM_PRIVATE_DATA, PREWARM_IN_GROUP) });

    ReusableMessageBubble({
      group: PREWARM_OUT_GROUP,
      data: PREWARM_PRIVATE_DATA
    }).reuse({ reuseId: (): string => prewarmReuseId(PREWARM_PRIVATE_DATA, PREWARM_OUT_GROUP) });

    ReusableMessageBubble({
      group: PREWARM_GROUP_IN_GROUP,
      data: PREWARM_GROUP_DATA
    }).reuse({ reuseId: (): string => prewarmReuseId(PREWARM_GROUP_DATA, PREWARM_GROUP_IN_GROUP) });
  }
}

const PREWARM_BUILDER: WrappedBuilder<[]> = wrapBuilder(prewarmCommonChatBubbles);

// 主界面静止空闲后利用 API 26 IReusePool.preRender 在 Idle Task 中为下一个待分配会话
// 预热 3 个高频纯文本气泡桶（各 2 个实例，共 6 个气泡壳）。
export function schedulePrewarmNextChatScope(pool: IReusePool): () => void {
  let timer: number = setTimeout((): void => {
    timer = -1;
    if ((stackOf('chat')?.size() ?? 0) > 0) {
      return;
    }
    const scope: number = peekNextChatPageReuseScope();
    if (scope === lastPrewarmedScope) {
      return;
    }
    lastPrewarmedScope = scope;
    activePrewarmScope = scope;
    pool.preRender(PREWARM_BUILDER, PREWARM_REPEAT_TIMES).catch((err: Error): void => {
      logW('[ReusePool] preRender failed', err);
    });
  }, PREWARM_DELAY_MS);

  return (): void => {
    if (timer !== -1) {
      clearTimeout(timer);
      timer = -1;
    }
  };
}
