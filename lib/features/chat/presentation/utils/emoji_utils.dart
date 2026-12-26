import 'package:flutter/widgets.dart';

/// Returns true if [text] contains only one or more Unicode emoji grapheme
/// clusters (plus optional whitespace between them) and no regular text.
///
/// Handles:
/// - Single emojis (e.g. "❤️", "😂", "🐶")
/// - Multiple emojis (e.g. "😂🔥", "🐶 🐱")
/// - Combined ZWJ sequences (e.g. "👨‍👩‍👧‍👦", "👩‍💻", "🐕‍🦺")
/// - Skin-tone modifiers (e.g. "👍🏽", "👋🏻")
/// - Regional indicator flags (e.g. "🇳🇵", "🇺🇸")
/// - Keycap sequences (e.g. "1️⃣", "#️⃣")
/// - Rejects plain letters, digits, punctuation, and mixed text+emoji messages.
bool isEmojiOnlyMessage(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;

  int emojiCount = 0;
  for (final cluster in trimmed.characters) {
    if (cluster.trim().isEmpty) continue;
    if (!_isEmojiGraphemeCluster(cluster)) {
      return false;
    }
    emojiCount++;
  }

  return emojiCount > 0;
}

/// Counts visible emoji grapheme clusters in an emoji-only message.
/// Returns 0 if [text] contains any non-emoji content.
int countEmojis(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;

  int count = 0;
  for (final cluster in trimmed.characters) {
    if (cluster.trim().isEmpty) continue;
    if (!_isEmojiGraphemeCluster(cluster)) return 0;
    count++;
  }
  return count;
}

/// Instagram-style dynamic font size for standalone emoji-only messages.
double standaloneEmojiFontSize(String text) {
  final count = countEmojis(text);
  if (count <= 1) return 44;
  if (count == 2) return 36;
  if (count == 3) return 32;
  return 28;
}

bool _isEmojiGraphemeCluster(String cluster) {
  final runes = cluster.runes.toList(growable: false);
  if (runes.isEmpty) return false;

  // 1. Keycap sequences: [0-9#*] + optional FE0F + 20E3
  if (runes.contains(0x20E3)) {
    final first = runes.first;
    final isKeycapBase =
        (first >= 0x30 && first <= 0x39) || first == 0x23 || first == 0x2A;
    if (!isKeycapBase) return false;
    return runes.every(
      (r) => r == first || r == 0xFE0F || r == 0x20E3,
    );
  }

  // 2. Regional indicator flag pairs (e.g. 🇳🇵, 🇺🇸)
  if (runes.length == 2 &&
      _isRegionalIndicator(runes[0]) &&
      _isRegionalIndicator(runes[1])) {
    return true;
  }

  // 3. Subdivision flag tag sequences (e.g. 🏴󠁧󠁢󠁥󠁮󠁧󠁿)
  if (runes.first == 0x1F3F4 &&
      runes.last == 0xE007F &&
      runes.length > 2) {
    return runes
        .sublist(1, runes.length - 1)
        .every((r) => r >= 0xE0020 && r <= 0xE007E);
  }

  // 4. General emoji / ZWJ / skin-tone / variation-selector sequence
  bool hasEmojiBase = false;
  final hasVariationSelector16 = runes.contains(0xFE0F);
  final hasZwj = runes.contains(0x200D);
  final hasSkinTone = runes.any(_isSkinToneModifier);

  for (final r in runes) {
    // Reject explicit text presentation selector
    if (r == 0xFE0E) return false;

    if (r == 0x200D || r == 0xFE0F || _isSkinToneModifier(r)) {
      continue;
    }

    if (_isEmojiPictographicRune(r)) {
      hasEmojiBase = true;
      continue;
    }

    if (_isTextDefaultEmojiRune(r) &&
        (hasVariationSelector16 || hasZwj || hasSkinTone)) {
      hasEmojiBase = true;
      continue;
    }

    // Any other codepoint (letters, digits, punctuation, currency, etc.) disqualifies
    return false;
  }

  return hasEmojiBase;
}

bool _isRegionalIndicator(int rune) => rune >= 0x1F1E6 && rune <= 0x1F1FF;

bool _isSkinToneModifier(int rune) => rune >= 0x1F3FB && rune <= 0x1F3FF;

/// Codepoints that have Emoji_Presentation=Yes by default (render as color emoji
/// even without U+FE0F).
bool _isEmojiPictographicRune(int r) {
  return (r >= 0x1F600 && r <= 0x1F64F) || // Emoticons
      (r >= 0x1F300 && r <= 0x1F5FF) || // Misc Symbols & Pictographs
      (r >= 0x1F680 && r <= 0x1F6FF) || // Transport & Map Symbols
      (r >= 0x1F700 && r <= 0x1F77F) || // Alchemical Symbols (incl. emoji subsets)
      (r >= 0x1F7E0 && r <= 0x1F7EB) || // Colored circles & squares
      (r >= 0x1F7F0 && r <= 0x1F7F0) || // Heavy equals sign
      (r >= 0x1F900 && r <= 0x1F9FF) || // Supplemental Symbols & Pictographs
      (r >= 0x1FA00 && r <= 0x1FA6F) || // Chess / Symbols Extended
      (r >= 0x1FA70 && r <= 0x1FAFF) || // Symbols & Pictographs Extended-A
      (r >= 0x1F004 && r <= 0x1F004) || // Mahjong Red Dragon
      (r >= 0x1F0CF && r <= 0x1F0CF) || // Playing Card Black Joker
      (r >= 0x1F18E && r <= 0x1F18E) || // Negative Squared AB
      (r >= 0x1F191 && r <= 0x1F19A) || // Squared CL..VS
      (r >= 0x1F201 && r <= 0x1F251) || // Enclosed Ideographic Supplement
      (r >= 0x231A && r <= 0x231B) || // Watch, Hourglass
      (r >= 0x23E9 && r <= 0x23EC) || // Fast forward..Down
      r == 0x23F0 || // Alarm clock
      r == 0x23F3 || // Hourglass done
      (r >= 0x25FD && r <= 0x25FE) || // Medium small squares
      r == 0x2614 || // Umbrella with rain drops
      r == 0x2615 || // Hot beverage
      (r >= 0x2648 && r <= 0x2653) || // Zodiac signs
      r == 0x267F || // Wheelchair symbol
      r == 0x2693 || // Anchor
      r == 0x26A1 || // High voltage
      (r >= 0x26AA && r <= 0x26AB) || // White/Black circle
      (r >= 0x26BD && r <= 0x26BE) || // Soccer/Baseball
      (r >= 0x26C4 && r <= 0x26C5) || // Snowman/Sun behind cloud
      r == 0x26CE || // Ophiuchus
      r == 0x26D4 || // No entry
      r == 0x26EA || // Church
      (r >= 0x26F2 && r <= 0x26F3) || // Fountain/Golf
      r == 0x26F5 || // Sailboat
      r == 0x26FA || // Tent
      r == 0x26FD || // Fuel pump
      r == 0x2705 || // Check mark button
      (r >= 0x270A && r <= 0x270B) || // Raised fist/hand
      r == 0x2728 || // Sparkles
      r == 0x274C || // Cross mark
      r == 0x274E || // Cross mark button
      (r >= 0x2753 && r <= 0x2755) || // Question/Exclamation marks
      r == 0x2757 || // Red exclamation mark
      (r >= 0x2795 && r <= 0x2797) || // Plus/Minus/Divide
      r == 0x27B0 || // Curly loop
      r == 0x27BF || // Double curly loop
      (r >= 0x2B1B && r <= 0x2B1C) || // Black/White large square
      r == 0x2B50 || // Star
      r == 0x2B55; // Hollow red circle
}

/// Codepoints that default to text presentation (e.g. U+2764 heavy black heart,
/// U+2600 sun, U+00A9 copyright) and count as emoji when paired with U+FE0F / ZWJ.
bool _isTextDefaultEmojiRune(int r) {
  return r == 0x00A9 || // ©
      r == 0x00AE || // ®
      r == 0x203C || // ‼
      r == 0x2049 || // ⁉
      r == 0x2122 || // ™
      r == 0x2139 || // ℹ
      (r >= 0x2194 && r <= 0x2199) || // Arrows
      (r >= 0x21A9 && r <= 0x21AA) || // Return arrows
      (r >= 0x2328 && r <= 0x2328) || // Keyboard
      r == 0x23CF || // Eject
      (r >= 0x23ED && r <= 0x23EF) || // Track controls
      (r >= 0x23F1 && r <= 0x23F2) || // Stopwatch/Timer
      (r >= 0x23F8 && r <= 0x23FA) || // Pause/Stop/Record
      r == 0x24C2 || // Circled M
      (r >= 0x25AA && r <= 0x25AB) || // Small squares
      r == 0x25B6 || // Play
      r == 0x25C0 || // Reverse
      (r >= 0x25FB && r <= 0x25FC) || // Medium squares
      (r >= 0x2600 && r <= 0x26FF) || // Misc Symbols (❤️, ☀️, ✈️, etc.)
      (r >= 0x2700 && r <= 0x27BF) || // Dingbats (❤️, ✌️, ✍️, etc.)
      (r >= 0x2934 && r <= 0x2935) || // Curved arrows
      (r >= 0x2B05 && r <= 0x2B07) || // Directional arrows
      r == 0x3030 || // Wavy dash
      r == 0x303D || // Part alternation mark
      r == 0x3297 || // Circled Ideograph Congratulation
      r == 0x3299 || // Circled Ideograph Secret
      (r >= 0x1F100 && r <= 0x1F1FF); // Enclosed alphanumeric supplement
}
