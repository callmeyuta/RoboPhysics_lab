import 'package:flutter_test/flutter_test.dart';
import 'package:robo_physics_lab/data/topics.dart';
import 'package:robo_physics_lab/l10n/app_language.dart';
import 'package:robo_physics_lab/l10n/lessons.dart';

/// Every lesson is translated into every language, and each translated list
/// still lines up with the English. If you edit a lesson's English (add a tip,
/// a variable, a code note…), this test names what needs re-translating.
void main() {
  for (final lang in AppLanguage.values.where((l) => l != AppLanguage.en)) {
    test('all lessons are translated into ${lang.nativeName}', () {
      final problems = <String>[];
      for (final t in topics) {
        final l = lessonTranslations[lang]![t.id];
        if (l == null) {
          problems.add('${t.id}: missing');
          continue;
        }
        void same(String what, int got, int want) {
          if (got != want) problems.add('${t.id}.$what: $got, English has $want');
        }

        same('tryThis', l.tryThis.length, t.tryThis.length);
        same('assumptions', l.assumptions.length, t.assumptions.length);
        same('variables', l.variables.length, t.variables.length);
        if ((t.realWorld == null) != (l.realWorld == null)) problems.add('${t.id}.realWorld');
        final code = t.code;
        if (code != null) {
          final c = l.code;
          if (c == null) {
            problems.add('${t.id}.code: missing');
            continue;
          }
          final noted = {
            for (final (i, line) in code.lines.indexed)
              if ((line.note ?? '').isNotEmpty) i,
          };
          if (!noted.containsAll(c.notes.keys) || !c.notes.keys.toSet().containsAll(noted)) {
            problems.add('${t.id}.code.notes: lines ${c.notes.keys.toList()..sort()} vs English ${noted.toList()..sort()}');
          }
          same('code.inputs', c.inputs.length, code.inputs.length);
          same('code.tips', c.tips.length, code.tips.length);
        }
      }
      expect(problems, isEmpty);
    });
  }

  test('localizeTopic swaps the words but keeps symbols, units, formulas and code', () {
    final english = topics.firstWhere((t) => t.id == 'pid');
    final ko = localizeTopic(english, AppLanguage.ko);
    expect(ko.title, 'PID 제어');
    expect(ko.formulas, same(english.formulas));
    expect([for (final v in ko.variables) v.symbol], [for (final v in english.variables) v.symbol]);
    expect([for (final v in ko.variables) v.unit], [for (final v in english.variables) v.unit]);
    expect([for (final l in ko.code!.lines) l.code], [for (final l in english.code!.lines) l.code]);
    expect(ko.code!.lines[1].note, isNot(english.code!.lines[1].note));
    expect(isTranslated(english, AppLanguage.ko), isTrue);
  });
}
