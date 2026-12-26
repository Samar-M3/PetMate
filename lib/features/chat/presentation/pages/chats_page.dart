import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../home/data/models/connection_request_model.dart';
import '../../../home/presentation/providers/requests_provider.dart';
import '../../../home/presentation/widgets/intro_message_sheet.dart';
import '../../data/models/all_connection_item.dart';
import '../../data/models/match_conversation_model.dart';
import '../../data/repositories/chat_repository.dart';
import '../../domain/entities/chat_entities.dart';
import '../providers/chat_provider.dart';
import '../providers/chat_settings_provider.dart';
import '../providers/connections_provider.dart';
import '../widgets/chat_filter_tabs.dart';
import '../widgets/chat_privacy_settings_sheet.dart';
import '../widgets/date_separator.dart';
import '../widgets/incoming_request_tile.dart';
import '../widgets/matched_pair_avatar.dart';
import '../widgets/message_status_widget.dart';
import '../widgets/outgoing_request_tile.dart';

// Design tokens
const _primaryTeal = Color(0xFF0B625B);
const _coralAccent = Color(0xFFE8795B);
const _warmIvory = Color(0xFFF8F6F0);
const _charcoalText = Color(0xFF26332F);
const _mutedText = Color(0xFF7B8880);
const _softBorder = Color(0xFFE5E8E2);

class ChatsPage extends ConsumerStatefulWidget {
  const ChatsPage({super.key});

  @override
  ConsumerState<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends ConsumerState<ChatsPage>
    with WidgetsBindingObserver {
  ChatFilterTab _selectedTab = ChatFilterTab.active;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(outgoingRequestsProvider.notifier).loadOutgoingRequests();
      _markPendingDeliveries(
        ref.read(firestoreConversationsStreamProvider).value,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final firestoreAsync = ref.read(firestoreConversationsStreamProvider);
      if (firestoreAsync.hasError) {
        ref.invalidate(firestoreConversationsStreamProvider);
      } else {
        _markPendingDeliveries(firestoreAsync.value);
      }
    }
  }

  void _markPendingDeliveries(List<FirestoreConversation>? convs) {
    if (!mounted || convs == null) return;
    final myUid = ref.read(currentFirebaseUidProvider);
    if (myUid.isEmpty) return;

    final repo = ref.read(chatRepositoryProvider);
    for (final conv in convs) {
      if (!conv.participantUids.contains(myUid)) continue;
      if (conv.status != 'ACTIVE') continue;
      final lastMsgAt = conv.lastMessageAt;
      if (lastMsgAt == null ||
          conv.lastMessageSenderUid == null ||
          conv.lastMessageSenderUid == myUid) {
        continue;
      }
      final myDelivered = conv.deliveredAtFor(myUid);
      if (myDelivered == null || lastMsgAt.isAfter(myDelivered)) {
        repo.markDelivered(conv.matchId, myUid, lastMessageAt: lastMsgAt);
      }
    }
  }

  void _onTabSelected(ChatFilterTab tab) {
    setState(() => _selectedTab = tab);
    if (tab == ChatFilterTab.liked) {
      ref
          .read(outgoingRequestsProvider.notifier)
          .loadOutgoingRequests(refresh: true);
    } else if (tab == ChatFilterTab.all) {
      ref.invalidate(allConnectionsProvider);
      ref.read(requestsProvider.notifier).loadRequests(refresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mark delivery watermark for all active conversations while on ChatsPage
    ref.listen<AsyncValue<List<FirestoreConversation>>>(
      firestoreConversationsStreamProvider,
      (_, next) {
        _markPendingDeliveries(next.value);
      },
    );

    final requestsState = ref.watch(requestsProvider);
    final pendingCount = requestsState.pendingCount;

    return Scaffold(
      backgroundColor: _warmIvory,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chats',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: _charcoalText,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Your conversations',
                        style: TextStyle(
                          fontSize: 13,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.shield_outlined,
                      color: _mutedText,
                      size: 21,
                    ),
                    tooltip: 'Chat privacy',
                    onPressed: () => showChatPrivacySettingsSheet(context),
                  ),
                ],
              ),
            ),

            // Filter pills
            ChatFilterTabs(
              selectedTab: _selectedTab,
              onTabSelected: _onTabSelected,
              incomingRequestsCount: pendingCount,
            ),
            const SizedBox(height: 12),

            // Tab content
            Expanded(
              child: switch (_selectedTab) {
                ChatFilterTab.active => _buildActiveTab(context),
                ChatFilterTab.liked => _buildLikedTab(context),
                ChatFilterTab.all => _buildAllTab(context),
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACTIVE TAB
  // ---------------------------------------------------------------------------

  Widget _buildActiveTab(BuildContext context) {
    final conversationsState = ref.watch(chatConversationsProvider);

    if (conversationsState.isLoading &&
        conversationsState.conversations.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryTeal),
      );
    }

    if (conversationsState.errorMessage != null &&
        conversationsState.conversations.isEmpty) {
      return _buildErrorView(
        message: 'Failed to load chats: ${conversationsState.errorMessage}',
        onRetry: () =>
            ref.read(chatConversationsProvider.notifier).loadConversations(),
      );
    }

    final conversations = conversationsState.conversations;
    if (conversations.isEmpty) {
      return _buildEmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'No active chats yet',
        subtitle:
            'When a pet owner accepts your request or you accept theirs, your conversation will appear here.',
      );
    }

    final syncBanner = conversationsState.syncErrorMessage != null
        ? Material(
            color: const Color(0xFFFFF4E5),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.sync_problem_rounded,
                    size: 16,
                    color: _coralAccent,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Reconnecting to live chat updates...',
                      style: TextStyle(fontSize: 12, color: _charcoalText),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(chatConversationsProvider.notifier)
                        .loadConversations(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 28),
                    ),
                    child: const Text(
                      'Retry',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _primaryTeal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        : null;

    return Column(
      children: [
        ?syncBanner,
        Expanded(
          child: RefreshIndicator(
            color: _primaryTeal,
            onRefresh: () => ref
                .read(chatConversationsProvider.notifier)
                .loadConversations(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                top: 4,
                bottom: 24 + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: conversations.length,
              separatorBuilder: (_, _) => const Divider(
                height: 1,
                indent: 76,
                endIndent: 20,
                color: _softBorder,
              ),
              itemBuilder: (context, index) =>
                  _buildConversationTile(context, conversations[index]),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // LIKED TAB (Outgoing Requests)
  // ---------------------------------------------------------------------------

  Widget _buildLikedTab(BuildContext context) {
    final outgoingState = ref.watch(outgoingRequestsProvider);

    if (outgoingState.isLoading && outgoingState.requests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryTeal),
      );
    }

    if (outgoingState.errorMessage != null && outgoingState.requests.isEmpty) {
      return _buildErrorView(
        message: outgoingState.errorMessage!,
        onRetry: () => ref
            .read(outgoingRequestsProvider.notifier)
            .loadOutgoingRequests(refresh: true),
      );
    }

    final requests = outgoingState.requests;
    if (requests.isEmpty) {
      return _buildEmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'No liked pets yet',
        subtitle:
            'Pets you like in Discover will appear here so you can track requests or add an introductory message.',
      );
    }

    return RefreshIndicator(
      color: _primaryTeal,
      onRefresh: () => ref
          .read(outgoingRequestsProvider.notifier)
          .loadOutgoingRequests(refresh: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          top: 4,
          bottom: 24 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: requests.length,
        separatorBuilder: (_, _) => const Divider(
          height: 1,
          indent: 76,
          endIndent: 20,
          color: _softBorder,
        ),
        itemBuilder: (context, index) {
          final req = requests[index];
          return OutgoingRequestTile(
            request: req,
            onTap: () => _handleOutgoingTap(req),
            onAddOrEditIntro:
                req.isPending ? () => _openIntroComposerForOutgoing(req) : null,
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ALL TAB (Combined Active + Incoming + Outgoing)
  // ---------------------------------------------------------------------------

  Widget _buildAllTab(BuildContext context) {
    final allAsync = ref.watch(allConnectionsProvider);
    final conversationsState = ref.watch(chatConversationsProvider);

    // Build quick lookup of live Firestore-enriched conversations
    final liveConvMap = {
      for (final c in conversationsState.conversations) c.matchId: c,
    };

    return allAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: _primaryTeal),
      ),
      error: (err, _) => _buildErrorView(
        message: 'Failed to load connections: $err',
        onRetry: () => ref.invalidate(allConnectionsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return _buildEmptyState(
            icon: Icons.pets_rounded,
            title: 'No connections yet',
            subtitle:
                'Your active chats, incoming requests, and liked pets will all appear here.',
          );
        }

        return RefreshIndicator(
          color: _primaryTeal,
          onRefresh: () async {
            ref.invalidate(allConnectionsProvider);
            await ref
                .read(chatConversationsProvider.notifier)
                .loadConversations();
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              top: 4,
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(
              height: 1,
              indent: 76,
              endIndent: 20,
              color: _softBorder,
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              switch (item.itemType) {
                case AllConnectionItemType.activeChat:
                  final match = item.match;
                  if (match == null) return const SizedBox.shrink();
                  final enriched = liveConvMap[match.matchId] ?? match;
                  return _buildConversationTile(context, enriched);

                case AllConnectionItemType.incomingRequest:
                  final req = item.incomingRequest;
                  if (req == null) return const SizedBox.shrink();
                  return IncomingRequestTile(
                    request: req,
                    onTap: () => _openIncomingRequest(req),
                  );

                case AllConnectionItemType.outgoingRequest:
                  final req = item.outgoingRequest;
                  if (req == null) return const SizedBox.shrink();
                  return OutgoingRequestTile(
                    request: req,
                    onTap: () => _handleOutgoingTap(req),
                    onAddOrEditIntro: req.isPending
                        ? () => _openIntroComposerForOutgoing(req)
                        : null,
                  );
              }
            },
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // NAVIGATION & ACTIONS
  // ---------------------------------------------------------------------------

  void _openIncomingRequest(ConnectionRequestModel req) {
    context.push('/request/${req.id}', extra: req).then((_) {
      ref.invalidate(allConnectionsProvider);
      ref.read(requestsProvider.notifier).loadRequests(refresh: true);
    });
  }

  void _handleOutgoingTap(OutgoingRequestModel req) {
    if (req.isAccepted && req.matchId != null && req.matchId!.isNotEmpty) {
      context.push('/chat/${req.matchId}');
      return;
    }

    if (!req.isPending) {
      context.push('/pet/${req.receiverPetId}');
      return;
    }

    _showPendingOutgoingSheet(req);
  }

  void _openIntroComposerForOutgoing(OutgoingRequestModel req) {
    showIntroMessageSheet(
      context: context,
      petName: req.receiverPetName,
      petImageUrl: req.receiverPetImageUrl,
      initialMessage: req.initialMessage,
      onSend: (msg) async {
        await ref
            .read(outgoingRequestsProvider.notifier)
            .updateIntroMessage(requestId: req.id, message: msg);
      },
    ).then((saved) {
      if (saved != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Introductory message saved for ${req.receiverPetName}'),
            backgroundColor: _primaryTeal,
          ),
        );
      }
    });
  }

  void _showPendingOutgoingSheet(OutgoingRequestModel req) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _warmIvory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _softBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Request to ${req.receiverPetName}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: _charcoalText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Waiting for ${req.receiverOwnerName} to respond',
                  style: const TextStyle(
                    fontSize: 13,
                    color: _mutedText,
                  ),
                ),
                if (req.hasInitialMessage) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _softBorder),
                    ),
                    child: Text(
                      req.initialMessage!,
                      style: const TextStyle(
                        fontSize: 14,
                        color: _charcoalText,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    _openIntroComposerForOutgoing(req);
                  },
                  icon: const Icon(Icons.edit_note_rounded, size: 20),
                  label: Text(
                    req.hasInitialMessage
                        ? 'Edit introductory message'
                        : 'Add introductory message',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryTeal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          context.push('/pet/${req.receiverPetId}');
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _charcoalText,
                          side: const BorderSide(color: _softBorder),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('View pet'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.of(sheetCtx).pop();
                          try {
                            await ref
                                .read(outgoingRequestsProvider.notifier)
                                .cancelRequest(req.id);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Connection request cancelled'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to cancel: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: BorderSide(
                            color: Colors.red.withValues(alpha: 0.4),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel request'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED TILE & EMPTY/ERROR HELPERS
  // ---------------------------------------------------------------------------

  Widget _buildConversationTile(
    BuildContext context,
    MatchConversationModel conv,
  ) {
    final timeStr = conv.lastMessageTime != null
        ? formatChatListTimestamp(conv.lastMessageTime!)
        : formatChatListTimestamp(conv.matchedAt);

    return InkWell(
      onTap: () {
        context.push('/chat/${conv.matchId}');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            MatchedPairAvatar(
              petImageUrl: conv.otherPet.imageUrl,
              petName: conv.otherPet.name,
              ownerImageUrl: conv.otherOwner.imageUrl,
              ownerName: conv.otherOwner.name,
              size: 54,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${conv.otherPet.name} \u2022 ${conv.otherOwner.name}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: conv.unreadCount > 0
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: _charcoalText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 11,
                          color: conv.unreadCount > 0
                              ? _coralAccent
                              : _mutedText,
                          fontWeight: conv.unreadCount > 0
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: _buildConversationPreview(conv),
                      ),
                      if (conv.unreadCount > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          constraints: const BoxConstraints(minWidth: 20),
                          height: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: const BoxDecoration(
                            color: _coralAccent,
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            conv.unreadCount > 99 ? '99+' : '${conv.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationPreview(MatchConversationModel conv) {
    final myUid = ref.watch(currentFirebaseUidProvider);
    final isMyLastMessage =
        conv.hasRealMessage &&
        conv.lastMessageSenderUid == myUid &&
        myUid.isNotEmpty;

    final rawSnippet = (conv.lastMessage ?? '').trim();
    final snippet = rawSnippet.isNotEmpty
        ? rawSnippet
        : (conv.lastMessageType == 'media'
              ? 'Photo'
              : 'Tap to start chatting...');
    final isDeletedPreview = snippet == 'This message was deleted';
    final isMediaPreview = conv.lastMessageType == 'media' && !isDeletedPreview;
    final isVideoPreview =
        isMediaPreview && snippet.toLowerCase().contains('video');

    final textWidget = Text(
      snippet,
      style: TextStyle(
        fontSize: 13,
        fontStyle: isDeletedPreview ? FontStyle.italic : FontStyle.normal,
        color: isDeletedPreview
            ? _mutedText
            : (conv.unreadCount > 0 ? _charcoalText : _mutedText),
        fontWeight: (conv.unreadCount > 0 && !isDeletedPreview)
            ? FontWeight.w600
            : FontWeight.normal,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    if (!isMyLastMessage && !isMediaPreview) {
      return textWidget;
    }

    final readReceipts = ref.watch(readReceiptsSettingProvider);
    final listStatus = isMyLastMessage
        ? computeTimestampMessageStatus(
            messageTime: conv.lastMessageTime,
            otherDeliveredAt: conv.otherDeliveredAt,
            otherSeenAt: conv.otherSeenAt,
            isPending: conv.isLastMessagePending,
            readReceiptsEnabled: readReceipts,
          )
        : null;

    return Row(
      children: [
        if (listStatus != null) ...[
          MessageStatusWidget(status: listStatus, size: 14),
          const SizedBox(width: 4),
        ],
        if (isMediaPreview) ...[
          Icon(
            isVideoPreview
                ? Icons.videocam_outlined
                : Icons.photo_outlined,
            size: 15,
            color: conv.unreadCount > 0 ? _charcoalText : _mutedText,
          ),
          const SizedBox(width: 4),
        ],
        Expanded(child: textWidget),
      ],
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 40,
              color: _mutedText.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _charcoalText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: _mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView({
    required String message,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 36,
              color: _mutedText.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: _mutedText,
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: _primaryTeal,
              ),
              child: const Text(
                'Try again',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
