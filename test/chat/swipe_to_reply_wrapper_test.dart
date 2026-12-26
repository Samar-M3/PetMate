import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petmatee/features/chat/presentation/widgets/swipe_to_reply_wrapper.dart';

void main() {
  Widget buildHarness({
    required bool isOutgoing,
    required VoidCallback onReply,
    bool enabled = true,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360,
            child: SwipeToReplyWrapper(
              enabled: enabled,
              isOutgoing: isOutgoing,
              onReply: onReply,
              child: const SizedBox(
                height: 48,
                child: ColoredBox(
                  color: Colors.white,
                  child: Center(child: Text('Hello')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('incoming message swipes right, bounds offset, and triggers reply',
      (tester) async {
    int replyCount = 0;
    await tester.pumpWidget(
      buildHarness(isOutgoing: false, onReply: () => replyCount++),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Hello')),
    );
    // First move clears touch slop, second drags far beyond screen edge
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(250, 0));
    await tester.pump();

    final translate = tester.widget<Transform>(
      find.ancestor(
        of: find.text('Hello'),
        matching: find.byType(Transform),
      ).first,
    );
    final dx = translate.transform.getTranslation().x;
    expect(dx, greaterThan(SwipeToReplyWrapper.triggerThreshold));
    expect(dx, lessThanOrEqualTo(SwipeToReplyWrapper.maxDragOffset));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(replyCount, 1);
    final resetDx = tester
        .widget<Transform>(
          find.ancestor(
            of: find.text('Hello'),
            matching: find.byType(Transform),
          ).first,
        )
        .transform
        .getTranslation()
        .x;
    expect(resetDx, closeTo(0.0, 0.01));
  });

  testWidgets('outgoing message swipes left and triggers reply', (tester) async {
    int replyCount = 0;
    await tester.pumpWidget(
      buildHarness(isOutgoing: true, onReply: () => replyCount++),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Hello')),
    );
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-200, 0));
    await tester.pump();

    final dx = tester
        .widget<Transform>(
          find.ancestor(
            of: find.text('Hello'),
            matching: find.byType(Transform),
          ).first,
        )
        .transform
        .getTranslation()
        .x;
    expect(dx, lessThan(-SwipeToReplyWrapper.triggerThreshold));
    expect(dx, greaterThanOrEqualTo(-SwipeToReplyWrapper.maxDragOffset));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(replyCount, 1);
  });

  testWidgets('short swipe below threshold does not trigger reply',
      (tester) async {
    int replyCount = 0;
    await tester.pumpWidget(
      buildHarness(isOutgoing: false, onReply: () => replyCount++),
    );

    await tester.drag(find.text('Hello'), const Offset(20, 0));
    await tester.pumpAndSettle();

    expect(replyCount, 0);
  });

  testWidgets('disabled wrapper ignores swipes', (tester) async {
    int replyCount = 0;
    await tester.pumpWidget(
      buildHarness(
        isOutgoing: false,
        enabled: false,
        onReply: () => replyCount++,
      ),
    );

    await tester.drag(find.text('Hello'), const Offset(150, 0));
    await tester.pumpAndSettle();

    expect(replyCount, 0);
  });
}
