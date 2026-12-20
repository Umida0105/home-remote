import 'dart:math';

const _foldedLetters = {
  'ç': 'c',
  'ğ': 'g',
  'ı': 'i',
  'ö': 'o',
  'ş': 's',
  'ü': 'u',
  'â': 'a',
  'î': 'i',
  'û': 'u',
  'é': 'e',
  'è': 'e',
  'ä': 'a',
};

/// Lowercases [text], folds accented letters and drops everything else.
String normalizeForSearch(String text) => text
    .replaceAll('İ', 'i')
    .toLowerCase()
    .split('')
    .map((letter) => _foldedLetters[letter] ?? letter)
    .join()
    .replaceAll(RegExp('[^a-z0-9]'), '');

/// Ranks how well [query] matches [name]; lower is better, null is no match.
/// Both must already be normalized. Ranks from 10 up are typo matches.
int? searchRank(String query, String name) {
  if (name == query) return 0;
  if (name.startsWith(query)) return 1;
  if (query.length >= 2 && name.contains(query)) return 2;

  final allowed = switch (query.length) {
    < 3 => 0,
    < 6 => 1,
    _ => 2,
  };
  if (allowed == 0) return null;
  final distance = _prefixDistance(query, name);
  return distance <= allowed ? 10 + distance : null;
}

/// Edit distance (with swaps) between [query] and the closest prefix of [name],
/// so that a partly typed name still matches.
int _prefixDistance(String query, String name) {
  var beforePrevious = <int>[];
  var previous = List.generate(name.length + 1, (j) => j);
  for (var i = 1; i <= query.length; i++) {
    final current = [i, ...List.filled(name.length, 0)];
    for (var j = 1; j <= name.length; j++) {
      final cost = query[i - 1] == name[j - 1] ? 0 : 1;
      current[j] = min(
        min(current[j - 1] + 1, previous[j] + 1),
        previous[j - 1] + cost,
      );
      if (i > 1 &&
          j > 1 &&
          query[i - 1] == name[j - 2] &&
          query[i - 2] == name[j - 1]) {
        current[j] = min(current[j], beforePrevious[j - 2] + 1);
      }
    }
    beforePrevious = previous;
    previous = current;
  }
  return previous.reduce(min);
}
