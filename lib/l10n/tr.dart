import 'app_language.dart';
import 'lab_strings.dart';

/// Translates a piece of lab text (a slider name, a result label, words drawn on a canvas)
/// into the current language. [english] is the English text with `{0}`, `{1}`… where
/// [args] go, so `tl('v = {0} m/s', [fmt(v, 2)])` keeps the number while the words change.
/// Text with no translation yet is shown in English.
String tl(String english, [List<Object?> args = const []]) {
  var text = english;
  final lang = currentLanguage;
  if (lang != AppLanguage.en) {
    final row = labStrings[english];
    if (row != null) text = row[labLanguageOrder.indexOf(lang)];
  }
  for (var i = 0; i < args.length; i++) {
    text = text.replaceAll('{$i}', '${args[i]}');
  }
  return text;
}
