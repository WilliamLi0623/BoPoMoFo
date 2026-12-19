class UnknownPinyinError extends FormatException {
  UnknownPinyinError(String input) : super('Unknown pinyin syllable: $input');
}

const _mapping = <String, String>{
  'ma': 'ㄇㄚ', 'zhong': 'ㄓㄨㄥ', 'zhi': 'ㄓ', 'shi': 'ㄕ',
  'ju': 'ㄐㄩ', 'chi': 'ㄔ', 'ri': 'ㄖ', 'zi': 'ㄗ', 'ci': 'ㄘ',
  'si': 'ㄙ', 'qu': 'ㄑㄩ', 'xu': 'ㄒㄩ', 'yi': 'ㄧ', 'wu': 'ㄨ',
  'yu': 'ㄩ', 'you': 'ㄧㄡ', 'wei': 'ㄨㄟ', 'wen': 'ㄨㄣ', 'yong': 'ㄩㄥ',
  'ba': 'ㄅㄚ', 'bo': 'ㄅㄛ', 'bi': 'ㄅㄧ', 'bu': 'ㄅㄨ',
  'pa': 'ㄆㄚ', 'fa': 'ㄈㄚ',
  'da': 'ㄉㄚ', 'de': 'ㄉㄜ', 'di': 'ㄉㄧ', 'du': 'ㄉㄨ',
  'ga': 'ㄍㄚ', 'ge': 'ㄍㄜ', 'gu': 'ㄍㄨ', 'ka': 'ㄎㄚ',
  'la': 'ㄌㄚ', 'le': 'ㄌㄜ', 'li': 'ㄌㄧ', 'lu': 'ㄌㄨ',
  'na': 'ㄋㄚ', 'ne': 'ㄋㄜ', 'ni': 'ㄋㄧ', 'nu': 'ㄋㄨ',
  // Course syllables added so guided lessons reach every zhuyin symbol
  // (see LearningLesson examples in app/bopomofo).
  'ta': 'ㄊㄚ', 'te': 'ㄊㄜ', 'he': 'ㄏㄜ',
  'ji': 'ㄐㄧ', 'qi': 'ㄑㄧ', 'xi': 'ㄒㄧ',
  'bai': 'ㄅㄞ', 'bei': 'ㄅㄟ', 'bao': 'ㄅㄠ', 'dou': 'ㄉㄡ',
  'ban': 'ㄅㄢ', 'ben': 'ㄅㄣ', 'bang': 'ㄅㄤ', 'deng': 'ㄉㄥ',
  'er': 'ㄦ', 'ye': 'ㄧㄝ',
};

const _palatalOnsets = {'j', 'q', 'x', 'y'};
const _toneDigits = {'1', '2', '3', '4', '5'};

/// Returns the canonical lookup key for [pinyin].
///
/// Trims surrounding whitespace and lowercases the input, rewrites the
/// palatal `ü`/`v` spelling variants that follow `j`, `q`, `x`, or `y`
/// (`jü`/`jv`, `qü`/`qv`, `xü`/`xv`, `yü`/`yv`, `yüe`/`yve`, ...) into their
/// plain `u` spellings, and strips at most one optional trailing tone digit
/// `1`-`5`. Inputs whose last character is not a tone digit in `1`-`5`
/// (including `0`, `6`-`9`, or several trailing digits) are left untouched so
/// that lookups fail loudly instead of silently matching.
String normalizePinyin(String pinyin) {
  var value = pinyin.trim().toLowerCase();
  if (value.length >= 2) {
    final onset = value[0];
    final medial = value[1];
    if (_palatalOnsets.contains(onset) && (medial == 'ü' || medial == 'v')) {
      value = value.replaceRange(1, 2, 'u');
    }
  }
  if (value.length >= 2 && _toneDigits.contains(value[value.length - 1])) {
    value = value.substring(0, value.length - 1);
  }
  return value;
}

String toZhuyin(String pinyin) {
  final result = _mapping[normalizePinyin(pinyin)];
  if (result == null) throw UnknownPinyinError(pinyin);
  return result;
}
