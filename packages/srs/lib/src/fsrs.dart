import 'package:domain/domain.dart';

const algorithmVersion = 'fsrs-lite-1';

class FsrsReviewState extends ReviewState {
  final String algorithmVersion;

  FsrsReviewState({
    required super.itemId,
    required super.skill,
    required super.difficulty,
    required super.stability,
    super.lastReviewAt,
    required super.dueAt,
    required super.reps,
    this.algorithmVersion = 'fsrs-lite-1',
  });

  FsrsReviewState.from(ReviewState state, {
    required this.algorithmVersion,
  }) : super(
          itemId: state.itemId,
          skill: state.skill,
          difficulty: state.difficulty,
          stability: state.stability,
          lastReviewAt: state.lastReviewAt,
          dueAt: state.dueAt,
          reps: state.reps,
        );
}

double _clamp(double value, double min, double max) =>
    value.clamp(min, max).toDouble();

/// How much of the stability gain the review has earned, in [0, 1].
///
/// Reviews done at (or before) the last review earn nothing; reviews done
/// exactly on schedule earn full credit; later reviews are capped at 1.0 so
/// very late reviews cannot over-reward the item.
double _spacingCredit(ReviewState state, DateTime now) {
  final lastReviewAt = state.lastReviewAt;
  if (lastReviewAt == null) {
    return 1.0;
  }
  final elapsed = now.difference(lastReviewAt).inMicroseconds;
  if (elapsed <= 0) {
    return 0.0;
  }
  final scheduled = state.dueAt.difference(lastReviewAt).inMicroseconds;
  if (scheduled <= 0) {
    return 1.0;
  }
  final credit = elapsed / scheduled;
  if (credit.isNaN || credit.isInfinite) {
    return 0.0;
  }
  return credit.clamp(0.0, 1.0).toDouble();
}

FsrsReviewState transition(
  ReviewState state,
  ReviewRating rating,
  DateTime now,
) {
  final version = state is FsrsReviewState
      ? state.algorithmVersion
      : algorithmVersion;
  final credit = _spacingCredit(state, now);
  final gain = switch (rating) {
    ReviewRating.again => 0.0,
    ReviewRating.hard => 0.2,
    ReviewRating.good => 1.0,
    ReviewRating.easy => 1.5,
  };
  final stability = rating == ReviewRating.again
      ? 0.1
      : _clamp(state.stability * (1 + gain * credit), 0.1, 3650);
  final difficulty = _clamp(
    state.difficulty + switch (rating) {
      ReviewRating.again => 0.3,
      ReviewRating.hard => 0.1,
      ReviewRating.good => -0.05,
      ReviewRating.easy => -0.2,
    },
    1,
    10,
  );
  final intervalDays = switch (rating) {
    ReviewRating.again => 10 / (24 * 60),
    ReviewRating.hard => stability * 0.7,
    ReviewRating.good => stability,
    ReviewRating.easy => stability * 1.5,
  };

  return FsrsReviewState(
    itemId: state.itemId,
    skill: state.skill,
    difficulty: difficulty,
    stability: stability,
    lastReviewAt: now,
    dueAt: now.add(Duration(microseconds: (intervalDays * Duration.microsecondsPerDay).round())),
    reps: state.reps + 1,
    algorithmVersion: version,
  );
}
