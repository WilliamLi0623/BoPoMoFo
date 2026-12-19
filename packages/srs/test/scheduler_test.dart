import 'package:test/test.dart';

import 'package:srs/srs.dart';
import 'package:domain/domain.dart';

void main() {
  final t0 = DateTime.utc(2026, 9, 22, 12);

  ReviewState initial() => ReviewState(
        itemId: 'ㄓ',
        skill: Skill.recognition,
        difficulty: 5,
        stability: 1,
        dueAt: t0,
        reps: 0,
      );

  test('scheduler is deterministic for the same state, rating, and time', () {
    final scheduler = FsrsScheduler();

    final first = scheduler.schedule(initial(), ReviewRating.good, t0);
    final second = scheduler.schedule(initial(), ReviewRating.good, t0);

    expect(first.dueAt, second.dueAt);
    expect(first.stability, second.stability);
    expect(first.difficulty, second.difficulty);
    expect((first as FsrsReviewState).algorithmVersion, algorithmVersion);
  });

  test('again is earlier than good and easy grows stability more than hard', () {
    final scheduler = FsrsScheduler();
    final again = scheduler.schedule(initial(), ReviewRating.again, t0);
    final good = scheduler.schedule(initial(), ReviewRating.good, t0);
    final hard = scheduler.schedule(initial(), ReviewRating.hard, t0);
    final easy = scheduler.schedule(initial(), ReviewRating.easy, t0);

    expect(again.dueAt.isBefore(good.dueAt), isTrue);
    expect(easy.stability, greaterThan(hard.stability));
  });

  test('scheduler preserves an input algorithm version', () {
    final scheduler = FsrsScheduler();
    final versioned = FsrsReviewState(
      itemId: 'ㄓ', skill: Skill.recognition, difficulty: 5,
      stability: 1, dueAt: t0, reps: 1, algorithmVersion: 'fsrs-lite-0',
    );

    final result = scheduler.schedule(versioned, ReviewRating.good, t0);

    expect((result as FsrsReviewState).algorithmVersion, 'fsrs-lite-0');
  });

  test('on-time good reviews reach mastery in five reviews', () {
    final scheduler = const FsrsScheduler();
    var state = initial();
    final expected = [2.0, 4.0, 8.0, 16.0, 32.0];

    for (var i = 0; i < 5; i++) {
      state = scheduler.schedule(state, ReviewRating.good, state.dueAt);
      expect(state.stability, closeTo(expected[i], 1e-9));
      if (i < 4) {
        expect(state.stability, lessThan(21));
      } else {
        expect(state.stability, greaterThanOrEqualTo(21));
      }
    }

    expect(state.reps, 5);
  });

  test('same-instant repeats earn no extra stability', () {
    final scheduler = const FsrsScheduler();
    var state = initial();

    for (var i = 0; i < 10; i++) {
      state = scheduler.schedule(state, ReviewRating.good, t0);
    }

    expect(state.stability, closeTo(2.0, 1e-9));
    expect(state.dueAt, t0.add(const Duration(days: 2)));
  });

  test('early review earns proportional credit', () {
    final scheduler = const FsrsScheduler();
    final state = ReviewState(
      itemId: 'ㄓ',
      skill: Skill.recognition,
      difficulty: 5,
      stability: 4,
      lastReviewAt: t0,
      dueAt: t0.add(const Duration(days: 4)),
      reps: 1,
    );

    final now = t0.add(const Duration(days: 2));
    final result = scheduler.schedule(state, ReviewRating.good, now);

    expect(result.stability, closeTo(6.0, 1e-9));
    expect(result.dueAt, now.add(const Duration(days: 6)));
  });

  test('late review credit is capped', () {
    final scheduler = const FsrsScheduler();
    final state = ReviewState(
      itemId: 'ㄓ',
      skill: Skill.recognition,
      difficulty: 5,
      stability: 4,
      lastReviewAt: t0,
      dueAt: t0.add(const Duration(days: 4)),
      reps: 1,
    );

    final result =
        scheduler.schedule(state, ReviewRating.good, t0.add(const Duration(days: 40)));

    expect(result.stability, closeTo(8.0, 1e-9));
  });

  test('successful ratings never shrink stability and stay ordered', () {
    final scheduler = const FsrsScheduler();
    final state = ReviewState(
      itemId: 'ㄓ',
      skill: Skill.recognition,
      difficulty: 5,
      stability: 10,
      lastReviewAt: t0,
      dueAt: t0.add(const Duration(days: 10)),
      reps: 1,
    );
    final now = state.dueAt;

    final hard = scheduler.schedule(state, ReviewRating.hard, now);
    final good = scheduler.schedule(state, ReviewRating.good, now);
    final easy = scheduler.schedule(state, ReviewRating.easy, now);

    expect(hard.stability, closeTo(12.0, 1e-9));
    expect(good.stability, closeTo(20.0, 1e-9));
    expect(easy.stability, closeTo(25.0, 1e-9));
    expect(hard.stability, greaterThanOrEqualTo(10));
    expect(good.stability, greaterThanOrEqualTo(10));
    expect(easy.stability, greaterThanOrEqualTo(10));
    expect(hard.dueAt.isBefore(good.dueAt), isTrue);
    expect(good.dueAt.isBefore(easy.dueAt), isTrue);
  });

  test('again resets stability and is due in ten minutes', () {
    final scheduler = const FsrsScheduler();
    final state = ReviewState(
      itemId: 'ㄓ',
      skill: Skill.recognition,
      difficulty: 5,
      stability: 10,
      lastReviewAt: t0,
      dueAt: t0.add(const Duration(days: 10)),
      reps: 1,
    );
    final now = state.dueAt;

    final result = scheduler.schedule(state, ReviewRating.again, now);

    expect(result.stability, closeTo(0.1, 1e-9));
    expect(result.dueAt, now.add(const Duration(minutes: 10)));
    expect(result.lastReviewAt, now);
    expect(result.reps, state.reps + 1);
  });

  test('recovery after a lapse', () {
    final scheduler = const FsrsScheduler();
    final state = ReviewState(
      itemId: 'ㄓ',
      skill: Skill.recognition,
      difficulty: 5,
      stability: 10,
      lastReviewAt: t0,
      dueAt: t0.add(const Duration(days: 10)),
      reps: 1,
    );

    final lapsed = scheduler.schedule(state, ReviewRating.again, state.dueAt);
    final recovered =
        scheduler.schedule(lapsed, ReviewRating.good, lapsed.dueAt);

    expect(recovered.stability, closeTo(0.2, 1e-9));
  });

  test('clock skew and degenerate schedules are safe', () {
    final scheduler = const FsrsScheduler();
    final beforeCase = ReviewState(
      itemId: 'ㄓ',
      skill: Skill.recognition,
      difficulty: 5,
      stability: 4,
      lastReviewAt: t0,
      dueAt: t0.add(const Duration(days: 4)),
      reps: 1,
    );

    // (a) Reviewing before the last review must be safe and gain nothing.
    final skewed = scheduler.schedule(
      beforeCase,
      ReviewRating.good,
      t0.subtract(const Duration(hours: 1)),
    );
    expect(skewed.stability, closeTo(4.0, 1e-9));

    // (b) Zero-length schedule: an on-time review earns full credit.
    final zeroSchedule = ReviewState(
      itemId: 'ㄓ',
      skill: Skill.recognition,
      difficulty: 5,
      stability: 4,
      lastReviewAt: t0,
      dueAt: t0,
      reps: 1,
    );
    final atDue = scheduler.schedule(
      zeroSchedule,
      ReviewRating.good,
      t0.add(const Duration(days: 1)),
    );
    expect(atDue.stability, closeTo(8.0, 1e-9));

    // (c) Zero-length schedule reviewed at the last review instant.
    final sameInstant = scheduler.schedule(zeroSchedule, ReviewRating.good, t0);
    expect(sameInstant.stability, closeTo(4.0, 1e-9));
    expect(sameInstant.stability.isFinite, isTrue);
  });

  test('stability is capped', () {
    final scheduler = const FsrsScheduler();
    final state = ReviewState(
      itemId: 'ㄓ',
      skill: Skill.recognition,
      difficulty: 5,
      stability: 3000,
      lastReviewAt: t0,
      dueAt: t0.add(const Duration(days: 3000)),
      reps: 1,
    );

    final result =
        scheduler.schedule(state, ReviewRating.easy, state.dueAt);

    expect(result.stability, closeTo(3650.0, 1e-9));
  });
}
