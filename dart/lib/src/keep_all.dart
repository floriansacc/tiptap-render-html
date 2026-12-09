// CSS `word-break: keep-all` for Flutter text, which has no such option: a
// line can break between any two Korean syllables.
import 'package:characters/characters.dart';

/// U+2060 WORD JOINER: invisible, forbids a line break on either side.
const String wordJoiner = '⁠';

// A grapheme starting with a letter, a digit or a combining mark.
final RegExp _letter = RegExp(r'^[\p{L}\p{N}\p{M}]', unicode: true);

// Scripts the line breaker splits between any two letters, spaces or not.
final RegExp _breaksBetweenLetters = RegExp(
  r'^[\p{Script=Hangul}\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]',
  unicode: true,
);

bool _isLetter(String grapheme) => _letter.hasMatch(grapheme);

// A word joiner is only needed between two letters where the line breaker
// would otherwise allow a break: at least one of them is CJK. Latin letters
// already stay together, so their text (and its ligatures) is left as is.
bool _needsJoiner(String before, String after) =>
    _isLetter(before) &&
    _isLetter(after) &&
    (_breaksBetweenLetters.hasMatch(before) ||
        _breaksBetweenLetters.hasMatch(after));

/// [text] with a [wordJoiner] between letters a line could break between, so
/// that lines only break at spaces and punctuation, like CSS
/// `word-break: keep-all`. Meant for Korean.
///
/// A word longer than the line is still cut where it overflows. Each joined
/// grapheme adds one invisible character, kept when the text is copied.
String keepAll(String text) {
  final StringBuffer buffer = StringBuffer();
  String? previous;
  for (final String grapheme in text.characters) {
    if (previous != null && _needsJoiner(previous, grapheme)) {
      buffer.write(wordJoiner);
    }
    buffer.write(grapheme);
    previous = grapheme;
  }
  return buffer.toString();
}

/// [keepAll] on the runs of one paragraph (the texts of its `TextSpan`s, in
/// order), joining across runs too: in `**굵게**입니다` the bold run and the
/// next one are separate, but the word continues.
List<String> keepAllRuns(Iterable<String> runs) {
  final List<String> result = [];
  String? previous; // last grapheme of the previous non-empty run
  for (final String run in runs) {
    if (run.isEmpty) {
      result.add(run);
      continue;
    }
    final Characters graphemes = run.characters;
    final String joined = keepAll(run);
    result.add(
      previous != null && _needsJoiner(previous, graphemes.first)
          ? '$wordJoiner$joined'
          : joined,
    );
    previous = graphemes.last;
  }
  return result;
}
