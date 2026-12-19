import 'package:test/test.dart';

import 'package:phonology/phonology.dart';

void main() {
  test('converts required pinyin mappings', () {
    expect(toZhuyin('ma'), 'ㄇㄚ');
    expect(toZhuyin('zhong'), 'ㄓㄨㄥ');
    expect(toZhuyin('zhi'), 'ㄓ');
    expect(toZhuyin('shi'), 'ㄕ');
    expect(toZhuyin('ju'), 'ㄐㄩ');
    // Course syllables added so guided lessons reach every zhuyin symbol.
    expect(toZhuyin('ta'), 'ㄊㄚ');
    expect(toZhuyin('te'), 'ㄊㄜ');
    expect(toZhuyin('he'), 'ㄏㄜ');
    expect(toZhuyin('ji'), 'ㄐㄧ');
    expect(toZhuyin('qi'), 'ㄑㄧ');
    expect(toZhuyin('xi'), 'ㄒㄧ');
    expect(toZhuyin('bai'), 'ㄅㄞ');
    expect(toZhuyin('bei'), 'ㄅㄟ');
    expect(toZhuyin('bao'), 'ㄅㄠ');
    expect(toZhuyin('dou'), 'ㄉㄡ');
    expect(toZhuyin('ban'), 'ㄅㄢ');
    expect(toZhuyin('ben'), 'ㄅㄣ');
    expect(toZhuyin('bang'), 'ㄅㄤ');
    expect(toZhuyin('deng'), 'ㄉㄥ');
    expect(toZhuyin('er'), 'ㄦ');
    expect(toZhuyin('ye'), 'ㄧㄝ');
  });

  test('exposes all 37 symbols with stable keyboard keys', () {
    expect(symbols, hasLength(37));
    expect(symbols.map((symbol) => symbol.id).toSet(), hasLength(37));
    expect(symbols.map((symbol) => symbol.keyboardKey).toSet(), hasLength(37));

    final keyboardByGlyph = {
      'ㄅ': '1', 'ㄆ': 'q', 'ㄇ': 'a', 'ㄈ': 'z',
      'ㄉ': '2', 'ㄊ': 'w', 'ㄋ': 's', 'ㄌ': 'x',
      'ㄍ': 'e', 'ㄎ': 'd', 'ㄏ': 'c', 'ㄐ': 'r',
      'ㄑ': 'f', 'ㄒ': 'v', 'ㄓ': '5', 'ㄔ': 't',
      'ㄕ': 'g', 'ㄖ': 'b', 'ㄗ': 'y', 'ㄘ': 'h',
      'ㄙ': 'n', 'ㄧ': 'u', 'ㄨ': 'j', 'ㄩ': 'm',
      'ㄚ': '8', 'ㄛ': 'i', 'ㄜ': 'k', 'ㄝ': ',',
      'ㄞ': '9', 'ㄟ': 'o', 'ㄠ': 'l', 'ㄡ': '.',
      'ㄢ': '0', 'ㄣ': 'p', 'ㄤ': ';', 'ㄥ': '/', 'ㄦ': '-',
    };
    expect({
      for (final symbol in symbols) symbol.glyph: symbol.keyboardKey,
    }, keyboardByGlyph);
  });

  test('reports every required member of every trap family', () {
    expect(trapFor('shi').expected, 'ㄕ');
    expect(
      trapFamilies[0].map((trap) => '${trap.input}:${trap.expected}'),
      containsAll(['zhi:ㄓ', 'chi:ㄔ', 'shi:ㄕ', 'ri:ㄖ']),
    );
    expect(
      trapFamilies[1].map((trap) => '${trap.input}:${trap.expected}'),
      containsAll(['zi:ㄗ', 'ci:ㄘ', 'si:ㄙ']),
    );
    expect(
      trapFamilies[2].map((trap) => '${trap.input}:${trap.expected}'),
      containsAll(['ju:ㄐㄩ', 'qu:ㄑㄩ', 'xu:ㄒㄩ']),
    );
    expect(
      trapFamilies[3].map((trap) => '${trap.input}:${trap.expected}'),
      containsAll(['yi:ㄧ', 'wu:ㄨ', 'yu:ㄩ']),
    );
    expect(
      trapFamilies[4].map((trap) => '${trap.input}:${trap.expected}'),
      containsAll(['you:ㄧㄡ', 'wei:ㄨㄟ', 'wen:ㄨㄣ', 'yong:ㄩㄥ']),
    );
  });

  test('unknown pinyin is a typed conversion error', () {
    expect(() => toZhuyin('not-a-syllable'), throwsA(isA<UnknownPinyinError>()));
  });

  test('toZhuyin trims, lowercases, and strips one tone digit', () {
    expect(toZhuyin(' MA1 '), 'ㄇㄚ');
    expect(toZhuyin('zhong4'), 'ㄓㄨㄥ');
    expect(toZhuyin('SHI5'), 'ㄕ');
    expect(toZhuyin('\tjü3\n'), 'ㄐㄩ');
  });

  test('toZhuyin accepts palatal ü and v spelling variants', () {
    expect(toZhuyin('jü'), 'ㄐㄩ');
    expect(toZhuyin('jv'), 'ㄐㄩ');
    expect(toZhuyin('qv'), 'ㄑㄩ');
    expect(toZhuyin('xü'), 'ㄒㄩ');
    expect(toZhuyin('xv'), 'ㄒㄩ');
    expect(toZhuyin('yv2'), 'ㄩ');
    expect(toZhuyin('YÜ3'), 'ㄩ');
    // 'yue' has no mapping entry, so verify the helper rewrite directly.
    expect(normalizePinyin('yüe'), 'yue');
    expect(normalizePinyin('yve'), 'yue');
  });

  test('toZhuyin rejects digits that are not tone marks 1-5', () {
    for (final input in ['ma0', 'ma6', 'ma12', '', '   ']) {
      expect(() => toZhuyin(input), throwsA(isA<UnknownPinyinError>()),
          reason: 'input: $input');
    }
  });

  test('toZhuyin reports the original input in UnknownPinyinError', () {
    try {
      toZhuyin('ma12');
      fail('expected UnknownPinyinError');
    } on UnknownPinyinError catch (error) {
      expect(error.message, contains('ma12'));
    }
  });

  test('trapFor matches normalized pinyin variants', () {
    expect(trapFor(' shi ').expected, 'ㄕ');
    expect(trapFor('ZHI2').expected, 'ㄓ');
    expect(trapFor('jü3').expected, 'ㄐㄩ');
    expect(trapFor('xv').expected, 'ㄒㄩ');
  });

  test('trapFor explains that you begins with ㄧ', () {
    expect(trapFor('you').explanation, 'you begins with ㄧ');
    expect(trapFor('you4').explanation, 'you begins with ㄧ');
  });

  test('isTrapPinyin recognizes trap variants and rejects non-traps', () {
    expect(isTrapPinyin('shi'), isTrue);
    expect(isTrapPinyin(' ZHI2 '), isTrue);
    expect(isTrapPinyin('jü'), isTrue);
    expect(isTrapPinyin('you4'), isTrue);

    expect(isTrapPinyin('ma'), isFalse);
    expect(isTrapPinyin('ba1'), isFalse);
    expect(isTrapPinyin('not-a-syllable'), isFalse);
    expect(isTrapPinyin(''), isFalse);
  });
}
