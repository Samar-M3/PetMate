import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petmatee/features/home/presentation/widgets/bottom_nav_bar.dart';

void main() {
  testWidgets('Floating pill nav bar is icon-only, inset from edges, and taps all destinations',
      (tester) async {
    int selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(bottom: 24),
          ),
          child: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(),
            bottomNavigationBar: StatefulBuilder(
              builder: (context, setState) {
                return PetMateBottomNavBar(
                  selectedIndex: selected,
                  pendingRequestsCount: 3,
                  pendingMeetupsCount: 1,
                  profileInitial: 'M',
                  onItemSelected: (idx) => setState(() => selected = idx),
                );
              },
            ),
          ),
        ),
      ),
    );

    // No visible text labels underneath icons
    for (final label in ['Discover', 'Chats', 'Meetups', 'Shop', 'Vets', 'Profile']) {
      expect(find.text(label), findsNothing);
    }

    // Pill container floats inset from left, right, and bottom edges
    final pillFinder = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).borderRadius ==
              BorderRadius.circular(999),
    );
    expect(pillFinder, findsOneWidget);

    final pillRect = tester.getRect(pillFinder);
    expect(pillRect.left, greaterThan(0));
    expect(pillRect.right, lessThan(390));
    expect(pillRect.bottom, lessThan(844 - 24));

    // Verify tapping each icon destination updates selectedIndex
    await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(find.byIcon(Icons.chat_bubble_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(find.byIcon(Icons.calendar_month_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.storefront_outlined));
    await tester.pumpAndSettle();
    expect(selected, 3);
    expect(find.byIcon(Icons.storefront_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.medical_services_outlined));
    await tester.pumpAndSettle();
    expect(selected, 4);
    expect(find.byIcon(Icons.medical_services_rounded), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Profile'));
    await tester.pumpAndSettle();
    expect(selected, 5);
  });

  testWidgets('Scaffold body with extendBody places content above floating pill using bodyContext padding',
      (tester) async {
    final contentKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 44, bottom: 24),
          ),
          child: Scaffold(
            extendBody: true,
            body: SafeArea(
              bottom: false,
              child: Builder(
                builder: (bodyContext) {
                  final bottomInset = MediaQuery.paddingOf(bodyContext).bottom;
                  return Padding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 10 + bottomInset),
                    child: Container(
                      key: contentKey,
                      color: Colors.green,
                    ),
                  );
                },
              ),
            ),
            bottomNavigationBar: PetMateBottomNavBar(
              selectedIndex: 0,
              onItemSelected: (_) {},
            ),
          ),
        ),
      ),
    );

    final pillFinder = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).borderRadius ==
              BorderRadius.circular(999),
    );

    final pillRect = tester.getRect(pillFinder);
    final contentRect = tester.getRect(find.byKey(contentKey));

    expect(contentRect.bottom, lessThanOrEqualTo(pillRect.top - 10));
  });
}
