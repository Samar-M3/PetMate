import 'package:cloud_firestore/cloud_firestore.dart';

// ---------------------------------------------------------------------------
// Message Status Ticks
// ---------------------------------------------------------------------------

enum MessageStatus {
  pending('Pending'),
  sent('Sent'),
  delivered('Delivered'),
  read('Read'),
  failed('Failed');

  final String label;
  const MessageStatus(this.label);
}

/// Computes the delivery and read status of a sent message.
MessageStatus computeMessageStatus({
  required FirestoreMessage message,
  required FirestoreConversation? conversation,
  required String myUid,
  required String otherUid,
  bool readReceiptsEnabled = true,
}) {
  if (message.senderUid != myUid) {
    return MessageStatus.sent;
  }

  if (message.isPending ||
      message.id.startsWith('temp_') ||
      message.id.startsWith('pending_')) {
    return MessageStatus.pending;
  }

  if (conversation == null) {
    return MessageStatus.sent;
  }

  return computeTimestampMessageStatus(
    messageTime: message.createdAt,
    otherDeliveredAt: conversation.deliveredAtFor(otherUid),
    otherSeenAt: conversation.seenAtFor(otherUid),
    readReceiptsEnabled: readReceiptsEnabled,
  );
}

/// Computes sent/delivered/read status from timestamps alone (e.g. for chat list previews).
MessageStatus computeTimestampMessageStatus({
  required DateTime? messageTime,
  required DateTime? otherDeliveredAt,
  required DateTime? otherSeenAt,
  bool isPending = false,
  bool readReceiptsEnabled = true,
}) {
  if (isPending) {
    return MessageStatus.pending;
  }
  if (messageTime == null) {
    return MessageStatus.sent;
  }
  if (readReceiptsEnabled &&
      otherSeenAt != null &&
      !messageTime.isAfter(otherSeenAt)) {
    return MessageStatus.read;
  }
  if (otherDeliveredAt != null && !messageTime.isAfter(otherDeliveredAt)) {
    return MessageStatus.delivered;
  }
  return MessageStatus.sent;
}

// ---------------------------------------------------------------------------
// Reply-To snapshot stored with a message
// ---------------------------------------------------------------------------

class ReplyToData {
  final String messageId;
  final String senderUid;
  final String type;
  final String preview;

  const ReplyToData({
    required this.messageId,
    required this.senderUid,
    required this.type,
    required this.preview,
  });

  factory ReplyToData.fromMap(Map<String, dynamic> map) {
    return ReplyToData(
      messageId: map['messageId'] as String? ?? '',
      senderUid: map['senderUid'] as String? ?? '',
      type: map['type'] as String? ?? 'text',
      preview: map['preview'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'messageId': messageId,
    'senderUid': senderUid,
    'type': type,
    'preview': preview,
  };
}

// ---------------------------------------------------------------------------
// Media item within a media message
// ---------------------------------------------------------------------------

class MediaItem {
  final String kind; // 'image' | 'video'
  final String publicId;
  final String? url;
  final String format;
  final int bytes;
  final int width;
  final int height;
  final double? durationSeconds;
  final String? thumbnailPublicId;

  const MediaItem({
    required this.kind,
    required this.publicId,
    this.url,
    required this.format,
    required this.bytes,
    required this.width,
    required this.height,
    this.durationSeconds,
    this.thumbnailPublicId,
  });

  bool get isVideo => kind == 'video';
  bool get isImage => kind == 'image';

  bool get hasValidRemoteUrl =>
      url != null &&
      url!.trim().isNotEmpty &&
      (url!.trim().startsWith('https://') || url!.trim().startsWith('http://'));

  double? get aspectRatio =>
      (width > 0 && height > 0) ? width / height : null;

  factory MediaItem.fromMap(Map<String, dynamic> map) {
    final rawUrl = (map['url'] as String?)?.trim();
    return MediaItem(
      kind: map['kind'] as String? ?? 'image',
      publicId: map['publicId'] as String? ?? '',
      url: (rawUrl != null && rawUrl.isNotEmpty) ? rawUrl : null,
      format: map['format'] as String? ?? '',
      bytes: (map['bytes'] as num?)?.toInt() ?? 0,
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      durationSeconds: (map['durationSeconds'] as num?)?.toDouble(),
      thumbnailPublicId: map['thumbnailPublicId'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'kind': kind,
    'publicId': publicId,
    if (url != null && url!.isNotEmpty) 'url': url,
    'format': format,
    'bytes': bytes,
    'width': width,
    'height': height,
    if (durationSeconds != null) 'durationSeconds': durationSeconds,
    if (thumbnailPublicId != null) 'thumbnailPublicId': thumbnailPublicId,
  };
}

// ---------------------------------------------------------------------------
// Firestore Conversation Document
// ---------------------------------------------------------------------------

class FirestoreConversation {
  final String matchId;
  final List<String> participantUids;
  final String status; // 'ACTIVE' | 'ENDED'
  final String? endedReason;
  final DateTime? createdAt;
  final bool hasLastMessage;
  final String? lastMessageText;
  final String? lastMessageSenderUid;
  final String? lastMessageType; // 'text' | 'media'
  final DateTime? lastMessageAt;
  final bool hasPendingWrites;
  final Map<String, int> unread;
  final Map<String, DateTime?> lastRead;
  final Map<String, DateTime?> deliveredAt;
  final Map<String, DateTime?> seenAt;

  const FirestoreConversation({
    required this.matchId,
    required this.participantUids,
    required this.status,
    this.endedReason,
    this.createdAt,
    this.hasLastMessage = false,
    this.lastMessageText,
    this.lastMessageSenderUid,
    this.lastMessageType,
    this.lastMessageAt,
    this.hasPendingWrites = false,
    this.unread = const {},
    this.lastRead = const {},
    this.deliveredAt = const {},
    this.seenAt = const {},
  });

  bool get isActive => status == 'ACTIVE';

  int unreadFor(String uid) => unread[uid] ?? 0;

  DateTime? deliveredAtFor(String uid) => deliveredAt[uid];
  DateTime? seenAtFor(String uid) => seenAt[uid];

  String otherUid(String myUid) =>
      participantUids.firstWhere((u) => u != myUid, orElse: () => '');

  /// Formatted preview text for the chat list, handling media/deleted/empty states.
  String? get formattedLastMessagePreview {
    if (!hasLastMessage) return null;
    final trimmed = lastMessageText?.trim() ?? '';
    if (trimmed.isNotEmpty) return trimmed;
    if (lastMessageType == 'media') return 'Photo';
    return 'This message was deleted';
  }

  FirestoreConversation copyWith({
    DateTime? lastMessageAt,
    bool? hasPendingWrites,
  }) {
    return FirestoreConversation(
      matchId: matchId,
      participantUids: participantUids,
      status: status,
      endedReason: endedReason,
      createdAt: createdAt,
      hasLastMessage: hasLastMessage,
      lastMessageText: lastMessageText,
      lastMessageSenderUid: lastMessageSenderUid,
      lastMessageType: lastMessageType,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      hasPendingWrites: hasPendingWrites ?? this.hasPendingWrites,
      unread: unread,
      lastRead: lastRead,
      deliveredAt: deliveredAt,
      seenAt: seenAt,
    );
  }

  factory FirestoreConversation.fromFirestore(
    DocumentSnapshot snapshot, {
    DateTime? pendingTimestampFallback,
  }) {
    final data = (snapshot.data() as Map<String, dynamic>?) ?? {};
    final lastMsg = data['lastMessage'] as Map<String, dynamic>?;
    final rawUnread = data['unread'] as Map<String, dynamic>? ?? {};
    final unread = rawUnread.map(
      (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
    );

    final rawLastRead = data['lastRead'] as Map<String, dynamic>? ?? {};
    final lastRead = rawLastRead.map((k, v) {
      if (v is Timestamp) return MapEntry(k, v.toDate());
      return MapEntry(k, null);
    });

    final rawDeliveredAt = data['deliveredAt'] as Map<String, dynamic>? ?? {};
    final deliveredAt = rawDeliveredAt.map((k, v) {
      if (v is Timestamp) return MapEntry(k, v.toDate());
      return MapEntry(k, null);
    });

    final rawSeenAt = data['seenAt'] as Map<String, dynamic>? ?? {};
    final seenAt = rawSeenAt.map((k, v) {
      if (v is Timestamp) return MapEntry(k, v.toDate());
      return MapEntry(k, null);
    });

    DateTime? parseTs(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v);
      return null;
    }

    final hasPending = snapshot.metadata.hasPendingWrites;
    final parsedLastMessageAt = parseTs(data['lastMessageAt']);
    final effectiveLastMessageAt =
        parsedLastMessageAt ??
        ((hasPending && lastMsg != null) ? pendingTimestampFallback : null);

    return FirestoreConversation(
      matchId: snapshot.id,
      participantUids:
          (data['participantUids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      status: data['status'] as String? ?? 'ACTIVE',
      endedReason: data['endedReason'] as String?,
      createdAt: parseTs(data['createdAt']),
      hasLastMessage: lastMsg != null,
      lastMessageText: lastMsg?['text'] as String?,
      lastMessageSenderUid: lastMsg?['senderUid'] as String?,
      lastMessageType: lastMsg?['type'] as String?,
      lastMessageAt: effectiveLastMessageAt,
      hasPendingWrites: hasPending,
      unread: unread,
      lastRead: lastRead,
      deliveredAt: deliveredAt,
      seenAt: seenAt,
    );
  }
}

// ---------------------------------------------------------------------------
// Firestore Message Document
// ---------------------------------------------------------------------------

class FirestoreMessage {
  final String id;
  final String senderUid;
  final String text;
  final String type; // 'text' | 'media'
  final DateTime createdAt;
  final bool isPending;
  final ReplyToData? replyTo;
  final List<MediaItem> media;
  final bool deletedForEveryone;
  final DateTime? deletedAt;
  final List<String> deletedFor;
  final bool mediaExpired;

  const FirestoreMessage({
    required this.id,
    required this.senderUid,
    required this.text,
    required this.createdAt,
    this.type = 'text',
    this.isPending = false,
    this.replyTo,
    this.media = const [],
    this.deletedForEveryone = false,
    this.deletedAt,
    this.deletedFor = const [],
    this.mediaExpired = false,
  });

  bool get isMedia => type == 'media';
  bool get isText => type == 'text';

  /// Whether the message is deleted for a specific user.
  bool isDeletedFor(String uid) => deletedFor.contains(uid);

  /// Whether the message should be shown as "deleted" (either for everyone or for me).
  bool isVisiblyDeleted(String myUid) =>
      deletedForEveryone || deletedFor.contains(myUid);

  factory FirestoreMessage.fromFirestore(
    DocumentSnapshot doc, {
    DateTime? pendingTimestampFallback,
  }) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final ts = data['createdAt'];
    final bool pending = doc.metadata.hasPendingWrites;
    DateTime dt = pendingTimestampFallback ?? DateTime.now();

    if (ts is Timestamp) {
      dt = ts.toDate();
    } else if (ts is String) {
      dt = DateTime.tryParse(ts) ?? dt;
    }

    // Parse replyTo
    ReplyToData? replyTo;
    if (data['replyTo'] is Map<String, dynamic>) {
      replyTo = ReplyToData.fromMap(data['replyTo'] as Map<String, dynamic>);
    }

    // Parse media items
    List<MediaItem> media = const [];
    if (data['media'] is List) {
      media = (data['media'] as List)
          .whereType<Map<String, dynamic>>()
          .map((m) => MediaItem.fromMap(m))
          .toList();
    }

    // Parse deletedFor
    List<String> deletedFor = const [];
    if (data['deletedFor'] is List) {
      deletedFor = (data['deletedFor'] as List)
          .map((e) => e.toString())
          .toList();
    }

    // Parse deletedAt
    DateTime? deletedAt;
    final rawDeletedAt = data['deletedAt'];
    if (rawDeletedAt is Timestamp) {
      deletedAt = rawDeletedAt.toDate();
    }

    return FirestoreMessage(
      id: doc.id,
      senderUid: data['senderUid'] as String? ?? '',
      text: data['text'] as String? ?? '',
      type: data['type'] as String? ?? 'text',
      createdAt: dt,
      isPending: pending,
      replyTo: replyTo,
      media: media,
      deletedForEveryone: data['deletedForEveryone'] as bool? ?? false,
      deletedAt: deletedAt,
      deletedFor: deletedFor,
      mediaExpired: data['mediaExpired'] as bool? ?? false,
    );
  }
}
