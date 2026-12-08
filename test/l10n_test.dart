import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:robo_physics_lab/l10n/app_language.dart';
import 'package:robo_physics_lab/l10n/ui_strings.dart';
import 'package:robo_physics_lab/widgets/settings_button.dart';

void main() {
  test('every UI string exists in all six languages, with the same placeholders', () {
    final placeholder = RegExp(r'\{(\w+)\}');
    uiStrings.forEach((key, byLang) {
      final english = byLang[AppLanguage.en]!;
      final expected = placeholder.allMatches(english).map((m) => m.group(1)).toSet();
      for (final lang in AppLanguage.values) {
        final text = byLang[lang];
        expect(text, isNotNull, reason: '"$key" is missing ${lang.nativeName}');
        expect(text!.trim(), isNotEmpty, reason: '"$key" is empty in ${lang.nativeName}');
        expect(placeholder.allMatches(text).map((m) => m.group(1)).toSet(), expected,
            reason: '"$key" in ${lang.nativeName} has different {placeholders}');
      }
    });
  });

  test('placeholders are filled and unknown keys fall back to the key', () {
    expect(translate('home.step', AppLanguage.ko, {'n': 3}), '3단계');
    expect(translate('code.line', AppLanguage.ja, {'n': 12}), '12 行目');
    expect(translate('no.such.key', AppLanguage.zh), 'no.such.key');
  });

  test('language codes from links and device locales', () {
    expect(AppLanguage.fromCode('id'), AppLanguage.id);
    expect(AppLanguage.fromCode('zh-Hans-CN'), AppLanguage.zh);
    expect(AppLanguage.fromCode('ms_MY'), AppLanguage.ms);
    expect(AppLanguage.fromCode('KO'), AppLanguage.ko);
    expect(AppLanguage.fromCode('fr'), isNull);
    expect(AppLanguage.values.map((l) => l.code), ['id', 'en', 'zh', 'ja', 'ms', 'ko']);
  });

  testWidgets('the settings menu has sound and language, and a language choice updates the text', (tester) async {
    final controller = LanguageController(AppLanguage.en);
    await tester.pumpWidget(LanguageScope(
      controller: controller,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(actions: const [SettingsButton()]),
            body: Text(context.tr('topic.tryThis')),
          ),
        ),
      ),
    ));
    expect(find.text('Try this'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(find.text('Sound'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.byType(RadioMenuButton<AppLanguage>), findsNWidgets(AppLanguage.values.length));
    await tester.tapAt(const Offset(5, 400)); // close the menu
    await tester.pumpAndSettle();

    for (final (lang, expected) in [
      (AppLanguage.id, 'Coba ini'),
      (AppLanguage.zh, '试一试'),
      (AppLanguage.ja, 'やってみよう'),
      (AppLanguage.ms, 'Cuba ini'),
      (AppLanguage.ko, '해 보세요'),
    ]) {
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(RadioMenuButton<AppLanguage>, lang.nativeName));
      await tester.pumpAndSettle();
      expect(controller.value, lang);
      expect(find.text(expected), findsOneWidget);
    }
  });
}
