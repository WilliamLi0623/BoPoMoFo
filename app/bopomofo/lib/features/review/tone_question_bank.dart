import 'package:domain/domain.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:phonology/phonology.dart' as phonology;

/// One step of the tone course: the syllables it uses and the tones it
/// contrasts on each of them.
class ToneDrill {
  const ToneDrill(this.examples, this.tones);

  final List<String> examples;
  final List<int> tones;
}

// Each example is an ordinary Mandarin syllable in every tone listed with it,
// and is checked through the phonology mappings before use.
const toneDrills = <ToneDrill>[
  ToneDrill(['ma'], [1, 2, 3, 4]),
  // The pinyin mark moves between vowels; the zhuyin mark stays at the end.
  ToneDrill(['bao', 'you'], [1, 2, 3, 4]),
  // Unmarked pinyin is the neutral tone; unmarked zhuyin is the first tone.
  ToneDrill(['ma', 'le'], [1, 4, 5]),
  // Syllables written with a single zhuyin symbol.
  ToneDrill(['shi', 'yu'], [1, 2, 3, 4]),
];

// Fixed question orders, so a lesson never simply walks up the tones.
const _zhuyinOrder = <int>[3, 1, 5, 4, 2];
const _pinyinOrder = <int>[2, 5, 4, 1, 3];
const _keyChoiceOrder = <int>[3, 4, 2, 5];

/// Questions for one step of the tone course: both reading directions for
/// each syllable and tone, then the key for each mark the step introduces.
List<QuizPrompt> tonePromptsForDrill(int index) {
  final drill = toneDrills[index];
  final tones = drill.tones.toSet();
  final result = <QuizPrompt>[];
  for (final tone in _zhuyinOrder.where(tones.contains)) {
    for (final pinyin in drill.examples) {
      result.add(QuizPrompt(
        id: 'tone-zhuyin-$pinyin-$tone',
        itemId: 'syllable-$pinyin-tone-$tone',
        skill: Skill.pinyinConversion,
        type: QuizType.recognition,
        promptKey: 'quiz.toneZhuyin',
        promptArguments: {'pinyin': phonology.toPinyinWithTone(pinyin, tone)},
        expectedAnswer: phonology.toZhuyinWithTone(pinyin, tone),
        options: [
          for (final choice in drill.tones)
            phonology.toZhuyinWithTone(pinyin, choice),
        ],
      ));
    }
  }
  for (final tone in _pinyinOrder.where(tones.contains)) {
    for (final pinyin in drill.examples) {
      result.add(QuizPrompt(
        id: 'tone-pinyin-$pinyin-$tone',
        itemId: 'syllable-$pinyin-tone-$tone',
        skill: Skill.recognition,
        type: QuizType.recognition,
        promptKey: 'quiz.tonePinyin',
        promptArguments: {'zhuyin': phonology.toZhuyinWithTone(pinyin, tone)},
        expectedAnswer: phonology.toPinyinWithTone(pinyin, tone),
        options: [
          for (final choice in drill.tones)
            phonology.toPinyinWithTone(pinyin, choice),
        ],
      ));
    }
  }
  // The first tone has no mark and is entered with the space bar, so only
  // the marked tones get a key question, each in the step that introduces it.
  final earlier = <int>{
    for (final previous in toneDrills.take(index)) ...previous.tones,
  };
  for (final tone in _zhuyinOrder.where(tones.contains)) {
    if (tone == 1 || earlier.contains(tone)) continue;
    result.add(QuizPrompt(
      id: 'tone-key-$tone',
      itemId: 'tone-$tone',
      skill: Skill.keyboard,
      type: QuizType.recognition,
      promptKey: 'quiz.toneKey',
      promptArguments: {'mark': phonology.zhuyinToneMarks[tone]!},
      expectedAnswer: phonology.toneKeyboardKeys[tone]!,
      options: [
        for (final choice in _keyChoiceOrder)
          phonology.toneKeyboardKeys[choice]!,
      ],
    ));
  }
  return List.unmodifiable(result);
}

/// Every tone question once, so mixed reviews can bring due ones back.
List<QuizPrompt> buildToneQuestionBank() {
  final seen = <String>{};
  return List.unmodifiable([
    for (var index = 0; index < toneDrills.length; index++)
      for (final prompt in tonePromptsForDrill(index))
        if (seen.add(prompt.id)) prompt,
  ]);
}
