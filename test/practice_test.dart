import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:robo_physics_lab/data/topics.dart';
import 'package:robo_physics_lab/l10n/app_language.dart';
import 'package:robo_physics_lab/l10n/practice_strings.dart';
import 'package:robo_physics_lab/practice/bank.dart';
import 'package:robo_physics_lab/practice/question.dart';
import 'package:robo_physics_lab/practice/practice_store.dart';

void main() {
  group('reading answers', () {
    test('accepts the usual ways of writing a number', () {
      expect(parseAnswer('12.5'), 12.5);
      expect(parseAnswer(' 12,5 '), 12.5);
      expect(parseAnswer('1/4'), 0.25);
      expect(parseAnswer('−3'), -3);
      expect(parseAnswer('1.2e3'), 1200);
      expect(parseAnswer('1.2×10^3'), 1200);
      expect(parseAnswer(''), isNull);
      expect(parseAnswer('abc'), isNull);
      expect(parseAnswer('1/0'), isNull);
    });
  });

  group('checking numbers', () {
    const a = NumberAnswer(20, mistakes: [Mistake(0.05, 'upside down')]);

    test('right within rounding', () {
      expect(checkNumber(a, 20).correct, isTrue);
      expect(checkNumber(a, 20.4).correct, isTrue);
      expect(checkNumber(a, 21).correct, isFalse);
    });
    test('names a known mistake', () {
      final f = checkNumber(a, 0.05);
      expect(f.correct, isFalse);
      expect(f.recognised, isTrue);
      expect(f.message, 'upside down');
    });
    test('spots a units slip (power of ten)', () {
      final big = checkNumber(a, 20000);
      expect(big.recognised, isTrue);
      expect(big.message, contains('1000'));
      expect(big.message, contains('big'));
      expect(checkNumber(a, 0.02).message, contains('small'));
    });
    test('spots a sign slip', () {
      final f = checkNumber(a, -20);
      expect(f.recognised, isTrue);
      expect(f.message, contains('sign'));
    });
    test('otherwise asks to check again', () {
      final f = checkNumber(a, 33);
      expect(f.recognised, isFalse);
    });
  });

  group('question bank', () {
    test('every lesson has practice and ids are unique', () {
      final ids = practiceBank.map((t) => t.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'duplicate template id');
      for (final t in topics) {
        final mine = practiceBank.where((q) => q.topicId == t.id).toList();
        expect(mine.length, greaterThanOrEqualTo(2), reason: 'lesson ${t.id} needs practice');
      }
      final topicIds = topics.map((t) => t.id).toSet();
      for (final q in practiceBank) {
        expect(topicIds, contains(q.topicId), reason: '${q.id} points at an unknown lesson');
      }
      for (final k in PracticeKind.values) {
        expect(practiceBank.where((q) => q.kind == k).length, greaterThan(10), reason: 'few $k questions');
      }
    });

    test('every pattern makes sensible questions for many random numbers', () {
      for (final t in practiceBank) {
        for (var seed = 0; seed < 150; seed++) {
          final q = t.make(math.Random(seed));
          final where = '${t.id} (seed $seed)';
          expect(q.prompt.trim(), isNotEmpty, reason: where);
          expect(q.solution.trim(), isNotEmpty, reason: where);
          expect(q.prompt.contains('{'), isFalse, reason: '$where has an unfilled placeholder: ${q.prompt}');
          switch (q.answer) {
            case NumberAnswer(:final value, :final mistakes):
              expect(t.kind, PracticeKind.calculation, reason: where);
              expect(value.isFinite, isTrue, reason: where);
              expect(value, isNot(0), reason: where);
              // The right answer must never be reported as a mistake.
              expect(checkNumber(q.answer as NumberAnswer, value).correct, isTrue, reason: where);
              for (final m in mistakes) {
                expect(m.value.isFinite, isTrue, reason: '$where: ${m.message}');
              }
            case ChoiceAnswer(:final choices, :final correct):
              expect(choices.length, greaterThanOrEqualTo(2), reason: where);
              expect(correct, inInclusiveRange(0, choices.length - 1), reason: where);
              for (final c in choices) {
                expect(c.why.trim(), isNotEmpty, reason: where);
                if (t.kind == PracticeKind.graph) {
                  expect(c.sketch, isNotNull, reason: where);
                  expect(c.sketch!.curves.every((cv) => cv.points.isNotEmpty), isTrue, reason: where);
                } else {
                  expect(c.text.trim(), isNotEmpty, reason: where);
                }
              }
              if (t.kind == PracticeKind.graph) expect(q.figure, isNotNull, reason: where);
          }
        }
      }
    });

    test('every formula in questions, feedback and solutions is valid LaTeX', () {
      final display = RegExp(r'\$\$([\s\S]+?)\$\$');
      final inline = RegExp(r'\$([^$]+)\$');
      for (final t in practiceBank) {
        for (var seed = 0; seed < 20; seed++) {
          final q = t.make(math.Random(seed));
          final texts = [
            q.prompt,
            q.solution,
            if (q.hint != null) q.hint!,
            ...switch (q.answer) {
              NumberAnswer(:final mistakes) => mistakes.map((m) => m.message),
              ChoiceAnswer(:final choices) => choices.expand((c) => [c.text, c.why]),
            },
          ];
          for (final text in texts) {
            final rest = text.replaceAllMapped(display, (m) {
              expect(Math.tex(m[1]!).parseError, isNull, reason: '${t.id}: ${m[1]}');
              return ' ';
            });
            for (final m in inline.allMatches(rest)) {
              expect(Math.tex(m[1]!).parseError, isNull, reason: '${t.id}: ${m[1]}');
            }
          }
        }
      }
    });

    test('most common mistakes really are different from the answer', () {
      // A mistake that equals the answer can never be shown. Allow it for a few
      // random numbers (e.g. sin 45° = cos 45°), but not most of the time.
      for (final t in practiceBank.where((t) => t.kind == PracticeKind.calculation)) {
        var mistakesSeen = 0, hidden = 0;
        for (var seed = 0; seed < 150; seed++) {
          final a = t.make(math.Random(seed)).answer as NumberAnswer;
          for (final m in a.mistakes) {
            mistakesSeen++;
            if (a.accepts(m.value)) hidden++;
          }
        }
        expect(mistakesSeen, greaterThan(0), reason: '${t.id} recognises no mistakes');
        expect(hidden / mistakesSeen, lessThan(0.2), reason: '${t.id}: mistakes often equal the answer');
      }
    });
  });

  group('translations', () {
    // Every px('…') literal in lib/practice must have five translations with the same {n} placeholders.
    final literal = RegExp(r'''px\(\s*r?(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)")''');
    final sources = Directory('lib/practice').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
    final english = <String>{};
    for (final f in sources) {
      final text = f.readAsStringSync();
      for (final m in literal.allMatches(text)) {
        final raw = text.substring(m.start, m.end).contains(RegExp(r'''px\(\s*r'''));
        var s = (m[1] ?? m[2])!;
        if (!raw) s = s.replaceAll(r"\'", "'").replaceAll(r'\$', r'$').replaceAll(r'\\', r'\');
        english.add(s);
      }
    }

    test('found the practice text', () => expect(english.length, greaterThan(200)));

    test('every practice sentence is translated', () {
      final missing = english.where((e) => !practiceStrings.containsKey(e)).toList();
      expect(missing, isEmpty, reason: '${missing.length} untranslated, e.g. ${missing.take(5).join(' | ')}');
    });

    test('translations keep the placeholders and the maths', () {
      final ph = RegExp(r'\{\d\}');
      final maths = RegExp(r'\$[^$]+\$');
      for (final e in practiceStrings.entries) {
        expect(e.value.length, practiceLanguageOrder.length, reason: e.key);
        final want = ph.allMatches(e.key).map((m) => m[0]).toSet();
        final tex = maths.allMatches(e.key).map((m) => m[0]).toSet();
        for (final (i, t) in e.value.indexed) {
          expect(ph.allMatches(t).map((m) => m[0]).toSet(), want, reason: '${practiceLanguageOrder[i]}: ${e.key}');
          for (final m in tex) {
            expect(t, contains(m), reason: '${practiceLanguageOrder[i]} changed the maths in: ${e.key}');
          }
        }
      }
    });

    test('questions come out in the chosen language', () {
      final before = currentLanguage;
      addTearDown(() => currentLanguage = before);
      currentLanguage = AppLanguage.ja;
      final q = practiceBank.firstWhere((t) => t.id == 'speed.flat').make(math.Random(1));
      expect(q.prompt, isNot(contains('distance–time graph')));
    });
  });

  group('personalised practice', () {
    PracticeStore store() => PracticeStore(random: math.Random(3));

    test('mastery grows with right answers', () {
      final s = store();
      final t = s.templatesOf('ohm').first;
      expect(s.mastery('ohm'), 0);
      s.record(t.id, rightFirstTry: true);
      s.record(t.id, rightFirstTry: true);
      expect(s.statsOf(t.id)!.mastered, isTrue);
      expect(s.masteredIn('ohm'), 1);
      expect(s.totalTries, 2);
      expect(s.totalFirstTryRight, 2);
    });

    test('a wrong answer makes the lesson a weak spot that comes back', () {
      final s = store();
      final wrong = s.templatesOf('pid').first;
      s.record(wrong.id, rightFirstTry: false);
      for (final t in s.templatesOf('ohm')) {
        s.record(t.id, rightFirstTry: true);
        s.record(t.id, rightFirstTry: true);
      }
      expect(s.weakTopics(), contains('pid'));
      expect(s.weakTopics(), isNot(contains('ohm')));

      // Within the tried lessons, the missed question comes up far more often than mastered ones.
      var missed = 0;
      for (var i = 0; i < 300; i++) {
        if (s.next(topics: {'pid', 'ohm'})!.id == wrong.id) missed++;
      }
      expect(missed, greaterThan(60));
    });

    test('next() respects the lesson and kind filters', () {
      final s = store();
      for (var i = 0; i < 50; i++) {
        final t = s.next(topicId: 'projectile', kind: PracticeKind.graph)!;
        expect(t.topicId, 'projectile');
        expect(t.kind, PracticeKind.graph);
      }
    });

    test('reset forgets everything', () {
      final s = store();
      s.record(s.templatesOf('gears').first.id, rightFirstTry: false);
      s.reset();
      expect(s.totalTries, 0);
      expect(s.weakTopics(), isEmpty);
    });
  });
}
