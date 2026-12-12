import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:design_system/design_system.dart';

import 'package:bopomofo/bootstrap.dart';

import 'test_support.dart';

void main() {
  Future<AppDependencies> dependencies() => createTestDependencies();

  testWidgets('onboarding offers the four learning paths', (tester) async {
    await tester.pumpWidget(
      BopomofoApp(
          dependencies: await dependencies(),
          localeController: await createEnglishLocaleController()),
    );

    expect(find.text('Bopomofo'), findsOneWidget);
    expect(find.text('Learn Bopomofo from what you already know.'),
        findsOneWidget);
    expect(find.text('Start with Pinyin'), findsOneWidget);
    expect(find.text('Start with sounds'), findsOneWidget);
    expect(find.text('I am new to Chinese'), findsOneWidget);
    expect(find.text('Learn the tone marks'), findsOneWidget);
    // The fourth path moves the storage note below the default test viewport.
    await tester.scrollUntilVisible(
      find.text('Progress is saved locally.'),
      200,
      scrollable: find
          .ancestor(
              of: find.text('Start with Pinyin'),
              matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('Progress is saved locally.'), findsOneWidget);
  });

  testWidgets('guest review advances to the next persisted prompt',
      (tester) async {
    final appDependencies = await dependencies();
    await tester.pumpWidget(
      BopomofoApp(
          dependencies: appDependencies,
          localeController: await createEnglishLocaleController(),
          reviewSessionFactory: createTestReviewSessionFactory(
              store: appDependencies.repository)),
    );

    await tester.tap(find.byKey(const ValueKey('path-pinyin')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Review due items'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(AppScaffold),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Review due items'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-option-ba')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('quiz-answer-feedback')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-continue')));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.textContaining('ㄆ'), findsOneWidget);
  });

  testWidgets('dashboard separates mastery projections and due status',
      (tester) async {
    await tester.pumpWidget(
      BopomofoApp(
          dependencies: await dependencies(),
          localeController: await createEnglishLocaleController()),
    );

    await tester.tap(find.byKey(const ValueKey('nav-dashboard')));
    await tester.pumpAndSettle();

    expect(find.text('Recognition'), findsOneWidget);
    expect(find.text('Listening'), findsOneWidget);
    expect(find.text('Pinyin conversion'), findsOneWidget);
    expect(find.text('Keyboard'), findsOneWidget);
    expect(find.text('Hanzi input'), findsOneWidget);
    expect(find.textContaining('Due reviews'), findsOneWidget);
    expect(find.textContaining('Confusion targets'), findsOneWidget);
    expect(find.text('Due reviews: 0'), findsOneWidget);
    expect(find.text('Mastered items: 0'), findsOneWidget);
    expect(find.text('Confusion targets: 0'), findsOneWidget);
    expect(find.text('0%'), findsNWidgets(5));
  });

  testWidgets('settings exposes account, sync, data, and deletion actions',
      (tester) async {
    await tester.pumpWidget(
      BopomofoApp(
          dependencies: await dependencies(),
          localeController: await createEnglishLocaleController()),
    );

    await tester.tap(find.byKey(const ValueKey('nav-settings')));
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Sync now'), findsOneWidget);
    expect(find.text('Export progress'), findsOneWidget);
    expect(find.text('Import progress'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.text('Progress is saved locally.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Delete account'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(AppScaffold),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Delete account'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sync now'),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(AppScaffold),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign in to sync. Progress is saved on this device.'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(AppScaffold),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(
      find.text('Sign in to sync. Progress is saved on this device.'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Export progress'),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(AppScaffold),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Export progress'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Export ready'), findsOneWidget);
  });

  testWidgets('named keyboard route is registered', (tester) async {
    await tester.pumpWidget(BopomofoApp(
        dependencies: await dependencies(),
        localeController: await createEnglishLocaleController()));
    Navigator.of(tester.element(find.byType(AppScaffold)))
        .pushNamed('/keyboard');
    await tester.pumpAndSettle();

    expect(find.text('Keyboard practice'), findsOneWidget);
  });
}
