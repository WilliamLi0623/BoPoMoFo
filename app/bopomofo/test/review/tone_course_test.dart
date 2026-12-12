import 'package:bopomofo/features/lesson/learning_path.dart';
import 'package:bopomofo/features/lesson/lesson_page.dart';
import 'package:bopomofo/features/onboarding/onboarding_page.dart';
import 'package:bopomofo/features/review/audio_asset_manifest.dart';
import 'package:bopomofo/features/review/question_view.dart';
import 'package:bopomofo/features/review/starter_question_bank.dart';
import 'package:bopomofo/l10n/app_localizations.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learning_engine/learning_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<List<List<QuizPrompt>>> lessonPrompts() async {
    final manifest = await AudioAssetManifest.load(rootBundle);
    return [
      for (final lesson in lessonsForPath(LearningPath.tones))
        starterPromptsForLesson(lesson, manifest),
    ];
  }

  test('first tone lesson contrasts the four marked tones in both directions',
      () async {
    expect(lessonsForPath(LearningPath.tones).map((lesson) => lesson.scope), [
      'tones',
      'tones.lesson-2',
      'tones.lesson-3',
      'tones.lesson-4',
    ]);
    final first = (await lessonPrompts()).first;

    final toZhuyin =
        first.where((prompt) => prompt.promptKey == 'quiz.toneZhuyin').toList();
    expect({
      for (final prompt in toZhuyin)
        prompt.promptArguments['pinyin']: prompt.expectedAnswer,
    }, {
      'mā': 'ㄇㄚ',
      'má': 'ㄇㄚˊ',
      'mǎ': 'ㄇㄚˇ',
      'mà': 'ㄇㄚˋ',
    });
    for (final prompt in toZhuyin) {
      expect(prompt.type, QuizType.recognition);
      expect(prompt.skill, Skill.pinyinConversion);
      expect(prompt.options, ['ㄇㄚ', 'ㄇㄚˊ', 'ㄇㄚˇ', 'ㄇㄚˋ']);
    }
    // Questions do not simply walk up the tones in order.
    expect(toZhuyin.map((prompt) => prompt.expectedAnswer).toList(),
        isNot(['ㄇㄚ', 'ㄇㄚˊ', 'ㄇㄚˇ', 'ㄇㄚˋ']));

    final toPinyin =
        first.where((prompt) => prompt.promptKey == 'quiz.tonePinyin').toList();
    expect({
      for (final prompt in toPinyin)
        prompt.promptArguments['zhuyin']: prompt.expectedAnswer,
    }, {
      'ㄇㄚ': 'mā',
      'ㄇㄚˊ': 'má',
      'ㄇㄚˇ': 'mǎ',
      'ㄇㄚˋ': 'mà',
    });
    for (final prompt in toPinyin) {
      expect(prompt.type, QuizType.recognition);
      expect(prompt.skill, Skill.recognition);
      expect(prompt.options, ['mā', 'má', 'mǎ', 'mà']);
    }
    // Both directions rehearse the same item under different skills.
    expect(toZhuyin.map((prompt) => prompt.itemId).toSet(),
        toPinyin.map((prompt) => prompt.itemId).toSet());
  });

  test('each tone key is taught in the lesson that introduces its mark',
      () async {
    Map<String?, String> keys(List<QuizPrompt> prompts) => {
          for (final prompt in prompts)
            if (prompt.promptKey == 'quiz.toneKey')
              prompt.promptArguments['mark']: prompt.expectedAnswer,
        };
    final lessons = await lessonPrompts();
    expect(keys(lessons[0]), {'ˊ': '6', 'ˇ': '3', 'ˋ': '4'});
    expect(keys(lessons[1]), isEmpty);
    expect(keys(lessons[2]), {'˙': '7'});
    expect(keys(lessons[3]), isEmpty);
    for (final prompt in lessons.expand((prompts) => prompts)) {
      if (prompt.promptKey != 'quiz.toneKey') continue;
      expect(prompt.skill, Skill.keyboard);
      expect(prompt.type, QuizType.recognition);
      expect(prompt.options, ['3', '4', '6', '7']);
    }
  });

  test('neutral tone lesson contrasts the two unmarked spellings', () async {
    final neutral = (await lessonPrompts())[2];
    final answers = {
      for (final prompt in neutral)
        if (prompt.promptKey == 'quiz.toneZhuyin')
          prompt.promptArguments['pinyin']: prompt,
    };
    // Unmarked pinyin is the neutral tone; unmarked zhuyin is the first tone.
    expect(answers['ma']!.expectedAnswer, '˙ㄇㄚ');
    expect(answers['mā']!.expectedAnswer, 'ㄇㄚ');
    expect(answers['le']!.expectedAnswer, '˙ㄌㄜ');
    expect(answers['ma']!.options, containsAll(['ㄇㄚ', '˙ㄇㄚ']));
  });

  test('tone questions join the review bank once under stable ids', () async {
    final manifest = await AudioAssetManifest.load(rootBundle);
    final bankIds =
        buildStarterQuestionBank(manifest).map((prompt) => prompt.id).toList();
    expect(bankIds, containsAll(['tone-zhuyin-ma-3', 'tone-pinyin-ma-3']));
    expect(bankIds, contains('tone-key-3'));
    for (final prompt in (await lessonPrompts()).expand((prompts) => prompts)) {
      expect(bankIds.where((id) => id == prompt.id), hasLength(1),
          reason: prompt.id);
    }
  });

  testWidgets('tone lesson lists both spellings and names the keys',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
          body: LessonPage(
        path: LearningPath.tones,
        onPractice: (_) async => null,
        onReview: () {},
      )),
    ));
    await tester.pumpAndSettle();

    expect(find.text('mā → ㄇㄚ'), findsOneWidget);
    expect(find.text('mǎ → ㄇㄚˇ'), findsOneWidget);
    expect(find.textContaining('space bar'), findsOneWidget);
    expect(find.text('Practise tone marks'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('course-lesson-3')));
    await tester.pumpAndSettle();
    expect(find.text('ma → ˙ㄇㄚ'), findsOneWidget);
    expect(find.textContaining('neutral tone'), findsOneWidget);
  });

  testWidgets('tone questions are worded for each direction', (tester) async {
    final prompts = {
      for (final prompt in (await tester.runAsync(lessonPrompts))!.first)
        prompt.id: prompt,
    };
    Future<void> show(String id) async {
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: QuestionView(
            key: ValueKey(id),
            prompt: prompts[id]!,
            audioPlayer: FakeAudioPromptPlayer(),
            onSubmit: (_) {},
            disabled: false,
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await show('tone-zhuyin-ma-3');
    expect(find.text('Which Bopomofo spelling matches mǎ?'), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-option-ㄇㄚˇ')), findsOneWidget);

    await show('tone-pinyin-ma-3');
    expect(find.text('Which Pinyin spelling matches ㄇㄚˇ?'), findsOneWidget);

    await show('tone-key-3');
    expect(find.text('Which key types the tone mark ˇ?'), findsOneWidget);
  });

  testWidgets('onboarding offers the tone course', (tester) async {
    final deps = await tester.runAsync(createTestDependencies);
    addTearDown(() => deps!.repository.close());
    LearningPath? selected;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: OnboardingPage(
          learningEngine: deps!.learningEngine,
          authService: deps.authService,
          syncService: deps.syncService,
          repository: deps.repository,
          onPathSelected: (path) => selected = path,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('path-tones')));
    expect(selected, LearningPath.tones);
  });
}
