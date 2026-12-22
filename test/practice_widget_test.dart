import 'dart:math' as math;

import 'package:flutter/material.dart' hide Feedback;
import 'package:flutter_test/flutter_test.dart';
import 'package:robo_physics_lab/data/topics.dart';
import 'package:robo_physics_lab/l10n/app_language.dart';
import 'package:robo_physics_lab/main.dart';
import 'package:robo_physics_lab/practice/bank.dart';
import 'package:robo_physics_lab/practice/practice_panel.dart';
import 'package:robo_physics_lab/practice/practice_store.dart';
import 'package:robo_physics_lab/practice/question.dart';

final _calc = PracticeTemplate(
  'test.calc',
  'speed',
  PracticeKind.calculation,
  (_) => const PracticeQuestion(
    prompt: 'A robot drives 100 m in 5 s. What is its speed?',
    answer: NumberAnswer(20, unit: 'm/s', mistakes: [Mistake(0.05, 'You divided time by distance.')]),
    solution: 'v = d/t = 20 m/s',
  ),
);

final _theory = PracticeTemplate(
  'test.theory',
  'speed',
  PracticeKind.theory,
  (_) => const PracticeQuestion(
    prompt: 'A flat distance–time line means…',
    answer: ChoiceAnswer([
      Choice('Standing still', why: 'The slope (speed) is zero.'),
      Choice('Speeding up', why: 'Speeding up gives a curve.'),
    ], 0),
    solution: 'Slope = speed.',
  ),
);

Future<PracticeStore> _pumpPanel(WidgetTester tester, List<PracticeTemplate> bank) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = PracticeStore(bank: bank, random: math.Random(1));
  addTearDown(store.dispose);
  await tester.pumpWidget(LanguageScope(
    controller: LanguageController(AppLanguage.en),
    child: PracticeScope(
      store: store,
      child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: PracticePanel(topicId: 'speed')))),
    ),
  ));
  await tester.pump(); // the first question is chosen after the first frame
  await tester.pump();
  return store;
}

String _feedback(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(of: find.byKey(const ValueKey('practice.feedback')), matching: find.byType(Text)))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .join(' ');

String _allText(WidgetTester tester, Finder f) =>
    tester.widgetList<RichText>(find.descendant(of: f, matching: find.byType(RichText))).map((t) => t.text.toPlainText()).join(' ');

void main() {
  testWidgets('a known mistake is explained, then the right answer is accepted', (tester) async {
    final store = await _pumpPanel(tester, [_calc]);

    await tester.enterText(find.byKey(const ValueKey('practice.input')), '0.05');
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(_allText(tester, find.byKey(const ValueKey('practice.feedback'))), contains('You divided time by distance.'));

    // A units slip is spotted too.
    await tester.enterText(find.byKey(const ValueKey('practice.input')), '20000');
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(_allText(tester, find.byKey(const ValueKey('practice.feedback'))), contains('1000 times too big'));

    await tester.enterText(find.byKey(const ValueKey('practice.input')), '20');
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(_allText(tester, find.byKey(const ValueKey('practice.feedback'))), contains('Correct!'));

    // Wrong before right: remembered as missed, so it comes back sooner.
    expect(store.statsOf('test.calc')!.lastRight, isFalse);
    expect(store.weakTopics(), contains('speed'));
    expect(_feedback(tester), isNotNull);
  });

  testWidgets('right first time is remembered as right', (tester) async {
    final store = await _pumpPanel(tester, [_calc]);
    await tester.enterText(find.byKey(const ValueKey('practice.input')), '20,0'); // decimal comma
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(store.statsOf('test.calc')!.firstTryRight, 1);
    expect(store.weakTopics(), isEmpty);
  });

  testWidgets('choices explain a wrong pick and lock it', (tester) async {
    await _pumpPanel(tester, [_theory]);
    // The order is shuffled, so find the wrong option by its text.
    final wrong = find.ancestor(
        of: find.text('Speeding up'),
        matching: find.byWidgetPredicate((w) {
          final k = w.key;
          return k is ValueKey<String> && k.value.startsWith('practice.choice.');
        }));
    await tester.tap(wrong);
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(_allText(tester, find.byKey(const ValueKey('practice.feedback'))), contains('Speeding up gives a curve.'));

    await tester.tap(find.text('Standing still'));
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(_allText(tester, find.byKey(const ValueKey('practice.feedback'))), contains('The slope (speed) is zero.'));
  });

  testWidgets('the solution can be shown, and Next brings a new question', (tester) async {
    await _pumpPanel(tester, [_calc]);
    // After a wrong try, the worked solution is offered.
    await tester.enterText(find.byKey(const ValueKey('practice.input')), '7');
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('practice.showSolution')));
    await tester.pump();
    expect(find.byKey(const ValueKey('practice.solution')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('practice.next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('practice.solution')), findsNothing);
  });

  testWidgets('lesson pages have a Practice button beside the gear that opens that module, on wide screens and phones', (tester) async {
    for (final size in const [Size(1400, 1000), Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final store = PracticeStore();
      await tester.pumpWidget(RoboPhysicsLabApp(language: AppLanguage.en, practice: store));
      await tester.pump();
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      for (final id in ['ohm', 'projectile', 'pid']) {
        nav.pushNamed('/topic/$id');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(AppBar), findsOneWidget, reason: 'only the new lesson page is on screen');
        // Practice is no longer inside the lesson itself.
        expect(find.byType(PracticePanel), findsNothing, reason: id);
        // The home page underneath has one too; the lesson's is the last.
        await tester.tap(find.byKey(const ValueKey('practice.open')).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        final panel = tester.widget<PracticePanel>(find.byType(PracticePanel));
        expect(panel.topicId, id, reason: 'opens on the lesson the student came from');
        expect(find.byKey(const ValueKey('practice.check')), findsOneWidget, reason: '$id at ${size.width}');
        expect(tester.takeException(), isNull, reason: '$id at ${size.width}');
        for (var i = 0; i < 2; i++) {
          nav.pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(); // the closing page is gone only after its animation's last frame
        }
      }
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    }
    tester.view.reset();
  });
  testWidgets('every question pattern lays out on a phone, with feedback and the worked solution', (tester) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final t in practiceBank) {
      final store = PracticeStore(bank: [t], random: math.Random(2));
      await tester.pumpWidget(LanguageScope(
        controller: LanguageController(AppLanguage.en),
        child: PracticeScope(
          store: store,
          child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: PracticePanel(key: ValueKey(t.id), topicId: t.topicId)))),
        ),
      ));
      await tester.pump();
      await tester.pump();
      // One wrong try, then the worked solution.
      final input = find.byKey(const ValueKey('practice.input'));
      final parts = find.byType(DropdownButtonFormField<double>);
      if (input.evaluate().isNotEmpty) {
        await tester.enterText(input, '123456');
      } else if (parts.evaluate().isNotEmpty) {
        // Build a circuit: pick the smallest part from the kit for every part.
        for (var i = 0; i < parts.evaluate().length; i++) {
          await tester.tap(parts.at(i));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.tap(find.textContaining(RegExp(r'^(10 Ω|1 μF)$')).last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }
      } else {
        await tester.tap(find.byKey(const ValueKey('practice.choice.0')));
      }
      // Calculations and builds have the formula calculator under the question.
      final needsCalculator = t.kind == PracticeKind.calculation || t.kind == PracticeKind.build;
      expect(find.byKey(const ValueKey('practice.calculator')), needsCalculator ? findsOneWidget : findsNothing, reason: t.id);
      await tester.tap(find.byKey(const ValueKey('practice.check')));
      await tester.pump();
      final reveal = find.byKey(const ValueKey('practice.showSolution'));
      if (reveal.evaluate().isNotEmpty) {
        await tester.tap(reveal);
      } else {
        await tester.tap(find.text('See the working'));
      }
      await tester.pump();
      expect(find.byKey(const ValueKey('practice.solution')), findsOneWidget, reason: t.id);
      expect(tester.takeException(), isNull, reason: t.id);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    }
  });

  testWidgets('the formula calculator works the answer out from the numbers typed in', (tester) async {
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final t = practiceBank.firstWhere((t) => t.id == 'projectile.range');
    final store = PracticeStore(bank: [t], random: math.Random(2));
    addTearDown(store.dispose);
    await tester.pumpWidget(LanguageScope(
      controller: LanguageController(AppLanguage.en),
      child: PracticeScope(
        store: store,
        child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: PracticePanel(topicId: t.topicId)))),
      ),
    ));
    await tester.pump();
    await tester.pump();
    // The calculator starts closed (only the formula shows), so it can't do the question for the student.
    final result = find.byKey(const ValueKey('practice.calc.result'));
    expect(result, findsNothing, reason: 'closed until the student opens it');
    await tester.tap(find.byKey(const ValueKey('practice.calc.open')));
    await tester.pump();
    expect(tester.widget<Text>(result).data, '—', reason: 'nothing typed yet');
    // g is already filled in; type v₀ = 20 m/s and θ = 45°: R = 400 / 9.81 = 40.77 m.
    await tester.enterText(find.byKey(const ValueKey('practice.calc.0')), '20');
    await tester.enterText(find.byKey(const ValueKey('practice.calc.1')), '45');
    await tester.pump();
    expect(tester.widget<Text>(result).data, '40.77 m');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a build question: pick parts, get told what the circuit gives, and fix it', (tester) async {
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final t = practiceBank.firstWhere((t) => t.id == 'sp.buildSeries');
    final store = PracticeStore(bank: [t], random: math.Random(2));
    addTearDown(store.dispose);
    await tester.pumpWidget(LanguageScope(
      controller: LanguageController(AppLanguage.en),
      child: PracticeScope(
        store: store,
        child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: PracticePanel(topicId: t.topicId)))),
      ),
    ));
    await tester.pump();
    await tester.pump();
    final state = tester.state(find.byType(PracticePanel));
    final q = t.make(math.Random((state as dynamic).debugSeed as int));
    final a = q.answer as BuildAnswer;
    Future<void> pick(int part, double value) async {
      await tester.tap(find.byType(DropdownButtonFormField<double>).at(part));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final item = find.text(partValue(value, 'Ω')).last; // as shown: 1000 Ω reads "1 kΩ"
      await tester.ensureVisible(item);
      await tester.pump();
      await tester.tap(item);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    // Checking before picking asks for every part.
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(find.text('Pick a value for every part first.'), findsOneWidget);

    // Too small: two 10 Ω resistors make 20 Ω.
    await pick(0, 10);
    await pick(1, 10);
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(find.textContaining('Your circuit gives 20 Ω'), findsOneWidget);

    // The example parts hit the target.
    await pick(0, a.example![0]);
    await pick(1, a.example![1]);
    await tester.tap(find.byKey(const ValueKey('practice.check')));
    await tester.pump();
    expect(find.textContaining('Correct! Your circuit gives'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the home Practice button opens the practice page, where any module can be chosen', (tester) async {
    for (final size in const [Size(1200, 1600), Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final store = PracticeStore();
      await tester.pumpWidget(RoboPhysicsLabApp(language: AppLanguage.en, practice: store));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('practice.open')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // Starts on the mix of every module.
      expect(tester.widget<PracticePanel>(find.byType(PracticePanel)).topicId, isNull);
      expect(find.byKey(const ValueKey('practice.check')), findsOneWidget);
      if (size.width < 900) {
        // Phones: the module list opens from a button at the top.
        await tester.tap(find.byKey(const ValueKey('practice.chooseModule')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      final speed = find.byKey(const ValueKey('practice.module.speed'));
      await tester.ensureVisible(speed);
      await tester.pump();
      await tester.tap(speed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.widget<PracticePanel>(find.byType(PracticePanel)).topicId, 'speed');
      expect(find.byKey(const ValueKey('practice.check')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'at ${size.width}');
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    }
    tester.view.reset();
    expect(topics, isNotEmpty);
  });
}
