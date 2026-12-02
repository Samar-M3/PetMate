import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petmatee/features/chat/domain/entities/chat_entities.dart';
import 'package:petmatee/features/chat/presentation/widgets/chat_media_grid.dart';

void main() {
  group('MediaItem serialization and helpers', () {
    test('parses url, dimensions, and computes aspectRatio', () {
      final item = MediaItem.fromMap({
        'kind': 'image',
        'publicId': 'chat/conv-1/abc',
        'url': 'https://res.cloudinary.com/demo/image/upload/v1/chat/conv-1/abc.jpg',
        'format': 'jpg',
        'bytes': 12345,
        'width': 900,
        'height': 1600,
      });

      expect(item.hasValidRemoteUrl, isTrue);
      expect(item.aspectRatio, closeTo(900 / 1600, 0.0001));
      expect(item.toMap()['url'], item.url);
    });

    test('rejects local file paths as invalid remote URLs', () {
      final item = MediaItem.fromMap({
        'kind': 'image',
        'publicId': 'chat/conv-1/abc',
        'url': '/data/user/0/com.example/cache/image.jpg',
        'format': 'jpg',
        'bytes': 100,
        'width': 500,
        'height': 500,
      });

      expect(item.hasValidRemoteUrl, isFalse);
    });
  });

  group('computeSingleMediaDisplaySize', () {
    test('preserves portrait aspect ratio within max bounds', () {
      final size = computeSingleMediaDisplaySize(
        width: 900,
        height: 1600,
        maxWidth: 260,
        maxHeight: 360,
      );

      expect(size, isNotNull);
      expect(size!.height, closeTo(360, 0.01));
      expect(size.width, closeTo(360 * (900 / 1600), 0.01));
      expect(size.height, greaterThan(size.width));
    });

    test('preserves landscape aspect ratio within max bounds', () {
      final size = computeSingleMediaDisplaySize(
        width: 1600,
        height: 900,
        maxWidth: 260,
        maxHeight: 360,
      );

      expect(size, isNotNull);
      expect(size!.width, closeTo(260, 0.01));
      expect(size.height, closeTo(260 / (1600 / 900), 0.01));
      expect(size.width, greaterThan(size.height));
    });

    test('preserves square aspect ratio within max bounds', () {
      final size = computeSingleMediaDisplaySize(
        width: 1000,
        height: 1000,
        maxWidth: 260,
        maxHeight: 360,
      );

      expect(size, isNotNull);
      expect(size!.width, closeTo(260, 0.01));
      expect(size.height, closeTo(260, 0.01));
    });

    test('returns null when dimensions are missing', () {
      final size = computeSingleMediaDisplaySize(
        width: 0,
        height: 0,
        maxWidth: 260,
        maxHeight: 360,
      );

      expect(size, isNull);
    });
  });

  group('ChatMediaGrid widget', () {
    Widget wrap(Widget child) {
      return ProviderScope(
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800)),
            child: Scaffold(body: Center(child: child)),
          ),
        ),
      );
    }

    testWidgets('renders single portrait image with BoxFit.contain and portrait frame', (tester) async {
      const item = MediaItem(
        kind: 'image',
        publicId: 'chat/conv-1/portrait',
        url: 'https://res.cloudinary.com/demo/image/upload/v1/portrait.jpg',
        format: 'jpg',
        bytes: 1000,
        width: 900,
        height: 1600,
      );

      await tester.pumpWidget(
        wrap(
          const ChatMediaGrid(
            items: [item],
            conversationId: 'conv-1',
          ),
        ),
      );

      final imageFinder = find.byType(CachedNetworkImage);
      expect(imageFinder, findsOneWidget);
      final cachedImage = tester.widget<CachedNetworkImage>(imageFinder);
      expect(cachedImage.fit, BoxFit.contain);
      expect(cachedImage.imageUrl, item.url);

      final renderBox = tester.renderObject<RenderBox>(find.byType(ChatMediaGrid));
      expect(renderBox.size.height, greaterThan(renderBox.size.width));
    });

    testWidgets('renders single landscape image with landscape frame', (tester) async {
      const item = MediaItem(
        kind: 'image',
        publicId: 'chat/conv-1/landscape',
        url: 'https://res.cloudinary.com/demo/image/upload/v1/landscape.jpg',
        format: 'jpg',
        bytes: 1000,
        width: 1600,
        height: 900,
      );

      await tester.pumpWidget(
        wrap(
          const ChatMediaGrid(
            items: [item],
            conversationId: 'conv-1',
          ),
        ),
      );

      final renderBox = tester.renderObject<RenderBox>(find.byType(ChatMediaGrid));
      expect(renderBox.size.width, greaterThan(renderBox.size.height));
    });

    testWidgets('shows Retry error state when publicId and url are missing', (tester) async {
      const item = MediaItem(
        kind: 'image',
        publicId: '',
        format: 'jpg',
        bytes: 0,
        width: 800,
        height: 800,
      );

      await tester.pumpWidget(
        wrap(
          const ChatMediaGrid(
            items: [item],
            conversationId: 'conv-1',
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
