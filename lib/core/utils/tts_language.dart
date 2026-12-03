/// Picks a text-to-speech language from the script of the text being spoken.
///
/// Most formats (TXT, MOBI, DOCX) carry no language metadata, so the script of
/// the text itself is the only reliable signal available for every book.
class TtsLanguage {
  TtsLanguage._();

  static const String english = 'en-US';
  static const String khmer = 'km-KH';

  /// Human-readable names for the languages this class can return.
  static const Map<String, String> displayNames = {
    english: 'English',
    khmer: 'Khmer',
  };

  /// How many characters from the start of [text] are inspected.
  static const int _sampleLength = 600;

  /// Share of letters that must be Khmer before Khmer is chosen.
  static const double _khmerThreshold = 0.3;

  /// Returns the BCP-47 language tag best suited to speak [text].
  static String detect(String text) {
    final sample = text.length > _sampleLength ? text.substring(0, _sampleLength) : text;

    var khmerCount = 0;
    var letterCount = 0;
    for (final rune in sample.runes) {
      if (isKhmer(rune)) {
        khmerCount++;
        letterCount++;
      } else if (_isOtherLetter(rune)) {
        letterCount++;
      }
    }

    if (letterCount > 0 && khmerCount / letterCount >= _khmerThreshold) {
      return khmer;
    }
    return english;
  }

  /// Khmer (U+1780–U+17FF) and Khmer Symbols (U+19E0–U+19FF) blocks.
  static bool isKhmer(int rune) =>
      (rune >= 0x1780 && rune <= 0x17FF) || (rune >= 0x19E0 && rune <= 0x19FF);

  static bool _isOtherLetter(int rune) {
    if (rune < 0x80) {
      return (rune >= 0x41 && rune <= 0x5A) || (rune >= 0x61 && rune <= 0x7A);
    }
    // Any other non-ASCII, non-space code point counts as a letter for the ratio.
    return rune > 0xBF && rune != 0x200B && rune != 0xFEFF;
  }
}
