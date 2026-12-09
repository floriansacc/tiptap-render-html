import 'package:test/test.dart';
import 'package:tiptap_render_html/tiptap_render_html.dart';

// Shows the joiners as `+` to keep the expectations readable.
String show(String text) => text.replaceAll(wordJoiner, '+');

void main() {
  group('keepAll', () {
    test('joins Korean syllables, not across spaces', () {
      expect(show(keepAll('안녕하세요 반갑습니다')), '안+녕+하+세+요 반+갑+습+니+다');
    });

    test('joins Korean with digits and Latin letters next to it', () {
      expect(show(keepAll('2024년 Flutter앱')), '2024+년 Flutter+앱');
    });

    test('leaves Latin text unchanged', () {
      expect(keepAll('office fluffy words'), 'office fluffy words');
    });

    test('keeps break opportunities at punctuation', () {
      expect(show(keepAll('가나-다라/마바')), '가+나-다+라/마+바');
      expect(show(keepAll('(안녕) 말했다.')), '(안+녕) 말+했+다.');
    });

    test('keeps newlines and other whitespace', () {
      expect(show(keepAll('가나\n다라\t마바')), '가+나\n다+라\t마+바');
    });

    test('keeps graphemes whole', () {
      // decomposed Hangul (jamo) and an emoji with modifiers
      const String jamo = '가나'; // 가나
      expect(show(keepAll(jamo)), '가+나');
      expect(show(keepAll('좋아요👍🏽')), '좋+아+요👍🏽');
    });

    test('joins Japanese and Chinese letters too', () {
      expect(show(keepAll('日本語')), '日+本+語');
      expect(show(keepAll('ひらがなカタカナ')), 'ひ+ら+が+な+カ+タ+カ+ナ');
    });

    test('empty text', () {
      expect(keepAll(''), '');
    });
  });

  group('keepAllRuns', () {
    test('joins a word that continues in the next run', () {
      expect(
        keepAllRuns(['굵게', '입니다 ', '보통']).map(show),
        ['굵+게', '+입+니+다 ', '보+통'],
      );
    });

    test('does not join after a space or before punctuation', () {
      expect(
        keepAllRuns(['굵게 ', '입니다', '.', '끝']).map(show),
        ['굵+게 ', '입+니+다', '.', '끝'],
      );
    });

    test('skips empty runs', () {
      expect(
        keepAllRuns(['가', '', '나']).map(show),
        ['가', '', '+나'],
      );
    });

    test('leaves Latin runs unchanged', () {
      expect(keepAllRuns(['bold', 'text']), ['bold', 'text']);
    });
  });
}
