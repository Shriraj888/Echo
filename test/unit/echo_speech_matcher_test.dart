import 'package:echo/presentation/windows/components/echo_speech_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('verifies exact and fuzzy spoken words sequentially', () {
    final display = ['Hey,', "it's", 'me', 'calling', 'from', '3', 'hours'];
    final meta = echoBuildWordMeta(display);

    // Unrelated speech does not advance cursor.
    expect(
      echoAdvanceReadingCursor(meta.tokens, echoTokenizeText('banana table'), 0),
      0,
    );

    // Partial match verifies only spoken prefix.
    final c1 = echoAdvanceReadingCursor(
      meta.tokens,
      echoTokenizeText("hey it's"),
      0,
    );
    expect(c1, 2);
    expect(echoTokenCursorToWordIndex(c1, meta.wordEndTokenIndex), 2);

    // Number alias ("three" matches "3") and slight suffix variation.
    final c2 = echoAdvanceReadingCursor(
      meta.tokens,
      echoTokenizeText('me call from three hours'),
      c1,
    );
    expect(c2, meta.tokens.length);
  });

  test('normalizes Devanagari tokens preserving combining matras', () {
    final tokens = echoTokenizeText('अरे, मैं तीन घंटे बाद');
    expect(tokens, ['अरे', 'मैं', 'तीन', 'घंटे', 'बाद']);
    expect(echoAdvanceReadingCursor(tokens, ['अरे', 'मैं'], 0), 2);
  });
}
