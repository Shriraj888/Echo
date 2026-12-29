/// Unicode-safe sequential word matcher ported directly from
/// `e:\app-echo\UI reference\extension\src\lib\speech-follower.ts`.
library;

const Map<String, String> _numberAliases = {
  '0': 'zero',
  '1': 'one',
  '2': 'two',
  '3': 'three',
  '4': 'four',
  '5': 'five',
  '6': 'six',
  '7': 'seven',
  '8': 'eight',
  '9': 'nine',
  '10': 'ten',
  '12': 'twelve',
};

final RegExp _nonWordPattern = RegExp(r'[^\p{L}\p{M}\p{N}]', unicode: true);
final RegExp _splitPattern = RegExp(r'[\s—–-]+');

/// Preserves letters, combining marks (essential for Devanagari matras), and digits.
String echoNormalizeToken(String raw) {
  final cleaned = raw.toLowerCase().replaceAll(_nonWordPattern, '').trim();
  return _numberAliases[cleaned] ?? cleaned;
}

List<String> echoTokenizeText(String text) {
  return text
      .split(_splitPattern)
      .map(echoNormalizeToken)
      .where((t) => t.isNotEmpty)
      .toList();
}

({List<String> tokens, List<int> wordEndTokenIndex}) echoBuildWordMeta(
  List<String> displayWords,
) {
  final tokens = <String>[];
  final wordEndTokenIndex = <int>[];
  for (final w in displayWords) {
    final parts = w
        .split(RegExp(r'[—–-]+'))
        .map(echoNormalizeToken)
        .where((p) => p.isNotEmpty);
    tokens.addAll(parts);
    wordEndTokenIndex.add(tokens.length);
  }
  return (tokens: tokens, wordEndTokenIndex: wordEndTokenIndex);
}

int echoTokenCursorToWordIndex(int cursor, List<int> wordEndTokenIndex) {
  for (var i = 0; i < wordEndTokenIndex.length; i++) {
    if (wordEndTokenIndex[i] > cursor) return i;
  }
  return wordEndTokenIndex.length;
}

int _editDistance(String a, String b) {
  final m = a.length;
  final n = b.length;
  if ((m - n).abs() > 2) return 99;
  final prev = List<int>.generate(n + 1, (j) => j);
  final curr = List<int>.filled(n + 1, 0);
  for (var i = 1; i <= m; i++) {
    curr[0] = i;
    for (var j = 1; j <= n; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      var best = prev[j] + 1;
      final insert = curr[j - 1] + 1;
      final replace = prev[j - 1] + cost;
      if (insert < best) best = insert;
      if (replace < best) best = replace;
      curr[j] = best;
    }
    for (var j = 0; j <= n; j++) {
      prev[j] = curr[j];
    }
  }
  return prev[n];
}

bool echoTokensRoughlyMatch(String expected, String spoken) {
  if (expected.isEmpty || spoken.isEmpty) return false;
  if (expected == spoken) return true;
  if (expected.length >= 3 && spoken.length >= 3) {
    if (expected.substring(0, 3) == spoken.substring(0, 3) &&
        (expected.length - spoken.length).abs() <= 3) {
      return true;
    }
  }
  final dist = _editDistance(expected, spoken);
  if (expected.length >= 6) return dist <= 2;
  if (expected.length >= 3) return dist <= 1;
  return false;
}

/// Advances the cursor monotonically through [expectedTokens] using newly heard
/// [spokenTokens]. Requires stricter evidence for skipping ahead (> 1 word) so
/// common short words never jump to the end.
int echoAdvanceReadingCursor(
  List<String> expectedTokens,
  List<String> spokenTokens,
  int currentCursor, {
  int maxLookahead = 4,
}) {
  var cursor = currentCursor;
  if (cursor >= expectedTokens.length || spokenTokens.isEmpty) {
    return cursor;
  }

  for (var sIdx = 0;
      sIdx < spokenTokens.length && cursor < expectedTokens.length;
      sIdx++) {
    final spoken = spokenTokens[sIdx];

    // 1. Direct match on the current expected word
    if (echoTokensRoughlyMatch(expectedTokens[cursor], spoken)) {
      cursor++;
      continue;
    }

    // 2. Gentle lookahead (handles a single skipped/misheard word)
    final remaining = expectedTokens.length - cursor - 1;
    final maxOffset = maxLookahead < remaining ? maxLookahead : remaining;
    for (var offset = 1; offset <= maxOffset; offset++) {
      final candidate = expectedTokens[cursor + offset];
      if (!echoTokensRoughlyMatch(candidate, spoken)) continue;

      final hasNextSpoken = sIdx + 1 < spokenTokens.length;
      final hasNextExpected = cursor + offset + 1 < expectedTokens.length;
      final confirmedByPair =
          hasNextSpoken &&
          hasNextExpected &&
          echoTokensRoughlyMatch(
            expectedTokens[cursor + offset + 1],
            spokenTokens[sIdx + 1],
          );
      final isDistinctive = offset <= 2 && candidate.length >= 4;

      if (confirmedByPair || isDistinctive) {
        cursor = cursor + offset + 1;
        break;
      }
    }
  }

  return cursor;
}
