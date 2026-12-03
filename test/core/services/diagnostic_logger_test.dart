import 'package:flutter_test/flutter_test.dart';
import 'package:ferrous/core/services/diagnostic_logger.dart';

void main() {
  group('DiagnosticLogger.sanitize', () {
    test('redacts content:// URI paths but keeps the provider', () {
      const input = 'Failed to open content://com.android.externalstorage.documents/'
          'tree/primary%3ABooks/document/primary%3ABooks%2FMy%20Diary.epub: denied';
      final out = DiagnosticLogger.sanitize(input);
      expect(out, contains('content://com.android.externalstorage.documents/<redacted_uri>'));
      expect(out, isNot(contains('Diary')));
      expect(out, isNot(contains('Books')));
      expect(out, endsWith(': denied'));
    });

    test('still redacts plain storage paths', () {
      final out = DiagnosticLogger.sanitize('Open /storage/emulated/0/Books/Secret Novel.epub');
      expect(out, isNot(contains('Secret Novel')));
    });

    test('leaves ordinary messages unchanged', () {
      expect(DiagnosticLogger.sanitize('PDFium successfully initialized'),
          'PDFium successfully initialized');
    });
  });
}
