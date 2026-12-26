import 'package:flutter_test/flutter_test.dart';
import 'package:petmatee/features/chat/presentation/utils/emoji_utils.dart';

void main() {
  group('isEmojiOnlyMessage', () {
    test('detects single emojis', () {
      expect(isEmojiOnlyMessage('😀'), isTrue);
      expect(isEmojiOnlyMessage('❤️'), isTrue);
      expect(isEmojiOnlyMessage('🐶'), isTrue);
      expect(isEmojiOnlyMessage('🔥'), isTrue);
      expect(isEmojiOnlyMessage('✨'), isTrue);
    });

    test('detects multiple emojis with and without spaces', () {
      expect(isEmojiOnlyMessage('😂🔥'), isTrue);
      expect(isEmojiOnlyMessage('🐶 🐱 🐾'), isTrue);
      expect(isEmojiOnlyMessage('  ❤️❤️  '), isTrue);
    });

    test('detects combined ZWJ, skin-tone, flag, and keycap emojis', () {
      expect(isEmojiOnlyMessage('👨‍👩‍👧‍👦'), isTrue);
      expect(isEmojiOnlyMessage('👩‍💻'), isTrue);
      expect(isEmojiOnlyMessage('🐕‍🦺'), isTrue);
      expect(isEmojiOnlyMessage('👍🏽'), isTrue);
      expect(isEmojiOnlyMessage('👋🏻'), isTrue);
      expect(isEmojiOnlyMessage('🇳🇵'), isTrue);
      expect(isEmojiOnlyMessage('🇺🇸'), isTrue);
      expect(isEmojiOnlyMessage('1️⃣'), isTrue);
      expect(isEmojiOnlyMessage('#️⃣'), isTrue);
    });

    test('rejects text, digits, punctuation, and mixed text+emoji messages', () {
      expect(isEmojiOnlyMessage(''), isFalse);
      expect(isEmojiOnlyMessage('   '), isFalse);
      expect(isEmojiOnlyMessage('hello'), isFalse);
      expect(isEmojiOnlyMessage('hi 😂'), isFalse);
      expect(isEmojiOnlyMessage('❤️ you'), isFalse);
      expect(isEmojiOnlyMessage('123'), isFalse);
      expect(isEmojiOnlyMessage('!!!'), isFalse);
      expect(isEmojiOnlyMessage(r'$100'), isFalse);
      expect(isEmojiOnlyMessage('©'), isFalse); // text-default without FE0F
    });
  });

  group('countEmojis and standaloneEmojiFontSize', () {
    test('counts grapheme clusters accurately', () {
      expect(countEmojis('👨‍👩‍👧‍👦'), 1);
      expect(countEmojis('🇳🇵🇺🇸'), 2);
      expect(countEmojis('🐶 🐱 🐾'), 3);
      expect(countEmojis('😂🔥❤️👍🏽'), 4);
      expect(countEmojis('hi 😂'), 0);
    });

    test('scales font size like Instagram', () {
      expect(standaloneEmojiFontSize('❤️'), 44);
      expect(standaloneEmojiFontSize('😂🔥'), 36);
      expect(standaloneEmojiFontSize('🐶🐱🐾'), 32);
      expect(standaloneEmojiFontSize('😂🔥❤️👍🏽'), 28);
    });
  });
}
