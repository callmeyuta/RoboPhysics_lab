import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:robo_physics_lab/data/topics.dart';
import 'package:robo_physics_lab/l10n/app_language.dart';
import 'package:robo_physics_lab/l10n/lessons.dart';
import 'package:robo_physics_lab/screens/topic_screen.dart';

/// Translated labels are often longer than the English (Indonesian, Malay), so
/// render every lesson in every language at phone width and look for overflows.
void main() {
  for (final lang in AppLanguage.values.where((l) => l != AppLanguage.en)) {
    for (final topic in topics) {
      testWidgets('${topic.id} in ${lang.code} renders on a phone', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final controller = LanguageController(lang);
        addTearDown(() {
          controller.dispose();
          currentLanguage = AppLanguage.en;
        });

        await tester.pumpWidget(LanguageScope(
          controller: controller,
          child: MaterialApp(home: TopicScreen(topic: topic)),
        ));
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        expect(tester.takeException(), isNull);
        expect(find.text(localizeTopic(topic, lang).title), findsWidgets);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
