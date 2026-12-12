import 'package:test/test.dart';

import 'package:phonology/phonology.dart';

void main() {
  test('zhuyin writes tones two to four after the syllable', () {
    expect(toZhuyinWithTone('ma', 1), 'ㄇㄚ');
    expect(toZhuyinWithTone('ma', 2), 'ㄇㄚˊ');
    expect(toZhuyinWithTone('ma', 3), 'ㄇㄚˇ');
    expect(toZhuyinWithTone('ma', 4), 'ㄇㄚˋ');
    expect(toZhuyinWithTone('shi', 4), 'ㄕˋ');
    expect(toZhuyinWithTone('you', 3), 'ㄧㄡˇ');
  });

  test('zhuyin writes the neutral tone dot before the syllable', () {
    expect(toZhuyinWithTone('ma', 5), '˙ㄇㄚ');
    expect(toZhuyinWithTone('de', 5), '˙ㄉㄜ');
  });

  test('pinyin puts the tone mark on the main vowel', () {
    expect(toPinyinWithTone('ma', 1), 'mā');
    expect(toPinyinWithTone('ma', 2), 'má');
    expect(toPinyinWithTone('ma', 3), 'mǎ');
    expect(toPinyinWithTone('ma', 4), 'mà');
    // a and e take the mark wherever they stand.
    expect(toPinyinWithTone('bao', 2), 'báo');
    expect(toPinyinWithTone('bai', 3), 'bǎi');
    expect(toPinyinWithTone('wei', 4), 'wèi');
    expect(toPinyinWithTone('ye', 3), 'yě');
    // ou marks the o; otherwise the last vowel takes the mark.
    expect(toPinyinWithTone('you', 3), 'yǒu');
    expect(toPinyinWithTone('dou', 4), 'dòu');
    expect(toPinyinWithTone('shi', 2), 'shí');
    expect(toPinyinWithTone('yu', 3), 'yǔ');
    expect(toPinyinWithTone('zhong', 1), 'zhōng');
    expect(toPinyinWithTone('bo', 1), 'bō');
  });

  test('pinyin leaves the neutral tone unmarked', () {
    expect(toPinyinWithTone('ma', 5), 'ma');
    expect(toPinyinWithTone('le', 5), 'le');
  });

  test('every mapped syllable gets exactly one mark in each marked tone', () {
    const marked = 'āáǎàēéěèīíǐìōóǒòūúǔù';
    for (final pinyin in ['ma', 'zhong', 'ju', 'yong', 'er', 'wen', 'deng']) {
      for (final tone in [1, 2, 3, 4]) {
        final written = toPinyinWithTone(pinyin, tone);
        expect(written.runes.length, pinyin.runes.length, reason: written);
        expect(
          written.runes
              .where((rune) => marked.contains(String.fromCharCode(rune))),
          hasLength(1),
          reason: written,
        );
      }
    }
  });

  test('tone marks and keys cover the five tones', () {
    expect(tones, [1, 2, 3, 4, 5]);
    expect(zhuyinToneMarks, {1: '', 2: 'ˊ', 3: 'ˇ', 4: 'ˋ', 5: '˙'});
    // Standard (Daqian) layout: the space bar enters the first tone.
    expect(toneKeyboardKeys, {1: ' ', 2: '6', 3: '3', 4: '4', 5: '7'});
    final symbolKeys = symbols.map((symbol) => symbol.keyboardKey).toSet();
    expect(symbolKeys.intersection(toneKeyboardKeys.values.toSet()), isEmpty);
  });

  test('unknown syllables and tones are rejected', () {
    expect(() => toZhuyinWithTone('not-a-syllable', 1),
        throwsA(isA<UnknownPinyinError>()));
    expect(() => toPinyinWithTone('not-a-syllable', 1),
        throwsA(isA<UnknownPinyinError>()));
    expect(() => toZhuyinWithTone('ma', 0), throwsArgumentError);
    expect(() => toPinyinWithTone('ma', 6), throwsArgumentError);
  });
}
