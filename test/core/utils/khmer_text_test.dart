import 'package:flutter_test/flutter_test.dart';
import 'package:ferrous/core/utils/sentence_utils.dart';
import 'package:ferrous/core/utils/tts_language.dart';

void main() {
  group('splitIntoSentences', () {
    String slice(String text, SentenceSpan s) => text.substring(s.start, s.end);

    test('splits Khmer text at KHAN with a following space', () {
      const text = 'ខ្ញុំទៅសាលា។ គាត់ទៅផ្សារ។';
      final spans = splitIntoSentences(text);
      expect(spans.map((s) => slice(text, s)), ['ខ្ញុំទៅសាលា។', 'គាត់ទៅផ្សារ។']);
    });

    test('splits Khmer text at KHAN with no following space', () {
      const text = 'ខ្ញុំទៅសាលា។គាត់ទៅផ្សារ៕';
      final spans = splitIntoSentences(text);
      expect(spans.map((s) => slice(text, s)), ['ខ្ញុំទៅសាលា។', 'គាត់ទៅផ្សារ៕']);
    });

    test('English behaviour is unchanged', () {
      const text = 'Hello there. Version 1.5 is out! Really?';
      final spans = splitIntoSentences(text);
      expect(spans.map((s) => slice(text, s)),
          ['Hello there.', 'Version 1.5 is out!', 'Really?']);
    });

    test('sentenceForOffset finds the Khmer sentence containing an offset', () {
      const text = 'ខ្ញុំទៅសាលា។ គាត់ទៅផ្សារ។';
      final spans = splitIntoSentences(text);
      final offset = text.indexOf('គាត់') + 1;
      expect(slice(text, sentenceForOffset(spans, offset)!), 'គាត់ទៅផ្សារ។');
    });
  });

  group('TtsLanguage.detect', () {
    test('Khmer text selects km-KH', () {
      expect(TtsLanguage.detect('ព្រះរាជាណាចក្រកម្ពុជា ជាប្រទេសមួយ។'), TtsLanguage.khmer);
    });

    test('English text selects en-US', () {
      expect(TtsLanguage.detect('The quick brown fox jumps over the lazy dog.'), TtsLanguage.english);
    });

    test('mostly Khmer with a few English words selects km-KH', () {
      expect(TtsLanguage.detect('ខ្ញុំប្រើកម្មវិធី Ferrous ដើម្បីអានសៀវភៅ PDF និង EPUB។'), TtsLanguage.khmer);
    });

    test('empty or punctuation-only text falls back to en-US', () {
      expect(TtsLanguage.detect(''), TtsLanguage.english);
      expect(TtsLanguage.detect('... 123 !!'), TtsLanguage.english);
    });
  });

  group('word character class with \\p{M}', () {
    // Mirrors the pattern used in TextOffsetResolver / HtmlTtsHighlightHelper.
    final token = RegExp(r"[\p{L}\p{M}\p{N}]+(?:['’\-][\p{L}\p{M}\p{N}]+)*", unicode: true);

    test('keeps a Khmer word with vowel signs and subscripts as one token', () {
      expect(token.allMatches('ស្រឡាញ់ ខ្មែរ').map((m) => m.group(0)), ['ស្រឡាញ់', 'ខ្មែរ']);
    });

    test('the old pattern split the same word into fragments', () {
      final old = RegExp(r"[\p{L}\p{N}]+", unicode: true);
      expect(old.allMatches('ស្រឡាញ់').length, greaterThan(1));
    });
  });
}
