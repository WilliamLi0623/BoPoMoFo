import 'package:test/test.dart';

import 'package:domain/domain.dart';

void main() {
  test('LearningEvent round-trips with timestamps and skill', () {
    final occurredAt = DateTime.utc(2026, 9, 22, 8, 30, 12, 345);
    final event = LearningEvent(
      eventId: 'event-1',
      userId: 'user-1',
      deviceId: 'device-1',
      itemId: 'item-1',
      skill: Skill.production,
      occurredAt: occurredAt,
      correct: true,
      latencyMs: 812,
      hintCount: 1,
      retryCount: 0,
      response: 'ㄇㄚ',
    );

    final restored = LearningEvent.fromMap(event.toMap());

    expect(restored.eventId, event.eventId);
    expect(restored.skill, Skill.production);
    expect(restored.occurredAt, occurredAt);
    expect(restored.toMap(), event.toMap());
  });

  test('LearningEvent rejects an empty event id', () {
    expect(
      () => LearningEvent(
        eventId: '',
        userId: 'user-1',
        deviceId: 'device-1',
        itemId: 'item-1',
        skill: Skill.recognition,
        occurredAt: DateTime.utc(2026),
        correct: false,
        latencyMs: 0,
        hintCount: 0,
        retryCount: 0,
      ),
      throwsArgumentError,
    );
  });

  test('LearningEvent rejects a whitespace-only event id', () {
    expect(
      () => LearningEvent(
        eventId: '   ',
        userId: 'user-1',
        deviceId: 'device-1',
        itemId: 'item-1',
        skill: Skill.recognition,
        occurredAt: DateTime.utc(2026),
        correct: false,
        latencyMs: 0,
        hintCount: 0,
        retryCount: 0,
      ),
      throwsArgumentError,
    );
  });

  test('LearningEvent null response round-trips as null', () {
    final event = LearningEvent(
      eventId: 'event-2',
      userId: 'user-1',
      deviceId: 'device-1',
      itemId: 'item-1',
      skill: Skill.recognition,
      occurredAt: DateTime.utc(2026, 9, 22, 8, 30, 12),
      correct: false,
      latencyMs: 0,
      hintCount: 0,
      retryCount: 0,
    );

    expect(event.response, isNull);
    expect(event.toMap()['response'], isNull);

    final restored = LearningEvent.fromMap(event.toMap());

    expect(restored.response, isNull);
    expect(restored.toMap(), event.toMap());
  });

  test('ReviewAttempt defaults latencyMs and response while preserving required fields', () {
    final occurredAt = DateTime.utc(2026, 9, 22, 8, 30, 12);

    final defaulted = ReviewAttempt(
      itemId: 'item-1',
      skill: Skill.recognition,
      correct: false,
      occurredAt: occurredAt,
    );

    expect(defaulted.latencyMs, 0);
    expect(defaulted.response, isNull);
    expect(defaulted.itemId, 'item-1');
    expect(defaulted.skill, Skill.recognition);
    expect(defaulted.correct, isFalse);
    expect(defaulted.occurredAt, occurredAt);

    final explicit = ReviewAttempt(
      itemId: 'item-2',
      skill: Skill.production,
      correct: true,
      occurredAt: occurredAt,
      latencyMs: 812,
      response: 'ㄇㄚ',
    );

    expect(explicit.latencyMs, 812);
    expect(explicit.response, 'ㄇㄚ');
    expect(explicit.itemId, 'item-2');
    expect(explicit.skill, Skill.production);
    expect(explicit.correct, isTrue);
    expect(explicit.occurredAt, occurredAt);
  });

  test('DashboardSnapshot defaults counters and Symbol/Syllable preserve their fields', () {
    const snapshot = DashboardSnapshot();

    expect(snapshot.dueCount, 0);
    expect(snapshot.masteredCount, 0);

    const symbol = Symbol(
      id: 'bopomofo-m',
      glyph: 'ㄇ',
      category: 'initial',
      pinyin: 'm',
      keyboardKey: 'b',
    );

    expect(symbol.id, 'bopomofo-m');
    expect(symbol.glyph, 'ㄇ');
    expect(symbol.category, 'initial');
    expect(symbol.pinyin, 'm');
    expect(symbol.keyboardKey, 'b');

    const syllable = Syllable(
      id: 'ma1',
      zhuyin: 'ㄇㄚ',
      pinyin: 'mā',
      initial: 'm',
      medial: null,
      finalSymbol: 'a',
      tone: 1,
    );

    expect(syllable.id, 'ma1');
    expect(syllable.zhuyin, 'ㄇㄚ');
    expect(syllable.pinyin, 'mā');
    expect(syllable.initial, 'm');
    expect(syllable.medial, isNull);
    expect(syllable.finalSymbol, 'a');
    expect(syllable.tone, 1);
  });
}
