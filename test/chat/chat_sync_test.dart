import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petmatee/core/services/api_client.dart';
import 'package:petmatee/core/services/fcm_service.dart';
import 'package:petmatee/features/chat/data/repositories/chat_repository.dart';
import 'package:petmatee/features/chat/domain/entities/chat_entities.dart';

class _StubApiClient implements ApiClient {
  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    bool retryOnAuthFailure = true,
  }) async {
    return {'success': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('ChatRepository real-time sync', () {
    late FakeFirebaseFirestore firestore;
    late ChatRepository repo;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repo = ChatRepository(_StubApiClient(), firestore);
    });

    test('sendMessage resolves missing otherUid and updates unread + preview',
        () async {
      await firestore.collection('conversations').doc('match_1').set({
        'matchId': 'match_1',
        'participantUids': ['uid_a', 'uid_b'],
        'status': 'ACTIVE',
        'lastMessageAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        'unread': {'uid_a': 0, 'uid_b': 0},
      });

      final msgId = await repo.sendMessage(
        'match_1',
        'Hey there! 🐶',
        'uid_a',
        '', // intentionally empty to verify fallback resolution
      );

      expect(msgId, isNotEmpty);

      final convs = await repo.watchConversations('uid_b').first;
      expect(convs, hasLength(1));
      expect(convs.first.formattedLastMessagePreview, 'Hey there! 🐶');
      expect(convs.first.unreadFor('uid_b'), 1);
      expect(convs.first.unreadFor('uid_a'), 0);

      final msgs = await repo.watchMessages('match_1').first;
      expect(msgs, hasLength(1));
      expect(msgs.first.id, msgId);
      expect(msgs.first.text, 'Hey there! 🐶');
    });

    test('watchConversations emits live preview & ordering updates', () async {
      final t1 = DateTime(2026, 1, 1, 10, 0);
      final t2 = DateTime(2026, 1, 1, 11, 0);

      await firestore.collection('conversations').doc('match_old').set({
        'matchId': 'match_old',
        'participantUids': ['uid_a', 'uid_b'],
        'status': 'ACTIVE',
        'lastMessage': {'text': 'First', 'senderUid': 'uid_a', 'type': 'text'},
        'lastMessageAt': Timestamp.fromDate(t1),
        'unread': {'uid_a': 0, 'uid_b': 0},
      });

      await firestore.collection('conversations').doc('match_new').set({
        'matchId': 'match_new',
        'participantUids': ['uid_a', 'uid_c'],
        'status': 'ACTIVE',
        'lastMessage': {'text': 'Second', 'senderUid': 'uid_c', 'type': 'text'},
        'lastMessageAt': Timestamp.fromDate(t2),
        'unread': {'uid_a': 1, 'uid_c': 0},
      });

      final emitted = <List<FirestoreConversation>>[];
      final sub = repo.watchConversations('uid_a').listen(emitted.add);
      await pumpEventQueue();

      expect(emitted.last.map((c) => c.matchId).toList(), [
        'match_new',
        'match_old',
      ]);

      // Receive newer message in match_old — it must jump to the top
      await repo.sendMessage('match_old', '🔥', 'uid_b', 'uid_a');
      await pumpEventQueue();

      expect(emitted.last.first.matchId, 'match_old');
      expect(emitted.last.first.formattedLastMessagePreview, '🔥');
      expect(emitted.last.first.unreadFor('uid_a'), 1);

      await sub.cancel();
    });

    test('formattedLastMessagePreview handles media and empty deleted text',
        () {
      const mediaEmptyText = FirestoreConversation(
        matchId: 'm1',
        participantUids: ['a', 'b'],
        status: 'ACTIVE',
        hasLastMessage: true,
        lastMessageText: '',
        lastMessageType: 'media',
      );
      expect(mediaEmptyText.formattedLastMessagePreview, 'Photo');

      const deletedEmptyText = FirestoreConversation(
        matchId: 'm2',
        participantUids: ['a', 'b'],
        status: 'ACTIVE',
        hasLastMessage: true,
        lastMessageText: '',
        lastMessageType: 'text',
      );
      expect(
        deletedEmptyText.formattedLastMessagePreview,
        'This message was deleted',
      );

      const noMessageYet = FirestoreConversation(
        matchId: 'm3',
        participantUids: ['a', 'b'],
        status: 'ACTIVE',
        hasLastMessage: false,
      );
      expect(noMessageYet.formattedLastMessagePreview, isNull);
    });
  });

  test('ActiveConversationNotifier.clearIfActive avoids clearing newer chat',
      () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(activeConversationProvider.notifier);
    notifier.setActive('chat_B');

    // Simulate chat_A's dispose firing after chat_B mounted
    notifier.clearIfActive('chat_A');
    expect(container.read(activeConversationProvider), 'chat_B');

    // Closing chat_B itself clears it
    notifier.clearIfActive('chat_B');
    expect(container.read(activeConversationProvider), isNull);
  });
}
