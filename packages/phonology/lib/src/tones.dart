import 'mappings.dart';

/// Zhuyin tone marks by tone number. The first tone is written without a
/// mark and tone 5 is the neutral tone.
const zhuyinToneMarks = <int, String>{1: '', 2: 'ˊ', 3: 'ˇ', 4: 'ˋ', 5: '˙'};

/// Keys that enter each tone on the standard (Daqian) layout. The space bar
/// enters the first tone.
const toneKeyboardKeys = <int, String>{1: ' ', 2: '6', 3: '3', 4: '4', 5: '7'};

const _pinyinToneVowels = <String, String>{
  'a': 'āáǎà',
  'e': 'ēéěè',
  'i': 'īíǐì',
  'o': 'ōóǒò',
  'u': 'ūúǔù',
};

String _markFor(int tone) {
  final mark = zhuyinToneMarks[tone];
  if (mark == null) throw ArgumentError.value(tone, 'tone', 'must be 1 to 5');
  return mark;
}

/// Zhuyin for a mapped pinyin syllable in the given tone. Tones two to four
/// follow the syllable; the neutral-tone dot comes before it in horizontal
/// text.
String toZhuyinWithTone(String pinyin, int tone) {
  final mark = _markFor(tone);
  final zhuyin = toZhuyin(pinyin);
  return tone == 5 ? '$mark$zhuyin' : '$zhuyin$mark';
}

/// Pinyin for a mapped syllable with its tone diacritic. The neutral tone is
/// written without a mark.
String toPinyinWithTone(String pinyin, int tone) {
  _markFor(tone);
  toZhuyin(pinyin); // Only syllables in the checked mapping are accepted.
  final syllable = pinyin.trim().toLowerCase();
  if (tone == 5) return syllable;
  final index = _markedVowelIndex(syllable);
  final vowel = syllable[index];
  final marked = _pinyinToneVowels[vowel]![tone - 1];
  return syllable.replaceRange(index, index + 1, marked);
}

// a or e takes the mark; in "ou" the o does; otherwise the last vowel.
int _markedVowelIndex(String syllable) {
  for (final vowel in ['a', 'e']) {
    final index = syllable.indexOf(vowel);
    if (index >= 0) return index;
  }
  final ou = syllable.indexOf('ou');
  if (ou >= 0) return ou;
  for (var index = syllable.length - 1; index >= 0; index--) {
    if (_pinyinToneVowels.containsKey(syllable[index])) return index;
  }
  throw UnknownPinyinError(syllable);
}
