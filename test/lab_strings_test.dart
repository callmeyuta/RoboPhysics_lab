import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:robo_physics_lab/l10n/app_language.dart';
import 'package:robo_physics_lab/l10n/lab_strings.dart';
import 'package:robo_physics_lab/l10n/tr.dart';

/// Formula-only labels that read the same in every language.
const _sameInEveryLanguage = {
  'D = cos θ₂', 'V_in (V)', 'I_C (mA)', 'analogWrite(pin, …)', 't (ms)', 'I (mA)', 'Arduino analogRead()', '3D',
};

List<String> _placeholders(String s) => RegExp(r'\{\d+\}').allMatches(s).map((m) => m[0]!).toList()..sort();

/// Every string literal passed straight to tl(...) in lib/visualizers.
Set<String> _keysInLabs() {
  final keys = <String>{};
  final call = RegExp(r"""\btl\(\s*'((?:[^'\\]|\\.)*)'""");
  for (final f in Directory('lib/visualizers').listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
    for (final m in call.allMatches(f.readAsStringSync())) {
      keys.add(m[1]!.replaceAll(r"\'", "'").replaceAll(r'\n', '\n').replaceAll(r'\"', '"').replaceAll(r'\$', r'$'));
    }
  }
  return keys;
}

void main() {
  test('every lab label has all five translations', () {
    final missing = _keysInLabs().where((k) => !labStrings.containsKey(k) && !_sameInEveryLanguage.contains(k)).toList();
    expect(missing, isEmpty, reason: 'Add these to lib/l10n/lab_strings.dart');
  });

  test('translations keep the same {placeholders}', () {
    for (final e in labStrings.entries) {
      expect(e.value, hasLength(labLanguageOrder.length), reason: e.key);
      for (final t in e.value) {
        expect(_placeholders(t), _placeholders(e.key), reason: '${e.key} -> $t');
      }
    }
  });

  test('tl() follows the current language and fills placeholders', () {
    addTearDown(() => currentLanguage = AppLanguage.en);
    currentLanguage = AppLanguage.en;
    expect(tl('B overtakes at {0} s', ['3.2']), 'B overtakes at 3.2 s');
    currentLanguage = AppLanguage.ja;
    expect(tl('B overtakes at {0} s', ['3.2']), 'B が 3.2 s で追い越す');
    currentLanguage = AppLanguage.id;
    expect(tl('Mass'), 'Massa');
    expect(tl('not a known label'), 'not a known label');
  });
}
