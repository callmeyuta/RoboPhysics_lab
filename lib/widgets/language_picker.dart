import 'package:flutter/material.dart';

import '../l10n/app_language.dart';

/// App bar button that opens the language menu. Each language is listed in its
/// own script, so a reader can find theirs whatever language is showing now.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = LanguageScope.controllerOf(context);
    final current = context.lang;
    return Semantics(
      label: '${context.tr('language')}: ${current.nativeName}',
      button: true,
      excludeSemantics: true,
      child: PopupMenuButton<AppLanguage>(
        tooltip: context.tr('language'),
        initialValue: current,
        onSelected: (l) => controller?.select(l),
        itemBuilder: (_) => [
          for (final l in AppLanguage.values)
            CheckedPopupMenuItem<AppLanguage>(value: l, checked: l == current, child: Text(l.nativeName)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.translate, size: 20),
            const SizedBox(width: 6),
            Text(current.shortLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
            const Icon(Icons.arrow_drop_down, size: 20),
          ]),
        ),
      ),
    );
  }
}
